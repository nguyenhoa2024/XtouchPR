-- A small shell for os.execute, os.run and io.popen on systems that have none (stock iOS has no /bin/sh). See compat.h.
-- Syntax: ; & && || | ( ) { } ! quotes, $VAR ${VAR} ${VAR:-x} $(…) `…` $((…)) $? $$ ~ globs, > >> < 2> 2>&1 &>, if/while/until/for, VAR=x command. Not here: functions, case, here-documents, job control.
-- Commands: the C table below, then programs found in PATH. A pipeline runs one command after the other, each reading what the one before wrote.
local P, N = ...
local S, C = {}, {}
local attr, sattr = lfs.attributes, lfs.symlinkattributes

-- ---------- words ----------
local OPS = { '&&', '||', '2>&1', '1>&2', '>&2', '&>', '2>>', '2>', '1>', '>>', '<<', '>', '<', ';', '&', '|', '(', ')' }
local function lex(src)                                                  -- tokens: {op=} or {parts…}; a part is {text=, quoted=} or {expr=, quoted=}
  local t, i, n = {}, 1, #src
  local function fail(m) error({ shell = m }, 0) end
  local function dollar(q)                                               -- at '$' or '`': returns a part and the next position
    if src:sub(i, i) == '`' then local e = src:find('`', i + 1, true) or fail('unexpected end of file while looking for matching ``\'') local p = { cmd = src:sub(i + 1, e - 1), quoted = q } i = e + 1 return p end
    if src:sub(i, i + 2) == '$((' then local e = src:find('))', i + 3, true) or fail('missing \'))\'') local p = { math = src:sub(i + 3, e - 1), quoted = q } i = e + 2 return p end
    if src:sub(i, i + 1) == '$(' then
      local d, j, quote = 1, i + 2, nil
      while j <= n and d > 0 do local c = src:sub(j, j) if quote then if c == quote then quote = nil elseif c == '\\' and quote == '"' then j = j + 1 end elseif c == "'" or c == '"' then quote = c elseif c == '\\' then j = j + 1 elseif c == '(' then d = d + 1 elseif c == ')' then d = d - 1 end j = j + 1 end
      if d > 0 then fail('unexpected end of file while looking for matching `)\'') end local p = { cmd = src:sub(i + 2, j - 2), quoted = q } i = j return p
    end
    local e = src:match('^%${([^}]*)}()', i) if e then local name, op, alt = e:match('^([%w_%?%$#@%*!]+)(:?[%-=%+])(.*)$') local p = { var = name or e, op = op, alt = alt, quoted = q } i = select(2, src:match('^%${([^}]*)}()', i)) return p end
    local v, j = src:match('^%$([%a_][%w_]*)()', i) if not v then v, j = src:match('^%$([%?%$#@%*!%d])()', i) end
    if v then i = j return { var = v, quoted = q } end
    i = i + 1 return { text = '$', quoted = q }
  end
  while true do
    i = src:match('^[ \t]*()', i) if i > n then break end
    local c = src:sub(i, i)
    if src:sub(i, i + 1) == '\\\n' then i = i + 2
    elseif c == '\n' then t[#t + 1] = { op = ';', nl = true } i = i + 1
    elseif c == '#' then i = src:find('\n', i, true) or n + 1
    else
      local op for _, o in ipairs(OPS) do if src:sub(i, i + #o - 1) == o then op = o break end end
      if op then if op == '<<' then fail('here-documents are not supported') end t[#t + 1] = { op = op } i = i + #op
      else
        local w = {}
        local function lit(s, q) local l = w[#w] if l and l.text and l.quoted == q then l.text = l.text .. s else w[#w + 1] = { text = s, quoted = q } end end
        while i <= n do
          c = src:sub(i, i)
          if c:find('[ \t\n;&|<>()]') then break end
          if c == "'" then local e = src:find("'", i + 1, true) or fail('unexpected end of file while looking for matching `\'\'') lit(src:sub(i + 1, e - 1), true) i = e + 1
          elseif c == '"' then
            i = i + 1 lit('', true)
            while true do
              if i > n then fail('unexpected end of file while looking for matching `"\'') end
              c = src:sub(i, i)
              if c == '"' then i = i + 1 break elseif c == '\\' and src:sub(i + 1, i + 1):find('["\\$`\n]') then if src:sub(i + 1, i + 1) ~= '\n' then lit(src:sub(i + 1, i + 1), true) end i = i + 2
              elseif c == '$' or c == '`' then w[#w + 1] = dollar(true) else local e = src:find('["\\$`]', i + 1) or n + 1 lit(src:sub(i, e - 1), true) i = e end
            end
          elseif c == '\\' then lit(src:sub(i + 1, i + 1), true) i = i + 2
          elseif c == '$' or c == '`' then w[#w + 1] = dollar(false)
          else local e = src:find("[ \t\n;&|<>()'\"\\$`]", i + 1) or n + 1 lit(src:sub(i, e - 1), false) i = e end
        end
        t[#t + 1] = w
      end
    end
  end
  return t
end

-- ---------- grammar ----------
local RESERVED = { ['if'] = 1, ['then'] = 1, ['elif'] = 1, ['else'] = 1, ['fi'] = 1, ['while'] = 1, ['until'] = 1, ['do'] = 1, ['done'] = 1, ['for'] = 1, ['in'] = 1, ['{'] = 1, ['}'] = 1, ['!'] = 1 }
local function parse(src)
  local t, i = lex(src), 1
  local list
  local function fail(tok) local s = tok and (tok.nl and 'newline' or tok.op or tok[1] and tok[1].text) or 'end of file' error({ shell = 'syntax error near unexpected token `' .. tostring(s) .. "'" }, 0) end
  local function word(k) local w = t[k or i] return w and not w.op and #w == 1 and w[1].text and not w[1].quoted and w[1].text or nil end
  local function skip() while t[i] and t[i].op == ';' and t[i].nl do i = i + 1 end end
  local function want(s) if word() ~= s then fail(t[i]) end i = i + 1 end
  local REDIR = { ['>'] = { 1, 'w' }, ['1>'] = { 1, 'w' }, ['>>'] = { 1, 'a' }, ['2>'] = { 2, 'w' }, ['2>>'] = { 2, 'a' }, ['<'] = { 0, 'r' }, ['&>'] = { 3, 'w' } }
  local function redirs(node)
    while t[i] and t[i].op do
      local o = t[i].op
      if o == '2>&1' then node.redir[#node.redir + 1] = { dup = 2, to = 1 } i = i + 1 elseif o == '1>&2' or o == '>&2' then node.redir[#node.redir + 1] = { dup = 1, to = 2 } i = i + 1
      elseif REDIR[o] then i = i + 1 if not t[i] or t[i].op then fail(t[i]) end node.redir[#node.redir + 1] = { fd = REDIR[o][1], mode = REDIR[o][2], file = t[i] } i = i + 1 else break end
    end
  end
  local function command()
    local node, w = { redir = {} }, word()
    if t[i] and t[i].op == '(' then i = i + 1 node.kind, node.body = 'sub', list({}) if not t[i] or t[i].op ~= ')' then fail(t[i]) end i = i + 1
    elseif w == '{' then i = i + 1 node.kind, node.body = 'group', list({ ['}'] = 1 }) want('}')
    elseif w == 'if' then
      i = i + 1 node.kind, node.arms = 'if', {}
      repeat local c = list({ ['then'] = 1 }) want('then') node.arms[#node.arms + 1] = { c, list({ ['elif'] = 1, ['else'] = 1, ['fi'] = 1 }) } local x = word() if x ~= 'elif' and x ~= 'else' and x ~= 'fi' then fail(t[i]) end i = i + 1 if x == 'else' then node.other = list({ ['fi'] = 1 }) want('fi') x = 'fi' end until x ~= 'elif'
    elseif w == 'while' or w == 'until' then i = i + 1 node.kind, node.neg = 'while', w == 'until' node.cond = list({ ['do'] = 1 }) want('do') node.body = list({ done = 1 }) want('done')
    elseif w == 'for' then
      i = i + 1 node.kind, node.name = 'for', word() if not node.name then fail(t[i]) end i = i + 1 skip()
      node.words = {} if word() == 'in' then i = i + 1 while t[i] and not t[i].op do node.words[#node.words + 1] = t[i] i = i + 1 end end
      if t[i] and t[i].op == ';' then i = i + 1 end skip() want('do') node.body = list({ done = 1 }) want('done')
    else
      node.kind, node.set, node.words = 'simple', {}, {}
      if w and RESERVED[w] and w ~= 'in' then fail(t[i]) end
      while t[i] do
        if t[i].op then local k = i redirs(node) if i == k then break end
        else
          local a = t[i] local name, rest if #node.words == 0 and a[1].text and not a[1].quoted then name, rest = a[1].text:match('^([%a_][%w_]*)=(.*)$') end
          if name then local v = { { text = rest, quoted = true } } for k = 2, #a do v[k] = a[k] end node.set[#node.set + 1] = { name, v } else node.words[#node.words + 1] = a end i = i + 1
        end
      end
      if #node.words == 0 and #node.set == 0 and #node.redir == 0 then fail(t[i]) end
      return node
    end
    redirs(node) return node
  end
  local function pipeline() local neg while word() == '!' do neg = not neg i = i + 1 end local p = { command(), neg = neg } while t[i] and t[i].op == '|' do i = i + 1 skip() p[#p + 1] = command() end return p end
  function list(stop)
    local l = {} 
    while true do
      while t[i] and t[i].op == ';' do i = i + 1 end
      if not t[i] or t[i].op == ')' or stop[word() or 0] then return l end
      local e = { pipe = pipeline(), join = l.next } l.next = nil l[#l + 1] = e
      local o = t[i] and t[i].op
      if o == '&&' or o == '||' then l.next = o i = i + 1 skip() if not t[i] then fail(nil) end elseif o == '&' then e.back = true i = i + 1 elseif o == ';' then i = i + 1 elseif t[i] and o ~= ')' then fail(t[i]) end
    end
  end
  local l = list({}) if t[i] then fail(t[i]) end return l
end

-- ---------- expansion ----------
local run_list
local function getvar(st, name)
  if name == '?' then return tostring(st.code) elseif name == '$' then return tostring(sys.getpid()) elseif name == '#' then return '0' elseif name == '0' then return 'sh' elseif name == '@' or name == '*' or name == '!' or name:find('^%d+$') then return '' end
  local v = st.var[name] if v == nil then v = os.getenv(name) end return v
end
local function arith(st, s)
  s = s:gsub('%$?([%a_][%w_]*)', function(v) return '(' .. (tonumber(getvar(st, v) or '') or 0) .. ')' end)
  if s:find('[^%d%s%+%-%*/%%%(%)<>=!&|%^~]') then error({ shell = s .. ': syntax error in expression' }, 0) end
  s = s:gsub('/', '//'):gsub('!=', '~='):gsub('&&', ' and '):gsub('||', ' or ')
  local f = load('return ' .. s, '=expr', 't', {}) local ok, v = pcall(f or error) if not ok then error({ shell = 'syntax error in expression' }, 0) end
  if v == true then return '1' elseif not v then return '0' end return tostring(math.tointeger(v) or v)
end
local function to_pattern(s)                                             -- shell pattern -> Lua pattern; \x is a literal x, "[" without "]" too
  local out, i = {}, 1
  while i <= #s do
    local c = s:sub(i, i) local set, after = s:match('^%[(!?%]?[^%]]*)%]()', i)
    if c == '\\' then out[#out + 1] = s:sub(i + 1, i + 1):gsub('%W', '%%%0') i = i + 2
    elseif c == '*' then out[#out + 1] = '.*' i = i + 1 elseif c == '?' then out[#out + 1] = '.' i = i + 1
    elseif set and set ~= '' and set ~= '!' then out[#out + 1] = '[' .. set:gsub('^!', '^'):gsub('[%%%]]', '%%%0') .. ']' i = after
    else out[#out + 1] = c:gsub('%W', '%%%0') i = i + 1 end
  end
  return '^' .. table.concat(out) .. '$'
end
local function wildcard(s) return s:find('[%*%?]') or s:find('%[[^%]]+%]') end
local function glob(st, w)                                               -- w: list of {char text, special}
  local pat = '' for _, p in ipairs(w) do pat = pat .. (p[2] and p[1] or p[1]:gsub('[%*%?%[\\]', '\\%0')) end
  local parts_, found = {}, { pat:sub(1, 1) == '/' and '/' or '' } for c in pat:gmatch('[^/]+') do parts_[#parts_ + 1] = c end
  for k, c in ipairs(parts_) do
    local nxt, plain = {}, not wildcard((c:gsub('\\.', ''))) local name = c:gsub('\\(.)', '%1')
    for _, dir in ipairs(found) do
      local base = dir == '' and '' or dir:sub(-1) == '/' and dir or dir .. '/'
      if plain then if sattr(base .. name, 'mode') then nxt[#nxt + 1] = base .. name end
      else
        local m, l = to_pattern(c), {}
        local ok, it, obj = pcall(lfs.dir, base == '' and '.' or base)
        if ok then for f in it, obj do if f ~= '.' and f ~= '..' and (f:sub(1, 1) ~= '.' or c:sub(1, 1) == '.') and f:match(m) then l[#l + 1] = f end end end
        table.sort(l) for _, f in ipairs(l) do if k == #parts_ or attr(base .. f, 'mode') == 'directory' then nxt[#nxt + 1] = base .. f end end
      end
    end
    found = nxt
  end
  if #found == 0 or found[1] == '' then return nil end
  if pat:sub(-1) == '/' and #parts_ > 0 then                             -- "*/": only folders, and the slash stays
    local l = {} for _, f in ipairs(found) do if attr(f, 'mode') == 'directory' then l[#l + 1] = f .. '/' end end if #l == 0 then return nil end return l
  end
  return found
end
local function value(st, p)
  if p.cmd then local out = {} local sub = setmetatable({ var = setmetatable({}, { __index = st.var }), depth = st.depth + 1 }, { __index = st }) if sub.depth > 40 then error({ shell = 'too many levels' }, 0) end
    st.code = run_list(sub, parse(p.cmd), '', function(s) out[#out + 1] = s end, st.err) return (table.concat(out):gsub('\n+$', '')) end
  if p.math then return arith(st, p.math) end
  local v = getvar(st, p.var) local op = p.op
  if op then local empty = v == nil or (op:sub(1, 1) == ':' and v == '') op = op:sub(-1) if op == '+' then return empty and '' or p.alt end if empty then if op == '=' then st.var[p.var] = p.alt end return p.alt end end
  return v or ''
end
local function expand(st, w, single)                                     -- one word -> list of arguments (or one string)
  local out, cur, any = {}, {}, false
  for k, p in ipairs(w) do
    if p.text then
      local s = p.text if k == 1 and not p.quoted and s:sub(1, 1) == '~' and (s == '~' or s:sub(2, 2) == '/') then s = (getvar(st, 'HOME') or '/var/mobile') .. s:sub(2) end
      cur[#cur + 1] = { s, not p.quoted } if p.quoted or s ~= '' then any = true end
    else
      local v = value(st, p)
      if p.quoted or single then cur[#cur + 1] = { v, false } any = true
      else
        local first = true if v:find('^%s') and any then out[#out + 1] = cur cur, any = {}, false end
        for piece in v:gmatch('%S+') do if not first then out[#out + 1] = cur cur = {} end cur[#cur + 1] = { piece, true } any, first = true, false end
        if not first and v:find('%s$') then out[#out + 1] = cur cur, any = {}, false end
      end
    end
  end
  if any then out[#out + 1] = cur end
  local res = {}
  for _, c in ipairs(out) do
    local s, wild = '', false for _, x in ipairs(c) do s = s .. x[1] if x[2] and wildcard(x[1]) then wild = true end end
    local g = wild and not single and glob(st, c) if g then for _, f in ipairs(g) do res[#res + 1] = f end else res[#res + 1] = s end
  end
  if single then return table.concat(res, ' ') end return res
end

-- ---------- running ----------
-- timeout: the moment (N.mach_ms) at which everything below the command ends. Asked before each command, each file and each folder; a program outside is ended with its group.
local limits = setmetatable({}, { __mode = 'k' })                        -- by task: two tasks can run commands at the same time
local function left() local l = limits[coroutine.running()] return l and l - N.mach_ms() end                       -- milliseconds, nil = no limit
local function tick() sys.msleep(0) local l = left() if l and l <= 0 then error({ late = true }, 0) end end        -- Stop works here too
local function external(st, argv, input, out, err)
  local prog, e, c = N.which(argv[1]) if not prog then err(argv[1] .. ': ' .. (argv[1]:find('/', 1, true) and e or 'command not found') .. '\n') return 127 end
  local ir, iw = N.pipe() local r, w = N.pipe() local er, ew = N.pipe() if not er then err('cannot create pipes\n') return 126 end
  local env = {} for _, l in ipairs(N.environ()) do local k, v = l:match('^([^=]*)=(.*)$') if k then env[k] = v end end for k, v in next, st.var do env[k] = v end
  local pid pid, e = N.spawn(prog, argv, { stdin = ir, stdout = w, stderr = ew, env = env }) N.close(ir) N.close(w) N.close(ew)
  if not pid then N.close(iw) N.close(r) N.close(er) err(argv[1] .. ': ' .. e .. '\n') return 126 end
  local o, x, late = N.capture(r, er, left() and math.max(0, left()) / 1000, iw, input) out(o) err(x) if late then N.kill_group(pid, 9, true) end
  local how, code = N.wait(pid) if late then error({ late = true }, 0) end return how == 'signal' and 128 + code or code
end
local function call(st, argv, input, out, err)                          -- one command with its arguments -> exit code
  tick()
  local f = C[argv[1]:match('^/[%w/%.%-_]*/bin/([^/]+)$') or argv[1]]
  if f and not (argv[1]:find('/', 1, true) and N.which(argv[1])) then return f(st, argv, input, out, err) or 0 end return external(st, argv, input, out, err)
end
local function simple(st, node, input, out, err)
  local argv, saved = {}, nil
  for _, w in ipairs(node.words) do for _, a in ipairs(expand(st, w)) do argv[#argv + 1] = a end end
  for _, s in ipairs(node.set) do local v = expand(st, s[2], true) if #argv > 0 then saved = saved or {} saved[#saved + 1] = { s[1], st.var[s[1]] } end st.var[s[1]] = v if #argv == 0 and os.getenv(s[1]) then N.setenv(s[1], v) end end
  if #argv == 0 then return 0 end
  local code = call(st, argv, input, out, err)
  if saved then for _, s in ipairs(saved) do st.var[s[1]] = s[2] end end
  return code
end
local function exec(st, node, input, out, err)
  local files = {}
  for _, r in ipairs(node.redir) do
    if r.dup then if r.dup == 2 then err = out else out = err end
    else
      local name = expand(st, r.file, true)
      if r.mode == 'r' then local s, e = file.reads(name) if not s and name == '/dev/null' then s = '' end if not s then err('sh: ' .. name .. ': ' .. (e and e:match('[^:]*$'):gsub('^%s+', '') or 'cannot open') .. '\n') return 1 end input = s
      elseif name == '/dev/null' then local none = function() end if r.fd == 2 then err = none elseif r.fd == 1 then out = none else out, err = none, none end
      else local f, e = io.open(name, r.mode == 'a' and 'ab' or 'wb') if not f then err('sh: ' .. tostring(e) .. '\n') return 1 end files[#files + 1] = f local put = function(s) if s ~= '' then f:write(s) end end if r.fd == 2 then err = put elseif r.fd == 1 then out = put else out, err = put, put end end
    end
  end
  local code = 0
  if node.kind == 'simple' then code = simple(st, node, input, out, err)
  elseif node.kind == 'group' then code = run_list(st, node.body, input, out, err)
  elseif node.kind == 'sub' then local sub = setmetatable({ var = setmetatable({}, { __index = st.var }) }, { __index = st }) local dir = lfs.currentdir() local ok, c = pcall(run_list, sub, node.body, input, out, err) lfs.chdir(dir) if not ok then if type(c) == 'table' and c.exit then c = c.exit else error(c, 0) end end code = c
  elseif node.kind == 'if' then local done for _, a in ipairs(node.arms) do if run_list(st, a[1], input, out, err) == 0 then code = run_list(st, a[2], input, out, err) done = true break end end if not done and node.other then code = run_list(st, node.other, input, out, err) end
  elseif node.kind == 'while' then while (run_list(st, node.cond, input, out, err) == 0) ~= node.neg do sys.msleep(0) local ok, c = pcall(run_list, st, node.body, input, out, err) if ok then code = c elseif type(c) == 'table' and c.loop then code = 0 if c.loop == 'break' then break end else error(c, 0) end end
  elseif node.kind == 'for' then local all = {} for _, w in ipairs(node.words) do for _, a in ipairs(expand(st, w)) do all[#all + 1] = a end end
    for _, a in ipairs(all) do st.var[node.name] = a local ok, c = pcall(run_list, st, node.body, input, out, err) if ok then code = c elseif type(c) == 'table' and c.loop then code = 0 if c.loop == 'break' then break end else error(c, 0) end end
  end
  for _, f in ipairs(files) do f:close() end return code
end
function run_list(st, l, input, out, err)
  local code = 0
  for _, e in ipairs(l) do
    if not (e.join == '&&' and code ~= 0 or e.join == '||' and code == 0) then
      local data = input
      for k, node in ipairs(e.pipe) do
        if k == #e.pipe then code = exec(st, node, data, out, err) else local buf, n = {}, 0 code = exec(st, node, data, function(s) n = n + 1 buf[n] = s end, err) data = table.concat(buf) end
      end
      if e.pipe.neg then code = code == 0 and 1 or 0 end st.code = code
    end
  end
  return code
end
function S.run(cmd, input)                                               -- -> exit code, stdout, stderr
  local o, e, dir = {}, {}, lfs.currentdir()
  local st = { var = {}, code = 0, depth = 0 } st.err = function(s) e[#e + 1] = s end
  local ok, code = pcall(function() return run_list(st, parse(cmd), input, function(s) o[#o + 1] = s end, st.err) end)
  lfs.chdir(dir)
  if not ok then if type(code) == 'table' and code.late then code.out, code.err = table.concat(o), table.concat(e) error(code, 0) elseif type(code) == 'table' and code.exit then code = code.exit elseif type(code) == 'table' and code.shell then e[#e + 1] = 'sh: ' .. code.shell .. '\n' code = 2 else error(code, 0) end end
  return code & 255, table.concat(o), table.concat(e)
end

-- ---------- commands ----------
local function opts(argv, with)                                          -- "-rf", "-n 5", "-n5", "--": flags and operands; with: letters that take a value
  local f, a, k = {}, {}, 2
  while argv[k] do
    local s = argv[k]
    if s == '--' then for i = k + 1, #argv do a[#a + 1] = argv[i] end break end
    if s:match('^%-%-%a') then f[s:sub(3):match('^[^=]*')] = s:match('=(.*)$') or true
    elseif s:match('^%-[^%-%s]') and not s:match('^%-%d') or with and with.num and s:match('^%-%d+$') then
      if with and with.num and s:match('^%-%d+$') then f[with.num] = s:sub(2)
      else local i = 2 while i <= #s do local c = s:sub(i, i) if with and with[c] then local v = s:sub(i + 1) if v == '' then k = k + 1 v = argv[k] end f[c] = v break end f[c] = true i = i + 1 end end
    else a[#a + 1] = s end
    k = k + 1
  end
  return f, a
end
local function why(e) return tostring(e):gsub('^.-: (%u[^:]*)$', '%1') end
local function each_input(argv0, a, input, err, fn)                      -- files, "-" or stdin
  local code = 0 if #a == 0 then fn(input, nil) end
  for _, p in ipairs(a) do tick() local s, e if p == '-' then s = input else s, e = file.reads(p) end if s then fn(s, p) else err(argv0 .. ': ' .. p .. ': ' .. (e == 'Not a file' and 'Is a directory' or 'No such file or directory') .. '\n') code = 1 end end return code
end
local function lines(s) local t = {} for l in (s:sub(-1) == '\n' and s or s == '' and '' or s .. '\n'):gmatch('([^\n]*)\n') do t[#t + 1] = l end return t end
C[':'] = function() end C['true'] = C[':'] C['false'] = function() return 1 end
C.echo = function(_, a, _, out) local k, nl, esc = 2, '\n', false while a[k] and a[k]:match('^%-[neE]+$') do if a[k]:find('n') then nl = '' end if a[k]:find('e') then esc = true end k = k + 1 end
  local s = table.concat(a, ' ', k) if esc then s = s:gsub('\\([\\nrtabfve0])', { ['\\'] = '\\', n = '\n', r = '\r', t = '\t', a = '\a', b = '\b', f = '\f', v = '\v', e = '\27', ['0'] = '\0' }) end out(s .. nl) end
C.printf = function(_, a, _, out, err)
  local f = a[2] if not f then err('printf: usage: printf format [arguments]\n') return 2 end local k = 3
  repeat local start = k local s = f:gsub('\\([0-7][0-7]?[0-7]?)', function(o) return string.char(tonumber(o, 8) & 255) end):gsub('\\x(%x%x?)', function(h) return string.char(tonumber(h, 16)) end):gsub('\\([\\nrtabfve"])', { ['\\'] = '\1', n = '\n', r = '\r', t = '\t', a = '\a', b = '\b', f = '\f', v = '\v', e = '\27', ['"'] = '"' })
    s = s:gsub('%%([%-%+ 0#]*%d*%.?%d*)([%a%%])', function(m, c) if c == '%' then return '%' end local v = a[k] k = k + 1 if c == 's' or c == 'b' then return ('%' .. m .. 's'):format(v or '') elseif c == 'c' then return (v or ''):sub(1, 1) elseif c:find('[dixXou]') then return ('%' .. m .. (c == 'u' and 'd' or c)):format(math.tointeger(tonumber(v or 0)) or 0) elseif c:find('[feEgG]') then return ('%' .. m .. c):format(tonumber(v or 0) or 0) end end)
    out((s:gsub('\1', '\\')))
  until k > #a or k == start
end
C.exit = function(st, a) error({ exit = math.tointeger(tonumber(a[2] or st.code)) or 2 }, 0) end
C['break'] = function() error({ loop = 'break' }, 0) end C.continue = function() error({ loop = 'continue' }, 0) end
C.cd = function(st, a, _, _, err) local d = a[2] or getvar(st, 'HOME') or '/' local ok = lfs.chdir(d) if not ok then err('cd: ' .. d .. ': No such file or directory\n') return 1 end end
C.pwd = function(_, _, _, out) out(lfs.currentdir() .. '\n') end
C.export = function(st, a) for k = 2, #a do local n, v = a[k]:match('^([%a_][%w_]*)=?(.*)$') if n then if a[k]:find('=', 1, true) then st.var[n] = v end N.setenv(n, st.var[n] or '') end end end
C.unset = function(st, a) for k = 2, #a do st.var[a[k]] = nil if os.getenv(a[k]) then N.setenv(a[k], nil) end end end
C.env = function(st, _, _, out) for _, l in ipairs(N.environ()) do out(l .. '\n') end end C.set = function() end
C.test = function(st, a, _, _, err)
  local t = { table.unpack(a, 2) } if a[1] == '[' then if t[#t] ~= ']' then err("[: missing `]'\n") return 2 end t[#t] = nil end
  local un = { ['-e'] = function(p) return attr(p, 'mode') end, ['-f'] = file.is_file, ['-d'] = file.is_dir, ['-L'] = file.is_symlink, ['-h'] = file.is_symlink, ['-r'] = file.is_readable, ['-w'] = file.is_writable, ['-x'] = file.is_executable, ['-s'] = function(p) return (attr(p, 'size') or 0) > 0 end, ['-z'] = function(s) return s == '' end, ['-n'] = function(s) return s ~= '' end }
  local num = { ['-eq'] = function(x, y) return x == y end, ['-ne'] = function(x, y) return x ~= y end, ['-lt'] = function(x, y) return x < y end, ['-le'] = function(x, y) return x <= y end, ['-gt'] = function(x, y) return x > y end, ['-ge'] = function(x, y) return x >= y end }
  local i, orx = 1, nil
  local function prim()
    if t[i] == '!' then i = i + 1 return not prim() end if t[i] == '(' then i = i + 1 local v = orx() i = i + 1 return v end
    local op = t[i + 1] if op == '=' or op == '==' then i = i + 3 return t[i - 3] == t[i - 1] elseif op == '!=' then i = i + 3 return t[i - 3] ~= t[i - 1] elseif num[op or 0] and t[i + 2] then i = i + 3 return num[op](tonumber(t[i - 3]) or 0, tonumber(t[i - 1]) or 0) end
    if un[t[i] or 0] and t[i + 1] then i = i + 2 return un[t[i - 2]](t[i - 1]) and true or false end i = i + 1 return (t[i - 1] or '') ~= ''
  end
  local function andx() local v = prim() while t[i] == '-a' do i = i + 1 local w = prim() v = v and w end return v end
  function orx() local v = andx() while t[i] == '-o' do i = i + 1 local w = andx() v = v or w end return v end
  return orx() and 0 or 1
end C['['] = C.test
C.sleep = function(_, a) local s = 0 for k = 2, #a do local n, u = a[k]:match('^([%d%.]+)([smhd]?)$') s = s + (tonumber(n) or 0) * (({ m = 60, h = 3600, d = 86400 })[u] or 1) end s = s * 1000 local l = left() if l and s >= l then sys.msleep(math.max(0, l)) tick() end sys.msleep(s) end
C.cat = function(_, a, input, out, err) local _, f = opts(a) return each_input('cat', f, input, err, out) end
C.ls = function(_, argv, _, out, err)
  local f, a = opts(argv) local code = 0 if #a == 0 then a[1] = '.' end
  local function line(p, name) if not f.l then return out(name .. '\n') end local s = sattr(p) if not s then return end
    local k = ({ directory = 'd', link = 'l', socket = 's', ['named pipe'] = 'p', ['char device'] = 'c', ['block device'] = 'b' })[s.mode] or '-'
    out(('%s%s %3d %5d %5d %9d %s %s%s\n'):format(k, s.permissions, s.nlink, s.uid, s.gid, s.size, os.date('%b %e %H:%M', s.modification), name, s.target and ' -> ' .. s.target or '')) end
  local function show(d, head) if head then out(d .. ':\n') end local l = {} for n in lfs.dir(d) do if f.a or (f.A and n ~= '.' and n ~= '..') or n:sub(1, 1) ~= '.' then l[#l + 1] = n end end
    if f.t then local m = {} for _, n in ipairs(l) do m[n] = sattr(d .. '/' .. n, 'modification') or 0 end table.sort(l, function(x, y) if m[x] == m[y] then return x < y end return m[x] > m[y] end) else table.sort(l) end
    if f.r then for i = 1, #l // 2 do l[i], l[#l + 1 - i] = l[#l + 1 - i], l[i] end end for _, n in ipairs(l) do line(d .. '/' .. n, n) end
    if f.R then for _, n in ipairs(l) do local p = d .. '/' .. n if n ~= '.' and n ~= '..' and sattr(p, 'mode') == 'directory' then out('\n') show(p, true) end end end end
  local dirs = {} for _, p in ipairs(a) do local m = attr(p, 'mode') or sattr(p, 'mode') if not m then err('ls: ' .. p .. ': No such file or directory\n') code = 1 elseif m == 'directory' and not f.d then dirs[#dirs + 1] = p else line(p, p) end end
  for i, d in ipairs(dirs) do if i > 1 then out('\n') end local ok, e = pcall(show, d, #a > 1 or f.R) if not ok then err('ls: ' .. d .. ': ' .. why(e) .. '\n') code = 1 end end return code
end
C.mkdir = function(_, argv, _, _, err) local f, a = opts(argv, { m = true }) local code = 0 for _, p in ipairs(a) do local ok, e if f.p then ok, e = file.mkdir_p(p) else ok, e = lfs.mkdir(p) end if ok and f.m then sys.lchmod(p, tonumber(f.m, 8)) end if not ok then err('mkdir: ' .. p .. ': ' .. why(e) .. '\n') code = 1 end end return code end
C.rmdir = function(_, argv, _, _, err) local _, a = opts(argv) local code = 0 for _, p in ipairs(a) do local ok, e = lfs.rmdir(p) if not ok then err('rmdir: ' .. p .. ': ' .. e .. '\n') code = 1 end end return code end
C.rm = function(_, argv, _, _, err) local f, a = opts(argv) local code = 0 for _, p in ipairs(a) do local m = p ~= '' and sattr(p, 'mode') local bad
    if not m then if not f.f or p == '' then bad = 'No such file or directory' end elseif m == 'directory' and not (f.r or f.R) then bad = 'is a directory' else local ok, e = file.remove(p) if not ok then bad = why(e) end end
    if bad then err('rm: ' .. p .. ': ' .. bad .. '\n') code = 1 end end return code end
local function copier(name, act) return function(_, argv, _, _, err)
  local f, a = opts(argv) local code, dst = 0, a[#a] if #a < 2 then err(name .. ': missing file operand\n') return 1 end a[#a] = nil local into = attr(dst, 'mode') == 'directory'
  if #a > 1 and not into then err(name .. ': ' .. dst .. ' is not a directory\n') return 1 end
  for _, p in ipairs(a) do local m = sattr(p, 'mode') local to = into and dst:gsub('(.)/+$', '%1') .. '/' .. file.name(p) or dst local ok, e
    if not m then e = 'No such file or directory' elseif name == 'cp' and m == 'directory' and not (f.r or f.R or f.a) then e = 'is a directory (not copied)'
    elseif f.n and sattr(to, 'mode') then ok = true elseif sattr(to, 'mode') == 'directory' and m == 'directory' and name == 'cp' then ok, e = act(p, to, 'om') else ok, e = act(p, to, sattr(to, 'mode') and 'o' or nil) end
    if not ok then err(name .. ': ' .. p .. ': ' .. why(e) .. '\n') code = 1 end end return code end end
C.cp, C.mv = copier('cp', function(...) return file.copy(...) end), copier('mv', function(...) return file.move(...) end)
C.ln = function(_, argv, _, _, err) local f, a = opts(argv) local from, to = a[1], a[2] or a[1] and file.name(a[1]) if not from then err('ln: missing file operand\n') return 1 end if attr(to, 'mode') == 'directory' and not f.n then to = to .. '/' .. file.name(from) end if f.f and sattr(to, 'mode') and sattr(to, 'mode') ~= 'directory' then os.remove(to) end local ok, e = lfs.link(from, to, f.s == true) if not ok then err('ln: ' .. to .. ': ' .. e .. '\n') return 1 end end
C.touch = function(_, argv, _, _, err) local _, a = opts(argv) local code = 0 for _, p in ipairs(a) do local ok, e if attr(p, 'mode') then ok, e = lfs.touch(p) else local h h, e = io.open(p, 'ab') ok = h if h then h:close() end end if not ok then err('touch: ' .. tostring(e) .. '\n') code = 1 end end return code end
C.chmod = function(_, argv, _, _, err)
  local a, rec = {}, false for k = 2, #argv do if argv[k] == '-R' then rec = true else a[#a + 1] = argv[k] end end local spec, code = table.remove(a, 1), 0
  local function mode(p) local n = spec and spec:match('^[0-7]+$') and tonumber(spec, 8) if n then return n end local m = N.str_mode(attr(p, 'permissions') or '---------')
    for who, op, what in (spec or ''):gmatch('([ugoa]*)([%+%-=])([rwxX]*)') do if who == '' then who = 'a' end local bits = 0 for i, c in ipairs { 'r', 'w', 'x' } do if what:find(c) then bits = bits | (4 >> (i - 1)) end end
      for s, sh in next, { u = 6, g = 3, o = 0 } do if who:find(s) or who:find('a') then local b = bits << sh if op == '+' then m = m | b elseif op == '-' then m = m & ~b else m = m & ~(7 << sh) | b end end end end return m end
  local function go(p) local ok, e = sys.lchmod(p, mode(p)) if not ok then err('chmod: ' .. p .. ': ' .. tostring(e or 'failed') .. '\n') code = 1 end if rec and sattr(p, 'mode') == 'directory' then for n in lfs.dir(p) do if n ~= '.' and n ~= '..' then go(p .. '/' .. n) end end end end
  for _, p in ipairs(a) do if not sattr(p, 'mode') then err('chmod: ' .. p .. ': No such file or directory\n') code = 1 elseif rec and spec and spec:match('^[0-7]+$') then local ok, e = sys.lchmod_r(p, tonumber(spec, 8)) if not ok then err('chmod: ' .. tostring(e) .. '\n') code = 1 end else go(p) end end return code
end
C.chown = function(_, argv, _, _, err) local f, a = opts(argv) local who, code = table.remove(a, 1), 0 local u, g = (who or ''):match('^([^:%.]*)[:%.]?(.*)$') local ids = { root = 0, mobile = 501, wheel = 0, [''] = -1 } u, g = ids[u] or tonumber(u), ids[g] or tonumber(g)
  if not u or not g then err('chown: ' .. tostring(who) .. ': illegal owner\n') return 1 end for _, p in ipairs(a) do local ok, e if f.R then ok, e = sys.lchown_r(p, u, g) else ok, e = sys.lchown(p, u, g) end if not ok then err('chown: ' .. p .. ': ' .. tostring(e or 'failed') .. '\n') code = 1 end end return code end
local function ends(name, last) C[name] = function(_, argv, input, out, err) local f, a = opts(argv, { n = true, c = true, num = 'n' }) local n = tonumber((tostring(f.n or 10):gsub('^%-', ''))) or 10
  return each_input(name, a, input, err, function(s) if f.c then local c = tonumber(f.c) or 0 return out(last and (c > 0 and s:sub(-c) or '') or s:sub(1, c)) end local l = lines(s) local i, j = 1, math.min(n, #l) if last then i, j = math.max(#l - n + 1, 1), #l end if tostring(f.n):sub(1, 1) == '+' and last then i = tonumber(f.n) end for k = i, j do out(l[k] .. '\n') end end) end end ends('head', false) ends('tail', true)
C.wc = function(_, argv, input, out, err) local f, a = opts(argv) if not (f.l or f.w or f.c or f.m) then f.l, f.w, f.c = true, true, true end return each_input('wc', a, input, err, function(s, p) local o = '' if f.l then o = o .. ('%8d'):format(select(2, s:gsub('\n', ''))) end if f.w then o = o .. ('%8d'):format(select(2, s:gsub('%S+', ''))) end if f.c or f.m then o = o .. ('%8d'):format(#s) end out(o .. (p and ' ' .. p or '') .. '\n') end) end
-- grep understands plain text, . * + ? [ ] ^ $ and \-escapes; no groups or alternatives.
C.grep = function(_, argv, input, out, err)
  local f, a = opts(argv, { e = true, m = true }) local pat = f.e or table.remove(a, 1) if not pat then err('grep: no pattern\n') return 2 end
  if not f.F and pat:find('[%(%)|{}]') and (f.E or pat:find('\\[%(|{]')) then err('grep: groups and alternatives are not supported\n') return 2 end
  local m = f.F and pat:gsub('%W', '%%%0') or pat:gsub('%%', '%%%%'):gsub('%-', '%%-'):gsub('\\(.)', '%%%1') if not f.F and not f.E then m = m:gsub('[%+%?]', '%%%0') end if f.i then m = m:lower() end
  local hit, code = false, nil
  code = each_input('grep', a, input, err, function(s, p) local c = 0 for i, l in ipairs(lines(s)) do local ok = (f.i and l:lower() or l):find(m) and true or false if f.w and ok then ok = (' ' .. (f.i and l:lower() or l) .. ' '):find('%f[%w_]' .. m .. '%f[^%w_]') and true end if ok ~= (f.v == true) then hit = true c = c + 1 if not (f.c or f.q or f.l) then out((#a > 1 and not f.h and p .. ':' or '') .. (f.n and i .. ':' or '') .. l .. '\n') end end end
    if f.c then out((#a > 1 and p .. ':' or '') .. c .. '\n') elseif f.l and c > 0 then out((p or '(standard input)') .. '\n') end end)
  return code ~= 0 and 2 or hit and 0 or 1
end C.egrep = function(st, a, ...) table.insert(a, 2, '-E') return C.grep(st, a, ...) end C.fgrep = function(st, a, ...) table.insert(a, 2, '-F') return C.grep(st, a, ...) end
C.sort = function(_, argv, input, out, err) local f, a = opts(argv, { k = true, t = true }) local all = {} local code = each_input('sort', a, input, err, function(s) for _, l in ipairs(lines(s)) do all[#all + 1] = l end end)
  table.sort(all, f.n and function(x, y) local p, q = tonumber(x:match('^%s*(%-?[%d%.]+)')) or 0, tonumber(y:match('^%s*(%-?[%d%.]+)')) or 0 if p == q then return x < y end return p < q end or nil)
  if f.r then for i = 1, #all // 2 do all[i], all[#all + 1 - i] = all[#all + 1 - i], all[i] end end local prev for _, l in ipairs(all) do if not (f.u and l == prev) then out(l .. '\n') end prev = l end return code end
C.uniq = function(_, argv, input, out, err) local f, a = opts(argv) return each_input('uniq', a, input, err, function(s) local prev, n local function put() if prev then out((f.c and ('%4d '):format(n) or '') .. prev .. '\n') end end for _, l in ipairs(lines(s)) do if l == prev then n = n + 1 else put() prev, n = l, 1 end end put() end) end
C.tee = function(_, argv, input, out, err) local f, a = opts(argv) out(input) local code = 0 for _, p in ipairs(a) do local ok, e = (f.a and file.appends or file.writes)(p, input) if not ok then err('tee: ' .. tostring(e) .. '\n') code = 1 end end return code end
C.seq = function(_, a, _, out) local x, y, z = tonumber(a[2]), tonumber(a[3]), tonumber(a[4]) local from, step, to = 1, 1, x if z then from, step, to = x, y, z elseif y then from, to = x, y end for i = from or 1, to or 0, step ~= 0 and step or 1 do out(('%g\n'):format(i)) end end
C.basename = function(_, a, _, out) local n = file.name(a[2] or '') if a[3] and n ~= a[3] and n:sub(-#a[3]) == a[3] then n = n:sub(1, -#a[3] - 1) end out(n .. '\n') end C.dirname = function(_, a, _, out) out(file.dir(a[2] or '') .. '\n') end
C.date = function(_, a, _, out) local u, f = false, nil for k = 2, #a do if a[k] == '-u' then u = true elseif a[k]:sub(1, 1) == '+' then f = a[k]:sub(2) end end local ok, s = pcall(os.date, (u and '!' or '') .. (f or '%a %b %e %H:%M:%S %Z %Y')) if not ok then return 1 end out(s .. '\n') end
C.find = function(_, argv, _, out, err)
  local a, k, name, ty, depth, ci, del = {}, 2, nil, nil, nil, false, false while argv[k] and argv[k]:sub(1, 1) ~= '-' do a[#a + 1] = argv[k] k = k + 1 end
  while argv[k] do local o = argv[k] if o == '-name' or o == '-iname' then ci = o == '-iname' name = argv[k + 1] or '' k = k + 1 elseif o == '-type' then ty = argv[k + 1] k = k + 1 elseif o == '-maxdepth' then depth = tonumber(argv[k + 1]) k = k + 1 elseif o == '-delete' then del = true elseif o ~= '-print' then err('find: ' .. o .. ': unknown primary or operator\n') return 1 end k = k + 1 end
  local m = name and to_pattern(ci and name:lower() or name) local code = 0
  local function go(p, d) tick() local mode = sattr(p, 'mode') if not mode then err('find: ' .. p .. ': No such file or directory\n') code = 1 return end
    local n = file.name(p) local ok = (not m or (ci and n:lower() or n):match(m)) and (not ty or ({ f = 'file', d = 'directory', l = 'link' })[ty] == mode) if ok and not del then out(p .. '\n') end
    if mode == 'directory' and (not depth or d < depth) then local good, it, obj = pcall(lfs.dir, p) if good then local l = {} for x in it, obj do if x ~= '.' and x ~= '..' then l[#l + 1] = x end end table.sort(l) for _, x in ipairs(l) do go(p:gsub('(.)/$', '%1') .. '/' .. x, d + 1) end end end
    if ok and del and d > 0 then local done, e = os.remove(p) if not done then err('find: ' .. tostring(e) .. '\n') code = 1 end end end
  for _, p in ipairs(#a > 0 and a or { '.' }) do go(p, 0) end return code
end
C.which = function(_, a, _, out) local code = 0 for k = 2, #a do local p = N.which(a[k]) if C[a[k]] then out(a[k] .. ': shell built-in command\n') elseif p then out(p .. '\n') else code = 1 end end return code end C.command = function(st, a, i, o, e) if a[2] == '-v' then return C.which(st, { 'which', a[3] }, i, function(s) o(a[3] .. '\n') end, e) end table.remove(a, 1) local f = C[a[1]] if f then return f(st, a, i, o, e) end return external(st, a, i, o, e) end
C.uname = function(_, argv, _, out) local f = opts(argv) local u = sys.utsname() local t = {} local function add(k, v) if f[k] or f.a then t[#t + 1] = v end end if not next(f) then f.s = true end add('s', u.sysname) add('n', u.nodename) add('r', u.release) add('v', u.version) add('m', u.machine) out(table.concat(t, ' ') .. '\n') end
C.id = function(_, argv, _, out) local f = opts(argv) local u = N.shell_uid() local g = u == 0 and 0 or N.getegid() if f.u then out(u .. '\n') elseif f.g then out(g .. '\n') else out(('uid=%d gid=%d\n'):format(u, g)) end end
C.whoami = function(_, _, _, out) out(({ [0] = 'root', [501] = 'mobile' })[N.shell_uid()] or tostring(N.shell_uid())) out('\n') end C.hostname = function(_, _, _, out) out(sys.utsname().nodename .. '\n') end C.sync = function() end
for _, h in ipairs { 'md5', 'sha1', 'sha256' } do C[h == 'md5' and 'md5sum' or h .. 'sum'] = function(_, argv, input, out, err) local _, a = opts(argv) return each_input(h, a, input, err, function(s, p) out(utils[h](s) .. '  ' .. (p or '-') .. '\n') end) end end
local function signal(a)                                                 -- "-9", "-KILL", "-s KILL" in front; what follows are targets, also negative ones (process groups)
  local n = a[2] and a[2]:match('^%-(.+)$') if not n then return 15 end table.remove(a, 2) if n == 's' then n = table.remove(a, 2) or '' end
  return tonumber(n) or ({ KILL = 9, TERM = 15, HUP = 1, INT = 2, STOP = 17, CONT = 19 })[n:gsub('^SIG', '')] or 15
end
C.kill = function(_, a, _, _, err) local s, code = signal(a), 0 for k = 2, #a do local p = math.tointeger(tonumber(a[k])) local ok, e if not p then e = 'illegal process id' else ok, e = sys.kill(p, s) end if not ok then err('kill: ' .. a[k] .. ': ' .. tostring(e) .. '\n') code = 1 end end return code end
C.killall = function(_, a, _, _, err) local s = signal(a) if #a < 2 then err('killall: no process name given\n') return 1 end local ok, e = sys.killall(s, table.unpack(a, 2)) if not ok then err('killall: ' .. tostring(e) .. '\n') return 1 end end
C.ps = function(_, _, _, out, err) local l, e = app.all_procs() if not l then err('ps: ' .. tostring(e) .. '\n') return 1 end out('  PID CMD\n') for _, p in ipairs(l) do out(('%5d %s\n'):format(p.pid, p.name)) end end
C.uiopen = function(_, a, _, _, err) if not a[2] then err('usage: uiopen URL\n') return 1 end local ok, e = app.open_url(a[2]) if ok == false or ok == nil then err('uiopen: ' .. tostring(e) .. '\n') return 1 end end
C.open = function(_, a, _, _, err) if not a[2] then err('usage: open BUNDLE_ID\n') return 1 end local ok, e = app.run(a[2]) if ok == false or ok == nil or (type(ok) == 'number' and ok ~= 0) then err('open: ' .. tostring(e or 'failed') .. '\n') return 1 end end
C.uicache = function(_, _, _, _, err) local ok, e = P.root('package', { ['do'] = 'refresh' }) if ok then return 0 end err('uicache: ' .. e .. '\n') return 1 end      -- by TrollStore, which registers its applications again; SpringBoard restarts
C.unzip = function(_, argv, _, _, err) local f, a = opts(argv, { d = true, P = true }) local ok, e = file.unzip(a[1] or '', f.d or '.', f.P) if not ok then err('unzip: ' .. tostring(e) .. '\n') return 1 end end
C.sh = function(st, a, input, out, err) local k = 2 while a[k] and a[k]:match('^%-') and a[k] ~= '-c' do k = k + 1 end local text if a[k] == '-c' then text = a[k + 1] elseif a[k] then text = file.reads(a[k]) else text = input end if not text then err('sh: ' .. tostring(a[k]) .. ': No such file or directory\n') return 127 end
  local ok, code, o, e = pcall(S.run, text, a[k] and input or '') if not ok then if type(code) == 'table' and code.late then out(code.out or '') err(code.err or '') code.out, code.err = nil, nil end error(code, 0) end
  out(o) err(e) return code end C.bash = C.sh
-- timeout [-s signal] [-k time] time command…: 124 when the time was over. What the command has written until then stays.
C.timeout = function(st, a, input, out, err)
  local k = 2
  while a[k] and a[k]:match('^%-.') do
    local o = a[k] k = k + 1 if o == '--' then break end
    if o == '-s' or o == '-k' or o == '--signal' or o == '--kill-after' then k = k + 1
    elseif not (o:match('^%-[skfv]') or o:match('^%-%-signal=') or o:match('^%-%-kill%-after=') or o == '--foreground' or o == '--preserve-status' or o == '--verbose') then err("timeout: unrecognized option '" .. o .. "'\n") return 125 end
  end
  if not a[k] or not a[k + 1] then err('timeout: missing operand\n') return 125 end
  local n, u = a[k]:match('^([%d%.]+)([smhd]?)$') n = tonumber(n) if not n then err("timeout: invalid time interval '" .. a[k] .. "'\n") return 125 end
  local me = coroutine.running() local old, mine = limits[me], n > 0 and N.mach_ms() + n * (({ m = 60, h = 3600, d = 86400 })[u] or 1) * 1000 or nil      -- 0 = no limit
  if mine and (not old or mine < old) then limits[me] = mine end
  local done, code = pcall(call, st, { table.unpack(a, k + 1) }, input, out, err) limits[me] = old
  if done then return code end if type(code) == 'table' and code.late and not (old and N.mach_ms() >= old) then return 124 end error(code, 0)
end
local function before(valued) return function(st, a, input, out, err) local k = 2 while a[k] and a[k]:match('^%-.') do k = k + (valued[a[k]] and 2 or 1) end if not a[k] then return 0 end return call(st, { table.unpack(a, k) }, input, out, err) end end
C.nohup, C.nice, C.sudo, C.ionice = before {}, before { ['-n'] = 1 }, before { ['-u'] = 1, ['-g'] = 1 }, before { ['-c'] = 1, ['-n'] = 1 }        -- the shell has the rights of root already
C.time = function(st, a, input, out, err) local t = N.mach_ms() local code = a[2] and call(st, { table.unpack(a, 2) }, input, out, err) or 0 t = (N.mach_ms() - t) / 1000 err(('\nreal\t%dm%.3fs\n'):format(t // 60, t % 60)) return code end
local environment = C.env C.env = function(st, a, input, out, err)       -- env [NAME=value…] [command…]
  local k, set = 2, {} while a[k] and (a[k]:match('^[%a_][%w_]*=') or a[k] == '-i') do local n, v = a[k]:match('^([^=]*)=(.*)$') if n then set[#set + 1] = { n, st.var[n] } st.var[n] = v end k = k + 1 end
  local ok, code = pcall(a[k] and call or environment, st, a[k] and { table.unpack(a, k) } or a, input, out, err)
  if not a[k] then for _, x in ipairs(set) do out(x[1] .. '=' .. st.var[x[1]] .. '\n') end end for _, x in ipairs(set) do st.var[x[1]] = x[2] end if not ok then error(code, 0) end return code or 0
end
C.xargs = function(st, argv, input, out, err)                            -- -n -I -0 -d -r; without input nothing is run, as on iOS
  local f, k = {}, 2 while argv[k] and argv[k]:match('^%-.') do local c, v = argv[k]:match('^%-([nIdLPs])(.*)$') if c then if v == '' then k = k + 1 v = argv[k] end f[c] = v else f[argv[k]:sub(2)] = true end k = k + 1 end
  local cmd, items, bad = { table.unpack(argv, k) }, {}, 0 if #cmd == 0 then cmd[1] = 'echo' end
  local cut = f['0'] and '\0' or f.d and (({ ['\\n'] = '\n', ['\\t'] = '\t', ['\\0'] = '\0' })[f.d] or f.d:sub(1, 1)) or f.I and '\n'
  if cut then for w in (input .. (input:sub(-1) == cut and '' or cut)):gmatch('(.-)' .. cut:gsub('[%p%z]', '%%%0')) do if w ~= '' then items[#items + 1] = f.I and w:gsub('^%s+', '') or w end end
  else local w, open = nil, nil for i = 1, #input + 1 do local c = input:sub(i, i) if open then if c == open then open = nil else w = w .. c end elseif c == '"' or c == "'" then open, w = c, w or '' elseif c == '' or c:find('%s') then if w then items[#items + 1] = w w = nil end else w = (w or '') .. c end end end
  local step = f.I and 1 or tonumber(f.n or f.L) or 5000
  for i = 1, #items, step do
    local a = {} if f.I then for j, w in ipairs(cmd) do a[j] = w:gsub(f.I:gsub('%p', '%%%0'), (items[i]:gsub('%%', '%%%%'))) end else for j, w in ipairs(cmd) do a[j] = w end for j = i, math.min(#items, i + step - 1) do a[#a + 1] = items[j] end end
    local code = call(st, a, '', out, err) if code ~= 0 then bad = code == 127 and 127 or 123 end
  end
  return bad
end
return S

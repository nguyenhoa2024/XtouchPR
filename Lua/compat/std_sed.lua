-- std_sed.lua: sed for the built-in shell, after GNU sed 4.8: all commands but e, addresses, texts of mistakes with their places, exit codes.
local C, N, _, _, _, tick, _, L = ...
local sub, find, byte, match, char, gsub, gmatch, concat = string.sub, string.find, string.byte, string.match, string.char, string.gsub, string.gmatch, table.concat
local attr = lfs.attributes
local CONTROL = { a = '\a', f = '\f', v = '\v', t = '\t', r = '\r' }

-- ---------- the script ----------
-- \a \f \v \t \r \cX \dNNN \oNNN \xHH -> the character. kind: 'regex', 'new' (right side of s: & and \ stay plain), 'text'
local function unescape(s, kind)
  if not find(s, '\\', 1, true) then return s end
  local t, i = {}, 1
  while true do
    local e = find(s, '\\', i, true)
    if not e or e == #s then t[#t + 1] = sub(s, i) break end
    t[#t + 1] = sub(s, i, e - 1)
    local c, v, n = sub(s, e + 1, e + 1), nil, 2
    if CONTROL[c] then v = CONTROL[c]
    elseif c == 'c' and e + 2 <= #s then v = char(byte(sub(s, e + 2, e + 2):upper()) ~ 64) n = 3
    else
      local d = c == 'd' and match(s, '^%d%d?%d?', e + 2) or c == 'o' and match(s, '^[0-7][0-7]?[0-7]?', e + 2) or c == 'x' and match(s, '^%x%x?', e + 2)
      if d then v = char(tonumber(d, c == 'd' and 10 or c == 'o' and 8 or 16) & 255) n = 2 + #d if kind == 'new' and (v == '&' or v == '\\') then v = '\\' .. v end end
    end
    t[#t + 1] = v or sub(s, e, e + 1)
    i = e + n
  end
  return concat(t)
end
local function parse(chunks, o)                                          -- chunks: {text=, name= of a file} -> list of commands
  local ops, labels, jumps, blocks = {}, {}, {}, {}
  local s, i, chunk = nil, 1, 0
  local function stop(msg) error({ sed = msg }, 0) end
  local function bad(msg, at)
    local c = chunks[chunk]
    if c.name then
      local _, n = gsub(sub(s, 1, i - 1), '\n', '')
      if byte(s, i - 1) == 10 then n = n - 1 end
      stop('file ' .. c.name .. ' line ' .. n + 1 .. ': ' .. msg)
    end
    stop('-e expression #' .. c.number .. ', char ' .. (at or i - 1) .. ': ' .. msg)
  end
  local function get() local c = sub(s, i, i) if c ~= '' then i = i + 1 end return c end
  local function back(c) if c ~= '' then i = i - 1 end end
  local function solid() local c repeat c = get() until c ~= ' ' and c ~= '\t' and c ~= '\r' and c ~= '\v' and c ~= '\f' return c end      -- the next character that is no blank
  local function integer(c) local n = match(s, '^%d*', i) i = i + #n return tonumber(c .. n) or 0 end
  local function finish() local c = solid() if c == '}' or c == '#' then back(c) elseif c ~= '' and c ~= '\n' and c ~= ';' then bad('extra characters after command') end end
  local function part(d, regex)                                          -- up to the delimiter; "\d" is d, "\n" a newline
    local t = {}
    while true do
      local c = get()
      if c == '' or c == '\n' then back(c) return end
      if c == d then return concat(t) end
      if c == '[' and regex then                                         -- the delimiter means nothing between [ and ]
        local e = match(s, '^%^?%]?()', i)
        while true do
          local x = sub(s, e, e)
          if x == '' or x == '\n' then i = e return end
          e = e + 1
          if x == ']' then break end
          if x == '[' then local z = match(s, '^([:.=]).-%1%]()', e) and select(2, match(s, '^([:.=]).-%1%]()', e)) if z then e = z end end
        end
        t[#t + 1] = c c = gsub(sub(s, i, e - 1), '\\n', '\n') i = e
      elseif c == '\\' then
        c = get()
        if c == '' then return end
        if c == 'n' and regex then c = '\n' elseif c ~= '\n' and (c ~= d or not regex and c == '&') then t[#t + 1] = '\\' end
      end
      t[#t + 1] = c
    end
  end
  local function regex(text, icase, multi, need)
    if text == '' then if icase or multi then bad('cannot specify modifiers on empty regexp') end return false end
    local re, e = N.shell_regex(unescape(text, 'regex'), o.E, icase, multi and not o.z)
    if not re then if find(e, '^character class') then stop(e) end bad(e) end
    if need and need > e then bad('invalid reference \\' .. need .. " on `s' command's RHS") end
    return re
  end
  local function address(c)
    if c == '/' or c == '\\' then
      if c == '\\' then c = get() end
      local text = c ~= '' and part(c, true) if not text then bad('unterminated address regex') end
      local icase, multi
      while true do
        c = solid()
        if c == 'I' and not o.posix then icase = true elseif c == 'M' and not o.posix then multi = true else back(c) return { re = regex(text, icase, multi) } end
      end
    elseif find(c, '^%d') then
      local a = { n = integer(c) }
      c = solid()
      if c == '~' and not o.posix then local d = solid() if find(d, '^%d') then a.step = integer(d) else back(d) a.step = 0 end if a.step == 0 then a.step = nil end else back(c) end
      return a
    elseif (c == '+' or c == '~') and not o.posix then
      local d = solid() if not find(d, '^%d') then back(d) d = '0' end
      return { kind = c, n = integer(d) }
    elseif c == '$' then return { last = true } end
  end
  local function filename()
    local c = solid() back(c)
    local name = match(s, '^[^\n]*', i) i = i + #name if sub(s, i, i) == '\n' then i = i + 1 end
    if name == '' then bad('missing filename in r/R/w/W commands') end
    return name
  end
  local function label(stop_at) local c = solid() back(c) local l = match(s, stop_at, i) i = i + #l return l end
  local pending                                                          -- a, i, c at the end of an -e behind a "\": the text is in the next one
  local function text(op, t)
    t = t or {}
    local ended = false
    while true do
      local c = get()
      if c == '' then break elseif c == '\n' then ended = true break end
      if c == '\\' then
        c = get()
        if c == '' then if chunks[chunk + 1] then t[#t + 1] = '\n' pending = { op, t } return end break end
        if CONTROL[c] then c = CONTROL[c] elseif c == 'n' then c = '\n'
        elseif find(c, '^[cdox]') then
          local e = match(s, '^c.', i - 1) or match(s, '^d%d%d?%d?', i - 1) or match(s, '^o[0-7][0-7]?[0-7]?', i - 1) or match(s, '^x%x%x?', i - 1)
          if e then i = i - 1 + #e c = unescape('\\' .. e, 'text') end
        end
      end
      t[#t + 1] = c
    end
    op.text = (ended or #t > 0) and concat(t) .. '\n' or ''
  end
  local function replacement(r)                                          -- -> tokens: text | number (group) | {case}, highest group
    local t, max, j = {}, 0, 1
    r = unescape(r, 'new')
    while j <= #r do
      local plain = match(r, '^[^&\\]+', j)
      if plain then t[#t + 1] = plain j = j + #plain
      elseif byte(r, j) == 38 then t[#t + 1] = 0 j = j + 1
      else
        local c = sub(r, j + 1, j + 1) j = j + 2
        if find(c, '^%d') then t[#t + 1] = tonumber(c) if t[#t] > max then max = t[#t] end
        elseif find(c, '^[LUElu]') and not o.posix then t[#t + 1] = { c }
        else t[#t + 1] = c == 'n' and '\n' or c == '' and '\\' or c end
      end
    end
    return t, max
  end
  for number, c in ipairs(chunks) do
    s, i, chunk = c.text, 1, number
    if pending then local p = pending pending = nil text(p[1], p[2]) end
    while true do
      local ch repeat ch = get() until ch ~= ';' and not find(ch, '^%s')
      if ch == '' then break end
      local op = {}
      local a = address(ch)
      if a then
        if a.kind then bad('invalid usage of +N or ~N as first address') end
        op.a = a ch = solid()
        if ch == ',' then op.b = address(solid()) if not op.b then bad("unexpected `,'") end ch = solid() end
        if a.n == 0 and not a.step and not (op.b and op.b.re ~= nil and not o.posix) then bad('invalid usage of line address 0') end
      end
      if ch == '!' then op.neg = true ch = solid() if ch == '!' then bad("multiple `!'s") end end
      op.c = ch
      if ch == '#' then
        if op.a then bad("comments don't accept any addresses") end
        local rest = match(s, '^[^\n]*', i) if number == 1 and i == 2 and byte(rest) == 110 then o.n = true end        -- "#n", whatever comes behind it
        i = i + #rest op = nil
      elseif ch == ':' then
        if op.a then bad(": doesn't want any addresses") end
        local l = label('^[^\n;%s}]*') if l == '' then bad('":" lacks a label') end
        labels[l] = #ops + 1 op = nil
        local d = solid() if d ~= '' and d ~= '\n' and d ~= ';' then back(d) end
      elseif ch == '{' then blocks[#blocks + 1] = op
      elseif ch == '}' then
        local b = table.remove(blocks) if not b then bad("unexpected `}'") end
        if op.a then bad("} doesn't want any addresses") end
        finish() b.skip = #ops + 1 op = nil
      elseif ch == 'a' or ch == 'i' or ch == 'c' then
        local d = solid()
        if d == '' then bad("expected \\ after `a', `c' or `i'") end
        if d == '\\' then
          d = get()
          if d == '' then if chunks[number + 1] then pending = { op, {} } else op.text = '' end
          else if d ~= '\n' then back(d) end text(op) end                -- "a\  text" keeps its blanks
        else
          if o.posix or d == '\n' then bad("expected \\ after `a', `c' or `i'") end
          back(d) text(op)
        end
      elseif ch == 'b' or ch == 't' or ch == 'T' then
        op.label = label('^[^\n;%s}]*') jumps[#jumps + 1] = op local d = solid() if d == '}' or d == '#' then back(d) elseif d ~= '' and d ~= '\n' and d ~= ';' then bad('extra characters after command') end
      elseif ch == 'q' or ch == 'Q' or ch == 'l' or ch == 'L' then
        if op.b and (ch == 'q' or ch == 'Q') then bad('command only uses one address') end
        local d = solid() if find(d, '^%d') then op.n = integer(d) else back(d) end
        finish()
      elseif ch ~= '' and find('=dDFgGhHnNpPzx', ch, 1, true) then finish()
      elseif ch == 'r' then op.path = filename()
      elseif ch == 'R' then op.path = filename() op.rows = true
      elseif ch == 'w' or ch == 'W' then op.path = filename() op.write = op.path
      elseif ch == 's' then
        local d = get()
        local from = d ~= '' and d ~= '\n' and d ~= '\\' and part(d, true) local to = from and part(d, false)
        if not to then bad("unterminated `s' command") end
        local max op.tokens, max = replacement(to)
        local icase, multi
        while true do
          d = get()
          if d == 'i' or d == 'I' then icase = true elseif d == 'm' or d == 'M' then multi = true
          elseif d == 'e' then stop('the flag e is not available in this shell')
          elseif d == 'p' then if op.print then bad("multiple `p' options to `s' command") end op.print = true
          elseif d == 'g' then if op.global then bad("multiple `g' options to `s' command") end op.global = true
          elseif d == 'w' then op.write = filename() break
          elseif find(d, '^%d') then if op.count then bad("multiple number options to `s' command") end op.count = integer(d) if op.count == 0 then bad("number option to `s' command may not be zero") end
          elseif d == '}' or d == '#' then back(d) break
          elseif d == '' or d == '\n' or d == ';' then break
          elseif d == ' ' or d == '\t' then local e = solid() if e == '' or e == '\n' or e == ';' then break elseif e == '}' or e == '#' then back(e) break end back(e)
          else bad("unknown option to `s'") end
        end
        op.re = regex(from, icase, multi, max)
      elseif ch == 'y' then
        local d = get()
        local from = d ~= '' and part(d, false) local to = from and part(d, false)
        if not to then bad("unterminated `y' command") end
        local function letters(x) x = unescape(x, 'text') local t, j = {}, 1 while j <= #x do local v = sub(x, j, j) if v == '\\' and j < #x then local w = sub(x, j + 1, j + 1) if w == '\\' then j = j + 1 elseif w == 'n' then v = '\n' j = j + 1 elseif w == d then v = w j = j + 1 end end t[#t + 1] = v j = j + 1 end return t end
        local x, y = letters(from), letters(to)
        if #x ~= #y then bad("strings for `y' command are different lengths") end
        op.map = {} for j, v in ipairs(x) do if not op.map[v] then op.map[v] = y[j] end end
        finish()
      elseif ch == 'v' then label('^[^\n;]*') op = nil
      elseif ch == 'e' then stop('the command e is not available in this shell')
      elseif ch == '' or ch == '\n' then if ch == '\n' then i = i - 1 end bad('missing command')
      else bad("unknown command: `" .. ch .. "'") end
      if op then ops[#ops + 1] = op end
    end
  end
  if blocks[1] then i = 1 chunk = #chunks s = '' bad("unmatched `{'", 0) end
  for _, op in ipairs(jumps) do
    if op.label == '' then op.to = #ops + 1 else op.to = labels[op.label] if not op.to then stop("can't find label for jump to `" .. op.label .. "'") end end
  end
  return ops
end

-- ---------- running ----------
local function substitute(op, re, line)                                  -- -> new line | nil when nothing was replaced
  local out, n, pos, count, want, last = {}, 0, 1, 0, op.count or 1, nil
  local len, tokens, at = #line, op.tokens, 1
  while at <= len + 1 do
    local m = { re(line, at) }
    local x, y = m[1], m[2]
    if not x then break end
    if y >= x or x ~= last then                                          -- not an empty match right behind another match
      count = count + 1 last = y + 1
      if count >= want then
        n = n + 1 out[n] = sub(line, pos, x - 1)
        local mode, once
        for k = 1, #tokens do
          local v = tokens[k]
          if type(v) == 'table' then
            local c = v[1]
            if c == 'U' then mode = string.upper once = nil elseif c == 'L' then mode = string.lower once = nil elseif c == 'E' then mode, once = nil, nil elseif c == 'u' then once = string.upper else once = string.lower end
          else
            if v == 0 then v = sub(line, x, y) elseif type(v) == 'number' then v = m[2 + v] or '' end
            if v ~= '' then
              if once then local head = once(sub(v, 1, 1)) v = sub(v, 2) v = head .. (mode and mode(v) or v) once = nil elseif mode then v = mode(v) end
              n = n + 1 out[n] = v
            end
          end
        end
        pos = y + 1
        if not op.global then break end
      end
    end
    at = y >= x and y + 1 or x + 1
  end
  if n == 0 then return end
  out[n + 1] = sub(line, pos)
  return concat(out)
end
local function listed(s, width)                                          -- l
  local out, col = {}, 0
  for c in gmatch(s, '.') do
    local b = byte(c)
    local v = c == '\\' and '\\\\' or b >= 32 and b < 127 and c or ({ ['\a'] = '\\a', ['\b'] = '\\b', ['\f'] = '\\f', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t', ['\v'] = '\\v' })[c] or ('\\%03o'):format(b)
    if width > 0 and col + #v > width - 1 then out[#out + 1] = '\\\n' col = 0 end
    out[#out + 1] = v col = col + #v
  end
  return concat(out) .. '$\n'
end
local LONG = { quiet = 'n', silent = 'n', expression = 'e', file = 'f', ['in-place'] = 'i', ['line-length'] = 'l', ['regexp-extended'] = 'E', separate = 's', unbuffered = 'u', ['null-data'] = 'z', ['zero-terminated'] = 'z', posix = 'posix', ['follow-symlinks'] = 'u', binary = 'u', debug = 'u', sandbox = 'u' }
C.sed = function(_, argv, input, out, err)
  local o, files, chunks, k = { l = 70 }, {}, {}, 2
  local function usage(msg) if msg then err('sed: ' .. msg .. '\n') end err('Usage: sed [OPTION]... {script-only-if-no-other-script} [input-file]...\n') return 1 end
  local function whole(name)
    if name == '-' or name == '/dev/stdin' then return type(input) == 'table' and input:all() or input end
    return attr(name, 'mode') ~= 'directory' and file.reads(name)
  end
  local expressions = 0
  local function script(text, name) if name and sub(text, -1) == '\n' then text = sub(text, 1, -2) end if not name then expressions = expressions + 1 end chunks[#chunks + 1] = { text = text, name = name, number = expressions } end
  while argv[k] do
    local v = argv[k]
    k = k + 1
    if v == '--' then for j = k, #argv do files[#files + 1] = argv[j] end break end
    if find(v, '^%-%-') then
      local name, value = match(v, '^%-%-([^=]*)=?(.*)$')
      if name == 'version' then out('sed (built in) 4.8\n') return 0 elseif name == 'help' then usage() return 0 end
      local c = LONG[name]
      if not c then return usage("unrecognized option '" .. v .. "'") end
      if c == 'e' or c == 'f' or c == 'l' then
        if not find(v, '=', 1, true) then value = argv[k] k = k + 1 end
        if not value then return usage("option '--" .. name .. "' requires an argument") end
        if c == 'e' then script(value) elseif c == 'f' then local text = whole(value) if not text then err("sed: couldn't open file " .. value .. ': No such file or directory\n') return 4 end script(text, value) else o.l = math.tointeger(tonumber(value)) or 70 end
      elseif c == 'i' then o.i = true o.s = true if value ~= '' then o.suffix = value end
      else o[c] = true end
    elseif find(v, '^%-.') then
      local j = 2
      while j <= #v do
        local c = sub(v, j, j) j = j + 1
        if c == 'e' or c == 'f' or c == 'l' then
          local value = sub(v, j) if value == '' then value = argv[k] k = k + 1 end
          if not value then return usage("option requires an argument -- '" .. c .. "'") end
          if c == 'e' then script(value)
          elseif c == 'f' then local text = whole(value) if not text then err("sed: couldn't open file " .. value .. ': No such file or directory\n') return 4 end script(text, value)
          else o.l = math.tointeger(tonumber(value)) if not o.l then err('sed: invalid line length: ' .. value .. '\n') return 1 end end
          break
        elseif c == 'i' then o.i = true o.s = true if j <= #v then o.suffix = sub(v, j) end break
        elseif c == 'r' then o.E = true
        elseif find('nEszub', c, 1, true) then o[c] = true
        else return usage("invalid option -- '" .. c .. "'") end
      end
    else files[#files + 1] = v end
  end
  if #chunks == 0 then if not files[1] then return usage() end script(table.remove(files, 1)) end
  local ok, ops = pcall(parse, chunks, o)
  if not ok then if type(ops) == 'table' and ops.sed then err('sed: ' .. ops.sed .. '\n') return find(ops.sed, '^character class') and 4 or 1 end error(ops, 0) end
  if o.i and #files == 0 then err('sed: no input files\n') return 4 end
  if #files == 0 then files[1] = '-' end

  -- An output remembers that its last line had no newline: it is added when something follows.
  local sep = o.z and '\0' or '\n'
  local stdout = { put = out }
  local main = stdout
  local handles <close> = setmetatable({}, { __close = function(t) for _, h in ipairs(t) do h:close() end end })
  local writes, reads = {}, {}
  for _, op in ipairs(ops) do
    if op.write then
      local w = writes[op.write]
      if not w then
        if op.write == '/dev/stdout' then w = 'main' elseif op.write == '/dev/stderr' then w = { put = err }
        elseif op.write == '/dev/null' then w = { put = function() end }
        else
          local h, e = io.open(op.write, 'wb')
          if not h then err("sed: couldn't open file " .. op.write .. ': ' .. gsub(match(tostring(e), '([^:]*)$'), '^%s+', '') .. '\n') return 4 end
          handles[#handles + 1] = h h:setvbuf('no') w = { put = function(t) h:write(t) end }
        end
        writes[op.write] = w
      end
      op.out = w
    end
  end
  local function write(w, text, nl)
    if w == 'main' then w = stdout end
    if w.missing then w.put(sep) w.missing = false end
    w.put(nl and text .. sep or text)
    w.missing = not nl
  end
  local function raw(w, text) if w.missing then w.put(sep) w.missing = false end if text ~= '' then w.put(text) end end

  -- Input: the lines of all files as one stream, or file by file (-s, -i). `ahead` is the next line when it had to be looked at ("$").
  local at, src, status, number, current = 0, nil, 0, 0, '-'
  local ahead
  local hold, holdnl, line, nl = '', true, nil, true                    -- nl: the line had a newline at its end; it goes where the text goes
  local fatal
  local function open_next()                                             -- the next file that can be read -> true
    while files[at + 1] do
      at = at + 1
      local name = files[at]
      if name == '-' and not o.i then src = type(input) == 'table' and input or L.reader(input) current = '-' return true end
      local mode = attr(name, 'mode')
      if o.i and mode and mode ~= 'file' then err("sed: couldn't edit " .. name .. ': not a regular file\n') status = 4
      elseif mode == 'directory' then err('sed: read error on ' .. name .. ': Is a directory\n') status = 4 fatal = true return false
      else
        local h, e = io.open(name, 'rb')
        if h then handles[#handles + 1] = h src = setmetatable({ file = h }, L.Reader) current = name return true end
        err("sed: can't read " .. name .. ': ' .. gsub(match(tostring(e), '([^:]*)$'), '^%s+', '') .. '\n') if status == 0 then status = 2 end
      end
    end
  end
  local function fetch()                                                 -- -> line, has newline; nothing at the end (of this file with -s, -i)
    while src do
      local l, e = src:line(sep)
      if e or l ~= '' then return l, e end
      src = nil
      if o.s or not open_next() then return end
    end
  end
  local queue                                                            -- what comes behind this line: a, r, R
  local function flush()
    if not queue then return end
    local q = queue queue = nil
    for _, x in ipairs(q) do if x[1] then raw(main, x[1]) else local h = x.path == '/dev/stdin' and '' or attr(x.path, 'mode') == 'file' and file.reads(x.path) if h and h ~= '' then raw(main, h) end end end
  end
  local changed = false
  local function advance(append)                                         -- the next line -> false at the end
    flush()
    local l, e
    if ahead then l, e = ahead[1], ahead[2] ahead = nil else l, e = fetch() end
    if not l then return false end
    line, nl = append and line .. sep .. l or l, e
    number = number + 1 changed = append and changed or false
    if number & 63 == 0 then tick() end
    return true
  end
  local function last() if ahead then return false end local l, e = fetch() if l then ahead = { l, e } return false end return true end
  local previous                                                         -- the last regular expression used: "//"
  local function expression(re) if re == false then if not previous then err('sed: -e expression #1, char 0: no previous regular expression\n') error({ abort = 1 }, 0) end return previous end previous = re return re end
  local function fits(a)
    if a.re ~= nil then return expression(a.re)(line, 1, 2) end
    if a.last then return last() end
    if a.step then return number >= a.n and (number - a.n) % a.step == 0 end
    return number == a.n
  end
  -- Ranges as GNU sed has them, also when a command is not looked at on every line: a number as beginning counts for later lines too, but once; behind +N and ~N the line that ends the range belongs
  -- to it even when it lies further on, behind a plain number it does not.
  local function selected(op)
    local a, b = op.a, op.b
    if not a then return true end
    if not b then return fits(a) end
    if op.active then
      if b.kind then if number >= op.finish then op.active, op.closed = false, true end return true end
      if b.n and not b.step then if number >= b.n then op.active, op.closed = false, true end return number <= b.n end
      if fits(b) then op.active, op.closed = false, true end
      return true
    end
    if a.n and not a.step then
      if op.closed or number < a.n then return false end
      if b.n and not b.kind and not b.step and number > b.n and number ~= a.n then op.closed = true return false end
    elseif not fits(a) then return false end
    if b.kind then op.finish = b.kind == '+' and number + b.n or b.n > 0 and (number // b.n + 1) * b.n or number op.active = op.finish > number
    elseif b.last then op.active = not last() else op.active = not b.n or b.step ~= nil or b.n > number end
    op.closed = not op.active
    return true
  end
  local function reset() for _, op in ipairs(ops) do op.active, op.closed = op.b ~= nil and op.a.n == 0 and not op.a.step, false end for _, r in next, reads do if r then r.file:seek('set', 0) r.chunk = nil end end end
  local count, quiet = #ops, o.n
  local quit
  local function cycle()                                                 -- one line through the script; -> true: the next cycle keeps the pattern space (D)
    local pc = 1
    while pc <= count do
      local op = ops[pc]
      pc = pc + 1
      local c = op.c
      if selected(op) == (op.neg == true) then if c == '{' then pc = op.skip end
      elseif c == 's' then
        local new = substitute(op, expression(op.re), line)
        if new then
          line, changed = new, true
          if op.print then write(main, line, nl) end
          if op.out then write(op.out, line, nl) end
        end
      elseif c == '{' then
      elseif c == 'p' then write(main, line, nl)
      elseif c == 'd' then return
      elseif c == 'b' then pc = op.to if pc <= count then tick() end
      elseif c == 't' then if changed then changed = false pc = op.to end
      elseif c == 'T' then if changed then changed = false else pc = op.to end
      elseif c == 'n' then
        if last() then if not quiet and not o.posix then write(main, line, nl) end return end       -- no line follows: this is the end
        if not quiet then write(main, line, nl) end
        advance()
      elseif c == 'N' then
        if last() then if not quiet and not o.posix then write(main, line, nl) end return end
        advance(true)
      elseif c == 'D' then
        local j = find(line, sep, 1, true)
        if not j then return end
        line = sub(line, j + 1) return true
      elseif c == 'h' then hold, holdnl = line, nl
      elseif c == 'H' then hold, holdnl = hold .. sep .. line, nl
      elseif c == 'g' then line, nl = hold, holdnl
      elseif c == 'G' then line, nl = line .. sep .. hold, holdnl
      elseif c == 'x' then line, hold, nl, holdnl = hold, line, holdnl, nl
      elseif c == 'P' then local j = find(line, sep, 1, true) write(main, j and sub(line, 1, j - 1) or line, j and true or nl)
      elseif c == 'y' then line = gsub(line, '.', op.map)
      elseif c == '=' then raw(main, number .. '\n')
      elseif c == 'a' then queue = queue or {} queue[#queue + 1] = { op.text }
      elseif c == 'i' then raw(main, op.text)
      elseif c == 'c' then
        if not op.active then raw(main, op.text) end
        return
      elseif c == 'z' then line = ''
      elseif c == 'l' then raw(main, listed(line, op.n or o.l))
      elseif c == 'q' then if not quiet then write(main, line, nl) end flush() raw(main, '') quit = op.n or 0 return
      elseif c == 'Q' then queue = nil quit = op.n or 0 return
      elseif c == 'r' then queue = queue or {} queue[#queue + 1] = { path = op.path }
      elseif c == 'R' then
        local r = reads[op.path]
        if r == nil then local h = attr(op.path, 'mode') == 'file' and io.open(op.path, 'rb') r = h and setmetatable({ file = h }, L.Reader) or false if h then handles[#handles + 1] = h end reads[op.path] = r end
        if r then local l, e = r:line(sep) if e or l ~= '' then queue = queue or {} queue[#queue + 1] = { e and l .. sep or l } end end
      elseif c == 'w' then write(op.out, line, nl)
      elseif c == 'W' then local j = find(line, sep, 1, true) write(op.out, j and sub(line, 1, j - 1) or line, j and true or nl)
      elseif c == 'F' then raw(main, current .. '\n') end
    end
    if not quiet then write(main, line, nl) end
  end
  local function run()
    local keep = false
    while not quit do
      if not keep then if not advance() then return end end
      keep = cycle()
      if keep then flush() end
    end
    flush()
  end
  reset()
  if not o.s then
    if open_next() then run() end
    return quit and quit ~= 0 and quit or status
  end
  while not quit and not fatal and open_next() do
    number, hold = 0, '' reset()
    if o.i then
      local name, buf, n = current, {}, 0
      main = { put = function(t) n = n + 1 buf[n] = t end }
      run()
      local fd, tmp = require('posix.stdlib').mkstemp((match(name, '^(.*/)') or './') .. 'sedXXXXXX')
      if not fd then err("sed: couldn't open temporary file " .. (match(name, '^(.*/)') or './') .. 'sed: Permission denied\n') return 4 end
      N.close(fd)
      local perm = attr(name, 'permissions')
      local done = file.writes(tmp, concat(buf))
      if perm then pcall(function() require('posix.sys.stat').chmod(tmp, N.str_mode(perm)) end) end
      if done and o.suffix then
        local base = match(name, '[^/]+$') local to = find(o.suffix, '*', 1, true) and gsub(o.suffix, '%*', (gsub(base, '%%', '%%%%'))) or base .. o.suffix
        if not find(to, '/', 1, true) then to = (match(name, '^(.*/)') or '') .. to end
        local ok_, e = os.rename(name, to)
        if not ok_ then err('sed: cannot rename ' .. name .. ': ' .. gsub(match(tostring(e), '([^:]*)$'), '^%s+', '') .. '\n') os.remove(tmp) return 4 end
      end
      if not done or not os.rename(tmp, name) then os.remove(tmp) err('sed: cannot rename ' .. tmp .. '\n') return 4 end
    else run() if main.missing and files[at + 1] then raw(main, '') end end
    main = stdout
  end
  return quit and quit ~= 0 and quit or status
end

-- std_builtins.lua: the commands that belong to the language of the built-in shell (std_lang.lua): what dash has built in, and the usual ones of bash.
-- C.name = function(state, argv, input, out, err) -> exit code (nothing = 0). A mistake: L.fail(st, text, code), it ends the builtin or, in a special builtin, the shell.
local P, N, C, L = ...
local get, raw, assign, fail, warn, set, tick = L.get, L.raw, L.assign, L.fail, L.warn, L.set, L.tick
local sub, find, byte, match, char, gsub, gmatch, concat, unpack = string.sub, string.find, string.byte, string.match, string.char, string.gsub, string.gmatch, table.concat, table.unpack
local attr, sattr = lfs.attributes, lfs.symlinkattributes
local SPECIAL = L.SPECIAL

-- ---------- names of commands ----------
-- True builtins have no path. Every other command of ours answers as the program it stands for: /usr/bin/<name>, also with the other usual folders in front, as long as no real file is there.
local BUILTIN, TWIN, FOLDER = set '[ alias bg cd chdir command echo false fc fg getopts hash jobs kill local printf pwd read test true type ulimit umask unalias wait let source declare typeset shopt mapfile readarray builtin', set '[ echo false kill printf pwd test true', {}
for w in next, SPECIAL do BUILTIN[w] = true end
for w in gmatch('/bin/ /sbin/ /usr/bin/ /usr/sbin/ /usr/local/bin/', '%S+') do FOLDER[w] = true FOLDER['/var/jb' .. w] = true FOLDER['/rootfs' .. w] = true FOLDER['/bootstrap' .. w] = true end      -- where jailbreaks keep them
local BASHONLY = set 'let source declare typeset shopt mapfile readarray builtin'
local function ours(path)                                                -- "/bin/sed" -> "sed" when that is a command of ours and not a file
  local dir, name = match(path, '^(/.*/)([^/]+)$')
  if dir and FOLDER[dir] and C[name] and (not BUILTIN[name] or TWIN[name]) and not attr(path, 'mode') then return name end
end
local function which(st, name, own)                                      -- a real file; own: only when the script has changed PATH
  if find(name, '/', 1, true) then if attr(name, 'mode') == 'file' and file.is_executable(name) then return name end return end
  local path = st and st.var.PATH
  if not path then if own then return end return (N.which(name)) end
  for dir in gmatch(path .. ':', '([^:]*):') do local p = (dir == '' and '.' or dir) .. '/' .. name if attr(p, 'mode') == 'file' and file.is_executable(p) then return p end end
  if not own then return end
end
function L.forbidden(st, name)                                           -- is there a file of this name in PATH that must not be run?
  for dir in gmatch((get(st, 'PATH') or '') .. ':', '([^:]*):') do if attr((dir == '' and '.' or dir) .. '/' .. name, 'mode') == 'file' then return true end end
end
local function program(st, name)                                         -- the path `which` prints
  if find(name, '/', 1, true) then if ours(name) then return name end return which(st, name) end
  if C[name] and (not BUILTIN[name] or TWIN[name]) then return which(st, name) or '/usr/bin/' .. name end
  if name ~= '' then return which(st, name) end
end
L.lookup(BUILTIN, function(st, name, own) return which(st, name, own) end, function(name) return ours(name) or name end)
L.ours, L.which, L.program = ours, which, program

-- What a name is, in the words of dash; short: only what `command -v` prints. nil = nothing of that name.
local KEYWORD = set '! { } case do done elif else esac fi for if in then until while'
local BASHWORD = set '[[ ]] function select time coproc'
local function single_quote(s)                                           -- dash: 'it'"'"'s'
  local t = {}
  repeat
    local a, q, rest = match(s, "^([^']*)('*)(.*)$")
    t[#t + 1] = "'" .. a .. "'" if q ~= '' then t[#t + 1] = '"' .. q .. '"' end s = rest
  until s == ''
  return concat(t)
end
function L.quote(s, always)                                              -- bash: only where it is needed, unless always
  if not always and s ~= '' and not find(s, "[^%w_%%+,./:=@^-]") then return s end
  if find(s, '[%c\127-\255]') and find(s, '%c') then
    return "$'" .. gsub(s, "[%c\\']", function(c) return ({ ['\n'] = '\\n', ['\t'] = '\\t', ['\r'] = '\\r', ['\27'] = '\\E', ['\a'] = '\\a', ['\b'] = '\\b', ['\f'] = '\\f', ['\v'] = '\\v', ['\\'] = '\\\\', ["'"] = "\\'" })[c] or ('\\%03o'):format(byte(c)) end) .. "'"
  end
  return "'" .. gsub(s, "'", "'\\''") .. "'"
end
local function describe(st, n, short)
  if st.alias[n] and not st.bash then return short and 'alias ' .. n .. '=' .. single_quote(st.alias[n]) or n .. ' is an alias for ' .. st.alias[n] end
  if KEYWORD[n] or st.bash and BASHWORD[n] then return short and n or n .. ' is a shell keyword' end
  if st.funcs[n] then return short and n or n .. (st.bash and ' is a function' or ' is a shell function') end
  if BUILTIN[n] and (st.bash or not BASHONLY[n]) then return short and n or n .. (SPECIAL[n] and not st.bash and ' is a special shell builtin' or ' is a shell builtin') end
  local p = program(st, n)
  if not p then return end
  local seen = st.hashed[n]
  st.hashed[n] = true
  return short and p or seen and not find(n, '/', 1, true) and n .. (st.bash and ' is hashed (' .. p .. ')' or ' is a tracked alias for ' .. p) or n .. ' is ' .. p
end
C.type = function(st, a, _, out, err)
  local code, k, mode = 0, 2, nil
  while a[k] and find(a[k], '^%-[atpPf]+$') do mode = match(a[k], '[tpP]') k = k + 1 end      -- dash has no options here; -t is known from bash
  for i = k, #a do
    local n = a[i]
    local text = describe(st, n)
    if not text then
      code = st.bash and 1 or 127
      if not mode then if st.bash then warn(st, n .. ': not found') else out(n .. ': not found\n') end end
    elseif mode == 't' then out((match(text, 'keyword$') or match(text, 'function$') or BUILTIN[n] and 'builtin' or 'file') .. '\n')
    elseif mode then local p = program(st, n) if p and not BUILTIN[n] then out(p .. '\n') end
    else out(text .. '\n') end
  end
  return code
end
C.command = function(st, a, input, out, err)                             -- [-p] [-v | -V] name…; without -v: runs the name, functions left aside
  local k, mode = 2, nil
  while a[k] and find(a[k], '^%-.') and a[k] ~= '--' do
    local bad = match(a[k], '[^pvV-]')
    if bad then if st.bash then warn(st, '-' .. bad .. ': invalid option') err('command: usage: command [-pVv] command [arg ...]\n') return 2 end fail(st, 'Illegal option -' .. bad) end
    mode = match(a[k], '[vV]') or mode k = k + 1
  end
  if a[k] == '--' then k = k + 1 end
  if not a[k] then return 0 end
  if mode then
    local found
    for i = k, st.bash and #a or k do                                    -- dash looks at one name only
      local text = describe(st, a[i], mode == 'v')
      if text then out(text .. '\n') found = true
      elseif mode == 'V' then if st.bash then warn(st, a[i] .. ': not found') else out(a[i] .. ': not found\n') end end
    end
    return found and 0 or st.bash and 1 or 127
  end
  st.cmdname = nil
  return L.call(st, { unpack(a, k) }, input, out, err)
end
C.builtin = function(st, a, input, out, err) if not a[2] then return 0 end if not BUILTIN[a[2]] then fail(st, a[2] .. ': not a shell builtin') end st.cmdname = nil return L.call(st, { unpack(a, 2) }, input, out, err) end
C.hash = function(st, a, _, out)
  local code, k = 0, 2
  if a[2] == '-r' then st.hashed = {} k = 3 end
  if #a == 1 then local t = {} for _, n in ipairs(L.chain(st.hashed)) do local p = program(st, n) if p then t[#t + 1] = p end end table.sort(t) for _, p in ipairs(t) do out(p .. '\n') end end
  for i = k, #a do if not BUILTIN[a[i]] and not st.funcs[a[i]] and not program(st, a[i]) then warn(st, a[i] .. ': not found') code = 1 else st.hashed[a[i]] = true end end
  return code
end
C.alias = function(st, a, _, out)
  local code = 0
  if #a == 1 then
    local t, all = {}, st.alias
    while all do for k, v in next, all do if t[k] == nil then t[k] = v end end all = getmetatable(all) all = all and all.__index end
    local names = {} for k, v in next, t do if v then names[#names + 1] = k end end table.sort(names)
    for _, k in ipairs(names) do out((st.bash and 'alias ' or '') .. k .. '=' .. single_quote(t[k]) .. '\n') end
  end
  for i = 2, #a do
    local n, v = match(a[i], '^([^=]+)=(.*)$')
    if n then st.alias[n] = v
    elseif st.alias[a[i]] then out((st.bash and 'alias ' or '') .. a[i] .. '=' .. single_quote(st.alias[a[i]]) .. '\n')
    else if st.bash then warn(st, a[i] .. ': not found') else L.output(st, 2)('alias: ' .. a[i] .. ' not found\n') end code = 1 end
  end
  return code
end
C.unalias = function(st, a, _, _, err)
  local code = 0
  if a[2] == '-a' then for _, k in ipairs(L.chain(st.alias)) do st.alias[k] = false end return 0 end
  for i = 2, #a do if st.alias[a[i]] then st.alias[a[i]] = false else if st.bash then warn(st, a[i] .. ': not found') else err('unalias: ' .. a[i] .. ' not found\n') end code = 1 end end
  return code
end
function L.chain(t) local all, names = {}, {} while t do for k in next, t do if not all[k] then all[k] = true names[#names + 1] = k end end t = getmetatable(t) t = t and t.__index end table.sort(names) return names end
function L.output(st, fd) local v = st.fds[fd] return type(v) == 'function' and v or function() end end

-- ---------- flow ----------
local function number(st, s)                                             -- 0 … 2^31 - 1
  local v, e, over = L.strtol(s)
  if not find(s, '^%s*[+-]?%d+%s*$') or over or tonumber((match(s, '[+-]?%d+'))) < 0 or tonumber((match(s, '%d+'))) > 2147483647 then
    if st.bash then fail(st, s .. ': numeric argument required', 2) end
    fail(st, 'Illegal number: ' .. s)
  end
  return math.tointeger(tonumber((match(s, '%d+'))))
end
C[':'] = function() end C['true'] = C[':'] C['false'] = function() return 1 end
C.exit = function(st, a)
  local code = st.code
  if a[2] then
    if st.bash then
      code = math.tointeger(tonumber(a[2])) if not code then warn(st, a[2] .. ': numeric argument required') code = 2 end
      code = code & 255
    else code = number(st, a[2]) end
  end
  error({ exit = code }, 0)
end
local function leaving(kind) return function(st, a)
  local n = a[2] and number(st, a[2]) or 1
  if n <= 0 then if st.bash then warn(st, a[2] .. ': loop count out of range') return 1 end fail(st, 'Illegal number: ' .. a[2]) end
  if st.loops == 0 then if st.bash then warn(st, "only meaningful in a `for', `while', or `until' loop") end return 0 end
  st.skip, st.levels = kind, math.min(n, st.loops)
end end
C['break'], C.continue = leaving 'break', leaving 'continue'
C['return'] = function(st, a)
  if st.bash and st.calls == 0 and not st.sourced then warn(st, "can only `return' from a function or sourced script") return 2 end
  local code = a[2] and (st.bash and (math.tointeger(tonumber(a[2])) or 2) & 255 or number(st, a[2])) or st.code
  st.skip = 'return' return code
end
C.shift = function(st, a)
  local n = a[2] and number(st, a[2]) or 1
  if n > #st.args then if st.bash then return 1 end fail(st, "can't shift that many") end
  st.args = { unpack(st.args, n + 1) }
end
C.eval = function(st, a)
  if #a < 2 then return 0 end
  if st.bash then
    st.cmdname = nil
    local at, text = st.line, concat(a, ' ', 2)
    local ok, e = pcall(function() local name = st.cmdname st.cmdname = 'eval' local next_ = L.parser(text, st, at) local code = 0 while true do st.cmdname = 'eval' local n, done = next_(1) st.cmdname = name if done then return code end if n then code = L.run(st, n) if st.skip then return code end end end end)
    if ok then return e end error(e, 0)
  end
  return L.eval(st, concat(a, ' ', 2), 1, st.testedcall)
end
C.source = function(st, a)
  local name = a[2]
  if not name then if st.bash then warn(st, 'filename argument required') L.output(st, 2)(a[1] .. ': usage: ' .. a[1] .. ' filename [arguments]\n') return 2 end return 0 end
  local path = name
  if not find(name, '/', 1, true) then
    path = nil
    for dir in gmatch((get(st, 'PATH') or '') .. ':', '([^:]*):') do local p = (dir == '' and '.' or dir) .. '/' .. name if attr(p, 'mode') == 'file' then path = p break end end
    if not path and st.bash and attr(name, 'mode') == 'file' then path = name end
    if not path and not st.bash then fail(st, name .. ': not found') end
  end
  local src = path and file.reads(path)
  if not src then if st.bash then st.cmdname = nil warn(st, name .. ': No such file or directory') return 1 end fail(st, 'cannot open ' .. name .. ': No such file') end
  if st.calls >= 1000 then fail(st, 'too many files inside each other') end
  local args, was, zero, script, line, sourced = st.args, st.cmdname, st.zero, st.script, st.line, st.sourced
  if st.bash then if a[3] then st.args = { unpack(a, 3) } end st.cmdname, st.zero, st.script, st.sourced = nil, name, true, true else st.cmdname = name end
  st.calls = st.calls + 1
  local ok, code = pcall(L.eval, st, src, 1, st.testedcall)
  st.calls = st.calls - 1 st.cmdname = was
  if st.bash then if a[3] then st.args = args end st.zero, st.script, st.sourced = zero, script, sourced end
  if not ok then error(code, 0) end
  if st.skip == 'return' then st.skip = nil end
  return code
end
C['.'] = C.source
C.let = function(st, a)
  if not a[2] then fail(st, 'expression expected') end
  local v = 0 for i = 2, #a do v = L.arith(st, a[i], true) end
  return v == 0 and 1 or 0
end

-- ---------- variables ----------
local function ordered(st, prefix, marks, out)                           -- set, export -p, readonly -p
  local all, names = L.names(st), {}
  if marks == 'ro' and st.ro then for _, k in ipairs(L.chain(st.ro)) do if st.ro[k] and all[k] == nil then all[k] = false end end end
  if marks == 'exp' then for _, k in ipairs(L.chain(st.exp)) do if st.exp[k] and all[k] == nil then all[k] = false end end end
  if not marks and not st.bash then for _, k in ipairs { 'IFS', 'OPTIND', 'PPID', 'PS4', 'PWD' } do if all[k] == nil and st.var[k] ~= false then all[k] = get(st, k) end end end
  for k in next, all do if marks == nil or marks == 'exp' and L.exported(st, k) or marks == 'ro' and st.ro and st.ro[k] then names[#names + 1] = k end end
  table.sort(names)
  for _, k in ipairs(names) do
    local v = all[k]
    if st.bash and prefix then out('declare -' .. prefix .. ' ' .. k .. (v and '="' .. gsub(v, '["\\$`]', '\\%0') .. '"' or '') .. '\n')
    elseif st.bash then out(k .. '=' .. L.quote(v) .. '\n')
    else out((prefix and prefix .. ' ' or '') .. k .. (v and '=' .. single_quote(v) or '') .. '\n') end
  end
end
local function named(st, s)                                              -- "NAME" | "NAME=value" -> name, value
  local n, eq = match(s, '^([%a_][%w_]*)(=?)')
  if n and (eq == '=' or #n == #s) then return n, eq == '=' and sub(s, #n + 2) or nil end
  if st.bash then
    local m, v = match(s, '^([%a_][%w_]*)%+=(.*)$') if m then return m, (get(st, m) or '') .. v end
    warn(st, "`" .. s .. "': not a valid identifier") return
  end
  fail(st, match(s, '^[^=]*') .. ': bad variable name')
end
local function given(st, name) local p = st.pending and st.pending[name] if p then st.pending[name] = nil L.array(st, p) return true end end      -- NAME=(…) as an argument
C.export = function(st, a, _, out)
  local k, off, funcs, code = 2, false, false, 0
  while a[k] and find(a[k], '^%-[pnf]+$') do if find(a[k], 'n') then off = true end if find(a[k], 'f') then funcs = true end if find(a[k], 'p') then k = #a end k = k + 1 end
  if not a[k] then ordered(st, st.bash and 'x' or 'export', 'exp', out) return 0 end
  if funcs then return 0 end
  for i = k, #a do
    local n, v = named(st, a[i])
    if n then if not given(st, n) and v then assign(st, n, v) end st.exp[n] = not off else code = 1 end
  end
  return code
end
C.readonly = function(st, a, _, out)
  local code, k = 0, 2
  while a[k] and find(a[k], '^%-[paAf]+$') do if find(a[k], 'p') then k = #a end k = k + 1 end
  if not a[k] then ordered(st, st.bash and 'r' or 'readonly', 'ro', out) return 0 end
  for i = k, #a do
    local n, v = named(st, a[i])
    if n then if not given(st, n) and v then assign(st, n, v) end st.ro = st.ro or {} st.ro[n] = true else code = 1 end
  end
  return code
end
C.unset = function(st, a)
  local k, mode, code = 2, nil, 0
  while a[k] and find(a[k], '^%-[vf]+$') do mode = sub(a[k], -1) k = k + 1 end
  for i = k, #a do
    local n = a[i]
    local base, idx = match(n, '^([%a_][%w_]*)%[(.*)%]$')
    if mode == 'f' then st.funcs[n] = false
    elseif st.bash and base then
      local arr = L.own(st, base) if arr.assoc then arr.v[match(idx, '^["\'](.*)["\']$') or idx] = nil elseif idx == '@' or idx == '*' then L.unset(st, base) else local x = L.arith(st, idx) if x < 0 then for y in next, arr.v do if y > x then x = math.max(x, y) end end end arr.v[x] = nil end
    elseif not find(n, '^[%a_][%w_]*$') then
      if not st.bash then fail(st, n .. ': bad variable name') end
      if mode == 'v' then warn(st, "`" .. n .. "': not a valid identifier") code = 1 else st.funcs[n] = false end
    elseif st.bash and not mode and raw(st, n) == nil and st.funcs[n] then st.funcs[n] = false
    else L.unset(st, n) end
  end
  return code
end
local function localize(st, n) for _, l in ipairs(st.locals) do if l[1] == n then return end end st.locals[#st.locals + 1] = { n, rawget(st.var, n), rawget(st.exp, n) } return true end
C['local'] = function(st, a, i, out, err)
  if not st.locals then if st.bash then warn(st, 'can only be used in a function') return 1 end fail(st, 'not in a function') end
  if st.bash then return C.declare(st, a, i, out, err) end
  for k = 2, #a do
    if a[k] == '-' then local o = {} for x, y in next, st.opt do o[x] = y end st.locals[#st.locals + 1] = { opt = o }
    else local n, v = named(st, a[k]) localize(st, n) if v then assign(st, n, v) elseif rawget(st.var, n) == nil then st.var[n] = get(st, n) or false end end
  end
end
C.declare = function(st, a, _, out)                                      -- -a -A -i -r -x -p -f -g -l -u
  local k, on, off, code = 2, {}, {}, 0
  while a[k] and find(a[k], '^[-+]%a+$') do for c in gmatch(sub(a[k], 2), '.') do (byte(a[k]) == 45 and on or off)[c] = true end k = k + 1 end
  local function show(n)
    local v = raw(st, n)
    if v == nil and st.var[n] == nil then return end
    local arr = type(v) == 'table'
    local marks = (arr and (v.assoc and 'A' or 'a') or '') .. (st.int and st.int[n] and 'i' or '') .. (st.ro and st.ro[n] and 'r' or '') .. (L.exported(st, n) and 'x' or '')
    local text
    local function q(s) return '"' .. gsub(s, '["\\$`]', '\\%0') .. '"' end
    if arr then local t = {} for _, x in ipairs(L.keys(v)) do t[#t + 1] = '[' .. (v.assoc and L.quote(x) or x) .. ']=' .. q(v.v[x]) .. (v.assoc and ' ' or '') end text = '(' .. concat(t, v.assoc and '' or ' ') .. ')' elseif v then text = q(v) end
    out('declare -' .. (marks == '' and '-' or marks) .. ' ' .. n .. (text and '=' .. text or '') .. '\n') return true
  end
  if on.f or on.F then for i = k, #a do if st.funcs[a[i]] then if on.F then out(a[i] .. '\n') end else code = 1 end end return code end
  if on.p or not a[k] then
    if not a[k] then for _, n in ipairs(L.chain(st.var)) do show(n) end end
    for i = k, #a do if not show(a[i]) then warn(st, a[i] .. ': not found') code = 1 end end
    return code
  end
  for i = k, #a do
    local n, v = named(st, a[i])
    if n then
      if st.locals and not on.g and localize(st, n) then st.var[n] = false end
      if on.i then st.int = setmetatable({ [n] = true }, { __index = st.int }) elseif off.i and st.int then st.int = setmetatable({ [n] = false }, { __index = st.int }) end
      if on.A or on.a then if type(raw(st, n)) ~= 'table' then st.var[n] = { v = {}, assoc = on.A } elseif on.A and not next(raw(st, n).v) then st.var[n] = { v = {}, assoc = true } end end
      if not given(st, n) and v then if on.l then v = v:lower() elseif on.u then v = v:upper() end assign(st, n, v) end
      if on.x then st.exp[n] = true elseif off.x then st.exp[n] = false end
      if on.r then st.ro = st.ro or {} st.ro[n] = true end
    else code = 1 end
  end
  return code
end
C.typeset = C.declare
C.shopt = function(st, a, _, out)
  local on, code = nil, 0
  st.shopt = st.shopt or {}
  for i = 2, #a do
    if a[i] == '-s' then on = true elseif a[i] == '-u' then on = false elseif find(a[i], '^%-') then
    elseif on ~= nil then st.shopt[a[i]] = on or nil
    else if not st.shopt[a[i]] then code = 1 end if a[2] ~= '-q' then out(('%-15s\t%s\n'):format(a[i], st.shopt[a[i]] and 'on' or 'off')) end end
  end
  return code
end

-- ---------- options and parameters ----------
local LONG, IGNORED = {}, set 'pipefail hashall braceexpand histexpand errtrace functrace posix physical history keyword onecmd interactive-comments'
for _, f in ipairs(L.FLAGS) do LONG[f[1]] = f[2] end
local ORDER = { 'errexit', 'noglob', 'ignoreeof', 'interactive', 'monitor', 'noexec', 'stdin', 'xtrace', 'verbose', 'vi', 'emacs', 'noclobber', 'allexport', 'notify', 'nounset', 'privileged', 'nolog', 'debug' }
function L.option(st, c, on)                                             -- one letter. false = there is none
  for _, f in ipairs(L.FLAGS) do if f[2] == c then st.opt[c] = on or nil return true end end
  return c == 'p' or st.bash and find('hkptBEHPT', c, 1, true) ~= nil
end
C.set = function(st, a, _, out)
  if #a == 1 then ordered(st, nil, nil, out) return 0 end
  local i = 2
  while a[i] do
    local s = a[i]
    if s == '--' then st.args = { unpack(a, i + 1) } return 0 end
    if s == '-' then st.opt.x, st.opt.v = nil, nil i = i + 1 break end
    local sign, flags = match(s, '^([+-])(.+)$')
    if not sign then break end
    i = i + 1
    for c in gmatch(flags, '.') do
      if c == 'o' then
        local name = a[i]
        if not name then
          if sign == '-' then
            if not st.bash then out('Current option settings\n') end
            for _, n in ipairs(ORDER) do out(('%-15s %s\n'):format(n, st.opt[LONG[n] or 0] and 'on' or 'off')) end
          else for _, n in ipairs(ORDER) do out('set ' .. (st.opt[LONG[n] or 0] and '-' or '+') .. 'o ' .. n .. '\n') end end
        else
          i = i + 1
          if name == 'pipefail' then st.opt.pipefail = sign == '-' or nil                      -- not in dash, but asking for it is no reason to stop
          elseif LONG[name] then st.opt[LONG[name]] = sign == '-' or nil
          elseif name == 'posix' then st.posix = sign == '-'
          elseif not (st.bash and IGNORED[name]) and name ~= 'privileged' and name ~= 'nolog' and name ~= 'debug' then
            if st.bash then warn(st, name .. ': invalid option name') return 2 end
            fail(st, 'Illegal option ' .. sign .. 'o ' .. name)
          end
        end
      elseif not L.option(st, c, sign == '-') then
        if st.bash then warn(st, sign .. c .. ': invalid option') L.output(st, 2)('set: usage: set [-abefhkmnptuvxBCHP] [-o option-name] [--] [arg ...]\n') return 2 end
        fail(st, 'Illegal option ' .. sign .. c)
      end
    end
  end
  if a[i] then st.args = { unpack(a, i) } end
end
C.getopts = function(st, a, _, _, err)
  if not a[3] then
    if st.bash then err('getopts: usage: getopts optstring name [arg ...]\n') return 2 end
    fail(st, 'Usage: getopts optstring var [arg]')
  end
  local spec, name = a[2], a[3]
  local args = a[4] and { unpack(a, 4) } or st.args
  local v = st.var.OPTIND
  local ind, off = tonumber(v or 1) or 1, st.optpos                      -- the next word; optpos: the place in the word before it
  if ind < 1 or ind > #args + 1 then ind, off = 1, nil end
  local word, p, c, code = nil, nil, '?', 0
  if off and ind > 1 and args[ind - 1] and off <= #args[ind - 1] then word, p = args[ind - 1], off end
  local arg, silent = nil, sub(spec, 1, 1) == ':'
  if not word then
    word = args[ind]
    if not word or byte(word) ~= 45 or #word == 1 then code = 1
    else ind = ind + 1 p = 2 if word == '--' then code = 1 p = nil end end
  end
  if code == 0 then
    c = sub(word, p, p) p = p + 1
    local at = c ~= ':' and find(spec, c, silent and 2 or 1, true)
    if not at then
      if silent then arg = c else err(st.bash and (st.zero or 'bash') .. ': illegal option -- ' .. c .. '\n' or 'Illegal option -' .. c .. '\n') end
      c = '?'
    elseif sub(spec, at + 1, at + 1) == ':' then
      if p <= #word then arg = sub(word, p)
      elseif args[ind] then arg = args[ind] ind = ind + 1
      elseif silent then arg = c c = ':'
      else err(st.bash and (st.zero or 'bash') .. ': option requires an argument -- ' .. c .. '\n' or 'No arg for -' .. c .. ' option\n') c = '?' end
      p = nil
    else arg = not st.bash and '' or nil end
    if arg then st.var.OPTARG = arg else st.var.OPTARG = false end
  else p = nil end
  st.var.OPTIND = tostring(ind)
  st.optpos = p and p <= #word and p or nil
  assign(st, name, c)
  return code
end

-- ---------- folders ----------
C.pwd = function(st, a, _, out)
  if a[2] == '-P' then out(lfs.currentdir() .. '\n') else out(L.pwd(st) .. '\n') end
end
C.cd = function(st, a, _, out)
  local k, physical, print_ = 2, false, false
  while a[k] and find(a[k], '^%-[LPe]+$') do physical = sub(a[k], -1) == 'P' k = k + 1 end
  if a[k] == '--' then k = k + 1 end
  local dest = a[k]
  if st.bash and a[k + 1] then fail(st, 'too many arguments') end
  if not dest then dest = get(st, 'HOME') if not dest and st.bash then fail(st, 'HOME not set') end
  elseif dest == '-' then dest = get(st, 'OLDPWD') print_ = true if not dest and st.bash then fail(st, 'OLDPWD not set') end end
  dest = dest or ''
  local here = dest == ''
  if here then if st.bash then return 0 end dest = '.' end
  local old, path = L.pwd(st), dest
  local list = get(st, 'CDPATH')
  if list and byte(dest) ~= 47 and (here or not find(dest, '^%.%.?$')) and not find(dest, '^%.%.?/') then
    for dir in gmatch(list .. ':', '([^:]*):') do local p = dir == '' and dest or dir .. '/' .. dest if attr(p, 'mode') == 'directory' then path = p if dir ~= '' then print_ = true end break end end
  end
  local parts = {}
  for c in gmatch(byte(path) == 47 and path or old .. '/' .. path, '[^/]+') do if c == '..' then parts[#parts] = nil elseif c ~= '.' then parts[#parts + 1] = c end end
  local logical = '/' .. concat(parts, '/')
  if not L.chdir(st, not physical and byte(path) ~= 47 and attr(logical, 'mode') == 'directory' and logical or path, not physical and logical or nil) then
    if st.bash then local m = attr(path, 'mode') fail(st, dest .. ': ' .. (m and m ~= 'directory' and 'Not a directory' or m and 'Permission denied' or 'No such file or directory')) end
    fail(st, "can't cd to " .. dest)
  end
  st.var.OLDPWD, st.var.PWD = old, L.pwd(st) st.exp.OLDPWD, st.exp.PWD = true, true
  if print_ then out(L.pwd(st) .. '\n') end
end
C.chdir = C.cd

-- ---------- texts ----------
local PLAIN = { ['\\'] = '\\', a = '\a', b = '\b', e = '\27', f = '\f', n = '\n', r = '\r', t = '\t', v = '\v' }
local function escapes(s, bash, format)                                  -- echo, printf %b, the format of printf (format) -> text, true when \c has ended it
  if not find(s, '\\', 1, true) then return s end
  local t, i = {}, 1
  while true do
    local e = find(s, '\\', i, true)
    if not e then t[#t + 1] = sub(s, i) break end
    if e > i then t[#t + 1] = sub(s, i, e - 1) end
    local c = sub(s, e + 1, e + 1)
    i = e + 2
    if c == 'c' and not format then return concat(t), true end
    if find(c, '^[0-7]') and (not bash or format or c == '0' or format == false) then
      local d = match(s, c == '0' and not format and '^0?[0-7]?[0-7]?[0-7]?' or '^[0-7][0-7]?[0-7]?', e + 1)
      t[#t + 1] = char((tonumber(d, 8) or 0) & 255) i = e + 1 + #d
    elseif PLAIN[c] then t[#t + 1] = PLAIN[c]
    elseif bash and c == 'E' then t[#t + 1] = '\27'
    elseif bash and format ~= nil and find(c, '^["\'?]') then t[#t + 1] = c
    elseif bash and c == 'x' and find(s, '^%x', i) then local h = match(s, '^%x%x?', i) t[#t + 1] = char(tonumber(h, 16)) i = i + #h
    elseif bash and (c == 'u' or c == 'U') and find(s, '^%x', i) then local h = sub(match(s, '^%x+', i), 1, c == 'u' and 4 or 8) t[#t + 1] = utf8.char(tonumber(h, 16)) i = i + #h
    else t[#t + 1] = '\\' .. c end
  end
  return concat(t)
end
L.escapes = escapes
local function written(st, out, s)                                       -- 1 when the descriptor is closed
  local ok, e = out(s)
  if ok == nil and e then if st.bash then warn(st, 'write error: ' .. e) else warn(st, st.cmdname .. ': I/O error') end return 1 end
end
C.echo = function(st, a, _, out)
  local k, nl, esc = 2, '\n', not st.bash
  if st.bash then
    while a[k] and find(a[k], '^%-[neE]+$') do for c in gmatch(sub(a[k], 2), '.') do if c == 'n' then nl = '' else esc = c == 'e' end end k = k + 1 end
  elseif a[k] == '-n' then k, nl = 3, '' end
  local s, stop = concat(a, ' ', k), nil
  if esc and find(s, '\\', 1, true) then s, stop = escapes(s, st.bash) end
  return written(st, out, s .. (stop and '' or nl))
end
local function pad(s, flags, width, zero)                                -- zero: "0" fills numbers behind sign and 0x
  local n = width - #s
  if n <= 0 then return s end
  if find(flags, '-', 1, true) then return s .. (' '):rep(n) end
  if zero and find(flags, '0', 1, true) then local head, rest = match(s, '^([+ -]?0?[xX]?)(.*)$') if not find(head, '[xX]') then head, rest = match(s, '^([+ -]?)(.*)$') end return head .. ('0'):rep(n) .. rest end
  return (' '):rep(n) .. s
end
local function unsigned(v) if v >= 0 then return tostring(v) end local q = (v >> 1) // 5 return tostring(q) .. tostring(v - q * 10) end
local function printf(st, a, k, put)
  local f, code, bash = a[k], 0, st.bash
  k = k + 1
  local function integer(sign)
    local s = a[k] if not s then return 0 end k = k + 1
    local q = byte(s) if q == 34 or q == 39 then return byte(s, 2) or 0 end
    local v, e, over = L.strtol(s)
    if over and not sign and byte(match(s, '%S')) ~= 45 then                          -- up to 2^64 - 1
      local d = match(s, '^%s*%+?0*(%d+)$') if d and (#d < 20 or #d == 20 and d <= '18446744073709551615') then v = 0 for c in gmatch(d, '.') do v = v * 10 + (byte(c) - 48) end over = false else v = -1 end
      d = match(s, '^%s*%+?0[xX]0*(%x+)$') if d and #d <= 16 then v, over = tonumber(d, 16), false end
    end
    if not v and s ~= '' or v and e <= #s then warn(st, s .. (bash and ': invalid number' or not v and ': expected numeric value' or ': not completely converted')) code = 1
    elseif over then warn(st, s .. ': Numerical result out of range') code = bash and code or 1 end
    return v or 0
  end
  local function double()
    local s = a[k] if not s then return 0.0 end k = k + 1
    local q = byte(s) if q == 34 or q == 39 then return (byte(s, 2) or 0) + 0.0 end
    local n = match(s, '^%s*[+-]?0[xX][%x.]+[pP]?[+-]?%d*') or match(s, '^%s*[+-]?[%d.]+[eE][+-]?%d+') or match(s, '^%s*[+-]?[%d.]+') or match(s:lower(), '^%s*[+-]?inf') or match(s:lower(), '^%s*[+-]?nan')
    local v = n and tonumber(n) or n and (find(n, 'inf') and (find(n, '-') and -math.huge or math.huge) or find(n, 'nan') and 0 / 0)
    if not v and s ~= '' or v and #n < #s then warn(st, s .. (bash and ': invalid number' or not v and ': expected numeric value' or ': not completely converted')) code = 1 end
    return (v or 0) + 0.0
  end
  repeat
    local start, i, n = k, 1, #f
    while i <= n do
      local e = find(f, '[\\%%]', i)
      if not e then put(sub(f, i)) break end
      if e > i then put(sub(f, i, e - 1)) end
      if byte(f, e) == 92 then
        local d = match(f, '^\\[0-7][0-7]?[0-7]?', e) or bash and (match(f, '^\\x%x%x?', e) or match(f, '^\\u%x%x?%x?%x?', e) or match(f, '^\\U%x+', e)) or sub(f, e, e + 1)
        put((escapes(d, bash, true))) i = e + #d
      elseif byte(f, e + 1) == 37 then put('%') i = e + 2
      else
        local flags, w, dot, p, at = match(f, '^%%([#+ 0-]*)(%*?%d*)(%.?)(%*?%-?%d*)()', e)
        if w == '*' then local v = integer(true) if v < 0 then flags = flags .. '-' v = -v end w = v end
        if p == '*' then p = integer(true) if p < 0 then dot = '' end elseif dot == '' then at = at - #p p = '' end
        w = math.tointeger(tonumber(w)) or 0 p = dot ~= '' and (math.tointeger(tonumber(p)) or 0) or nil
        local c = match(f, '^[hlLjzt]*()', at) if bash then at = c end
        c = sub(f, at, at) i = at + 1
        if w > 1000000 or p and p > 1000000 then w, p = math.min(w, 1000000), p and math.min(p, 1000000) end
        if c == 's' or c == 'b' or c == 'q' then
          local s, stop = a[k] or '', nil if a[k] then k = k + 1 end
          if c == 'b' then s, stop = escapes(s, bash, bash and false or nil) elseif c == 'q' then s = s == '' and "''" or (find(s, '%c') and L.quote(s) or gsub(s, '[^%w_./:=@%%+,-]', '\\%0')) end
          put(pad(p and sub(s, 1, p) or s, flags, w))
          if stop then return code, true end
        elseif c == 'c' then local s = a[k] or '' if a[k] then k = k + 1 end put(pad(s == '' and '\0' or sub(s, 1, 1), flags, w))
        elseif c == 'd' or c == 'i' or c == 'u' or c == 'o' or c == 'x' or c == 'X' then
          local v = integer(c == 'd' or c == 'i')
          local sign, d = '', nil
          if c == 'd' or c == 'i' then
            if v < 0 then sign = '-' d = v == math.mininteger and '9223372036854775808' or tostring(-v) else sign = find(flags, '+', 1, true) and '+' or find(flags, ' ', 1, true) and ' ' or '' d = tostring(v) end
          elseif c == 'u' then d = unsigned(v)
          else d = ('%' .. c):format(v) end
          if p then if #d < p then d = ('0'):rep(p - #d) .. d end if p == 0 and v == 0 then d = '' end end
          if find(flags, '#', 1, true) then if c == 'o' and byte(d) ~= 48 then d = '0' .. d elseif (c == 'x' or c == 'X') and v ~= 0 then sign = '0' .. c end end
          put(pad(sign .. d, p and gsub(flags, '0', '') or flags, w, true))
        elseif c ~= '' and find('aAeEfFgG', c, 1, true) then
          local v = double()
          local keep = '' for x in gmatch('+ #', '.') do if find(flags, x, 1, true) and not (x == ' ' and find(flags, '+', 1, true)) then keep = keep .. x end end
          local s = ('%' .. keep .. (p and '.' .. math.min(p, 99) or '') .. (c == 'F' and 'f' or c)):format(v)
          put(pad(s, flags, w, not find(s, '[nN]')))
        elseif bash and c == '(' then
          local fmt, z = match(f, '^%((.-)%)T()', at) if not fmt then warn(st, "`(': invalid format character") return 1 end
          local v = a[k] and integer(true) or -1 put(pad(os.date(fmt == '' and '%H:%M:%S' or fmt, v < 0 and os.time() or v), flags, w)) i = z
        elseif c == '' then if bash then warn(st, "`" .. sub(f, e) .. "': missing format character") return 1 end warn(st, 'missing format character') return 2
        else if bash then warn(st, "`" .. c .. "': invalid format character") return 1 end warn(st, sub(f, e, at) .. ': invalid directive') return 2 end
      end
    end
  until k > #a or k == start
  return code
end
C.printf = function(st, a, _, out, err)
  local k, var = 2, nil
  if st.bash and a[2] == '-v' then var, k = a[3], 4 end
  if a[k] == '--' then k = k + 1 end
  if not a[k] then if st.bash then err('printf: usage: printf [-v var] format [arguments]\n') return 2 end fail(st, 'usage: printf format [arg ...]') end
  local t, n = {}, 0
  local code = printf(st, a, k, function(s) n = n + 1 t[n] = s end)
  local s = concat(t)
  if var then assign(st, var, s) return code end
  return s ~= '' and written(st, out, s) or code
end

-- ---------- test ----------
local MODE = { d = 'directory', p = 'named pipe', S = 'socket', b = 'block device', c = 'char device' }
local function mode_bit(p, i, set_) local m = attr(p, 'permissions') return m and find(sub(m, i, i), set_) ~= nil end
function L.unary(st, op, s)
  op = sub(op, 2)
  if op == 'n' then return s ~= '' elseif op == 'z' then return s == '' end
  if op == 't' then return false end
  if op == 'o' then for _, f in ipairs(L.FLAGS) do if f[1] == s then return st.opt[f[2]] or false end end return false end
  local fd = match(s, '^/dev/std(%a+)$') if fd then return op == 'e' or op == (fd == 'in' and 'r' or 'w') or op == 'c' end
  if op == 'L' or op == 'h' then return sattr(s, 'mode') == 'link' end
  if MODE[op] then return attr(s, 'mode') == MODE[op] end
  if op == 'e' or op == 'a' then return attr(s, 'mode') ~= nil or ours(s) ~= nil end
  if op == 'f' then return attr(s, 'mode') == 'file' or ours(s) ~= nil end
  if op == 's' then return (attr(s, 'size') or 0) > 0 or ours(s) ~= nil end
  if op == 'r' then return s ~= '' and N.access(s, 4) or ours(s) ~= nil end
  if op == 'w' then return s ~= '' and N.access(s, 2) or false end
  if op == 'x' then return s ~= '' and N.access(s, 1) or ours(s) ~= nil end
  if op == 'u' then return mode_bit(s, 3, '[sS]') or false elseif op == 'g' then return mode_bit(s, 6, '[sS]') or false elseif op == 'k' then return mode_bit(s, 9, '[tT]') or false end
  if op == 'O' then return attr(s, 'uid') == N.shell_uid() elseif op == 'G' then return attr(s, 'gid') == (N.shell_uid() == 0 and 0 or N.getegid()) end
  if op == 'N' then local x = attr(s) return x ~= nil and x.modification > x.access end
  return false
end
L.NUMERIC = { ['-eq'] = function(x, y) return x == y end, ['-ne'] = function(x, y) return x ~= y end, ['-lt'] = function(x, y) return x < y end, ['-le'] = function(x, y) return x <= y end, ['-gt'] = function(x, y) return x > y end, ['-ge'] = function(x, y) return x >= y end }
local NUMERIC = L.NUMERIC
local stamp = N.mtime_ns                                                 -- nanoseconds, nil = no such file
local function integer_of(st, s)
  if find(s, '^%s*[+-]?%d+%s*$') then local v = math.tointeger(tonumber(s)) if v then return v end end
  if st.bash then fail(st, s .. ': integer expression expected', 2) end
  fail(st, 'Illegal number: ' .. s)
end
function L.binary(st, op, a, b)
  if op == '=' or op == '==' then return a == b elseif op == '!=' then return a ~= b elseif op == '<' then return a < b elseif op == '>' then return a > b end
  if NUMERIC[op] then local x = integer_of(st, a) return NUMERIC[op](x, integer_of(st, b)) end
  if op == '-ef' then local x, y = attr(a), attr(b) return x ~= nil and y ~= nil and x.dev == y.dev and x.ino == y.ino end
  local x, y = stamp(a), stamp(b)
  if st.bash then if op == '-nt' then return x ~= nil and (y == nil or x > y) end return y ~= nil and (x == nil or x < y) end
  if not x or not y then return false end
  if op == '-nt' then return x > y end return x < y
end
local UNARY = set '-r -w -x -e -f -d -c -b -p -u -g -k -s -t -z -n -h -O -G -L -S'
local BINARY = set '= != < > -eq -ne -ge -gt -le -lt -nt -ot -ef'
local function dash_test(st, t)                                          -- the parser of dash's test.c, with its priorities and texts
  local n, i = #t, 1
  if n == 0 then return false end
  local OTHER = { ['!'] = true, ['-a'] = true, ['-o'] = true, ['('] = true, [')'] = true }
  local function lex(k)                                                  -- 'un', 'bin', the word itself for ! -a -o ( ), 'text', nil at the end
    local s = t[k] if not s then return end
    if UNARY[s] then
      if not t[k + 1] then return 'text' end
      if t[k + 2] and BINARY[t[k + 1]] then return 'text' end
      return 'un'
    end
    if s == '(' and not t[k + 1] then return 'text' end
    if BINARY[s] then return 'bin' end
    return OTHER[s] and s or 'text'
  end
  local either
  local function bad(op, msg) fail(st, op and op ~= '' and op .. ': ' .. msg or msg) end
  local function primary(k)
    if not k then return false end
    if k == '(' then
      i = i + 1 local x = lex(i)
      if x == ')' then return false end
      local r = either(x)
      i = i + 1 if lex(i) ~= ')' then bad(nil, 'closing paren expected') end
      return r
    end
    if k == 'un' then
      local op = t[i] i = i + 1
      if not t[i] then bad(op, 'argument expected') end
      return L.unary(st, op, t[i])
    end
    if lex(i + 1) == 'bin' then
      local a, op = t[i], t[i + 1] i = i + 2
      if not t[i] then bad(op, 'argument expected') end
      return L.binary(st, op, a, t[i])
    end
    return t[i] ~= ''
  end
  local function negated(k) if k ~= '!' then return primary(k) end local x = lex(i + 1) if x then i = i + 1 end return not negated(x) end
  local function both(k)
    local r = true
    while true do
      if not negated(k) then r = false end
      if lex(i + 1) ~= '-a' then return r end
      i = i + 2 k = lex(i)
    end
  end
  function either(k)
    local r = false
    while true do
      if both(k) then r = true end
      if lex(i + 1) ~= '-o' then return r end
      i = i + 2 k = lex(i)
    end
  end
  local k
  if n == 3 and BINARY[t[2]] then k = 'text'
  elseif (n == 3 or n == 4) and t[1] == '(' and t[n] == ')' then t = { unpack(t, 2, n - 1) } n = n - 2 k = lex(1)
  elseif (n == 3 or n == 4) and t[1] == '!' then k = '!'
  else k = lex(1) end
  local r = either(k)
  if t[i] and t[i + 1] then bad(t[i], 'unexpected operator') end
  return r
end
local function bash_test(st, t)
  local two, three
  local function one(a) return a ~= '' end
  function two(a, b) if a == '!' then return b == '' end if UNARY[a] or a == '-a' or a == '-o' or a == '-N' or a == '-v' then if a == '-v' then return L.isset(st, b) end return L.unary(st, a, b) end fail(st, a .. ': unary operator expected', 2) end
  function three(a, op, b)
    if BINARY[op] or op == '==' then return L.binary(st, op, a, b) end
    if op == '-a' then return a ~= '' and b ~= '' elseif op == '-o' then return a ~= '' or b ~= '' end
    if a == '!' then return not two(op, b) end
    if a == '(' and b == ')' then return op ~= '' end
    fail(st, op .. ': binary operator expected', 2)
  end
  local n = #t
  if n == 0 then return false elseif n == 1 then return one(t[1]) elseif n == 2 then return two(t[1], t[2]) elseif n == 3 then return three(t[1], t[2], t[3]) end
  if n == 4 then if t[1] == '!' then return not three(t[2], t[3], t[4]) end if t[1] == '(' and t[4] == ')' then return two(t[2], t[3]) end end
  local i, either = 1, nil
  local function prim()
    local a = t[i]
    if a == nil then fail(st, 'argument expected', 2) end
    if a == '!' then i = i + 1 return not prim() end
    if a == '(' then i = i + 1 local r = either() if t[i] ~= ')' then fail(st, "`)' expected", 2) end i = i + 1 return r end
    if t[i + 1] and t[i + 2] and (BINARY[t[i + 1]] or t[i + 1] == '==') then i = i + 3 return L.binary(st, t[i - 2], a, t[i - 1]) end
    if t[i + 1] and UNARY[a] then i = i + 2 return L.unary(st, a, t[i - 1]) end
    i = i + 1 return a ~= ''
  end
  local function both() local r = prim() while t[i] == '-a' do i = i + 1 local x = prim() r = r and x end return r end
  function either() local r = both() while t[i] == '-o' do i = i + 1 local x = both() r = r or x end return r end
  local r = either()
  if t[i] then fail(st, 'too many arguments', 2) end
  return r
end
local EMPTY = {}
C.test = function(st, a)
  local n, last = #a, nil
  if a[1] == '[' then if a[n] ~= ']' then fail(st, st.bash and "missing `]'" or 'missing ]', 2) end n = n - 1 end
  if n == 4 and not st.bash and BINARY[a[3]] then return L.binary(st, a[3], a[2], a[4]) and 0 or 1 end        -- the usual case
  local t = n < 2 and EMPTY or { unpack(a, 2, n) }
  if (st.bash and bash_test or dash_test)(st, t) then return 0 end return 1
end
C['['] = C.test

-- ---------- read ----------
local function protected_split(line, prot, ifs, count, bash)                   -- the fields of `read`: prot[i] = this character was behind "\". As ifsbreakup of dash: such characters are not looked at at all; bash: they are plain ones.
  local out, start, i, n, spc, cut = {}, 1, 1, #line, false, nil          -- spc: the separator was white space; cut: where the last field ends
  while i <= n do
    local c = byte(line, i)
    if prot[i] then spc = false if bash then cut = nil end i = i + 1
    elseif count == 0 then                                               -- the last name: all of the rest without the separators at its end
      if ifs.space[c] and ifs[c] then cut = cut or i
      else if not (ifs[c] and spc) then cut = nil end spc = false end
      i = i + 1
    elseif not ifs[c] then i = i + 1
    else
      spc = ifs.space[c]
      if i == start and spc then i = i + 1 start = i
      elseif count == 1 then count = 0 cut = i i = i + 1
      else
        out[#out + 1] = sub(line, start, i - 1) count = count - 1
        i = i + 1
        while i <= n do
          local d = byte(line, i)
          if prot[i] or not ifs[d] then break end
          if not ifs.space[d] then if not spc then break end spc = false end
          i = i + 1
        end
        start = i
      end
    end
  end
  if start <= n then out[#out + 1] = sub(line, start, (cut or n + 1) - 1) end
  return out
end
local GOOD = setmetatable({}, { __mode = 'k' })                          -- names already looked at
C.read = function(st, a, input, _, err)
  local rawmode, delim, limit, names, array, k = false, '\n', nil, {}, nil, 2
  while a[k] and find(a[k], '^%-.') do
    local s, i = a[k], 2
    if s == '--' then k = k + 1 break end
    while i <= #s do
      local c = sub(s, i, i)
      if c == 'r' then rawmode = true
      elseif c == 'p' or c == 'd' or c == 'n' or c == 'N' or c == 't' or c == 'a' or c == 'u' or c == 'i' then       -- dash knows -p only; the others are of bash
        local v = sub(s, i + 1) if v == '' then k = k + 1 v = a[k] end
        if c == 'd' then delim = v == '' and '\0' or sub(v or '', 1, 1) elseif c == 'n' or c == 'N' then limit = math.tointeger(tonumber(v)) elseif c == 'a' then array = v elseif c == 'u' then input = st.fds[tonumber(v) or 0] end
        break
      elseif c ~= 's' and c ~= 'e' then if st.bash then warn(st, '-' .. c .. ': invalid option') return 2 end fail(st, 'Illegal option -' .. c) end
      i = i + 1
    end
    k = k + 1
  end
  for i = k, #a do names[#names + 1] = a[i] end
  if #names == 0 and not array and not st.bash and k == 2 then fail(st, 'arg count') end
  if type(input) ~= 'table' then
    if input == false or input == nil then warn(st, st.bash and 'read error: 0: Bad file descriptor' or '0: Bad file descriptor') return st.bash and 1 or 2 end
    input = L.reader(input)
  end
  local line, ended = input:line(delim, limit)
  local prot = EMPTY
  if not rawmode and find(line, '\\', 1, true) then
    local t, p, i = {}, 0, 1
    prot = {}
    while i <= #line do
      local c = sub(line, i, i)
      if c == '\\' then
        if i == #line then                                               -- "\ newline": the next line belongs to it
          if not ended then break end
          local more more, ended = input:line(delim) line = more i = 1
        else i = i + 1 c = sub(line, i, i) p = p + 1 t[p] = c prot[p] = true i = i + 1 end
      else p = p + 1 t[p] = c i = i + 1 end
    end
    line = concat(t)
  end
  if find(line, '\0', 1, true) then line = gsub(line, '%z', '') end
  if #names == 0 and not array then assign(st, 'REPLY', line) return ended and 0 or 1 end
  local ifs = L.ifs_of(st)
  if array then
    local t, v = protected_split(line, prot, ifs, math.huge, true), {} for i, s in ipairs(t) do v[i - 1] = s end assign(st, array, { v = v })
  else
    local t
    if #names == 1 and prot == EMPTY and ifs.white then
      local x, y = 1, #line while ifs[byte(line, x) or 256] do x = x + 1 end while y >= x and ifs[byte(line, y)] do y = y - 1 end t = { sub(line, x, y) }
    else t = protected_split(line, prot, ifs, #names, st.bash) end
    for i, n in ipairs(names) do
      if not GOOD[n] and not find(n, '^[%a_][%w_]*$') then if st.bash then warn(st, "`" .. n .. "': not a valid identifier") return 1 end fail(st, n .. ': bad variable name') end
      GOOD[n] = true assign(st, n, t[i] or '')
    end
  end
  return ended and 0 or 1
end
C.mapfile = function(st, a, input)
  local keep, name, k = true, 'MAPFILE', 2
  while a[k] and find(a[k], '^%-') do if a[k] == '-t' then keep = false elseif find(a[k], '^%-[dnOsuCc]$') then k = k + 1 end k = k + 1 end
  name = a[k] or name
  local v, n = {}, 0
  if type(input) == 'table' then for _, l, nl in input:records() do v[n] = l .. (keep and nl and '\n' or '') n = n + 1 end end
  assign(st, name, { v = v })
end
C.readarray = C.mapfile

-- ---------- jobs and signals ----------
local SIGNALS = sys.utsname and (sys.utsname() or {}).sysname ~= 'Linux' and { [0] = 'EXIT', 'HUP', 'INT', 'QUIT', 'ILL', 'TRAP', 'ABRT', 'EMT', 'FPE', 'KILL', 'BUS', 'SEGV', 'SYS', 'PIPE', 'ALRM', 'TERM', 'URG', 'STOP', 'TSTP', 'CONT', 'CHLD', 'TTIN', 'TTOU', 'IO', 'XCPU', 'XFSZ', 'VTALRM', 'PROF', 'WINCH', 'INFO', 'USR1', 'USR2' }
  or { [0] = 'EXIT', 'HUP', 'INT', 'QUIT', 'ILL', 'TRAP', 'ABRT', 'BUS', 'FPE', 'KILL', 'USR1', 'SEGV', 'USR2', 'PIPE', 'ALRM', 'TERM', 'STKFLT', 'CHLD', 'CONT', 'STOP', 'TSTP', 'TTIN', 'TTOU', 'URG', 'XCPU', 'XFSZ', 'VTALRM', 'PROF', 'WINCH', 'IO', 'PWR', 'SYS' }
local NUMBER = {} for k, v in next, SIGNALS do NUMBER[v] = k end
L.SIGNALS, L.NUMBER = SIGNALS, NUMBER
local QUIETLY = { CHLD = true, CONT = true, URG = true, WINCH = true, STOP = true, TSTP = true, TTIN = true, TTOU = true, INFO = true }       -- these do not end a program
local function signal_name(st, s, least)                                 -- "TERM", "15", "SIGTERM" (bash) -> name
  local n = find(s, '^%d+$') and tonumber(s)
  if n then return n >= least and SIGNALS[n] or nil end
  s = s:upper() if st.bash or least == 1 then s = gsub(s, '^SIG', '') end
  if NUMBER[s] and NUMBER[s] >= least or st.bash and (s == 'ERR' or s == 'RETURN' or s == 'DEBUG') then return s end
end
C.trap = function(st, a, _, out, err)
  local k = 2
  if a[k] == '-p' then k = 3 elseif a[k] == '--' then k = 3 end
  if not a[k] or a[2] == '-p' then
    local only = a[2] == '-p' and a[3] and {} if only then for i = 3, #a do only[signal_name(st, a[i], 0) or ''] = true end end
    local names = L.chain(st.traps) table.sort(names, function(x, y) return (NUMBER[x] or 99) < (NUMBER[y] or 99) end)
    for _, n in ipairs(names) do if st.traps[n] and (not only or only[n]) then out('trap -- ' .. (st.bash and L.quote(st.traps[n], true) or single_quote(st.traps[n])) .. ' ' .. (st.bash and NUMBER[n] and n ~= 'EXIT' and 'SIG' or '') .. n .. '\n') end end
    return 0
  end
  local action = a[k + 1] and a[k] or '-'
  if a[k + 1] then k = k + 1 end
  local code = 0
  for i = k, #a do
    local n = signal_name(st, a[i], 0)
    if not n then if st.bash then warn(st, a[i] .. ': invalid signal specification') else err('trap: ' .. a[i] .. ': bad trap\n') return 1 end code = 1
    else
      if action == '-' then st.traps[n] = false else st.traps[n] = action end
      if action == '' or st.ignored then local t = {} for x, v in next, st.ignored or {} do t[x] = v end t[n] = action == '' and '' or nil st.ignored = t end
    end
  end
  return code
end
local function job_of(st, s, all)                                        -- "%1", "%%", a number we gave
  local n = match(s, '^%%(%d+)$')
  if n then return st.jobs[tonumber(n)] end
  if find(s, '^%%[%%+]?$') then return st.jobs[#st.jobs] elseif s == '%-' then return st.jobs[#st.jobs - 1] end
  for _, j in ipairs(all and st.root.jobs or st.jobs) do if tostring(j.pid) == s then return j end end
end
C.kill = function(st, a, _, out, err)
  local name, k = 'TERM', 2
  local function usage() if st.bash then err('kill: usage: kill [-s sigspec | -n signum | -sigspec] pid | jobspec ... or kill -l [sigspec]\n') return 2 end fail(st, 'Usage: kill [-s sigspec | -signum | -sigspec] [pid | job]... or\nkill -l [exitstatus]') end
  if not a[2] then return usage() end
  if a[2] == '-l' then
    if a[3] then
      for i = 3, #a do
        local n = tonumber(a[i])
        if n then n = SIGNALS[n > 128 and n - 128 or n] else n = NUMBER[(gsub(a[i]:upper(), '^SIG', ''))] end
        if not n then if st.bash then fail(st, a[i] .. ': invalid signal specification') end fail(st, 'invalid signal number or exit status: ' .. a[i]) end
        out(n .. '\n')
      end
    elseif st.bash then local t = {} for i = 1, #SIGNALS do t[#t + 1] = ('%2d) SIG%s%s'):format(i, SIGNALS[i], i % 5 == 0 and '\n' or '\t') end out(gsub(concat(t), '\t$', '\n'))
    else out('0\n') for i = 1, #SIGNALS do out(SIGNALS[i] .. '\n') end end
    return 0
  end
  if find(a[2], '^%-.') and a[2] ~= '--' then
    local s = a[2] == '-s' and a[3] or a[2] == '-n' and a[3] or sub(a[2], 2)
    if a[2] == '-s' or a[2] == '-n' then k = 4 else k = 3 end
    name = s == '0' and 0 or signal_name(st, s or '', 1)
    if not name then if st.bash then fail(st, s .. ': invalid signal specification') end fail(st, 'invalid signal number or name: ' .. tostring(s)) end
  end
  if a[k] == '--' then k = k + 1 end
  if not a[k] then return usage() end
  local code, me = 0, tostring(sys.getpid())
  for i = k, #a do
    local s = a[i]
    local job = job_of(st, s, true)
    local function complain(e) if st.bash then warn(st, (find(s, '^%%') and s .. ': no such job') or '(' .. s .. ') - ' .. e) else warn(st, e .. '\n') end code = 1 end
    if job then
      if not L.alive(job) then complain('No such process')
      elseif name ~= 0 and not QUIETLY[name] then coroutine.close(job.co) job.code = 128 + NUMBER[name] end
    elseif find(s, '^%%') then if st.bash then complain('') else fail(st, 'No such job: ' .. s) end
    elseif not find(s, '^%-?%d+$') then if st.bash then warn(st, s .. ': arguments must be process or job IDs') code = 1 else fail(st, 'Illegal number: ' .. s) end
    elseif s == me and st.root.self then                                 -- this shell, not the application. A shell knows its number from $$ alone: the same number written out is the script's own process, which sys.kill ends
      if name ~= 0 then
        local t = st.root.st.traps[name]
        if t and t ~= '' then st.root.signals[name] = true st.root.signaled = true
        elseif t ~= '' and not QUIETLY[name] then error({ exit = 128 + NUMBER[name], killed = true }, 0) end
      end
    else
      local ok, e, c
      if N.kill and tonumber(s) and (tonumber(s) < 0 or name == 0) then ok, e = N.kill(tonumber(s), name == 0 and 0 or NUMBER[name]) else ok, e = sys.kill(tonumber(s), name == 0 and 0 or NUMBER[name]) end
      if not ok then complain(find(tostring(e), '[Pp]ermit') and 'Operation not permitted' or 'No such process') end
    end
  end
  return code
end
C.wait = function(st, a)
  local code = 0
  if a[2] then
    for i = 2, #a do
      if not find(a[i], '^%-') then
        local job = job_of(st, a[i])
        if job then code = L.finish(st, job)
        else
          if st.bash then warn(st, find(a[i], '^%d+$') and 'pid ' .. a[i] .. ' is not a child of this shell' or a[i] .. ': no such job') elseif find(a[i], '^%%') then fail(st, 'No such job: ' .. a[i]) elseif not find(a[i], '^%d+$') then fail(st, 'Illegal number: ' .. a[i]) end
          code = 127
        end
      end
    end
    return code
  end
  for _, job in ipairs(st.jobs) do L.finish(st, job) end
  return 0
end
C.jobs = function(st, a, _, out)
  for i, j in ipairs(st.jobs) do if L.alive(j) then if a[2] == '-p' then out(j.pid .. '\n') else out(('[%d] %s Running                    \n'):format(i, i == #st.jobs and '+' or i == #st.jobs - 1 and '-' or ' ')) end end end
end
C.fg = function(st, a) local j = a[2] and job_of(st, a[2]) or st.jobs[#st.jobs] if not j then fail(st, st.bash and 'no job control' or 'No current job') end return L.finish(st, j) end
C.bg = function(st, a) if not (a[2] and job_of(st, a[2]) or st.jobs[#st.jobs]) then fail(st, st.bash and 'no job control' or 'No current job') end end
C.times = function(_, _, _, out) local t = os.clock() local s = ('%dm%fs 0m%fs\n'):format(t // 60, t % 60, 0) out(s .. s) end
local LIMITS = { { 't', 'time', 'seconds', 1, 'CPU' }, { 'f', 'file', 'blocks', 512, 'FSIZE' }, { 'd', 'data', 'kbytes', 1024, 'DATA' }, { 's', 'stack', 'kbytes', 1024, 'STACK' }, { 'c', 'coredump', 'blocks', 512, 'CORE' }, { 'n', 'nofiles', '', 1, 'NOFILE' }, { 'v', 'vmemory', 'kbytes', 1024, 'AS' } }
C.ulimit = function(_, a, _, out)                                        -- shows; new values are accepted and left aside: they would be the ones of the whole application
  local ok, R = pcall(require, 'posix.sys.resource')
  local function value(l) local r = ok and R.getrlimit and R['RLIMIT_' .. l[5]] and R.getrlimit(R['RLIMIT_' .. l[5]]) local v = r and r.rlim_cur if not v or v < 0 or v >= 1 << 62 then return 'unlimited' end return tostring(v // l[4]) end
  local want = 'f'
  for i = 2, #a do
    local c = match(a[i], '^%-[HS]*(%a?)$')
    if not c then return 0 end
    if c == 'a' then for _, l in ipairs(LIMITS) do out(('%-21s%s\n'):format(l[2] .. '(' .. l[3] .. ')', value(l))) end return 0 end
    if c ~= '' then want = c end
  end
  for _, l in ipairs(LIMITS) do if l[1] == want then out(value(l) .. '\n') end end
end
function L.saveumask(st)
  if not st.umask then local S = require('posix.sys.stat') local m = S.umask(18) S.umask(m) st.umask = m end
end
function L.setumask(m) require('posix.sys.stat').umask(m) end
function L.process(st, p)                                                -- <(…) and >(…): a file in between; the commands of >(…) run when the command is done
  local dir = get(st, 'TMPDIR') or '/tmp'
  local fd, path = require('posix.stdlib').mkstemp(dir .. '/sh.XXXXXX')
  if not fd then fail(st, 'cannot create a file in ' .. dir) end
  N.close(fd)
  if p.sub_ == '<' then file.writes(path, L.capture(st, p.c)) else st.after = st.after or {} st.after[#st.after + 1] = { path = path, body = p.c } end
  local h = { close = function() os.remove(path) end } st.root.handles[#st.root.handles + 1] = h
  return path
end
function L.afterwards(st)
  local list = st.after st.after = nil
  for _, x in ipairs(list) do
    local s = L.substate(st) s.fds = L.kept(st.fds, {}, { [0] = L.reader(file.reads(x.path) or '') })
    L.subrun(s, x.body, false)
  end
end
return BUILTIN

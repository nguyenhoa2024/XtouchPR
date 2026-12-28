-- Parts of std.lua that are read when a script first uses them: argchecker, make_print, table_deep, functor, dpopen, tasks, background programs. See compat.h.
local P, N, H = ...
local X = {}
local check, where, run, status, cbad = H.check, H.where, H.run, H.status, H.cbad
local getinfo = debug.getinfo

-- ---------- argchecker ----------
-- check_value(number, type, ...), check_value_ex(function name, number, argument name, type, ...): the value of that argument of `...`; the same with a default before `...`: opt_value, opt_value_ex.
-- bad_arg(function name, number, argument name, wanted, got [, level]) raises. The error names the function that asked as the calling line does and stands at that line.
do
  local getinfo, mtype, tointeger = debug.getinfo, math.type, math.tointeger
  local function blame(level, field, n, mean, want, have)
    local at = getinfo(level + 3, 'n') local as = at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'" .. (field or '?') .. "'"
    error(('bad argument #%d%s to %s (%s expected, got %s)'):format(n, mean, as, want, have), level + 4)
  end
  local function own(i, label, fn, want, v) if type(v) == want then return end error(where(i, label, fn, 2) .. ' (' .. want .. ' expected, got ' .. type(v) .. ')', 3) end
  local function default(i, fn, kind, v) if v == nil or kind:find(type(v), 1, true) or kind:find('integer', 1, true) and tointeger(tonumber(v)) then return end error(where(i, 'default_val', fn, 2) .. ' (' .. kind .. ' expected, got ' .. type(v) .. ')', 3) end
  local function take(kind, v)                                           -- a type of the list as it is, then what can be turned into one
    local t = type(v) if kind:find(t, 1, true) then return true, v end if t ~= 'number' and t ~= 'string' then return false end
    local n = tonumber(v) local i = n and tointeger(n) if i and kind:find('integer', 1, true) then return true, i end
    if t == 'string' then return n ~= nil and kind:find('number', 1, true) ~= nil, n end return kind:find('string', 1, true) ~= nil, tostring(v)
  end
  local function got(n, v, ...) if n > select('#', ...) then return 'no value' end return mtype(v) or type(v) end
  local A = {}
  function A.bad_arg(field, n, mean, want, have, level) level = tonumber(level) or 0 blame(level, field, n, tostring(mean), tostring(want), tostring(have)) end
  function A.check_value(n, kind, ...)
    own(1, 'arg_count', 'check_value', 'number', n) own(2, 'expected_type', 'check_value', 'string', kind)
    local v = (select(n, ...)) local ok, x = false, nil if n <= select('#', ...) then ok, x = take(kind, v) end if ok then return x end blame(0, nil, n, '', kind, got(n, v, ...))
  end
  function A.check_value_ex(field, n, mean, kind, ...)
    own(1, 'field', 'check_value_ex', 'string', field) own(2, 'arg_count', 'check_value_ex', 'number', n) own(3, 'mean', 'check_value_ex', 'string', mean) own(4, 'expected_type', 'check_value_ex', 'string', kind)
    local v = (select(n, ...)) local ok, x = false, nil if n <= select('#', ...) then ok, x = take(kind, v) end if ok then return x end blame(0, field, n, mean, kind, got(n, v, ...))
  end
  function A.opt_value(n, kind, default_val, ...)
    own(1, 'arg_count', 'opt_value', 'number', n) own(2, 'expected_type', 'opt_value', 'string', kind) default(3, 'opt_value', kind, default_val)
    local v = (select(n, ...)) if v == nil then return default_val end local ok, x = take(kind, v) if ok then return x end blame(0, nil, n, '', 'opt.' .. kind, got(n, v, ...))
  end
  function A.opt_value_ex(field, n, mean, kind, default_val, ...)
    own(1, 'field', 'opt_value_ex', 'string', field) own(2, 'arg_count', 'opt_value_ex', 'number', n) own(3, 'mean', 'opt_value_ex', 'string', mean) own(4, 'expected_type', 'opt_value_ex', 'string', kind) default(5, 'opt_value_ex', kind, default_val)
    local v = (select(n, ...)) if v == nil then return default_val end local ok, x = take(kind, v) if ok then return x end blame(0, field, n, mean, 'opt.' .. kind, got(n, v, ...))
  end
  X.argchecker = A
end

-- ---------- json2: the original's second JSON module, which writes as NSJSONSerialization does ----------
do
  local null = json.null
  local ESC = { ['"'] = '\\"', ['\\'] = '\\\\', ['/'] = '\\/', ['\b'] = '\\b', ['\f'] = '\\f', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
  local function good(s) return utf8.len(s) and not s:find('\237[\160-\191]') end                       -- half pairs are no UTF-8 there
  local function word(s)
    if not good(s) then s = 'data:application/octet-stream;base64,' .. s:base64_encode() end return '"' .. s:gsub('[%c"\\/]', function(c) return ESC[c] or c ~= '\127' and ('\\u%04x'):format(c:byte()) or c end) .. '"'
  end
  local function number(v)
    if math.type(v) == 'integer' then return ('%d'):format(v) end if v ~= v or v == math.huge or v == -math.huge then error('Invalid number value (' .. (v ~= v and 'NaN' or 'infinite') .. ') in JSON write', 0) end
    local n = math.tointeger(v) if n then return ('%d'):format(n) end return ('%.17g'):format(v)
  end
  local function write(v, pad, depth)                                                                -- nil: a value JSON has no word for, it is left out
    local t = type(v) if v == null then return 'null' elseif t == 'boolean' then return tostring(v) elseif t == 'number' then return number(v) elseif t == 'string' then return word(v) elseif t ~= 'table' then return nil end
    if depth > 200 then error('json2.encode: nested too deeply', 0) end
    local list, inner, out = next(v) ~= nil or getmetatable(v) == json.array_mt, pad .. '  ', {} for k in pairs(v) do if math.type(k) ~= 'integer' or k < 1 then list = false break end end
    if list then for i = 1, #v do local s = v[i] ~= nil and write(v[i], inner, depth + 1) if s then out[#out + 1] = inner .. s end end return '[\n' .. table.concat(out, ',\n') .. '\n' .. pad .. ']' end
    for k, x in pairs(v) do local s = write(x, inner, depth + 1) if s then out[#out + 1] = inner .. word(k == true and '1' or k == false and '0' or tostring(k)) .. ' : ' .. s end end
    return '{\n' .. table.concat(out, ',\n') .. '\n' .. pad .. '}'
  end
  -- decode: the rules and words of NSJSONSerialization. The first of equal keys counts, a comma may be the last thing in a list, texts end at a NUL.
  local ARRAY, UNESC, WORDS = json.array_mt, { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }, { t = { 'true', true }, f = { 'false', false }, n = { 'null', null } }
  local function fail(what, at) error({ what, at }, 0) end                                           -- at: counted from 0
  local function text(s, i)                                                                          -- i: the opening quote
    local q = s:find('["\\%c\128-\255]', i + 1) if q and s:byte(q) == 34 then return s:sub(i + 1, q - 1), q + 1 end      -- nearly every text
    local out, from, p = nil, i + 1, i + 1
    if p > #s then fail('Unexpected end of file during string parse', i - 1) end
    while true do                                                                                    -- control characters are looked for first
      p = s:find('["\\%c]', p) if not p then fail('Unterminated string', i - 1) end local c = s:byte(p) if c == 34 then break end if c ~= 92 and c ~= 127 then fail('Unescaped control character', p - 1) end p = p + (c == 92 and 2 or 1)
    end
    p = i + 1
    while true do
      p = s:find('["\\%c]', p) if not p then fail('Unterminated string', i - 1) end local c = s:byte(p)
      if c == 34 then
        local v = s:sub(from, p - 1) if out then out[#out + 1] = v v = table.concat(out) end if not good(v) then fail('Unable to convert data to string', i - 1) end
        local z = v:find('\0', 1, true) return z and v:sub(1, z - 1) or v, p + 1
      elseif c == 127 then p = p + 1
      else
        out = out or {} out[#out + 1] = s:sub(from, p - 1) local e = s:sub(p + 1, p + 1) local u = UNESC[e] from = p + 2
        if e == 'u' then
          local function hex(q) local h = s:match('^%x%x%x%x', q) if h then return tonumber(h, 16) end local at = s:find('%X', q) if not at or s:byte(at) == 34 then fail('Unterminated string', i - 1) end fail('Invalid hex digit in unicode escape sequence', at - 1) end
          local h = hex(p + 2) from = p + 6
          if h >= 0xDC00 and h < 0xE000 then fail('Unable to convert hex escape sequence (no high character) to UTF8-encoded character.', p - 1) end
          if h >= 0xD800 and h < 0xDC00 then
            if s:sub(from, from + 1) ~= '\\u' then fail('Unexpected end of file during string parse (expected low-surrogate code point but did not find one).', p - 1) end
            local l = hex(from + 2) if l < 0xDC00 or l > 0xDFFF then fail('Invalid surrogate pair in unicode escape sequence', p - 1) end
            h = 0x10000 + ((h - 0xD800) << 10) + l - 0xDC00 from = from + 6
          end
          u = utf8.char(h)
        elseif not u then fail('Invalid escape sequence', p - 1) end
        out[#out + 1] = u p = from
      end
    end
  end
  local function digits(s, i)
    local q = s:match('^%d+()', i) if q and q - i < 19 and (q - i == 1 or s:byte(i) ~= 48) then local c = s:byte(q) if c ~= 46 and c ~= 69 and c ~= 101 then return math.tointeger(tonumber(s:sub(i, q - 1))), q end
      if c == 46 then q = s:match('^%d+()', q + 1) if q and q - i < 40 then c = s:byte(q) if c ~= 69 and c ~= 101 then return tonumber(s:sub(i, q - 1)), q end end end
    end
    local p = i if s:byte(p) == 45 then p = p + 1 end local a, b = s:find('^%d+', p) if not a then fail('Number with minus sign but no digits', math.min(p, #s) - 1) end
    if b > a and s:byte(a) == 48 then fail('Number with leading zero', a) end p = b + 1 local whole = true
    if s:byte(p) == 46 then whole = false a, b = s:find('^%d+', p + 1) if not a then fail('Number with decimal point but no additional digits', math.min(p, #s - 1)) end p = b + 1 end
    if s:find('^[eE]', p) then whole = false a, b = s:find('^[+-]?%d+', p + 1) if not a then fail("Number with 'e' but no additional digits", math.min(p, #s - 1)) end p = b + 1 end
    local w, neg = s:sub(i, p - 1), s:byte(i) == 45
    if whole then
      if #w < 19 then return math.tointeger(tonumber(w)), p end local top = neg and '-9223372036854775808' or '18446744073709551615'                 -- 2^63 to 2^64 - 1 turn negative there
      if #w < 20 or #w == 20 and w <= top then local n = 0 for c in w:gmatch('%d') do n = n * 10 + tonumber(c) end return neg and -n or n, p end
    end
    local v = tonumber(whole and w .. '.0' or w) * 1.0 if v == math.huge or v == -math.huge then fail('Number wound up as NaN', i - 1) end return v, p
  end
  local function next_(s, i) local c = s:byte(i) if c and c > 32 then return i end return s:find('[^ \t\r\n]', i) end
  local function value(s, i, depth)
    i = next_(s, i) if not i then fail('Unexpected end of file during JSON parse.', #s - 1) end local c = s:byte(i)
    if c == 34 then return text(s, i) elseif c == 45 or c >= 48 and c <= 57 then return digits(s, i)
    elseif c == 91 or c == 123 then
      if depth >= 512 then fail('Too many nested arrays or dictionaries', i) end local out, n, close = {}, 0, c == 91 and 93 or 125 if c == 91 then setmetatable(out, ARRAY) end
      local what = c == 91 and 'Badly formed array' or 'Badly formed object' i = i + 1
      while true do
        i = next_(s, i) if not i then fail('Unexpected end of file during JSON parse.', #s - 1) end if s:byte(i) == close then return out, i + 1 end
        local v if c == 91 then v, i = value(s, i, depth + 1) n = n + 1 out[n] = v
        else
          if s:byte(i) ~= 34 then fail('No string key for value in object', i - 1) end local k k, i = text(s, i)
          i = next_(s, i) if not i then fail('Unexpected end of file', #s) end if s:byte(i) ~= 58 then fail('No value for key in object', i - 1) end
          v, i = value(s, i + 1, depth + 1) if out[k] == nil then out[k] = v end
        end
        i = next_(s, i) if not i then fail('Unexpected end of file', #s) end local d = s:byte(i) if d == close then return out, i + 1 elseif d ~= 44 then fail(what, i - 1) end i = i + 1
      end
    end
    local w = WORDS[c < 128 and string.char(c) or ''] if not w then fail('Invalid value', i - 1) end
    if #s - i + 1 < #w[1] then fail('Unexpected end of file during JSON parse.', i - 1) end if s:sub(i, i + #w[1] - 1) ~= w[1] then fail(("Something looked like a '%s' but wasn't"):format(w[1]), i - 1) end return w[2], i + #w[1]
  end
  local function narrow(s)                                                                           -- UTF-16 with a mark in front
    local le = s:sub(1, 2) == '\255\254' if not le and s:sub(1, 2) ~= '\254\255' then return s:sub(1, 3) == '\239\187\191' and s:sub(4) or s end
    local out, hi = {}, nil for a, b in s:sub(3):gmatch('(.)(.)') do local n = le and a:byte() | b:byte() << 8 or b:byte() | a:byte() << 8
      if n >= 0xD800 and n < 0xDC00 then hi = n elseif hi then out[#out + 1] = utf8.char(0x10000 + ((hi - 0xD800) << 10) + ((n - 0xDC00) & 1023)) hi = nil else out[#out + 1] = utf8.char(n) end end
    return table.concat(out)
  end
  local function decode(s)
    local function no(m, at) return nil, ('Error Domain=NSCocoaErrorDomain Code=3840 "%s" UserInfo={NSDebugDescription=%s%s}'):format(m, m, at and ', NSJSONSerializationErrorIndex=' .. at or '') end
    if s == '' then return no 'Unable to parse empty data.' end s = narrow(s) if not s:find('[^ \t\r\n]') then return no(('JSON text did not have any content around line 1, column %d.'):format(#s), #s) end
    local ok, v, i = pcall(value, s, 1, 0) if ok then i = s:find('[^ \t\r\n]', i) if not i then return v end v = { 'Garbage at end', i - 1 } elseif type(v) ~= 'table' or not v[2] then error(v, 0) end
    local head = s:sub(1, v[2]) local _, lines = head:gsub('\n', '') return no(('%s around line %d, column %d.'):format(v[1], lines + 1, #head:match('[^\n]*$')), v[2])
  end
  X.json2 = { _VERSION = '0.4', null = null, decode = function(...) local s = ... if type(s) == 'number' then s = tostring(s) elseif type(s) ~= 'string' then cbad(1, 'json2.decode', 'string', select('#', ...), s) end return decode(s) end,
    encode = function(v)
      local t = type(v) if v == nil or t == 'function' or t == 'thread' or t == 'userdata' and v ~= null then return nil, 'Error Domain=NSJSONSerializationErrorDomain Code=8 "unsupported lua types" UserInfo={NSLocalizedFailureReason=unsupported lua types}' end
      if t ~= 'table' then return nil, '*** +[NSJSONSerialization dataWithJSONObject:options:error:]: Invalid top-level type in JSON write' end
      local ok, s = pcall(write, v, '', 1) if ok then return s end return nil, s
    end }
end

-- ---------- table_deep ----------
X.table_deep = { deep_copy = table.deep_copy, deep_dump = table.deep_dump, deep_print = table.deep_print, load_string = table.load_string,
  dump_t = function(t, compact)
    if t == nil then error('table index is nil') elseif type(t) ~= 'table' then error(("bad argument #1 to 'for iterator' (table expected, got %s)"):format(type(t))) end      -- the original's words
    return (table.deep_dump(t, compact and true or false):gsub('^return ', '')) end }

-- ---------- functor: callable tables and argument binding, as observed ----------
do
  local M, PH, index, made = { argth = X.argchecker }, {}, setmetatable({}, { __mode = 'k' }), {}
  function PH.__tostring(p) return ('placeholder: %p'):format(p) end
  local function callable(v) if type(v) == 'function' then return true end local m = getmetatable(v) return m and type(m.__call) == 'function' end
  M.is = function(v) return callable(v) end
  M.placeholders = function(...)                                         -- (i): the place holder number i, the same one every time
    local i = ... if type(i) ~= 'number' then cbad(1, '?', 'number', select('#', ...), i) end local n = math.tointeger(i)
    if not n then error('invalid placeholders index (integer expected, got float)', 2) end if n < 1 or n > 1000 then error(('invalid placeholders index (1~1000 expected, got %d)'):format(n), 2) end
    local p = made[n] if not p then p = setmetatable({}, PH) made[n], index[p] = p, n end return p
  end
  -- bind(f, a, _2, _1): a function; its arguments go to the places, those without a place are dropped. The list ends where `#` ends it: a nil in the middle can cut it off.
  M.bind = function(...)
    local f, n = ..., select('#', ...) - 1 if not callable(f) then cbad(1, '?', 'functor', n + 1, f) end
    local bound, at, need = { select(2, ...) }, {}, 0 for i = 1, n do local k = index[bound[i]] if k then at[k] = i if k > need then need = k end end end
    for k = 1, need do if not at[k] then local me = getinfo(1, 'n') error(("bad argument #%d to '%s' (placeholders are not continuous)"):format(at[need], me and me.name or '?'), 2) end end
    local from = getinfo(2, 'l') local line = from and from.currentline or -1
    return function(...)
      local k = select('#', ...) if k < need then local me = getinfo(1, 'n') error(("error in closure '%s' (bind at line %d) : need %d params, got %d"):format(me and me.name or '?', line, need, k), 2) end
      local call, args = { ... }, {} for i = 1, n do local b = bound[i] local p = b ~= nil and index[b] if p then args[i] = call[p] else args[i] = b end end return f(table.unpack(args))
    end
  end
  -- functor(f) gives a table that calls f with itself first; its fields are the global names.
  local function make(...) local _, f = ... if type(f) ~= 'function' then cbad(1, '?', 'function', select('#', ...) - 1, f) end return setmetatable({}, { __call = f, __index = _G }) end
  function X.open_functor(t) return setmetatable(t, { __index = M, __newindex = function() end, __call = make }) end
end
X.functor = functor                                                      -- the global table; its content comes with open_functor

-- ---------- programs in the background ----------
local function program(cmd, opts)                                        -- a shell command (string) or {program, argument, …} -> pid | nil, message, errno
  if type(cmd) == 'table' then local a = {} for i = 1, #cmd do a[i] = tostring(cmd[i]) end if #a == 0 then return nil, 'no program given' end return N.spawn(a[1], a, opts) end
  local sh = H.shell(cmd) if sh then return N.spawn(sh, { sh, '-c', cmd }, opts) end
  local a, plain = {}, not cmd:find('[^%w%s%./_%-=,:@%%%+]') if plain then for w in cmd:gmatch('%S+') do a[#a + 1] = w end end
  if plain and a[1] and N.which(a[1]) then return N.spawn(a[1], a, opts) end
  return nil, 'no shell on this device: only a program with plain arguments can run in the background'
end
-- (program, argument, …) as dpopen.start; one text alone may be a command, a table a program with its arguments. The original's own answers to a program were not tried out (it starts one even without an argument).
local function given(...) if select('#', ...) == 1 then return (...) end return { ... } end
function X.start_daemon(...) return program(given(...), { daemon = true }) end
function X.start_cmd_daemon(command) return program(command, { daemon = true }) end
function X.start_daemon_write(...)                                       -- (command, text for its standard input)
  local c, data = ... if type(c) ~= 'string' and type(c) ~= 'table' or type(data) ~= 'string' then return -1, 'start_daemon_write: a command and a text expected' end      -- no error in the original
  local r, w = N.pipe() if not r then return nil, w end local ok, pid, e, n = pcall(program, c, { daemon = true, stdin = r }) N.close(r) if not ok then N.close(w) error(pid, 0) end
  if not pid then N.close(w) return nil, e, n end N.write(w, data) N.close(w) return pid
end
X.root_state = N.root_state                                              -- () -> { pid, uid, who, errno, step, reason, starts, calls }: the process that does what the app is refused
function X.root_start(...) return program(given(...), { daemon = true, root = true }) end
function X.kill_all_children(signal) return N.kill_children(signal) end
-- iOS lets no application fork. There the text runs in a new process of this program with an engine of its own, as root: it gets the arguments, not the script's variables.
local HOME_ENV <const> = { HOME = '/var/mobile', CFFIXED_USER_HOME = '/var/mobile' }
local function plain(v, seen) local t = type(v) if t ~= 'table' then return t ~= 'function' and t ~= 'thread' and t ~= 'userdata' end if seen[v] then return false end seen[v] = true for k, x in next, v do if not plain(k, seen) or not plain(x, seen) then return false end end seen[v] = nil return true end
local function engine(code, ...)
  local a, exe = table.pack(...), N.exe_path() local n = a.n a.n = nil if not plain(a, {}) then return nil, 'fork_dostring: a function, an object or a cycle cannot be given to another process', 22 end
  local text = ('return assert(load(%q, "=fork"))(table.unpack(%s, 1, %d))'):format(code, X.table_deep.dump_t(a, true), n)
  local env = {} for _, l in ipairs(N.environ()) do local k, v = l:match('^([^=]*)=(.*)$') if k then env[k] = v end end for k, v in next, HOME_ENV do env[k] = v end
  local r, w = N.pipe() if not r then return nil, w end local log = N.open((XXT_LOG_PATH or '') .. '/engine.log', 'a')
  local pid, e, c = N.spawn(exe, { exe, '--engine', '-' }, { daemon = true, root = true, stdin = r, stdout = log, stderr = log, env = env }) N.close(r) if log then N.close(log) end
  if not pid then N.close(w) return nil, e, c end N.write(w, text) N.close(w) return pid
end
function X.fork_dostring(...)                                            -- runs the text in a child process; the child sees a copy of the script's data and must not use screen, touch or other app functions
  local code = ... local f, e = load(code, '=fork') if not f then return nil, e end
  local pid, why, n = N.fork() if not pid then if n ~= 1 then return nil, why, n end return engine(code, select(2, ...)) end if pid ~= 0 then return pid end
  local ok, err = pcall(f, select(2, ...)) if not ok then io.stderr:write(tostring(err), '\n') end return N.leave_child(ok and 0 or 1)
end
function X.run_with_mobile_sync(...)                                     -- (function, …) -> true, results | false, error: files and programs with the rights of "mobile"
  local before <const> = N.as_mobile(true) local back <close> = setmetatable({}, { __close = function() N.as_mobile(before) end })
  local r = table.pack(pcall(...)) if not r[1] and P.is_ctl(r[2]) then error(r[2], 0) end return table.unpack(r, 1, r.n)
end
function X.maxline_pcall(max, f, ...)                                    -- (lines, f, …): pcall that fails before the line after the first `lines` ones
  local fn, mask, count = debug.gethook() local n, limit = -1, tonumber(max)                   -- the line below is the first the hook sees
  debug.sethook(function() n = n + 1 if n > 0 and n > limit then debug.sethook() error(('too many line (max %d)'):format(math.floor(limit)), 2) end end, 'l')
  local r = table.pack(pcall(f, ...)) if fn then debug.sethook(fn, mask, count) else debug.sethook() end      -- on one line: the hook must not count ours
  return table.unpack(r, 1, r.n)
end
local function never(why) return function() return false, why end end

-- ---------- jobs: programs that go on without the application and come back when they end (iOS/RootJobs.c) ----------
-- launchd takes jobs from system programs only, so a small root process of ours keeps each of them, until launch_remove or a restart of the device. Assumed: the original's functions are C without
-- documentation; a description is accepted with launchd's own keys or the short ones of docs/ROOT-SYSTEM.md, as a table, as the path of a property list, or as (label, program, argument, …).
local function lost(fn, e) return false, fn .. ': ' .. tostring(e) end
-- Any text can name a job; its files are named by this form of it (the same in iOS/Daemons.swift).
local function key(label) local s = label:gsub('[^%w%._%-]', function(c) return ('%%%02X'):format(c:byte()) end):gsub('^%.', '%%2E') if #s > 200 or s == '' then s = 'sha.' .. utils.sha256(label) end return s end
local NOT = { 'StartInterval', 'StartCalendarInterval', 'WatchPaths', 'QueueDirectories', 'StartOnMount', 'Sockets', 'MachServices', 'LaunchEvents', 'inetdCompatibility', 'RootDirectory' }
local function submit(fn, t)
  for _, k in ipairs(NOT) do if t[k] ~= nil then return lost(fn, k .. ' is not supported') end end
  local label, argv, program = t.label or t.Label, t.argv or t.ProgramArguments, t.program or t.Program
  if type(argv) ~= 'table' then argv = {} end local list = {} for i = 1, #argv do list[i] = tostring(argv[i]) end if program ~= nil then list[1] = tostring(program) end
  if type(label) ~= 'string' or #list == 0 then return lost(fn, 'Label and ProgramArguments expected') end
  local user = t.UserName if user ~= nil and user ~= 'root' then return lost(fn, 'UserName: only "root"') end
  if list[1] ~= '@self' then local p, e = N.which(list[1]) if not p then return lost(fn, list[1] .. ': ' .. e) end list[1] = p end
  local keep = t.keep if keep == nil then keep = t.KeepAlive end
  if type(keep) == 'table' then if keep.SuccessfulExit == false then keep = 'failure' else return lost(fn, 'KeepAlive: only true, false or { SuccessfulExit = false }') end end
  if keep == nil or keep == true then keep = 'always' elseif keep == false then keep = 'never' end
  local env = {} for k, v in next, t.env or t.EnvironmentVariables or {} do env[tostring(k)] = tostring(v) end
  local r, e = P.root('job_submit', { label = key(label), argv = list, keep = keep, cwd = t.cwd or t.WorkingDirectory, stdout = t.stdout or t.StandardOutPath, stderr = t.stderr or t.StandardErrorPath, throttle = t.throttle or t.ThrottleInterval, replace = t.replace == true, env = next(env) and env or nil })
  if r then return true, r.pid end return lost(fn, e)
end
function X.launch_submit(...)
  local v = ... if type(v) ~= 'string' and type(v) ~= 'table' then return -1, 'launch_submit: a job description expected' end if type(v) == 'table' then return submit('launch_submit', v) end      -- -1: seen in the original
  if select('#', ...) == 1 then local t, e = plist.read(v) if type(t) ~= 'table' then return lost('launch_submit', e or v .. ': no job description') end return submit('launch_submit', t) end
  local argv = select(2, ...) if type(argv) ~= 'table' then argv = { select(2, ...) } end return submit('launch_submit', { label = v, argv = argv })
end
function X.launch_remove(...) local ok, e = P.root('job_remove', { label = key(check(1, 'label', 'launch_remove', 'string', ...)) }) if ok then return true end return lost('launch_remove', e) end
function X.launch_list(...)                                              -- ([label]) -> { { label, supervisor, pid, starts, status, keep, argv }, … }
  local label = check(1, 'label', 'launch_list', 'opt.string', (...)) local t, e = P.root('job_list', { label = label and key(label) }) if not t then return nil, 'launch_list: ' .. e end
  for _, j in ipairs(t.jobs) do j.label = label or tostring(j.label):gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end) end return t.jobs
end
local function daemon_of(fn, ...)                                        -- a file, or a name in the folder "daemons" -> job name, complete path
  local p = check(1, 'path', fn, 'string', ...) if p:sub(1, 1) ~= '/' then p = (XXT_DAEMONS_PATH or '') .. '/' .. p end if lfs.attributes(p, 'mode') == nil and lfs.attributes(p .. '.lua', 'mode') then p = p .. '.lua' end
  p = sys.realpath(p) or p local label = 'lua.' .. p:gsub('^/private', ''):gsub('^/', '') return label, p
end
function X.launch_start_lua_daemon(...)                                  -- the script runs as root in an engine of its own, without this application; started again when it ends with an error
  local label, p = daemon_of('launch_start_lua_daemon', ...) if lfs.attributes(p, 'mode') ~= 'file' then return lost('launch_start_lua_daemon', p .. ': no such file') end
  local log = XXT_LOG_PATH and (sys.realpath(XXT_LOG_PATH) or XXT_LOG_PATH) .. '/daemon-' .. p:match('[^/]*$'):gsub('%.lua$', '') .. '.log'
  return submit('launch_start_lua_daemon', { label = label, argv = { '@self', '--engine', p }, env = HOME_ENV, keep = 'failure', stdout = log, stderr = log })
end
function X.launch_stop_lua_daemon(...) local label = daemon_of('launch_stop_lua_daemon', ...) local ok, e = P.root('job_remove', { label = key(label) }) if ok then return true end return lost('launch_stop_lua_daemon', e) end
function X.root_system(...) return P.root(check(1, 'op', 'root_system', 'string', ...), check(2, 'spec', 'root_system', 'opt.table', (select(2, ...)))) end      -- docs/ROOT-SYSTEM.md
X.xxtouch_restart, X.xxtouch_start_watcher = never('XtouchPR has no separate service to restart'), never('XtouchPR has no watcher program')
function X.xxtouch_ping() return sys.getpid() end                         -- the number of the service's process: the engine that answers is the service
function X.fix_xxt_dirs_permissions()                                    -- the app's own folders become readable and writable for their owner again
  local bad for _, d in ipairs { XXT_HOME_PATH, XXT_LUA_PATH, XXT_SCRIPTS_PATH, XXT_RES_PATH, XXT_LOG_PATH, XXT_LIB_PATH, XXT_CACHES_PATH, XXT_MODELS_PATH } do
    if d and lfs.attributes(d, 'mode') == 'directory' and not (N.access(d, 6) and N.access(d, 1)) then local ok, e = (P.raw or sys).lchmod(d, 493) if not ok then bad = bad or d .. ': ' .. tostring(e) end end
    if d and lfs.attributes(d, 'uid') == 0 then local ok, e = (P.raw or sys).lchown(d, 501, 501) if not ok then bad = bad or d .. ': ' .. tostring(e) end end end      -- made by a script that ran as root
  if bad then return false, bad end return true
end

-- ---------- dpopen: file handles that are written to and read from, as observed ----------
do
  -- The usual methods of a file, and wclose() = no more input. dpopen.x(file) and file:x() are the same function.
  local M = { isdpopen = N.isdpopen, close = N.dclose, wclose = N.file_wclose, getpid = N.file_getpid, getfd = N.file_getfd, setnonblock = N.file_setnonblock }
  local function two_way(path, argv, daemon)
    N.args(argv) local mine, its = N.socketpair() if not mine then return nil, its end
    local pid, e, c = N.spawn(path, argv, { stdin = its, stdout = its, stderr = 2, daemon = daemon }) N.close(its)
    if not pid then N.close(mine) return nil, path .. ': ' .. e, c end return N.popen_file(mine, 'd', pid)
  end
  local function open(cmd)
    local sh = H.shell(cmd) if sh then return two_way(sh, { sh, '-c', cmd }) end
    return N.duo(function(input) local code, out, err = H.own_shell().run(cmd, input) if err ~= '' then io.stderr:write(err) end return out, code end)
  end
  function M.open(...) local c = ... if type(c) ~= 'string' and type(c) ~= 'number' then cbad(1, 'dpopen.open', 'string', select('#', ...), c) end return open(tostring(c)) end
  function M.start(...)                                                  -- (program, argument, …), no shell
    local n, a = select('#', ...), { ... } if n == 0 then local at = getinfo(1, 'n') error(("bad argument #1 to '%s' (expected at least one argument)"):format(at.name or 'dpopen.start'), 2) end
    for i = 1, n do local v = a[i] if type(v) ~= 'string' and type(v) ~= 'number' then cbad(i, 'dpopen.start', 'string', n, v) end a[i] = tostring(v) end
    if n == 3 and a[2] == '-c' and a[1] == SHELL_EXE_PATH and not N.which(a[1]) then return open(a[3]) end return two_way(a[1], a, true)
  end
  function M.async_run_write(...)                                        -- (command, text for it) -> process | -1, reason
    local c, data = ... for i = 1, 2 do local v = (select(i, c, data)) if type(v) ~= 'string' and type(v) ~= 'number' then cbad(i, 'dpopen.async_run_write', 'string', select('#', ...), v) end end
    local pid, e = X.start_daemon_write(tostring(c), tostring(data)) if pid then return pid end return -1, e
  end
  function X.open_dpopen(t) for k, v in next, M do t[k] = v end return t end
end

-- ---------- sys.task, as observed ----------
do
  local PIPE = 'XXTNSPipePtrMeta'
  local data = setmetatable({}, { __mode = 'k' })                        -- object -> its fields
  local function own(v, what) local d = data[v] if d and d.kind == what then if d.dead then local at = getinfo(2, 'n') error((at and at.namewhat == 'method' and "calling '%s' on bad self (task is destroyed)" or "bad argument #1 to '%s' (task is destroyed)"):format(at and at.name or '?'), 3) end return d end local at = getinfo(2, 'n') error(("bad argument #1 to '%s' (%s expected, got %s)"):format(at and at.name or '?', what, v == nil and 'no value' or type(v)), 3) end
  local Pipe = { __name = PIPE } Pipe.__index = Pipe
  local function new(mt, kind, d) local o = N.userdata(mt) d.kind = kind data[o] = d return o end
  local function pipe() local r, w = N.pipe() if not r then error(w, 3) end return new(Pipe, PIPE, { r = r, w = w }) end
  local function shut(p, k) if k == 'r' then p.kept = nil end local fd = p[k] p[k] = nil if fd then N.close(fd) end return true end
  function Pipe.wclose(p) return shut(own(p, PIPE), 'w') end function Pipe.rclose(p) return shut(own(p, PIPE), 'r') end function Pipe.close(p) p = own(p, PIPE) shut(p, 'r') return shut(p, 'w') end
  function Pipe.get_rfd(p) return own(p, PIPE).r or -1 end function Pipe.get_wfd(p) return own(p, PIPE).w or -1 end
  local EMPTY = 'Bad file descriptor'
  function Pipe.read(p, how)                                             -- waits until there is something, "" = end of the data; ("nb"): what is ready now; (n): n bytes, less only at the end of the data
    p = own(p, PIPE) if type(how) == 'string' and how ~= 'nb' then error("bad argument #1 to 'read' (invalid option)", 2) end
    if type(how) == 'number' then
      how = math.tointeger(how) if not how then error("bad argument #1 to 'read' (number has no integer representation)", 2) end
      if how >= 0 and p.r then
        local s = table.concat(p.kept or {}) while #s < how do local more = N.read(p.r, p.w and 0 or -1) if not more or more == '' then break end s = s .. more end
        p.kept = #s > how and { s:sub(how + 1) } or nil return s:sub(1, how)
      end
    end
    if how ~= 'nb' then how = nil end
    local t = p.kept or {} p.kept = nil if not p.r then if #t > 0 then return table.concat(t) end if p.ended then return '' end return nil, '*** -[NSConcreteFileHandle availableData]: ' .. EMPTY end
    if #t == 0 and how == nil and not p.w then local s, e = N.read(p.r, -1) if not s then return nil, '*** -[NSConcreteFileHandle availableData]: ' .. e end t[1] = s end      -- while our own end for writing is open no program has it: nothing to wait for
    while true do local s = N.read(p.r, 0) if not s or s == '' then break end t[#t + 1] = s end return table.concat(t)
  end
  function Pipe.write(p, ...)
    p = own(p, PIPE) local s = ... if type(s) ~= 'string' and type(s) ~= 'number' then cbad(2, 'write', 'string', select('#', ...) + 1, s) end
    local ok, e if p.w then ok, e = N.write(p.w, tostring(s)) else e = EMPTY end if not ok then return false, '*** -[NSConcreteFileHandle writeData:]: ' .. tostring(e) end return true
  end
  function Pipe.__gc(o) local p = data[o] if p then shut(p, 'r') shut(p, 'w') end end
  local function kind(TASK, ns)                                          -- ns: sys.task0, which is an NSTask in the original: other error texts, another default of qos
  local T = {} local TM = { __name = TASK, __index = T }                  -- the methods alone, as the original's table: scripts list them
  local function words(...) local t = { ... } for i = 1, #t do t[i] = tostring(t[i]) end return t end
  local function full(p) if not ns and p:sub(1, 1) ~= '/' then p = (lfs.currentdir() .. '/' .. p):gsub('^//', '/') end return p end
  local function make(...) local argv = words(...) if argv[1] then argv[1] = full(argv[1]) end return new(TM, TASK, { path = argv[1], argv = argv, io = {}, uid = 0, gid = 0, pgid = 0, qos = ns and 33 or 0 }) end      -- (program, argument, …): the program sees its path as argv[0]
  local function idle(t) if not t.started then return t end local at = getinfo(2, 'n') error((at and at.namewhat == 'method' and "calling '%s' on bad self (task is launched)" or "bad argument #1 to '%s' (task is launched)"):format(at and at.name or '?'), 3) end
  local function stream(t, s) local v = t.io[s] if v == nil then v = pipe() t.io[s] = v end return v end                    -- a stream nobody has set is a pipe
  for _, s in ipairs { 'stdin', 'stdout', 'stderr' } do
    T['set_' .. s] = function(t, v)                                      -- a pipe, "std", "/dev/null", a path, or nil: none of its own (the program gets the script's), the getter answers nil
      t = idle(own(t, TASK)) if data[v] and data[v].kind == PIPE then data[v].given = true elseif v == nil then v = false elseif type(v) ~= 'string' then cbad(2, 'set_' .. s, PIPE, 2, v) end t.io[s] = v
    end
    T[s] = function(t) local v = stream(own(t, TASK), s) if data[v] then data[v].asked = true end return v or nil end
  end
  function T.set_work_dir(t, d) t = idle(own(t, TASK)) if type(d) ~= 'string' then cbad(2, 'set_work_dir', 'string', d == nil and 1 or 2, d) end t.cwd = d return true end
  function T.work_dir(t) return own(t, TASK).cwd or lfs.currentdir() end
  function T.set_env(t, e) t = idle(own(t, TASK)) if type(e) ~= 'table' then cbad(2, 'set_env', 'table', e == nil and 1 or 2, e) end t.envs = {} for k, v in next, e do t.envs[k] = v end return true end      -- the program gets these variables only
  function T.env(t) local o = {} for k, v in next, own(t, TASK).envs or {} do o[k] = v end return o end                    -- {} = those of the script
  for _, n in ipairs { 'uid', 'gid', 'pgid', 'qos' } do                  -- kept and given back; a task runs as root in the original too, whatever was set
    T[n] = function(t) return own(t, TASK)[n] end
    T['set_' .. n] = function(t, v) t = idle(own(t, TASK)) local x = tonumber(v) and math.tointeger(tonumber(v)) if not x then cbad(2, 'set_' .. n, 'number', v == nil and 1 or 2, v) end t[n] = x return true end
  end
  function T.args(t) t = own(t, TASK) local o = {} for i = 2, #t.argv do o[#o + 1] = t.argv[i] end return setmetatable(o, json.array_mt) end
  function T.exe_path(t) return own(t, TASK).path end
  function T.set_exe_path(t, ...)                                        -- sys.task: a relative path counts from the folder of the script, not from work_dir; sys.task0 keeps it as it is
    t = idle(own(t, TASK)) local p = ... if type(p) ~= 'string' and type(p) ~= 'number' then cbad(2, 'set_exe_path', 'string', select('#', ...) + 1, p) end
    p = full(tostring(p)) t.path = p t.argv[1] = p return true
  end
  function T.set_args(t, ...)
    t = idle(own(t, TASK)) local a = ... if type(a) ~= 'table' then cbad(2, 'set_args', 'table', select('#', ...) + 1, a) end
    local v = { t.path or '' } for i = 1, #a do v[#v + 1] = tostring(a[i]) end t.argv = v return true
  end
  local function why(path, e, c)
    local folder = lfs.attributes(path, 'mode') == 'directory' if ns then return folder and 'The operation couldn’t be completed. Permission denied' or ('The file “%s” doesn’t exist.'):format(path:match('([^/]*)/*$')) end
    if folder then return 'The launch path does not exist.' end if c == 2 then return ('The file “%s” couldn’t be opened because there is no such file.'):format(path:match('([^/]*)/*$')) end return path .. ': ' .. tostring(e) end
  function T.launch(t)                                                   -- true | false, reason
    t = idle(own(t, TASK)) if not t.path then return false, ns and 'The file doesn’t exist.' or 'The launch path is not set.' end local fds, tmp = {}, {}
    local cleanup <close> = setmetatable(tmp, { __close = function(files)
      for _, fd in ipairs(files) do N.close(fd) end
    end })
    for i, s in ipairs { 'stdin', 'stdout', 'stderr' } do
      local v = stream(t, s) local p = data[v]
      if v == 'std' or v == false then fds[s] = i - 1 elseif p then fds[s] = i == 1 and p.r or i > 1 and p.w or nil if not fds[s] then return false, s .. ': the pipe is closed' end
      elseif v ~= '/dev/null' then local fd, e = N.open(v, i == 1 and 'r' or 'w') if not fd then return false, v .. ': ' .. e end fds[s] = fd tmp[#tmp + 1] = fd end
    end
    local env if t.envs then env = {} for k, v in next, t.envs do env[tostring(k)] = tostring(v) end end
    local pid, e, c = N.spawn(t.path, t.argv, { stdin = fds.stdin, stdout = fds.stdout, stderr = fds.stderr, cwd = t.cwd, env = env })
    if not pid then return false, why(t.path, e, c) end
    t.started, t.id = true, pid
    -- The child has its own ends now: ours are closed so that the reader sees the end of the data.
    for i, s in ipairs { 'stdin', 'stdout', 'stderr' } do local p = data[t.io[s]] if p then shut(p, i == 1 and 'r' or 'w') end end return true
  end
  local function poll(t, nohang) if t.how or not t.started then return end local how, code = N.wait(t.id, nohang) if how then t.how, t.code = how, code end end
  -- While waiting, the output of the program is kept for :read(): a program that writes more than a pipe holds would never end. Input the script never asked for ends.
  function T.wait_until_exit(t)
    t = own(t, TASK) if not t.started then return true end local from = {}
    local i = data[t.io.stdin] if i and not i.asked and not i.given then shut(i, 'w') end
    for _, s in ipairs { 'stdout', 'stderr' } do local p = data[t.io[s]] if p and p.r and not p.given then from[#from + 1] = p end end
    while #from > 0 do
      poll(t, true) if t.how then return true end
      for k = #from, 1, -1 do local p = from[k] local s = N.read(p.r, k == 1 and 0.02 or 0) if s == '' then table.remove(from, k) elseif s then p.kept = p.kept or {} p.kept[#p.kept + 1] = s end end
    end
    poll(t) return true
  end
  function T.pid(t) return own(t, TASK).id or 0 end
  T.getpid = T.pid
  function T.is_running(t) t = own(t, TASK) poll(t, true) return t.started == true and t.how == nil end
  local function off(t, selector) return (ns and '*** -[NSConcreteTask ' .. selector .. ']: ' or 'XXTTask: ') .. (t.started and 'task still running' or 'task not launched') end
  local function signal(t, s, group) poll(t, true) if t.how then return true end return N.kill_group(t.id, s, group) == true end
  for n, s in next, { interrupt = 2, terminate = 15 } do T[n] = function(t) t = own(t, TASK) if not t.started then return false, off(t, n) end return signal(t, s) end end
  for n, s in next, { kill = 9, suspend = N.SIGSTOP, resume = N.SIGCONT } do T[n] = function(t) t = own(t, TASK) if not t.started then return false end if ns and n ~= 'kill' then poll(t, true) if t.how then return false end end return signal(t, s, true) end end
  function T.release(t)
    local d = data[t]
    if d and d.kind == TASK and d.dead then return end
    d = own(t, TASK)
    d.free, d.dead = true, true
    local input = data[d.io.stdin]
    if input and not input.asked and not input.given then shut(input, 'w') end
    d.io = nil  -- Separately held pipes stay usable.
  end
  function T.termination_status(t) t = own(t, TASK) poll(t, true) if not t.how then return nil, off(t, 'terminationStatus') end return t.code end
  function T.termination_reason(t) t = own(t, TASK) poll(t, true) if not t.how then return nil, off(t, 'terminationReason') end return t.how end      -- "exit", "signal"
  function TM.__gc(o) local t = data[o] if t and t.started and not t.how and not t.free then pcall(N.kill_group, t.id, 9, true) end end
  return make
  end
  X.task, X.task0 = kind('XXTTask2PtrMeta'), kind('XXTNSTaskPtrMeta', true)
end

-- ---------- minirsa: RSA with PKCS#1 v1.5 padding, errors in the words of OpenSSL 1.1.1 ----------
-- public_encrypt, private_decrypt, private_encrypt, public_decrypt (data, key); private_sign(digest, key [, hash]), public_verify(digest, key, signature [, hash]): `digest` is signed as it is, not hashed here.
-- hash: sha1 (default), sha224, sha256, sha384, sha512, md5, ripemd160. Keys: PEM (PKCS#1, PKCS#8, SPKI); more than the original takes: DER, "RSA PUBLIC KEY", a private key in place of a public one.
do
  local M = {}
  local OID = { md5 = '06082a864886f70d0205', sha1 = '06052b0e03021a', sha224 = '0609608648016503040204', sha256 = '0609608648016503040201', sha384 = '0609608648016503040202', sha512 = '0609608648016503040203', ripemd160 = '06052b24030201' }
  local NOKEY, TYPE1, TYPE2 = 'error:0909006C:PEM routines:get_name:no start line', 'rsa routines:RSA_padding_add_PKCS1_type_1:data too large for key size', 'rsa routines:RSA_padding_add_PKCS1_type_2:data too large for key size'
  local function item(s, i)                                              -- one DER element: tag, content, next position
    local tag, n = s:byte(i, i + 1) if not n then error('truncated', 0) end i = i + 2
    if n > 127 then local k = n - 128 if k < 1 or k > 4 or #s < i + k - 1 then error('length', 0) end n = string.unpack('>I' .. k, s, i) i = i + k end
    if #s < i + n - 1 then error('truncated', 0) end return tag, s:sub(i, i + n - 1), i + n
  end
  local function der(tag, s) local n = #s return string.char(tag) .. (n < 128 and string.char(n) or n < 256 and string.char(0x81, n) or string.pack('>BI2', 0x82, n)) .. s end
  local function seq(s) local t, v = item(s, 1) if t ~= 0x30 then error('sequence', 0) end local o, i = {}, 1 while i <= #v do local g, c g, c, i = item(v, i) o[#o + 1] = { g, c } end return o end
  local function read(key, private)
    local body = key:match('%-%-%-%-%-BEGIN [%w ]+%-%-%-%-%-(.-)%-%-%-%-%-END') if body then if body:find('Proc-Type', 1, true) then error('encrypted key', 0) end key = utils.base64_decode((body:gsub('%s', ''))) end
    local t = seq(key)
    if t[1][1] == 0x30 and t[2] and t[2][1] == 3 then t = seq(t[2][2]:sub(2)) elseif t[2] and t[2][1] == 0x30 and t[3] then t = seq(t[3][2]) end      -- SPKI, PKCS#8
    if #t >= 6 then return { n = t[2][2], e = t[3][2], d = t[4][2] } end
    if private or #t < 2 or t[1][1] ~= 2 then error('not a key', 0) end return { n = t[1][2], e = t[2][2] }
  end
  local function key_of(key, private) local ok, k = pcall(read, key, private) if not ok then return nil, NOKEY end k.n = k.n:gsub('^%z+', '') return k end
  local function pad(kind, data, size)                                   -- nil: too long
    if #data > size - 11 then return nil end
    local fill = kind == 1 and ('\255'):rep(size - 3 - #data) or (utils.random_bytes(size - 3 - #data):gsub('%z', '\1')) return '\0' .. string.char(kind) .. fill .. '\0' .. data
  end
  local function unpad(kind, s) return kind == 1 and s:match('^%z\1\255\255\255\255\255\255\255\255\255*%z(.*)$') or kind == 2 and #s > 10 and s:match('^%z\2[^%z][^%z][^%z][^%z][^%z][^%z][^%z][^%z][^%z]*%z(.*)$') or nil end
  local function encrypt(data, key, private)
    local k, e = key_of(key, private) if not k then return nil, e end local kind = private and 1 or 2 local block = pad(kind, data, #k.n)
    if not block then return nil, private and 'error:0406C06E:' .. TYPE1 or 'error:0406D06E:' .. TYPE2 end return N.rsa_power(block, private and k.d or k.e, k.n)
  end
  local function decrypt(data, key, private)
    local k, e = key_of(key, private) if not k then return nil, e end local kind = private and 2 or 1
    if #data > #k.n then return nil, private and 'error:0406506C:rsa routines:rsa_ossl_private_decrypt:data greater than mod len' or 'error:0406706C:rsa routines:rsa_ossl_public_decrypt:data greater than mod len' end
    local r = N.rsa_power(('\0'):rep(#k.n - #data) .. data, private and k.d or k.e, k.n) local v = r and unpad(kind, r) if v then return v end
    return nil, private and 'error:0407109F:rsa routines:RSA_padding_check_PKCS1_type_2:pkcs decoding error' or 'error:0407008A:rsa routines:RSA_padding_check_PKCS1_type_1:invalid padding'
  end
  for name, private in next, { public_encrypt = false, private_encrypt = true, public_decrypt = false, private_decrypt = true } do
    local work = name:find('encrypt') and encrypt or decrypt
    M[name] = function(...)
      local n, data, key = select('#', ...), ... if type(data) ~= 'string' and type(data) ~= 'number' then cbad(1, 'minirsa.' .. name, 'string', n, data) end if type(key) ~= 'string' and type(key) ~= 'number' then cbad(2, 'minirsa.' .. name, 'string', n, key) end
      return work(tostring(data), tostring(key), private)
    end
  end
  local function info(hash, data) return der(0x30, der(0x30, utils.hex_decode(OID[hash]) .. '\5\0') .. der(4, data)) end
  local function option(i, fn, hash)                                     -- as luaL_checkoption
    if hash == nil then return 'sha1' end if OID[hash] then return hash end if type(hash) == 'string' or type(hash) == 'number' then local at = getinfo(2, 'n') error(("bad argument #%d to '%s' (invalid option '%s')"):format(i, at and at.name or fn, hash), 3) end
  end
  function M.private_sign(...)
    local n, data, key, hash = select('#', ...), ... if type(data) ~= 'string' and type(data) ~= 'number' then cbad(1, 'minirsa.private_sign', 'string', n, data) end if type(key) ~= 'string' and type(key) ~= 'number' then cbad(2, 'minirsa.private_sign', 'string', n, key) end
    hash = option(3, 'minirsa.private_sign', hash) or cbad(3, 'minirsa.private_sign', 'string', n, hash)
    local r, e = encrypt(info(hash, tostring(data)), tostring(key), true) if r then return r end if e ~= NOKEY then e = 'error:04075070:rsa routines:RSA_sign:digest too big for rsa key' end return nil, e
  end
  function M.public_verify(...)
    local n, data, key, sign, hash = select('#', ...), ... local fn = 'minirsa.public_verify' for i = 1, 3 do local v = (select(i, data, key, sign)) if type(v) ~= 'string' and type(v) ~= 'number' then cbad(i, fn, 'string', n, v) end end hash = option(4, fn, hash) or cbad(4, fn, 'string', n, hash)
    local k, e = key_of(tostring(key), false) if not k then return false, e end sign = tostring(sign) if #sign ~= #k.n then return false, 'error:04091077:rsa routines:int_rsa_verify:wrong signature length' end
    local have, why = decrypt(sign, tostring(key), false) if not have then return false, why end if have == info(hash, tostring(data)) then return true end return false, 'error:04091068:rsa routines:int_rsa_verify:bad signature'
  end
  X.minirsa = M
end

-- ---------- no_os_execute ----------
-- File and process work without a shell: the module of the original, 0.4.3. Every answer below was observed there on 25 Dec 2026 with a scratch folder, except: respring (never
-- called), "path too short" (seen for a name of one character only), and the words for a file that cannot be read or written. Copying a folder into itself ends here after one
-- level; the original went on until the path was too long.
do
  local lfs, M = require 'lfs', { _VERSION = '0.4.3' }
  -- The function of the module is named as the line that called it names it, and that line stands in front; '?' and no line through pcall. `bare`: without "field", "local".
  local own = {}
  local function blame(i, what, bare)
    local level, at = 1, nil repeat level = level + 1 at = getinfo(level, 'nf') until not at or own[at.func]
    local name = at and at.name and at.namewhat ~= '' and (bare and '' or at.namewhat .. ' ') .. "'" .. at.name .. "'" or "'?'" error(("bad argument #%d to %s (%s)"):format(i, name, what), at and level + 1 or 0)
  end
  local function text(i, n, v)                                           -- a number is its digits
    local t = type(v) if t == 'string' then return v end if t == 'number' then return tostring(math.type(v) == 'float' and v == math.floor(v) and math.tointeger(v) or v) end
    blame(i, 'string expected, got ' .. (i > n and 'no value' or t))
  end
  local function quiet(fn, ...)                                          -- the function of `sys` under its own rules; its complaint without the name, its answer dropped
    local r = table.pack(pcall(fn, ...)) if not r[1] then if P.is_ctl and P.is_ctl(r[2]) then error(r[2], 0) end error((tostring(r[2]):gsub("^[^\n]-bad argument (#%d+) to '[^']*'", "bad argument %1 to '?'")), 0) end
  end
  local function short(e) e = tostring(e) return e:match('^Error Domain=%S+ Code=%-?%d+ "(.-)" UserInfo') or e end
  local function names(folder) local t = {} if pcall(function() for n in lfs.dir(folder) do if n ~= '.' and n ~= '..' then t[#t + 1] = n end end end) then table.sort(t) return t end end
  local function gone(path, errs)
    if not lfs.symlinkattributes(path) then errs[#errs + 1] = ('%s: No such file or directory "%s"'):format(path, path) return end
    local ok, e = file.remove(path) if not ok then errs[#errs + 1] = ('%s: %s "%s"'):format(path, short(e), path) end
  end
  function M.mkdir_p(...) local n = select('#', ...) for i = 1, n do sys.mkdir_p(text(i, n, (select(i, ...)))) end end
  function M.rm_rf(...)
    local n, errs = select('#', ...), {}
    for i = 1, n do local path = text(i, n, (select(i, ...))) if #path < 2 then blame(i, 'path too short', true) end gone(path, errs) end
    return errs
  end
  function M.clear_dirs(...)
    local n, errs = select('#', ...), {}
    for i = 1, n do
      local path = text(i, n, (select(i, ...))) local a = lfs.attributes(path) local inside = a and a.mode == 'directory' and names(path)
      if not inside then errs[#errs + 1] = ('not a directory "%s"'):format(path) else for _, name in ipairs(inside) do gone(path .. '/' .. name, errs) end end
    end
    return errs
  end
  -- cp_r as the original does it (observed 25 Dec 2026, tests/compat/observed_noexec.lua). Both ends are made real paths first; the names below them are added as they are.
  -- A complaint about a file that cannot be written is `<path>: <reason> "<path>"`.
  local function why(path, e) e = tostring(e) if e:sub(1, #path + 2) == path .. ': ' then e = e:sub(#path + 3) end return ('%s: %s "%s"'):format(path, e, path) end
  local function bytes(from, to, errs)                                   -- an existing file keeps its rights, a new one gets the usual ones; times and owner are not carried over
    local a, b = lfs.attributes(from), lfs.attributes(to)
    if a and b and a.dev == b.dev and a.ino == b.ino then return end      -- one file under two names. The original empties it; here it stays as it is.
    if a and a.mode ~= 'file' then errs[#errs + 1] = ('cannot copy special file "%s"'):format(from) return end      -- a pipe or a device would never end
    local i, e = io.open(from, 'rb') if not i then errs[#errs + 1] = why(from, e) return end
    local o, e2 = io.open(to, 'wb') if not o then i:close() errs[#errs + 1] = why(to, e2) return end
    while true do
      local part, e3 = i:read(1048576) if not part then if e3 then errs[#errs + 1] = why(from, e3) end break end
      local ok, e4 = o:write(part) if not ok then errs[#errs + 1] = why(to, e4) break end
    end
    i:close() local ok, e5 = o:close() if not ok then errs[#errs + 1] = why(to, e5) end
  end
  local function entries(folder) local t = {} if pcall(function() for n in lfs.dir(folder) do if n ~= '.' and n ~= '..' then t[#t + 1] = n end end end) then return t end end      -- in the order of the folder, as the original goes
  local function copy(from, to, errs, top, first)
    local a = (first and lfs.attributes or lfs.symlinkattributes)(from) if not a then errs[#errs + 1] = ('No such file or directory "%s"'):format(from) return end
    local there = lfs.attributes(to, 'mode')                             -- through a link, as the original looks at it
    if a.mode ~= 'directory' then
      if there == 'directory' and not first then errs[#errs + 1] = ('cannot overwrite directory "%s" with file "%s"'):format(to, from) return end      -- the first name: the system's own "Is a directory" below
      if a.mode ~= 'link' then return bytes(from, to, errs) end
      if lfs.symlinkattributes(to, 'mode') then os.remove(to) end        -- a file or a link there gives way to the link; never a folder
      local ok, e = lfs.link(lfs.symlinkattributes(from, 'target'), to, true) if not ok then errs[#errs + 1] = why(to, e) end return
    end
    if there and there ~= 'directory' then errs[#errs + 1] = ('cannot overwrite non-directory "%s" with directory "%s"'):format(to, from) return end
    local inside = entries(from) or {}                                   -- read before the target exists: it may lie inside
    if not there then local ok, e = lfs.mkdir(to) if not ok and first then errs[#errs + 1] = ('cannot create directory "%s": %s'):format(to, (tostring(e):gsub('^.-: ', ''))) return end end      -- below the first name the original goes on, and the files inside complain
    top = top or sys.realpath(to)
    for _, name in ipairs(inside) do local child = from .. '/' .. name if sys.realpath(child) ~= top or lfs.symlinkattributes(child, 'mode') == 'link' then copy(child, to .. '/' .. name, errs, top) end end
  end
  function M.cp_r(...)
    local n = select('#', ...) local from, to = text(1, n, (...)), text(2, n, (select(2, ...)))
    local real = lfs.attributes(from) and sys.realpath(from) if not real then return { ('No such file or directory "%s"'):format(from) } end
    local target = lfs.attributes(to) and sys.realpath(to)
    if target == real then return { from .. ' == ' .. to } end
    if target and lfs.attributes(target, 'mode') == 'directory' then      -- into a folder: under the name of what the source really is (a link is followed)
      target = target:gsub('/+$', '') .. '/' .. real:match('[^/]*$')
      if lfs.attributes(target) and sys.realpath(target) == real then return { from .. ' == ' .. to } end
    elseif not target then                                               -- a new name: what stands before its last "/" has to be a folder
      local folder, name = to:match('^(.*)/([^/]*)$') if not folder then folder, name = '.', to elseif folder == '' then folder = '/' end
      local parent = lfs.attributes(folder, 'mode') == 'directory' and sys.realpath(folder)
      if not parent or name == '' then return { ('cannot create directory "%s": No such file or directory'):format(to) } end
      target = parent:gsub('/+$', '') .. '/' .. name
    end
    local errs = {} copy(real, target, errs, nil, true) return errs
  end
  -- Rights and owner are checked by the module itself: whole numbers only (also as text), and the rights are read as their decimal digits (755 = rwxr-xr-x), unlike `sys.lchmod_r`.
  local function whole(i, n, v)
    local t = type(v) local k = (t == 'number' or t == 'string') and math.tointeger(tonumber(v)) if k then return k end
    blame(i, 'integer expected, got ' .. (i > n and 'no value' or t == 'number' and 'float' or t))
  end
  local function rights(i, n, v)
    local k = whole(i, n, v) if k < 0 or k > 7777 then blame(i, ('mode value range 0000 ~ 7777, got %d'):format(k), true) end
    local digits = ('%04d'):format(k) if digits:find('[89]') then blame(i, 'mode value range 0000 ~ 7777, field range 0 ~ 7, got ' .. digits, true) end
    return tonumber(digits, 8)
  end
  local function owner(i, n, v) local k = whole(i, n, v) return k < 0 and 0 or k end      -- -1 made root the owner there (seen for the user only)
  function M.lchmod_r(...) local n = select('#', ...) local path, mode = text(1, n, (...)), rights(2, n, (select(2, ...))) sys.lchmod_r(path, mode) end
  function M.lchown_r(...) local n = select('#', ...) local path, uid, gid = text(1, n, (...)), owner(2, n, (select(2, ...))), owner(3, n, (select(3, ...))) sys.lchown_r(path, uid, gid) end
  function M.lchownmod_r(...) local n = select('#', ...) local path, uid, gid, mode = text(1, n, (...)), owner(2, n, (select(2, ...))), owner(3, n, (select(3, ...))), rights(4, n, (select(4, ...))) sys.lchownmod_r(path, uid, gid, mode) end
  function M.killall(...) local n = select('#', ...) local signal = whole(1, n, (...)) quiet(sys.killall, signal, select(2, ...)) end
  function M.run_cmd(...) return require('spawn').run(...) end
  function M.system(line) return require('spawn').system(line) end
  function M.respring() if not (N.respring and N.respring()) then P.root('power', { how = 'respring' }) end end
  for _, f in next, M do if type(f) == 'function' then own[f] = true end end
  X.no_os_execute = M
end

-- ---------- sys.killall_except_self(signal [, name, …]) ----------
function X.killall_except_self(...)                                      -- without names: every process but the script's own (the app and its root helper) and those of the system itself, as kill(-1) does
  local signal = check(1, 'signal', 'sys.killall_except_self', 'integer', ...) if select('#', ...) > 1 then return (P.raw or sys).killall(signal, select(2, ...)) end
  local all, e = app.all_procs() if not all then return false, e end local own, helper, ok, why = sys.getpid(), N.root_state().pid, true, nil
  for _, p in ipairs(all) do if p.pid > 1 and p.pid ~= own and p.pid ~= helper then local done, err = (P.raw or sys).kill(p.pid, signal) if not done then ok, why = false, err end end end return ok, why
end
return X

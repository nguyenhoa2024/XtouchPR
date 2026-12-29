-- Hàm có trong handbook công khai (https://xxtouch.app/docs/handbook/, đọc 2026-12-22) mà engine chưa có. Mã tự viết theo mô tả hàm; điểm tài liệu không nói rõ
-- xem docs/HANDBOOK-PARITY.md. Nạp sau PRELUDE; `P` = các hàm native nội bộ (không lộ cho script).
local P = ...
-- Wrong arguments in the words of a C function: "bad argument #1 to 'date_to_format' (string expected, got nil)"; the full name when the caller is not a Lua line (pcall(f, …)).
local getinfo = debug.getinfo
-- error() of the parts written in Lua. "bad argument #1(x) to 'screen.get_color' (…)" names the function as the calling line does: the functions the original wrote in Lua say "field 'get_color'",
-- "global 'getColor'", "local 'f'", those it wrote in C (no name of the argument) only 'mkdir_p'. The full name stays where no line of Lua made the call: pcall(f, …).
do
  local raise, LUA = error, { ['sys.net_time'] = true, ['http.download'] = true, ['ftp.download'] = true, ['ftp.upload'] = true, ['ftp.cmd'] = true, ['table.deep_copy'] = true, ['thread.unregister_event'] = true }      -- in Lua without a name
  -- The level (as getinfo of the caller counts) of the function the script called: the outermost frame of our own parts, looked for from level `l` on.
  function P.outside(l) l = l + 1 while true do local q = getinfo(l + 1, 'S') if not q or q.source ~= '=xtouchpr' and not q.source:find('^=[%w_]+%.lua$') then return l - 1 end l = l + 1 end end
  function P.error(msg, level)
    level = level or 1
    if level > 0 and type(msg) == 'string' then
      local head, full, tail = msg:match("^(bad argument #.- to )'([%w_]*[%.:][%w_%.]+)'( .*)$")
      if full then
        level = P.outside(level) local by = getinfo(level + 1, 'l')
        if by and by.currentline > 0 then
          local at = getinfo(level, 'n') local name, what = at.name, at.namewhat if not name or what == '' then name, what = full:match('[^%.:]+$'), full:find('.', 1, true) and 'field' or 'method' end
          msg = head .. ((head:find('(', 1, true) or LUA[full]) and what .. ' ' or '') .. "'" .. name .. "'" .. tail
        end
      end
    end
    raise(msg, level > 0 and level + 1 or 0)
  end
  function P.fail(msg) P.error(msg, 2) end                               -- from any depth of our own parts
  -- The words of luaL_argerror for a method written in Lua: argument i counts the object. "bad argument #1 to 'resize' (…)" after img:resize(…), "bad argument #2 to '?' (…)" after pcall(f, …);
  -- `full` stands for the question mark when the original's function is in a module too (image.cv.binarize).
  -- Steps over our own parts and over the C functions around them (moc_lua_entry), so that the line is known after "return img:resize(…)" as well.
  function P.argue(i, text, full)
    local level = 2
    while true do
      local q = getinfo(level + 1, 'Sf') if not q then break end
      if q.what == 'C' then if not P.inside or not P.inside(q.func) then break end elseif q.source ~= '=xtouchpr' and not q.source:find('^=[%w_]+%.lua$') then break end level = level + 1
    end
    local by, at = getinfo(level + 1, 'l'), getinfo(level, 'n') local name = by and by.currentline > 0 and at.name
    if name and at.namewhat == 'method' then i = i - 1 if i == 0 then raise(("calling '%s' on bad self (%s)"):format(name, text), level + 1) end end
    raise(("bad argument #%d to '%s' (%s)"):format(i, name or full or '?', text), level + 1)
  end
end
local error = P.error
local function bad(i, fn, text, level) local at = getinfo(level + 1, 'l') error(("bad argument #%d to '%s' (%s)"):format(i, at and at.currentline > 0 and fn:match('[^%.:]*$') or fn, text), level + 1) end

-- table.deep_copy(t): shared tables and loops stay; functions and userdata are the same ones. As in the original the metatables are copied too (with __gc and __mode; a copy is of no class of the
-- script any more), __pairs is asked, and what __metatable names is what the copy gets. The tables in P.shared are ours: libraries that open at the first access, tagged values. They are kept as they are.
do local shared = setmetatable({}, { __mode = 'k' }) P.shared = shared shared[plist._PLMT], shared[plist.array_mt] = true, true
  function table.deep_copy(...)
    local t = ... if type(t) ~= 'table' then error(("bad argument #1 to 'table.deep_copy' (table expected, got %s)"):format(select('#', ...) == 0 and 'no value' or math.type(t) or type(t)), 2) end
    local seen = {}
    local function copy(x)
      if type(x) ~= 'table' then return x end local r = seen[x] if r then return r end r = {} seen[x] = r
      local mt = getmetatable(x) if type(mt) ~= 'table' then mt = nil end
      if shared[mt or r] then for k, v in next, x do r[copy(k)] = copy(v) end return setmetatable(r, mt) end
      for k, v in pairs(x) do r[copy(k)] = copy(v) end if mt then setmetatable(r, copy(mt)) end return r
    end
    return copy(t)
  end
end
local function str(v, i, fn) if type(v) == 'number' then v = tostring(v) end if type(v) ~= 'string' then bad(i, fn, 'string expected, got ' .. type(v), 3) end return v end
local function num(v, i, fn) local n = tonumber(v) if not n or type(v) == 'boolean' then bad(i, fn, 'number expected, got ' .. type(v), 3) end return n end
local function int(v, i, fn) local n = tonumber(v) if not n then bad(i, fn, 'number expected, got ' .. type(v), 3) end n = math.tointeger(n) if not n then bad(i, fn, 'number has no integer representation', 3) end return n end
local function add(ns, name, fn) if ns[name] == nil then ns[name] = fn end end

-- ---------- string ----------
local function pad(s, n, ch, left, fn)
  s, n = str(s, 1, fn), int(n, 2, fn) ch = ch == nil and ' ' or str(ch, 3, fn)
  if ch == '' then error(fn .. ': ký tự đệm rỗng', 3) end
  local need = n - #s
  if need <= 0 then return s end                                     -- long enough: unchanged, as in the original
  if n > 64 * 1024 * 1024 then error(fn .. ': độ dài vượt 64 MiB', 3) end
  local fill = ch:rep(need // #ch + 1):sub(1, need)                  -- ví dụ của tài liệu: lpad('123', 6, 'xy') = 'xyx123'
  return left and fill .. s or s .. fill
end
add(string, 'lpad', function(s, n, ch) return pad(s, n, ch, true, 'string.lpad') end)
add(string, 'rpad', function(s, n, ch) return pad(s, n, ch, false, 'string.rpad') end)
add(string, 'strip_utf8_bom', function(s) s = str(s, 1, 'string.strip_utf8_bom') return s:sub(1, 3) == '\xEF\xBB\xBF' and s:sub(4) or s end)
add(string, 'hmac_sha1', function(data, key) return crypto.hmac('sha1', str(key, 2, 'string.hmac_sha1'), str(data, 1, 'string.hmac_sha1')) end)
add(string, 'hmac_sha256', function(data, key) return crypto.hmac('sha256', str(key, 2, 'string.hmac_sha256'), str(data, 1, 'string.hmac_sha256')) end)
local percent = {} for i = 0, 255 do percent[string.char(i)] = ('%%%02X'):format(i) end
add(string, 'encode_uri', function(s) return (str(s, 1, 'string.encode_uri'):gsub("[^%w%-_%.!~%*'%(%);/%?:@&=%+%$,#]", percent)) end)   -- giữ ký tự cấu trúc của URI, như encodeURI
local function decode(s, keep) return (s:gsub('%%(%x%x)', function(h) local c = string.char(tonumber(h, 16)) if keep and keep:find(c, 1, true) then return nil end return c end)) end
add(string, 'decode_uri', function(s) return decode(str(s, 1, 'string.decode_uri'), ';/?:@&=+$,#') end)                                   -- %2F, %3f … stay, as in the original
add(string, 'decode_uri_component', function(s) return decode(str(s, 1, 'string.decode_uri_component')) end)

function string.starts_with(s, p, pos) s, p = str(s, 1, 'string.starts_with'), str(p, 2, 'string.starts_with') pos = pos == nil and 1 or int(pos, 3, 'string.starts_with') if pos < 0 then pos = math.max(#s + pos + 1, 1) end return s:sub(pos, pos + #p - 1) == p end
function string.ends_with(s, p, len) s, p = str(s, 1, 'string.ends_with'), str(p, 2, 'string.ends_with') if len ~= nil then s = s:sub(1, math.max(int(len, 3, 'string.ends_with'), 0)) end return p == '' or s:sub(-#p) == p end
string.starts, string.ends = string.starts_with, string.ends_with
function string.to_hex(s, before, after)
  s = utils.hex_encode(str(s, 1, 'string.to_hex')) before, after = before or '', after or ''
  if before == '' and after == '' then return s end
  before, after = str(before, 2, 'string.to_hex'), str(after, 3, 'string.to_hex')
  return (s:gsub('..', function(h) return before .. h .. after end))
end
function string.from_hex(s) if type(s) ~= 'string' then return nil end local ok, v = pcall(utils.hex_decode, s) return ok and v or nil end
-- Mỗi "ký tự" là một khối width byte của bể (chữ Hán UTF-8: 3); phần lẻ cuối bể bị bỏ.
function string.random(pool, n, width)
  pool = pool == nil and 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789' or str(pool, 1, 'string.random')
  n, width = n == nil and 6 or int(n, 2, 'string.random'), width == nil and 1 or int(width, 3, 'string.random')
  if width < 1 then bad(3, 'string.random', 'interval is empty', 2) end
  local count = #pool // width if n <= 0 or count == 0 then return '' end
  if n > 64 * 1024 * 1024 // width then error('string.random: vượt 64 MiB', 2) end
  local out = {} for i = 1, n do local k = math.random(0, count - 1) * width out[i] = pool:sub(k + 1, k + width) end
  return table.concat(out)
end

-- ---------- table ----------
-- The text of the original: "{ -- table: 0x…", one tab for each level, a table met before and functions as quoted names. options: a table = all in one line without the comment.
-- Numbers as `tostring` writes them (14 digits).
local function table_arg(name, n, t)                                     -- the function as the calling line names it
  if type(t) == 'table' then return end local at = getinfo(2, 'n')
  error(('bad argument #1 to %s (table expected, got %s)'):format(at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'table." .. name .. "'", n == 0 and 'no value' or math.type(t) or type(t)), 3)
end
function table.deep_dump(...)
  local t, options = ... table_arg('deep_dump', select('#', ...), t)
  if options ~= nil and type(options) ~= 'boolean' and type(options) ~= 'table' then error(("bad argument #2options to field 'deep_dump' (opt.boolean.table expected, got %s)"):format(math.type(options) or type(options)), 2) end
  local line = type(options) == 'table' local nl, seen, out = line and '' or '\n', {}, {}
  local function num(v) if math.type(v) == 'integer' then return tostring(v) end
    if v ~= v then return '0/0' elseif v == math.huge then return '1/0' elseif v == -math.huge then return '-1/0' end return tostring(v) end
  local function plain(v) local k = type(v) if k == 'number' then return num(v) elseif k == 'boolean' then return tostring(v) elseif v == json.null then return 'json.null' end if k == 'string' and not utf8.len(v) then return '"' .. v:gsub('.', function(c) return ('\\x%02x'):format(c:byte()) end) .. '"' end return ('%q'):format(k == 'string' and v or tostring(v)) end
  local function put(v, d)
    if type(v) ~= 'table' or seen[v] or d > 150 then out[#out + 1] = plain(v) return end
    seen[v] = true out[#out + 1] = line and '{' or '{ -- ' .. tostring(v) .. '\n'
    for k, x in next, v do
      out[#out + 1] = (line and '' or ('\t'):rep(d + 1)) .. (type(k) == 'string' and k:find('^[%a_][%w_]*$') and k or '[' .. plain(k) .. ']') .. ' = ' put(x, d + 1) out[#out + 1] = ',' .. nl
    end
    out[#out + 1] = (line and '' or ('\t'):rep(d)) .. '}'
  end
  put(t, 0) return table.concat(out) .. nl
end
do
  local show, log = print, sys.log
  function table.deep_print(...) local t, options = ... table_arg('deep_print', select('#', ...), t) local s = table.deep_dump(t, options) show(s) return s end
  local function shown(...) local v = table.pack(...) for i = 1, v.n do if type(v[i]) == 'table' and not (getmetatable(v[i]) or {}).__tostring then v[i] = table.deep_dump(v[i]):gsub('\n$', '') end end return log(table.unpack(v, 1, v.n)) end
  function sys.log(...) for i = 1, select('#', ...) do if type((select(i, ...))) == 'table' then return shown(...) end end return log(...) end      -- plain values: no memory of its own
end
-- Expressions of Lua ("return {…}" is refused, as in the original), worked out with `tostring` and json.null only. Any other global is a stand-in that cannot be called or indexed; those in the result give way to the globals themselves: {a = print} holds the function.
do
  local tostring, json_null, globals = tostring, json.null, _G
  function table.load_string(...)
    local s = ... if type(s) == 'number' then s = tostring(s) end if type(s) ~= 'string' then local at = getinfo(1, 'n')
      error(('bad argument #1 to %s (string expected, got %s)'):format(at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'table.load_string'", select('#', ...) == 0 and 'no value' or type(s)), 2) end
    local stand, seen, look = {}, {}, {} local env = setmetatable({ tostring = tostring, json = setmetatable({ null = json_null }, { __index = function() end }) }, look) stand[env.json] = 'json'
    look.__index = function(_, k)
      if globals[k] == nil then return nil end
      local t = setmetatable({}, { __index = function() error(("attempt to index a nil value (global '%s')"):format(k), 2) end, __call = function() error(("attempt to call a nil value (global '%s')"):format(k), 2) end })
      stand[t] = k return t
    end
    local f, e = load('return ' .. string.strip_utf8_bom(s), 'table.load_string', 't', env) if not f then return nil, e end
    local r = table.pack(pcall(f)) if not r[1] then return nil, r[2] end
    look.__index = globals                                               -- functions made by the text see the globals later
    local function real(v) if stand[v] then return globals[stand[v]] end if type(v) == 'table' and v ~= globals and not seen[v] and getmetatable(v) == nil then seen[v] = true
      local hit for k, x in next, v do if type(k) == 'table' or type(x) == 'table' then hit = true break end end
      if hit then local o = {} for k, x in next, v do o[#o + 1] = { k, x } end for _, q in ipairs(o) do local k, x = real(q[1]), real(q[2]) if k ~= q[1] then v[q[1]] = nil end if k ~= nil then v[k] = x end end end end return v end
    local last = 1 for i = 2, r.n do r[i] = real(r[i]) if r[i] ~= nil then last = i end end r.n = last                    -- nil at the end is not returned: ("nil") gives nothing
    return table.unpack(r, 2, r.n)
  end
end

-- ---------- file.path (chỉ xử lý chuỗi) ----------
local path = type(file.path) == 'table' and file.path or {}
file.path = path
local BAD = 'Invalid path'
local function parts(p)
  if type(p) ~= 'string' or p == '' or p:find('\0', 1, true) then return nil end
  local out = {} if p:sub(1, 1) == '/' then out[1] = '/' end
  for c in p:gmatch('[^/]+') do out[#out + 1] = c end
  return out
end
local function build(t) if #t == 0 then return '' end if t[1] == '/' then return '/' .. table.concat(t, '/', 2) end return table.concat(t, '/') end
local function split_ext(name) local stem, ext = name:match('^(.+)%.([^%.]*)$') if not stem or stem:match('^%.*$') then return name, '' end return stem, ext end     -- ".bashrc" không có đuôi
add(path, 'components', function(p) local t = parts(p) if not t then return nil, BAD end return setmetatable(t, json.array_mt) end)
add(path, 'last_component', function(p) local t = parts(p) if not t then return nil, BAD end return t[#t] end)
add(path, 'remove_last_component', function(p) local t = parts(p) if not t then return nil, BAD end if #t > 1 or t[1] ~= '/' then t[#t] = nil end return build(t) end)
add(path, 'add_component', function(p, c)
  if not parts(p) or type(c) ~= 'string' or c == '' or c:find('\0', 1, true) then return nil, BAD end
  return (p:gsub('/+$', '')) .. '/' .. (c:gsub('^/+', ''))
end)
add(path, 'extension', function(p) local t = parts(p) if not t then return nil, BAD end local _, e = split_ext(t[#t]) return e end)
add(path, 'remove_extension', function(p)
  local t = parts(p) if not t then return nil, BAD end
  local stem, e = split_ext(t[#t]) if e == '' and stem == t[#t] then return p end
  t[#t] = stem return build(t)
end)
add(path, 'add_extension', function(p, e)
  if not parts(p) then return nil, BAD end
  if type(e) ~= 'string' or e == '' or e:find('\0', 1, true) then return nil, 'Invalid extension' end
  if e:find('/', 1, true) or p:match('^/+$') then return nil end
  return (p:gsub('(.)/+$', '%1')) .. '.' .. e
end)
local function normalize(p)
  local t = parts(p) if not t then return nil, BAD end
  local out = {}
  for _, c in ipairs(t) do
    if c == '..' then
      if #out > 0 and out[#out] ~= '..' and out[#out] ~= '/' then out[#out] = nil elseif out[1] ~= '/' then out[#out + 1] = c end      -- trên gốc "/": bỏ qua
    elseif c ~= '.' then out[#out + 1] = c end
  end
  if #out == 0 then return '.' end
  return build(out)
end
add(path, 'normalize', normalize)
add(path, 'resolve_symlinks', function(p)
  local n = normalize(p) if not n then return nil, BAD end
  local real = sys.realpath(p) if type(real) == 'string' then return real end
  -- Phần cuối chưa tồn tại: phân giải phần có thật dài nhất rồi nối lại.
  local t, tail = parts(n), {}
  while #t > 1 do table.insert(tail, 1, table.remove(t)) real = sys.realpath(build(t)) if type(real) == 'string' then return normalize(real .. '/' .. table.concat(tail, '/')) end end
  return n
end)

-- ---------- file ----------
local BITS = { { 256, 'r' }, { 128, 'w' }, { 64, 'x' }, { 32, 'r' }, { 16, 'w' }, { 8, 'x' }, { 4, 'r' }, { 2, 'w' }, { 1, 'x' } }
local lfs = require('lfs')
local function attrs(lookup, link) return function(p, want)
  if type(p) ~= 'string' or p == '' then return nil, 'đường dẫn không hợp lệ' end
  local a, err = lookup(p) if not a then return nil, ('cannot obtain information from file \'%s\'%s'):format(p, err and ': ' .. err or '') end
  local m, s = a.permissions, {}                                                                 -- "rwxr-xr-x" như LuaFileSystem
  for i, b in ipairs(BITS) do s[i] = (m & b[1]) ~= 0 and b[2] or '-' end
  a.permissions = table.concat(s)
  if link and a.mode == 'link' then a.target = P.readlink(p) end
  if type(want) == 'string' then return a[want] end
  if type(want) == 'table' then for k, v in pairs(a) do want[k] = v end return want end
  return a
end end
add(file, 'attrs', attrs(lfs.attributes, false))
add(file, 'lattrs', attrs(lfs.symlinkattributes, true))
lfs.chdir, lfs.link = P.chdir, P.link                                                             -- lfs.chdir trước đây luôn báo không hỗ trợ
add(file, 'chdir', function(p) return P.chdir(str(p, 1, 'file.chdir')) end)
add(file, 'currentdir', function() return P.getcwd() end)
add(file, 'link', function(src, dst, symbolic) if type(src) ~= 'string' or type(dst) ~= 'string' then return false, 'đường dẫn không hợp lệ' end return P.link(src, dst, symbolic == true) end)
-- Reasons in the words of NSFileManager, as the original gives them. no, e: the system's error number and text.
local function cocoa(code, words, info, no, e) return ('Error Domain=NSCocoaErrorDomain Code=%d "%s" UserInfo={%s, NSUnderlyingError=0x0 {Error Domain=NSPOSIXErrorDomain Code=%d "%s"}}'):format(code, words, info, no, e) end
local function denied(no) return no == 1 or no == 13 end local TOO_LONG = 'The item couldn’t be saved because the file name “%s” is invalid.'
local function base(p) return p:match('([^/]*)/*$') end
local function holder(p) return base((p:gsub('/*[^/]*/*$', ''))) end
add(file, 'mkdir_p', function(p, uid, gid, mode)
  if type(p) ~= 'string' or p == '' then return false, 'đường dẫn không hợp lệ' end
  local m = mode == nil and 511 or (type(mode) == 'string' and tonumber(mode, 8) or math.tointeger(mode))
  if not m or m < 0 or m > 4095 then return false, 'quyền không hợp lệ' end
  return P.mkdir_p(p, m, math.tointeger(tonumber(uid)), math.tointeger(tonumber(gid)))                 -- owner and rights of the folders it makes
end)
-- 0777 as documented; an existing regular file is an error. The reason is the description of an NSError, as in the original.
local make_dirs = file.mkdir_p
function sys.mkdir_p(...)
  local p = ... if type(p) == 'number' then p = tostring(p) end if type(p) ~= 'string' then error(("bad argument #1 to 'sys.mkdir_p' (string expected, got %s)"):format(select('#', ...) == 0 and 'no value' or type(p)), 2) end
  local ok, e = make_dirs(p) if ok then return ok end if p == '' then return false, 'Error Domain=NSCocoaErrorDomain Code=512 "The file “” couldn’t be saved." UserInfo={NSFilePath=}' end
  local at = p for i in p:gmatch('()/') do local up = p:sub(1, i - 1) local kind = up ~= '' and lfs.attributes(up, 'mode') if kind and kind ~= 'directory' then at = up break end end      -- the part that is no folder
  local no = ({ ['Operation not permitted'] = 1, ['Permission denied'] = 13, ['File exists'] = 17, ['Not a directory'] = 20, ['Read-only file system'] = 30, ['File name too long'] = 63 })[e] or 2
  local name, folder = base(at), holder(at)
  local code, words = 512, ('The file “%s” couldn’t be saved in the folder “%s”.'):format(name, folder)
  if no == 17 then code, words = 516, words:sub(1, -2) .. ' because a file with the same name already exists.' elseif no == 30 then code, words = 642, ('You can’t save the file “%s” because the volume “%s” is read only.'):format(name, folder)
  elseif no == 63 then code, words = 514, TOO_LONG:format(name)
  elseif no == 1 or no == 13 then code, words = 513, ('You don’t have permission to save the file “%s” in the folder “%s”.'):format(name, folder) end
  return false, cocoa(code, words, 'NSFilePath=' .. at, no, e)
end

-- Sao chép, di chuyển, xoá cả cây. Liên kết được chép thành liên kết, không đi theo; đích là ĐÚNG đường dẫn cuối, không phải "thư mục chứa".
local link_info, fs = lfs.symlinkattributes, {}
local function stop(m) error(m, 0) end
local function check(ok, e, code) if not ok then stop { text = tostring(e), no = code } end end                 -- a table: an error of the system, worded by `explain`
local function names(dir, as_is) local t = {} for n in lfs.dir(dir) do if n ~= '.' and n ~= '..' then t[#t + 1] = n end end if not as_is then table.sort(t) end return t end
local function kind(p) local a = link_info(p) return a and a.mode end
local function inside(a, b) return b == a or b:sub(1, #a + 1) == (a == '/' and '/' or a .. '/') end          -- b là a hoặc nằm trong a
local function real(p) if p:sub(1, 1) ~= '/' then p = (lfs.currentdir() or '.') .. '/' .. p end return normalize((path.resolve_symlinks(file.dir(p)) or '.') .. '/' .. file.name(p)) end      -- a relative path too: "data" and "<here>/data/sub" contain each other
-- Whole trees in one step (Lua/moctree.c), as the app or by the root helper. A failed copy leaves nothing behind.
function fs.remove(p) check(P.tree_remove(p)) end
function fs.copy(src, dst) check(P.tree_copy(src, dst)) end
function fs.put(src, dst, move)                                          -- dst chưa tồn tại
  if move then local ok, e, code = os.rename(src, dst) if ok then return end if code ~= 18 then check(ok, e, code) end end      -- 18 = EXDEV: khác ổ đĩa
  fs.copy(src, dst) if move then fs.remove(src) end
end
function fs.replace(src, dst, move)                                      -- dst đang có: cất sang bên, xong mới xoá, hỏng thì trả lại
  local a, b, same = P.kinds(src, dst)
  if a == 'file' and b == 'file' and not move then check(P.copy_bytes(src, dst)) return end
  if move and a ~= 'directory' and b ~= 'directory' and not same then local ok, e, code = os.rename(src, dst) if ok then return end if code ~= 18 then check(ok, e, code) end end      -- one step; two names of one file would both stay
  -- The new one is made beside the old one first, then the two change places in two short steps. A Stop (after which no function runs any more, so nothing could be put back) or the
  -- end of the process in the middle of a long copy leaves the old one where it was.
  local function beside() local p repeat p = ('%s.moc-%08x'):format(dst, math.random(0, 0xFFFFFFFF)) until not kind(p) return p end
  local new, renamed = beside(), false
  if move then local ok, e, code = os.rename(src, new) if ok then renamed = true elseif code ~= 18 then check(ok, e, code) end end
  if not renamed then fs.copy(src, new) end
  local bak = beside()
  local ok, e, code = os.rename(dst, bak)
  if ok then ok, e, code = os.rename(new, dst) if not ok then os.rename(bak, dst) end end
  if not ok then if renamed then os.rename(new, src) else pcall(fs.remove, new) end check(ok, e, code) end
  fs.remove(bak)
  if move and not renamed then fs.remove(src) end
end
function fs.merge(src, dst, over, move)
  for _, n in ipairs(names(src)) do
    local a, b = src .. '/' .. n, dst .. '/' .. n local k = kind(b)
    if not k and kind(a) == 'directory' then local mode = link_info(a).permissions check(lfs.mkdir(b)) fs.merge(a, b, over, move) sys.lchmod(b, mode)          -- a folder of its own, with new dates, as in the original
    elseif not k then fs.put(a, b, move) elseif k == 'directory' and kind(a) == 'directory' then fs.merge(a, b, over, move) elseif over then fs.replace(a, b, move) end
  end
  if move and #names(src) == 0 then check(P.unlink(src)) end             -- "merge": what the target already has stays in the source, as in the original
end
local MODES = { [''] = '', o = 'o', m = 'm', om = 'om', mo = 'om', overwrite = 'o', merge = 'm', ['overwrite-merge'] = 'om', ['merge-overwrite'] = 'om' }
local NUMBERS = { ['Operation not permitted'] = 1, ['No such file or directory'] = 2, ['Permission denied'] = 13, ['File exists'] = 17, ['Not a directory'] = 20, ['Is a directory'] = 21 }
local function explain(verb, src, dst, e)
  if type(e) ~= 'table' then return tostring(e) end
  local no, name, code, words, at = e.no or NUMBERS[e.text] or 5, base(src), 512, nil, src
  if verb == 'Remove' then
    code, words = no == 2 and 4 or denied(no) and 513 or 512, ('“%s” couldn’t be removed%s.'):format(name, denied(no) and ' because you don’t have permission to access it' or '')
    return cocoa(code, words, 'NSUserStringVariant=(\n    Remove\n), NSFilePath=' .. src, no, e.text)
  end
  if verb == 'Copy' and not kind(src) then
    return cocoa(no == 2 and 260 or 256, ('The file “%s” couldn’t be opened%s.'):format(name, no == 2 and ' because there is no such file' or ''), 'NSFilePath=' .. src, no, e.text)
  end
  if verb == 'Move' then words = ('“%s” couldn’t be moved to “%s”'):format(name, holder(dst)) if no == 2 then code, words = 4, words .. ' because either the former doesn’t exist, or the folder containing the latter doesn’t exist' end
  elseif no == 2 then code, words = 4, ('The file “%s” doesn’t exist'):format(name) else words = ('“%s” couldn’t be copied to “%s”'):format(name, holder(dst)) end
  if denied(no) then code, words = 513, words .. ' because you don’t have permission to access “' .. holder(dst) .. '”' end
  if e.text == 'File name too long' then no, code, words, at = 63, 514, TOO_LONG:format(base(dst)):sub(1, -2), dst end
  return cocoa(code, words .. '.', ('NSSourceFilePathErrorKey=%s, NSUserStringVariant=(\n    %s\n), NSDestinationFilePath=%s, NSFilePath=%s'):format(src, verb, dst, at), no, e.text)
end
local function below_file(p) for i in p:gmatch('()/') do local m = i > 1 and lfs.attributes(p:sub(1, i - 1), 'mode') if m and m ~= 'directory' then return true end end end
local function transfer(fn, src, dst, mode, move)
  src, dst = str(src, 1, fn), str(dst, 2, fn) mode = mode == nil and '' or MODES[mode] or error(("bad argument #3 to '%s' (invalid option '%s')"):format((fn:gsub('^file%.', 'file_manager_')), tostring(mode)), 2)
  if src == '' or dst == '' or (src .. dst):find('\0', 1, true) then return false, fn .. ': đường dẫn không hợp lệ' end
  src, dst = src:gsub('(.)/+$', '%1'), dst:gsub('(.)/+$', '%1')
  local ok, e = pcall(function()
    local from, to, same = P.kinds(src, dst) local merge = mode == 'm' or mode == 'om' local folders = from == 'directory' and to and file.is_dir(dst)
    if to and mode == '' then stop('Target exists') end
    if not from then if merge then stop('Source path does not exist') end local no = below_file(src) and 20 or 2 stop { text = no == 20 and 'Not a directory' or 'No such file or directory', no = no } end
    if from ~= 'directory' and (not to or mode ~= 'm' and to ~= 'directory' and not same) then return (to and fs.replace or fs.put)(src, dst, move) end      -- a file: neither can be inside the other
    local a, b = real(src), real(dst) if a == b and folders and mode == 'm' then return end                                         -- into itself: everything is there already
    if not to then if from == 'directory' and inside(a, b) then stop { text = 'Invalid argument', no = 22 } end return fs.put(src, dst, move) end
    if inside(a, b) or inside(b, a) and not (merge and folders) then stop('nguồn và đích trùng hoặc chứa nhau') end                         -- a folder may be merged into one above it
    if mode == 'o' or mode == 'om' and not folders then return fs.replace(src, dst, move) end
    if not folders then stop(from == 'directory' and 'merge target exists and is not a directory' or 'merge mode only supports directories') end
    fs.merge(src, dst, mode == 'om', move)
  end)
  if ok then return true end if P.is_ctl(e) then error(e, 0) end return false, explain(move and 'Move' or 'Copy', src, dst, e)
end
function file.copy(src, dst, mode) return transfer('file.copy', src, dst, mode, false) end
function file.move(src, dst, mode) return transfer('file.move', src, dst, mode, true) end
function file.remove(given)
  given = str(given, 1, 'file.remove') local p = given:gsub('(.)/+$', '%1')
  local last = p:match('[^/]*$') if last == '.' or last == '..' then return false, 'không xoá đường dẫn kết thúc bằng "' .. last .. '"' end                      -- như rm: "liên_kết/." trỏ vào chính thư mục đích
  local ok, e, no = P.tree_remove(p) if ok then return true end return false, explain('Remove', given, nil, { text = e, no = no })
end
function sys.clear_dir(dir)                                                -- empties a folder and keeps it. What the original answers (24 Dec 2026): false and a list when it was done, false and the reason otherwise
  dir = str(dir, 1, 'sys.clear_dir') if not kind(dir) then return false, ('The folder “%s” doesn’t exist.'):format(dir:gsub('(.)/+$', '%1'):match('[^/]*$')) end
  if not file.is_dir(dir) then return false, 'sys.clear_dir: ' .. dir .. ': Not a directory' end
  local ok, e = P.tree_remove(dir, true) if ok then return false, setmetatable({}, json.array_mt) end return false, e
end
function file.md5(p) return P.hash(str(p, 1, 'file.md5'), 'md5') end
function file.sha1(p) return P.hash(str(p, 1, 'file.sha1'), 'sha1') end
function file.sha256(p) return P.hash(str(p, 1, 'file.sha256'), 'sha256') end
function file.crc32(p) return P.hash(str(p, 1, 'file.crc32'), 'crc32') end
file.md, file.sha, file.crc = file.md5, file.sha1, file.crc32

-- Lines, as measured in the original: a line break at the end begins one more, empty line; an empty file has none. Written with CR LF between the lines. Numbers: 0 = behind the last line,
-- negative = from the end, too far = the first. A byte order mark at the beginning is dropped.
local MAX_LINE = 5000000
local function lines_of(p, count) local s, e = file.read(p) if not s then return nil, e end return P.text_lines(s, count) end
local function line_no(n, count, fn) n = int(n, 2, fn) if n == 0 then return count + 1 elseif n < 0 then return math.max(1, count + n + 1) end return n end
local function lines_edit(p, fn, edit)                                   -- a missing file counts as empty
  p = str(p, 1, fn) local what = lfs.attributes(p, 'mode') if what == 'directory' then return false, fn == 'file.set_lines' and p .. ': Is a directory' or 'Not a file' end
  local l, e = lines_of(p) if not l then if what then return false, e end l = {} end
  local bad, extra = edit(l) if bad then return false, bad end
  local ok, why = file.write(p, table.concat(l, '\r\n')) if not ok then why = tostring(why) return false, why:sub(1, #p) == p and why or p .. ': ' .. why end if extra ~= nil then return true, extra end return true
end
local function insert(l, n, new) if n > MAX_LINE then return 'số dòng quá lớn' end for i = #l + 1, n - 1 do l[i] = '' end table.move(l, n, #l, n + #new) table.move(new, 1, #new, n, l) end
local function list_of(t, i, fn) if type(t) ~= 'table' then error(('%s: đối số %d phải là bảng các dòng'):format(fn, i), 3) end local o = {}
  for k = 1, #t do if t[k] == nil then if fn == 'file.insert_lines' then break end error(("invalid value (nil) at index %d in table for 'concat'"):format(k), 3) end o[k] = tostring(t[k]) end return o end
function file.get_lines(p) return lines_of(str(p, 1, 'file.get_lines')) end
function file.line_count(p) return lines_of(str(p, 1, 'file.line_count'), true) end
function file.get_line(p, n) local l, e = lines_of(str(p, 1, 'file.get_line')) if not l then return nil, e end return l[line_no(n, #l, 'file.get_line')] or '' end
-- Any value is a line, its text is what tostring gives (nil: "nil"), as in the original.
function file.set_line(p, n, text) text = tostring(text) return lines_edit(p, 'file.set_line', function(l) n = line_no(n, #l, 'file.set_line') if n > #l then return insert(l, n, { text }) end l[n] = text end) end
function file.insert_line(p, n, ...)                                       -- (path, text), a form of older XtouchPR scripts, appends
  local text = tostring((...)) if select('#', ...) == 0 then n, text = 0, tostring(n) end
  return lines_edit(p, 'file.insert_line', function(l) return insert(l, line_no(n, #l, 'file.insert_line'), { text }) end)
end
function file.insert_lines(p, n, ...) local t = ... if select('#', ...) == 0 then n, t = 0, n end t = list_of(t, 3, 'file.insert_lines') if #t == 0 then t[1] = '' end       -- an empty list: one empty line
  return lines_edit(p, 'file.insert_lines', function(l) return insert(l, line_no(n, #l, 'file.insert_lines'), t) end) end
function file.remove_line(p, n) return lines_edit(p, 'file.remove_line', function(l) n = line_no(n, #l, 'file.remove_line') if not l[n] then return 'Out of range' end return nil, table.remove(l, n) end) end
function file.set_lines(p, a, b)                                         -- (file, lines) writes the whole file; the old form (file, first line, lines) is still taken
  if b == nil then return lines_edit(p, 'file.set_lines', function(l) local t = list_of(a, 2, 'file.set_lines') for i = #l, 1, -1 do l[i] = nil end table.move(t, 1, #t, 1, l) end) end
  local t = list_of(b, 3, 'file.set_lines')
  return lines_edit(p, 'file.set_lines', function(l) local n = line_no(a, #l, 'file.set_lines') if n + #t - 1 > #l then return 'không có dòng đó' end table.move(t, 1, #t, n, l) end)
end

-- file.find{…}: every element is a segment of its own, with a "/" between them: { '/etc', 'hosts' } is /etc/hosts. A string: that name (or several, with "/" in it); a function (name) -> yes or no;
-- { pattern }: names the Lua pattern is found in. Anything else matches nothing.
local glob = file.find
function file.find(...)
  local pat = ... if type(pat) ~= 'table' and type(pat) ~= 'string' and type(pat) ~= 'number' then
    local at = getinfo(1, 'n') error(("bad argument #1pattern to %s (string.table expected, got %s)"):format(at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'file.find'", select('#', ...) == 0 and 'no value' or type(pat)), 2)
  end
  if type(pat) ~= 'table' then return glob(tostring(pat)) end
  local parts, out = {}, {} local abs = type(pat[1]) == 'string' and pat[1]:sub(1, 1) == '/'
  for i = 1, #pat do local seg = pat[i]
    if type(seg) == 'string' then for piece in seg:gmatch('[^/]+') do parts[#parts + 1] = piece end
    elseif type(seg) == 'function' then parts[#parts + 1] = seg
    elseif type(seg) == 'table' and type(seg[1]) == 'string' then local m = seg[1] parts[#parts + 1] = function(s) return s:find(m) end
    else return out end
  end
  local function go(dir, i)
    local t = parts[i] if not t then if dir ~= '' then out[#out + 1] = dir end return end
    local base = dir == '' and (abs and '/' or '') or dir .. '/'
    if type(t) == 'string' then if kind(base .. t) then go(base .. t, i + 1) end return end
    local ok, list = pcall(names, base == '' and '.' or base, true) if not ok then return end
    for _, n in ipairs(list) do if t(n) then go(base .. n, i + 1) end end
  end
  go('', 1) return out
end

local function walk(dir)                                                   -- a link to a file is packed as that file, one to a folder as an empty folder, a broken one not at all
  local all, e = P.tree(dir, 4096) if not all then error(e, 0) end
  local out = {} for _, x in ipairs(all) do local t, at = x[2] & 0xF000, dir .. '/' .. x[1] if t == 0xA000 then local m = lfs.attributes(at, 'mode') t = m == 'file' and 0x8000 or m == 'directory' and 0x4000 end
    if t == 0x4000 then out[#out + 1] = { false, x[1] .. '/', at } elseif t == 0x8000 then out[#out + 1] = { at, x[1] } end end return out
end
local function entry_name(s) local t = {} for c in s:gmatch('[^/]+') do if c ~= '.' and c ~= '..' then t[#t + 1] = c end end return table.concat(t, '/') end                   -- what every unpacker makes of it: relative, never upwards
add(file, 'zip', function(target, list, password)
  if type(target) ~= 'string' then error(("bad argument #1(zip_path) to 'file.zip' (string expected, got %s)"):format(target == nil and list == nil and 'no value' or type(target)), 2) end if target == '' or file.is_dir(target) or target:find('/') and lfs.attributes(target:match('^(.*/)'), 'mode') ~= 'directory' then return false, 'Failed to open .zip' end
  if type(list) ~= 'string' and type(list) ~= 'table' then error(("bad argument #2(files_path) to 'file.zip' (string.table expected, got %s)"):format(list == nil and 'no value' or type(list)), 2) end
  if password ~= nil and type(password) ~= 'string' then error(("bad argument #3(password) to 'file.zip' (string expected, got %s)"):format(type(password)), 2) end
  if kind(target) == 'link' then if not file.exists(target) then file.write(target, '') end target = sys.realpath(target) or target end      -- written through the link, as in the original
  -- a path: the file, or the folder with its name; a list: paths or { path[, name in the archive] }. What does not exist or is something else is left out.
  local all, tmp = {}, target .. '.moc-tmp'                                                         -- dựng xong mới thay tệp đích
  if type(list) == 'string' then list = { list } end
  for i = 1, #list do local e = list[i] local given = type(e) == 'table' and e or { e }
    if given[1] == false and type(given[2]) == 'string' then all[#all + 1] = given                  -- a folder entry of its own (the shell's zip)
    elseif type(given[1]) == 'string' then
      local p = given[1]:gsub('(.)/+$', '%1') local mode, name = lfs.attributes(p, 'mode'), entry_name(type(given[2]) == 'string' and given[2] or base(p))
      if mode == 'directory' then local ok, got = pcall(walk, p) if not ok then if P.is_ctl(got) then error(got, 0) end return false, tostring(got) end
        if name ~= '' then all[#all + 1] = { false, name .. '/', p } name = name .. '/' end
        for _, x in ipairs(got) do if x[1] ~= target and x[1] ~= tmp then all[#all + 1] = { x[1], name .. x[2], x[3] } end end
      elseif mode and name ~= '' then all[#all + 1] = { p, name } end
    end
  end
  file.remove(tmp)
  local z = zip.open(tmp, zip.CREATE | zip.TRUNCATE, password, false) if not z then                  -- a password: the classic encryption, as in the original
    return false, 'Failed to open .zip' end
  for _, e in ipairs(all) do
    local ok, a, b = pcall(z.pack, z, e[2], e[1] or e[3] or '/', not e[1])                              -- a folder: an empty entry whose name ends with "/"
    if not ok or not a then pcall(z.close, z) file.remove(tmp) if not ok and P.is_ctl(a) then error(a, 0) end return false, ('không nén được %s: %s'):format(e[1], tostring(ok and b or a)) end
  end
  local ok, a, b = pcall(z.close, z) if not ok or a == false then file.remove(tmp) return false, tostring(ok and b or a) end
  sys.lchmod(tmp, 493)                                                                              -- 0755, as the original leaves it
  local moved, why = os.rename(tmp, target) if not moved then file.remove(tmp) return false, why end
  return true
end)
add(file, 'unzip', function(source, target, password)
  if type(source) == 'number' then source = tostring(source) end if type(target) == 'number' then target = tostring(target) end
  if type(source) ~= 'string' then error(("bad argument #1(zip_path) to 'file.unzip' (string expected, got %s)"):format(source == nil and target == nil and 'no value' or type(source)), 2) end
  if type(target) ~= 'string' then error(("bad argument #2(dst_path) to 'file.unzip' (string expected, got %s)"):format(target == nil and password == nil and 'no value' or type(target)), 2) end if target == '' then return false, 'đường dẫn không hợp lệ' end
  if password ~= nil and type(password) ~= 'string' then error(("bad argument #3(password) to 'file.unzip' (string expected, got %s)"):format(type(password)), 2) end
  local z = zip.open(source, zip.RDONLY, password) if not z then return false, 'Error Domain=SSZipArchiveErrorDomain Code=-1 "failed to open zip file" UserInfo={NSLocalizedDescription=failed to open zip file}' end
  local why = z:locked() if why then z:close() return false, why end                                -- before anything is written
  if z:count() == 0 then z:close() return true end                                                  -- nothing in it: no folder either
  local ok, a, b = pcall(z.unpack, z, target) pcall(z.close, z)
  if not ok then if P.is_ctl(a) then error(a, 0) end return false, tostring(a) end if not a then return false, tostring(b) end
  return true
end)

-- ---------- thread / timer ----------
-- "Luồng" là coroutine chạy xen kẽ trên MỘT lua_State: đổi lượt ở sys.msleep, thread.wait và các hàm chờ mạng/hộp thoại. Sự kiện và hẹn giờ cũng chạy như tác vụ.
-- Script chỉ kết thúc khi luồng chính xong VÀ không còn tác vụ, hẹn giờ một lần hay sự kiện đang đăng ký. Hẹn giờ lặp (timer.every) không giữ script sống.
do
  local raw, nap, now, user_co, YIELD = sys.msleep, P.nap, P.elapsed, P.user_co, {}
  local tasks, timers, fired, late, events, nid, cur, me, pumping = {}, {}, {}, 0, {}, 1, 0, nil, false                -- numbers as in the original: the script itself is 1, its tasks begin with 2
  local off, strict, lone, working = false, false, false, nil                          -- thread.disable, set_strict_sleep, the script itself as a daemon; working() = something keeps the script alive
  local IDLE = 10                                                                      -- ms until a task that called coroutine.yield() goes on
  local function newid() nid = nid + 1 return nid end
  local listeners = 0
  local function wrong(i, label, fn, want, v, n) error(("bad argument #%d(%s) to '%s' (%s expected, got %s)"):format(i, label, fn, want, n < i and 'no value' or type(v)), 3) end      -- the words of the original
  local function ids(t) local l = {} for id in next, t do l[#l + 1] = id end table.sort(l) return l end
  local function spawn(fn, onerr, ...) local id = newid() tasks[id] = { co = coroutine.create(fn), wake = 0, onerr = onerr, args = table.pack(...) } return id end
  local function close(t)                                                              -- chạy __close của tác vụ bị huỷ hoặc chết vì lỗi: yêu cầu mạng dở dang được huỷ, ngón được nhả
    local st = coroutine.status(t.co) if st ~= 'suspended' and st ~= 'dead' then return end
    local ok, e = coroutine.close(t.co) if not ok and P.is_ctl(e) then error(e, 0) end                                         -- os.exit()/Dừng xảy ra trong __close vẫn phải thoát
  end
  local function rung(id) late = late + 1 if late > 1000 then late, fired = 1, {} end fired[id] = now() end                          -- a one-shot timer has done its work
  local step function step(id, t)
    local args = t.args t.args = nil
    local old, old_me = cur, me cur, me = id, t
    local ok, y, wake
    if args then ok, y, wake = coroutine.resume(t.co, table.unpack(args, 1, args.n)) else ok, y, wake = coroutine.resume(t.co) end
    cur, me = old, old_me
    if tasks[id] ~= t then close(t) if not ok and P.is_ctl(y) then error(y, 0) end return end                               -- đã bị thread.kill trong lúc chạy
    if not ok then
      tasks[id] = nil close(t) if P.is_ctl(y) then error(y, 0) end
      if not t.onerr then P.die(y) end                                                   -- without an error callback the script ends with the error, whatever pcall it is in
      local u = { co = coroutine.create(t.onerr), wake = 0, args = table.pack(y), daemon = t.daemon, timer = t.timer } tasks[id] = u return step(id, u)      -- the same task goes on in the callback: same number, thread.wait waits for it too
    elseif coroutine.status(t.co) == 'dead' then
      tasks[id] = nil if t.timer then rung(id) end if y == true and t.event then thread.unregister_event(t.event, t.handler) end                               -- listener returned true: stop listening
    else t.wake = y == YIELD and wake or now() + IDLE end
  end
  local function round()
    local t0 = now()
    for _, id in ipairs(ids(timers)) do local t = timers[id]
      if t and t0 >= t.due and not (t.task and tasks[t.task]) then
        if t.every then t.due = t0 + t.every else timers[id] = nil rung(id) end t.task = spawn(t.fn, t.onerr) end end
    for name, ev in next, events do
      if ev.busy then for _, id in ipairs(ev.busy) do if tasks[id] then goto continue end end ev.busy = nil end               -- xong giá trị trước mới lấy giá trị sau: giữ đúng thứ tự
      if next(ev.list) and proc_queue_size(name) > 0 then
        local v = proc_queue_pop_front(name) ev.busy = {} for _, id in ipairs(ids(ev.list)) do local h = ev.list[id] local n = spawn(h.fn, h.onerr, v) tasks[n].event, tasks[n].handler = name, id ev.busy[#ev.busy + 1] = n end end
      ::continue::
    end
    for _, id in ipairs(ids(tasks)) do local t = tasks[id] if t and t0 >= t.wake then step(id, t) end end
  end
  local function turn() pumping = true round() end
  local function pump()
    if pumping or off then return end
    local old, old_me = cur, me local ok, e = pcall(turn) pumping = false                -- the mark is set inside: without memory the call itself may fail
    if not ok then cur, me = old, old_me error(e, 0) end                                -- step() may have been cut off in the middle (no memory)
  end
  local function idle() return next(tasks) == nil and next(timers) == nil and next(events) == nil end
  local function pause(limit)                                                          -- until the next thing to do, at most `limit`; a value pushed into a queue ends it
    local due, t0 = limit, now() if strict then due = math.min(due, 1) end
    for _, t in next, tasks do due = math.min(due, t.wake - t0) end for _, t in next, timers do due = math.min(due, t.due - t0) end
    if due > 0 then nap(math.max(due, 0.2)) end
  end
  function sys.msleep(...)
    local ms = ...
    local n = tonumber(ms) if not n then wrong(1, 'millisecond', 'sys.msleep', 'number', ms, select('#', ...)) end if n ~= n then n = 0 end
    if off then return raw(n) end
    if user_co() then                                                                  -- a coroutine of the script's own: as in the original, whoever resumed it gets control (and a 0) until the time is over
      local stop_at = now() + n while now() < stop_at do if cur == 0 then pump() end coroutine.yield(0) end return
    end
    if cur ~= 0 then
      if me.co == coroutine.running() and coroutine.isyieldable() then coroutine.yield(YIELD, now() + n) return end
      return raw(n)                                                                    -- inside a callback of gsub, sort…
    end
    if lone and not pumping and not working() then os.exit() end
    if pumping or idle() then return raw(n) end
    local stop_at = now() + n
    while true do
      pump() local left = stop_at - now()
      if left <= 0 then return end if idle() then return raw(left) end pause(left)
    end
  end
  function thread.current_id() return cur == 0 and 1 or cur end
  local function dispatch(count, fn, onerr, ...)
    if type(fn) ~= 'function' then wrong(1, 'callback', 'thread.dispatch_thread', 'function', fn, count) end
    if onerr == nil or type(onerr) == 'function' then return spawn(fn, onerr, ...) end
    return spawn(fn, nil, onerr, ...)
  end
  local function alive() if off then error('`thread` is disabled.', 3) end end
  function thread.dispatch(...)                                                          -- (function[, error callback]); the function gets no arguments, as in the original
    alive() local fn, onerr = ... local n = select('#', ...) if type(fn) ~= 'function' then wrong(1, 'callback', 'thread.dispatch_thread', 'function', fn, n) end
    if onerr ~= nil and type(onerr) ~= 'function' then wrong(2, 'error_callback', 'thread.dispatch_thread', 'function', onerr, n) end return spawn(fn, onerr)
  end
  function thread.run(...) alive() return dispatch(select('#', ...), ...) end              -- extension of XtouchPR: the arguments after the function go to it
  local finish
  function thread.kill(id)                                                             -- nil: the running task
    alive() if id == nil then id = cur == 0 and 1 or cur elseif type(id) ~= 'number' then wrong(1, 'thread_id', 'thread.kill', 'number', id, 1) end
    if id == 1 and cur == 0 then finish() os.exit() end                                -- the script itself ends, its tasks go on
    if timers[id] then timers[id] = nil return true end local t = tasks[id] if not t then return false end tasks[id] = nil if t ~= me then close(t) return true end
    if me.co == coroutine.running() and coroutine.isyieldable() then coroutine.yield() end return true                          -- itself: ends here, step() closes it
  end
  function thread.exit(id) alive() return thread.kill(id) end
  function thread.wait(...)
    alive() local id, timeout = ... if timeout ~= nil and not tonumber(timeout) then wrong(2, 'time', 'thread.wait', 'number', timeout, 2) end
    local t0 = now() local limit = timeout ~= nil and tonumber(timeout) * 1000 or math.huge
    if not tonumber(id) then wrong(1, 'thread_id', 'thread.wait', 'number', id, select('#', ...)) end id = tonumber(id)
    if id == (cur == 0 and 1 or cur) then error('thread.wait: cannot wait for current thread', 2) end
    if tasks[id] == nil then return true end
    if user_co() then while tasks[id] do if now() - t0 >= limit then return false end if cur == 0 then pump() end if tasks[id] then coroutine.yield(0) end end return true end
    if cur ~= 0 and not coroutine.isyieldable() then error('thread.wait: attempt to yield across a C-call boundary', 2) end           -- inside gsub/table.sort callbacks we cannot yield, waiting would hang
    while tasks[id] do
      local left = limit - (now() - t0) if left <= 0 then return false end
      if cur ~= 0 then sys.msleep(1) else pump() if tasks[id] then pause(math.min(left, 100)) end end
    end
    return true
  end
  function thread.register_event(...)
    alive() local name, fn, onerr = ... local n = select('#', ...)
    if type(name) ~= 'string' then wrong(1, 'event_name', 'thread.register_event', 'string', name, n) end if type(fn) ~= 'function' then wrong(2, 'callback', 'thread.register_event', 'function', fn, n) end
    if onerr ~= nil and type(onerr) ~= 'function' then wrong(3, 'error_callback', 'thread.register_event', 'function', onerr, 3) end
    if name:find('^xxtouch%.') or name:find('^1ferver%.') then local ok, why = P.event_source(name) if not ok then sys.log(('thread.register_event("%s"): %s'):format(name, why)) end end
    local ev = events[name] if not ev then ev = { list = {} } events[name] = ev end
    listeners = listeners + 1 local id = listeners ev.list[id] = { fn = fn, onerr = onerr }      -- counted from 1, apart from the tasks, as in the original
    if P.watching then P.watching(name, id, true) end return id
  end
  function thread.unregister_event(...)                                                 -- nothing is returned, as in the original
    alive() local name, id = ... if type(name) ~= 'string' then wrong(1, 'event_name', 'thread.unregister_event', 'string', name, select('#', ...)) end
    if type(id) ~= 'number' then error(("bad argument #2 to 'thread.unregister_event' (number expected, got %s)"):format(select('#', ...) < 2 and 'no value' or type(id)), 2) end
    if id and P.watching then P.watching(name, id, false) end local ev = events[name] if not ev then return end
    ev.list[id] = nil if next(ev.list) == nil then events[name] = nil end
  end
  -- Phần mở rộng của XtouchPR
  function thread.emit(name, ...)
    local ev = events[name] if not ev then return 0 end local n = 0
    for _, id in ipairs(ids(ev.list)) do local h = ev.list[id] if h then n = n + 1 if h.fn(...) == true then thread.unregister_event(name, id) end end end
    return n
  end
  local function start(ms, fn, every, onerr)
    if type(fn) ~= 'function' then error('thread.timer_start: cần hàm', 3) end ms = tonumber(ms) or 0 if ms ~= ms or ms > 1e15 then error('hẹn giờ: thời gian không hợp lệ', 2) end
    local id = newid() timers[id] = { due = now() + ms, every = every and ms or nil, fn = fn, onerr = onerr } return id
  end
  -- thread.timer_start(seconds, function[, error callback]): once, as in the original. A boolean in the third place is the older form of XtouchPR: (ms, function, repeat).
  function thread.timer_start(...)
    alive() local time, fn, onerr = ... local n = select('#', ...)
    if type(onerr) == 'boolean' then return start(time, fn, onerr) end
    if type(time) ~= 'number' then wrong(1, 'time', 'thread.timer_start', 'number', time, n) end if type(fn) ~= 'function' then wrong(2, 'callback', 'thread.timer_start', 'function', fn, n) end
    if onerr ~= nil and type(onerr) ~= 'function' then wrong(3, 'error_callback', 'thread.timer_start', 'function', onerr, 3) end
    local ms = tonumber(time) * 1000 if ms ~= ms or ms > 1e15 then error('hẹn giờ: thời gian không hợp lệ', 2) end
    local id = spawn(fn, onerr) local t = tasks[id] t.wake, t.timer = now() + ms, true return id      -- a task that begins later: thread.wait, thread.kill, set_daemon and current_id know its number, as in the original
  end
  function thread.timer_stop(id)                                                       -- a timer that has just fired answers true once (450 ms: the original looks at its finished tasks every 300 ms or so)
    alive() if id == nil then return thread.kill() elseif type(id) ~= 'number' then wrong(1, 'thread_id', 'thread.kill', 'number', id, 1) end
    if tasks[id] or timers[id] then return thread.kill(id) end local at = fired[id] fired[id] = nil return at ~= nil and now() - at < 450
  end
  function thread.yield(...)                                                            -- the other tasks run once; no pause
    alive() if user_co() then return coroutine.yield(...) end if cur == 0 then return pump() end
    if me.co == coroutine.running() and coroutine.isyieldable() then coroutine.yield(YIELD, now()) end
  end
  P.main_yield(function() if pumping or off then return end pump() if not idle() then pause(IDLE) else nap(IDLE) end end)       -- coroutine.yield() at the top level of the script (Lua/lmochook.c, 10)
  local function pending() return #ids(tasks) + #ids(timers) end
  function thread.pump() pump() return pending() end
  -- Names of the original outside its handbook, as observed (tests/compat/observed_cx.lua). The script ends when only daemon tasks are left: set_daemon(id, true) = set_no_block(id), set_daemon(id, false) = set_block(id).
  local function plain(i, fn, want, v, n) local at = getinfo(2, 'n') error(("bad argument #%d%s to %s (%s expected, got %s)"):format(i, want == 'integer' and '(tid)' or '', at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'thread." .. fn .. "'", want, n < i and 'no value' or want == 'integer' and math.type(v) or type(v)), 3) end
  -- No task runs from here on, and every function of the module but msleep, current_id and notify is an error. The original starts the script again from its first line without tasks;
  -- a script that calls this first of all, as it is meant, sees no difference.
  function thread.disable() if off then return end off = true events, timers, fired = {}, {}, {} for id, t in next, tasks do tasks[id] = nil if t ~= me then close(t) end end end
  function thread.disabled() return off end
  local function mark(id, on) if tasks[id] then tasks[id].daemon = on elseif id == 1 then lone = on end end                 -- nothing comes back, also for a task that is gone
  function thread.set_block(...) alive() local id = ... if math.type(id) ~= 'integer' then plain(1, 'set_block', 'integer', id, select('#', ...)) end mark(id, false) end
  function thread.set_no_block(...) alive() local id = ... if math.type(id) ~= 'integer' then plain(1, 'set_no_block', 'integer', id, select('#', ...)) end mark(id, true) end
  function thread.set_strict_sleep(...) alive() local on = ... if type(on) ~= 'boolean' then plain(1, 'set_strict_sleep', 'boolean', on, select('#', ...)) end strict = on end      -- no difference could be seen there
  function thread.set_daemon(...)                                                       -- (id, true or false); nothing comes back, also for a task that is gone
    alive() local n, id, on = select('#', ...), ... if n == 0 then wrong(1, 'tid', 'thread.set_daemon', 'integer', nil, 0) end if type(on) ~= 'boolean' then wrong(2, 'is_daemon', 'thread.set_daemon', 'boolean', on, n) end
    if math.type(id) ~= 'integer' then wrong(1, 'tid', 'thread.set_daemon', 'integer', id, n) end mark(id, on)
  end
  function thread.center_loop_set(...) local t = ... if type(t) ~= 'table' then plain(1, 'center_loop_set', 'table', t, select('#', ...)) end end      -- the original reads the fields wake, sens, cfrunloop of the table: settings of its own loop
  function thread.notify() end                                                           -- no effect could be seen in the original on tasks that sleep or wait, or on events, and nothing comes back
  function thread.run_loop(ms)
    if pumping then error('thread.run_loop: bộ lập lịch đang chạy (gọi trong tác vụ, hẹn giờ hoặc sự kiện)', 2) end
    local t0 = now() ms = tonumber(ms) or 0 if ms <= 0 then ms = math.huge end
    while true do pump() if pending() == 0 then return end local left = ms - (now() - t0) if left <= 0 then return end pause(math.min(left, 100)) end
  end
  timer = { tick = sys.tick, sleep = sys.msleep, elapsed = function(fn, ...) if type(fn) ~= 'function' then error('timer.elapsed: đối số 1 phải là hàm', 2) end local t0 = sys.tick() fn(...) return sys.tick() - t0 end,
    after = function(ms, fn) return start(ms, fn, false) end, every = function(ms, fn) return start(ms, fn, true) end, cancel = thread.timer_stop }
  local function once() for _, t in next, timers do if not t.every then return true end end end
  local function busy() for _, t in next, tasks do if not t.daemon then return true end end end
  function working() return not off and (busy() or next(events) or once()) end
  function finish() while working() do pump() if working() then pause(100) end end end
  P.finish(finish)
  -- sys.sleep(seconds): fractions count, a negative time is none.
  function sys.sleep(...) local s = ... local n = tonumber(s) if not n then wrong(1, 'second', 'sys.sleep', 'number', s, select('#', ...)) end return sys.msleep(n * 1000) end
end

-- ---------- sys.input_text (touch, key, webview, dialog(): Lua/compat/input.lua) ----------
do
  local send, paste = key.send_text, key._paste key._paste = nil
  -- Như tài liệu: chép chữ vào bộ nhớ tạm rồi Cmd + V; "\b" là phím xoá lùi, bấm đúng chỗ nó đứng trong chuỗi.
  function sys.input_text(s, enter)
    s = str(s, 1, 'sys.input_text')
    if s:find('\0', 1, true) then return nil, 'sys.input_text: chuỗi chứa byte 0' end
    if not utf8.len(s) then return nil, 'sys.input_text: không phải UTF-8 hợp lệ' end
    local ok, e = paste(true, enter) if not ok then return nil, e end                                     -- kiểm TRƯỚC khi đổi bộ nhớ tạm
    local pos = 1
    while pos <= #s do
      local a, b = s:find('\b+', pos) local part = s:sub(pos, (a or #s + 1) - 1)
      if part ~= '' then
        local set, why = clipboard.set(part) if not set then return nil, why or 'sys.input_text: không ghi được bộ nhớ tạm' end
        ok, e = paste(false) if not ok then return nil, e end
        sys.msleep(300)                                                                                      -- as the original does: the application reads the pasteboard before the next key and before it changes again
      end
      if not a then break end
      ok, e = send(s:sub(a, b)) if not ok then return nil, e end pos = b + 1 if pos <= #s then sys.msleep(30) end
    end
    if enter then sys.msleep(400) return send('\n') end return true                                          -- the pause of the original before the key
  end
end

-- ---------- sys / device / clear: đơn vị và giá trị trả như handbook ----------
do
  local MB, free, avail, total, used = 1024 * 1024, sys.free_disk_space, sys.available_memory, sys.total_memory, app.used_memory
  function sys.free_disk_space(mount)                                                                  -- MB; mặc định vùng người dùng
    local n, e = free(mount == nil and '/var' or str(mount, 1, 'sys.free_disk_space'))
    if not n and mount == nil then n, e = free(XXT_HOME_PATH or '.') end if not n then return nil, e end return n / MB
  end
  function sys.available_memory() local n = avail() if not n then return nil, 'sys.available_memory: không đọc được' end return n / MB end
  function sys.total_memory() local n = total() if not n then return nil, 'sys.total_memory: không đọc được' end return n / MB end
  function sys.memory_info() local a, t = sys.available_memory(), sys.total_memory() return { available = a, total = t, used = a and t and t - a or nil } end 
  function app.used_memory(who)                                                                        -- MB; other processes: see below
    local n, e = used(who) if not n then return nil, e end return n / MB
  end
  function sys.rnd() return P.random32() end                                                            -- 0 to 4294967295 whatever the arguments, as in the original
  function sys.net_time(timeout, limit)                                                                 -- giây Unix, 0 khi không lấy được
    if timeout ~= nil and not tonumber(timeout) and not (type(timeout) == 'string' and timeout:find('://', 1, true)) then error(("bad argument #1 to 'sys.net_time' (opt.number expected, got %s)"):format(type(timeout)), 2) end
    local url = 'https://www.apple.com' if type(timeout) == 'string' then url, timeout = timeout, limit end
    local code, head = http.head(url, timeout == nil and 2 or timeout) if code == -1 or not head then return 0 end
    for k, v in pairs(json.decode(head) or {}) do if tostring(k):lower() == 'date' then return sys.parse_http_date(tostring(v)) or 0 end end
    return 0
  end
  -- Rights and owner as the original takes them (observed 25 Dec 2026): rights left out or '' are 0, a whole number is taken as it is, text is three or four octal digits or the nine letters of `ls -l`;
  -- an owner or group left out stays as it is. The path is looked at first.
  local LETTERS = { '[r%-]', '[w%-]', '[xsS%-]', '[r%-]', '[w%-]', '[xsS%-]', '[r%-]', '[w%-]', '[xtT%-]' }
  -- '' changes nothing, nothing at all is 000 (1.3.8-20261225, 29 Dec 2026).
  local function mode_of(m, fn, i)
    i = i or 2
    if m == nil or m == '' then return 0 end
    if type(m) == 'number' then return (math.tointeger(m) or bad(i, fn, 'invalid mode: must be a integer or a string', 3)) & 4095 end
    if type(m) ~= 'string' then bad(i, fn, 'invalid mode: must be a integer or a string', 3) end
    local at
    if #m == 3 or #m == 4 then at = m:find('[^0-7]') if not at then return tonumber(m, 8) end
    elseif #m == 9 then
      for k = 1, 9 do if not m:sub(k, k):find(LETTERS[k]) then at = k break end end
      if not at then local v = 0 for k, b in ipairs(BITS) do local c = m:sub(k, k) if c:find('[rwxst]') then v = v | b[1] end if c:find('[sStT]') then v = v | (k == 3 and 2048 or k == 6 and 1024 or 512) end end return v end
    else bad(i, fn, ('invalid mode: `%s` length is not 9 or 4'):format(m), 3) end
    bad(i, fn, ("invalid mode: `%s` contains invalid character '%s' at position %d"):format(m, m:sub(at, at), at), 3)
  end
  local function id_of(v, i, fn)
    if v == nil then return -1 end
    local n = tonumber(v) if not n then bad(i, fn, 'number expected, got ' .. type(v), 3) end
    n = math.tointeger(n) if not n then bad(i, fn, 'number has no integer representation', 3) end return n
  end
  -- 0 when it is done, as in the original (which answers -1 otherwise, or 0 for a tree that does not exist); here nil or false and the reason.
  local lchmod, lchown, chown = sys.lchmod, sys.lchown, sys.chown
  local function path_of(fn, n, p) if type(p) == 'number' then return tostring(p) end if type(p) ~= 'string' then bad(1, fn, 'string expected, got ' .. (n == 0 and 'no value' or type(p)), 3) end return p end
  function sys.lchmod(...) local p, mode = ... p = path_of('sys.lchmod', select('#', ...), p) if mode == '' then return 0 end local ok, e = lchmod(p, mode_of(mode, 'sys.lchmod')) if ok then return 0 end return nil, e end
  function sys.lchown(...) local p, uid, gid = ... p, uid, gid = path_of('sys.lchown', select('#', ...), p), id_of(uid, 2, 'sys.lchown'), id_of(gid, 3, 'sys.lchown') local ok, e = lchown(p, uid, gid) if ok then return 0 end return nil, e end
  function sys.chown(...) local p, uid, gid = ... p, uid, gid = path_of('sys.chown', select('#', ...), p), id_of(uid, 2, 'sys.chown'), id_of(gid, 3, 'sys.chown') local ok, e = chown(p, uid, gid) if ok then return 0 end return nil, e end
  -- The whole tree, never through a link. Changing the owner needs system rights: when iOS refuses, its own error is given.
  -- Children first: "0644" drops the x bit of the folder. Links are changed themselves, never what they lead to.
  local function tree(p, mode, uid, gid)
    if not kind(p) then return false, 'không có ' .. p end
    if uid == -1 and gid == -1 then uid, gid = nil, nil end
    if not mode and not uid then return 0 end
    local ok, e, _, at = P.tree_attr(p, mode, uid, gid) if ok then return 0 end return false, ('%s: %s'):format(at == '' and p or p:gsub('(.)/+$', '%1') .. '/' .. at, e)
  end
  function sys.lchmod_r(...) local p, mode = ... p = path_of('sys.lchmod_r', select('#', ...), p) return tree(p, mode ~= '' and mode_of(mode, 'sys.lchmod_r') or nil) end
  function sys.lchown_r(...) local p, uid, gid = ... p, uid, gid = path_of('sys.lchown_r', select('#', ...), p), id_of(uid, 2, 'sys.lchown_r'), id_of(gid, 3, 'sys.lchown_r') return tree(p, nil, uid, gid) end
  function sys.lchownmod_r(...)
    local p, uid, gid, mode = ... p, uid, gid = path_of('sys.lchownmod_r', select('#', ...), p), id_of(uid, 2, 'sys.lchownmod_r'), id_of(gid, 3, 'sys.lchownmod_r')
    return tree(p, mode ~= '' and mode_of(mode, 'sys.lchownmod_r', 4) or nil, uid, gid)
  end
  local chmod = sys.chmod function sys.chmod(...) local p, mode = ... p = path_of('sys.chmod', select('#', ...), p) if mode == '' then return 0 end local ok, e = chmod(p, mode_of(mode, 'sys.chmod')) if ok then return 0 end return false, ('%s: %s'):format(p, tostring(e)) end
  function sys.location_services() local v = P.device_num('location_services') if v == nil then return nil end return v ~= 0 end
  local STATE = { full = 'Full', charging = 'Charging', unplugged = 'Unplugged' } local state = device.battery_state
  function device.battery_state() local v = state() return v and STATE[tostring(v):lower()] or 'Unknown' end
  local level = device.battery_level function device.battery_level() local v = level() if not v or v < 0 then return nil, 'device.battery_level: iOS chưa cho biết mức pin' end return v end
  function device.front_orien() local v = P.device_num('interface_orientation') return v and math.tointeger(v) or 4 end                          -- hướng giao diện, không phải hướng cầm máy
  local flash = device.flash
  function device.flash_on() local ok, e = flash(true) if ok then return true end return false, e end
  function device.flash_off() local ok, e = flash(false) if ok then return true end return false, e end
end
IS_TROLLSTORE_EDITION = P.trollstore == true XXT_IS_TROLLSTORE_EDITION = IS_TROLLSTORE_EDITION

-- ---------- sys / screen / môi trường ----------
get_elapsed_ms = get_elapsed_ms or P.elapsed                                                        -- không tính thời gian tạm dừng
jbroot = jbroot or function(p) if p == nil then return '/' end if type(p) ~= 'string' and type(p) ~= 'number' then error(("bad argument #1 to 'jbroot' (string expected, got %s)"):format(type(p)), 2) end return tostring(p) end                                                         -- như bản TrollStore của XXTouch: trả nguyên đường dẫn
rootfs = rootfs or function(...) local p = ... if p == nil then return '/' end if type(p) ~= 'string' and type(p) ~= 'number' then error(("bad argument #1 to 'rootfs' (string expected, got %s)"):format(select('#', ...) == 0 and 'no value' or type(p)), 2) end return tostring(p) end
add(screen, 'unrotate_xy', function(x, y, orien)
  x, y, orien = tonumber(x), tonumber(y), math.tointeger(tonumber(orien))
  if not x or not y or not orien then error('screen.unrotate_xy: cần (x, y, hướng 0..3)', 2) end
  return P.unrotate(x, y, math.max(0, math.min(3, orien)))
end)
add(sys, 'ctlbyname', P.sysctl)
do local list, order, busy = {}, {}, false
  local function wrong(i, want, v, n) local at = getinfo(2, 'n') error(("bad argument #%d to %s (%s expected, got %s)"):format(i, at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'register_atexit'", want, n < i and 'no value' or math.type(v) or type(v)), 3) end
  function register_atexit(...)
    local name, callback = ... local n = select('#', ...) if type(name) ~= 'string' then wrong(1, 'string', name, n) end if n < 2 or callback ~= nil and type(callback) ~= 'function' then wrong(2, 'function.nil', callback, n) end
    local old = list[name] if not order[name] then order[#order + 1] = name order[name] = true end list[name] = callback return old
  end
  P.atexit(function() if busy then return end busy = true for _, name in ipairs(order) do local fn = list[name] local ok, e if fn then ok, e = pcall(fn) end if fn and not ok then sys.log('register_atexit "' .. name .. '": ' .. tostring(e)) end end end)
end

-- ---------- http / ftp ----------
do
  function P.escape_url(url, plain)                                                               -- plain: "'" stays, as curl sends it
    -- Chỉ giữ dấu % khi đi cùng hai chữ số hex.
    return (url:gsub("()([^%w%-_%.!~%*%(%);/%?:@&=%+%$,#%[%]])", function(i, c)
      if plain and c == "'" or c == '%' and url:sub(i+1, i+2):match('^%x%x$') then return c end
      return percent[c]
    end))
  end
  local function with_query(url, params)
    if not params then return url end
    local q = http.table_to_form_urlencoded(params)
    if q == '' then return url end
    local base, frag = url:match('^([^#]*)(.*)$')
    local sep = base:find('?', 1, true) and '&' or '?'
    return base .. sep .. q .. frag
  end
  local function payload(o, name)
    if o.multipart then
      local boundary, parts = 'Moc-' .. utils.gen_uuid(), {}
      for k, v in pairs(o.multipart) do
        if type(v) == 'table' then                                                                  -- a file: { path =, filename =, data =, type = }; a table with no content is left out
          local at, body, named, kind = v.path, nil, v.filename, v.type
          if type(at) == 'string' and at ~= '' then body = file.read(at) end
          if body then
            if type(named) ~= 'string' then named = at:match('[^/]+$') end
            if type(kind) ~= 'string' then local ext = at:match('%.([%w_%-]+)$') kind = ext and P.net and P.net.net_mime and P.net.net_mime(ext) end      -- the type is that of the file, not of the name that is sent
          elseif type(v.data) == 'string' then body = v.data end
          if body then
            parts[#parts+1] = '--' .. boundary .. '\r\nContent-Disposition: form-data; name="' .. tostring(k) .. '"' .. (type(named) == 'string' and '; filename="' .. named .. '"' or '') .. '\r\nContent-Type: ' .. (type(kind) == 'string' and kind or 'application/octet-stream') .. '\r\n\r\n' .. body .. '\r\n'
          end
          goto next
        end
        v = v == true and '1' or tostring(v)                                                                             -- the name goes out as it is; a value that is no text is marked
        parts[#parts+1] = '--' .. boundary .. '\r\nContent-Disposition: form-data; name="' .. tostring(k) .. '"\r\n' .. (utf8.len(v) and '' or 'Content-Type: application/octet-stream\r\n') .. '\r\n' .. v .. '\r\n'
        ::next::
      end
      parts[#parts+1] = '--' .. boundary .. '--\r\n'
      return table.concat(parts), 'multipart/form-data; boundary=' .. boundary, true               -- true: a Content-Type of the script does not count
    elseif type(o.data) == 'table' then
      return http.table_to_form_urlencoded(o.data), 'application/x-www-form-urlencoded', true
    elseif o.data ~= nil then
      return str(o.data, 4, 'http')
    elseif o.json ~= nil then
      local text, e = require 'json2'.encode(o.json) if not text then return nil, e end return text, 'application/json', true      -- as NSJSONSerialization writes it, some servers sign the text
    elseif o.upload_file then
      local data = file.read(o.upload_file) if not data then error(("bad argument #1 to field '%s' (field `upload_file` must be a valid file path)"):format(name), 0) end
      return data, 'application/octet-stream'
    end
    return ''
  end
  -- Wrong options, in the words of the original. `name`: the function without its table.
  local function misuse(name, field, want) local l = P.outside(1) local by = getinfo(l + 1, 'l') error(("bad argument #1 to field '%s' (field `%s` must be a %s)"):format(name, field, want), by and by.currentline > 0 and l + 1 or 0) end
  local function options(o, name)
    for _, k in ipairs { 'params', 'multipart', 'json' } do if o[k] ~= nil and type(o[k]) ~= 'table' then misuse(name, k, 'table') end end
    if o.headers ~= nil and type(o.headers) ~= 'table' and type(o.headers) ~= 'string' then misuse(name, 'headers', 'table or string') end
    if o.data ~= nil and type(o.data) ~= 'table' and type(o.data) ~= 'string' and type(o.data) ~= 'number' then misuse(name, 'data', 'string or table') end
  end
  local function header_table(h)                                                                  -- a text is the JSON of a table, as the functions return it
    if type(h) == 'string' then h = h:find('^%s*{') and require 'json2'.decode(h) end return type(h) == 'table' and h or {}
  end
  -- Header texts as they go out there: nothing with a line break, no broken UTF-8; the system writes other than ASCII as \u1ebf.
  local function field(v)
    if type(v) ~= 'string' or v:find('[\r\n]') or not utf8.len(v) or v:find('\237[\160-\191]') then return nil end
    return (v:gsub('[\194-\244][\128-\191]*', function(c) local n = utf8.codepoint(c) if n < 0x10000 then return ('\\u%04x'):format(n) end n = n - 0x10000 return ('\\u%04x\\u%04x'):format(0xD800 + (n >> 10), 0xDC00 + (n & 1023)) end))
  end
  local function prepare(method, o, has_body, raw, name)                                          -- url, headers, body
    options(o, name or method:lower())
    local url = with_query(str(o.url, 1, 'http'), o.params)
    local headers, body, mime, fixed = {}, nil, nil, nil
    if has_body then
      body, mime, fixed = payload(o, method:lower())
      if not body then return nil, mime or 'http: không đọc được tệp' end
    end
    local lang = not (sys.language() or ''):find('^zh') and 'en-US,en;q=0.9' or nil               -- the original asks in English (its app knows English and Chinese); a script expects the same pages
    for k,v in pairs(header_table(o.headers)) do
      k, v = field(k), field(v) local low = k and v and k:lower() if low == 'accept-language' then lang = nil end                 -- numbers and the like are not sent
      if not low then
      elseif low ~= 'content-type' then headers[k] = v
      elseif not fixed then headers[k], mime = v, nil end
      if low == 'cookie' and P.net then P.net.net_cookies(o.url, true) end                       -- those kept for this address are forgotten, as in the original
    end
    if mime then headers['Content-Type'] = mime end if lang then headers['Accept-Language'] = lang end
    return raw and url or P.escape_url(url), headers, body
  end
  P.http_prepare, P.http_headers = prepare, header_table
  local function send(method, o, has_body, raw)
    if method ~= 'HEAD' and o.download_file then
      local to = o.download_file local dir = type(to) == 'string' and (to:match('^(.*)/[^/]*$') or '.')
      if not dir or lfs.attributes(dir == '' and '/' or dir, 'mode') ~= 'directory' or lfs.attributes(to, 'mode') == 'directory' then error(("bad argument #1 to field '%s' (field `download_file` must be a valid path)"):format(method:lower()), 0) end
    end
    local url, headers, body = prepare(method, o, has_body, raw) if not url then return nil, headers end
    local progress = type(o.progress) == 'function' and o.progress or nil
    local job <close>, err = P.http(method, url, headers, body, tonumber(o.timeout) or 10,
      method ~= 'HEAD' and o.download_file or nil, progress and 0 or nil)
    if not job then return nil, err end
    local every, last = tonumber(o.progress_interval_ms) or 100, sys.mtime() if every ~= every or every < 1 then every = 1 end
    local at = {count_of_bytes_sent=0, count_of_bytes_expected_to_send=0, count_of_bytes_received=0, count_of_bytes_expected_to_receive=0}
    while not job:done() do
      if progress then                                                                            -- asked by the clock, also while nothing moves: this is where a script gives up waiting
        local sent, total, received, expected = job:event()
        if sent then at = {count_of_bytes_sent=sent, count_of_bytes_expected_to_send=total, count_of_bytes_received=received, count_of_bytes_expected_to_receive=math.tointeger(expected) or expected} job:ack(false) end
        if sys.mtime() - last >= every then
          last = sys.mtime() local copy = {} for k, v in pairs(at) do copy[k] = v end local ok, stop = pcall(progress, copy)
          if not ok then if P.is_ctl(stop) then error(stop, 0) end sys.log('http progress: ' .. tostring(stop)) end                     -- an error in it does not end the request, true does
          if ok and stop == true then return nil, 'http: hết thời gian chờ' end
        end
      end
      sys.msleep(4)
    end
    return P.http_result(job)
  end
  local ESC = { ['"'] = '\\"', ['\\'] = '\\\\', ['/'] = '\\/', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t', ['\b'] = '\\b', ['\f'] = '\\f' }
  local function quoted(v) return '"' .. tostring(v):gsub('[%c"\\/]', function(c) return ESC[c] or ('\\u%04x'):format(c:byte()) end) .. '"' end
  function P.header_json(h)                                                                       -- the layout of NSJSONSerialization: scripts search this text
    local out = {} for k, v in pairs(h) do out[#out+1] = '  ' .. quoted(k) .. ' : ' .. quoted(v) end
    return '{\n' .. table.concat(out, ',\n') .. '\n}'
  end
  -- The original runs in English on every phone: the words of the system for its error numbers.
  local WORDS = { ['-1'] = 'unknown error', ['-999'] = 'cancelled', ['-1000'] = 'bad URL', ['-1001'] = 'The request timed out.', ['-1002'] = 'unsupported URL', ['-1003'] = 'A server with the specified hostname could not be found.', ['-1004'] = 'Could not connect to the server.',
    ['-1005'] = 'The network connection was lost.', ['-1006'] = 'The DNS lookup failed.', ['-1007'] = 'too many HTTP redirects', ['-1008'] = 'resource unavailable', ['-1009'] = 'The Internet connection appears to be offline.', ['-1011'] = 'There was a bad response from the server.',
    ['-1014'] = 'zero byte resource', ['-1015'] = 'cannot decode raw data', ['-1016'] = 'cannot decode content data', ['-1017'] = 'cannot parse response', ['-1018'] = 'International roaming is currently off.', ['-1020'] = 'A data connection is not currently allowed.',
    ['-1022'] = 'The resource could not be loaded because the App Transport Security policy requires the use of a secure connection.', ['-1100'] = 'The requested URL was not found on this server.', ['-1102'] = 'You do not have permission to access the requested resource.',
    ['-1200'] = 'An SSL error has occurred and a secure connection to the server cannot be made.', ['-1201'] = 'The certificate for this server has expired.', ['-1202'] = 'The certificate for this server is invalid.', ['-1203'] = 'The certificate for this server was signed by an unknown certifying authority.', ['-1204'] = 'The certificate for this server is not yet valid.' }
  local function words(no, url)
    local w = WORDS[no] if not w or not no:find('^%-120[1-4]$') then return w end                 -- certificates: with the name of the server
    return ('%s You might be connecting to a server that is pretending to be “%s” which could put your confidential information at risk.'):format(w, url:match('^%a[%w+.-]*://([^/:?#]*)') or url)
  end
  function P.english_error(e)                                                                     -- the text of an NSError in the language of the phone
    local no, what = e:match('^Error Domain=NSURLErrorDomain Code=(%-%d+) "(.-)" UserInfo=') local w = no and words(no, e:match('NSErrorFailingURLStringKey=([^,}]*)') or '')
    if not w or w == what or what == '' then return e end
    local out, from = {}, 1 while true do local i, j = e:find(what, from, true) if not i then break end out[#out + 1] = e:sub(from, i - 1) .. w from = j + 1 end return table.concat(out) .. e:sub(from)
  end
  function P.url_error(e, url)                                                                    -- the description of an NSError, as the original returns it
    local what, no = tostring(e):match('^http: (.*) %[(%-%d+)%]$') what = words(no, tostring(url)) or what if tostring(e):find('url không hợp lệ', 1, true) then what, no = 'unsupported URL', '-1002' end if not no then return e end
    return ('Error Domain=NSURLErrorDomain Code=%s "%s" UserInfo={NSLocalizedDescription=%s, NSErrorFailingURLStringKey=%s, NSErrorFailingURLKey=%s}'):format(no, what, what, tostring(url), tostring(url))
  end
  local function limited(v, name)                                                                 -- argument 2: seconds
    if v == nil or tonumber(v) then return tonumber(v) end
    error(("bad argument #2(timeout) to 'http.%s' (opt.number expected, got %s)"):format(name, type(v)), 3)
  end
  function P.http_call(method, url, timeout, headers, data, raw)
    local name = method:lower() if method:find('[^%w_-]') or method == '' then error('http: bad method', 3) end
    local call = P.http_method[method:upper()] and http[name] or P.make_http(method:upper()) return call(url, timeout, headers, data, raw)
  end
  P.http_method = {}
  function P.make_http(method)
    local has_body, name = method ~= 'GET' and method ~= 'HEAD', method:lower()
    return function(url, timeout, headers, data, raw)
      if type(url) == 'userdata' and P.http_session then local r = table.pack(P.http_session(method, url, timeout, headers, data, raw)) return table.unpack(r, 1, r.n) end      -- no tail call: errors name the method as the calling line does
      if type(url) ~= 'string' and type(url) ~= 'table' then error(("bad argument #1(session) to 'http.%s' (http_session_object expected, got %s)"):format(name, type(url)), 2) end
      if type(url) == 'table' and type(url.url) ~= 'string' then error(("bad argument #1 to field '%s' (field `url` must be a string)"):format(name), 2) end
      local o = url
      if type(url) ~= 'table' then
        if headers ~= nil and type(headers) ~= 'table' and type(headers) ~= 'string' and type(timeout) ~= 'table' and type(timeout) ~= 'string' then headers = nil end      -- the original looks at a table, or at a text with JSON
        if type(timeout) == 'table' and (not has_body or method == 'DELETE') then
          return send(method, {url=url, headers=timeout, timeout=headers or 30}, false, true)
        elseif type(timeout) == 'string' and (method == 'POST' or method == 'PUT') then
          return send(method, {url=url, headers=headers, data=timeout, timeout=data or 30}, true, true)
        end
        if not has_body then raw, data = data, nil end
        o = {url=url, timeout=limited(timeout, name), headers=headers, data=data}
      end
      if o.timeout and tonumber(o.timeout) and tonumber(o.timeout) <= 0 then return -1, nil, nil end
      local body, code, h = send(method, o, has_body, raw)
      if not body then
        if tostring(code):find('hết thời gian chờ', 1, true) then return -1, nil, nil end
        return -1, '', P.url_error(code, o.url)
      end
      return code, P.header_json(h), body                                                              -- a HEAD that is sent on by 303 becomes a GET and has one
    end
  end
  for _, method in ipairs{'GET','HEAD','POST','PUT','DELETE','PATCH','OPTIONS','TRACE','MKCOL','COPY','MOVE','LOCK','UNLOCK','PROPFIND','PROPPATCH'} do
    P.http_method[method] = true http[method:lower()] = P.make_http(method)
  end
  function httpGet(url, timeout)
    local code, _, body = http.get(url, timeout) return code == -1 and '' or body
  end
  function httpPost(url, data, timeout)
    local code, _, body = http.post(url, timeout, nil, data) return code == -1 and '' or body
  end
end
function http.download(url, path, timeout, resume, callback, chunk)
  local headers
  if type(timeout) == 'table' or (timeout == nil and type(resume) == 'number') then
    headers, timeout, resume = timeout, resume, false
  end
  if type(url) == 'number' then url = tostring(url) end if type(path) == 'number' then path = tostring(path) end
  local function want(i, kind, v, good) if good then return end local by = getinfo(3, 'l') by = by and by.currentline > 0
    error(("bad argument #%d to '%s' (%s expected, got %s)"):format(i, by and 'http.download' or '?', kind, v == nil and (i == 1 and path == nil or i == 2 and timeout == nil and resume == nil) and 'no value' or type(v)), by and 3 or 0) end
  want(1, 'string', url, type(url) == 'string') want(2, 'string', path, type(path) == 'string') want(3, 'opt.number', timeout, timeout == nil or tonumber(timeout)) want(4, 'opt.boolean', resume, resume == nil or type(resume) == 'boolean')
  want(5, 'opt.function', callback, callback == nil or type(callback) == 'function') want(6, 'opt.number', chunk, chunk == nil or tonumber(chunk)) timeout = tonumber(timeout) if not timeout or timeout <= 0 then timeout = 10 end chunk = chunk and math.floor(tonumber(chunk))
  local scheme = (url:match('^(%a[%w+.-]*)://') or 'http'):lower()
  if scheme == 'ftp' then local ok, e = ftp.download(url, path, timeout, resume, callback, chunk) if not ok and tostring(e):find('không kết nối được', 1, true) then e = "Couldn't connect to server" end return ok, e end
  if scheme == 'file' then
    local from, data, e = (url:sub(8):gsub('^localhost/', '/'):gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)) data = file.read(from) if not data then return false, ('No such file `%s`.'):format(url) end
    data, e = file.write(path, data) if not data then return false, e end local n = file.size(path) return true, { resource_size = n, start_pos = 0, size_download = n, speed_download = 0 }
  end
  if P.http_file and (scheme == 'http' or scheme == 'https') then
    local lines = {} for k, v in pairs(headers or {}) do k, v = tostring(k), tostring(v) if k ~= '' and not (k .. v):find('[\r\n%z]') and not k:find('[:%s]') then lines[#lines + 1] = k .. ': ' .. v .. '\r\n' end end table.sort(lines)
    local job <close>, err = P.http_file(P.escape_url(url, true), table.concat(lines), path, math.ceil(math.min(timeout, 2000000) * 1000), resume or false, callback ~= nil, chunk or 0)
    if job then
      local function info(total, start, count, speed) return { resource_size = total, start_pos = start, size_download = count, speed_download = speed < 1e18 and math.floor(speed) or 0 } end local stopped
      while not job:done() do
        local total, start, count, speed = job:event()
        if total then                                                                               -- true ends the transfer; an error in the function does not, as in the original
          local ok, stop = pcall(callback, info(total, start, count, speed)) if not ok then if P.is_ctl(stop) then error(stop, 0) end sys.log('http.download: ' .. tostring(stop)) end stopped = ok and stop == true job:ack(stopped)
        end
        sys.msleep(4)
      end
      local total, start, count, speed = P.ftp_result(job)
      if stopped then return false, 'Failed writing received data to disk/application' end if not total then return false, start end return true, info(total, start, count, speed)
    elseif err then return false, err end
  end
  local have = resume and file.size(path)
  local job <close>, err = P.http('GET', P.escape_url(url), headers, nil, timeout or 10, path, callback and 0 or nil, true, resume, chunk)
  if not job then return false, err end
  local function info(total, start, count, speed)
    return {resource_size=total, start_pos=start, size_download=count, speed_download=math.type(speed) == 'float' and speed < 1e18 and math.floor(speed) or 0}
  end
  local stopped
  while not job:done() do
    if callback then
      local total, start, count, speed = job:event()
      if total then stopped = callback(info(total, start, count, speed)) == true job:ack(stopped) end
    end
    sys.msleep(4)
  end
  local total, start, count, speed = P.http_result(job)
  if stopped then return false, 'Failed writing received data to disk/application' end            -- ended by the callback; what has arrived stays in the file
  if not total and math.type(have) == 'integer' and have > 0 and tostring(start):find('range', 1, true) then      -- nothing left to fetch
    local code, h = http.head(url, timeout, headers) h = code == 200 and json.decode(h) if h then for k, v in pairs(h) do if k:lower() == 'content-length' and math.tointeger(tonumber(v)) == have then return true, info(have, have, 0, 0.0) end end end
  end
  if not total and tostring(start):find('tệp đích', 1, true) then local f, why = io.open(path, 'ab') if f then f:close() else return false, why end end
  if not total then                                                                               -- the wording of the original (libcurl)
    local no = tostring(start):match('%[(%-%d+)%]$') local t = { ['-1004'] = "Couldn't connect to server", ['-1003'] = "Couldn't resolve host name", ['-1001'] = 'Timeout was reached', ['-1005'] = 'Transferred a partial file', ['-1002'] = 'Unsupported protocol' }
    return false, t[no] or start
  end
  return true, info(total, start, count, speed)
end

add(http, 'table_to_form_urlencoded', function(t)
  if type(t) ~= 'table' then return nil end
  local out = {}
  local function enc(v) if type(v) == 'boolean' then v = v and '1' or '0' elseif v == json.null then v = '<null>' elseif math.type(v) == 'float' then v = math.tointeger(v) or ('%.16g'):format(v) end return (tostring(v):gsub('[^%w%-_%.~]', function(c) return ('%%%02X'):format(c:byte()) end)) end
  local function put(key, v, depth)
    if type(v) == 'function' or type(v) == 'thread' or type(v) == 'userdata' and v ~= json.null then return end
    if type(v) ~= 'table' then out[#out + 1] = enc(key) .. '=' .. enc(v) return end
    if depth > 32 then error('http.table_to_form_urlencoded: lồng quá sâu', 3) end
    -- As observed: a list (whole numbers above 0 as the only keys) counts from 0 as far as # goes; everything else is sent with its own keys.
    local list, ks, by = true, {}, {} for k, x in pairs(v) do if math.type(k) ~= 'integer' or k < 1 then list = false end k = tostring(k) ks[#ks + 1] = k by[k] = x end
    if list then for i = 1, #v do if v[i] ~= nil then put(('%s[%d]'):format(key, i - 1), v[i], depth + 1) end end return end table.sort(ks)
    for _, k in ipairs(ks) do put(('%s[%s]'):format(key, k), by[k], depth + 1) end
  end
  local ks, by = {}, {} for k, v in pairs(t) do k = tostring(k) ks[#ks + 1] = k by[k] = v end table.sort(ks)                 -- thứ tự khoá cố định (tài liệu không quy định)
  for _, k in ipairs(ks) do put(k, by[k], 1) end
  return table.concat(out, '&')
end)
do
  local function decode(s)
    return s and (s:gsub('%%(%x%x)', function(h) return string.char(tonumber(h,16)) end))
  end
  local function transfer(up,a,b,c,d,e,f,g)
    for i = 1, 2 do local v = (select(i, a, b)) if type(a) ~= 'table' and type(v) ~= 'string' then P.fail(("bad argument #%d to 'ftp.%s' (string expected, got %s)"):format(i, up and 'upload' or 'download', v == nil and 'no value' or type(v))) end end
    local url, path = up and b or a, up and a or b
    local p, legacy, bad
    if type(a)=='table' then p,legacy=a,true
    elseif type(url)=='string' and url:match('^[Ff][Tt][Pp]://') then
      local hp, remote = url:sub(7):match('^([^/]+)(/.*)$')
      if not hp or type(path)~='string' or path=='' then return false,'ftp: thiếu đường dẫn' end
      local auth, tail = hp:match('^([^@]*)@(.+)$')
      local user, pass
      if auth then hp=tail user,pass=auth:match('^([^:]*):?(.*)$') end
      local host,port=hp:match('^(.-):(%d+)$')
      if not host then host=hp end
      remote=decode(remote)
      if url:sub(-1)=='/' then
        local name=path:match('([^/]+)$')
        if not up or not name then return false,'ftp: thiếu tên tệp' end
        remote=remote..name
      end
      p={host=host,port=port,user=decode(user),pass=decode(pass),remote=remote,path=path,
         timeout=c,resume=d,callback=e,buffer_size=f}
      bad=false
    elseif type(c)=='string' then
      p,legacy={host=a,remote=b,path=c,user=d,pass=e,port=f,timeout=g},true
    else return false,'ftp: URL không hợp lệ' end
    local seconds,port,chunk=tonumber(p.timeout or 10),math.tointeger(p.port or 21),math.tointeger(p.buffer_size or 0)
    path=p['local'] or p.path
    if legacy and port==0 then port=21 end
    if legacy and seconds==0 then seconds=10 end
    if type(p.host)~='string' or p.host=='' or type(path)~='string' or type(p.remote)~='string'
       or not seconds or not (seconds>0 and seconds<=2147483) or not port or not chunk
       or (p.callback and type(p.callback)~='function') then return bad,'ftp: tham số không hợp lệ' end
    local job <close>,err=P.ftp_start(p.host,port,p.user,p.pass,p.remote,path,math.ceil(seconds*1000),
                                     up,p.resume,p.callback~=nil and p.callback~=false,chunk)
    if not job then return bad,err end
    local function info(total,start,count,speed)
      if up then return {resource_size=total,start_pos=start,size_upload=count,speed_upload=speed} end
      return {resource_size=total,start_pos=start,size_download=count,speed_download=speed}
    end
    while not job:done() do
      local total,start,count,speed=job:event()
      if total then job:ack(p.callback(info(total,start,count,speed))==true) end
      sys.msleep(4)
    end
    local total,start,count,speed=P.ftp_result(job)
    if not total then return bad,start end
    if legacy then return true end
    return true,info(total,start,count,speed)
  end
  function ftp.download(...) return transfer(false,...) end
  function ftp.upload(...) return transfer(true,...) end
end
add(ftp, 'cmd', function(url, cmd, timeout)
  for i = 1, 2 do local v = (select(i, url, cmd)) if type(v) ~= 'string' then error(("bad argument #%d to 'ftp.cmd' (string expected, got %s)"):format(i, v == nil and 'no value' or type(v)), 2) end end
  if cmd == '' or cmd:find('[\r\n%z]') then return nil, 'ftp.cmd: URL hoặc lệnh không hợp lệ' end
  local rest = url:match('^[Ff][Tt][Pp]://(.+)$') if not rest then return nil, 'ftp.cmd: URL phải bắt đầu bằng ftp://' end
  local auth, p = rest:match('^([^/]*)(.*)$')
  local cred, hostport = auth:match('^(.*)@([^@]*)$') hostport = hostport or auth
  local user, pass = nil, nil if cred then user, pass = cred:match('^([^:]*):?(.*)$') end
  local host, port = hostport:match('^(.-):(%d+)$') host = host or hostport
  if host == '' then return nil, 'ftp.cmd: thiếu tên máy' end
  local un = string.decode_uri_component
  local sec = tonumber(timeout) or 10 if not (sec > 0 and sec <= 3600) then return nil, 'ftp.cmd: thời gian chờ không hợp lệ' end
  p = un((p:gsub('^/', '')))
  if p:find('[\r\n%z]') or (user and un(user):find('[\r\n%z]')) or (pass and un(pass):find('[\r\n%z]')) then return nil, 'ftp.cmd: URL không hợp lệ' end
  -- Như tài liệu: lệnh chứa LIST/NLST (chữ hoa) bị bỏ qua, chỉ làm yêu cầu mặc định của URL.
  local job <close>,err=P.ftp_start(host, tonumber(port) or 21, user and un(user), pass and un(pass), p, (cmd:find('LIST', 1, true) or cmd:find('NLST', 1, true)) and '' or cmd, math.ceil(sec * 1000),nil)
  if not job then return nil,err end
  while not job:done() do sys.msleep(4) end
  return P.ftp_result(job)
end)

-- ---------- plist: load / dump / data_convert (XML, nhị phân, OpenStep) ----------
local function openstep_read(s)
  local pos, depth = 1, 0
  local function fail(m) error(m .. ' ở byte ' .. pos, 0) end
  local function space() while true do local a = s:match('^%s+()', pos) if a then pos = a end
      if s:sub(pos, pos + 1) == '/*' then local e = select(2, s:find('*/', pos + 2, true)) if not e then fail('chú thích chưa đóng') end pos = e + 1
      elseif s:sub(pos, pos + 1) == '//' then pos = s:find('\n', pos, true) or #s + 1 elseif not a then return end end end
  local ESC = { n = '\n', t = '\t', r = '\r', a = '\a', b = '\b', f = '\f', v = '\v' }
  local value
  local function word()
    local q = s:sub(pos, pos)
    if q ~= '"' and q ~= "'" then local w, e = s:match('^([%w%$%./:_%-]+)()', pos) if not w then fail('ký tự lạ') end pos = e return w end
    local out, i = {}, pos + 1
    while true do
      local a = s:find('[\\' .. q .. ']', i) if not a then fail('chuỗi chưa đóng') end
      out[#out + 1] = s:sub(i, a - 1)
      if s:sub(a, a) == q then pos = a + 1 return table.concat(out) end
      local c = s:sub(a + 1, a + 1)
      local o = s:match('^[0-7][0-7]?[0-7]?', a + 1) local u = s:match('^U(%x%x%x%x)', a + 1)
      if o then out[#out + 1] = utf8.char(tonumber(o, 8)) i = a + 1 + #o
      elseif u then
        local n, w = tonumber(u, 16), 6
        local lo = n >= 0xD800 and n < 0xDC00 and s:match('^\\U(%x%x%x%x)', a + 6)
        if lo then n, w = 0x10000 + ((n - 0xD800) << 10) + (tonumber(lo, 16) - 0xDC00), 12 end
        out[#out + 1] = utf8.char(n) i = a + w
      else out[#out + 1] = ESC[c] or c i = a + 2 end
    end
  end
  function value()
    space() depth = depth + 1 if depth > 128 then fail('lồng quá sâu') end
    local c, r = s:sub(pos, pos), nil
    if c == '{' then r = {} pos = pos + 1
      while true do space() if s:sub(pos, pos) == '}' then pos = pos + 1 break end
        local k = word() space() if s:sub(pos, pos) ~= '=' then fail('thiếu "="') end pos = pos + 1
        r[k] = value() space() if s:sub(pos, pos) == ';' then pos = pos + 1 elseif s:sub(pos, pos) ~= '}' then fail('thiếu ";"') end end
    elseif c == '(' then r = setmetatable({}, plist.array_mt) pos = pos + 1
      while true do space() if s:sub(pos, pos) == ')' then pos = pos + 1 break end
        r[#r + 1] = value() space() if s:sub(pos, pos) == ',' then pos = pos + 1 elseif s:sub(pos, pos) ~= ')' then fail('thiếu ","') end end
    elseif c == '<' then local h, e = s:match('^<([%x%s]*)>()', pos) if not h then fail('dữ liệu <…> hỏng') end h = h:gsub('%s', '') if #h % 2 == 1 then fail('số chữ hex lẻ') end
      pos = e r = plist.data((h:gsub('%x%x', function(x) return string.char(tonumber(x, 16)) end)))
    else r = word() end
    depth = depth - 1 return r
  end
  local v = value() space() if pos <= #s then fail('còn thừa nội dung') end
  return v
end
-- The text the original gives for "openstep" is the description Foundation prints of an object (asked of it 2026-12-26): an array or dictionary starts on its own indentation, also after "key = "; text is bare
-- only when it is made of ASCII letters and digits; data as {length = 3, bytes = 0xfffe01}. Text with escapes and lists read back, data does not.
local DESC = { ['"'] = '\\"', ['\\'] = '\\\\', ['\a'] = '\\a', ['\b'] = '\\b', ['\t'] = '\\t', ['\n'] = '\\n', ['\v'] = '\\v', ['\f'] = '\\f', ['\0'] = '' }
local json_null = json.null
local function openstep_write(v)
  local function text(s)
    if s ~= '' and not s:find('[^%w]') then return s end
    s = s:gsub('[%z\a-\f"\\]', DESC)
    if s:find('[\128-\255]') then s = s:gsub(utf8.charpattern, function(c) local n = #c > 1 and utf8.codepoint(c) if not n then return nil end if n < 0x10000 then return ('\\U%04x'):format(n) end n = n - 0x10000 return ('\\U%04x\\U%04x'):format(0xD800 + (n >> 10), 0xDC00 + (n & 0x3FF)) end) end
    return '"' .. s .. '"'
  end
  local function data(b)
    if #b == 0 then return '""' end local h = b:gsub('.', function(c) return ('%02x'):format(c:byte()) end)
    if #b > 24 then local function four(x) return (x:gsub('%x%x%x%x%x%x%x%x', '%0 ')) end h = four(h:sub(1, 32)) .. '... ' .. four(h:sub(-16)) end
    return ('{length = %d, bytes = 0x%s}'):format(#b, h)
  end
  local function leaf(x, bare)                                                                      -- bare: the whole answer is this one value
    if json_null ~= nil and x == json_null then x = '<null>' elseif type(x) == 'boolean' then return x and '1' or '0'
    elseif type(x) == 'number' then x = math.type(x) == 'float' and (x ~= x and 'nan' or ('%.16g'):format(x)) or tostring(x)
    elseif type(x) == 'table' then if x.tag == 'data' then return data(x.val) end x = x.tag == 'date' and P.openstep_date(x) or tostring(x.val) end
    return bare and x or text(x)
  end
  local out = {}
  local function put(x, ind, depth)
    if depth > 128 then error('nested too deep', 0) end
    local pad, list = ind .. '    ', getmetatable(x) == plist.array_mt out[#out + 1] = ind .. (list and '(\n' or '{\n')
    local function item(y) if type(y) == 'table' and not plist.is_wrapped(y) then put(y, pad, depth + 1) else out[#out + 1] = leaf(y) end end
    if list then for i = 1, #x do out[#out + 1] = pad item(x[i]) out[#out + 1] = i < #x and ',\n' or '\n' end
    else local ks = {} for k in next, x do ks[#ks + 1] = k end table.sort(ks) for _, k in ipairs(ks) do out[#out + 1] = pad .. text(k) .. ' = ' item(x[k]) out[#out + 1] = ';\n' end end
    out[#out + 1] = ind .. (list and ')' or '}')
  end
  if type(v) == 'table' and not plist.is_wrapped(v) then put(v, '', 1) return table.concat(out) end
  return leaf(v, true)
end
local function known(s) return s:sub(1, 8) == 'bplist00' or s:match('^%s*<[%?!%a]') or s:match('^\xEF\xBB\xBF%s*<[%?!%a]') end
-- What the original gives and takes: a date is the string "Date<|:|>2024-01-02T03:04:05.000Z", data its bytes; a UID is left out. plist.data_convert keeps every type.
local DATE = '^Date<|:|>(%d%d%d%d%-%d%d%-%d%dT%d%d:%d%d:%d%d)%.?%d*Z$'
local function cut(s) return s:find('\0', 1, true) and s:match('^%Z*') or s end                          -- a NUL ends a text there: when it is read, and in binary lists
local function plain(v)
  if type(v) ~= 'table' then return type(v) == 'string' and cut(v) or v end
  if plist.is_wrapped(v) then
    if v.tag == 'data' then return v.val elseif v.tag ~= 'date' then return nil end
    if type(v.val) == 'string' then return 'Date<|:|>' .. v.val:gsub('Z$', '') .. '.000Z' end
    local ms = math.floor(v.val * 1000 + 0.5) return ('Date<|:|>%s.%03dZ'):format(os.date('!%Y-%m-%dT%H:%M:%S', ms // 1000 + 978307200), ms % 1000)
  end
  if #v > 0 or getmetatable(v) == plist.array_mt then local o = {} for i = 1, #v do local x = plain(v[i]) if x ~= nil then o[#o + 1] = x end end return setmetatable(o, plist.array_mt) end       -- mảng rỗng vẫn là mảng khi ghi lại
  local o = {} for k, x in pairs(v) do o[type(k) == 'string' and cut(k) or k] = plain(x) end return o
end
-- A Lua table as the original writes it: only whole numbers from 1 as keys = an array of its items up to the length, holes left out; other keys become text; functions and threads are left out;
-- 3.0 is an integer; text that is not UTF-8, or that XML cannot hold, is data.
local function forwrite(v, seen)
  local k = type(v)
  if k == 'string' then local d = v:match(DATE) if d then return plist.date(d .. 'Z') end if not utf8.len(v) or seen.xml and (v:find('[\1-\8\11\12\14-\31]') or v:find('\xEF\xBF[\xBE\xBF]')) then return plist.data(v) end return seen.xml and v:gsub('%z', '\u{F0000}') or seen.text and v or cut(v) end      -- the mark becomes a NUL again below
  if k == 'number' then return math.type(v) == 'float' and math.tointeger(v) or v elseif k == 'boolean' then return v elseif k == 'function' or k == 'thread' or k == 'nil' then return nil end
  if seen.text and k == 'userdata' then return v == json_null and v or nil end if k ~= 'table' then error('plist: ' .. k, 0) end
  if plist.is_wrapped(v) then return v end if seen[v] then error('plist: cycle', 0) end seen[v] = true
  local o, list = {}, next(v) ~= nil or getmetatable(v) == plist.array_mt or getmetatable(v) == json.array_mt
  for q in next, v do if math.type(q) ~= 'integer' or q < 1 then list = false break end end
  if list then for i = 1, #v do local x = forwrite(rawget(v, i), seen) if x ~= nil then o[#o + 1] = x end end setmetatable(o, plist.array_mt)
  else for q, x in next, v do q = type(q) == 'boolean' and (q and '1' or '0') or tostring(q) if q:find('\0', 1, true) then q = seen.xml and q:gsub('%z', '\u{F0000}') or seen.text and q or cut(q) end o[q] = forwrite(x, seen) end end
  seen[v] = nil return o
end
function P.openstep_date(x) return (plain(x):gsub('^Date<|:|>(.-)T(.-)%.%d+Z$', '%1 %2 +0000')) end
local function date_text(secs) return plain(plist.date(secs)) end
local function plist_read(s, typed)
  if type(s) ~= 'string' then return nil end
  if not typed and P.plist_load then local ok, v = pcall(P.plist_load, s, plist.array_mt, date_text) if ok and v ~= nil then return v end end      -- compat/std_plist.c: ordinary lists; what it does not know comes here
  local ok, v local bare = string.strip_utf8_bom(s) if known(s) then ok, v = pcall(plist.decode, bare, { typed = true }) else ok, v = pcall(openstep_read, bare) if not ok and bare:find('=.*;') then ok, v = pcall(openstep_read, '{' .. bare .. '}') end end          -- a = b; without braces: a strings file
  if not ok then return nil end if typed then return v end return plain(v)
end
local function plist_format(f, fn) if f ~= nil and type(f) ~= 'string' and type(f) ~= 'number' then bad(2, fn, 'string expected, got ' .. type(f), 3) end local o = tostring(f or 'xml') if o == 'XML' then o = 'xml' end if o ~= 'xml' and o ~= 'binary' and o ~= 'openstep' then bad(2, fn, ("invalid option '%s'"):format(f), 3) end return o end
local function plist_write(v, f)
  local ok, s
  if f ~= 'openstep' and P.plist_dump then ok, s = pcall(P.plist_dump, v, f == 'binary', plist.array_mt, json.array_mt) if ok and s then return s end end
  ok, v = pcall(forwrite, v, { xml = f == 'xml', text = f == 'openstep' }) if not ok then return nil end
  if f == 'xml' then ok, s = pcall(plist.encode, v) if ok and type(s) == 'string' then s = s:gsub('\u{F0000}', '\0') end elseif f == 'binary' then ok, s = pcall(plist.encode_binary, v) else ok, s = pcall(openstep_write, v) end
  if ok and type(s) == 'string' then return s end return nil
end
do local strict = plist.write                                              -- the same rules as plist.dump; what cannot be written: nil, reason
  function plist.write(p, t, f)
    p = str(p, 1, 'plist.write') if type(t) ~= 'table' then bad(2, 'plist.write', 'table expected, got ' .. (math.type(t) or type(t)), 2) end
    if f ~= nil and type(f) ~= 'boolean' and type(f) ~= 'string' and type(f) ~= 'number' then error("bad argument #3(with_binary|format) to 'plist.write' (opt.boolean.string expected, got " .. type(f) .. ')', 2) end
    f = (f == true or f == 'binary') and 'binary' or 'xml'                                -- any other text writes XML, as in the original
    local s = plist_write(t, f) if not s then return strict(p, t, f) end
    return file.write(p, s) == true                                                       -- true or false alone
  end
end
add(plist, 'load', function(s) str(s, 1, 'plist.load') local v = plist_read(s) if type(v) == 'table' then return v end return nil end)
function plist.read(p, opts)                                                            -- mọi dạng: XML, nhị phân, OpenStep; { typed = true }: giữ kiểu ngày/dữ liệu (phần mở rộng)
  local s, e = file.read(str(p, 1, 'plist.read')) if not s then return nil, e and e:find('No such file', 1, true) and 'plist.read: file not found.' or e end
  local v = plist_read(s, type(opts) == 'table' and opts.typed == true) if type(v) ~= 'table' then return nil end return v
end
add(plist, 'dump', function(t, f) if type(t) ~= 'table' then bad(1, 'plist.dump', 'table expected, got ' .. type(t), 2) end f = plist_format(f, 'plist.dump') return plist_write(t, f) end)
add(plist, 'data_convert', function(s, f) s, f = str(s, 1, 'plist.data_convert'), plist_format(f, 'plist.data_convert') local v = plist_read(s, true) if v == nil then return nil end return plist_write(v, f) end)

-- ---------- utils: ngày giờ ----------
local DAY, MON = { 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat' }, { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
-- Days since 1970 of a date and back. Before 15 October 1582 the Julian calendar, as in the system's formatter; year 0 and earlier: years before our era, written without a sign.
local function days(y, m, d) if m <= 2 then y = y - 1 end local doy = (153 * (m > 2 and m - 3 or m + 9) + 2) // 5 + d - 1 local z = y * 365 + y // 4 - y // 100 + y // 400 + doy - 719468
  if z < -141427 then z = y * 365 + y // 4 + doy - 719470 end return z end
local function civil(z) local j = z < -141427 z = z + (j and 719470 or 719468) local y                                    -- years begin in March
  if j then y = (4 * z + 3) // 1461 else local era = z // 146097 local doe = z - era * 146097 y = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365 + era * 400 end
  local doy = z - (y * 365 + y // 4) if not j then doy = doy + y // 100 - y // 400 end local mp = (5 * doy + 2) // 153 local m = mp < 10 and mp + 3 or mp - 9 return y + (m <= 2 and 1 or 0), m, doy - (153 * mp + 2) // 5 + 1 end
local LAST = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function epoch(y, mo, d, h, mi, s, off)
  if mo < 1 or mo > 12 or d < 1 or d > LAST[mo] or h > 23 or mi > 59 or s >= 60 then return nil end
  if mo == 2 and d == 29 and not (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)) then return nil end
  return days(y, mo, d) * 86400.0 + h * 3600 + mi * 60 + s - (off or 0)
end
local LONG = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December' }
local WEEK = { sunday = 1, monday = 2, tuesday = 3, wednesday = 4, thursday = 5, friday = 6, saturday = 7 } for i, n in ipairs(DAY) do WEEK[n:lower()] = i end                 -- which day it is does not matter
local MONTH = {} for i, n in ipairs(MON) do MONTH[n:lower()], MONTH[LONG[i]:lower()] = i, i end
local function whole(s) return math.tointeger(tonumber(s)) end
add(utils, 'date_from_rfc1123', function(s)                              -- "Thu, 01 Jan 1970 00:00:00 GMT", no other zone
  local w, d, mon, y, h, mi, sec = str(s, 1, 'utils.date_from_rfc1123'):match('^%s*(%a+),%s+(%d%d?)%s+(%a+)%s+(%d+)%s+(%d%d?):(%d%d?):(%d%d?)%s+GMT%s*$')
  local m = w and WEEK[w:lower()] and MONTH[mon:lower()] local r = m and #y < 10 and epoch(whole(y), m, whole(d), whole(h), whole(mi), whole(sec), 0)
  if r then return r end return nil, 'Invalid RFC 1123 date'
end)
add(utils, 'date_from_rfc3339', function(s)                              -- "2024-01-02T03:04:05[.678]" and Z, +07:00, +0700 or +07
  local y, mo, d, h, mi, sec, z = str(s, 1, 'utils.date_from_rfc3339'):match('^%s*(%d+)%-(%d%d?)%-(%d%d?)T(%d%d?):(%d%d?):([%d%.]+)%s*([Zz%+%-][%d:]*)%s*$')
  local n, f = (sec or ''):match('^(%d%d?)(%.?%d*)$') local off = z and (z:upper() == 'Z' and 0) if z and not off then local sg, hh, mm = z:match('^([%+%-])(%d%d):?(%d?%d?)$') if hh and (mm == '' or #mm == 2) then mm = mm == '' and 0 or whole(mm) if whole(hh) < 24 and mm < 60 then off = (sg == '-' and -1 or 1) * (whole(hh) * 3600 + mm * 60) end end end
  local r = off and n and f ~= '.' and #y < 10 and epoch(whole(y), whole(mo), whole(d), whole(h), whole(mi), tonumber(n .. f:sub(1, 4)), off)
  if r then return r end return nil, 'Invalid RFC 3339 date'
end)
local function fields(t)
  if t ~= t then t = 0 elseif math.abs(t) > 1e14 then return nil end
  local ms = math.floor(t * 1000 + 0.5) local sec = ms // 1000 local z = sec // 86400 local r = sec - z * 86400 local y, m, d = civil(z)
  if y < 1 then y = 1 - y end return y, m, d, r // 3600, r // 60 % 60, r % 60, ms - sec * 1000, (z + 4) % 7 + 1
end
add(utils, 'date_to_rfc1123', function(t) local y, m, d, h, mi, s, _, w = fields(num(t, 1, 'utils.date_to_rfc1123')) if not y then return '' end return ('%s, %02d %s %04d %02d:%02d:%02d GMT'):format(DAY[w], d, MON[m], y, h, mi, s) end)
add(utils, 'date_to_rfc3339', function(t) local y, m, d, h, mi, s, ms = fields(num(t, 1, 'utils.date_to_rfc3339')) if not y then return '' end return ('%04d-%02d-%02dT%02d:%02d:%02d.%03dZ'):format(y, m, d, h, mi, s, ms) end)
-- Unicode TR35 patterns (yyyy-MM-dd…), time zone (tz) and language (locale, English if not given): the system's DateFormatter (iOS/DateHost.swift). Options that are not a table count for nothing.
local function dateopts(o) if type(o) ~= 'table' then o = {} end return type(o.tz) == 'string' and o.tz or '', type(o.locale) == 'string' and o.locale or 'en_US_POSIX' end
add(utils, 'date_to_format', function(f, t, o) f, t = str(f, 1, 'utils.date_to_format'), num(t, 2, 'utils.date_to_format') if t ~= t then t = 0 end if f == '' or math.abs(t) >= 1e13 then return '' end return P.date(0, f, '', t, dateopts(o)) end)
add(utils, 'date_from_format', function(f, s, o) f, s = str(f, 1, 'utils.date_from_format'), str(s, 2, 'utils.date_from_format') if f == '' and s == '' then return os.time { year = 2000, month = 1, day = 1, hour = 0 } + 0.0 end local v, e = P.date(1, f, s, 0, dateopts(o)) if v then return v end
  if e and e:find('DateFormatter', 1, true) then return nil, e end return nil, ('Cannot parse date `%s` using format `%s`'):format(s, f) end)

-- ---------- utils: mã một lần (RFC 4226 / RFC 6238) ----------
local B32 = {} for i = 1, 32 do B32[('ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'):byte(i)] = i - 1 end
local function base32(s)
  s = s:upper():gsub('[ %-]', ''):gsub('=+$', '') local acc, n, out = 0, 0, {}
  for i = 1, #s do local v = B32[s:byte(i)] if not v then return nil end acc = ((acc << 5) | v) & 0xFFFFFFFF n = n + 5 if n >= 8 then n = n - 8 out[#out + 1] = string.char(acc >> n & 0xFF) end end
  return table.concat(out)                                               -- too short for one byte: an empty key, as in the original
end
-- An address the system takes: ASCII without spaces and "<>[\]^`{|}, every % with two hex digits; what follows # is no part of it.
local function address(u) if u:find('[^%w%-%._~:/?#@!$&\'()*+,;=%%]') or u:gsub('%%%x%x', ''):find('%%') then return nil end if u:find('#.*#') then return nil end u = u:gsub('#.*', '')
  local scheme, host, rest = u:match('^(%a+)://([^/?]*)(.*)$') if scheme and scheme:lower() == 'otpauth' then return string.decode_uri_component((host:gsub('^.*@', ''):gsub(':%d*$', ''))):lower(), rest end end
local function decimal(s, default) return s and not s:find('[xX]') and math.tointeger(tonumber(s)) or default end
local function otp(url, secret, kind)                                    -- wrong or missing digits: 6, unknown algorithm: SHA1
  local q = {} local k, rest = address(url) if k ~= kind then return nil, 'invalid otpauth ' .. kind .. ' url' end
  for a, b in (rest:match('%?(.*)$') or ''):gmatch('([^&=]+)=([^&]*)') do q[string.decode_uri_component(a):lower()] = string.decode_uri_component(b) end
  if secret == nil or secret == '' then secret = q.secret or '' end if secret == '' then return nil, 'missing secret' end
  local key = base32(secret) if not key then return nil, 'invalid base32 secret' end
  local digits, algo = decimal(q.digits, 6), (q.algorithm or 'SHA1'):lower()
  if not digits or digits < 1 or digits > 10 then digits = 6 end if algo ~= 'sha256' and algo ~= 'sha512' then algo = 'sha1' end
  return key, digits, algo, q
end
local function code(key, digits, algo, counter)
  local h = crypto.hmac(algo, key, string.pack('>I8', counter), true) local at = (h:byte(-1) & 15) + 1
  return ('%0' .. digits .. 'd'):format((string.unpack('>I4', h, at) & 0x7FFFFFFF) % math.tointeger(10 ^ digits))
end
local function secret_arg(v, fn) if v == nil then return nil end if type(v) == 'number' then return tostring(v) end if type(v) ~= 'string' then bad(3, fn, 'string expected, got ' .. type(v), 3) end return v end
add(utils, 'totp_next', function(t, url, secret)
  t, url, secret = int(t, 1, 'utils.totp_next'), str(url, 2, 'utils.totp_next'), secret_arg(secret, 'utils.totp_next')
  local key, digits, algo, q = otp(url, secret, 'totp') if not key then return nil, digits end
  local period = decimal(q.period, 30) if not period or period < 1 then period = 30 end
  if t < 0 then t = os.time() end return code(key, digits, algo, t // period)            -- negative: now
end)
add(utils, 'hotp_counter', function(counter, url, secret)
  counter, url, secret = int(counter, 1, 'utils.hotp_counter'), str(url, 2, 'utils.hotp_counter'), secret_arg(secret, 'utils.hotp_counter')
  local key, digits, algo = otp(url, secret, 'hotp') if not key then return nil, digits end
  return code(key, digits, algo, math.max(counter, 0))
end)
do local mine = {}                                                      -- The counter belongs to the link and is kept between runs: 1 at the first call, whatever `counter=` says. The file holds hashes of the links, no secrets.
  local function store() return tostring(XXT_HOME_PATH or '.') .. '/caches/hotp-counters.json' end
  add(utils, 'hotp_next', function(url, secret)
    url = str(url, 1, 'utils.hotp_next') if secret ~= nil then secret = str(secret, 2, 'utils.hotp_next') end
    local key, digits, algo = otp(url, secret, 'hotp') if not key then return nil, digits end
    local p, id = store(), utils.sha256(url) local all = json.decode(file.reads(p) or '') if type(all) ~= 'table' then all = {} end
    local c = math.max(math.tointeger(all[id]) or 0, mine[id] or 0) + 1 all[id], mine[id] = c, c
    if not file.writes(p, json.encode(all)) then file.mkdir_p(p:match('^(.*)/')) file.writes(p, json.encode(all)) end
    return code(key, digits, algo, c)
  end)
end

-- ---------- pasteboard ----------
add(pasteboard, 'clear', function()
  local raw, err = P.pasteboard('clear', '') if not raw then return nil, err end
  local out = json.decode(raw) or {} for _, it in ipairs(out) do it.data = utils.base64_decode(it.data or '') end return out
end)
add(pasteboard, 'write_items', function(...)
  local items, opts = ...
  if type(items) ~= 'table' then local i = debug.getinfo(1, 'n') error(("bad argument #1 to '%s' (table expected, got %s)"):format(i and i.name or 'pasteboard.write_items', select('#', ...) == 0 and 'no value' or type(items)), 2) end      -- 'write_items' in a script, the full name through pcall
  if #items == 0 then items = { items } end
  local out = {}
  for i, it in ipairs(items) do
    if type(it) ~= 'table' or next(it) == nil then return false, ('mục %d rỗng hoặc không phải bảng'):format(i) end
    local o = {} for k, v in pairs(it) do if type(k) ~= 'string' or type(v) ~= 'string' then return false, ('mục %d: kiểu và dữ liệu phải là chuỗi'):format(i) end o[k] = utils.base64_encode(v) end
    out[i] = o
  end
  opts = type(opts) == 'table' and opts or {}
  local ok, err = P.pasteboard('write', json.encode { items = setmetatable(out, json.array_mt), local_only = opts.local_only == true, expiration = tonumber(opts.expiration_date) })
  if ok then return true end return false, err
end)

-- ---------- method của ảnh ----------
local IM = P.image
local function im(name, fn) if IM[name] == nil then IM[name] = fn end end
package.preload['image.cv'] = function() return cv end
package.preload.image = function() return image end
package.preload.screen = function() return screen end

local function resource(path)
  if path:sub(1, 1) == '/' or not XXT_RES_PATH then return path end
  return XXT_RES_PATH .. '/' .. path
end

function image.oper_merge(...)
  local paths, dest, direction, quality = ... local n = select('#', ...)
  local function bad(i, want, v) error(("bad argument #%d to 'image.oper_merge' (%s expected, got %s)"):format(i, want, image.is(v) and 'image_object' or i > n and 'no value' or type(v)), 3) end
  if type(paths) ~= 'table' then bad(1, 'table', paths) end if type(dest) ~= 'string' then bad(2, 'string', dest) end
  if not tonumber(direction) then bad(3, 'number', direction) end if not tonumber(quality) then bad(4, 'number', quality) end direction, quality = tonumber(direction), math.max(0.0, math.min(1.0, tonumber(quality)))
  if #paths == 0 then error("bad argument #1 to 'imageOperMerge' (no image)", 2) end
  local parts, w, h = {}, 0, 0
  for i, path in ipairs(paths) do
    local pic if image.is(path) then pic = path:copy() elseif type(path) == 'string' then pic = image.load_file(resource(path)) end if not pic then return 4 end      -- files or pictures; 4: one that cannot be read
    parts[i] = pic
    local x, y = pic:size()
    if direction == 0 then w, h = w + x, math.max(h, y) else w, h = math.max(w, x), h + y end
  end
  if direction ~= 0 and direction ~= 1 then return 3 end
  local canvas = image.new(w, h)
  if not canvas then return 2 end
  local x, y = 0, 0
  for _, pic in ipairs(parts) do
    canvas:draw_image(pic, x, y)
    if direction == 0 then x = x + pic:width() else y = y + pic:height() end
    pic:destroy()
  end
  local path = resource(dest)
  if path:lower():match('%.png$') then canvas:save_to_png_file(path) else canvas:save_to_jpeg_file(path, quality) end
  canvas:destroy()
  return 0                                                                  -- also when the file could not be written
end

im('find_image', P.img_find_image)
function screen.find_image(pattern, ...)
  if type(pattern) == 'string' then
    local pic
    if not pattern:find('%z') then pic = image.load_file(pattern) end
    pattern = pic or assert(image.load_data(pattern))
  end
  local frame = screen.image()
  local x, y = frame:find_image(pattern, ...)
  frame:destroy()
  if y == nil then return x end
  return x, y
end
im('jpeg_data', function(self, q) if q == nil then q = 1.0 elseif not tonumber(q) then error(("bad argument #1 to 'jpeg_data' (number expected, got %s)"):format(type(q)), 2) end return P.img_jpeg(self, math.max(0.0, math.min(1.0, tonumber(q)))) end)
im('save_to_jpeg_file', function(self, p, q) if p == nil then error("bad argument #1 to 'save_to_jpeg_file' (string expected, got no value)", 2) end if q ~= nil and not tonumber(q) then error(("bad argument #2 to 'save_to_jpeg_file' (number expected, got %s)"):format(type(q)), 2) end local d, err = self:jpeg_data(q) if not d then return false, err end if file.writes(str(p, 1, 'save_to_jpeg_file'), d) then return end return nil, 'không ghi được tệp' end)      -- nothing when it was saved, as in the original
im('save_to_album', P.img_album)
im('qr_decode', P.img_qr)
function image.vision_supported_recognition_languages() local s = P.ocr_languages() if not s then return nil, 'image.vision_supported_recognition_languages: chỉ có trên iOS (Vision)' end return json.decode(s) end
local function keep(s, only) local set = {} for _, c in utf8.codes(only) do set[c] = true end return (s:gsub(utf8.charpattern, function(c) local ok, v = pcall(utf8.codepoint, c) if not (ok and set[v]) then return '' end end)) end
im('ocr_text', function(self, options, bin)
  -- As measured in the original: without options, with a language of Vision ("en-US") or with engine "apple"/"vision" the pieces are joined by tabs and white_list has no effect; level = "fast" and
  -- correction = true (words of the language are preferred) are options. Tesseract: Lua/compat/image.lua. What comes here with another engine gets lines and white_list.
  if options ~= nil and type(options) ~= 'table' and type(options) ~= 'string' and type(options) ~= 'number' then error(("bad argument #1(lang) to ':ocr_text' (opt.string.table expected, got %s)"):format(type(options)), 2) end
  if bin ~= nil and type(bin) ~= 'number' and type(bin) ~= 'string' and type(bin) ~= 'table' and type(bin) ~= 'boolean' then error(("bad argument #2(binopt) to ':ocr_text' (opt.number.string.table.boolean expected, got %s)"):format(type(bin)), 2) end
  local lang, only, how, name = options, nil, nil, nil
  if type(options) == 'table' then
    lang, only, name = options.lang, options.white_list, options.engine and tostring(options.engine):lower() how = { fast = tostring(options.level):lower() == 'fast', correction = options.correction == true }
    if type(only) ~= 'string' or only == '' or not utf8.len(only) then only = nil end                       -- no text: no effect, as observed
  end
  if type(lang) == 'table' then lang = table.concat(lang, ',') end
  local apple = options == nil or name == 'apple' or name == 'vision' or name == nil and type(lang) == 'string' and lang:find('^%a+%-%a') ~= nil
  local one = self
  if bin then
    local err
    one, err = self:copy()
    if not one then return nil, err end
    if bin == true then one:cv_binaryzation() elseif type(bin) == 'number' then one:cv_binaryzation(bin) else one:binaryzation(bin) end
  end
  local ok, rows = pcall(vocr.ocr_obj, one, 1, lang, how)
  if not ok then
    if P.vision then return nil, rows end
    local success, text = pcall(vocr.ocr_image, one)
    if not success then return nil, text end
    text = only and keep(text, only .. '\n') or text return text, { text = text }
  end
  if only and not apple then                                                -- Vision takes no character list: filter the result, drop rows left empty
    local left = {} for _, row in ipairs(rows) do row.text = keep(row.text, only) if row.text ~= '' then left[#left + 1] = row end end rows = left
  end
  local lines = {}
  for i, row in ipairs(rows) do lines[i] = row.text row.confidence = string.unpack('<f', string.pack('<f', (tonumber(row.confidence) or 0) * 100.0)) row.normalized, row.language = nil, nil end      -- 0 to 100 in single precision, as in the original (Vision counts to 1)
  for _, row in ipairs(rows) do setmetatable(row, nil) end
  rows.text = table.concat(lines, apple and '\t' or '\n') if apple then setmetatable(rows, json.array_mt) end return rows.text, rows                     -- the details carry the whole text as well, and are a list for json.encode, as in the original
end)
function screen.ocr_text(...)
  local at, n, frame = { ... }, select('#', ...)                              -- four numbers, nothing else: a table or no argument is an error in the original too
  for i, k in ipairs { 'start_x', 'start_y', 'end_x', 'end_y' } do local v = tonumber(at[i]) if not v or v ~= v or math.abs(v) > 1e9 then error(("bad argument #%d(%s) to 'screen.ocr_text' (number expected, got %s)"):format(i, k, i > n and 'no value' or type(at[i])), 2) end at[i] = math.floor(v) end
  local l, t, r, b, options, bin = table.unpack(at, 1, 6)
  if l == 0 and t == 0 and r == 0 and b == 0 then
    frame, l, t = screen.image(), 0, 0
  else
    local w, h = P.view_size() local sx, sy = P.view_scale() local L, T, R, B = l * sx // 1 | 0, t * sy // 1 | 0, r * sx // 1 | 0, b * sy // 1 | 0      -- places are pixels of the screen, also after screen.set_scale
    L, T, R, B = math.max(0, math.min(L, R)), math.max(0, math.min(T, B)), math.min(w - 1, math.max(L, R)), math.min(h - 1, math.max(T, B))      -- corners in any order
    if R < L or B < T then return '', { text = '' } end
    frame = screen.image(l, t, r, b) l, t = L, T
  end
  local text, rows = false, options if P.ocr_read then text, rows = P.ocr_read(frame, options, bin, 'screen.ocr_text', 5) end
  local later = false
  if text == false then if P.ocr_waits and P.ocr_waits(rows) then later = true local c = {} for k, v in pairs(rows) do c[k] = v end c.async = nil rows = c end text, rows = frame:ocr_text(rows, bin) elseif text == nil then frame:destroy() error(rows, 2) end
  frame:destroy()
  if later then return P.ocr_request(text, rows) end                                           -- places in the region, not on the screen: so does the original
  if text then for _, row in ipairs(rows) do row.x, row.y = row.x + l, row.y + t end end return text, rows
end
im('cv_binaryzation', P.img_binary)
im('cv_resize', function(self, w, h) local n, err = self:resize_copy(w, h) if not n then return nil, err end return P.img_take(self, n) end)
-- Rút gọn đường gấp khúc (Douglas–Peucker); sai số = phần trăm chu vi, như approx_epsilon của tài liệu.
local function opt(o, k, d) local v = type(o) == 'table' and o[k] if v == nil or v == false then return d end v = tonumber(v) if not v or v ~= v then error('tuỳ chọn ' .. k .. ' phải là số', 3) end return v end
local function outline(self, shapes)                                                                -- ảnh minh hoạ: nền đen, đường viền trắng
  local w, h = self:size() local v, err = image.new(w, h) if not v then return nil, err end v:replace_color(0, 0xFF000000)                 -- opaque background so the white outline is visible on a light dialog
  for _, s in ipairs(shapes) do for i = 1, #s do local a, b = s[i], s[i % #s + 1] local n = math.max(math.abs(a.x - b.x), math.abs(a.y - b.y), 1)
    for t = 0, n do local x, y = math.floor(a.x + (b.x - a.x) * t / n + 0.5), math.floor(a.y + (b.y - a.y) * t / n + 0.5) if x >= 0 and y >= 0 and x < w and y < h then v:set_color(x, y, 0xFFFFFF) end end end end
  return v
end
-- The engine's own search (iOS/FeatureCore.h). Lua/compat/image.lua replaces it by the original's ORB, SIFT and SURF: scripts do not reach it any more.
im('cv_detect_templates', function(self, o)
  if type(o) ~= 'table' then error(("bad argument #1 to 'cv_detect_templates' (table expected, got %s)"):format(image.is(o) and 'image_object' or o == nil and 'no value' or type(o)), 2) end
  local d, t = opt(o, 'detector', 0), opt(o, 'score_thresh', 90) if d ~= 0 and d ~= 1 and d ~= 2 then error('cv_detect_templates: detector phải là 0, 1 hoặc 2', 2) end if t < 0 or t > 100 then error('cv_detect_templates: score_thresh phải trong 0..100', 2) end
  local list = {} for i = 1, #o do if image.is(o[i]) then list[#list + 1] = o[i] end end if #list == 0 then return {} end      -- what is no picture is passed over
  local out = {} for i, r in ipairs(P.img_features(self, list, t)) do local one = { index = r[1], confidence = r[2], angle = r[3] } for k = 1, 4 do one[k] = { x = r[2 + 2 * k], y = r[3 + 2 * k] } end out[i] = one end
  table.sort(out, function(a, b) return a.index < b.index end)
  if o.should_visualize then local v = self:copy() local line = outline(self, out) local w, h = self:size() for y = 0, h - 1 do for x = 0, w - 1 do if line:get_color(x, y) == 0xFFFFFF then v:set_color(x, y, 0xFF0000) end end end line:destroy() return out, v end
  return out
end)

-- ---------- coreml / onnxruntime (Lua/handbook/coreml.lua) ----------
-- Chỉ nạp khi script chạm tới: đỡ bộ nhớ và thời gian khởi động cho script không dùng.
do
  local json, msleep, load, regex, is_image, make, busy, ort = json, sys.msleep, P.coreml_load, P.regex, image.is, nil, false, nil
  local index = { multi_array = {}, model_request = {}, vision_request = {} }
  coreml = {}
  local function ready(t)
    if make or busy then return end
    busy = true
    local ok, r = pcall(load, { module = t, index = index, json = json, msleep = msleep, is_image = is_image, ort_loaded = function() return ort ~= nil end,
      regex = function(p, s) local v, e = regex(p, s) if not v then return nil, e end return json.decode(v) end })
    busy = false
    if not ok then error(r, 0) end
    make = r setmetatable(t, nil) for _, m in pairs(index) do setmetatable(m, nil) end
  end
  local module = coreml
  local lazy = { __index = function(_, k) ready(module) return rawget(module, k) end, __pairs = function() ready(module) return next, module, nil end } P.shared[lazy] = true setmetatable(module, lazy)
  -- The original keeps the method tables of its objects in globals: each is the very __index table of the metatable, a plain table a script may read and extend
  -- (observed on 1.3.8-20261225). Ours fill at the first access, like the module.
  for k, m in pairs(index) do local wait = { __index = function(_, n) ready(module) return rawget(m, n) end, __pairs = function() ready(module) return next, m, nil end } P.shared[wait] = true
    _G['___f___coreml_' .. k .. '___index'] = setmetatable(m, wait) end
  package.preload['onnxruntime'] = function() ready(module) ort = make() return ort end
end

-- ---------- dialog / sys.alert / sys.input_box ----------
local open_boxes, opened = setmetatable({}, { __mode = 'k' }), 0
-- Hộp thoại chạy trên luồng của host; script chờ bằng sys.msleep nên tác vụ khác vẫn chạy, Dừng thì hộp thoại tự đóng.
local function show_texts(me) local job <close> = P.dialog('alert_text', json.encode { texts = me.texts }) if job then while not job:wait(20) do end end end
local function ask(kind, spec, network)
  local req, e = json.encode(spec) if not req then return nil, e end
  local job <close>, why = P.dialog(kind, req, network) if not job then return nil, why end
  opened = opened + 1 local me = { at = opened, spec = spec, returns = 0, texts = {} } for i, f in ipairs(spec.fields or {}) do me.texts[i] = f.text end open_boxes[me] = kind == 'alert' or nil
  if not job:wait(20) then repeat sys.msleep(10) if me.changed and not me.closed then me.changed = nil show_texts(me) end until job:done() or me.closed end
  open_boxes[me] = nil if me.closed and not job:done() then return me.answer or { timed_out = true, dismissed = true, texts = {} } end      -- a key, or sys.dismiss_alerts() of another task; leaving closes the box
  local raw, why2 = P.dialog_result(job) if not raw then return nil, why2 end
  local t = json.decode(raw, false) if type(t) ~= 'table' then return nil, 'hộp thoại: kết quả host không hợp lệ' end
  if me.typed and type(t.texts) == 'table' then for i, f in ipairs(spec.fields) do if t.texts[i] == f.text then t.texts[i] = me.texts[i] end end end                            -- a window that did not take over what was typed
  return t
end
function P.close_boxes() local n = 0 for b in next, open_boxes do b.closed = true n = n + 1 end return n end
-- A key another task presses while a box of this script is open (recorded on the original): RETURN is the first button, with two fields only the second time; ESCAPE the second of exactly two.
-- Letters (`char`) go to the end of the first field, after a RETURN to the second one; backspace takes the last one away.
-- The windows belong to a process of their own that no keyboard reaches, so the key is answered here. true: used up. Texts are what the box began with and the keys: fingers and a key together are not expected.
local function front_box() local me for b in next, open_boxes do if not b.closed and (not me or b.at > me.at) then me = b end end return me end
function P.box_takes_text() local me = front_box() return me ~= nil and #me.texts > 0 end
function P.box_key(usage, char)
  local me = front_box() if not me then return false end
  if usage ~= 0x28 and usage ~= 0x29 then
    if #me.texts == 0 then return false end if usage == 0xE1 or usage == 0xE5 then return true end if usage ~= 0x2A and not char then return false end
    local i = me.texts[me.returns + 1] and me.returns + 1 or #me.texts me.texts[i] = usage == 0x2A and me.texts[i]:gsub('[^\x80-\xBF][\x80-\xBF]*$', '') or me.texts[i] .. char me.typed, me.changed = true, true return true
  end
  local fields, buttons_ = me.spec.fields or {}, me.spec.buttons or {} local button
  if usage == 0x28 then me.returns = me.returns + 1 button = me.returns >= #fields and 1 or nil else button = #buttons_ == 2 and 2 or nil end
  if button then local t = {} for i in ipairs(fields) do t[i] = me.texts[i] end me.answer = { button = button, texts = t } me.closed = true end return true
end
local function seconds(v, fn) if v == nil then return 0 end v = tonumber(v) if not v or not (v >= 0 and v <= 86400) then error(fn .. ': số giây tự đóng phải trong 0..86400', 3) end return v end
local function buttons(t, fn)
  if type(t) ~= 'table' then return nil end if #t > 16 then error(fn .. ': tối đa 16 nút', 3) end
  local o = {} for i = 1, #t do local v = t[i] if type(v) ~= 'string' or v == '' or v:find('[\n%z]') then return nil, fn .. ': nhãn nút phải là chuỗi khác rỗng, không xuống dòng/NUL' end o[i] = v end
  return #o > 0 and setmetatable(o, json.array_mt) or nil
end
local function box(title, message, fields, labels, timeout) return ask('alert', { title = title, message = message, fields = fields and setmetatable(fields, json.array_mt), buttons = labels, timeout = timeout }) end
local function word(v) if v == nil then return '' end return tostring(v) end
function dialog.alert(title, message, labels, timeout)
  timeout = seconds(timeout, 'dialog.alert') local list, bad = buttons(labels, 'dialog.alert') if bad then return nil, bad end
  local res, e = box(word(title), word(message), nil, list, timeout) if not res then return nil, e end
  if res.timed_out then return nil, 'timeout' end return res.button
end
function dialog.prompt(title, message, hint, default, labels, timeout)
  timeout = seconds(timeout, 'dialog.prompt') local list, bad = buttons(labels, 'dialog.prompt') if bad then error(bad, 2) end
  local res, e = box(word(title), word(message), { { hint = word(hint), text = word(default) } }, list, timeout) if not res then return nil, e end
  if res.timed_out then return nil, 'timeout' end return res.texts and res.texts[1] or '', res.button
end
function dialog.confirm(title, message) local i = dialog.alert(title, message, { 'Huỷ', 'OK' }) if i == nil then return nil end return i == 2 end
function dialog.input(title, message, default) local t, i = dialog.prompt(title, message, '', default, { 'Huỷ', 'OK' }) if t == nil or i ~= 2 then return nil end return t end
function dialog.ok(title, message) return dialog.alert(title, message) ~= nil end
dialog.yesno = dialog.confirm
function dialog.choose(title, message, options)
  if type(options) ~= 'table' or #options == 0 then return nil, 'dialog.choose: options rỗng' end
  local i, e = dialog.alert(title, message, options) if not i then return nil, e end return i, options[i]
end
function dialog.number(title, message, default) local s = dialog.input(title, message, default ~= nil and tostring(default) or '') if s == nil then return nil end return tonumber(s) end
-- Nút 0 mặc định "OK" (chuỗi rỗng = ẩn khi còn nút khác); nút 1, 2 chỉ hiện khi có nhãn. Số trả về giữ đúng vị trí.
local function three(b0, b1, b2)
  local function label(b) return type(b) == 'number' and tostring(b) or b end b0, b1, b2 = label(b0), label(b1), label(b2)
  local function has(b) return type(b) == 'string' and b ~= '' end
  if not has(b0) then b0 = b0 == '' and (has(b1) or has(b2)) and '' or 'OK' end
  local labels, map = {}, {} for i, b in ipairs { b0, type(b1) == 'string' and b1 or '', type(b2) == 'string' and b2 or '' } do if b ~= '' then labels[#labels + 1] = b:gsub('[\n%z]', ' ') map[#labels] = i - 1 end end
  return setmetatable(labels, json.array_mt), map
end
function sys.alert(message, timeout, title, b0, b1, b2)
  timeout = seconds(timeout, 'sys.alert') local labels, map = three(b0, b1, b2)
  local res, e = box(title ~= nil and tostring(title) or nil, word(message), nil, labels, timeout) if not res then return nil, e end
  if res.timed_out then return res.dismissed and 3.0 or 3 end return map[res.button]
end
function sys.input_box(...)
  local a = table.pack(...) local timeout = 0
  if a.n > 1 and type(a[a.n]) == 'number' then timeout = seconds(a[a.n], 'sys.input_box') a[a.n] = nil a.n = a.n - 1 end
  local title, message, hint, text = a[1], a[2], a[3], a[4]
  if a.n <= 1 then title, message = nil, a[1] end
  local two = type(hint) == 'table' or type(text) == 'table'
  if type(hint) ~= 'table' then hint = { hint } end if type(text) ~= 'table' then text = { text } end
  local fields = {} for i = 1, two and 2 or 1 do fields[i] = { hint = word(hint[i]), text = word(text[i]) } end
  local labels, map = three(a[5], a[6], a[7])
  local res, e = box(title ~= nil and tostring(title) or nil, word(message), fields, labels, timeout) if not res then return nil, e end
  local got, choice = not res.timed_out and res.texts or {}, res.dismissed and 3.0 or res.timed_out and 3 or map[res.button]      -- time over: empty texts and 3, as in the original
  if two then return got[1] or '', got[2] or '', choice end return got[1] or '', choice
end

-- ---------- pasteboard ----------
do
  local read, write, TEXT = pasteboard.read, pasteboard.write, { ['public.text'] = true, ['public.plain-text'] = true, ['public.utf8-plain-text'] = true }
  function pasteboard.write(data, kind_) if type(data) == 'table' then return pasteboard.write_items(data, kind_) end if type(data) ~= 'string' and type(data) ~= 'number' then error(("bad argument #1(data) to 'pasteboard.write' (string expected, got %s)"):format(data == nil and 'no value' or type(data)), 2) end return write(tostring(data), kind_) end
  function pasteboard.read(uti)
    if uti ~= nil and type(uti) ~= 'string' and type(uti) ~= 'number' then error(("bad argument #1(uti) to 'pasteboard.read' (opt.string expected, got %s)"):format(type(uti)), 2) end
    if uti ~= nil then local s = read(str(uti, 1, 'pasteboard.read')) if s == '' and TEXT[uti] then s = read('public.utf8-plain-text') if s == '' then s = clipboard.get() or '' end end return s end
    for _, t in ipairs { 'public.utf8-plain-text', 'public.url', 'public.png', 'public.jpeg', 'public.rtf', 'public.html' } do local s = read(t) if s ~= '' then return s end end
    return clipboard.get() or ''
  end
end

-- ---------- require ----------
-- Như tài liệu "bảo vệ script": trước khi nạp module, trả các hàm chuẩn về trạng thái ban đầu và đặt been_require = true.
-- been_require is false again when the outermost require is over, also after an error (seen on the original 2026-12-26); at the first line it is false here, as the handbook's guard needs it.
do
  local saved = {}
  P.sealed(function() for _, n in ipairs { 'os', 'io', 'string', 'device', 'http', 'file', 'table' } do local t = {} for k, v in pairs(_G[n]) do if type(v) == 'function' then t[k] = v end end saved[n] = { _G[n], t } end end)      -- snapshot right before the script runs, when every function exists
  package._before(function() for n, e in next, saved do for k, v in next, e[2] do rawset(e[1], k, v) end rawset(_G, n, e[1]) end been_require = true end, function() been_require = false end)
  package._before = nil
  package.loaded.json, package.loaded.plist = json, plist
end

-- ---------- utils: mã QR, danh bạ ----------
do
  local qr, remove_all = utils.qr_encode, utils.remove_all_contacts
  function utils.qr_encode(text, opts)
    if type(opts) == 'number' then return qr(text, opts) end                                              -- dạng cũ của XtouchPR: (nội dung, tỉ lệ)
    text, opts = str(text, 1, 'utils.qr_encode'), opts or {} if type(opts) ~= 'table' then error('utils.qr_encode: đối số 2 phải là bảng', 2) end
    return P.qr(text, opts.size or 320, (opts.fill_color or 0xff000000) & 0xffffffff, (opts.shadow_color or 0) & 0xffffffff)
  end
  function utils.add_contacts(list, phone)
    if type(list) == 'string' then list = { { lastName = list, phoneNumbers = phone and phone ~= '' and { phone } or nil } } end        -- dạng cũ: (tên, số)
    if type(list) ~= 'table' then error('utils.add_contacts: cần bảng các liên hệ', 2) end
    local function strings(v) local o = setmetatable({}, json.array_mt) if type(v) == 'string' or type(v) == 'number' then v = { v } end for _, x in ipairs(type(v) == 'table' and v or {}) do o[#o + 1] = tostring(x) end return o end
    local out = setmetatable({}, json.array_mt)
    for i, c in ipairs(list) do
      if type(c) ~= 'table' then error(('utils.add_contacts: liên hệ %d phải là bảng'):format(i), 2) end
      -- Tài liệu: firstName = HỌ, lastName = TÊN.
      out[i] = { family = tostring(c.firstName or ''), given = tostring(c.lastName or ''), phones = strings(c.phoneNumbers), emails = strings(c.emails) }
    end
    if #out == 0 then return false, 'utils.add_contacts: danh sách rỗng' end
    return P.contacts(json.encode(out))
  end
  function utils.remove_all_contacts() local ok, e = remove_all() if ok then return true end return false, e end
end

-- ---------- Wi-Fi, VPN, âm lượng ----------
-- Thiếu capability trong hồ sơ ký (Hotspot Configuration, Access WiFi Information, Personal VPN) thì iOS từ chối: trả false/nil kèm nguyên lỗi của iOS.
do
  local function call(kind_, spec) local t, e = ask(kind_, spec or json.EMPTY_OBJECT, true) if not t then return nil, e end if not t.ok then return nil, t.error or 'iOS từ chối' end return t end
  local function done(...) local t, e = call(...) if t then return true end return false, e end
  function device.join_wifi(ssid, password, ms)
    ms = ms == nil and 10000 or tonumber(ms) if not ms or ms <= 0 or ms > 600000 then return false, 'device.join_wifi: thời gian chờ phải trong 1..600000 mili-giây' end
    return done('wifi_join', { ssid = str(ssid, 1, 'device.join_wifi'), password = password ~= nil and str(password, 2, 'device.join_wifi') or '', timeout = ms / 1000 })
  end
  function device.forget_wifi(ssid) return done('wifi_forget', { ssid = str(ssid, 1, 'device.forget_wifi') }) end
  function device.wifi_info() local t, e = call('wifi_info') if not t then return nil, e end t.ok = nil return t end          -- iOS không cho biết hidden, password, channel
  function device.set_volume(v) v = tonumber(v) if not v or v ~= v then error('device.set_volume: cần số 0.0..1.0', 2) end return done('volume', { value = math.max(0, math.min(1, v)) }) end
  -- Every VPN of the device, as in Settings (iOS/VpnControl.c). The texts are those of an English iPhone; the original's own are not known except '' for "off".
  local TEXT = { invalid = 'Invalid', disconnected = 'Not Connected', connecting = 'Connecting', connected = 'Connected', reasserting = 'Reconnecting', disconnecting = 'Disconnecting' }
  local tunnel = device.is_vpn_on                                                                    -- guess from the network interfaces, when iOS does not let us ask
  function device.is_vpn_on()
    local t = call('vpn_on') if t then if t.on then return true, TEXT[t.state] or t.state end return false, '' end
    if tunnel() then return true, TEXT.connected end return false, ''
  end
  vpnconf = {
    create = function(t)
      if type(t) ~= 'table' then return false, 'vpnconf.create: cần bảng cấu hình' end
      local o = {} for k, v in pairs(t) do if type(k) == 'string' and (type(v) == 'string' or type(v) == 'number') then o[k] = v end end
      if o.VPNCertificate then o.VPNCertificate = utils.base64_encode(o.VPNCertificate) end return done('vpn_create', o)
    end,
    list = function() local t, e = call('vpn_list') if not t then return nil, e end return t.list or {} end,
    select = function(key_) return done('vpn_select', { key = str(key_, 1, 'vpnconf.select') }) end,
    selected = function() local t, e = call('vpn_selected') if not t then return nil, e end return t.id end,
    delete = function(key_) return done('vpn_delete', { key = str(key_, 1, 'vpnconf.delete') }) end,
    connect = function() return done('vpn_connect') end, disconnect = function() return done('vpn_disconnect') end,
    status = function() local t, e = call('vpn_status') if not t then return nil, e end if not t.state then return nil end
      return { text = TEXT[t.state] or t.state, connected = t.state == 'connected', disconnected = t.state ~= 'connected', state = t.state } end,
  }
end

-- ---------- app / device / sys: other applications and the whole device (iOS/SystemHost.swift) ----------
-- Works with the entitlements a TrollStore installation keeps. Without them this app is still known; for everything else: nil + reason, never a guess.
do
  local function call(kind_, spec) local t, e = ask(kind_, spec or json.EMPTY_OBJECT, true) if not t then return nil, e end if not t.ok then return nil, t.error or 'iOS từ chối' end return t end
  local own_path, own_data, own_name, own_memory = app.bundle_path, app.data_path, app.localized_name, app.used_memory
  local function bid_of(v, fn) return str(v, 1, fn) end
  local function info(bid) return call('sys_app', { bid = bid }) end
  function app.bundles() local t, e = call('sys_apps') if not t then return nil, e end return t.list end
  function app.front_bid() local t, e = call('sys_front') if t then return t.bid end if app.is_front() then return app.bid() end return nil, e end
  function app.pid_for_bid(bid)
    bid = bid_of(bid, 'app.pid_for_bid') if bid == app.bid() then return sys.getpid() end
    local t, e = call('sys_pid', { bid = bid }) if not t then return nil, e end return math.tointeger(t.pid) or 0
  end
  function app.is_running(bid) local pid, e = app.pid_for_bid(bid_of(bid, 'app.is_running')) if not pid then return nil, e end return pid ~= 0 end
  function app.front_pid() local bid, e = app.front_bid() if not bid then return nil, e end if bid == 'com.apple.springboard' then return 0 end return app.pid_for_bid(bid) end
  function app.run(bid) local t, e = call('sys_run', { bid = bid_of(bid, 'app.run') }) if not t then return -1, e end return math.tointeger(t.code) or -1 end      -- 0 = started
  local function kill(pid, signal) local t, e = call('sys_kill', { pid = pid, signal = signal }) if t then return true end return false, e end
  function app.close(who)                                                                              -- not running: nothing to do, as documented
    local pid = math.type(who) == 'integer' and who or nil
    if not pid then local e pid, e = app.pid_for_bid(bid_of(who, 'app.close')) if not pid then return false, e end end
    if pid == 0 then return true end return kill(pid, 9)
  end
  function app.quit(bid)
    bid = bid_of(bid, 'app.quit') local list = { bid }
    if bid == '*' then local all, e = app.bundles() if not all then return false, e end list = all end
    local ok, why = true
    for _, b in ipairs(list) do if b ~= app.bid() and (bid ~= '*' or app.pid_for_bid(b) ~= 0) and b ~= 'com.apple.springboard' then
      call('sys_quit', { bid = b })                                                                    -- polite first: the application may save
      local left = 15 while left > 0 and app.pid_for_bid(b) ~= 0 do sys.msleep(100) left = left - 1 end
      local pid = app.pid_for_bid(b) if pid and pid ~= 0 then kill(pid, 15) sys.msleep(500) if app.pid_for_bid(b) ~= 0 then local done_, e = app.close(b) if done_ == false then ok, why = false, e end end end
    end end
    return ok, why
  end
  function app.all_procs()
    local t, e = call('sys_procs') if not t then return nil, e end
    for _, p in ipairs(t.list) do p.pid = math.tointeger(p.pid) or p.pid end return t.list
  end
  function app.bundle_path(bid) if bid == nil or bid == app.bid() then return own_path() end local t, e = info(bid_of(bid, 'app.bundle_path')) if not t then return nil, e end return t.bundle ~= '' and t.bundle or nil end
  function app.data_path(bid) if bid == nil or bid == app.bid() then return own_data() end local t, e = info(bid_of(bid, 'app.data_path')) if not t then return nil, e end return t.data ~= '' and t.data or nil end
  function app.localized_name(bid) if bid == nil or bid == app.bid() then return own_name() end local t, e = info(bid_of(bid, 'app.localized_name')) if not t then return nil, e end return t.name end
  function app.group_info(bid) local t, e = info(bid_of(bid, 'app.group_info')) if not t then return nil, e end return t.groups or {} end
  function app.used_memory(who)                                                                        -- MB
    local pid = who if pid == nil or pid == app.bid() or pid == sys.getpid() then return own_memory() end
    if math.type(pid) ~= 'integer' then local e pid, e = app.pid_for_bid(bid_of(pid, 'app.used_memory')) if not pid then return nil, e end end
    if pid == 0 then return 0.0 end local t, e = call('sys_memory', { pid = pid }) if not t then return 0.0, e end return (t.bytes or 0) / (1024 * 1024) end
  function app.uninstall(bid)
    bid = bid_of(bid, 'app.uninstall')
    local t, e = call('sys_uninstall', { bid = bid }) if t then return true end return false, e
  end
  function sys.kill(pid, signal) return kill(int(pid, 1, 'sys.kill'), int(signal, 2, 'sys.kill')) end
  function sys.killall(signal, ...)
    signal = int(signal, 1, 'sys.killall') local want = {} for i = 1, select('#', ...) do want[str((select(i, ...)), i + 1, 'sys.killall')] = true end
    local all, e = app.all_procs() if not all then return false, e end
    local ok, why = true for _, p in ipairs(all) do if want[p.name] and p.pid ~= sys.getpid() then local done, err = kill(p.pid, signal) if not done then ok, why = false, err end end end
    return ok, why
  end
  function sys.mgcopyanswer(key_)
    local t, e = call('sys_answer', { key = str(key_, 1, 'sys.mgcopyanswer') }) if not t then return nil, e end return t.value
  end
  local function answer(fn, key_) return function() local v, e = sys.mgcopyanswer(key_) if v then return v end return nil, fn .. ': ' .. (e or 'hệ thống không trả lời') end end
  device.udid, device.serial_number, device.wifi_mac = answer('device.udid', 'UniqueDeviceID'), answer('device.serial_number', 'SerialNumber'), answer('device.wifi_mac', 'WifiAddress')
  function clear.app_data(bid) local t, e = call('sys_clear', { bid = bid_of(bid, 'clear.app_data') }) if t then return true end return false, e end
  -- Lock state from SpringBoard; without it protected data tells the same for a device with a passcode, a few seconds late.
  function device.is_screen_locked()
    local t = call('sys_locked') if t then return t.locked end
    local v = P.device_num('protected_data') if v == nil then return nil, 'device.is_screen_locked: không đọc được' end return v == 0
  end
  local function switch(name_, on) return function() local t, e = call('sys_switch', { name = name_, value = on }) if t then return true end return false, e end end
  for lua_name, name_ in pairs { wifi = 'wifi', bluetooth = 'bluetooth', airplane = 'airplane', data = 'data' } do device['turn_on_' .. lua_name], device['turn_off_' .. lua_name] = switch(name_, 1), switch(name_, 0) end
  device.assistive_touch_on, device.assistive_touch_off, device.reduce_motion_on, device.reduce_motion_off = switch('assistive', 1), switch('assistive', 0), switch('motion', 1), switch('motion', 0)
  function device.set_autolock_time(minutes) minutes = int(minutes, 1, 'device.set_autolock_time') if minutes < 0 then error('device.set_autolock_time: số phút phải >= 0', 2) end
    local t, e = call('sys_autolock', { seconds = minutes * 60 }) if t then return true end return false, e end
  function device.set_name(name_) name_ = str(name_, 1, 'device.set_name') if name_ == '' then error('device.set_name: tên rỗng', 2) end local t, e = call('sys_name', { name = name_ }) if t then return true end return false, e end
  local public_wifi = device.wifi_info
  function device.wifi_info() local t = call('sys_wifi') if t then t.ok = nil if t.channel then t.channel = math.tointeger(t.channel) or t.channel end return t end return public_wifi() end
  function device.unlock_screen()                                                                      -- a device without a passcode: wake it, then the home button
    for _ = 1, 3 do
      if device.is_screen_locked() == false then return true end
      call('sys_wake') sys.msleep(300) local ok, e = key.press('HOMEBUTTON') if not ok then return false, e end sys.msleep(700)
    end
    if device.is_screen_locked() == false then return true end return false, 'device.unlock_screen: máy có mật mã hoặc không mở được'
  end
  function app.png_data_for_bid(bid)                                                                   -- Xcode puts the icon in the bundle root, its name is in Info.plist; re-encoded as a standard PNG
    local dir, why = app.bundle_path(bid_of(bid, 'app.png_data_for_bid')) if not dir then return nil, why end
    local info = plist.read(dir .. '/Info.plist') or {}
    for _, group in ipairs { 'CFBundleIcons', 'CFBundleIcons~ipad' } do
      local names_ = type(info[group]) == 'table' and type(info[group].CFBundlePrimaryIcon) == 'table' and info[group].CFBundlePrimaryIcon.CFBundleIconFiles or {}
      for i = #names_, 1, -1 do for _, tail in ipairs { '@3x.png', '@2x.png', '.png', '@2x~ipad.png', '~ipad.png', '' } do
        local raw = file.read(dir .. '/' .. tostring(names_[i]) .. tail) local pic = raw and image.load_data(raw)
        if pic then local data, e = pic:png_data() pic:destroy() return data, e end
      end end
    end
    return nil, 'app.png_data_for_bid: gói ứng dụng không có biểu tượng'
  end
  function device.turn_on_vpn() return vpnconf.connect() end
  function device.turn_off_vpn() local ok, e = call('vpn_off') if ok then return true end return false, e end                                 -- whatever VPN runs; true when none does
end

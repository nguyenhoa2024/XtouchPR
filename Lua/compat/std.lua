-- Strings, JSON, files, processes, debug, POSIX. See compat.h. Results and messages follow what the original returned on a phone (docs/COMPAT-STD.md lists what could not be compared).
local P, N = ...
local type, tostring, select, error, pcall = type, tostring, select, error, pcall
local mtype, tointeger, unpack = math.type, math.tointeger, table.unpack

-- ---------- argument checks in the original's words ----------
-- check(n, name, fn, type, ...): value of argument n, "bad argument #1(json) to 'json.decode' (string expected, got no value)" otherwise. Union types: "string.table".
local FILE = {} FILE.__index = FILE P.shared[FILE] = true                                      -- file(path) gives { __file_name__meta = path } with the functions of `file` as methods; it stands for its path in all of them
local function named_file(v) if type(v) == 'table' and getmetatable(v) == FILE then local p = rawget(v, '__file_name__meta') return type(p) == 'string' and p or nil end end
local ONE = {
  string = function(v) if type(v) == 'string' then return true, v end if type(v) == 'number' then return true, tostring(v) end local p = named_file(v) if p then return true, p end end,
  number = function(v) local n = type(v) == 'number' and v or type(v) == 'string' and tonumber(v) if n then return true, n end end,
  integer = function(v) if type(v) == 'string' then v = tonumber(v) end local n = type(v) == 'number' and tointeger(v) if n then return true, n end end,
  any = function(v) return true, v end,
}
local function matches(kind, v)
  for t in kind:gmatch('[^%.]+') do
    if t == 'opt' then if v == nil then return true, nil end
    elseif ONE[t] then local ok, x = ONE[t](v) if ok then return true, x end
    elseif type(v) == t then return true, v end
  end
end
local function got(kind, n, v, fn) if n == 0 then return 'no value' end if kind:find('integer') and mtype(v) == 'float' then return 'float' end return fn == 'plist.write' and mtype(v) or type(v) end      -- plist.write alone tells an integer from a float (original, 2026-12-26)
-- The function is named as the calling line names it ("field 'decode'", "local 'f'", "method 'pad_start'"), with its full name where there is no such line (pcall(f, …), return f(…)).
local getinfo = debug.getinfo
local function where(n, name, fn, level)
  local at = level and getinfo(level + 1, 'n') local as = at and at.name and at.namewhat ~= '' and at.namewhat .. " '" .. at.name .. "'" or "'" .. (fn or '?') .. "'"
  return 'bad argument #' .. tostring(n) .. (name and '(' .. name .. ')' or '') .. ' to ' .. as
end
local function check(n, name, fn, kind, ...)
  local v = (...) local ok, x = matches(kind, v) local count = select('#', ...)
  if ok and not (count == 0 and v == nil and not kind:find('opt', 1, true)) then return x end
  error(where(n, name, fn, 2) .. ' (' .. kind .. ' expected, got ' .. got(kind, count, v, fn) .. ')', 3)
end
local function check_named(n, name, fn, kind, ...)                       -- from inside another function: the full name, no position
  local v = (...) local ok, x = matches(kind, v) local count = select('#', ...)
  if ok and not (count == 0 and v == nil and not kind:find('opt', 1, true)) then return x end
  error(where(n, name, fn) .. ' (' .. kind .. ' expected, got ' .. got(kind, count, v) .. ')', 0)
end
-- One argument list: spec = { {name, type[, true: a number is no string here]}, … }; returns the checked values and the rest. Type "value": anything, nil too, but it has to be there.
local function guard(fn, spec, f)
  local k = #spec local one, two = spec[1][2], k == 2 and spec[2][2]
  return function(...)
    local x, y = ... if type(x) == one and (k == 1 or two and type(y) == two) then return f(...) end      -- the usual call: nothing to check
    local n, a = select('#', ...), { ... }
    if spec[1][3] then for i = n + 1, k do check(i, spec[i][1], fn, spec[i][2]) end end      -- file.unzip(5): the missing argument is reported before the wrong one
    for i = 1, k do local s = spec[i] if i > n then a[i] = check(i, s[1], fn, s[2]) elseif s[2] == 'value' then elseif s[3] and type(a[i]) ~= 'string' and not (a[i] == nil and s[2] == 'opt.string') and not (type(a[i]) == 'table' and s[2] == 'string.table') and not named_file(a[i]) then error(where(i, s[1], fn, 1) .. ' (' .. (s[2]:find('table') and s[2] or 'string') .. ' expected, got ' .. type(a[i]) .. ')', 2) else a[i] = check(i, s[1], fn, s[2], a[i]) end end
    return f(unpack(a, 1, n > k and n or k))
  end
end
local function cbad(i, fn, want, n, v)                                   -- the wording of a C function: 'md5' in a line of Lua, 'string.md5' from pcall(string.md5)
  local at = getinfo(2, 'n') local name = at and at.name if name and at.namewhat == 'method' then i, n = i - 1, n - 1 if i == 0 then error(("calling '%s' on bad self (%s expected, got %s)"):format(name, want, type(v)), 3) end end
  error(("bad argument #%d to '%s' (%s expected, got %s)"):format(i, name or fn, want, n < i and 'no value' or type(v)), 3)
end

-- ---------- string ----------
do
  string.trim, string.ltrim, string.rtrim, string.atrim, string.split, string.explode = N.trim, N.ltrim, N.rtrim, N.atrim, N.split, function(...) return N.split(...) end
  string.from_hex, string.fromhex, string.to_hex, string.tohex = N.from_hex, N.from_hex, N.to_hex, N.to_hex
  string.deflate, string.inflate, string.lzma, string.unlzma, string.crc32 = N.deflate, N.inflate, N.lzma, N.unlzma, N.crc32
  -- (text[, …]) with the C wording: "bad argument #1 to 'string.md5' (string expected, got no value)"; numbers count as text
  P.textfn = N.textfn                                                      -- for system.lua
  local function cfn(name, k, f, as) return N.textfn(f, k, as or 'string.' .. name) end
  local b64, unb64, unhex = string.base64_encode, string.base64_decode, utils.hex_decode
  string.base64_encode, string.base64_decode = cfn('base64_encode', 1, function(s) return b64(s) end), cfn('base64_decode', 1, function(s) return unb64(s) end)
  string.base64 = cfn('base64', 1, function(s, decode) if decode then return unb64(s) end return b64(s) end)                 -- second argument: decode
  string.aes128 = cfn('aes128', 2, function(s, k, decrypt) return string[decrypt and 'aes128_decrypt' or 'aes128_encrypt'](s, k) end)          -- third argument: decrypt
  local function said() local i = getinfo(2, 'n') return i and i.name and i.namewhat ~= '' and i.name or 'string.qr_encode' end
  local qr = utils.qr_encode string.qr_encode = function(...)
    local s, o = ... local n = select('#', ...) if type(s) ~= 'string' and type(s) ~= 'number' then cbad(1, 'utils.qr_encode', 'string', n, s) end
    if s == '' or tostring(s):find('\0', 1, true) then error(("bad argument #1 to '%s' (length > 0 and zero terminated string expected)"):format(said()), 2) end
    if o ~= nil and type(o) ~= 'table' then cbad(2, 'utils.qr_encode', 'table', n, o) end if o then for _, k in ipairs { 'size', 'fill_color', 'shadow_color' } do if math.type(o[k]) ~= 'integer' and (k == 'size' or o[k] ~= nil) then error(("bad argument #2 to '%s' (.%s integer expected)"):format(said(), k), 2) end end end return qr(...)
  end
  utils.qr_encode = string.qr_encode
  local compare = string.compare_version string.compare_version = cfn('compare_version', 2, function(a, b) return compare(a, b) end)
  for _, h in ipairs { 'md5', 'sha1', 'sha256' } do
    local hex = utils[h] string[h] = cfn(h, 1, function(s) return hex(s) end, h == 'md5' and 'md5String' or h == 'sha256' and '?' or nil) string[h .. 'b'] = cfn(h .. 'b', 1, function(s) return unhex(hex(s)) end)
  end
  for _, h in ipairs { 'sha1', 'sha256' } do
    local name, hmac = 'hmac_' .. h, crypto.hmac
    string[name] = cfn(name, 2, function(data, key) return hmac(h, key, data) end, '?') string[name .. 'b'] = cfn(name .. 'b', 2, function(data, key) return unhex(hmac(h, key, data)) end)
  end
  local function pad(fn, left)
    return guard(fn, { { 'src', 'string' }, { 'length', 'integer' }, { 'chars', 'opt.string' } }, function(s, n, ch)
      ch = ch or ' ' if n <= #s or ch == '' then return s end local need = n - #s
      if n > 64 * 1024 * 1024 then error('resulting string too large', 0) end
      local fill = ch:rep(need // #ch + 1):sub(1, need) return left and fill .. s or s .. fill
    end)
  end
  string.pad_start, string.pad_end = pad('string.pad_start', true), pad('string.pad_end', false) string.lpad, string.rpad = string.pad_start, string.pad_end
  string.starts_with = guard('string.starts_with', { { 'src', 'string' }, { 'prefix', 'string' }, { 'position', 'opt.integer' } }, function(s, p, i) if not i or i < 1 then i = 1 end return s:sub(i, i + #p - 1) == p end)
  string.ends_with = guard('string.ends_with', { { 'src', 'string' }, { 'suffix', 'string' }, { 'length', 'opt.integer' } }, function(s, p, n) if n then s = s:sub(1, n > 0 and n or 0) end return p == '' or s:sub(-#p) == p end)
  string.starts, string.ends = string.starts_with, string.ends_with
  string.strip_utf8_bom = guard('string.strip_utf8_bom', { { 'src', 'string' } }, function(s) return s:sub(1, 3) == '\xEF\xBB\xBF' and s:sub(4) or s end)
  for _, n in ipairs { 'encode_uri', 'encode_uri_component' } do string[n] = guard('string.encoder', { { 'src', 'string' } }, string[n]) end
  for _, n in ipairs { 'decode_uri', 'decode_uri_component' } do string[n] = guard('string.' .. n, { { 'src', 'string' } }, string[n]) end
  local random, SRC, COUNT, LEN = string.random, { 'src', 'string' }, { 'char_count', 'opt.integer' }, { 'char_len', 'opt.integer' }
  string.random = guard('string.random', { SRC, COUNT, LEN }, function(pool, n, width)
    if pool == '' then error("bad argument #1 to 'string.random' (non-empty string expected, got '')", 0) end
    return random(pool, n, width)
  end)
end

-- ---------- numbers: what Lua 5.3 did ----------
math.atan2 = math.atan                                                   -- (y [, x]); string arithmetic gives floats and "1" << 2 works: Lua/lstrlib.c

-- ---------- json: lua-cjson of OpenResty, as in the original ----------
do
  local old_decode = json.decode
  local function open(make)                                              -- every instance keeps `[]` an array, as in the original
    return function() local c = make() local new = c.new c.decode_array_with_array_mt(true) c.new = function() local x = new() x.decode_array_with_array_mt(true) return x end return c end
  end
  local new = open(N.cjson_safe) local safe, pretty = new(), nil
  local encode, decode, null = safe.encode, safe.decode, safe.null
  for k, v in next, safe do json[k] = v end
  -- (value) as the original. XtouchPR's older second argument (true or a width: indented text) is still accepted.
  function json.encode(...)
    local n = select('#', ...) if n == 1 then return encode((...)) end
    if n == 0 then local at = getinfo(1, 'n') error(("bad argument #1 to '%s' (expected 1 argument)"):format(at and at.name or 'jsonEncode'), 2) end
    local v, how = ... if not how then return encode(v) end
    pretty = pretty or new() pretty.encode_indent((' '):rep(tointeger(how) or 2)) return pretty.encode(v)
  end
  function json.decode(...)                                              -- older XtouchPR scripts: a second argument false drops null fields
    local s = ... if type(s) == 'number' then s = tostring(s) else check(1, 'json', 'json.decode', 'string', ...) end if s:byte(1) == 0xEF then s = string.strip_utf8_bom(s) end
    if select(2, ...) == false then return old_decode(s, false) end return decode(s)
  end
  json.EMPTY_ARRAY, json.EMPTY_OBJECT = setmetatable({}, json.empty_array_mt), {}                                          -- names of older XtouchPR scripts
  plist.array_mt = json.array_mt if P.plist then P.plist.array_mt = json.array_mt end      -- lists that plist.load gives are lists for json.encode, empty ones too
  package.preload.cjson, package.preload['cjson.safe'] = open(N.cjson), new
  package.preload.json = function() return json end
end

-- ---------- files ----------
local lfs = require 'lfs'
do
  local new = N.lfs()
  local chdir = P.chdir                                                  -- remembers the folder and goes back when the script ends
  new.chdir = N.textfn(function(p) local ok, e = chdir(tostring(p)) if ok then return true end return nil, ("Unable to change working directory to '%s'\n%s\n"):format(p, tostring(e)) end, 1, 'chdir')
  for k in next, lfs do lfs[k] = nil end for k, v in next, new do lfs[k] = v end
  local attributes, links, link, touch = new.attributes, new.symlinkattributes, new.link, new.touch
  local function missing(p) return "cannot obtain information from file '" .. p .. "': No such file or directory" end
  local reads, writes, appends, list = file.read, file.write, file.append, file.list
  local NAME, PATH = { 'file_name', 'string', true }, { 'path', 'string', true }
  local function def(name, spec, f) f = guard('file.' .. name, spec, f) file[name] = f return f end
  local state = N.file_state
  local function mode_of(p) if p:find('\0', 1, true) then return nil, missing(p) end return state(p) end      -- mode, size
  local function regular(p) local m, e = mode_of(p) if not m then return nil, e end if m ~= 'file' then return nil, 'Not a file' end return true end
  -- f(p, …), which opens the file. The file is looked at only when that gave nothing: for the reason.
  local GONE = 'No such file or directory'
  local function opened(f, p, ...)
    if not p:find('\0', 1, true) and p:sub(1, 5) ~= '/dev/' then local r, e = f(p, ...) if r ~= nil then return r elseif e == GONE then return nil, missing(p) end end
    local ok, e = regular(p) if not ok then return nil, e end return f(p, ...)
  end
  def('exists', { NAME }, function(p) local m, e = mode_of(p) if m then return m end return false, e end)
  def('reads', { NAME }, function(p) return opened(reads, p) end)
  def('size', { NAME }, function(p) local m, n = mode_of(p) if not m then return nil, n end if m ~= 'file' then return nil, 'Not a file' end return n end)
  local function put(f) return function(p, data) local ok, e, c = f(p, data) if ok then return true end return false, p .. ': ' .. tostring(e) end end
  def('writes', { NAME, { 'data', 'string' } }, put(writes)) def('appends', { NAME, { 'data', 'string' } }, put(appends))
  def('is_dir', { PATH }, function(p) return mode_of(p) == 'directory' end)
  def('is_file', { PATH }, function(p) return mode_of(p) == 'file' end)
  def('is_symlink', { PATH }, function(p) return not p:find('\0', 1, true) and links(p, 'mode') == 'link' end)
  def('is_readable', { PATH }, function(p) return N.access(p, 4) end) def('is_writable', { PATH }, function(p) return N.access(p, 2) end)
  def('is_executable', { PATH }, function(p) return N.access(p, 1) end) def('is_deletable', { PATH }, N.deletable)
  file.list = function(...) local p, all = check(1, 'dir_name', 'file.list', 'string.table', ...), (select(2, ...)) if type(p) == 'table' then return file.find(p) end
    if all ~= nil and type(all) ~= 'boolean' then error(where(2, 'recursive_full', 'file.list', 1) .. ' (opt.boolean expected, got ' .. (mtype(all) or type(all)) .. ')', 2) end
    if all and p ~= '' and not links(p, 'mode') then return { p } end                                                 -- nothing there: its name alone, as in the original
    if (...) == p and select('#', ...) == 1 and not p:find('\0', 1, true) then local r = list(p) if r then return r end end
    local m, e = mode_of(p) if not m then return nil, e end if m ~= 'directory' then return nil, 'Not a directory' end return list(p, select(2, ...)) end
  for _, h in ipairs { 'md5', 'sha1', 'sha256', 'crc32', 'sha512' } do local f = file[h] or function(p) local s, e = reads(p) if not s then return nil, e end return utils.sha512(s) end
    def(h, { NAME }, function(p) return opened(f, p) end) end
  file.md, file.sha, file.crc, file.exist = file.md5, file.sha1, file.crc32, file.exists        -- names of older XtouchPR scripts
  local LINE = { 'line_number', 'integer' }
  for n, spec in next, { get_lines = { NAME }, line_count = { NAME }, get_line = { NAME, LINE }, remove_line = { NAME, LINE } } do local f = file[n]
    def(n, spec, n == 'remove_line' and f or function(p, ...) return opened(f, p, ...) end) end
  local insert_line, insert_lines = file.insert_line, file.insert_lines
  def('set_line', { NAME, LINE, { 'content', 'value' } }, file.set_line)
  file.insert_line = function(...)                                       -- (path, text) and (path, lines): forms of older XtouchPR scripts
    local p, n, text = ... local k = select('#', ...) if k == 2 and type(p) == 'string' and type(n) == 'string' and not tonumber(n) then return insert_line(p, n) end
    p, n = check(1, 'file_name', 'file.insert_line', 'string', ...), check(2, 'line_number', 'file.insert_line', 'integer', select(2, ...)) if k < 3 then check(3, 'content', 'file.insert_line', 'value') end return insert_line(p, n, text)
  end
  file.insert_lines = function(...) local p, n = ... if select('#', ...) == 2 and type(n) == 'table' then return insert_lines(p, n) end
    return insert_lines(check(1, 'file_name', 'file.insert_lines', 'string', ...), check(2, 'line_number', 'file.insert_lines', 'integer', select(2, ...)), check(3, 'content', 'file.insert_lines', 'table', select(3, ...))) end
  file.set_lines = (function(f) return function(...) local p, t, b = ... if select('#', ...) > 2 then return f(p, t, b) end return f(check(1, 'file_name', 'file.set_lines', 'string', ...), check(2, 'lines', 'file.set_lines', 'table', select(2, ...))) end end)(file.set_lines)
  def('touch', { PATH, { 'atime', 'opt.number' }, { 'mtime', 'opt.number' } }, function(p, a, m) a = a and a // 1 | 0 m = m and m // 1 | 0 if not a then if m then return touch(p, 0, m) end return touch(p) end if not m then return touch(p, a) end return touch(p, a, m) end)
  def('attrs', { PATH }, attributes) def('lattrs', { PATH }, links)
  def('link', { { 'src_path', 'string' }, { 'dst_path', 'string' } }, function(a, b, symbolic) return link(a, b, symbolic and true or false) end)
  local copy, move, remove = file.copy, file.move, file.remove
  for name, f in next, { copy = copy, move = move } do def(name, { { 'src_path', 'string', true }, { 'dst_path', 'string', true }, { 'mode', 'opt.string', true } }, f) end
  local make = file.mkdir_p
  def('remove', { PATH }, remove) def('mkdir_p', { PATH }, function(p, uid, gid, mode) if uid == nil and gid == nil and mode == nil then return sys.mkdir_p(p) end return make(p, uid, gid, mode) end) def('chdir', { PATH }, new.chdir)
  def('zip', { { 'zip_path', 'string', true }, { 'files_path', 'string.table', true }, { 'password', 'opt.string', true } }, file.zip) def('unzip', { { 'zip_path', 'string', true }, { 'dst_path', 'string', true }, { 'password', 'opt.string', true } }, file.unzip)
  local path = file.path
  local function pfn(name, cname, k, f)                                  -- string functions with the C wording and the original's edge cases
    path[name] = function(...) local a = { ... } for i = 1, k do local v = a[i] if type(v) == 'number' then a[i] = tostring(v) elseif type(v) ~= 'string' then cbad(i, cname, 'string', select('#', ...), v) end end return f(a[1], a[2]) end
    return path[name]
  end
  local comps, last, up, ext, normal = path.components, path.last_component, path.remove_last_component, path.extension, path.normalize
  local function squeeze(p) p = p:gsub('/+', '/') if #p > 1 then p = p:gsub('/$', '') end return p end
  local function home(p) if p == '~' or p:sub(1, 2) == '~/' then return '/var/root' .. p:sub(2) end return p end                      -- the home of root, whom the original runs as; HOME is /var/mobile
  path_components = pfn('components', 'path_components', 1, function(p) if p == '' then return setmetatable({}, json.array_mt) end local t = comps(p) if #p > 1 and p:sub(-1) == '/' then t[#t + 1] = '/' end return setmetatable(t, json.array_mt) end)
  path_last_component = pfn('last_component', 'path_last_component', 1, function(p) return p == '' and '' or last(p) end)
  path_remove_last_component = pfn('remove_last_component', 'path_by_deleting_last_path_component', 1, function(p) return p == '' and '' or up(p) end)
  path_by_deleting_last_path_component = path_remove_last_component
  local function clean(e) return e:find('[ /]') and '' or e end          -- NSString takes no extension with a space in it
  path_extension = pfn('extension', 'path_extension', 1, function(p) return p == '' and '' or clean(ext(p)) end)
  path_remove_extension = pfn('remove_extension', 'path_remove_extension', 1, function(p) p = squeeze(p) local e = p == '' and '' or clean(ext(p)) return e == '' and p or p:sub(1, -#e - 2) end)
  path_add_component = pfn('add_component', 'path_by_appending_path_component', 2, function(p, c) if p == '' then return squeeze(c) end if c == '' then return squeeze(p) end return squeeze(p .. '/' .. c) end)
  path_by_appending_path_component = path_add_component
  path_add_extension = pfn('add_extension', 'path_add_extension', 2, function(p, e) e = e:match('^%Z*') if e == '' then return p end p = squeeze(p) if p == '' or p == '/' or e:find('[ /]') or e:sub(-1) == '.' then return nil end return p .. '.' .. e end)
  local function short(p)                                                -- /private/var, /private/tmp, /private/etc of something that exists: without /private
    if p:sub(1, 9) == '/private/' and links(p:sub(9), 'mode') then for _, d in ipairs { '/var', '/tmp', '/etc' } do if p:sub(9, 8 + #d) == d and (#p == 8 + #d or p:sub(9 + #d, 9 + #d) == '/') then return p:sub(9) end end end return p
  end
  local function standard(p)                                             -- NSString: ".." is resolved in absolute paths only
    p = home(p) if p == '' then return '' end if p:sub(1, 1) == '/' then return short(normal(p)) end
    local t = {} for c in p:gmatch('[^/]+') do if c ~= '.' then t[#t + 1] = c end end return #t == 0 and '.' or table.concat(t, '/')
  end
  path_normalize = pfn('normalize', 'path_normalize', 1, standard)
  local realpath, linked = sys.realpath, {}
  path_resolve_symlinks = pfn('resolve_symlinks', 'path_resolve_symlinks', 1, function(p)      -- one question to the system for the path, one ever for each of the links in "/"
    p = home(p) local real = p:sub(1, 1) == '/' and realpath(p) if not real then return standard(p) end
    local d = real:match('^/private(/%a+)') if d and (d == '/var' or d == '/tmp' or d == '/etc') then if linked[d] == nil then linked[d] = links(d, 'mode') == 'link' end if linked[d] then return real:sub(9) end end return real
  end)
  path.find = function(...) return file.find(...) end
  local METHODS = 'appends attrs chdir copy crc32 currentdir exists get_line get_lines insert_line insert_lines is_deletable is_dir is_executable is_file is_readable is_symlink is_writable lattrs line_count link list md5 mkdir_p move reads remove remove_line set_line set_lines sha1 sha256 sha512 size touch unzip writes zip'
  setmetatable(file, { __call = function(_, ...)
    local p = ... if type(p) ~= 'string' then error(where(1, 'path', 'file', 1) .. (' (string expected, got %s)'):format(select('#', ...) == 0 and 'no value' or type(p)), 2) end
    if not FILE.reads then for n in METHODS:gmatch('%S+') do FILE[n] = file[n] end end return setmetatable({ __file_name__meta = p }, FILE)
  end })
  file_manager, package.preload.file_manager, package.preload.file = file, function() return file end, function() return file end
  local function cfile(name, k, f) return function(...) local a, n = { ... }, select('#', ...) for i = 1, k do if type(a[i]) == 'number' then a[i] = tostring(a[i]) elseif type(a[i]) ~= 'string' then cbad(i, name, 'string', n, a[i]) end end return f(unpack(a, 1, n)) end end
  local function cpath(name, k, f) return N.textfn(f, k, name) end                                          -- C functions there: the calling line stays in front of the error
  for name, k in next, { remove = 1, is_readable = 1, is_writable = 1, is_executable = 1, is_deletable = 1, mkdir_p = 1 } do local cname, f = 'file_manager_' .. name, file[name] _G[cname] = cpath(cname, k, f) end
  local HOW = { [''] = true, o = true, m = true, om = true, mo = true, overwrite = true, merge = true, ['overwrite-merge'] = true, ['merge-overwrite'] = true }      -- MODES of handbook.lua
  for name, f in next, { copy = copy, move = move } do local cname = 'file_manager_' .. name
    _G[cname] = cpath(cname, 2, function(a, b, how) if type(how) == 'number' then how = tostring(how) end local bad = how ~= nil and (type(how) ~= 'string' and 'string expected, got ' .. type(how) or not HOW[how] and ("invalid option '%s'"):format(how)) if bad then error(("bad argument #3 to '%s' (%s)"):format(cname, bad), 3) end return f(a, b, how) end) end      -- level 3: the line that called the C wrapper
  file_manager_unzip = cpath('file_manager_unzip', 2, function(from, dir, password) return file.unzip(from, dir, password) end)
  file_manager_zip = cfile('file_manager_zip', 1, function(...) local archive, list, password = ... if type(list) ~= 'string' and type(list) ~= 'table' then cbad(2, 'file_manager_zip', 'table', select('#', ...), list) end return file.zip(archive, list, password) end)
end

-- ---------- bit32 (Lua 5.3) ----------
bit32 = N.bit32() bit32.rol, bit32.ror = bit32.lrotate, bit32.rrotate           -- the original has these two once websocket is loaded
package.loaded.bit32 = bit32

-- ---------- processes: os.execute, os.run, io.popen, dpopen ----------
local shell = N.find_shell()
SHELL_EXE_PATH = shell or '/bin/sh'                                       -- the other constants of this kind: system.lua
local rootfs = lfs.attributes('/rootfs', 'mode')
local function sh(cmd)                                                    -- the variable forces the built-in shell (tests); so does "/rootfs", which only that shell knows where the folder does not exist
  if not os.getenv('MOC_NO_SHELL') and not (cmd and not rootfs and cmd:find('/rootfs', 1, true)) then return shell end
end
local builtin                                                            -- the shell written in Lua, for systems without one (std_shell.lua)
local function own_shell() builtin = builtin or N.part('shell')(P, N) return builtin end
local function status(how, code) return how == 'exit' and code == 0, how, code end
local function quoted(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
local function run(cmd, input, limit)                                    -- a command, or { program, argument, … } without a shell -> ok, how ("exit", "signal", "killed" = the time was over), code, stdout, stderr
  local argv if type(cmd) == 'table' then
    argv = {} for i = 1, #cmd do argv[i] = tostring(cmd[i]) end if not argv[1] then return false, 'exit', 127, '', 'no program given' end
    if not N.which(argv[1]) then for i = 1, #argv do argv[i] = quoted(argv[i]) end cmd, argv = table.concat(argv, ' '), nil end      -- a name only the shell knows, or its message
  end
  local shell = sh(cmd ~= nil and type(cmd) == 'string' and cmd or nil) if not shell and not argv then
    if not limit then local code, out, err, sig = own_shell().run(cmd, input or '') return code == 0, sig and 'signal' or 'exit', sig or code, out, err end
    local t0 = N.mach_ms() local code, out, err = own_shell().run(('timeout %.3f sh -c %s'):format(limit, quoted(cmd)), input or '')
    if code == 124 and N.mach_ms() - t0 >= limit * 1000 then return false, 'killed', 9, out, err end return code == 0, 'exit', code, out, err
  end
  local list = argv or { shell, '-c', cmd } N.args(list) local ir, iw = N.pipe() local r, w = N.pipe() local er, ew = N.pipe()
  if not (ir and r and er) then for _, fd in pairs { ir or nil, r or nil, er or nil } do N.close(fd) end if ir then N.close(iw) end if r then N.close(w) end if er then N.close(ew) end return false, 'exit', 127, '', 'cannot create pipes' end
  local pid, e = N.spawn(list[1], list, { stdin = ir, stdout = w, stderr = ew }) N.close(ir) N.close(w) N.close(ew)
  if not pid then N.close(iw) N.close(r) N.close(er) return false, 'exit', 127, '', e end
  local out, err, late = N.capture(r, er, limit, iw, input or '')
  if late then N.kill_group(pid, 9, true) end
  local ok, how, code = status(N.wait(pid)) if late then return false, 'killed', code, out, err end return ok, how, code, out, err
end
function os.execute(...)
  local cmd = check(1, 'command', 'os.execute', 'string', ...)
  local shell = sh(cmd) if not shell then local ok, how, code = run(cmd) return ok, how, code end
  local pid, e = N.spawn(shell, { shell, '-c', cmd }, { stdin = 0, stdout = 1, stderr = 2 }) if not pid then return false, 'exit', 127 end
  return status(N.wait(pid))
end
-- os.run(command or { program, argument, … } [, seconds [, input]]) -> ok, how, code, stdout, stderr. After `seconds` the command is killed; 0 and less = no limit.
function os.run(...) local cmd, limit = check(1, nil, nil, 'string.table', ...), check(2, nil, nil, 'opt.number', select(2, ...)) return run(cmd, check(3, nil, nil, 'opt.string', select(3, ...)), limit and limit > 0 and limit or nil) end
function io.popen(...)
  local cmd, mode = check(1, nil, nil, 'string', ...), check(2, nil, nil, 'opt.string', select(2, ...)) or 'r'
  if mode ~= 'r' and mode ~= 'w' then error("bad argument #2 to 'popen' (invalid mode)", 2) end
  local shell = sh(cmd) if not shell then
    if mode == 'w' then return N.popen_temp(function(text) local code, _, _, sig = own_shell().run(cmd, text) if code == 0 then return true, 'exit', 0 end return nil, sig and 'signal' or 'exit', sig or code end) end
    local code, out, _, sig = own_shell().run(cmd, '') return N.popen_temp(function() if code == 0 then return true, 'exit', 0 end return nil, sig and 'signal' or 'exit', sig or code end, out)
  end
  local list = { shell, '-c', cmd } N.args(list) local r, w = N.pipe() if not r then return nil, w end
  local mine, its = mode == 'r' and r or w, mode == 'r' and w or r
  local pid, e, c = N.spawn(shell, list, mode == 'r' and { stdin = 0, stdout = its, stderr = 2 } or { stdin = its, stdout = 1, stderr = 2 }) N.close(its)
  if not pid then N.close(mine) return nil, cmd .. ': ' .. e, c end
  return N.popen_file(mine, mode, pid)
end
do
  local exit = os.exit
  N.set_exit(exit)
  os.setlocale, os.tmpname = N.setlocale, N.tmpname
  function os.setenv(...) local n = select('#', ...) local k, v = ... if type(k) ~= 'string' then cbad(1, 'os.setenv', 'string', n, k) end if type(v) ~= 'string' and type(v) ~= 'number' then cbad(2, 'os.setenv', 'string', n, v) end N.setenv(k, v, true) end      -- no result, a third argument counts for nothing; put back when the script ends
  function lua_exit(...) return exit(...) end
  lua_restart = os.restart
end

-- ---------- sys ----------
do
  local function gid(f) return function() return N.shell_uid() == 0 and 0 or f() end end                  -- files, programs and signals work with the rights of the helper: root, as in the original
  local S = { getuid = N.shell_ruid, geteuid = N.shell_uid, getgid = gid(N.getgid), getegid = gid(N.getegid), getpgid = N.getpgid, setuid = N.setuid, seteuid = N.seteuid, setgid = N.setgid, setegid = N.setegid, setpgid = N.setpgid,
    mode_to_permstr = N.mode_str, permstr_to_mode = N.str_mode, time_of_day = N.time_of_day, dlopen = N.dlopen, remove_all_xattrs = N.del_xattrs }
  for k, v in next, S do sys[k] = v end
  function sys.time() local t = N.time_of_day() return t.sec + t.usec / 1e6 end              -- seconds with a fraction, as the original
  function sys.signal(...) local n, handler, flags = ... if not tonumber(n) then cbad(1, 'sys.signal', 'number', select('#', ...), n) end if handler == 0 then handler = 'SIG_DFL' elseif handler == 1 then handler = 'SIG_IGN' end return N.signal(n, handler, flags) end
  function sys.nohup(cmd)                                                -- () ignores SIGHUP; (command) starts it apart from the script
    if cmd == nil then return N.signal(1, 'SIG_IGN') ~= nil end return start_daemon(cmd)
  end
  function sys.rm_rf(...)                                                -- a missing item is an error, in the short words (observed 24 Dec 2026)
    local path = check(1, 'path', 'sys.rm_rf', 'string', ...)
    if path == "" then return false, "No such file or directory" end
    local ok, e = file.remove(path) if ok then return true end return false, tostring(e):match('^Error Domain=%S+ Code=%-?%d+ "(.-)" UserInfo') or e
  end
  local kill = sys.kill                                                  -- 0 and the own number mean the script, not the app; also written as text ("123"), which went to the real kill and ended the whole service
  function sys.kill(...) local pid, signal = ... if select('#', ...) == 0 then error("bad argument #1 to 'sys.kill' (number expected, got no value)", 2) end local own = tointeger(tonumber(pid)) if own == 0 or own == sys.getpid() then local ok, e = N.kill(own, signal) if ok then return true end return false, e end return kill(pid, signal) end
  function sys.port() return 46952 end                                   -- the port of the original's service, which scripts use to call it
end

-- ---------- debug: the whole library, next to the engine's own hook ----------
do
  local D, meta = P.debug, P.debug.getmetatable
  for _, n in ipairs { 'setmetatable', 'getuservalue', 'setuservalue', 'upvalueid', 'upvaluejoin' } do debug[n] = D[n] end
  debug.getlocal, debug.setlocal, debug.getupvalue, debug.setupvalue, debug.sethook, debug.gethook = P.dbg_getlocal, P.dbg_setlocal, P.dbg_getupvalue, P.dbg_setupvalue, P.dbg_sethook, P.dbg_gethook
  -- The finalizer of an engine object is left out: called by hand it would free memory the engine still uses.
  function debug.getmetatable(v)
    local m = meta(v) if type(m) ~= 'table' or type(v) ~= 'userdata' or rawget(m, '__metatable') == nil then return m end
    local c = {} for k, x in next, m do if k ~= '__gc' and k ~= '__close' and k ~= '__metatable' then c[k] = x end end return c
  end
  local registry = D.getregistry
  function debug.getregistry() local out = {} for k, v in next, registry() do if type(k) == 'string' or k == 1 or k == 2 then out[k] = v end end return out end      -- a copy: the engine's own entries stay out of reach
  function debug.debug() error('debug.debug: there is no terminal to read from', 2) end
end

-- lua_closure_dump(f): text for load(); upvalues are not part of it.
function lua_closure_dump(...) local f = check(1, nil, 'lua_closure_dump', 'function', ...) return string.dump(f) end

-- ---------- package ----------
package.cpath = '/usr/local/lib/lua/5.3/?.so;/usr/local/lib/lua/5.3/loadall.so;./?.so;' .. (XXT_LIB_PATH or '') .. '/?.so'
function package.loadlib(...)
  local path, fn = ... for i = 1, 2 do local t = type((select(i, ...))) if select('#', ...) < i then t = 'no value' end if t ~= 'string' and t ~= 'number' then error(("bad argument #%d to 'loadlib' (string expected, got %s)"):format(i, t), 2) end end path = tostring(path)     -- C modules are built for Lua 5.3 and another program: loading one here would crash
  if not N.access(path, 0) then return nil, path .. ': no such file', 'open' end return nil, 'C libraries cannot be loaded into XtouchPR', 'absent' end

-- System functions that need root, for all parts (docs/ROOT-SYSTEM.md): the answer as a table | nil, reason, code (an errno value; -1 = no root process).
do
  local encode, decode, EMPTY = json.encode, json.decode, json.EMPTY_OBJECT
  function P.root(op, spec)
    local code, text = N.root(op, encode(spec and next(spec) ~= nil and spec or EMPTY)) local t = text and decode(text, false) if type(t) ~= 'table' then t = {} end
    if code == 0 then return t end return nil, (code == -1 and 'không có tiến trình root: ' or '') .. (t.error or 'chỉ có trên iOS'), code
  end
end

-- ---------- modules read on first use ----------
local extra
local function more() extra = extra or N.part('extra')(P, N, { check = check_named, where = where, cbad = cbad, run = run, status = status, shell = sh, own_shell = own_shell }) return extra end
for _, n in ipairs { 'argchecker', 'table_deep', 'functor', 'minirsa', 'json2' } do package.preload[n] = function() return more()[n] end end
do local printer = make_print_ make_print_ = nil package.preload.make_print = function() return function() return printer() end end end
package.preload.no_os_execute = function() local ok, unix = pcall(require, 'unix') if ok and type(unix) == 'table' and unix.lchmod == nil then unix.lchmod = sys.lchmod end return more().no_os_execute end                                                -- the original's module of that name: work on files and programs without a shell
package.preload.zlib = N.zlib
do
  local posix
  local function boot() posix = posix or N.part('posix')(P, N, os.exit) return posix end
  package.preload.posix = function() local m = boot()() return m end
  for _, n in ipairs { '_base', '_bitwise', '_strict', 'compat', 'ctype', 'deprecated', 'dirent', 'errno', 'fcntl', 'fnmatch', 'glob', 'grp', 'libgen', 'poll', 'pwd', 'sched', 'signal', 'stdio', 'stdlib', 'sys', 'sys.msg', 'sys.resource', 'sys.socket', 'sys.stat', 'sys.statvfs',
    'sys.time', 'sys.times', 'sys.utsname', 'sys.wait', 'syslog', 'termio', 'time', 'unistd', 'util', 'utime', 'version' } do
    local name = 'posix.' .. n package.preload[name] = function(...) boot() return package.preload[name](...) end          -- boot() puts the real loaders in place of these
  end
end
-- Global tables and functions of the extra part appear when a script first names them.
local LATE = { functor = 'functor', dpopen = 'dpopen', start_daemon = 1, start_daemon_write = 1, start_cmd_daemon = 1, root_start = 1, root_state = 1, fork_dostring = 1, kill_all_children = 1, run_with_mobile_sync = 1, maxline_pcall = 1, launch_submit = 1, launch_remove = 1, launch_start_lua_daemon = 1,
  launch_stop_lua_daemon = 1, fix_xxt_dirs_permissions = 1, xxtouch_ping = 1, xxtouch_restart = 1, xxtouch_start_watcher = 1 }
-- Their arguments are looked at here, where the line of the script is known. s = text, S = text or a table (extension), f = function, N = number or nothing.
local ARGS = { start_daemon = 'S', start_cmd_daemon = 'S', root_start = 'S', launch_remove = 's', launch_start_lua_daemon = 's', launch_stop_lua_daemon = 's', kill_all_children = 'N', run_with_mobile_sync = 'f' }
local WANT = { s = 'string', S = 'string', f = 'function', N = 'number' }
for name in next, LATE do if name ~= 'functor' and name ~= 'dpopen' and _G[name] == nil then
  local c, want = ARGS[name], WANT[ARGS[name]]
  _G[name] = function(...)
    local v = ... local t = type(v)
    if c and not (t == want or c ~= 'f' and c ~= 'N' and t == 'number' or c == 'S' and t == 'table' or c == 'N' and (tonumber(v) or select('#', ...) == 0)) then cbad(1, name, want, select('#', ...), v) end
    if name == 'fork_dostring' then check(1, 'code', name, 'string', ...)
    elseif name == 'maxline_pcall' then
      local n, f = select('#', ...), select(2, ...) if not tonumber(v) then error(where(1, nil, name, 1) .. (' (number expected, got %s)'):format(n < 1 and 'no value' or t), 2) end
      if type(f) ~= 'function' then error(where(2, nil, name, 1) .. (' (function expected, got %s)'):format(n < 2 and 'no value' or type(f)), 2) end
    end
    return more()[name](...)
  end
end end
for _, name in ipairs { 'functor', 'dpopen' } do local lazy = { __index = function(t, k) setmetatable(t, nil) more()['open_' .. name](t) return t[k] end, __call = function(t, ...) setmetatable(t, nil) more()['open_' .. name](t) return t(...) end,
  __pairs = function(t) setmetatable(t, nil) more()['open_' .. name](t) return next, t, nil end, __newindex = function(t, k, v) setmetatable(t, nil) more()['open_' .. name](t) t[k] = v end } P.shared[lazy] = true _G[name] = setmetatable({}, lazy) end
for _, name in ipairs { 'launch_list', 'root_system' } do _G[name] = function(...) return more()[name](...) end end      -- not in the original
for _, name in ipairs { 'task', 'task0' } do sys[name] = function(...)
  local n = select('#', ...) for i = 1, n do local v = (select(i, ...)) if type(v) ~= 'string' and type(v) ~= 'number' then cbad(i, 'sys.' .. name, 'string', n, v) end end return more()[name](...)
end end
sys.killall_except_self = function(...) return more().killall_except_self(...) end

-- ---------- thread ----------
do
  local msleep = sys.msleep
  local sleep = sys.sleep
  local function alive() if thread.disabled() then error('`thread` is disabled.', 3) end end
  -- Without a number (nothing, text, a boolean, a table): no error and no wait, as in the original; text that is a number counts.
  function thread.msleep(...) local v = tonumber((...)) if not v then return thread.yield() end alive() return msleep(v) end function thread.sleep(...) local v = tonumber((...)) if not v then return thread.yield() end alive() return sleep(v) end
end

P.plist_load, P.plist_dump, P.text_lines = N.plist_load, N.plist_dump, N.text_lines      -- used by handbook.lua

-- What stays the same as long as a script runs is asked once: each question goes through the main thread of the app.
for name, space in next, { version = sys, type = device, scale_factor = screen } do
  local f, known = space[name], nil space[name] = function(...) if known == nil then known = (f(...)) if known == nil then return f(...) end end return known end
end

-- ---------- utils, plist: the wording for missing arguments ----------
do -- one letter for each argument: s text, n number, t table; a capital: may be missing
  local WANT = { s = 'string', n = 'number', t = 'table' }
  local function cargs(space, name, spec)
    local f, full = _G[space][name], space .. '.' .. name
    _G[space][name] = function(...)
      local n = select('#', ...)
      for i = 1, #spec do
        local c = spec:sub(i, i) local v, k = (select(i, ...)), c:lower() local t = type(v)
        if not (c ~= k and v == nil) and not (t == WANT[k] or k == 's' and t == 'number' or k == 'n' and t == 'string' and tonumber(v)) then cbad(i, full, WANT[k], n, v) end
      end
      return f(...)
    end
  end
  for name, spec in next, { date_from_format = 'ss', date_from_rfc1123 = 's', date_from_rfc3339 = 's', date_to_format = 'sn', date_to_rfc1123 = 'n', date_to_rfc3339 = 'n', hotp_counter = 'nsS', hotp_next = 'sS', totp_next = 'nsS' } do cargs('utils', name, spec) end
  for name, spec in next, { dump = 't', load = 's', read = 's', data_convert = 's' } do cargs('plist', name, spec) end
  plist.write = guard('plist.write', { { 'file_name', 'string' }, { 'table', 'table' } }, plist.write)
end

-- ---------- rest ----------
get_exe_path = N.exe_path function get_exe_dir() local p = N.exe_path() return p and p:match('^(.*)/[^/]*$') end
get_environ, get_exe_environ = N.environ, N.environ
mach_absolute_time, mach_absolute_ms, mach_absolute_nano = N.mach_time, N.mach_ms, N.mach_nano
spin_lock, spin_trylock, spin_unlock = N.spin_lock, N.spin_trylock, N.spin_unlock
function resetIDLETimer() return device.reset_idle() end
been_require, is_being_required, _ = false, false, true                  -- been_require: true only while a module is being loaded (handbook.lua, "require")
-- Global names of the original's own start-up code, with the answers it gave on 2026-12-26 (docs/ORIGINAL-20261225.md). A bundle is a folder with Info.lua; the file sees tonumber and tostring only.
do
  local load, open, pcall, tostring, tonumber, type = load, io.open, pcall, tostring, tonumber, type
  local function source(p) local f = open(p .. '/Info.lua', 'rb') local s = f and f:read('a') if f then f:close() end return s end
  function f___check_script_bundle(path)
    if type(path) ~= 'string' and type(path) ~= 'number' then return nil, nil end
    if source(path) then return path, 'Info.lua' end
  end
  function f___get_script_bundle_info(path)
    local s = (type(path) == 'string' or type(path) == 'number') and source(path) if not s then return 'Cannot read the file' end
    local env = { tonumber = tonumber, tostring = tostring } s = s:gsub('^\239\187\191', '') if s:byte() == 35 then s = s:gsub('^[^\n]*', '', 1) end
    local f, err = load(s, '@' .. path .. '/Info.lua', 't', env) if not f then return err end
    local ok, t = pcall(f) if ok and type(t) == 'table' then t.BundlePath = path end return t
  end
  function f___is_can_run(path) return true end
  -- Asks the original's part inside SpringBoard; without that part (a phone without jailbreak) the answer there is nil, whatever the arguments. XtouchPR has no such part.
  function sb_ping_json() return nil end
end
function XXTHomeDirectory() return XXT_HOME_PATH .. '/' end
userPath = userPath or XXTHomeDirectory
local app_path = app.bundle_path() XXT_ADD1S_PATH, XXT_IPA_INSTALLER_PATH = app_path and app_path .. '/bin/add1s' or '', app_path and app_path .. '/bin/1nstaller' or ''
plist._VERSION = '2.0'

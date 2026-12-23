-- Hàm có trong handbook công khai (https://xxtouch.app/docs/handbook/, đọc 2026-12-22) mà engine chưa có. Mã tự viết theo mô tả hàm; điểm tài liệu không nói rõ
-- ghi UNVERIFIED và liệt kê ở docs/HANDBOOK-PARITY.md. Nạp sau PRELUDE; `P` = các hàm native nội bộ (không lộ cho script).
local P = ...
local function str(v, i, fn) if type(v) == 'number' then v = tostring(v) end if type(v) ~= 'string' then error(('%s: đối số %d phải là chuỗi'):format(fn, i), 3) end return v end
local function int(v, i, fn) local n = math.tointeger(tonumber(v)) if not n then error(('%s: đối số %d phải là số nguyên'):format(fn, i), 3) end return n end
local function add(ns, name, fn) if ns[name] == nil then ns[name] = fn end end

do
  local show, eval, frame, hide, destroy, layout = webview.show, webview.eval, webview.frame, webview.hide, webview.destroy, webview._layout
  webview._layout = nil
  local views = {}
  local function key(id)
    if id == nil then return 1 end
    if type(id)=='number' and math.tointeger(id) and id>=1 and id<=1000 then return id end
  end
  local function missing(id) return nil, 'webview: id không tồn tại: '..tostring(id) end
  function webview.show(a, ...)
    if type(a)~='table' then
      local id,e = show(a,...) if not id then return nil,e end
      local n = id>1000 and 1 or id
      while views[n] do n = n%1000+1 end
      views[n]={id=id, ignores_hit=false}
      return n
    end
    local n = key(a.id) if not n then return missing(a.id) end
    if a.is_secure then return nil,'webview: iOS không hỗ trợ chặn chụp màn hình bằng API công khai' end
    local p = layout(a,false)
    local v = views[n]
    if not v then
      if not a.html and not a.url and (p.width==0 or p.height==0) then return true end
      local id,e = show(a.html or a.url or '',a.html~=nil or not a.url,p.x,p.y,p.width,p.height)
      if not id then return nil,e end
      v={id=id, ignores_hit=p.ignores_hit}
      views[n]=v
    else
      p.html,p.url = a.html,a.url
      p.ignores_hit = v.ignores_hit
    end
    return frame(v.id,p.x,p.y,p.width,p.height,json.encode(p))
  end
  function webview.frame(id,...)
    local v = views[key(id)] if not v then return missing(id) end
    if select('#',...)>0 then local x,y,w,h=... return frame(v.id,x,y,w,h) end
    local s,e = frame(v.id) if not s then return nil,e end
    return layout(json.decode(s),true)
  end
  function webview.eval(a,b)
    if type(a)=='number' then a,b=b,a end
    local v = views[key(b)]
    if not v then if b==nil then return nil,'webview.eval: chưa có webview' end return missing(b) end
    local result,e = eval(v.id,a)
    if type(result)~='userdata' then
      if not result then return nil,e end
      return result
    end
    local job <close> = result
    while not job:done() do sys.msleep(4) end
    return eval(job)
  end
  for name,fn in pairs{hide=hide,destroy=destroy} do
    webview[name]=function(id)
      local n=key(id) local v=views[n]
      if not v then if id==nil then return true end return missing(id) end
      local ok,e=fn(v.id) if not ok then return nil,e end
      if name=='destroy' then views[n]=nil end
      return true
    end
  end
end

-- ---------- string ----------
local function pad(s, n, ch, left, fn)
  s, n = str(s, 1, fn), int(n, 2, fn) ch = ch == nil and ' ' or str(ch, 3, fn)
  if ch == '' then error(fn .. ': ký tự đệm rỗng', 3) end
  local need = n - #s
  if need <= 0 then return s end                                     -- đã đủ dài: giữ nguyên (UNVERIFIED: tài liệu không nói)
  if n > 64 * 1024 * 1024 then error(fn .. ': độ dài vượt 64 MiB', 3) end
  local fill = ch:rep(need // #ch + 1):sub(1, need)                  -- ví dụ của tài liệu: lpad('123', 6, 'xy') = 'xyx123'
  return left and fill .. s or s .. fill
end
add(string, 'lpad', function(s, n, ch) return pad(s, n, ch, true, 'string.lpad') end)
add(string, 'rpad', function(s, n, ch) return pad(s, n, ch, false, 'string.rpad') end)
add(string, 'strip_utf8_bom', function(s) s = str(s, 1, 'string.strip_utf8_bom') return s:sub(1, 3) == '\xEF\xBB\xBF' and s:sub(4) or s end)
add(string, 'hmac_sha1', function(data, key) return crypto.hmac('sha1', str(key, 2, 'string.hmac_sha1'), str(data, 1, 'string.hmac_sha1')) end)
add(string, 'hmac_sha256', function(data, key) return crypto.hmac('sha256', str(key, 2, 'string.hmac_sha256'), str(data, 1, 'string.hmac_sha256')) end)
local function percent(c) return ('%%%02X'):format(c:byte()) end
add(string, 'encode_uri', function(s) return (str(s, 1, 'string.encode_uri'):gsub("[^%w%-_%.!~%*'%(%);/%?:@&=%+%$,#]", percent)) end)   -- giữ ký tự cấu trúc của URI, như encodeURI
local function decode(s, keep) return (s:gsub('%%(%x%x)', function(h) local c = string.char(tonumber(h, 16)) if keep and keep:find(c, 1, true) then return nil end return c end)) end
add(string, 'decode_uri', function(s) return decode(str(s, 1, 'string.decode_uri'), ';/?:@&=+$,#') end)                                   -- UNVERIFIED: %2F, %3F… giữ nguyên như decodeURI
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
  if width < 1 then error('string.random: số byte mỗi ký tự phải >= 1', 2) end
  local count = #pool // width if n <= 0 or count == 0 then return '' end
  if n > 64 * 1024 * 1024 // width then error('string.random: vượt 64 MiB', 2) end
  local out = {} for i = 1, n do local k = math.random(0, count - 1) * width out[i] = pool:sub(k + 1, k + width) end
  return table.concat(out)
end

-- ---------- table ----------
-- Văn bản "return {...}" đọc lại được bằng table.load_string. Hàm, userdata, luồng và tham chiếu vòng ghi thành nil kèm chú thích cho người đọc.
function table.deep_dump(t, compact)
  local seen, nl = {}, compact and '' or '\n'
  local function note(v) return 'nil --[[' .. tostring(v):gsub('%]%]', '] ]') .. ']]' end
  local function num(v) if math.type(v) == 'integer' then return v == math.mininteger and 'math.mininteger' or tostring(v) end
    if v ~= v then return '0/0' elseif v == math.huge then return '1e999' elseif v == -math.huge then return '-1e999' end
    local s = ('%.14g'):format(v) if tonumber(s) ~= v then s = ('%.17g'):format(v) end return s:find('[%.eE]') and s or s .. '.0' end
  local function ser(v, d)
    local tv = type(v)
    if tv == 'nil' or tv == 'boolean' then return tostring(v) elseif tv == 'number' then return num(v) elseif tv == 'string' then return (('%q'):format(v):gsub('\\\n', '\\n')) end
    if tv ~= 'table' then return note(v) end
    if seen[v] then return note(v) end
    if d > 190 then return note(v) end
    seen[v] = true
    local pad, parts, skipped, n = compact and '' or ('  '):rep(d + 1), {}, {}, rawlen(v)
    for i = 1, n do parts[i] = pad .. ser(rawget(v, i), d + 1) end
    local keys = {} for k in next, v do if not (math.type(k) == 'integer' and k >= 1 and k <= n) then keys[#keys + 1] = k end end
    table.sort(keys, function(x, y) local p, q = type(x), type(y) if p ~= q then return p < q end if p == 'number' then return x < y end return tostring(x) < tostring(y) end)
    for _, k in ipairs(keys) do
      local kt = type(k)
      if kt == 'string' or kt == 'number' or kt == 'boolean' then parts[#parts + 1] = pad .. '[' .. ser(k, d + 1) .. '] = ' .. ser(rawget(v, k), d + 1)
      else skipped[#skipped + 1] = pad .. '--[[khoá ' .. tostring(k):gsub('%]%]', '] ]') .. ']]' end
    end
    seen[v] = nil
    if #parts + #skipped == 0 then return '{}' end
    for i, p in ipairs(parts) do parts[i] = p .. ',' end table.move(skipped, 1, #skipped, #parts + 1, parts)
    return '{' .. nl .. table.concat(parts, nl) .. nl .. (compact and '' or ('  '):rep(d)) .. '}'
  end
  return 'return ' .. ser(t, 0)
end
-- Chỉ đọc hằng số và bảng; không biên dịch, không chạy gì trong văn bản. Có biểu thức hay lời gọi hàm -> nil, lý do.
function table.load_string(s)
  if type(s) ~= 'string' then return nil, 'table.load_string: cần chuỗi' end
  local pos, depth = 1, 0
  local function fail(m) error(('table.load_string: %s ở byte %d'):format(m, pos), 0) end
  local function space()
    while true do
      pos = s:match('^%s*()', pos)
      if s:sub(pos, pos + 1) ~= '--' then return end
      local eq, body = s:match('^%[(=*)%[()', pos + 2)
      if eq then local _, e = s:find(']' .. eq .. ']', body, true) if not e then fail('chú thích chưa đóng') end pos = e + 1
      else pos = s:find('\n', pos, true) or #s + 1 end
    end
  end
  local function text()                                                  -- chuỗi: để Lua đọc đúng MỘT hằng chuỗi đã tách ra
    local from, q = pos, s:sub(pos, pos)
    if q == '[' then
      local eq, body = s:match('^%[(=*)%[()', pos) local _, e = s:find(']' .. eq .. ']', body, true) if not e then fail('chuỗi chưa đóng') end pos = e + 1
    else
      local i = pos + 1
      while true do
        local a = s:find('[\\\n' .. q .. ']', i) if not a or s:sub(a, a) == '\n' then fail('chuỗi chưa đóng') end
        if s:sub(a, a) == q then pos = a + 1 break end
        local z = s:match('^\\z%s*()', a) i = z or a + 2
      end
    end
    local f = load('return ' .. s:sub(from, pos - 1), '=text', 't', {}) if not f then fail('chuỗi sai') end
    return f()
  end
  local WORD = { ['true'] = true, ['false'] = false }
  local value
  local function number()
    local sign, i = s:match('^(%-?)%s*()', pos)
    if s:match('^0/0', i) then pos = i + 3 return 0 / 0 end
    if s:match('^math%.mininteger', i) then pos = i + 15 return math.mininteger end
    local lit, e = s:match('^(0[xX][%x%.]+[pP]?[%+%-]?%d*)()', i) if not lit then e = s:match('^%d*()', i) e = s:match('^%.%d*()', e) or e e = s:match('^[eE][%+%-]?%d+()', e) or e lit = s:sub(i, e - 1) end                  -- từng phần một lượt: dãy chữ số dài không thử lại
    local n = tonumber(lit) if not n or s:match('^[%w_%.]', e) then fail('số sai') end
    pos = e if sign == '-' then return -n end return n
  end
  function value()
    space()
    local c = s:sub(pos, pos)
    if c == '{' then
      depth = depth + 1 if depth > 190 then fail('lồng quá sâu') end
      local t, n = {}, 0 pos = pos + 1
      while true do
        space() if s:sub(pos, pos) == '}' then pos = pos + 1 break end
        local key, e = s:match('^([%a_][%w_]*)%s*=()', pos)
        if key and s:sub(e, e) ~= '=' then pos = e t[key] = value()
        elseif s:match('^%[[^%[=]', pos) then
          pos = pos + 1 key = value() space() if s:sub(pos, pos) ~= ']' then fail('thiếu "]"') end pos = pos + 1 space() if s:sub(pos, pos) ~= '=' then fail('thiếu "="') end
          if key == nil or key ~= key then fail('khoá nil/NaN') end pos = pos + 1 t[key] = value()
        else n = n + 1 t[n] = value() end
        space() c = s:sub(pos, pos) if c == ',' or c == ';' then pos = pos + 1 elseif c ~= '}' then fail('chỉ nhận dữ liệu tĩnh') end
      end
      depth = depth - 1 return t
    end
    if c == '"' or c == "'" or s:match('^%[=*%[', pos) then return text() end
    if c:match('[%d%-%.]') or s:match('^math%.mininteger', pos) then return number() end
    local w, e = s:match('^([%a_][%w_]*)()', pos)
    if w == 'nil' then pos = e return nil end
    if WORD[w] ~= nil then pos = e return WORD[w] end
    fail('chỉ nhận dữ liệu tĩnh')
  end
  local ok, v = pcall(function() space() local e = s:match('^return%f[^%w_]()', pos) if e then pos = e end local v = value() space() if s:sub(pos, pos) == ';' then pos = pos + 1 space() end if pos <= #s then fail('chỉ nhận dữ liệu tĩnh') end return v end)
  if not ok then return nil, v end
  return v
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
add(path, 'components', function(p) local t = parts(p) if not t then return nil, BAD end return t end)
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
file.chdir = function(p) if type(p) ~= 'string' or p == '' then return false, 'đường dẫn không hợp lệ' end return P.chdir(p) end
add(file, 'currentdir', function() return P.getcwd() end)
add(file, 'link', function(src, dst, symbolic) if type(src) ~= 'string' or type(dst) ~= 'string' then return false, 'đường dẫn không hợp lệ' end return P.link(src, dst, symbolic == true) end)
add(file, 'mkdir_p', function(p, uid, gid, mode)                                                    -- iOS không cho ứng dụng đổi chủ sở hữu: uid/gid được nhận nhưng không áp
  if type(p) ~= 'string' or p == '' then return false, 'đường dẫn không hợp lệ' end
  local m = mode == nil and 511 or (type(mode) == 'string' and tonumber(mode, 8) or math.tointeger(mode))
  if not m or m < 0 or m > 4095 then return false, 'quyền không hợp lệ' end
  return P.mkdir_p(p, m)
end)
function sys.mkdir_p(p) return file.mkdir_p(p) end                                                  -- 0777 as documented; an existing regular file is an error

-- Sao chép, di chuyển, xoá cả cây. Liên kết được chép thành liên kết, không đi theo; đích là ĐÚNG đường dẫn cuối, không phải "thư mục chứa".
local link_info, fs = lfs.symlinkattributes, {}
local function stop(m) error(m, 0) end
local function check(ok, e) if not ok then stop(tostring(e)) end end
local function names(dir) local t = {} for n in lfs.dir(dir) do if n ~= '.' and n ~= '..' then t[#t + 1] = n end end table.sort(t) return t end
local function kind(p) local a = link_info(p) return a and a.mode end
local function inside(a, b) return b == a or b:sub(1, #a + 1) == (a == '/' and '/' or a .. '/') end          -- b là a hoặc nằm trong a
local function real(p) return normalize((path.resolve_symlinks(file.dir(p)) or '.') .. '/' .. file.name(p)) end
function fs.remove(p) if kind(p) == 'directory' then for _, n in ipairs(names(p)) do fs.remove(p .. '/' .. n) end end check(P.unlink(p)) end
function fs.copy(src, dst)                                               -- dst chưa tồn tại; hỏng giữa chừng thì dọn phần đã tạo
  local a = link_info(src) if not a then stop('không có ' .. src) end
  if a.mode == 'directory' then
    check(P.mkdir_p(dst, a.permissions | 448))
    local ok, e = pcall(function() for _, n in ipairs(names(src)) do fs.copy(src .. '/' .. n, dst .. '/' .. n) end end)
    if not ok then pcall(fs.remove, dst) error(e, 0) end
  elseif a.mode == 'link' then check(P.link(P.readlink(src), dst, true))
  elseif a.mode == 'file' then check(P.copy_bytes(src, dst))
  else stop('không hỗ trợ loại tệp của ' .. src) end
end
function fs.put(src, dst, move)                                          -- dst chưa tồn tại
  if move then local ok, e, code = os.rename(src, dst) if ok then return end if code ~= 18 then stop(e) end end      -- 18 = EXDEV: khác ổ đĩa
  fs.copy(src, dst) if move then fs.remove(src) end
end
function fs.replace(src, dst, move)                                      -- dst đang có: cất sang bên, xong mới xoá, hỏng thì trả lại
  if kind(src) == 'file' and kind(dst) == 'file' and not move then check(P.copy_bytes(src, dst)) return end
  local bak repeat bak = ('%s.moc-%08x'):format(dst, math.random(0, 0xFFFFFFFF)) until not kind(bak)
  check(os.rename(dst, bak))
  local ok, e = pcall(fs.put, src, dst, move)
  if not ok then os.rename(bak, dst) error(e, 0) end
  fs.remove(bak)
end
function fs.merge(src, dst, over, move)
  for _, n in ipairs(names(src)) do
    local a, b = src .. '/' .. n, dst .. '/' .. n local k = kind(b)
    if not k then fs.put(a, b, move) elseif k == 'directory' and kind(a) == 'directory' then fs.merge(a, b, over, move) elseif over then fs.replace(a, b, move) end
  end
  if move and #names(src) == 0 then check(P.unlink(src)) end             -- UNVERIFIED: chế độ "merge" giữ lại ở nguồn các tệp trùng tên không được chép, không xoá chúng
end
local MODES = { [''] = '', overwrite = 'o', o = 'o', merge = 'm', m = 'm', ['overwrite-merge'] = 'om', om = 'om', mo = 'om' }
local function transfer(fn, src, dst, mode, move)
  src, dst = str(src, 1, fn), str(dst, 2, fn) mode = mode == nil and '' or MODES[mode]
  if not mode then return false, fn .. ': chế độ không hợp lệ' end
  if src == '' or dst == '' or (src .. dst):find('\0', 1, true) then return false, fn .. ': đường dẫn không hợp lệ' end
  src, dst = src:gsub('(.)/+$', '%1'), dst:gsub('(.)/+$', '%1')
  local ok, e = pcall(function()
    local from = kind(src) if not from then stop('không có ' .. src) end
    local a, b = real(src), real(dst)
    if not kind(dst) then if from == 'directory' and inside(a, b) then stop('đích nằm trong nguồn') end return fs.put(src, dst, move) end
    if mode == '' then stop('đích đã tồn tại: ' .. dst) end
    if inside(a, b) or inside(b, a) then stop('nguồn và đích trùng hoặc chứa nhau') end
    if mode == 'o' then return fs.replace(src, dst, move) end
    if from ~= 'directory' or not file.is_dir(dst) then
      if mode == 'om' and from ~= 'directory' and kind(dst) ~= 'directory' then return fs.replace(src, dst, move) end                       -- file over file replaces it, like `mv -f` / `cp -f`
      stop(mode == 'om' and 'không gộp được tệp với thư mục' or 'chế độ merge chỉ dùng cho thư mục')
    end
    fs.merge(src, dst, mode == 'om', move)
  end)
  if ok then return true end return false, tostring(e)
end
function file.copy(src, dst, mode) return transfer('file.copy', src, dst, mode, false) end
function file.move(src, dst, mode) return transfer('file.move', src, dst, mode, true) end
function file.remove(p)
  p = str(p, 1, 'file.remove'):gsub('(.)/+$', '%1') if p == '' or p == '/' then return false, 'đường dẫn không hợp lệ' end
  local last = p:match('[^/]*$') if last == '.' or last == '..' then return false, 'không xoá đường dẫn kết thúc bằng "' .. last .. '"' end                      -- như rm: "liên_kết/." trỏ vào chính thư mục đích
  if not kind(p) then return P.unlink(p) end
  local ok, e = pcall(fs.remove, p) if ok then return true end return false, tostring(e)
end
function file.md5(p) return P.hash(str(p, 1, 'file.md5'), 'md5') end
function file.sha1(p) return P.hash(str(p, 1, 'file.sha1'), 'sha1') end
function file.sha256(p) return P.hash(str(p, 1, 'file.sha256'), 'sha256') end
function file.crc32(p) return P.hash(str(p, 1, 'file.crc32'), 'crc32') end
file.md, file.sha, file.crc = file.md5, file.sha1, file.crc32

-- Sửa theo dòng: mỗi dòng giữ dấu xuống dòng riêng (LF/CRLF) nên dòng không sửa không đổi. Số dòng: 0 = sau dòng cuối, âm = tính từ cuối. BOM đầu tệp bị bỏ.
local function lines_of(p)
  local s, e = file.read(p) if not s then return nil, e end
  s = string.strip_utf8_bom(s) local l, sep, i, n = {}, {}, 1, #s
  while i <= n do local a = s:find('\n', i, true)
    if not a then l[#l + 1] = s:sub(i) sep[#sep + 1] = '' break end
    local cr = a > i and s:byte(a - 1) == 13 l[#l + 1] = s:sub(i, cr and a - 2 or a - 1) sep[#sep + 1] = cr and '\r\n' or '\n' i = a + 1 end
  return l, sep
end
local function lines_put(p, l, sep)
  local eol = '\n' for _, v in ipairs(sep) do if v ~= '' then eol = v break end end
  local out = {} for i, v in ipairs(l) do out[2 * i - 1] = v out[2 * i] = (sep[i] ~= nil and (sep[i] ~= '' or (i == #l and v ~= ''))) and sep[i] or eol end
  return file.write(p, table.concat(out))
end
local function lines_edit(p, fn, edit)                                   -- tệp chưa có: coi như rỗng (thư mục chưa có thì ghi sẽ báo lỗi)
  p = str(p, 1, fn) local l, sep = lines_of(p)
  if not l then if file.exists(p) then return false, sep end l, sep = {}, {} end
  local bad, extra = edit(l, sep) if bad then return false, bad end
  local ok, e = lines_put(p, l, sep) if not ok then return false, e end
  if extra ~= nil then return true, extra end return true
end
local function line_no(n, count, fn) n = int(n, 2, fn) if n == 0 then return count + 1 elseif n < 0 then return count + n + 1 end return n end
local MAX_LINE = 5000000
local function insert(l, sep, n, add_)
  local count = #l if n > MAX_LINE then return 'số dòng quá lớn' end
  if n > count then
    local open = count > 0 and sep[count] == '' if open then sep[count] = nil end                -- tệp không kết bằng dấu xuống dòng thì vẫn vậy
    for i = count + 1, n - 1 do l[i] = '' end table.move(add_, 1, #add_, n, l) if open then sep[#l] = '' end return
  end
  table.move(l, n, count, n + #add_) table.move(sep, n, count, n + #add_)
  for i, v in ipairs(add_) do l[n + i - 1] = v sep[n + i - 1] = nil end
end
local function list_of(t, i, fn) if type(t) ~= 'table' then error(('%s: đối số %d phải là bảng các dòng'):format(fn, i), 3) end local o = {} for k = 1, #t do o[k] = tostring(t[k]) end return o end
function file.get_lines(p) local l, e = lines_of(str(p, 1, 'file.get_lines')) if not l then return nil, e end return l end
function file.line_count(p) local l, e = lines_of(str(p, 1, 'file.line_count')) if not l then return nil, e end return #l end
function file.get_line(p, n) local l, e = lines_of(str(p, 1, 'file.get_line')) if not l then return nil, e end return l[line_no(n, #l, 'file.get_line')] or '' end
local function line_text(v, i, fn) if type(v) == 'boolean' then return tostring(v) end return str(v, i, fn) end                                 -- nil is a script error: never write the text "nil"
function file.set_line(p, n, text) text = line_text(text, 3, 'file.set_line') return lines_edit(p, 'file.set_line', function(l, sep)
  n = line_no(n, #l, 'file.set_line') if n < 1 then return 'không có dòng đó' end
  if n > #l then return insert(l, sep, n, { text }) end l[n] = text end) end
function file.insert_line(p, n, ...)                                       -- legacy form (path, text) appends; (path, n, nil) is a script error, not the legacy form
  local text if select('#', ...) == 0 then n, text = 0, line_text(n, 2, 'file.insert_line') else text = line_text((...), 3, 'file.insert_line') end
  return lines_edit(p, 'file.insert_line', function(l, sep)
    n = line_no(n, #l, 'file.insert_line') if n < 1 then return 'không có dòng đó' end return insert(l, sep, n, { text }) end)
end
function file.insert_lines(p, n, ...) local t = ... if select('#', ...) == 0 then n, t = 0, n end t = list_of(t, 3, 'file.insert_lines') return lines_edit(p, 'file.insert_lines', function(l, sep)
  n = line_no(n, #l, 'file.insert_lines') if n < 1 then return 'không có dòng đó' end if #t > 0 then return insert(l, sep, n, t) end end) end
function file.remove_line(p, n) return lines_edit(p, 'file.remove_line', function(l, sep)
  n = line_no(n, #l, 'file.remove_line') if not l[n] then return 'không có dòng đó' end
  local open = sep[#l] == '' table.remove(sep, n) local gone = table.remove(l, n) if open and #l > 0 then sep[#l] = '' end return nil, gone end) end
function file.set_lines(p, a, b)                                         -- (tệp, bảng dòng) ghi cả tệp; dạng cũ (tệp, dòng đầu, bảng dòng) vẫn nhận
  if b == nil then return lines_edit(p, 'file.set_lines', function(l, sep) local t = list_of(a, 2, 'file.set_lines') for i = #l, 1, -1 do l[i] = nil end for i = #sep, 1, -1 do sep[i] = nil end table.move(t, 1, #t, 1, l) end) end
  local t = list_of(b, 3, 'file.set_lines')
  return lines_edit(p, 'file.set_lines', function(l) local n = line_no(a, #l, 'file.set_lines') if n < 1 or n + #t - 1 > #l then return 'không có dòng đó' end table.move(t, 1, #t, n, l) end)
end

-- file.find{...}: đoạn chữ khớp nguyên văn; hàm hoặc {mẫu Lua} khớp phần còn lại của MỘT thành phần đường dẫn.
local glob = file.find
function file.find(pat)
  if type(pat) ~= 'table' then return glob(pat) end
  local parts_, cur, abs = {}, {}, false
  for i, seg in ipairs(pat) do
    if type(seg) == 'string' then
      if i == 1 and seg:sub(1, 1) == '/' then abs = true end
      local first = true
      for piece in (seg .. '/'):gmatch('([^/]*)/') do
        if not first and #cur > 0 then parts_[#parts_ + 1] = cur cur = {} end first = false
        if piece ~= '' then cur[#cur + 1] = piece end
      end
    elseif type(seg) == 'function' then cur[#cur + 1] = seg
    elseif type(seg) == 'table' and type(seg[1]) == 'string' then local m = seg[1] cur[#cur + 1] = function(s) return s:match(m) end
    else error(('file.find: đoạn %d phải là chuỗi, hàm hoặc { mẫu }'):format(i), 2) end
  end
  if #cur > 0 then parts_[#parts_ + 1] = cur end
  local function match(tokens, i, name, from)
    local t = tokens[i] if t == nil then return from == #name + 1 end
    if type(t) == 'string' then return name:sub(from, from + #t - 1) == t and match(tokens, i + 1, name, from + #t) end
    if tokens[i + 1] == nil then return t(name:sub(from)) and true or false end
    for to = from - 1, #name do if match(tokens, i + 1, name, to + 1) and t(name:sub(from, to)) then return true end end
    return false
  end
  local out = {}
  local function go(dir, i)
    local tokens = parts_[i] if not tokens then if dir ~= '' and #parts_ > 0 then out[#out + 1] = dir end return end
    local base = dir == '' and (abs and '/' or '') or dir == '/' and '/' or dir .. '/'
    local fixed = {} for _, t in ipairs(tokens) do if type(t) ~= 'string' then fixed = nil break end fixed[#fixed + 1] = t end
    if fixed then local p = base .. table.concat(fixed) if kind(p) then go(p, i + 1) end return end
    local ok, list = pcall(names, base == '' and '.' or base) if not ok then return end
    for _, n in ipairs(list) do if match(tokens, 1, n, 1) then go(base .. n, i + 1) end end
  end
  go('', 1) return out
end

local function walk(dir, rel, out, depth)
  if depth > 64 or #out > 20000 then error('quá nhiều mục hoặc quá sâu', 0) end
  for name in lfs.dir(dir) do if name ~= '.' and name ~= '..' then
    local full, inner = dir .. '/' .. name, rel == '' and name or rel .. '/' .. name
    local mode = (lfs.symlinkattributes(full) or {}).mode
    if mode == 'directory' then out[#out + 1] = { false, inner .. '/' } walk(full, inner, out, depth + 1) elseif mode == 'file' then out[#out + 1] = { full, inner } end      -- liên kết không được nén
  end end
  return out
end
add(file, 'zip', function(target, list, password)
  if type(target) ~= 'string' or target == '' then return false, 'đường dẫn zip không hợp lệ' end
  if type(list) == 'string' then
    if (lfs.attributes(list) or {}).mode ~= 'directory' then return false, 'không phải thư mục: ' .. list end
    local ok, got = pcall(walk, (list:gsub('(.)/+$', '%1')), '', {}, 1) if not ok then return false, tostring(got) end
    list = got
  elseif type(list) ~= 'table' then return false, 'danh sách tệp phải là bảng hoặc đường dẫn thư mục' end
  if password ~= nil and (type(password) ~= 'string' or password == '') then return false, 'mật khẩu phải là chuỗi khác rỗng' end
  local tmp = target .. '.moc-tmp'                                                                  -- dựng xong mới thay tệp đích
  file.remove(tmp)
  local z, err = zip.open(tmp, zip.CREATE | zip.TRUNCATE, password) if not z then return false, err end
  for i, e in ipairs(list) do
    if type(e) ~= 'table' or (type(e[1]) ~= 'string' and e[1] ~= false) or type(e[2]) ~= 'string' then z:close(true) file.remove(tmp) return false, ('mục %d phải là { tệp nguồn, đường dẫn trong zip }'):format(i) end
    local ok, a, b if e[1] then ok, a, b = pcall(z.add_file, z, e[2], e[1]) else ok, a, b = pcall(z.add, z, e[2], '') end      -- thư mục: mục rỗng tên kết bằng "/"
    if not ok or not a then z:close(true) file.remove(tmp) return false, ('không nén được %s: %s'):format(e[1], tostring(ok and b or a)) end
  end
  local ok, a, b = pcall(z.close, z) if not ok or a == false then file.remove(tmp) return false, tostring(ok and b or a) end
  local moved, why = os.rename(tmp, target) if not moved then file.remove(tmp) return false, why end
  return true
end)
add(file, 'unzip', function(source, target, password)
  if type(source) ~= 'string' or type(target) ~= 'string' or target == '' then return false, 'đường dẫn không hợp lệ' end
  if password ~= nil and (type(password) ~= 'string' or password == '') then return false, 'mật khẩu phải là chuỗi khác rỗng' end
  local z, err = zip.open(source, zip.RDONLY, password) if not z then return false, err end
  local made, why = P.mkdir_p(target, 493) if not made then z:close() return false, why end
  local ok, a, b = pcall(z.extract, z, target, 493) z:close()                                           -- 0755 như tài liệu
  if not ok then return false, tostring(a) end if not a then return false, tostring(b) end
  return true
end)

-- ---------- thread / timer ----------
-- "Luồng" là coroutine chạy xen kẽ trên MỘT lua_State: đổi lượt ở sys.msleep, thread.wait và các hàm chờ mạng/hộp thoại. Sự kiện và hẹn giờ cũng chạy như tác vụ.
-- Script chỉ kết thúc khi luồng chính xong VÀ không còn tác vụ, hẹn giờ một lần hay sự kiện đang đăng ký. Hẹn giờ lặp (timer.every) không giữ script sống.
do
  local raw, now, YIELD = sys.msleep, P.elapsed, {}
  local tasks, timers, events, nid, cur, me, pumping = {}, {}, {}, 0, 0, nil, false
  local function newid() nid = nid + 1 return nid end
  local function need(fn, what) if type(fn) ~= 'function' then error(what .. ': cần hàm', 3) end end
  local function ids(t) local l = {} for id in next, t do l[#l + 1] = id end table.sort(l) return l end
  local function spawn(fn, onerr, ...) local id = newid() tasks[id] = { co = coroutine.create(fn), wake = 0, onerr = onerr, args = table.pack(...) } return id end
  local function close(t)                                                              -- chạy __close của tác vụ bị huỷ hoặc chết vì lỗi: yêu cầu mạng dở dang được huỷ, ngón được nhả
    local st = coroutine.status(t.co) if st ~= 'suspended' and st ~= 'dead' then return end
    local ok, e = coroutine.close(t.co) if not ok and P.is_ctl(e) then error(e, 0) end                                         -- os.exit()/Dừng xảy ra trong __close vẫn phải thoát
  end
  local function step(id, t)
    local args = t.args t.args = nil
    local old, old_me = cur, me cur, me = id, t
    local ok, y, wake
    if args then ok, y, wake = coroutine.resume(t.co, table.unpack(args, 1, args.n)) else ok, y, wake = coroutine.resume(t.co) end
    cur, me = old, old_me
    if tasks[id] ~= t then close(t) if not ok and P.is_ctl(y) then error(y, 0) end return end                               -- đã bị thread.kill trong lúc chạy
    if not ok then
      tasks[id] = nil close(t) if P.is_ctl(y) then error(y, 0) end
      if t.onerr then spawn(t.onerr, nil, y) else error(y, 0) end                                                              -- tài liệu: không có hàm xử lý lỗi thì ném lỗi
    elseif coroutine.status(t.co) == 'dead' then
      tasks[id] = nil if y == true and t.event then thread.unregister_event(t.event, t.handler) end                               -- listener returned true: stop listening
    else t.wake = y == YIELD and wake or now() end
  end
  local function round()
    local t0 = now()
    for _, id in ipairs(ids(timers)) do local t = timers[id]
      if t and t0 >= t.due and not (t.task and tasks[t.task]) then
        if t.every then t.due = t0 + t.every else timers[id] = nil end t.task = spawn(t.fn, nil) end end
    for name, ev in next, events do
      if ev.busy then for _, id in ipairs(ev.busy) do if tasks[id] then goto continue end end ev.busy = nil end               -- xong giá trị trước mới lấy giá trị sau: giữ đúng thứ tự
      if next(ev.list) and proc_queue_size(name) > 0 then
        local v = proc_queue_pop_front(name) ev.busy = {} for _, id in ipairs(ids(ev.list)) do local h = ev.list[id] local n = spawn(h.fn, h.onerr, v) tasks[n].event, tasks[n].handler = name, id ev.busy[#ev.busy + 1] = n end end
      ::continue::
    end
    for _, id in ipairs(ids(tasks)) do local t = tasks[id] if t and t0 >= t.wake then step(id, t) end end
  end
  local function pump()
    if pumping then return end
    pumping = true local ok, e = pcall(round) pumping = false
    if not ok then error(e, 0) end
  end
  local function idle() return next(tasks) == nil and next(timers) == nil and next(events) == nil end
  local function pause(limit)                                                          -- ngủ tới việc gần nhất, không quá limit
    local due, t0 = limit, now() if next(events) then due = math.min(due, 5) end
    for _, t in next, tasks do due = math.min(due, t.wake - t0) end for _, t in next, timers do due = math.min(due, t.due - t0) end
    if due > 0 then raw(math.max(due, 0.2)) end
  end
  function sys.msleep(ms)
    local n = tonumber(ms) if not n then return raw(ms) end if n ~= n then n = 0 end
    if cur ~= 0 then
      if me.co == coroutine.running() and coroutine.isyieldable() then coroutine.yield(YIELD, now() + n) return end
      return raw(n)                                                                    -- coroutine riêng của script lồng trong tác vụ: không nhường nhầm cho nó
    end
    if pumping or idle() then return raw(n) end
    local stop_at = now() + n
    while true do
      pump() local left = stop_at - now()
      if left <= 0 then return end if idle() then return raw(left) end pause(left)
    end
  end
  function thread.current_id() return cur end
  function thread.dispatch(fn, onerr, ...)
    need(fn, 'thread.dispatch')
    if onerr == nil or type(onerr) == 'function' then return spawn(fn, onerr, ...) end
    return spawn(fn, nil, onerr, ...)                                                    -- dạng cũ của XtouchPR: các đối số sau là đối số của hàm
  end
  thread.run = thread.dispatch
  function thread.kill(id) local t = tasks[id] if not t then return false end tasks[id] = nil if t ~= me then close(t) end return true end
  function thread.wait(id, timeout)
    local t0 = now() local limit = timeout ~= nil and (tonumber(timeout) or error('thread.wait: thời gian chờ phải là số giây', 2)) * 1000 or math.huge
    if tasks[id] == nil then return true end
    if id == cur then error('thread.wait: tác vụ không thể chờ chính nó', 2) end
    if cur ~= 0 and me.co ~= coroutine.running() then error('thread.wait: không chờ được từ coroutine lồng trong tác vụ', 2) end
    if cur ~= 0 and not coroutine.isyieldable() then error('thread.wait: attempt to yield across a C-call boundary', 2) end           -- inside gsub/table.sort callbacks we cannot yield, waiting would hang
    while tasks[id] do
      local left = limit - (now() - t0) if left <= 0 then return false end
      if cur ~= 0 then sys.msleep(1) else pump() if tasks[id] then pause(math.min(left, 20)) end end
    end
    return true
  end
  function thread.register_event(name, fn, onerr)
    name = str(name, 1, 'thread.register_event') need(fn, 'thread.register_event') if onerr ~= nil then need(onerr, 'thread.register_event') end
    if name:find('^xxtouch%.') or name:find('^1ferver%.') then local ok, why = P.event_source(name) if not ok then sys.log(('thread.register_event("%s"): %s'):format(name, why)) end end
    local ev = events[name] if not ev then ev = { list = {} } events[name] = ev end
    local id = newid() ev.list[id] = { fn = fn, onerr = onerr } return id
  end
  function thread.unregister_event(name, id)
    local ev = events[name] if not ev then return false end
    if id == nil then events[name] = nil return true end
    if not ev.list[id] then return false end
    ev.list[id] = nil if next(ev.list) == nil then events[name] = nil end return true
  end
  -- Phần mở rộng của XtouchPR
  function thread.emit(name, ...)
    local ev = events[name] if not ev then return 0 end local n = 0
    for _, id in ipairs(ids(ev.list)) do local h = ev.list[id] if h then n = n + 1 if h.fn(...) == true then thread.unregister_event(name, id) end end end
    return n
  end
  function thread.timer_start(ms, fn, every) need(fn, 'thread.timer_start') ms = tonumber(ms) or 0 if ms ~= ms or ms > 1e15 then error('hẹn giờ: thời gian không hợp lệ', 2) end local id = newid() timers[id] = { due = now() + ms, every = every and ms or nil, fn = fn } return id end
  function thread.timer_stop(id) if not timers[id] then return false end timers[id] = nil return true end
  local function pending() return #ids(tasks) + #ids(timers) end
  function thread.pump() pump() return pending() end
  function thread.run_loop(ms)
    if pumping then error('thread.run_loop: bộ lập lịch đang chạy (gọi trong tác vụ, hẹn giờ hoặc sự kiện)', 2) end
    local t0 = now() ms = tonumber(ms) or 0 if ms <= 0 then ms = math.huge end
    while true do pump() if pending() == 0 then return end local left = ms - (now() - t0) if left <= 0 then return end pause(math.min(left, 20)) end
  end
  timer = { tick = sys.tick, sleep = sys.msleep, elapsed = function(fn, ...) if type(fn) ~= 'function' then error('timer.elapsed: đối số 1 phải là hàm', 2) end local t0 = sys.tick() fn(...) return sys.tick() - t0 end,
    after = function(ms, fn) return thread.timer_start(ms, fn, false) end, every = function(ms, fn) return thread.timer_start(ms, fn, true) end, cancel = thread.timer_stop }
  local function once() for _, t in next, timers do if not t.every then return true end end end
  P.finish(function() while next(tasks) or next(events) or once() do pump() pause(20) end end)
end

-- ---------- touch ----------
-- Ngón 1..29. touch.on(x, y) tự lấy ngón rảnh; touch.on(ngón, x, y) dùng ngón do script chọn. HID chưa có quyền: touch.on ném lỗi rõ (để không gọi tiếp trên nil).
do
  local down, move, up, held = touch.down, touch.move, touch.up, touch._down touch._down = nil
  local taken, T = {}, {} T.__index = T
  local function free() for i = 1, 29 do if not taken[i] and not held(i) then return i end end error('finger pool overflow', 3) end
  local function finger(v, fn) local n = math.tointeger(tonumber(v)) if not n or n < 1 or n > 29 then error(fn .. ': ngón phải trong 1..29', 3) end return n end
  local function live(self) if self._off then error('touch: ngón này đã nhấc lên', 3) end end
  local function num(v, fn) local n = tonumber(v) if not n or n ~= n or math.abs(n) == math.huge then error(fn .. ': cần số', 3) end return n end
  function touch.on(a, b, c)
    local f, x, y, own if c ~= nil then f, x, y = finger(a, 'touch.on'), num(b, 'touch.on'), num(c, 'touch.on') else f, x, y, own = free(), num(a, 'touch.on'), num(b, 'touch.on'), true end
    local ok, e = down(f, x, y) if not ok then error(e, 2) end
    if own then taken[f] = true end
    return setmetatable({ _f = f, _x = x, _y = y, _len = 2, _delay = 0.1, _own = own }, T)
  end
  function touch.off(f, x, y) f = finger(f, 'touch.off') taken[f] = nil if x ~= nil then return up(f, num(x, 'touch.off'), num(y, 'touch.off')) end return up(f) end
  function T:step_len(n) if n == nil then n = 2 end n = num(n, 'step_len') if n < 0 then error('step_len: phải >= 0', 2) end self._len = math.floor(n) return self end
  function T:step_delay(ms) if ms == nil then ms = 0.1 end ms = num(ms, 'step_delay') if ms < 0 then error('step_delay: phải >= 0', 2) end self._delay = ms return self end
  function T:msleep(ms) sys.msleep(ms == nil and 0.1 or num(ms, 'msleep')) return self end
  T.delay = T.msleep
  function T:move(x, y)
    live(self) x, y = num(x, 'move'), num(y, 'move')
    local x0, y0 = self._x, self._y local dx, dy = x - x0, y - y0 local dist = math.sqrt(dx * dx + dy * dy)
    local steps = self._len > 0 and math.max(1, math.ceil(dist / self._len)) or 1
    for i = 1, steps do
      local ok, e = move(self._f, x0 + dx * i / steps, y0 + dy * i / steps) if not ok then error(e, 2) end
      if self._delay > 0 and i < steps then sys.msleep(self._delay) end
    end
    self._x, self._y = x, y return self
  end
  -- Lực tăng dần tới mức yêu cầu; tốc độ 1..100, bỏ trống = tức thì. UNVERIFIED: thang lực và nhịp của bản gốc; máy không có 3D Touch bỏ qua lực.
  function T:press(force, speed)
    live(self) force = force == nil and 1000 or num(force, 'press') force = math.max(1, math.min(10000, force))
    local steps = speed ~= nil and math.max(1, 101 - math.max(1, math.min(100, math.floor(num(speed, 'press'))))) or 1
    for i = 1, steps do local ok, e = move(self._f, self._x, self._y, force * i / steps) if not ok then error(e, 2) end if i < steps then sys.msleep(8) end end
    return self
  end
  function T:off(x, y)
    live(self) if x ~= nil then self._x, self._y = num(x, 'off'), num(y, 'off') end
    self._off = true if self._own then taken[self._f] = nil end
    local ok, e = up(self._f, self._x, self._y) if not ok then error(e, 2) end return self
  end
  -- Giữ MỘT ngón riêng suốt cử chỉ: tác vụ khác chạm trong lúc chờ cũng không lấy nhầm ngón.
  local function gesture(fn, x, y, body)
    x, y = num(x, fn), num(y, fn) local f = free() local ok, e = down(f, x, y) if not ok then return nil, e end
    taken[f] = true local done
    local guard <close> = setmetatable({}, { __close = function() taken[f] = nil if not done then up(f) end end })                                        -- lỗi, Dừng hay thread.kill giữa chừng đều nhả ngón
    local good, why = body(f) done = good return good, why
  end
  function touch.tap(x, y, ms, after)
    local ok, e = gesture('touch.tap', x, y, function(f) sys.msleep(ms == nil and 30 or ms) return up(f, x, y) end)
    if not ok then return nil, e end if after ~= nil then sys.msleep(after) end return true
  end
  function touch.swipe(x1, y1, x2, y2, ms, steps)                                                    -- phần mở rộng của XtouchPR
    ms, steps = tonumber(ms) or 300, math.max(1, math.floor(tonumber(steps) or 20)) x2, y2 = num(x2, 'touch.swipe'), num(y2, 'touch.swipe')
    local ok, e = gesture('touch.swipe', x1, y1, function(f)
      for i = 1, steps do local good, why = move(f, x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps) if not good then error(why, 0) end sys.msleep(ms / steps) end
      return up(f, x2, y2) end)
    if not ok then return nil, e end return true
  end
  touch.drag = touch.swipe
end

-- ---------- key ----------
do
  local K = {} K.__index = K
  function K:down() return key.down(self._code) end function K:up() return key.up(self._code) end function K:press(...) return key.press(self._code, ...) end
  setmetatable(key, { __call = function(_, code) if type(code) ~= 'string' or code == '' then error('key(...): cần tên phím', 2) end return setmetatable({ _code = code }, K) end })
  local send, paste = key.send_text, key._paste key._paste = nil
  local function pause(v, i) if v == nil then return 0 end v = tonumber(v) if not v or not (v >= 0 and v <= 60000) then error(('key.send_text: đối số %d phải là số mili-giây 0..60000'):format(i), 3) end return v end
  function key.send_text(s, delay, shift)
    s, delay, shift = str(s, 1, 'key.send_text'), pause(delay, 2), math.floor(pause(shift, 3))
    if delay == 0 then return send(s, shift) end
    local ok, e = send(s, shift, true) if not ok then return nil, e end                                  -- kiểm cả chuỗi trước, không gõ dở
    for i = 1, #s do ok, e = send(s:sub(i, i), shift) if not ok then return nil, e end if i < #s then sys.msleep(delay) end end
    return true
  end
  app.input_text = key.send_text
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
        if a then sys.msleep(60) end                                                                         -- ứng dụng nhận xong chữ dán rồi mới xoá lùi
      end
      if not a then break end
      ok, e = send(s:sub(a, b)) if not ok then return nil, e end pos = b + 1 if pos <= #s then sys.msleep(30) end
    end
    if enter then return send('\n') end return true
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
  function sys.memory_info() local a, t = sys.available_memory(), sys.total_memory() return { available = a, total = t, used = a and t and t - a or nil } end   -- UNVERIFIED: tên các trường (tài liệu không ghi)
  function app.used_memory(who)                                                                        -- MB; other processes: see below
    local n, e = used(who) if not n then return nil, e end return n / MB
  end
  local rnd = sys.rnd function sys.rnd(...) if select('#', ...) == 0 then return P.random32() end return rnd(...) end
  function sys.net_time(timeout, limit)                                                                 -- giây Unix, 0 khi không lấy được
    local url = 'https://www.apple.com' if type(timeout) == 'string' then url, timeout = timeout, limit end
    local code, head = http.head(url, timeout == nil and 2 or timeout) if code == -1 or not head then return 0 end
    for k, v in pairs(json.decode(head) or {}) do if tostring(k):lower() == 'date' then return sys.parse_http_date(tostring(v)) or 0 end end
    return 0
  end
  local function mode_of(m, fn)
    if math.type(m) == 'integer' then return m & 4095 end
    if type(m) == 'string' then
      if m:match('^0?[0-7][0-7]?[0-7]?[0-7]?$') then return tonumber(m, 8) end
      if #m == 9 and m:match('^[r%-][w%-][x%-][r%-][w%-][x%-][r%-][w%-][x%-]$') then local v = 0 for i, b in ipairs(BITS) do if m:sub(i, i) ~= '-' then v = v | b[1] end end return v end
    end
    error(fn .. ': quyền phải là số, "0755" hoặc "rwxr-xr-x"', 3)
  end
  -- Cả cây, không đi qua liên kết. Đổi chủ sở hữu cần quyền hệ thống: iOS từ chối thì trả đúng lỗi của hệ thống.
  -- Children first: "0644" drops the x bit of the folder. `open` temporarily lets the owner in.
  local function each(p, fn, open)
    if kind(p) == 'directory' then
      if open then local a = link_info(p) if a and a.permissions & 448 ~= 448 then sys.lchmod(p, a.permissions | 448) end end
      for _, n in ipairs(names(p)) do local ok, e = each(p .. '/' .. n, fn, open) if not ok then return nil, e end end
    end
    local ok, e = fn(p) if not ok then return nil, ('%s: %s'):format(p, tostring(e)) end return true
  end
  local function chmod(p, m) if kind(p) == 'link' then return true end return sys.lchmod(p, m) end
  local function tree(fn, p, act, open) p = str(p, 1, fn) if not kind(p) then return false, 'không có ' .. p end local ok, a, b = pcall(each, p, act, open) if not ok then return false, tostring(a) end if not a then return false, b end return true end
  function sys.lchmod_r(p, mode) local m = mode_of(mode, 'sys.lchmod_r') return tree('sys.lchmod_r', p, function(x) return chmod(x, m) end, true) end
  function sys.lchown_r(p, uid, gid) uid, gid = int(uid, 2, 'sys.lchown_r'), int(gid, 3, 'sys.lchown_r') return tree('sys.lchown_r', p, function(x) return sys.lchown(x, uid, gid) end) end
  function sys.lchownmod_r(p, uid, gid, mode) uid, gid = int(uid, 2, 'sys.lchownmod_r'), int(gid, 3, 'sys.lchownmod_r') local m = mode_of(mode, 'sys.lchownmod_r')
    return tree('sys.lchownmod_r', p, function(x) local ok, e = sys.lchown(x, uid, gid) if not ok then return nil, e end return chmod(x, m) end, true) end
  sys.chmod = sys.chmod or function(p, mode) return tree('sys.chmod', p, function() return sys.lchmod(p, mode_of(mode, 'sys.chmod')) end) end
  function sys.location_services() local v = P.device_num('location_services') if v == nil then return nil end return v ~= 0 end
  local STATE = { full = 'Full', charging = 'Charging', unplugged = 'Unplugged' } local state = device.battery_state
  function device.battery_state() local v = state() return v and STATE[tostring(v):lower()] or 'Unknown' end
  local level = device.battery_level function device.battery_level() local v = level() if not v or v < 0 then return nil, 'device.battery_level: iOS chưa cho biết mức pin' end return v end
  function device.front_orien() local v = P.device_num('interface_orientation') return v and math.tointeger(v) or 4 end                          -- hướng giao diện, không phải hướng cầm máy
  local vpn = device.is_vpn_on function device.is_vpn_on() if vpn() then return true, 'Connected' end return false end                        -- UNVERIFIED: chữ mô tả; iOS chỉ cho thấy đường hầm đang hoạt động
  local flash = device.flash
  function device.flash_on() local ok, e = flash(true) if ok then return true end return false, e end
  function device.flash_off() local ok, e = flash(false) if ok then return true end return false, e end
end
IS_TROLLSTORE_EDITION = P.trollstore == true XXT_IS_TROLLSTORE_EDITION = IS_TROLLSTORE_EDITION

-- ---------- sys / screen / môi trường ----------
get_elapsed_ms = get_elapsed_ms or P.elapsed                                                        -- không tính thời gian tạm dừng
jbroot = jbroot or function(p) return p end                                                         -- như bản TrollStore của XXTouch: trả nguyên đường dẫn
rootfs = rootfs or function(p) return p end
add(screen, 'unrotate_xy', function(x, y, orien)
  x, y, orien = tonumber(x), tonumber(y), math.tointeger(tonumber(orien))
  if not x or not y or not orien or orien < 0 or orien > 3 then error('screen.unrotate_xy: cần (x, y, hướng 0..3)', 2) end
  return P.unrotate(x, y, orien)
end)
add(sys, 'ctlbyname', P.sysctl)
do local list, busy = {}, false
  function register_atexit(name, callback)
    if type(name) ~= 'string' then error('register_atexit: đối số 1 phải là chuỗi', 2) end
    if callback ~= nil and type(callback) ~= 'function' then error('register_atexit: đối số 2 phải là hàm hoặc nil', 2) end
    local old = list[name] list[name] = callback return old
  end
  P.atexit(function() if busy then return end busy = true for name, fn in pairs(list) do local ok, e = pcall(fn) if not ok then sys.log('register_atexit "' .. name .. '": ' .. tostring(e)) end end end)
end

-- ---------- http / ftp ----------
do
  function P.escape_url(url)
    -- Chỉ giữ dấu % khi đi cùng hai chữ số hex.
    return (url:gsub("()([^%w%-_%.!~%*'%(%);/%?:@&=%+%$,#%[%]])", function(i, c)
      if c == '%' and url:sub(i+1, i+2):match('^%x%x$') then return c end
      return percent(c)
    end))
  end
  local function with_query(url, params)
    if not params then return url end
    local q = http.table_to_form_urlencoded(params)
    if q == '' then return url end
    local base, frag = url:match('^([^#]*)(.*)$')
    local sep = not base:find('?', 1, true) and '?' or (base:match('[?&]$') and '' or '&')
    return base .. sep .. q .. frag
  end
  local function payload(o, name)
    if o.multipart then
      local boundary, parts = 'Moc-' .. utils.gen_uuid(), {}
      for k, v in pairs(o.multipart) do
        local name = tostring(k):gsub('[\r\n"%z]', percent):gsub('\\', '\\\\')
        parts[#parts+1] = '--' .. boundary .. '\r\nContent-Disposition: form-data; name="' .. name .. '"\r\n\r\n' .. tostring(v) .. '\r\n'
      end
      parts[#parts+1] = '--' .. boundary .. '--\r\n'
      return table.concat(parts), 'multipart/form-data; boundary=' .. boundary
    elseif type(o.data) == 'table' then
      return http.table_to_form_urlencoded(o.data), 'application/x-www-form-urlencoded'
    elseif o.data ~= nil then
      return str(o.data, 4, 'http')
    elseif o.json ~= nil then
      local text, e = json.encode(o.json) if not text then return nil, e end return text, 'application/json'
    elseif o.upload_file then
      local data = file.read(o.upload_file) if not data then error(("bad argument #1 to field '%s' (field `upload_file` must be a valid file path)"):format(name), 0) end
      return data, 'application/octet-stream'
    end
    return ''
  end
  local function prepare(method, o, has_body, raw)                                                -- url, headers, body
    local url = with_query(str(o.url, 1, 'http'), o.params)
    local headers, body, mime = {}, nil, nil
    if has_body then
      body, mime = payload(o, method:lower())
      if not body then return nil, mime or 'http: không đọc được tệp' end
    end
    for k,v in pairs(o.headers or {}) do
      if tostring(k):lower() ~= 'content-type' then headers[k] = v
      elseif not o.multipart then headers[k], mime = v, nil end
    end
    if mime then headers['Content-Type'] = mime end
    return raw and url or P.escape_url(url), headers, body
  end
  P.http_prepare = prepare
  local function send(method, o, has_body, raw)
    local url, headers, body = prepare(method, o, has_body, raw) if not url then return nil, headers end
    local progress = o.progress
    local job <close>, err = P.http(method, url, headers, body, o.timeout or 10,
      method ~= 'HEAD' and o.download_file or nil, progress and (o.progress_interval_ms or 0) or nil)
    if not job then return nil, err end
    while not job:done() do
      if progress then
        local sent, total, received, expected = job:event()
        if sent then
          progress{count_of_bytes_sent=sent, count_of_bytes_expected_to_send=total,
                   count_of_bytes_received=received, count_of_bytes_expected_to_receive=expected}
          job:ack(false)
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
  function P.url_error(e, url)                                                                    -- the description of an NSError, as the original returns it
    local what, no = tostring(e):match('^http: (.*) %[(%-%d+)%]$') if tostring(e):find('url không hợp lệ', 1, true) then what, no = 'unsupported URL', '-1002' end if not no then return e end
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
      if type(url) == 'userdata' and P.http_session then return P.http_session(method, url, timeout, headers, data, raw) end
      if type(url) ~= 'string' and type(url) ~= 'table' then error(("bad argument #1(session) to 'http.%s' (http_session_object expected, got %s)"):format(name, type(url)), 2) end
      if type(url) == 'table' and type(url.url) ~= 'string' then error(("bad argument #1 to field '%s' (field `url` must be a string)"):format(name), 2) end
      local o = url
      if type(url) ~= 'table' then
        if type(timeout) == 'table' and (not has_body or method == 'DELETE') then
          return send(method, {url=url, headers=timeout, timeout=headers or 30}, false, true)
        elseif type(timeout) == 'string' and (method == 'POST' or method == 'PUT') then
          return send(method, {url=url, headers=headers, data=timeout, timeout=data or 30}, true, true)
        end
        if not has_body then raw = data end
        o = {url=url, timeout=limited(timeout, name), headers=headers, data=data}
      end
      if o.timeout and tonumber(o.timeout) and tonumber(o.timeout) <= 0 then return -1, nil, nil end
      local body, code, h = send(method, o, has_body, raw)
      if not body then
        if tostring(code):find('hết thời gian chờ', 1, true) then return -1, nil, nil end
        return -1, '', P.url_error(code, o.url)
      end
      return code, P.header_json(h), method == 'HEAD' and '' or body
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
  local job <close>, err = P.http('GET', P.escape_url(str(url, 1, 'http.download')), headers, nil,
    timeout or 10, str(path, 2, 'http.download'), callback and 0 or nil, true, resume, chunk)
  if not job then return false, err end
  local function info(total, start, count, speed)
    return {resource_size=total, start_pos=start, size_download=count, speed_download=speed}
  end
  while not job:done() do
    if callback then
      local total, start, count, speed = job:event()
      if total then job:ack(callback(info(total, start, count, speed)) == true) end
    end
    sys.msleep(4)
  end
  local total, start, count, speed = P.http_result(job)
  if not total then                                                                               -- the wording of the original (libcurl)
    local no = tostring(start):match('%[(%-%d+)%]$') local t = { ['-1004'] = "Couldn't connect to server", ['-1003'] = "Couldn't resolve host name", ['-1001'] = 'Timeout was reached', ['-1005'] = 'Transferred a partial file', ['-1002'] = 'Unsupported protocol' }
    return false, t[no] or start
  end
  return true, info(total, start, count, speed)
end

add(http, 'table_to_form_urlencoded', function(t)
  if type(t) ~= 'table' then return nil end
  local out = {}
  local function enc(v) if type(v) == 'boolean' then v = v and '1' or '0' end return (tostring(v):gsub('[^%w%-_%.~]', function(c) return ('%%%02X'):format(c:byte()) end)) end
  local function put(key, v, depth)
    if type(v) ~= 'table' then out[#out + 1] = enc(key) .. '=' .. enc(v) return end
    if depth > 32 then error('http.table_to_form_urlencoded: lồng quá sâu', 3) end
    -- Integer keys 1..n are renumbered from 0 as in the docs (holes keep their index); every other key is sent too.
    local nums, ks, by = {}, {}, {} for k, x in pairs(v) do if math.type(k) == 'integer' and k >= 1 then nums[#nums + 1] = k else k = tostring(k) ks[#ks + 1] = k by[k] = x end end
    table.sort(nums) table.sort(ks)
    for _, i in ipairs(nums) do put(('%s[%d]'):format(key, i - 1), v[i], depth + 1) end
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
  if type(url) ~= 'string' or type(cmd) ~= 'string' or cmd == '' or cmd:find('[\r\n%z]') then return nil, 'ftp.cmd: URL hoặc lệnh không hợp lệ' end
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
local function openstep_write(v)
  local out = {}
  local function text(s)
    if s ~= '' and not s:find('[^%w_%.%-/]') and not s:find('//', 1, true) then return s end
    if not utf8.len(s) then return '<' .. s:gsub('.', function(c) return ('%02x'):format(c:byte()) end) .. '>' end                -- không phải văn bản: dữ liệu
    return '"' .. s:gsub('[\\"]', '\\%0'):gsub('\n', '\\n'):gsub('\t', '\\t'):gsub('\r', '\\r') .. '"'
  end
  local function put(x, ind, depth)
    if depth > 128 then error('lồng quá sâu', 0) end
    if type(x) ~= 'table' then out[#out + 1] = text(type(x) == 'boolean' and (x and '1' or '0') or tostring(x)) return end
    if plist.wrap_tag(x) == 'data' then out[#out + 1] = '<' .. utils.hex_encode(x.val) .. '>' return end                              -- UNVERIFIED: ngày và UID không có trong OpenStep, ghi thành chuỗi
    if plist.is_wrapped(x) then return put(tostring(x.val), ind, depth) end
    local pad2 = ind .. '    '
    local n, m = 0, 0 for k in next, x do if math.type(k) == 'integer' then n = n + 1 elseif type(k) == 'string' then m = m + 1 else error('khoá phải là chuỗi', 0) end end
    if n > 0 and m > 0 then error('bảng trộn mảng và từ điển', 0) end for i = 1, n do if rawget(x, i) == nil then error('mảng thưa', 0) end end                                    -- từ chối như bản XML và nhị phân, không bỏ sót mục nào
    if n > 0 or (next(x) == nil and getmetatable(x) == plist.array_mt) then out[#out + 1] = '(\n' for i = 1, n do out[#out + 1] = pad2 put(rawget(x, i), pad2, depth + 1) out[#out + 1] = ',\n' end out[#out + 1] = ind .. ')' return end
    local ks = {} for k in next, x do ks[#ks + 1] = k end table.sort(ks)
    out[#out + 1] = '{\n' for _, k in ipairs(ks) do out[#out + 1] = pad2 .. text(k) .. ' = ' put(rawget(x, k), pad2, depth + 1) out[#out + 1] = ';\n' end out[#out + 1] = ind .. '}'
  end
  put(v, '', 1) return table.concat(out) .. '\n'
end
local function known(s) return s:sub(1, 8) == 'bplist00' or s:match('^%s*<[%?!%a]') or s:match('^\xEF\xBB\xBF%s*<[%?!%a]') end
-- Như tài liệu: kiểu không thông dụng (ngày, dữ liệu nhị phân, UID) bị bỏ qua khi đọc thành bảng; plist.data_convert thì giữ đủ.
local function plain(v)
  if type(v) ~= 'table' then return v end if plist.is_wrapped(v) then return nil end
  if #v > 0 or getmetatable(v) == plist.array_mt then local o = {} for i = 1, #v do local x = plain(v[i]) if x ~= nil then o[#o + 1] = x end end return setmetatable(o, plist.array_mt) end       -- mảng rỗng vẫn là mảng khi ghi lại
  local o = {} for k, x in pairs(v) do o[k] = plain(x) end return o
end
local function plist_read(s, typed)
  if type(s) ~= 'string' then return nil end
  local ok, v local bare = string.strip_utf8_bom(s) if known(s) then ok, v = pcall(plist.decode, bare, { typed = true }) else ok, v = pcall(openstep_read, bare) end
  if not ok then return nil end if typed then return v end return plain(v)
end
local function plist_format(f, fn) f = f == nil and 'xml' or type(f) == 'string' and f:lower() if f ~= 'xml' and f ~= 'binary' and f ~= 'openstep' then error(fn .. ': định dạng phải là "XML", "binary" hoặc "openstep"', 3) end return f end
local function plist_write(v, f)
  local ok, s
  if f == 'xml' then ok, s = pcall(plist.encode, v) elseif f == 'binary' then ok, s = pcall(plist.encode_binary, v) else ok, s = pcall(openstep_write, v) end
  if ok and type(s) == 'string' then return s end return nil
end
add(plist, 'load', function(s) local v = plist_read(s) if type(v) == 'table' then return v end return nil end)
function plist.read(p, opts)                                                            -- mọi dạng: XML, nhị phân, OpenStep; { typed = true }: giữ kiểu ngày/dữ liệu (phần mở rộng)
  local s, e = file.read(str(p, 1, 'plist.read')) if not s then return nil, e end
  local v = plist_read(s, type(opts) == 'table' and opts.typed == true) if type(v) ~= 'table' then return nil, 'plist.read: không phải plist: ' .. p end return v
end
add(plist, 'dump', function(t, f) f = plist_format(f, 'plist.dump') if type(t) ~= 'table' then return nil end return plist_write(t, f) end)
add(plist, 'data_convert', function(s, f) f = plist_format(f, 'plist.data_convert') local v = plist_read(s, true) if v == nil then return nil end return plist_write(v, f) end)

-- ---------- utils: ngày giờ ----------
local DAY, MON = { 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat' }, { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local function days(y, m, d) if m <= 2 then y = y - 1 end local era = y // 400 local yoe = y - era * 400 local doy = (153 * (m > 2 and m - 3 or m + 9) + 2) // 5 + d - 1 return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468 end
local function civil(z) z = z + 719468 local era = z // 146097 local doe = z - era * 146097 local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
  local doy = doe - (365 * yoe + yoe // 4 - yoe // 100) local mp = (5 * doy + 2) // 153 local m = mp < 10 and mp + 3 or mp - 9 return yoe + era * 400 + (m <= 2 and 1 or 0), m, doy - (153 * mp + 2) // 5 + 1 end
local LAST = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function epoch(y, mo, d, h, mi, s, off)
  if mo < 1 or mo > 12 or d < 1 or d > LAST[mo] or h > 23 or mi > 59 or s >= 61 then return nil end
  if mo == 2 and d == 29 and not (y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)) then return nil end
  return days(y, mo, d) * 86400.0 + h * 3600 + mi * 60 + s - (off or 0)
end
local ZONE = { GMT = 0, UT = 0, UTC = 0, Z = 0, EST = -5, EDT = -4, CST = -6, CDT = -5, MST = -7, MDT = -6, PST = -8, PDT = -7 }
local function offset(z) local sg, h, m = z:match('^([%+%-])(%d%d):?(%d%d)$') if sg then if tonumber(h) > 23 or tonumber(m) > 59 then return nil end return (sg == '-' and -1 or 1) * (h * 3600 + m * 60) end return ZONE[z:upper()] and ZONE[z:upper()] * 3600 end
add(utils, 'date_from_rfc1123', function(s)
  local d, mon, y, h, mi, sec, z = str(s, 1, 'utils.date_from_rfc1123'):match('^%s*%a*,?%s*(%d%d?)%s+(%a%a%a)%s+(%d%d%d%d)%s+(%d%d):(%d%d):?(%d*)%s*(%S*)%s*$')
  local m for i, n in ipairs(MON) do if mon and mon:lower() == n:lower() then m = i end end
  local off = z and (z == '' and 0 or offset(z)) if not m or not off then return nil end
  return epoch(math.tointeger(y), m, math.tointeger(d), tonumber(h), tonumber(mi), tonumber(sec) or 0, off)
end)
add(utils, 'date_from_rfc3339', function(s)
  local y, mo, d, h, mi, sec, z = str(s, 1, 'utils.date_from_rfc3339'):match('^%s*(%d%d%d%d)%-(%d%d)%-(%d%d)[Tt ](%d%d):(%d%d):(%d%d%.?%d*)%s*(%S+)%s*$')
  local off = z and offset(z) if not off then return nil end
  return epoch(math.tointeger(y), tonumber(mo), tonumber(d), tonumber(h), tonumber(mi), tonumber(sec), off)
end)
local function fields(t, fn)
  t = tonumber(t) if not t or t ~= t or t < -62135596800 or t > 253402300799 then error(fn .. ': dấu thời gian không hợp lệ (năm 1–9999)', 3) end
  local ms = math.floor(t * 1000 + 0.5) local sec = ms // 1000 local z = sec // 86400 local r = sec - z * 86400 local y, m, d = civil(z)
  return y, m, d, r // 3600, r // 60 % 60, r % 60, ms - sec * 1000, (z + 4) % 7 + 1
end
add(utils, 'date_to_rfc1123', function(t) local y, m, d, h, mi, s, _, w = fields(t, 'utils.date_to_rfc1123') return ('%s, %02d %s %04d %02d:%02d:%02d GMT'):format(DAY[w], d, MON[m], y, h, mi, s) end)
add(utils, 'date_to_rfc3339', function(t) local y, m, d, h, mi, s, ms = fields(t, 'utils.date_to_rfc3339') return ('%04d-%02d-%02dT%02d:%02d:%02d.%03dZ'):format(y, m, d, h, mi, s, ms) end)
-- Mẫu Unicode TR35 (yyyy-MM-dd…), múi giờ và ngôn ngữ: DateFormatter của hệ thống (iOS/DateHost.swift).
local function dateopts(o, fn) if o == nil then return '', '' end if type(o) ~= 'table' then error(fn .. ': tuỳ chọn phải là bảng', 3) end return tostring(o.tz or ''), tostring(o.locale or '') end
add(utils, 'date_to_format', function(f, t, o) local fn = 'utils.date_to_format' local tz, lo = dateopts(o, fn) t = tonumber(t) if not t or t ~= t or math.abs(t) == math.huge then error(fn .. ': đối số 2 phải là số', 2) end return P.date(0, str(f, 1, fn), '', t, tz, lo) end)
add(utils, 'date_from_format', function(f, s, o) local fn = 'utils.date_from_format' local tz, lo = dateopts(o, fn) return P.date(1, str(f, 1, fn), str(s, 2, fn), 0, tz, lo) end)

-- ---------- utils: mã một lần (RFC 4226 / RFC 6238) ----------
local B32 = {} for i = 1, 32 do B32[('ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'):byte(i)] = i - 1 end
local function base32(s)
  s = s:upper():gsub('[%s%-]', ''):gsub('=+$', '') local acc, n, out = 0, 0, {}
  for i = 1, #s do local v = B32[s:byte(i)] if not v then return nil end acc = ((acc << 5) | v) & 0xFFFFFFFF n = n + 5 if n >= 8 then n = n - 8 out[#out + 1] = string.char(acc >> n & 0xFF) end end
  return #out > 0 and table.concat(out) or nil
end
local function otp(url, secret, kind)
  if type(url) ~= 'string' then return nil, 'thiếu liên kết otpauth://' .. kind .. '/…' end
  local q = {} local k = url:match('^otpauth://(%a+)/') if not k or k:lower() ~= kind then return nil, 'liên kết phải là otpauth://' .. kind .. '/…' end
  for a, b in (url:match('%?(.*)$') or ''):gmatch('([^&=]+)=([^&]*)') do q[string.decode_uri_component(a):lower()] = string.decode_uri_component(b) end
  if secret ~= nil and type(secret) ~= 'string' then return nil, 'khoá phải là chuỗi Base32' end
  local key = base32(secret or q.secret or '') if not key then return nil, 'khoá Base32 không hợp lệ' end
  local digits, algo = math.tointeger(tonumber(q.digits or 6)), (q.algorithm or 'SHA1'):lower()
  if not digits or digits < 1 or digits > 10 then return nil, 'digits không hợp lệ' end
  if algo ~= 'sha1' and algo ~= 'sha256' and algo ~= 'sha512' then return nil, 'algorithm không hỗ trợ: ' .. algo end
  return key, digits, algo, q
end
local function code(key, digits, algo, counter)
  local h = crypto.hmac(algo, key, string.pack('>I8', counter), true) local at = (h:byte(-1) & 15) + 1
  return ('%0' .. digits .. 'd'):format((string.unpack('>I4', h, at) & 0x7FFFFFFF) % math.tointeger(10 ^ digits))
end
add(utils, 'totp_next', function(t, url, secret)
  local key, digits, algo, q = otp(url, secret, 'totp') if not key then return nil, digits end
  local period = math.tointeger(tonumber(q.period or 30)) if not period or period < 1 then return nil, 'period không hợp lệ' end
  t = tonumber(t) if not t or t ~= t then return nil, 'dấu thời gian không hợp lệ' end if t == -1 then t = os.time() end if t < 0 then return nil, 'dấu thời gian không hợp lệ' end
  return code(key, digits, algo, math.floor(t) // period)
end)
add(utils, 'hotp_counter', function(counter, url, secret)
  local c = math.tointeger(tonumber(counter)) if not c or c < 0 then return nil, 'bộ đếm phải là số nguyên ≥ 0' end
  local key, digits, algo = otp(url, secret, 'hotp') if not key then return nil, digits end
  return code(key, digits, algo, c)
end)
do local used = {}                                                                                  -- UNVERIFIED: tài liệu không nói bộ đếm giữ ở đâu. Ở đây: bắt đầu từ `counter` trong liên kết (0 nếu thiếu), tăng mỗi lần gọi trong cùng lần chạy
  add(utils, 'hotp_next', function(url, secret)
    local key, digits, algo, q = otp(url, secret, 'hotp') if not key then return nil, digits end
    local id = url .. '\0' .. (secret or '') local c = used[id] or math.tointeger(tonumber(q.counter or 0)) if not c or c < 0 then return nil, 'counter không hợp lệ' end
    used[id] = c + 1 return code(key, digits, algo, c)
  end)
end

-- ---------- pasteboard ----------
add(pasteboard, 'clear', function()
  local raw, err = P.pasteboard('clear', '') if not raw then return nil, err end
  local out = json.decode(raw) or {} for _, it in ipairs(out) do it.data = utils.base64_decode(it.data or '') end return out
end)
add(pasteboard, 'write_items', function(items, opts)
  if type(items) ~= 'table' then error('pasteboard.write_items: cần bảng', 2) end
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

function image.oper_merge(paths, dest, direction, quality)
  local function bad(i, want, v) error(("bad argument #%d to 'image.oper_merge' (%s expected, got %s)"):format(i, want, image.is(v) and 'image_object' or v == nil and 'no value' or type(v)), 3) end
  if type(paths) ~= 'table' then bad(1, 'table', paths) end if type(dest) ~= 'string' then bad(2, 'string', dest) end
  if #paths == 0 or (direction ~= 0 and direction ~= 1) then return 1 end
  quality = quality or 1
  if type(quality) ~= 'number' or not (quality >= 0 and quality <= 1) then return 1 end
  local parts, w, h = {}, 0, 0
  for i, path in ipairs(paths) do
    if type(path) ~= 'string' then return 1 end
    local pic = image.load_file(resource(path))
    if not pic then return 4 end                                            -- what the original answered for a missing file
    parts[i] = pic
    local x, y = pic:size()
    if direction == 0 then w, h = w + x, math.max(h, y) else w, h = math.max(w, x), h + y end
  end
  local canvas = image.new(w, h)
  if not canvas then return 2 end
  local x, y = 0, 0
  for _, pic in ipairs(parts) do
    canvas:draw_image(pic, x, y)
    if direction == 0 then x = x + pic:width() else y = y + pic:height() end
    pic:destroy()
  end
  local path, ok = resource(dest)
  if path:lower():match('%.jpe?g$') then ok = canvas:save_to_jpeg_file(path, quality)
  elseif path:lower():match('%.png$') then ok = canvas:save_to_png_file(path) end
  canvas:destroy()
  return ok and 0 or 3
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
im('save_to_jpeg_file', function(self, p, q) local d, err = self:jpeg_data(q) if not d then return false, err end if file.writes(str(p, 1, 'save_to_jpeg_file'), d) then return true end return false, 'không ghi được tệp' end)
im('save_to_album', P.img_album)
im('qr_decode', P.img_qr)
local loggedOCR = false
function image.vision_supported_recognition_languages() local s = P.ocr_languages() if not s then return nil, 'image.vision_supported_recognition_languages: chỉ có trên iOS (Vision)' end return json.decode(s) end
local function keep(s, only) local set = {} for _, c in utf8.codes(only) do set[c] = true end return (s:gsub(utf8.charpattern, function(c) local ok, v = pcall(utf8.codepoint, c) if not (ok and set[v]) then return '' end end)) end
im('ocr_text', function(self, options, bin)
  local lang, only = options
  if type(options) == 'table' then
    if not loggedOCR and (options.engine == 'paddle' or options.engine == 'tesseract') then
      sys.log('ocr_text: dùng Apple Vision thay cho ' .. options.engine)
      loggedOCR = true
    end
    lang = options.lang only = options.white_list
    if only ~= nil then only = str(only, 2, 'ocr_text') if not utf8.len(only) then error('ocr_text: white_list không phải UTF-8 hợp lệ', 2) end if only == '' then only = nil end end
  end
  if type(lang) == 'table' then lang = table.concat(lang, ',') end
  local one = self
  if bin ~= nil then
    local err
    one, err = self:copy()
    if not one then return nil, err end
    if type(bin) == 'number' then one:cv_binaryzation(bin) else one:binaryzation(bin) end
  end
  local ok, rows = pcall(vocr.ocr_obj, one, 1, lang)
  if not ok then
    if P.vision then return nil, rows end
    local success, text = pcall(vocr.ocr_image, one)
    if not success then return nil, text end
    text = only and keep(text, only .. '\n') or text return text, { text = text }
  end
  if only then                                                              -- Vision takes no character list: filter the result, drop rows left empty
    local left = {} for _, row in ipairs(rows) do row.text = keep(row.text, only) if row.text ~= '' then left[#left + 1] = row end end rows = left
  end
  local lines = {}
  for i, row in ipairs(rows) do lines[i] = row.text end
  rows.text = table.concat(lines, '\n') return rows.text, rows                     -- the details carry the whole text as well, as in the original
end)
function screen.ocr_text(l, t, r, b, options, bin)
  if type(l) == 'table' then options, bin, l, t, r, b = t, r, table.unpack(l) end
  local frame
  if l == nil or (l == 0 and t == 0 and r == 0 and b == 0) then
    frame, l, t = screen.image(), 0, 0
  else
    local w, h = P.view_size()
    l, t, r, b = math.max(0, l), math.max(0, t), math.min(w - 1, r), math.min(h - 1, b)
    if r < l or b < t then return nil, 'screen.ocr_text: vùng rỗng' end
    frame = screen.image(l, t, r, b)
  end
  local text, rows = frame:ocr_text(options, bin)
  frame:destroy()
  if text then for _, row in ipairs(rows) do row.x, row.y = row.x + l, row.y + t end end
  return text, rows
end
im('cv_binaryzation', P.img_binary)
im('cv_resize', function(self, w, h) local n, err = self:resize_copy(w, h) if not n then return nil, err end return P.img_take(self, n) end)
im('cv_find_image', function(self, small)
  if image.is(small) and P.img_flat(small) then                                                         -- mẫu một màu: tương quan không phân biệt được gì (OpenCV cho mọi chỗ 100%), so bằng sai khác màu
    local w, h = small:size() local x, y, s = cv.match_template(self, small, 'sqdiff') if not x then return nil, y end return x - 1, y - 1, math.max(0, 1 - math.sqrt(math.max(0, s) / (3 * w * h)) / 255) * 100
  end
  local x, y, s = cv.match_template(self, small) if not x then return nil, y end return x - 1, y - 1, s and math.max(0, s) * 100 end)      -- cv.* đếm từ 1, tài liệu dùng toạ độ từ 0
-- Rút gọn đường gấp khúc (Douglas–Peucker); sai số = phần trăm chu vi, như approx_epsilon của tài liệu.
local function simplify(pts, percentage)
  local n = #pts if n < 4 then return pts end
  local per = 0 for i = 1, n do local a, b = pts[i], pts[i % n + 1] per = per + math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
  local eps, keep = per * percentage / 100, {}
  local far, best = 1, -1 for i = 2, n do local d = (pts[i].x - pts[1].x) ^ 2 + (pts[i].y - pts[1].y) ^ 2 if d > best then far, best = i, d end end
  keep[1], keep[far] = true, true
  local stack = { { 1, far }, { far, n + 1 } }
  while #stack > 0 do
    local s = table.remove(stack) local a, b = pts[s[1]], pts[(s[2] - 1) % n + 1] local dx, dy = b.x - a.x, b.y - a.y local len = math.sqrt(dx * dx + dy * dy) local at, m = nil, eps
    for i = s[1] + 1, s[2] - 1 do local p = pts[i] local d = len == 0 and math.sqrt((p.x - a.x) ^ 2 + (p.y - a.y) ^ 2) or math.abs(dy * (p.x - a.x) - dx * (p.y - a.y)) / len if d > m then at, m = i, d end end
    if at then keep[at] = true stack[#stack + 1] = { s[1], at } stack[#stack + 1] = { at, s[2] } end
  end
  local out = {} for i = 1, n do if keep[i] then out[#out + 1] = pts[i] end end return out
end
local function area(p) local a = 0 for i = 1, #p do local b = p[i % #p + 1] a = a + p[i].x * b.y - b.x * p[i].y end return math.abs(a) / 2 end
local function opt(o, k, d) local v = type(o) == 'table' and o[k] if v == nil or v == false then return d end v = tonumber(v) if not v or v ~= v then error('tuỳ chọn ' .. k .. ' phải là số', 3) end return v end
local function outline(self, shapes)                                                                -- ảnh minh hoạ: nền đen, đường viền trắng
  local w, h = self:size() local v, err = image.new(w, h) if not v then return nil, err end v:replace_color(0, 0xFF000000)                 -- opaque background so the white outline is visible on a light dialog
  for _, s in ipairs(shapes) do for i = 1, #s do local a, b = s[i], s[i % #s + 1] local n = math.max(math.abs(a.x - b.x), math.abs(a.y - b.y), 1)
    for t = 0, n do local x, y = math.floor(a.x + (b.x - a.x) * t / n + 0.5), math.floor(a.y + (b.y - a.y) * t / n + 0.5) if x >= 0 and y >= 0 and x < w and y < h then v:set_color(x, y, 0xFFFFFF) end end end end
  return v
end
local function shapes_of(edges, o, thin) local list, err = cv.find_contours(edges, 'external', 'simple') if not list then return nil, err end
  local out, e = {}, opt(o, 'approx_epsilon', 2)
  for _, c in ipairs(list) do local pts = {} for i, p in ipairs(c) do pts[i] = { x = p[1] - 1, y = p[2] - 1 } end pts = simplify(pts, e) if #pts >= 3 or thin then out[#out + 1] = pts end end                     -- thin: giữ cả vùng một điểm hoặc một đường thẳng
  return out
end
local function edges_of(self, o)
  local b = opt(o, 'blur_size', 3) if math.tointeger(b) == nil or b < 1 or b % 2 == 0 then error('blur_size phải là số lẻ dương', 3) end
  local src, err = self, nil if b > 1 then src, err = cv.gaussian_blur(self, math.tointeger(b)) if not src then return nil, err end end
  local e, why = cv.canny(src, opt(o, 'canny_threshold1', 100), opt(o, 'canny_threshold2', 200)) if not e then return nil, why end
  if type(o) == 'table' and o.closed then e, why = cv.dilate(e, 3) if not e then return nil, why end end                                  -- nối các khe hở nhỏ của đường viền
  return e
end
im('cv_to_shapes', function(self, o) local e, err = edges_of(self, o) if not e then return nil, err end local s, why = shapes_of(e, o) if not s then return nil, why end if type(o) == 'table' and o.should_visualize then return s, outline(self, s) end return s end)
im('cv_compare_image', function(self, other, o)
  if not image.is(other) then error('cv_compare_image: đối số 1 phải là ảnh', 2) end
  local w, h = self:size() local w2, h2 = other:size() if w ~= w2 or h ~= h2 then return nil, 'cv_compare_image: hai ảnh phải cùng kích thước' end
  local m = P.img_differ(self, other, 16)                                                            -- UNVERIFIED: threshold is not documented; compared per channel so single-channel differences count
  local s, why = shapes_of(m, o, true) if not s then return nil, why end
  if type(o) == 'table' and o.should_visualize then return s, outline(self, s) end return s
end)
im('cv_find_shapes', function(self, shapes, o)
  if type(shapes) ~= 'table' then error('cv_find_shapes: cần tập hình', 2) end if o ~= nil and type(o) ~= 'table' then error('cv_find_shapes: đối số 2 phải là bảng tuỳ chọn', 2) end
  for i, p in ipairs(shapes) do if type(p) ~= 'table' then error(('cv_find_shapes: hình %d phải là mảng đỉnh'):format(i), 2) end for k, q in ipairs(p) do if type(q) ~= 'table' or type(q.x) ~= 'number' or type(q.y) ~= 'number' or q.x - q.x ~= 0 or q.y - q.y ~= 0 then error(('cv_find_shapes: đỉnh %d của hình %d phải có x, y'):format(k, i), 2) end end end
  local found, err = self:cv_to_shapes(o and { closed = o.closed, blur_size = o.blur_size, canny_threshold1 = o.canny_threshold1, canny_threshold2 = o.canny_threshold2, approx_epsilon = o.approx_epsilon }) if not found then return nil, err end
  local lo, hi, lim = opt(o, 'min_area', -1), opt(o, 'max_area', -1), opt(o, 'diff_threshold', 0.001)
  -- Khác biệt hình dạng: 7 bất biến Hu của đa giác, so theo cv::matchShapes.
  local function hu(p)
    local m = {} local function at(i, j) return m[i * 4 + j] or 0 end
    local x0, y0, a = 0, 0, 0 for i = 1, #p do local q = p[i % #p + 1] local c = p[i].x * q.y - q.x * p[i].y a = a + c x0 = x0 + (p[i].x + q.x) * c y0 = y0 + (p[i].y + q.y) * c end
    if a == 0 then return nil end x0, y0 = x0 / (3 * a), y0 / (3 * a) local area2 = math.abs(a) / 2
    -- tích phân bậc ba trên từng tam giác (tâm, i, i+1): điểm Gauss + công thức bậc 3
    local W = { { 1 / 3, 1 / 3, -27 / 48 }, { 0.6, 0.2, 25 / 48 }, { 0.2, 0.6, 25 / 48 }, { 0.2, 0.2, 25 / 48 } }
    for i = 1, #p do local q = p[i % #p + 1] local ax, ay, bx, by = p[i].x - x0, p[i].y - y0, q.x - x0, q.y - y0 local c = (ax * by - bx * ay) / 2 * (a < 0 and -1 or 1)
      for _, g in ipairs(W) do local x, y = ax * g[1] + bx * g[2], ay * g[1] + by * g[2] for u = 0, 3 do for v = 0, 3 - u do m[u * 4 + v] = (m[u * 4 + v] or 0) + c * g[3] * x ^ u * y ^ v end end end end
    local function n(i, j) return at(i, j) / area2 ^ (1 + (i + j) / 2) end
    local n20, n02, n11, n30, n03, n21, n12 = n(2, 0), n(0, 2), n(1, 1), n(3, 0), n(0, 3), n(2, 1), n(1, 2) local A, B = n30 + n12, n21 + n03
    return { n20 + n02, (n20 - n02) ^ 2 + 4 * n11 ^ 2, (n30 - 3 * n12) ^ 2 + (3 * n21 - n03) ^ 2, A ^ 2 + B ^ 2, (n30 - 3 * n12) * A * (A ^ 2 - 3 * B ^ 2) + (3 * n21 - n03) * B * (3 * A ^ 2 - B ^ 2), (n20 - n02) * (A ^ 2 - B ^ 2) + 4 * n11 * A * B, (3 * n21 - n03) * A * (A ^ 2 - 3 * B ^ 2) - (n30 - 3 * n12) * B * (3 * A ^ 2 - B ^ 2) }
  end
  local mode = opt(o, 'shape_match_mode', 1)
  if mode ~= 1 and mode ~= 2 and mode ~= 3 then error('shape_match_mode: cần 1, 2 hoặc 3', 2) end
  local function signed_log(x) return (x < 0 and -1 or 1) * math.log(math.abs(x), 10) end
  local function diff(a, b)
    local s = 0
    for i = 1, 7 do
      if math.abs(a[i]) > 1e-5 and math.abs(b[i]) > 1e-5 then
        local x, y = signed_log(a[i]), signed_log(b[i])
        if mode == 1 then s = s + math.abs(1 / x - 1 / y)
        elseif mode == 2 then s = s + math.abs(x - y)
        else s = math.max(s, math.abs((x - y) / x)) end
      end
    end
    return s
  end
  local out, targets, draw = {}, {}, {}
  for i, want in ipairs(shapes) do out[i], targets[i] = {}, hu(want) end
  for _, f in ipairs(found) do
    local a = area(f)
    if (lo < 0 or a >= lo) and (hi < 0 or a <= hi) then
      local h = hu(f)
      for i, group in ipairs(out) do
        if h and targets[i] then
          local d = diff(targets[i], h)
          if d <= lim then
            local match = { diff_score = d }
            for j, point in ipairs(f) do match[j] = { x = point.x, y = point.y } end
            group[#group + 1], draw[#draw + 1] = match, match
          end
        end
      end
    end
  end
  if type(o) == 'table' and o.should_visualize then return out, outline(self, draw) end
  return out
end)
-- UNVERIFIED: cách quy điểm của score_thresh; mọi detector đều dùng cùng một bộ đặc trưng (iOS/FeatureCore.h).
im('cv_detect_templates', function(self, o)
  if image.is(o) then o = { o } end if type(o) ~= 'table' or #o == 0 then error('cv_detect_templates: cần bảng ảnh mẫu', 2) end
  local d, t = opt(o, 'detector', 0), opt(o, 'score_thresh', 90) if d ~= 0 and d ~= 1 and d ~= 2 then error('cv_detect_templates: detector phải là 0, 1 hoặc 2', 2) end if t < 0 or t > 100 then error('cv_detect_templates: score_thresh phải trong 0..100', 2) end
  local list = {} for i = 1, #o do if not image.is(o[i]) then error('cv_detect_templates: phần tử ' .. i .. ' không phải ảnh', 2) end list[i] = o[i] end
  local out = {} for i, r in ipairs(P.img_features(self, list, t)) do local one = { index = r[1], confidence = r[2], angle = r[3] } for k = 1, 4 do one[k] = { x = r[2 + 2 * k], y = r[3 + 2 * k] } end out[i] = one end
  table.sort(out, function(a, b) return a.index < b.index end)
  if o.should_visualize then local v = self:copy() local line = outline(self, out) local w, h = self:size() for y = 0, h - 1 do for x = 0, w - 1 do if line:get_color(x, y) == 0xFFFFFF then v:set_color(x, y, 0xFF0000) end end end line:destroy() return out, v end
  return out
end)

-- ---------- coreml / onnxruntime (Lua/handbook/coreml.lua) ----------
-- Chỉ nạp khi script chạm tới: đỡ bộ nhớ và thời gian khởi động cho script không dùng.
do
  local json, msleep, load, regex, is_image, make, busy, ort = json, sys.msleep, P.coreml_load, P.regex, image.is, nil, false, nil
  coreml = {}
  local function ready(t)
    if make or busy then return end
    busy = true
    local ok, r = pcall(load, { module = t, json = json, msleep = msleep, is_image = is_image, ort_loaded = function() return ort ~= nil end,
      regex = function(p, s) local v, e = regex(p, s) if not v then return nil, e end return json.decode(v) end })
    busy = false
    if not ok then error(r, 0) end
    make = r setmetatable(t, nil)
  end
  local module = coreml
  setmetatable(module, { __index = function(_, k) ready(module) return rawget(module, k) end, __pairs = function() ready(module) return next, module, nil end })      -- copies made by table.deep_copy(_ENV) keep this metatable and still load through the original table
  package.preload['onnxruntime'] = function() ready(module) ort = make() return ort end
end

-- ---------- dialog / sys.alert / sys.input_box ----------
-- Hộp thoại chạy trên luồng của host; script chờ bằng sys.msleep nên tác vụ khác vẫn chạy, Dừng thì hộp thoại tự đóng.
local function ask(kind, spec, network)
  local req, e = json.encode(spec) if not req then return nil, e end
  local job <close>, why = P.dialog(kind, req, network) if not job then return nil, why end
  if not job:wait(20) then repeat sys.msleep(10) until job:done() end
  local raw, why2 = P.dialog_result(job) if not raw then return nil, why2 end
  local t = json.decode(raw, false) if type(t) ~= 'table' then return nil, 'hộp thoại: kết quả host không hợp lệ' end
  return t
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
  if type(timeout) == 'string' and title == nil then timeout, title = 0, timeout end              -- dạng cũ của XtouchPR: (nội dung, tiêu đề)
  timeout = seconds(timeout, 'sys.alert') local labels, map = three(b0, b1, b2)
  local res, e = box(title ~= nil and tostring(title) or nil, word(message), nil, labels, timeout) if not res then return nil, e end
  if res.timed_out then return 3 end return map[res.button]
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
  local got, choice = res.texts or {}, res.timed_out and 3 or map[res.button]                            -- UNVERIFIED: hết giờ trả chữ đang có và 3, như sys.alert
  if two then return got[1] or '', got[2] or '', choice end return got[1] or '', choice
end
do
  local DM = {} DM.__index = DM
  local function text(v) if v == nil then return '' end return tostring(v) end
  local function opts(t, api) if type(t) ~= 'table' then error(api .. ': danh sách lựa chọn phải là bảng', 3) end
    local o, seen = {}, {} for i, v in ipairs(t) do v = tostring(v) if seen[v] then error(api .. ': trùng lựa chọn "' .. v .. '"', 3) end seen[v] = true o[i] = v end if #o == 0 then error(api .. ': cần ít nhất 1 lựa chọn', 3) end return o end
  local function has(o, v) for _, x in ipairs(o) do if x == v then return true end end return false end
  local function finite(x) return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge end
  local function add(self, it) if #self._items >= 200 then error('dialog: tối đa 200 mục', 3) end
    if it.type ~= 'label' and it.type ~= 'image' then for _, o in ipairs(self._items) do
      if o.title == it.title and o.type ~= 'label' and o.type ~= 'image' then error('dialog: trùng tiêu đề mục "' .. it.title .. '" (tiêu đề là khoá giá trị)', 3) end end end
    self._items[#self._items + 1] = it return self end
  local function valued(it) return it.type ~= 'label' and it.type ~= 'image' end
  local function valid(it, v)
    if it.type == 'input' then return type(v) == 'string'
    elseif it.type == 'switch' then return type(v) == 'boolean'
    elseif it.type == 'picker' or it.type == 'radio' then return type(v) == 'string' and has(it.options, v)
    elseif it.type == 'range' then return finite(v) and v >= it.min and v <= it.max
    elseif it.type == 'checkbox' then if type(v) ~= 'table' then return false end
      for _, x in pairs(v) do if type(x) ~= 'string' or not has(it.options, x) then return false end end return true end
    return false end
  local function norm(it, v) if it.type == 'range' and math.type(v) == 'float' and v == math.floor(v) and math.abs(v) < 2^53 then return math.tointeger(v) end
    if it.type == 'checkbox' then local c = {} for _, x in ipairs(v) do c[#c + 1] = x end return c end return v end
  local function cfgfile(self, ext) if not self._cfg then return nil end return tostring(XXT_HOME_PATH) .. '/uicfg/' .. self._cfg .. (ext or '.xcfg') end
  local function stored(self) local p = cfgfile(self) if p and not file.exists(p) then p = cfgfile(self, '.json') end if not p or not file.exists(p) then return {} end      -- .json: tên cũ của XtouchPR
    local s = file.read(p) if type(s) ~= 'string' then return {} end local t = json.decode(s, false) return type(t) == 'table' and t or {} end
  local function current(self) local st, v = stored(self), {}
    for _, it in ipairs(self._items) do if valued(it) then local s, x = st[it.title], it.default
      if valid(it, s) then x = s end v[it.title] = norm(it, x) end end return v end
  function DM:config(name) name = text(name) if name == '' or #name > 128 or name:find('/', 1, true) or name:find('\\', 1, true) or name:find('\0', 1, true) or name:find('..', 1, true) then error('dialog:config: tên cấu hình không hợp lệ', 2) end self._cfg = name return self end
  function DM:timeout(sec) sec = tonumber(sec) if not finite(sec) or sec < 0 then error('dialog:timeout: số giây hữu hạn >= 0', 2) end self._timeout = sec return self end
  function DM:title(t) self._title = text(t) return self end
  function DM:add_label(t) return add(self, {type = 'label', text = text(t)}) end
  function DM:add_input(t, d) return add(self, {type = 'input', title = text(t), default = text(d)}) end
  function DM:add_image(img) local ok, png = pcall(function() return img:png_data() end)
    if not ok or type(png) ~= 'string' then error('dialog:add_image: cần object ảnh', 2) end
    if #png > 4 * 1024 * 1024 then error('dialog:add_image: ảnh PNG vượt 4 MiB', 2) end
    return add(self, {type = 'image', png = utils.base64_encode(png)}) end
  function DM:add_switch(t, d) return add(self, {type = 'switch', title = text(t), default = d and true or false}) end
  function DM:add_picker(t, o, d) o = opts(o, 'dialog:add_picker') d = d ~= nil and tostring(d) or o[1] if not has(o, d) then d = o[1] end
    return add(self, {type = 'picker', title = text(t), options = o, default = d}) end
  function DM:add_radio(t, o, d) o = opts(o, 'dialog:add_radio') d = d ~= nil and tostring(d) or o[1] if not has(o, d) then d = o[1] end
    return add(self, {type = 'radio', title = text(t), options = o, default = d}) end
  function DM:add_checkbox(t, o, d) o = opts(o, 'dialog:add_checkbox') local sel = {}
    if type(d) == 'table' then for _, v in ipairs(d) do if has(o, tostring(v)) then sel[#sel + 1] = tostring(v) end end
    elseif d ~= nil and has(o, tostring(d)) then sel[1] = tostring(d) end
    return add(self, {type = 'checkbox', title = text(t), options = o, default = sel}) end
  function DM:add_range(t, r, d) if type(r) ~= 'table' then error('dialog:add_range: cần {min, max[, bước]}', 2) end
    local lo, hi, st = tonumber(r[1]), tonumber(r[2]), tonumber(r[3] or 1)
    local span = (finite(lo) and finite(hi)) and ((hi + 0.0) - (lo + 0.0)) or nil
    if not (span and finite(span) and finite(st)) or lo > hi or span < 0 or st <= 0 or (span > 0 and (st > span or span / st > 1e6)) then
      error('dialog:add_range: khoảng/bước không hợp lệ (hữu hạn, min <= max, 0 < bước <= max-min, <= 1e6 nấc)', 2) end
    d = tonumber(d) if not finite(d) then d = lo end if d < lo then d = lo elseif d > hi then d = hi end
    return add(self, {type = 'range', title = text(t), min = lo, max = hi, step = st, default = d}) end
  function DM:load() return false, current(self) end                                            -- giá trị đầu luôn false, cho giống :show()
  function DM:show()
    local vals, items = current(self), {}
    for i, it in ipairs(self._items) do local c = {} for k, x in pairs(it) do c[k] = x end
      if valued(it) then c.default = vals[it.title] end
      if (it.type == 'checkbox') and #c.default == 0 then c.default = json.EMPTY_ARRAY end items[i] = c end
    if #items == 0 then items = json.EMPTY_ARRAY end
    local f = dialog.engine == 'webview' and self._frame or nil                                   -- như tài liệu: vị trí, kích thước, bo góc chỉ dùng với engine "webview"
    local res, e = ask('form', { title = self._title, timeout = self._timeout, items = items, frame = f and { x = f.x, y = f.y, width = f.width, height = f.height, radius = self._radius or f.radius } })
    if not res then return nil, e end
    local got, out = type(res.values) == 'table' and res.values or {}, {}
    for _, it in ipairs(self._items) do if valued(it) then local x, y = got[it.title], vals[it.title]
      if valid(it, x) then y = x end out[it.title] = norm(it, y) end end
    local confirmed = res.confirmed == true or (res.timed_out == true and self._submit == true)
    if confirmed and self._cfg then local dir = tostring(XXT_HOME_PATH) .. '/uicfg' local p = cfgfile(self)
      local ok1, e1 = file.mkdir(dir) local ok2, e2, ok3, e3
      if ok1 then local s, why = json.encode(out) if s then ok2, e2 = file.write(p .. '.tmp', s) else e2 = why end end
      if ok2 then ok3, e3 = file.move(p .. '.tmp', p, 'o') end
      if not ok3 then return confirmed, out, 'dialog:show: không lưu được cấu hình: ' .. tostring(e3 or e2 or e1) end end
    return confirmed, out end
  function DM:set_timeout(sec, submit) self:timeout(sec) self._submit = submit == true return self end
  DM.set_title, DM.set_config = DM.title, DM.config
  local function nums(name, ...) local t = table.pack(...) for i = 1, t.n do t[i] = tonumber(t[i]) if not finite(t[i]) then error(('dialog:%s: đối số %d phải là số'):format(name, i), 3) end end return table.unpack(t, 1, t.n) end
  function DM:set_frame(x, y, w, h) x, y, w, h = nums('set_frame', x, y, w, h) if w <= 0 or h <= 0 then error('dialog:set_frame: rộng và cao phải > 0', 2) end self._frame = { x = x, y = y, width = w, height = h, radius = 0 } return self end
  function DM:set_size(w, h) w, h = nums('set_size', w, h) if w <= 0 or h <= 0 then error('dialog:set_size: rộng và cao phải > 0', 2) end self._frame = { width = w, height = h, radius = 10 } return self end
  function DM:set_corner_radius(n) n = nums('set_corner_radius', n) if n < 0 then error('dialog:set_corner_radius: phải >= 0', 2) end self._radius = n return self end
  setmetatable(dialog, { __call = function(_, message, timeout)
    if message ~= nil and type(timeout) == 'table' then return sys.alert(message, timeout.timeout or 0, timeout.title, timeout.button) end      -- TouchSprite: dialog(text, { timeout =, title =, button = })
    if message ~= nil then return sys.alert(message, timeout) end                                  -- dialog('chữ', giây): hiện thông báo
    return setmetatable({ _items = {}, _title = '', _timeout = 0 }, DM)
  end })
end

-- ---------- pasteboard ----------
do
  local read, write, TEXT = pasteboard.read, pasteboard.write, { ['public.text'] = true, ['public.plain-text'] = true, ['public.utf8-plain-text'] = true }
  function pasteboard.write(data, kind_) if type(data) == 'table' then return pasteboard.write_items(data, kind_) end return write(str(data, 1, 'pasteboard.write'), kind_) end
  function pasteboard.read(uti)
    if uti ~= nil then local s = read(str(uti, 1, 'pasteboard.read')) if s == '' and TEXT[uti] then s = read('public.utf8-plain-text') if s == '' then s = clipboard.get() or '' end end return s end
    for _, t in ipairs { 'public.utf8-plain-text', 'public.url', 'public.png', 'public.jpeg', 'public.rtf', 'public.html' } do local s = read(t) if s ~= '' then return s end end
    return clipboard.get() or ''
  end
end

-- ---------- require ----------
-- Như tài liệu "bảo vệ script": trước khi nạp module, trả các hàm chuẩn về trạng thái ban đầu và đặt been_require = true.
do
  local saved = {}
  P.sealed(function() for _, n in ipairs { 'os', 'io', 'string', 'device', 'http', 'file', 'table' } do local t = {} for k, v in pairs(_G[n]) do if type(v) == 'function' then t[k] = v end end saved[n] = { _G[n], t } end end)      -- snapshot right before the script runs, when every function exists
  package._before(function() for n, e in next, saved do for k, v in next, e[2] do rawset(e[1], k, v) end rawset(_G, n, e[1]) end been_require = true end)
  package._before = nil
  package.loaded.json, package.loaded.plist = json, plist
end

-- ---------- utils: mã QR, danh bạ ----------
do
  local qr, remove_all = utils.qr_encode, utils.remove_all_contacts
  function utils.qr_encode(text, opts)
    if type(opts) == 'number' then return qr(text, opts) end                                              -- dạng cũ của XtouchPR: (nội dung, tỉ lệ)
    text, opts = str(text, 1, 'utils.qr_encode'), opts or {} if type(opts) ~= 'table' then error('utils.qr_encode: đối số 2 phải là bảng', 2) end
    local size = opts.size == nil and 320 or int(opts.size, 2, 'utils.qr_encode') if size < 21 or size > 4096 then error('utils.qr_encode: size phải trong 21..4096', 2) end
    return P.qr(text, size, (opts.fill_color or 0xff000000) & 0xffffffff, (opts.shadow_color or 0) & 0xffffffff)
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
  -- Chỉ quản lý VPN do XtouchPR tạo; iOS không cho xem hay đổi VPN của ứng dụng khác hoặc của hệ thống.
  local TEXT = { invalid = 'Không hợp lệ', disconnected = 'Chưa kết nối', connecting = 'Đang kết nối', connected = 'Đã kết nối', reasserting = 'Đang kết nối lại', disconnecting = 'Đang ngắt' }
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
      local pid = app.pid_for_bid(b) if pid and pid ~= 0 then kill(pid, 15) sys.msleep(500) if app.pid_for_bid(b) ~= 0 then local done_, e = app.close(b) if not done_ then ok, why = false, e end end end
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
    if pid == 0 then return nil end local t, e = call('sys_memory', { pid = pid }) if not t then return nil, e end return t.bytes and t.bytes / (1024 * 1024) end
  function app.uninstall(bid)
    bid = bid_of(bid, 'app.uninstall') if bid == app.bid() then return false, 'app.uninstall: không gỡ chính XtouchPR' end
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
  function device.turn_on_vpn() return vpnconf.connect() end function device.turn_off_vpn() return vpnconf.disconnect() end      -- VPN created by this app
end

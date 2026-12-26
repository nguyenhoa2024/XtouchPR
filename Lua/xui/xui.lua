-- xui.lua — module `xpp` (3 hàm) và `xui` (9 hàm) của XtouchPR. TỰ VIẾT theo tài liệu CÔNG KHAI của bản gốc:
--   https://xxtouch.app/docs/handbook/xpp/  https://xxtouch.app/docs/handbook/xui/  https://xxtouch.app/docs/XUI/  https://xxtouch.app/docs/XPP/
-- (đọc 2026-12-22; bảng đối chiếu: docs/XPP-XUI-SPEC.md). Nạp ở hai nơi: engine chạy script, và bộ dựng giao diện độc lập (moc_xui_document)
-- để ứng dụng mở trang cấu hình khi không có script nào chạy.
-- Tham số nạp `P`: read(path) swap(path,cũ,mới) isfile(path) plist{encode,decode} home bundle script langs host(op,arg)
local P = ...
-- Giữ bản riêng của hàm chuẩn: script ghi đè global (pcall, type…) không làm hỏng kho cấu hình dùng chung với ứng dụng.
local error, getmetatable, ipairs, load, next, pairs, pcall, setmetatable, tonumber, tostring, type =
  error, getmetatable, ipairs, load, next, pairs, pcall, setmetatable, tonumber, tostring, type
local math, table, utf8, _G = { floor = math.floor, huge = math.huge, max = math.max, min = math.min, tointeger = math.tointeger, type = math.type },
  { concat = table.concat, insert = table.insert, unpack = table.unpack }, { char = utf8.char, len = utf8.len }, _G
local decode, encode, null = P.plist.decode, P.plist.encode, P.json and P.json.null
local xpp, xui, I = {}, {}, {}      -- I: nội bộ (host/bộ dựng dùng)
local MAX_FILE = 1024 * 1024

-- ---------- đường dẫn trong gói ----------
-- Tên tương đối gói -> dạng chuẩn; nil nếu tuyệt đối, có "..", NUL hoặc rỗng (không ra khỏi gói).
local function inside(name)
  if type(name) ~= 'string' or name:sub(1, 1) == '/' or name:find('\0', 1, true) then return nil end
  local out = {}
  for part in name:gmatch('[^/]+') do
    if part == '..' then return nil end
    if part ~= '.' then out[#out + 1] = part end
  end
  if #out == 0 then return nil end
  return table.concat(out, '/')
end

-- "vi-VN" -> {"vi-VN", "vi_VN", "vi"}; thêm "en", "Base" ở cuối. Thứ tự ngôn ngữ ưu tiên của máy (P.langs, cách nhau dấu phẩy).
local function languages()
  local out, seen = {}, {}
  local function add(l) if l ~= '' and not seen[l] and not l:find('[/%.]') then seen[l] = true out[#out + 1] = l end end
  for l in tostring(P.langs or ''):gmatch('[^,%s]+') do
    add(l) add((l:gsub('-', '_')))
    local cut = l
    while cut:find('-') do cut = cut:gsub('%-[^-]*$', '') add(cut) end
  end
  add('en') add('Base')
  return out
end

-- Tài nguyên gói theo thứ tự tìm của Apple (NSBundle): bản chung trước, rồi <ngôn ngữ>.lproj theo ưu tiên của máy.
local function resource(name)
  local rel = P.bundle and inside(name)
  if not rel then return nil end
  local p = P.bundle .. '/' .. rel
  if P.isfile(p) then return p end
  for _, l in ipairs(languages()) do
    p = P.bundle .. '/' .. l .. '.lproj/' .. rel
    if P.isfile(p) then return p end
  end
  return nil
end

-- Môi trường nạp tệp mô tả (Info.lua, .xui): hàm thuần của Lua, không io/os/require/load.
local function base_env()
  local env = {}
  for _, k in ipairs { 'assert', 'error', 'ipairs', 'next', 'pairs', 'pcall', 'rawequal', 'rawget', 'rawlen', 'rawset', 'select', 'tonumber', 'tostring',
    'type', 'getmetatable', 'setmetatable', '_VERSION' } do env[k] = _G[k] end
  for _, k in ipairs { 'string', 'table', 'math', 'utf8' } do local t = {} for n, v in pairs(_G[k] or {}) do t[n] = v end env[k] = t end
  env._G = env
  return env
end

local function run_file(path, label, env)
  local src = P.read(path)
  if not src then return nil, label .. ': không đọc được tệp' end
  if #src > MAX_FILE then return nil, label .. ': tệp quá lớn (> 1 MiB)' end
  if src:sub(1, 1) == '\27' then return nil, label .. ': tệp đã biên dịch/mã hoá — không hỗ trợ' end
  src = src:gsub('^\239\187\191', '')
  local fn, err = load(src, '@' .. label, 't', env)
  if not fn and err:find('invalid escape', 1, true) and src:find('\\U%x%x%x%x') then fn, err = load((src:gsub('\\U(%x%x%x%x)', '\\u{%1}')), '@' .. label, 't', env) end      -- "\U4f60", as the example of the documentation writes a name
  if not fn then return nil, err end
  local ok, r = pcall(fn)
  if not ok then return nil, tostring(r) end
  if type(r) ~= 'table' then return nil, label .. ': phải trả về một bảng' end
  return r
end

-- Bản sao sâu, bỏ hàm/userdata; bảng lặp vòng hoặc quá sâu -> lỗi.
local function copy(v, depth, seen)
  local t = type(v)
  if null ~= nil and v == null then return nil end
  if t ~= 'table' then if t == 'function' or t == 'thread' or t == 'userdata' then return nil end return v end
  depth, seen = depth or 0, seen or {}
  if depth > 32 or seen[v] then error('bảng lồng quá sâu hoặc lặp vòng', 0) end
  seen[v] = true
  local o = {}
  for k, x in next, v do if type(k) == 'string' or type(k) == 'number' then o[k] = copy(x, depth + 1, seen) end end
  seen[v] = nil
  return o
end

-- ---------- xpp ----------
local info
function I.info()
  local env, a = base_env(), P.api or {}                          -- như môi trường nạp Info.lua của gốc: os.time/clock/date/difftime, device.type…
  env.os = P.clock
  env.device, env.screen = { type = a.device_type }, { size = a.screen_size }
  env.sys = { version = a.sys_version, xtversion = a.sys_xtversion, zeversion = a.sys_xtversion }
  env.json = { null = null }
  local raw, err = run_file(P.bundle .. '/Info.lua', 'Info.lua', env)
  if not raw then return nil, err end
  local ok, t = pcall(copy, raw)
  if not ok then return nil, 'Info.lua: ' .. tostring(t) end
  return t
end

-- xpp.info() -> bảng metadata của gói; {} khi script không chạy trong gói.
function xpp.info()
  if not P.bundle then return {} end
  if info == nil then info = I.info() or false end
  return info and copy(info) or {}
end

-- xpp.bundle_path() -> đường dẫn gói; ngoài gói -> đường dẫn script đang chạy ('' nếu chạy từ mã không có tệp).
function xpp.bundle_path() return P.bundle or P.script or '' end

-- xpp.resource_path(tên) -> đường dẫn tài nguyên (có bản địa hoá) | nil khi không có.
function xpp.resource_path(name)
  if type(name) ~= 'string' then error('xpp.resource_path: cần chuỗi tên tài nguyên', 2) end
  return resource(name)
end

-- ---------- kho cấu hình: uicfg/<phân vùng>.plist ----------
local function partition(d)
  if type(d) ~= 'string' or d == '' or #d > 200 or d:sub(1, 1) == '.' or d:find('[/%z\1-\31]') then return nil end
  return d
end
local function path_of(d) return P.home and (P.home .. '/uicfg/' .. d .. '.plist') or nil end

local TYPED = { typed = true }
-- Giá trị thường cho script: ngày -> chuỗi, dữ liệu -> byte. nil = chưa có / không đọc được.
local function read_part(d)
  local p = path_of(d)
  local s = p and P.read(p)
  if not s then return nil end
  local ok, t = pcall(decode, s)
  return ok and type(t) == 'table' and t or nil
end
-- Strings XML cannot hold (GS1 codes, odd pasted text): store as binary plist, readable by scripts and UI. One such key must not block the others.
local function pack(t)
  local ok, s = pcall(encode, t)
  if ok and type(s) == 'string' then return s end
  ok, s = pcall(P.plist.encode_binary, t)
  return ok and type(s) == 'string' and s or nil
end
-- Đọc–sửa–ghi KHÔNG giữ khoá trong lúc chạy Lua: chụp nguyên văn, sửa bản giải mã CÓ KIỂU (ngày, dữ liệu, mảng rỗng giữ nguyên loại), rồi thay tệp chỉ khi nội dung
-- vẫn là bản đã chụp. f(bảng) sửa tại chỗ, trả false nếu không cần ghi. Tệp có mà không đọc/giải mã được -> false, KHÔNG ghi đè. Trả: xong?, có ghi?
local function edit(d, f)
  local p = path_of(d)
  if not p then return false end
  for _ = 1, 200 do
    local raw, t = P.read(p), nil
    if raw then
      local ok, v = pcall(decode, raw, TYPED)
      if not ok or type(v) ~= 'table' then return false end
      t = v
    elseif P.isfile(p) then return false
    else t = {} end
    if f(t) == false then return true, false end
    local s = pack(t)
    if not s then return false end
    local done = P.swap(p, raw, s)
    if done then return true, true elseif done == nil then return false end
  end
  return false
end
local function changed(d) if P.host then P.host('changed', d) end end

local function need(d, fn) if type(d) ~= 'string' then error(fn .. ': phân vùng cấu hình phải là chuỗi', 3) end return partition(d) end
local function need_key(k, fn) if type(k) ~= 'string' or k == '' then error(fn .. ': khoá cấu hình phải là chuỗi khác rỗng', 3) end return k end

-- Values as the store of the original gives them back: text ends at a NUL, whole numbers are integers, a list with named fields becomes a table with text keys. Bytes that are no UTF-8 are kept as data.
local function stored(v, depth)
  local t = type(v) depth = depth or 0
  if t == 'number' then return math.tointeger(v) or v end
  if t == 'string' then v = v:match('^%Z*') if utf8.len(v) then return v end return P.plist.data and P.plist.data(v) or v end
  if t ~= 'table' or depth > 32 or getmetatable(v) ~= nil then return v end
  local n, all, o = #v, 0, {} for _ in next, v do all = all + 1 end if all == 0 then return v end
  for k, x in next, v do o[all ~= n and math.type(k) and tostring(k) or k] = stored(x, depth + 1) end return o
end

-- xui.get(phân vùng, khoá) -> giá trị | nil. Không lọc kiểu (gọi xui.setup trước nếu cần đúng kiểu).
function xui.get(d, k)
  local p = need(d, 'xui.get') need_key(k, 'xui.get')
  if not p then return nil end
  local t = read_part(p)
  if t == nil then return nil end
  return t[k]
end

-- xui.set(phân vùng, khoá, giá trị) -> boolean. nil = bỏ khoá. Giao diện đang mở cập nhật ngay.
function xui.set(d, k, v)
  local p = need(d, 'xui.set') need_key(k, 'xui.set')
  if not p then return false end
  local ok = edit(p, function(t) t[k] = stored(v) end)
  if ok then changed(p) end
  return ok
end

-- xui.read(phân vùng) -> bảng khoá/giá trị; {} khi chưa có.
function xui.read(d)
  local p = need(d, 'xui.read')
  return p and read_part(p) or {}
end

-- xui.write(phân vùng, bảng) -> boolean. GHI ĐÈ cả phân vùng ("覆盖写入"): khoá không có trong bảng bị bỏ (as seen on the original, 2026-12-26).
function xui.write(d, t)
  local p = need(d, 'xui.write')
  if type(t) ~= 'table' then error('xui.write: cần bảng khoá/giá trị', 2) end
  if not p then return false end
  local f, s = path_of(p), pack(stored(t))
  local ok = f ~= nil and s ~= nil and P.swap(f, false, s) == true
  if ok then changed(p) end
  return ok
end

-- xui.clear(phân vùng) -> boolean; false thường là cấu hình chưa tồn tại.
function xui.clear(d)
  local p = need(d, 'xui.clear')
  if not p then return false end
  local f = path_of(p)
  local ok = f ~= nil and P.isfile(f) and P.swap(f, false, nil) == true
  if ok then changed(p) end
  return ok
end

-- ---------- tài liệu .xui ----------
-- UTF-16 with BOM -> UTF-8 (older Xcode .strings). Other strings unchanged.
local function from_utf16(s)
  local mark = s:sub(1, 2) == '\255\254' and '<I2' or s:sub(1, 2) == '\254\255' and '>I2'
  if not mark then return s end
  local out, i, n = {}, 3, #s - #s % 2
  while i < n do
    local c = mark:unpack(s, i) i = i + 2
    if c >= 0xD800 and c < 0xDC00 and i < n then
      local d = mark:unpack(s, i)
      if d >= 0xDC00 and d < 0xE000 then c = 0x10000 + (c - 0xD800) * 0x400 + d - 0xDC00 i = i + 2 end
    end
    out[#out + 1] = utf8.char(c >= 0xD800 and c < 0xE000 and 0xFFFD or c)
  end
  return table.concat(out)
end
-- Bảng chuỗi bản địa hoá: <ngôn ngữ>.lproj/<tên>.strings — dạng văn bản "khoá" = "giá trị"; hoặc plist.
local function strings_table(name)
  local out, bad = {}, name:find('[/%z]')
  if bad then return out end
  local esc = { n = '\n', t = '\t', r = '\r', ['"'] = '"', ['\\'] = '\\', ["'"] = "'" }
  for _, l in ipairs(languages()) do
    local s = P.read(P.bundle .. '/' .. l .. '.lproj/' .. name .. '.strings')
    if s and #s <= MAX_FILE then
      if s:sub(1, 6) == 'bplist' or s:sub(1, 5) == '<?xml' then
        local ok, t = pcall(decode, s)
        if ok and type(t) == 'table' then return t end
      else
        s = from_utf16(s):gsub('^\239\187\191', '')
        local i = 1
        local function skip(at)                                       -- whitespace and comments, only outside strings
          while true do
            at = s:match('^%s*()', at)
            if s:sub(at, at + 1) == '//' then at = s:match('^[^\r\n]*()', at)
            elseif s:sub(at, at + 1) == '/*' then local _, z = s:find('*/', at + 2, true) if not z then return #s + 1 end at = z + 1
            else return at end
          end
        end
        local function str(at)
          if s:sub(at, at) ~= '"' then return nil end
          local b, j = {}, at + 1
          while j <= #s do
            local c = s:sub(j, j)
            if c == '"' then return table.concat(b), j + 1 end
            if c == '\\' then
              local u = s:match('^[uU](%x%x%x%x)', j + 1)
              if u then b[#b + 1] = utf8.char(tonumber(u, 16)) j = j + 6 else b[#b + 1] = esc[s:sub(j + 1, j + 1)] or s:sub(j + 1, j + 1) j = j + 2 end
            else b[#b + 1] = c j = j + 1 end
          end
        end
        local function token(at)                                      -- "string" or bare key
          if s:sub(at, at) == '"' then return str(at) end
          local w, z = s:match('^([%w_%.%-$/:]+)()', at) return w, z
        end
        while true do
          i = skip(i)
          if i > #s then break end
          local k, a = token(i)
          local q = k and s:match('^=()', skip(a))
          local v, e
          if q then v, e = token(skip(q)) end
          if v then out[k] = v i = s:match('^;?()', skip(e)) else i = s:match('^[^\r\n;]*()', i) + 1 end                  -- broken entry: skip to ; or end of line, later entries still load
        end
        return out
      end
    end
  end
  return out
end

local LOCAL_KEYS = { 'title', 'header', 'subheader', 'label', 'footerText', 'itemFooterText', 'placeholder', 'prompt', 'message', 'okTitle', 'cancelTitle' }
local OPTION_CELLS = { Radio = 1, Checkbox = 1, Segment = 1, Option = 1, MultipleOption = 1, OrderedOption = 1 }

-- Môi trường của .xui: đúng danh sách API tài liệu cho phép (XUI/Internal_Lua_Module), không thêm.
local function xui_env()
  local env = base_env()
  env.xpp, env.xui = xpp, xui
  local a = P.api or {}
  env.app = { open_url = a.open_url }
  env.screen = { size = a.screen_size }
  env.sys = { version = a.sys_version, xtversion = a.sys_xtversion }
  env.device = { type = a.device_type, name = a.device_name }
  local base = P.bundle or (P.script and P.script:match('^(.*)/[^/]*$')) or P.home or ''
  local function at(p) return type(p) == 'string' and p:sub(1, 1) ~= '/' and base .. '/' .. p or p end      -- không phụ thuộc thư mục làm việc (script khác có thể đang chạy)
  env.plist = { read = function(p, ...) return P.plist.read(at(p), ...) end, write = function(p, ...) return P.plist.write(at(p), ...) end }
  env.json = P.json
  return env
end

-- Nạp + kiểm + bản địa hoá một tài liệu .xui trong gói. Trả bảng chuẩn hoá | nil, lỗi.
function I.document(file)
  if not P.bundle then return nil, 'xui: chỉ dùng được trong gói XPP' end
  local rel = inside(file)
  if not rel then return nil, 'xui: tên tệp giao diện không hợp lệ' end
  local ext = rel:lower():match('%.([^./]+)$')
  if ext == 'xuic' then return nil, rel .. ': .xuic đã mã hoá — không hỗ trợ' end
  if ext ~= 'xui' then return nil, rel .. ': cần tệp .xui' end
  local path = resource(rel)
  if not path then return nil, rel .. ': không có trong gói' end
  local raw, err = run_file(path, rel, xui_env())
  if not raw then return nil, err end
  local ok, doc = pcall(copy, raw)
  if not ok then return nil, rel .. ': ' .. tostring(doc) end
  if doc.items ~= nil and type(doc.items) ~= 'table' then return nil, rel .. ': items phải là mảng' end
  local tr = strings_table(type(doc.stringsTable) == 'string' and doc.stringsTable or 'Localizable')
  local function localize(t) for _, k in ipairs(LOCAL_KEYS) do local v = t[k] if type(v) == 'string' and type(tr[v]) == 'string' then t[k] = tr[v] end end end
  localize(doc)
  local items = {}
  for i, cell in ipairs(doc.items or {}) do
    if type(cell) ~= 'table' or type(cell.cell) ~= 'string' then return nil, ('%s: items[%d] thiếu "cell"'):format(rel, i) end
    localize(cell)
    if cell.defaults == nil then cell.defaults = doc.defaults end
    if cell.defaults ~= nil and not partition(cell.defaults) then return nil, ('%s: items[%d] defaults không hợp lệ'):format(rel, i) end
    if OPTION_CELLS[cell.cell] then
      if type(cell.options) ~= 'table' then return nil, ('%s: items[%d] (%s) thiếu options'):format(rel, i, cell.cell) end
      local list = {}
      for j, o in ipairs(cell.options) do
        if type(o) ~= 'table' then o = { title = tostring(o), value = o } end          -- dạng rút gọn: chuỗi
        for _, k in ipairs { 'title', 'shortTitle' } do
          if o.value == nil and k == 'title' then o.value = o.title end               -- value mặc định = title (trước khi bản địa hoá)
          if type(o[k]) == 'string' and type(tr[o[k]]) == 'string' then o[k] = tr[o[k]] end
        end
        if o.title == nil then o.title = tostring(o.value) end
        if o.value == nil then return nil, ('%s: items[%d].options[%d] thiếu title/value'):format(rel, i, j) end
        if type(o.icon) == 'string' then o.iconFull = resource(o.icon) end
        list[j] = o
      end
      cell.options = list
    end
    for _, k in ipairs { 'icon', 'path', 'imagePath' } do                              -- ảnh trong gói -> đường dẫn đầy đủ
      local v = cell[k]
      if type(v) == 'string' and not v:match('^%a[%w+.-]*://') then cell[k .. 'Full'] = resource(v) end
    end
    for _, k in ipairs { 'min', 'max', 'step', 'height' } do                            -- .xui may use math.huge; JSON has no infinity
      local v = cell[k]
      if v ~= v then return nil, ('%s: items[%d].%s không phải số'):format(rel, i, k) end
      if v == math.huge then cell[k] = 1e15 elseif v == -math.huge then cell[k] = -1e15 end
    end
    if type(cell.url) == 'string' and not cell.url:match('^%a[%w+.-]*://') then cell.urlFull = resource(cell.url) end          -- like images: may be localized
    items[#items + 1] = cell
  end
  if not items[1] or items[1].cell ~= 'Group' then table.insert(items, 1, { cell = 'Group', label = '' }) end  -- tài liệu Group: tự thêm ở đầu
  local th = doc.theme
  if type(th) == 'table' and type(th.backgroundImage) == 'string' then th.backgroundImageFull = resource(th.backgroundImage) end
  doc.items, doc.file = items, rel
  return doc
end

-- ---------- .snippet: hàng đợi bộ chọn + hàm sinh (https://xxtouch.app/docs/XUI/Snippet/) ----------
local PICKERS = { app = 1, apps = 1, loc = 1, key = 1, pos = 1, color = 1, poscolor = 1, poscolors = 1, rect = 1 }
local function open_snippet(file)
  local path, label = file, file
  if P.bundle then
    label = inside(file)
    path = label and resource(label)
  end
  if type(label) ~= 'string' or not label:lower():find('%.snippet$') then return nil, 'snippet: cần tệp .snippet' end
  if not path then return nil, label .. ': không có trong gói' end
  return run_file(path, label:match('[^/]*$'), xui_env())
end
-- I.snippet(tệp) -> { name, description, output, arguments = { {type, title, subtitle, default, hint} … } } | nil, lỗi
function I.snippet(file)
  local raw, err = open_snippet(file)
  if not raw then return nil, err end
  if type(raw.generator) ~= 'function' then return nil, 'snippet: thiếu hàm generator' end
  if raw.arguments ~= nil and type(raw.arguments) ~= 'table' then return nil, 'snippet: arguments phải là mảng' end
  local ok, t = pcall(copy, raw)
  if not ok then return nil, 'snippet: ' .. tostring(t) end
  local list = {}
  for i, a in ipairs(t.arguments or {}) do
    if type(a) ~= 'table' or not PICKERS[a.type] then return nil, ('snippet: arguments[%d]: không có bộ chọn "%s"'):format(i, tostring(type(a) == 'table' and a.type or a)) end
    if a.default == nil and i == 1 then a.default = t.default end        -- tài liệu có ví dụ đặt default ở gốc (một bộ chọn)
    list[i] = a
  end
  return { name = t.name, description = t.description, output = t.output, arguments = list }
end
-- I.generate(tệp, mảng kết quả bộ chọn) -> { value = … } | nil, lỗi. generator trả nil -> bảng rỗng.
function I.generate(file, args)
  local raw, err = open_snippet(file)
  if not raw then return nil, err end
  if type(raw.generator) ~= 'function' then return nil, 'snippet: thiếu hàm generator' end
  local ok, v = pcall(raw.generator, table.unpack(args, 1, args.n or #args))   -- n: số tham số kể cả nil (null trong JSON)
  if not ok then return nil, tostring(v) end
  local ok2, c = pcall(copy, v)
  if not ok2 then return nil, 'snippet: ' .. tostring(c) end
  return { value = c }
end

-- ---------- xui.setup: sinh cấu hình mặc định + sửa giá trị sai kiểu theo ô ----------
local function same(a, b, depth)                                      -- same as XuiValue ==: 3 == 3.0, tables compare by content
  if type(a) == 'table' and type(b) == 'table' then
    if a == b then return true end
    if (depth or 0) > 32 then return false end
    for k, v in next, a do if not same(v, b[k], (depth or 0) + 1) then return false end end
    for k in next, b do if a[k] == nil then return false end end
    return true
  end
  return a == b and math.type(a) ~= nil == (math.type(b) ~= nil)
end
local function option_value(cell, v)                                  -- -> value, index
  for i, o in ipairs(cell.options) do if same(o.value, v) then return o.value, i end end
  return nil
end
local function to_number(v) if type(v) == 'number' then return v end if type(v) == 'string' then return tonumber(v) end return nil end
local function to_text(v)                                             -- khớp XuiValue.plainText (Swift): số nguyên không có ".0", số thực %.14g
  if type(v) == 'string' then return v end
  if type(v) == 'number' then local i = math.tointeger(v) return i and ('%d'):format(i) or ('%.14g'):format(v) end
  if type(v) == 'boolean' then return tostring(v) end
  return nil
end
local function is_list(t) local n = 0 for _ in next, t do n = n + 1 end return n == #t end      -- {} là mảng; {x=1} thì không
local function count(v, d) v = math.tointeger(v) return v and v >= 0 and v or d end

-- Trả giá trị hợp lệ cho ô, hoặc nil nếu `v` không dùng được.
local function coerce(cell, v)
  local k = cell.cell
  if k == 'Switch' then
    local yes, no = cell.trueValue, cell.falseValue
    if yes == nil then yes = true end if no == nil then no = false end
    if same(v, yes) then return yes elseif same(v, no) then return no end
    return nil
  elseif k == 'TextField' or k == 'Textarea' then
    v = to_text(v)
    local max = count(cell.maxLength, nil)
    if v and max and (utf8.len(v) or #v) > max then return nil end
    return v
  elseif k == 'File' then return type(v) == 'string' and v or nil
  elseif k == 'Slider' or k == 'Stepper' then
    v = to_number(v)
    local lo, hi = to_number(cell.min) or (k == 'Slider' and 0 or 1), to_number(cell.max) or (k == 'Slider' and 1 or 100)
    if not v or v ~= v then return nil end
    return math.min(math.max(v, lo), math.max(lo, hi))
  elseif k == 'DateTime' then
    if type(cell.format) == 'string' and cell.format ~= '' and not (type(cell.mode) == 'string' and cell.mode:lower() == 'interval') then return type(v) == 'string' and v or nil end
    v = to_number(v)
    return v and math.tointeger(math.floor(v)) or nil
  elseif k == 'Segment' or k == 'Option' then return (option_value(cell, v))
  elseif k == 'Radio' then
    local whole = option_value(cell, v)
    if whole ~= nil or type(v) ~= 'table' then return whole end
    return (option_value(cell, v[1]))                                -- a one-element table is accepted too (docs show both forms)
  elseif k == 'Checkbox' or k == 'MultipleOption' or k == 'OrderedOption' then
    if type(v) ~= 'table' then v = { v } end
    local out, seen, max = {}, {}, count(cell.maxCount, math.huge)
    for _, x in ipairs(v) do
      local o, at = option_value(cell, x)
      if o ~= nil and not seen[at] and #out < max then seen[at] = true out[#out + 1] = o end
    end
    if #out < count(cell.minCount, 0) then return nil end
    return setmetatable(out, P.plist.array_mt)
  elseif k == 'EditableList' then
    if type(v) ~= 'table' or not is_list(v) then return nil end
    local out, max = {}, count(cell.maxCount, math.huge)
    for _, x in ipairs(v) do x = to_text(x) if x and #out < max then out[#out + 1] = x end end
    return setmetatable(out, P.plist.array_mt)
  end
  return v                                                            -- TitleValue, Button…: giữ nguyên
end
I.coerce = coerce

-- xui.setup(tệp .xui): không trả gì. Tệp hỏng -> báo lỗi trong ứng dụng (như xui.show).
function xui.setup(file)
  if type(file) ~= 'string' then error('xui.setup: cần tên tệp .xui trong gói', 2) end
  local doc, err = I.document(file)
  if not doc then if P.host then P.host('error', err) end return end
  local order, cells = {}, {}
  for _, cell in ipairs(doc.items) do
    local d, k = cell.defaults, cell.key
    if d and type(k) == 'string' and k ~= '' then
      if not cells[d] then cells[d] = {} order[#order + 1] = d end
      cells[d][#cells[d] + 1] = cell
    end
  end
  for _, d in ipairs(order) do
    local _, wrote = edit(d, function(t)
      local dirty = false
      for _, cell in ipairs(cells[d]) do
        local old, new = t[cell.key], nil
        if old ~= nil then new = coerce(cell, old) end
        for _, from in ipairs { 'value', 'default' } do                 -- `default` chỉ dùng khi không có `value` (tài liệu General)
          if new == nil and cell[from] ~= nil then new = coerce(cell, cell[from]) end
        end
        local ok = old == new
        if not ok and type(old) == 'table' and type(new) == 'table' then
          ok = #old == #new and is_list(old) and (#new > 0 or getmetatable(old) == getmetatable(new))
          for i = 1, #new do if not same(old[i], new[i]) then ok = false end end
        end
        if not ok then t[cell.key] = new dirty = true end
      end
      return dirty
    end)
    if wrote then changed(d) end
  end
end

-- xui.show / dismiss / reload: không chặn, không trả gì; lỗi hiện trong ứng dụng.
function xui.show(file)
  if type(file) ~= 'string' then error('xui.show: cần tên tệp .xui trong gói', 2) end
  if P.host then P.host('show', file) end
end
function xui.dismiss() if P.host then P.host('dismiss', '') end end
function xui.reload() if P.host then P.host('reload', '') end end

return xpp, xui, I

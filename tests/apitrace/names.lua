-- Which function stands behind every name? Run by the instrumented engine (tests/apitrace): asks for each name of $MOC_TRACE_NAMES (group, module or object, name; tabs) as a script would and writes
-- group, module, name, type, key of the implementation, identity to $MOC_TRACE_NAMES.<$MOC_TRACE_HOST>. Objects are made for their methods; what cannot be made here is left out.
local list = os.getenv('MOC_TRACE_NAMES') local out = {}
local function get(t, path) -- a name can contain dots of its own: longest first
  local v = t
  while path ~= '' do
    local ok, x = pcall(function() return v[path] end) if ok and x ~= nil then return x end
    local a, b = path:match('^([^.]+)%.(.+)$') if not a then return nil end
    ok, x = pcall(function() return v[a] end) if not ok or x == nil then return nil end v, path = x, b
  end
  return v
end
local function img() local i = image.new(20, 10) for x = 0, 9 do i:set_color(x, x, 0xFF0000) end return i end
local function db() return assert(require('lsqlite3').open_memory()) end
local function cv() return require('image.cv') end
local function vocab() local p = os.tmpname() local f = io.open(p, 'w') f:write('[PAD]\n[UNK]\n[CLS]\n[SEP]\na\n') f:close() return p end
local avi local function video() if not avi then avi = os.tmpname() .. '.avi' local w = assert(cv().videoio.open_writer(avi, 'MJPG', 10, 20, 10)) w:write(img()) w:release() end return avi end
pcall(require, 'ssl') pcall(require, 'ssl.x509')
local make = {
  ['image_object'] = img, ['FILE*'] = function() return io.stdout end, ['directory metatable'] = function() local _, d = lfs.dir('.') return d end, ['lock metatable'] = function() return lfs.lock_dir('.') end,
  ['color{method}'] = function() return color(1) end, ['colorcall{class}'] = function() return color end, ['pos{method}'] = function() return pos(1, 2) end, ['poscall{class}'] = function() return pos end,
  ['matrix_dict_object'] = function() return matrix_dict.new and matrix_dict.new() or matrix_dict.create() end, ['proxy_session_object'] = function() return http.proxy_session and http.proxy_session('') or http.new_session() end,
  [':sqlite3'] = db, [':sqlite3:vm'] = function() return db():prepare('select 1') end, [':sqlite3:bu'] = function() return require('lsqlite3').backup_init(db(), 'main', db(), 'main') end,
  [':sqlite3:ctx'] = function() local d, c = db() d:create_function('f', 0, function(x) c = x x:result(1) end) d:exec('select f()') return c end,
  ['cv.mat'] = function() return cv().from_image(img()) end, ['cv.vision.background'] = function() return cv().video.background_subtractor_mog2() end, ['cv.vision.matcher'] = function() return cv().features2d.bf_matcher() end,
  ['cv.vision.feature'] = function() return cv().features2d.orb() end, ['cv.vision.qr'] = function() return cv().objdetect.qr_code_detector() end, ['cv.vision.hog'] = function() return cv().objdetect.hog_descriptor() end,
  ['cv.vision.detector'] = function() return cv().features2d.simple_blob_detector() end, ['cv.vision.writer'] = function() return cv().videoio.open_writer(os.tmpname() .. '.avi', 'MJPG', 10, 20, 10) end, ['cv.vision.capture'] = function() return cv().videoio.open_file(video()) end, ['async_alert{object}'] = function() return async_alert.new('a', 1) end,
  ['coreml_multi_array_object'] = function() return coreml.new_multi_array({ 2 }) end, ['coreml_text_tokenizer_object'] = function() return assert(coreml.new_text_tokenizer({ type = 'wordpiece', vocab_path = vocab(), context_length = 12 })) end, ['coreml.tracker'] = function() return coreml.tracker() end,
  ['coreml.decoder'] = function() return coreml.create_decoder({ task = 'detect' }) end, ['XXTNSTaskPtrMeta'] = function() return sys.task0 and sys.task0('/bin/true') or sys.task('true') end, ['XXTTask2PtrMeta'] = function() return sys.task('true') end,
  ['XXTNSPipePtrMeta'] = function() return sys.task('true'):stdout() end, ['DIR*'] = function() return require('unix').opendir('.') end, ['regex_t'] = function() return require('unix').regcomp('a') end,
  ['cffi_cdata_handle'] = function() return require('ffi').new('int[2]') end, ['cffi_lib_handle'] = function() return require('ffi').C end, ['async_http_request_object'] = function() return http.async_get('http://127.0.0.1:1/') end,
  ['app.xxtouch.ui_element.snapshot'] = function() return require('ui_element').snapshot() end, ['app.xxtouch.ui_element.observer'] = function() return require('ui_element').observe(nil, function() end) end,
  ['xxtouch.hardware_keyboard'] = function() return key.connect_keyboard() end, ['xxtouch.hardware_mouse'] = function() return mouse.connect() end, ['xxtouch.hardware_gamepad'] = function() return gamepad.connect() end,
  ['_LuaHIDEventCallbackHandle'] = function() return hid_event_register_callback(nil, function() end) end,
  ['struct sockaddr'] = function() local u = require('unix') return u.getsockname(assert(u.socket(u.AF_INET, u.SOCK_DGRAM, 0))) end,
  ['uimatcher'] = function() return uimatcher and uimatcher('a') end,
}
local tables = { coreml_model_request_object = '___f___coreml_model_request___index', coreml_vision_request_object = '___f___coreml_vision_request___index', detect_rectangles_request_object = '___f___detect_rectangles_request___index',
  apple_ocr_request_object = '___f___apple_ocrm_request___index', coreml_multi_array_object = '___f___coreml_multi_array___index' }
local made = {}
local function object(kind)
  if made[kind] == nil then
    if tables[kind] and _G[tables[kind]] then pcall(function() return coreml.is_tensor end) made[kind] = _G[tables[kind]]
    else local ok, v = pcall(make[kind] or function() end) local mt = debug.getregistry()[kind] made[kind] = ok and v or type(mt) == 'table' and (type(rawget(mt, '__index')) == 'table' and rawget(mt, '__index') or mt) or false if not made[kind] then out[#out + 1] = '# no ' .. kind .. '\t' .. tostring(not ok and v or '') end end
  end
  return made[kind] or nil
end
for line in io.lines(list) do
  local g, m, n = line:match('^(%w+)\t([^\t]*)\t([^\t]*)$')
  if g == 'global' or g == 'module' or g == 'object' then
    local t if g == 'global' then t = _G elseif g == 'object' then t = object(m) else local ok, x = pcall(require, m) t = ok and x or nil end
    local v if n == '(call)' then v = t elseif t ~= nil then
      if g == 'object' and n:find('^__') then local mt = debug.getmetatable(t) v = type(mt) == 'table' and rawget(mt, n) or nil else v = get(t, n) end end
    if v ~= nil then out[#out + 1] = table.concat({ g, m, n, type(v), type(v) == 'function' and __moc_key(v) or '', (type(v) == 'function' or type(v) == 'table') and ('%p'):format(v) or '' }, '\t') end
  end
end
local f = assert(io.open(list .. '.' .. (os.getenv('MOC_TRACE_HOST') or 'host'), 'w')) f:write(table.concat(out, '\n'), '\n') f:close()

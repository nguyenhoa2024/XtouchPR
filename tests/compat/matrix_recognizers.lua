-- ddddocr and captcha_recognizer without a model: what 1.3.8-20261225 answered on 28 Dec 2026 (where its message lies is left out; its advertisement is not printed here).
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
D = rawget(_G, 'MATRIX_D') or '/var/mobile/Media/1ferver/log/cb_matrix_d'
do local S0 = S function S(v, d) if type(v) == 'string' then v = v:gsub('/private' .. D:gsub('%p', '%%%0'), '<D>'):gsub(D:gsub('%p', '%%%0'), '<D>') end return S0(v, d) end end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function put(p, s) local f = assert(io.open(p, 'w')) f:write(s) f:close() return p end
function get(p) local f = io.open(p) if not f then return nil end local s = f:read('a') f:close() return s end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
px = require 'posix'
lfs.mkdir(D) M = require 'ddddocr' CR = require 'captcha_recognizer' put(D .. '/x.onnx', 'not a model') put(D .. '/bad.json', 'zz') put(D .. '/half.json', '{"charset":["","a"]}') put(D .. '/good.json', '{"charset":["","a"],"word":false,"image":[-1,64],"channel":1}')
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
M.new(5) => ERR "ddddocr.new 期望 table 参数"
M.new({ use_gpu = true }) => ERR "use_gpu 已移除，请显式传 providers = {\"coreml\", \"cpu\"} 或 providers = {\"cpu\"}"
M.new({ import_onnx_path = D .. '/x.onnx' }) => ERR "自定义 OCR 模型必须同时提供 charsets_path"
M.new({ import_onnx_path = D .. '/x.onnx', charsets_path = D .. '/none.json' }) => ERR "resource not found: <D>/none.json"
M.new({ import_onnx_path = D .. '/x.onnx', charsets_path = D .. '/bad.json' }) => ?
M.new({ import_onnx_path = D .. '/x.onnx', charsets_path = D .. '/half.json' }) => ?
M.new({ import_onnx_path = D .. '/none.onnx' }) => ERR "自定义 OCR 模型必须同时提供 charsets_path"
tostring(M.new({ ocr = false, det = false })) => "ddddocr{slide}"
M.new({ ocr = false, det = false }):classification(image.new(5, 5)) => ERR "当前识别类型不支持文字识别"
M.new({ ocr = false, det = false }):detection(image.new(5, 5)) => ERR "当前识别类型不支持目标检测"
M.new({ ocr = false, det = false }):set_ranges(0) => ERR "目标检测模式不支持字符集设置"
M.new({ ocr = false, det = false }):get_charset() => ERR "目标检测模式不支持字符集获取"
M.new({ ocr = false, det = false }):slide_comparison(image.new(5, 5), image.new(6, 5)) => ERR "slide_comparison 要求两张图片尺寸一致"
(function() local r = M.new({ ocr = false, det = false }) r:close() return r:slide_comparison(image.new(5, 5), image.new(5, 5)) end)() => ERR "对象已关闭"
(function() local r = M.new({ ocr = false, det = false }) r:close() return r:classification(image.new(5, 5)) end)() => ERR "对象已关闭"
(function() local r = M.new({ ocr = false, det = false }) r:close() return tostring(r) end)() => "ddddocr{closed}"
CR.new(5) => ERR "captcha_recognizer.new 期望 table 参数"
CR.new() => ERR "未找到 slider.onnx，请通过 model_path 或 model_dir 指定模型路径"
CR.new({ model_path = D .. '/none.onnx' }) => ERR "模型文件不存在: <D>/none.onnx"
CR.new({ model_dir = D }) => ERR "未找到 slider.onnx，请通过 model_path 或 model_dir 指定模型路径"
M.new({ import_onnx_path = D .. '/none.onnx', charsets_path = D .. '/good.json' }) => ERR "resource not found: <D>/none.onnx"
M.new({ import_onnx_path = D .. '/none.onnx', charsets_path = '' }) => ERR "自定义 OCR 模型必须同时提供 charsets_path"
(function() local r = M.new({ ocr = false, det = false, show_ad = false }) r:close() return r:slide_match(image.new(5, 5), image.new(5, 5)) end)() => ERR "对象已关闭"
(function() local r = M.new({ ocr = false, det = false, show_ad = false }) r:close() return r:get_charset() end)() => ERR "对象已关闭"
(function() local r = M.new({ ocr = false, det = false, show_ad = false }) r:close() return r:set_ranges(0) end)() => ERR "对象已关闭"
(function() local r = M.new({ ocr = false, det = false, show_ad = false }) r:close() return r:close(), r.closed end)() => nil , true
(function() local r = M.new({ ocr = false, det = false, show_ad = false }) r:close() return r:get_model_info() end)() => ERR "对象已关闭"
os.remove(D .. '/x.onnx'), os.remove(D .. '/bad.json'), os.remove(D .. '/half.json'), os.remove(D .. '/good.json'), lfs.rmdir(D) -- SAFE_PATH => true , true , true , true , true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

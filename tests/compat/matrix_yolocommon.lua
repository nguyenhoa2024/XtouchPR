-- yolo_backend_common: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
function rec(f) local seen = {} local t = setmetatable({}, { __index = function(_, k) seen[#seen + 1] = tostring(k) end, __len = function() seen[#seen + 1] = '#' return 0 end }) local r = R(pcall(f, t)) return table.concat(seen, ' '), r, S(setmetatable(t, nil)) end
Y = require('yolo_backend_common') M = { offset_x = 1, offset_y = 2, scale_x = 2, scale_y = 2, scale = 2, original_width = 100, original_height = 100, image_width = 100, image_height = 100, src_width = 100, src_height = 100, width = 100, height = 100 }
local function mk(d) return function(f) local seen = {} local t = setmetatable({}, { __index = function(_, k) seen[#seen + 1] = tostring(k) return d(k) end }) local r = R(pcall(f, t)) return table.concat(seen, ' '), r end end
one = mk(function(k) return 7 end) one2 = mk(function(k) return k == 'points' and nil or 7 end)
function inf(p, a, b, c) local log = {} local function f(k, v) return function(_, ...) log[#log + 1] = k .. S({ ... }) return v end end local s = { input_names = f('in', { 'images', 'i2' }), output_names = f('on', { 'o1', 'o2' }), input_info = f('ii', { shape = { 1, 3, 640, 640 }, name = 'images', type = 'float' }), output_info = f('oi', { shape = { 1, 84 } }), input_shape = f('is', { 1, 3 }), output_shape = f('os', { 1, 9 }), metadata = f('me', {}), providers = f('pr', { 'coreml', 'cpu' }) }
  local r = R(pcall(Y.build_ort_model_info, p, s, a, b, c)) return table.concat(log, ' '), r end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
Y.clamp(5, 0, 3) => 3
Y.clamp(-1, 0, 3) => 0
Y.clamp() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:51: attempt to compare two nil values"
Y.clone_array({ 1, 2, a = 3 }) => {1=1, 2=2}
Y.clone_array() => {}
Y.contains_null_byte('a\0b') => true
Y.contains_null_byte('ab') => false
Y.contains_null_byte() => false
Y.file_exists('/no/such') => false , "cannot obtain information from file '/no/such': No such file or directory"
Y.file_exists() => false
Y.file_exists('') => false
Y.push_unique({}, {}, 'a') => (none)
(function() local t, s = {}, {} local f = Y.push_unique f(t, s, 'a') f(t, s, 'a') f(t, s, 'b') f(t, s, nil) return t, s end)() => {1="a", 2="b"} , {a=true, b=true}
Y.normalize_class_names({ 'a', 'b' }) => {1="a", 2="b"}
Y.normalize_class_names({ [0] = 'a', [1] = 'b' }) => {1="b"}
Y.normalize_class_names({ '1', 2 }) => {1="1"}
Y.normalize_class_names() => nil
Y.normalize_class_names({}) => nil
Y.normalize_class_names(5) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:209: class_names must be a table"
Y.resolve_class_names({ 'a' }) => nil
Y.resolve_class_names() => nil
Y.provider_list_contains({ 'cpu', 'coreml' }, 'coreml') => true
Y.provider_list_contains({ 'cpu' }, 'coreml') => false
Y.provider_list_contains({}, 'cpu') => false
Y.provider_list_contains() => false
Y.available_provider_names_contains({ 'CPUExecutionProvider' }, 'CPUExecutionProvider') => true
Y.available_provider_names_contains({ 'CPUExecutionProvider' }, 'x') => false
Y.available_provider_names_contains() => false
Y.build_search_roots() => {}
Y.build_search_roots('/a/b/model.onnx') => {}
Y.build_search_roots({ search_roots = { '/q' } }) => {}
Y.build_label_search_roots() => {}
Y.build_label_search_roots('/a/b/model.onnx') => {1="/a/b"}
Y.copy_decoder_schema_overrides({}, { a = 1, b = 2 }, { 'a' }) => (none)
Y.copy_decoder_schema_overrides({}, { layout = 'x', num_classes = 5, a = 1 }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:421: attempt to get length of a nil value (local 'keys')"
Y.copy_decoder_schema_overrides() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:421: attempt to get length of a nil value (local 'keys')"
Y.clip_box({ -5, 2, 50, 60 }, 40, 30) => {1=0, 2=2, 3=40, 4=30}
Y.clip_box({ 1, 2, 3, 4 }, 40, 30) => {1=1, 2=2, 3=3, 4=4}
Y.clip_box(-5, 2, 50, 60, 40, 30) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:473: attempt to index a number value (local 'box')"
Y.clip_box() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:473: attempt to index a nil value (local 'box')"
Y.bounds_from_points({ { 1, 2 }, { 5, -3 }, { 2, 9 } }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:51: attempt to compare nil with number"
Y.bounds_from_points({ { x = 1, y = 2 }, { x = 5, y = 7 } }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:54: attempt to compare nil with number"
Y.bounds_from_points({ { 1, 2 }, { 50, 7 } }, 10, 5) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:51: attempt to compare nil with number"
Y.bounds_from_points({}) => {1=f:inf, 2=f:inf, 3=f:-inf, 4=f:-inf}
Y.bounds_from_points() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:555: attempt to get length of a nil value (local 'points')"
Y.enrich_detection({ box = { 1, 2, 11, 22 }, class_id = 1, score = 0.5 }, { 'cat', 'dog' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to perform arithmetic on a nil value (field 'offset_x')"
Y.enrich_detection({ box = { 1, 2, 11, 22 }, class_id = 0, score = 0.5 }, { 'cat', 'dog' }, 1) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to perform arithmetic on a nil value (field 'offset_x')"
Y.enrich_detection() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:568: attempt to index a nil value (local 'det')"
Y.enrich_obb_detection({ box = { 10, 10, 4, 2, 0 }, class_id = 1, score = 0.5 }, { 'cat' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:582: attempt to perform arithmetic on a nil value (field 'cx')"
Y.enrich_obb_detection() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:582: attempt to index a nil value (local 'det')"
Y.build_decoder_schema({ task = 'detect' }, 'detect', { 'a', 'b' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:434: attempt to call a nil value (local 'normalize_task_fn')"
Y.build_decoder_schema({}, 'segment', nil, nil) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:434: attempt to call a nil value (local 'normalize_task_fn')"
Y.build_decoder_schema() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:433: attempt to index a nil value (local 'opts')"
Y.load_nonempty_lines_from_file('/no/such') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:190: nil file is empty: /no/such"
Y.flatten_tensor_to_vector({ to_table = function() return { 1, 2 } end }) => {1=1, 2=2}
Y.flatten_tensor_to_vector() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:501: attempt to index a nil value (local 'tensor')"
Y.normalize_class_names('abc') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:206: class_names string should be resolved before normalize_class_names"
Y.normalize_class_names({ '', ' a ', 'b' }) => {1="", 2=" a ", 3="b"}
Y.normalize_class_names({ true, 'a' }) => nil
rec(function(t) return Y.resolve_class_names(t) end) => "" , "nil" , "{}"
rec(function(t) return Y.resolve_class_names({}, t) end) => ?
rec(function(t) return Y.resolve_class_names({}, '/a/b.onnx', t) end) => "" , "nil" , "{}"
Y.resolve_class_names({ class_names = { 'a', 'b' } }) => nil
Y.resolve_class_names({ class_names = {} }) => nil
Y.resolve_class_names({ names = { 'a', 'b' } }) => nil
rec(function(t) return Y.build_search_roots(t) end) => "model_dir" , "{}" , "{}"
rec(function(t) return Y.build_search_roots('/a/b', t) end) => "" , "{}" , "{}"
rec(function(t) return Y.build_label_search_roots(t) end) => "" , "{}" , "{}"
rec(function(t) return Y.build_label_search_roots('/a/b', t) end) => "" , "{1=\"/a\"}" , "{}"
Y.build_search_roots('/a/b/model.onnx', '/c/d') => {1="/c/d"}
Y.build_search_roots(nil, '/c/d') => {1="/c/d"}
Y.build_search_roots({ '/a' }, '/c/d') => {1="/c/d"}
Y.build_label_search_roots('/a/b/model.onnx', '/c/d/e') => {1="/c/d/e", 2="/a/b"}
Y.build_label_search_roots('model.onnx') => {}
Y.build_label_search_roots(nil, '/c/d') => {1="/c/d"}
Y.bounds_from_points({ { x = 1, y = 2 }, { x = 50, y = 7 } }, 10, 5) => {1=1, 2=2, 3=10, 4=5}
Y.bounds_from_points({ { x = -1, y = 2 }, { x = 5, y = 3.5 } }, 10, 5) => {1=0, 2=2, 3=5, 4=f:3.5}
Y.bounds_from_points({ 1, 2, 5, 3 }, 10, 5) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:557: attempt to index a number value (local 'point')"
Y.bounds_from_points({}, 10, 5) => {1=f:inf, 2=f:inf, 3=f:-inf, 4=f:-inf}
rec(function(t) return Y.enrich_detection(t) end) => "box" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to index a nil value (local 'box')\"" , "{}"
rec(function(t) return Y.enrich_detection({ box = { 1, 2, 11, 22 } }, t) end) => "offset_x" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to perform arithmetic on a nil value (field 'offset_x')\"" , "{}"
rec(function(t) return Y.enrich_detection({ 1, 2, 11, 22 }, t) end) => "" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to index a nil value (local 'box')\"" , "{}"
rec(function(t) return Y.enrich_detection({ x1 = 1, y1 = 2, x2 = 3, y2 = 4 }, t) end) => "" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to index a nil value (local 'box')\"" , "{}"
rec(function(t) return Y.enrich_obb_detection(t) end) => "cx" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:582: attempt to index a nil value (local 'meta')\"" , "{}"
rec(function(t) return Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, angle = 0 }, t) end) => "offset_x" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:582: attempt to perform arithmetic on a nil value (field 'offset_x')\"" , "{}"
rec(function(t) return Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, angle = 0, width = 4, height = 2, r = 0 }, t) end) => "offset_x" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:582: attempt to perform arithmetic on a nil value (field 'offset_x')\"" , "{}"
rec(function(t) return Y.build_decoder_schema(t, 'detect', {}, function(x) return x end) end) => "" , "{task={}MT}" , "{}"
rec(function(t) return Y.build_decoder_schema({ task = 'q' }, t, nil, function(x, y) return S(x) .. '/' .. S(y) end) end) => "decoder_schema" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:421: attempt to get length of a nil value (local 'keys')\"" , "{}"
rec(function(t) return Y.build_decoder_schema({ task = 'q' }, 'detect', t, function(x, y) return S(x) .. '/' .. S(y) end) end) => "#" , "{task=\"{task=\\\"q\\\"}/nil\"}" , "{}"
Y.build_decoder_schema({ task = 'q' }, 'detect', { 'a' }, function(...) return S({ ... }) end) => {task="{1={task=\"q\"}}"}
Y.build_decoder_schema({ task = 'q' }, 'detect', { 'a' }, function(...) return S({ ... }) end, { 'z' }) => {task="{1={task=\"q\"}}"}
Y.load_nonempty_lines_from_file('/no/such', 'labels') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:190: labels file is empty: /no/such"
Y.load_nonempty_lines_from_file() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:180: bad argument #1(file_name) to field 'reads' (string expected, got nil)"
rec(function(t) return Y.build_ort_model_info(t) end) => "" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:356: attempt to index a nil value (local 'session')\"" , "{}"
rec(function(t) return Y.flatten_tensor_to_vector(t) end) => "to_table" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:501: attempt to call a nil value (method 'to_table')\"" , "{}"
Y.scale_box_to_original({ 1, 2, 11, 22 }, { offset_x = 1, offset_y = 2, scale = 2 }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to perform arithmetic on a nil value (field 'scale_x')"
rec(function(t) return Y.scale_box_to_original({ 1, 2, 11, 22 }, t) end) => "offset_x" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:482: attempt to perform arithmetic on a nil value (field 'offset_x')\"" , "{}"
debug.getinfo(Y.build_decoder_schema, 'u').nparams => ?
debug.getinfo(Y.resolve_class_names, 'u').nparams => ?
debug.getinfo(Y.enrich_detection, 'u').nparams => ?
debug.getinfo(Y.enrich_obb_detection, 'u').nparams => ?
debug.getinfo(Y.build_search_roots, 'u').nparams => ?
debug.getinfo(Y.build_label_search_roots, 'u').nparams => ?
debug.getinfo(Y.build_ort_model_info, 'u').nparams => ?
debug.getinfo(Y.bounds_from_points, 'u').nparams => ?
debug.getinfo(Y.load_nonempty_lines_from_file, 'u').nparams => ?
one(function(t) return Y.scale_box_to_original({ 1, 2, 11, 22 }, t) end) => "offset_x scale_x offset_y scale_y offset_x scale_x offset_y scale_y src_width src_height" , "{1=0, 2=0, 3=f:0.57142857142857, 4=f:2.1428571428571}"
Y.scale_box_to_original({ 1, 2, 11, 22 }, { offset_x = 1, offset_y = 2, scale_x = 2, scale_y = 4, original_width = 4, original_height = 3, src_width = 4, src_height = 3, image_width = 4, image_height = 3 }) => {1=f:0.0, 2=f:0.0, 3=4, 4=3}
one(function(t) return Y.enrich_detection({ box = { 1, 2, 11, 22 }, class_id = 1 }, t, { 'a', 'b' }) end) => "offset_x scale_x offset_y scale_y offset_x scale_x offset_y scale_y src_width src_height" , "{box={1=0, 2=0, 3=f:0.57142857142857, 4=f:2.1428571428571}, class_id=1, cx=f:0.28571428571429, cy=f:1.0714285714286, height=f:2.1428571428571, label=\"b\", width=f:0.57142857142857, x1=0, x2=f:0.57142857142857, y1=0, y2=f:2.1428571428571}"
one(function(t) return Y.enrich_detection({ box = { 1, 2, 11, 22 }, class_id = 0, score = 0.5 }, t, { 'a', 'b' }) end) => "offset_x scale_x offset_y scale_y offset_x scale_x offset_y scale_y src_width src_height" , "{box={1=0, 2=0, 3=f:0.57142857142857, 4=f:2.1428571428571}, class_id=0, cx=f:0.28571428571429, cy=f:1.0714285714286, height=f:2.1428571428571, label=\"a\", score=f:0.5, width=f:0.57142857142857, x1=0, x2=f:0.57142857142857, y1=0, y2=f:2.1428571428571}"
one(function(t) return Y.enrich_detection({ box = { 1, 2, 11, 22 } }, t) end) => "offset_x scale_x offset_y scale_y offset_x scale_x offset_y scale_y src_width src_height" , "{box={1=0, 2=0, 3=f:0.57142857142857, 4=f:2.1428571428571}, cx=f:0.28571428571429, cy=f:1.0714285714286, height=f:2.1428571428571, width=f:0.57142857142857, x1=0, x2=f:0.57142857142857, y1=0, y2=f:2.1428571428571}"
Y.enrich_detection({ box = { 1, 2, 11, 22 }, class_id = 2 }, M, { 'a', 'b' }) => {box={1=f:0.0, 2=f:0.0, 3=f:5.0, 4=f:10.0}, class_id=2, cx=f:2.5, cy=f:5.0, height=f:10.0, width=f:5.0, x1=f:0.0, x2=f:5.0, y1=f:0.0, y2=f:10.0}
one2(function(t) return Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, angle = 0 }, t, { 'a' }) end) => "offset_x scale_x src_width offset_y scale_y src_height scale_x scale_y src_width src_height" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:110: attempt to perform arithmetic on a nil value (field 'class_id')\""
one2(function(t) return Y.enrich_obb_detection(t, M, { 'a' }) end) => ?
Y.enrich_obb_detection({ cx = 10, cy = 10, width = 4, height = 2, angle = 0, class_id = 1 }, M, { 'a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:584: attempt to perform arithmetic on a nil value (field 'w')"
Y.enrich_obb_detection({ cx = 10, cy = 10, width = 4, height = 2, angle = 0.5, class_id = 0 }, M, { 'a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:584: attempt to perform arithmetic on a nil value (field 'w')"
Y.build_decoder_schema({ task = 'q' }, { decoder_schema = {} , task = 'z' }, { 'a' }, function(...) return S({ ... }) end) => {task="{1={task=\"q\"}}"}
Y.build_decoder_schema({ task = 'q' }, { decoder_schema = { layout = 'l', x = 1 } }, { 'layout' }, function(...) return S({ ... }) end) => {layout="l", task="{1={task=\"q\"}}", x=1}
Y.build_decoder_schema({ task = 'q', layout = 'o', x = 3 }, { decoder_schema = { layout = 'l', x = 1 } }, { 'layout', 'x' }, function(o) return o.task end) => {layout="l", task="q", x=1}
Y.build_decoder_schema({ task = 'q', layout = 'o', x = 3, decoder_schema = { layout = 'm', task = 'w' } }, nil, { 'layout', 'x' }, function(o) return o.task end) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:433: attempt to index a nil value (local 'opts')"
Y.build_decoder_schema({ decoder_schema = { layout = 'm', x = 7 }, x = 3 }, nil, { 'layout', 'x' }, function(o) return o.task end) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:433: attempt to index a nil value (local 'opts')"
one(function(t) return Y.build_decoder_schema(t, nil, { 'layout', 'x' }, function(o) return 'k' end) end) => "" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:433: attempt to index a nil value (local 'opts')\""
rec(function(t) return Y.build_ort_model_info({ input_names = function() return { 'i' } end, output_names = function() return { 'o' } end, input_info = function() return { shape = { 1, 3, 640, 640 } } end, output_info = function() return { shape = { 1, 84, 8400 } } end, metadata = function() return {} end }, t) end) => "input_names" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:356: attempt to call a nil value (method 'input_names')\"" , "{}"
rec(function(t) return Y.build_ort_model_info(setmetatable({}, { __index = function(_, k) return function() return { k } end end }), t) end) => "input_names" , "ERR \"/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:356: attempt to call a nil value (method 'input_names')\"" , "{}"
Y.build_ort_model_info(setmetatable({}, { __index = function(_, k) return function() return { k } end end }), { 'cpu' }, 'p3', 'p4', 'p5') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:356: attempt to call a nil value (method 'input_names')"
Y.build_search_roots({ model_dir = '/m' }, '/c/d') => {1="/m", 2="/c/d"}
Y.build_search_roots({ model_dir = '/m' }, '/c/d', '/e', '/f') => {1="/f", 2="/m", 3="/c/d", 4="/e"}
Y.build_search_roots({ model_dir = '/m' }, nil, '/e', '/e') => {1="/e", 2="/m"}
Y.build_search_roots({}, '/c/d', { '/e' }, { '/f' }) => {1="/c/d"}
Y.build_label_search_roots('/a/b/m.onnx', '/c', '/d', '/e', '/f') => {1="/c", 2="/a/b", 3="/d", 4="/e"}
Y.build_label_search_roots('/a/b/m.onnx', nil, { '/d' }, { '/e' }, { '/f' }) => {1="/a/b"}
Y.build_label_search_roots('/a/b/m.onnx', '/a/b', nil, '/e') => {1="/a/b", 2="/e"}
Y.resolve_class_names({}, { 'x', 'y' }) => {1="x", 2="y"}
Y.resolve_class_names({}, { 'x', 'y' }, 'p3', 'p4') => {1="x", 2="y"}
Y.resolve_class_names({}, nil, { 'x', 'y' }) => nil
Y.resolve_class_names({}, nil, nil, { 'x', 'y' }) => nil
Y.resolve_class_names({}, {}, {}, { 'x' }) => nil
Y.resolve_class_names('/no/such', nil) => nil
Y.resolve_class_names({}, '/no/such') => nil
Y.resolve_class_names({}, nil, '/no/such') => nil
Y.normalize_class_names({ [0] = 'a', [2] = 'c' }) => {1="a", 3="c"}
Y.normalize_class_names({ [0] = 'z', 'a' }) => {1="a"}
Y.normalize_class_names({ x = 'a' }) => nil
Y.file_exists('/') => "directory"
Y.file_exists(5) => false
Y.file_exists('a\0b') => false
Y.bounds_from_points({ { x = 5, y = 7 } }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:54: attempt to compare nil with number"
Y.clip_box({ x1 = 1, y1 = 2, x2 = 3, y2 = 4 }, 2, 2) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:51: attempt to compare nil with number"
Y.clip_box({ 1, 2, 3, 4 }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:54: attempt to compare nil with number"
Y.clip_box({ 5, 6, 1, 2 }, 4, 4) => {1=4, 2=4, 3=1, 4=2}
debug.getinfo(Y.scale_box_to_original, 'u').nparams => ?
debug.getinfo(Y.clip_box, 'u').nparams => ?
debug.getinfo(Y.provider_list_contains, 'u').nparams => ?
debug.getinfo(Y.file_exists, 'u').nparams => ?
debug.getinfo(Y.push_unique, 'u').nparams => ?
Y.build_decoder_schema({ decoder_schema = { layout = 'm', x = 7, y = 8 }, x = 3 }, {}, { 'layout', 'x' }, function(o) return 'k' end) => {task="k"}
Y.build_decoder_schema({ x = 3, layout = 'o' }, {}, { 'layout', 'x' }, function(o) return 'k' end) => {task="k"}
one(function(t) return Y.build_decoder_schema(t, {}, { 'layout', 'x' }, function(o) return 'k' end) end) => "" , "{task=\"k\"}"
rec(function(t) return Y.build_decoder_schema(t, {}, { 'layout', 'x' }, function(o) return 'k' end) end) => "" , "{task=\"k\"}" , "{}"
rec(function(t) return Y.build_decoder_schema({}, t, { 'layout', 'x' }, function(o) return 'k' end) end) => "decoder_schema layout x box_indices" , "{task=\"k\"}" , "{}"
Y.build_decoder_schema({ task = 'q' }, {}, { 'layout', 'x' }, function(o) return nil end) => {}
(function() local s = setmetatable({}, { __index = function(_, k) return function(_, ...) return { k, ... } end end }) return Y.build_ort_model_info({ 'p1' }, s, 'p3', 'p4', 'p5') end)() => ?
(function() local s = setmetatable({}, { __index = function(_, k) return function(_, ...) return { k, ... } end end }) return Y.build_ort_model_info('p1', s, { 'a' }, { 'cpu' }, { x = 1 }) end)() => {input_name="input_names", input_shape={}, model_path="p1", outputs={1={name="output_names", shape={}}}, providers={1="cpu"}, used_coreml=true, x=1}
rec(function(t) local s = setmetatable({}, { __index = function(_, k) return function(_, ...) return { k, ... } end end }) return Y.build_ort_model_info(t, s, { 'a' }) end) => "" , "{input_name=\"input_names\", input_shape={}, model_path={}MT, outputs={1={name=\"output_names\", shape={}}}, providers={1=\"cpu\"}, used_coreml=false}" , "{}"
(function() local d = Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, theta = 0, class_id = 0, score = 1 }, M, { 'a' }) return d.box, d.points end)() => {1=f:3.5, 2=f:3.5, 3=f:5.5, 4=f:4.5} , {1={x=f:5.5, y=f:4.5}, 2={x=f:5.5, y=f:3.5}, 3={x=f:3.5, y=f:3.5}, 4={x=f:3.5, y=f:4.5}}
(function() local d = Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, theta = 0, class_id = 0, score = 1 }, M, { 'a' }) d.box, d.points = nil return d end)() => {class_id=0, cx=f:4.5, cy=f:4.0, h=f:1.0, height=f:1.0, label="a", score=1, theta=0, w=f:2.0, width=f:2.0, x1=f:3.5, x2=f:5.5, y1=f:3.5, y2=f:4.5}
(function() local d = Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, theta = 0.5, class_id = 3 }, { offset_x = 0, offset_y = 0, scale_x = 1, scale_y = 2, src_width = 8, src_height = 5 }, { 'a' }) return d.box, d.points end)() => {1=f:6.0051221069172, 2=f:3.6023576418464, 3=8, 4=5} , {1={x=8, y=5}, 2={x=8, y=5}, 3={x=f:6.4845476455214, y=f:3.6023576418464}, 4={x=f:6.0051221069172, y=f:4.4799402037368}}
(function() local d = Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, theta = 0.5, class_id = 3 }, { offset_x = 0, offset_y = 0, scale_x = 1, scale_y = 2, src_width = 8, src_height = 5 }, { 'a' }) d.box, d.points = nil return d end)() => {class_id=3, cx=8, cy=f:5.0, h=f:1.0, height=f:1.3976423581536, theta=f:0.5, w=f:4.0, width=f:1.9948778930828, x1=f:6.0051221069172, x2=8, y1=f:3.6023576418464, y2=5}
Y.enrich_obb_detection({ cx = 10, cy = 10, w = 4, h = 2, theta = 0, class_id = 0 }, M) => {box={1=f:3.5, 2=f:3.5, 3=f:5.5, 4=f:4.5}, class_id=0, cx=f:4.5, cy=f:4.0, h=f:1.0, height=f:1.0, points={1={x=f:5.5, y=f:4.5}, 2={x=f:5.5, y=f:3.5}, 3={x=f:3.5, y=f:3.5}, 4={x=f:3.5, y=f:4.5}}, theta=0, w=f:2.0, width=f:2.0, x1=f:3.5, x2=f:5.5, y1=f:3.5, y2=f:4.5}
Y.scale_box_to_original({ 1, 2, 11, 22 }, { offset_x = 0, offset_y = 0, scale_x = 1, scale_y = 1 }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:54: attempt to compare nil with number"
Y.obb_points_from_xywhr(10, 10, 4, 2, 0) => {1={x=f:12.0, y=f:11.0}, 2={x=f:12.0, y=f:9.0}, 3={x=f:8.0, y=f:9.0}, 4={x=f:8.0, y=f:11.0}}
Y.obb_points_from_xywhr(10, 10, 4, 2, 0.5) => {1={x=f:11.275739585177, y=f:11.836433639099}, 2={x=f:12.234590662385, y=f:10.081268515318}, 3={x=f:8.7242604148235, y=f:8.1635663609012}, 4={x=f:7.7654093376151, y=f:9.918731484682}}
Y.provider_list_contains({ 'CPUExecutionProvider' }, 'cpu') => false
Y.provider_list_contains({ 'cpu' }, 'CPU') => false
Y.provider_list_contains({ 'x' }, 'x') => true
Y.available_provider_names_contains({ 'CPUExecutionProvider' }, 'cpu') => false
Y.available_provider_names_contains({ 'x' }, 'x') => true
Y.available_provider_names_contains({ 'cpu' }, 'cpu') => true
Y.available_provider_names_contains({ 'CoreMLExecutionProvider' }, 'coreml') => false
Y.available_provider_names_contains({ 'CoreML' }, 'coreml') => false
Y.available_provider_names_contains('x', 'x') => false
Y.clone_array({ 1, nil, 3 }) => {1=1, 3=3}
Y.clone_array(5) => ?
Y.push_unique() => (none)
Y.push_unique({}, nil, 'a') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:31: attempt to index a nil value (local 'seen')"
Y.ends_with('abc', 'bc') => true
Y.ends_with() => false
Y.parent_dir('/a') => "/"
Y.parent_dir('/a/') => "/"
Y.parent_dir('a') => nil
Y.split_lines('a\r\nb\n\nc') => {1="a", 2="b", 3="", 4="c"}
Y.split_lines() => {}
Y.shallow_copy_table() => {}
Y.normalize_task('DETECT') => "detect"
Y.normalize_task('zz') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: zz"
Y.normalize_task(nil, 'pose') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: pose"
Y.normalize_provider_list('CoreML') => {1="CoreML"}
Y.normalize_provider_list({ 'zz' }) => {1="zz"}
Y.normalize_provider_list({}) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:296: providers must not be empty"
Y.parse_classify_options({ topk = 3 }) => {return_logits=false, topk=3}
Y.parse_detect_options({ conf = 0.3 }) => {class_aware=true, confidence=f:0.3}
Y.parse_detect_options({ conf = 0.3, iou = 0.5, max_det = 4, class_agnostic = true }) => {class_aware=false, confidence=f:0.3, iou=f:0.5, max_det=4}
one(function(t) return Y.parse_detect_options(t) end) => "class_agnostic class_aware confidence iou class_ids max_det" , "{class_aware=true, class_ids=7, confidence=7, iou=7, max_det=7}"
rec(function(t) return Y.parse_detect_options(t) end) => "class_agnostic class_aware confidence conf iou class_ids max_det" , "{class_aware=true}" , "{}"
rec(function(t) return Y.parse_classify_options(t) end) => "topk apply_softmax return_logits" , "{return_logits=false, topk=5}" , "{}"
rec(function(t) return Y.build_ort_session_options(t) end) => "threads fallback_to_cpu providers" , "{fallback_to_cpu=true, graph_optimization_level=\"all\", intra_op_num_threads=1, providers={1=\"cpu\"}}" , "{}"
Y.build_ort_session_options({}, { 'coreml' }, 4) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:341: attempt to index a number value (local 'defaults')"
Y.resolve_label_path({}, 'q', { '/a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:249: attempt to call a nil value (method 'lower')"
Y.resolve_named_resource('q', { '/a' }, { '.x' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:314: resource not found: q"
inf('p1', { 'coreml', 'cpu' }, true, { x = 1 }) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=true, x=1}"
inf('p1', { 'coreml', 'cpu' }, false) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=false}"
inf('p1', { 'coreml' }, 5) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=true}"
inf('p1', { 'cpu' }, nil, nil) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=false}"
inf('p1', {}, nil) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=false}"
inf('p1', nil, true) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=true}"
inf('p1', 'cpu', true) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"p1\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=true}"
inf(nil, { 'cpu' }, true, { model_path = 'z' }) => "in{} on{} ii{1=1} oi{1=1} oi{1=2}" , "{input_name=\"images\", input_shape={1=1, 2=3, 3=640, 4=640}, model_path=\"z\", outputs={1={name=\"o1\", shape={1=1, 2=84}}, 2={name=\"o2\", shape={1=1, 2=84}}}, providers={1=\"cpu\"}, used_coreml=true}"
Y.enrich_detection({ box = { 1, 2, 11, 22 } }, M, { 'a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:110: attempt to perform arithmetic on a nil value (field 'class_id')"
Y.resolve_named_resource('q', { '/a' }, { '.x' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:314: resource not found: q"
debug.getinfo(Y.resolve_named_resource, 'u').nparams => ?
debug.getinfo(Y.resolve_label_path, 'u').nparams => ?
debug.getinfo(Y.build_ort_session_options, 'u').nparams => ?
debug.getinfo(Y.normalize_task, 'u').nparams => ?
debug.getinfo(Y.normalize_provider_list, 'u').nparams => ?
debug.getinfo(Y.parse_detect_options, 'u').nparams => ?
debug.getinfo(Y.parse_classify_options, 'u').nparams => ?
debug.getinfo(Y.load_class_names_from_file, 'u').nparams => ?
debug.getinfo(Y.resolve_image_object, 'u').nparams => ?
debug.getinfo(Y.resolve_image_input, 'u').nparams => ?
debug.getinfo(Y.copy_decoder_schema_overrides, 'u').nparams => ?
rec(function(t) return Y.build_ort_session_options({}, t) end) => ?
rec(function(t) return Y.build_ort_session_options({}, {}, t) end) => "intra_op_num_threads graph_optimization_level" , "{fallback_to_cpu=true, graph_optimization_level=\"all\", intra_op_num_threads=1, providers={1=\"cpu\"}}" , "{}"
rec(function(t) return Y.build_ort_session_options({}, {}, {}, t) end) => "" , "{fallback_to_cpu=true, graph_optimization_level=\"all\", intra_op_num_threads=1, providers={1=\"cpu\"}}" , "{}"
Y.build_ort_session_options({ threads = 3, fallback_to_cpu = false, providers = { 'coreml', 'cpu' } }) => {fallback_to_cpu=false, graph_optimization_level="all", intra_op_num_threads=3, providers={1="coreml", 2="cpu"}}
Y.build_ort_session_options({ providers = 'coreml' }) => {fallback_to_cpu=true, graph_optimization_level="all", intra_op_num_threads=1, providers={1="coreml"}}
Y.build_ort_session_options() => {fallback_to_cpu=true, graph_optimization_level="all", intra_op_num_threads=1, providers={1="cpu"}}
Y.build_ort_session_options({}, { 'coreml' }) => {fallback_to_cpu=true, graph_optimization_level="all", intra_op_num_threads=1, providers={1="cpu"}}
Y.build_ort_session_options({}, { 'coreml' }, { threads = 4, providers = { 'cpu' }, fallback_to_cpu = false }) => {fallback_to_cpu=true, graph_optimization_level="all", intra_op_num_threads=1, providers={1="cpu"}}
rec(function(t) return Y.parse_detect_options({}, t) end) => "" , "{class_aware=true}" , "{}"
rec(function(t) return Y.parse_classify_options({}, t) end) => "" , "{return_logits=false, topk=5}" , "{}"
Y.parse_classify_options({}, 7) => {return_logits=false, topk=5}
Y.parse_classify_options() => {return_logits=false, topk=5}
Y.parse_classify_options({ topk = 0, apply_softmax = false, return_logits = true }) => {return_logits=true, topk=0}
Y.parse_detect_options() => {class_aware=true}
Y.parse_detect_options({ conf = 0.3, confidence = 0.6, class_aware = false, class_ids = { 1 } }) => {class_aware=false, class_ids={1=1}, confidence=f:0.6}
Y.parse_detect_options({ class_agnostic = false, class_aware = false }) => {class_aware=true}
Y.parse_detect_options({ class_agnostic = true, class_aware = true }) => {class_aware=false}
Y.normalize_task() => "detect"
Y.normalize_task('') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: "
Y.normalize_task('segment') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: segment"
Y.normalize_task('segmentation') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: segmentation"
Y.normalize_task('seg') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: seg"
Y.normalize_task('cls') => "classify"
Y.normalize_task('classification') => "classify"
Y.normalize_task('detection') => "detect"
Y.normalize_task('keypoint') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: keypoint"
Y.normalize_task('obb') => "obb"
Y.normalize_task(5) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: 5"
Y.normalize_task('pose', 'x') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:417: unsupported yolo task: pose"
Y.normalize_provider_list({ 'cpu', 'cpu', 5 }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:291: providers[3] must be a non-empty string"
Y.normalize_provider_list(5) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:285: providers must be a string or string array"
Y.normalize_provider_list('') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:280: providers must not be an empty string"
rec(function(t) return Y.resolve_label_path(t) end) => ?
Y.resolve_label_path('q', { '/a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:249: attempt to index a nil value (local 'presets')"
Y.resolve_label_path('q.txt', { '/a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:249: attempt to index a nil value (local 'presets')"
Y.resolve_label_path('', { '/a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:249: attempt to index a nil value (local 'presets')"
Y.resolve_label_path() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:249: attempt to index a nil value (local 'presets')"
Y.resolve_named_resource() => nil
Y.resolve_named_resource('q') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:314: resource not found: q"
Y.resolve_named_resource('q', '/a') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:314: resource not found: q"
Y.resolve_named_resource('/q', { '/a' }) => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:314: resource not found: /q"
Y.resolve_named_resource('', { '/a' }) => nil
Y.load_class_names_from_file('/no/such') => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:190: class_names file is empty: /no/such"
Y.load_class_names_from_file() => ERR "/var/mobile/Media/1ferver/lua/yolo_backend_common.lua:180: bad argument #1(file_name) to field 'reads' (string expected, got nil)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

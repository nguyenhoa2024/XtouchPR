-- What the functions of screen.* say to wrong arguments: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 2000 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
function T(...) local o = {} for i = 1, select('#', ...) do local v = select(i, ...) o[i] = math.type(v) or type(v) end return table.concat(o, ' ') end
function E(f) local ok, e = pcall(f) return ok or e end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
E(function() local a = screen.get_color() end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #1(x) to field 'get_color' (number expected, got no value)"
E(function() local a = screen.get_color('x', 1) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #1(x) to field 'get_color' (number expected, got string)"
E(function() local a = screen.get_color(1, 'x') end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color' (number expected, got string)"
E(function() local a = screen.get_color(1) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color' (number expected, got no value)"
E(function() local a = screen.get_color(1, nil) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color' (number expected, got nil)"
E(function() local a = screen.get_color(1, {}) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color' (number expected, got table)"
E(function() local a = screen.get_color_rgb(1) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color_rgb' (number expected, got no value)"
E(function() local a = screen.get_color_rgb(1, {}) end) => "[string \"return E(function() local a = screen.get_colo...\"]:1: bad argument #2(y) to field 'get_color_rgb' (number expected, got table)"
E(function() local a = screen.is_colors() end) => "[string \"return E(function() local a = screen.is_color...\"]:1: bad argument #1(colors) to field 'is_colors' (table expected, got no value)"
E(function() local a = screen.is_colors(5) end) => "[string \"return E(function() local a = screen.is_color...\"]:1: bad argument #1(colors) to field 'is_colors' (table expected, got integer)"
E(function() local a = screen.is_colors({}, 'x') end) => "[string \"return E(function() local a = screen.is_color...\"]:1: bad argument #2(color_sim) to field 'is_colors' (opt.number expected, got string)"
E(function() local a = screen.is_colors({ { 1, 1, 0 } }, 'x') end) => "[string \"return E(function() local a = screen.is_color...\"]:1: bad argument #2(color_sim) to field 'is_colors' (opt.number expected, got string)"
E(function() local a = screen.find_color() end) => "[string \"return E(function() local a = screen.find_col...\"]:1: bad argument #1(color) to field 'find_color' (integer.table expected, got no value)"
E(function() local a = screen.find_color(5) end) => ?
E(function() local a = screen.find_color({}, 'x') end) => "[string \"return E(function() local a = screen.find_col...\"]:1: bad argument #2(color_sim) to field 'find_color' (opt.number expected, got string)"
E(function() local a = screen.find_image() end) => "[string \"return E(function() local a = screen.find_ima...\"]:1: bad argument #1(image) to field 'find_image' (string.image expected, got no value)"
E(function() local a = screen.find_image(5) end) => "[string \"return E(function() local a = screen.find_ima...\"]:1: bad argument #1(image) to field 'find_image' (string.image expected, got number)"
E(function() local a = screen.image(1, 2, 3) end) => ?
E(function() local a = screen.image('x') end) => "[string \"return E(function() local a = screen.image('x...\"]:1: bad argument #1(left) to field 'image' (opt.integer expected, got string)"
E(function() local a = screen.keep(5) end) => "[string \"return E(function() local a = screen.keep(5) ...\"]:1: bad argument #1(keep) to field 'keep' (opt.boolean expected, got integer)"
E(function() local a = screen.init() end) => "[string \"return E(function() local a = screen.init() e...\"]:1: bad argument #1(orien) to field 'init' (number expected, got no value)"
E(function() local a = screen.init('x') end) => "[string \"return E(function() local a = screen.init('x'...\"]:1: bad argument #1(orien) to field 'init' (number expected, got string)"
E(function() local a = screen.init(9) end) => true
E(function() local a = screen.rotate_xy() end) => "[string \"return E(function() local a = screen.rotate_x...\"]:1: bad argument #1(x) to field 'rotate_xy' (number expected, got no value)"
E(function() local a = screen.rotate_xy(1, 2) end) => "[string \"return E(function() local a = screen.rotate_x...\"]:1: bad argument #3(orien) to field 'rotate_xy' (integer expected, got no value)"
E(function() local a = screen.rotate_xy(1, 2, 'x') end) => "[string \"return E(function() local a = screen.rotate_x...\"]:1: bad argument #3(orien) to field 'rotate_xy' (integer expected, got string)"
E(function() local a = screen.rotate_xy(1, 2, 9) end) => true
E(function() local a = screen.unrotate_xy() end) => "[string \"return E(function() local a = screen.unrotate...\"]:1: bad argument #1(x) to field 'unrotate_xy' (number expected, got no value)"
E(function() local a = screen.unrotate_xy(1, 2, 9) end) => true
E(function() local a = screen.ocr_text(1) end) => "[string \"return E(function() local a = screen.ocr_text...\"]:1: bad argument #2(start_y) to field 'ocr_text' (number expected, got no value)"
E(function() local a = screen.ocr_text('x') end) => "[string \"return E(function() local a = screen.ocr_text...\"]:1: bad argument #1(start_x) to field 'ocr_text' (number expected, got string)"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

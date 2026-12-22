-- TouchSprite style global names, pos, color, functor. See compat.h.
-- Start-up only makes one small forwarder per name; the code below (BODY) is compiled at the first call of any of them.
-- What each function does with odd arguments was measured on the original (tests/compat/ts_*.lua); lines marked "documented" follow helpdoc.touchsprite.com and were not measured.
local P, N = ...
local BODY = [==[
local P, N, M, pos = ...
local screen, touch, app, device, sys, file, key, image, json, clear, utils, clipboard, ftp, io, os, table, utf8, httpGet = M.screen, M.touch, M.app, M.device, M.sys, M.file, M.key, M.image, M.json, M.clear, M.utils, M.clipboard, M.ftp, M.io, M.os, M.table, M.utf8, M.httpGet
local type, tostring, tonumber, select, error, pcall, ipairs, pairs, rawget, setmetatable, getmetatable, math, floor = type, tostring, tonumber, select, error, pcall, ipairs, pairs, rawget, setmetatable, getmetatable, math, math.floor
local I = {}

-- ---------- arguments ----------
local function kind(v, n, i) if v == nil then return i <= n and 'nil' or 'no value' end return math.type(v) or type(v) end
-- Functions the original wrote in Lua report without a position and without their name; those it wrote in C ("in C" below) with both.
local function bad(i, want, v, n) error(("bad argument #%d to '?' (%s expected, got %s)"):format(i, want, kind(v, n, i)), 0) end
local function num(i, v, n) if type(v) == 'number' then return v end local x = type(v) == 'string' and tonumber(v) if x then return x end return bad(i, 'number', v, n) end
local function str(i, v, n) if type(v) == 'string' then return v elseif type(v) == 'number' then return tostring(v) end return bad(i, 'string', v, n) end
local function tab(i, v, n) if type(v) == 'table' then return v end return bad(i, 'table', v, n) end
local function flag(i, v, n) if type(v) == 'boolean' then return v end return bad(i, 'boolean', v, n) end
local function optnum(i, v, n, d) if v == nil then return d end if type(v) == 'number' then return v end local x = type(v) == 'string' and tonumber(v) if x then return x end return bad(i, 'opt.number', v, n) end
local function optstr(i, v, n, d) if v == nil then return d end if type(v) == 'string' or type(v) == 'number' then return tostring(v) end return bad(i, 'opt.string', v, n) end
local function cstr(fn, v, n) if type(v) == 'string' then return v elseif type(v) == 'number' then return tostring(v) end local t = v == nil and (n > 0 and 'nil' or 'no value') or type(v) error(("bad argument #1 to '%s' (string expected, got %s)"):format(fn, t), 3) end
local function cnum(fn, v, n) local x = tonumber(v) if x and (type(v) == 'number' or type(v) == 'string') then return x end local t = v == nil and (n > 0 and 'nil' or 'no value') or type(v) error(("bad argument #1 to '%s' (number expected, got %s)"):format(fn, t), 3) end
-- `module.fn` of the original with the name of the parameter in the message.
local function named(i, name, fn, want, v, n) error(("bad argument #%d(%s) to '%s' (%s expected, got %s)"):format(i, name, fn, want, kind(v, n, i)), 0) end
local function namednum(i, name, fn, v, n) local x = (type(v) == 'number' or type(v) == 'string') and tonumber(v) if x then return x end return named(i, name, fn, 'number', v, n) end
-- Modules written by other parts are looked up when called. No such function here: nil, reason.
local function find(t, ...) for i = 1, select('#', ...) do local f = t and rawget(t, (select(i, ...))) if type(f) == 'function' then return f end end end
local function use(name, t, ...) local f = find(t, ...) if f then return f end return function() return nil, name .. ': not available on this device' end end
-- Functions documented without a return value: nothing on success, nil + reason otherwise.
local function quiet(ok, e) if ok or (ok == nil and e == nil) then return end return nil, e end
local function resource(p) if p:sub(1, 1) == '/' or not XXT_RES_PATH then return p end return XXT_RES_PATH .. '/' .. p end
local home = tostring(XXT_HOME_PATH or '.'):gsub('/*$', '/')

-- ---------- screen ----------
-- Several pixels of one answer have to come from one picture; a screen the script already keeps stays kept.
local function hold() if screen.is_keeped() then return nil end screen.keep(true) return setmetatable({}, { __close = function() screen.keep(false) end }) end
local scale                                                                  -- setScreenScale(true, w, h)
local function sx(x) return scale and floor(x * scale[1]) or floor(x) end
local function sy(y) return scale and floor(y * scale[2]) or floor(y) end
local function pixel(x, y) x, y = floor(x), floor(y) local w, h = P.view_size() if not (x >= 0 and y >= 0 and x < w and y < h) then return 0 end return screen.get_color(x, y) end
I.pixel = pixel
function I.pixels(x1, y1, x2, y2) local held <close> = hold() return pixel(x1, y1), pixel(x2, y2) end

function I.keepScreen(...) local v, n = ..., select('#', ...) if v ~= nil and type(v) ~= 'boolean' then named(1, 'keep', 'screen.keep', 'opt.boolean', v, n) end screen.keep(v ~= false) end
function I.getColor(...) local x, y = ... local n = select('#', ...) x = namednum(1, 'x', 'screen.get_color', x, n) y = namednum(2, 'y', 'screen.get_color', y, n) return pixel(sx(x), sy(y)) end
function I.getColorRGB(...)
  local x, y = ... local n = select('#', ...) x = namednum(1, 'x', 'screen.get_color_rgb', x, n) y = namednum(2, 'y', 'screen.get_color_rgb', y, n)
  local c = pixel(sx(x), sy(y)) return c >> 16 & 255, c >> 8 & 255, c & 255
end
local function near(x, y, c, degree) return N.similarity(pixel(x, y), floor(c)) >= math.min(degree, 100) end
function I.isColor(...) local x, y, c, d = ... local n = select('#', ...) x, y, c, d = num(1, x, n), num(2, y, n), num(3, c, n), optnum(4, d, n, 95) return near(x, y, c, d) end
local function all_colors(list, d)
  if #list == 0 then error('提交数据表为空', 0) end
  local held <close> = hold()
  for i, p in ipairs(list) do
    local x, y, c = tonumber(p[1]), tonumber(p[2]), tonumber(p[3]) if not (x and y and c) then error('提交的内容有异常数据:' .. i, 0) end
    if not near(x, y, c, d) then return false end
  end
  return true
end
function I.multiColor(...) local t, d = ... local n = select('#', ...) return all_colors(tab(1, t, n), optnum(2, d, n, 95)) end
function I.multiColTap(...)                                                  -- documented: taps the last point when all of them match
  local t, d = ... local n = select('#', ...) if type(d) == 'table' then d = d.dim end
  if not all_colors(tab(1, t, n), optnum(2, d, n, 95)) then return false end
  local last = t[#t] local ok, e = I.tap(last[1], last[2]) if ok == nil and e then return nil, e end return true
end

-- 0, 0, 0, 0 is the whole screen. Every point of a multi-point search has to lie inside the region, so the first one gets a smaller region.
local function search(points, degree, l, t, r, b, all)
  points.find_all = all or nil degree = floor(math.max(0, math.min(100, degree)))
  if not l or (l == 0 and t == 0 and r == 0 and b == 0) then return screen.find_color(points, degree) end
  local w, h = P.view_size() l, t, r, b = math.max(0, floor(l)), math.max(0, floor(t)), math.min(w - 1, floor(r)), math.min(h - 1, floor(b))
  local x0, y0, minx, miny, maxx, maxy = tonumber(points[1][1]) or 0, tonumber(points[1][2]) or 0, 0, 0, 0, 0
  for i = 2, #points do local x, y = (tonumber(points[i][1]) or 0) - x0, (tonumber(points[i][2]) or 0) - y0 minx, miny, maxx, maxy = math.min(minx, x), math.min(miny, y), math.max(maxx, x), math.max(maxy, y) end
  l, t, r, b = l - minx, t - miny, r - maxx, b - maxy
  if l > r or t > b then if all then return {} end return -1, -1 end
  if r == 0 and b == 0 then                                                  -- only 0, 0 is left, which screen.find_color would read as the whole screen
    local held <close> = hold() for _, p in ipairs(points) do if N.similarity(pixel(p[1] - x0, p[2] - y0), floor(p[3])) < degree then if all then return {} end return -1, -1 end end
    if all then return { { 0, 0 } } end return 0, 0
  end
  return screen.find_color(points, degree, floor(l), floor(t), floor(r), floor(b))
end
local function region(first, n, ...) local o = { ... } for i = 1, 4 do o[i] = num(first + i - 1, o[i], n) end return o[1], o[2], o[3], o[4] end
function I.findColor(...) local c = ... return search({ { 0, 0, num(1, c, select('#', ...)) } }, 100) end                    -- further arguments are ignored, as in the original
function I.findColorFuzzy(...) local c, d = ... local n = select('#', ...) return search({ { 0, 0, num(1, c, n) } }, optnum(2, d, n, 100)) end
function I.findColorInRegion(...) local c, l, t, r, b = ... local n = select('#', ...) c = num(1, c, n) return search({ { 0, 0, c } }, 100, region(2, n, l, t, r, b)) end
function I.findColorInRegionFuzzy(...)
  local c, d, l, t, r, b = ... local n = select('#', ...) c, d = num(1, c, n), num(2, d, n) l, t, r, b = region(3, n, l, t, r, b)
  if scale then l, t, r, b = sx(l), sy(t), sx(r), sy(b) end
  local x, y = search({ { 0, 0, c } }, d, l, t, r, b) if scale and x ~= -1 then x, y = floor(x / scale[1]), floor(y / scale[2]) end return x, y
end
-- "x|y|color,x|y|color…" relative to the first color; anything else in the text is skipped, a fourth field too.
-- Also { color, x, y, color, x, y, color… } in place of the color and the text.
local function points_of(...)
  local c, text, n = ..., (select(2, ...)), select('#', ...)
  if type(c) == 'table' then
    if #c % 3 ~= 1 then error('传入点色不正确', 0) end
    local o = { { 0, 0, tonumber(c[1]) } }
    for i = 2, #c, 3 do o[#o + 1] = { tonumber(c[i]), tonumber(c[i + 1]), tonumber(c[i + 2]) } if #o[#o] ~= 3 then error('传入点色不正确', 0) end end
    if not o[1][3] then error('传入点色不正确', 0) end return o, 1
  end
  local o = { { 0, 0, num(1, c, n) } }
  for x, y, v in str(2, text, n):gmatch('(%-?%d+)%s*|%s*(%-?%d+)%s*|%s*(%w+)') do v = tonumber(v) if v then o[#o + 1] = { tonumber(x), tonumber(y), floor(v) } end end
  return o, 2
end
local function multi(all, ...)
  local n = select('#', ...) local o, used = points_of(...) local d, l, t, r, b = select(used + 1, ...)
  d = num(used + 1, d, n) l, t, r, b = region(used + 2, n, l, t, r, b) return o, d, search(o, d, l, t, r, b, all)
end
function I.findMultiColorInRegionFuzzy(...) local _, _, x, y = multi(false, ...) return x, y end
-- At most 100 results: { [1] = x, [2] = y, detail = { { color =, sim = }, … } }, one detail per point.
function I.findMultiColorInRegionFuzzyExt(...)
  local held <close> = hold() local points, _, list, e = multi(true, ...) if type(list) ~= 'table' then if list == -1 then return {} end return list, e end
  for i, r in ipairs(list) do
    local x, y, detail = r[1] or r.x, r[2] or r.y, {}
    for k, p in ipairs(points) do local c = pixel(x + p[1], y + p[2]) detail[k] = { color = c, sim = N.similarity(c, p[3]) } end
    list[i] = { x, y, detail = detail }
  end
  return list
end
function I.findMultiColorInRegionFuzzyByTable(...)
  local list, d, l, t, r, b = ... local n = select('#', ...)
  if type(list) ~= 'table' and math.type(list) ~= 'integer' then named(1, 'color', 'screen.find_color', 'integer.table', list, n) end
  if type(list) == 'table' and #list == 0 then error("bad argument #1 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)", 0) end
  d = optnum(2, d, n, 100) if l ~= nil then l, t, r, b = region(3, n, l, t, r, b) end return search(list, d, l, t, r, b)
end

-- Pictures: a name without a leading slash is taken from the res folder.
-- `alpha` (0 = none): pixels of this color in the picture are not compared.
local function find_picture(name, degree, l, t, r, b, alpha)
  degree = math.max(0, math.min(100, degree)) local pic = image.load_file(resource(name)) if not pic then return -1, -1 end
  local options = degree
  if alpha and alpha ~= 0 then
    local w, h = pic:size() local mask = image.new(w, h)
    for y = 0, h - 1 do for x = 0, w - 1 do if (pic:get_color(x, y) & 0xffffff) ~= alpha then mask:set_color(x, y, 0xffffff) end end end
    options = { confidence_threshold = degree, mask = mask }
  end
  local x, y if not l or (l == 0 and t == 0 and r == 0 and b == 0) then x, y = screen.find_image(pic, options) else x, y = screen.find_image(pic, options, floor(l), floor(t), floor(r), floor(b)) end
  pic:destroy() if options ~= degree then options.mask:destroy() end
  return x, y
end
function I.findImage(...)                                                    -- documented: (name[, x1, y1, x2, y2[, deviation 0..40000000]])
  local p, l, t, r, b, dev = ... local n = select('#', ...) p = str(1, p, n) if l ~= nil then l, t, r, b = region(2, n, l, t, r, b) end
  dev = optnum(6, dev, n, 0) return find_picture(p, dev > 0 and math.max(1, 95 * (1 - dev / 40000000)) or 95, l, t, r, b)
end
function I.findImageFuzzy(...) local p, d, a = ... local n = select('#', ...) return find_picture(str(1, p, n), num(2, d, n), nil, nil, nil, nil, optnum(3, a, n, 0)) end
function I.findImageInRegion(...) local p, l, t, r, b, a = ... local n = select('#', ...) p = str(1, p, n) l, t, r, b = region(2, n, l, t, r, b) return find_picture(p, 95, l, t, r, b, optnum(6, a, n, 0)) end
function I.findImageInRegionFuzzy(...)                                       -- documented: kind 3 = several names, separated by commas: x, y, index from 0
  local p, d, l, t, r, b, a, how = ... local n = select('#', ...) p, d = str(1, p, n), num(2, d, n) l, t, r, b = region(3, n, l, t, r, b) a, how = optnum(7, a, n, 0), optnum(8, how, n, 0)
  if how ~= 3 then return find_picture(p, d, l, t, r, b, a) end
  local held <close> = hold() local i = 0
  for name in p:gmatch('[^,]+') do local x, y = find_picture(name:match('^%s*(.-)%s*$'), d, l, t, r, b, a) if x ~= -1 then return x, y, i end i = i + 1 end return -1, -1
end
function I.imageOperMerge(...) local t, dest = ... local n = select('#', ...) tab(1, t, n) str(2, dest, n) return image.oper_merge(...) end

local function save(fn, name, quality, l, t, r, b)
  local pic, e if l then if scale then l, t, r, b = sx(l), sy(t), sx(r), sy(b) end pic, e = screen.image(floor(l), floor(t), floor(r), floor(b)) else pic, e = screen.image() end
  if not pic then return nil, fn .. ': ' .. tostring(e or 'no picture of the screen') end
  local path = resource(name) local ok, why if path:lower():match('%.jpe?g$') then ok, why = pic:save_to_jpeg_file(path, quality) else ok, why = pic:save_to_png_file(path) end
  pic:destroy() return quiet(ok or false, why)
end
function I.snapshot(...)                                                     -- documented: (name[, x1, y1, x2, y2[, quality]]), whole screen without coordinates
  local p, l, t, r, b, q = ... local n = select('#', ...) p = str(1, p, n) if l ~= nil then l, t, r, b = region(2, n, l, t, r, b) end return save('snapshot', p, optnum(6, q, n, 1), l, t, r, b)
end
function I.snapshotScreen(...) local p, q = ... local n = select('#', ...) return save('snapshotScreen', str(1, p, n), optnum(2, q, n, 1)) end
function I.snapshotRegion(...) local p, l, t, r, b, q = ... local n = select('#', ...) p = str(1, p, n) l, t, r, b = region(2, n, l, t, r, b) return save('snapshotRegion', p, optnum(6, q, n, 1), l, t, r, b) end
function I.snapAndSave(...)                                                  -- documented: into the photo album; one coordinate missing = the whole screen
  local l, t, r, b = ... local pic, e if l and t and r and b then pic, e = screen.image(floor(num(1, l, 4)), floor(num(2, t, 4)), floor(num(3, r, 4)), floor(num(4, b, 4))) else pic, e = screen.image() end
  if not pic then return nil, 'snapAndSave: ' .. tostring(e or 'no picture of the screen') end
  local ok, why = pic:save_to_album() pic:destroy() return quiet(ok or false, why)
end

-- init(orientation) or init(bundle id or "0", orientation): 0 home button below, 1 right, 2 left, 3 above.
function I.init(...) local a, b = ... local n = select('#', ...) local o = n > 1 and b ~= nil and num(2, b, n) or num(1, a, n) screen.init(floor(o)) end
-- Undocumented: accepts the numbers of init() and angles.
function I.rotateScreen(...)
  local a = ... a = num(1, a, select('#', ...)) if a < 0 or a > 3 then a = a % 360 a = a < 45 and 0 or a < 135 and 1 or a < 225 and 3 or a < 315 and 2 or 0 end screen.init(floor(a))
end
-- documented: coordinates of touches, single pixels, findColorInRegionFuzzy and snapshot are given for a screen of w x h.
function I.setScreenScale(...)
  local on, w, h = ... local n = select('#', ...) flag(1, on, n) if not on then scale = nil return end
  w, h = num(2, w, n), num(3, h, n) if not (w > 0 and h > 0) then error("bad argument #2 to '?' (a positive size expected)", 0) end
  local rw, rh = P.view_size() scale = { rw / w, rh / h }
end
function I.getScreenSize() return screen.size() end
function I.getScreenResolution() return screen.size() end
function I.getScreenColorBits() return 32 end
function I.setScreenResolution(...)
  local w, h = ... if type(w) == 'string' then local a, b = w:match('^%s*(%d+)%s*[xX*]%s*(%d+)%s*$') if a then w, h = tonumber(a), tonumber(b) elseif w == 'default' then return quiet(use('setScreenResolution', device, 'reset_resolution')()) end end
  local n = select('#', ...) w, h = num(1, w, n), num(2, h, n) return quiet(use('setScreenResolution', device, 'change_resolution')(w, h))
end

-- ---------- touch ----------
-- One touch object per finger number of the script; the engine picks a free finger, so these never take over one of touch.on.
local fingers = {}
local function press(id, x, y)
  local old = fingers[id] if old then fingers[id] = nil pcall(old.off, old) end
  local ok, t = pcall(touch.on, sx(x), sy(y)) if not ok then return nil, t end t:step_len(0) fingers[id] = t return t
end
local function hand(...) local a, b, c = ... local n = select('#', ...) if n >= 3 and c ~= nil then return num(1, a, n), num(2, b, n), num(3, c, n) end return 0, num(1, a, n), num(2, b, n) end      -- the finger number may be left out
function I.touchDown(...) local id, x, y = hand(...) local t, e = press(id, x, y) if not t then return nil, e end end
function I.touchMove(...) local id, x, y = hand(...) local t = fingers[id] if not t then return end local ok, e = pcall(t.move, t, sx(x), sy(y)) if not ok then return nil, e end end
function I.touchUp(...)
  local n, id, x, y = select('#', ...) if n == 0 then id = 0 elseif n == 1 then id = num(1, ..., n) else id, x, y = hand(...) end
  local t = fingers[id] if not t then return end fingers[id] = nil local ok, e if x then ok, e = pcall(t.off, t, sx(x), sy(y)) else ok, e = pcall(t.off, t) end if not ok then return nil, e end
end
-- Releases the finger also after Stop or an error in between.
local function gesture(x, y, body)
  local ok, t = pcall(touch.on, sx(x), sy(y)) if not ok then return nil, t end
  local done local guard <close> = setmetatable({}, { __close = function() if not done then pcall(t.off, t) end end })
  body(t) done = true t:off()
end
function I.tap(...)                                                          -- documented: (x, y[, ms = 50[, picture[, finger]]]) or (x, y, { ms = })
  local x, y, ms = ... local n = select('#', ...) x, y = num(1, x, n), num(2, y, n) if type(ms) == 'table' then ms = ms.ms end ms = optnum(3, ms, n, 50)
  return gesture(x, y, function() sys.msleep(ms) end)
end
function I.randomTap(...)                                                    -- documented: (x, y[, r = 5[, picture[, finger[, ms = 50]]]])
  local x, y, r, _, _, ms = ... local n = select('#', ...) x, y, r, ms = num(1, x, n), num(2, y, n), floor(math.abs(optnum(3, r, n, 5))), optnum(6, ms, n, 50)
  return I.tap(math.max(0, x + math.random(-r, r)), math.max(0, y + math.random(-r, r)), ms)
end
local function slide(x1, y1, x2, y2, step, ms, stop)
  if step <= 0 then step = 10 end
  return gesture(x1, y1, function(t)
    sys.msleep(20) t:step_len(math.max(1, floor(step))):step_delay(10):move(sx(x2), sy(y2))
    if stop then t:step_len(1):step_delay(16) for i = 1, 6 do t:move(sx(x2) + i % 2, sy(y2)) sys.msleep(30) end end                -- a resting finger ends the swing of a list
    sys.msleep(ms)
  end)
end
local function yes(v) return v == true or (type(v) == 'number' and v ~= 0) end
function I.moveTo(...)                                                       -- documented: (x1, y1, x2, y2[, step = 10[, ms = 50[, finger[, stop]]]]) or (x1, y1, x2, y2, { step =, ms =, stop = })
  local x1, y1, x2, y2, step, ms, index, stop = ... local n = select('#', ...) x1, y1, x2, y2 = region(1, n, x1, y1, x2, y2)
  if type(step) == 'table' then step, ms, stop = step.step, step.ms, step.stop elseif type(index) == 'table' then stop = index.stop end
  return slide(x1, y1, x2, y2, optnum(5, step, n, 10), optnum(6, ms, n, 50), yes(stop))
end
function I.moveTowards(...)                                                  -- documented: (x, y, angle, length[, step = 10]); 0 right, 90 up, 180 left
  local x, y, a, len, step = ... local n = select('#', ...) x, y, a, len = region(1, n, x, y, a, len) a = math.rad(a)
  return slide(x, y, x + len * math.cos(a), y - len * math.sin(a), optnum(5, step, n, 10), 50)
end
local function pinch(out, ...)                                               -- documented: (x1, y1, x2, y2[, step = 10])
  local x1, y1, x2, y2, step = ... local n = select('#', ...) x1, y1, x2, y2 = region(1, n, x1, y1, x2, y2) step = optnum(5, step, n, 10) if step <= 0 then step = 10 end
  local mx, my = (x1 + x2) / 2, (y1 + y2) / 2 local ux, uy = x1 - mx, y1 - my local r = math.sqrt(ux * ux + uy * uy) if r == 0 then return nil, 'the two points are the same' end ux, uy = ux / r, uy / r
  local near_ = math.min(r, 10) local from, to = near_, r if out then from, to = r, near_ end
  local ok, a = pcall(touch.on, sx(mx + ux * from), sy(my + uy * from)) if not ok then return nil, a end
  local b, done local guard <close> = setmetatable({}, { __close = function() if not done then pcall(a.off, a) if b then pcall(b.off, b) end end end })
  ok, b = pcall(touch.on, sx(mx - ux * from), sy(my - uy * from)) if not ok then local e = b b = nil return nil, e end
  a:step_len(0) b:step_len(0) sys.msleep(20) local steps = math.max(1, math.ceil(math.abs(to - from) / step))
  for i = 1, steps do local d = from + (to - from) * i / steps a:move(sx(mx + ux * d), sy(my + uy * d)) b:move(sx(mx - ux * d), sy(my - uy * d)) sys.msleep(10) end
  sys.msleep(50) done = true a:off() b:off()
end
function I.moveZoomIn(...) return pinch(false, ...) end                      -- fingers move apart
function I.moveZoomOut(...) return pinch(true, ...) end                      -- fingers move together
function I.catchTouchPoint(...)                                              -- documented: waits for one finger: x, y; for `count` fingers: { { x =, y = }, … }. Upright coordinates.
  local count = ... count = optnum(1, count, select('#', ...)) if not N.touch_watch(true) then return nil, 'catchTouchPoint: touches of the user cannot be read' end
  local guard <close> = setmetatable({}, { __close = function() N.touch_watch(false) end })
  local w, h = screen.size() local list = {}
  while #list < math.max(1, count or 1) do local x, y = N.touch_next() if x then list[#list + 1] = { x = floor(x * (w - 1) + 0.5), y = floor(y * (h - 1) + 0.5) } else sys.msleep(10) end end
  if count then return list end return list[1].x, list[1].y
end

-- ---------- keys, lock, text ----------
function I.pressHomeKey(...)                                                 -- documented: 0 down, 1 up; without a number one press
  local s = ... s = optnum(1, s, select('#', ...)) if s == 0 then return quiet(key.down('HOMEBUTTON')) elseif s then return quiet(key.up('HOMEBUTTON')) end return quiet(key.press('HOMEBUTTON'))
end
function I.doublePressHomeKey() local ok, e = key.press('HOMEBUTTON', 60) if not ok then return nil, e end sys.msleep(80) return quiet(key.press('HOMEBUTTON', 60)) end
function I.lockDevice() return quiet(use('lockDevice', device, 'lock_screen')()) end
function I.unlockDevice(...)                                                 -- documented: the passcode is typed when one is given
  local code = ... code = optstr(1, code, select('#', ...)) local ok, e = use('unlockDevice', device, 'unlock_screen')() if ok or not code or code == '' then return quiet(ok, e) end
  ok, e = key.send_text(code, 40) if not ok then return nil, e end key.send_text('\n') sys.msleep(600) if device.is_screen_locked() == false then return end return nil, 'unlockDevice: the device is still locked'
end
function I.deviceIsLock() local v, e = device.is_screen_locked() if v == nil then return nil, e end return v and 1 or 0 end
function I.resetIDLETimer() return quiet(device.reset_idle()) end
function I.shakeDevice() local a = M.accelerometer return quiet(use('shakeDevice', a, 'shake')()) end
function I.inputText(...)                                                    -- documented: \b, \r, \n and #ENTER# are keys; kind 2 types with the keyboard instead of pasting
  local s, how = ... local n = select('#', ...) s, how = str(1, s, n):gsub('#ENTER#', '\n'):gsub('\r\n?', '\n'), optnum(2, how, n, 0)
  if how == 2 then return quiet(key.send_text(s)) end
  local at = 1 while at <= #s do
    local a = s:find('\n', at, true) local part = s:sub(at, (a or #s + 1) - 1)
    if part ~= '' then local ok, e = sys.input_text(part) if not ok then return nil, e end end
    if not a then break end if part ~= '' then sys.msleep(60) end
    local ok, e = key.send_text('\n') if not ok then return nil, e end at = a + 1
  end
end
function I.inputStr(...) local s = ... return quiet(sys.input_text(str(1, s, select('#', ...)))) end
function I.copyText(...) local s = ... return quiet(clipboard.set(str(1, s, select('#', ...)))) end
function I.clipText() return clipboard.get() or '' end
I.readPasteboard = I.clipText
function I.writePasteboard(...)                                              -- documented: kind 1 = the picture with this name
  local s, how = ... local n = select('#', ...) s, how = str(1, s, n), optnum(2, how, n, 0) if how ~= 1 then return quiet(clipboard.set(s)) end
  local pic, e = image.load_file(resource(s)) if not pic then return nil, e end local ok, why = clipboard.set_image(pic) pic:destroy() return quiet(ok, why)
end
function I.clearPasteboard() return quiet(clear.pasteboard()) end

-- ---------- applications ----------
function I.runApp(...) local b = cstr('runApp', ..., select('#', ...)) return app.run(b) end                        -- 0 = started
function I.appRun(...) local b = ... return app.run(str(1, b, select('#', ...))) end
function I.closeApp(...)                                                     -- documented: kind 1 = leave it as from the app switcher, "*" = all
  local b, how = ... local n = select('#', ...) b, how = str(1, b, n), optnum(2, how, n, 0) if b == '' then return nil, 'closeApp: empty bundle identifier' end
  if how == 1 or b == '*' then return quiet(app.quit(b)) end return quiet(app.close(b))
end
function I.appKill(...) local b = ... b = str(1, b, select('#', ...)) if b == '' then return nil, 'appKill: empty bundle identifier' end return quiet(app.close(b)) end
local function bit(v, e) if v == nil then return nil, e end return v and 1 or 0 end
function I.appIsRunning(...) local b = ... return bit(app.is_running(str(1, b, select('#', ...)))) end
I.appRunning = I.appIsRunning
function I.frontAppBid() return app.front_bid() or '' end
function I.isFrontApp(...) local b = ... b = str(1, b, select('#', ...)) local f, e = app.front_bid() if not f then return nil, e end return f == b and 1 or 0 end
function I.appBundlePath(...) local b = ... return app.bundle_path(str(1, b, select('#', ...))) end
function I.appDataPath(...) local b = ... return app.data_path(str(1, b, select('#', ...))) or '' end
function I.getAppName(...) return app.localized_name(cstr('getAppName', ..., select('#', ...))) end
function I.getInstalledApps() return app.bundles() end
function I.getUserApp()                                                      -- documented: identifiers of the applications the user installed
  local all, e = app.bundles() if not all then return nil, e end local o = {}
  for _, b in ipairs(all) do local p = app.bundle_path(b) if p and p:find('/containers/Bundle/Application/', 1, true) then o[#o + 1] = b end end return o
end
function I.ipaInstall(...) local p = ... p = str(1, p, select('#', ...)) local ok, e = app.install(resource(p)) if ok == true or ok == 1 then return 1 end return 0, e end      -- documented: 1 installed, 0 not
function I.ipaUninstall(...) local b = ... b = str(1, b, select('#', ...)) if b == '' then return 0, 'ipaUninstall: empty bundle identifier' end local ok, e = app.uninstall(b) if ok == true then return 1 end return 0, e end
function I.openURL(...) local u = ... u = str(1, u, select('#', ...)):match("^'?(.-)'?$") return quiet(app.open_url(u)) end
function I.getProcess()
  local all, e = app.all_procs() if not all then return nil, e end local o = {}
  for i, p in ipairs(all) do local t = {} for k, v in pairs(p) do t[k] = v end t.id, t.pid = p.pid, nil o[i] = t end return o
end
I.getProccess = I.getProcess
function I.changeSpeed(...) return use('changeSpeed', app, 'set_speed_add')(...) end
function I.fakeGPS(...) return use('fakeGPS', M.gps, 'fake')(...) end
function I.bypass_jetsam() return nil, 'bypass_jetsam: refused, the memory limit of the system stays in force' end
-- The original itself no longer has these.
function I.memoryRead() error('app.mem_read has been removed for policy reasons', 0) end
function I.memorySearch() error('app.mem_find has been removed for policy reasons', 0) end
function I.memoryWrite() error('app.mem_write has been removed for policy reasons', 0) end

-- ---------- device ----------
local function switch(name, what) return function(...)
  local on = ... on = flag(1, on, select('#', ...)) if on then return quiet(use(name, device, what .. '_on', 'turn_on_' .. what)()) end return quiet(use(name, device, what .. '_off', 'turn_off_' .. what)())
end end
I.setWifiEnable, I.setBTEnable, I.setCellularDataEnable, I.setVPNEnable = switch('setWifiEnable', 'wifi'), switch('setBTEnable', 'bluetooth'), switch('setCellularDataEnable', 'data'), switch('setVPNEnable', 'vpn')
function I.setAirplaneMode(...) local on = ... on = flag(1, on, select('#', ...)) return quiet(use('setAirplaneMode', device, on and 'airplane_mode_on' or 'airplane_mode_off', on and 'turn_on_airplane' or 'turn_off_airplane')()) end
function I.setRotationLockEnable(...) local on = ... on = flag(1, on, select('#', ...)) return quiet(use('setRotationLockEnable', device, on and 'lock_orien' or 'unlock_orien')()) end
function I.setDeviceOrient(...) local o = ... return quiet(use('setDeviceOrient', app, 'set_orien')(floor(num(1, o, select('#', ...))))) end
function I.connectToWifi(...) local s, p = ... local n = select('#', ...) s, p = str(1, s, n), optstr(2, p, n) return quiet(device.join_wifi(s, p)) end
function I.getBacklightLevel() return device.brightness() end
function I.setBacklightLevel(...) return quiet(device.set_brightness(math.max(0, math.min(1, cnum('setBacklightLevel', ..., select('#', ...)))))) end
function I.setVolumeLevel(...) return quiet(device.set_volume(cnum('setVolumeLevel', ..., select('#', ...)))) end
function I.setAutoLockTime(...) local m = ... return quiet(device.set_autolock_time(floor(num(1, m, select('#', ...))))) end
function I.vibrator() return quiet(use('vibrator', device, 'vibrator', 'vibrate')()) end
function I.notifyVibrate() return I.vibrator() end
local function play(p) if p == '' then return quiet(device.stop_sound()) end return quiet(device.play_sound(resource(p))) end
function I.playAudio(...) local p = ... return play(str(1, p, select('#', ...))) end                                  -- documented: "" stops
function I.notifyVoice(...) local p = ... return play(str(1, p, select('#', ...))) end
function I.getOSVer() return sys.version() end
function I.getOSType() return 'ios' end
function I.getTSVer() return (sys.zeversion or sys.version)() end
I.getVersion = I.getTSVer
function I.getDeviceID() return device.udid() or device.vendor_id() end      -- without the right to ask for the UDID: the identifier iOS gives this app
function I.getDeviceType() local t = tostring(device.type() or '') return t:find('^iPod') and 0 or t:find('^iPad') and 2 or 1 end
local TURN = { portrait = 0, landscape_left = 1, landscape_right = 2, portrait_upside_down = 3 }                      -- UIDeviceOrientationLandscapeLeft: home button on the right
function I.getDeviceOrient() local a = tonumber(device.front_orien()) or 0 if a > 3 then a = 0 end return { app = a, dev = TURN[device.orientation()] or a } end
function I.batteryStatus()                                                   -- documented: { charging = 0 | 1, level = 0..100 }; the original stops with an error here
  local l, e = device.battery_level() if not l then return nil, e end local s = device.battery_state() return { charging = (s == 'Charging' or s == 'Full') and 1 or 0, level = floor(l * 100 + 0.5) }
end
function I.getMemoryInfo() return { free = sys.available_memory(), total = sys.total_memory() } end                   -- MB
function I.getVPNStatus()
  local v = M.vpnconf or {} local s = v.status and v.status() if s then return { active = s.connected == true, status = s.text or '' } end
  return { active = device.is_vpn_on and device.is_vpn_on() == true or false, status = '' }
end
function I.whoAmI() return 0 end
function I.deviceIsAuth() return 1 end                                       -- scripts only run while this app is activated
function I.checkScriptAuth() return 'lua' end
function I.showFloatButton() end                                             -- no floating button: nothing to show, as in the original
function I.userPath() return home end
I.XXTHomeDirectory = I.userPath

-- ---------- network ----------
function I.getNetTime(...) return sys.net_time(...) end                      -- 0 = no answer
function I.getNetIP()                                                        -- address seen from outside, '' = no answer
  for _, u in ipairs { 'https://api.ipify.org', 'https://ifconfig.me/ip', 'https://icanhazip.com' } do
    local ip = httpGet(u, 5) ip = type(ip) == 'string' and ip:match('^%s*([%x%.:]+)%s*$') if ip and ip:find('[%.:]') then return ip end
  end
  return ''
end
function I.ftpGet(...) local u, p = ... local n = select('#', ...) str(1, u, n) str(2, p, n) return ftp.download(...) end      -- (address, local file, …), the arguments of ftp.download
function I.ftpPut(...) local u, p = ... local n = select('#', ...) str(1, u, n) str(2, p, n) return ftp.upload(...) end
function I.ftpFileSize(...) local u = ... str(1, u, select('#', ...)) return use('ftpFileSize', ftp, 'size')(...) end

-- ---------- time, messages ----------
function I.mSleep(...) local ms = ... ms = namednum(1, 'millisecond', 'sys.msleep', ms, select('#', ...)) if ms > 0 then sys.msleep(ms) end end
function I.mTime() return floor(sys.mtime()) end
function I.toast(text) sys.toast(tostring(text)) end
function I.notifyMessage(...) local s = ... return quiet(sys.toast(str(1, s, select('#', ...)))) end
function I.dialogRet(...)                                                    -- documented: (text, button 0, button 1, button 2, seconds) → number of the button, 3 = time is up
  local s, b0, b1, b2, sec = ... local n = select('#', ...) s = str(1, s, n)
  local function label(b) if b == nil or b == 0 then return '' end return tostring(b) end return sys.alert(s, optnum(5, sec, n, 0), '', label(b0), label(b1), label(b2))
end
function I.dialogInput(...)                                                  -- documented: (title, hints separated by "#", button) → one text per hint
  local title, hints, button = ... local n = select('#', ...) title, hints, button = str(1, title, n), optstr(2, hints, n, ''), optstr(3, button, n, '确定')
  local a, b = hints:match('^(.-)#(.*)$') if not a then local t, e = sys.input_box(title, '', hints, '', button) if t == nil then return nil, e end return t end
  local x, y = sys.input_box(title, '', { a, b }, { '', '' }, button) return x, y
end

-- ---------- logs ----------
local logs = {}
local function where() local ok, i = pcall(M.debug.getinfo, 5, 'l') return ok and i and i.currentline or 0 end
local function filled(v) v = type(v) == 'table' and table.deep_dump(v) or tostring(v) if not v:find('[', 1, true) then return v end return (v:gsub('%[DATE%]', os.date('[%Y-%m-%d %H:%M:%S]')):gsub('%[LINE%]', ('[%d]'):format(where()))) end
local function log_path(name) name = name:gsub('[/%z]', '_') return (XXT_LOG_PATH or '.') .. '/' .. name .. '.log' end
local function append(path, line) local f, e = io.open(path, 'ab') if not f then return nil, e end f:write(line, '\n') f:close() end
function I.log(...) local v, name = ... local n = select('#', ...) name = optstr(2, name, n, '脚本日志') local line = filled(v) return append(log_path(name), line) end      -- documented: log/<name>.log
function I.initLog(...)                                                      -- documented: 0 <name>.log, 1 <name>_<time>.log, 2 and 3 a log server of TouchSprite
  local name, how = ... local n = select('#', ...) name, how = str(1, name, n), optnum(2, how, n, 0) if how == 2 or how == 3 then logs[name] = false return nil, 'initLog: the log server of TouchSprite is not supported' end
  logs[name] = log_path(how == 1 and name .. '_' .. os.time() or name)
end
function I.wLog(...) local name, v = ... name = str(1, name, select('#', ...)) if logs[name] == false then return nil, 'wLog: the log server of TouchSprite is not supported' end local line = filled(v) return append(logs[name] or log_path(name), line) end
function I.closeLog(...) local name = ... logs[str(1, name, select('#', ...))] = nil end
function I.sysLog(...) local v = ... local line = filled(v) sys.log(line) end
function I.logDebug(...) local v = ... local line = filled(v) sys.log('[DEBUG] ' .. line) end
function I.NSLog(...) local f = ... if select('#', ...) > 1 and type(f) == 'string' then local ok, s = pcall(string.format, f:gsub('%%@', '%%s'), select(2, ...)) if ok then f = s end end sys.log(tostring(f)) end

-- ---------- files ----------
local function digest(fn, method) return function(...) local p = cstr(fn, ..., select('#', ...)) if file.exists(p) ~= 'file' then return '' end return P.hash(p, method) or '' end end
I.md5File, I.sha1File, I.sha256File = digest('md5File', 'md5'), digest('sha1File', 'sha1'), digest('sha256File', 'sha256')
function I.sha512File(...) local p = cstr('sha512File', ..., select('#', ...)) if file.exists(p) ~= 'file' then return '' end local f = find(file, 'sha512') if f then return f(p) or '' end local s = file.read(p) return s and utils.sha512(s) or '' end
function I.crc32File(...) local p = cstr('crc32File', ..., select('#', ...)) if file.exists(p) ~= 'file' then return 0 end local v = P.hash(p, 'crc32') return type(v) == 'string' and tonumber(v, 16) or v or 0 end
function I.md5String(...) return utils.md5(cstr('md5String', ..., select('#', ...))) end
function I.isFileExist(...) local p = ... p = str(1, p, select('#', ...)) return p ~= '' and file.exists(p) and true or false end
function I.delFile(...) local p = ... p = str(1, p, select('#', ...)) if file.exists(p) == 'file' then os.remove(p) end end      -- single files only, no answer
function I.readFile(...)
  local p = ... local f = io.open(str(1, p, select('#', ...)), 'rb') if not f then return nil end local s, e = f:read('a') f:close() if not s then error((tostring(e):gsub('^.*: ', '')), 0) end
  if s ~= '' and s:sub(-1) ~= '\n' then s = s .. '\n' end local o = {} for line in s:gmatch('([^\n]*)\n') do o[#o + 1] = line end return o
end
function I.readFileString(...) local p = ... local f = io.open(str(1, p, select('#', ...)), 'rb') if not f then return nil end local s = f:read('a') f:close() return s end
local function put(p, s) local f = io.open(p, 'wb') if not f then return false end local ok = f:write(s) ok = f:close() and ok return ok and true or false end
function I.writeFileString(...) local p, s = ... local n = select('#', ...) p, s = str(1, p, n), str(2, s, n) return put(p, s) end      -- always replaces; further arguments are ignored
function I.writeFile(...)                                                    -- lines joined by \r\n; with a wrong element the file is left empty
  local p, t = ... local n = select('#', ...) p, t = str(1, p, n), tab(2, t, n)
  for i = 1, #t do if type(t[i]) ~= 'string' and type(t[i]) ~= 'number' then if put(p, '') then error(("invalid value (%s) at index %d in table for 'concat'"):format(type(t[i]), i), 0) end return false end end
  return put(p, table.concat(t, '\r\n'))
end
function I.plistRead(...) local p = cstr('plistRead', ..., select('#', ...)) if not file.exists(p) then return nil, 'plist.read: file not found.' end return (M.plist.read(p)) end
function I.plistWrite(...)
  local p, t = ... local n = select('#', ...) if type(p) ~= 'string' then named(1, 'file_name', 'plist.write', 'string', p, n) end if type(t) ~= 'table' then named(2, 'table', 'plist.write', 'table', t, n) end
  return M.plist.write(p, t) and true or false
end

-- ---------- tables, text, numbers ----------
function I.jsonEncode(...)
  if select('#', ...) == 0 then error("bad argument #1 to 'jsonEncode' (expected 1 argument)", 2) end return json.encode((...))
end
function I.jsonDecode(...) local s = ... if type(s) ~= 'string' then named(1, 'json', 'json.decode', 'string', s, select('#', ...)) end return json.decode(s) end
function I.strSplit(...)                                                     -- (text[, separator[, number of the first piece kept]]); the pieces before it move to 0, -1…
  local s, sep, first = ... local n = select('#', ...) s, sep, first = str(1, s, n), optstr(2, sep, n, '@'), optnum(3, first, n, 1)
  if sep == '' then error("bad argument #1 to 'split' (separator cannot be empty)", 0) end
  first = math.tointeger(first) if not first then error("bad argument #2 to '?' (number has no integer representation)", 0) end
  local o, at, k = {}, 1, 1
  while true do local a, b = s:find(sep, at, true) local i = k - first + 1 if i >= 1 then o[i] = s:sub(at, (a or #s + 1) - 1) end if not a then return o end at, k = b + 1, k + 1 end
end
function I.getStrNum(...) local s = cstr('getStrNum', ..., select('#', ...)) return utf8.len(s) or #s end               -- number of characters
function I.getRndNum() return P.random32() & 0xffffffff end                  -- arguments are ignored
local function trunc(v) return math.tointeger(v < 0 and math.ceil(v) or floor(v)) or v end
function I.intToRgb(...) local c = ... c = num(1, c, select('#', ...)) return trunc(c / 65536), trunc(c / 256) % 256, c % 256 end
function I.rgbToInt(...) local r, g, b = ... local n = select('#', ...) r, g, b = num(1, r, n), num(2, g, n), num(3, b, n) return r * 65536 + g * 256 + b end
function I.deepCopyTable(...) local t = ... return table.deep_copy(tab(1, t, select('#', ...))) end
function I.checkTable(...)                                                   -- documented: JSON for showUI when the table describes a TouchSprite form; anything else gave false
  local t = ... tab(1, t, select('#', ...)) if type(t.pages) ~= 'table' and type(t.views) ~= 'table' then return false end local s = json.encode(t) return s or false
end
function I.isDay(...) local t = ... tab(1, t, select('#', ...)) local ok, v = pcall(os.time, t) return ok and v or nil end      -- the time of that day, nil without year, month and day

-- ---------- script ----------
function I.luaExit() os.exit() end
I.lua_exit = I.luaExit
function I.lua_restart() os.restart() end
function I.luaExitIfCall() end                                               -- does nothing in the original

-- ---------- contacts, photos, cleaning ----------
function I.addContactToAB(...)                                               -- documented: { lastname =, firstname =, mobile =, email = }
  local t = ... tab(1, t, select('#', ...)) local function text(v) return v ~= nil and tostring(v) or '' end
  return quiet(utils.add_contacts { { firstName = text(t.lastname), lastName = text(t.firstname), phoneNumbers = { t.mobile and text(t.mobile) or nil }, emails = { t.email and text(t.email) or nil } } })      -- utils.add_contacts takes the family name in firstName
end
function I.removeAllContactsFromAB() return quiet(use('removeAllContactsFromAB', utils, 'remove_all_contacts', 'clear_contacts')()) end
function I.saveImageToAlbum(...) local p = ... p = str(1, p, select('#', ...)) local pic, e = image.load_file(resource(p)) if not pic then return nil, e or 'saveImageToAlbum: not a picture: ' .. p end local ok, why = pic:save_to_album() pic:destroy() return quiet(ok or false, why) end
function I.saveVideoToAlbum(...) local p = ... return quiet(utils.video_to_album(resource(str(1, p, select('#', ...))))) end
function I.clearAllPhotos() return quiet(clear.all_photos()) end
I.DelAllPhoto = I.clearAllPhotos
function I.clearCookies() return quiet(clear.cookies()) end
function I.clearKeyChain(...) local b = ... return quiet(clear.keychain(str(1, b, select('#', ...)))) end
function I.clearIDFAV(...) return clear.idfav(...) end

-- ---------- text recognition ----------
local function lines(...)                                                    -- documented: (x1, y1, x2, y2[, language 0 | 1[, characters or { whitelist =, flag =, imagepath = }[, positions]]])
  local l, t, r, b, lang, only, want = ... local n = select('#', ...) l, t, r, b = region(1, n, l, t, r, b) local path if type(only) == 'table' then only, want, path = only.whitelist, only.flag, only.imagepath elseif type(only) == 'boolean' then only, want = nil, only end
  if type(lang) == 'number' or lang == nil then lang = lang == 1 and { 'zh-Hans', 'en-US' } or { 'en-US' } end
  local options, text, rows = { lang = lang, white_list = only ~= '' and only or nil }
  if path then
    local pic, e = image.load_file(resource(tostring(path))) if not pic then return nil, e end local w, h = pic:size()
    local part if l == 0 and t == 0 and r == 0 and b == 0 then part = pic else part = pic:crop(math.max(0, floor(l)), math.max(0, floor(t)), math.min(w - 1, floor(r)), math.min(h - 1, floor(b))) end
    text, rows = part:ocr_text(options) pic:destroy() if part ~= pic then part:destroy() end l, t = 0, 0
  else text, rows = screen.ocr_text(floor(l), floor(t), floor(r), floor(b), options) end
  if not text then return nil, rows end if not yes(want) and want ~= true then return text end
  local info = {} for i, row in ipairs(rows or {}) do info[i] = { x = (row.x or 0) - l, y = (row.y or 0) - t, w = row.w or row.width or 0, h = row.h or row.height or 0, c = ('%.2f'):format((tonumber(row.confidence) or 0) * 100), char = row.text } end return { text = text, info = info }
end
I.ocrText, I.localOcrText = lines, lines
local function no_cloud() return nil, 'the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText' end
I.cloudOcrInit, I.cloudOcrText, I.cloudOcrTextEx = no_cloud, no_cloud, no_cloud
-- Dictionaries of dots: "bits$text$…" lines of the TouchSprite or Dm tool, from a file in the res folder or a table of lines.
local books = {}
local function book(text) local d, e = M.matrix_dict.load_string(text) if not d then return nil, e end books[#books + 1] = d return #books end
local function from_file(...) local p = ... p = str(1, p, select('#', ...)) local s, e = file.read(resource(p)) if not s then return nil, e end return book((s:gsub('^\xEF\xBB\xBF', ''))) end
local function from_table(...) local t = ... tab(1, t, select('#', ...)) return book(table.concat(t, '\n')) end
I.addTSOcrDict, I.addDmOcrDict, I.addTSOcrDictEx, I.addDmOcrDictEx = from_file, from_file, from_table, from_table
local function prepared(first, ...)                                          -- index[, text], x1, y1, x2, y2, "color,offset#color,offset", degree
  local n, a = select('#', ...), { ... } local d = books[num(1, a[1], n)] if not d then error("bad argument #1 to '?' (no such dictionary)", 0) end
  local l, t, r, b = region(first, n, a[first], a[first + 1], a[first + 2], a[first + 3]) local ct = {}
  for c, o in str(first + 4, a[first + 4], n):gmatch('(%x+)%s*[,%-]%s*(%x+)') do ct[#ct + 1] = { tonumber(c, 16), tonumber(o, 16) } end
  if #ct == 0 then error(("bad argument #%d to '?' (\"RRGGBB,RRGGBB\" expected)"):format(first + 4), 0) end
  local pic, e if l == 0 and t == 0 and r == 0 and b == 0 then pic, e = screen.image() else pic, e = screen.image(floor(l), floor(t), floor(r), floor(b)) end if not pic then return nil, e end
  pic:binaryzation(ct) return pic, d, floor(optnum(first + 5, a[first + 5], n, 90)), l, t
end
local function dict_text(...) local pic, d, degree = prepared(2, ...) if not pic then return nil, d end local s = pic:dm_ocr(d, degree) pic:destroy() return s end
local function dict_find(...)
  local n, word = select('#', ...), (select(2, ...)) word = str(2, word, n) local pic, d, degree, l, t = prepared(3, ...) if not pic then return nil, d end
  local x, y = pic:dm_find_str(d, degree, word) pic:destroy() if not x or x == -1 then return -1, -1 end return floor(l + x), floor(t + y)
end
I.tsOcrText, I.dmOcrText, I.tsFindText, I.dmFindText = dict_text, dict_text, dict_find, dict_find

-- ---------- pos: functions on lists of points ----------
local function mean(list, fn, level)
  if #list == 0 then return 0 end local held <close> = hold() local sum = 0
  for _, p in ipairs(list) do
    local x, y, c if type(p) == 'table' then x, y, c = p[1], p[2], p[3] elseif pos.is(p) then x, y, c = pos.unpack(p) else error(("bad argument #-1 to '%s' (table expected, got %s)"):format(fn, type(p)), level) end
    sum = sum + N.similarity(pixel(tonumber(x) or 0, tonumber(y) or 0), floor(tonumber(c) or 0))
  end
  return sum // #list
end
local function list_of(fn, t, d, n)
  if type(t) ~= 'table' then error(("bad argument #1 to '%s' (table expected, got %s)"):format(fn, pos.is(t) and 'pos{method}' or t == nil and (n > 0 and 'nil' or 'no value') or type(t)), 3) end
  if d == nil then return 90 end if type(d) ~= 'number' and not (type(d) == 'string' and tonumber(d)) then error(("bad argument #2 to '%s' (number expected, got %s)"):format(fn, type(d)), 3) end return tonumber(d)
end
I['pos.cmpMultiPosColor'] = function(...) local t = ... list_of('cmpMultiPosColor', t, nil, select('#', ...)) return mean(t, 'cmpMultiPosColor', 3) end
I['pos.isUI'] = function(...) local t, d = ... d = list_of('isUI', t, d, select('#', ...)) return mean(t, '?', 0) >= d end
I['pos.isNotUI'] = function(...) local t, d = ... d = list_of('isNotUI', t, d, select('#', ...)) return mean(t, '?', 0) < d end
I['pos.gmatchUI'] = function(...)                                            -- number of the first list on the screen
  local t, d = ... d = list_of('gmatchUI', t, d, select('#', ...)) local held <close> = hold()
  for i, ui in ipairs(t) do
    if type(ui) ~= 'table' then error(('gmatchUI:#%d [1] first value is a %s value (pos expected)'):format(i, pos.is(ui) and 'table' or type(ui)), 2) end
    if not pos.is(ui[1]) then error(('gmatchUI:#%d [1] first value is a %s value (pos expected)'):format(i, type(ui[1])), 2) end
    if mean(ui, '?', 0) >= d then return i end
  end
  return nil
end
local function self_of(fn, p) if not pos.is(p) then error(("bad argument #1 to '%s' (pos expected)"):format(fn), 3) end return pos.unpack(p) end
I['pos.click'] = function(p, ...) local x, y = self_of('click', p) return I.tap(x, y, ...) end
I['pos.dbclick'] = function(p, ...) local x, y = self_of('dbclick', p) local ok, e = I.tap(x, y, ...) if e then return ok, e end sys.msleep(80) return I.tap(x, y, ...) end
I['pos.double_click'] = I['pos.dbclick']
I['pos.touch_move_to'] = function(p, q, step, ms) local x, y = self_of('touch_move_to', p) if not pos.is(q) then error("bad argument #1 to 'touch_move_to' (pos expected)", 2) end local a, b = pos.unpack(q) return slide(x, y, a, b, tonumber(step) or 10, tonumber(ms) or 50) end
I['pos.touchMoveTo'] = I['pos.touch_move_to']

-- ---------- functor ----------
local HOLE = {}
local function callable(f) if type(f) == 'function' then return true end local m = type(f) == 'table' and getmetatable(f) return type(m) == 'table' and m.__call ~= nil and true or nil end
function I.functor(...)                                                      -- f(…) receives the object first, unknown fields are the global ones
  local f = ... if not callable(f) then error(("bad argument #1 to '?' (function expected, got %s)"):format(select('#', ...) == 0 and 'no value' or type(f)), 0) end return setmetatable({}, { __index = _G, __call = f })
end
I['functor.is'] = function(f) return callable(f) end
I['functor.placeholders'] = function(...) local i = ... i = num(1, i, select('#', ...)) return setmetatable({ i }, HOLE) end
-- Checks of arguments; how the original calls these is not documented.
I['argth.bad_arg'] = function(i, why) error(("bad argument #%s to '?' (%s)"):format(tostring(i), tostring(why)), 0) end
I['argth.check_value'] = function(i, want, ...) local v = ... if type(v) == want or math.type(v) == want then return v end error(("bad argument #%s to '?' (%s expected, got %s)"):format(tostring(i), tostring(want), select('#', ...) == 0 and 'no value' or math.type(v) or type(v)), 0) end
I['argth.opt_value'] = function(i, want, default, ...) local v = ... if v == nil then return default end return I['argth.check_value'](i, want, v) end
I['argth.check_value_ex'], I['argth.opt_value_ex'] = I['argth.check_value'], I['argth.opt_value']
I['functor.bind'] = function(f, ...)                                         -- arguments of the later call only fill placeholders(n)
  if not callable(f) then error(("bad argument #1 to '?' (function expected, got %s)"):format(type(f)), 0) end local n, bound = select('#', ...), { ... }
  return function(...) local call, given = { ... }, { table.unpack(bound, 1, n) } for i = 1, n do if getmetatable(given[i]) == HOLE then given[i] = call[given[i][1]] end end return f(table.unpack(given, 1, n)) end
end
return I
]==]

local M, I = {}
for k in ('screen touch app device sys file key image json clear utils clipboard ftp io os table utf8 debug matrix_dict gps vpnconf plist accelerometer httpGet'):gmatch('%S+') do M[k] = _G[k] end      -- a script may use these names for its own globals
local pos, methods
local function load_body() I = assert(load(BODY, '=ts.lua', 't'))(P, N, M, pos) BODY = nil return I end
local function forward(name) return function(...) return (I or load_body())[name](...) end end

pos, methods = N.objects(color, forward 'pixel', forward 'pixels')
for name in ('click dbclick double_click touch_move_to touchMoveTo'):gmatch('%S+') do pos[name] = forward('pos.' .. name) methods[name] = pos[name] end
for name in ('isUI isNotUI gmatchUI cmpMultiPosColor'):gmatch('%S+') do pos[name] = forward('pos.' .. name) end
_G.pos = pos
functor = setmetatable({}, { __call = function(_, ...) return (I or load_body()).functor(...) end, __newindex = function() end, __index = { bind = forward 'functor.bind', is = forward 'functor.is', placeholders = forward 'functor.placeholders',
  argth = { bad_arg = forward 'argth.bad_arg', check_value = forward 'argth.check_value', check_value_ex = forward 'argth.check_value_ex', opt_value = forward 'argth.opt_value', opt_value_ex = forward 'argth.opt_value_ex' } } })
for name in ([[
addContactToAB addDmOcrDict addDmOcrDictEx addTSOcrDict addTSOcrDictEx appBundlePath appDataPath appIsRunning appKill appRun appRunning batteryStatus bypass_jetsam catchTouchPoint changeSpeed
checkScriptAuth checkTable clearAllPhotos clearCookies clearIDFAV clearKeyChain clearPasteboard clipText closeApp closeLog cloudOcrInit cloudOcrText cloudOcrTextEx connectToWifi copyText crc32File
deepCopyTable DelAllPhoto delFile deviceIsAuth deviceIsLock dialogInput dialogRet dmFindText dmOcrText doublePressHomeKey fakeGPS findColor findColorFuzzy findColorInRegion findColorInRegionFuzzy
findImage findImageFuzzy findImageInRegion findImageInRegionFuzzy findMultiColorInRegionFuzzy findMultiColorInRegionFuzzyByTable findMultiColorInRegionFuzzyExt frontAppBid ftpFileSize ftpGet ftpPut
getAppName getBacklightLevel getColor getColorRGB getDeviceID getDeviceOrient getDeviceType getInstalledApps getMemoryInfo getNetIP getNetTime getOSType getOSVer getProccess getProcess getRndNum
getScreenColorBits getScreenResolution getScreenSize getStrNum getTSVer getUserApp getVersion getVPNStatus imageOperMerge init initLog inputStr inputText intToRgb ipaInstall ipaUninstall isColor isDay
isFileExist isFrontApp jsonDecode jsonEncode keepScreen localOcrText lockDevice log logDebug lua_exit lua_restart luaExit luaExitIfCall md5File md5String memoryRead memorySearch memoryWrite moveTo
moveTowards moveZoomIn moveZoomOut mSleep mTime multiColor multiColTap notifyMessage notifyVibrate notifyVoice NSLog ocrText openURL playAudio plistRead plistWrite pressHomeKey randomTap readFile
readFileString readPasteboard removeAllContactsFromAB resetIDLETimer rgbToInt rotateScreen runApp saveImageToAlbum saveVideoToAlbum setAirplaneMode setAutoLockTime setBacklightLevel setBTEnable
setCellularDataEnable setDeviceOrient setRotationLockEnable setScreenResolution setScreenScale setVolumeLevel setVPNEnable setWifiEnable sha1File sha256File sha512File shakeDevice showFloatButton
snapAndSave snapshot snapshotRegion snapshotScreen strSplit sysLog tap toast touchDown touchMove touchUp tsFindText tsOcrText unlockDevice userPath vibrator whoAmI wLog writeFile writeFileString
writePasteboard XXTHomeDirectory
]]):gmatch('%S+') do if rawget(_G, name) == nil then _G[name] = forward(name) end end

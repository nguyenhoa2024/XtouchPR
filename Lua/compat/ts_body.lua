-- The functions behind the names of ts.lua, compiled at the first call of any of them: chunk(P, N, M, pos), M = the engine's modules. Returns name → function.
-- What they do with odd arguments was measured on the original (tests/compat/ts_values.lua, ts_screen.lua); "documented" = from helpdoc.touchsprite.com, not measured.
local P, N, M, pos = ...
local screen, touch, app, device, sys, file, key, image, json, clear, utils, clipboard, ftp, io, os, table, utf8, httpGet = M.screen, M.touch, M.app, M.device, M.sys, M.file, M.key, M.image, M.json, M.clear, M.utils, M.clipboard, M.ftp, M.io, M.os, M.table, M.utf8, M.httpGet
local type, tostring, tonumber, select, error, pcall, ipairs, pairs, setmetatable, getmetatable, math, floor = type, tostring, tonumber, select, error, pcall, ipairs, pairs, setmetatable, getmetatable, math, math.floor
local I = {}

-- ---------- arguments ----------
local function kind(v, n, i) if v == nil then return i <= n and 'nil' or 'no value' end return math.type(v) or type(v) end
-- An error stands at the line that called the function and names it as that line does ("global 'intToRgb'"); without such a line (pcall(f, …)) '?', or the full name `fn` of those that have one.
-- The first function called comes through a forwarder of ts.lua (N.first), whose tail call hides the name.
local getinfo, outside = debug.getinfo, P.outside
local function raise(head, fn, tail)
  local l = outside(2) local by, as = getinfo(l + 1, 'l'), "'" .. (fn or '?') .. "'"
  if by and by.currentline > 0 then local at = getinfo(l, 'nf') if at.name and at.namewhat ~= '' then as = at.namewhat .. " '" .. at.name .. "'" elseif N.first and at.func == I[N.first] then as = "global '" .. N.first .. "'" end end
  error(head and head .. as .. tail or tail, l + 1)
end
local function bad(i, want, v, n) raise(('bad argument #%d to '):format(i), nil, (' (%s expected, got %s)'):format(want, kind(v, n, i))) end
local function num(i, v, n) if type(v) == 'number' then return v end local x = type(v) == 'string' and tonumber(v) if x then return x end return bad(i, 'number', v, n) end
local function str(i, v, n) if type(v) == 'string' then return v elseif type(v) == 'number' then return tostring(v) end return bad(i, 'string', v, n) end
local function whole(i, v, n) local x = (type(v) == 'number' or type(v) == 'string') and math.tointeger(tonumber(v)) if x then return x end return bad(i, 'integer', v, n) end
local function tab(i, v, n) if type(v) == 'table' then return v end return bad(i, 'table', v, n) end
local function flag(i, v, n) if type(v) == 'boolean' then return v end return bad(i, 'boolean', v, n) end
local function optnum(i, v, n, d) if v == nil then return d end if type(v) == 'number' then return v end local x = type(v) == 'string' and tonumber(v) if x then return x end return bad(i, 'opt.number', v, n) end
local function optstr(i, v, n, d) if v == nil then return d end if type(v) == 'string' or type(v) == 'number' then return tostring(v) end return bad(i, 'opt.string', v, n) end
local function cstr(fn, v, n) if type(v) == 'string' then return v elseif type(v) == 'number' then return tostring(v) end local t = v == nil and (n > 0 and 'nil' or 'no value') or type(v) error(("bad argument #1 to '%s' (string expected, got %s)"):format(fn, t), 3) end
local function cnum(fn, v, n) local x = tonumber(v) if x and (type(v) == 'number' or type(v) == 'string') then return x end local t = v == nil and (n > 0 and 'nil' or 'no value') or type(v) error(("bad argument #1 to '%s' (number expected, got %s)"):format(fn, t), 3) end
-- `module.fn` of the original with the name of the parameter in the message.
local function named(i, name, fn, want, v, n) raise(('bad argument #%d(%s) to '):format(i, name), fn, (' (%s expected, got %s)'):format(want, kind(v, n, i))) end
local function namednum(i, name, fn, v, n) local x = (type(v) == 'number' or type(v) == 'string') and tonumber(v) if x then return x end return named(i, name, fn, 'number', v, n) end
-- Modules written by other parts are looked up when called. No such function here: nil, reason.
local function find(t, ...) for i = 1, select('#', ...) do local f = t and t[(select(i, ...))] if type(f) == 'function' then return f end end end
local function use(name, t, ...) local f = find(t, ...) if f then return f end return function() return nil, name .. ': not available on this device' end end
-- Functions documented without a return value: nothing on success, nil + reason otherwise.
local function yes(v) return v == true or type(v) == 'number' and v ~= 0 end
local function quiet(ok, e) if ok or (ok == nil and e == nil) then return end return nil, e end
local function resource(p) if p:sub(1, 1) == '/' or not XXT_RES_PATH then return p end return XXT_RES_PATH .. '/' .. p end
local home = tostring(XXT_HOME_PATH or '.'):gsub('/*$', '') .. '/'

local function trunc(v) return math.tointeger(v < 0 and math.ceil(v) or floor(v)) or v end

-- ---------- screen ----------
-- Several pixels of one answer have to come from one picture; a screen the script already keeps stays kept.
local function hold() if screen.is_keeped() then return nil end screen.keep(true) return setmetatable({}, { __close = function() screen.keep(false) end }) end
-- setScreenScale is screen.set_scale, which counts for all functions of screen and touch. Objects and lists of pos, and the pixels around a find, are places of the screen itself: the scale is off meanwhile.
local set_scale, get_scale = screen.set_scale, P.view_scale
local function unscaled(f, ...) local kx, ky = get_scale() if kx == 1 and ky == 1 then return f(...) end set_scale(1, 1) local r = table.pack(pcall(f, ...)) set_scale(kx, ky) if not r[1] then error(r[2], 0) end return table.unpack(r, 2, r.n) end
local function at(x, y) if get_scale() == 1 then x, y = floor(x), floor(y) end return screen.get_color(x, y) end      -- with the coordinates of the script
local function pixel(x, y) x, y = floor(x), floor(y) local w, h = P.view_size() if not (x >= 0 and y >= 0 and x < w and y < h) then return 0 end return unscaled(screen.get_color, x, y) end
I.pixel = pixel
function I.pixels(x1, y1, x2, y2) local held <close> = hold() return pixel(x1, y1), pixel(x2, y2) end

function I.keepScreen(...) local v, n = ..., select('#', ...) if v ~= nil and type(v) ~= 'boolean' then named(1, 'keep', 'screen.keep', 'opt.boolean', v, n) end screen.keep(v ~= false) end
function I.getColor(...) local x, y = ... local n = select('#', ...) x = namednum(1, 'x', 'screen.get_color', x, n) y = namednum(2, 'y', 'screen.get_color', y, n) return at(x, y) end
function I.getColorRGB(...)
  local x, y = ... local n = select('#', ...) x = namednum(1, 'x', 'screen.get_color_rgb', x, n) y = namednum(2, 'y', 'screen.get_color_rgb', y, n)
  local c = at(x, y) return c >> 16 & 255, c >> 8 & 255, c & 255
end
local function near(x, y, c, degree) return N.similarity(at(x, y), floor(c)) >= math.min(math.abs(degree), 100) end      -- a negative degree counts like a positive one
function I.isColor(...) local x, y, c, d = ... local n = select('#', ...) x, y, c, d = num(1, x, n), num(2, y, n), num(3, c, n), optnum(4, d, n, 95) return near(x, y, c, d) end
local function all_colors(list, d)
  if #list == 0 then raise(nil, nil, '提交数据表为空') end
  for i, p in ipairs(list) do if not (tonumber(p[1]) and tonumber(p[2]) and tonumber(p[3])) then raise(nil, nil, '提交的内容有异常数据:' .. i) end end      -- all of them before any color is read
  local held <close> = hold() for _, p in ipairs(list) do if not near(tonumber(p[1]), tonumber(p[2]), tonumber(p[3]), d) then return false end end
  return true
end
function I.multiColor(...) local t, d = ... local n = select('#', ...) return all_colors(tab(1, t, n), optnum(2, d, n, 95)) end
function I.multiColTap(...)                                                  -- (list[, degree = 95[, wait = 500]]): taps the last point as soon as all of them match, false when they do not within so many milliseconds
  local t, d, wait = ... local n = select('#', ...) tab(1, t, n) d, wait = optnum(2, d, n, 95), optnum(3, wait, n, 500) local over = sys.mtime() + wait
  while not all_colors(t, d) do local left = over - sys.mtime() if left <= 0 then return false end sys.msleep(math.min(left, 20)) end
  local last = t[#t] local ok, e = touch.tap(last[1], last[2]) if ok == nil and e then return nil, e end return true
end

-- 0, 0, 0, 0 is the whole screen. One colour is searched row by row, as in the original (a number for screen.find_color).
-- What screen.find_color refuses (a float where a whole number belongs) is an error of the line that called the function here.
local function find_color(as, ...)
  local r = table.pack(pcall(screen.find_color, ...)) if r[1] then return table.unpack(r, 2, r.n) end
  local m = tostring(r[2]):gsub('^%[string ".-"%]:%d+: ', ''):gsub('^[%w_./]+:%d+: ', '') local head, tail = m:match("^(bad argument .- to )'?[%w_%. ]*'?%??'?( %(.*)$") if head and as then raise(head, nil, tail) elseif head then raise(nil, nil, head .. "'screen.find_color'" .. tail) end error(r[2], 0)
end
local EDGE = { 'left', 'top', 'right', 'bottom' }
local function search(points, degree, l, t, r, b, all, as)
  if math.type(points) == 'float' then local w = math.tointeger(points) if not w then raise(nil, nil, "bad argument #1(color) to 'screen.find_color' (integer.table expected, got float)") end points = w end
  if l then for i, v in ipairs { l, t, r, b } do if v % 1 ~= 0 then raise(nil, nil, ("bad argument #%d(%s) to 'screen.find_color' (opt.integer expected, got float)"):format(i + 2, EDGE[i])) end end end
  if type(points) == 'table' then points.find_all = all or nil end degree = floor(math.min(100, math.abs(degree)))
  if not l or (l == 0 and t == 0 and r == 0 and b == 0) then return find_color(as, points, degree) end
  l, t, r, b = math.max(0, floor(l)), math.max(0, floor(t)), math.max(0, floor(r)), math.max(0, floor(b)) if l + t + r + b == 0 then return search(points, degree, 0, 0, 0, 0, all, as) end      -- nothing but negative numbers: the whole screen, as in the original
  if r < l or b < t then if all then return {} end return -1, -1 end local w, h = P.view_size() local kx, ky = get_scale() if l * kx >= w or t * ky >= h then return -1, -1 end      -- outside: also where a list is asked for
  return find_color(as, points, degree, l, t, r, b)
end
local function region(first, n, ...) local o = { ... } for i = 1, 4 do o[i] = num(first + i - 1, o[i], n) end return o[1], o[2], o[3], o[4] end
local function whole_color(c) if c % 1 ~= 0 then raise(nil, nil, "bad argument #1(color) to 'screen.find_color' (integer.table expected, got float)") end return math.tointeger(c) or c end
function I.findColor(...) local c = ... return search({ { 0, 0, whole_color(num(1, c, select('#', ...))) } }, 100) end                    -- further arguments are ignored, as in the original
function I.findColorFuzzy(...) local c, d = ... local n = select('#', ...) return search(num(1, c, n), optnum(2, d, n, 100)) end
function I.findColorInRegion(...) local c, l, t, r, b = ... local n = select('#', ...) c = num(1, c, n) l, t, r, b = region(2, n, l, t, r, b) return search({ { 0, 0, whole_color(c) } }, 100, l, t, r, b) end
function I.findColorInRegionFuzzy(...)
  local c, d, l, t, r, b = ... local n = select('#', ...) c, d = num(1, c, n), num(2, d, n) l, t, r, b = region(3, n, l, t, r, b)
  return search(c, d, l, t, r, b)
end
-- "x|y|color,x|y|color…" relative to the first color: what stands between two commas is a point when its first three fields are numbers for Lua (0x3, -5, 1e2), else it is skipped ("3|4|0x123457-0x101010", "ff0000", "5;1|1|1"),
-- and a fourth field means nothing. Asked of the original on 2026-12-27.
-- Also { color, x, y, color, x, y, color… } in place of the color and the text.
local function points_of(...)
  local c, text, n = ..., (select(2, ...)), select('#', ...)
  if type(c) == 'table' then
    if #c == 0 and n == 1 then bad(1, 'number', c, n) end if #c % 3 ~= 1 then raise(nil, nil, '传入点色不正确') end
    local o = { { 0, 0, tonumber(c[1]) } }
    for i = 2, #c, 3 do o[#o + 1] = { tonumber(c[i]), tonumber(c[i + 1]), tonumber(c[i + 2]) } if #o[#o] ~= 3 then raise(nil, nil, '传入点色不正确') end end
    if not o[1][3] then raise(nil, nil, '传入点色不正确') end return o, 1
  end
  local o = { { 0, 0, num(1, c, n) } }
  for one in str(2, text, n):gmatch('[^,]+') do
    local x, y, v = one:match('^([^|]*)|([^|]*)|([^|]*)') x, y, v = tonumber(x), tonumber(y), tonumber(v) if x and y and v then o[#o + 1] = { math.tointeger(x) or x, math.tointeger(y) or y, math.tointeger(v) or v } end
  end
  return o, 2
end
local function multi(all, ...)
  local n = select('#', ...) local o, used = points_of(...) local d, l, t, r, b = select(used + 1, ...)
  d = num(used + 1, d, n) l, t, r, b = region(used + 2, n, l, t, r, b) return o, d, search(o, d, l, t, r, b, all)
end
function I.findMultiColorInRegionFuzzy(...) local _, _, x, y = multi(false, ...) return x, y end
-- At most 100 results: { [1] = x, [2] = y, detail = { { color =, sim = }, … } }, one detail per point.
function I.findMultiColorInRegionFuzzyExt(...)
  local held <close> = hold() local points, _, list, e = multi(true, ...) if type(list) ~= 'table' then return list, e end
  for i, r in ipairs(list) do
    local x, y, detail = r[1] or r.x, r[2] or r.y, {}
    for k, p in ipairs(points) do local own = r.detail and r.detail[k] local c = own and own.color or pixel(x + p[1], y + p[2]) detail[k] = { color = c, sim = own and own.sim or N.similarity(c, p[3]) } end
    list[i] = { x, y, detail = detail }
  end
  return list
end
function I.findMultiColorInRegionFuzzyByTable(...)
  local list, d, l, t, r, b = ... local n = select('#', ...)
  if type(list) == 'string' then list = tonumber(list) or list end
  if type(list) ~= 'table' and math.type(list) ~= 'integer' then named(1, 'color', 'screen.find_color', 'integer.table', list, n) end
  if type(list) == 'table' and #list == 0 then error("bad argument #1 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)", 0) end
  d = optnum(2, d, n, 100) if l ~= nil then l, t, r, b = region(3, n, l, t, r, b) end return search(list, d, l, t, r, b, nil, true)
end

-- Pictures: a name without a leading slash is taken from the res folder. Recorded on the original (24 Dec 2026): only findImageInRegionFuzzy looks at its degree, the others compare with 95, whatever degree or
-- deviation they get; the color of the handbook that is not compared does nothing.
local function find_picture(name, degree, l, t, r, b)
  local pic = image.load_file(resource(name)) if not pic then return -1, -1 end
  local x, y if not l or (l == 0 and t == 0 and r == 0 and b == 0) then x, y = screen.find_image(pic, degree) else
    x, y = screen.find_image(pic, degree, floor(l), floor(t), floor(r), floor(b)) local kx, ky = get_scale()
    if x ~= -1 and (kx ~= 1 or ky ~= 1) then x, y = x - floor(floor(l) * kx) + floor(l), y - floor(floor(t) * ky) + floor(t) end      -- with a scale the original adds the place inside the region, in pixels, to the corner as it was given
  end
  pic:destroy() return x, y
end
function I.findImage(...)                                                    -- (name[, x1, y1, x2, y2]); one coordinate alone does nothing
  local p, l, t, r, b = ... local n = select('#', ...) p = str(1, p, n) optnum(2, l, n) if t ~= nil then l, t, r, b = region(2, n, l, t, r, b) else l = nil end return find_picture(p, 95, l, t, r, b)
end
function I.findImageFuzzy(...) local p, d = ... local n = select('#', ...) p = str(1, p, n) num(2, d, n) return find_picture(p, 95) end
function I.findImageInRegion(...) local p, l, t, r, b, a = ... local n = select('#', ...) p = str(1, p, n) l, t, r, b = region(2, n, l, t, r, b) num(6, a, n) return find_picture(p, 95, l, t, r, b) end      -- the sixth value is needed
function I.findImageInRegionFuzzy(...)                                       -- documented: kind 3 = several names, separated by commas: x, y, index from 0
  local p, d, l, t, r, b, a, how = ... local n = select('#', ...) p, d = str(1, p, n), math.max(0, math.min(100, num(2, d, n))) l, t, r, b = region(3, n, l, t, r, b) optnum(7, a, n, 0) how = optnum(8, how, n, 0)
  if how ~= 3 then return find_picture(p, d, l, t, r, b) end
  local held <close> = hold() local i = 0
  for name in p:gmatch('[^,]+') do local x, y = find_picture(name:match('^%s*(.-)%s*$'), d, l, t, r, b) if x ~= -1 then return x, y, i end i = i + 1 end return -1, -1
end
function I.imageOperMerge(...) local t, dest = ... local n = select('#', ...) tab(1, t, n) str(2, dest, n) return image.oper_merge(...) end

local function save(fn, name, quality, l, t, r, b, percent)                  -- quality: nil = PNG, whatever the name says
  local pic, e if l then pic, e = screen.image(floor(l), floor(t), floor(r), floor(b)) else pic, e = screen.image() end
  if not pic then return nil, fn .. ': ' .. tostring(e or 'no picture of the screen') end
  if percent and percent ~= 100 then local w, h = pic:size() w, h = floor(w * percent / 100), floor(h * percent / 100) if w < 1 or h < 1 then pic:destroy() error('cv_resize: invalid output size', 0) end pic:cv_resize(w, h) end
  local path = resource(name) local ok, why if quality and path:lower():match('%.jpe?g$') then ok, why = pic:save_to_jpeg_file(path, quality) else ok, why = pic:save_to_png_file(path) end ok = why == nil
  pic:destroy() return quiet(ok or false, why)
end
function I.snapshot(...)                                                     -- (name[, x1, y1, x2, y2]): a PNG also as .jpg, the whole screen when a coordinate is missing; the quality of the handbook does nothing in the original
  local p, l, t, r, b = ... local n = select('#', ...) p, l, t, r, b = str(1, p, n), optnum(2, l, n), optnum(3, t, n), optnum(4, r, n), optnum(5, b, n) if not (l and t and r and b) then l = nil end return save('snapshot', p, nil, l, t, r, b)
end
function I.snapshotScreen(...) local p, q = ... local n = select('#', ...) return save('snapshotScreen', str(1, p, n), optnum(2, q, n, 1)) end
function I.snapshotRegion(...)                                               -- (name, x1, y1, x2, y2[, percent = 100]): a PNG, made smaller or larger
  local p, l, t, r, b, percent = ... local n = select('#', ...) p = str(1, p, n) l, t, r, b = region(2, n, l, t, r, b) percent = optnum(6, percent, n, 100) if percent < 1 then error('缩放比例设置异常', 0) end return save('snapshotRegion', p, nil, l, t, r, b, percent)
end
function I.snapAndSave(...)                                                  -- documented: into the photo album; one coordinate missing = the whole screen
  local l, t, r, b = ... local pic, e if l and t and r and b then pic, e = screen.image(floor(num(1, l, 4)), floor(num(2, t, 4)), floor(num(3, r, 4)), floor(num(4, b, 4))) else pic, e = screen.image() end
  if not pic then return nil, 'snapAndSave: ' .. tostring(e or 'no picture of the screen') end
  local ok, why = pic:save_to_album() pic:destroy() return quiet(ok or false, why)
end

-- init(orientation) or init(bundle id or "0", orientation): 0 home button below, 1 right, 2 left, 3 above.
function I.init(...)
  local a, b = ... local n = select('#', ...) if type(a) ~= 'string' and type(a) ~= 'number' then bad(1, 'string.number', a, n) end
  screen.init(floor(type(a) == 'string' and num(2, b, n) or a))
end
function I.rotateScreen(...) local a = ... a = trunc(num(1, a, select('#', ...))) screen.init(a == 90 and 1 or a == 180 and 3 or (a == 270 or a == -90) and 2 or 0) end      -- 90, 180, 270 or -90 degrees; anything else is upright
-- (on, width, height): the script was written for a screen of that size. What the original scales with it: every place given to screen.* and touch.*, regions included, but not the places it finds, the distances of a
-- multi-point search, or pos.
function I.setScreenScale(...)
  local on, w, h = ... local n = select('#', ...) flag(1, on, n) if not on and n == 1 then set_scale(1, 1) return end      -- the original wants the size here too
  w, h = whole(2, w, n), whole(3, h, n) if not on then set_scale(1, 1) return end if w <= 0 or h <= 0 then return end local rw, rh = screen.size() set_scale(rw / w, rh / h)
end
function I.getScreenSize() return screen.size() end
function I.getScreenResolution() return screen.size() end
function I.getScreenColorBits() return 32 end
function I.setScreenResolution(...)
  local w, h = ... if type(w) == 'string' then local a, b = w:match('^%s*(%d+)%s*[xX*]%s*(%d+)%s*$') if a then w, h = tonumber(a), tonumber(b) elseif w == 'default' then return quiet(use('setScreenResolution', device, 'reset_resolution')()) end end
  local n = select('#', ...) w, h = num(1, w, n), num(2, h, n) return quiet(use('setScreenResolution', device, 'change_resolution')(w, h))
end

-- ---------- touch ----------
-- tap, touchDown, touchMove and touchUp are functions of touch: ts.lua.
-- Releases the finger also after Stop or an error in between. `via` calls the functions of touch: `unscaled` for places of the screen itself.
local function plainly(f, ...) return f(...) end
local function gesture(x, y, body, via)
  via = via or plainly local ok, t = pcall(via, touch.on, x, y) if not ok then return nil, t end
  local done local guard <close> = setmetatable({}, { __close = function() if not done then pcall(via, t.off, t) end end })
  body(t) done = true via(t.off, t)
end
function I.randomTap(...)                                                    -- (x, y[, r = 5]); what follows is ignored, as in the original
  local x, y, r = ... local n = select('#', ...) x, y, r = num(1, x, n), num(2, y, n), math.max(1, floor(math.abs(optnum(3, r, n, 5))))      -- 0 is 1
  touch.tap(x + math.random(-r, r), y + math.random(-r, r))
end
-- The rest of the group: events and times recorded on the original (docs/ORIGINAL-COMPARISON.md, "Gestures of the TouchSprite names").
local function slide(x1, y1, x2, y2, step) return gesture(x1, y1, function(t) t:step_len(step):move(x2, y2) end) end
function I.moveTo(...)                                                       -- (x1, y1, x2, y2[, step = 1]): no pause anywhere, what follows is ignored
  local x1, y1, x2, y2, step = ... local n = select('#', ...) x1, y1, x2, y2 = region(1, n, x1, y1, x2, y2) return slide(x1, y1, x2, y2, optnum(5, step, n, 1))
end
function I.moveTowards(...)                                                  -- (x, y, angle, length[, step = 5]); the angle in RADIANS, whatever the handbook says: 0 right, pi / 2 up
  local x, y, a, len, step = ... local n = select('#', ...) x, y, a, len = region(1, n, x, y, a, len) return slide(x, y, x + len * math.cos(a), y - len * math.sin(a), optnum(5, step, n, 5))
end
local function pinch(first, second, a, b, ends)                              -- two fingers at once, a place every 10 ms
  local both, done = {}, nil local guard <close> = setmetatable({}, { __close = function() if not done then for _, t in ipairs(both) do pcall(t.off, t) end end end })
  for i, p in ipairs { first, second } do local ok, t = pcall(touch.on, p[1], p[2]) if not ok then return nil, t end both[i] = t end
  local function go(t, x, y) t._x, t._y = x, y touch.move(t._id, x, y) end
  for i = 1, math.huge do local x, y = a(i) local u, v = b(i) go(both[1], x, y) go(both[2], u, v) sys.msleep(10) if ends(math.sqrt((u - x) ^ 2 + (v - y) ^ 2)) then break end end
  done = true both[1]:off() both[2]:off()
end
local function two(...) local x1, y1, x2, y2, step = ... local n = select('#', ...) x1, y1, x2, y2 = region(1, n, x1, y1, x2, y2) step = math.max(1, optnum(5, step, n, 5)) local a = math.atan(y2 - y1, x2 - x1) return x1, y1, x2, y2, math.cos(a) * step, math.sin(a) * step, step end
function I.moveZoomIn(...)                                                   -- (x1, y1, x2, y2[, step = 5]): both from the middle, until they are further apart than the two points. The first finger goes to the side only once.
  local x1, y1, x2, y2, u, v = two(...) local x, y, far = floor((x1 + x2) / 2), floor((y1 + y2) / 2), math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  return pinch({ x, y }, { x, y }, function(i) return x - u, y - v * i end, function(i) return x + u * i, y + v * i end, function(d) return d > far end)
end
function I.moveZoomOut(...)                                                  -- (x1, y1, x2, y2[, step = 5]): from the two points together. One point given twice: a single step (the original never ends).
  local x1, y1, x2, y2, u, v, step = two(...)
  return pinch({ x1, y1 }, { x2, y2 }, function(i) return x1 + u * i, y1 + v * i end, function(i) return x2 - u * i, y2 - v * i end, function(d) return d < 2 * step or x1 == x2 and y1 == y2 end)
end
function I.catchTouchPoint(...)                                              -- documented: waits for one finger: x, y; for `count` fingers: { { x =, y = }, … }. Upright coordinates.
  local count = ... count = optnum(1, count, select('#', ...)) if not N.touch_watch(true) then return nil, 'catchTouchPoint: touches of the user cannot be read' end
  local guard <close> = setmetatable({}, { __close = function() N.touch_watch(false) end })
  local w, h = screen.size() local list = {}
  while #list < math.max(1, count or 1) do local x, y = N.touch_next() if x then list[#list + 1] = { x = floor(x * (w - 1) + 0.5), y = floor(y * (h - 1) + 0.5) } else sys.msleep(10) end end
  if count then return list end return list[1].x, list[1].y
end

-- ---------- keys, lock, text ----------
function I.pressHomeKey(...) local s = ... s = num(1, s, select('#', ...)) if s == 0 then return quiet(key.down('HOMEBUTTON')) end return quiet(key.up('HOMEBUTTON')) end      -- 0 down, 1 up; the number is needed
function I.doublePressHomeKey() for _ = 1, 2 do local ok, e = key.press('HOMEBUTTON') if not ok then return nil, e end end end
function I.lockDevice() return quiet(use('lockDevice', device, 'lock_screen')()) end
function I.unlockDevice(...)                                                 -- documented: the passcode is typed when one is given
  local code = ... code = optstr(1, code, select('#', ...)) local open, e = use('unlockDevice', device, 'unlock_screen')() if open or not code or code == '' or device.is_screen_locked() == false then return open, e end
  local _, why = key.send_text(code, 40) if why then return nil, why end key.send_text('\n') sys.msleep(600) if device.is_screen_locked() == false then return open end return nil, 'unlockDevice: the device is still locked'
end
-- 1 = open, 0 = locked: what the original answers (seen with the screen locked and unlocked, 2026-12-24), the other way round than TouchSprite's own documentation.
function I.deviceIsLock() local v, e = device.is_screen_locked() if v == nil then return nil, e end return v and 0 or 1 end
function I.resetIDLETimer() return quiet(device.reset_idle()) end
function I.shakeDevice() local a = M.accelerometer return quiet(use('shakeDevice', a, 'shake')()) end
function I.inputText(...)                                                    -- documented: \b, \r, \n and #ENTER# are keys
  local s, enter = ... local n = select('#', ...) s = str(1, s, n):gsub('#ENTER#', '\n'):gsub('\r\n?', '\n') if enter ~= nil and type(enter) ~= 'boolean' then bad(2, 'opt.boolean', enter, n) end
  if enter then s = s .. '\n' end                                              -- true: the return key follows. The kinds of the handbook (2 = with the keyboard) are an error in the original
  local at = 1 while at <= #s do
    local a = s:find('\n', at, true) local part = s:sub(at, (a or #s + 1) - 1)
    if part ~= '' then local _, e = sys.input_text(part) if e then return nil, e end end
    if not a then break end if part ~= '' then sys.msleep(60) end
    local _, e = key.send_text('\n') if e then return nil, e end at = a + 1
  end
  return false
end
function I.inputStr(...) local s = ... if type(s) ~= 'string' and type(s) ~= 'number' then named(1, 'text', 'sys.input_text', 'string', s, select('#', ...)) end return quiet(sys.input_text(tostring(s))) end
function I.copyText(...) local s = ... return quiet(clipboard.set(str(1, s, select('#', ...)))) end
function I.clipText() return clipboard.get() or '' end
I.readPasteboard = I.clipText
function I.writePasteboard(...)                                              -- documented: kind 1 = the picture with this name
  local s, how = ... local n = select('#', ...) s, how = str(1, s, n), optnum(2, how, n, 0) if how ~= 1 then return quiet(clipboard.set(s)) end
  local pic, e = image.load_file(resource(s)) if not pic then return nil, e end local ok, why = clipboard.set_image(pic) pic:destroy() return quiet(ok, why)
end
function I.clearPasteboard() return quiet(clear.pasteboard()) end

-- ---------- applications ----------
function I.runApp(...) local b = cstr('runApp', ..., select('#', ...)) return (app.run(b)) end                      -- 0 = started
function I.appRun(...) local b = ... app.run(str(1, b, select('#', ...))) end                                        -- nothing, started or not
function I.closeApp(...)                                                     -- documented: kind 1 = leave it as from the app switcher, "*" = all
  local b, how = ... local n = select('#', ...) b, how = str(1, b, n), optnum(2, how, n, 0) if b == '' then return nil, 'closeApp: empty bundle identifier' end
  if how == 1 or b == '*' then return quiet(app.quit(b)) end return quiet(app.close(b))
end
function I.appKill(...) local b = ... b = str(1, b, select('#', ...)) if b == '' then return nil, 'appKill: empty bundle identifier' end return quiet(app.close(b)) end
local function bit(v, e) if v == nil then return nil, e end return v and 1 or 0 end
function I.appIsRunning(...) local b = ... return bit(app.is_running(str(1, b, select('#', ...)))) end
function I.appRunning(...) local b = ... return app.is_running(str(1, b, select('#', ...))) end                       -- true or false, where appIsRunning says 1 or 0
function I.frontAppBid() return app.front_bid() or '' end
function I.isFrontApp(...) local b = ... b = str(1, b, select('#', ...)) local f, e = app.front_bid() if not f then return nil, e end return f == b and 1 or 0 end
local function strict(fn, v, n) if type(v) ~= 'string' then return raise('bad argument #1(bundle_id) to ', fn, (' (string expected, got %s)'):format(v == nil and (n > 0 and 'nil' or 'no value') or type(v))) end return v end
function I.appBundlePath(...) local b = ... return (app.bundle_path(strict('app.bundle_path', b, select('#', ...)))) end
function I.appDataPath(...) local b = ... return (app.data_path(strict('app.data_path', b, select('#', ...)))) end
function I.getAppName(...) return app.localized_name(cstr(getinfo(1, 'n').name and 'getAppName' or 'app.localized_name', ..., select('#', ...))) end
function I.getInstalledApps() return app.bundles() end
function I.getUserApp()                                                      -- documented: identifiers of the applications the user installed
  local all, e = app.bundles() if not all then return nil, e end local o = {}
  for _, b in ipairs(all) do local p = app.bundle_path(b) if p and p:find('/containers/Bundle/Application/', 1, true) then o[#o + 1] = b end end return o
end
function I.ipaInstall(...) local p = ... p = str(1, p, select('#', ...)) local ok, e = app.install(resource(p)) if ok == true or ok == 1 then return 1 end return 0, e end      -- documented: 1 installed, 0 not
function I.ipaUninstall(...) local b = ... b = str(1, b, select('#', ...)) if b == '' then return 0, 'ipaUninstall: empty bundle identifier' end local ok, e = app.uninstall(b) if ok == true then return 1 end return 0, e end
function I.openURL(...) local u = ... u = str(1, u, select('#', ...)):match("^'?(.-)'?$") return app.open_url(u) end
function I.getProcess()
  local all, e = app.all_procs() if not all then return nil, e end local o = {}
  for i, p in ipairs(all) do local t = {} for k, v in pairs(p) do t[k] = v end t.id, t.pid = p.pid, nil o[i] = t end return o
end
I.getProccess = I.getProcess
-- The original itself no longer has these. fakeGPS looks at its arguments first, the others do not (asked 28 Dec 2026); the calling line is in front.
local function gone(name) error(P.gone(name), 3) end
function I.changeSpeed() gone('app.set_speed_add') end
function I.fakeGPS(...) local lat, lon = ... local n = select('#', ...) lat = num(1, lat, n) lon = num(2, lon, n) gone('gps.fake') end
function I.bypass_jetsam(...) local pid = ... pid = cnum('bypass_jetsam', pid, select('#', ...)) if P.no_limit and P.no_limit(math.tointeger(pid) or 0) then return true end return false, 'bypass_jetsam: the system keeps the limit of this process' end      -- (process): iOS ends it no more for the memory it uses
function I.memoryRead() gone('app.mem_read') end
function I.memorySearch() gone('app.mem_find') end
function I.memoryWrite() gone('app.mem_write') end

-- ---------- device ----------
local function switch(name, what) return function(...)
  local on = ... on = flag(1, on, select('#', ...)) if on then return quiet(use(name, device, what .. '_on', 'turn_on_' .. what)()) end return quiet(use(name, device, what .. '_off', 'turn_off_' .. what)())
end end
I.setWifiEnable, I.setBTEnable, I.setCellularDataEnable, I.setVPNEnable = switch('setWifiEnable', 'wifi'), switch('setBTEnable', 'bluetooth'), switch('setCellularDataEnable', 'data'), switch('setVPNEnable', 'vpn')
function I.setAirplaneMode(...) local on = ... on = flag(1, on, select('#', ...)) return quiet(use('setAirplaneMode', device, on and 'airplane_mode_on' or 'airplane_mode_off', on and 'turn_on_airplane' or 'turn_off_airplane')()) end
function I.setRotationLockEnable(...) local on = ... on = flag(1, on, select('#', ...)) return quiet(use('setRotationLockEnable', device, on and 'lock_orien' or 'unlock_orien')()) end
function I.setDeviceOrient() gone('app.set_orien') end
function I.connectToWifi(...) local s, p = ... local n = select('#', ...) if type(s) ~= 'string' then named(1, 'SSID non-empty', 'device.join_wifi_safe', 'string', s, n) end return device.join_wifi(s, optstr(2, p, n)) end
function I.getBacklightLevel() return device.brightness() end
function I.setBacklightLevel(...) return quiet(device.set_brightness(math.max(0, math.min(1, cnum('setBacklightLevel', ..., select('#', ...)))))) end
function I.setVolumeLevel(...) return quiet(device.set_volume(cnum('setVolumeLevel', ..., select('#', ...)))) end
function I.setAutoLockTime(...) local m = ... return quiet(device.set_autolock_time(floor(num(1, m, select('#', ...))))) end
function I.vibrator() return quiet(use('vibrator', device, 'vibrator', 'vibrate')()) end
function I.notifyVibrate() return I.vibrator() end
local function play(p) if p == '' then device.stop_sound() else device.play_sound(resource(p)) end end      -- a file that is not there: silence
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
function I.getVPNStatus() local on, text = false, '' if device.is_vpn_on then on, text = device.is_vpn_on() end return { active = on == true, status = text or '' } end      -- the text is '' while it is off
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
function I.ftpPut(...)
  local u, p = ...
  local n = select('#', ...)
  local first, second = str(1, u, n), str(2, p, n)
  -- Prefer file first when both strings look like FTP URLs.
  local scheme = '^[Ff][Tt][Pp]://'
  if type(p) == 'string' and first:find(scheme) and not second:find(scheme) then
    return ftp.upload(p, u, select(3, ...))
  end
  return ftp.upload(...)
end
function I.ftpFileSize(...) local u = ... str(1, u, select('#', ...)) local size, why = use('ftpFileSize', ftp, 'size')(...) if not size then return -2, why end return size end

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
local function digest(fn, method) return function(...) local p = cstr(fn, ..., select('#', ...)) return p:sub(1, 5) ~= '/dev/' and P.hash(p, method) or '' end end      -- a folder has none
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
  if select('#', ...) ~= 1 then error("bad argument #1 to 'jsonEncode' (expected 1 argument)", 2) end return json.encode((...))
end
function I.jsonDecode(...) local s = ... if type(s) ~= 'string' and type(s) ~= 'number' then named(1, 'json', 'json.decode', 'string', s, select('#', ...)) end return json.decode(s) end
function I.strSplit(...)                                                     -- (text[, separator[, number of the first piece kept]]); the pieces before it move to 0, -1…
  local s, sep, first = ... local n = select('#', ...) s, sep, first = str(1, s, n), optstr(2, sep, n, '@'), optnum(3, first, n, 1)
  if sep == '' then error("bad argument #1 to 'split' (separator cannot be empty)", 0) end
  first = math.tointeger(first) if not first then error("bad argument #2 to '?' (number has no integer representation)", 0) end
  local o, at, k = {}, 1, 1
  while true do local a, b = s:find(sep, at, true) local i = k - first + 1 if i >= 1 then o[i] = s:sub(at, (a or #s + 1) - 1) end if not a then return o end at, k = b + 1, k + 1 end
end
function I.getStrNum(...)                                                -- utf8.len under another name, as observed: optional first and last byte, nil and the position for bytes that are no UTF-8
  local ok, n, at = pcall(utf8.len, ...) if not ok then error((n:gsub("to '[^']*'", "to 'getStrNum'", 1)), 2) end if n then return n end return n, at
end
function I.getRndNum() return P.random32() & 0xffffffff end                  -- arguments are ignored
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
-- Asked of the original on 2026-12-27: ocrText(x1, y1, x2, y2, type[, characters]) is Tesseract with "chi_sim" for type 1 and "eng" for every other number; localOcrText(folder, language, x1, y1, x2, y2[, characters])
-- is the same with the language given, its first text counts for nothing. The answer is one text that ends in two line ends. Ours besides: without the file of Chinese, Vision reads it.
-- It reads the picture in grey (OpenCV's BGRA2GRAY), screen.ocr_text the one in colour: the same page gives other words.
local function letters(lang, only, l, t, r, b)
  local set = { lang = lang, white_list = only ~= '' and only or nil } l, t, r, b = floor(l), floor(t), floor(r), floor(b)
  local grey, text = pcall(function() local cv = require 'image.cv' local im = l == 0 and t == 0 and r == 0 and b == 0 and screen.image() or screen.image(l, t, r, b) set.engine = 'text' return (cv.to_image(cv.cvt_color(cv.from_image(im), 'BGRA2GRAY')):ocr_text(set)) end)
  if grey and type(text) == 'string' then return text end
  set.engine = nil local ok, s = pcall(screen.ocr_text, l, t, r, b, set) if ok then return s end
  raise(nil, nil, (tostring(s):gsub('^[%w_./]+:%d+: ', ''):gsub('^screen%.ocr_text ', 'ocrText ')))
end
local function optwords(i, v, n) if v == nil then return nil end if type(v) ~= 'string' and type(v) ~= 'number' then bad(i, 'opt.string', v, n) end return tostring(v) end
function I.ocrText(...)
  local l, t, r, b, kind_, only = ... local n = select('#', ...) l, t, r, b = region(1, n, l, t, r, b) kind_ = num(5, kind_, n) return letters(kind_ == 1 and 'chi_sim' or 'eng', optwords(6, only, n), l, t, r, b)
end
function I.localOcrText(...)
  local dir, lang, l, t, r, b, only = ... local n = select('#', ...) str(1, dir, n) lang = str(2, lang, n) l, t, r, b = region(3, n, l, t, r, b) return letters(lang, optwords(7, only, n), l, t, r, b)
end
local function no_cloud() return nil, 'the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText' end
I.cloudOcrInit, I.cloudOcrText, I.cloudOcrTextEx = no_cloud, no_cloud, no_cloud
-- Dictionaries of dots: "bits$text$…" lines of the TouchSprite or Dm tool, from a file in the res folder or a table of lines.
local books = {}
local function book(text) local d, e = M.matrix_dict.load_string(text) if not d then return nil, e end books[#books + 1] = d return #books end
local function from_file(...) local p = ... p = str(1, p, select('#', ...)) local s = p ~= '' and file.reads(p) or file.reads(XXT_RES_PATH and XXT_RES_PATH .. '/' .. p or p) if not s then raise(nil, nil, ('`addDmOcrDict` dict file not found: %s or %s'):format(p, (XXT_RES_PATH or '') .. '/' .. p)) end return book((s:gsub('^\xEF\xBB\xBF', ''))) end
local function from_table(...) local t = ... tab(1, t, select('#', ...)) return book(table.concat(t, '\n')) end
I.addTSOcrDict, I.addDmOcrDict, I.addTSOcrDictEx, I.addDmOcrDictEx = from_file, from_file, from_table, from_table
-- index[, text], x1, y1, x2, y2, "color,offset#color,offset", degree. The arguments are looked at first, then the index; a list of colors without a single good pair (a "-" between color and offset is none) finds nothing.
local function prepared(fn, first, ...)
  local n, a = select('#', ...), { ... } local i = num(1, a[1], n) if first == 3 then str(2, a[2], n) end
  local l, t, r, b = region(first, n, a[first], a[first + 1], a[first + 2], a[first + 3]) local colors, degree = str(first + 4, a[first + 4], n), num(first + 5, a[first + 5], n)
  local d = books[i] if not d then raise(nil, nil, ('%s: invalid dict index %s'):format(fn, i)) end local ct = {} for c, o in colors:gmatch('(%x+)%s*,%s*(%x+)') do ct[#ct + 1] = { tonumber(c, 16), tonumber(o, 16) } end
  if #ct == 0 then return nil end local pic, e if l == 0 and t == 0 and r == 0 and b == 0 then pic, e = screen.image() else pic, e = screen.image(floor(l), floor(t), floor(r), floor(b)) end if not pic then return nil, e end
  pic:binaryzation(ct) return pic, d, floor(degree), floor(math.max(0, l)), floor(math.max(0, t))
end
local function placed(list, l, t) for _, p in ipairs(list or {}) do p.x, p.y = p.x + l, p.y + t end return list or {} end                                 -- places are those of the screen
local function dict_text(...) local pic, d, degree, l, t = prepared('dmOcrText', 2, ...) if not pic then if d then return nil, d end return '', {} end local s, list = pic:dm_ocr(d, degree) pic:destroy() return s, placed(list, l, t) end
local function dict_find(...)
  local pic, d, degree, l, t = prepared('dmFindText', 3, ...) if not pic then if d then return nil, d end return -1, -1, {} end
  local x, y, list = pic:dm_find_str(d, tostring((select(2, ...))), degree) pic:destroy() if not x or x == -1 then return -1, -1, {} end return floor(l + x), floor(t + y), placed(list, l, t)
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
-- Called through N.direct: the line of the script is one level further up.
local function self_of(fn, p) if not pos.is(p) then error(("bad argument #1 to '%s' (pos expected)"):format(fn), 4) end return pos.unpack(p) end
local function posnum(fn, i, v, n, d) -- counted from the first value after the object in p:click(…), with it in p.click(p, …)
  if v == nil and i <= n and d then return d elseif v == nil and d then return d end local x = (type(v) == 'number' or type(v) == 'string') and tonumber(v) if x then return x end local as = getinfo(3, 'n') error(("bad argument #%d to '%s' (number expected, got %s)"):format(as and as.namewhat ~= 'method' and as.name and i + 1 or i, fn, kind(v, n, i)), 4) end
local function press(x, y, ms) return gesture(x, y, function() sys.msleep(ms) end, unscaled) end
I['pos.click'] = function(p, ...) local x, y = self_of('click', p) local ms = ... ms = posnum('click', 1, ms, select('#', ...), 30) press(x, y, ms) end            -- ([ms = 30])
for _, name in ipairs { 'dbclick', 'double_click' } do                                                                                                            -- ([ms = 30[, pause = 100]])
  I['pos.' .. name] = function(p, ...) local x, y = self_of(name, p) local ms, pause = ... local n = select('#', ...) ms, pause = posnum(name, 1, ms, n, 30), posnum(name, 2, pause, n, 100) press(x, y, ms) sys.msleep(pause) press(x, y, ms) end
end
-- (pos or x, y[, step = 1[, rest = 500[, pause = 0]]]): steps until the target is no more than 5 pixels away, then five times 100 ms and one pixel more on the diagonal into the target, a rest, off.
for _, name in ipairs { 'touch_move_to', 'touchMoveTo' } do
  I['pos.' .. name] = function(p, ...)
    local x, y = self_of(name, p) local a = { ... } local n, i = select('#', ...), 3 local tx, ty if pos.is(a[1]) then tx, ty = pos.unpack(a[1]) i = 2 else tx, ty = posnum(name, 1, a[1], n), posnum(name, 2, a[2], n) end
    local step, rest, pause = math.max(1, posnum(name, i, a[i], n, 1)), posnum(name, i + 1, a[i + 1], n, 500), posnum(name, i + 2, a[i + 2], n, 0)
    return gesture(x, y, function(t)
      local function go(u, v) u, v = floor(u), floor(v) t._x, t._y = u, v unscaled(touch.move, t._id, u, v) end
      local far = math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2) local u, v = far > 0 and (tx - x) / far or 0, far > 0 and (ty - y) / far or 0
      for k = 1, floor((far - 5) / step + 1 - 1e-9) do if pause > 0 then sys.msleep(pause) end local d = k * step go(x + u * d + 1e-6, y + v * d + 1e-6) end
      for k = 4, 0, -1 do sys.msleep(100) go(tx - k, ty - k) end sys.msleep(rest)
    end, unscaled)
  end
end

return I

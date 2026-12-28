-- image.cv.videoio with the system's video host (Lua/compat/image_cv_video.lua, image_cv_h264.c, iOS/VideoHost.h): fourcc avc1 / AVC1 / H264 / h264 (and Motion JPEG in .mp4, .m4v, .mov) and files that are not Motion JPEG in AVI.
-- On the PC the host is tests/videohost.h, a raw container: what is checked here is the routing, the arguments, the conversion of the pictures and the lifetime of the handles, NOT H.264
-- (tests/device/cvh264_check.lua does that on a phone). Messages marked "original" are recorded in docs/ORIGINAL-20261225.md, "videoio".
local cv = require('image.cv')
local vio = cv.videoio
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function open() return tonumber(proc_get('stub.video.open')) or 0 end
local dir = os.getenv('HOME') .. '/' local path = dir .. 'cb_cvh264_test.mp4'
local function exists(p) local f = io.open(p, 'rb') if f then f:close() return true end return false end
os.remove(path)

-- arguments: the same sentences as the Motion JPEG path (original)
err("bad argument #2 to '?' (fourcc must be four bytes)", vio.open_writer, path, 'avc', 10, 32, 24) err("bad argument #3 to '?' (number expected, got string)", vio.open_writer, path, 'avc1', 'a', 32, 24)
err("bad argument #4 to '?' (number expected, got no value)", vio.open_writer, path, 'avc1', 10) err("bad argument #5 to '?' (number expected, got table)", vio.open_writer, path, 'H264', 10, 32, {})
err("bad argument #4 to '?' (invalid video dimensions)", vio.open_writer, path, 'avc1', 10, 0, 24) eq(exists(path), false)
do local w, why = vio.open_writer(dir .. 'cb_cvh264_nodir/x.mp4', 'avc1', 10, 32, 24) eq(w, nil) eq(why, 'could not open video writer for this codec and path')     -- original, 2026-12-26
  err("bad argument #3 to '?' (fps must be positive)", vio.open_writer, path, 'avc1', 0, 32, 24) eq(exists(path), false)
  w, why = vio.open_writer(dir .. 'cb_cvh264_refused.mp4', 'avc1', 10, 32, 24) eq(w, nil) eq(why, 'could not open video writer for this codec and path') eq(exists(dir .. 'cb_cvh264_refused.mp4'), false) eq(open(), 0) end   -- no file left

-- every spelling reaches the host; the object is the writer of the Motion JPEG path
for _, four in ipairs { 'avc1', 'AVC1', 'H264', 'h264', 'MJPG', 'jpeg' } do
  local w = vio.open_writer(path, four, 10, 4, 2) eq(getmetatable(w).__name, 'cv.vision.writer') eq(open(), 1) eq(w:write(cv.mat.zeros(2, 4, 'uint8C3')), true) w:release() eq(open(), 0)
  local f = io.open(path, 'rb') eq(f:read(8), 'MOCRAWV1') f:close() os.remove(path)
end

-- pictures: three channels as they are, one channel and four channels (matrix, picture) become blue, green, red
local w = vio.open_writer(path, 'avc1', 12.5, 6, 4)
do local mt = getmetatable(w) local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name release write') end
local function colour(i) local m = cv.mat.zeros(4, 6, 'uint8C3') for y = 0, 3 do for x = 0, 5 do m:set(y, x, { (i * 40 + x) % 256, (y * 50 + i) % 256, (x * y + i * 7) % 256 }) end end return m end
for i = 0, 4 do eq(w:write(colour(i)), true) end
do local g = cv.mat.zeros(4, 6, 'uint8') g:set(1, 2, 77) eq(w:write(g), true)
  local q = cv.mat.zeros(4, 6, 'uint8C4') q:set(3, 5, { 1, 2, 3, 200 }) eq(w:write(q), true)
  local pic = image.new(6, 4) eq(w:write(pic), true) pic:destroy() end
err("bad argument #2 to '?' (frame size differs from writer)", w.write, w, cv.mat.zeros(10, 10, 'uint8C3')) err("bad argument #2 to '?' (expected image_object or cv.mat)", w.write, w, 5)   -- original
err("bad argument #2 to '?' (unsupported image depth for this operation)", w.write, w, cv.mat.zeros(4, 6, 'float32'))
do local ok, why = w:write(cv.mat.zeros(4, 6, 'uint8C2')) eq(ok, false) eq(why, 'unsupported number of channels') end
eq(open(), 1) eq(select('#', w:release()), 0) eq(open(), 0) w:release() err("bad argument #1 to '?' (object has been released)", w.write, w, colour(0)) eq(open(), 0)

-- reading: the file is not an AVI, so the host opens it
local c = vio.open_file(path) eq(open(), 1)
do local mt = getmetatable(c) eq(mt.__name, 'cv.vision.capture') local ks = {} for k in pairs(mt) do ks[#ks + 1] = k end table.sort(ks) eq(table.concat(ks, ' '), '__gc __index __name get read release set') end
eq(c:get('frame_count'), 8) eq(math.type(c:get('frame_count')), 'float') eq(c:get('fps'), 12.5) eq(c:get('width'), 6) eq(c:get('height'), 4) eq(c:get('pos_frames'), 0) eq(c:get('pos_msec'), 0) eq(c:get('fourcc'), 861030210)
err("bad argument #2 to '?' (invalid option 'zzz')", c.get, c, 'zzz') err("bad argument #3 to '?' (number expected, got no value)", c.set, c, 'pos_frames')
local function same(m, want) eq(tostring(m), 'cv.mat(6x4x3 uint8)') for y = 0, 3 do for x = 0, 5 do for k = 0, 2 do eq(m:get(y, x, k), want:get(y, x, k), ('pixel %d %d %d'):format(y, x, k)) end end end end
for i = 0, 4 do same(c:read(), colour(i)) eq(c:get('pos_frames'), i + 1) end eq(c:get('pos_msec'), 320)
do local g = c:read() eq(g:get(1, 2, 0), 77) eq(g:get(1, 2, 1), 77) eq(g:get(1, 2, 2), 77) eq(g:get(0, 0, 0), 0)
  local q = c:read() eq(q:get(3, 5, 0), 1) eq(q:get(3, 5, 1), 2) eq(q:get(3, 5, 2), 3) end
eq(tostring(c:read()), 'cv.mat(6x4x3 uint8)') eq(c:read(), nil) eq(select('#', c:read()), 1) eq(c:get('pos_frames'), 8)
eq(c:set('pos_frames', 3), true) eq(c:get('pos_frames'), 3) same(c:read(), colour(3)) eq(c:set('pos_msec', 80), true) eq(c:get('pos_frames'), 1) same(c:read(), colour(1))
eq(c:set('pos_frames', 99), false) eq(c:set('pos_frames', 8), true) eq(c:get('pos_frames'), 8) eq(c:read(), nil) eq(c:set('pos_frames', -5), false) eq(c:set('pos_frames', 0), true) same(c:read(), colour(0)) eq(c:set('fps', 3), false) eq(c:get('fps'), 12.5)
eq(open(), 1) c:release() eq(open(), 0) c:release() err("bad argument #1 to '?' (object has been released)", c.read, c) err("bad argument #1 to '?' (object has been released)", c.get, c, 'fps')

-- what neither reader takes (original: nil, "could not open video file"), and a build without the host
do local f = io.open(dir .. 'cb_cvh264_junk.mp4', 'wb') f:write(('x'):rep(100)) f:close() local r, why = vio.open_file(dir .. 'cb_cvh264_junk.mp4') eq(r, nil) eq(why, 'could not open video file') os.remove(dir .. 'cb_cvh264_junk.mp4')
  r, why = vio.open_file(dir .. 'cb_cvh264_none.mp4') eq(r, nil) eq(why, 'could not open video file') eq(open(), 0)
  proc_put('stub.video', 'absent') r, why = vio.open_file(path) eq(r, nil) eq(why, 'could not open video file') proc_put('stub.video', '') end

-- a writer without a picture leaves no file; a collected writer ends its file; a collected reader gives its handle back
do local e = vio.open_writer(path, 'avc1', 10, 6, 4) eq(open(), 1) local ok, said = e:release() eq(ok, false) eq(said, 'could not save video file: No message available on STREAM') eq(open(), 0) eq(exists(path), false) end
do local lost = vio.open_writer(path, 'avc1', 10, 6, 4) lost:write(colour(2)) lost = nil collectgarbage() collectgarbage() eq(open(), 0)
  local r = vio.open_file(path) eq(r:get('frame_count'), 1) same(r:read(), colour(2)) r = nil collectgarbage() collectgarbage() eq(open(), 0) end
-- the Motion JPEG path is still the AVI written here, with the host present
do local a = dir .. 'cb_cvh264_test.avi' local m = vio.open_writer(a, 'MJPG', 10, 6, 4) eq(open(), 0) m:write(colour(0)) m:release() local f = io.open(a, 'rb') eq(f:read(4), 'RIFF') f:close()
  local r = vio.open_file(a) eq(open(), 0) eq(r:get('fourcc'), 861030210) r:release() os.remove(a) end
os.remove(path)
-- a path of the original's home folder, wherever that folder is here
do local O, H = '/var/mobile/Media/1ferver/res/cb_cvh264_o.mp4', XXT_HOME_PATH .. '/res/cb_cvh264_o.mp4' local w = assert(vio.open_writer(O, 'avc1', 10, 6, 4)) w:write(colour(1)) w:release() eq(exists(H), true)
  local r = assert(vio.open_file(O)) eq(r:get('frame_count'), 1) r:release() os.remove(H) end
-- left open on purpose: the end of the script must end this file (tests/cvh264/end.sh looks at it afterwards)
CVH264_OPEN = vio.open_writer(dir .. 'cb_cvh264_end.mp4', 'avc1', 10, 6, 4) CVH264_OPEN:write(colour(1))
print('observed_cv_h264 ok')

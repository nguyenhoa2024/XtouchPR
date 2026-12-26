-- Run inside the app on a phone after the build. Prints "PASS name", "FAIL name: reason" or "INFO name: value", then "CVH264 CHECK OK" or "CVH264 CHECK: n failed".
-- Checks image.cv.videoio with H.264 (iOS/VideoHost.swift over AVFoundation): writes 20 pictures of 64 x 48 at 10 per second (2 seconds) to log/cb_cvh264_a.mp4, reads them back, compares the
-- count, the size and the rough values of the pixels (H.264 loses detail: grey within 12, colours within 40), seeks, and does the same shorter for a .mov file. Its files are log/cb_cvh264_*
-- and are removed at the end. Touches nothing else: no screen, no setting. Run it once with the app in front and once from the web page with the app closed (the encoder may behave differently
-- in the background service).
local cv = require('image.cv')
local vio = cv.videoio
local pass, failed = 0, 0
local function check(name, f) local ok, e = pcall(f) if ok then pass = pass + 1 print('PASS ' .. name) else failed = failed + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end end
local function info(name, f) local ok, e = pcall(f) print('INFO ' .. name .. ': ' .. tostring(e)) end
local function eq(a, b, what) if a ~= b then error((what or 'value') .. ' ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end
local function near(a, b, d, what) if type(a) ~= 'number' or math.abs(a - b) > d then error((what or 'value') .. ' ' .. tostring(a) .. ', expected about ' .. tostring(b), 2) end end
local L = XXT_HOME_PATH .. '/log/cb_cvh264_'
local A, B, C = L .. 'a.mp4', L .. 'b.mov', L .. 'c.mp4'
local W, H, N, FPS = 64, 48, 20, 10
-- Picture i: the left half is grey 20 + 10 i (tells the pictures apart), the right half is blue 200, green 60, red 30 (tells the order of the channels).
local function grey(i) return 20 + 10 * i end
local function picture(i) local m = cv.mat.zeros(H, W, 'uint8C3') local g = grey(i) for y = 0, H - 1 do for x = 0, W - 1 do if x < W / 2 then m:set(y, x, { g, g, g }) else m:set(y, x, { 200, 60, 30 }) end end end return m end
-- The mean of channel k over a block well inside one half.
local function mean(m, x0, k) local s, n = 0, 0 for y = 16, 31 do for x = x0, x0 + 15 do s = s + m:get(y, x, k) n = n + 1 end end return s / n end
local function looks(m, i, what) eq(tostring(m), ('cv.mat(%dx%dx3 uint8)'):format(W, H), what) for k = 0, 2 do near(mean(m, 8, k), grey(i), 12, what .. ' grey channel ' .. k) end
  near(mean(m, 40, 0), 200, 40, what .. ' blue') near(mean(m, 40, 1), 60, 40, what .. ' green') near(mean(m, 40, 2), 30, 40, what .. ' red') end
local function size(p) local f = io.open(p, 'rb') if not f then return nil end local n = f:seek('end') f:close() return n end
for _, p in ipairs { A, B, C } do os.remove(p) end

check('write mp4', function()
  local w, why = vio.open_writer(A, 'avc1', FPS, W, H) assert(w, 'open_writer: ' .. tostring(why)) eq(getmetatable(w).__name, 'cv.vision.writer')
  for i = 0, N - 1 do local ok, e = w:write(picture(i)) if ok ~= true then error('write ' .. i .. ': ' .. tostring(ok) .. ' ' .. tostring(e)) end end
  eq(select('#', w:release()), 0) w:release() eq(pcall(w.write, w, picture(0)), false, 'write after release')
  local n = size(A) assert(n and n > 200, 'file size ' .. tostring(n)) local f = io.open(A, 'rb') local head = f:read(12) f:close() eq(head:sub(5, 8), 'ftyp', 'container')
end)
info('mp4 bytes', function() return size(A) end)
check('read mp4', function()
  local c, why = vio.open_file(A) assert(c, 'open_file: ' .. tostring(why)) eq(getmetatable(c).__name, 'cv.vision.capture')
  eq(c:get('width'), W, 'width') eq(c:get('height'), H, 'height') near(c:get('fps'), FPS, 0.01, 'fps') eq(c:get('frame_count'), N, 'frame_count') eq(c:get('pos_frames'), 0, 'pos_frames') eq(c:get('fourcc'), 861030210, 'fourcc')
  for i = 0, N - 1 do local m = c:read() assert(m, 'picture ' .. i .. ' missing') looks(m, i, 'picture ' .. i) eq(c:get('pos_frames'), i + 1, 'pos_frames') end
  eq(c:read(), nil, 'after the last picture') eq(c:read(), nil, 'after the last picture, again') do local ms = c:get('pos_msec') eq(ms ~= ms, true, 'the time after the end is not a number') end
  c:release() c:release() eq(pcall(c.read, c), false, 'read after release')
end)
check('seek', function()
  local c = assert(vio.open_file(A))
  for _, i in ipairs { 10, 3, 19, 0, 7 } do eq(c:set('pos_frames', i), true) eq(c:get('pos_frames'), i) local m = c:read() assert(m, 'picture ' .. i .. ' missing after seek') looks(m, i, 'seek to ' .. i) end
  eq(c:set('pos_msec', 500), true) eq(c:get('pos_frames'), 5) looks(c:read(), 5, 'seek to 500 ms') looks(c:read(), 6, 'the picture after a seek')
  eq(c:set('pos_frames', N), true) eq(c:read(), nil, 'seek to the end') c:release()
end)
check('mov, H264, grey and four channels, picture', function()
  local w, why = vio.open_writer(B, 'H264', 25, W, H) assert(w, 'open_writer: ' .. tostring(why))
  eq(w:write(picture(4)), true) local g = cv.mat.zeros(H, W, 'uint8') for y = 0, H - 1 do for x = 0, W - 1 do g:set(y, x, 120) end end eq(w:write(g), true)
  eq(w:write(cv.cvt_color(picture(9), 'bgr2bgra')), true) local pic = image.new(W, H) pic:replace_color(0, 0xff1e3cc8) eq(w:write(pic), true) pic:destroy() w:release()
  local c = assert(vio.open_file(B)) eq(c:get('frame_count'), 4, 'frame_count') near(c:get('fps'), 25, 0.01, 'fps') looks(c:read(), 4, 'mov picture')
  local m = c:read() for k = 0, 2 do near(mean(m, 8, k), 120, 12, 'grey picture channel ' .. k) near(mean(m, 40, k), 120, 12, 'grey picture channel ' .. k) end
  looks(c:read(), 9, 'four channels') m = c:read() near(mean(m, 8, 0), 200, 40, 'picture blue') near(mean(m, 8, 1), 60, 40, 'picture green') near(mean(m, 8, 2), 30, 40, 'picture red') eq(c:read(), nil) c:release()
end)
check('refusals', function()
  local w, why = vio.open_writer(L .. 'nodir/x.mp4', 'avc1', 10, W, H) eq(w, nil) eq(why, 'could not open video writer for this codec and path')
  w, why = vio.open_writer(C, 'XVID', 10, W, H) eq(w, nil) eq(why, 'unsupported video codec; use avc1/H264 or MJPG/JPEG') eq(size(C), nil, 'file left by a refused codec')
  local f = io.open(C, 'wb') f:write(('x'):rep(300)) f:close() local c c, why = vio.open_file(C) eq(c, nil) eq(why, 'could not open video file') os.remove(C)
end)
check('script end', function()                -- a writer that is never released: collecting it must end the file
  local w = assert(vio.open_writer(C, 'avc1', FPS, W, H)) for i = 0, 4 do w:write(picture(i)) end w = nil collectgarbage() collectgarbage()
  local c = assert(vio.open_file(C), 'the file of a collected writer does not open') eq(c:get('frame_count'), 5) looks(c:read(), 0, 'collected writer') c:release()
end)
-- Not requirements, facts for the report: what the encoder does with an odd size, a tiny size and no picture at all.
info('odd size 65x49', function() os.remove(C) local w, why = vio.open_writer(C, 'avc1', 10, 65, 49) if not w then return 'refused: ' .. tostring(why) end local ok, e = w:write(cv.mat.zeros(49, 65, 'uint8C3')) w:release()
  local c = vio.open_file(C) if not c then return 'write ' .. tostring(ok) .. ' ' .. tostring(e) .. ', file does not open' end local s = ('reads back %gx%g, %g pictures'):format(c:get('width'), c:get('height'), c:get('frame_count')) c:release() return s end)
info('size 16x16', function() os.remove(C) local w, why = vio.open_writer(C, 'avc1', 10, 16, 16) if not w then return 'refused: ' .. tostring(why) end local ok, e = w:write(cv.mat.zeros(16, 16, 'uint8C3')) w:release() return 'write ' .. tostring(ok) .. ' ' .. tostring(e) .. ', bytes ' .. tostring(size(C)) end)
info('no picture', function() os.remove(C) local w, why = vio.open_writer(C, 'avc1', 10, W, H) if not w then return 'refused: ' .. tostring(why) end w:release() return 'bytes ' .. tostring(size(C)) end)
info('time to write and read 20 pictures', function() os.remove(C) local t = os.clock() local w = assert(vio.open_writer(C, 'avc1', FPS, W, H)) local p = picture(0) for _ = 1, N do w:write(p) end w:release() local c = assert(vio.open_file(C)) while c:read() do end c:release() return ('%.0f ms of processor time'):format((os.clock() - t) * 1000) end)
for _, p in ipairs { A, B, C } do os.remove(p) end
print(failed == 0 and 'CVH264 CHECK OK' or 'CVH264 CHECK: ' .. failed .. ' failed')

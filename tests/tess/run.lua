-- Recorded answers of the original against ours. run.sh puts the folders in front: PICS (pictures), HERE (observed.lua), OWN (a folder with tessdata/own.traineddata).
local kept = {}
local function pic(n) if not kept[n] then local f = assert(io.open(PICS .. n .. '.bgra', 'rb')) local w, h = f:read('l'):match('(%d+) (%d+)') kept[n] = { f:read('a'), tonumber(w), tonumber(h) } f:close() end local d = kept[n] return assert(image.load_pixels_data(d[1], d[2], d[3], d[2] * 4)) end
local function one_line(v) return (tostring(v):gsub('\n', '\\n')) end
local good, bad, letters = 0, 0, 0
local function fail(n, what, want, got) bad = bad + 1 print(('FAIL %s %s\n  original %s\n  ours     %s'):format(n, what, one_line(want), one_line(got))) end
local function check(method, n, want, boxes, ...)
  local i = pic(n) local r = table.pack(pcall(i[method], i, ...)) i:destroy() if not r[1] then return fail(n, 'raised', want, r[2]) end if r.n ~= 3 or type(r[3]) ~= 'table' then return fail(n, 'results', '2 results', r.n) end
  if r[2] ~= want then return fail(n, 'text', want, r[2]) end
  local o, t = {}, {} for k, v in ipairs(r[3]) do o[k] = ('%d,%d,%d,%d,%.9g,%s'):format(v.x, v.y, v.w, v.h, v.confidence, v.text) t[k] = v.text assert(math.type(v.x) == 'integer' and math.type(v.confidence) == 'float') end
  if table.concat(o, ' ') ~= boxes then return fail(n, 'letters', boxes, table.concat(o, ' ')) end if r[3].text ~= table.concat(t) then return fail(n, 'text field', table.concat(t), r[3].text) end good, letters = good + 1, letters + #o
end
local function raises(method, n, want, ...) local o = ... local dir = type(o) == 'table' and type(o.data_path) == 'string' and o.data_path or XXT_HOME_PATH want = want:gsub('%%s', (dir:gsub('%%', '%%%%')))      -- the newest original (26 Dec 2026) names data_path here, the older one always its own folder
  local i = pic(n) local ok, e = pcall(i[method], i, ...) i:destroy() if ok or e ~= want then return fail(n, 'message', want, e) end good = good + 1 end
-- the last one or two arguments are the expected answer
local function T(method) return function(n, ...) local a = table.pack(...) check(method, n, a[a.n - 1], a[a.n], table.unpack(a, 1, a.n - 2)) end end
local function E(method) return function(n, ...) local a = table.pack(...) raises(method, n, a[a.n], table.unpack(a, 1, a.n - 1)) end end
local f = assert(io.open(HERE .. 'observed.lua')) local code = f:read('a') f:close()
for round = 1, 2 do assert(load(code))(T 'ocr_text', E 'ocr_text', T 'tess_ocr', E 'tess_ocr', OWN) end      -- twice with the same recognizer: what was read before must not change anything
print(('recorded answers: %d equal (%d letters), %d different'):format(good, letters, bad)) assert(bad == 0, 'different answers')

-- ---------- ours ----------
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local i = pic('4_i')
eq(require('image.tess_ocr').tess_ocr(i, 'eng'), 'Hello 123\n\n') local ok, e = pcall(require('image.tess_ocr').tess_ocr, i, 'xx') eq(e, 'load `' .. XXT_HOME_PATH .. '/tessdata/xx.traineddata` failed.')
-- forms of the third argument, as observed: text, then the values that give it
local g = pic('4_g') for text, l in pairs { ['Gold 77\n\n'] = { ' ffd020-303030', 'ffd020-303030 ', 'ffd020-3030', 'ffd020-303030, 000000-101010', 'ffd020 - 303030', '0ffd020-303030', { { 0xffd020, 0x303030 } }, { { 0xffd020 } } }, [''] = { 'ffd02-303030', 'ffffff-000000', { 0xffd020, 0x303030 }, { 'a' }, { { 'a', 'b' } }, { { 'ffd020', '303030' } } } } do
  for k, v in ipairs(l) do local r = table.pack(pcall(g.ocr_text, g, 'eng', v)) if r[2] ~= text then bad = bad + 1 print('FAIL binarization', json.encode(v), one_line(r[2])) end end end
for _, v in ipairs { 'ffd020', '0xffd020-0x303030', 'ffd020-303030,', ',ffd020-303030', 'ffd020-303030,000000', 'ffd020-303030;000000-101010', 'gfd020-303030', '#ffd020-303030', 'ffd020-303030-ffd020' } do
  for _, o in ipairs { false, 'eng', { engine = 'apple' } } do ok, e = pcall(g.ocr_text, g, o or nil, v) eq(e, "bad argument #2(binopt) to ':ocr_text' (string as `XXXXXX-XXXXXX,...` expected, got `" .. v .. "`)") end end assert(bad == 0, 'binarization')
-- an own file in tessdata wins, also one with a hyphen in its name; a damaged one is an error and nothing worse
local function read(p) local f = assert(io.open(p, 'rb')) local s = f:read('a') f:close() return s end local function write(p, s) local f = assert(io.open(p, 'wb')) f:write(s) f:close() end
local home, own = XXT_HOME_PATH .. '/tessdata/', read(OWN .. '/tessdata/own.traineddata') write(home .. 'my-digits.traineddata', own) eq(i:ocr_text { lang = 'my-digits', white_list = '0123456789' }:match('123') , '123') eq(i:ocr_text('my-digits'), 'Hello 123\n\n') eq(i:ocr_text('nofile+my-digits'), 'Hello 123\n\n')
for n, s in ipairs { '', 'x', 'hello\n', own:sub(1, 40), own:sub(1, 900000), own:sub(1, 4) .. ('\255'):rep(80), ('\0'):rep(4096), own:sub(1, 84) .. ('\0'):rep(#own - 84) } do write(home .. 'bad.traineddata', s) ok, e = pcall(i.ocr_text, i, { engine = 'tesseract', lang = 'bad' }) assert(not ok and e:find('bad.traineddata` failed', 1, true), n .. ': ' .. tostring(e)) end
local n = 0 for name in DAMAGED:gmatch('%S+') do n = n + 1 write(home .. 'bad.traineddata', read(OWN .. '/tessdata/' .. name .. '.traineddata')) ok, e = pcall(i.ocr_text, i, { engine = 'tesseract', lang = 'bad' }) assert(not ok and e:find('bad.traineddata` failed', 1, true), name .. ': ' .. tostring(e)) end eq(n, 15)
eq(i:ocr_text('eng'), 'Hello 123\n\n') write(home .. 'eng.traineddata', 'broken') ok, e = pcall(i.ocr_text, i, 'eng') assert(not ok and e:find('eng.traineddata` failed', 1, true)) os.remove(home .. 'eng.traineddata') eq(i:ocr_text('eng'), 'Hello 123\n\n')
-- Vision keeps what it had: no options, engine apple, its own languages, Vietnamese (there is no Vision here: nil and a reason)
for _, o in ipairs { false, { engine = 'apple' }, { engine = 'Vision', lang = 'eng' }, 'en-US', { lang = 'zh-Hans' }, { lang = { 'en-US', 'vi-VN' } }, 'vi', 'vie', 'vi-VN', { engine = 'tesseract', lang = 'vie' }, 'chi_sim' } do local a, why = i:ocr_text(o or nil) assert(a == nil and type(why) == 'string' and why:find('vocr'), json.encode(o)) end
ok, e = pcall(i.ocr_text, i, { engine = 'tesseract', lang = 'chi_sim' }) assert(not ok and e:find('chi_sim.traineddata', 1, true)) local d = pic('4_i') d:destroy() ok, e = pcall(d.ocr_text, d, 'eng') eq(e, "':ocr_text' bad argument #1 to 'tess_ocr' (the image has been destroyed)")
-- place in the script that called
ok, e = pcall(function() local a = i:ocr_text('xx') return a end) assert(e:find(':%d+: \':ocr_text\' load'), e)
-- the screen (runner.c shows 3_screen): places count from the corner of the screen; corners in any order; messages name the function and its own arguments
local whole, there = pic('3_screen'):ocr_text('eng') local a, b = screen.ocr_text(0, 0, 0, 0, 'eng') eq(a, whole) eq(#b, #there) eq(b[9].x, there[9].x) local r, s = screen.ocr_text(110, 390, 740, 460, { lang = 'eng' }) eq(r, 'Wi-Fi Home 5G >\n\n') eq(s[1].text, 'W') assert(s[1].x > 118 and s[1].x < 124 and s[1].y > 405 and s[1].y < 420, s[1].x .. ',' .. s[1].y)
local r2, s2 = screen.ocr_text(740, 460, 110, 390, 'eng') eq(r2, r) eq(s2[1].x, s[1].x) eq(s2[1].y, s[1].y) eq(screen.ocr_text(2000, 2000, 2100, 2100, 'eng'), '')
for want, l in pairs { ['screen.ocr_text load `' .. XXT_HOME_PATH .. '/tessdata/xx.traineddata` failed.'] = { 'xx' }, ["bad argument #5(lang) to 'screen.ocr_text' (opt.string.table expected, got boolean)"] = { true }, ["bad argument #6(binopt) to 'screen.ocr_text' (opt.number.string.table.boolean expected, got function)"] = { 'eng', next },
  ["bad argument #6(binopt) to 'screen.ocr_text' (string as `XXXXXX-XXXXXX,...` expected, got `x`)"] = { 'eng', 'x' } } do ok, e = pcall(screen.ocr_text, 0, 0, 5, 5, table.unpack(l)) eq(e, want) end
-- speed
local function ms(n, times, o) local p = pic(n) local t = sys.mtime() for _ = 1, times do p:ocr_text(o) end return (sys.mtime() - t) / times end
print(('speed: a line %.0f ms, a line of digits %.0f ms, a whole screen %.0f ms'):format(ms('1_2', 5, 'eng'), ms('5_s20', 5, { white_list = '0123456789' }), ms('3_screen', 2, 'eng')))

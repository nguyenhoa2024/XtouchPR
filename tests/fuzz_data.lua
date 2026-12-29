-- Damaged data for readers that tests/fuzz_parse.lua does not reach: ZIP files with the real library (iOS/ZipBackend.c), libzip and libarchive, YAML, dot matrix fonts, compressed data, XML, QR codes,
-- programs with a signature. Built and run by tests/fuzzdata.sh with ASan/UBSan. A Lua error is fine; a crash, an overflow or a hang is not.
math.randomseed(FUZZ_SEED) local R = math.random local D = file.currentdir() .. '/d' .. FUZZ_SEED file.remove(D) file.mkdir_p(D)
local function eq(a, b, w) if a ~= b then error(('%s: got %s, expected %s'):format(w, tostring(a), tostring(b)), 2) end end
local Z = zip local open_ok, brim = pcall(require, 'zip') zip = Z local has_archive, archive = pcall(require, 'archive') local has_yaml, yaml = pcall(require, 'yaml')
if FUZZ_ALL then assert(open_ok and has_archive and has_yaml, 'a library is missing') end
local cv = require('image.cv')
local edge = { '\0', '\255', '\127', '\128', '\1', '\0\0\0\0', '\255\255\255\255', '\127\255\255\255', '\255\255\255\127', '\0\0\1\0', '4294967295', '-1', '99999999999', '$', '.', '@', ('A'):rep(300), 'PK\3\4', 'PK\1\2', 'PK\5\6', '&a', '*a', '\n', '- ', ': ' }
local function pick(t) return t[R(#t)] end
local function mutate(s)
  for _ = 1, R(1, 4) do local k, at = R(6), R(1, math.max(1, #s))
    if k == 1 then s = s:sub(1, at) elseif k == 2 then s = s:sub(1, at) .. s:sub(at + R(1, 9)) elseif k == 3 then s = s:sub(1, at) .. pick(edge) .. s:sub(at + 1) elseif k == 4 then local e = pick(edge) s = s:sub(1, at - 1) .. e .. s:sub(at + #e)
    elseif k == 5 then local to = math.min(#s, at + R(1, 60)) s = s:sub(1, to) .. s:sub(at, to) .. s:sub(to + 1) else s = s:sub(1, at - 1) .. string.char(R(0, 255)) .. s:sub(at + 1) end end
  return s
end

-- ZIP files as they are made here, plain and with both encryptions
file.mkdir_p(D .. '/in/sub') file.writes(D .. '/in/a.txt', ('hello '):rep(200)) file.writes(D .. '/in/sub/b.bin', '\0\1\2')
local zips = {} for i, pw in ipairs { false, 'pw' } do local p = D .. '/' .. i .. '.zip' assert(file.zip(p, D .. '/in', pw or nil)) zips[i] = file.reads(p) end
do local p = D .. '/3.zip' local z = assert(zip.open(p, zip.CREATE, 'pw')) z:add('x/y.txt', ('abc'):rep(500)) z:add('z', '') z:close() zips[3] = file.reads(p) end
do local p = D .. '/1.zip' local z = zip.open(p) local n, whole = 0, nil for i = 1, z:count() do if z:item(i):find('a%.txt$') then n = i end end assert(n > 0)
  whole = {} eq(z:each(n, function(s) whole[#whole + 1] = s end), true, 'each') eq(table.concat(whole), ('hello '):rep(200), 'each')
  pcall(z.each, z, n, function() for i = 1, z:count() do z:each(i, function() end) end end) pcall(z.each, z, n, function() z:read(1) end) eq(z:count() > 0, true, 'after nested reading')      -- the archive used inside its own callback
  eq((pcall(z.each, z, n, function() z:close() end)), false, 'closed in its own callback') eq((pcall(z.count, z)), false, 'closed') end
local function read_zip(s, path)
  file.writes(path, s)
  for _, pw in ipairs { false, 'pw' } do
    local z = zip.open(path, zip.RDONLY, pw or nil)
    if z then local ok, n = pcall(z.count, z) if ok then for i = 1, math.min(n, 20) do pcall(z.item, z, i) pcall(z.read, z, i) pcall(z.each, z, i, function(part) return #part < 100000 end) end end pcall(z.locked, z) pcall(z.extract, z, D .. '/x') pcall(z.close, z) end
    file.unzip(path, D .. '/out', pw or nil)
  end
  if open_ok then local a = brim.open(path, R(3) == 1 and brim.CHECKCONS or 0)
    if a then for i = 1, math.min(#a, 20) do pcall(a.stat, a, i) pcall(a.get_name, a, i) local ok, f = pcall(a.open, a, i) if ok and f then pcall(f.read, f, 5000) pcall(f.close, f) end end pcall(a.get_archive_comment, a) if R(2) == 1 then pcall(a.add, a, 'new', 'string', 'text') pcall(a.delete, a, 1) end pcall(a.close, a) end end
end
local function read_archive(s) if not has_archive then return end
  local sent = false local ok, r = pcall(archive.read, { reader = function() if sent then return nil end sent = true return s end }) if not ok then return end
  pcall(function() for h in function() return r:next_header() end do h:pathname() h:size() local got = 0 for d in function() return r:data() end do got = got + #d if got > 1 << 20 then break end end end end) pcall(r.close, r)
end
local tgz if has_archive then local out = {} local w = archive.write { format = 'pax-restricted', compression = 'gzip', writer = function(_, d) if d then out[#out + 1] = d return #d end end }
  w:header(archive.entry { pathname = 'x/y.txt', mode = 32768 | 420, size = 2000, mtime = { 1577836800, 0 } }) w:data(('line'):rep(500)) w:close() tgz = table.concat(out) end

-- the code "hello world", from tests/compat/observed_cv_feat.lua
local CELLS = { '#######..#.##.#######', '#.....#.##.#..#.....#', '#.###.#.##..#.#.###.#', '#.###.#..#.#..#.###.#', '#.###.#.#...#.#.###.#', '#.....#.#..##.#.....#', '#######.#.#.#.#######', '........#####........', '##.#..##.##...###.##.', '...#.#.####...###..##', '#.#..##..##.#..#.##.#',
  '.##.##.#####..#.##.##', '###.#.##..#.##.##....', '........#.##......#.#', '#######.#.....######.', '#.....#..####..#....#', '#.###.#....#.#.....#.', '#.###.#.###....######', '#.###.#..#..#.#.#.#.#', '#.....#.#..#.#.......', '#######.##..#.##.#.#.' }
local Q = cv.objdetect.qr_code_detector()
local function code(cell, pad, wrong, size) local n = #CELLS local w = size or n * cell + 2 * pad local m = cv.mat.zeros(w, w, 'uint8c1')
  for y = 0, w - 1 do for x = 0, w - 1 do local cx, cy = (x - pad) // cell + 1, (y - pad) // cell + 1 local dark = cx >= 1 and cy >= 1 and cx <= n and cy <= n and CELLS[cy]:sub(cx, cx) == '#' if not dark then m:set(y, x, 255) end end end
  for _ = 1, wrong do local x, y = pad + R(0, n - 1) * cell, pad + R(0, n - 1) * cell local v = R(2) == 1 and 0 or 255 for i = 0, cell - 1 do for j = 0, cell - 1 do if y + i < w and x + j < w then m:set(y + i, x + j, v) end end end end
  return m end
eq((Q:detect_and_decode(code(3, 8, 0))), 'hello world', 'QR code')
local function read_code() local m = code(R(2, 4), R(0, 12), R(0, 60), R(6) == 1 and R(20, 90) or nil) pcall(Q.detect_and_decode, Q, m) local c = {} for i = 1, 4 do c[i] = { x = R(-20, 120), y = R(-20, 120) } end pcall(Q.decode, Q, m, c) end

-- dot matrix fonts: text in, search on a picture
local font = '5D0$+$0.0.5$3.3\nF1$L$0.0.5$4.2\n5D@1$x$0.0.6$3.3\n8$i$1$4$2\nFFFF$ab$0.0.16$4.4\n'
local page = image.new(40, 30) for _ = 1, 300 do page:set_color(R(0, 39), R(0, 29), 0xffffff) end
local function read_font(s) local d = matrix_dict.new() pcall(d.add_with_string, d, s) for _, line in ipairs(s:split('\n')) do pcall(image.load_matrix, line) pcall(d.add, d, line) end
  for name, f in pairs(getmetatable(d).__index) do if type(f) == 'function' and not name:find('^__') and not name:find('file') then pcall(f, d, pick { s, page, 'x', 1, d }, pick { 'x', 80, page, s }) end end end

local text = { [[
a: &x [1, 2.5, "q\u0041", 'it''s', ~, 0x1F, 1e3, yes]
b: *x
? {k: v}
: |
  block
  text
c: !!binary aGVsbG8=
d: >-
  folded
<<: {m: 1}
--- # second
- - nested
...
]], '%YAML 1.1\n%TAG ! tag:x,2000:\n---\n!t {a: !!int "3", b: [*n, &n 1]}\n' }
local xml = '<?xml version="1.0"?><!-- c --><a x="1" y=\'&lt;&#65;&#x41;\'><![CDATA[ <raw> ]]><b:c xmlns:b="u">t &amp; t</b:c><d/><?pi v?></a>'
local long = ('hello world '):rep(300)
local S = {
  { function() return pick(zips) end, function(s) read_zip(s, D .. '/m.zip') end }, { function() return pick(zips) end, read_archive }, { function() return tgz or '' end, read_archive },
  { function() return pick(text) end, function(s) if has_yaml then local ok, v = pcall(yaml.load, s, { all = R(2) == 1 }) if ok then pcall(yaml.dump, { v }) end end end },
  { function() return font end, read_font },
  { function() return xml end, function(s) local x = require('slaxml') pcall(x.dom, x, s) pcall(function() x:parser():parse(s, { stripWhitespace = R(2) == 1 }) end) end },
  { function() return json.encode { a = { 1, 2, { b = 'x\u{1F600}\n' } }, c = 1e300, d = json.null } end, function(s) local c = require('cjson') pcall(c.decode, s) pcall(json.decode, s) end },
  { function() return string.lzma(long) end, function(s) pcall(string.unlzma, s) end },
  { function() return string.deflate and string.deflate(long) or '' end, function(s) if string.inflate then pcall(string.inflate, s) end end },
}
do local ok, zl = pcall(require, 'zlib') if ok and zl.deflate then local s = zl.deflate()(long, 'finish') S[#S + 1] = { function() return s end, function(b) pcall(function() zl.inflate()(b) end) end } end end
for i = 1, FUZZ_N do
  local x = S[R(#S)] local s = x[1]() if R(20) > 1 then s = mutate(s) end if FUZZ_TRACE then sys.log(i .. ' ' .. #s) end
  local c = os.clock() x[2](s) if i % 10 == 0 then read_code() end if os.clock() - c > 20 then file.writes(D .. '/slow', s) error('slow data') end
end
file.remove(D)

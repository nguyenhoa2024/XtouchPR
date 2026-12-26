-- file.* theo handbook, trên thư mục tạm thật.
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local D = file.currentdir() .. '/ft' file.remove(D) assert(file.mkdir_p(D))
local function p(s) return D .. '/' .. s end
local function fails(ok, e) if ok ~= false or type(e) ~= 'string' then error(tostring(ok) .. ' ' .. tostring(e), 2) end end
-- ghi, đọc, nối, cỡ, băm
eq(file.writes(p '1.txt', '苟'), true) eq(file.appends(p '1.txt', '利'), true) eq(file.reads(p '1.txt'), '苟利') eq(file.size(p '1.txt'), 6)
fails(file.writes(p 'khong/1.txt', 'x')) fails(file.appends(p 'khong/1.txt', 'x'))
local v, e = file.size(D) assert(v == nil and e) v, e = file.size(p 'khong') assert(v == nil and e) v, e = file.reads(p 'khong') assert(v == nil and e)
eq(file.md5(p '1.txt'), string.md5('苟利')) eq(file.sha1(p '1.txt'), string.sha1('苟利')) v, e = file.md5(p 'khong') assert(v == nil and e) v, e = file.sha1(D) assert(v == nil and e)
for _, n in ipairs { 0, 1, 55, 56, 63, 64, 65, 119, 120, 65535, 65536, 65537, 200000 } do local s = ('ab\0\xff7'):rep(n // 5 + 1):sub(1, n) file.writes(p 'h', s) eq(file.md5(p 'h'), utils.md5(s)) eq(file.sha1(p 'h'), utils.sha1(s)) eq(file.sha256(p 'h'), utils.sha256(s)) eq(file.crc32(p 'h'), utils.crc32(s)) end
-- exists
eq(file.exists(p '1.txt'), 'file') eq(file.exists(D .. '/'), 'directory') eq(file.exists(p 'khong'), false)
-- touch
eq(file.touch(p '1.txt', 1000, 2000), true) eq(file.attrs(p '1.txt').access, 1000) eq(file.attrs(p '1.txt').modification, 2000) eq(file.touch(p '1.txt', 5000), true) eq(file.attrs(p '1.txt').modification, 5000)
eq(file.touch(p '1.txt'), true) assert(math.abs(file.attrs(p '1.txt').modification - os.time()) < 5) assert(file.touch(p 'moi') == nil) eq(file.exists(p 'moi'), false) eq(require('lfs').touch(p '1.txt', 7, 8), true) eq(file.attrs(p '1.txt').modification, 8)
-- dòng: tài liệu "0 = dòng cuối + 1, âm = tính từ cuối", thiếu dòng thì chèn dòng rỗng, bỏ BOM
local T = p 't.txt'
eq(file.set_lines(T, { '苟利国家生死以', '岂因祸福避趋之' }), true) eq(#file.get_lines(T), 2) eq(file.line_count(T), 2) eq(file.get_line(T, 1), '苟利国家生死以') eq(file.get_line(T, -1), '岂因祸福避趋之') eq(file.get_line(T, -2), '苟利国家生死以') eq(file.get_line(T, 0), '') eq(file.get_line(T, 9), '') eq(file.get_line(T, -9), '苟利国家生死以')
v, e = file.get_line(p 'khong', 1) assert(v == nil and e) v, e = file.get_lines(p 'khong') assert(v == nil and e) eq(file.line_count(p 'khong'), nil)
file.remove(T) eq(file.set_line(T, 3, '哈哈哈'), true) eq(table.concat(file.get_lines(T), '|'), '||哈哈哈') eq(file.set_line(T, -3, 'a'), true) eq(file.set_line(T, 0, 'cuối'), true) eq(table.concat(file.get_lines(T), '|'), 'a||哈哈哈|cuối') eq(file.set_line(T, -9, 'x'), true) eq(file.get_line(T, 1), 'x')
file.remove(T) eq(file.insert_line(T, 2, '岂因祸福避趋之'), true) eq(table.concat(file.get_lines(T), '|'), '|岂因祸福避趋之') eq(file.insert_line(T, 1, 'đầu'), true) eq(file.insert_line(T, -1, 'trước cuối'), true) eq(file.insert_line(T, 0, 'cuối'), true) eq(file.insert_line(T, 8, 'xa'), true)
eq(table.concat(file.get_lines(T), '|'), 'đầu||trước cuối|岂因祸福避趋之|cuối|||xa')
eq(file.insert_lines(T, 0, { 'x', 'y' }), true) eq(file.insert_lines(T, 2, { '1', '2' }), true) eq(table.concat(file.get_lines(T), '|'), 'đầu|1|2||trước cuối|岂因祸福避趋之|cuối|||xa|x|y')
local ok, line = file.remove_line(T, 3) eq(ok, true) eq(line, '2') ok, line = file.remove_line(T, -1) eq(line, 'y') fails(file.remove_line(T, 0)) fails(file.remove_line(T, 99)) fails(file.remove_line(p 'khong', 1)) eq(file.exists(p 'khong'), false)
fails(file.set_lines(p 'khong/x', { 'a' })) fails(file.set_line(p 'khong/x', 1, 'a')) fails(file.insert_line(p 'khong/x', 1, 'a')) fails(file.insert_lines(p 'khong/x', 1, { 'a' }))
file.writes(T, '\xEF\xBB\xBFmột\r\nhai\nba') eq(file.get_line(T, 1), 'một') eq(file.set_line(T, 2, 'HAI'), true) eq(file.reads(T), 'một\r\nHAI\r\nba') eq(file.insert_line(T, 0, 'bốn'), true) eq(file.reads(T), 'một\r\nHAI\r\nba\r\nbốn')      -- the original writes CR LF everywhere
 eq(file.get_line(T, -1), 'bốn') eq(file.get_line(T, -2), 'ba')
file.writes(T, 'a\nb') file.remove_line(T, 2) eq(file.reads(T), 'a') file.writes(T, 'a\nb\n') file.remove_line(T, 1) eq(file.reads(T), 'b\r\n') eq(file.set_lines(T, {}), true) eq(file.size(T), 0) eq(file.set_lines(T, 1, {}), true)
file.writes(T, 'a\nb\nc\n') eq(file.set_lines(T, 2, { 'B', 'C' }), true) eq(file.reads(T), 'a\r\nB\r\nC\r\n') fails(file.set_lines(T, 4, { 'x', 'y' }))
-- copy / move: "chép THÀNH", mặc định không ghi đè
file.writes(p 'a.txt', 'A') file.writes(p 'b.txt', 'B')
eq(file.copy(p 'a.txt', p 'c.txt'), true) eq(file.reads(p 'c.txt'), 'A') fails(file.copy(p 'b.txt', p 'c.txt')) eq(file.reads(p 'c.txt'), 'A') fails(file.move(p 'b.txt', p 'c.txt')) eq(file.reads(p 'b.txt'), 'B')
eq(file.copy(p 'b.txt', p 'c.txt', 'overwrite'), true) eq(file.reads(p 'c.txt'), 'B') eq(file.move(p 'a.txt', p 'c.txt', 'o'), true) eq(file.reads(p 'c.txt'), 'A') eq(file.exists(p 'a.txt'), false)
fails(file.copy(p 'c.txt', p 'c.txt')) fails(file.copy(p 'c.txt', D .. '/./c.txt', 'o')) eq(file.reads(p 'c.txt'), 'A') fails(file.copy(p 'c.txt', p 'b.txt', 'm')) eq(pcall(file.copy, p 'c.txt', p 'z', 'la'), false) fails(file.copy(p 'khong', p 'z')) fails(file.move(p 'c.txt', p 'khong/z')) eq(file.reads(p 'c.txt'), 'A')
local function tree(root, files) for k, s in pairs(files) do file.mkdir_p(p(root .. '/' .. k):match('^(.*)/')) file.writes(p(root .. '/' .. k), s) end end
local function show(root) local t = {} for _, f in ipairs(file.list(p(root), true)) do if file.exists(f) == 'file' then t[#t + 1] = f:sub(#p(root) + 2) .. '=' .. file.reads(f) end end table.sort(t) return table.concat(t, ' ') end
tree('src', { ['1'] = 's1', ['sub/2'] = 's2', ['sub/sâu/3'] = 's3' }) file.mkdir_p(p 'src/rỗng') assert(file.link('sub/2', p 'src/lk', true) and file.link('không có', p 'src/gãy', true))
eq(file.copy(p 'src', p 'dst/'), true) eq(show('dst'), '1=s1 lk=s2 sub/2=s2 sub/sâu/3=s3') eq(file.exists(p 'dst/rỗng'), 'directory') eq(file.lattrs(p 'dst/lk').target, 'sub/2') eq(file.lattrs(p 'dst/gãy').target, 'không có')
fails(file.copy(p 'src', p 'dst')) fails(file.copy(p 'src', p 'src/sub/x')) eq(file.exists(p 'src/sub/x'), false) fails(file.move(p 'src', p 'src/x')) fails(file.copy(p 'src/sub', p 'src', 'o')) eq(file.exists(p 'src/sub/2'), 'file')
tree('m1', { a = 'mới', b = 'mới', ['d/x'] = 'mới', ['d/y'] = 'mới' }) tree('m2', { b = 'cũ', c = 'cũ', ['d/y'] = 'cũ' })
eq(file.copy(p 'm2', p 'k1'), true) eq(file.copy(p 'm1', p 'k1', 'merge'), true) eq(show('k1'), 'a=mới b=cũ c=cũ d/x=mới d/y=cũ')
eq(file.copy(p 'm2', p 'k2'), true) eq(file.copy(p 'm1', p 'k2', 'mo'), true) eq(show('k2'), 'a=mới b=mới c=cũ d/x=mới d/y=mới')
eq(file.copy(p 'm2', p 'k3'), true) eq(file.copy(p 'm1', p 'k3', 'o'), true) eq(show('k3'), show('m1')) eq(#file.list(D, false), #file.list(D)) for _, n in ipairs(file.list(D)) do assert(not n:find('moc-', 1, true), n) end
eq(file.copy(p 'm1', p 'n1'), true) eq(file.move(p 'n1', p 'k1', 'overwrite-merge'), true) eq(show('k1'), 'a=mới b=mới c=cũ d/x=mới d/y=mới') eq(file.exists(p 'n1'), false)
eq(file.copy(p 'm1', p 'n2'), true) eq(file.copy(p 'm2', p 'k4'), true) eq(file.move(p 'n2', p 'k4', 'm'), true) eq(show('k4'), 'a=mới b=cũ c=cũ d/x=mới d/y=cũ') eq(show('n2'), 'b=mới d/y=mới')
file.writes(p 'e1/x', '') tree('e1', { x = 'tệp' }) tree('e2', { ['x/z'] = 'thư mục' }) eq(file.copy(p 'e1', p 'e2', 'om'), true) eq(show('e2'), 'x=tệp') eq(file.move(p 'src', p 'đổi tên'), true) eq(file.exists(p 'src'), false)
-- hàm "chép vào thư mục" trong tài liệu
local function into(src, dir, mode) if file.exists(dir) ~= 'directory' then return false, 'Target is not a directory' end local name = assert(file.path.last_component(src)) return file.copy(src, assert(file.path.add_component(dir, name)), mode) end
eq(into(p 'c.txt', p 'k1/'), true) eq(file.reads(p 'k1/c.txt'), 'A') fails(into(p 'c.txt', p 'k1/')) eq(into(p 'c.txt', p 'k1', 'overwrite'), true)
-- find
tree('AppGroup', { ['AAAA-01/Library/Preferences/x.plist'] = '1', ['BBBB-02/Library/Preferences/y.plist'] = '2', ['BBBB-02/Library/Preferences/y.txt'] = '3', ['khác/Library/Preferences/z.plist'] = '4' })
eq(#file.find(p 'AppGroup/*/Library/Preferences/*.plist'), 3) eq(#file.find(p 'AppGroup/[!k]*/Library/Preferences/?.plist'), 2) eq(#file.find(p 'AppGroup/không/*'), 0)
local want = p 'AppGroup/AAAA-01/Library/Preferences/x.plist'
local r = file.find { p 'AppGroup/', function(s) return s:match('^[A-F0-9]+%-[A-F0-9]+$') end, '/Library/Preferences/', function(s) return s:match('%.plist$') end } table.sort(r) eq(#r, 2) eq(r[1], want)
r = file.find { p 'AppGroup/', { '^[A-F0-9]+%-[A-F0-9]+$' }, '/Library/Preferences/', { '%.plist$' } } table.sort(r) eq(#r, 2) eq(r[1], want) eq(#file.find { p 'AppGroup/AAAA-', { '^%d%d$' }, '/Library' }, 0) r = file.find { p 'AppGroup', 'AAAA-01', 'Library' } eq(#r, 1) eq(r[1], p 'AppGroup/AAAA-01/Library')                      -- every element is a whole name
eq(#file.find { p 'AppGroup/', function(s) return s == 'không' end }, 0) eq(#file.find { p 'AppGroup', 5 }, 0) eq(#file.find { p 'AppGroup', {} }, 0) assert(not pcall(file.find))
-- remove: cả cây, không đi theo liên kết
file.link(p 'k1', p 'k2/tới-k1', true) eq(file.remove(p 'k2'), true) eq(file.exists(p 'k2'), false) eq(file.exists(p 'k1/a'), 'file') file.link(p 'k1', p 'lk', true) eq(file.remove(p 'lk'), true) eq(file.exists(p 'k1/a'), 'file') fails(file.remove(p 'khong'))
-- zip / unzip: empty folders are kept, mode 0755, an empty password is none
file.mkdir_p(p 'z/rỗng/sâu') file.writes(p 'z/a.txt', 'A') file.writes(p 'z/b/c.txt', 'x') file.mkdir_p(p 'z/b') file.writes(p 'z/b/c.txt', 'C')
eq(file.zip(p 'z.zip', p 'z'), true) eq(file.unzip(p 'z.zip', p 'ra'), true) eq(show('ra/z'), 'a.txt=A b/c.txt=C') eq(file.exists(p 'ra/z/rỗng/sâu'), 'directory') eq(file.attrs(p 'ra/z/a.txt').permissions, 'rwxr-xr-x') eq(file.zip(p 'z2.zip', p 'z', ''), true) eq(file.unzip(p 'z2.zip', p 'ra2', ''), true) eq(show('ra2/z'), 'a.txt=A b/c.txt=C')
-- plist.read: three forms; a date is a string "Date<|:|>…", data its bytes; data_convert keeps the types
file.writes(p 'o.plist', '{ arr = ( 46, 99, 7 ); dict = { a = 55; }; rong = (); d = <0a0b>; }') local pl = plist.read(p 'o.plist') eq(pl.arr[1], '46') eq(pl.dict.a, '55') eq(pl.d, '\n\v') assert(plist.dump(pl):find('<key>rong</key>%s*<array')) local rt = plist.data_convert(file.reads(p 'o.plist'), 'binary') eq(plist.load(rt).arr[3], '7') assert(plist.data_convert(rt):find('<data>%s*Cgs=%s*</data>')) assert(plist.data_convert(rt, 'openstep'):find('{length = 2, bytes = 0x0a0b}', 1, true))
local px = '<plist version="1.0"><dict><key>d</key><date>2025-06-09T17:40:00Z</date><key>b</key><data/><key>i</key><integer>7</integer><key>l</key><array><data>AA==</data><string>x</string></array></dict></plist>' eq(plist.load(px).d, 'Date<|:|>2025-06-09T17:40:00.000Z') eq(plist.load(px).b, '') eq(plist.load(px).i, 7) eq(plist.load(px).l[2], 'x') assert(plist.data_convert(px):find('<data>%s*</data>') and plist.dump(plist.load(px)):find('<date>2025-06-09T17:40:00Z</date>', 1, true)) assert(plist.write(p 'w.plist', { a = { 1, 2 } }) and plist.read(p 'w.plist').a[2] == 2) local nv, ne = plist.read(p 'khong') assert(nv == nil and ne)
eq(type(select(2, sys.clear_dir(D))), 'table') eq(#file.list(D), 0) eq(file.remove(D .. '/'), true) eq(file.exists(D), false)

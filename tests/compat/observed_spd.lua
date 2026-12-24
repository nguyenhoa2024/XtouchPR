-- What was made faster gives the same as before: property lists in C (Lua/compat/std_plist.c), file functions with one look at the path (std_file.c), questions asked once.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local HEAD = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n'
local function xml(body) return HEAD .. body .. '\n</plist>\n' end
-- ---------- plist.dump ----------
eq(plist.dump({}), xml '<dict/>', 'empty') eq(plist.dump(setmetatable({}, plist.array_mt)), xml '<array/>', 'empty list') eq(plist.dump(json.decode('{"a":[],"b":{}}')), xml '<dict>\n\t<key>a</key>\n\t<array/>\n\t<key>b</key>\n\t<dict/>\n</dict>', 'empty list of json')
eq(plist.dump { 1, 2.5, 3.0, -4, true, false, 'a&b<c>\r\n"\'', 1 / 0, -1 / 0, function() end, 'end' }, xml '<array>\n\t<integer>1</integer>\n\t<real>2.5</real>\n\t<integer>3</integer>\n\t<integer>-4</integer>\n\t<true/>\n\t<false/>\n\t<string>a&amp;b&lt;c&gt;&#13;\n"\'</string>\n\t<real>+infinity</real>\n\t<real>-infinity</real>\n\t<string>end</string>\n</array>', 'list')
eq(plist.dump { b = 1, a = { x = {} }, ['é'] = 'ê', B = function() end }, xml '<dict>\n\t<key>a</key>\n\t<dict>\n\t\t<key>x</key>\n\t\t<dict/>\n\t</dict>\n\t<key>b</key>\n\t<integer>1</integer>\n\t<key>é</key>\n\t<string>ê</string>\n</dict>', 'keys in order, functions left out')
eq(plist.dump { 'Date<|:|>2024-01-02T03:04:05.000Z', '\xff\1', 'a\0b', '\1' }, xml '<array>\n\t<date>2024-01-02T03:04:05Z</date>\n\t<data>\n\t/wE=\n\t</data>\n\t<string>a\0b</string>\n\t<data>\n\tAQ==\n\t</data>\n</array>', 'dates, bytes, NUL')
eq(plist.dump { d = ('\xfe'):rep(60) }, xml('<dict>\n\t<key>d</key>\n\t<data>\n\t' .. ('/v7+'):rep(17) .. '\n\t' .. ('/v7+'):rep(3) .. '\n\t</data>\n</dict>'), 'long data')
eq(plist.dump { [1] = 'a', [3] = 'c', x = 1 }, xml '<dict>\n\t<key>1</key>\n\t<string>a</string>\n\t<key>3</key>\n\t<string>c</string>\n\t<key>x</key>\n\t<integer>1</integer>\n</dict>', 'mixed keys')
eq(plist.dump { io.stdout }, nil, 'an object') local ring = {} ring.a = ring eq(plist.dump(ring), nil, 'a ring') eq(plist.dump(ring, 'binary'), nil, 'a ring') eq(plist.dump { ['a\1'] = 1 }, nil, 'a key XML cannot hold')
eq(plist.dump({ a = { 1, 300, -1, 0.5, 'é', true }, b = '\xff' }, 'binary'):to_hex(), ('bplist00'):to_hex() .. 'd20109020a5161a6' .. '030405060708' .. '10011101' .. '2c' .. '13ffffffffffffffff' .. '233fe0000000000000' .. '6100e9' .. '09' .. '516241ff' .. '080d0f16181b242d3031' .. '33' .. '0000000000000101' .. '000000000000000b' .. '0000000000000000' .. '0000000000000035', 'binary')
-- ---------- plist.load ----------
local function load_(body) return plist.load(xml(body)) end
local t = load_ '<dict><key>i</key><integer> 5 </integer><key>h</key><integer>0x1F</integer><key>r</key><real>1</real><key>n</key><real>-infinity</real><key>s</key><string>a&amp;&lt;&#65;<!-- c --><![CDATA[<x>]]></string><key>d</key><date>2024-01-02T03:04:05Z</date><key>b</key><data>\n\tQUJD\n\tRA==\n</data><key>a</key><array><true/><false/><dict/></array><key/><string/></dict>'
eq(t.i, 5, 'integer') eq(math.type(t.i), 'integer', 'integer') eq(t.h, 31, 'hexadecimal') eq(math.type(t.r), 'float', 'real') eq(t.n, -1 / 0, 'infinity') eq(t.s, 'a&<A<x>', 'text') eq(t.d, 'Date<|:|>2024-01-02T03:04:05.000Z', 'date') eq(t.b, 'ABCD', 'data') eq(#t.a, 3, 'list') eq(t.a[2], false, 'false') eq(t[''], '', 'empty key')
eq(getmetatable(t.a), plist.array_mt, 'a list stays one') eq(getmetatable(t), nil, 'dictionary') eq(load_ '<dict><key>a</key><integer>1</integer><key>a</key><integer>2</integer></dict>'.a, 2, 'the last one counts')
for _, bad in ipairs { '<string>x</string>', '<array><string>x</array>', '<dict><key>a</key></dict>', '<array><data>Q!==</data></array>', '<array><foo/></array>', '<array/><array/>', '<array><integer>x</integer></array>', ('<array>'):rep(66) .. ('</array>'):rep(66) } do eq(load_(bad), nil, bad:sub(1, 40)) end
local all = {} for i = 1, 400 do all['k' .. i] = { i, i / 4, 'text ' .. i, i % 2 == 0, { x = ('é'):rep(i) } } end
for _, f in ipairs { 'xml', 'binary' } do local s = plist.dump(all, f) local back = plist.load(s) eq(plist.dump(back, f), s, 'there and back ' .. f) eq(back.k7[2], 1.75, f) eq(back.k400[5].x, ('é'):rep(400), f) for n = 1, #s, 997 do pcall(plist.load, s:sub(1, n)) pcall(plist.load, s:sub(1, n) .. '\xff' .. s:sub(n + 2)) end end
eq(plist.data_convert(plist.data_convert(xml '<array><date>2024-01-02T03:04:05Z</date><data>QQ==</data></array>', 'binary'), 'xml'), xml '<array>\n\t<date>2024-01-02T03:04:05Z</date>\n\t<data>\n\tQQ==\n\t</data>\n</array>', 'data_convert keeps the kinds')
-- ---------- files ----------
local dir = (os.getenv('TMPDIR') or '/tmp') .. '/spd' assert(file.mkdir_p(dir)) assert(file.mkdir_p(dir)) assert(sys.mkdir_p(dir .. '/a/b')) assert(sys.mkdir_p(dir .. '/a/b/'))
local p, none = dir .. '/f', dir .. '/none' local gone = "cannot obtain information from file '" .. none .. "': No such file or directory"
eq(file.writes(p, '\xEF\xBB\xBFone\r\ntwo\n\rthree\r'), true, 'writes')
local l = file.get_lines(p) eq(table.concat(l, '|'), 'one|two|\rthree\r', 'lines') eq(file.line_count(p), 3, 'line_count') eq(file.get_line(p, 2), 'two', 'get_line') eq(file.get_line(p, -1), '\rthree\r', 'from the end') eq(file.get_line(p, 9), '', 'too far')
file.writes(p, 'a\n') eq(file.line_count(p), 2, 'one more after the last break') eq(#file.get_lines(p), 2, 'one more after the last break') file.writes(p, '') eq(file.line_count(p), 0, 'empty') eq(#file.get_lines(p), 0, 'empty') eq(file.reads(p), '', 'empty') eq(file.size(p), 0, 'empty')
for _, n in ipairs { 1, 4095, 4096, 4097, 300000 } do local s = ('x'):rep(n) file.writes(p, s) eq(file.reads(p), s, 'reads ' .. n) eq(file.size(p), n, 'size') eq(file.md5(p), s:md5(), 'md5') eq(file.sha512(p), utils.sha512(s), 'sha512') end
for _, f in ipairs { 'reads', 'size', 'get_lines', 'line_count', 'md5', 'sha1', 'sha256', 'sha512', 'crc32', 'list' } do
  local r = table.pack(file[f](none)) eq(r.n, 2, f) eq(r[1], nil, f) eq(r[2], gone, f) r = table.pack(file[f](none .. '\0x')) eq(r[1], nil, f .. ' NUL')
  if f ~= 'list' then r = table.pack(file[f](dir)) eq(r.n, 2, f) eq(r[1], nil, f) eq(r[2], 'Not a file', f) end end
eq(select(2, file.list(p)), 'Not a directory', 'list') eq(#file.list(dir), 2, 'list') eq(file.exists(p), 'file', 'exists') eq(file.exists(dir), 'directory', 'exists') eq(file.exists(none), false, 'exists') eq(select(2, file.exists(none)), gone, 'exists') eq(file.is_deletable(p), true, 'is_deletable') eq(file.is_deletable('/'), false, 'is_deletable')
eq(select(2, file.reads('/dev/null')), 'Not a file', 'device') local ok, e = pcall(file.reads) eq(ok, false, 'no argument') assert(e:find("bad argument #1(file_name) to 'file.reads' (string expected, got no value)", 1, true), e) eq(select('#', file.exists(p, 1, 2)), 1, 'more arguments')
-- ---------- text ----------
eq(('a b/ạ?%~'):encode_uri(), 'a%20b/%E1%BA%A1?%25~', 'encode_uri') eq(('a b/ạ?%~\0'):encode_uri_component(), 'a%20b%2F%E1%BA%A1%3F%25~%00', 'encode_uri_component')
eq(sys.version(), sys.version(), 'version') eq(select('#', sys.version()), 1, 'one result') eq(select('#', device.type()), 1, 'one result') eq(select('#', screen.scale_factor()), 1, 'one result')
os.remove(p) os.remove(dir .. '/a/b') os.remove(dir .. '/a') os.remove(dir)

-- Answers seen in the original and in our app with the same script on one phone, 23 Dec 2026 (block at the end of Lua/compat/system.lua).
local function n(...) return select('#', ...) end local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok) return tostring(e) end
assert(n(nLog('x')) == 0 and n(math.randomseed(3)) == 0 and _VERSION == 'Lua 5.3' and thread.current_id() == 1)
local a = thread.dispatch(function() end) local b = thread.dispatch(function() end) assert(b == a + 1 and a >= 2) thread.wait(b)
assert(err(sys.alert):find("bad argument #1(text) to 'sys.alert' (value expected)", 1, true)) assert(err(sys.toast):find("bad argument #1(text) to 'sys.toast' (string expected, got no value)", 1, true)) assert(err(sys.input_text):find("bad argument #1(text) to 'sys.input_text' (string expected, got no value)", 1, true)) assert(err(sys.input_text, nil):find('got nil', 1, true))
assert(err(screen.ocr_text, 'x'):find("bad argument #1(start_x) to 'screen.ocr_text' (number expected, got string)", 1, true))
local v, e = plist.read('/no/such.plist') assert(v == nil and e == 'plist.read: file not found.') file.writes('x.plist', 'plain') assert(n(plist.read('x.plist')) == 1 and plist.read('x.plist') == nil) os.remove('x.plist')
assert(sys.xtversion():match('^1%.3%.8%-%d+$') and type(XTOUCHPR_VERSION) == 'string') assert(sys.getuid() == sys.geteuid())

-- tables as text, lines, zip
local function d(...) return (table.deep_dump(...):gsub('0x%x+', '0x')) end
assert(d({}) == '{ -- table: 0x\n}\n' and d({ { 1 }, 'x' }) == '{ -- table: 0x\n\t[1] = { -- table: 0x\n\t\t[1] = 1,\n\t},\n\t[2] = "x",\n}\n' and d({ { 1 } }, {}) == '{[1] = {[1] = 1,},}') local me = {} me[1] = me assert(d(me) == '{ -- table: 0x\n\t[1] = "table: 0x",\n}\n')
assert(not pcall(table.deep_dump, 5) and not pcall(table.deep_print, 5) and table.load_string('{1+1, "a".."b"}')[2] == 'ab' and table.load_string('{os.time()}') == nil)
local F = 'l.txt' local function edit(text, fn, ...) file.writes(F, text) local ok = file[fn](F, ...) return tostring(ok) .. ':' .. file.reads(F):gsub('\r\n', '|') end
for _, c in ipairs { { 'a\nb\n', 'set_line', 3, 'Z', 'true:a|b|Z' }, { 'a\nb\n', 'set_line', -1, 'Z', 'true:a|b|Z' }, { 'a\nb\n', 'insert_line', -1, 'Z', 'true:a|b|Z|' }, { 'a\nb\n', 'insert_line', 0, 'Z', 'true:a|b||Z' }, { 'a\nb', 'insert_line', 0, 'Z', 'true:a|b|Z' }, { 'a\nb', 'set_line', -9, 'Z', 'true:Z|b' }, { '', 'set_line', -1, 'Z', 'true:Z' }, { '', 'insert_line', 2, 'Z', 'true:|Z' } } do
  local got = edit(c[1], c[2], c[3], c[4]) assert(got == c[5], c[2] .. ' ' .. c[3] .. ' ' .. got) end
assert(edit('a\nb\n', 'remove_line', 3) == 'true:a|b' and edit('a\nb\n', 'remove_line', 1) == 'true:b|' and edit('a', 'remove_line', 0) == 'false:a') file.writes(F, 'a\n') assert(file.line_count(F) == 2 and #file.get_lines(F) == 2 and file.get_line(F, -5) == 'a')
assert(file.zip('l.zip', F) and file.unzip('l.zip', 'lz') and file.exists('lz/' .. F)) assert(file.zip('l.zip', { F, 'nothing' }) and file.zip('l.zip', 'nothing')) os.remove('lz/' .. F) lfs.rmdir('lz') os.remove('l.zip') os.remove(F)

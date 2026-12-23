-- Answers seen in the original and in our app with the same script on one phone, 23 Dec 2026 (block at the end of Lua/compat/system.lua).
local function n(...) return select('#', ...) end local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok) return tostring(e) end
assert(n(nLog('x')) == 0 and n(math.randomseed(3)) == 0 and _VERSION == 'Lua 5.3' and thread.current_id() == 1)
local a = thread.dispatch(function() end) local b = thread.dispatch(function() end) assert(b == a + 1 and a >= 2) thread.wait(b)
assert(err(sys.alert):find("bad argument #1(text) to 'sys.alert' (value expected)", 1, true)) assert(err(sys.toast):find("bad argument #1(text) to 'sys.toast' (string expected, got no value)", 1, true)) assert(err(sys.input_text):find("bad argument #1(text) to 'sys.input_text' (string expected, got no value)", 1, true)) assert(err(sys.input_text, nil):find('got nil', 1, true))
assert(err(screen.ocr_text, 'x'):find("bad argument #1(start_x) to 'screen.ocr_text' (number expected, got string)", 1, true))
local v, e = plist.read('/no/such.plist') assert(v == nil and e == 'plist.read: file not found.') file.writes('x.plist', 'plain') assert(n(plist.read('x.plist')) == 1 and plist.read('x.plist') == nil) os.remove('x.plist')
assert(sys.xtversion():match('^1%.3%.8%-%d+$') and type(XTOUCHPR_VERSION) == 'string') assert(sys.getuid() == sys.geteuid())

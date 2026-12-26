-- ui_element.observe as a real observer: the host (here the stub of tests/handbook.c, on iOS the AXObserver of iOS/CompatElements.c) keeps what applications announce; a task of the script
-- takes it and calls the function. The observer's methods and their answers are the original's (tests/compat/observed_uielem.lua); what the function gets could not be asked there: it is ours.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function all(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end return t.n .. ':' .. table.concat(t, '|') end
local function put(name, v) local f = assert(io.open(name, 'w')) f:write(json.encode(v)) f:close() end
local function asked() local f = io.open('ax_asked.txt') local s = f and f:read('a') or '' if f then f:close() end os.remove('ax_asked.txt') return s end
local U, B = require('ui_element'), ui_element_builtin
local EL = { text = 'Done', x = 10, y = 20, width = 100, height = 40, centerPoint = { x = 60, y = 40 }, traits = 1, traitsDescription = { 'Button' }, bundleId = 'com.example.files', isAccessibleElement = true, isVisible = true }
os.remove('ax_events.json') asked()

-- ---------- what arrives reaches the function while the script sleeps ----------
local got = {}
local ob = U.observe({ 'screen_changed', 'announcement' }, function(...) got[#got + 1] = table.pack(...) end)
eq(type(ob), 'userdata') eq(ob:is_running(), true) eq(ob:last_error(), nil) local a = asked() assert(a:find('"token":1000', 1, true) and a:find('"token":1008', 1, true) and not a:find('"token":1001', 1, true), a)
put('ax_events.json', { { notification = 1000, pid = 321, element = EL }, { notification = 1008, pid = 321, data = 'Copied' }, { notification = 1234, pid = 0 }, { notification = 0, pid = 0, data = 'SomeName' } })
eq(#got, 0, 'nothing is called inside the line that is running') sys.msleep(200) eq(#got, 4)
eq(got[1].n, 4) eq(got[1][1], 'screen_changed') eq(got[1][3], nil) eq(got[1][4], 321) local e = got[1][2] eq(e.text, 'Done') eq(math.type(e.x), 'float') eq(e.isSelected, false) eq(e.isComboBox, false) eq(e.elementHandle, nil, 'no handle') eq(e.canHit, nil)
eq(got[2][1], 'announcement') eq(got[2][2], nil) eq(got[2][3], 'Copied') eq(got[3][1], 1234, 'a number without a name') eq(got[3][2], nil) eq(got[4][1], 'SomeName', 'a notification that came with a name')
sys.msleep(120) eq(#got, 4, 'taken once')

-- ---------- expand: the element as it is now, with a handle ----------
put('ax_tree.json', { EL }) put('ax_at.json', { EL })
local full = assert(U.expand(e)) eq(full.text, 'Done') eq(full.handleAlive, true) eq(#full.elementHandle, 36) eq(all(U.release(full)), '2:true|1') eq(B.expand(e).text, 'Done')
local other = {} for k, v in pairs(EL) do other[k] = v end other.text = 'Other' put('ax_at.json', { other }) eq(all(U.expand(e)), '2:nil|target not found')
eq(pcall(U.expand, full), false, 'only what an observer gave') eq(pcall(U.expand, EL), false) os.remove('ax_tree.json') os.remove('ax_at.json') asked()

-- ---------- add, remove: the host is asked once ----------
eq(all(ob:add('layout_changed')), '2:true|0') assert(asked():find('"op":"add"', 1, true)) eq(all(ob:add('layout_changed')), '2:true|0') eq(asked(), '', 'watched already')
eq(select(2, pcall(ob.add, ob, 'announcement', 1.5)), "bad argument #3 to '?' (number has no integer representation)") eq(all(ob:add('announcement', 0)), '2:true|0') eq(all(ob:add('layout_changed', 321)), '2:true|0') assert(asked():find('"pid":321', 1, true), 'the number after the token: a process') eq(all(ob:remove('page_scrolled')), '2:true|0') eq(asked(), '', 'never watched')
eq(all(ob:remove('layout_changed')), '2:true|0') assert(asked():find('"op":"remove"', 1, true))

-- ---------- an error in the function: the script goes on, last_error tells; close stops everything ----------
ob:close()                                                                                  -- the stub hands its list to whoever takes first: one open observer at a time
local n = 0 local bad = B.observe(1000, function() n = n + 1 error('boom') end)
put('ax_events.json', { { notification = 1000, pid = 1 }, { notification = 1000, pid = 1 } }) sys.msleep(200) assert(n >= 1) assert(tostring(bad:last_error()):find('boom', 1, true), tostring(bad:last_error())) eq(bad:is_running(), true)
eq(bad:close(), true) eq(bad:is_running(), false) eq(all(bad:add('announcement')), '2:nil|AXObserverAddNotification failed: AXError -25203') eq(all(bad:remove('announcement')), '2:nil|AXObserverRemoveNotification failed: AXError -25203')
-- closing inside the function: what is left of that round is not delivered
local c, calls = nil, 0 c = U.observe(nil, function() calls = calls + 1 c:close() end)
put('ax_events.json', { { notification = 1001, pid = 1 }, { notification = 1001, pid = 1 } }) sys.msleep(200) eq(calls, 1) eq(c:is_running(), false)
put('ax_events.json', { { notification = 1000, pid = 1 } }) sys.msleep(150) eq(#got, 4, 'closed observers get nothing') os.remove('ax_events.json')

-- ---------- a host without observers: the observer says so and nothing is called ----------
do local f = io.open('ax_noobserver', 'w') f:close() local o = U.observe('screen_changed', function() error('never') end) os.remove('ax_noobserver')
  eq(o:is_running(), false) eq(o:last_error(), 'ui_element.observe: this iOS gives no accessibility observer') eq(all(o:add('announcement')), '2:nil|AXObserverAddNotification failed: AXError -25203') eq(o:close(), true) end

-- ---------- an observer that is dropped closes itself; one that is left open does not keep the script alive ----------
do local hit = 0 local o = U.observe(1000, function() hit = hit + 1 end) o = nil collectgarbage() collectgarbage() sys.msleep(150) put('ax_events.json', { { notification = 1000, pid = 1 } }) sys.msleep(150) eq(hit, 0, 'dropped: closed') os.remove('ax_events.json') end
U.observe('screen_changed', function() end)
print('uielem_observe ok')

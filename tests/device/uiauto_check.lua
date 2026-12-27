-- ui_element, springboard_state, virtual devices on the phone in our own app, after the build with the further lists of a snapshot. Prints "OK name" or "FAIL name: why"; INFO lines are no result.
-- Reads only: no touch, no key, no setting. Start it with the HOME SCREEN in front (part 1 is skipped elsewhere) and once more with any application in front. About 10 seconds.
-- Virtual devices are connected and left at once; nothing is sent through them.
local U, B = require('ui_element'), ui_element_builtin
local good, bad = 0, 0
local function check(name, f)
  local ok, v, why = pcall(f)
  if ok and v then good = good + 1 print('OK ' .. name .. (type(v) == 'string' and ' (' .. v .. ')' or '')) else bad = bad + 1 print('FAIL ' .. name .. ': ' .. tostring(not ok and v or why)) end
end
local function all(list, out) for _, e in ipairs(list or {}) do out[#out + 1] = e all(e.children, out) end return out end
local function has(e, t) for _, n in ipairs(e.traitsDescription or {}) do if n == t then return true end end return false end
local home = app.front_pid() == 0
local t = sys.mtime() local once, e1 = U.get_ui_snapshot_once() local ms = sys.mtime() - t
if not once then print('FAIL get_ui_snapshot_once: ' .. tostring(e1)) return end
local c = once.sourceCounts local flat = all(once.elements, {})
do local o = {} for k, v in pairs(c) do o[#o + 1] = k .. '=' .. v end table.sort(o) print('INFO ' .. (home and 'home screen' or 'an application') .. ', ' .. once.count .. ' elements, ' .. #flat .. ' with children, ' .. ms .. ' ms, ' .. table.concat(o, ' ')) end

-- ---------- the lists of a snapshot ----------
check('first list and windows are counted', function() return (c['app.explorerElements'] or 0) > 0 and (c['app.numeric.privateChildren'] or 0) > 0, 'a list is missing: see INFO' end)
check('focusable containers', function() local n, counted = 0, c['app.numeric.nativeFocusableElements'] if not counted and not home then return 'this application names none' end for _, e in ipairs(once.elements) do if e.source == 'app.numeric.nativeFocusableElements' then n = n + 1 end end return n > 0 and n .. ' of ' .. tostring(counted), ('none kept, %s counted (one that is in the first list too is not repeated)'):format(tostring(counted)) end)
check('containers have children', function() for _, e in ipairs(once.elements) do if e.source == 'app.numeric.nativeFocusableElements' and e.children then return e.children[1].depth == 2 and e.children[1].source == e.source .. '.children' and e.children[1].node_id == nil, 'fields of a child' end end return false, 'no container with children' end)
check('complete', function() return once.complete == true and once.issues == nil, 'a list took more than a second' end)
check('time below 3 s', function() return ms < 3000 and ms .. ' ms', ms .. ' ms' end)
check('snapshot = get_ui_snapshot_once', function() local s = assert(U.snapshot()) local n = #s:find_all({}) return math.abs(s.count - once.count) <= 1 and math.abs(n - #flat) <= 3 and s.elements[1].source == nil, s.count .. ' and ' .. once.count end)
check('max_elements', function() local r = U.get_ui_snapshot_once({ max_elements = 2 }) return r.count == 2 and not r.complete and r.issues[1] == 'max_elements_reached' and math.abs(r.sourceCounts['app.explorerElements'] - c['app.explorerElements']) <= 1, 'counts' end)
check('max_level 1 has no children', function() for _, e in ipairs(U.snapshot({ max_level = 1 }).elements) do if e.children then return false, 'children' end end return true end)

-- ---------- the hit test: until 0.44 hitVerified was false for every element of a script in the background engine ----------
check('hitVerified', function() local yes = 0 for _, e in ipairs(flat) do if e.hitVerified then yes = yes + 1 end end return yes == #flat and yes .. ' of ' .. #flat, yes .. ' of ' .. #flat end)
check('some element can be hit', function() local n = 0 for _, e in ipairs(once.elements) do if e.canHit then n = n + 1 end end return n > 0 and n .. ' elements', 'none' end)

-- ---------- what an element says ----------
check('fields of every element', function() for i, e in ipairs(flat) do
  if type(e.text) ~= 'string' or e.isVisible == nil or e.windowDisplayId == nil or type(e.selectedTextRange) ~= 'table' or e.isComboBox == nil or (e.traits == 0) ~= (e.isSelected == nil) or e.traits == 0 and e.traitsDescription ~= nil then return false, 'element ' .. i end end return true end)
check('a name for every trait', function() for _, e in ipairs(flat) do local n, v = 0, e.traits while v ~= 0 do n = n + (v & 1) v = v >> 1 end if n ~= #(e.traitsDescription or {}) then return false, ('traits 0x%x: %s'):format(e.traits, table.concat(e.traitsDescription or {}, '+')) end end return true end)
-- sourceCounts has the number SpringBoard names, the lists have every element once: a widget on the home screen is named twice (phone 1, 27 Dec 2026: 26 named, 23 different).
check('list_text_elements is the first list', function() local l, kept = assert(U.list_text_elements()), 0 for _, e in ipairs(once.elements) do if e.source == 'app.explorerElements' then kept = kept + 1 end end
  return math.abs(#l - kept) <= 1 and #l <= c['app.explorerElements'] + 1 and ('%d, %d named'):format(#l, c['app.explorerElements']), ('%d, %d in the snapshot, %d named'):format(#l, kept, c['app.explorerElements']) end)
if home then
  check('home: icons are LaunchIcon', function() local n = #U.find_all({ role = 'launch_icon' }, { max_level = 1 }) return n > 0 and n .. ' icons', 'none' end)
  check('home: status bar in the snapshot, not in find', function() local n = 0 for _, e in ipairs(once.elements) do if has(e, 'StatusBarElement') and e.source == 'window.numeric.visibleElements' then n = n + 1 end end return n > 0 and U.find({ traits = 'StatusBarElement' }) == nil and n .. ' elements', n .. ' in the snapshot' end)
else print('INFO home screen checks skipped: an application is in front') end

-- ---------- springboard_state ----------
check('springboard_state', function() local s = U.springboard_state() local want = home and app.pid_for_bid('com.apple.springboard') or app.front_pid()
  return s.available == true and s.focusedAppPID == want and s.systemAppFrontmost == home and s.systemAlert == false and math.type(s.topEventPidOverride) == 'integer', ('available %s, pid as expected %s, frontmost %s, alert %s'):format(s.available, s.focusedAppPID == want, s.systemAppFrontmost, s.systemAlert) end)

-- ---------- handles ----------
check('__retain and release', function() local e = assert(B.find({ index = 1 })) local h = { elementHandle = e.elementHandle } local _, a = B.__retain(e) local _, b1 = B.release(h) local _, b2 = B.release(h) local _, b3 = B.release(h) return a == 1 and b1 == 1 and b2 == 0 and b3 == 0, a .. b1 .. b2 .. b3 end)
check('__list_text_elements_for_service', function() local l = B.__list_text_elements_for_service() return l and l[1].elementHandle == nil and #l, 'nothing' end)

-- ---------- virtual devices: the two new yes/no properties go to iOS ----------
for name, connect in pairs { keyboard = key.connect_keyboard, mouse = mouse.connect, gamepad = gamepad.connect } do
  check('connect ' .. name, function() local d, why = connect() if not d then return false, why end local p, on = d:get_properties(), d:is_connected() d:disconnect() return on and p.Authenticated == true and p.HIDVirtualDevice == false and not d:is_connected(), 'properties' end) end
print(('%s %d passed, %d failed'):format(bad == 0 and 'OK' or 'FAIL', good, bad))

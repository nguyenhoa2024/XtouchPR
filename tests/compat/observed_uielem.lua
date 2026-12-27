-- ui_element 0.6.6 as the original 1.3.8-20261225 answered on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken; its own file browser in front: 17 accessible elements, 9 containers
-- with children, 72 elements in all). Here the same kinds of elements are fed through the PC stub (tests/handbook.c reads ax_tree.json / ax_at.json): messages, counts, shapes.
-- The original puts a place in front of some messages ('[string "(stdin)"]:259: '); the place is its own, so only the message is compared (tail()).
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function tail(want, f, ...) local ok, e = pcall(f, ...) e = tostring(e) if ok or e:sub(-#want) ~= want or e == want then error(('want error with a place and %q, got %s %s'):format(want, tostring(ok), e), 2) end end
local function all(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end return t.n .. ':' .. table.concat(t, '|') end
local function put(name, v) local f = assert(io.open(name, 'w')) f:write(json.encode(v)) f:close() end
local function asked() local f = io.open('ax_asked.txt') local s = f and f:read('a') or '' if f then f:close() end os.remove('ax_asked.txt') return s end

local U, B = require('ui_element'), ui_element_builtin
-- ---------- names: two tables, 25 functions each, different function objects ----------
local NAMES = { 'clear_text', 'click', 'decrease', 'expand', 'find', 'find_all', 'get_auto_restart_call_count', 'get_ui_snapshot_once', 'hit_test', 'increase', 'input_text', 'list_text_elements', 'observe', 'release', 'release_handle', 'scroll',
  'set_auto_restart_call_count_threshold', 'set_checked', 'set_text', 'set_value', 'snapshot', 'springboard_state', 'stop_service', 'text_element_at_position', 'toggle' }
eq(U._VERSION, '0.6.6') eq(B._VERSION, '0.6.6') assert(U ~= B) eq(getmetatable(U), nil)
for _, n in ipairs(NAMES) do eq(type(U[n]), 'function', n) eq(type(B[n]), 'function', 'builtin ' .. n) U.get_auto_restart_call_count() B.get_auto_restart_call_count() assert(not rawequal(U[n], B[n]), n) end
local count = 0 for k in pairs(U) do count = count + 1 end eq(count, 26) count = 0 for k in pairs(B) do count = count + 1 end eq(count, 28) eq(U.__retain, nil) eq(U.__list_text_elements_for_service, nil)

-- ---------- a page like the observed one ----------
local function el(text, x, y, w, h, traits, names, more)
  local e = { text = text, x = x, y = y, width = w, height = h, centerPoint = { x = x + w / 2, y = y + h / 2 }, traits = traits, traitsDescription = names, bundleId = 'com.example.files', identifier = '0', isAccessibleElement = true, isVisible = true,
    hasTextEntry = false, hasWebContent = false, isKeyboardKey = false, isMap = false, isMathEquation = false, windowContextId = 77, windowDisplayId = 1, selectedTextRange = { location = 2147483647, length = 0 }, speakThisString = text, speechInputLabel = text, userInputLabels = { text },
    canHit = true, hitVerified = true, hitTestPoint = { x = x + w / 2, y = y + h / 2 }, hitTestPointLogical = { x = (x + w / 2) / 2, y = (y + h / 2) / 2 } }
  for k, v in pairs(more or {}) do e[k] = v end return e
end
local TREE = {
  el('Files', 330, 61, 91, 47, 0x200010000, { 'Header', 'Scrollable' }),
  el('Hidden', 0, -41, 750, 132, 0x200000000, { 'Scrollable' }, { isVisible = false, canHit = false, identifier = '1' }),
  el('Recent', 0, 91, 750, 91, 0x200010000, { 'Header', 'Scrollable' }),
  el('notes.txt', 0, 182, 750, 88, 0x200000041, { 'StaticText', 'Scrollable', 'Button' }, { value = '' }),
  el('Scripts', 4, 1238, 368, 96, 0x210000001, { 'Scrollable', 'Button', 'TabButton' }, { identifier = '1' }),
  el('More', 380, 1238, 366, 96, 0x210000009, { 'Scrollable', 'Button', 'Selected', 'TabButton' }, { identifier = '1' }),
  el('notes.txt', 0, 182, 750, 88, 0x200000001, { 'Scrollable', 'Button' }, { value = '', isAccessibleElement = false, canHit = false, source = 'app.numeric.nativeFocusableElements', children = {
    el('icon', 48, 194, 64, 64, 0x200000004, { 'Image', 'Scrollable' }, { isAccessibleElement = false, isVisible = false, canHit = false }),
    el('notes.txt', 144, 207, 558, 39, 0x200000040, { 'StaticText', 'Scrollable' }, { isVisible = false, canHit = false }) } }),
}
put('ax_tree.json', TREE) put('ax_at.json', { TREE[1] }) asked()

-- ---------- list_text_elements: the accessible elements, no handles, no hit state unless asked ----------
local l = assert(U.list_text_elements()) eq(#l, 6) eq(l[1].canHit, nil) eq(l[1].hitTestPoint, nil) eq(l[1].elementHandle, nil) eq(l[1].isComboBox, nil) eq(getmetatable(l[1]), nil) eq(math.type(l[1].x), 'float') eq(l[4].value, '', "value = '' is kept")
eq(l[1].isSelected, false) eq(l[1].isToggle, false) eq(l[1].isAdjustable, false) eq(l[6].isSelected, true)
assert(asked():find('"hits":false', 1, true))
l = U.list_text_elements({ include_hit_state = true }) eq(l[1].canHit, true) eq(l[1].hitVerified, true) eq(l[1].hitTestPoint.x, 375.5) eq(l[1].hitTestPointLogical.x, 187.75) eq(l[1].isComboBox, false) assert(asked():find('"hits":true', 1, true))
eq(#U.list_text_elements({ max_elements = 5 }), 5) eq(#U.list_text_elements({ max_elements = 0 }), 6) eq(#U.list_text_elements({ max_elements = -1 }), 6) eq(#U.list_text_elements({ max_level = 2 }), 6) eq(#U.list_text_elements({ fallback_children = true }), 6)
for _, v in ipairs { 0, -1, {}, { pid = 'x' } } do eq(#U.list_text_elements(v), 6) eq(U.snapshot(v).count, 7) eq(U.get_ui_snapshot_once(v).count, 7) end                       -- pid 0, -1, text: the application in front
for _, n in ipairs { 'list_text_elements', 'snapshot', 'get_ui_snapshot_once' } do
  err("bad argument #1 to '?' (opt.integer.table expected, got boolean)", U[n], true) err("bad argument #1 to '?' (opt.integer.table expected, got string)", U[n], 'x') err("bad argument #1 to '?' (opt.integer.table expected, got float)", U[n], 1.5)
  eq(all(U[n](99999)), '2:nil|cannot get app ui elements') eq(all(U[n]({ pid = 99999 })), '2:nil|cannot get app ui elements') eq(all(U[n]('99999')), '2:nil|cannot get app ui elements')
  err("bad argument #1 to 'ui_element_builtin." .. n .. "' (expected integer or table)", B[n], true) err("bad argument #1 to 'ui_element_builtin." .. n .. "' (expected integer or table)", B[n], '123') err("bad argument #1 to 'ui_element_builtin." .. n .. "' (number has no integer representation)", B[n], 1.5)
  eq(all(B[n](99999)), '2:nil|cannot get app ui elements')
end
local BOTH = { exclude_hit_state = true, include_hit_state = true }
tail("bad argument #1 to '?' (exclude_hit_state conflicts with include_hit_state)", U.snapshot, BOTH) tail("bad argument #1 to '__list_text_elements_for_service' (exclude_hit_state conflicts with include_hit_state)", U.list_text_elements, BOTH)
err("bad argument #1 to 'ui_element_builtin.list_text_elements' (exclude_hit_state conflicts with include_hit_state)", B.list_text_elements, BOTH) err("bad argument #1 to 'ui_element_builtin.snapshot' (exclude_hit_state conflicts with include_hit_state)", B.snapshot, BOTH) eq(type(B.get_ui_snapshot_once(BOTH)), 'table')

-- ---------- text_element_at_position, hit_test ----------
for _, n in ipairs { 'text_element_at_position', 'hit_test' } do
  err("bad argument #1 to '?' (integer expected, got no value)", U[n]) err("bad argument #2 to '?' (integer expected, got no value)", U[n], 1) err("bad argument #1 to '?' (integer expected, got string)", U[n], 'x', 1) err("bad argument #2 to '?' (integer expected, got string)", U[n], 1, 'x')
  err("bad argument #1 to '?' (integer expected, got boolean)", U[n], true, 1) err("bad argument #1 to '?' (integer expected, got float)", U[n], 1.5, 1) err("bad argument #2 to '?' (integer expected, got float)", U[n], 1, 1.5) err("bad argument #1 to '?' (integer expected, got table)", U[n], { x = 100, y = 100 })
  err("bad argument #3 to '?' (opt.integer.table expected, got boolean)", U[n], 100, 100, true) err("bad argument #3 to '?' (opt.integer.table expected, got string)", U[n], 100, 100, 'x') err("bad argument #3 to '?' (opt.integer.table expected, got float)", U[n], 100, 100, 1.5)
  eq(all(U[n](-1, -1)), '2:nil|cannot get ui element at position') eq(all(U[n](100, 100, 99999)), '2:nil|cannot get ui element at position') eq(all(B[n](-1, -1)), '2:nil|cannot get ui element at position')
  for _, a in ipairs { { '100', '100' }, { 100.0, 100.0 }, { 100, 100, 0 }, { 100, 100, {} } } do eq(select('#', U[n](table.unpack(a))), 1, 'one result') eq(U[n](table.unpack(a)).isComboBox, false) end
  -- the original names either of the two functions in these messages (seen: 'hit_test' for text_element_at_position and the other way round); here each names itself
  err("bad argument #1 to 'ui_element_builtin." .. n .. "' (number expected, got no value)", B[n]) err("bad argument #2 to 'ui_element_builtin." .. n .. "' (number expected, got no value)", B[n], 1) err("bad argument #1 to 'ui_element_builtin." .. n .. "' (number expected, got string)", B[n], 'x', 1)
  err("bad argument #1 to 'ui_element_builtin." .. n .. "' (number has no integer representation)", B[n], 1.5, 1) err("bad argument #3 to 'ui_element_builtin." .. n .. "' (expected integer or table)", B[n], 100, 100, true) err("bad argument #3 to 'ui_element_builtin." .. n .. "' (number has no integer representation)", B[n], 100, 100, 1.5)
end
local at = U.text_element_at_position(100, 100) eq(at.elementHandle, nil) eq(at.canHit, nil) eq(getmetatable(at), nil) at = U.text_element_at_position(100, 100, { include_hit_state = true }) eq(at.canHit, true) eq(at.hitVerified, true) eq(at.elementHandle, nil)
local hit = U.hit_test(100, 100) eq(hit.canHit, nil) eq(hit.hitVerified, nil) eq(hit.hitTestPoint, nil) eq(hit.handleAlive, true) eq(#hit.elementHandle, 36) eq(hit.__ui_element_handle, hit.elementHandle) eq(all(U.release(hit)), '2:true|1') eq(hit.handleAlive, false)

-- ---------- find, find_all: the accessible elements with hit state and a handle each ----------
local NO = { text = 'cb_zz_no_such_text_1225', bundle_id = 'cb.none.zz' }
eq(all(U.find(NO)), '2:nil|target not found') eq(#U.find_all(NO), 0) eq(all(U.find(NO, 0)), '2:nil|target not found') eq(all(U.find(NO, -1)), '2:nil|target not found') eq(all(U.find(NO, 99999)), '2:nil|cannot get app ui elements') eq(all(B.find(NO)), '2:nil|target not found')
for _, v in ipairs { 'nil', true, 'x', 12 } do if v == 'nil' then v = nil end tail("bad argument #1 to '?' (selector table expected)", U.find, v) tail("bad argument #1 to '?' (selector table expected)", U.find_all, v) end
tail("bad argument #2 to '?' (expected integer or table)", U.find, NO, true) tail("bad argument #2 to '?' (expected integer or table)", U.find, NO, 'x') tail("bad argument #2 to '?' (number has no integer representation)", U.find, NO, 1.5)
err("bad argument #1 to 'ui_element_builtin.find' (selector table expected)", B.find) err("bad argument #1 to 'ui_element_builtin.find_all' (selector table expected)", B.find_all) err("bad argument #2 to 'ui_element_builtin.find' (expected integer or table)", B.find, NO, true) err("bad argument #2 to 'ui_element_builtin.find' (number has no integer representation)", B.find, NO, 1.5)
local e = U.find({}) eq(e.text, 'Files') for _, k in ipairs { '__ui_element_handle', 'elementHandle', 'handleAlive', 'canHit', 'hitVerified', 'hitTestPoint', 'hitTestPointLogical', 'isComboBox' } do assert(e[k] ~= nil, k) end
eq((e.elementHandle:gsub('%x', 'h')), 'hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh') local m = getmetatable(e) eq(type(m.__gc), 'function') eq(next(m, next(m)), nil, 'metatable: __gc alone') assert(U.find({}).elementHandle ~= e.elementHandle, 'a handle for every answer')
for _, i in ipairs { 0, -1, 1.5, 'x' } do eq(U.find({ index = i }).y, 61.0, 'index ' .. tostring(i)) end for _, i in ipairs { 2, '2', 2.0 } do eq(U.find({ index = i }).y, -41.0) end eq(all(U.find({ index = 999 })), '2:nil|target not found') eq(all(U.find({ text = 'Recent', index = 2 })), '2:nil|target not found')
local function n(s, o) return #U.find_all(s, o) end
eq(n({}), 6) eq(n({}, { max_level = 2 }), 6) eq(n({}, { fallback_children = true }), 6) eq(n({ isAccessibleElement = false }), 0) eq(n({ isAccessibleElement = true }), 6)
-- text: exact, with its case; title and text both have to fit; an empty text asks nothing; unknown keys ask nothing
eq(n({ text = 'Recent' }), 1) eq(n({ title = 'Recent' }), 1) eq(n({ text = 'Rece' }), 0) eq(n({ text = 'recent' }), 0) eq(n({ text_contains = 'ecen' }), 1) eq(n({ text_contains = 'ECEN' }), 0) eq(n({ text_contains = '.' }), 1) eq(n({ text_contains = '%a' }), 0)
eq(n({ text = 'Recent', title = 'cb_zz' }), 0) eq(n({ title = 'Recent', text = 'cb_zz' }), 0) eq(n({ text = 12 }), 0)
for _, k in ipairs { 'identifier', 'text_contains', 'value_contains', 'title', 'text', 'value' } do eq(n({ [k] = '' }), 6, k .. " = ''") end
for _, k in ipairs { 'label', 'name', 'text_matches', 'text_regex', 'pid', 'enabled', 'accessible', 'focused', 'point', 'handleAlive', 'elementHandle', '__ui_element_handle', 'is_visible', 'has_text_entry' } do eq(n({ [k] = 'zz' }), 6, k .. ' is no selector key') end
eq(n({ value = true }), 0) eq(n({ value = 1 }), 0) eq(n({ identifier = '0' }), 3) eq(n({ identifier = 'x' }), 0) eq(n({ bundle_id = 'com.example.files' }), 6) eq(n({ bundle_id = 'COM.EXAMPLE.FILES' }), 0) eq(n({ bundle_id = 'x' }), 0) eq(n({ bundleId = 'x' }), 0) eq(n({ bundleId = 'com.example.files' }), 6)
-- role: any trait by its name, case, blanks, _ and - ignored
for r, want in pairs { button = 3, link = 0, image = 0, static_text = 1, header = 2, search_field = 0, keyboard_key = 0, scrollable = 6, slider = 0, picker = 0, switch = 0, text_field = 0, checkbox = 0, radio = 0, tab = 0, tab_button = 2, cell = 0, text = 0, nonsense = 0,
  not_enabled = 0, selected = 1, Button = 3, BUTTON = 3, tabbutton = 2, TabButton = 2, adjustable = 0, toggle = 0, text_entry = 0, tab_bar = 0, statictext = 1, StaticText = 1, ['static text'] = 1, ['static-text'] = 1, ['tab button'] = 2 } do eq(n({ role = r }), want, 'role ' .. r) end
eq(n({ role = 12 }), 0)
-- traits: the name whatever its case, nothing else; a list: all of them; what is no text asks nothing
for t, want in pairs { Button = 3, Header = 2, Scrollable = 6, StaticText = 1, Selected = 1, TabButton = 2, button = 3, TABBUTTON = 2, Nonsense = 0, tab_button = 0, static_text = 0, ['Button Scrollable'] = 0 } do eq(n({ traits = t }), want, 'traits ' .. t) end
eq(n({ traits = { 'Button', 'Scrollable' } }), 3) eq(n({ traits = { 'Button', 'Header' } }), 0) eq(n({ traits = {} }), 6) eq(n({ traits = 1 }), 6) eq(n({ traits = true }), 6) eq(n({ traits = e.traits }), 6) eq(n({ traits = e.traitsDescription }), 2) eq(n({ traitsDescription = { 'Nonsense' } }), 0)
-- yes and no: numbers, and text read like NSString boolValue
for _, v in ipairs { true, 1, 2, '1', 'yes', 'TRUE', 'True' } do eq(n({ visible = v }), 5, 'visible ' .. tostring(v)) end for _, v in ipairs { false, 0, 0.0, 'false', '0', 'on', '', 'x' } do eq(n({ visible = v }), 1, 'visible ' .. tostring(v)) end
assert(not pcall(U.find_all, { visible = {} }))                                                    -- the original: an exception of the system
eq(n({ hittable = true }), 5) eq(n({ hittable = false }), 1) eq(n({ hittable = 'x' }), 1) eq(n({ selected = true }), 1) eq(n({ selected = 1 }), 1) eq(n({ selected = false }), 0) eq(n({ checked = true }), 1) eq(n({ checked = 1 }), 1) eq(n({ checked = false }), 0)
eq(U.find({ selected = true }).checked, true) eq(U.find({ selected = true }).text, 'More')
-- the fields of an element as selector keys; an element finds itself again
eq(n({ isSelected = false }), 5) eq(n({ isSelected = true }), 1) eq(n({ isToggle = true }), 0) eq(n({ isComboBox = false }), 6) eq(n({ isComboBox = true }), 0) eq(n({ hitVerified = false }), 0) eq(n({ hitVerified = true }), 6) eq(n({ isVisible = false }), 1) eq(n({ canHit = false }), 1) eq(n({ hasTextEntry = true }), 0)
eq(n({ x = 0 }), 3) eq(n({ y = 91 }), 1) eq(n({ x = '0', y = '91' }), 1) eq(n({ x = 375, y = 136.5 }), 0, 'x, y: the frame, not a point inside') eq(n({ width = 750 }), 3) eq(n({ height = 91 }), 1) eq(n({ centerPoint = { x = 375, y = 136.5 } }), 1) eq(n({ x = -500, y = -500 }), 0)
eq(n({ windowContextId = 77 }), 6) eq(n({ windowContextId = 1 }), 0) eq(n({ speakThisString = 'zz' }), 0) eq(n({ selectedTextRange = { location = 5, length = 5 } }), 0)
local third = U.find_all({})[3] eq(n(third), 1) eq(U.find(third).y, 91.0) eq(n({ text = third.text, traits = third.traits }), 1) local h = U.find_all({ traits = 'Header' }) eq(U.find({ traits = 'Header', index = 2 }).y, h[2].y)

-- ---------- handles ----------
e = U.find({}) eq(all(U.release(e)), '2:true|1') eq(e.handleAlive, false) eq(e.elementHandle, nil) eq(e.__ui_element_handle, nil) eq(all(U.release(e)), '2:true|0')
l = U.find_all({}) eq(all(U.release(l)), '2:true|0', 'elements inside a table are released without being counted') eq(l[1].handleAlive, false) eq(l[2].handleAlive, false) eq(l[1].elementHandle, nil)
l = U.find_all({}) eq(all(U.release_handle(l[1])), '2:true|1') eq(l[1].handleAlive, false) eq(all(U.release_handle({ l[2].elementHandle })), '2:true|0') eq(l[2].handleAlive, true) eq(all(U.release_handle({ elementHandle = l[3].elementHandle })), '2:true|1') eq(l[3].handleAlive, true, 'the other table is not told') eq(all(U.release(l[3])), '2:true|0')
eq(all(U.release_handle({ __ui_element_handle = l[4].__ui_element_handle })), '2:true|1') eq(all(U.release({ elementHandle = '00000000-0000-0000-0000-000000000000' })), '2:true|0') eq(all(U.release({ a = l[5] })), '2:true|0') eq(l[5].handleAlive, false) eq(all(U.release(l[6], l[2])), '2:true|1') eq(l[2].handleAlive, true)
eq(all(U.release({})), '2:true|0') eq(all(B.release({})), '2:true|0')
for _, f in ipairs { U.release, U.release_handle } do err("bad argument #1 to '?' (table expected, got no value)", f) err("bad argument #1 to '?' (table expected, got boolean)", f, true) err("bad argument #1 to '?' (table expected, got string)", f, 'x') err("bad argument #1 to '?' (table expected, got integer)", f, 12) end
for _, f in ipairs { B.release, B.release_handle } do err("bad argument #1 to 'ui_element_builtin.release_handle' (element handle table expected)", f) err("bad argument #1 to 'ui_element_builtin.release_handle' (element handle table expected)", f, 12) end
e = U.find({}) collectgarbage() collectgarbage() eq(e.handleAlive, true) eq(all(U.release(e)), '2:true|1')

-- ---------- snapshot: containers and children too ----------
local s = U.snapshot() eq(s.count, 7) eq(#s.elements, 7) local sm = getmetatable(s) eq(type(sm.__gc), 'function') eq(type(sm.__index), 'table') eq(next(s, next(s, next(s))), nil, 'count and elements alone') assert(getmetatable(B.snapshot()) ~= nil)
for _, k in ipairs { 'clear_text', 'click', 'decrease', 'find', 'find_all', 'increase', 'input_text', 'scroll', 'set_checked', 'set_text', 'set_value', 'toggle' } do eq(type(sm.__index[k]), 'function', k) end
local c = s.elements[7] eq(c.isAccessibleElement, false) eq(#c.children, 2) eq(c.value, '') eq(c.children[1].traitsDescription[1], 'Image') eq(type(getmetatable(c).__gc), 'function') eq(c.handleAlive, true) eq(c.children[2].handleAlive, true) eq(s.elements[1].canHit, true) eq(s.elements[1].isComboBox, false)
eq(#s:find_all({}), 9) eq(s:find({}).y, 61.0) assert(s:find({}) ~= s.elements[1], 's:find gives a copy')
do local e1 = s.elements[1] local c = s:find({}) eq(c.elementHandle, e1.elementHandle) eq(c.handleAlive, true) eq(getmetatable(c), getmetatable(e1)) eq(getmetatable(U.find({})), getmetatable(e1), 'one metatable for all elements') eq(all(U.release(c)), '2:true|1') eq(e1.handleAlive, true) eq(all(U.release(e1)), '2:true|1', 'the copy held the handle once more') eq(all(U.release(e1)), '2:true|0') s = U.snapshot() end
do local h = U.find({}).elementHandle eq(h, h:upper()) eq(h:sub(15, 15), '4') end assert(s:find_all({})[1] ~= s.elements[1]) eq(s:find({ index = 0 }).y, 61.0) eq(all(s:find(NO, true)), '2:nil|target not found') eq(#s:find_all(NO), 0)
eq(U.snapshot({ max_level = 1 }).elements[7].children, nil) eq(#U.snapshot({ max_level = 'x' }).elements[7].children, 2) eq(U.snapshot({ max_elements = -1 }).count, 7) eq(U.snapshot({ max_elements = 'x' }).count, 7) eq(U.snapshot({ exclude_visibility = true }).count, 7)
local x = U.snapshot({ exclude_hit_state = true }).elements[1] eq(x.canHit, nil) eq(x.hitVerified, nil) eq(x.hitTestPoint, nil) assert(x.elementHandle ~= nil)
tail("bad argument #2 to 'fn' (selector table expected)", s.find, s) tail("bad argument #2 to 'fn' (selector table expected)", s.find_all, s) tail("bad argument #1 to '?' (selector table expected)", s.find) tail("bad argument #2 to 'fn' (selector or element table expected)", s.click, s)
tail("bad argument #1 to 'fn' (snapshot table expected)", s.click, NO) tail("bad argument #2 to 'fn' (direction expected)", s.scroll, s, 'sideways') tail("bad argument #3 to 'fn' (string expected, got no value)", s.input_text, s, NO) eq(all(s:click(NO)), '2:nil|target not found') eq(all(s:toggle(NO)), '2:nil|target not found')
eq(all(U.release(s)), '2:true|9', 'a snapshot counts all of its elements') eq(s.elements[1].handleAlive, false) eq(s.count, 7) eq(all(U.release(s.elements)), '2:true|0')
s = U.snapshot() x = s.elements[1] s = nil collectgarbage() collectgarbage() eq(x.handleAlive, true) eq(all(U.release(x)), '2:true|0', 'the handles of a collected snapshot are gone')

-- ---------- get_ui_snapshot_once ----------
local g = U.get_ui_snapshot_once() eq(g.format, 'ui_snapshot_once') eq(g.version, 1) eq(g.hitTestSpacing, 40.0) eq(math.type(g.hitTestSpacing), 'float') eq(math.type(g.pid), 'integer') eq(g.count, #g.elements) eq(g.count, 7) eq(getmetatable(g), nil) eq(getmetatable(g.elements[1]), nil) eq(g.elements[1].elementHandle, nil) eq(g.elements[1].canHit, true) eq(g.elements[1].hitVerified, true) eq(g.elements[1].depth, 1) eq(g.elements[1].index, 0) eq(g.elements[2].index, 1) eq(g.elements[1].source, 'app.explorerElements') eq((g.elements[1].node_id:gsub('%d', '9')), 'n9')
eq(g.complete, true) eq(g.enhanced, true) eq(g.fallbackHitTest, true) eq(g.hitTest, false) eq(g.hitTestTopLayerOnly, false) eq(g.includeHitState, false) eq(g.primaryHadElements, true) eq(g.topLayerHitTestRan, false) eq(g.sourceCounts['app.explorerElements'], 6) eq(g.sourceCounts['hitTest.center'], 9)
local keys = {} for k in pairs(g) do keys[#keys + 1] = k end table.sort(keys) eq(table.concat(keys, ' '), 'complete count elements enhanced fallbackHitTest format hitTest hitTestSpacing hitTestTopLayerOnly includeHitState pid primaryHadElements sourceCounts topLayerHitTestRan version')
g = U.get_ui_snapshot_once({ hit_test = true, hit_test_spacing = 80, include_hit_state = true, max_level = 1, max_elements = 3, }) eq(g.hitTest, true) eq(g.hitTestSpacing, 80.0) eq(g.includeHitState, true) eq(g.fallbackHitTest, false) eq(g.count, 3) eq(g.complete, false) eq(g.issues[1], 'max_elements_reached') eq(g.topLayerHitTestRan, true) eq(g.sourceCounts['app.explorerElements'], 6, 'the numbers of the whole reading')

-- hit_test = true (home screen, 2026-12-27): what lies below an element of the grid is no element of the top level; the counts are those of the whole reading. Every reading function does it.
do
  local list = {} for i, e in ipairs(TREE) do list[i] = e end list[#list + 1] = { text = 'Page', x = 0, y = 0, width = 750, height = 1334, traits = 1 << 33, traitsDescription = { 'Scrollable' }, source = 'hitTest.grid', children = { TREE[1] } }
  local n = #list list[n + 1] = { sources = { ['app.explorerElements'] = 6, ['hitTest.grid'] = 1, ['hitTest.grid.coveredRect'] = 1, ['hitTest.grid.coveredRectSkipped'] = 152 }, partial = false, removed = { 0, 1 } } put('ax_tree.json', list)
  local s = U.get_ui_snapshot_once({ hit_test = true }) eq(s.count, n - 2) eq(s.elements[s.count].source, 'hitTest.grid') eq(s.elements[1].index, 0) eq(s.elements[1].text, U.get_ui_snapshot_once({ hit_test = true, max_level = 1 }).elements[1].text) eq(s.sourceCounts['hitTest.grid.coveredRectSkipped'], 152) eq(s.sourceCounts['app.explorerElements'], 6)
  eq(U.snapshot({ hit_test = true }).count, n - 2) local l = U.list_text_elements({ hit_test = true }) for _, e in ipairs(l) do eq(e.text ~= 'Page', true) end eq(#l < n - 2, true) put('ax_tree.json', TREE) asked()
end
-- children: a depth and a source, no index, no node_id; without a hit test no hit state and no number of them
g = U.get_ui_snapshot_once({ fallback_hit_test = false }) eq(g.elements[1].canHit, nil) eq(g.elements[1].isComboBox, false) eq(g.sourceCounts['hitTest.center'], nil) eq(g.fallbackHitTest, false) eq(g.elements[7].source, 'app.numeric.nativeFocusableElements') eq(g.elements[7].index, 6) eq(g.elements[7].node_id, 'n6')
c = g.elements[7].children[1] eq(c.depth, 2) eq(c.source, 'app.numeric.nativeFocusableElements.children') eq(c.index, nil) eq(c.node_id, nil) eq(g.issues, nil)

-- ---------- a home screen (2026-12-26): one list for list and find, further lists in a snapshot; elements that say little ----------
do
  local dots = el('', 296, 1103, 159, 48, 0x200001000, { 'Scrollable', 'Adjustable' }, { value = 'Page 2 of 2', speechInputLabel = 'Page control', speakThisString = 'Page 2 of 2', isComboBox = false }) dots.text = nil
  local bare = { x = 0, y = 0, width = 0, height = 0, centerPoint = { x = 0, y = 0 }, traits = 0, traitsDescription = {}, isAccessibleElement = false, isComboBox = false, hasTextEntry = false, windowContextId = 0, source = 'app.explorerElements' }
  local wifi = el('', 178, 9, 31, 22, 0x400000000800000, { 'AllowsLayoutChangeInStatusBar', 'StatusBarElement' }, { value = '3 bars', speakThisString = '3 bars', userInputLabels = {}, source = 'window.numeric.visibleElements' }) wifi.text, wifi.speechInputLabel = nil, nil
  local folder = el('Tools', 49, 584, 131, 175, 0x200400200, { 'LaunchIcon', 'Scrollable', 'UpdatesFrequently' }, { children = { el('Notes', 0, 0, 0, 0, 0x400000, { 'LaunchIcon' }, { isAccessibleElement = false }) } })
  local window = el('', 0, 0, 750, 1334, 0, {}, { isAccessibleElement = false, source = 'app.numeric.nativeFocusableElements', userInputLabels = {}, speakThisString = '', children = { { x = 0, y = 0, width = 0, height = 0, centerPoint = { x = 0, y = 0 }, traits = 0, traitsDescription = {} } } }) window.speechInputLabel = nil
  for _, e in ipairs { dots, folder } do e.source = 'app.explorerElements' end
  put('ax_tree.json', { folder, dots, bare, window, wifi, { sources = { ['app.explorerElements'] = 3, ['app.numeric.nativeFocusableElements'] = 1, ['app.numeric.privateChildren'] = 9, ['window.numeric.visibleElements'] = 1, ['hitTest.center'] = 6 }, partial = false } }) asked()
  local l = U.list_text_elements() eq(#l, 3, 'an element that is not accessible is listed too') assert(asked():find('"merge":false', 1, true)) eq(l[1].children[1].text, 'Notes') eq(l[1].source, nil) eq(l[1].children[1].source, nil) eq(l[2].text, '', 'as the application says it') eq(l[2].isComboBox, nil)
  local b = l[3] eq(b.text, '') eq(b.traitsDescription, nil) eq(b.isSelected, nil) eq(b.isToggle, nil) eq(b.isAdjustable, nil) eq(b.isVisible, false) eq(b.windowDisplayId, 0) eq(b.selectedTextRange.location, 0) eq(b.selectedTextRange.length, 0) eq(b.speakThisString, nil) eq(b.bundleId, nil)
  eq(U.list_text_elements({ max_level = 1 })[1].children, nil) eq(#U.find_all({}), 4) eq(#U.find_all({}, { max_level = 1 }), 3) eq(#B.find_all({}), 4) eq(all(U.find({ traits = 'StatusBarElement' })), '2:nil|target not found')
  eq(U.list_text_elements({ include_hit_state = true })[2].text, 'Page control') eq(U.find({ role = 'slider' }).text, 'Page control', 'no percentage, still a slider') eq(all(U.find({ role = 'picker' })), '2:nil|target not found') eq(U.find({ role = 'launch_icon' }).text, 'Tools')
  local s = U.snapshot() assert(asked():find('"merge":true', 1, true)) eq(s.count, 5) eq(#s:find_all({}), 7) eq(s.elements[4].text, '') eq(s.elements[4].speakThisString, '') eq(#s.elements[4].userInputLabels, 0) eq(s.elements[1].source, nil)
  local w = s:find({ traits = 'StatusBarElement' }) eq(w.text, '3 bars') eq(math.type(w.x), 'integer') eq(math.type(w.centerPoint.y), 'integer') eq(w.centerPoint.x, 193.5) eq(math.type(s.elements[5].x), 'float', 'only what the snapshot hands out')
  local g = U.get_ui_snapshot_once({ max_elements = 2 }) eq(g.count, 2) eq(g.sourceCounts['app.numeric.privateChildren'], 9) eq(g.sourceCounts['hitTest.center'], 6) eq(g.sourceCounts['window.numeric.visibleElements'], 1) eq(g.complete, false) g = U.get_ui_snapshot_once({ max_elements = 5 }) eq(g.count, 5) eq(g.issues, nil) eq(g.elements[5].source, 'window.numeric.visibleElements') eq(g.elements[5].node_id, 'n4')

  -- 2026-12-26: more fields a selector knows; a role that is a table or '' asks nothing; the visibility is read when a selector asks for it
  local function n(s, o) return #U.find_all(s, o) end eq(n({}), 4) eq(n({ role = {} }), 4) eq(n({ role = '' }), 4) eq(n({ role = true }), 0) for _, k in ipairs { 'depth', 'node_id', 'source', 'hint', 'userInputLabels' } do eq(n({ [k] = 'zz' }), 0, k) end eq(n({ userInputLabels = { 'zz' } }), 0) eq(n({ userInputLabels = { 'Tools' } }), 1) eq(n({ userInputLabels = 'Tools' }), 0, 'a list, not a text') eq(n({ hitTestPoint = { x = 1, y = 1 } }), 0) eq(n({ hitTestPointLogical = { x = 1, y = 1 } }), 0)
  eq(n({ is_selected = false }), 0) eq(n({ can_hit = true }), 3) eq(n({ can_hit = false }), 1) eq(n({ is_visible = true }), 4) eq(n({ visible = false }, { exclude_visibility = true }), 1) eq(U.find({ visible = true }, { exclude_visibility = true }).isVisible, nil) eq(n(U.find({ text = 'Tools' })), 1, 'an element finds itself')
  -- a cell and the container around it say the same: an action takes the cell
  put('ax_tree.json', TREE) eq(select(2, U.snapshot():toggle({ text = 'notes.txt' })), 'state unavailable') put('ax_tree.json', { folder, dots, bare, window, wifi, { sources = { ['app.explorerElements'] = 3, ['app.numeric.nativeFocusableElements'] = 1, ['app.numeric.privateChildren'] = 9, ['window.numeric.visibleElements'] = 1, ['hitTest.center'] = 6 }, partial = false } }) l = U.list_text_elements()

  -- handles on request, and the two tables of functions know only their own
  eq(l[1].elementHandle, nil) for _, k in ipairs { 'include_handle', 'include_handles' } do eq(#U.list_text_elements({ [k] = true })[1].elementHandle, 36) eq(#B.list_text_elements({ [k] = true })[1].children[1].elementHandle, 36) eq(#U.get_ui_snapshot_once({ [k] = true }).elements[1].elementHandle, 36) eq(U.hit_test(100, 100, { [k] = false }).elementHandle, nil) end
  eq(B.hit_test(100, 100).elementHandle, nil, 'the builtin gives none by itself') eq(#B.hit_test(100, 100, { include_handle = true }).elementHandle, 36) eq(#B.text_element_at_position(100, 100, { include_handle = true }).elementHandle, 36) eq(U.hit_test(100, 100, { include_hit_state = true }).canHit, true)
  for _, t in ipairs { U, B } do local e = t.find({}, { include_handle = false }) eq(e.elementHandle, nil) eq(getmetatable(e), nil) eq(t.find_all({}, { include_handle = false })[1].elementHandle, nil) local n = t.snapshot({ include_handle = false }) eq(n.elements[1].elementHandle, nil) assert(getmetatable(n)) eq(n:find({}).handleAlive, nil) end
  local RT = "bad argument #1 to 'ui_element_builtin.__retain' (element handle table expected)" for _, v in ipairs { 'nil', true, 'x', 12 } do if v == 'nil' then v = nil end err(RT, B.__retain, v) end eq(all(B.__retain({})), '2:true|0')
  local e = B.find({}) eq(all(B.__retain(e)), '2:true|1') eq(all(B.__retain(e)), '2:true|1') for _ = 1, 3 do eq(all(B.release({ elementHandle = e.elementHandle })), '2:true|1') end eq(all(B.release({ elementHandle = e.elementHandle })), '2:true|0') eq(all(B.__retain({ B.find({}) })), '2:true|0', 'not the elements inside a table')
  e = U.find({}) eq(all(B.__retain(e)), '2:true|0') eq(all(B.release({ elementHandle = e.elementHandle })), '2:true|0') eq(all(U.release({ elementHandle = e.elementHandle })), '2:true|1') e = B.find({}) eq(all(U.release({ elementHandle = e.elementHandle })), '2:true|0') eq(all(B.release(e)), '2:true|1')
  s = B.snapshot() eq(all(B.__retain(s)), '2:true|7') eq(all(B.release(s)), '2:true|7') eq(all(B.__retain(U.snapshot())), '2:true|0')
  local SV = 'ui_element_builtin.__list_text_elements_for_service' eq(#B.__list_text_elements_for_service(), 3) eq(B.__list_text_elements_for_service({})[1].elementHandle, nil) err("bad argument #1 to '" .. SV .. "' (expected integer or table)", B.__list_text_elements_for_service, true) err("bad argument #1 to '" .. SV .. "' (expected integer or table)", B.__list_text_elements_for_service, 'x')
  err("bad argument #1 to '" .. SV .. "' (number has no integer representation)", B.__list_text_elements_for_service, 1.5) err("bad argument #1 to '" .. SV .. "' (exclude_hit_state conflicts with include_hit_state)", B.__list_text_elements_for_service, BOTH) eq(all(B.__list_text_elements_for_service(99999)), '2:nil|cannot get app ui elements')
end

-- ---------- springboard_state, the helper process ----------
do local function sb(t) put('ax_springboard.json', t) t = U.springboard_state() return ('%s %s %s %s %s'):format(t.available, t.focusedAppPID, t.systemAlert, t.systemAppFrontmost, t.topEventPidOverride) end
  eq(sb { ok = true, alert = 0, frontmost = 0, focused = 8931, top = 0 }, 'true 8931 false false 0') eq(sb { ok = true, alert = 1, frontmost = 1, focused = 60, top = 77 }, 'true 60 true true 77') os.remove('ax_springboard.json') eq(U.springboard_state().available, false, 'no answer is said') put('ax_tree.json', TREE) end
local sb = U.springboard_state(true) keys = {} for k in pairs(sb) do keys[#keys + 1] = k end table.sort(keys) eq(table.concat(keys, ' '), 'available focusedAppPID systemAlert systemAppFrontmost topEventPidOverride') eq(math.type(sb.focusedAppPID), 'integer') eq(sb.topEventPidOverride, 0) eq(sb.systemAlert, false) eq(type(B.springboard_state()), 'table')
eq(math.type(U.get_auto_restart_call_count(true)), 'integer') eq(U.stop_service(), true) eq(#U.list_text_elements(), 6, 'reading goes on after stop_service')
err("bad argument #1 to '?' (integer expected, got no value)", U.set_auto_restart_call_count_threshold) err("bad argument #1 to '?' (integer expected, got string)", U.set_auto_restart_call_count_threshold, 'x') err("bad argument #1 to '?' (integer expected, got float)", U.set_auto_restart_call_count_threshold, 1.5)
local T = 'ui_element_builtin.set_auto_restart_call_count_threshold' err("bad argument #1 to '" .. T .. "' (number expected, got no value)", B.set_auto_restart_call_count_threshold) err("bad argument #1 to '" .. T .. "' (number expected, got boolean)", B.set_auto_restart_call_count_threshold, true) err("bad argument #1 to '" .. T .. "' (number has no integer representation)", B.set_auto_restart_call_count_threshold, 1.5)

-- ---------- actions: arguments; a selector that fits nothing gives the failure (the original never comes back from set_value and scroll in that case) ----------
for _, fn in ipairs { 'click', 'toggle', 'increase', 'decrease', 'clear_text', 'input_text', 'set_text', 'set_value', 'set_checked' } do
  for _, v in ipairs { 'nil', true, 12, 'x' } do if v == 'nil' then v = nil end tail("bad argument #1 to '?' (selector or element table expected)", U[fn], v) end err("bad argument #1 to 'ui_element_builtin." .. fn .. "' (selector or element table expected)", B[fn])
end
for _, fn in ipairs { 'click', 'toggle', 'increase', 'decrease', 'clear_text' } do eq(all(U[fn](NO)), '2:nil|target not found', fn) end eq(all(U.set_checked(NO)), '2:nil|target not found') eq(all(B.set_checked(NO)), '2:nil|target not found') eq(all(B.click(NO)), '2:nil|target not found')
tail("bad argument #2 to '?' (expected integer or table)", U.click, NO, true) tail("bad argument #2 to '?' (expected integer or table)", U.click, NO, 'x') tail("bad argument #2 to '?' (number has no integer representation)", U.click, NO, 1.5) err("bad argument #2 to 'ui_element_builtin.click' (expected integer or table)", B.click, NO, true)
err("bad argument #2 to 'ui_element_builtin.input_text' (string expected, got no value)", B.input_text, NO) err("bad argument #2 to 'ui_element_builtin.input_text' (string expected, got boolean)", B.input_text, NO, true) err("bad argument #3 to 'ui_element_builtin.input_text' (expected integer or table)", B.input_text, NO, 'x', true)
err("bad argument #2 to 'ui_element_builtin.set_value' (string, number or boolean value expected)", B.set_value, NO) err("bad argument #2 to 'ui_element_builtin.set_value' (string, number or boolean value expected)", B.set_value, NO, {})
tail("bad argument #1 to '?' (selector, element table or direction expected)", U.scroll, true) tail("bad argument #1 to '?' (selector, element table or direction expected)", U.scroll, nil) tail("bad argument #1 to '?' (direction expected)", U.scroll, 12) tail("bad argument #1 to '?' (direction expected)", U.scroll, 'sideways') tail("bad argument #1 to '?' (direction expected)", U.scroll, 'sideways', true)
tail("bad argument #2 to '?' (direction expected)", U.scroll, NO) tail("bad argument #2 to '?' (direction expected)", U.scroll, NO, true) tail("bad argument #2 to '?' (direction expected)", U.scroll, NO, 'sideways')
err("bad argument #1 to 'ui_element_builtin.scroll' (selector, element table or direction expected)", B.scroll) err("bad argument #1 to 'ui_element_builtin.scroll' (direction expected)", B.scroll, 12) err("bad argument #2 to 'ui_element_builtin.scroll' (direction expected)", B.scroll, NO, 'sideways')
eq(all(U.scroll(NO, 'down')), '2:nil|target not found') eq(all(U.set_value(NO, 0.5)), '2:nil|target not found')

-- ---------- observe, expand ----------
tail("bad argument #2 to 'observe' (function expected, got no value)", U.observe) tail("bad argument #1 to 'observe' (table expected, got boolean)", U.observe, true) tail("bad argument #1 to 'observe' (unknown notification token)", U.observe, 'x') tail("bad argument #2 to 'observe' (function expected, got no value)", U.observe, 12)
err("bad argument #2 to 'ui_element_builtin.observe' (function expected, got no value)", B.observe) err("bad argument #1 to 'ui_element_builtin.observe' (table expected, got boolean)", B.observe, true) err("bad argument #1 to 'ui_element_builtin.observe' (unknown notification token)", B.observe, 'x') err("bad argument #2 to 'ui_element_builtin.observe' (function expected, got no value)", B.observe, {})
for _, v in ipairs { 'nil', true, 12, 'x', {}, NO } do if v == 'nil' then v = nil end tail("bad argument #1 to 'expand' (observer element table expected)", U.expand, v) end err("bad argument #1 to 'ui_element_builtin.expand' (observer element table expected)", B.expand)
tail("bad argument #1 to 'observe' (unknown notification token)", U.observe, 0, function() end) tail("bad argument #1 to 'observe' (notification token array expected)", U.observe, { 'x' }, function() end) tail("bad argument #1 to 'observe' (unknown notification token)", U.observe, 'value_changed', function() end)
do
  local ob = U.observe({}, function() end) local m = getmetatable(ob) eq(m.__name, 'app.xxtouch.ui_element.observer') assert(tostring(ob):find('^ui_element%.observer: 0x%x+$'), tostring(ob)) eq(type(m.__gc), 'function')
  local names = {} for k in pairs(m.__index) do names[#names + 1] = k end table.sort(names) eq(table.concat(names, ' '), 'add close is_running last_error remove')
  err("bad argument #2 to '?' (unknown notification token)", ob.add, ob) err("bad argument #2 to '?' (unknown notification token)", ob.add, ob, 'x') err("bad argument #2 to '?' (unknown notification token)", ob.remove, ob, 'x') err("bad argument #1 to '?' (app.xxtouch.ui_element.observer expected, got no value)", ob.is_running)
  eq(all(ob:add('layout_changed')), '2:true|0') eq(all(ob:add('layout_changed')), '2:true|0') eq(all(ob:remove('layout_changed')), '2:true|0') eq(all(ob:remove('announcement')), '2:true|0') err("bad argument #3 to '?' (number expected, got string)", ob.add, ob, 'announcement', 'page_scrolled')
  err("bad argument #2 to '?' (unknown notification token)", ob.add, ob, { 'page_scrolled' }) err("bad argument #1 to '?' (app.xxtouch.ui_element.observer expected, got table)", ob.is_running, {})
  eq(U.observe(nil, function() end):close(), true) eq(U.observe(1000, function() end):close(), true) eq(U.observe('announcement', function() end, { pid = 0 }):close(), true) eq(U.observe({ pid = 0, 'announcement' }, function() end):close(), true)
  eq(all(ob:close()), '1:true') eq(all(ob:is_running()), '1:false') eq(all(ob:last_error()), '1:nil') eq(all(ob:close()), '1:true') eq(select('#', ob:add('layout_changed')), 2) eq((ob:add('layout_changed')), nil, 'after close: nil and a reason (the original: AXObserverAddNotification failed: AXError -25203)')
  for _, t in ipairs { 'screen_changed', 'layout_changed', 'announcement', 'page_scrolled' } do local o = U.observe(t, function() end) eq(type(o.close), 'function') o:close() eq(B.observe({ t }, function() end):close(), true) end
  ob = U.observe('screen_changed', function() end) eq(all(ob:is_running()), '1:true') eq(all(ob:last_error()), '1:nil') eq(type(ob), 'userdata') ob:close()      -- what arrives and what the function gets: tests/compat/uielem_observe.lua
end

os.remove('ax_tree.json') os.remove('ax_at.json') asked()

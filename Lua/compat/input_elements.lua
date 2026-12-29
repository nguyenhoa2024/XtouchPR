-- Elements of the application in front: `ui_element_builtin` and the module `ui_element` (two tables with functions of their own, as in the original).
-- Names, argument checks, messages, result counts and field sets: what the original 1.3.8-20261225 (ui_element 0.6.6) answered on 2026-12-25; tests/compat/observed_uielem.lua.
local P, N, S = ...
local error, getmetatable, ipairs, next, pairs, pcall, rawget, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, rawget, select, setmetatable, tonumber, tostring, type
local fmt, floor, ceil, max, min, whole = string.format, math.floor, math.ceil, math.max, math.min, math.tointeger
local num, ask, sleep = S.num, S.ask, S.sleep

-- ---------- argument errors ----------
-- c: who is named. The builtin functions name themselves and give no place; the functions of the module are named '?' and carry a place where the original does; the methods of a snapshot
-- are named 'fn' and count the snapshot as argument 1.
local function fail(c, i, what) error(fmt("bad argument #%d to '%s' (%s)", i + (c.shift or 0), c.name, what), c.place and 1 or 0) end
local function named(n, i, v) return n < i and 'no value' or math.type(v) or type(v) end
local function plain(n, i, v) return n < i and 'no value' or type(v) end
local function integer(v) if type(v) == 'number' then return whole(v) end if type(v) == 'string' then local n = tonumber(v) return n and whole(n) end end
local function no(why) return nil, why end                                                     -- two results, as in the original; the reason of the host is not passed on
local function copy(t) local o = {} for k, x in pairs(t) do o[k] = x end return o end
-- Options of the builtin functions: nothing, a table, or the pid as a whole number.
local function options(c, i, v)
  if v == nil then return {} end if type(v) == 'table' then return copy(v) end
  if type(v) == 'number' then if not whole(v) then fail(c, i, 'number has no integer representation') end return { pid = whole(v) } end
  fail(c, i, 'expected integer or table')
end
-- The same in the functions the module checks itself: text that is a whole number counts.
local function loose(i, n, v) if v == nil then return {} end if type(v) == 'table' then return copy(v) end local p = integer(v) if p then return { pid = p } end error(fmt("bad argument #%d to '?' (opt.integer.table expected, got %s)", i, named(n, i, v)), 0) end
local function conflict(c, o) if o.exclude_hit_state and o.include_hit_state then fail(c, 1, 'exclude_hit_state conflicts with include_hit_state') end end

-- ---------- reading ----------
local function has(e, trait) for _, t in ipairs(e.traitsDescription or {}) do if t == trait then return true end end return false end
local HIT = { 'canHit', 'hitVerified', 'hitTestPoint', 'hitTestPointLogical' }
local further = setmetatable({}, { __mode = 'k' })                                          -- elements a snapshot has from the other lists
local FIRST = 'app.explorerElements'                                                         -- the list every function reads; a snapshot also has the elements of other lists (iOS/CompatElements.c, merge)
-- o: the options; o.x, o.y: only the element there. how.tree: the elements of the other lists too (snapshot). how.hits: with the hit state. how.source: every element says its list.
-- A pid that is no number above 0 is the application in front. Results: list, reason, pid, facts about the lists.
local function fetch(o, how)
  local pid = integer(o.pid) if pid and pid <= 0 then pid = nil end
  if pid == nil and not o.x then
    local ok, p = pcall(app.front_pid) pid = ok and num(p) or nil if pid == 0 then pid = select(2, pcall(app.pid_for_bid, 'com.apple.springboard')) pid = num(pid) end
    if not pid or pid <= 0 then return nil, 'ui_element: the application in front is not known' end
  end
  local level, most = floor(num(o.max_level) or 0), floor(num(o.max_elements) or 0) if most <= 0 then most = 5000 end                    -- 0, -1, text: no limit
  local children = how.tree if o.fallback_children ~= nil then children = o.fallback_children end
  local t, e = ask('input_elements', { pid = pid and floor(pid) or 0, x = o.x, y = o.y, depth = o.x and 0 or level <= 0 and 2 or min(20, level - 1), max = how.all and 5000 or min(5000, most), merge = how.tree and true or false,
    children = children and true or false, sample = o.hit_test and 2 or o.fallback_hit_test and 1 or 0, spacing = num(o.hit_test_spacing) or 40, hits = how.hits and true or false, no_visible = o.exclude_visibility and true or false, no_map = o.exclude_map and true or false }, true)
  if not t then return nil, e end local list = json.decode(t.json or '', false) if type(list) ~= 'table' then return nil, 'ui_element: answer not understood' end
  local facts = {} if type(list[#list]) == 'table' and type(list[#list].sources) == 'table' then facts = list[#list] list[#list] = nil end
  if type(facts.removed) == 'table' and #facts.removed > 0 then local out, kept = {}, {} for _, i in ipairs(facts.removed) do out[i + 1] = true end for i, v in ipairs(list) do if not out[i] then kept[#kept + 1] = v end end list = kept end      -- hit_test = true: they are below an element of the grid
  local function shape(l, depth, from)
    local out = {}
    for _, v in ipairs(l) do if type(v) == 'table' and (how.tree or o.x or depth > 1 or v.source == nil or v.source == FIRST) and #out < most then
      out[#out + 1] = v if depth > 1 then v.source = from elseif not o.x and v.source == nil then v.source = FIRST end local source = v.source if from and from ~= FIRST .. '.children' or not from and source ~= FIRST and not o.x then further[v] = true end if not how.source then v.source = nil end
      -- what an element does not say, as the original puts it: no text is '', no trait is no list of names, no selection is 0, 0
      if v.text == nil then v.text = '' end if type(v.traitsDescription) == 'table' and #v.traitsDescription == 0 then v.traitsDescription = nil end if v.isVisible == nil and not o.exclude_visibility then v.isVisible = false end
      if v.windowDisplayId == nil then v.windowDisplayId = 0 end if v.selectedTextRange == nil then v.selectedTextRange = { location = 0, length = 0 } end
      for _, k in ipairs { 'x', 'y', 'width', 'height' } do local n = v[k] if type(n) == 'number' then v[k] = n + 0.0 end end              -- fractions in the original, also when they are whole
      for _, k in ipairs { 'centerPoint', 'hitTestPoint', 'hitTestPointLogical' } do local c = v[k] if type(c) == 'table' and c.x and c.y then c.x, c.y = c.x + 0.0, c.y + 0.0 end end
      if not how.hits then for _, k in ipairs(HIT) do v[k] = nil end end
      if type(v.children) == 'table' and not o.x and (level <= 0 or depth < level) then v.children = shape(v.children, depth + 1, from or source .. '.children') if #v.children == 0 then v.children = nil end else v.children = nil end
    end end
    return out
  end
  return shape(list, 1), nil, pid, facts
end
local function checked(e) if e.checked ~= nil then return e.checked end return nil end
-- Fields worked out from the traits (an element without any has none of them). combo: the functions that also say `isComboBox`; these name an element without a text by what a voice command
-- would call it, or by its value (seen: the dots of the home screen, a symbol of the status bar).
local function dress(e, combo)
  if e.traitsDescription or (e.traits or 0) ~= 0 then e.isSelected, e.isToggle, e.isAdjustable = has(e, 'Selected'), has(e, 'Toggle'), has(e, 'Adjustable') end if has(e, 'TextEntry') or has(e, 'SearchField') then e.hasTextEntry = true end
  if not combo then e.isComboBox = nil else e.isComboBox = e.isComboBox == true if e.text == '' then e.text = e.speechInputLabel or e.value or '' end end
  if e.isToggle then if e.value == '1' or e.value == '0' then e.checked = e.value == '1' end elseif e.isSelected then e.checked = true end
  local pct = type(e.value) == 'string' and e.value:match('^%s*([%d%.,]+)%s*%%') if pct and e.isAdjustable then e.absoluteValue = (tonumber((pct:gsub(',', '.'))) or 0) / 100 end
  for _, c in ipairs(e.children or {}) do dress(c, combo) end return e
end
local function dressed(list, combo) for _, e in ipairs(list) do dress(e, combo) end return list end

-- ---------- handles ----------
-- The original keeps the element of the other process behind every element it hands out, under a handle that is counted: every table that carries it holds it once. Here an action finds
-- its place from the fields of the table, so a handle is a name with the same life: held until released, until its table is collected, or until the snapshot that owns the table is collected.
local live, maker, owner, owned = {}, {}, setmetatable({}, { __mode = 'k' }), setmetatable({}, { __mode = 'k' })        -- handle -> holders; handle -> table of functions that gave it (the two know only their own); snapshot -> its elements; element of a snapshot -> true
-- side: the table of functions that asks (nil: whichever)
local function drop(h, side) local n = live[h] if n and (side == nil or maker[h] == side) then live[h] = n > 1 and n - 1 or nil if n <= 1 then maker[h] = nil end return 1 end return 0 end
local ELEMENT = { __gc = function(e) if owned[e] then return end local h = rawget(e, 'elementHandle') if type(h) == 'string' then drop(h) end end }      -- one metatable for every element, as in the original
local seed = os.time() * 1000003 + (tonumber(tostring(live):match('0x(%x+)') or '', 16) or 0)                         -- a generator of its own: the script's math.random sequence is left alone
local function bits(n) seed = seed * 6364136223846793005 + 1442695040888963407 return seed >> (64 - n) end
local function handle() local s = fmt('%08X-%04X-4%03X-%04X-%012X', bits(32), bits(16), bits(12), 0x8000 | bits(14), bits(48)) if live[s] then return handle() end return s end
local function retain(e, side, into) local h = handle() live[h], maker[h] = 1, side or S.elements e.elementHandle, e.__ui_element_handle, e.handleAlive = h, h, true if into then into[#into + 1] = e owned[e] = true end return setmetatable(e, ELEMENT) end
local function retain_all(list, side, into) for _, e in ipairs(list) do retain(e, side, into) if e.children then retain_all(e.children, side, into) end end return list end
-- The numbers of a place without a fraction are integers there (142, not 142.0; seen 2026-12-26), unlike in every other answer.
local function whole_places(c)
  for _, k in ipairs { 'x', 'y', 'width', 'height' } do local n = c[k] if type(n) == 'number' then c[k] = whole(n) or n end end
  for _, k in ipairs { 'centerPoint', 'hitTestPoint', 'hitTestPointLogical' } do local p = c[k] if type(p) == 'table' and num(p.x) and num(p.y) then c[k] = { x = whole(p.x) or p.x, y = whole(p.y) or p.y } end end return c
end
-- What a method of a snapshot hands out: a table of its own that holds the same handle once more.
local function again_held(e) local c = whole_places(copy(e)) local h = rawget(c, 'elementHandle') if type(h) == 'string' and live[h] then live[h] = live[h] + 1 elseif h == nil and rawget(c, 'handleAlive') == nil then return c else c.elementHandle, c.__ui_element_handle, c.handleAlive = nil, nil, false end return setmetatable(c, ELEMENT) end
local function let_go(t, side) local h = rawget(t, 'elementHandle') or rawget(t, '__ui_element_handle') if h == nil and rawget(t, 'handleAlive') == nil then return 0 end
  local n = type(h) == 'string' and drop(h, side) or 0 t.elementHandle, t.__ui_element_handle, t.handleAlive = nil, nil, false return n end
-- The table itself counts; elements inside another table are released without being counted; a snapshot counts all of its own.
local function release(t, side)
  local count, seen = 0, {}
  local function inside(v, counted) if seen[v] then return end seen[v] = true local n = let_go(v, side) if counted then count = count + n end for _, x in pairs(v) do if type(x) == 'table' then inside(x, counted) end end end
  if owner[t] then inside(t.elements or {}, true) for _, e in ipairs(owner[t]) do if not seen[e] then count = count + let_go(e, side) end end return true, count end
  count = let_go(t, side) seen[t] = true for _, x in pairs(t) do if type(x) == 'table' then inside(x, false) end end return true, count
end
-- __retain(element or snapshot): holds its handle once more -> true, how many. Elements inside another table and handles of the module `ui_element` are not known to it.
local function hold(t, side)
  local count = 0 local function one(e) local h = rawget(e, 'elementHandle') or rawget(e, '__ui_element_handle') if type(h) == 'string' and live[h] and maker[h] == side then live[h] = live[h] + 1 count = count + 1 end end
  if owner[t] then for _, e in ipairs(owner[t]) do one(e) end else one(t) end return true, count
end
-- include_handle / include_handles: whether the answer carries handles; without either the function's own habit.
local function wants(o, habit) if o.include_handle ~= nil then return o.include_handle and true or false end if o.include_handles ~= nil then return o.include_handles and true or false end return habit end

-- ---------- selectors ----------
-- Seen: slider is every adjustable element, with a percentage or not; picker is not one of those, and radio is no switch.
local ROLES = { button = 'Button', link = 'Link', image = 'Image', statictext = 'StaticText', header = 'Header', searchfield = 'SearchField', keyboardkey = 'KeyboardKey', scrollable = 'Scrollable', slider = 'Adjustable', picker = 'PickerElement', radio = 'RadioButton', radiobutton = 'RadioButton', switch = 'Toggle' }
local function squeeze(s) return (s:lower():gsub('[%s_%-]', '')) end
local function role_of(e, role)
  if type(role) ~= 'string' then return false end role = squeeze(role)
  if role == 'textfield' then return e.hasTextEntry == true or has(e, 'TextEntry') or has(e, 'SearchField') elseif role == 'checkbox' then return e.isToggle or has(e, 'Button') and e.checked ~= nil and not has(e, 'TabButton')
  elseif role == 'keyboardkey' then return e.isKeyboardKey == true or has(e, 'KeyboardKey') end
  if ROLES[role] and has(e, ROLES[role]) then return true end
  for _, t in ipairs(e.traitsDescription or {}) do if squeeze(t) == role then return true end end return false                              -- any trait by its name: 'tab_button', 'Selected'
end
local function trait(e, name) if type(name) ~= 'string' then return true end name = name:lower() for _, t in ipairs(e.traitsDescription or {}) do if t:lower() == name then return true end end return false end
-- Yes and no as the original reads them: numbers but 0; text that begins with Y, y, T, t or a digit 1-9 (after blanks, a sign and zeros).
local function truth(v)
  if type(v) == 'boolean' then return v end if type(v) == 'number' then return v ~= 0 end
  if type(v) == 'string' then return v:match('^%s*[+-]?0*([YyTt1-9])') ~= nil end
  error('ui_element: a selector field that is yes or no got a ' .. type(v), 0)
end
local function inside_screen(e) local w, h = screen.size() local c = e.centerPoint return c ~= nil and c.x >= 0 and c.y >= 0 and c.x <= w and c.y <= h end
local function reachable(e) if e.hitVerified then return e.canHit == true end return e.isVisible ~= false and inside_screen(e) end
local function words(v) return type(v) == 'string' and v or type(v) == 'number' and tostring(v) or nil end
local function same_text(have, want) want = words(want) if want == nil then return false end if want == '' then return true end return have == want end       -- an empty text asks nothing
local function part_of(have, want) want = words(want) if want == nil then return false end if want == '' then return true end return have ~= nil and tostring(have):find(want, 1, true) ~= nil end
local FLAGS = { 'isVisible', 'canHit', 'hitVerified', 'hasTextEntry', 'hasWebContent', 'isSelected', 'isToggle', 'isAccessibleElement', 'isKeyboardKey', 'isAdjustable', 'isMap', 'isMathEquation', 'isComboBox' }
local function matches(e, s)
  if s.title ~= nil and not same_text(e.text, s.title) then return false end if s.text ~= nil and not same_text(e.text, s.text) then return false end
  if s.text_contains ~= nil and not part_of(e.text, s.text_contains) then return false end
  if s.value ~= nil then local v = s.value if type(v) == 'boolean' then v = v and '1' or '0' end if not same_text(e.value ~= nil and tostring(e.value) or nil, v) then return false end end
  if s.value_contains ~= nil and not part_of(e.value, s.value_contains) then return false end
  if s.identifier ~= nil and not same_text(e.identifier, s.identifier) then return false end
  for _, k in ipairs { 'bundle_id', 'bundleId', 'speakThisString', 'speechInputLabel' } do if s[k] ~= nil and not same_text(e[k == 'bundle_id' and 'bundleId' or k], s[k]) then return false end end
  if s.role ~= nil and s.role ~= '' and type(s.role) ~= 'table' and not role_of(e, s.role) then return false end
  for _, k in ipairs { 'traits', 'traitsDescription' } do local t = s[k] if type(t) == 'string' then if not trait(e, t) then return false end elseif type(t) == 'table' then for _, name in ipairs(t) do if not trait(e, name) then return false end end end end
  if s.visible ~= nil and (e.isVisible ~= false) ~= truth(s.visible) then return false end if s.hittable ~= nil and reachable(e) ~= truth(s.hittable) then return false end
  if s.checked ~= nil and checked(e) ~= truth(s.checked) then return false end if s.is_checked ~= nil and checked(e) ~= truth(s.is_checked) then return false end if s.is_selected ~= nil and (e.isSelected == true or nil) ~= truth(s.is_selected) then return false end
  if s.can_hit ~= nil and (e.canHit == true) ~= truth(s.can_hit) then return false end if s.selected ~= nil and (e.isSelected == true or nil) ~= truth(s.selected) then return false end
  if s.depth ~= nil or s.node_id ~= nil or s.source ~= nil then return false end              -- fields of get_ui_snapshot_once: an element read here has none of them
  if s.hint ~= nil and not same_text(e.hint, s.hint) then return false end
  if s.userInputLabels ~= nil then local w, have = s.userInputLabels, {} if type(w) ~= 'table' then return false end for _, l in ipairs(e.userInputLabels or {}) do have[l] = true end for _, l in ipairs(w) do if not have[l] then return false end end end
  -- the fields of an element: a table that came out of an earlier answer finds its element again
  for _, k in ipairs(FLAGS) do if s[k] ~= nil and (k == 'isVisible' and e[k] ~= false or e[k] == true) ~= truth(s[k]) then return false end end
  for _, k in ipairs { 'x', 'y', 'width', 'height', 'windowContextId', 'windowDisplayId' } do if s[k] ~= nil and e[k] ~= tonumber(s[k]) then return false end end
  for k, names in pairs { centerPoint = { 'x', 'y' }, hitTestPoint = { 'x', 'y' }, hitTestPointLogical = { 'x', 'y' }, selectedTextRange = { 'location', 'length' } } do local w = s[k] if w ~= nil then local h = e[k] if type(w) ~= 'table' or type(h) ~= 'table' then return false end for _, f in ipairs(names) do if h[f] ~= tonumber(w[f]) then return false end end end end
  return true
end
local function search(list, s, out) for _, e in ipairs(list) do if matches(e, s) then out[#out + 1] = e end if e.children then search(e.children, s, out) end end return out end
local function place(s) local i = integer(s.index) if not i or i < 1 then return 1 end return i end                                          -- anything that is no place counts as the first
-- A selector with nothing but a place: a touch there (kept from earlier versions). Not for a table that describes an element.
local function point_only(v) return num(v.x) and num(v.y) and v.width == nil and v.centerPoint == nil and not (v.title or v.text or v.role or v.identifier or v.traits or v.text_contains or v.value or v.index) end

-- ---------- the functions, once for every way of naming them ----------
local Shot = {}                                                                             -- methods of a snapshot
local SHOT = { __index = Shot, __name = 'app.xxtouch.ui_element.snapshot', __gc = function(s) for _, e in ipairs(owner[s] or {}) do local h = rawget(e, 'elementHandle') if type(h) == 'string' then drop(h) end end end }      -- the tables keep their fields; their handles are gone
local function listing(c, o, combo) conflict(c, o) o.x, o.y = nil, nil local list, e = fetch(o, { hits = o.include_hit_state }) if not list or #list == 0 then return no('cannot get app ui elements', e) end list = dressed(list, combo or o.include_hit_state) if wants(o, false) then retain_all(list, c.side) end return list end
-- What find and find_all of the tables read: the first list of the application, with children and hit state. What a snapshot reads: the other lists too.
local function reading(c, o, tree) conflict(c, o) o.x, o.y = nil, nil local list, e, pid = fetch(o, { tree = tree, hits = not o.exclude_hit_state }) if not list or #list == 0 then return no('cannot get app ui elements', e) end return dressed(list, true), nil, pid end
local function snapshot(c, o) local list, e, why = reading(c, o, true) if not list then return no(e, why) end local s = setmetatable({ elements = list, count = #list }, SHOT) owner[s] = {} if wants(o, true) then retain_all(list, c.side, owner[s]) end return s end
local function selector(c, i, v) if type(v) ~= 'table' then fail(c, i, 'selector table expected') end return v end
-- A selector that asks for the visibility gets it, also where the options leave it out of the answer.
local function reading_for(c, s, o)
  local left_out = o.exclude_visibility if left_out and (s.visible ~= nil or s.isVisible ~= nil) then o.exclude_visibility = nil else left_out = nil end
  local list, e = reading(c, o) if not list then return nil, e end return list, nil, left_out
end
local function bare(e, left_out) if left_out then e.isVisible = nil for _, k in ipairs(e.children or {}) do bare(k, true) end end return e end
local function find(c, ui, s, o) local list, out if ui then list = ui.elements else local e list, e, out = reading_for(c, s, o) if not list then return nil, e end end
  local e = search(list, s, {})[place(s)] if not e then return nil, 'target not found' end if ui then return again_held(e) end bare(e, out) return wants(o, true) and retain(e, c.side) or e end
local function find_all(c, ui, s, o) local list, out if ui then list = ui.elements else local _ list, _, out = reading_for(c, s, o) if not list then return {} end end
  local found = search(list, s, {}) for i, e in ipairs(found) do bare(e, out) if ui then found[i] = again_held(e) elseif wants(o, true) then retain(e, c.side) end end return found end
local function numbers(c, n, x, y, strict)
  for i, q in ipairs { x or false, y or false } do
    if strict then if not (type(q) == 'number' or type(q) == 'string' and tonumber(q)) then fail(c, i, 'number expected, got ' .. plain(n, i, q or nil)) end if not integer(q) then fail(c, i, 'number has no integer representation') end
    elseif not integer(q) then local v = q or nil fail(c, i, 'integer expected, got ' .. named(n, i, v)) end
  end return integer(x), integer(y)
end
local function element_at(o, x, y)
  o.x, o.y = x, y if x < 0 or y < 0 then return nil, 'cannot get ui element at position' end
  if integer(o.pid) and integer(o.pid) <= 0 then o.pid = nil end
  local how = { hits = o.include_hit_state }
  local list, e = fetch(o, how) if not (list and list[1]) and o.pid == nil then o.pid = select(2, pcall(app.front_pid)) if num(o.pid) then list, e = fetch(o, how) end end      -- nobody in front there: the application in front
  if not list or not list[1] then return no('cannot get ui element at position', e) end return dress(list[1], true)
end

-- Target of an action: an element of an earlier answer, a point, or a selector looked up now (or in the snapshot).
local function target(c, ui, v, o)
  if v.centerPoint or v.traits and v.width then return v end
  if point_only(v) then return { centerPoint = { x = num(v.x), y = num(v.y) } } end
  local list if ui then list = ui.elements else local e list, e = reading(c, o) if not list then return nil, e end end
  local found, e = search(list, v, {}) if v.index ~= nil then e = found[place(v)] else if #found > 1 then
    -- Not asked in the original (it would touch the screen). A cell and the container around it say the same: the one of the first list counts. In a reading of its own (no snapshot) the outer element does.
    local best = {} for _, x in ipairs(ui and found or list) do if ui and not further[x] or not ui and matches(x, v) then best[#best + 1] = x end end if #best > 0 then found = best end
    if #found > 1 then return nil, 'ambiguous target' end end e = found[1] end
  if not e then return nil, 'target not found' end if not e.centerPoint or not inside_screen(e) then return nil, 'target not hittable' end return e
end
local function xy(x, y) return screen.rotate_xy(x, y, screen.current_init_orien()) end                                  -- elements are in portrait pixels, touches in the script's orientation
-- An alert of the system above the application would take the touch.
local function covered(e) if not e.traits or not e.bundleId then return false end local top = element_at({}, floor(e.centerPoint.x), floor(e.centerPoint.y)) return top ~= nil and top.bundleId == 'com.apple.springboard' and e.bundleId ~= top.bundleId end
local function tap(e) if covered(e) then return nil, 'target not hittable' end local x, y = xy(e.centerPoint.x, e.centerPoint.y) local _, why = touch.tap(x, y) if why then return nil, why end return true, { method = 'touch', x = e.centerPoint.x, y = e.centerPoint.y } end
local function drag(x1, y1, x2, y2, ms) local a, b = xy(x1, y1) local c, d = xy(x2, y2) local ok, why = touch.swipe(a, b, c, d, ms or 300, 20) if not ok then return nil, why end return true, { method = 'touch', from = { x = x1, y = y1 }, to = { x = x2, y = y2 } } end
local A = {}
local function aim(c, v) if type(v) ~= 'table' then fail(c, 1, 'selector or element table expected') end return v end
local function wording(c, n, v) if type(v) ~= 'string' and type(v) ~= 'number' then fail(c, 2, 'string expected, got ' .. plain(n, 2, v)) end return tostring(v) end
function A.click(c, ui, v, o) aim(c, v) o = options(c, 2, o) local e, why = target(c, ui, v, o) if not e then return nil, why end
  local ok, info = tap(e) if ok and e.traits then info.action, info.matchedText, info.targetVerified = 'click', e.text, true end return ok, info end      -- the three fields of the original, next to our own
local WAYS = { down = true, up = true, left = true, right = true, top = true, bottom = true }
-- Unlike the original, which never comes back from a scroll or set_value whose selector matches nothing, the failure is returned.
function A.scroll(c, ui, a, b, d)
  local e, way, o
  if type(a) == 'table' then if not WAYS[b] then fail(c, 2, 'direction expected') end way, o = b, options(c, 3, d)
  elseif type(a) == 'string' or type(a) == 'number' then if not WAYS[a] then fail(c, 1, 'direction expected') end way, o = a, options(c, 2, b)
  else fail(c, 1, 'selector, element table or direction expected') end
  if type(a) == 'table' then local why e, why = target(c, ui, a, o) if not e then return nil, why end end
  local w, h = screen.size() local box = e and e.width and e.width > 80 and e.height > 80 and e or { x = 0, y = 0, width = w, height = h }
  local p = o.point or num(o.x) and { x = o.x, y = o.y } or e and e.centerPoint or { x = w / 2, y = h / 2 } local dx, dy, times = 0, 0, max(1, floor(num(o.steps) or 1))
  if way == 'down' then dy = -0.45 elseif way == 'up' then dy = 0.45 elseif way == 'left' then dx = 0.6 elseif way == 'right' then dx = -0.6 elseif way == 'top' then dy, times = 0.6, 12 else dy, times = -0.6, 12 end
  local x1, y1 = p.x - dx * box.width / 2, p.y - dy * box.height / 2 local x2, y2 = p.x + dx * box.width / 2, p.y + dy * box.height / 2
  local ok, info for _ = 1, times do ok, info = drag(max(2, min(w - 2, x1)), max(2, min(h - 2, y1)), max(2, min(w - 2, x2)), max(2, min(h - 2, y2)), (way == 'top' or way == 'bottom') and 120 or 350) if not ok then return nil, info end sleep(150) end
  return true, info
end
local function again(e, o) local now = element_at({ pid = o.pid }, floor(e.centerPoint.x), floor(e.centerPoint.y)) return now and now.text == e.text and now or nil end      -- the same element, read once more
local function chord(k) key.down('LEFTCOMMAND') sleep(30) local _, why = key.press(k) sleep(30) key.up('LEFTCOMMAND') return why end
local function editing(o) for _ = 1, 10 do sleep(100) local list = fetch({ pid = o.pid }, {}) if list and search(list, { traits = 'IsEditing' }, {})[1] then return true end end return false end      -- the keyboard is there; some applications never say so
local function write(e, s, replace, o)
  local ok, info = tap(e) if not ok then return nil, info end editing(o) if replace then local why = chord('A') if why then return nil, why end sleep(100) key.press('BACKSPACE') sleep(100) end
  if s ~= '' then local why ok, why = key.input_text(s) if not ok then ok, why = sys.input_text(s) if why then return nil, why end end end
  info.text = s return true, info
end
function A.input_text(c, ui, ...) local n, v, s, o = select('#', ...), ... aim(c, v) s = wording(c, n, s) o = options(c, 3, o) local e, why = target(c, ui, v, o) if not e then return nil, why end return write(e, s, false, o) end
function A.set_text(c, ui, ...) local n, v, s, o = select('#', ...), ... aim(c, v) s = wording(c, n, s) o = options(c, 3, o) local e, why = target(c, ui, v, o) if not e then return nil, why end return write(e, s, true, o) end
function A.clear_text(c, ui, v, o) aim(c, v) o = options(c, 2, o) local e, why = target(c, ui, v, o) if not e then return nil, why end return write(e, '', true, o) end
function A.toggle(c, ui, v, o) aim(c, v) o = options(c, 2, o) local e, why = target(c, ui, v, o) if not e then return nil, why end if checked(e) == nil then e = again(e, o) or e end if checked(e) == nil then return nil, 'state unavailable' end
  local ok, info = tap(e) if not ok then return nil, info end info.checked = not checked(e) return true, info end
local function set_checked(e, on, o)
  if checked(e) == nil then e = again(e, o) or e end if checked(e) == nil then return nil, 'state unavailable' end if checked(e) == on then return true, { checked = on, changed = false } end
  local ok, info = tap(e) if not ok then return nil, info end sleep(400) local now = again(e, o) if now and checked(now) ~= nil and checked(now) ~= on then return nil, 'value unchanged' end info.checked = on return true, info
end
-- The wanted state is read like the yes and no of a selector; the original gives no argument error for it.
function A.set_checked(c, ui, v, on, o) aim(c, v) o = options(c, 3, o) local e, why = target(c, ui, v, o) if not e then return nil, why end local ok, yes = pcall(truth, on) return set_checked(e, ok and yes or false, o) end
-- A slider: from its knob to the wanted place. The knob does not reach the ends of the frame.
local function slide(e, to) if not e.width or e.width < 40 then return nil, 'target not adjustable' end local edge = min(e.width / 4, 14 * (screen.scale_factor() or 2)) local span, y = e.width - 2 * edge, e.y + e.height / 2
  return drag(e.x + edge + span * max(0, min(1, e.absoluteValue or 0)), y, e.x + edge + span * max(0, min(1, to)), y, 500) end
function A.set_value(c, ui, v, value, o)
  aim(c, v) if type(value) ~= 'string' and type(value) ~= 'number' and type(value) ~= 'boolean' then fail(c, 2, 'string, number or boolean value expected') end o = options(c, 3, o)
  local e, why = target(c, ui, v, o) if not e then return nil, why end if type(value) == 'boolean' then return set_checked(e, value, o) end
  if e.absoluteValue then local to = type(value) == 'string' and value:match('^%s*([%d%.]+)%s*%%') and tonumber(value:match('[%d%.]+')) / 100 or num(value) if not to then return nil, 'value not supported' end
    local before = e.value local ok, info = slide(e, to) if not ok then return nil, info end sleep(300) local now = again(e, o) if now and now.value == before and math.abs(to - e.absoluteValue) > 0.01 then return nil, 'value unchanged' end info.value = now and now.value return true, info end
  if role_of(e, 'text_field') then return write(e, tostring(value), true, o) end return nil, 'value not supported'
end
local function step(sign) return function(c, ui, v, o) aim(c, v) o = options(c, 2, o) local e, why = target(c, ui, v, o) if not e then return nil, why end local n = max(1, num(o.steps) or 1)
  if e.absoluteValue then return slide(e, e.absoluteValue + sign * 0.1 * n) end if not e.isAdjustable or not e.height then return nil, 'target not adjustable' end
  local p, row, ok, info = e.centerPoint, 34 * (screen.scale_factor() or 2) for _ = 1, floor(n) do ok, info = drag(p.x, p.y, p.x, p.y - sign * row, 250) if not ok then return nil, info end sleep(350) end return true, info end end      -- wheel: one row per step
A.increase, A.decrease = step(1), step(-1)

-- What SpringBoard says of itself (iOS/CompatSystem.c, moc_cs_springboard). On the home screen the focused application is SpringBoard. When SpringBoard gives no answer: the application in front as
-- the engine knows it, and `available` false.
local function springboard_state()
  local function home() local ok, p = pcall(app.pid_for_bid, 'com.apple.springboard') p = ok and whole(num(p) or 0) return p and p > 0 and p or 0 end
  local ok, pid = pcall(app.front_pid) pid = ok and whole(num(pid) or -1) or nil local t = ask('input_springboard', {}, true) local function n(k) return t and whole(num(t[k]) or -1) or -1 end
  local focused, frontmost = n('focused'), n('frontmost') if focused <= 0 then focused = pid and pid > 0 and pid or pid == 0 and home() or 0 end
  return { available = t ~= nil, focusedAppPID = focused, systemAlert = n('alert') == 1, systemAppFrontmost = frontmost == 1 or frontmost < 0 and pid == 0, topEventPidOverride = max(0, n('top')) }
end
-- One reading with the facts about it; elements without handles.
local function once(o, side)
  -- everything is read, whatever max_elements says: the numbers in sourceCounts are those of the whole reading in the original
  local tries = o.fallback_hit_test ~= false o.x, o.y = nil, nil local most = floor(num(o.max_elements) or 0) o.max_elements = nil
  local list, e, pid, facts = fetch(o, { tree = true, all = true, hits = tries, source = true }) if not list or #list == 0 then return no('cannot get app ui elements', e) end dressed(list, true)
  local tried, counts, short = 0, facts.sources, most > 0 and #list > most
  if not counts then counts = {} for _, v in ipairs(list) do counts[v.source] = (counts[v.source] or 0) + 1 end local function count(l) for _, v in ipairs(l) do if v.hitVerified then tried = tried + 1 end if v.children then count(v.children) end end end count(list) if tries then counts['hitTest.center'] = tried end end
  for i = #list, 1, -1 do if short and i > most then list[i] = nil else list[i].index, list[i].node_id = i - 1, 'n' .. i - 1 end end      -- children have a depth and a source, no index and no node_id
  local function deep(l, depth) for _, v in ipairs(l) do v.depth = depth if v.children then deep(v.children, depth + 1) end end end deep(list, 1) if wants(o, false) then retain_all(list, side) end
  return { format = 'ui_snapshot_once', version = 1, pid = whole(pid) or pid, elements = list, count = #list, complete = not short and not facts.partial, issues = short and { 'max_elements_reached' } or nil, enhanced = true, primaryHadElements = true,
    hitTest = o.hit_test == true, hitTestSpacing = (num(o.hit_test_spacing) or 40) + 0.0, hitTestTopLayerOnly = false, topLayerHitTestRan = o.hit_test == true, fallbackHitTest = tries and o.hit_test ~= true, includeHitState = o.include_hit_state == true, sourceCounts = counts }
end
-- ---------- observe ----------
-- observe(token | list of tokens | number | nil, function) -> observer. The host watches the notifications that applications post for accessibility (AXObserver; iOS/CompatElements.c) and keeps what
-- arrives; one task of the script takes it every STEP ms and calls the function, so the function runs between the lines of the script like any other task (while the script sleeps or waits).
-- Seen in the original (2026-12-25): the argument checks, the observer (a userdata), is_running() true, last_error() nil, add/remove -> true, 0, close() -> true (again: true), after close
-- is_running() false and add -> nil, 'AXObserverAddNotification failed: AXError -25203'. NOT seen (the function was only ever an empty one, then the original went away): what the function gets,
-- what the number after a token means, what expand gives. Ours: function(token, element, data, pid): the name of the notification (its number when it has no name), the element it is about
-- (a table as hit_test gives, without a handle; nil when the application named none), the text that came along (an announcement) and the process. The number after a token is taken as a pid
-- (none, 0: every application). expand(element) reads that element once more and gives it with a handle.
local TOKENS = { screen_changed = 1000, layout_changed = 1001, announcement = 1008, page_scrolled = 1009 }
local NAMES = {} for name, n in pairs(TOKENS) do NAMES[n] = name end for n in pairs(NAMES) do TOKENS[n] = n end                -- of the numbers 1000 was seen accepted and 0 refused; the other three are the numbers iOS gives those names
local OBSERVER, STEP = 'app.xxtouch.ui_element.observer', 50
local Watch, given, open_ones, pumping = {}, setmetatable({}, { __mode = 'k' }), {}, false         -- given: element an observer handed out -> its pid
local function watch(n, u) local w = type(u) == 'userdata' and getmetatable(u) and getmetatable(u).__name == OBSERVER and N.inside(u) if not w then error(fmt("bad argument #1 to '?' (%s expected, got %s)", OBSERVER, n < 1 and 'no value' or type(u)), 0) end return w end
local function token(n, v, x) if not TOKENS[v] then error("bad argument #2 to '?' (unknown notification token)", 0) end if n >= 3 and x ~= nil and type(x) ~= 'number' then error(fmt("bad argument #3 to '?' (number expected, got %s)", type(x)), 0) end if n >= 3 and math.type(x) == 'float' and x ~= x // 1 then error("bad argument #3 to '?' (number has no integer representation)", 0) end return TOKENS[v] end
local function shut(w) if w.id and not w.closed then ask('input_observe', { op = 'close', id = w.id }, true) end w.closed = true open_ones[w] = nil end
local WATCH = { __index = Watch, __name = OBSERVER, __gc = function(u) local w = N.inside(u) if w then w.dropped = true end end, __tostring = function(u) return fmt('ui_element.observer: %p', u) end }
-- A dropped observer is closed by the task on its next round: no host call inside a finaliser.
local function taken(w)
  local t = ask('input_observe', { op = 'take', id = w.id }, true) if not t or w.closed then return end
  if t.running == false then w.closed, w.error = true, 'ui_element.observer: the observer is gone' open_ones[w] = nil return end
  local list = json.decode(t.json or '[]', false) if type(list) ~= 'table' then return end
  for _, ev in ipairs(list) do
    if w.closed then break end
    local e = type(ev.element) == 'table' and ev.element or nil
    if e then
      for _, k in ipairs { 'x', 'y', 'width', 'height' } do local n = e[k] if type(n) == 'number' then e[k] = n + 0.0 end end
      local c = e.centerPoint if type(c) == 'table' and c.x and c.y then c.x, c.y = c.x + 0.0, c.y + 0.0 end
      for _, k in ipairs(HIT) do e[k] = nil end e.children = nil dress(e, true) given[e] = whole(ev.pid) or 0
    end
    local n = whole(ev.notification) or 0
    local ok, why = pcall(w.call, NAMES[n] or n ~= 0 and n or ev.data, e, n ~= 0 and ev.data or nil, whole(ev.pid) or 0)
    if not ok then w.error = tostring(why) end                                                 -- the script goes on; last_error() tells
  end
end
local function pump()
  if pumping then return true end
  local ok, id = pcall(thread.dispatch, function()
    while next(open_ones) do
      local now = {} for w in pairs(open_ones) do now[#now + 1] = w end
      for _, w in ipairs(now) do if open_ones[w] then if w.dropped then shut(w) else taken(w) end end end
      sleep(STEP)
    end
    pumping = false
  end)
  if not ok then return nil, tostring(id) end
  pumping = true pcall(thread.set_daemon, id, true) return true                                 -- the script ends without waiting for its observers
end
function Watch.is_running(...) local w = watch(select('#', ...), (...)) return w.id ~= nil and not w.closed end
function Watch.last_error(...) local w = watch(select('#', ...), (...)) return w.error end
local function change(op, fn) return function(...)
  local n, u, v, x = select('#', ...), ... local w = watch(n, u) local number = token(n, v, x)
  if w.closed or not w.id then return nil, fmt('%s failed: AXError -25203', fn) end
  local pid = x and whole(x) or 0 local key = number .. ':' .. pid
  if (op == 'add') == (w.added[key] == true) then return true, 0 end                           -- watched already, or never watched: true and 0 in the original too
  local t, why = ask('input_observe', { op = op, id = w.id, token = number, pid = pid }, true) if not t then return nil, why end
  local code = whole(t.code) or 0 if code ~= 0 then return nil, fmt('%s failed: AXError %d', fn, code) end
  w.added[key] = op == 'add' or nil return true, 0
end end
Watch.add, Watch.remove = change('add', 'AXObserverAddNotification'), change('remove', 'AXObserverRemoveNotification')
function Watch.close(...) local w = watch(select('#', ...), (...)) shut(w) return true end
local function observe(c, ...)
  local n, a, f = select('#', ...), ... local tokens = {}
  if a ~= nil and type(a) ~= 'table' and type(a) ~= 'number' and type(a) ~= 'string' then fail(c, 1, 'table expected, got ' .. type(a)) end
  if type(a) == 'string' then if not TOKENS[a] then fail(c, 1, 'unknown notification token') end tokens[#tokens + 1] = TOKENS[a] end
  if type(a) == 'table' then for _, v in ipairs(a) do if type(v) ~= 'string' or not TOKENS[v] then fail(c, 1, 'notification token array expected') end tokens[#tokens + 1] = TOKENS[v] end end
  if type(f) ~= 'function' then fail(c, 2, 'function expected, got ' .. plain(n, 2, f)) end
  if type(a) == 'number' then if not TOKENS[a] then fail(c, 1, 'unknown notification token') end tokens[#tokens + 1] = TOKENS[a] end
  local w = { call = f, added = {} } local u = N.object(WATCH, w)
  local t, why = ask('input_observe', { op = 'open' }, true)
  if not t or not whole(t.id) then w.error = why or 'ui_element.observe: the host gave no observer' return u end      -- an observer that is not running and says why; nothing is ever called
  w.id = whole(t.id)
  for _, number in ipairs(tokens) do
    local r, e = ask('input_observe', { op = 'add', id = w.id, token = number, pid = 0 }, true)
    if not r then w.error = e elseif (whole(r.code) or 0) ~= 0 then w.error = fmt('AXObserverAddNotification failed: AXError %d', whole(r.code)) else w.added[number .. ':0'] = true end
  end
  open_ones[w] = true local ok, e = pump() if not ok then w.error = e shut(w) end
  return u
end
-- expand(element an observer gave) -> the element as it is now, with a handle; nil, 'target not found' when nothing is there any more.
local function expand(c, ...)
  local e = ... if type(e) ~= 'table' or given[e] == nil then fail(c, 1, 'observer element table expected') end
  local p = e.centerPoint if type(p) ~= 'table' or not num(p.x) or not num(p.y) then return nil, 'target not found' end
  local now = element_at({ pid = given[e] > 0 and given[e] or nil, include_hit_state = true }, floor(p.x), floor(p.y))
  if not now or now.text ~= e.text or now.traits ~= e.traits then return nil, 'target not found' end
  return retain(now)
end

-- ---------- the two tables ----------
local B, U = S.builtin, S.elements
local Q, FN, LIST = { name = '?', place = true }, { name = 'fn', shift = 1, place = true }, { name = '__list_text_elements_for_service', place = true }
local PLAIN = { name = '?' }
local function own(fn) return { name = 'ui_element_builtin.' .. fn, side = B } end
-- One element at a place. habit: the module's hit_test gives a handle; the others only when the options ask for one.
local function given_out(c, o, e, habit) if wants(type(o) == 'table' and o or {}, habit) then return retain(e, c.side) end return e end
function B.list_text_elements(v) local c = own('list_text_elements') local list, e, why = listing(c, options(c, 1, v)) if not list then return no(e, why) end return list end
function U.list_text_elements(...) local n, v = select('#', ...), ... local list, e, why = listing(LIST, loose(1, n, v)) if not list then return no(e, why) end return list end
function B.__list_text_elements_for_service(v) local c = own('__list_text_elements_for_service') local list, e, why = listing(c, options(c, 1, v)) if not list then return no(e, why) end return list end
function B.__retain(t) if type(t) ~= 'table' then fail(own('__retain'), 1, 'element handle table expected') end return hold(t, B) end
function B.text_element_at_position(...) local c = own('text_element_at_position') local n, x, y, v = select('#', ...), ... x, y = numbers(c, n, x, y, true) local e, why, reason = element_at(options(c, 3, v), x, y) if e then return given_out(c, v, e, false) end return no(why, reason) end
function U.text_element_at_position(...) local n, x, y, v = select('#', ...), ... x, y = numbers(PLAIN, n, x, y) local e, why, reason = element_at(loose(3, n, v), x, y) if e then return given_out(PLAIN, v, e, false) end return no(why, reason) end
function B.hit_test(...) local c = own('hit_test') local n, x, y, v = select('#', ...), ... x, y = numbers(c, n, x, y, true) local e, why, reason = element_at(options(c, 3, v), x, y) if e then return given_out(c, v, e, false) end return no(why, reason) end
function U.hit_test(...) local n, x, y, v = select('#', ...), ... x, y = numbers(PLAIN, n, x, y) local e, why, reason = element_at(loose(3, n, v), x, y) if e then return given_out(PLAIN, v, e, true) end return no(why, reason) end
function B.snapshot(v) local c = own('snapshot') return snapshot(c, options(c, 1, v)) end
function U.snapshot(...) local n, v = select('#', ...), ... return snapshot(Q, loose(1, n, v)) end
function B.get_ui_snapshot_once(v) return once(options(own('get_ui_snapshot_once'), 1, v), B) end
function U.get_ui_snapshot_once(...) local n, v = select('#', ...), ... return once(loose(1, n, v)) end
for name, c in pairs { [B] = false, [U] = Q } do
  local function who(fn) return c or own(fn) end
  name.find = function(s, o) local w = who('find') selector(w, 1, s) return find(w, nil, s, options(w, 2, o)) end
  name.find_all = function(s, o) local w = who('find_all') selector(w, 1, s) return find_all(w, nil, s, options(w, 2, o)) end
  for fn, act in pairs(A) do name[fn] = function(...) return act(who(fn), nil, ...) end end
  name.springboard_state = function() return springboard_state() end
  name.get_auto_restart_call_count = function() return 0 end                                 -- the original counts how often it had to restart its helper process; there is none here
  name.stop_service = function() ask('input_elements_end', {}, true) return true end
  name.observe = function(...) return observe(c and { name = 'observe', place = true } or own('observe'), ...) end
  name.expand = function(...) return expand(c and { name = 'expand', place = true } or own('expand'), ...) end
end
function B.set_auto_restart_call_count_threshold(...) local n, v = select('#', ...), ... local c = own('set_auto_restart_call_count_threshold') if not tonumber(v) then fail(c, 1, 'number expected, got ' .. plain(n, 1, v)) end if not integer(v) then fail(c, 1, 'number has no integer representation') end end
function U.set_auto_restart_call_count_threshold(...) local n, v = select('#', ...), ... if not integer(v) then error(fmt("bad argument #1 to '?' (integer expected, got %s)", named(n, 1, v)), 0) end end
for _, fn in ipairs { 'release', 'release_handle' } do
  B[fn] = function(t) if type(t) ~= 'table' then fail(own('release_handle'), 1, 'element handle table expected') end return release(t, B) end
  U[fn] = function(...) local n, t = select('#', ...), ... if type(t) ~= 'table' then error(fmt("bad argument #1 to '?' (table expected, got %s)", named(n, 1, t)), 0) end return release(t, U) end
end
-- Methods of a snapshot: the same actions on what was read. Called without a snapshot they are the plain functions.
local function mine(ui) if type(ui) ~= 'table' or not owner[ui] then fail(FN, 0, 'snapshot table expected') end return ui end
function Shot.find(ui, s) if ui == nil then return U.find(s) end mine(ui) selector(FN, 1, s) return find(FN, ui, s) end
function Shot.find_all(ui, s) if ui == nil then return U.find_all(s) end mine(ui) selector(FN, 1, s) return find_all(FN, ui, s) end
for fn, act in pairs(A) do Shot[fn] = function(ui, ...) if ui == nil then return U[fn](...) end return act(FN, mine(ui), ...) end end

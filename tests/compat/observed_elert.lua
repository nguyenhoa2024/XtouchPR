-- ui_elerthelper and alerthelper: names and answers of the original 1.3.8-20261225 (module 0.1.0), asked on 2026-12-25 on an iPhone 6s, iOS 15.8.5, not jailbroken, with the helper
-- disabled and no rules. enable() and a running service were never tried there: the rule matching below is tested against the public description of alerthelper's rules, not against
-- the original's answers.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local a = require('ui_elerthelper')

-- names (observed: 15 keys, no metatable, no new global)
local names = {} for k, v in pairs(a) do names[#names + 1] = k .. ':' .. type(v) end table.sort(names)
eq(table.concat(names, ' '), '_RULES_PATH:string _SERVICE_PATH:string _VERSION:string clearRules:function disable:function enable:function eq:function equalPattern:function getRules:function isEnabled:function plain:function plainPattern:function reload:function setRules:function stop:function', 'names')
eq(a._VERSION, '0.1.0') eq(a._RULES_PATH, XXT_HOME_PATH .. '/caches/ui-elerthelper.rules') eq(a._SERVICE_PATH, XXT_HOME_PATH .. '/bin/ui-elerthelper-service.lua')
eq(getmetatable(a), nil) eq(rawget(_G, 'ui_elerthelper'), nil) eq(a.eq, a.equalPattern) eq(a.plain, a.plainPattern) eq(require('ui_elerthelper'), a)

-- patterns (observed): plain gives the text and the number of escapes, eq one result; anything is made a text
local function two(...) return select('#', ...), ... end
for _, f in ipairs { a.plain, a.plainPattern } do
  local n, s, c = two(f()) eq(n, 2) eq(s, '') eq(c, 0) n, s, c = two(f(nil)) eq(s, '') eq(c, 0)
  s, c = f(1) eq(s, '1') eq(c, 0) s, c = f(1.5) eq(s, '1%.5') eq(c, 1) s, c = f(true) eq(s, 'true') eq(c, 0)
  s, c = f('a.b(c)%[x]*+-?^$ \0z') eq(s, 'a%.b%(c%)%%%[x%]%*%+%-%?%^%$ \0z') eq(c, 12) s, c = f('a.', 'b.') eq(s, 'a%.') eq(c, 1)
  s, c = f('Cho phép “A” gửi thông báo?') eq(s, 'Cho phép “A” gửi thông báo%?') eq(c, 1) s = f({}) eq(s:match('^table: ') ~= nil, true)
end
for _, f in ipairs { a.eq, a.equalPattern } do
  local n, s = two(f()) eq(n, 1) eq(s, '^$') eq(f(nil), '^$') eq(f(1), '^1$') eq(f(1.5), '^1%.5$') eq(f(true), '^true$') eq(f(''), '^$') eq(f('a.', 'b.'), '^a%.$')
  eq(f('a.b(c)%[x]*+-?^$'), '^a%.b%(c%)%%%[x%]%*%+%-%?%^%$$')
end

-- disabled, no rules (observed)
eq(a.isEnabled(), false) eq(a.isEnabled(1), false) eq(select('#', a.getRules()), 1) eq(a.getRules(), nil) eq(a.getRules(1), nil) eq(lfs.attributes(a._RULES_PATH, 'mode'), nil)
for _, v in ipairs { 1, 'x', true } do err(("bad argument #1 to 'setRules' (table expected, got %s)"):format(type(v)), a.setRules, v) end
err("bad argument #1 to 'setRules' (table expected, got nil)", a.setRules)
err("bad argument #1 to 'disable' (table expected, got number)", a.disable, 1)
eq(a.disable(), true) eq(a.disable({}), true) eq(a.stop(), true) eq(a.stop(1), true) eq(a.stop('x'), true) eq(a.stop({}), true) eq(a.reload(1), true) eq(a.reload('x'), true) eq(a.reload(true), true)
eq(a.clearRules(), nil) eq(a.clearRules(1), nil) eq(a.isEnabled(), false)
-- enable(wrong value) is setRules' error with the place in the module before it (observed: "<module file>:231: bad argument #1 to 'setRules' (table expected, got number)")
for _, v in ipairs { 1, 'x', true } do local ok, e = pcall(a.enable, v) eq(ok, false) eq(e:match("bad argument #1 to 'setRules' %(table expected, got (%a+)%)$"), type(v)) eq(a.isEnabled(), false) eq(a.getRules(), nil) end

-- setRules stores what it gets and answers the rules before; getRules reads a new table each time (observed)
local NEVER = '^cb_elert_never_7f3a91$'
local r1 = { { name = 'cb never', conditions = { processName = a.eq('cb_never_proc'), title = NEVER, buttons = { 'cb_a', 'cb_b' } }, actions = { clickButton = 'cb_a', log = true }, wait = 100 } }
eq(a.setRules({}), nil) eq(lfs.attributes(a._RULES_PATH, 'mode'), 'file') eq(next(a.getRules()), nil) eq(a.isEnabled(), false)
eq(next(a.setRules({ 1 })), nil) eq(a.getRules()[1], 1) eq(a.setRules({ 'x' })[1], 1) eq(a.setRules({ k = 'v' })[1], 'x') eq(a.getRules().k, 'v') eq(a.setRules(r1, 'extra', 5).k, 'v')
local g, g2 = a.getRules(), a.getRules() eq(g == r1, false) eq(g == g2, false) eq(g[1] == g2[1], false)
eq(g[1].name, 'cb never') eq(g[1].wait, 100) eq(math.type(g[1].wait), 'integer') eq(g[1].conditions.processName, '^cb_never_proc$') eq(g[1].conditions.buttons[2], 'cb_b') eq(g[1].actions.log, true)
r1[1].name = 'changed' eq(a.getRules()[1].name, 'cb never') g[1].name = 'changed' eq(a.getRules()[1].name, 'cb never')
a.setRules({ { actions = { log = function(i) return 'called ' .. tostring(i) end } } }) eq(type(a.getRules()[1].actions.log), 'function') eq(a.getRules()[1].actions.log(7), 'called 7')
a.setRules({ [1] = { wait = 1.5, continue = true, deep = { a = { b = { c = { 1, 2, 3 } } } }, [5] = 'five' }, [3] = 'hole', x = 1 / 0 })
g = a.getRules() eq(g[1].wait, 1.5) eq(math.type(g[1].wait), 'float') eq(g[1].continue, true) eq(g[1].deep.a.b.c[3], 3) eq(g[1][5], 'five') eq(g[3], 'hole') eq(g.x, 1 / 0)
local cyc = {} cyc.self = cyc a.setRules({ cyc }) eq(a.getRules()[1].self:match('^table: ') ~= nil, true)
a.setRules({ { name = 'a"b\'c\n\\d\0e\255' } }) eq(a.getRules()[1].name, 'a"b\'c\n\\d\0e\255')
a.setRules({ { ud = io.stdout, [true] = 2, [1.5] = 3 } }) g = a.getRules() eq(g[1].ud:match('^file ') ~= nil, true) eq(g[1][true], 2) eq(g[1][1.5], 3)
a.setRules(setmetatable({ { name = 'm' } }, { __index = { extra = 1 }, __len = function() return 7 end })) g = a.getRules() eq(g[1].name, 'm') eq(g.extra, nil) eq(getmetatable(g), nil)
eq(a.clearRules()[1].name, 'm') eq(a.getRules(), nil) eq(lfs.attributes(a._RULES_PATH, 'mode'), nil) eq(a.clearRules(), nil)

-- Rules against an alert, as the public description of alerthelper says (not observed on the original): synthetic elements.
local sv = require('ui_elerthelper.service')
local function el(text, ...) return { text = text, traitsDescription = { ... }, bundleId = 'com.apple.springboard', centerPoint = { x = 1.0, y = 1.0 } } end
local tree = { el('“Maps” Would Like to Send You Notifications', 'StaticText'), { text = '', traitsDescription = {}, children = { el('Notifications may include alerts.', 'StaticText'), el('Second line', 'StaticText') } },
  el('Don’t Allow', 'Button'), el('Allow', 'Button'), { text = 'Hidden', traitsDescription = { 'Button' }, isVisible = false }, { text = 'Covered', traitsDescription = { 'Button' }, hitVerified = true, canHit = false }, el('', 'Button'), el('Password', 'TextEntry') }
local info, hold = sv.describe(tree)
eq(info.title, '“Maps” Would Like to Send You Notifications') eq(info.message, 'Notifications may include alerts.\nSecond line') eq(#info.buttons, 2) eq(info.buttons[1], 'Don’t Allow') eq(info.buttons[2], 'Allow')
eq(#info.textFields, 1) eq(info.textFields[1], 'Password') eq(info.bundleIdentifier, 'com.apple.springboard') eq(info.processName, 'SpringBoard') eq(hold.buttons[2].text, 'Allow') eq(hold.textFields[1].text, 'Password')
local function m(c) return sv.rule_matches({ conditions = c }, info) end
eq(m(nil), true) eq(m({}), true) eq(m({ title = 'Would Like' }), true) eq(m({ title = 'Send.-Notif' }), true) eq(m({ title = '^Would' }), false) eq(m({ title = a.eq('Maps') }), false) eq(m({ title = a.plain('“Maps”') }), true)
eq(m({ message = 'alerts%.' }), true) eq(m({ message = 'alerts%.$' }), false) eq(m({ processName = a.eq('SpringBoard') }), true) eq(m({ processName = 'backboardd' }), false) eq(m({ bundleIdentifier = 'springboard' }), true)
eq(m({ buttons = 'Allow' }), true) eq(m({ buttons = a.eq('Allow') }), true) eq(m({ buttons = 'OK' }), false) eq(m({ buttons = { 'Don', 'Allow' } }), true) eq(m({ buttons = { 'Allow', 'Don' } }), false) eq(m({ buttons = { 'Allow' } }), false)
eq(m({ textFields = 'Pass' }), true) eq(m({ textFields = { 'Pass' } }), true) eq(m({ textFields = {} }), false) eq(m({ title = 'Would', message = 'nothing' }), false) eq(m({ title = '%' }), false) eq(m({ title = 5 }), false)
eq(m({ className = 'SFDialogController' }), false) eq(m({ parentClassName = 'x' }), false) eq(m({ source = 'x' }), false) eq(m({ cancelButton = 'Don' }), false) eq(m({ preferredButton = 'Allow' }), false)      -- not known to this reader
eq(sv.rule_matches('x', info), false) eq(sv.rule_matches({ conditions = 'x' }, info), false)
local rules = { { name = 'other', conditions = { title = 'Location' } }, { name = 'log', conditions = { title = 'Notifications' }, actions = { log = true }, continue = true }, { name = 'deny', conditions = { buttons = 'Allow' }, actions = { clickButton = 'Don’t Allow' } }, { name = 'late', actions = { clickButton = 2 } } }
local hit = sv.matching(rules, info) eq(#hit, 2) eq(hit[1].index, 2) eq(hit[2].rule.name, 'deny') rules[2].continue = nil eq(#sv.matching(rules, info), 1) eq(#sv.matching(nil, info), 0) eq(#sv.matching({}, info), 0)
local function kinds(actions) local o = {} for _, s in ipairs(sv.plan({ actions = actions }, info)) do o[#o + 1] = s.kind .. ':' .. tostring(s.index or s.what or s.with) .. (s.text and '=' .. s.text or '') end return table.concat(o, ' ') end
eq(kinds(nil), '') eq(kinds({ clickButton = 'Allow' }), 'click:2') eq(kinds({ clickButton = 1 }), 'click:1') eq(kinds({ clickButton = 3 }), '') eq(kinds({ clickButton = 'Allo' }), '') eq(kinds({ clickButton = 'All.w' }), '')
eq(kinds({ log = true, clickPreferred = true, clickCancel = true, clickButton = 'Allow', textFields = 'secret' }), 'text:1=secret click:2 unknown:clickCancel unknown:clickPreferred log:true')
eq(kinds({ textFields = { 'one', 'two' } }), 'text:1=one') eq(kinds({ textFields = { Password = 'pw', Other = 'x' } }), 'text:1=pw') eq(kinds({ textFields = { ['Pass.*'] = 'pw' } }), '')

-- alerthelper (0.8.4, observed): six names; the patterns take texts only
local old = require('alerthelper') names = {} for k, v in pairs(old) do names[#names + 1] = k .. ':' .. type(v) end table.sort(names)
eq(table.concat(names, ' '), '_VERSION:string clearRules:function equalPattern:function getRules:function plainPattern:function setRules:function') eq(old._VERSION, '0.8.4') eq(old.getRules(), nil) eq(old.getRules(1), nil)
eq(select('#', old.plainPattern('a.')), 1) eq(old.plainPattern('a.b(c)%[x]*+-?^$ \0z'), 'a%.b%(c%)%%%[x%]%*%+%-%?%^%$ \0z') eq(old.plainPattern(''), '') eq(old.plainPattern('a.', 'b.'), 'a%.') eq(old.equalPattern('a.b(c)%[x]*+-?^$'), '^a%.b%(c%)%%%[x%]%*%+%-%?%^%$$') eq(old.equalPattern(''), '^$')
for _, f in ipairs { old.plainPattern, old.equalPattern } do for _, c in ipairs { { nil, "attempt to index a nil value (local 'str')" }, { 1, "attempt to index a number value (local 'str')" }, { true, "attempt to index a boolean value (local 'str')" }, { {}, "attempt to call a nil value (method 'gsub')" } } do
  local ok, e = pcall(f, c[1]) eq(ok, false) eq(e:sub(-#c[2]), c[2]) end end
-- enable() where no alert can be seen (this test host): no success is claimed, nothing stays enabled. On a phone: tests/device.
local ok, why = a.enable() if ok then eq(a.isEnabled(), true) eq(a.disable(), true) else eq(ok, false) eq(type(why), 'string') end eq(a.isEnabled(), false) eq(a.getRules(), nil)
print('observed_elert ok')

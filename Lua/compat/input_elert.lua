-- ui_elerthelper: rules that answer alerts of the system, read and pressed through ui_element. Names, results and argument errors as the original (1.3.8-20261225, module 0.1.0) gave them on
-- 2026-12-25 with the helper disabled; the shape of a rule is the public one of `alerthelper` (docs/ORIGINAL-20261225.md). What the original's service does with a rule was NOT observed
-- (nothing was enabled on the owner's phone): matching and actions below follow that public description, and a condition this reader cannot know (class names, source, cancel and
-- preferred button) never matches.
local P, N, S = ...
local error, ipairs, load, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, ipairs, load, next, pairs, pcall, select, setmetatable, tonumber, tostring, type
local fmt, find, dump, mtype, concat = string.format, string.find, string.dump, math.type, table.concat
local HOME = XXT_HOME_PATH or '/var/mobile/Media/1ferver'
local M = { _VERSION = '0.1.0', _RULES_PATH = HOME .. '/caches/ui-elerthelper.rules', _SERVICE_PATH = HOME .. '/bin/ui-elerthelper-service.lua' }
local MARK = HOME .. '/caches/ui-elerthelper.enabled'                     -- exists while the helper is enabled; the service ends when it is gone

-- ---------- patterns ----------
function M.plainPattern(s) if s == nil then s = '' end return tostring(s):gsub('[%^%$%(%)%%%.%[%]%*%+%-%?]', '%%%0') end      -- two results (text, number of escapes), as observed
function M.equalPattern(s) return '^' .. (M.plainPattern(s)) .. '$' end
M.plain, M.eq = M.plainPattern, M.equalPattern

-- ---------- the rules file: a Lua table as text; functions as compiled code, what cannot be written as its tostring() (observed: a cycle and a file handle came back as such texts) ----------
local function number(v) if mtype(v) == 'integer' then return fmt('%d', v) end if v ~= v then return '(0/0)' end if v == 1 / 0 then return '(1/0)' end if v == -1 / 0 then return '(-1/0)' end
  local s = fmt('%.17g', v) if not s:find('[%.eEn]') then s = s .. '.0' end return s end
local function write(v, out, open, depth)
  local t = type(v)
  if t == 'string' then out[#out + 1] = fmt('%q', v):gsub('\\\n', '\\n') elseif t == 'number' then out[#out + 1] = number(v) elseif t == 'boolean' then out[#out + 1] = tostring(v)
  elseif t == 'function' then local ok, code = pcall(dump, v) out[#out + 1] = ok and 'load(' .. fmt('%q', code):gsub('\\\n', '\\n') .. ')' or fmt('%q', tostring(v))
  elseif t == 'table' and not open[v] and depth < 100 then
    open[v] = true out[#out + 1] = '{\n' local pad = ('\t'):rep(depth + 1)
    for k, x in next, v do
      local kt = type(k) out[#out + 1] = pad .. '[' if kt == 'string' or kt == 'number' or kt == 'boolean' then write(k, out, open, depth + 1) else out[#out + 1] = fmt('%q', tostring(k)) end
      out[#out + 1] = '] = ' write(x, out, open, depth + 1) out[#out + 1] = ',\n'
    end
    out[#out + 1] = ('\t'):rep(depth) .. '}' open[v] = nil
  else out[#out + 1] = fmt('%q', tostring(v)) end
end
local function read_file(p) local f = io.open(p, 'rb') if not f then return nil end local s = f:read('a') f:close() return s end
local function write_file(p, s)
  lfs.mkdir(p:match('^(.*)/[^/]*$')) local f, e = io.open(p .. '.new', 'wb') if not f then return nil, e end f:write(s) f:close()
  local ok, why = os.rename(p .. '.new', p) if not ok then os.remove(p .. '.new') return nil, why end return true
end
local function stored() local s = read_file(M._RULES_PATH) if not s then return nil end local f = load(s, '=ui-elerthelper.rules', 't', { load = load }) if not f then return nil end
  local ok, t = pcall(f) if ok and type(t) == 'table' then return t end return nil end
local function table_arg(v, fn, level) if type(v) ~= 'table' then error(fmt("bad argument #1 to '%s' (table expected, got %s)", fn, type(v)), level) end end

function M.getRules() return stored() end
-- (rules) -> the rules before, or nil. The table is stored as it is: nothing in it is checked (observed).
function M.setRules(rules)
  table_arg(rules, 'setRules', 3) local before, out = stored(), { '-- ui_elerthelper rules\nreturn ' } write(rules, out, {}, 0) out[#out + 1] = '\n'
  local ok, e = write_file(M._RULES_PATH, concat(out)) if not ok then error('ui_elerthelper: ' .. tostring(e), 2) end return before
end
function M.clearRules() local before = stored() os.remove(M._RULES_PATH) return before end

-- ---------- what an alert says, from the elements on the screen ----------
local function has(e, trait) for _, t in ipairs(e.traitsDescription or {}) do if t == trait then return true end end return false end
local function flat(list, out) for _, e in ipairs(list) do out[#out + 1] = e if type(e.children) == 'table' then flat(e.children, out) end end return out end
local function shown(e) if e.hitVerified then return e.canHit ~= false end return e.isVisible ~= false end
-- elements (as ui_element gives them, children included) -> { title, message, buttons = { titles }, textFields = { placeholders }, bundleIdentifier, processName } and the elements behind them.
-- The first text is the title, the texts after it the message (lines). Elements that are covered or hidden are left out.
local function describe(elements)
  local info, hold, texts = { buttons = {}, textFields = {} }, { buttons = {}, textFields = {} }, {}
  for _, e in ipairs(flat(elements or {}, {})) do if shown(e) then
    local label = type(e.text) == 'string' and e.text or ''
    if e.hasTextEntry == true or has(e, 'TextEntry') or has(e, 'SearchField') then info.textFields[#info.textFields + 1] = label hold.textFields[#hold.textFields + 1] = e
    elseif has(e, 'Button') then if label ~= '' then info.buttons[#info.buttons + 1] = label hold.buttons[#hold.buttons + 1] = e end
    elseif has(e, 'StaticText') or has(e, 'Header') then if label ~= '' then texts[#texts + 1] = label end end
    if not info.bundleIdentifier and type(e.bundleId) == 'string' then info.bundleIdentifier = e.bundleId end
  end end
  info.title = texts[1] or '' info.message = concat(texts, '\n', 2)
  if info.bundleIdentifier == 'com.apple.springboard' then info.processName = 'SpringBoard' end
  return info, hold
end

-- ---------- rules against an alert ----------
local ORDER = { 'bundleIdentifier', 'processName', 'parentClassName', 'className', 'source', 'title', 'message', 'cancelButton', 'preferredButton' }
local function contains(value, pattern) if type(value) ~= 'string' then return false end if type(pattern) == 'number' then pattern = tostring(pattern) end if type(pattern) ~= 'string' then return false end
  local ok, at = pcall(find, value, pattern) return ok and at ~= nil end                                    -- a pattern that is no pattern matches nothing
local function list_matches(have, want)
  if want == nil then return true end
  if type(want) ~= 'table' then for _, v in ipairs(have) do if contains(v, want) then return true end end return false end      -- one text: any of them
  if #want ~= #have then return false end for i, p in ipairs(want) do if not contains(have[i], p) then return false end end return true
end
local function rule_matches(rule, info)
  if type(rule) ~= 'table' then return false end local c = rule.conditions if c == nil then return true end if type(c) ~= 'table' then return false end
  for _, k in ipairs(ORDER) do if c[k] ~= nil and not contains(info[k], c[k]) then return false end end
  return list_matches(info.buttons, c.buttons) and list_matches(info.textFields, c.textFields)
end
-- (rules, info) -> the rules that apply, in order: the first one, and those after it for as long as each says `continue = true`.
local function matching(rules, info)
  local out = {} if type(rules) ~= 'table' then return out end
  for i, rule in ipairs(rules) do if rule_matches(rule, info) then out[#out + 1] = { index = i, rule = rule } if rule.continue ~= true then break end end end
  return out
end
local function index_of(list, title) if mtype(title) == 'integer' then return list[title] and title or nil end if type(title) == 'number' then return nil end for i, v in ipairs(list) do if v == title then return i end end return nil end
-- What a rule asks for, in the order textFields, clickButton, clickCancel, clickPreferred, log: { { kind = 'text', index, text } | { kind = 'click', index } | { kind = 'log', with } }.
-- Titles and placeholders are literal. clickCancel and clickPreferred need to know which button that is: not known here, so they give { kind = 'unknown', what }.
local function plan(rule, info)
  local a, out = rule.actions, {} if type(a) ~= 'table' then return out end
  local tf = a.textFields
  if type(tf) == 'string' or type(tf) == 'number' then if info.textFields[1] then out[#out + 1] = { kind = 'text', index = 1, text = tostring(tf) } end
  elseif type(tf) == 'table' then
    for i, v in ipairs(tf) do if info.textFields[i] then out[#out + 1] = { kind = 'text', index = i, text = tostring(v) } end end
    for k, v in pairs(tf) do if type(k) == 'string' then local i = index_of(info.textFields, k) if i then out[#out + 1] = { kind = 'text', index = i, text = tostring(v) } end end end
  end
  if a.clickButton ~= nil then local i = index_of(info.buttons, a.clickButton) if i then out[#out + 1] = { kind = 'click', index = i } end end
  if a.clickCancel == true then out[#out + 1] = { kind = 'unknown', what = 'clickCancel' } end if a.clickPreferred == true then out[#out + 1] = { kind = 'unknown', what = 'clickPreferred' } end
  if a.log then out[#out + 1] = { kind = 'log', with = a.log } end
  return out
end

-- ---------- the service: an engine of its own (launch_start_lua_daemon), alive while the mark is there ----------
local SERVICE = "-- Written by ui_elerthelper.enable(): answers alerts of the system by the rules of ui_elerthelper.setRules().\nreturn require('ui_elerthelper.service').run()\n"
local function exists(p) return lfs.attributes(p, 'mode') ~= nil end
local function say(text) pcall(print, '[ui_elerthelper] ' .. text) end
local function alert_up() local _ = sys.dismiss_alerts local f = package.loaded['moc.alert_shown'] if not f then return nil end local ok, v = pcall(f) if ok then return v end return nil end
local function look()
  local pid = select(2, pcall(app.pid_for_bid, 'com.apple.springboard')) if not tonumber(pid) or tonumber(pid) <= 0 then return nil, 'SpringBoard not found' end
  local list, e = S.elements.list_text_elements { pid = pid, max_level = 4, include_hit_state = true, fallback_hit_test = true } if not list then return nil, e end      -- not a snapshot: that has the status bar and the windows behind the alert too
  local info, hold = describe(list) info.bundleIdentifier, info.processName = info.bundleIdentifier or 'com.apple.springboard', 'SpringBoard' return info, hold
end
local function carry_out(entry, info, hold)
  local rule, done = entry.rule, 0 if tonumber(rule.wait) and tonumber(rule.wait) > 0 then sys.msleep(tonumber(rule.wait)) end
  for _, step in ipairs(plan(rule, info)) do
    if step.kind == 'text' then local ok, why = S.elements.set_text(hold.textFields[step.index], step.text) if ok then done = done + 1 else say('text field ' .. step.index .. ': ' .. tostring(why)) end sys.msleep(200)
    elseif step.kind == 'click' then local ok, why = S.elements.click(hold.buttons[step.index]) if ok then done = done + 1 else say('button "' .. info.buttons[step.index] .. '": ' .. tostring(why)) end
    elseif step.kind == 'unknown' then say(step.what .. ': this helper cannot tell which button that is; name it with clickButton')
    elseif type(step.with) == 'function' then local ok, why = pcall(step.with, info) if not ok then say('log: ' .. tostring(why)) end
    else say(fmt('rule %s matched: title %q, message %q, buttons %s', tostring(rule.name or entry.index), info.title, info.message, concat(info.buttons, ' | '))) end
  end
  return done
end
local function signature(info) return concat({ info.title, info.message, concat(info.buttons, '\1'), concat(info.textFields, '\1') }, '\2') end
local function run()
  local rules, stamp, seen, again
  say('service started')
  while exists(MARK) do
    local now = lfs.attributes(M._RULES_PATH, 'modification') if now ~= stamp or (now == nil and rules) then stamp, rules = now, stored() end
    local up = alert_up()
    if up and rules and next(rules) ~= nil then
      local info, hold = look()
      if info then local sig = signature(info) if sig ~= seen or (again and sys.mtime() >= again) then
        if sig ~= seen and #matching(rules, info) > 0 then sys.msleep(500) info, hold = look() end      -- iOS ignores a touch while the alert is still opening (lost 0.15 s after it is first seen, taken from 0.3 s on)
        if info and signature(info) == sig then
          local acted = 0 for _, entry in ipairs(matching(rules, info)) do acted = acted + carry_out(entry, info, hold) end
          seen, again = sig, acted > 0 and sys.mtime() + 2000 or nil if acted > 0 then sys.msleep(400) end      -- nothing pressed: not handled again while it stays; pressed: a closing alert is still seen for a moment, only one that stays 2 s is pressed again
        end
      end end
    elseif not up then seen, again = nil, nil end
    sys.msleep(up == nil and 2000 or 500)
  end
  say('service ended: disabled')
end
local function start()
  local ok, e = write_file(M._SERVICE_PATH, SERVICE) if not ok then return false, 'ui_elerthelper: ' .. tostring(e) end
  if type(launch_start_lua_daemon) ~= 'function' then return false, 'ui_elerthelper: no background engine here' end
  local done, why = launch_start_lua_daemon(M._SERVICE_PATH) if not done then return false, tostring(why) end return true
end
local function halt() if type(launch_stop_lua_daemon) == 'function' then pcall(launch_stop_lua_daemon, M._SERVICE_PATH) end end

function M.isEnabled() return exists(MARK) end
-- ([rules]) -> true | false, reason. With a table: setRules(rules) first (observed: a wrong value is setRules' argument error). The answers of a successful start were not observed.
function M.enable(rules)
  if rules ~= nil then local ok, e = pcall(M.setRules, rules) if not ok then error(e, 2) end end
  if alert_up() == nil then return false, 'ui_elerthelper: the system does not tell whether an alert is shown' end
  local ok, e = write_file(MARK, 'enabled\n') if not ok then return false, 'ui_elerthelper: ' .. tostring(e) end
  halt() local started, why = start() if not started then os.remove(MARK) return false, why end return true
end
function M.disable(options) if options ~= nil then table_arg(options, 'disable', 3) end os.remove(MARK) halt() return true end      -- true also when it was disabled (observed)
function M.stop() halt() return true end                                                                               -- any argument (observed); the helper stays enabled
function M.reload() if not exists(MARK) then return true end halt() local ok, why = start() if not ok then return false, why end return true end      -- the service reads a changed rules file by itself

S.elert = M
S.elert_service = { run = run, describe = describe, matching = matching, plan = plan, rule_matches = rule_matches }

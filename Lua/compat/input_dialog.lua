-- Builder dialogs and alerts that do not wait, of input.lua: loaded by the first dialog() or async_alert.new().
local P, N, S = ...
local error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type
local fmt, floor, ceil, max, min = string.format, math.floor, math.ceil, math.max, math.min
local bad, cbad, got, plain, finite, num, text, ask, sleep = S.bad, S.cbad, S.got, S.plain, S.finite, S.num, S.text, S.ask, S.sleep

do
  local D = {} P.shared[D] = true
  D.__index = D
  local function valued(it) return it.default ~= nil end
  -- Second result of the add_ functions: the item, whose fields can be read and changed until the dialog is shown. Radio, checkbox and range have a third one, their heading.
  local I = {} I.__index = I local fits
  local CELL = { label = 'StaticText', group = 'Group', input = 'TextField', switch = 'Switch', picker = 'Option', radio = 'Radio', checkbox = 'Checkbox', range = 'Slider', image = 'StaticImage', datetime = 'DateTime', button = 'Button' }
  local HEADED = { radio = true, checkbox = true, range = true }
  -- Names of settings are written with "_", the fields of an item in one word (max_length, maxLength); an item is asked by either.
  local function joined(k) return (k:gsub('_(%l)', string.upper)) end
  local FORM = { 'alignment', 'maxLength', 'validationRegex', 'clearButtonMode', 'footerText', 'selectable', 'showValue', 'maxCount', 'numPerLine', 'minuteInterval' }      -- fields of an item the form draws by
  local KEYBOARDS = {} for k in ('Default Alphabet ASCIICapable NumbersAndPunctuation URL NumberPad PhonePad NamePhonePad EmailAddress DecimalPad'):gmatch('%a+') do KEYBOARDS[k] = true end
  local CLEAR = { Never = true, WhileEditing = true, UnlessEditing = true, Always = true } local SIDES = { Left = true, Center = true, Right = true, Natural = true, Justified = true }
  local FIELD = { key = 'title', default = 'default', placeholder = 'placeholder', keyboard = 'keyboard', min = 'min', max = 'max', step = 'step', mode = 'mode', format = 'format' }
  local function add(self, it)
    self._items[#self._items + 1] = it local item = setmetatable({ _cell = it, _dialog = self }, I)
    if HEADED[it.type] then it.head = true return self, item, setmetatable({ _cell = it, _dialog = self, _head = true }, I) end return self, item
  end
  local function field_of(fn, n, k) if type(k) ~= 'string' and type(k) ~= 'number' then error(fmt("bad argument #1(key) to ':%s' (string expected, got %s)", fn, got(n, 1, k)), 3) end return tostring(k) end
  function I:get(...)
    local n, k = select('#', ...), ... k = joined(field_of('get', n, k)) local it = self._cell local own = self._head and it.head_own or not self._head and it.own or nil
    if own and own[k] ~= nil then return own[k] end if k == 'cell' then return self._head and 'StaticText' or it.multiline and 'Textarea' or CELL[it.type] end
    if k == 'label' then if own and own.no_label then return nil end if self._head then return it.heading or it.title end return it.text or it.shown or it.title end
    if self._head then return nil end
    if k == 'options' and it.options then local o = {} for i, x in ipairs(it.options) do o[i] = { title = x, value = x, shortTitle = it.type ~= 'checkbox' and x or nil } end return o end
    if k == 'isSecure' then return it.secure end if k == 'default' and type(it.default) == 'table' then return { table.unpack(it.default) } end return FIELD[k] and it[FIELD[k]]
  end
  -- true; false and the reason for a default value the item cannot have.
  function I:set(...)
    local n, k, v = select('#', ...), ... k = joined(field_of('set', n, k)) local it, d = self._cell, self._dialog
    if self._head then it.head_own = it.head_own or {} if k == 'label' then it.heading = v ~= nil and tostring(v) or '' it.head_own.no_label = v == nil else it.head_own[k] = v end return true end
    it.own = it.own or {}
    if k == 'label' then it.own.no_label = v == nil if v == nil then it.no_title = it.type == 'input' or nil end v = v ~= nil and tostring(v) or '' if it.text then it.text = v else it.shown = v end return true end
    if k == 'default' and valued(it) then if v ~= nil and not fits(it, v) then return false, 'Invalid default value' end if v ~= nil then it.default = v end return true end
    if k == 'key' and valued(it) and type(v) == 'string' and v ~= '' then if d then d._fields[it.title], d._fields[v] = nil, true end it.shown = it.shown or it.title it.title = v return true end
    if k == 'options' and it.options and type(v) == 'table' then
      local o = {} for _, x in ipairs(v) do if type(x) == 'table' then x = x.value or x.title end if x ~= nil then o[#o + 1] = tostring(x) end end if #o > 0 then it.options = o end return true
    end
    if FIELD[k] and k ~= 'key' and it[FIELD[k]] ~= nil and type(v) == type(it[FIELD[k]]) then it[FIELD[k]] = v else it.own[k] = v end return true
  end
  -- The place it had among the cells, headings counted; nil when it is in no dialog.
  function I:remove_from_dialog()
    local d, it = self._dialog, self._cell if not d then return nil end self._dialog = nil if self._head and not it.head then return nil end local at = 0
    for i, x in ipairs(d._items) do
      if x.head then at = at + 1 if x == it and self._head then x.head = nil return at end end at = at + 1
      if x == it then table.remove(d._items, i) if valued(it) then d._fields[it.title] = nil end return at end
    end
    return nil
  end
  -- The original refuses every dialog here. Ours puts the item back, at `at` or at the end.
  function I:insert_to_dialog(d, at)
    local it = self._cell if getmetatable(d) ~= D or self._head or self._dialog or valued(it) and d._fields[it.title] then error('bad argument #1(dialog) to :insert_to_dialog , not a dialog', 2) end
    if valued(it) then d._fields[it.title] = true end at = num(at) table.insert(d._items, at and max(1, min(#d._items + 1, floor(at))) or #d._items + 1, it) self._dialog = d return true
  end
  local function field(self, n, label, fn)                                                   -- label of an item with a value: the key of its value, used once
    label = type(label) == 'string' and label or type(label) == 'number' and tostring(label) or bad(2, '1(label)', fn, 'string', got(n, 1, label))
    if self._fields[label] then error(fmt("bad argument #1(label) to %s , field '%s' ocuppied, you need to select another field name", fn, label), 3) end
    self._fields[label] = true return label
  end
  local function settings(n, i, v, kinds, fn)                                                -- (default value | { default =, … }) -> default, table
    if v == nil then return nil, {} end if type(v) == 'table' then return v.default, v end
    if type(v) == kinds or kinds == 'string' and type(v) == 'number' then return v, {} end      -- a number counts as text
    bad(2, i .. '(settings)', fn, 'opt.' .. kinds .. '.table', got(n, i, v))
  end
  local function choices(n, v, fn)
    if type(v) ~= 'table' then bad(2, '2(options)', fn, 'table', got(n, 2, v)) end if #v == 0 then bad(2, '2(options)', fn, 'count >= 1', 'count == 0') end
    local o = {} for _, x in ipairs(v) do if type(x) == 'string' then o[#o + 1] = x end end if #o == 0 then bad(2, '2(options)', fn, 'string_count >= 1', 'string_count == 0') end return o
  end
  local function listed(o, v) for _, x in ipairs(o) do if x == v then return true end end return false end
  -- The original asks a table of settings for `callback` (and `eval`, a text; not done here). For a picker, radio, checkbox and range it is a field of the table of options. The other names: earlier versions of ours.
  local function callback(t) for _, k in ipairs { 'callback', 'action', 'on_change', 'on_click' } do if type(t[k]) == 'function' then return t[k] end end end
  -- Label, group, switch and button keep every field they are given.
  local function kept(t) local own = {} for k, v in pairs(t) do if type(k) == 'string' and k ~= 'label' and k ~= 'icon' and k ~= 'default' and k ~= 'cell' and k ~= 'key' then own[k] = v end end return own end

  function D:add_label(...)
    local n, s, t = select('#', ...), ... s = text(n, 1, 'label', ':add_label', s) if t ~= nil and type(t) ~= 'table' then bad(1, '2(settings)', ':add_label', 'opt.table', got(n, 2, t)) end t = t or {}
    if t.selectable ~= nil and type(t.selectable) ~= 'boolean' then bad(1, '2(settings.selectable)', ':add_label', 'boolean', type(t.selectable)) end
    if t.alignment ~= nil then if type(t.alignment) ~= 'string' then bad(1, '2(settings.alignment)', ':add_label', 'string', type(t.alignment)) end if not SIDES[t.alignment] then bad(1, '2(settings.alignment)', ':add_label', 'Left, Center, Right, Natural, Justified', t.alignment) end end
    return add(self, { type = 'label', text = s, own = kept(t) })
  end
  -- (label, text below the group or a table of settings)
  function D:add_group(...)
    local n, s, t = select('#', ...), ... s = s == nil and ' ' or (type(s) == 'string' or type(s) == 'number') and tostring(s) or bad(1, '1(label)', ':add_group', 'opt.string', got(n, 1, s))
    if type(t) == 'string' or type(t) == 'number' then t = { footerText = tostring(t) } elseif t ~= nil and type(t) ~= 'table' then bad(1, '2(settings)', ':add_group', 'opt.string.table', got(n, 2, t)) end
    return add(self, { type = 'group', text = s, own = kept(t or {}) })
  end
  function D:add_input(...)
    local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_input') local value, t = settings(n, 2, v, 'string', ':add_input') if type(v) == 'table' and type(value) ~= 'string' then value = nil end
    -- Settings that make no sense are left out, without a word, as in the original.
    local function word(k) return type(t[k]) == 'string' and t[k] or nil end local long, bare = t.multiline == true or nil, t.no_title == true or nil
    return add(self, { type = 'input', title = label, default = value == nil and '' or tostring(value), placeholder = word 'placeholder' or label, keyboard = KEYBOARDS[t.keyboard or 0] and t.keyboard or 'Default', secure = (t.secure == true or t.isSecure == true) or nil, multiline = long, no_title = bare, call = callback(t),
      own = { alignment = SIDES[t.alignment or 0] and t.alignment or (long or bare) and 'Left' or 'Right', maxLength = type(t.max_length) == 'number' and t.max_length or nil, validationRegex = word 'validation_regex', clearButtonMode = CLEAR[t.clear_button_mode or 0] and t.clear_button_mode or nil,
        prompt = word 'prompt', message = word 'message', okTitle = word 'ok_title', cancelTitle = word 'cancel_title', theme = type(t.theme) == 'table' and t.theme or nil, no_label = bare } })
  end
  function D:add_switch(...) local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_switch') local value, t = settings(n, 2, v, 'boolean', ':add_switch') return add(self, { type = 'switch', title = label, default = value ~= nil and value, call = callback(t), own = kept(t) }) end
  local function one(kind, fn, want) return function(self, ...)                              -- a table as default of a picker: its first element
    local n, label, o, v = select('#', ...), ... label = field(self, n, label, fn) local s = o o = choices(n, o, fn) local t = kind == 'picker' and type(v) == 'table' and v
    if t then v = t[1] elseif v ~= nil and type(v) ~= 'string' and type(v) ~= 'number' then bad(1, '3(default)', fn, want, got(n, 3, v)) end
    return add(self, { type = kind, title = label, options = o, default = v == nil and o[1] or tostring(v), call = callback(s) or callback(t or {}), own = kind == 'radio' and { numPerLine = type(s.num_per_line) == 'number' and s.num_per_line or 3 } or nil })
  end end
  D.add_picker, D.add_radio = one('picker', ':add_picker', 'opt.string.table'), one('radio', ':add_radio', 'opt.string')
  function D:add_checkbox(...)
    local n, label, o, v = select('#', ...), ... label = field(self, n, label, ':add_checkbox') local s = o o = choices(n, o, ':add_checkbox')
    if type(v) == 'string' or type(v) == 'number' then v = { tostring(v) } elseif v ~= nil and type(v) ~= 'table' then bad(1, '3(default)', ':add_checkbox', 'opt.string.table', got(n, 3, v)) end
    local list = {} for _, x in ipairs(v or {}) do if type(x) == 'string' then list[#list + 1] = x end end return add(self, { type = 'checkbox', title = label, options = o, default = list, call = callback(s), own = { maxCount = type(s.max_count) == 'number' and s.max_count or #o, numPerLine = type(s.num_per_line) == 'number' and s.num_per_line or 3 } })
  end
  function D:add_range(...)
    local n, label, r, v = select('#', ...), ... label = field(self, n, label, ':add_range') if type(r) ~= 'table' then bad(1, '2(options)', ':add_range', 'table', got(n, 2, r)) end
    if v ~= nil and not num(v) then bad(1, '3(default)', ':add_range', 'opt.number', got(n, 3, v)) end
    local lo, hi, step = r[1], r[2], r[3] == nil and 1 or r[3] if not (finite(lo) and finite(hi) and finite(step)) then bad(1, '2(options)', ':add_range', 'table as {min, max[, step]}', table.deep_dump(r):gsub('^return ', '')) end
    return add(self, { type = 'range', title = label, min = lo, max = hi, step = step, default = num(v) or lo, call = callback(r), own = { showValue = r.show_value ~= false, no_label = true } })
  end
  function D:add_image(...)
    local n, img = select('#', ...), ... if type(img) == 'number' then img = tostring(img) end if type(img) ~= 'table' and type(img) ~= 'string' and type(img) ~= 'userdata' then bad(1, '1(image)', ':add_image', 'table.string.userdata', got(n, 1, img)) end
    local ok, png = pcall(function() if type(img) == 'string' then img = assert(image.load_file(img) or image.load_data(img)) end return img:png_data() end)
    if not ok or type(png) ~= 'string' then error('bad argument #1(image) to :add_image', 2) end if #png > 4 * 1024 * 1024 then error('dialog:add_image: ảnh PNG vượt 4 MiB', 2) end
    return add(self, { type = 'image', png = utils.base64_encode(png) })
  end
  -- Value: "" until the user chooses, then Unix seconds, or text when `format` (Unicode date pattern) is given.
  function D:add_datetime(...) local n, label, v = select('#', ...), ... label = field(self, n, label, ':add_datetime') if v ~= nil and type(v) ~= 'table' then bad(1, '2(settings)', ':add_datetime', 'opt.table', got(n, 2, v)) end
    v = v or {} local function setting(k, fine, want) if v[k] ~= nil and not fine(v[k]) then bad(2, '2(settings.' .. k .. ')', ':add_datetime', want, k == 'mode' and tostring(v[k]) or type(v[k])) end end
    local function word(x) return type(x) == 'string' end local function count(x) return type(x) == 'number' end setting('format', word, 'string') setting('mode', function(x) return x == 'datetime' or x == 'date' or x == 'time' or x == 'interval' end, 'datetime, date, interval') setting('default', word, 'string') setting('min', count, 'number') setting('max', count, 'number') setting('minute_interval', count, 'number')
    return add(self, { type = 'datetime', title = label, default = v.default or v.mode == 'interval' and '0' or '', mode = v.mode or 'datetime', format = v.format, min = v.min, max = v.max, call = callback(v), own = { minuteInterval = v.minute_interval } }) end
  function D:add_button(...)
    local n, label, v = select('#', ...), ... label = text(n, 1, 'label', ':add_button', label)
    if v ~= nil and type(v) ~= 'table' and type(v) ~= 'function' then bad(1, '2(settings)', ':add_button', 'opt.table.function', got(n, 2, v)) end
    local own = type(v) == 'table' and kept(v) or {} own.action = 'Eval:' if type(own.alignment) ~= 'string' then own.alignment = nil end return add(self, { type = 'button', text = label, call = type(v) == 'function' and v or v and callback(v) or nil, own = own })
  end

  local function setter(fn, name, key) return function(self, ...) local n, v = select('#', ...), ... self[key] = text(n, 1, name, fn, v) return self end end
  D.set_title, D.set_close_title, D.set_submit_title, D.set_config = setter(':set_title', 'title', '_title'), setter(':set_close_title', 'close_title', '_close'), setter(':set_submit_title', 'submit_title', '_submit'), setter(':set_config', 'config_name', '_config')
  D.title, D.close_title, D.submit_title, D.config = D.set_title, D.set_close_title, D.set_submit_title, D.set_config
  function D:set_timeout(...) local n, s, submit = select('#', ...), ... local v = num(s) if not v then bad(1, '1(timeout_s)', ':set_timeout', 'number', got(n, 1, s)) end if submit ~= nil and type(submit) ~= 'boolean' then bad(1, '2(timeout_submit)', ':set_timeout', 'opt.boolean', got(n, 2, submit)) end self._timeout, self._submits = v, submit == true return self end
  D.timeout = D.set_timeout
  local function box(self, f) if f.width and f.width > 0 and f.height and f.height > 0 then self._frame = f end return self end
  function D:set_frame(x, y, w, h) return box(self, { x = num(x) or 0, y = num(y) or 0, width = num(w), height = num(h), radius = 0 }) end
  function D:set_size(w, h) return box(self, { width = num(w), height = num(h), radius = 10 }) end
  D.size = D.set_size
  function D:set_corner_radius(r) r = num(r) if r and r >= 0 then self._radius = r end return self end

  -- Saved values: uicfg/<name>.xcfg.
  local function file_of(self, ext) local s = self._config if not s or s == '' or #s > 128 or s:find('[/\\%z]') or s:find('..', 1, true) then return nil end return tostring(XXT_HOME_PATH) .. '/uicfg/' .. s .. (ext or '.xcfg') end
  local function saved(self)
    local p = file_of(self) if p and not file.exists(p) then p = file_of(self, '.json') end if not p or not file.exists(p) then return {} end      -- .json: earlier versions of XtouchPR
    local s = file.reads(p) if type(s) ~= 'string' then return {} end local t = json.decode(s, false) return type(t) == 'table' and t or {}
  end
  function fits(it, v)
    local k, t = it.type, type(v)
    if k == 'switch' then return t == 'boolean' elseif k == 'picker' or k == 'radio' then return t == 'string' and (listed(it.options, v) or v == it.default) elseif k == 'range' then return finite(v) and v >= min(it.min, it.max) and v <= max(it.min, it.max)
    elseif k == 'datetime' then return t == 'string' or t == 'number'
    elseif k == 'checkbox' then if t ~= 'table' then return false end for _, x in pairs(v) do if type(x) ~= 'string' then return false end end return true end
    return t == 'string'
  end
  local function tidy(it, v) if it.type == 'checkbox' then local c = {} for i, x in ipairs(v) do c[i] = x end return c end if type(v) == 'number' then return math.tointeger(v) or v end return v end
  local function values(self) local s, out = saved(self), {} for _, it in ipairs(self._items) do if valued(it) then local v = s[it.title] if fits(it, v) then v = tidy(it, v) else v = it.default if type(v) == 'table' then v = tidy(it, v) end end out[it.title] = v end end return out end      -- a default comes back as it was given
  function D:load() return false, values(self) end
  local function rows(self, now)
    local out = setmetatable({}, json.array_mt)
    for i, it in ipairs(self._items) do local c = {} for k, v in pairs(it) do if type(v) ~= 'function' and k ~= 'own' and k ~= 'head_own' then c[k] = v end end for _, k in ipairs(FORM) do if it.own and c[k] == nil then c[k] = it.own[k] end end if HEADED[it.type] then c.label = it.head and (it.heading or it.title) or '' else c.label = it.shown end if valued(it) then c.default = now[it.title] end if it.type == 'checkbox' then c.default = setmetatable(tidy(it, c.default), json.array_mt) end out[i] = c end
    return out
  end
  local serial = 0
  function D:show()
    local now = values(self) serial = serial + 1 local name = fmt('xtouchpr.dialog.%d.%d', os.time(), serial)
    local f = self._engine == 'webview' and self._frame or nil                              -- documented: position and corners only count for this engine
    self._shown = name local guard <close> = setmetatable({}, { __close = function() self._shown = nil proc_queue_clear(name) end })
    -- While it is on the screen: a button was tapped or a value changed.
    local function listen()
      local s = proc_queue_pop(name) if not s or s == '' then return end local m = json.decode(s, false) local it = type(m) == 'table' and self._items[m.item] if not it then return end
      if m.value ~= nil and valued(it) and fits(it, m.value) then now[it.title] = tidy(it, m.value) end if it.call then it.call(m.value, self) end
    end
    local res, e = ask('form', { id = name, title = self._title, close_title = self._close, submit_title = self._submit, theme = self._theme, timeout = max(0, self._timeout), items = rows(self, now), frame = f and { x = f.x, y = f.y, width = f.width, height = f.height, radius = self._radius or f.radius } }, false, listen)
    if not res then return nil, e end
    local out = {} for _, it in ipairs(self._items) do if valued(it) then local v = type(res.values) == 'table' and res.values[it.title] if v == nil or not fits(it, v) then v = now[it.title] end out[it.title] = tidy(it, v) end end
    local submitted = res.confirmed == true or res.timed_out == true and self._submits
    if submitted and self._config then
      local p = file_of(self) if not p then return true, out, 'dialog:show: tên cấu hình không dùng làm tên tệp được, không lưu' end
      local ok, why = file.mkdir_p(tostring(XXT_HOME_PATH) .. '/uicfg') local s if ok then s, why = json.encode(out) end
      if s then ok, why = file.writes(p .. '.tmp', s) if ok then ok, why = os.rename(p .. '.tmp', p) end if ok then return true, out end end
      return true, out, 'dialog:show: không lưu được cấu hình: ' .. tostring(why)
    end
    return submitted, out
  end
  -- From another task or a button of the dialog.
  function D:dismiss() if self._shown then ask('form_close', { id = self._shown }) end end
  function D:reload() if self._shown then ask('form_update', { id = self._shown, title = self._title, close_title = self._close, submit_title = self._submit, items = rows(self, values(self)) }) end end
  function S.new_dialog()
    local theme = {} for k, v in pairs(type(dialog.theme) == 'table' and dialog.theme or {}) do theme[k] = v end
    local function str(k) return type(dialog[k]) == 'string' and dialog[k] or S.dialog_defaults[k] end
    return setmetatable({ _items = {}, _fields = {}, _title = str('title'), _close = str('close_title'), _submit = str('submit_title'), _engine = dialog.engine, _theme = theme, _timeout = 0, _submits = false }, D)
  end
  function S.show_dialog(t) if getmetatable(t) == D then return (t:show()) == true end return false end
end

-- ---------- alerts that do not wait ----------
do
  local A = { __name = 'async_alert{object}' } local M = {} A.__index = M
  function M.dismiss(a) local s = N.inside(a) if s.state == 'pending' then s.state, s.button, s.texts = 'dismissed', 3.0, {} if s.job then s.job:cancel() s.job = nil end end end
  local function look(s)
    if s.state ~= 'pending' or not s.job or not s.job:done() then return end
    local raw = P.dialog_result(s.job) s.job = nil local t = raw and json.decode(raw, false)
    if type(t) ~= 'table' then s.state, s.button, s.texts = 'dismissed', 3.0, {} return end
    s.state, s.button, s.texts = 'done', t.timed_out and 3.0 or (s.map[t.button] or 3) + 0.0, t.texts or {}
  end
  function M.results(a) local s = N.inside(a) look(s) if s.state == 'pending' then return nil end return s.button, s.texts end      -- number of the button (3: closed), texts of the fields
  function A.__tostring(a) local s = N.inside(a) look(s) return 'async_alert (' .. s.state .. ')' end
  function A.__gc(a) M.dismiss(a) end
  -- ASSUMPTION: (message, seconds, title, button 0, 1, 2) as sys.alert, or a table with these names; the original accepted every argument it was given.
  local function new(message, timeout, title, b0, b1, b2)
    local t = type(message) == 'table' and message or { message = message, timeout = timeout, title = title, buttons = { b0, b1, b2 } }
    local labels, map, fields = setmetatable({}, json.array_mt), {}, setmetatable({}, json.array_mt)
    for i = 1, 3 do local b = type(t.buttons) == 'table' and t.buttons[i] if (type(b) == 'string' or type(b) == 'number') and b ~= '' then labels[#labels + 1] = tostring(b):gsub('[\n%z]', ' ') map[#labels] = i - 1 end end
    if #labels == 0 then labels[1], map[1] = 'OK', 0 end
    for i = 1, 2 do local f = type(t.fields) == 'table' and t.fields[i] if f then fields[i] = { hint = type(f) == 'table' and tostring(f.hint or '') or tostring(f), text = type(f) == 'table' and tostring(f.text or '') or '' } end end
    local s = { state = 'pending', map = map } s.job = P.dialog('alert', json.encode { title = t.title ~= nil and tostring(t.title) or nil, message = t.message ~= nil and tostring(t.message) or '', buttons = labels, fields = fields, timeout = max(0, num(t.timeout) or 0) })
    if not s.job then s.state, s.button, s.texts = 'dismissed', 3.0, {} end
    return N.object(A, s)
  end
  S.new_alert = new
end

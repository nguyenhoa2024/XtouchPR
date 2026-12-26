-- Virtual keyboard, mouse and gamepad of input.lua (key.connect_keyboard, mouse.connect, gamepad.connect).
-- Objects, messages and result counts: what the original 1.3.8-20261225 answered on 2026-12-25 (tests/compat/observed_behav1225.lua).
local P, N, S = ...
local error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type
local getinfo, fmt, floor, ceil, max, min = debug.getinfo, string.format, math.floor, math.ceil, math.max, math.min
local bad, cbad, got, plain, finite, num, text, ask, sleep = S.bad, S.cbad, S.got, S.plain, S.finite, S.num, S.text, S.ask, S.sleep
local code, pauses, type_text = S.code, S.pauses, S.type_text

-- An object is a userdata, as in the original; its state is the table behind it. It owns one device: the keys are released and the device leaves when the object is disconnected or collected, or the script ends.
local function class(label, name)
  local C = { label = label, methods = {} }
  C.mt = { __index = C.methods, __name = name, __tostring = function(u) return fmt('%s: %p (%s)', label, u, N.inside(u)._device and 'connected' or 'disconnected') end }
  return C, C.methods
end
local function state(C, u) if type(u) ~= 'userdata' or getmetatable(u) ~= C.mt then error('invalid ' .. C.label, 0) end return N.inside(u) end
-- native: the name the original gives in its message.
local function connect(C, native, properties, defaults, descriptor)
  if properties ~= nil and type(properties) ~= 'table' then error(fmt("bad argument #1 to '%s' (table expected, got %s)", native, type(properties)), 2) end
  local p = {} for k, v in pairs(defaults) do p[k] = v end for k, v in pairs(properties or {}) do if type(k) == 'string' then p[k] = math.tointeger(v) or v end end for k, v in pairs(C.fixed or {}) do p[k] = v end
  local device, e = N.device_open(p, descriptor) if not device then return nil, e end
  sleep(300)                                                                               -- iOS takes in a new device
  local s = { _device = device, _properties = p, _label = C.label } return N.object(C.mt, s), s
end
local function ready(self) if not self._device then return false, self._label .. ' is disconnected' end if self._busy then return false, self._label .. ' is busy' end return true end
local function deliver(self, report, strict)
  if N.device_report(self._device, report) then return true end
  if strict then N.device_close(self._device) self._device = nil end return false, self._label .. ': iOS did not accept the input'
end
local function disconnect(self, neutral)
  if not self._device then return true end if self._busy then return false, self._label .. ' is busy' end
  N.device_report(self._device, neutral) N.device_close(self._device) self._device = nil return true
end
local function hold(self, ms) self._busy = true local guard <close> = setmetatable({}, { __close = function() self._busy = nil end }) if ms > 0 then sleep(ms) end end
local function copy(self) local o = {} for k, v in pairs(self._properties) do o[k] = v end return o end
-- "bad argument #1(button) to 'mouse:down' (string.integer expected, got nil)": no place in front.
local function wrong(i, name, fn, what) error(fmt("bad argument #%d(%s) to '%s' (%s)", i, name, fn, what), 0) end
local function shown(v) return math.type(v) == 'float' and fmt('%.14g', v) or tostring(v) end
-- Time a button stays down. The original names the function the call stands in, and the place where that one was called; a function without a name (or called from C) gives neither.
local function late(i, fn, what) local at = getinfo(4, 'n') error(fmt('bad argument #%d(press_delay_ms) to %s (%s)', i, at and at.name and at.namewhat ~= '' and fmt("%s '%s'", at.namewhat, at.name) or fmt("'%s'", fn), what), at and at.name and at.namewhat ~= '' and 5 or 0) end
local function milliseconds(n, i, v, default, fn)
  if v == nil then return default end
  if type(v) ~= 'number' or not finite(v) then late(i, fn, 'number expected, got ' .. type(v)) end if v < 0 then late(i, fn, 'non-negative number expected, got ' .. shown(v)) end return v
end

local BOARD, KB = class('hardware keyboard', 'xxtouch.hardware_keyboard')
local BOARD_REPORT = '\x05\x01\x09\x06\xA1\x01' .. '\x05\x07\x19\xE0\x29\xE7\x15\x00\x25\x01\x75\x01\x95\x08\x81\x02' .. '\x75\x08\x95\x01\x81\x01' ..
  '\x05\x08\x19\x01\x29\x05\x75\x01\x95\x05\x91\x02\x75\x03\x95\x01\x91\x01' .. '\x05\x07\x19\x00\x2A\xFF\x00\x15\x00\x26\xFF\x00\x75\x08\x95\x06\x81\x00\xC0'
local function board_send(self)
  local mods, keys = 0, {} for u in pairs(self._keys) do if u >= 0xE0 and u <= 0xE7 then mods = mods | 1 << (u - 0xE0) else keys[#keys + 1] = u end end
  table.sort(keys) if #keys > 6 then keys = { 1, 1, 1, 1, 1, 1 } end for i = #keys + 1, 6 do keys[i] = 0 end                    -- 1: more keys than the report can name
  return deliver(self, string.char(mods, 0, table.unpack(keys)))
end
-- The key is checked before anything else; the original names its own helper in these messages and gives a place.
local function key_wrong(i, what) error(fmt("bad argument #%d(key_code) to upvalue 'make_key_object' (%s)", i, what), 1) end
local function board_key(self, n, a, b)
  if type(a) == 'number' then if not num(b) then key_wrong(2, 'number expected, got ' .. plain(n, 2, b)) end elseif type(a) ~= 'string' then key_wrong(1, 'string.number expected, got ' .. plain(n, 1, a)) end
  local ok, page, usage, shifted = pcall(code, 2, n, a, b, 'keyboard') if not ok or shifted then key_wrong(1, "key_code string expected, got invalid keycode '" .. tostring(a):upper() .. "'") end
  if page ~= 7 or not usage or usage < 4 or usage > 0xE7 then return nil, self._label .. ' only supports usage page 0x07' end
  local yes, e = ready(self) if not yes then return nil, e end return usage
end
local function board_set(self, usage, on) local was = self._keys[usage] self._keys[usage] = on or nil if (was or false) == on then return true end local ok, e = board_send(self) if not ok then self._keys[usage] = was end return ok, e end
function KB.down(u, ...) local self = state(BOARD, u) local n, a, b = select('#', ...), ... local usage, e = board_key(self, n, a, b) if not usage then return false, e end return board_set(self, usage, true) end
function KB.up(u, ...) local self = state(BOARD, u) local n, a, b = select('#', ...), ... local usage, e = board_key(self, n, a, b) if not usage then return false, e end return board_set(self, usage, false) end
function KB.press(u, ...)
  local self = state(BOARD, u) local n, a, b, c = select('#', ...), ... local at = type(a) == 'number' and 3 or 2 local ms = nil if at == 3 then ms = c else ms = b end
  if ms ~= nil and not num(ms) then wrong(at, 'press_delay', 'keyboard:press', 'opt.number expected, got ' .. got(n, at, ms)) end ms = max(0, num(ms) or 10)                      -- a time below 0 is taken (as 0)
  local usage, e = board_key(self, n, a, b) if not usage then return false, e end
  if self._keys[usage] then return true end                                                -- held by the script: stays held
  local ok ok, e = board_set(self, usage, true) if not ok then return false, e end
  local guard <close> = setmetatable({}, { __close = function() if self._keys[usage] then board_set(self, usage, false) end end })
  hold(self, ms) return board_set(self, usage, false)
end
function KB.send_text(u, ...)
  local self = state(BOARD, u) local n, s, delay, shift = select('#', ...), ... s = text(n, 1, 'text', 'keyboard:send_text', s) delay, shift = pauses('keyboard:send_text', n, delay, shift)
  local ok, e = ready(self) if not ok then return false, e end
  for i = 1, #s do if not N.ascii(s:byte(i)) then return false, self._label .. ': no key for some of the text' end end
  local before = {} for k in pairs(self._keys) do before[k] = true end
  self._busy = true local guard <close> = setmetatable({}, { __close = function() self._busy = nil end })
  ok, e = type_text(s, delay, shift, function(k) return before[k] or board_set(self, k, true) end, function(k) return before[k] or board_set(self, k, false) end)
  if not ok then return false, e end return true
end
function KB.is_connected(u) return state(BOARD, u)._device ~= nil end
function KB.get_properties(u) return copy(state(BOARD, u)) end
local function board_off(u, self) local ok, e = disconnect(self, ('\0'):rep(8)) if not ok then return false, e end self._keys = {} if S.global == u then S.global = nil end return true end
function KB.disconnect(u) return board_off(u, state(BOARD, u)) end
BOARD.mt.__gc = function(u) local self = N.inside(u) self._busy = nil board_off(u, self) end
function key.connect_keyboard(p)
  local kb, s = connect(BOARD, 'native_connect_keyboard', p, { VendorID = 0x5858, ProductID = 1, Product = 'XXTouch Keyboard', Manufacturer = 'XXTouch', Transport = 'USB', HIDVirtualDevice = false, Authenticated = true }, BOARD_REPORT)
  if not kb then return nil, s end s._keys = {} return kb
end
local connecting
function key.connect_global_keyboard(p)
  if connecting or S.global then return nil, 'a global hardware keyboard is already connected' end
  connecting = true local guard <close> = setmetatable({}, { __close = function() connecting = nil end })
  local kb, e = key.connect_keyboard(p) if not kb then return nil, e end S.global = kb return kb
end

local MOUSE, M = class('hardware mouse', 'xxtouch.hardware_mouse')
local MOUSE_REPORT = '\x05\x01\x09\x02\xA1\x01\x09\x01\xA1\x00' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x30\x09\x31\x16\x01\xF8\x26\xFF\x07\x75\x10\x95\x02\x81\x06' ..
  '\x09\x38\x15\x81\x25\x7F\x75\x08\x95\x01\x81\x06' .. '\x05\x0C\x0A\x38\x02\x95\x01\x81\x06\xC0\xC0'
local NAMES = { left = 1, right = 2, middle = 3, back = 4, forward = 5 }
-- A button by name or by number 1..32. kind: 'mouse' or 'gamepad'.
local function button(v, names, kind, fn)
  if type(v) == 'string' then local b = names[v:lower()] if not b then wrong(1, 'button', fn, fmt("%s button expected, got invalid button '%s'", kind, v)) end return b end
  if type(v) ~= 'number' then wrong(1, 'button', fn, 'string.integer expected, got ' .. type(v)) end
  local b = math.tointeger(v) if not b or b < 1 or b > 32 then wrong(1, 'button', fn, 'integer in [1, 32] expected, got ' .. shown(v)) end return b
end
local function whole(n, i, v, name, limit, fn)
  if type(v) ~= 'number' then wrong(i, name, fn, 'integer expected, got ' .. plain(n, i, v)) end local w = math.tointeger(v) if not w then wrong(i, name, fn, 'integer expected, got ' .. shown(v)) end
  if w < -limit or w > limit then wrong(i, name, fn, fmt('integer in [%d, %d] expected, got %d', -limit, limit, w)) end return w
end
local function mouse_send(self, dx, dy, wheel, pan) return deliver(self, string.pack('<I4i2i2i1i1', self._buttons, dx or 0, dy or 0, wheel or 0, pan or 0), true) end
function M.move(u, ...) local self = state(MOUSE, u) local n, x, y = select('#', ...), ... x, y = whole(n, 1, x, 'dx', 2047, 'mouse:move'), whole(n, 2, y, 'dy', 2047, 'mouse:move') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, x, y) end
function M.scroll(u, ...) local self = state(MOUSE, u) local n, x, y = select('#', ...), ... x, y = whole(n, 1, x, 'delta_x', 127, 'mouse:scroll'), whole(n, 2, y, 'delta_y', 127, 'mouse:scroll') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, 0, 0, y, x) end
function M.down(u, b) local self = state(MOUSE, u) b = button(b, NAMES, 'mouse', 'mouse:down') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons | 1 << (b - 1) return mouse_send(self) end
function M.up(u, b) local self = state(MOUSE, u) b = button(b, NAMES, 'mouse', 'mouse:up') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons & ~(1 << (b - 1)) return mouse_send(self) end
function M.click(u, ...)
  local self = state(MOUSE, u) local n, b, ms = select('#', ...), ... b = button(b, NAMES, 'mouse', 'mouse:click') ms = milliseconds(n, 2, ms, 60, 'mouse:click') local ok, e = ready(self) if not ok then return false, e end
  local bit = 1 << (b - 1) if self._buttons & bit ~= 0 then return false, self._label .. ': the button is already pressed' end
  self._buttons = self._buttons | bit ok, e = mouse_send(self) if not ok then return false, e end
  local guard <close> = setmetatable({}, { __close = function() if self._buttons & bit ~= 0 and self._device then self._buttons = self._buttons & ~bit mouse_send(self) end end })
  hold(self, ms) self._buttons = self._buttons & ~bit return mouse_send(self)
end
function M.is_connected(u) return state(MOUSE, u)._device ~= nil end
function M.get_properties(u) return copy(state(MOUSE, u)) end
local function mouse_off(self) local ok, e = disconnect(self, ('\0'):rep(10)) if not ok then return false, e end self._buttons = 0 return true end
function M.disconnect(u) return mouse_off(state(MOUSE, u)) end
MOUSE.mt.__gc = function(u) local self = N.inside(u) self._busy = nil mouse_off(self) end
function mouse.connect(p)
  local m, s = connect(MOUSE, 'native_connect_mouse', p, { VendorID = 0x5858, ProductID = 6, VersionNumber = 1, Product = 'XXTouch Mouse', Manufacturer = 'XXTouch', Transport = 'USB', HIDVirtualDevice = false, Authenticated = true, HIDPointerResolution = 400 << 16, HIDScrollResolution = 9 << 16 }, MOUSE_REPORT)
  if not m then return nil, s end s._buttons = 0 return m
end

local PAD, G = class('hardware gamepad', 'xxtouch.hardware_gamepad') PAD.fixed = { Authenticated = true }      -- whatever the script says, as in the original
-- 32 buttons, the menu input, the four directions, two sticks of 16 bits (Y grows downwards in the report).
local PAD_REPORT = '\x05\x01\x09\x05\xA1\x01' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x3D\x95\x01\x81\x02\x75\x03\x81\x01' .. '\x75\x01\x05\x01\x09\x90\x09\x91\x09\x92\x09\x93\x95\x04\x81\x02' ..
  '\x09\x01\xA1\x00\x09\x30\x09\x31\x09\x32\x09\x35\x16\x01\x80\x26\xFF\x7F\x75\x10\x95\x04\x81\x02\xC0\xC0'
local PADS = { a = 1, b = 2, x = 3, y = 4, left_shoulder = 5, left_bumper = 5, lb = 5, l1 = 5, right_shoulder = 6, right_bumper = 6, rb = 6, r1 = 6, left_trigger = 7, lt = 7, l2 = 7, right_trigger = 8, rt = 8, r2 = 8,
  left_stick = 9, l3 = 9, right_stick = 10, r3 = 10, l4 = 11, left_paddle = 11, r4 = 12, right_paddle = 12, m1 = 13, m2 = 14, m3 = 15, m4 = 16, start = 33, menu = 33 }
local function pad_clear(self) self._bits, self._dpad, self._axes = 0, 0, { 0, 0, 0, 0 } end
local function pad_send(self) return deliver(self, string.pack('<I4B', self._bits & 0xFFFFFFFF, self._bits >> 32 & 1 | self._dpad << 4) .. string.pack('<i2i2i2i2', table.unpack(self._axes)), true) end
local function pad_set(self, b, on) local bit = 1 << (b - 1) self._bits = on and self._bits | bit or self._bits & ~bit return pad_send(self) end
function G.down(u, b) local self = state(PAD, u) b = button(b, PADS, 'gamepad', 'gamepad:down') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, true) end
function G.up(u, b) local self = state(PAD, u) b = button(b, PADS, 'gamepad', 'gamepad:up') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, false) end
function G.press(u, ...)
  local self = state(PAD, u) local n, b, ms = select('#', ...), ... b = button(b, PADS, 'gamepad', 'gamepad:press') ms = milliseconds(n, 2, ms, 60, 'gamepad:press') local ok, e = ready(self) if not ok then return false, e end
  if self._bits & 1 << (b - 1) ~= 0 then return false, self._label .. ': the button is already pressed' end
  ok, e = pad_set(self, b, true) if not ok then return false, e end
  local done local guard <close> = setmetatable({}, { __close = function() if not done and self._device then pad_set(self, b, false) end end })
  hold(self, ms) done = true return pad_set(self, b, false)
end
function G.set_stick(u, ...)
  local self = state(PAD, u) local n, which, x, y = select('#', ...), ... local fn = 'gamepad:set_stick'
  if type(which) ~= 'string' then wrong(1, 'stick', fn, 'string expected, got ' .. type(which)) end local at = ({ left = 1, right = 3 })[which:lower()] if not at then wrong(1, 'stick', fn, fmt("'left' or 'right' expected, got invalid stick '%s'", which)) end
  for i, v in ipairs { x or false, y or false } do local name = i == 1 and 'x' or 'y'
    if type(v) ~= 'number' then wrong(i + 1, name, fn, 'number expected, got ' .. plain(n, i + 1, v or nil)) end if not finite(v) or v < -1 or v > 1 then wrong(i + 1, name, fn, 'number in [-1, 1] expected, got ' .. shown(v)) end end
  local ok, e = ready(self) if not ok then return false, e end
  self._axes[at], self._axes[at + 1] = floor(x * 32767 + 0.5), floor(-y * 32767 + 0.5) return pad_send(self)
end
function G.set_dpad(u, ...) local self = state(PAD, u) local n, x, y = select('#', ...), ... x, y = whole(n, 1, x, 'x', 1, 'gamepad:set_dpad'), whole(n, 2, y, 'y', 1, 'gamepad:set_dpad') local ok, e = ready(self) if not ok then return false, e end
  self._dpad = (y > 0 and 1 or 0) | (y < 0 and 2 or 0) | (x > 0 and 4 or 0) | (x < 0 and 8 or 0) return pad_send(self) end
function G.reset(u) local self = state(PAD, u) local ok, e = ready(self) if not ok then return false, e end pad_clear(self) return pad_send(self) end
function G.is_connected(u) return state(PAD, u)._device ~= nil end
function G.get_properties(u) return copy(state(PAD, u)) end
local function pad_off(self) local ok, e = disconnect(self, ('\0'):rep(13)) if not ok then return false, e end pad_clear(self) return true end
function G.disconnect(u) return pad_off(state(PAD, u)) end
PAD.mt.__gc = function(u) local self = N.inside(u) self._busy = nil pad_off(self) end
function gamepad.connect(p)
  local g, s = connect(PAD, 'native_connect_gamepad', p, { VendorID = 0x5858, ProductID = 7, VersionNumber = 1, Product = 'XXTouch Gamepad', Manufacturer = 'XXTouch', Transport = 'USB', HIDVirtualDevice = false }, PAD_REPORT)
  if not g then return nil, s end pad_clear(s) return g
end

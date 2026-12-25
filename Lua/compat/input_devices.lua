-- Virtual keyboard, mouse and gamepad of input.lua (key.connect_keyboard, mouse.connect, gamepad.connect).
local P, N, S = ...
local error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type = error, getmetatable, ipairs, next, pairs, pcall, select, setmetatable, tonumber, tostring, type
local fmt, floor, ceil, max, min = string.format, math.floor, math.ceil, math.max, math.min
local bad, cbad, got, plain, finite, num, text, ask, sleep = S.bad, S.cbad, S.got, S.plain, S.finite, S.num, S.text, S.ask, S.sleep
local code, pauses, type_text = S.code, S.pauses, S.type_text

-- An object owns one device; its keys are released and the device leaves when the object is disconnected or collected, or the script ends.
local function connect(class, label, properties, defaults, descriptor)
  if properties ~= nil and type(properties) ~= 'table' then error(fmt("bad argument #1 to 'connect' (table expected, got %s)", type(properties)), 3) end
  local p = {} for k, v in pairs(defaults) do p[k] = v end for k, v in pairs(properties or {}) do if type(k) == 'string' then p[k] = math.tointeger(v) or v end end
  local device, e = N.device_open(p, descriptor) if not device then return nil, e end
  sleep(300)                                                                               -- iOS takes in a new device
  return setmetatable({ _device = device, _properties = p, _label = label }, class)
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
local function milliseconds(v, default, fn) if v == nil then return default end v = num(v) if not v or v < 0 then error(fmt("bad argument #2 to '%s' (non-negative number expected)", fn or 'press'), 3) end return v end

local BOARD = {} BOARD.__index = BOARD
local BOARD_REPORT = '\x05\x01\x09\x06\xA1\x01' .. '\x05\x07\x19\xE0\x29\xE7\x15\x00\x25\x01\x75\x01\x95\x08\x81\x02' .. '\x75\x08\x95\x01\x81\x01' ..
  '\x05\x08\x19\x01\x29\x05\x75\x01\x95\x05\x91\x02\x75\x03\x95\x01\x91\x01' .. '\x05\x07\x19\x00\x2A\xFF\x00\x15\x00\x26\xFF\x00\x75\x08\x95\x06\x81\x00\xC0'
local function board_send(self)
  local mods, keys = 0, {} for u in pairs(self._keys) do if u >= 0xE0 and u <= 0xE7 then mods = mods | 1 << (u - 0xE0) else keys[#keys + 1] = u end end
  table.sort(keys) if #keys > 6 then keys = { 1, 1, 1, 1, 1, 1 } end for i = #keys + 1, 6 do keys[i] = 0 end                    -- 1: more keys than the report can name
  return deliver(self, string.char(mods, 0, table.unpack(keys)))
end
local function board_key(self, fn, n, a, b) local ok, e = ready(self) if not ok then return nil, e end local page, usage, shifted = code(2, n, a, b, fn) if shifted then S.bad(2, '1(key_code)', fn, 'key_code string', "invalid keycode '" .. a .. "'") end
  if page ~= 7 or not usage or usage < 4 or usage > 0xE7 then return nil, self._label .. ': only keys of usage page 0x07' end return usage end
local function board_set(self, usage, on) local was = self._keys[usage] self._keys[usage] = on or nil if (was or false) == on then return true end local ok, e = board_send(self) if not ok then self._keys[usage] = was end return ok, e end
function BOARD:down(...) local n, a, b = select('#', ...), ... local usage, e = board_key(self, ':down', n, a, b) if not usage then return false, e end return board_set(self, usage, true) end
function BOARD:up(...) local n, a, b = select('#', ...), ... local usage, e = board_key(self, ':up', n, a, b) if not usage then return false, e end return board_set(self, usage, false) end
function BOARD:press(...)
  local n, a, b, c = select('#', ...), ... local ms = milliseconds(type(a) == 'number' and c or type(a) ~= 'number' and b or nil, 10)
  local usage, e = board_key(self, ':press', n, a, b) if not usage then return false, e end
  if self._keys[usage] then return true end                                                -- held by the script: stays held
  local ok ok, e = board_set(self, usage, true) if not ok then return false, e end
  local guard <close> = setmetatable({}, { __close = function() if self._keys[usage] then board_set(self, usage, false) end end })
  hold(self, ms) return board_set(self, usage, false)
end
function BOARD:send_text(...)
  local n, s, delay, shift = select('#', ...), ... s = text(n, 1, 'text', ':send_text', s) delay, shift = pauses(':send_text', n, delay, shift)
  local ok, e = ready(self) if not ok then return false, e end
  for i = 1, #s do if not N.ascii(s:byte(i)) then return false, self._label .. ': no key for some of the text' end end
  local before = {} for u in pairs(self._keys) do before[u] = true end
  self._busy = true local guard <close> = setmetatable({}, { __close = function() self._busy = nil end })
  ok, e = type_text(s, delay, shift, function(u) return before[u] or board_set(self, u, true) end, function(u) return before[u] or board_set(self, u, false) end)
  if not ok then return false, e end return true
end
function BOARD:is_connected() return self._device ~= nil end
BOARD.get_properties = copy
function BOARD:disconnect() local ok, e = disconnect(self, ('\0'):rep(8)) if ok then self._keys = {} if S.global == self then S.global = nil end end return ok, e end
BOARD.__gc = function(self) self._busy = nil self:disconnect() end
function key.connect_keyboard(p)
  local kb, e = connect(BOARD, 'hardware keyboard', p, { VendorID = 0x5858, ProductID = 1, Product = 'XXTouch Keyboard', Manufacturer = 'XXTouch', Transport = 'USB' }, BOARD_REPORT)
  if not kb then return nil, e end kb._keys = {} return kb
end
local connecting
function key.connect_global_keyboard(p)
  if connecting or S.global then return nil, 'a global hardware keyboard is already connected' end
  connecting = true local guard <close> = setmetatable({}, { __close = function() connecting = nil end })
  local kb, e = key.connect_keyboard(p) if not kb then return nil, e end S.global = kb return kb
end

local MOUSE = {} MOUSE.__index = MOUSE
local MOUSE_REPORT = '\x05\x01\x09\x02\xA1\x01\x09\x01\xA1\x00' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x30\x09\x31\x16\x01\xF8\x26\xFF\x07\x75\x10\x95\x02\x81\x06' ..
  '\x09\x38\x15\x81\x25\x7F\x75\x08\x95\x01\x81\x06' .. '\x05\x0C\x0A\x38\x02\x95\x01\x81\x06\xC0\xC0'
local NAMES = { left = 1, right = 2, middle = 3, back = 4, forward = 5 }
local function button(v, names, fn)
  local b = v if type(v) == 'string' then b = names[v:lower()] if not b then error(fmt("bad argument #1 to '%s' (unknown button '%s')", fn, v), 3) end return b end
  b = type(v) == 'number' and math.tointeger(v) if not b then error(fmt("bad argument #1 to '%s' (string or integer expected, got %s)", fn, math.type(v) or type(v)), 3) end
  if b < 1 or b > 32 then error(fmt("bad argument #1 to '%s' (button 1..32 expected, got %d)", fn, b), 3) end return b
end
local function whole(v, i, limit, fn) local n = type(v) == 'number' and math.tointeger(v) if not n then error(fmt("bad argument #%d to '%s' (integer expected, got %s)", i, fn, math.type(v) or type(v)), 3) end
  if n < -limit or n > limit then error(fmt("bad argument #%d to '%s' (%d..%d expected, got %d)", i, fn, -limit, limit, n), 3) end return n end
local function mouse_send(self, dx, dy, wheel, pan) return deliver(self, string.pack('<I4i2i2i1i1', self._buttons, dx or 0, dy or 0, wheel or 0, pan or 0), true) end
function MOUSE:move(x, y) x, y = whole(x, 1, 2047, 'move'), whole(y, 2, 2047, 'move') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, x, y) end
function MOUSE:scroll(x, y) x, y = whole(x, 1, 127, 'scroll'), whole(y, 2, 127, 'scroll') local ok, e = ready(self) if not ok then return false, e end return mouse_send(self, 0, 0, y, x) end
function MOUSE:down(b) b = button(b, NAMES, 'down') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons | 1 << (b - 1) return mouse_send(self) end
function MOUSE:up(b) b = button(b, NAMES, 'up') local ok, e = ready(self) if not ok then return false, e end self._buttons = self._buttons & ~(1 << (b - 1)) return mouse_send(self) end
function MOUSE:click(b, ms)
  b, ms = button(b, NAMES, 'click'), milliseconds(ms, 60, 'click') local ok, e = ready(self) if not ok then return false, e end
  local bit = 1 << (b - 1) if self._buttons & bit ~= 0 then return false, self._label .. ': the button is already pressed' end
  self._buttons = self._buttons | bit ok, e = mouse_send(self) if not ok then return false, e end
  local guard <close> = setmetatable({}, { __close = function() if self._buttons & bit ~= 0 and self._device then self._buttons = self._buttons & ~bit mouse_send(self) end end })
  hold(self, ms) self._buttons = self._buttons & ~bit return mouse_send(self)
end
function MOUSE:is_connected() return self._device ~= nil end
MOUSE.get_properties = copy
function MOUSE:disconnect() local ok, e = disconnect(self, ('\0'):rep(10)) if ok then self._buttons = 0 end return ok, e end
MOUSE.__gc = function(self) self._busy = nil self:disconnect() end
function mouse.connect(p)
  local m, e = connect(MOUSE, 'hardware mouse', p, { VendorID = 0x5858, ProductID = 6, VersionNumber = 1, Product = 'XXTouch Mouse', Manufacturer = 'XXTouch', Transport = 'USB' }, MOUSE_REPORT)
  if not m then return nil, e end m._buttons = 0 return m
end

local PAD = {} PAD.__index = PAD
-- 32 buttons, the menu input, the four directions, two sticks of 16 bits (Y grows downwards in the report).
local PAD_REPORT = '\x05\x01\x09\x05\xA1\x01' .. '\x05\x09\x19\x01\x29\x20\x15\x00\x25\x01\x75\x01\x95\x20\x81\x02' .. '\x05\x01\x09\x3D\x95\x01\x81\x02\x75\x03\x81\x01' .. '\x75\x01\x05\x01\x09\x90\x09\x91\x09\x92\x09\x93\x95\x04\x81\x02' ..
  '\x09\x01\xA1\x00\x09\x30\x09\x31\x09\x32\x09\x35\x16\x01\x80\x26\xFF\x7F\x75\x10\x95\x04\x81\x02\xC0\xC0'
local PADS = { a = 1, b = 2, x = 3, y = 4, left_shoulder = 5, left_bumper = 5, lb = 5, l1 = 5, right_shoulder = 6, right_bumper = 6, rb = 6, r1 = 6, left_trigger = 7, lt = 7, l2 = 7, right_trigger = 8, rt = 8, r2 = 8,
  left_stick = 9, l3 = 9, right_stick = 10, r3 = 10, l4 = 11, left_paddle = 11, r4 = 12, right_paddle = 12, m1 = 13, m2 = 14, m3 = 15, m4 = 16, start = 33, menu = 33 }
local function pad_clear(self) self._bits, self._dpad, self._axes = 0, 0, { 0, 0, 0, 0 } end
local function pad_send(self) return deliver(self, string.pack('<I4B', self._bits & 0xFFFFFFFF, self._bits >> 32 & 1 | self._dpad << 4) .. string.pack('<i2i2i2i2', table.unpack(self._axes)), true) end
local function pad_set(self, b, on) local bit = 1 << (b - 1) self._bits = on and self._bits | bit or self._bits & ~bit return pad_send(self) end
function PAD:down(b) b = button(b, PADS, 'down') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, true) end
function PAD:up(b) b = button(b, PADS, 'up') local ok, e = ready(self) if not ok then return false, e end return pad_set(self, b, false) end
function PAD:press(b, ms)
  b, ms = button(b, PADS, 'press'), milliseconds(ms, 60) local ok, e = ready(self) if not ok then return false, e end
  if self._bits & 1 << (b - 1) ~= 0 then return false, self._label .. ': the button is already pressed' end
  ok, e = pad_set(self, b, true) if not ok then return false, e end
  local done local guard <close> = setmetatable({}, { __close = function() if not done and self._device then pad_set(self, b, false) end end })
  hold(self, ms) done = true return pad_set(self, b, false)
end
function PAD:set_stick(which, x, y)
  local at = type(which) == 'string' and ({ left = 1, right = 3 })[which:lower()] if not at then error(fmt("bad argument #1 to 'set_stick' ('left' or 'right' expected, got %s)", tostring(which)), 2) end
  for i, v in ipairs { x or false, y or false } do if not finite(v) or v < -1 or v > 1 then error(fmt("bad argument #%d to 'set_stick' (number -1..1 expected, got %s)", i + 1, tostring(v)), 2) end end
  local ok, e = ready(self) if not ok then return false, e end
  self._axes[at], self._axes[at + 1] = floor(x * 32767 + 0.5), floor(-y * 32767 + 0.5) return pad_send(self)
end
function PAD:set_dpad(x, y) x, y = whole(x, 1, 1, 'set_dpad'), whole(y, 2, 1, 'set_dpad') local ok, e = ready(self) if not ok then return false, e end self._dpad = (y > 0 and 1 or 0) | (y < 0 and 2 or 0) | (x > 0 and 4 or 0) | (x < 0 and 8 or 0) return pad_send(self) end
function PAD:reset() local ok, e = ready(self) if not ok then return false, e end pad_clear(self) return pad_send(self) end
function PAD:is_connected() return self._device ~= nil end
PAD.get_properties = copy
function PAD:disconnect() local ok, e = disconnect(self, ('\0'):rep(13)) if ok then pad_clear(self) end return ok, e end
PAD.__gc = function(self) self._busy = nil self:disconnect() end
function gamepad.connect(p)
  local g, e = connect(PAD, 'hardware gamepad', p, { VendorID = 0x5858, ProductID = 7, VersionNumber = 1, Product = 'XXTouch Gamepad', Manufacturer = 'XXTouch', Transport = 'USB' }, PAD_REPORT)
  if not g then return nil, e end pad_clear(g) return g
end

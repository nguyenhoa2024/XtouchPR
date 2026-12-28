-- IOHIDEvent*: every argument arrives in its place, values that cannot be used are errors that name the argument. The functions of the system are those of tests/ffi/mockhid.c.
local function eq(a, b, n) if a ~= b then error((n and n .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function fails(want, f, ...) local ok, e = pcall(f, ...) eq(ok, false, want) if not tostring(e):find(want, 1, true) then error(tostring(e) .. '\n  expected: ' .. want, 2) end end
local KEY, FINGER = 3, 11
local function at(kind, i) return kind << 16 | i end

local k = IOHIDEventCreateKeyboardEvent(nil, 77, 7, 4, true, 0)
eq(IOHIDEventGetType(k), KEY) eq(IOHIDEventGetTimeStamp(k), 77) eq(IOHIDEventGetIntegerValue(k, at(KEY, 0)), 7) eq(IOHIDEventGetIntegerValue(k, at(KEY, 1)), 4) eq(IOHIDEventGetIntegerValue(k, at(KEY, 2)), 1)
eq(IOHIDEventGetIntegerValue(IOHIDEventCreateKeyboardEvent(nil, 1, 7, 4, false), at(KEY, 2)), 0, 'the options may be left out')
eq(IOHIDEventGetIntegerValue(k, at(FINGER, 1)), 0, 'field of another kind of event')

-- after the kind: mask, buttons, index, identity (the order of the newest original, 28 Dec 2026)
local hand = IOHIDEventCreateDigitizerEvent(nil, 5, 3, 99, 1, 2, 4, 0.1, 0.2, 0.3, 0.4, 0.5, true, false, 0)
for i, v in pairs { [0] = 0.1, 0.2, 0.3, 1, 3, 2, 4, 99, 1, 0, 0.4, 0.5 } do eq(IOHIDEventGetFloatValue(hand, at(FINGER, i)), v + 0.0, 'digitizer field ' .. i) end
local finger = IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 6, 1, 2, 3, 0.25, 0.5, 0.75, 0.1, 90, 5, 6, 0.7, 0.8, 0.9, true, true, 0)
for i, v in pairs { [0] = 0.25, 0.5, 0.75, [5] = 1, [6] = 2, [7] = 3, [8] = 1, [9] = 1, [10] = 0.1, [12] = 90, [19] = 0.7, [20] = 0.8, [21] = 0.9, [22] = 6, [23] = 5 } do eq(IOHIDEventGetFloatValue(finger, at(FINGER, i)), v + 0.0, 'finger field ' .. i) end

-- children and parent
eq(#IOHIDEventGetChildren(hand), 0) eq(IOHIDEventGetParent(finger), int_to_pointer(0)) eq(select('#', IOHIDEventAppendEvent(hand, finger, 0)), 0) eq(#IOHIDEventGetChildren(hand), 1) eq(IOHIDEventGetChildren(hand)[1], finger) eq(IOHIDEventGetParent(finger), hand)
local second = IOHIDEventCreateDigitizerFingerEventWithQuality(nil, 6, 2, 3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, false, false, 0) IOHIDEventAppendEvent(hand, second) eq(#IOHIDEventGetChildren(hand), 2)
eq(select('#', IOHIDEventRemoveEvent(hand, finger, 0)), 0) eq(#IOHIDEventGetChildren(hand), 1) eq(IOHIDEventGetChildren(hand)[1], second) eq(IOHIDEventGetParent(finger), int_to_pointer(0)) IOHIDEventRemoveEvent(hand, finger) eq(#IOHIDEventGetChildren(hand), 1, 'removed twice')

-- values, with and without options (the stand-in adds 1000 for each option, so that a lost one is seen)
local X, Y = at(FINGER, 0), at(FINGER, 1)
eq(select('#', IOHIDEventSetFloatValue(finger, X, 0.125)), 0) eq(IOHIDEventGetFloatValue(finger, X), 0.125) eq(IOHIDEventGetFloatValueWithOptions(finger, X, 2), 2000.125) fails('bad argument #3', IOHIDEventGetFloatValueWithOptions, finger, X)
IOHIDEventSetFloatValueWithOptions(finger, Y, 0.5, 1) eq(IOHIDEventGetFloatValue(finger, Y), 1000.5) IOHIDEventSetFloatValueWithOptions(finger, Y, 0.5, 0) eq(IOHIDEventGetFloatValue(finger, Y), 0.5) IOHIDEventSetFloatValue(finger, X, 3) eq(math.type(IOHIDEventGetFloatValue(finger, X)), 'float')
IOHIDEventSetIntegerValue(k, at(KEY, 1), 40) eq(IOHIDEventGetIntegerValue(k, at(KEY, 1)), 40) eq(math.type(IOHIDEventGetIntegerValue(k, at(KEY, 1))), 'integer') eq(IOHIDEventGetIntegerValueWithOptions(k, at(KEY, 1), 3), 3040)
IOHIDEventSetIntegerValueWithOptions(k, at(KEY, 1), 41, 0) eq(IOHIDEventGetIntegerValue(k, at(KEY, 1)), 41) IOHIDEventSetIntegerValueWithOptions(k, at(KEY, 1), 41, 1) eq(IOHIDEventGetIntegerValue(k, at(KEY, 1)), 1041) IOHIDEventSetIntegerValue(k, at(KEY, 1), -1) eq(IOHIDEventGetIntegerValue(k, at(KEY, 1)), -1)
eq(IOHIDEventGetEventFlags(k), 0) eq(select('#', IOHIDEventSetEventFlags(k, 0x10001)), 0) eq(IOHIDEventGetEventFlags(k), 0x10001) IOHIDEventSetSenderID(k, 0x7fffffffffffffff) eq(IOHIDEventGetSenderID(k), math.maxinteger) IOHIDEventSetTimeStamp(k, 12) eq(IOHIDEventGetTimeStamp(k), 12)

-- data: bytes, also none and zero bytes inside
eq(IOHIDEventGetAttributeData(k), '') eq(IOHIDEventGetAttributeDataLength(k), 0) eq(IOHIDEventGetAttributeDataPtr(k), int_to_pointer(0)) eq(select('#', IOHIDEventSetAttributeData(k, 'a\0b\255')), 0) eq(IOHIDEventGetAttributeData(k), 'a\0b\255') eq(IOHIDEventGetAttributeDataLength(k), 4)
eq(type(IOHIDEventGetAttributeDataPtr(k)), 'userdata') IOHIDEventSetAttributeData(k, '') eq(IOHIDEventGetAttributeData(k), '') IOHIDEventSetAttributeData(k, 'chữ') eq(IOHIDEventGetAttributeData(k), 'chữ')

-- sending
local client = IOHIDEventSystemClientCreate() eq(type(client), 'userdata') eq(select('#', IOHIDEventSystemClientDispatchEvent(client, k)), 0) eq(IOHIDEventGetEventFlags(k), 0x18001, 'the event reached the client') eq(type(IOHIDEventSystemClientCreate(nil)), 'userdata')

-- watching: a handle as the newest original gives (asked 28 Dec 2026); after release nothing arrives any more
do
  local n, got = 0
  local function send(want) IOHIDEventSystemClientDispatchEvent(client, k) for _ = 1, 400 do if want and n >= want then break end sys.msleep(want and 10 or 1) end end
  local h = hid_event_register_callback(nil, function(e) n = n + 1 got = e end) local mt = debug.getmetatable(h)
  eq(type(h), 'userdata') eq(mt.__name, '_LuaHIDEventCallbackHandle') eq(type(mt.__gc), 'function') eq(type(mt.__index), 'table') eq(type(h.release), 'function') eq(tostring(h):match('^userdata: 0x') ~= nil, true)
  send(1) eq(n, 1, 'the function was called') eq(got, k)
  eq(select('#', h:release()), 0) eq(select('#', h:release()), 0, 'twice') send() eq(n, 1, 'nothing after release')
  fails('_LuaHIDEventCallbackHandle expected, got number', h.release, 5) fails('_LuaHIDEventCallbackHandle expected, got no value', h.release)
  hid_event_register_callback(nil, function() n = n + 10 end) collectgarbage() collectgarbage() send() eq(n, 1, 'a handle that was not kept lets its function go')
  fails('bad argument #2', hid_event_register_callback, nil) fails('bad argument #2', hid_event_register_callback, nil, 5) fails('bad argument #2', hid_event_register_callback)
end

-- wrong arguments
local one = { 'IOHIDEventGetType', 'IOHIDEventGetParent', 'IOHIDEventGetChildren', 'IOHIDEventGetEventFlags', 'IOHIDEventGetSenderID', 'IOHIDEventGetTimeStamp', 'IOHIDEventGetAttributeData', 'IOHIDEventGetAttributeDataLength', 'IOHIDEventGetAttributeDataPtr' }
for _, n in ipairs(one) do fails('bad argument #1', _G[n]) fails('bad argument #1', _G[n], nil) fails('bad argument #1', _G[n], {}) end
for _, n in ipairs { 'IOHIDEventSetEventFlags', 'IOHIDEventSetSenderID', 'IOHIDEventSetTimeStamp', 'IOHIDEventSetAttributeData', 'IOHIDEventGetFloatValue', 'IOHIDEventGetFloatValueWithOptions', 'IOHIDEventGetIntegerValue', 'IOHIDEventGetIntegerValueWithOptions', 'IOHIDEventAppendEvent', 'IOHIDEventRemoveEvent' } do
  fails('bad argument #1', _G[n]) fails('bad argument #2', _G[n], k) fails('bad argument #2', _G[n], k, {})
end
for _, n in ipairs { 'IOHIDEventSetFloatValue', 'IOHIDEventSetFloatValueWithOptions', 'IOHIDEventSetIntegerValue', 'IOHIDEventSetIntegerValueWithOptions' } do fails('bad argument #3', _G[n], k, X) fails('bad argument #3', _G[n], k, X, 'x') end
fails('bad argument #3', IOHIDEventSetIntegerValue, k, X, 1.5) fails('bad argument #1', IOHIDEventSystemClientDispatchEvent) fails('bad argument #2', IOHIDEventSystemClientDispatchEvent, client)
fails('bad argument #2', IOHIDEventCreateKeyboardEvent, nil) fails('bad argument #3', IOHIDEventCreateKeyboardEvent, nil, 1) fails('bad argument #8', IOHIDEventCreateDigitizerEvent, nil, 1, 3, 1, 1, 0, 0) fails('bad argument #6', IOHIDEventCreateDigitizerFingerEventWithQuality, nil, 1, 1, 1, 1)

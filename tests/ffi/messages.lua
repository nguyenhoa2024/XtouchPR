-- Registrations of the messaging centre (tests/ffi/messages.c): what is made for a name stays one object however often it is registered, a released or collected handle ends it, a late message is harmless.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local reg, ask = cpdistributed_messaging_center_register_callback, cpdistributed_messaging_center_send_message_and_receive_reply
local function answers(c, m, n) local r = ask(c, m, { n = n }) return r and r.answer end
local h = reg('c1', 'ask', function(name, t) return { answer = name .. t.n + 1 } end) eq(answers('c1', 'ask', 41), 'ask42', 'reply')
eq(select('#', h:release()), 0, 'release') h:release() eq(answers('c1', 'ask', 1), nil, 'after release')
-- one centre does not answer for another; the newest function counts, an old handle takes nothing away from it
local a, b = reg('c1', 'm', function() return { answer = 'one' } end), reg('c2', 'm', function() return { answer = 'two' } end) eq(answers('c1', 'm', 0), 'one', 'first centre') eq(answers('c2', 'm', 0), 'two', 'second centre')
local a2 = reg('c1', 'm', function() return { answer = 'new' } end) eq(answers('c1', 'm', 0), 'new', 'replaced') a:release() eq(answers('c1', 'm', 0), 'new', 'old handle released') a2:release() eq(answers('c1', 'm', 0), nil, 'newest released') eq(answers('c2', 'm', 0), 'two', 'other centre stays') b:release()
-- the function and the registration go with the handle, as in the original
local weak = setmetatable({}, { __mode = 'v' })
do local f = function() return { answer = 1 } end weak.dropped = f reg('c1', 'gone', f) f = function() return { answer = 1 } end weak.held = f h = reg('c1', 'kept', f) end for _ = 1, 3 do collectgarbage() end
eq(weak.dropped, nil, 'function of a collected handle') eq(answers('c1', 'gone', 1), nil, 'collected handle') eq(answers('c1', 'kept', 1), 1, 'kept handle') eq(weak.held ~= nil, true, 'function of a kept handle') h:release() for _ = 1, 3 do collectgarbage() end eq(weak.held, nil, 'function of a released handle')
-- the same message registered and released many times: no new targets; released from inside its own function; late messages
local before, calls = _msg_targets(), 0
for i = 1, 2000 do local x = reg('c1', 'ask', function() calls = calls + 1 return { answer = i } end) if i % 100 == 0 then eq(answers('c1', 'ask', 0), i, 'round') end x:release() end
eq(_msg_targets(), before, 'targets after 2000 registrations') eq(calls, 20, 'calls') _msg_late('ask') eq(calls, 20, 'late message without a function')
h = reg('c1', 'ask', function() h:release() calls = 0 return { answer = 'last' } end) eq(answers('c1', 'ask', 0), 'last', 'released inside') eq(answers('c1', 'ask', 0), nil, 'after that')
h = reg('c1', 'ask', function() calls = calls + 5 end) _msg_late('ask') eq(calls, 5, 'late message finds the present function')
reg('c1', 'left', function() return {} end)
print('messages OK')

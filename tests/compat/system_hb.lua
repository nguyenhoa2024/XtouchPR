-- Rows of docs/HANDBOOK-PARITY.md that were "not possible" before: what the handbook says they answer, with the natives of tests/compat/system_host.h.
local function eq(a, b, m) if a ~= b or math.type(a) ~= math.type(b) then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function err(want, f, ...) local r = table.pack(pcall(f, ...)) eq(r[1], false, want) eq(r[2], want) end
-- sys.user_tracking, sys.personalized_advertising and their setters: boolean, the setter true when the switch is as asked afterwards. The first is kept as its opposite ("forceLimitAdTracking").
eq(sys.user_tracking(), true) eq(sys.personalized_advertising(), true)
eq(sys.set_user_tracking(false), true) eq(sys.user_tracking(), false) eq(sys.personalized_advertising(), true) eq(sys.set_user_tracking(true), true) eq(sys.user_tracking(), true)
eq(sys.set_personalized_advertising(false), true) eq(sys.personalized_advertising(), false) eq(sys.user_tracking(), true) eq(sys.set_personalized_advertising(true), true) eq(sys.personalized_advertising(), true)
err("bad argument #1 to 'sys.set_user_tracking' (boolean expected, got no value)", sys.set_user_tracking) err("bad argument #1 to 'sys.set_personalized_advertising' (boolean expected, got number)", sys.set_personalized_advertising, 1)
-- os.execute is there (a shell of the system, or the built-in one): true, "exit", 0 and the code of a command that fails.
do local ok, how, code = os.execute('true') eq(ok, true) eq(how, 'exit') eq(code, 0) ok, how, code = os.execute('exit 3') eq(ok, false) eq(how, 'exit') eq(code, 3) end
-- sys.toast(text, -1) hides at once and (text, 0..3) takes the orientation; nothing comes back.
eq(select('#', sys.toast('x', -1)), 0) eq(select('#', sys.toast('x', 1)), 0)
-- The version scripts compare is the original's; app.front_pid is a number, 0 for the home screen.
eq(sys.xtversion(), '1.3.8-20260402100402') eq(math.type(app.front_pid()), 'integer') eq(type(app.front_bid()), 'string')
-- A question the system does not know: nil.
eq(sys.mgcopyanswer('NoSuchQuestion'), nil)

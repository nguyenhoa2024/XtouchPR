-- mobdebug 0.805: both ends of its protocol. A controller of the test (tests/compat_net/debugd.py) leads a program of ours; then our controller functions lead a debugged side of the test.
-- Expectations: the protocol and the help of the upstream file (github.com/pkulchenko/MobDebug, 0.805).
local P = assert(tonumber(os.getenv 'DEBUGD_PORT')) local socket = require 'socket'
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function has(s, part, n) if not tostring(s):find(part, 1, true) then error(('%s: no %q in %s'):format(n, part, tostring(s):sub(1, 900)), 2) end end
local function plan(t) local c = assert(socket.connect('127.0.0.1', P)) c:settimeout(20) c:send(json.encode(t) .. '\n') eq(c:receive(), 'ready', 'peer')
  return function() local s = assert(c:receive()) c:close() local r = json.decode(s) for i, v in ipairs(r) do if type(v) == 'table' then error('peer, wait ' .. i .. ': ' .. v.error, 2) end end return r end end
local M = require 'mobdebug' local said local real = print     -- the module prints with a print of its own (Lua/compat/chunk.c): what handle says is asked for with its option verbose
local function hear(command, peer) said = {} local r = table.pack(M.handle(command, peer, { verbose = function(...) local o = {} for i = 1, select('#', ...) do o[i] = tostring((select(i, ...))) end said[#said + 1] = table.concat(o, '\t') end })) said = table.concat(said, '\n') return table.unpack(r, 1, r.n) end
-- outside a session
eq(M.basedir(), '', 'basedir') eq(M.basedir '/w/', '/w/', 'basedir set') eq(M.basedir(), '/w/', 'basedir kept') eq(M.basedir(nil), '/w/', 'basedir nil') M.basedir ''
eq(select('#', M.on()), 0, 'on') eq(select('#', M.off()), 0, 'off') eq(debug.gethook(), nil, 'no hook without a session') eq(select('#', M.done()), 0, 'done') eq(M.output('stdout', 'x'), nil, 'output without a session')
local c, e = M.connect('127.0.0.1', P + 9) eq(c, nil, 'connect, closed port') eq(e, 'connection refused', 'connect, reason') eq(M.start('127.0.0.1', P + 9), nil, 'start, closed port') eq(M.loop('127.0.0.1', P + 9), false, 'loop, closed port') eq(M.scratchpad('127.0.0.1', P + 9), false, 'scratchpad, closed port')
do local w = plan { steps = { { 'wait', 'hello' }, { 'send', 'back\n' } } } local s = assert(M.connect('127.0.0.1', P + 1)) s:send 'hello' eq(s:receive(), 'back', 'connect') w() s:close() end

-- start: the program is led by the controller. '\12' is the end of a line inside a command.
local OK = { 'wait', '200 OK' } local function say(s) return { 'send', s .. '\n' } end local function W(s) return { 'wait', s } end
M.setbreakpoint('prog.lua', 5) M.setbreakpoint('prog.lua', 6) M.removebreakpoint('prog.lua', 6)
local PROGRAM = "local up = 'outer'\nlocal function work(a)\n  local sum = a + 1\n  local more = up\n  sum = sum + 0\n  return sum, more\nend\nlocal x, y = work(1)\nprint('said', x)\nx = x + 0\nx = x + 0\nreturn x, y\n"
local ended = plan { steps = { say 'BASEDIR /w/', OK, say 'RUN', OK, W '202 Paused prog.lua 5\n', say 'EXEC return sum, up', W '200 OK ', W '\n', W 'outer', say 'EXEC sum = 40', OK, W '\n', say 'STACK', W '200 OK ', W '\n', say 'EXEC )(', W '401 Error in Expression', say 'EXEC', W '400 Bad Request',
  say 'DELB prog.lua 5', OK, say 'SETB prog.lua', W '400 Bad Request', say 'OVER', OK, W '202 Paused prog.lua 6', say 'OUTPUT stdout c', OK, say 'SETW x == 40', W '200 OK 1', say 'RUN', OK, W '203 Paused prog.lua 9 1', say 'DELW 1', OK, say 'DELW 7', W '400 Bad Request', say 'STEP', OK, W '204 Output stdout 10\n"said"\t40', W '202 Paused prog.lua 10', say 'OUTPUT stdout d', OK,
  say 'NONSENSE', W '400 Bad Request', say 'RUN', OK, W 'direct', { 'send', 'DONE\n' } } }
eq(M.start('127.0.0.1', P + 1), true, 'start') eq(M.start('127.0.0.1', P + 1), nil, 'start, already running')
local fine, x, y = pcall(assert(load(PROGRAM, '@/w/prog.lua'))) if not fine then ended() error(x) end eq(x, 40, 'the program goes on with the changed value') eq(y, 'outer', 'and the rest')
M.off() eq(debug.gethook(), nil, 'off') M.on() assert(debug.gethook(), 'on') M.output('stdout', 'direct') M.pause() for i = 1, 20 do local _ = i end M.done() eq(debug.gethook(), nil, 'done') print = real
local g = ended() has(table.concat(g), '204 Output stdout 10\n"said"\t40', 'output') has(table.concat(g), '204 Output stdout 6\ndirect', 'output by hand') has(table.concat(g), 'work', 'STACK')

-- loop and scratchpad: the controller sends the program
local TEXT = "GOT = (GOT or 0) + 1\nlocal z = GOT\n"
local function send(t) return { 'send', 'LOAD ' .. #t .. ' sent.lua\n' .. t } end
ended = plan { steps = { send(TEXT), W '200 OK 0', say 'RUN', OK } } eq(M.loop('127.0.0.1', P + 1), true, 'loop') ended() eq(GOT, 1, 'loop ran the program') M.done()
ended = plan { steps = { send(TEXT), W '200 OK 0', say 'STEP', OK, W '202 Paused sent.lua 2', say 'RUN', OK } } eq(M.scratchpad('127.0.0.1', P + 1), true, 'scratchpad') ended() eq(GOT, 2, 'scratchpad ran it') M.done()

-- handle: the controller's side against a debugged side that answers line by line
local function side(...) local a, o = { ... }, { sent = {} } function o:send(s) self.sent[#self.sent + 1] = s end function o:receive() return table.remove(a, 1) end return o end
local s = side('200 OK', '202 Paused a.lua 7') local f, l = hear('run', s) eq(f .. l, 'a.lua7', 'handle run') eq(s.sent[1], 'RUN\n', 'what it sent') has(said, 'Paused at file a.lua line 7', 'what it said')
s = side('200 OK 5', 'x = 1') s = side '200 OK' f, l = hear('setb a.lua 3', s) eq(s.sent[1], 'SETB a.lua 3\n', 'handle setb') s = side '200 OK' hear('delb a.lua 3', s) eq(s.sent[1], 'DELB a.lua 3\n', 'handle delb')
s = side('200 OK 12', 'return {"7"}') eq((hear('eval 3 + 4', s)), '7', 'handle eval') eq(s.sent[1], 'EXEC return 3 + 4\n', 'handle eval sends') s = side '200 OK 4' hear('setw x', s) has(said, 'Inserted watch exp no. 4', 'handle setw')
s = side '200 OK' hear('basedir /q', s) eq(s.sent[1], 'BASEDIR /q/\n', 'handle basedir') local a, b, why = hear('dance', side()) eq(why, 'Invalid command', 'handle, unknown') a, b, why = hear('', side()) eq(why, 'Empty command', 'handle, empty') a, b, why = hear('load /none/x.lua', side()) eq(why, 'Cannot open file /none/x.lua', 'handle load') hear('help', side()) has(said, 'basedir [<path>]', 'handle help')
a, b, why = hear('step', side('200 OK')) eq(why, false, 'the program has ended') eq(pcall(M.handle), false, 'handle without arguments') eq(select(3, M.handle('dance', side(), { verbose = false })), 'Invalid command', 'handle, quiet') M.basedir ''
-- listen: the controller waits for a program, reads its commands from the keyboard
do local read, write, typed = io.read, io.write, { 'step', 'run' } io.read = function() return table.remove(typed, 1) end io.write = function() end
  ended = plan { connect = 3, steps = { W 'STEP\n', { 'send', '200 OK\n202 Paused far.lua 1\n' }, W 'STEP\n', { 'send', '200 OK\n202 Paused far.lua 2\n' }, W 'RUN\n', { 'send', '200 OK\n' } } } local ok, err = pcall(M.listen, '127.0.0.1', P + 3) io.read, io.write = read, write assert(ok, err) ended() eq(#typed, 0, 'listen took both commands') end
-- coroutines: made after coro() they are followed; moai() only where MOAI is
local before = coroutine.create M.moai() eq(coroutine.create, before, 'moai without MOAI') M.coro() local after = coroutine.create assert(after ~= before, 'coro') M.coro() eq(coroutine.create, after, 'coro a second time') local _, v = coroutine.resume(coroutine.create(function(q) return q * 2 end), 4) eq(v, 8, 'coroutine.create still works')
ended = plan { steps = { say 'BASEDIR /w/', OK, say 'SETB co.lua 2', OK, say 'RUN', OK, W '202 Paused co.lua 2', say 'DONE' }      -- not SETB first: one that comes while the program runs is taken without an answer
} M.start('127.0.0.1', P + 1) coroutine.resume(coroutine.create(load("local q = 1\nq = q + 1\nq = q + 1\nIN_CO = q", '@co.lua'))) ended() eq(IN_CO, 3, 'a break point in a coroutine') M.done() coroutine.create = before
sys.log('DEBUG MOB OK')

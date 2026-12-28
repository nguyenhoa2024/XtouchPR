-- LuaPanda 3.3.1: every function of the module with real arguments, and one whole debugging session with an adapter of the test (tests/compat_net/debugd.py).
-- Expectations: the protocol and the comments of the upstream file (github.com/Tencent/LuaPanda, 3.3.1), json and base64 from the engine's own modules.
local P = assert(tonumber(os.getenv 'DEBUGD_PORT')) local socket = require 'socket'
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function has(s, part, n) if not tostring(s):find(part, 1, true) then error(('%s: no %q in %s'):format(n, part, tostring(s):sub(1, 900)), 2) end end
local function plan(t) local c = assert(socket.connect('127.0.0.1', P)) c:settimeout(20) c:send(json.encode(t) .. '\n') eq(c:receive(), 'ready', 'peer')
  return function() local s = assert(c:receive()) c:close() local r = json.decode(s) for i, v in ipairs(r) do if type(v) == 'table' then error('peer, wait ' .. i .. ': ' .. v.error, 2) end end return r end end
local LP = require 'LuaPanda' eq(LP, LuaPanda, 'the module is the global too') eq(debug.getinfo(coroutine.create, 'S').source, '@LuaPanda.lua', 'coroutines are made through it, so that it can stop in them')

do
  local env = { value = 7 }
  local script = assert(load('value = value + 1', '@LuaPanda.lua', 't', env))
  assert(coroutine.resume(coroutine.create(script)))
  eq(env.value, 8, 'named script environment')
  local co = coroutine.create(function() panda_shared_test = 9 end)
  assert(coroutine.resume(co))
  eq(panda_shared_test, 9, 'shared globals')
  panda_shared_test = nil
end

-- texts and paths
eq(LP.trim '  a b\t\n', 'a b', 'trim') eq(LP.trim '', '', 'trim empty') eq(pcall(LP.trim), false, 'trim nil')
eq(table.concat(LP.stringSplit('a/b//c', '/'), '|'), 'a|b|c', 'stringSplit') eq(#LP.stringSplit('', '/'), 0, 'stringSplit empty')
eq(LP.revFindString('a.b.c', '.', true), 4, 'revFindString') eq(LP.revFindString('abc', '.', true), nil, 'revFindString none') eq(LP.revSubString('a.b.c', '.', true), 'c', 'revSubString') eq(LP.revSubString('abc', '/', true), nil, 'revSubString none')
eq(LP.genUnifiedPath [[/a\.\b/../c.lua]], '/a/c.lua', 'genUnifiedPath') eq(LP.genUnifiedPath(''), '', 'genUnifiedPath empty') eq(LP.genUnifiedPath(nil), '', 'genUnifiedPath nil')
eq(LP.getFilenameFromPath '/a/b.lua', 'b.lua', 'getFilenameFromPath') eq(LP.getFilenameFromPath(nil), '', 'getFilenameFromPath nil') eq(LP.getFilenameFromPath '/a/', '', 'getFilenameFromPath of a folder')
eq(LP.changePotToSep('a.b.lua', '.lua'), 'a/b.lua', 'changePotToSep') eq(LP.changePotToSep('a.b', '.lua'), 'a.b', 'changePotToSep, other ending') eq(LP.truncatedPath('/x/src/a.lua', 'src/'), 'a.lua', 'truncatedPath') eq(LP.truncatedPath('/x/a.lua', ''), '/x/a.lua', 'truncatedPath, nothing to cut') eq(LP.truncatedPath(nil, 'x'), nil, 'truncatedPath nil')
LP.setCacheFormatPath('@k', '/k.lua') eq(LP.getCacheFormatPath '@k', '/k.lua', 'getCacheFormatPath') eq(LP.getCacheFormatPath(), LP.formatPathCache(), 'the whole cache') eq(LP.formatPathCache()['@k'], '/k.lua', 'formatPathCache') eq(LP.getPath { source = '@k' }, '/k.lua', 'getPath from the cache')
local tmp = os.tmpname() eq(LP.fileExists(tmp), true, 'fileExists') os.remove(tmp) eq(LP.fileExists(tmp), false, 'fileExists, gone')
-- tables
eq(LP.getTableMemberNum { 1, 2, a = 3 }, 3, 'getTableMemberNum') eq(LP.getTableMemberNum {}, 0, 'getTableMemberNum empty') eq(LP.getTableMemberNum(nil), 0, 'getTableMemberNum nil')
local m = LP.getMsgTable('continue', '7') eq(m.cmd .. m.callbackId .. type(m.info), 'continue7table', 'getMsgTable') eq(LP.getMsgTable('x').callbackId, 0, 'getMsgTable, no id')
LP.setCallbackId(12) eq(LP.getCallbackId(), '12', 'getCallbackId') eq(LP.getCallbackId(), '0', 'getCallbackId, taken') LP.setCallbackId('0') LP.setCallbackId(nil) eq(LP.getCallbackId(), '0', 'setCallbackId ignores 0 and nil')
eq(LP.serializeTable({ 5 }, 't'), 't = {\n   [1] = 5;\n};\n', 'serializeTable') eq(assert(load(LP.serializeTable({ a = { 1, 'x' } }, 'got') .. ' return got'))().a[2], 'x', 'serializeTable gives Lua') eq(LP.serializeTable(3, 'n'), 'n = 3', 'serializeTable of a number') has(LP.tools.serializeTable({}), 'PRINT_Table = {};', 'tools.serializeTable')
local loop = {} loop.me = loop has(LP.tools.show(loop, 'l'), 'self reference', 'show of a table in itself') has(LP.tools.show(next, 'f'), ', C function', 'show of a C function')
do local old, seen = print, {} print = function(s) seen[#seen + 1] = s end LP.tools.printTable({ 1 }, 'q') LP.printToConsole('quiet', 0) LP.printToConsole('loud', 2) print = old has(seen[1], 'q = {', 'printTable') eq(seen[#seen], '[LuaPanda] loud', 'printToConsole') eq(#seen, 2, 'printToConsole below the level') end
for _, s in ipairs { '', 'a', 'ab', 'abc', 'xin chào\0\255' } do local b = LP.tools.base64encode(s) eq(b, s:base64_encode(), 'base64encode') eq((LP.tools.base64decode(b)), s, 'base64decode') end
local J = LP.tools.createJson() local r = J.decode(J.encode { list = { 1, 'hai\n"', true }, o = { k = 'v' } }) eq(r.list[2], 'hai\n"', 'json text') eq(r.list[1], '1', 'its numbers stay texts') eq(r.list[3], true, 'json true') eq(r.o.k, 'v', 'json object') eq(J.encode(nil), 'null', 'json nil') eq(J.encode {}, '[]', 'json empty') eq(pcall(J.decode, '{"a"'), false, 'json cut off') eq(J.decode '"\\u0111"', 'đ', 'json unicode')
has(LP.tools.getFileSource(), 'LuaPanda', 'getFileSource')
-- values as the variables window shows them
local w = LP.createWatchedVariableInfo('v', { 1, 2 }) eq(w.name .. w.type, 'vtable', 'createWatchedVariableInfo') has(w.value, '2 Members table: ', 'its value') local ref = LP.getVariableRef(w.variablesReference) eq(#ref, 2, 'getVariableRef') eq(ref[2].name .. ref[2].type .. ref[2].value, '2number2', 'getVariableRef, a member') eq(#LP.getVariableRef('99999'), 0, 'getVariableRef of nothing')
eq(LP.createWatchedVariableInfo('s', 'x').value, '"x"', 'a string has quotes') eq(LP.createWatchedVariableInfo('n', nil).value, 'nil', 'nil') local mt = LP.createWatchedVariableInfo('m', setmetatable({}, { z = 1 })) eq(LP.getVariableRef(mt.variablesReference)[1].name, '_Metatable_', 'the metatable')
do local a, b = 1, 'up' local function f() return a, b end local u = LP.getUpValueVariable(f, true) eq(#u, 2, 'getUpValueVariable') eq(u[2].name .. u[2].value, 'b"up"', 'its value as text') eq(LP.getUpValueVariable(f)[1].value, 1, 'its value itself') eq(#LP.getUpValueVariable(next, true), 0, 'a C function has none') end
marker_of_test = 'here' local found for _, v in ipairs(LP.getGlobalVariable()) do if v.name == 'marker_of_test' then found = v.value end end eq(found, '"here"', 'getGlobalVariable')
eq(LP.findTableVar({ 'a', 'b', '2' }, { b = { 'x', 'y' } }), 'y', 'findTableVar') eq(LP.findTableVar({ 'a', 'q' }, {}), nil, 'findTableVar none') eq(LP.findTableVar('a', {}), nil, 'findTableVar, no table') eq(LP.checkSameNameVar({ { name = 'a' }, { name = 'b' } }, { name = 'b' }), 2, 'checkSameNameVar') eq(LP.checkSameNameVar({}, { name = 'b' }), 0, 'checkSameNameVar none')
eq(LP.setGlobal('marker_of_test', 5), true, 'setGlobal') eq(marker_of_test, 5, 'setGlobal set it') marker_of_test = nil
eq(LP.setVariableValue('', 2, 1), false, 'setVariableValue without a name') eq(LP.setVariableValue('marker_two', 2, 9, 'global'), true, 'setVariableValue global') eq(marker_two, 9, 'its value') marker_two = nil eq(LP.getWatchedVariable('', 2, true), nil, 'getWatchedVariable without a name') eq(LP.getWatchedVariable('x', 2, true), nil, 'getWatchedVariable outside a stop')
local set = LP.createSetValueRetTable('marker_three', 'v', false, 2, nil, 'global') eq(set.success .. set.type .. set.value .. marker_three, 'truestring"v"v', 'createSetValueRetTable') marker_three = nil
eq(type(LP.showEnv()), 'table', 'showEnv') rawset(LP.showEnv(), 'left', 1) LP.clearEnv() eq(rawget(LP.showEnv(), 'left'), nil, 'clearEnv')
eq(LP.processExp { Expression = '1 + 2' }[1].value, '3', 'processExp') eq(LP.processExp { Expression = 'p "x"' }[1].value, '"x"', 'processExp, p') eq(LP.processExp { Expression = ')(' }[1].isSuccess, false, 'processExp of nonsense') eq(LP.processWatchedExp { varName = '2 * 4' }[1].value, '8', 'processWatchedExp') eq(LP.processWatchedExp { varName = 'error()' }[1].isSuccess, 'false', 'processWatchedExp that fails')
-- the stack
do local function me() return LP.getSpecificFunctionStackLevel(me) end eq(LP.getSpecificFunctionStackLevel(next), 0, 'getSpecificFunctionStackLevel, not running') local function outer() local n = LP.getSpecificFunctionStackLevel(outer) return n end eq(math.type(outer()), 'integer', 'getSpecificFunctionStackLevel') assert(math.type(LP.getCurrentFunctionStackLevel()) == 'integer') eq(LP.checkCurrentLayerisLua(1), true, 'checkCurrentLayerisLua') eq(LP.checkCurrentLayerisLua(500), nil, 'checkCurrentLayerisLua, no level') end
-- break points without a session
LP.breaks['/f.lua'] = { ['/f.lua'] = { { line = '3', type = '2' }, { line = '9', type = '1', logMessage = 'passed' } } }
eq(LP.getBreaks(), LP.breaks, 'getBreaks') local one, any = LP.checkHasBreakpoint '/f.lua' eq(one, true, 'checkHasBreakpoint') eq(any, true, 'any break point') eq((LP.checkHasBreakpoint '/g.lua'), false, 'checkHasBreakpoint, other file') eq(LP.checkHasBreakpoint(), true, 'checkHasBreakpoint without a file')
eq(LP.checkfuncHasBreakpoint(1, 5, '/f.lua'), true, 'checkfuncHasBreakpoint') eq(LP.checkfuncHasBreakpoint(4, 8, '/f.lua'), false, 'checkfuncHasBreakpoint, beside') eq(LP.checkfuncHasBreakpoint(1, 5, '/g.lua'), false, 'checkfuncHasBreakpoint, other file')
eq(LP.isHitBreakpoint('/f.lua', '@/f.lua', 3), true, 'isHitBreakpoint') eq(LP.isHitBreakpoint('/f.lua', '@/f.lua', 4), false, 'isHitBreakpoint, beside') eq(LP.isHitBreakpoint('/f.lua', '@/f.lua', 9), false, 'a log point does not stop') eq(LP.checkRealHitBreakpoint('/f.lua', 3), true, 'checkRealHitBreakpoint') LP.fakeBreakPointCache()['/f.lua'] = { '3' } eq(LP.checkRealHitBreakpoint('/f.lua', 3), false, 'checkRealHitBreakpoint, known as false') eq(LP.checkRealHitBreakpoint(nil, 3), true, 'checkRealHitBreakpoint nil')
LP.clearData() eq(next(LP.getBreaks()), nil, 'clearData') eq(next(LP.fakeBreakPointCache()), nil, 'clearData, false hits') eq(next(LP.formatPathCache()), nil, 'clearData, paths')
eq(LP.tryRequireClib('no_such_lib', '/none/?.so'), false, 'tryRequireClib') has(LP.getBaseInfo(), 'Debugger Ver:3.3.1', 'getBaseInfo') has(LP.getBaseInfo(), 'supportREPL:', 'getBaseInfo') has(LP.testBreakpoint(), 'Breakpoint: /f.lua', 'testBreakpoint') has(LP.breakpointTestInfo(), 'BreakPoint Test:', 'breakpointTestInfo')
eq(LP.sockConnect(nil), nil, 'sockConnect nil')

-- a session. The program is a text of its own with a name; the adapter stops in it, looks, changes, walks on.
local function msg(cmd, id, info) return json.encode { cmd = cmd, callbackId = id, info = info } .. '|*|\n' end
local init = { luaFileExtension = 'lua', TempFilePath = '/tmp/', cwd = '/work', logLevel = '1', autoPathMode = 'false', pathCaseSensitivity = 'true', stopOnEntry = 'false', OSType = 'Linux', clibPath = '', useCHook = 'false', adapterVersion = '3.3.1', isNeedB64EncodeStr = 'false', distinguishSameNameFile = 'false', truncatedOPath = '' }
local function repl(id, e) return { 'send', msg('runREPLExpression', id, { Expression = e, stackId = '2' }) }, { 'wait', '"cmd":"runREPLExpression"' }, { 'wait', '|*|\n' } end
local PROGRAM = "local up = 'outer'\nlocal function work(a, b)\n  local sum = a + b\n  sum = sum + 0\n  local text = up .. sum\n  return text\nend\nlocal first = work(1, 2) local main = LuaPanda.isInMain()\nlocal co = coroutine.create(function(x) x = x + 1 coroutine.yield(x) end)\ncoroutine.resume(co, 5)\nreturn first, main\n"
local steps, waits, at, from = {}, 0, {}, {} local function ask(name, ...) from[name] = waits + 1 for _, s in ipairs { ... } do steps[#steps + 1] = s if s[1] == 'wait' then waits = waits + 1 end end at[name] = waits end
local END = { 'wait', '|*|\n' } local function W(cmd) return { 'wait', '"cmd":"' .. cmd .. '"' } end
ask('init', { 'send', msg('initSuccess', '1', init) }, W 'initSuccess', END) ask('bp', { 'send', msg('setBreakPoint', '2', { path = '/work/prog.lua', bks = { { line = 4, type = '0', condition = 'a == 1' } } }) }, W 'setBreakPoint', END)
ask('hit', W 'stopOnBreakpoint', END) ask('locals', { 'send', msg('getVariable', '3', { varRef = '10000', stackId = '2' }) }, W 'getVariable', END) ask('ups', { 'send', msg('getVariable', '4', { varRef = '30000', stackId = '2' }) }, W 'getVariable', END)
ask('watch', { 'send', msg('getWatchedVariable', '5', { varName = 'sum * 10', stackId = '2' }) }, W 'getWatchedVariable', END) ask('sum', repl('6', 'sum')) ask('calls', repl('7', 'LuaPanda.getWatchedVariable("sum", 2, true)[1].value .. "," .. #LuaPanda.getStackTable() .. "," .. tostring(LuaPanda.IsMeetCondition("1 == 1"))'))
ask('info', repl('8', 'LuaPanda.getInfo()')) ask('doctor', repl('9', 'LuaPanda.doctor()'))
ask('set', { 'send', msg('setVariable', '10', { varRef = '10000', stackId = '2', varName = 'sum', newValue = '40' }) }, W 'setVariable', END) ask('gc', { 'send', msg('LuaGarbageCollect', '11', {}) }, W 'refreshLuaMemory', END)
ask('over', { 'send', msg('stopOnStep', '12', {}) }, W 'stopOnStep', END, W 'stopOnStep', END) ask('in', { 'send', msg('stopOnStepIn', '13', {}) }, W 'stopOnStepIn', END, W 'stopOnStepIn', END) ask('out', { 'send', msg('stopOnStepOut', '14', {}) }, W 'stopOnStepOut', END, W 'stopOnStepOut', END)
ask('go', { 'send', msg('setBreakPoint', '15', { path = '/work/prog.lua', bks = json.decode '[]' }) }, W 'setBreakPoint', END, { 'send', msg('continue', '16', { isFakeHit = 'false' }) }, W 'continue', END)
ask('printed', { 'wait', 'said by the script' }, END) ask('mem', W 'refreshLuaMemory', END) ask('code', W 'stopOnCodeBreakpoint', END, { 'send', msg('continue', '17', { isFakeHit = 'false' }) }, W 'continue', END) ask('bye', { 'send', msg('stopRun', '18', {}) }, W 'stopRun', END)
local ended = plan { steps = steps }
LP.start('127.0.0.1', P + 1) eq(select('#', LP.start('127.0.0.1', P + 1)), 0, 'a second start does nothing')
local a, main = assert(load(PROGRAM, '@/work/prog.lua'))() eq(a, 'outer40', 'the program goes on with the changed value') eq(main, select(2, coroutine.running()), 'isInMain')
LP.printToVSCode('said by the script', 2) LP.printToVSCode('too quiet', 0) LP.sendLuaMemory()
-- the hook follows the state
for s, mask in ipairs { 'r', 'cr', 'crl' } do LP.changeHookState(s) local _, k = debug.gethook() eq(#k, #mask, 'changeHookState ' .. s) end
do local co = coroutine.create(function() coroutine.yield() end) LP.changeCoroutineHookState(co, 1) local _, k = debug.gethook(co) eq(k, 'r', 'changeCoroutineHookState') LP.changeCoroutinesHookState(2) _, k = debug.gethook(co) eq(#k, 2, 'changeCoroutinesHookState') LP.changeCoroutineHookState(co, 0) _, k = debug.gethook(co) eq(k, 'r', 'changeCoroutineHookState, waiting for a debugger') end
eq(load('local x = LuaPanda.BP()\nx = { x }\nreturn x[1]\n', '@/work/bp.lua')(), true, 'BP')
local t0 = os.time() repeat socket.sleep(0.02) LP.debugger_wait_msg(0) until select(3, debug.gethook()) == 1000000 or os.time() - t0 > 8 debug.sethook()
local g = ended() local function got(name) return table.concat(g, '', from[name], at[name]) end      -- all messages of a step: the order of the fields is free
has(got 'init', '"debuggerVer":"3.3.1"', 'initSuccess') has(got 'init', '"UseLoadstring":"1"', 'REPL') has(got 'hit', 'prog.lua', 'stopOnBreakpoint') has(got 'hit', '"line":"4"', 'its line')
local function var(s, name, value) for o in s:gmatch '%b{}' do o = o:sub(2) for q in o:gmatch '%b{}' do if q:find('"name":"' .. name .. '"', 1, true) then has(q, value, name) return end end end error('no variable ' .. name .. ' in ' .. s) end
var(got 'locals', 'sum', '"value":"3"') var(got 'locals', 'a', '"value":"1"') var(got 'ups', 'up', 'outer') has(got 'watch', '"value":"30"', 'getWatchedVariable') has(got 'sum', '"value":"3"', 'REPL sum') has(got 'calls', '3,', 'calls at the stop') has(got 'calls', ',true', 'IsMeetCondition')
has(got 'info', 'Breaks Info', 'getInfo') has(got 'info', 'Adapter Ver:3.3.1', 'getInfo') has(got 'doctor', 'libpdebug', 'doctor') has(got 'set', '"success":"true"', 'setVariable') has(got('over'), '"line":"5"', 'step over') has(got('in'), '"line":"6"', 'step in') has(got('out'), 'prog.lua', 'step out') has(got('mem'), 'memInfo', 'sendLuaMemory')

-- state changes on their own, a lost connection, the program as the server
LP.disconnect() eq(debug.gethook(), nil, 'disconnect') LP.changeRunState(0) eq(LP.debugger_wait_msg(0), nil, 'nothing to wait for') eq(LP.receiveMessage(0), false, 'receiveMessage without a session') LP.sendMsg { cmd = 'x', info = {} }
eq(LP.reConnect(), 0, 'reConnect right after a disconnect')
ended = plan { steps = { { 'send', msg('initSuccess', '1', init) }, { 'wait', 'initSuccess' }, { 'wait', '|*|\n' }, { 'wait', 'direct' }, { 'wait', '|*|\n' }, { 'wait', 'with_stack' }, { 'wait', '|*|\n' }, { 'send', msg('stopRun', '2', {}) } } }
-- disconnect() makes a new socket itself: from then on the way back is reConnect(), one second later
socket.sleep(1.1) eq(LP.reConnect(), 1, 'reConnect') debug.sethook() LP.dataProcess(json.encode { cmd = 'unknown', callbackId = '5', info = {} }) eq(LP.getCallbackId(), '5', 'dataProcess keeps the id') LP.sendMsg(LP.getMsgTable 'direct') LP.real_hook_process { source = '=[C]', event = 'call', short_src = '[C]' } LP.debug_hook('return', 1) LP.SendMsgWithStack 'with_stack' ended() debug.sethook() LP.stopAttach()
do local s = assert(socket.tcp()) local wait = plan { steps = { { 'wait', 'by hand' } } } eq(LP.sockConnect(s), 1, 'sockConnect') s:send 'by hand' wait() s:close() end
-- the program as the server
LP.disconnect() eq(LP.reGetSock(), true, 'reGetSock') LP.bindServer('127.0.0.1', P + 4) local c = assert(socket.connect('127.0.0.1', P + 4), 'bindServer listens') c:close() LP.disconnect()
eq(socket.connect('127.0.0.1', P + 4), nil, 'disconnect closes it')
ended = plan { connect = 3, steps = { { 'send', msg('initSuccess', '1', init) }, { 'wait', 'initSuccess' }, { 'wait', '|*|\n' }, { 'send', msg('stopRun', '2', {}) }, { 'wait', 'stopRun' } } }
do local two = package.preload.LuaPanda() two.startServer('127.0.0.1', P + 3) for _ = 1, 400 do if select(3, debug.gethook()) == 1000000 then break end two.debugger_wait_msg(0) socket.sleep(0.005) end debug.sethook() ended() two.stopAttach() eq(select(2, debug.gethook()) or '', '', 'stopAttach takes the hook away') end
-- coroutine.create belongs to the module since it was loaded; a second call changes nothing
local c1 = coroutine.create LP.replaceCoroutineFuncs() eq(coroutine.create, c1, 'replaceCoroutineFuncs, a second time')
debug.sethook() sys.log('DEBUG PANDA OK')

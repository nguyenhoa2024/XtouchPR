-- Answers of the original (Lua 5.3.1 inside, 23 Dec 2026) that plain Lua 5.4 gives differently: the language, its libraries, thread.*.
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' instead of ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return tostring(e):gsub('^.-:%d+: ', '', 1) .. '' end
local function all(...) local t = table.pack(...) for i = 1, t.n do t[i] = (math.type(t[i]) == 'float' and 'f' or '') .. tostring(t[i]) end return table.concat(t, '|') end

-- strings: an empty match right after another one counts, any flag goes with any conversion, no third argument of gmatch
eq(all(('abc'):gsub('%w*', 'x')), 'xx|2') eq(all(('a,b,,c'):gsub('[^,]*', '<%0>')), '<a><>,<b><>,<>,<c><>|7') eq(all((' a b '):gsub('%s*', '_')), '__a__b__|6') eq(all(('one;two;;four'):gsub('([^;]*);?', '[%1]')), '[one][two][][four][]|5') eq(all(('abc'):gsub('b*', 'x')), 'xaxxcx|4') eq(all(('abc'):gsub('', '-')), '-a-b-c-|4')
local o = {} for w in ('a,b'):gmatch('[^,]*') do o[#o + 1] = w end eq(table.concat(o, '|'), 'a||b|') o = {} for w in ('abcdef'):gmatch('%w', 3) do o[#o + 1] = w end eq(#o, 6)
eq(('%+x|%#i|%.3c|%+u|%5q'):format(42, 42, 65, 7, 'x'), '2a|42|A|7|"x"') eq(#('%5s'):format('a\0b'), 5) eq(err(string.format, '%0100d', 1), 'invalid format (width or precision too long)') eq(#('%05s'):format('abc'), 5)
eq(all(string.unpack('z', 'abc')), 'abc|5') eq(all(string.unpack('<i4 z s1', '\1\0\0\0ab\0\2xy')), '1|ab|xy|11')

-- numbers: decimal integers wrap around, strings in arithmetic, for loops
eq(all(14695981039346656037, tonumber('18446744073709551615'), 9223372036854775808), '-3750763034362895579|-1|-9223372036854775808') local h = 14695981039346656037 for c in ('abc'):gmatch('.') do h = (h ~ c:byte()) * 1099511628211 end eq(('%x'):format(h), 'e71fa2190541574b')
eq(all('10' + 5, '0x10' * 1, '3' | 1, '0xff' & 15, -'2', '10' // 3), 'f15.0|f16.0|3|15|f-2.0|f3.0') eq(getmetatable('').__add, nil) getmetatable('').__add = function(a, b) return a .. b end eq('a' + 'b', 'ab') eq('1' + '2', 3.0) getmetatable('').__add = nil
eq(err(function() return '3.5' | 0 end), 'number has no integer representation') eq(err(function() return 'a' + 1 end), 'attempt to perform arithmetic on a string value') eq(err(function() local s = 'x' return s * 2 end), "attempt to perform arithmetic on a string value (local 's')")
eq(err(function() for i = 1, 'x' do end end), "'for' limit must be a number") eq(err(function() for i = {}, 2 do end end), "'for' initial value must be a number") eq(err(function() for k in pairs(nil) do end end), "bad argument #1 to 'pairs' (table expected, got nil)") eq(err(function() for k in nil do end end), 'attempt to call a nil value')
eq(pcall(pairs, 5), false) eq(pcall(ipairs, 'x'), false) eq(err(function() local t = {} t[1]() end), "attempt to call a nil value (field '?')") o = {} for i, v in ipairs(setmetatable({}, { __ipairs = function(t) return function(_, i) if i < 2 then return i + 1, i * 2 end end, t, 0 end })) do o[#o + 1] = v end eq(#o, 2)
eq(err(function() error(404) end), '404') local _, e = pcall(function() error(404) end) eq(type(e), 'string') eq(select(2, pcall(error, 5, 0)), 5) eq(tostring(setmetatable({}, { __name = 'My' })):match('^%a+'), 'table') eq(tostring(setmetatable({}, { __tostring = function() end })), nil)
eq((err(table.unpack, 'x'):gsub("'.-'", "'f'")), "bad argument #1 to 'f' (table expected, got string)") eq((err(table.unpack):gsub("'.-'", "'f'")), "bad argument #1 to 'f' (table expected, got no value)")

-- math.random is random() of the C library
math.randomseed(42) o = {} for i = 1, 6 do o[i] = math.random(1000000) end eq(table.concat(o, ' '), '33470 329965 690636 422487 206266 250129') math.randomseed(1700000000) eq(all(math.random(1, 100), math.random(1, 100), math.random(1, 100)), '14|30|4') math.randomseed(0) eq(all(math.random(1000), math.random(1000)), '269|582') math.randomseed(-5) eq(math.random(1000), 685) math.randomseed(12.9) eq(math.random(1000), 786)
math.randomseed(3) eq(all(math.random(1, 2^40), math.random(0, 2^62)), '617244029953|1037552397351649280') eq(err(math.random, 0), "bad argument #1 to 'math.random' (interval is empty)") math.randomseed(os.time())

-- tables: '#' with holes, order of pairs with integer keys
local function del(n) local q = {} for i = 1, n do q[i] = i end q[n] = nil q[n // 2] = nil return #q end o = {} for n = 1, 20 do o[n] = del(n) end eq(table.concat(o, ' '), '0 0 2 1 4 5 6 3 8 9 10 11 12 13 14 7 16 17 18 19')
eq(all(#{ 1, 2, nil, 4 }, #{ 1, nil, 3 }, #{ nil, nil, 3 }, #{ [1] = 1, [2] = 2, [4] = 4 }, #{ 1, nil, nil, nil, 5 }), '4|3|3|4|5') local q = { 1, 2, 3, 4, 5 } q[2] = nil table.remove(q) eq(#q, 1)
o = {} for k in pairs { [10] = 1, [20] = 2, [30] = 3, [5] = 4, [0] = 5, [-1] = 6, [1] = 7 } do o[#o + 1] = k end eq(table.concat(o, ' '), '0 1 10 20 5 30 -1')
do      -- 40000 random steps, compared with Lua 5.3.1
  local rnd = 777 local function r(n) rnd = (rnd * 1103515245 + 12345) % 2147483648 return rnd // 65536 % n end local n, sum, q = 0, 0, {}
  for step = 1, 40000 do local op = r(12)
    if op < 4 then q[r(24) + 1] = nil elseif op < 6 then q[r(40) + 1] = step elseif op < 7 then q[#q + 1] = step elseif op < 8 then q[#q] = nil elseif op == 8 and r(30) == 0 then q = r(2) == 0 and {} or { 1, 2, nil, 4, 5, nil, 7 }
    elseif op == 9 and r(20) == 0 then q = { r(5), r(5), nil, table.unpack({ 1, 2, 3 }, 1, r(4)) } elseif op == 10 then q[r(4000) - 2000] = r(3) > 0 and step or nil elseif op == 11 then q[r(50) / 4] = r(3) > 0 and step or nil end
    sum = (sum * 31 + #q) % 1000000007 if step % 60 == 0 then for k in pairs(q) do sum = (sum * 31 + math.floor(k * 4)) % 1000000007 end end end
  eq(sum, 126429177)
end

-- labels, os.time, utf8, chunks
eq(load('for i = 1, 2 do for j = 1, 2 do goto c ::c:: end ::c:: end local n = 0 ::a:: n = n + 1 do ::a:: n = n + 1 if n < 5 then goto a end end return n')(), 5) eq(load('local x = 0 ::l:: x = x + 1 if x > 3 then return x end do goto l ::l:: end do local a = 1 local function f() a = a + 1 return a end if x < 3 then goto l end f() do goto m end ::m:: return x * 10 + f() end')(), 33)
eq(load('local n, f = 0 ::l:: n = n + 1 if n > 9 then return "loop" end do local a = 1 f = function() a = a + 1 return a end goto l ::l:: a = a + 5 end return f()')(), 7) eq(select(2, load('break')), '[string "break"]:1: <break> at line 1 not inside a loop')
local d = { year = 2024, month = 14, day = 35, hour = 25 } assert(os.time(d)) eq(all(d.year, d.month, d.day, d.hour, d.min, d.isdst), '2024|14|35|25|nil|nil') eq(err(os.time, { year = 2020, month = 'x', day = 1 }), "field 'month' missing in date table") eq(all(utf8.len('\xed\xa0\x80')), '1')
eq(load(string.dump(function(a) return a * 2 end))(21), 42) file.writes('cy.luac', string.dump(function(...) return 'bin', ... end)) eq(all(loadfile('cy.luac')(1)), 'bin|1') eq(all(dofile('cy.luac')), 'bin') eq(loadfile('cy.luac', 't'), nil) package.path = './?.luac;' .. package.path eq(require('cy'), 'bin') os.remove('cy.luac')
eq(select(2, load(string.dump(print and function() end):sub(1, -2))), 'binary string: truncated precompiled chunk') eq(select(2, load('\27Lua\0\0\0')), 'binary string: version mismatch in precompiled chunk') eq(select(2, load('return 1', 'n', 'c')), "attempt to load a text chunk (mode is 'c')") eq(err(load), "bad argument #1 to 'load' (function expected, got no value)")

-- the script is a task of a scheduler
eq(coroutine.isyieldable(), true) eq(select(2, coroutine.running()), false) eq(select('#', coroutine.yield(1, 2)), 0) local ran = false thread.dispatch(function() ran = true end) coroutine.yield() eq(ran, true)
local c = coroutine.wrap(function() sys.msleep(20) coroutine.yield('y') return 'end' end) local zeros, last = 0 repeat last = c() if last == 0 then zeros = zeros + 1 sys.msleep(3) end until last ~= 0 eq(last, 'y') assert(zeros > 1) eq(c(), 'end')
c = coroutine.create(function() local id = thread.dispatch(function() sys.msleep(10) end) thread.wait(id) return 'fin' end) eq(all(coroutine.resume(c)), 'true|0') repeat sys.msleep(1) local _, v = coroutine.resume(c) last = v until coroutine.status(c) == 'dead' eq(last, 'fin') eq((('ab'):gsub('.', function(x) sys.msleep(1) return x:upper() end)), 'AB')
local log = {} local function add(...) log[#log + 1] = all(...) end local function flush(want) eq(table.concat(log, ' '), want) log = {} end
local id = thread.timer_start(0.01, function(...) add('T', select('#', ...)) end) sys.msleep(60) eq(thread.timer_stop(id), true) eq(thread.timer_stop(id), false) flush('T|0') thread.timer_start(0.005, function() error('boom') end, function(e) add((e:gsub('^.-:%d+: ', ''))) end) sys.msleep(30) flush('boom')
eq(err(thread.timer_start, 0.05, 5), "bad argument #2(callback) to 'thread.timer_start' (function expected, got number)") eq(err(thread.dispatch, 5), "bad argument #1(callback) to 'thread.dispatch_thread' (function expected, got number)") eq(err(thread.wait, 'x'), "bad argument #1(thread_id) to 'thread.wait' (number expected, got string)") eq(err(thread.wait, 1), 'thread.wait: cannot wait for current thread') eq(err(thread.kill, 'x'), "bad argument #1(thread_id) to 'thread.kill' (number expected, got string)") eq(err(sys.msleep), "bad argument #1(millisecond) to 'sys.msleep' (number expected, got no value)")
for _, stop in ipairs { function() thread.kill() end, function() thread.kill(thread.current_id()) end, function() thread.exit() end, function() thread.timer_stop() end } do thread.wait(thread.dispatch(function() add('1') stop() add('2') end)) flush('1') end
local ev = thread.register_event('cy_q', function(v) add('s', v) return true end) eq(select('#', thread.unregister_event('cy_none', 1)), 1) proc_queue_push('cy_q', 'a') sys.msleep(20) proc_queue_push('cy_q', 'b') sys.msleep(20) add(proc_queue_pop('cy_q')) flush('s|a b') eq(thread.unregister_event('cy_q', ev), true) sys.sleep(-1) sys.sleep('0')

-- names may hold the bytes 0x80-0xBF and 0xE0-0xEF: Chinese and (most) Vietnamese words as names of variables, fields, methods, labels
eq(load('local 变量 = 7 return 变量')(), 7) eq(load('biến = 5 return biến')(), 5) biến = nil eq(load('local t = { 名字 = 3 } function t:测试() return self.名字 + 1 end return t:测试()')(), 4) eq(load('goto 结束 do end ::结束:: return 6')(), 6) eq(load('local \xC3\xA9 = 1'), nil) eq(load('local 😀 = 1'), nil)
-- answers in English and error words of files, alerts
eq(P, nil) local code, h, why = http.get('test://no', 1) eq(code, -1) eq(sys.input_box and pcall(file.unzip, '/no.zip'), false) eq(err(file.unzip, '/no.zip'), "bad argument #2(dst_path) to 'file.unzip' (string expected, got no value)") eq(err(file.zip), "bad argument #1(zip_path) to 'file.zip' (string expected, got no value)")
file.writes('plain', 'x') local ok, text = sys.mkdir_p('plain/a') eq(ok, false) assert(text:find('Domain=NSCocoaErrorDomain Code=512 "The file “plain” couldn’t be saved in the folder “', 1, true) and text:find('NSPOSIXErrorDomain Code=20 "Not a directory"', 1, true), text) eq(select(2, file.unzip('plain', 'z')), 'Error Domain=SSZipArchiveErrorDomain Code=-1 "failed to open zip file" UserInfo={NSLocalizedDescription=failed to open zip file}') os.remove('plain')
eq(all(jbroot(), jbroot('/x'), jbroot(5)), '/|/x|5') eq(err(jbroot, {}), "bad argument #1 to 'jbroot' (string expected, got table)") eq(err(clear.keychain), "bad argument #1 to 'clear.keychain' (string expected, got no value)") eq(sys.alert('x', '1'), 3)

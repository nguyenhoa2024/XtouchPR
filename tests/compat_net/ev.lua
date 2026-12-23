-- require 'ev' with the behaviour of lua-ev's own documentation and tests. (The original has lua-ev on libev; the callbacks' order at equal priority is not defined there either.)
local ev, socket = require 'ev', require 'socket'
local function eq(a, b, w) if a ~= b then error(('%s: got %s, expected %s'):format(w, tostring(a), tostring(b)), 2) end end
local L = ev.Loop.default eq(L:is_default(), true, 'default') eq(ev.Loop.new():is_default(), false, 'new') L:loop() eq(L:depth(), 0, 'an empty loop ends at once')
-- timers: once, repeating, again, daemon, stop inside the callback
local log = {} ev.Timer.new(function(l, t, bits) log[#log + 1] = 'once' eq(l, L, 'loop') eq(bits, ev.TIMEOUT, 'bits') eq(t:is_active(), false, 'over') end, 0.03):start(L)
local n = 0 local rep = ev.Timer.new(function(l, t) n = n + 1 if n == 3 then t:stop(l) log[#log + 1] = 'third' end end, 0.01, 0.02) rep:start(L) eq(rep:is_active(), true, 'active') local idle_daemon = ev.Timer.new(function() end, 60) idle_daemon:start(L, true)
local a = L:update_now() L:loop() local spent = L:update_now() - a eq(n, 3, 'repeats') eq(#log, 2, 'both') assert(spent > 0.03 and spent < 0.4, spent) idle_daemon:stop(L)
local t = ev.Timer.new(function(l, w) w:stop(l) log.again = true end, 5, 0) t:again(L, 0.02) L:loop() eq(log.again, true, 'again') eq(pcall(ev.Timer.new, function() end, 1, -1), false, 'negative repeat') eq(pcall(ev.Timer.new, 5, 1), false, 'no function')
-- sockets, priorities, unloop, errors in a callback do not end the loop
local srv = assert(socket.bind('127.0.0.1', 0)) local _, port = srv:getsockname() local got
local accept accept = ev.IO.new(function(l, w, bits) eq(bits, ev.READ, 'readable') local k = srv:accept() w:stop(l) k:settimeout(0) ev.IO.new(function(l2, w2) got = k:receive() w2:stop(l2) k:close() end, k:getfd(), ev.READ):start(l) end, srv:getfd(), ev.READ) accept:start(L) eq(accept:getfd(), srv:getfd(), 'getfd')
local c = socket.tcp() c:settimeout(0) c:connect('127.0.0.1', port) ev.IO.new(function(l, w, bits) eq(bits, ev.WRITE, 'writable') w:stop(l) c:send('over ev\n') end, c:getfd(), ev.WRITE):start(L) L:loop() eq(got, 'over ev', 'socket') c:close() srv:close()
local order = {} for p = -2, 2 do local w = ev.Timer.new(function() order[#order + 1] = p end, 0) w:priority(p) w:start(L) end L:loop() eq(table.concat(order, ' '), '2 1 0 -1 -2', 'priority')
local bad = 0 ev.Timer.new(function() bad = bad + 1 error('in a callback') end, 0):start(L) ev.Timer.new(function(l) bad = bad + 1 l:unloop() end, 0.03):start(L) local never = ev.Timer.new(function() error('must not run') end, 30) never:start(L) L:loop() eq(bad, 2, 'unloop') never:stop(L)
local closed = socket.tcp() local fd = closed:getfd() closed:close() local e = ev.IO.new(function(l, w, bits) bad = bits end, fd > 0 and fd or 999, ev.READ) e:start(L) L:loop() eq(bad & 0x80000000 ~= 0, true, 'a closed descriptor is reported') eq(e:is_active(), false, 'and dropped')
-- idle, async, clear_pending, callback
local i = 0 local idle idle = ev.Idle.new(function(l) i = i + 1 if i == 5 then idle:stop(l) end end) idle:start(L) L:loop() eq(i, 5, 'idle') local as as = ev.Async.new(function(l, w, bits) i = bits as:stop(l) end) as:start(L) as:send(L) L:loop() eq(i, ev.ASYNC, 'async') local f1, f2 = function() end, function() end local w = ev.Idle.new(f1) eq(w:callback(f2), f1, 'callback') eq(w:callback(), f2, 'callback') w.note = 'own field' eq(w.note, 'own field', 'fields') eq(w:clear_pending(L), 0, 'nothing pending')
-- a file that changes
local p = os.getenv('FTP_TMP') .. '/ev' os.remove(p) local st st = ev.Stat.new(function(l, s) i = s:getdata() s:stop(l) end, p, 1) st:start(L) ev.Timer.new(function() local h = io.open(p, 'w') h:write('abc') h:close() end, 0.05):start(L) L:loop() eq(i.attr.size, 3, 'stat') eq(i.prev.nlink, 0, 'it was not there') eq(i.path, p, 'path') os.remove(p)
-- signals: a harmless one works, those of a crash are refused
local sg sg = ev.Signal.new(function(l, _, bits) i = bits sg:stop(l) end, 28) sg:start(L) ev.Timer.new(function() sys.log('RAISE') end, 0.02):start(L) if os.getenv('EV_RAISE') then L:loop() eq(i, ev.SIGNAL, 'signal') else sg:stop(L) L:loop() end eq(pcall(function() ev.Signal.new(function() end, 11):start(L) end), false, 'SIGSEGV is refused') eq(pcall(ev.Child.new, function() end, 0, false), false, 'only one process')
-- websocket on the loop
local ws = require 'websocket'.client.ev() local text ws:on_open(function() ws:send('on ev') end) ws:on_message(function(_, m) text = m ws:close() end) ws:on_close(function() L:unloop() end) ws:connect('ws://127.0.0.1:' .. os.getenv('HTTP_PORT') .. '/ws', 'chat') ev.Timer.new(function(l) l:unloop() end, 5):start(L, true) L:loop() eq(text, 'on ev', 'websocket')
eq(ev.version(), 4, 'version') assert(ev.object_count() > 0) sys.log('EV OK')

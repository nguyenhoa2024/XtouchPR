-- copas 4.12.0, luamqtt, MobDebug with LuaSocket present. Names and answers: what the ORIGINAL (1.3.8-20261225) printed on 2026-12-25/26.
local function keys(t) local ks = {} for k, v in pairs(t) do ks[#ks + 1] = tostring(k) .. ':' .. type(v):sub(1, 1) end table.sort(ks) return table.concat(ks, ' ') end
local function same(name, got, want) if got ~= want then error(name .. ':\n got  ' .. tostring(got) .. '\n want ' .. tostring(want), 2) end end
for _, n in ipairs { 'copas', 'copas.future', 'copas.semaphore', 'copas.http', 'copas.lock', 'copas.queue', 'copas.timer', 'copas.ftp', 'copas.smtp', 'timerwheel', 'binaryheap', 'mqtt.luasocket', 'mqtt.luasocket-copas', 'mqtt.luasocket_ssl', 'mobdebug' } do assert(type(package.preload[n]) == 'function', n) end
local copas = require 'copas'
same('copas', keys(copas), '_COPYRIGHT:s _DESCRIPTION:s _VERSION:s addnamedthread:f addserver:f addthread:f autoclose:b cancelall:f close:f connect:f debug:t dohandshake:f exit:f exiting:f finished:f flush:f geterrorhandler:f getsocketname:f getthreadname:f gettime:f gettimeouts:f gettraceback:f handler:f issleeping:f loop:f pause:f pauseforever:f receive:f receivePartial:f receivefrom:f receivepartial:f removeserver:f removethread:f running:b send:f sendto:f setErrorHandler:f seterrorhandler:f setsocketname:f setthreadname:f settimeout:f settimeouts:f sleep:f status:f step:f timeout:f useSocketTimeoutErrors:f waitforexit:f wakeup:f wrap:f')
same('copas mt', keys(getmetatable(copas)), '__call:f __index:f')
assert(copas._VERSION == 'Copas 4.12.0' and copas._COPYRIGHT == 'Copyright (C) 2005-2013 Kepler Project, 2015-2026 Thijs Schreijer' and copas._DESCRIPTION == 'Coroutine Oriented Portable Asynchronous Services')
do local a, b, c, d = type(copas.gettime()), copas.exiting(), copas.finished(), copas.running same('copas state', table.concat({ a, tostring(b), tostring(c), tostring(d) }, ' '), 'number nil false false') end
local future = require 'copas.future' same('copas.future', keys(future), 'ERROR:s PENDING:b SUCCESS:b addnamedthread:f addthread:f') same('copas.future mt', keys(getmetatable(future)), '__index:f')
local ok, e = pcall(function() return future.nothing end) assert(not ok and e:find("unknown field 'future.nothing'", 1, true), e)
same('copas.semaphore', keys(require 'copas.semaphore'), '__index:t destroy:f get_count:f get_wait:f give:f new:f release_all:f take:f')
-- NOT THE SAME: the original's copas.http also has MAXHEADERLINE (8192) and MAXHEADERSIZE (65536), limits it added to its own copy (as in its socket.http); copas 4.12.0 as published has none, and ours carries the published file.
same('copas.http', keys(require 'copas.http'), 'PORT:n SSLOPTIONS:s SSLPORT:n SSLPROTOCOL:s SSLVERIFY:s TIMEOUT:n USERAGENT:s getcreatefunc:f open:f parseRequest:f request:f')
do local h = require 'copas.http' assert(h.MAXHEADERLINE == nil and h.MAXHEADERSIZE == nil and h.TIMEOUT == 60 and h.USERAGENT == 'LuaSocket 3.1.0' and h.SSLPROTOCOL == 'tlsv1_2' and h.SSLOPTIONS == 'all' and h.SSLVERIFY == 'none') end
same('copas.lock', keys(require 'copas.lock'), '__index:t destroy:f get:f new:f release:f') same('copas.queue', keys(require 'copas.queue'), '__index:t add_worker:f destroy:f finish:f get_size:f get_workers:f new:f pop:f push:f stop:f')
same('copas.timer', keys(require 'copas.timer'), '__index:t arm:f cancel:f new:f') same('copas.ftp', keys(require 'copas.ftp'), 'command:f get:f parseRequest:f put:f') same('copas.smtp', keys(require 'copas.smtp'), 'send:f')
same('wheel', keys(require('timerwheel').new {}), 'cancel:f clear:f count:f peek:f set:f step:f')
-- futures
do
  local out = {}
  copas.loop(function()
    local f = future.addthread(function(a, b) copas.pause(0.01) return a + b, 'x' end, 1, 2)
    out[#out + 1] = keys(f) out[#out + 1] = keys(getmetatable(f)) out[#out + 1] = tostring(f:try())
    local g = future.addnamedthread('cb_bad', function() error('boom', 0) end)
    local h = future.addthread(function() copas.pause(5) return 1 end)
    local a = table.pack(f:get()) out[#out + 1] = table.concat({ a.n, tostring(a[1]), tostring(a[2]), tostring(a[3]) }, ',')
    local b = table.pack(g:get()) out[#out + 1] = table.concat({ b.n, tostring(b[1]), tostring(b[2]) }, ',')
    local t = table.pack(f:try()) out[#out + 1] = table.concat({ t.n, tostring(t[1]), tostring(t[2]), tostring(t[3]) }, ',')
    local e = table.pack(g:try()) out[#out + 1] = table.concat({ e.n, tostring(e[1]), tostring(e[2]) }, ',')
    out[#out + 1] = tostring(h:cancel()) .. ',' .. tostring(h:cancel()) local c = table.pack(h()) out[#out + 1] = table.concat({ c.n, tostring(c[1]), tostring(c[2]) }, ',')
    out[#out + 1] = copas.getthreadname(g.coro)
  end)
  same('future run', table.concat(out, ' || '), 'coro:t sema:t || __call:f __index:t cancel:f get:f try:f || false || 3,true,3,x || 2,false,boom || 3,true,3,x || 2,error,boom || true,false || 2,false,cancelled || cb_bad')
end
-- semaphore.release_all, exit / waitforexit, cancelall
do
  local sem, out = require 'copas.semaphore', {}
  copas.loop(function() local s1 = sem.new(5, 0, 2) for i = 1, 3 do copas.addthread(function() local ok, e = s1:take(1) out[#out + 1] = i .. ':' .. tostring(ok) .. ':' .. tostring(e) end) end copas.pause(0.01) local r = table.pack(s1:release_all()) out[#out + 1] = 'ra ' .. r.n .. ' ' .. tostring(r[1]) .. ' wait=' .. s1:get_wait() .. ' count=' .. s1:get_count() end)
  same('release_all', table.concat(out, ' '), 'ra 0 nil wait=0 count=0 1:true:nil 2:true:nil 3:true:nil')
  out = {}
  copas.loop(function() copas.addthread(function() copas.waitforexit() out[#out + 1] = 'woke exiting=' .. tostring(copas.exiting()) end) copas.pause(0.01) out[#out + 1] = 'sleeping=' .. tostring(copas.issleeping(coroutine.running())) local r = table.pack(copas.exit()) out[#out + 1] = 'exit n=' .. r.n end)
  same('exit', table.concat(out, ' '), 'sleeping=false exit n=0 woke exiting=true') assert(copas.exiting() == true and copas.finished() == true)
  out = {} local t0 = os.time()
  copas.loop(function() copas.addthread(function() copas.pause(30) out[#out + 1] = 'late' end) copas.pause(0.01) local r = table.pack(copas.cancelall()) out[#out + 1] = 'cancelall n=' .. r.n end)
  same('cancelall', table.concat(out, ' '), 'cancelall n=0') assert(copas.finished() == true and os.time() - t0 < 5)
end
-- luamqtt: the connectors and a client that does not connect
for _, n in ipairs { 'mqtt.luasocket', 'mqtt.luasocket-copas', 'mqtt.luasocket_ssl' } do same(n, keys(require(n)), 'connect:f receive:f send:f settimeout:f shutdown:f') end
do
  local mqtt = require 'mqtt' local c = mqtt.client { uri = '127.0.0.1:1', clean = true, id = 'cb_x' }
  same('mqtt client methods', keys(getmetatable(c)), '__gc:f __index:t __init:f __tostring:f _apply_network_timeout:f _apply_secure:f _assign_packet_id:f _io_iteration:f _ioloop_iteration:f _parse_uri:f _receive_packet:f _send_packet:f _sync_iteration:f acknowledge:f acknowledge_pubcomp:f acknowledge_pubrel:f auth:f close_connection:f disconnect:f handle:f off:f on:f open_connection:f publish:f send_connect:f send_pingreq:f set_ioloop:f start_connecting:f subscribe:f unsubscribe:f')
  same('mqtt client fields', keys(c), '_handling:t _make_packet:f _parse_packet:f _to_remove_handlers:t args:t first_connect:b handlers:t send_time:n')
  assert(c.args.clean == true and c.args.id == 'cb_x' and c.args.keep_alive == 60 and c.args.uri == '127.0.0.1:1' and c.args.version == 4 and type(c.args.connector) == 'table' and tostring(c) == 'mqtt.client{id="cb_x"}')
  assert(tostring(mqtt.client { uri = '127.0.0.1:1', clean = true }):find('^mqtt%.client{id="luamqtt%-v3%-4%-3%-%x+"}$'))
  local ok2, e2 = pcall(mqtt.client, {}) assert(not ok2 and e2:find('mqtt/client.lua:149: expecting uri="..." to create MQTT client', 1, true), e2)
  ok2, e2 = pcall(mqtt.client) assert(not ok2 and e2:find("mqtt/client.lua:95: bad argument #1 to 'pairs' (table expected, got nil)", 1, true), e2)
  same('mqtt ioloop', keys(getmetatable(mqtt.get_ioloop())), '__index:t __init:f add:f can_sleep:f iteration:f remove:f run_until_clients:f')
  -- A broker that is not there: the error handler is told, nothing hangs.
  local failed c = mqtt.client { uri = '127.0.0.1:1', clean = true } c:on('error', function(err) failed = err end) mqtt.run_sync(c) assert(type(failed) == 'string', failed)
end
-- MobDebug
do
  local md = require 'mobdebug'
  same('mobdebug', keys(md), '_COPYRIGHT:s _DESCRIPTION:s _NAME:s _VERSION:s basedir:f checkcount:n connect:f connecttimeout:n coro:f done:f dump:f handle:f line:f listen:f loadstring:f loop:f moai:f off:f on:f onexit:f output:f pause:f port:n removebreakpoint:f scratchpad:f setbreakpoint:f start:f yieldtimeout:n')
  assert(md._VERSION == '0.805' and md._COPYRIGHT == 'Paul Kulchenko' and md._NAME == 'mobdebug' and md.port == 8172 and md.checkcount == 200 and md.yieldtimeout == 0.02 and md.connecttimeout == 2 and debug.gethook() == nil)
  same('mobdebug.line', (md.line({ 1, a = 'b' }):gsub('0x%x+', 'ADDR')), '{1, a = "b"} --[[table: ADDR]]') same('mobdebug.dump', md.dump({ 1 }), 'do local _={1};return _;end')
end
sys.log('OSS OK')

-- mqtt packets, copas, luasocket, yaml, lcurl calls no other test made, sockets only to this process: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
function K(t) if type(t) ~= 'table' then return t end local o = {} for k, v in pairs(t) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end
function T(...) local o = {} for i = 1, select('#', ...) do o[i] = type((select(i, ...))) end return table.concat(o, ' ') end
cp = require 'copas' p4 = require 'mqtt.protocol4' p5 = require 'mqtt.protocol5' pr = require 'mqtt.protocol' so = require 'socket' px = require 'posix'
function H(s) return (tostring(s):gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
function kind(v) return (tostring(v):gsub(': 0x%x+', ''):gsub(' %(0x%x+%)', ''):gsub('0x%x+', 'PTR')) end
-- packs, parses again, shows both
function RT(p, a) local ok, s = pcall(function() return tostring(p.make_packet(a)) end) if not ok then return 'make: ' .. tostring(s):gsub('^[^:]*:%d+: ', '') end local i = 1 local r, e = p.parse_packet(function(n) local x = s:sub(i, i + n - 1) i = i + n return x end) return H(s), e or r and tostring(r) or r end
function RD(s) local i = 1 return function(n) local x = s:sub(i, i + n - 1) i = i + n if #x < n then return false, 'end' end return x end end
function LOOP(f) local r cp.addthread(function() r = table.pack(pcall(f)) end) cp.loop(3) return table.unpack(r or { 'not finished', n = 1 }, 1, r and r.n or 1) end
function PAIR() local l = assert(so.bind('127.0.0.1', 0)) l:settimeout(2) local _, port = l:getsockname() local a = assert(so.connect('127.0.0.1', port)) local b = assert(l:accept()) l:close() a:settimeout(2) b:settimeout(2) return a, b end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
RT(p4, { type = 1, id = 'cli', clean = true }) => "100f00044d515454040200000003636c69" , "CONNECT{clean=true, id=\"cli\", keep_alive=0, type=1, version=4}"
RT(p4, { type = 1, id = 'cli', clean = false, username = 'u', password = 'p', keep_alive = 10, will = { topic = 't', payload = 'x', qos = 1, retain = true } }) => "101b00044d51545404ec000a0003636c69000174000178000175000170" , "CONNECT{clean=false, id=\"cli\", keep_alive=10, password=\"p\", type=1, username=\"u\", version=4, will={payload=\"x\", qos=1, retain=true, topic=\"t\"}}"
RT(p4, { type = 1 }) => "make: expecting .id to be a string with MQTT client id"
RT(p4, { type = 2, sp = true, rc = 0 }) => "20020100" , "CONNACK{rc=0, sp=true, type=2}"
RT(p4, { type = 2, sp = false, rc = 5 }) => "20020005" , "CONNACK{rc=5, sp=false, type=2}"
RT(p4, { type = 3, topic = 'a/b', payload = 'data', qos = 0 }) => "30090003612f6264617461" , "PUBLISH{dup=false, payload=\"data\", qos=0, retain=false, topic=\"a/b\", type=3}"
RT(p4, { type = 3, topic = 'a/b', payload = 'data', qos = 1, retain = true, dup = true, packet_id = 7 }) => "3b0b0003612f62000764617461" , "PUBLISH{dup=true, packet_id=7, payload=\"data\", qos=1, retain=true, topic=\"a/b\", type=3}"
RT(p4, { type = 3, qos = 0 }) => "make: expecting .topic to be a string"
RT(p4, { type = 4, packet_id = 7 }) => "40020007" , "PUBACK{packet_id=7, type=4}"
RT(p4, { type = 5, packet_id = 7 }) => "50020007" , "PUBREC{packet_id=7, type=5}"
RT(p4, { type = 6, packet_id = 7 }) => "62020007" , "PUBREL{packet_id=7, type=6}"
RT(p4, { type = 7, packet_id = 7 }) => "70020007" , "PUBCOMP{packet_id=7, type=7}"
RT(p4, { type = 8, packet_id = 7, subscriptions = { { topic = 'a', qos = 1 }, { topic = 'b/#', qos = 0 } } }) => "820c0007000161010003622f2300" , "SUBSCRIBE{packet_id=7, subscriptions={{qos=1, topic=\"a\"}, {qos=0, topic=\"b/#\"}}, type=8}"
RT(p4, { type = 8, packet_id = 0, subscriptions = {} }) => "make: expecting .packet_id to be a valid Packet Identifier"
RT(p4, { type = 9, packet_id = 7, rc = { 0, 1, 128 } }) => "90050007000180" , "SUBACK{packet_id=7, rc={0, 1, 128}, type=9}"
RT(p4, { type = 10, packet_id = 7, subscriptions = { 'a', 'b' } }) => "a2080007000161000162" , "UNSUBSCRIBE{packet_id=7, subscriptions={\"a\", \"b\"}, type=10}"
RT(p4, { type = 11, packet_id = 7 }) => "b0020007" , "UNSUBACK{packet_id=7, type=11}"
RT(p4, { type = 12 }) => "c000" , "PINGREQ{type=12}"
RT(p4, { type = 13 }) => "d000" , "PINGRESP{type=13}"
RT(p4, { type = 14 }) => "e000" , "DISCONNECT{type=14}"
RT(p4, { type = 15 }) => "make: unexpected protocol4 packet type to make: 15"
RT(p4, {}) => "make: expecting .type number in args"
RT(p4, 5) => "make: expecting args to be a table"
RT(p5, { type = 1, id = 'cli', clean = true, properties = { session_expiry_interval = 5 }, user_properties = { a = 'b' } }) => "101c00044d515454050200000c1100000005260001610001620003636c69" , "CONNECT{clean=true, id=\"cli\", keep_alive=0, properties={session_expiry_interval=5}, type=1, user_properties={a=\"b\"}, version=5}"
RT(p5, { type = 1, id = 'cli', clean = false, username = 'u', password = 'p', will = { topic = 't', payload = 'x', qos = 2, retain = false } }) => "101d00044d51545405d40000000003636c6900000174000178000175000170" , "CONNECT{clean=false, id=\"cli\", keep_alive=0, password=\"p\", properties={}, type=1, user_properties={}, username=\"u\", version=5, will={payload=\"x\", properties={}, qos=2, retain=false, topic=\"t\", user_properties={}}}"
RT(p5, { type = 2, sp = true, rc = 0, properties = { maximum_qos = 1 } }) => "20050100022401" , "CONNACK{properties={maximum_qos=1}, rc=0, sp=true, type=2, user_properties={}}"
RT(p5, { type = 2, sp = false, rc = 0x87 }) => "2003008700" , "CONNACK{properties={}, rc=135, sp=false, type=2, user_properties={}}"
RT(p5, { type = 3, topic = 'a/b', payload = 'data', qos = 0, properties = { content_type = 'x' } }) => "300e0003612f62040300017864617461" , "PUBLISH{dup=false, payload=\"data\", properties={content_type=\"x\"}, qos=0, retain=false, topic=\"a/b\", type=3, user_properties={}}"
RT(p5, { type = 3, topic = 'a/b', payload = 'data', qos = 2, retain = true, packet_id = 7 }) => "350c0003612f6200070064617461" , "PUBLISH{dup=false, packet_id=7, payload=\"data\", properties={}, qos=2, retain=true, topic=\"a/b\", type=3, user_properties={}}"
RT(p5, { type = 4, packet_id = 7, rc = 0 }) => "40020007" , "PUBACK{packet_id=7, properties={}, rc=0, type=4, user_properties={}}"
RT(p5, { type = 5, packet_id = 7, rc = 16 }) => "500400071000" , "PUBREC{packet_id=7, properties={}, rc=16, type=5, user_properties={}}"
RT(p5, { type = 6, packet_id = 7, rc = 0 }) => "62020007" , "PUBREL{packet_id=7, properties={}, rc=0, type=6, user_properties={}}"
RT(p5, { type = 7, packet_id = 7, rc = 0x92 }) => "700400079200" , "PUBCOMP{packet_id=7, properties={}, rc=146, type=7, user_properties={}}"
RT(p5, { type = 8, packet_id = 7, subscriptions = { { topic = 'a', qos = 1, no_local = true, retain_as_published = true, retain_handling = 2 } } }) => "82070007000001612d" , "SUBSCRIBE{packet_id=7, properties={}, subscriptions={{no_local=true, qos=1, retain_as_published=true, retain_handling=2, topic=\"a\"}}, type=8, user_properties={}}"
RT(p5, { type = 9, packet_id = 7, rc = { 0, 1, 0x80, 0x9E } }) => "90070007000001809e" , "SUBACK{packet_id=7, properties={}, rc={0, 1, 128, 158}, type=9, user_properties={}}"
RT(p5, { type = 10, packet_id = 7, subscriptions = { 'a', 'b' } }) => "a209000700000161000162" , "UNSUBSCRIBE{packet_id=7, properties={}, subscriptions={\"a\", \"b\"}, type=10, user_properties={}}"
RT(p5, { type = 11, packet_id = 7, rc = { 0, 17 } }) => "b0050007000011" , "UNSUBACK{packet_id=7, properties={}, rc={0, 17}, type=11, user_properties={}}"
RT(p5, { type = 12 }) => "c000" , "PINGREQ{properties={}, type=12, user_properties={}}"
RT(p5, { type = 13 }) => "d000" , "PINGRESP{properties={}, type=13, user_properties={}}"
RT(p5, { type = 14, rc = 0 }) => "e000" , "DISCONNECT{properties={}, rc=0, type=14, user_properties={}}"
RT(p5, { type = 14, rc = 4, properties = { reason_string = 'bye' } }) => "e00804061f0003627965" , "DISCONNECT{properties={reason_string=\"bye\"}, rc=4, type=14, user_properties={}}"
RT(p5, { type = 15, rc = 0, properties = { authentication_method = 'm' } }) => "f00600041500016d" , "AUTH{properties={authentication_method=\"m\"}, rc=0, type=15, user_properties={}}"
RT(p5, { type = 16 }) => "make: unexpected packet type to make: 16"
RT(p5, { type = 1, id = 'cli', clean = true, properties = { zzz = 5 } }) => "make: unknown property: zzz"
p4.parse_packet(RD('')) => false , "failed to read first byte: end"
p4.parse_packet(RD('\16')) => false , "failed to parse remaining length: end"
p4.parse_packet(RD('\48\5\0\1a')) => false , "failed to read packet data: end"
p5.parse_packet(RD('\0\0')) => false , "unexpected packet type received: 0"
pcall(p4.parse_packet) => false , "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:551: expecting read_func to be a function"
(function() local c = p4.parse_packet(RD(tostring(p4.make_packet { type = 2, sp = false, rc = 5 }))) return c:reason_string(), tostring(c) end)() => "Connection Refused, not authorized" , "CONNACK{rc=5, sp=false, type=2}"
(function() local c = p4.parse_packet(RD(tostring(p4.make_packet { type = 9, packet_id = 1, rc = { 0, 128 } }))) return c:reason_strings(), tostring(c) end)() => {1="Success - Maximum QoS 0", 2="Failure"} , "SUBACK{packet_id=1, rc={0, 128}, type=9}"
(function() local c = p5.parse_packet(RD(tostring(p5.make_packet { type = 9, packet_id = 1, rc = { 0, 128 } }))) return c:reason_strings(), tostring(c) end)() => {1="Granted QoS 0", 2="Unspecified error"} , "SUBACK{packet_id=1, properties={}, rc={0, 128}, type=9, user_properties={}}"
(function() local c = p5.parse_packet(RD(tostring(p5.make_packet { type = 11, packet_id = 1, rc = { 0, 17 } }))) return c:reason_strings(), tostring(c) end)() => {1="Success", 2="No subscription existed"} , "UNSUBACK{packet_id=1, properties={}, rc={0, 17}, type=11, user_properties={}}"
(function() local c = p5.parse_packet(RD(tostring(p5.make_packet { type = 14, rc = 4 }))) return c:reason_string(), tostring(c) end)() => "Disconnect with Will Message" , "DISCONNECT{properties={}, rc=4, type=14, user_properties={}}"
(function() local s = tostring(p4.make_packet { type = 1, id = 'cli', clean = true }) local r, e = pr.parse_packet_connect(RD(s)) return e or tostring(r) end)() => "CONNECT{clean=true, id=\"cli\", keep_alive=0, type=1, version=4}"
(function() local s = tostring(p4.make_packet { type = 1, id = 'cli', clean = true }) local r, e = pr.parse_packet_connect(RD(s), 5) return e or tostring(r) end)() => "expecting protocol version 5 but received 4"
pr.parse_uint8(RD('\5')), pr.parse_uint8(RD('')), pr.parse_uint16(RD('\1\2')), pr.parse_uint32(RD('\0\0\1\0')) => 5 , false , 258 , 256
pr.parse_uint8_0_or_1(RD('\1')), pr.parse_uint8_0_or_1(RD('\5')) => 1 , false , "expecting only 0 or 1 but got: 5"
pr.parse_uint16_nonzero(RD('\0\1')), pr.parse_uint16_nonzero(RD('\0\0')) => 1 , false , "expecting non-zero value"
pr.parse_string(RD('\0\3abc')), pr.parse_string(RD('\0\5abc')) => "abc" , false , "end"
pr.parse_var_length(RD('\172\2')), pr.parse_var_length(RD('\255\255\255\255\1')) => 300 , false , "malformed variable length field data"
pr.parse_var_length_nonzero(RD('\0')), pr.parse_var_length_nonzero(RD('\5')) => false , 5
pr.start_parse_packet(RD('\48\3abc')) => 3 , 0 , {1=1, available=3, read_func=function: PTR}
pr.packet_tostring({ type = 3, topic = 'a', payload = 'b' }) => "PUBLISH{payload=\"b\", topic=\"a\", type=3}"
tostring(pr.combine(pr.make_header(3, 0, 1), 'x')) == '0\1x' => true
type(cp.gettraceback()), type(cp.geterrorhandler()) => "string" , "function"
(function() local t = {} for k, v in pairs(cp.status()) do t[#t + 1] = k .. ':' .. type(v) end table.sort(t) return table.concat(t, ' ') end)() => "active:number inactive:number read:number running:boolean timeout:number timer:number write:number"
LOOP(function() local t0 = so.gettime() cp.sleep(0.05) return so.gettime() - t0 >= 0.045 end) => true , true
LOOP(function() cp.sleep(0) return 'ok' end) => true , "ok"
LOOP(function() cp.pause(0.01) return 'ok' end) => true , "ok"
LOOP(function() local th = cp.addnamedthread('nm', function() cp.pauseforever() end) cp.sleep(0.02) local n = cp.getthreadname(th) cp.removethread(th) cp.sleep(0.01) return n end) => true , "nm"
LOOP(function() cp.setthreadname('me') return cp.getthreadname() end) => true , "me"
LOOP(function() local got local th = cp.addthread(function() cp.pauseforever() got = 'woken' end) cp.sleep(0.01) cp.wakeup(th) cp.sleep(0.02) return got end) => true , "woken"
LOOP(function() local m local th = cp.addthread(function() cp.seterrorhandler(function(e, co, s) m = tostring(e) .. '|' .. type(co) .. '|' .. type(s) end) error('oops', 0) end) cp.sleep(0.03) return m end) => true , "oops|thread|nil"
LOOP(function() local m cp.addthread(function() cp.setErrorHandler(function(e) m = tostring(e) end) error('oops2', 0) end) cp.sleep(0.03) return m end) => true , "oops2"
pcall(cp.sleep, 0) => true
LOOP(function() local a, b = PAIR() local x, y = cp.wrap(a), cp.wrap(b) x:send('hello\n') local l = y:receive('*l') cp.setsocketname('sx', x) local n = cp.getsocketname(x) cp.settimeouts(x, 1, 2, 3) local t = table.pack(cp.gettimeouts and cp.gettimeouts(x)) x:close() y:close() return l, n, table.unpack(t, 1, t.n) end) => true , "hello" , "sx" , 0
LOOP(function() local a, b = PAIR() cp.settimeout(b, 1) b:settimeout(0) a:send('abc') local r = table.pack(cp.receivePartial(b, 100)) a:close() b:close() return table.unpack(r, 1, r.n) end) => true , nil , "timeout" , "abc"
LOOP(function() local a, b = PAIR() b:settimeout(0) cp.settimeout(b, 0.03) local r = table.pack(cp.receive(b, 5)) a:close() b:close() return table.unpack(r, 1, r.n) end) => true , nil , "timeout" , ""
LOOP(function() cp.useSocketTimeoutErrors(true) local a, b = PAIR() b:settimeout(0) cp.settimeout(b, 0.03) local r = table.pack(cp.receive(b, 5)) cp.useSocketTimeoutErrors(false) a:close() b:close() return table.unpack(r, 1, r.n) end) => true , nil , "timeout" , ""
LOOP(function() local a, b = PAIR() local r = cp.flush(a) a:close() b:close() return r end) => true , nil
LOOP(function() local a, b = so.udp(), so.udp() a:setsockname('127.0.0.1', 0) a:settimeout(0) b:settimeout(0) local _, p = a:getsockname() local n = cp.sendto(b, 'dg', '127.0.0.1', p) local d, ip = cp.receivefrom(a, 100) a:close() b:close() return n, d, ip end) => true , f:2.0 , "dg" , "127.0.0.1"
type(cp.step(0)), cp.finished() => "boolean" , true
(function() local q = require('copas.queue').new({ name = 'qq' }) return q.name, q:get_size(), q:push(1), q:push(nil), q:get_size() end)() => "qq" , 0 , true , true , 2
LOOP(function() local q = require('copas.queue').new() q:push('a') q:push('b') local x, y = q:pop(1), q:pop(1) local z, e = q:pop(0.01) return x, y, z, e, q:get_size() end) => true , "a" , "b" , nil , "timeout" , 0
LOOP(function() local q, o = require('copas.queue').new(), {} local w = q:add_worker(function(i) o[#o + 1] = i end) q:push(1) q:push(2) local n = #q:get_workers() q:finish(1) return o, n, type(w), q:push(3) end) => true , {1=1, 2=2} , 1 , "thread" , nil , "destroyed"
LOOP(function() local q = require('copas.queue').new() q:push(1) local a, b = q:stop() local c, d = q:push(2) local e, f = q:pop(0.01) local g, h = q:pop(0.01) return a, b, c, d, e, f, g, h end) => true , true , nil , nil , "stopping" , 1 , nil , nil , "destroyed"
LOOP(function() local q = require('copas.queue').new() q:push(1) local a = q:destroy() local c, d = q:pop(0.01) return a, c, d end) => true , true , nil , "destroyed"
LOOP(function() local l = require('copas.lock').new(0.03) local a, b = l:get() local r = l:release() local c, d = l:release() local x = l:destroy() local e, f = l:get() return type(a), b, r, c, d, x, e, f end) => true , "number" , nil , true , nil , "cannot release a lock not owned" , true , nil , "destroyed"
LOOP(function() local l = require('copas.lock').new(0.02) l:get() local r cp.addthread(function() r = table.pack(l:get()) end) cp.sleep(0.06) return r and r[1], r and r[2] end) => true , nil , nil
LOOP(function() local l = require('copas.lock').new(1, true) l:get() return l:get() ~= nil and l:release(), l:release() end) => true , false , true
LOOP(function() local s = require('copas.semaphore').new(3, 1, 0.02) local a = s:take() local b, c = s:take() local d = s:give(2) local e, f = s:give(5) local g = s:get_count() local h = s:destroy() return a, b, c, d, e, f, g, h, s:take() end) => true , true , nil , "timeout" , true , nil , "too many" , 3 , true , nil , "destroyed"
LOOP(function() local n = 0 local t = require('copas.timer').new { delay = 0.01, recurring = true, callback = function(_, p) n = n + 1 end, params = 'x' } cp.sleep(0.08) local c = t:cancel() == t local k = n cp.sleep(0.03) return n >= 3, c, n == k end) => true , true , true , true
LOOP(function() local n = 0 local t = require('copas.timer').new { delay = 5, callback = function() n = n + 1 end } t:cancel() local a = t:arm(0.01) == t cp.sleep(0.04) return n, a end) => true , 1 , true
pcall(require('copas.timer').new, {}) => false , "/var/mobile/Media/1ferver/lua/copas/timer.lua:126: delay must be greater than or equal to 0"
pcall(require('copas.queue').new, 5) => false , "/var/mobile/Media/1ferver/lua/copas/queue.lua:26: attempt to index a number value (local 'opts')"
require('copas.http').parseRequest and T(require('copas.http').parseRequest('http://a.test/b?c=1')) => "table"
require('copas.ftp').parseRequest('ftp://u:p@h.test/a/b.txt;type=i') => (none)
type(require('copas.http').getcreatefunc and require('copas.http').getcreatefunc({})) => "function"
K(require('copas').debug) => "socket:function start:function stop:function"
(function() local c, d = require('copas').debug, {} local ok = pcall(c.start, function(...) d[#d + 1] = 1 end) LOOP(function() cp.sleep(0.01) end) local s = pcall(c.stop) return ok, s, #d > 0 end)() => true , true , true
kind(so.tcp4()), kind(so.tcp6()), kind(so.udp4()), kind(so.udp6()) => "tcp{master}" , "tcp{master}" , "udp{unconnected}" , "udp{unconnected}"
kind(so.connect4), so.connect4('127.0.0.1', 1) => "function" , nil , "connection refused"
so.connect6('::1', 1) => nil , "connection refused"
so.dns.gethostname() == px.gethostname and true, type(so.dns.gethostname()), so.dns.gethostname():find('%z') => false , "string" , nil
T(so.dns.tohostname('127.0.0.1')) => "string table"
so.dns.tohostname('') => ?
pcall(so.try, nil, 'why'), so.try(1, 2) => false , 1 , 2
so.protect(function() so.try(nil, 'why') end)() => nil , "why"
so.protect(function() return 1, 2 end)() => 1 , 2
so.protect(function() error('x', 0) end)() => ERR "/var/mobile/Media/1ferver/lua/copas.lua:88: x"
(function() local n = 0 local t = so.newtry(function() n = n + 1 end) return so.protect(function() t(nil, 'e') end)(), n end)() => nil , 1
so.choose({ a = function(x) return 'A' .. tostring(x) end })('a', 5) => "A5"
pcall(so.choose({}), 'zz') => false , "[string \"return pcall(so.choose({}), 'zz')\"]:1: unknown key (zz)"
(function() local a, b = PAIR() local s = so.sink('http-chunked', a) s('hello') s('') s(nil) a:close() local r = b:receive('*a') b:close() return r end)() => "5\13\nhello\13\n0\13\n\13\n0\13\n\13\n"
(function() local a, b = PAIR() local s = so.sink('close-when-done', a) local x = table.pack(s('hello')) local y = table.pack(s(nil)) local r = b:receive('*a') b:close() return x[1], y[1], r, kind(a) end)() => f:5.0 , 1 , "hello" , "tcp{client}"
(function() local a, b = PAIR() local s = so.sink('keep-open', a) s('hey') local y = s(nil) a:send('!') a:close() local r = b:receive('*a') b:close() return y, r end)() => 1 , "hey!"
(function() local a, b = PAIR() local s = so.sink('default', a) s('d') a:close() local r = b:receive('*a') b:close() return r end)() => "d"
(function() local a, b = PAIR() a:send('5\r\nhello\r\n0\r\n\r\n') local s = so.source('http-chunked', b, {}) local x, y = s(), s() a:close() b:close() return x, y end)() => "hello" , nil
(function() local a, b = PAIR() a:send('hello') local s = so.source('by-length', b, 5) local x, y = s(), s() a:close() b:close() return x, y end)() => "hello" , nil
(function() local a, b = PAIR() a:send('hello') a:close() local s = so.source('until-closed', b) local x, y = s(), s() return x, y end)() => "hello" , nil
(function() local a, b = PAIR() a:send('zz\r\n') local s = so.source('http-chunked', b, {}) local x, y = s() a:close() b:close() return x, y end)() => nil , "invalid chunk size"
pcall(so.sink, 'zz', 5) => false , "[string \"return pcall(so.sink, 'zz', 5)\"]:1: unknown key (zz)"
type(require('socket.unix')), pcall(function() return kind(require('socket.unix')()) end) => "table" , true , "unixstream{master}"
kind(require('socket.unix').stream and require('socket.unix').stream()), kind(require('socket.unix').dgram and require('socket.unix').dgram()), kind(require('socket.unix').udp and require('socket.unix').udp()) => "unixstream{master}" , "unixdgram{unconnected}" , "unixdgram{unconnected}"
require('socket.smtp').message({ headers = { subject = 'x' }, body = 'b' }) ~= nil => true
(function() local s, o = require('socket.smtp').message({ headers = { subject = 'x', to = 't' }, body = 'b1\nb2' }), {} repeat local c, e = s() if c then o[#o + 1] = c end until not c local t = table.concat(o):lower() return t:find('subject: x') ~= nil, t:find('b1') ~= nil, t:find('mime%-version') ~= nil end)() => true , true , true
(function() local s, o = require('socket.smtp').message({ headers = {}, body = { preamble = 'pre', { body = 'one' }, { headers = { ['content-type'] = 'text/x' }, body = 'two' } } }), {} repeat local c = s() if c then o[#o + 1] = c end until not c local t = table.concat(o) return t:find('one') ~= nil, t:find('two') ~= nil, t:find('multipart/mixed') ~= nil end)() => true , true , true
require('socket.smtp').open('127.0.0.1', 1) => ERR {1="connection refused"}MT
pcall(require('socket.http').open, '127.0.0.1', 1, function() return so.try(so.tcp()) end) => false , {1="connection refused"}MT
require('socket.ftp').open('127.0.0.1', 1) => ERR {1="connection refused"}MT
require('socket.ftp').get('ftp://127.0.0.1:1/x') => nil , "connection refused"
require('socket.ftp').put('ftp://127.0.0.1:1/x', 'abc') => nil , "connection refused"
require('socket.ftp').command({ host = '127.0.0.1', port = 1, command = 'noop' }) => nil , "connection refused"
pcall(require('socket.ftp').get, {}) => true , nil , "missing hostname"
type(require('socket.ftp').genericform), type(require('socket.http').genericform) => "function" , "function"
require('copas.ftp').get({ host = '127.0.0.1', port = 1 }) => nil , "connection refused"
require('zlib').version ~= nil, type(require('zlib').version()) => true , "number"
K(require('yaml').parser and { a = 1 }), type(require('yaml').parser('a: 1')), (function() local e = require('yaml').parser('a: 1')() return e.type end)() => "a:number" , "function" , "STREAM_START"
(function() local o = {} for t in require('yaml').scanner('a: [1]') do o[#o + 1] = t.type end return o end)() => {1="STREAM_START", 10="STREAM_END", 2="BLOCK_MAPPING_START", 3="KEY", 4="SCALAR", 5="VALUE", 6="FLOW_SEQUENCE_START", 7="SCALAR", 8="FLOW_SEQUENCE_END", 9="BLOCK_END"}
(function() local e = require('yaml').emitter() local r = { e.emit { type = 'STREAM_START', encoding = 'UTF8' }, e.emit { type = 'DOCUMENT_START', implicit = true }, e.emit { type = 'SCALAR', value = 'x', plain_implicit = true, quoted_implicit = true }, e.emit { type = 'DOCUMENT_END', implicit = true } } local a, b = e.emit { type = 'STREAM_END' } return r, a, b end)() => {1=true, 2=true, 3=true, 4=true} , true , "x\n"
pcall(require('yaml').parser) => false , "bad argument #1 to 'yaml.parser' (must provide a string argument)"
pcall(require('yaml').scanner, {}) => false , "bad argument #1 to 'yaml.scanner' (must provide a string argument)"
type(require("lcurl").init), kind(require("lcurl.safe").url("http://a.test/")) => "function" , "http://a.test/"
kind(require('lcurl.safe').form()), kind(require('lcurl.safe').share()), kind(require('cURL').multi_init()), kind(require('cURL').share_init()), kind(require('cURL.safe').multi_init()), kind(require('cURL.safe').share_init()) => "LcURL HTTPPost" , "LcURL Share" , "table" , "table" , "table" , "table"
(function() local f = require('lcurl.safe').form() f:add_content('a', 'b') local t = f:get() f:free() return t:find('name="a"', 1, true) ~= nil end)() => true
(function() local u = require('lcurl.safe').url() u:set_url('http://a.test/x?y=1') local r = u:get_host() u:cleanup() return r end)() => "a.test"
require('archive')._read_ref_count(), require('archive')._write_ref_count(), require('archive')._entry_ref_count() => f:0.0 , f:0.0 , f:0.0
K(require('websocket.sync').extend({ state = 'X' })) => ERR "/var/mobile/Media/1ferver/lua/websocket/sync.lua:186: assertion failed!"
type(require('mqtt.client').create), type(require('mqtt.ioloop').create), K(require('mqtt.ioloop').create()) => "function" , "function" , "args:table clients:table running:boolean"
pcall(require('mqtt.client').create) => false , "/var/mobile/Media/1ferver/lua/mqtt/client.lua:95: bad argument #1 to 'pairs' (table expected, got nil)"
kind(require('mqtt.client').create({ uri = 'h.test', clean = true, id = 'x' })):sub(1, 11) => "mqtt.client"
(function() local lib = require('mqtt.luasocket') local l = so.bind('127.0.0.1', 0) l:settimeout(1) local _, p = l:getsockname() local c = { host = '127.0.0.1', port = p } local ok = lib.connect(c) local s = l:accept() local n = lib.send(c, 'hello') local r = s:receive(5) s:send('abc') lib.settimeout(c, 1) local g = lib.receive(c, 3) lib.settimeout(c, 0.01) local x = table.pack(lib.receive(c, 3)) lib.shutdown(c) s:close() l:close() return ok, n, r, g, x[1], x[2] end)() => true , f:5.0 , "hello" , "abc" , nil , "timeout"
require('mqtt.luasocket').connect({ host = '127.0.0.1', port = 1 }) => false , "socket.connect failed: connection refused"
require('mqtt.luasocket_ssl').connect({ host = '127.0.0.1', port = 1, secure_params = {} }) => false , "luasocket connect failed: socket.connect failed: connection refused"
LOOP(function() local lib = require('mqtt.luasocket-copas') local l = so.bind('127.0.0.1', 0) l:settimeout(1) local _, p = l:getsockname() local c = { host = '127.0.0.1', port = p } local ok = lib.connect(c) local s = l:accept() s:settimeout(1) local n = lib.send(c, 'hello') local r = s:receive(5) s:send('abc') pcall(lib.settimeout, c, 1) local g = lib.receive(c, 3) lib.shutdown(c) s:close() l:close() return ok, n, r, g end) => true , true , f:5.0 , "hello" , "abc"
require('mqtt.luasocket-copas').connect({ host = '127.0.0.1', port = 1 }) => false , "socket.connect failed: connection refused"
pcall(require('mqtt').run_ioloop) => true
require('websocket.handshake').upgrade_request({ key = 'k', host = 'h', port = 80, uri = '/', protocols = { 'a' } }) => "GET / HTTP/1.1\13\nHost: h\13\nUpgrade: websocket\13\nConnection: Upgrade\13\nSec-WebSocket-Key: k\13\nSec-WebSocket-Protocol: a\13\nSec-WebSocket-Version: 13\13\n\13\n"
require('serpent').serialize({ 1, a = 'b' }, { compact = true, comment = false, sortkeys = true }) => "{1,a=\"b\"}"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

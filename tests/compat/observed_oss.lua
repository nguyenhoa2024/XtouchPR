-- Open source Lua modules the original (1.3.8-20261225) ships as files in its lua folder; ours carries them inside the program.
-- Names, versions and answers below are what the ORIGINAL printed on 2026-12-25/26 (require(name), then the keys of the table), unless a line says otherwise.
local function keys(t) local ks = {} for k, v in pairs(t) do ks[#ks + 1] = tostring(k) .. ':' .. type(v):sub(1, 1) end table.sort(ks) return table.concat(ks, ' ') end
local function same(name, got, want) if got ~= want then error(name .. ':\n got  ' .. tostring(got) .. '\n want ' .. tostring(want), 2) end end
-- Every name comes from package.preload: nothing depends on files in the home folder.
local NAMES = { 'lyaml.init', 'posix.init', 'spawn.init', 'serpent', 'inspect', 'mbox', 'slaxml', 'slaxdom', 'path', 'path.findfile', 'path.fs', 'path.lfs.fs', 'path.module', 'path.syscall.fs', 'path.win32.fs', 'path.win32.wcs',
  'mqtt', 'mqtt.init', 'mqtt.client', 'mqtt.bit53', 'mqtt.bitwrap', 'mqtt.const', 'mqtt.ioloop', 'mqtt.luasocket', 'mqtt.luasocket-copas', 'mqtt.luasocket_ssl', 'mqtt.ngxsocket', 'mqtt.protocol', 'mqtt.protocol4', 'mqtt.protocol5', 'mqtt.tools',
  'copas', 'copas.future', 'copas.semaphore', 'copas.http', 'timerwheel', 'binaryheap', 'coxpcall', 'mobdebug' }
for _, n in ipairs(NAMES) do assert(type(package.preload[n]) == 'function', 'package.preload: ' .. n) assert(not package.searchpath(n, package.path), 'a file of the name ' .. n .. ' lies in the test folder') end

-- ---------- names with ".init": a second table with the same members ----------
do
  local has, a = pcall(require, 'lyaml') if not has then assert(tostring(a):find("module 'yaml': this build does not contain it", 1, true), a) assert(not pcall(require, 'lyaml.init')) end        -- the PC test program has no libyaml
  local b = has and require 'lyaml.init' if has then assert(not rawequal(a, b)) same('lyaml.init', keys(b), '_VERSION:s dump:f load:f null:t') assert(rawequal(a.null, b.null) and not rawequal(a.load, b.load))
  same('lyaml.init dump', b.dump({ { a = 1 } }), '---\na: 1\n...\n') end
  local p, q = require 'posix', require 'posix.init' assert(not rawequal(p, q) and rawequal(p.getpid, q.getpid) and keys(p) == keys(q) and type(q.version) == 'string')
  if package.preload.spawn then local s, t = require 'spawn', require 'spawn.init' assert(not rawequal(s, t) and not rawequal(s.run, t.run) and rawequal(require 'spawn.init', t)) same('spawn.init', keys(t), 'run:f start:f system:f') end
  local m, n = require 'mqtt', require 'mqtt.init' assert(not rawequal(m, n) and keys(m) == keys(n))
end

-- ---------- coxpcall: the two globals ----------
do
  assert(copcall == nil and coxpcall == nil or package.loaded.coxpcall) local cx = require 'coxpcall'
  assert(rawequal(copcall, pcall) and rawequal(coxpcall, xpcall) and rawequal(cx.pcall, pcall) and rawequal(cx.xpcall, xpcall) and rawequal(cx.running, coroutine.running)) same('coxpcall', keys(cx), 'pcall:f running:f xpcall:f')
end

-- ---------- serpent 0.303 ----------
do
  local serpent = require 'serpent'
  same('serpent', keys(serpent), '_COPYRIGHT:s _DESCRIPTION:s _NAME:s _VERSION:s block:f dump:f line:f load:f serialize:f')
  assert(serpent._VERSION == '0.303' and serpent._COPYRIGHT == 'Paul Kulchenko' and serpent._DESCRIPTION == 'Lua serializer and pretty printer' and serpent._NAME == 'serpent')
  same('serpent.line', (serpent.line({ 1, 2, a = { b = true }, 'x' }):gsub('0x%x+', 'ADDR')), '{1, 2, "x", a = {b = true} --[[table: ADDR]]} --[[table: ADDR]]')
  same('serpent.line', serpent.line({ 1, 2, a = { b = true }, 'x' }, { comment = false }), '{1, 2, "x", a = {b = true}}')
  same('serpent.dump', serpent.dump({ 1, a = 'b' }), 'do local _={[1]=1,a="b"};return _;end')
  same('serpent.block', serpent.block({ 1, a = 'b' }, { comment = false }), '{\n  1,\n  a = "b"\n}')
  local ok, t = serpent.load('{1, a = "b"}') assert(ok == true and t[1] == 1 and t.a == 'b')
end

-- ---------- inspect ----------
-- DIFFERENT ON PURPOSE: in the original require('inspect') answers `true` and nothing else changes (no table, no global): the name is there, the tool is not usable.
-- Ours carries inspect.lua 3.1.3 of its author, so the line `local inspect = require 'inspect'` gives the tool.
do
  local inspect = require 'inspect' assert(inspect._VERSION == 'inspect.lua 3.1.0' and _G.inspect == nil, inspect._VERSION)          -- the file of release 3.1.3 still names itself 3.1.0
  same('inspect', inspect({ 1, 2, a = { b = true } }, { newline = '', indent = '' }), '{ 1, 2,a = {b = true}}')
  same('inspect', inspect({ 1, 2, a = { b = true } }), '{ 1, 2,\n  a = {\n    b = true\n  }\n}') assert(inspect('x') == '"x"' and inspect.inspect(1) == '1')
end

-- ---------- mbox (LuaSocket 3.1.0) ----------
do
  local m = require 'mbox' same('mbox', keys(m), 'parse:f parse_from:f parse_header:f parse_headers:f parse_message:f split_headers:f split_mbox:f split_message:f')
  local msgs = m.parse('From a@b Thu Jan  1 00:00:00 2026\nSubject: hi\nTo: x@y\n\nbody one\n\nFrom c@d Thu Jan  1 00:00:01 2026\nSubject: two\n\nbody two\n')
  assert(#msgs == 2) same('mbox message', keys(msgs[1]), 'body:s headers:t') same('mbox headers', keys(msgs[1].headers), '00:s subject:s to:s') assert(msgs[1].headers.subject == 'hi' and msgs[1].body == 'body one' and msgs[2].headers.subject == 'two')
  local name, addr = m.parse_from('John Doe <john@example.com>') assert(name == 'John Doe' and addr == 'john@example.com')
  local k, v = m.parse_header('Subject: hello world') assert(k == 'Subject' and v == 'hello world')
  local h, b = m.split_message('A: b\nC: d\n\nbody\n') assert(h == 'A: b\nC: d\n' and b == 'body\n')
end

-- ---------- SLAXML 0.8 ----------
do
  local SLAXML = require 'slaxml' same('slaxml', keys(SLAXML), 'VERSION:s _call:t parse:f parser:f') assert(SLAXML.VERSION == '0.8')
  local out = {}
  SLAXML:parser { startElement = function(n) out[#out + 1] = '<' .. n end, attribute = function(n, v) out[#out + 1] = n .. '=' .. v end, text = function(t) out[#out + 1] = 't:' .. t end, closeElement = function(n) out[#out + 1] = '>' .. n end }:parse('<root a="1"><b>hi</b><c/></root>', { stripWhitespace = true })
  same('slaxml parse', table.concat(out, ' '), '<root a=1 <b t:hi >b <c >c >root')
  local D = require 'slaxdom' assert(rawequal(D, SLAXML)) same('slaxdom', keys(D), 'VERSION:s _call:t dom:f parse:f parser:f xml:f')
  local doc = D:dom('<root a="1"><b>hi</b><c/></root>') assert(doc.type == 'document' and doc.root.name == 'root' and doc.root.attr.a == '1' and #doc.root.kids == 2 and doc.root.kids[1].kids[1].value == 'hi')
  same('slaxdom xml', D:xml(doc), '<root a="1"><b>hi</b><c/></root>') local d = D:dom('<r/>') same('slaxdom doc', keys(d), 'kids:t name:s root:t type:s') same('slaxdom el', keys(d.root), 'attr:t el:t kids:t name:s parent:t type:s')
end

-- ---------- lua-path 0.3.1 ----------
do
  local path = require 'path'
  local K = 'DIR_SEP:s IS_WINDOWS:b _COPYRIGHT:s _LICENSE:s _NAME:s _VERSION:s abspath:f adate:f atime:f attrib:f basename:f cdate:f chdir:f copy:f ctime:f currentdir:f dirname:f each:f ensure_dir_end:f exists:f extension:f fullpath:f getatime:f getctime:f getmtime:f getsize:f has_dir_end:f isabs:f isdir:f isempty:f isfile:f isfullpath:f islink:f isunc:f join:f join_:f mdate:f mkdir:f mtime:f new:f normalize:f normalize_sep:f normolize:f normolize_sep:f normpath:f quote:f remove:f remove_dir_end:f remove_impl:f rename:f rmdir:f root:f size:f split:f splitdrive:f splitext:f splitpath:f splitroot:f tmpdir:f tmpname:f touch:f unquote:f user_home:f'
  same('path', keys(path), K) assert(path._VERSION == '0.3.1' and path._COPYRIGHT == 'Copyright (C) 2013-2018 Alexey Melnichuk' and path._NAME == 'path' and path._LICENSE == 'MIT')
  assert(rawequal(path, require 'path.module') and rawequal(require 'path.fs', require 'path.lfs.fs'))
  same('path.fs', keys(require 'path.fs'), 'DIR_SEP:s atime:f attributes:f chdir:f copy:f ctime:f currentdir:f dir:f each:f each_impl:f exists:f foreach:f isdir:f isfile:f islink:f link:f mkdir:f move:f mtime:f remove:f rmdir:f setmode:f size:f symlinkattributes:f tmpdir:f touch:f')
  for _, n in ipairs { 'path.findfile', 'path.win32.fs', 'path.win32.wcs' } do same(n, keys(require(n)), 'load:f') end
  local ok, e = pcall(require, 'path.syscall.fs') assert(not ok and e:find("path/syscall/fs.lua:13: module 'syscall.lfs' not found", 1, true), e)
  assert(path.join('a', 'b', 'c.txt') == 'a/b/c.txt' and path.basename('/x/y/z.lua') == 'z.lua' and path.dirname('/x/y/z.lua') == '/x/y' and path.extension('/x/y/z.lua') == '.lua')
  local a, b = path.splitext('/x/y/z.lua') assert(a == '/x/y/z' and b == '.lua')
  assert(path.normalize('/a/./b/../c//d') == '/a/c/d' and path.isabs('/a') == '/a' and path.isabs('a') == false and path.IS_WINDOWS == false and path.DIR_SEP == '/')
  local w = path.new('\\') assert(type(w) == 'table' and w.DIR_SEP == '\\' and w:join('a', 'b') == 'a\\b')
  local home = os.getenv('HOME') assert(path.isdir(home) == home and path.isfile(home) == false and path.exists('/nonexistent_zz') == false)
end

-- ---------- luamqtt 3.4.3 ----------
do
  local mqtt = require 'mqtt' same('mqtt', keys(mqtt), '_VERSION:s client:f get_ioloop:f run_ioloop:f run_sync:f v311:n v50:n') assert(mqtt._VERSION == '3.4.3' and mqtt.v311 == 4 and mqtt.v50 == 5)
  same('mqtt.client', keys(require 'mqtt.client'), 'create:f') assert(not rawequal(mqtt.client, require('mqtt.client').create))
  for _, n in ipairs { 'mqtt.bit53', 'mqtt.bitwrap' } do same(n, keys(require(n)), 'band:f bor:f lshift:f rshift:f') end
  same('mqtt.const', keys(require 'mqtt.const'), '_VERSION:s v311:n v50:n') same('mqtt.ioloop', keys(require 'mqtt.ioloop'), 'create:f get:f') same('mqtt.tools', keys(require 'mqtt.tools'), 'div:f extract_hex:f hex:f sortedpairs:f')
  if package.preload.socket then for _, n in ipairs { 'mqtt.luasocket', 'mqtt.luasocket-copas', 'mqtt.luasocket_ssl' } do local ok, m = pcall(require, n) if ok then same(n, keys(m), 'connect:f receive:f send:f settimeout:f shutdown:f') else assert(tostring(m):find('socket') or tostring(m):find('ssl'), m) end end end
  local ok, e = pcall(require, 'mqtt.ngxsocket') assert(not ok and e:find("mqtt/ngxsocket.lua:7: attempt to index a nil value (global 'ngx')", 1, true), e)
  same('mqtt.protocol', keys(require 'mqtt.protocol'), 'check_packet_id:f check_qos:f combine:f connack_packet_mt:t connack_rc:t make_header:f make_string:f make_uint16:f make_uint16_nonzero:f make_uint32:f make_uint8:f make_uint8_0_or_1:f make_var_length:f make_var_length_nonzero:f max_variable_length:n next_packet_id:f packet_id_required:f packet_mt:t packet_tostring:f packet_type:t parse_packet_connect:f parse_packet_connect_input:f parse_string:f parse_uint16:f parse_uint16_nonzero:f parse_uint32:f parse_uint8:f parse_uint8_0_or_1:f parse_var_length:f parse_var_length_nonzero:f start_parse_packet:f')
  same('mqtt.protocol4', keys(require 'mqtt.protocol4'), '_parse_packet_connect_continue:f make_packet:f parse_packet:f suback_packet_mt:t suback_rc:t')
  same('mqtt.protocol5', keys(require 'mqtt.protocol5'), '_parse_packet_connect_continue:f disconnect_packet_mt:t disconnect_rc:t make_packet:f parse_packet:f suback_packet_mt:t suback_rc:t unsuback_packet_mt:t unsuback_rc:t')
  local T, P, P4 = require 'mqtt.tools', require 'mqtt.protocol', require 'mqtt.protocol4' assert(T.hex('ab\1') == '616201' and T.div(7, 2) == 3) local hi, lo = P.make_uint16(258):byte(1, -1) assert(hi == 1 and lo == 2)
  assert(T.hex(tostring(P4.make_packet { type = P.packet_type.PINGREQ })) == 'C000')
  -- A client object without connecting (needs the socket module only for the default connector).
  local okc, c = pcall(mqtt.client, { uri = '127.0.0.1:1', clean = true, id = 'cb_x' })
  if okc then
    same('mqtt client methods', keys(getmetatable(c)), '__gc:f __index:t __init:f __tostring:f _apply_network_timeout:f _apply_secure:f _assign_packet_id:f _io_iteration:f _ioloop_iteration:f _parse_uri:f _receive_packet:f _send_packet:f _sync_iteration:f acknowledge:f acknowledge_pubcomp:f acknowledge_pubrel:f auth:f close_connection:f disconnect:f handle:f off:f on:f open_connection:f publish:f send_connect:f send_pingreq:f set_ioloop:f start_connecting:f subscribe:f unsubscribe:f')
    same('mqtt client fields', keys(c), '_handling:t _make_packet:f _parse_packet:f _to_remove_handlers:t args:t first_connect:b handlers:t send_time:n')
    assert(c.args.clean == true and c.args.id == 'cb_x' and c.args.keep_alive == 60 and c.args.uri == '127.0.0.1:1' and c.args.version == 4 and type(c.args.connector) == 'table' and tostring(c) == 'mqtt.client{id="cb_x"}')
    assert(tostring(mqtt.client { uri = '127.0.0.1:1', clean = true }):find('^mqtt%.client{id="luamqtt%-v3%-4%-3%-%x+"}$'))
    local ok2, e2 = pcall(mqtt.client, {}) assert(not ok2 and e2:find('mqtt/client.lua:149: expecting uri="..." to create MQTT client', 1, true), e2)
    ok2, e2 = pcall(mqtt.client) assert(not ok2 and e2:find("mqtt/client.lua:95: bad argument #1 to 'pairs' (table expected, got nil)", 1, true), e2)
    local l = mqtt.get_ioloop() same('mqtt ioloop', keys(getmetatable(l)), '__index:t __init:f add:f can_sleep:f iteration:f remove:f run_until_clients:f')
  else assert(tostring(c):find('socket'), c) end
end

-- ---------- timerwheel: clear ----------
do
  local tw = require 'timerwheel' same('timerwheel', keys(tw), 'new:f') same('wheel', keys(tw.new { now = os.time }), 'cancel:f clear:f count:f peek:f set:f step:f')
  local t, n = 0, 0 local w = tw.new { now = function() return t end } local id = w:set(5, function() n = n + 1 end) w:set(500, function() n = n + 1 end) assert(w:count() == 2)
  assert(select('#', w:clear()) == 0 and w:count() == 0 and w:peek(1000) == nil and w:cancel(id) == false) assert(type(w:set(5, function() n = n + 10 end)) == 'number' and w:count() == 1)
  t = 6 w:step() assert(n == 10 and w:count() == 0, n) local e = tw.new { now = os.time } assert(select('#', e:clear()) == 0 and e:count() == 0)
  local got w:set(1, function(a) got = a end, 'arg') t = 8 w:step() assert(got == 'arg')
end

-- ---------- MobDebug 0.805 ----------
do
  local ok, md = pcall(require, 'mobdebug')
  if ok then
    same('mobdebug', keys(md), '_COPYRIGHT:s _DESCRIPTION:s _NAME:s _VERSION:s basedir:f checkcount:n connect:f connecttimeout:n coro:f done:f dump:f handle:f line:f listen:f loadstring:f loop:f moai:f off:f on:f onexit:f output:f pause:f port:n removebreakpoint:f scratchpad:f setbreakpoint:f start:f yieldtimeout:n')
    assert(md._VERSION == '0.805' and md._COPYRIGHT == 'Paul Kulchenko' and md._NAME == 'mobdebug' and md.port == 8172 and md.checkcount == 200 and md.yieldtimeout == 0.02 and md.connecttimeout == 2)
    same('mobdebug.line', (md.line({ 1, a = 'b' }):gsub('0x%x+', 'ADDR')), '{1, a = "b"} --[[table: ADDR]]') same('mobdebug.dump', md.dump({ 1 }), 'do local _={1};return _;end')
  else assert(tostring(md):find('socket'), md) end                                                -- mobdebug asks for `socket` when it is loaded
end

-- ---------- LuaPanda 3.3.1 (only in programs that link Lua/luapanda) ----------
if package.preload.LuaPanda then
  local lp = require 'LuaPanda' assert(rawequal(lp, LuaPanda) and lp.getBaseInfo():match('Debugger Ver:[%d%.]+') == 'Debugger Ver:3.3.1')
  same('LuaPanda.tools', keys(lp.tools), 'base64decode:f base64encode:f createJson:f getFileSource:f printTable:f serializeTable:f show:f')
  local n = 0 for k, v in pairs(lp) do n = n + 1 end assert(n == 83 and type(lp.start) == 'function' and type(lp.BP) == 'function' and type(lp.breaks) == 'table' and type(lp.curStackId) == 'number', n)
end

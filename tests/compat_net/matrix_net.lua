-- Open source modules of the original (websocket, mqtt, socket.url, path, posix, slaxml, serpent), calls that change nothing: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
require('websocket.bit').arshift(-8, 1) => 4294967292
require('websocket.bit').bnot(0) => 4294967295
require('websocket.bit').bor(1, 6) => 7
require('websocket.bit').btest(1, 2) => false
require('websocket.bit').bxor(5, 3) => 6
require('websocket.bit').extract(0xabcd, 4, 8) => 188
require('websocket.bit').lrotate(0x80000001, 1) => 3
require('websocket.bit').lshift(1, 33) => 0
require('websocket.bit').replace(0, 5, 4, 4) => 80
require('websocket.bit').rol(0x80000001, 1) => 3
require('websocket.bit').ror(1, 1) => 2147483648
require('websocket.bit').rrotate(1, 1) => 2147483648
require('websocket.bit').rshift(0x80000000, 31) => 1
require('websocket.tools').read_int8('a') => 2 , 97
require('websocket.tools').read_int16('ab') => 3 , 24930
require('websocket.tools').read_int32('abcd') => 5 , 1633837924
require('websocket.tools').read_int8('') => 2
require('websocket.tools').read_int16('abcd', 2) => 4 , 25187
require('websocket.tools').write_int16(258) => "\1\2"
require('websocket.tools').write_int32(16909060) => "\1\2\3\4"
require('websocket.tools').write_int32(0x1ffffffff) => "\xff\xff\xff\xff"
require('websocket.tools').write_int16(-1) => ERR "/var/mobile/Media/1ferver/lua/websocket/tools.lua:65: bad argument #1 to 'pack_bytes' (value out of range)"
require('websocket.tools').base64.encode('abc') => "YWJj"
require('websocket.tools').base64.encode('') => nil
require('websocket.frame').encode_close(1000, 'bye') => "\3\xe8bye"
require('websocket.frame').encode_close(1000) => "\3\xe8"
require('websocket.frame').encode_close() => ""
require('websocket.frame').decode_close('\3\232bye') => 1000 , "bye"
require('websocket.frame').decode_close('') => nil , nil
require('websocket.frame').decode_close('\3') => nil , nil
require('websocket.frame').encode_header_small(129, 5) => "\x81\5"
require('websocket.frame').encode_header_medium(129, 126, 300) => "\x81~\1,"
require('websocket.frame').encode_header_big(129, 127, 0, 70000) => "\x81\127\0\0\0\0\0\1\17p"
require('websocket.handshake').sec_websocket_accept('dGhlIHNhbXBsZSBub25jZQ==') => "s3pPLMBiTxaQ9kYGzzhZRbK+xOo="
require('websocket.handshake').http_headers('GET / HTTP/1.1\r\nHost: a\r\nUpgrade: WebSocket\r\n\r\nrest') => {host="a", upgrade="websocket"} , "rest"
require('websocket.handshake').http_headers('POST / HTTP/1.1\r\n\r\n') => {} , nil
require('websocket.handshake').upgrade_request({ key = 'k', host = 'h', port = 80, protocols = { 'a', 'b' } }) => "GET  HTTP/1.1\13\nHost: h\13\nUpgrade: websocket\13\nConnection: Upgrade\13\nSec-WebSocket-Key: k\13\nSec-WebSocket-Protocol: a, b\13\nSec-WebSocket-Version: 13\13\n\13\n"
require('websocket.handshake').upgrade_request({ key = 'k', host = 'h', port = 81, uri = '/q', origin = 'o' }) => ERR "/var/mobile/Media/1ferver/lua/websocket/handshake.lua:60: bad argument #1 to 'concat' (table expected, got nil)"
require('websocket.handshake').accept_upgrade('GET / HTTP/1.1\r\nHost: a\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Protocol: x, y\r\n\r\n', { 'y' }) => "HTTP/1.1 101 Switching Protocols\13\nUpgrade: websocket\13\nConnection: upgrade\13\nSec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\13\nSec-WebSocket-Protocol: y\13\n\13\n" , "y"
require('websocket.handshake').accept_upgrade('GET / HTTP/1.1\r\n\r\n', {}) => nil , "HTTP/1.1 400 Bad Request\13\n\13\n"
require('mqtt.bit53').band(6, 3) => 2
require('mqtt.bit53').bor(6, 1) => 7
require('mqtt.bit53').lshift(1, 4) => 16
require('mqtt.bit53').rshift(16, 4) => 1
require('mqtt.bitwrap').band(6, 3) => 2
require('mqtt.bitwrap').bor(6, 1) => 7
require('mqtt.bitwrap').lshift(1, 4) => 16
require('mqtt.bitwrap').rshift(16, 4) => 1
require('mqtt.tools').extract_hex('a\1\255') => ERR "/var/mobile/Media/1ferver/lua/mqtt/tools.lua:91: non-hex char '\1' at 1:2"
require('mqtt.tools').extract_hex('') => ""
(function() local o = {} for k, v in require('mqtt.tools').sortedpairs({ b = 1, a = 2 }) do o[#o + 1] = k .. v end return o end)() => {1="a2", 2="b1"}
require('mqtt.protocol').make_uint8(5) => "\5"
require('mqtt.protocol').make_uint8(256) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:66: value is out of range to encode as uint8: 256"
require('mqtt.protocol').make_uint8(-1) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:66: value is out of range to encode as uint8: -1"
require('mqtt.protocol').make_uint8_0_or_1(1) => "\1"
require('mqtt.protocol').make_uint8_0_or_1(2) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:136: expecting 0 or 1 as value"
require('mqtt.protocol').make_uint16_nonzero(0) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:146: expecting nonzero value"
require('mqtt.protocol').make_uint16_nonzero(258) => "\1\2"
require('mqtt.protocol').make_uint32(16909060) => "\1\2\3\4"
require('mqtt.protocol').make_uint32(-1) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:88: value is out of range to encode as uint32: -1"
require('mqtt.protocol').make_string('abc') => "\0\3abc"
require('mqtt.protocol').make_string('') => "\0\0"
require('mqtt.protocol').make_var_length(0) => 0
require('mqtt.protocol').make_var_length(127) => 127
require('mqtt.protocol').make_var_length(128) => 128 , 1
require('mqtt.protocol').make_var_length(268435455) => 255 , 255 , 255 , 127
require('mqtt.protocol').make_var_length(268435456) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:114: value is invalid for encoding as variable length field: 268435456"
require('mqtt.protocol').make_var_length_nonzero(0) => ERR "/var/mobile/Media/1ferver/lua/mqtt/protocol.lua:156: expecting nonzero value"
require('mqtt.protocol').make_var_length_nonzero(300) => 172 , 2
tostring(require('mqtt.protocol').make_header(1, 0, 10)) == '\16\10' => true
require('mqtt.protocol').check_qos(1) => true
require('mqtt.protocol').check_qos(3) => false
require('mqtt.protocol').check_packet_id(1) => true
require('mqtt.protocol').check_packet_id(0) => false
require('mqtt.protocol').check_packet_id(65536) => false
require('mqtt.protocol').next_packet_id() => 1
require('mqtt.protocol').next_packet_id(1) => 2
require('mqtt.protocol').next_packet_id(65535) => 1
require('mqtt.protocol').packet_id_required({ type = 3, qos = 1 }) => true
require('mqtt.protocol').packet_id_required({ type = 3, qos = 0 }) => nil
require('mqtt.protocol').packet_id_required({ type = 1 }) => nil
(function() local p = require('mqtt.protocol') local function rd(s) local i = 1 return function(n) local r = s:sub(i, i + n - 1) if #r < n then return false, 'end' end i = i + n return r end end return p.parse_uint8(rd('\5')), p.parse_uint8_0_or_1(rd('\1')), p.parse_uint16(rd('\1\2')), p.parse_uint16_nonzero(rd('\1\2')), p.parse_uint32(rd('\1\2\3\4')), p.parse_string(rd('\0\3abc')), p.parse_var_length(rd('\172\2')), p.parse_var_length_nonzero(rd('\5')) end)() => 5 , 1 , 258 , 258 , 16909060 , "abc" , 300 , 5
(function() local p = require('mqtt.protocol') local function rd() return false, 'end' end return p.parse_uint8(rd) end)() => false , "failed to read 1 byte for uint8: end"
(function() local p = require('mqtt.protocol') local function rd() return false, 'end' end return p.parse_string(rd) end)() => false , "failed to read string length: end"
(function() local p = require('mqtt.protocol') local function rd() return '\0\0' end return p.parse_uint16_nonzero(rd) end)() => false , "expecting non-zero value"
(function() local p = require('mqtt.protocol') local function rd() return '\0' end return p.parse_var_length_nonzero(rd) end)() => false , "expecting non-zero value"
(function() local p = require('mqtt.protocol') local function rd() return '\7' end return p.parse_uint8_0_or_1(rd) end)() => false , "expecting only 0 or 1 but got: 7"
tostring(setmetatable({ type = 2, rc = 0, sp = false }, require('mqtt.protocol').connack_packet_mt)) => "CONNACK{rc=0, sp=false, type=2}"
setmetatable({ type = 2, rc = 2 }, require('mqtt.protocol').connack_packet_mt):reason_string() => "Connection Refused, identifier rejected"
tostring(setmetatable({ type = 14 }, require('mqtt.protocol').packet_mt)) => "DISCONNECT{type=14}"
require('mqtt.protocol').packet_tostring({ type = 12 }) => "PINGREQ{type=12}"
require('socket.url').build_path({ 'a', 'b c', is_absolute = 1 }) => "/a/b%20c"
require('socket.url').build_path({ 'a', 'b', is_directory = 1 }) => "a/b/"
require('socket.url').build_path({ 'a b' }, true) => "a b"
require('socket.url').parse_path('/a/b%20c/') => {1="a", 2="b c", is_absolute=1, is_directory=1}
require('socket.url').parse_path('a') => {1="a"}
require('socket.url').parse_path() => {}
require('socket.url').unescape('a%20b%zz') => "a b%zz"
require('socket.url').unescape('') => ""
require('path').has_dir_end('/a/') => true
require('path').has_dir_end('/a') => nil
require('path').ensure_dir_end('/a') => "/a/"
require('path').ensure_dir_end('/a/') => "/a/"
require('path').remove_dir_end('/a//') => "/a"
require('path').remove_dir_end('/') => ""
require('path').normalize_sep('a\\b/c') => "a/b/c"
require('path').normolize_sep('a\\b/c') => "a/b/c"
require('path').quote('a b') => "\"a b\""
require('path').quote('a') => "a"
require('path').unquote('"a b"') => "a b"
require('path').unquote('a') => "a"
require('path').split('/a/b.c') => "/a" , "b.c"
require('path').split('a') => "" , "a"
require('path').splitdrive('/a/b') => "" , "/a/b"
require('path').splitdrive('c:/a') => "" , "c:/a"
require('path').splitpath('/a/b/c') => "/a/b" , "c"
require('path').splitpath('b') => "" , "b"
require('path').splitroot('/a/b') => "a" , "b"
require('path').splitroot('a/b') => "" , "a/b"
require('path').root('/a/b') => "a"
require('path').join_ and require('path').join_('a', 'b') => "a/b"
require('path').isunc('//srv/x') => "//srv/x"
require('path').isunc('/a') => false
require('path').fullpath('/a/./b/../c') => "/a/c"
require('path').abspath('/a/b/../c') => "/a/c"
require('path').abspath('/a//b') => "/a/b"
require('path').split() => ERR "/var/mobile/Media/1ferver/lua/path.lua:154: bad argument #1 to 'match' (string expected, got nil)"
require('path').isempty('/no/such/dir') => ERR "/var/mobile/Media/1ferver/lua/path/lfs/impl/fs.lua:176: cannot open /no/such/dir: No such file or directory"
require('path').getsize('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').getatime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').getmtime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').getctime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').size('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').atime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').ctime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').mtime('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').cdate('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory"
require('path').mdate('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory"
require('path').adate('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory"
require('path').islink('/no/such') => false
require('path').attrib('/no/such') => nil , "cannot obtain information from file '/no/such': No such file or directory" , 2
require('path').isempty(5) => ERR "/var/mobile/Media/1ferver/lua/path/lfs/impl/fs.lua:176: cannot open 5: No such file or directory"
require('posix.ctype').isgraph('a') => ?
require('posix.ctype').isgraph(' ') => ?
require('posix.ctype').isprint(' ') => ?
require('posix.ctype').isprint('\1') => ?
require('posix.ctype').isprint() => ERR "[string \"return require('posix.ctype').isprint()\"]:1: bad argument #1 to 'isprint' (string expected, got no value)"
require('posix.ctype').isgraph({}) => ERR "[string \"return require('posix.ctype').isgraph({})\"]:1: bad argument #1 to 'isgraph' (string expected, got table)"
require('posix.libgen').dirname('/a/b') => "/a"
require('posix.libgen').dirname('a') => "."
require('posix.libgen').dirname('') => "."
require('posix.libgen').dirname() => ERR "[string \"return require('posix.libgen').dirname()\"]:1: bad argument #1 to 'dirname' (string expected, got no value)"
require('posix.time').gmtime(0) => ?
require('posix.time').gmtime('x') => ERR "[string \"return require('posix.time').gmtime('x')\"]:1: bad argument #1 to 'gmtime' (integer expected, got string)"
require('posix.time').strftime('%Y-%m-%d', require('posix.time').gmtime(86400)) => "1970-01-02"
require('posix.time').strftime('%Y', {}) => "1900"
require('posix.time').strptime('2026-12-28', '%Y-%m-%d') => ?
require('posix.time').strptime('zz', '%Y') => (none)
require('posix.time').mktime(require('posix.time').localtime(1000000000)) => 1000000000
require('posix.time').mktime({}) => (none)
require('posix.time').localtime() => ERR "[string \"return require('posix.time').localtime()\"]:1: bad argument #1 to 'localtime' (integer expected, got no value)"
require('posix.time').nanosleep({ tv_sec = 0, tv_nsec = 1000 }) => 0
require('posix.time').nanosleep() => ERR "[string \"return require('posix.time').nanosleep()\"]:1: bad argument #1 to 'nanosleep' (table expected, got no value)"
math.type(require('posix.time').time()) => "integer"
require('posix').LOG_MASK(3) => 8
require('posix').S_ISREG(33188) => 1
require('posix').S_ISREG(16877) => 0
require('posix').S_ISBLK(24576) => 1
require('posix').S_ISCHR(8192) => 1
require('posix').S_ISFIFO(4096) => 1
require('posix').S_ISLNK(40960) => 1
require('posix').S_ISSOCK(49152) => 1
require('posix').S_ISREG() => ERR "[string \"return require('posix').S_ISREG()\"]:1: bad argument #1 to 'S_ISREG' (integer expected, got no value)"
require('posix.errno').errno(2) => "No such file or directory" , 2
require('posix.errno').errno('x') => ERR "[string \"return require('posix.errno').errno('x')\"]:1: bad argument #1 to 'errno' (integer or nil expected, got string)"
(function() require('posix.errno').set_errno(13) return require('posix.errno').errno() end)() => "Permission denied" , 13
require('posix._base').band(6, 3) => 2
require('posix._base').bnot(0) => -1
require('posix._base').bor(6, 1) => 7
require('posix._bitwise').band(6, 3) => 2
require('posix._bitwise').bnot(1) => -2
require('posix._bitwise').bor(6, 1) => 7
require('posix.sys').timeradd({ sec = 1, usec = 999999 }, { sec = 1, usec = 2 }) => {sec=3, usec=1}
require('posix.sys').timersub({ sec = 2, usec = 1 }, { sec = 1, usec = 2 }) => {sec=0, usec=999999}
require('posix.deprecated').isprint('a') => ?
require('posix.deprecated').fnmatch('*.c', 'a.c') => true
require('posix.deprecated').fnmatch('*.c', 'a.h') => false
require('posix.fnmatch').fnmatch('*.c', 'a.c') => 0
type(require('posix._strict')) => "function"
type(require('posix.unistd').getpid()) => "number"
type(require('posix').getpid()) => "table"
require('posix').dirname('/a/b') => "/a"
(function() local s = require('slaxml') local o = {} local p = s:parser { startElement = function(n, u, x) o[#o + 1] = '<' .. n end, text = function(t) o[#o + 1] = t end, attribute = function(n, v) o[#o + 1] = n .. '=' .. v end, closeElement = function(n) o[#o + 1] = '>' .. n end, comment = function(c) o[#o + 1] = '!' .. c end, pi = function(t, c) o[#o + 1] = '?' .. t .. c end } p:parse('<?x y?><a b="1">t&amp;<!--c--><c/></a>') return o end)() => {1="?xy", 2="<a", 3="b=1", 4="t&", 5="!c", 6="<c", 7=">c", 8=">a"}
require('serpent').serialize({ 1, a = 'x' }) => ERR "/var/mobile/Media/1ferver/lua/serpent.lua:16: attempt to index a nil value (local 'opts')"
require('serpent').serialize({ 1, a = 'x' }, { compact = true, sortkeys = true }) => "{1,a=\"x\"}"
require('serpent').serialize('x') => ERR "/var/mobile/Media/1ferver/lua/serpent.lua:16: attempt to index a nil value (local 'opts')"
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

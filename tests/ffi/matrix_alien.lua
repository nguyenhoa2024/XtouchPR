-- alien and ffi calls no other test made: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
al = require 'alien' ffi = require 'ffi'
function kind(v) return (tostring(v):gsub(': 0x%x+', ''):gsub(': %(nil%)', '')) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
al.sizeof('int'), al.sizeof('double'), al.sizeof('char'), al.sizeof('short'), al.sizeof('long'), al.sizeof('pointer'), al.sizeof('float'), al.sizeof('size_t') => 4 , 8 , 1 , 2 , 8 , 8 , 4 , 8
al.sizeof() => 4
al.sizeof('zz') => ERR "[string \"return al.sizeof('zz')\"]:1: bad argument #1 to 'sizeof' (invalid option 'zz')"
al.size('i'), al.size('d'), al.size('b'), al.size('>I2i4') => f:4.0 , f:8.0 , f:1.0 , f:6.0
al.size() => ERR "[string \"return al.size()\"]:1: bad argument #1 to 'size' (string expected, got no value)"
al.align('double') => 8
al.align() => 1
al.align('int') => 4
al.alignof('int'), al.alignof('double'), al.alignof('char') => 4 , 8 , 1
al.offset and pcall(al.offset, 'i') => true
(function() local b = al.buffer('hello') return b:tostring(), b:tostring(3), b:tostring(2, 3) end)() => "hello" , "hel" , "ll"
(function() local b = al.buffer(16) al.memset(b, 65, 4) al.memset(b:topointer(5), 66, 3) return al.tostring(b:topointer(), 7), b:tostring(7), b[1], b[5] end)() => "AAAABBB" , "AAAABBB" , 65 , 66
(function() local a, b = al.buffer('abcdef'), al.buffer(16) al.memmove(b, a, 6) al.memmove(b:topointer(3), b, 4) return al.tostring(b:topointer(), 6), b:tostring(6) end)() => "ababcd" , "ababcd"
(function() local b = al.buffer(8) al.memmove(b, 'text', 4) return al.tostring(b:topointer(), 4), b:tostring(4) end)() => "text" , "text"
(function() local b = al.buffer(8) b:set(1, 77, 'int') b:set(5, -2, 'int') return b:get(1, 'int'), b:get(5, 'int') end)() => 77 , -2
al.buffer({}) => ERR "[string \"return al.buffer({})\"]:1: bad argument #1 to 'buffer' (number expected, got table)"
type(al.buffer(0)) => "userdata"
al.memset() => ERR "[string \"return al.memset()\"]:1: bad argument #1 to 'memset' (userdata expected, got no value)"
al.memmove() => ERR "[string \"return al.memmove()\"]:1: bad argument #1 to 'memmove' (userdata expected, got no value)"
al.tostring() => ERR "[string \"return al.tostring()\"]:1: bad argument #1 to 'tostring' (userdata expected, got no value)"
(function() local s = al.pack('i4d', 5, 1.5) return #s, al.unpack('i4d', s) end)() => 12 , 5 , f:1.5 , 13
al.pack('>I2', 258) => "\1\2"
al.pack('<I2', 258) => "\2\1"
al.unpack('>I2', '\1\2') => 258 , 3
al.unpack('<I2>I2', '\1\2\1\2') => 513 , 258 , 5
al.unpack('I2', '\1\2\3\4', 3) => 1027 , 5
al.unpack('I4', 'ab') => ERR "[string \"return al.unpack('I4', 'ab')\"]:1: bad argument #2 to 'unpack' (data string too short)"
al.pack('s', 'abc') => "abc\0"
al.unpack('s', 'abc\0def') => "abc" , 5
al.pack('c3', 'abcdef') => "abc"
al.unpack('c3', 'abcdef') => "abc" , 4
al.unpack('bc0', '\3abcdef') => "abc" , 5
al.pack('bBhH', -1, 255, -2, 65535) => "\xff\xff\xfe\xff\xff\xff"
al.unpack('bBhH', '\255\255\254\255\255\255') => -1 , 255 , -2 , 65535 , 7
al.pack('f', 0.5), al.pack('lL', 1, 2) => "\0\0\0?" , "\1\0\0\0\0\0\0\0\2\0\0\0\0\0\0\0"
al.pack('z', 1) => ERR "[string \"return al.pack('z', 1)\"]:1: bad argument #1 to 'pack' (invalid format option [z])"
al.pack() => ERR "[string \"return al.pack()\"]:1: bad argument #1 to 'pack' (string expected, got no value)"
al.pack('i') => ERR "[string \"return al.pack('i')\"]:1: bad argument #2 to 'pack' (number expected, got nil)"
al.pack('i', 'x') => ERR "[string \"return al.pack('i', 'x')\"]:1: bad argument #2 to 'pack' (number expected, got string)"
al.unpack() => ERR "[string \"return al.unpack()\"]:1: bad argument #1 to 'unpack' (string expected, got no value)"
al.unpack('i') => ERR "[string \"return al.unpack('i')\"]:1: bad argument #2 to 'unpack' (string expected, got no value)"
(function() local b = al.buffer(4) b:set(1, 77, 'int') local p = b:topointer() return type(p), al.isnull(p), kind(al.toint(p) ~= 0) end)() => "userdata" , false , "true"
al.isnull(nil) => ERR "[string \"return al.isnull(nil)\"]:1: bad argument #1 to 'isnull' (userdata expected, got nil)"
al.isnull() => ERR "[string \"return al.isnull()\"]:1: bad argument #1 to 'isnull' (userdata expected, got no value)"
al.isnull({}) => ERR "[string \"return al.isnull({})\"]:1: bad argument #1 to 'isnull' (userdata expected, got table)"
al.tochar(al.buffer('A'):topointer()), al.toint(al.buffer('\1\0\0\0'):topointer()) => 65 , 1
al.toshort(al.buffer('\1\0\0\0'):topointer()), al.tolong(al.buffer('\2\0\0\0\0\0\0\0'):topointer()) => 1 , 2
al.toushort(al.buffer('\255\255\0\0'):topointer()), al.touint(al.buffer('\255\255\255\255'):topointer()), al.toulong(al.buffer('\2\0\0\0\0\0\0\0'):topointer()) => 65535 , 4294967295 , 2
al.tofloat(al.buffer(string.pack('<f', 1.5)):topointer()), al.todouble(al.buffer(string.pack('<d', 2.5)):topointer()) => f:1.5 , f:2.5
al.tosize_t(al.buffer('\2\0\0\0\0\0\0\0'):topointer()), al.toptrdiff_t(al.buffer('\255\255\255\255\255\255\255\255'):topointer()) => 2 , -1
al.toCGFloat(al.buffer(string.pack('<d', 2.5)):topointer()), al.toNSUInteger(al.buffer('\2\0\0\0\0\0\0\0'):topointer()), al.toNSInteger(al.buffer('\255\255\255\255\255\255\255\255'):topointer()) => f:2.5 , 2 , -1
al.toint(al.buffer('\1\0\0\0\2\0\0\0'):topointer(), 2) => 1 , 2
al.toint() => ERR "[string \"return al.toint()\"]:1: bad argument #1 to 'toint' (userdata expected, got no value)"
al.toint('x') => ERR "[string \"return al.toint('x')\"]:1: bad argument #1 to 'toint' (userdata expected, got string)"
al.toint({}) => ERR "[string \"return al.toint({})\"]:1: bad argument #1 to 'toint' (userdata expected, got table)"
al.tochar() => ERR "[string \"return al.tochar()\"]:1: bad argument #1 to 'tochar' (userdata expected, got no value)"
(function() local P = al.defstruct { { 'x', 'int' }, { 'y', 'double' } } local p = P:new() p.x = 5 p.y = 1.5 return P.size, p.x, p.y, P.offsets.x, P.offsets.y end)() => 16 , 5 , f:1.5 , 0 , 8
(function() local P = al.defstruct { { 'x', 'int' }, { 'y', 'char' } } local p = P:new() p.x = 7 local q = P:new(p():topointer()) return q.x end)() => 7
(function() local P = al.defstruct { { 'x', 'int' } } local p = P:new() return pcall(function() return p.zz end) end)() => false , "/var/mobile/Media/1ferver/lua/alien.lua:205: field zz does not exist"
al.defstruct() => ERR "/var/mobile/Media/1ferver/lua/alien.lua:236: bad argument #1 to 'ipairs' (table expected, got nil)"
al.byval and pcall(al.byval, { { 'x', 'int' } }) => false
al.errno() => ?
math.type(al.errno()) => "integer"
al.funcptr() => ERR "[string \"return al.funcptr()\"]:1: alien: not a userdata"
al.load('no_such_library_zz') => ERR "/var/mobile/Media/1ferver/lua/alien.lua:95: library no_such_library_zz not found"
al.load() => ERR "/var/mobile/Media/1ferver/lua/alien.lua:59: attempt to index a nil value (local 'libname')"
(function() local t = al.tag('al_test_tag') local u = al.wrap('al_test_tag', 1, 2, 3) return type(t), type(u), al.unwrap('al_test_tag', u) end)() => "table" , "userdata" , 1 , 2 , 3
(function() al.tag('al_test_tag2') local u = al.wrap('al_test_tag2', 1) local n = select('#', al.rewrap('al_test_tag2', u, 9)) return n, al.unwrap('al_test_tag2', u) end)() => 0 , 9
al.unwrap('no_such_tag', 1) => ERR "[string \"return al.unwrap('no_such_tag', 1)\"]:1: bad argument #2 to 'unwrap' (no_such_tag expected, got number)"
al.wrap() => ERR "[string \"return al.wrap()\"]:1: bad argument #1 to 'wrap' (string expected, got no value)"
al.unwrap() => ERR "[string \"return al.unwrap()\"]:1: bad argument #1 to 'unwrap' (string expected, got no value)"
al.rewrap() => ERR "[string \"return al.rewrap()\"]:1: bad argument #1 to 'rewrap' (string expected, got no value)"
al.tag() => ERR "[string \"return al.tag()\"]:1: bad argument #1 to 'tag' (string expected, got no value)"
(function() local a = al.array('int', 3) a[1] = 4 a[3] = 6 return a[1], a[3], a.length, a.size, a.type end)() => 4 , 6 , 3 , 4 , "int"
pcall(function() local a = al.array('int', 3) return a[4] end) => false , "/var/mobile/Media/1ferver/lua/alien.lua:141: array access out of bounds"
type(al.table and al.table(4, 2)), pcall(al.table) => "table" , true , {}
type(al.loaded), al.platform => ?
(function() local f = al.default.abs f:types('int', 'int') return f(-5), kind(f) end)() => 5 , "alien function abs, library default"
(function() local f = al.default.abs f:types { ret = 'int', 'int' } return f(-6) end)() => 6
pcall(function() return al.default.no_such_function_zz end) => ?
pcall(function() local f = al.default.abs f:types('int', 'int') return f() end) => false , "[string \"return pcall(function() local f = al.default....\"]:1: alien: too few arguments (function abs)"
pcall(function() local f = al.default.abs f:types('int', 'int') return f('x') end) => true , 0
pcall(function() local f = al.default.abs f:types('zz') end) => false , "[string \"return pcall(function() local f = al.default....\"]:1: bad argument #1 to 'types' (invalid option 'zz')"
(function() local f = al.default.atoi f:types('int', 'string') return f('12'), f('x') end)() => 12 , 0
(function() local f = al.default.memcpy f:types('pointer', 'pointer', 'string', 'size_t') local b = al.buffer(8) f(b, 'abc', 3) return al.tostring(b:topointer(), 3), b:tostring(3) end)() => "abc" , "abc"
ffi.sizeof('int'), ffi.sizeof('char[10]'), ffi.sizeof('struct { char a; int b; }'), ffi.sizeof('void *') => 4 , 10 , 8 , 8
ffi.sizeof('char[?]', 5) => 5
ffi.sizeof(ffi.new('int[4]')) => 16
ffi.sizeof() => ERR "[string \"return ffi.sizeof()\"]:1: bad argument #1 to 'sizeof' (string expected, got no value)"
ffi.sizeof('zzz') => ERR "[string \"return ffi.sizeof('zzz')\"]:1: undeclared symbol 'zzz' near '<name>'"
ffi.alignof('double'), ffi.alignof('char'), ffi.alignof('struct { char a; int b; }') => 8 , 1 , 4
ffi.alignof() => ERR "[string \"return ffi.alignof()\"]:1: bad argument #1 to 'alignof' (string expected, got no value)"
ffi.cdef 'typedef struct { char a; int b; double c; } al_t1;' => (none)
ffi.offsetof('al_t1', 'a'), ffi.offsetof('al_t1', 'b'), ffi.offsetof('al_t1', 'c') => 0 , 4 , 8
ffi.offsetof('al_t1', 'zz') => (none)
ffi.offsetof('al_t1') => ERR "[string \"return ffi.offsetof('al_t1')\"]:1: bad argument #2 to 'offsetof' (string expected, got no value)"
ffi.offsetof('int', 'a') => (none)
ffi.istype('int', ffi.new('int')), ffi.istype('long', ffi.new('int')), ffi.istype('int', 5), ffi.istype('al_t1', ffi.new('al_t1')) => true , false , false , true
ffi.istype() => ERR "[string \"return ffi.istype()\"]:1: bad argument #1 to 'istype' (string expected, got no value)"
ffi.istype('int') => false
(function() local a = ffi.new('int[2]', { 1, 2 }) local p = ffi.addressof(a) return kind(p), kind(ffi.addressof(ffi.new('int', 5))) end)() => "cdata<int (*)[2]>" , "cdata<int *>"
ffi.addressof() => ERR "[string \"return ffi.addressof()\"]:1: bad argument #1 to 'addressof' (cffi_cdata_handle expected, got no value)"
ffi.addressof(5) => ERR "[string \"return ffi.addressof(5)\"]:1: bad argument #1 to 'addressof' (cffi_cdata_handle expected, got number)"
(function() local b = ffi.new('char[8]') ffi.copy(b, 'hello') return ffi.string(b), ffi.string(b, 3) end)() => "hello" , "hel"
(function() local b = ffi.new('char[8]') ffi.copy(b, 'hello', 2) return ffi.string(b) end)() => "he"
(function() local b, c = ffi.new('int[2]', { 5, 6 }), ffi.new('int[2]') ffi.copy(c, b, 8) return ffi.tonumber(c[0]), ffi.tonumber(c[1]) end)() => 5 , 6
ffi.copy() => ERR "[string \"return ffi.copy()\"]:1: bad argument #1 to 'copy' (cannot convert 'no value' to 'void *')"
ffi.copy(5, 'x') => ERR "[string \"return ffi.copy(5, 'x')\"]:1: bad argument #1 to 'copy' (cannot convert 'number' to 'void *')"
(function() local b = ffi.new('char[8]') ffi.fill(b, 7, 65) return ffi.string(b) end)() => "AAAAAAA"
(function() local b = ffi.new('char[4]', 'abc') ffi.fill(b, 4) return #ffi.string(b) end)() => 0
ffi.fill() => ERR "[string \"return ffi.fill()\"]:1: bad argument #1 to 'fill' (cannot convert 'no value' to 'void *')"
type(ffi.errno()), select(2, ffi.errno(5), ffi.errno(0)) => "number" , 5
ffi.errno('x') => ERR "[string \"return ffi.errno('x')\"]:1: bad argument #1 to 'errno' (integer expected, got string)"
(function() local n = 0 do local a = ffi.gc(ffi.new('int[1]'), function() n = n + 1 end) a = nil end collectgarbage() collectgarbage() return n end)() => 1
(function() local n = 0 do local a = ffi.gc(ffi.new('int[1]'), function() n = n + 1 end) ffi.gc(a, nil) a = nil end collectgarbage() collectgarbage() return n end)() => 0
ffi.gc() => ERR "[string \"return ffi.gc()\"]:1: bad argument #1 to 'gc' (cffi_cdata_handle expected, got no value)"
ffi.gc(5, print) => ERR "[string \"return ffi.gc(5, print)\"]:1: bad argument #1 to 'gc' (cffi_cdata_handle expected, got number)"
(function() ffi.cdef 'typedef struct { int v; } al_t2;' local T = ffi.metatype('al_t2', { __index = { twice = function(s) return s.v * 2 end }, __add = function(a, b) return a.v + b.v end, __tostring = function(s) return 'T' .. s.v end, __len = function() return 9 end }) local a, b = T(4), T(5) return a:twice(), a + b, tostring(a), #a end)() => 8 , 9 , "T4" , 9
ffi.metatype('int', {}) => ERR "[string \"return ffi.metatype('int', {})\"]:1: bad argument #1 to 'metatype' (invalid C type)"
ffi.metatype() => ERR "[string \"return ffi.metatype()\"]:1: bad argument #1 to 'metatype' (string expected, got no value)"
pcall(ffi.metatype, 'al_t2', {}) => false , "cannot change a protected metatable"
ffi.abi('64bit'), ffi.abi('le'), ffi.abi('be'), ffi.abi('32bit'), ffi.abi('fpu'), ffi.abi('win'), ffi.abi('zz') => true , true , false , false , true , false , false
ffi.abi() => ERR "[string \"return ffi.abi()\"]:1: bad argument #1 to 'abi' (string expected, got no value)"
ffi.type(ffi.new('int')), ffi.type(5), ffi.type('x'), ffi.type(nil), ffi.type(ffi.C) => "cdata" , "number" , "string" , "nil" , "userdata"
ffi.type() => ERR "[string \"return ffi.type()\"]:1: bad argument #1 to 'type' (value expected)"
ffi.eval('1 + 2'), ffi.eval('(1 << 4) | 1'), ffi.eval('5 > 3') => ERR "[string \"return ffi.eval('1 + 2'), ffi.eval('(1 << 4) ...\"]:1: '<integer>' expected near '('"
ffi.eval('zz') => ERR "[string \"return ffi.eval('zz')\"]:1: '<integer>' expected near '<name>'"
ffi.eval() => ERR "[string \"return ffi.eval()\"]:1: bad argument #1 to 'eval' (string expected, got no value)"
ffi.toretval(ffi.new('int', 5)), kind(ffi.toretval(ffi.new('int[2]'))) => 5 , "cdata<int (&)[2]>"
ffi.toretval() => ERR "[string \"return ffi.toretval()\"]:1: bad argument #1 to 'toretval' (cffi_cdata_handle expected, got no value)"
ffi.toretval(5) => ERR "[string \"return ffi.toretval(5)\"]:1: bad argument #1 to 'toretval' (cffi_cdata_handle expected, got number)"
ffi.tonumber(ffi.new('int', 5)), ffi.tonumber('5'), ffi.tonumber(ffi.new('double', 1.5)) => 5 , 5 , f:1.5
kind(ffi.typeof('int')), kind(ffi.cast('int', 3.7)), ffi.tonumber(ffi.cast('int', 3.7)) => "ctype<int>" , "cdata<int>" , 3
al.toulong(al.buffer('\255\255\255\255\255\255\255\255'):topointer()), al.tosize_t(al.buffer('\255\255\255\255\255\255\255\255'):topointer()), al.toulong(al.buffer('\255\255\255\255\255\255\255\127'):topointer()), al.toNSUInteger(al.buffer('\255\255\255\255\255\255\255\255'):topointer()) => -1 , -1 , 9223372036854775807 , -1
al.unpack('L', '\255\255\255\255\255\255\255\255'), al.unpack('l', '\255\255\255\255\255\255\255\255') => -1 , -1 , 9
(function() local b = al.buffer(8) b:set(1, -1, 'long') return b:get(1, 'ulong'), b:get(1, 'long'), b:get(1, 'uint'), b:get(1, 'short'), b:get(1, 'ushort'), b:get(1, 'byte'), b:get(1, 'char') end)() => -1 , -1 , 4294967295 , -1 , 65535 , -1 , 255
(function() local b = al.buffer(8) b:set(1, 2.7, 'int') b:set(5, -2.7, 'int') return b:get(1, 'int'), b:get(5, 'int') end)() => 0 , 0
(function() local b = al.buffer(8) b:set(1, 1.5, 'float') local x = b:get(1, 'float') b:set(1, 3, 'double') return x, b:get(1, 'double') end)() => f:1.5 , f:3.0
(function() local b = al.buffer(8) b[1] = 65 b[2] = 300 return b[1], b[2], b[3] and 1 end)() => 65 , 44 , 1
(function() local f = al.default.strlen f:types('size_t', 'string') return f('abc') end)() => 3
(function() local f = al.default.labs f:types('long', 'long') return f(-5) end)() => 5
(function() local f = al.default.atof f:types('double', 'string') return f('2') end)() => f:2.0
(function() local f = al.default.toupper f:types('char', 'int') return f(97) end)() => 65
(function() local f = al.default.frexp f:types('double', 'double', 'ref int') return f(8, 0) end)() => f:0.5 , 4
(function() local f = al.default.modf f:types('double', 'double', 'ref double') return f(8.25, 0) end)() => f:0.25 , f:8.0
(function() local f = al.default.abs f:types('int', 'int') return f(2.9), f('7') end)() => 0 , 7
(function() local f = al.default.strtol f:types('long', 'string', 'pointer', 'int') return f('ff', nil, 16) end)() => 255
al.size('i') == 4, al.size('s') => ERR "[string \"return al.size('i') == 4, al.size('s')\"]:1: options `c0' - `s' have undefined sizes"
al.offset('ii', 2), al.offset('id', 2), al.offset('i', 1) => f:5.0 , f:5.0 , f:1.0
(function() local a = al.array('double', { 1, 2 }) return a[1], a[2] end)() => f:1.0 , f:2.0
(function() local a = al.array('char', 'ab') return a[1], a[2] end)() => ERR "/var/mobile/Media/1ferver/lua/alien.lua:180: attempt to perform arithmetic on a string value (local 'length')"
(function() local b = al.buffer(8) b:set(1, 3.0, 'int') return b:get(1, 'int') end)() => 3
(function() local b = al.buffer(8) b:set(1, '12', 'int') return b:get(1, 'int') end)() => 12
(function() local b = al.buffer(8) b[1] = 65.7 return b[1] end)() => 0
al.toint(al.buffer(string.pack('<i4', -7)):topointer()) => -7
al.pack('i', 2.7) => "\2\0\0\0"
al.pack('i', 3.0) == al.pack('i', 3) => true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

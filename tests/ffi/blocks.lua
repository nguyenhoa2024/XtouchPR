-- Pointers, own memory, blocks, pools, alien inside the engine. [o] = read from the original on 2026-12-23.
local ffi = require 'ffi'
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local function fails(text, f, ...) local ok, e = pcall(f, ...) eq(ok, false, text) eq(e, text, 'error text') end
eq(pointer_to_int(int_to_pointer(77)), 77, 'round trip [o]') eq(pointer_to_int(5), 5, 'integer passes [o]') eq(int_to_pointer(1.0), int_to_pointer(1), 'float [o]') eq(int_to_pointer('16'), int_to_pointer(16), 'string [o]') eq(pointer_to_int(int_to_pointer(-1)), -1, 'negative [o]')
eq(math.type(pointer_to_int(io.stdout)), 'integer', 'full userdata [o]') fails("bad argument #1 to 'int_to_pointer' (number has no integer representation)", int_to_pointer, 1.5) fails("bad argument #1 to 'pointer_to_int' (userdata expected, got no value)", pointer_to_int)

local buf = ffi.new('char[16]', 'hello world') local p = int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', ffi.cast('void *', buf))))
eq(memory_read_str(p), 'hello world', 'to the zero byte') eq(memory_read_str(p, 5), 'hello', 'length') memory_write_str(p, 'HEY') eq(ffi.string(buf), 'HEYlo world', 'written') fails("bad argument #1 to 'memory_read_str' (userdata expected, got no value)", memory_read_str)
-- blocks: called through ffi as C would
ffi.cdef [[ struct block { void *isa; int flags, reserved; void *(*invoke)(void *, void *, void *, void *, void *, void *, void *, void *, void *); }; typedef struct { long v[4]; } Four; struct block4 { void *isa; int flags, reserved; Four (*invoke)(void *, void *, void *); }; ]]
local function call(b, ...) return ffi.cast('struct block *', b).invoke(b, ...) end
local n0 = int_to_pointer(0) local got
local b = new_fixed_block_8(function(...) got = table.pack(...) return 42 end) eq(type(b), 'userdata', 'block')
eq(ffi.tonumber(ffi.cast('long', call(b, int_to_pointer(1), n0, n0, n0, n0, n0, n0, int_to_pointer(8)))), 42, 'result') eq(got.n, 8, 'eight arguments') eq(got[1], int_to_pointer(1), 'first') eq(got[8], int_to_pointer(8), 'last') release_fixed_block(b)
b = new_fixed_block_x(function(...) got = table.pack(...) return true end, 2) eq(ffi.tonumber(ffi.cast('long', call(b, int_to_pointer(1), int_to_pointer(2), n0, n0, n0, n0, n0, n0))), 1, 'true = 1') eq(got.n, 2, 'two arguments') Block_release(b)
b = new_fixed_block_x_stret(function() return string.pack('jjjj', 1, 2, 3, 4) end, 32, 1) local r = ffi.cast('struct block4 *', b).invoke(b, n0, n0) eq(r.v[0], 1, 'structure') eq(r.v[3], 4, 'structure') Block_release(b)
ffi.cdef 'long labs(long);' b = new_block_to_wrap_funcptr(int_to_pointer(ffi.tonumber(ffi.cast('intptr_t', ffi.cast('void *', ffi.C.labs))))) eq(ffi.tonumber(ffi.cast('long', call(b, int_to_pointer(-7), n0, n0, n0, n0, n0, n0, n0))), 7, 'wrapped function') Block_release(b)
eq(select('#', Block_release()), 0, 'nothing to release [o]') eq(select('#', release_fixed_block()), 0, 'nothing to release [o]') eq(make_ptr_callable(), n0, 'NULL [o]') eq(make_ptr_readable(), n0, 'NULL [o]') eq(make_ptr_callable(p), p, 'same address') eq(type(new_block_to_wrap_funcptr()), 'userdata', 'no function [o]')
fails("bad argument #1 to 'new_fixed_block_8' (function expected, got no value)", new_fixed_block_8)
b = new_fixed_block_8(function() error('inside', 0) end) eq(ffi.tonumber(ffi.cast('long', call(b, n0, n0, n0, n0, n0, n0, n0, n0))), 0, 'an error gives 0') Block_release(b)
-- pools
local x, y, z = autoreleasepool(function(...) return ..., 'k' end, 7) eq(x, 7, 'argument') eq(y, 'k', 'results') local ok, e = pcall(autoreleasepool, function() error('p', 0) end) eq(e, 'p', 'error') eq(autoreleasewrap(function(a, b_) return a + b_ end)(1, 2), 3, 'wrapped')
fails("bad argument #1 to 'autoreleasepool' (function expected, got no value)", autoreleasepool)
-- modules
eq(package.loaded.ffi, ffi, 'loaded') eq(rawget(_G, 'ffi'), ffi, 'global') eq(getmetatable(ffi), nil, 'plain table once open') eq(getmetatable(ffi.C), 'ffi', 'protected [o]') eq(getmetatable(ffi.nullptr), 'ffi', 'protected [o]') eq(tostring(ffi.nullptr):match '^cdata<void %*>: ' ~= nil, true, 'NULL [o]: 0x0 on iOS') eq(tostring(ffi.cast('long long', -2)), '-2LL', '64 bit [o]') eq(tostring(ffi.C), 'library: default', 'library [o]') eq(rawget(_G, 'alien'), nil, 'alien is not a global [o]') assert(ffi.C and ffi.eval and ffi.nullptr)
local alien = require 'alien' eq(alien, require 'alien_c', 'same table [o]') eq(alien.version:match('0%.7%.1') ~= nil, true, 'version [o]') local strlen = alien.default.strlen strlen:types('size_t', 'string') eq(strlen('hello'), 5.0, 'strlen') eq(tostring(alien.default), 'alien library default', 'default [o]')
local cmp = alien.callback(function(a, b_) return alien.toint(a) - alien.toint(b_) end, 'int', 'pointer', 'pointer') local arr = alien.array('int', { 5, 3, 9, 1 }) local qs = alien.default.qsort qs:types('void', 'pointer', 'size_t', 'size_t', 'callback') qs(arr.buffer, arr.length, arr.size, cmp)
eq(arr[1] .. ',' .. arr[4], '1.0,9.0', 'sorted') eq(alien.toNSInteger(arr.buffer:topointer()) ~= nil, true, 'names of the original')
for _, k in ipairs { 'align', 'alignof', 'array', 'buffer', 'byval', 'callback', 'default', 'defstruct', 'errno', 'funcptr', 'isnull', 'load', 'loaded', 'memmove', 'memset', 'offset', 'pack', 'platform', 'rewrap', 'size', 'sizeof', 'table', 'tag', 'toCGFloat', 'toNSInteger', 'toNSUInteger', 'tochar', 'todouble', 'tofloat', 'toint', 'tolong', 'toptrdiff_t', 'toshort', 'tosize_t', 'tostring', 'touint', 'toulong', 'toushort', 'unpack', 'unwrap', 'version', 'wrap' } do assert(alien[k] ~= nil, k) end
for _, k in ipairs { 'C', 'abi', 'addressof', 'alignof', 'arch', 'cast', 'cdef', 'copy', 'errno', 'eval', 'fill', 'gc', 'istype', 'load', 'metatype', 'new', 'nullptr', 'offsetof', 'os', 'sizeof', 'string', 'tonumber', 'toretval', 'type', 'typeof' } do assert(ffi[k] ~= nil, k) end
-- spawn
local spawn = require 'spawn' eq(spawn.system('exit 0'), true, 'exit 0') local a, b2, c = spawn.system('exit 3') eq(a, nil, 'exit 3') eq(b2, 'exit', 'exit') eq(c, 3, 'code') a, b2, c = spawn.run('/bin/sh', '-c', 'kill -9 $$') eq(b2, 'signal', 'signal') eq(c, 9, 'number') a, b2, c = spawn.run('/nonexistent/x') eq(a, nil, 'missing') eq(c, 2, 'ENOENT')
local sp = require 'spawn.posix' assert(sp.spawn and sp.spawnp and sp.new_attr and sp.new_file_actions) local fa = sp.new_file_actions() fa:addopen(1, '/dev/null', { wronly = true }) local pid = sp.spawnp('echo', fa, nil, { 'echo', 'x' }) eq(math.type(pid), 'integer', 'pid') eq(require 'spawn.wait'.waitpid(pid), true, 'waited')

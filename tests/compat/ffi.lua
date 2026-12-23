-- What every build has of the ffi part. The rest needs third_party/ and Apple's libraries: tests/ffi.sh (Linux, Swift toolchain) and tests/device/ffi_check.lua (iPhone). [o] = read from the original.
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local function fails(text, f, ...) local ok, e = pcall(f, ...) eq(ok, false, text) eq(e, text, 'error text') end
eq(pointer_to_int(int_to_pointer(77)), 77, 'round trip [o]') eq(pointer_to_int(5), 5, 'integer passes [o]') eq(pointer_to_int(int_to_pointer(-1)), -1, 'negative [o]') eq(tostring(int_to_pointer('16')), tostring(int_to_pointer(16)), 'text [o]')
fails("bad argument #1 to 'int_to_pointer' (number has no integer representation)", int_to_pointer, 1.5) fails("bad argument #1 to 'int_to_pointer' (number expected, got no value)", int_to_pointer)
fails("bad argument #1 to 'pointer_to_int' (userdata expected, got no value)", pointer_to_int) fails("bad argument #1 to 'memory_read_str' (userdata expected, got no value)", memory_read_str) fails("bad argument #1 to 'memory_write_str' (userdata expected, got no value)", memory_write_str)
fails("bad argument #1 to 'memory_read_str' (NULL pointer)", memory_read_str, int_to_pointer(0), 1) eq(select(2, pcall(get_call_address)), '', 'called by pcall [o]') eq(type(get_call_address()), 'string', 'position')
eq(rawget(_G, 'alien'), nil, 'only by require [o]') eq(rawget(_G, '_nslog'), nil, 'private')
if ffi then assert(ffi.cast and require 'ffi' == ffi and require 'alien' and require 'spawn' and require 'spawn.posix') end

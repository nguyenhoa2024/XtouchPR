-- Values and types of an enum as text: upstream ends the process there, and so does the original (25 Dec 2026).
local ffi = require 'ffi' ffi.cdef [[ enum cb_e { CBA = 5, CBB }; typedef enum { CBC = 7 } cb_anon; struct cb_s { enum cb_e k; const enum cb_e *p; }; ]]
assert(ffi.C.CBA == 5 and ffi.C.CBB == 6 and ffi.C.CBC == 7)
assert(tostring(ffi.new('enum cb_e', 6)):find('^cdata<enum cb_e>: ') and ffi.tonumber(ffi.new('enum cb_e', 6)) == 6)
assert(tostring(ffi.typeof('enum cb_e')):find('enum cb_e', 1, true) and type(tostring(ffi.typeof('cb_anon'))) == 'string' and tostring(ffi.typeof('const enum cb_e*')):find('enum cb_e', 1, true) and tostring(ffi.typeof('enum cb_e[3]')):find('enum cb_e', 1, true))
local s = ffi.new 'struct cb_s' s.k = 6 assert(tonumber(s.k) == 6) local ok, e = pcall(function() s.k = 'x' end) assert(not ok and type(e) == 'string')

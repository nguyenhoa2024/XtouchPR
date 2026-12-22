-- C callbacks on the same thread, on other threads, errors inside them, values and structures by value. Run by tests/ffi.sh.
local ffi = require 'ffi'
local T = ffi.load(TESTLIB)
ffi.cdef [[
typedef int (*cb_t)(int); typedef struct { double x, y, w, h; } Rect;
long same_thread(cb_t f, int n); long other_thread(cb_t f, int n); void start_thread(cb_t f, int n, int us); long join_threads(void); int nap(int us); unsigned long thread_id(void);
Rect make_rect(double x, double y, double w, double h); double rect_area(Rect r); double with_rect(double (*f)(Rect), double w);
void keep(cb_t f); int call_kept(int v); int add_small(signed char a, unsigned char b, short c); unsigned char neg_byte(int v); int sum_var(int n, ...);
]]
local function eq(a, b, what) if a ~= b then error(('%s: %s, expected %s'):format(what, tostring(a), tostring(b)), 2) end end
local seen, main = {}, tostring(coroutine.running())
local cb = ffi.cast('cb_t', function(i) seen[#seen + 1] = tostring(coroutine.running()) return i * 2 end)
eq(T.same_thread(cb, 10), 110, 'same thread') eq(#seen, 10, 'calls') eq(seen[1], main, 'same coroutine')
seen = {} eq(T.other_thread(cb, 10), 110, 'other thread') eq(#seen, 10, 'calls') assert(seen[1] ~= main, 'own coroutine')
-- an error stops the callbacks and is raised by the call; the state stays usable
local n = 0
local bad = ffi.cast('cb_t', function(i) n = n + 1 if i == 3 then error('boom', 0) end return 1 end)
local ok, e = pcall(T.same_thread, bad, 10) eq(ok, false, 'error raised') eq(e, 'boom', 'message') eq(n, 3, 'no calls after the error')
n = 0 local tbl = {} local bad2 = ffi.cast('cb_t', function() error(tbl) end) ok, e = pcall(T.same_thread, bad2, 2) eq(e, tbl, 'error object')
-- another thread: the error is logged, the thread goes on and gets 0
n = 0 eq(T.other_thread(bad, 5), 4, 'other thread error') eq(n, 5, 'all calls')
-- nested: callback -> C -> callback, and an inner error caught inside
local inner = ffi.cast('cb_t', function(i) if i == 2 then error('inner', 0) end return i end)
local outer = ffi.cast('cb_t', function(i) local k, m = pcall(T.same_thread, inner, 3) assert(not k and m == 'inner') return tonumber(T.same_thread(cb, i)) end)
eq(T.same_thread(outer, 3), 2 + 6 + 12, 'nested')
-- the callback object may be created in a coroutine that is gone
local made = coroutine.wrap(function() return ffi.cast('cb_t', function(i) return i + 1 end) end)() collectgarbage() collectgarbage()
eq(T.same_thread(made, 3), 9, 'made in a finished coroutine')
-- a cdata copy keeps working when the first one is collected
do local a = ffi.cast('cb_t', function(i) return i end) T.keep(a) a = nil end collectgarbage() collectgarbage() eq(T.call_kept(41), 41, 'after collection')
-- several threads at the same time as the script
local hits, busy = 0, 0
local count = ffi.cast('cb_t', function(i) hits = hits + 1 return i end)
for _ = 1, 4 do T.start_thread(count, 200, 0) end
for i = 1, 200000 do busy = busy + i % 7 end
local total = T.join_threads() eq(hits, 800, 'hits') eq(total, 4 * 20100, 'sum')
-- structures by value, small integers, variadic
local r = T.make_rect(1, 2, 3, 4) eq(r.x, 1.0, 'x') eq(r.h, 4.0, 'h') eq(T.rect_area(r), 12.0, 'area')
eq(T.with_rect(function(q) return q.w * q.h + q.x end, 5), 21.0, 'struct in callback')
eq(T.add_small(-5, 250, -300), -55, 'small') eq(T.neg_byte(-1), 255, 'byte')
eq(T.sum_var(3, ffi.new('int', 4), ffi.new('int', 5), ffi.new('int', 6)), 15, 'variadic')
-- argument errors are Lua errors
eq(pcall(T.same_thread, 'x', 1), false, 'string for a function') eq(pcall(ffi.string), false, 'ffi.string()') eq(pcall(function() return cb[{}] end), false, 'index with a table')
eq(select(2, pcall(ffi.cdef, 'int x y;')):match('expected') ~= nil, true, 'cdef error text')
ffi.cdef 'typedef void (*any_t)(void); int call_kept(int v); void keep(cb_t f);' local other = ffi.cast('cb_t', ffi.cast('any_t', ffi.cast('cb_t', function(i) return i * 3 end))) T.keep(other) eq(T.call_kept(5), 15, 'cast to another type and back')
cb:free() eq(pcall(cb, 1), false, 'freed')
print('threads.lua OK')

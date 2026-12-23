-- Where the app's memory and processor time go while a script sleeps: threads by processor time, wake-ups, memory by kind. Looks only at this process, changes nothing. Ten seconds.
-- For the figures of a sleeping app nobody may ask the web server meanwhile: start it, fetch the output after 15 seconds. For the memory after heavy use: run it right after the other checks.
local ffi = require 'ffi'
local function say(...) local s = string.format(...) print(s) end
ffi.cdef [[
extern unsigned int mach_task_self_;
int task_threads(unsigned int task, unsigned int **list, unsigned int *count);
int thread_info(unsigned int thread, unsigned int flavor, unsigned int *info, unsigned int *count);
int task_info(unsigned int task, unsigned int flavor, unsigned int *info, unsigned int *count);
int mach_port_deallocate(unsigned int task, unsigned int name);
int vm_deallocate(unsigned int task, unsigned long address, unsigned long size);
int vm_region_recurse_64(unsigned int task, unsigned long *address, unsigned long *size, unsigned int *depth, unsigned int *info, unsigned int *count);
void malloc_zone_statistics(void *zone, void *out);
]]
local C, me = ffi.C, nil
me = C.mach_task_self_
local function n(v) return ffi.tonumber and ffi.tonumber(v) or tonumber(v) end
local function u64(a, byte) return n(a[byte // 4]) + n(a[byte // 4 + 1]) * 4294967296 end
local function info(flavor, words) local a, c = ffi.new 'unsigned int[128]', ffi.new('unsigned int[1]', { words }) return C.task_info(me, flavor, a, c) == 0 and a or nil end
local function threads()
  local list, count, out = ffi.new 'unsigned int *[1]', ffi.new 'unsigned int[1]', {}
  if C.task_threads(me, list, count) ~= 0 then return out end
  for i = 0, n(count[0]) - 1 do
    local t = n(list[0][i]) local a, c = ffi.new 'unsigned int[64]', ffi.new('unsigned int[1]', { 28 })
    if C.thread_info(t, 5, a, c) == 0 then out[t] = { index = i + 1, time = (u64(a, 0) + u64(a, 8)) / 1e6, name = ffi.string(ffi.cast('char *', a) + 48), state = n(a[6]) } end
    C.mach_port_deallocate(me, t)
  end
  C.vm_deallocate(me, n(ffi.cast('unsigned long', list[0])), n(count[0]) * 4)
  return out
end
local function memory(title)
  local v = info(22, 93)
  if v then say('%s: footprint %.1f MB, peak %.1f, internal %.1f, compressed %.1f, graphics %.1f, media %.1f, purgeable %.1f', title, u64(v, 0x90) / 1048576, u64(v, 0xa8) / 1048576, u64(v, 0x30) / 1048576, u64(v, 0x78) / 1048576, u64(v, 0x110) / 1048576, u64(v, 0xf0) / 1048576, u64(v, 0xb0) / 1048576) end
  local m = ffi.new 'unsigned long[4]' C.malloc_zone_statistics(nil, m)
  say('  malloc: %d blocks, %.1f MB used, %.1f MB held', n(m[0]) % 4294967296, n(m[1]) / 1048576, n(m[3]) / 1048576)
end
memory('start')
-- memory by kind
local KIND = { [0] = 'untagged and data of libraries', [1] = 'malloc', [2] = 'malloc small', [3] = 'malloc large', [4] = 'malloc huge', [7] = 'malloc tiny', [8] = 'malloc large reusable', [9] = 'malloc large reused', [11] = 'malloc nano', [30] = 'stacks', [33] = 'libraries', [41] = 'Foundation', [42] = 'CoreGraphics',
  [51] = 'CoreAnimation', [52] = 'CGImage', [54] = 'CoreGraphics data', [57] = 'CoreGraphics backing', [60] = 'dyld', [61] = 'dyld malloc', [63] = 'JavaScriptCore', [68] = 'CoreImage', [70] = 'ImageIO', [73] = 'alloc once', [74] = 'libdispatch', [76] = 'CoreUI', [77] = 'CoreUI files', [82] = 'Swift runtime', [83] = 'Swift metadata', [88] = 'IOSurface', [89] = 'network', [90] = 'audio', [100] = 'graphics (IOAccelerator)', [103] = 'CoreUI images', [109] = 'neural' }
local sum, count, big, address, size, depth, c = {}, {}, {}, ffi.new('unsigned long[1]', { 0 }), ffi.new 'unsigned long[1]', ffi.new('unsigned int[1]', { 0 }), ffi.new 'unsigned int[1]'
for _ = 1, 60000 do
  local a = ffi.new 'unsigned int[32]' c[0] = 16
  if C.vm_region_recurse_64(me, address, size, depth, a, c) ~= 0 then break end
  if n(a[12]) ~= 0 then depth[0] = n(depth[0]) + 1
  else
    local tag, dirty = n(a[5]), n(a[9]) + n(a[8]) sum[tag] = (sum[tag] or 0) + dirty count[tag] = (count[tag] or 0) + 1
    if dirty * 16384 > 1.5 * 1048576 then big[#big + 1] = { dirty, tag, n(size[0]) } end
    address[0] = n(address[0]) + n(size[0])
  end
end
local order, all = {}, 0 for t, p in pairs(sum) do order[#order + 1] = t all = all + p end table.sort(order, function(x, y) return sum[x] > sum[y] end)
say('memory by kind, written pages, %.1f MB in all:', all / 64)
for i = 1, math.min(16, #order) do local t = order[i] if sum[t] >= 6 then say('  %6.1f MB  %5d regions  %s', sum[t] / 64, count[t], KIND[t] or ('kind ' .. t)) end end
table.sort(big, function(x, y) return x[1] > y[1] end) for i = 1, math.min(14, #big) do say('  one region: %.1f of %.1f MB, %s', big[i][1] / 64, big[i][3] / 1048576, KIND[big[i][2]] or ('kind ' .. big[i][2])) end
-- processor time
sys.msleep(1500)
local p, a, t0 = info(21, 26), threads(), os.clock() sys.msleep(5000) local spent, b, q = os.clock() - t0, threads(), info(21, 26)
say('asleep for 5 s: %.2f %% of one core', spent / 5 * 100)
if p and q then say('  wake-ups a second: %.1f by interrupts, %.1f from idle, timers %.1f / %.1f', (u64(q, 16) - u64(p, 16)) / 5, (u64(q, 24) - u64(p, 24)) / 5, (u64(q, 32) - u64(p, 32)) / 5, (u64(q, 40) - u64(p, 40)) / 5) end
local top, total = {}, 0 for t, x in pairs(b) do local was = a[t] and a[t].time or 0 top[#top + 1] = { x.time - was, x, a[t] == nil } total = total + 1 end
table.sort(top, function(x, y) return x[1] > y[1] end)
say('%d threads', total) for i = 1, math.min(14, #top) do local x = top[i] if x[1] > 0.05 then say('  %7.2f ms  thread %d%s  %s', x[1], x[2].index, x[3] and ' (new)' or '', x[2].name ~= '' and x[2].name or '-') end end
memory('end')
-- Half empty pages given back to the system: how much would it bring to do this after every script?
local t = os.clock() clear.memory() local took = (os.clock() - t) * 1000 sys.msleep(300) memory(string.format('after clear.memory(), %.0f ms', took))
say('WHERE PROBE DONE')

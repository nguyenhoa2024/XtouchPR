-- thread.* và proc_* theo handbook: tác vụ xen kẽ, sự kiện lấy từ hàng đợi, lỗi, kết thúc script.
local function eq(a, b) if a ~= b then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local log = {} local function put(s) log[#log + 1] = s end
eq(thread.current_id(), 1)
-- ví dụ tổng hợp của tài liệu (rút ngắn thời gian 10 lần)
local tmid = thread.dispatch(function() sys.msleep(270) put('2.7') end)
local tid = thread.dispatch(function() sys.msleep(30) for i = 1, 10 do put('t2:' .. i) sys.msleep(100) end put('không tới đây') end)
eq(math.type(tmid), 'integer') proc_queue_clear('来自远方的消息')
local eid = thread.register_event('来自远方的消息', function(val) put('nhận:' .. val) end)
proc_queue_push('来自远方的消息', 'xin') proc_queue_push('来自远方的消息', 'chào') eq(#log, 0)
sys.msleep(30) eq(log[1], 'nhận:xin') eq(log[2], 'nhận:chào') eq(proc_queue_size('来自远方的消息'), 0)
thread.wait(tmid) assert(table.concat(log, ' '):find('2.7', 1, true))
eq(thread.kill(tid), true) eq(thread.kill(tid), false) thread.unregister_event('来自远方的消息', eid) proc_queue_push('来自远方的消息', 'muộn') sys.msleep(20) eq(proc_queue_size('来自远方的消息'), 1) proc_queue_clear('来自远方的消息')
sys.msleep(150) assert(not table.concat(log, ' '):find('không tới đây', 1, true))
-- thứ tự, id trong tác vụ, ngủ xen kẽ, thời gian lẻ
log = {} local a = thread.dispatch(function() put('a1' .. thread.current_id()) sys.msleep(10) put('a2') end) local b = thread.dispatch(function() put('b1') sys.msleep(1) put('b2') end)
eq(thread.wait(a), true) eq(table.concat(log, ' '), 'a1' .. a .. ' b1 b2 a2') eq(thread.wait(b), true) eq(thread.wait(99999), true)
local slow = thread.dispatch(function() sys.msleep(5000) end) local t0 = get_elapsed_ms() eq(thread.wait(slow, 0.03), false) assert(get_elapsed_ms() - t0 < 500) thread.kill(slow)
t0 = get_elapsed_ms() for _ = 1, 20 do sys.msleep(0.5) end t0 = get_elapsed_ms() - t0 assert(t0 >= 10 and t0 < 200, t0) sys.msleep(-1) sys.msleep(0) assert(not pcall(sys.msleep) and not pcall(sys.msleep, 'x')) sys.msleep('1')
-- lỗi: có hàm xử lý thì gọi hàm đó, không có thì ném ra script
local seen thread.dispatch(function() sys.msleep(1) error({ ma = 7 }) end, function(e) sys.msleep(1) seen = e.ma end) sys.msleep(20) eq(seen, 7)
thread.dispatch(function() error('hỏng') end) local ok, e = pcall(sys.msleep, 5) eq(ok, false) assert(tostring(e):find('hỏng')) eq(thread.pump(), 0)
eid = thread.register_event('loi', function() error('trong sự kiện') end, function(err) seen = err end) proc_queue_push('loi', '1') sys.msleep(20) assert(seen:find('trong sự kiện')) eq(thread.unregister_event('loi', eid), true) eq(thread.unregister_event('loi', eid), true)
-- giá trị đến dồn dập giữ đúng thứ tự dù hàm xử lý có ngủ; hai hàm cùng tên đều nhận
log = {} local e1 = thread.register_event('q', function(v) sys.msleep(2) put(v) end) local e2 = thread.register_event('q', function(v) put('*' .. v) end) for i = 1, 5 do proc_queue_push('q', tostring(i)) end
t0 = get_elapsed_ms() while #log < 10 and get_elapsed_ms() - t0 < 2000 do sys.msleep(5) end eq(table.concat(log, ' '), '*1 1 *2 2 *3 3 *4 4 *5 5') thread.unregister_event('q', e1) thread.unregister_event('q', e2)
-- tác vụ tự huỷ mình, huỷ trong khi đang chờ thì __close vẫn chạy
log = {} thread.dispatch(function() thread.kill(thread.current_id()) put('không') end) sys.msleep(10) eq(#log, 0)
local closed = false local k = thread.dispatch(function() local c <close> = setmetatable({}, { __close = function() closed = true end }) sys.msleep(1000) end) sys.msleep(2) thread.kill(k) eq(closed, true)
-- hai ngón tay chạy song song
local gen, zeros = nil, 0 thread.dispatch(function() local f = coroutine.wrap(function() sys.msleep(2) coroutine.yield('g') end) repeat gen = f() if gen == 0 then zeros = zeros + 1 sys.msleep(0.5) end until gen ~= 0 end) sys.msleep(30) eq(gen, 'g') assert(zeros > 0)      -- as in the original: the sleep gives control (and a 0) to whoever resumed the coroutine
-- hẹn giờ
local n = 0 local id = timer.every(2, function() n = n + 1 sys.msleep(1) end) sys.msleep(40) eq(timer.cancel(id), true) assert(n >= 3, n) local one = 0 timer.after(1, function() one = one + 1 end) thread.run_loop(30) eq(one, 1)
-- sự kiện hệ thống không có nguồn: vẫn đăng ký được, có ghi log lý do
local act = thread.register_event('xxtouch.activator_callback', function(v) seen = v end) proc_queue_push('xxtouch.activator_callback', '{}') sys.msleep(15) eq(seen, '{}') thread.unregister_event('xxtouch.activator_callback', act)
-- proc_put('') xoá khoá; giao dịch
eq(proc_put('k1', 'v'), '') eq(proc_put('k1', ''), 'v') eq(proc_get('k1'), '') eq(proc_put('k1', ''), '')
for i = 1, 5000 do proc_put('tạm' .. i, 'x') proc_put('tạm' .. i, '') end
local function inc(key, v) return proc_dict_run(string.format([[
        local key = %q
        local value = %d
        local ov = proc_get(key)
        if ov == '' then
            ov = 0
        else
            ov = tonumber(ov)
        end
        if not ov then
            error('not a number')
        end
        proc_put(key, tostring(ov + value))
        return ov
    ]], key, v)) end
proc_put('haha', '') for i = 0, 19 do eq(inc('haha', 10), tostring(i * 10)) end eq(proc_get('haha'), '200') proc_put('haha', '')
eq(proc_dict_run([[local f = load('return x', 'c') x = 5 return f()]]), '5') eq(proc_dict_run('return 1, collectgarbage("count") > 0'), '1') eq(proc_dict_run('return type(require)'), 'nil') eq(proc_dict_run('return nil'), '') eq(proc_dict_run('x('), nil)
-- script chỉ xong khi tác vụ xong: tệp này kết thúc trong lúc tác vụ dưới đây còn chạy, C kiểm log 'NOT-THREAD'
thread.dispatch(function() sys.msleep(30) local ev ev = thread.register_event('cuoi', function(v) sys.log('NOT-THREAD ' .. v) thread.unregister_event('cuoi', ev) end) proc_queue_push('cuoi', 'xong') end)

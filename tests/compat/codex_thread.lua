-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
local function outcome(f, ...)
    local r = table.pack(pcall(f, ...))
    if not r[1] then return "!" .. tostring(r[2]):gsub("^.-:%d+: ", "") end
    local t = {}
    for i = 2, r.n do
        local v = r[i]
        t[i-1] = type(v) == "boolean" and tostring(v) or type(v)
    end
    return "(" .. table.concat(t, ",") .. ")"
end
local function probe(name, f, ...)
    local expected = {...}
    local actual = {outcome(f), outcome(f,nil), outcome(f,""), outcome(f,"雪"), outcome(f,"雪",nil,nil,nil,nil,"extra")}
    for i, v in ipairs(actual) do
        assert(v == (expected[i] or expected[#expected]), name .. " case " .. i .. " got " .. v)
    end
end

probe("thread.current_id", thread.current_id, "(number)")
probe("thread.dispatch", thread.dispatch, "!bad argument #1(callback) to 'thread.dispatch_thread' (function expected, got no value)", "!bad argument #1(callback) to 'thread.dispatch_thread' (function expected, got nil)", "!bad argument #1(callback) to 'thread.dispatch_thread' (function expected, got string)")
probe("thread.register_event", thread.register_event, "!bad argument #1(event_name) to 'thread.register_event' (string expected, got no value)", "!bad argument #1(event_name) to 'thread.register_event' (string expected, got nil)", "!bad argument #2(callback) to 'thread.register_event' (function expected, got no value)", "!bad argument #2(callback) to 'thread.register_event' (function expected, got no value)", "!bad argument #2(callback) to 'thread.register_event' (function expected, got nil)")
probe("thread.unregister_event", thread.unregister_event, "!bad argument #1(event_name) to 'thread.unregister_event' (string expected, got no value)", "!bad argument #1(event_name) to 'thread.unregister_event' (string expected, got nil)", "!bad argument #2 to 'thread.unregister_event' (number expected, got no value)", "!bad argument #2 to 'thread.unregister_event' (number expected, got no value)", "!bad argument #2 to 'thread.unregister_event' (number expected, got nil)")
probe("thread.wait", thread.wait, "!bad argument #1(thread_id) to 'thread.wait' (number expected, got no value)", "!bad argument #1(thread_id) to 'thread.wait' (number expected, got nil)", "!bad argument #1(thread_id) to 'thread.wait' (number expected, got string)")
probe("thread.set_no_block", thread.set_no_block, "!bad argument #1(tid) to 'thread.set_no_block' (integer expected, got no value)", "!bad argument #1(tid) to 'thread.set_no_block' (integer expected, got nil)", "!bad argument #1(tid) to 'thread.set_no_block' (integer expected, got string)")
probe("thread.set_block", thread.set_block, "!bad argument #1(tid) to 'thread.set_block' (integer expected, got no value)", "!bad argument #1(tid) to 'thread.set_block' (integer expected, got nil)", "!bad argument #1(tid) to 'thread.set_block' (integer expected, got string)")
probe("thread.set_daemon", thread.set_daemon, "!bad argument #1(tid) to 'thread.set_daemon' (integer expected, got no value)", "!bad argument #2(is_daemon) to 'thread.set_daemon' (boolean expected, got no value)", "!bad argument #2(is_daemon) to 'thread.set_daemon' (boolean expected, got no value)", "!bad argument #2(is_daemon) to 'thread.set_daemon' (boolean expected, got no value)", "!bad argument #2(is_daemon) to 'thread.set_daemon' (boolean expected, got nil)")
probe("thread.center_loop_set", thread.center_loop_set, "!bad argument #1 to 'thread.center_loop_set' (table expected, got no value)", "!bad argument #1 to 'thread.center_loop_set' (table expected, got nil)", "!bad argument #1 to 'thread.center_loop_set' (table expected, got string)")
probe("thread.set_strict_sleep", thread.set_strict_sleep, "!bad argument #1 to 'thread.set_strict_sleep' (boolean expected, got no value)", "!bad argument #1 to 'thread.set_strict_sleep' (boolean expected, got nil)", "!bad argument #1 to 'thread.set_strict_sleep' (boolean expected, got string)")
probe("thread.notify", thread.notify, "()")
probe("thread.disabled", thread.disabled, "(false)")
probe("thread.msleep", thread.msleep, "()")
probe("thread.sleep", thread.sleep, "()")
probe("thread.timer_start", thread.timer_start, "!bad argument #1(time) to 'thread.timer_start' (number expected, got no value)", "!bad argument #1(time) to 'thread.timer_start' (number expected, got nil)", "!bad argument #1(time) to 'thread.timer_start' (number expected, got string)")

assert(select('#',thread.sleep(true)) == 0)
assert(not pcall(thread.timer_start, '0.05', function() end))
for index, args in ipairs{table.pack(),table.pack(nil),table.pack(''),table.pack('雪'),table.pack('雪',nil,1)} do
    local started, result
    local id = thread.dispatch(function()
        started = true
        result = outcome(thread.kill, table.unpack(args,1,args.n))
    end)
    thread.wait(id)
    assert(started)
    if index <= 2 then assert(result == nil) -- task terminates before assignment
    else assert(result == "!bad argument #1(thread_id) to 'thread.kill' (number expected, got string)") end
end
local id = thread.dispatch(function() sys.msleep(200) end)
assert(thread.kill(id) and not thread.kill(id))
thread.disable()
assert(thread.disabled())
local ok, e = pcall(thread.sleep)
assert(not ok and e:find('`thread` is disabled.',1,true))
sys.log('NOT-THREAD xong')

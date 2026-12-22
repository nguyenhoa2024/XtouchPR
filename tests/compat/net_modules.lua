-- Pure-Lua modules: versions and members as the original reports them.
local bh = require 'binaryheap' for _, n in ipairs { 'binaryHeap', 'maxHeap', 'maxUnique', 'minHeap', 'minUnique' } do assert(type(bh[n]) == 'function', n) end
local h = bh.minUnique() h:insert(3, 'c') h:insert(1, 'a') h:insert(2, 'b') assert(h:pop() == 'a' and h:pop() == 'b' and h:size() == 1)
local cx = require 'coxpcall' assert(cx.pcall == pcall and cx.xpcall == xpcall and cx.running == coroutine.running)
local date = require 'date' assert(date.version == 20020001) assert(date(2020, 2, 29):adddays(1):fmt('%Y-%m-%d') == '2020-03-01') assert(date.isleapyear(2024) and date.diff('2020-01-02', '2020-01-01'):spandays() == 1)
local tw = require 'timerwheel' local fired = false local w = tw.new { now = function() return 0 end } w:set(0.01, function() fired = true end) assert(w:count() == 1 and not fired)
assert(package.loaded['copas'] == nil and package.loaded['websocket'] == nil, 'modules are loaded only when asked for')

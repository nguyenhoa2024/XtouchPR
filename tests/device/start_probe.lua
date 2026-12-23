-- How long a script needs from "start" to its first line: the script restarts itself eight times (the engine waits 300 ms each time, taken off here) and keeps the times in
-- log/start_probe.txt. Changes nothing else. Do not press Stop in between.
local now, path = sys.mtime(), XXT_HOME_PATH .. '/log/start_probe.txt'
local text = file.exists(path) and file.reads(path) or ''
local n, last = 0, tonumber(text:match('left (%d+)\n$'))
if last and now - last > 5000 then last = nil end                                 -- an earlier run was stopped
for _ in text:gmatch('left ') do n = n + 1 end
if not last then n, text = 0, 'start_probe\n' else text = text .. ('start %d: %d ms\n'):format(n, now - last - 300) end
if n >= 8 then
  file.writes(path, text .. 'done\n')
  sys.log((text:gsub('left %d+\n', ''))) return
end
file.writes(path, text .. ('left %d\n'):format(sys.mtime()))
os.restart()

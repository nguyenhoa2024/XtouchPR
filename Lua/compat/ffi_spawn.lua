-- lua-spawn (Daurnimator, MIT, third_party/lua-spawn/LICENSE): spawn and spawn.wait. The wait goes through the engine, so Stop works.
local posix, waitpid, as_root = ...
local names = { exited = 'exit', killed = 'signal', stopped = 'stop' }
local wait = {}
function wait.waitpid(pid, options)
  local nohang = type(options) == 'table' and options.nohang or type(options) == 'number' and options % 2 == 1
  local which, what, code = waitpid(pid == nil and -1 or pid, nohang)
  if which == nil then return nil, what, code end
  if which == 0 then return false end
  what = names[what] or what
  if what == 'exit' and code == 0 then return true, what, code end
  return nil, what, code
end
local spawn = {}
-- As root, like every program of a script; as the app when the system refuses that.
function spawn.start(program, ...)
  local attr = posix.new_attr() if attr and as_root(attr) then local pid, e, n = posix.spawnp(program, nil, attr, { program, ... }, nil) if pid or n == 2 then return pid, e, n end end
  return posix.spawnp(program, nil, nil, { program, ... }, nil)
end
function spawn.run(...)
  local pid, err, errno = spawn.start(...)
  if pid == nil then return nil, err, errno end
  return wait.waitpid(pid)
end
function spawn.system(arg) return spawn.run('/bin/sh', '-c', arg) end
return spawn, wait

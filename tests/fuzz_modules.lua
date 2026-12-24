-- Functions of the modules that scripts load with require(), and the methods of the objects they give, called with arbitrary arguments (tests/fuzz.c, built with ASan/UBSan). A Lua error is fine; a crash, an overflow or a hang is not.
local seed = tonumber(FUZZ_SEED) or 1 math.randomseed(seed)
local R = math.random
local cv = require('image.cv')
local function img() local w, h = R(1, 40), R(1, 40) local v = image.new(w, h) for i = 1, 40 do v:set_color(R(0, w - 1), R(0, h - 1), R(0, 0xFFFFFF)) end return v end
local types = { 'uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64' }
local objects = {}                                                       -- userdata seen, one list for each metatable
local function kept(v) if type(v) == 'userdata' then local m = getmetatable(v) if type(m) == 'table' then local l = objects[m] or {} objects[m] = l l[#l % 12 + 1] = v end end end
local function mat()                                                     -- 1 to 4 channels, any type
  local m = cv.from_image(img())
  if R(3) > 1 then local ok, g = pcall(cv.cvt_color, m, ({ 'rgb2gray', 'bgr2gray', 'rgb2hsv' })[R(3)]) if not ok then ok, g = pcall(cv.extract_channel, m, R(0, 3)) end if ok and g then m = g end end
  if R(2) == 1 then local ok, g = pcall(m.astype, m, types[R(7)]) if ok and type(g) == 'userdata' then m = g end end
  return m
end
local words = { 'uint8', 'float32', 'linear', 'nearest', 'area', 'cubic', 'lanczos4', 'rect', 'ellipse', 'cross', 'otsu', 'binary', 'reflect', 'replicate', 'constant', 'gray', 'bgr2gray', 'rgb', '', '\0\255', 'x', 'sum', 'max', '*a', 'r', 'w', '%d+', '(a|b)*c', 'UTF-8', 'GBK', 'a: [1, 2', '<plist/>', 'select 1' }
local small = FUZZ_SET == 2                                                -- even seeds: modules; odd ones: global functions and tables, many of which wait as long as a number says
local function val(d)
  d = d or 0
  local k = R(24)
  if small and k == 7 then return ({ 0 / 0, -1, 0, 0.5, 65536 / 65535 })[R(5)] end
  if k <= 5 then return R(-3, 30) elseif k == 6 then return R() * 20 - 5
  elseif k == 7 then return ({ 0 / 0, math.huge, -math.huge, math.maxinteger, math.mininteger, 1 << 31, -1 << 31, 1e300, 65536, 2147483647, 1 << 62 })[R(11)]
  elseif k == 8 then return words[R(#words)] elseif k == 9 then return ('ab'):rep(R(0, 300)) elseif k == 10 then return R(2) == 1 elseif k == 11 then return nil elseif k == 12 then return img()
  elseif k <= 17 then return mat() elseif k == 18 then local m, l = next(objects) for _ = 1, R(0, 20) do local a, b = next(objects, m) if a then m, l = a, b end end return l and l[R(#l)]
  elseif k == 19 then return function() return R(0, 3) end
  elseif d < 3 then local t = {} for i = 1, R(0, 5) do t[i] = val(d + 1) end
    if R(2) == 1 then t[({ 'type', 'size', 'x', 'y', 'width', 'height', 'w', 'h', 'fx', 'fy', 'interpolation', 'border', 'thickness', 'scale', 'mask', 'method', 'threshold', 'kernel', 'sigma', 'iterations', 'shape', 'channels', 'mode', 'limit', 'color', 'data', 'level' })[R(27)]] = val(d + 1) end return t end
  return R(0, 9)
end
-- Wait for something, end the script, or touch the machine: tests/fuzz.lua has the same rule.
local out = { 'kill', 'exec', 'popen', 'fork', 'spawn', 'daemon', 'signal', 'launch', 'rm', 'remove', 'delete', 'unlink', 'rename', 'move', 'clear', 'chmod', 'chown', 'chdir', 'chroot', 'set[a-z]*[ug]id', 'setp', 'link', 'write', 'append', 'mkdir', 'mkfifo', 'mkst', 'mkdt', 'truncate', 'copy', 'download',
  'upload', 'restart', 'xattr', 'install', 'dlopen', 'setenv', 'unsetenv', 'stop', 'exit', 'abort', 'sleep', 'wait', 'pause', 'alarm', 'read$', 'getch', 'loop', 'step', 'run', 'accept', 'receive', 'connect', 'select', 'poll', 'request', 'perform', 'dup', 'close', 'open', 'fdopen', 'pipe', 'nice', 'umask', 'tc[a-z]+', 'flock',
  'lockf', 'fcntl', 'ftw', 'settimeofday', 'rlimit', 'listen', 'bind', 'serve', 'yield', 'copas', 'dirtree', 'files', 'capture', 'stat$', 'glob', 'raise', 'sync', 'openlog', 'syslog', 'LOG_', 'pump', 'sched', 'getpgrp', 'pathconf', 'ttyname', 'ctermid', 'interrupt', 'dirent', 'dir$', 'touch$', 'login' }
local function risky(n) if n:find('^image%.cv') then return n:find('imwrite') or n:find('write') or n:find('wait') end for _, w in ipairs(out) do if n:find(w) then return true end end return false end
local list, seen = {}, {}
local function add(t, name, d) if seen[t] or d > 3 then return end seen[t] = true
  for k, f in pairs(t) do local n = name .. '.' .. tostring(k) if type(f) == 'function' then if not risky(n) then list[#list + 1] = { n, f } end elseif type(f) == 'table' and k ~= '_G' and k ~= 'package' then add(f, n, d + 1) end end end
local names = {} for k in pairs(package.preload) do names[#names + 1] = k end table.sort(names)
seen[_G] = true for _, n in ipairs { 'os', 'io', 'debug', 'package', 'coroutine', 'thread', 'proc', 'app', 'sys', 'touch', 'key', 'dialog', 'xui', 'file', 'http', 'ftp', 'vpnconf', 'clear' } do if _G[n] then seen[_G[n]] = true end end
for _, n in ipairs(names) do if not (n:find('^copas') or n:find('^posix%.unistd') or n:find('^websocket') or n:find('^socket') or n == 'ev' or n == 'unix') then local ok, m = pcall(require, n) if ok and type(m) == 'table' then add(m, n, 1) end end end
if small then
  list, seen = {}, { [_G] = true }
  local no = { 'memory', 'pointer', 'spin', 'fork', 'daemon', 'root', 'lua_', 'luaExit', 'getmeta', 'setmeta', 'collect', 'require', 'dofile', 'kill', 'xxtouch', 'watcher', 'jetsam', 'reboot', 'Sleep', 'sleep', 'register', 'show', 'alert', 'input_box', 'dialog', 'webview', 'httpGet', 'httpPost',
    'ftp', 'cloud', 'getNet', 'vpnconf', 'thread', 'timer', 'catch', 'proc_', 'hid_', 'record', 'wait', 'interval', 'lock', 'File', 'saveImage', 'snap', 'print', 'Log', 'delFile', 'install', 'coroutine', 'debug', 'package', 'io%.', 'os%.', 'lfs', 'file', 'zip', 'path', 'warn', 'error', 'load', 'simple_http', 'init', 'toast' }
  local function off(n) if risky(n) then return true end for _, w in ipairs(no) do if n:find(w) then return true end end return false end
  for k, v in pairs(_G) do
    if type(v) == 'function' then if not off(k) then list[#list + 1] = { k, v } end
    elseif type(v) == 'table' and type(k) == 'string' and not off(k .. '.') then for q, f in pairs(v) do local n = k .. '.' .. tostring(q) if type(f) == 'function' and not off(n) then list[#list + 1] = { n, f } end end end
  end
end
table.sort(list, function(a, b) return a[1] < b[1] end)
local cvs = {} for _, e in ipairs(list) do if e[1]:find('^image%.cv') then cvs[#cvs + 1] = e end end
local made = 0
local function call(name, f, ...)
  if FUZZ_TRACE then sys.log('> ' .. name) end
  local c0 = os.clock() local r = table.pack(pcall(f, ...)) local c = os.clock() - c0
  if c > 5 then error(('slow: %s %.1f s'):format(name, c)) end
  for i = 2, math.min(r.n, 4) do kept(r[i]) end
end
for i = 1, tonumber(FUZZ_N) or 4000 do
  local a, n = {}, R(0, 7) for k = 1, n do a[k] = val() end
  local k = R(10)
  if k <= 5 and #cvs > 0 then local e = cvs[R(#cvs)] if R(4) > 1 then a[1] = mat() n = math.max(n, 1) end if type(a[1]) == 'userdata' then made = made + 1 end call(e[1], e[2], table.unpack(a, 1, n))
  elseif k <= 8 then local e = list[R(#list)] call(e[1], e[2], table.unpack(a, 1, n))
  else                                                                   -- a method of an object seen before
    local ms = {} for m in pairs(objects) do ms[#ms + 1] = m end
    if #ms > 0 then local m = ms[R(#ms)] local ix = type(m.__index) == 'table' and m.__index or m local fs = {} for q, f in pairs(ix) do if type(f) == 'function' and type(q) == 'string' and not (q == '__gc' or q == '__close') and not risky(q) then fs[#fs + 1] = q end end table.sort(fs)
      if #fs > 0 then local q = fs[R(#fs)] local o = objects[m][R(#objects[m])] call('object:' .. tostring(m.__name) .. ':' .. q, ix[q], o, table.unpack(a, 1, n)) end end
  end
end
sys.log(#list, 'functions', #cvs, 'of image.cv', made, 'calls with a matrix or picture')

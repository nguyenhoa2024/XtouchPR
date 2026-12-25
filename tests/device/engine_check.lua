-- Engine part on a phone, inside XtouchPR: the faults fixed in the review of the engine. Prints "PASS name", "FAIL name -> what came back" and "INFO …" with times; the same lines go to log/engine_check.txt.
-- Safe by design: valid arguments only, writes one folder log/engine_check_d and removes exactly the files it made, one short touch beside the clock, starts no other application. The automatic brightness and the level are put back.
local out, fails = {}, 0
local function put(s) out[#out + 1] = s print(s) file.writes(XXT_LOG_PATH .. '/engine_check.txt', table.concat(out, '\n') .. '\n') end
local function check(name, f) local ok, v, e = pcall(f) if ok and v then put('PASS ' .. name) else fails = fails + 1 put('FAIL ' .. name .. ' -> ' .. tostring(ok and (e or v) or v)) end end
local function ms(n, f) local t = sys.mtime() for i = 1, n do f(i) end return (sys.mtime() - t) / n end
local W, H = screen.size() local D = XXT_LOG_PATH .. '/engine_check_d' file.mkdir_p(D)

-- first touch of this run of the app (the client is made ready on a thread when the script starts)
sys.msleep(50) local first = ms(1, function() touch.on(W // 2, 20):off() end) put(('INFO first touch %.2f ms (before 3.5, original 0.1), then %.3f ms'):format(first, ms(10, function() touch.on(W // 2, 20):off() end)))
-- pictures: only the rows that are needed
screen.get_color(5, 5) put(('INFO get_color %.1f ms (before 14, original 8), is_colors %.1f, find_color 100x100 %.1f, image 100x100 %.1f, whole image %.1f ms'):format(ms(20, function() screen.get_color(10, 10) end), ms(20, function() screen.is_colors({ { 10, 10, 0 }, { 20, 20, 0 } }, 90) end),
  ms(20, function() screen.find_color({ { 0, 0, 0x12fe57 } }, 95, 0, 0, 99, 99) end), ms(20, function() screen.image(0, 0, 99, 99) end), ms(20, function() screen.image() end)))
check('one pixel is the pixel of the whole picture, in every orientation', function()
  for o = 0, 3 do screen.init(o) local w, h = W, H if o == 1 or o == 2 then w, h = H, W end
    local bad for try = 1, 3 do bad = nil local whole = screen.image() for i = 1, 12 do local x, y = (i * 53) % w, h - 1 - (i * 97) % (h - h // 10) local a, b = screen.get_color(x, y), whole:get_color(x, y) local part = screen.image(x, y, x, y):get_color(0, 0) if a ~= b or part ~= b then bad = ('orientation %d at %d, %d: %06x %06x %06x'):format(o, x, y, a, part, b) end end if not bad then break end sys.msleep(300) end
    if bad then screen.init(0) return false, bad .. ' (or the screen changed meanwhile)' end
  end screen.init(0) return true
end) screen.init(0)
check('300 dropped pictures do not stay in memory', function() collectgarbage() local a, top = app.used_memory(), 0 if type(a) ~= 'number' then return false, 'app.used_memory: ' .. tostring(a) end for i = 1, 300 do local p = screen.image() if i % 20 == 0 then top = math.max(top, app.used_memory()) end end put(('INFO memory %+.0f MB at most (one picture %.1f MB)'):format((top - a) / 1048576, W * H * 4 / 1048576)) return top - a < 110 * 1048576, (top - a) // 1048576 .. ' MB' end)
-- finalizers written in Lua wait for the native function
-- The collector works by generations: it comes after 20 % more memory (250 KiB here), and 60 rounds on a screen without a dark point leave 25 KiB. An object that got old waits for a
-- whole collection, which a loop with young garbage alone never brings. So for these rounds it goes step by step and once round with every step: it comes inside find_color.
check('a finalizer that lets go of the screen', function() local n, live = 0, true local function arm() setmetatable({}, { __gc = function() n = n + 1 if live then screen.unkeep() arm() end end }) end
  local pause, mul = collectgarbage('setpause', 0), collectgarbage('setstepmul', 1000) local mode = collectgarbage('incremental', 0, 0, 30) collectgarbage() arm()
  local ok, e = pcall(function() for i = 1, 60 do screen.keep() screen.find_color({ { 0, 0, 0 }, find_all = true, max_results = 1000 }, 50, 0, 0, 200, 200) end end)
  collectgarbage('incremental', pause, mul, 13) collectgarbage(mode) live = false screen.unkeep() if not ok then error(e, 0) end put('INFO ' .. n .. ' finalizers in 60 rounds') return n > 0, 'no finalizer ran' end)
check('the collector still runs every finalizer', function() local n = 0 for i = 1, 100 do setmetatable({}, { __gc = function() n = n + 1 end }) end collectgarbage() return n == 100, n end)
-- files
-- file.list(folder, true): full paths, the content first and the folder itself last, as in the original (tests/compat/observed_n4sys.lua)
check('file.list, file.find', function() for i = 1, 3 do file.writes(D .. '/f' .. i, 'x') end local all = file.list(D, true) return #file.list(D) == 3 and #all == 4 and all[4] == D and #file.find(D .. '/f*') == 3, #file.list(D) .. ', ' .. #all .. ', ' .. #file.find(D .. '/f*') end)
check('a script file in GBK over 256 KiB', function() file.writes(D .. '/big.lua', 'local s = [[' .. ('\xC4\xE3\xBA\xC3 '):rep(60000) .. ']] return #s') return dofile(D .. '/big.lua') == 300000 end)
check('modules by name', function() for _, n in ipairs { 'app', 'device', 'file', 'http', 'image', 'json', 'key', 'pasteboard', 'plist', 'screen', 'sys', 'thread', 'touch', 'utils', 'webview' } do if require(n) ~= _G[n] then return false, n end end return true end)
check('names of the image object', function() local i = image.new(2, 2) return i.__name == 'image_object' and i.__index ~= nil and i.__gc ~= nil and i.__tostring ~= nil end)
check('print is a table with limit and out', function() if type(print) == 'function' then return 'print was replaced by the runner' end return type(print) == 'table' and type(print.limit) == 'function' and type(print.out) == 'function', type(print) end)
-- programs: the example of the handbook with the built-in names of this device
local prog for _, p in ipairs { '/usr/bin/true', '/var/jb/usr/bin/true', '/bin/ls' } do if file.is_executable(p) then prog = p break end end
if prog then check('sys.task: streams after launch', function() local t = sys.task(prog) t:launch() t:wait_until_exit() return type(t:stdout():read()) == 'string' and t:termination_status() == 0, t:termination_status() end) else put('INFO sys.task not checked: no harmless program found') end
-- brightness: setting it ends the automatic control (handbook). Functions that set something return nothing, as in the original; false and the reason when it could not be done.
check('set_brightness ends the automatic brightness', function()
  local auto, level = device.is_auto_brightness_on(), device.brightness() if type(level) ~= 'number' then return false, 'device.brightness: ' .. tostring(level) end
  device.auto_brightness_on() local r = table.pack(device.set_brightness(level)) sys.msleep(300) local now = device.is_auto_brightness_on() if auto then device.auto_brightness_on() else device.auto_brightness_off() end
  return r.n == 0 and now == false, r.n .. ' values, ' .. tostring(r[1]) .. ', ' .. tostring(r[2]) .. ', automatic ' .. tostring(now)
end)
check('string.from_gbk', function() local v, e = string.from_gbk('\xff\xff') return string.from_gbk('\xC4\xE3\xBA\xC3') == '你好' and v == nil and e == 'invalid gbk string' end)
-- Lua 5.3 behaviour
check('math.randomseed takes any number', function() math.randomseed(sys.time()) return math.random(1, 10) <= 10 end)
check('a <= b from __lt alone', function() local m = { __lt = function(a, b) return a.v < b.v end } return setmetatable({ v = 1 }, m) <= setmetatable({ v = 2 }, m) end)
-- openssl: the real library. The sum is that of a PC, over the assembler for ARM
check('openssl: ciphers and digests as on a PC', function() local o = require 'openssl' local s, t = ('abc'):rep(1000), {} put('INFO ' .. table.concat({ o.version() }, ', '))
  for _, n in ipairs { 'md5', 'sha1', 'sha256', 'sha512', 'sha3-256', 'sm3', 'ripemd160', 'blake2b512' } do t[#t + 1] = o.digest.digest(n, s) end
  for _, n in ipairs { 'aes-128-cbc', 'aes-256-ctr', 'aes-256-gcm', 'aes-128-xts', 'chacha20', 'chacha20-poly1305', 'des-ede3-cbc', 'camellia-256-cbc', 'sm4-ctr', 'rc4', 'aria-128-ctr' } do local k = o.cipher.get(n):info().key_length t[#t + 1] = o.digest.digest('sha256', o.cipher.encrypt(n, s, ('0123456789abcdeffedcba9876543210'):sub(1, k), 'ivivivivivivivi1')) end
  local h = o.digest.digest('sha256', table.concat(t)) return h == '91b723419bc0d8fc9ab280b72af42fc58ab5652ef6fec2610c274fd2d38e14e3', h end)
check('openssl.ec, X25519', function() local o = require 'openssl' local function key(n) return n and o.pkey.new('ec', n) or o.pkey.ctx_new('X25519'):keygen() end for _, n in ipairs { 'prime256v1', 'secp384r1', false } do local a, b = key(n), key(n) if a:derive(b) ~= b:derive(a) then return false, n or 'X25519' end end return true end)
check('openssl.pkey', function() local pkey = require('openssl').pkey local t = sys.mtime() local k = assert(pkey.new('rsa', 2048)) put(('INFO new RSA key 2048 bits %.0f ms'):format(sys.mtime() - t)) local pub = assert(pkey.read(k:get_public():export()))
  return k:decrypt(pub:encrypt('hello')) == 'hello' and pub:verify('m', k:sign('m')) == true and not pub:verify('n', k:sign('m')) and k:decrypt(pub:encrypt('x', 'oaep'), 'oaep') == 'x' end)
for _, n in ipairs { 'f1', 'f2', 'f3', 'big.lua' } do os.remove(D .. '/' .. n) end os.remove(D)
-- Last, everything above is saved: endless recursion through C must end in an error. In 0.9 and before this could end the app.
put('INFO now endless recursion: when no line follows, the app has ended here')
check('endless recursion ends in an error', function() local function f() return (('a'):gsub('.', f)) end local ok, e = pcall(f) return not ok and tostring(e):find('stack overflow') ~= nil, e end)
put(fails == 0 and 'ENGINE CHECK: ALL PASS' or 'ENGINE CHECK: ' .. fails .. ' FAIL')

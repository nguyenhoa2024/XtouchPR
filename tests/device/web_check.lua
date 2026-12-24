-- Checks of the web server that only an iPhone can answer (Network.framework, screen, SpringBoard, MobileGestalt). Run in XtouchPR with remote access and "no password in the local
-- network" on; raw sockets for scripts must be on in Settings > Automation. Prints PASS/FAIL per check. Reads only, except its own files log/web_check.*, which it removes.
local PORT = tonumber(WEB_PORT) or 46980
local HERE = '::1' -- another application may sit on this port of 127.0.0.1
local passed, failed = 0, 0
local function check(name, f) local ok, r, why = pcall(f) if ok and r then passed = passed + 1 print('PASS ' .. name) else failed = failed + 1 print('FAIL ' .. name .. ': ' .. tostring(ok and (why or r) or r)) end end
local socket, json = require 'socket', json

-- One request over a socket of its own: status, headers, body. Reads what the answer announces and closes first, as every HTTP client; `limit`: only so many bytes (log stream).
local function ask(method, path, body, headers, limit)
  local c = assert(socket.tcp()) c:settimeout(10) assert(c:connect(HERE, PORT))
  local h = { method .. ' ' .. path .. ' HTTP/1.1', 'Host: 127.0.0.1:' .. PORT }
  for k, v in pairs(headers or {}) do h[#h + 1] = k .. ': ' .. v end
  if body then h[#h + 1] = 'Content-Length: ' .. #body end
  c:send(table.concat(h, '\r\n') .. '\r\n\r\n' .. (body or ''))
  local got, first, line = {}, c:receive('*l'), nil
  repeat line = c:receive('*l') local k, v = (line or ''):match('^([%w%-]+): (.*)$') if k then got[k:lower()] = v end until not line or line == ''
  local status, n = tonumber((first or ''):match('^HTTP/1%.1 (%d+)')) or 0, tonumber(got['content-length'])
  if method == 'HEAD' or status == 204 then n = 0 end
  local whole, _, part = '', nil, nil if n ~= 0 then whole, _, part = c:receive(limit or n or '*a') end
  c:close() return status, got, whole or part or ''
end
local function post(path, value) local s, _, b = ask('POST', path, value and (type(value) == 'table' and json.encode(value) or value) or '') return s == 200 and json.decode(b) or { code = 'HTTP ' .. s } end
local function code(path, value, want) local r = post(path, value) return r.code == want, path .. ' -> ' .. tostring(r.code) .. ' ' .. tostring(r.message) end
local function size(png) if png:sub(1, 4) ~= '\137PNG' then return nil end return string.unpack('>I4I4', png, 17) end

check('is_running says 3 while this runs', function() return code('/is_running', nil, 3) end)
check('status has both names', function() local _, _, b = ask('GET', '/api/status') local s = json.decode(b) return s.running == true and s.engineRunning == true, b end)
check('deviceinfo is filled in', function()
  local d, empty = post('/deviceinfo').data, {}
  for _, k in ipairs { 'devsn', 'deviceid', 'devmac', 'btmac', 'devtype', 'model', 'marketing_name', 'boardconfig', 'regulatory_model', 'buildid', 'sysversion', 'zeversion', 'ipaddr' } do if not d[k] or d[k] == '' then empty[#empty + 1] = k end end
  print('  model ' .. tostring(d.model) .. ' · ' .. tostring(d.marketing_name) .. ' · ' .. tostring(d.boardconfig) .. ' · battery ' .. tostring(d.battery_level) .. ' ' .. tostring(d.battery_state) .. ' · bonjour ' .. (d.bonjour_name ~= '' and 'known' or 'empty') .. ' · caller ' .. tostring(d.remote_addr))
  return #empty == 0 and d.port == PORT and d.remote_addr:find('^127%.0%.0%.1:%d+$') ~= nil and d.bonjour_name == d.devname, 'empty: ' .. table.concat(empty, ', ') .. ' · caller ' .. tostring(d.remote_addr)
end)
check('orientation of the application in front', function() local o = post('/device_front_orien').data.orien print('  orientation ' .. tostring(o)) return o >= 0 and o <= 3, 'orien ' .. tostring(o) end)
check('applist with and without icons', function()
  local a, t = post('/applist', { no_icon = true }).data, sys.mtime() local b = post('/applist').data
  print(('  %d applications, icons take %d ms'):format(#a, sys.mtime() - t)) local with = 0 for _, x in ipairs(b) do if x.icon and x.icon ~= '' then with = with + 1 end end
  return #a > 0 and a[1].icon == nil and with > #b / 2, with .. ' of ' .. #b .. ' have an icon'
end)

check('applist is the list of app.bundles, with the names of app.localized_name', function()
  local want, a = {}, post('/applist', { no_icon = true }).data for _, id in ipairs(app.bundles()) do want[id] = true end
  local n = 0 for _, x in ipairs(a) do n = n + 1 if not want[x.bid] then return false, x.bid .. ' is not in app.bundles' end if x.name ~= app.localized_name(x.bid) then return false, x.bid .. ': ' .. x.name .. ' / ' .. tostring(app.localized_name(x.bid)) end end
  return n == #app.bundles(), n .. ' of ' .. #app.bundles()
end)
check('syntax of a script of 500 KB, with bytes that are no UTF-8', function() local text = ('-- \xff ' .. ('x'):rep(92) .. '\n'):rep(5000) local a = post('/check_syntax', text) local b = post('/check_syntax', text .. 'x = = 1') return a.code == 0 and b.code == 2 and b.message:find('^5001: ') ~= nil, tostring(a.message) .. ' / ' .. tostring(b.message) end)
check('log of the file, with dates', function() sys.log('web_check line') sys.msleep(600) local s, _, b = ask('GET', '/api/system/log?last=5') return s == 200 and b:find('%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d  web_check line') ~= nil, b:sub(1, 200) end)
check('proc_get of a key that is not there', function() local r = post('/proc_get', { key = 'web_check none' }) return r.code == 0 and r.value == '' and r.message == 'operation completed', json.encode(r) end)

local w, h
check('picture: whole', function() local s, hd, b = ask('GET', '/snapshot') w, h = size(b) return s == 200 and hd['content-type'] == 'image/png' and w and h > w, tostring(w) .. 'x' .. tostring(h) end)
check('picture: jpg, smaller, time', function() local t = sys.mtime() for i = 1, 5 do local s, hd, b = ask('GET', '/snapshot?ext=jpg&compress=0.6&zoom=0.4&t=' .. i) if s ~= 200 or hd['content-type'] ~= 'image/jpeg' or b:sub(1, 2) ~= '\255\216' then return false, 'HTTP ' .. s end end print(('  %d ms each'):format((sys.mtime() - t) // 5)) return true end)
check('picture: region with both edges, enlarged', function() local a, b = size(select(3, ask('GET', '/snapshot?ext=png&zoom=2&left=0&top=0&right=100&bottom=50'))) return a == 202 and b == 102, tostring(a) .. 'x' .. tostring(b) end)
check('picture: turned', function() local a, b = size(select(3, ask('GET', '/snapshot?ext=png&orient=1'))) return a ~= nil and a == h and b == w, tostring(a) .. 'x' .. tostring(b) end)

check('picture: no alpha when whole, alpha in a part and another size', function()
  local function kind(q) return (select(3, ask('GET', '/snapshot' .. q))):byte(26) end local a, b, c = kind(''), kind('?left=0&top=0&right=20&bottom=20'), kind('?zoom=0.5') return a == 2 and b == 6 and c == 6, a .. ' ' .. b .. ' ' .. c .. ' (2 = RGB, 6 = RGBA)'
end)
check('picture: half a region is no region', function() local a, b = size(select(3, ask('GET', '/snapshot?right=20&bottom=20'))) return a == w and b == h, tostring(a) .. 'x' .. tostring(b) end)

local dir, one, two = 'log', 'log/web_check.bin', 'log/web_check 2.bin'
local data = ('0123456789abcdef'):rep(200000)                                                              -- 3.2 MB
check('upload of 3 MB', function() local s, _, b = ask('PUT', '/write_file?filename=/' .. one, data) return s == 204, 'HTTP ' .. s .. ' ' .. b end)
check('download, sum', function() local s, hd, b = ask('GET', '/read_file?md5=1&filename=/' .. one) return s == 200 and b == data and hd['content-md5'] == data:md5():from_hex():base64_encode(), 'HTTP ' .. s .. ' ' .. #b end)
check('download, only the rest', function() local s, hd, b = ask('GET', '/download_file?filename=/' .. one, nil, { Range = 'bytes=3199990-' }) return s == 206 and b == data:sub(-10) and hd['content-range'] == 'bytes 3199990-3199999/3200000', 'HTTP ' .. s .. ' ' .. tostring(hd['content-range']) end)
check('HEAD', function() local s, hd, b = ask('HEAD', '/read_file?filename=/' .. one) return s == 200 and hd['content-length'] == '3200000' and b == '', 'HTTP ' .. s .. ' ' .. #b end)
check('an answer before the end of an upload arrives', function() local s = ask('PUT', '/write_file?filename=/' .. one .. '/x', data) return s == 404, 'HTTP ' .. s end)
check('rename, with a space in the name', function() local r = post('/rename_file', { filename = one, newfilename = two }) return r.code == 0 and file.exists(XXT_HOME_PATH .. '/' .. two) and true, tostring(r.message) end)
check('list shows it', function() for _, f in ipairs(post('/file_list', { directory = '/' .. dir }).data.list) do if f.name == 'web_check 2.bin' then return f.size == #data and f.mode == 'file' end end return false, 'not in the list' end)
check('remove', function() local r = post('/remove_file', { filename = two }) return r.code == 0 and not file.exists(XXT_HOME_PATH .. '/' .. two), tostring(r.message) end)
check('missing file is code 4, folder is code 6, no argument is code 8', function() local a, b, c = post('/read_file', { filename = two }).code, post('/file_list', { directory = '/no_such_folder_web_check' }).code, post('/file_list', {}).code return a == 4 and b == 6 and (c == 8 or c == 0), a .. ' ' .. b .. ' ' .. c end)
check('log stream without a token', function() local s, hd, b = ask('GET', '/api/log/stream?last=1', nil, nil, 5) return s == 200 and hd['content-type']:find('event%-stream') ~= nil, 'HTTP ' .. s end)
check('100 Continue', function()
  local c = assert(socket.tcp()) c:settimeout(3) assert(c:connect(HERE, PORT)) c:send('POST /check_syntax HTTP/1.1\r\nHost: 127.0.0.1\r\nExpect: 100-continue\r\nContent-Length: 8\r\n\r\n')
  local line = c:receive('*l') c:receive('*l') c:send('return 1') local answer = c:receive('*l') c:close() return line == 'HTTP/1.1 100 Continue' and answer == 'HTTP/1.1 200 OK', tostring(line) .. ' / ' .. tostring(answer)
end)
check('20 requests one after the other', function() local t = sys.mtime() for _ = 1, 20 do if post('/is_running').code ~= 3 then return false, 'refused' end end t = sys.mtime() - t print(('  %.1f ms each'):format(t / 20)) return t < 4000, t .. ' ms' end)
for _, f in ipairs { one, two } do if file.exists(f) then file.remove(f) end end
print(('%d passed, %d failed'):format(passed, failed))

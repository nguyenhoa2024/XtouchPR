-- What the original sends and answers (24 Dec 2026, round four), against the local servers: cookies, header values, bodies, streams, httpGet/httpPost and ftp through curl.
local B, F = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT'), 'ftp://127.0.0.1:' .. os.getenv('FTP_PORT') local p = os.getenv('FTP_TMP') .. '/n4'
local function eq(a, b, n) if a ~= b then error((n or '') .. ' got ' .. tostring(a) .. ' expected ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 2) end return tostring(e) end
local function echo(...) local c, _, b = ... eq(c, 200, 'code') return json.decode(b) end
local function jar() local t = {} for c in http.cookies_for_url(B .. '/'):gmatch('[^; ]+') do t[#t + 1] = c end table.sort(t) return table.concat(t, ' ') end

-- a Cookie header of the script makes the kept ones for that address disappear; streams, httpGet and httpPost neither send nor keep any
http.get(B .. '/setcookie') eq(jar(), 'sid=abc two=2') http.get { url = B .. '/echo', headers = { cookie = 'z=1' } } eq(jar(), '', 'forgotten')
http.get(B .. '/setcookie') do local s = http.get_stream { url = B .. '/echo' } local d = json.decode((s:read(3000))) s:close() eq(d.headers.cookie, nil, 'stream') end eq(json.decode(httpGet(B .. '/echo', 5)).headers.cookie, nil, 'httpGet') http.new_proxy_session {}.delete_cookies_for_url(B .. '/')
httpGet(B .. '/setcookie', 5) eq(jar(), '', 'httpGet keeps none')

-- values: only texts, other than ASCII as \u1ebf, nothing with a line break; JSON as text is taken too
local h = echo(http.get(B .. '/echo', 5, { ['X-A'] = 'ế\u{1F600}', ['X-B'] = 5, ['X-C'] = 'a\r\nX-D: 1', ['X-E'] = '\xFF' })).headers eq(h['x-a'], '\\u1ebf\\ud83d\\ude00') eq(h['x-b'], nil) eq(h['x-c'], nil) eq(h['x-d'], nil) eq(h['x-e'], nil)
eq(echo(http.get(B .. '/echo', 5, '{"X-A":"b"}')).headers['x-a'], 'b') eq(echo(http.get { url = B .. '/echo', headers = 'X-A: b' }).headers['x-a'], nil)

-- bodies
eq(echo(http.post { url = B .. '/echo', json = { a = { 1, 'x/y' } } }).body, '{\n  "a" : [\n    1,\n    "x\\/y"\n  ]\n}') local r = echo(http.post { url = B .. '/echo', data = { a = '1' }, headers = { ['Content-Type'] = 'text/x' } }) eq(r.headers['content-type'], 'application/x-www-form-urlencoded')
eq(echo(http.post(B .. '/echo', 5, { ['Content-Type'] = 'text/x' }, 'd')).headers['content-type'], 'text/x') eq(echo(http.get(B .. "/echo?a'b", 5)).path, '/echo?a%27b') eq(echo(http.get { url = B .. '/echo?', params = { a = 1 } }).path, '/echo?&a=1')
for k, v in pairs { json = 'x', params = 'x', multipart = 5, headers = 5, data = true } do local want = ({ headers = 'table or string', data = 'string or table' })[k] or 'table' eq(err(http.post, { url = B .. '/echo', [k] = v }), ("bad argument #1 to field 'post' (field `%s` must be a %s)"):format(k, want)) end
eq(err(http.get, { url = B .. '/echo', download_file = '/no/such/dir/x' }), "bad argument #1 to field 'get' (field `download_file` must be a valid path)")

-- progress is asked by the clock; true gives up
do local n = 0 local c, h2, b = http.get { url = B .. '/slow', timeout = 9, progress_interval_ms = 50, progress = function() n = n + 1 return n == 3 end } eq(c, -1) eq(h2, nil) eq(b, nil) eq(n, 3) end

-- closing inside listen, reasons as given
do local s, log = http.get_stream { url = B .. '/chunks' }, {} local a, b = s:listen { on_data = function(_, x) x:close(5) end, on_error = function(w) log[1] = w end, on_close = function(w) log[2] = w end } eq(a, nil) eq(b, 5) eq(log[1], 5) eq(log[2], 5) local again a, b = s:listen { on_close = function(w) again = w end } eq(b, 5) eq(again, 5) end

-- httpGet and httpPost: no redirection, nothing unpacked, what has come so far when the line breaks
eq(httpGet(B .. '/redir', 5), 'moved') eq(httpGet(B .. '/gzip', 5):sub(1, 2), '\31\139') eq(#httpGet(B .. '/pause', 1), 50) r = json.decode(httpPost(B .. '/echo', 'x=1', 5, { ['X-A'] = 'b' })) eq(r.body, 'x=1') eq(r.headers['x-a'], 'b') eq(r.headers['user-agent'], nil) eq(r.headers['content-type'], 'application/x-www-form-urlencoded')
eq(httpGet('http://127.0.0.1:1/', 2), '') eq(httpGet('file:///etc/hosts'), '') eq(httpGet((B:gsub('http://', '')) .. '/status/404', 5), 'st') eq(err(httpGet), "bad argument #1 to '?' (string expected, got no value)") assert(err(function() httpGet(B, 'x') end):find("bad argument #2 to 'httpGet' (opt.number expected, got string)", 1, true))

-- ftp: folders are made on the way, lines end with a line feed, a longer file starts again, the function hears of every full piece
file.writes(p, ('0123456789'):rep(3000)) local ok, i = ftp.upload(p, F .. '/n4new/sub/u.bin', 5) eq(ok, true, tostring(i)) eq(i.size_upload, 30000) eq(math.type(i.speed_upload), 'integer') eq(ftp.size(F .. '/n4new/sub/u.bin'), 30000)
do local k = {} ok, i = ftp.upload(p, F .. '/n4new/sub/u.bin', 5, false, function(x) k[#k + 1] = x.size_upload end, 10000) eq(ok, true) eq(table.concat(k, ' '), '0 10000 20000') end
file.writes(p, ('x'):rep(40000)) ok, i = ftp.download(F .. '/n4new/sub/u.bin', p, 5, true) eq(ok, true) eq(i.start_pos, 0) eq(file.size(p), 30000) file.writes(p, ('0123456789'):rep(1000)) ok, i = ftp.download(F .. '/n4new/sub/u.bin', p, 5, true) eq(i.start_pos .. ' ' .. i.size_download, '10000 20000') eq(file.reads(p), ('0123456789'):rep(3000))
ok, i = ftp.download(F .. '/n4new/sub/u.bin', p, 5, false, function() return true end, 5000) eq(ok, false) eq(i, 'Failed writing received data to disk/application') eq(select(2, ftp.download(F .. '/a.txt', '/no/dir/x', 5)), '/no/dir/x: No such file or directory') eq(select(2, ftp.upload('/no/file', F .. '/z', 5)), 'No such file `/no/file`.')
eq(select(2, ftp.cmd(F .. '/', 'XYZ', 5)), 'Quote command returned error') assert(not ftp.list(F .. '/', 5):find('\r')) eq((ftp.rmf(F .. '/n4new/sub/u.bin', 5)), true) eq(ftp.size(B .. '/echo') ~= nil, true) assert(err(ftp.download, F .. '/a.txt', p, 5, 1):find('(opt.boolean expected, got integer)', 1, true)) os.remove(p)
sys.log('OBSERVED N4NET OK')

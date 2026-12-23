local dir, base, ftpb = os.getenv('EXT_DIR'), 'http://127.0.0.1:' .. os.getenv('HTTP_PORT'), 'ftp://127.0.0.1:' .. os.getenv('FTP_PORT')
local curl, safe = require('lcurl'), require('lcurl.safe')
assert(curl == require('curl') and curl == require('cURL') and safe == require('curl.safe') and safe == require('cURL.safe') and curl ~= safe)
-- hằng theo curl.h
for k, v in pairs {OPT_URL = 10002, OPT_WRITEFUNCTION = 20011, OPT_TIMEOUT = 13, OPT_TIMEOUT_MS = 155, OPT_CONNECTTIMEOUT = 78, OPT_CONNECTTIMEOUT_MS = 156, OPT_POSTFIELDS = 10015, OPT_POST = 47, OPT_NOBODY = 44, OPT_HTTPGET = 80, OPT_HTTPHEADER = 10023, OPT_CUSTOMREQUEST = 10036,
  OPT_USERAGENT = 10018, OPT_REFERER = 10016, OPT_COOKIE = 10022, OPT_FOLLOWLOCATION = 52, OPT_HEADERFUNCTION = 20079, OPT_USERPWD = 10005, OPT_SSL_VERIFYPEER = 64, INFO_RESPONSE_CODE = 0x200002, INFO_CONTENT_TYPE = 0x100012, INFO_TOTAL_TIME = 0x300003, INFO_EFFECTIVE_URL = 0x100001, E_OK = 0,
  E_COULDNT_CONNECT = 7, E_OPERATION_TIMEDOUT = 28, E_WRITE_ERROR = 23, E_UNKNOWN_OPTION = 48, AUTH_BASIC = 1} do assert(curl[k] == v, k) end
local function get(opt) local t = {} opt.writefunction = opt.writefunction or function(s) t[#t + 1] = s end local e = curl.easy(opt) assert(e:perform() == e) return table.concat(t), e end
-- GET: thân, mã, thông tin
local body, e = get{url = base .. '/a?x=1', useragent = 'UA/1', referer = 'http://r/', cookie = 'a=1; b=2', httpheader = {'X-Moc: 1', 'X-Rong;', 'Accept: x/y', 'X-Moc: 2'}}
assert(body:find('^GET /a%?x=1 HTTP/1.1\r\n') and body:find('User-Agent: UA/1\r\n', 1, true) and body:find('Referer: http://r/\r\n', 1, true) and body:find('Cookie: a=1; b=2\r\n', 1, true) and body:find('X-Moc: 1, 2\r\n', 1, true) and body:find('X-Rong: \r\n', 1, true) and body:find('Accept: x/y\r\n', 1, true), body)
assert(e:getinfo(curl.INFO_RESPONSE_CODE) == 200 and e:getinfo_response_code() == 200 and e:getinfo_content_type() == 'text/plain' and e:getinfo(curl.INFO_SIZE_DOWNLOAD) == #body and e:getinfo_total_time() > 0 and e:getinfo_content_length_download() == #body)
assert(e:getinfo_effective_url():find(base, 1, true) == 1 and curl.easy():getinfo_effective_url() == '') local r, er = safe.easy():getinfo_primary_ip() assert(r == nil and er:no() == 48)
-- HTTP: các cách đặt tuỳ chọn, POST, HEAD, PUT, method tuỳ ý
local t = {} e = curl.easy() assert(e:setopt(curl.OPT_URL, base .. '/p') == e and e:setopt{postfields = 'a=1&b=2', [curl.OPT_TIMEOUT] = 5} == e and e:setopt_writefunction(table.insert, t) == e) e:perform() body = table.concat(t)
assert(body:find('^POST /p ') and body:find('Content-Type: application/x-www-form-urlencoded\r\n', 1, true) and body:find('\r\n\r\na=1&b=2$'))
body = get{url = base .. '/j', post = true, postfields = '{"a":1}', httpheader = {'Content-Type: application/json'}} assert(body:find('Content-Type: application/json\r\n', 1, true) and not body:find('urlencoded') and body:find('{"a":1}$'))
body = get{url = base .. '/x', customrequest = 'PATCH', postfields = 'z'} assert(body:find('^PATCH /x ') and body:find('z$')) body, e = get{url = base .. '/h', nobody = true} assert(body == '' and e:getinfo_response_code() == 200)
body = get{url = base .. '/rong', post = 1} assert(body:find('^POST /rong ') and body:find('Content-Length: 0\r\n', 1, true)) e = curl.easy{url = base .. '/g', postfields = 'x'} e:setopt_httpget(true) t = {} e:setopt_writefunction(function(s) t[#t + 1] = s end):perform() assert(table.concat(t):find('^GET /g '))
local src = {'abc', 'def'} body = get{url = base .. '/up', upload = true, readfunction = function(n) assert(n == 16384) return table.remove(src, 1) end} assert(body:find('^PUT /up ') and body:find('abcdef$'))
body = get{url = base:gsub('127', 'nguoi:mat%%20khau@127') .. '/au'} assert(body:find('Authorization: Basic ' .. utils.base64_encode('nguoi:mat khau') .. '\r\n', 1, true)) body = get{url = base .. '/au', userpwd = 'u:p:q'} assert(body:find('Basic ' .. utils.base64_encode('u:p:q'), 1, true))
body = get{url = (base .. '/khong-scheme'):sub(8)} assert(body:find('^GET /khong%-scheme ')) body = get{url = base .. '/tiếng#manh'} assert(body:find('^GET /ti%%E1%%BA%%BFng HTTP')) body = get{url = base .. '/r', range = '0-9'} assert(body:find('Range: bytes=0-9\r\n', 1, true)) body = get{url = base .. '/doi', followlocation = true} assert(body:find('^GET /dich '))
-- khúc ghi 16 KiB; ghi ra tệp io.open; hàm header; HEADER
local sizes = {} body = get{url = base .. '/lon', writefunction = function(s) sizes[#sizes + 1] = #s end} assert(sizes[1] == 16384 and #sizes == 7 and sizes[7] == 100000 - 6 * 16384)
local f = assert(io.open(dir .. '/tai.txt', 'w+b')) curl.easy{url = base .. '/ngan', writefunction = f}:perform():close() f:seek('set') assert(f:read('a') == 'abcdxyz') f:close()
local head = {} get{url = base .. '/a', headerfunction = function(s) head[#head + 1] = s end} assert(head[1] == 'HTTP/1.1 200 \r\n' and head[#head] == '\r\n' and table.concat(head):find('X-Moc: co\r\n', 1, true)) body = get{url = base .. '/status/201', header = true} assert(body:find('^HTTP/1.1 201 \r\n.*\r\n\r\nloi$'))
local obj = {n = 0} function obj:write(s) self.n = self.n + #s end get{url = base .. '/ngan', writefunction = obj} assert(obj.n == 7) local ctx = {} local got e = curl.easy{url = base .. '/ngan'} e:setopt_writefunction(function(c, s) got = c == ctx and s end, ctx):perform() assert(got == 'abcdxyz')
-- callback: ngắt / trả lỗi / ném lỗi
local W = {function(s) return #s - 1 end, function() return false end, function() return nil end} for _, w in ipairs(W) do r, er = safe.easy{url = base .. '/a', writefunction = w}:perform() assert(r == nil and er == curl.error(curl.ERROR_EASY, curl.E_WRITE_ERROR)) r, er = safe.easy{url = base .. '/a', writefunction = print, headerfunction = w}:perform() assert(r == nil and er:no() == 23) end
r, er = safe.easy{url = base .. '/a', writefunction = function() return nil, 'LOI GHI' end}:perform() assert(r == nil and er == 'LOI GHI') local ok ok, er = pcall(function() safe.easy{url = base .. '/a', writefunction = function() error('NEM') end}:perform() end) assert(not ok and tostring(er):find('NEM'))
local seen = 0 get{url = base .. '/lon', noprogress = false, progressfunction = function(dt, dn, ut, un) seen = math.max(seen, dn) return 1 end} assert(seen > 0) r, er = safe.easy{url = base .. '/lon', writefunction = function() end, noprogress = false, progressfunction = function() return false end}:perform() assert(r == nil and er:name() == 'ABORTED_BY_CALLBACK')
-- biểu mẫu nhiều phần
f = assert(io.open(dir .. '/dinh.txt', 'wb')) f:write('tep') f:close()
local form = curl.form():add_content('a', 'mot', {'X-A: 1'}):add_buffer('b', 'b.bin', '\0\1'):add_file('c', dir .. '/dinh.txt'):add_stream('d', 'd.txt', 5, function() return 'abc' end) body = get{url = base .. '/f', httppost = form}
local bd = body:match('Content%-Type: multipart/form%-data; boundary=(%S+)\r\n') assert(bd and body:find('name="a"\r\nX-A: 1\r\n\r\nmot\r\n', 1, true) and body:find('name="b"; filename="b.bin"\r\nContent-Type: application/octet-stream\r\n\r\n\0\1\r\n', 1, true) and body:find('filename="dinh.txt"\r\nContent-Type: text/plain\r\n\r\ntep\r\n', 1, true) and body:find('abcab\r\n--' .. bd .. '--\r\n', 1, true))
assert(curl.form{ten = 'gia tri', ten2 = {name = 'x', data = 'y', type = 'text/plain'}}:get():find('gia tri', 1, true)) r, er = safe.easy{url = base .. '/f', httppost = safe.form():add_file('x', dir .. '/khong-co')}:perform() assert(r == nil and er:no() == curl.E_READ_ERROR)
-- lỗi mạng: bản thường ném đối tượng, bản .safe trả nil, đối tượng
local function no(url, opt) opt = opt or {} opt.url = url opt.writefunction = function() end local a, x = safe.easy(opt):perform() assert(a == nil, url) return x:no(), x end
assert(no('http://127.0.0.1:1/') == 7 and no('http://khong.test/') == 6 and no('aaaaa://123') == 1 and no('') == 3 and no('http://') == 3 and no('http://a b/') == 3 and no('gopher://x/') == 1 and select(1, no(base .. '/status/404', {failonerror = true})) == 22)
r, er = no('http://127.0.0.1:1/') assert(er:name() == 'COULDNT_CONNECT' and er:msg() == "Couldn't connect to server" and er:detail():find('^http: ') and tostring(er) == "[CURL-EASY][COULDNT_CONNECT] Couldn't connect to server (7)" and er:category() == 'CURL-EASY' and tostring(er):find('^%[CURL%-EASY%]%[COULDNT_CONNECT%] .* %(7%)$'))
ok, er = pcall(function() curl.easy{url = 'http://127.0.0.1:1/'}:perform() end) assert(not ok and er:no() == 7) r, er = safe.easy():perform() assert(r == nil and er:no() == 3)
local t0 = sys.tick() assert(no(base .. '/cham', {timeout_ms = 300}) == 28 and sys.tick() - t0 < 1500) t0 = sys.tick() assert(no(base .. '/cham', {connecttimeout_ms = 200}) == 28 and sys.tick() - t0 < 1500) t0 = sys.tick() assert(no(base .. '/cham', {timeout = 1}) == 28 and sys.tick() - t0 >= 990)
-- lỗi như lcurl: sai kiểu luôn ném; tuỳ chọn lạ / chưa hỗ trợ báo lỗi nêu tên, không bỏ qua
for _, bad in ipairs {{'url', 1}, {'url', true}, {'verbose', '1'}, {'httpheader', 'k:v'}, {'writefunction', nil}, {'timeout', 1.5}, {'httpheader', {'a\r\nb: c'}}} do assert(not pcall(function() local x = safe.easy() x['setopt_' .. bad[1]](x, bad[2]) end), bad[1]) end
for _, o in ipairs {{'proxy', 'http://x'}, {'cookiejar', '/x'}, {'ssl_verifypeer', false}, {'followlocation', false}, {'maxredirs', 3}, {'verbose', true}, {'httpauth', 2}, {'ssl_verifyhost', 0}, {'accept_encoding', 'zstd'}} do
  local x = safe.easy() r, er = x['setopt_' .. o[1]](x, o[2]) assert(r == nil and er:no() == 48 and tostring(er):lower():find(o[1], 1, true), o[1]) r, er = x:setopt{[o[1]] = o[2]} assert(r == nil) assert(not pcall(curl.easy, {[o[1]] = o[2]}))
end
r, er = safe.easy{url_111 = 'x'} assert(r == nil and er:name() == 'UNKNOWN_OPTION') assert(not pcall(curl.easy, {url_111 = 'x'}) and not pcall(safe.easy, {url = 123})) e = safe.easy() assert(e:setopt{verbose = false, ssl_verifypeer = 1, ssl_verifyhost = 2, nosignal = true, httpauth = curl.AUTH_BASIC, accept_encoding = 'gzip, deflate'} == e)
e = curl.easy{url = base .. '/a', postfields = 'x', timeout = 1} e:unsetopt_timeout() assert(e:reset() == e) r = pcall(e.perform, e) assert(not r) assert(e:setopt_writefunction(curl.null) == e and not pcall(e.setopt_writefunction, e) and not pcall(e.setopt_writefunction, e, print, {}, 1)) e:close() assert(not pcall(e.perform, e))
assert(curl.error(curl.ERROR_FORM, 0) ~= curl.error(curl.ERROR_EASY, 0) and curl.error(curl.ERROR_EASY, 0):name() == 'OK' and not pcall(curl.error, 'LA', 0) and curl._NAME == 'Lua-cURL' and curl._VERSION:find('^%d+%.%d+%.%d+') and curl.version_info('protocols').FTP)
ok, er = pcall(curl.share) assert(not ok and er:find('lcurl.share: chưa hỗ trợ', 1, true))
do -- multi: results as seen in the original
  local m = curl.multi() assert(m:perform() == 0 and m:info_read() == 0 and m:wait(1) == 0 and m:timeout() == -1 and tostring(m):find('^LcURL Multi'))
  local bad, n = curl.easy{url = 'http://127.0.0.1:1/', timeout = 3}, 0 local good = curl.easy{url = base .. '/a', writefunction = function(s) n = n + #s return true end}
  assert(m:add_handle(bad) == m and m:add_handle(good) == m) while m:perform() > 0 do m:wait(50) end local h, r1, e1 = m:info_read() assert(h == bad and r1 == nil and e1:name() == 'COULDNT_CONNECT') h, r1, e1 = m:info_read(true) assert(h == good and r1 == true and e1 == nil and n > 0 and m:info_read() == 0) m:remove_handle(bad)
  local seen = {} for data, kind, e2 in curl.multi_init():add_handle(curl.easy_init{url = base .. '/a'}):iperform() do seen[#seen + 1] = kind if kind == 'done' then assert(data == 200) end end assert(seen[1] == 'response' and seen[2] == 'header' and seen[#seen - 1] == 'data' and seen[#seen] == 'done') m:close() assert(not pcall(m.perform, m))
end
assert(e.unescape(curl.easy(), 'a%2Bb+%zz') == 'a+b+%zz' and curl.easy():escape('This+is ~-._é') == 'This%2Bis%20~-._%C3%A9')
-- ftp
t = {} e = curl.easy{url = ftpb:gsub('//', '//u:p@') .. '/thu%20muc/tep.txt', writefunction = function(s) t[#t + 1] = s end} e:perform() assert(table.concat(t) == 'noi dung ftp\n') assert(get{url = ftpb .. '/'} == '-rw- 1 tep.txt\r\n') assert(no(ftpb .. '/khong') == curl.E_FTP_COULDNT_RETR_FILE and no(ftpb .. '/x', {userpwd = 'sai:x'}) == curl.E_LOGIN_DENIED and no(ftpb .. '/x', {upload = true}) == 48)
-- tác vụ khác vẫn chạy trong lúc chờ mạng; nhiều lượt song song
local ticks, done = 0, 0 for i = 1, 4 do thread.dispatch(function() local a, x = safe.easy{url = base .. '/cham', timeout_ms = 400, writefunction = function() end}:perform() assert(a == nil and x:no() == 28) done = done + 1 end) end
thread.dispatch(function() while done < 4 do ticks = ticks + 1 sys.msleep(10) end end) t0 = sys.tick() while done < 4 do sys.msleep(10) end assert(ticks > 10 and sys.tick() - t0 < 1500, ticks)

-- bỏ tuỳ chọn phương thức, form đã giải phóng, đọc tệp hỏng, đọc đúng kích thước khai, POSTFIELDSIZE
do
  local C, S = require('lcurl'), require('lcurl.safe')
  local e = C.easy() for _, k in ipairs { { 'postfields', 'a', 'post' }, { 'nobody', true, 'nobody' }, { 'upload', true, 'upload' }, { 'httpget', true, 'httpget' } } do e:reset() e['setopt_' .. k[1]](e, k[2]) e['unsetopt_' .. k[3]](e) assert(e._how == nil, k[3]) end e:close()
  assert(C.OPT_POSTFIELDSIZE == 60 and C.OPT_POSTFIELDSIZE_LARGE == 30120) e = S.easy() assert(e:setopt(60, 2) == e and e:setopt_postfieldsize_large(2) == e) e:close()
  local f = C.form():add_content('x', 'abc') assert(#f:get() > 0) f:free() assert(not pcall(f.get, f) and not pcall(function() C.easy():setopt_httppost(f) end))
  f = C.form() f:add_file('x', '.') local ok, why = pcall(f.get, f) assert(not ok and tostring(why):find('26'), tostring(why))
  local p = file.currentdir() .. '/dong.txt' file.write(p, 'abcdef') local h = io.open(p, 'rb') local body = C.form():add_stream('x', 2, h):get() assert(body:find('\r\n\r\nab\r\n', 1, true) and h:seek() == 2) h:close() file.remove(p)
end

-- ngữ cảnh của READFUNCTION là false vẫn phải được truyền
do local n, x, k local e = require('lcurl').easy() e:setopt_url(base .. '/m') e:setopt_post(1) e:setopt_postfieldsize(3) e:setopt_readfunction(function(...) n = select('#', ...) x, k = ... error('DUNG') end, false) assert(not pcall(e.perform, e)) assert(n == 2 and x == false and k == 3, tostring(n)) e:close() end

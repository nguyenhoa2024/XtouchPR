-- http.* against tests/compat_net/httpd.py. Expected values: answers of the original engine (XXTouch 1.3.8, iOS 15.8.8) to the same calls, 2026-12-23.
local B = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT')
local n = 0
local function eq(a, b, w) n = n + 1 if a ~= b then error(('%s: got %s, expected %s'):format(w, tostring(a), tostring(b)), 2) end end
local function err(w, f, ...) local ok, e = pcall(f, ...) eq(ok, false, 'must fail') n = n + 1 if not e:find(w, 1, true) then error('got: ' .. e .. ' expected: ' .. w, 2) end end
local function echo(...) local c, h, b = ... eq(c, 200, 'code') return json.decode(b), json.decode(h), h end
-- requests
local r, h, text = echo(http.get(B .. '/echo?a=x y&u=你好&p=%41%zz#f')) eq(r.path, '/echo?a=x%20y&u=%E4%BD%A0%E5%A5%BD&p=%41%25zz', 'escaped') eq(h['Content-Type'], 'application/json', 'header') assert(text:find('^{\n  "') and text:find('"Content-Type" : "application\\/json"', 1, true), text)
eq(echo(http.get(B .. '/echo?a=x%20y', 5, {}, true)).path, '/echo?a=x%20y', 'raw')
r = echo(http.get(B .. '/echo', 5, { ['User-Agent'] = 'UA1', Cookie = 'a=1; b=2', ['X-Num'] = 12 })) eq(r.headers['user-agent'] .. r.headers.cookie .. tostring(r.headers['x-num']), 'UA1a=1; b=2nil', 'headers')
eq(echo(http.get { url = B .. '/echo', params = { arr = { 1, 2 } } }).path, '/echo?arr%5B0%5D=1&arr%5B1%5D=2', 'params') eq(echo(http.get { url = B .. '/echo?z=1', params = { hello = 'world' } }).path, '/echo?z=1&hello=world', 'params added')
eq(echo(http.get { url = B .. '/echo', data = 'D' }).body, '', 'get has no body')
r = echo(http.post(B .. '/echo', 5, {}, { b = 'x y' })) eq(r.body .. r.headers['content-type'], 'b=x%20yapplication/x-www-form-urlencoded', 'form')
r = echo(http.post { url = B .. '/echo', json = { a = 1 } }) eq(json.decode(r.body).a, 1, 'json') eq(r.headers['content-type'], 'application/json', 'json type')
for _, m in ipairs { 'put', 'delete', 'patch', 'options', 'trace', 'mkcol', 'copy', 'move', 'lock', 'unlock', 'propfind', 'proppatch' } do r = echo(http[m](B .. '/echo', 5, { A = '1' }, 'BODY')) eq(r.method .. r.body .. r.headers.a, m:upper() .. 'BODY1', m) end
do local c, t, b = http.head(B .. '/echo') eq(c, 200, 'head') eq(b, '', 'head body') assert(json.decode(t)) end
for _, s in ipairs { 404, 204, 500 } do eq((http.get(B .. '/status/' .. s)), s, 'status') end eq(select(3, http.get(B .. '/status/404')), 'st', '404 body')
eq(echo(http.get(B .. '/redir')).path, '/echo?from=redir', 'redirect') r = echo(http.post(B .. '/redir', 5, {}, 'BODY')) eq(r.method .. r.body, 'GET', 'post 302 becomes get') eq(select(3, http.get(B .. '/gzip')), 'hello gzip', 'gzip')
-- failures (whole seconds: Foundation on Linux cuts fractions off): -1, "", text; the limit reached while data was coming: -1, nil, nil
for _, u in ipairs { 'http://127.0.0.1:1/', 'foo', '' } do local c, t, e = http.get(u, 5) eq(c, -1, u) eq(t, '', u) assert(e:find('^Error Domain=NSURLErrorDomain Code=%-%d+ "'), e) end
do local c, t, e = http.get(B .. '/slow', 1) eq(c, -1, 'slow') eq(t, '', 'slow') assert(e:find('Code=-1001', 1, true), e) local a = table.pack(http.get(B .. '/drip3', 1)) eq(a[1], -1, 'cut') eq(a[2], nil, 'cut') eq(a[3], nil, 'cut') a = table.pack(http.get(B .. '/echo', 0)) eq(a[1], -1, '0') eq(a[2], nil, '0') end
err("bad argument #1(session) to 'http.get' (http_session_object expected, got nil)", http.get) err("bad argument #2(timeout) to 'http.get' (opt.number expected, got string)", http.get, B, 'x') eq((http.get(B .. '/echo', '5')), 200, 'number text')
eq(httpGet('http://127.0.0.1:1/', 2), '', 'httpGet failure') eq(json.decode(httpPost(B .. '/echo', 'dd', 5)).body, 'dd', 'httpPost')
-- files, progress
local p = os.getenv('FTP_TMP') .. '/f' eq(select(3, http.get { url = B .. '/echo', download_file = p }), p, 'download_file') assert(file.read(p):find('"method": "GET"', 1, true)) eq(select(3, http.get { url = B .. '/status/404', download_file = p }), p, '404 to file') eq(file.read(p), 'st', '404 file')
file.write(p, 'up\0x') r = echo(http.post { url = B .. '/echo', upload_file = p }) eq(r.len, 4, 'upload_file') eq(r.headers['content-type'], 'application/octet-stream', 'upload type') err('field `upload_file` must be a valid file path', http.post, { url = B .. '/echo', upload_file = '/nonexist' })
-- request
eq(echo(http.request('GET', B .. '/echo')).method, 'GET', 'request') r = echo(http.request('post', B .. '/echo', 5, { A = '1' }, 'BODY')) eq(r.method .. r.body .. r.headers.a, 'POSTBODY1', 'request post') eq(echo(http.request('FOO', B .. '/echo')).method, 'FOO', 'other method')
err("bad argument #1(session) to 'http.request' (http_session_object expected, got nil)", http.request) err("bad argument #2(url) to 'http.request' (string.table expected, got no value)", http.request, B)
-- forms, escapes
eq(http.escape('a b/c?d=你&~-_.!*()\'"%41'), 'a%20b%2Fc%3Fd%3D%E4%BD%A0%26~-_.%21%2A%28%29%27%22%2541', 'escape') eq(http.escape(12), '12', 'escape number') eq(http.unescape('a%20b+c%zz%4'), 'a b+c%zz%4', 'unescape') err("bad argument #1 to 'http.escape' (string expected, got no value)", http.escape) err("bad argument #1 to 'http.unescape' (string expected, got no value)", http.unescape)
local f = http.form_urlencoded_to_table('a=1&b=x+y&c=%41%20&a=2&d&=e&f=&g[0]=1&g[1]=2&h[k]=v&h[k2][z]=3&i[]=1&i[]=2')
eq(f.a .. '|' .. f.b .. '|' .. f.c .. '|' .. tostring(f.d) .. '|' .. f.f .. '|' .. f.g[1] .. f.g[2] .. '|' .. f.h.k .. f.h.k2.z .. '|' .. f.i, '2|x+y|A |nil||12|v3|2', 'form table') eq(http.form_urlencoded_to_table('?a=1#x')['?a'], '1#x', 'no url parsing') eq(next(http.form_urlencoded_to_table('')), nil, 'empty form')
eq(http.table_to_form_urlencoded { ['a b'] = "c d+~*'()!" }, 'a%20b=c%20d%2B~%2A%27%28%29%21', 'to form') eq(http.table_to_form_urlencoded { a = true }, 'a=1', 'true') eq(http.table_to_form_urlencoded { a = false }, 'a=0', 'false') eq(http.table_to_form_urlencoded { a = 1.5 }, 'a=1.5', 'float') eq(http.table_to_form_urlencoded('x'), nil, 'not a table')
-- cookies (the order is the system's: compared as a set; a Cookie header next to a stored cookie is checked on the device, Foundation on Linux differs)
local function set(c) local l = {} for x in tostring(c):gmatch('[^; ]+') do l[#l + 1] = x end table.sort(l) return table.concat(l, '; ') end
eq(http.cookies_for_url(B .. '/'), '', 'no cookies') http.get(B .. '/setcookie') eq(set(http.cookies_for_url(B .. '/x/y')), 'sid=abc; two=2', 'cookies') eq(set(echo(http.get(B .. '/echo')).headers.cookie), 'sid=abc; two=2', 'sent')
eq(http.new_proxy_session {}.delete_cookies_for_url(B .. '/'), true, 'delete') eq(http.cookies_for_url(B .. '/'), '', 'deleted') eq(http.cookies_for_url('zz'), '', 'bad url') err("bad argument #1 to 'http.cookies_for_url' (string expected, got no value)", http.cookies_for_url)
-- simple_http
assert(simple_http.get(B .. '/echo', 5, { A = '1' }):find('"a": "1"', 1, true)) eq(simple_http.get(B .. '/status/404'), nil, 'simple 404') eq(simple_http.get('http://127.0.0.1:1/'), nil, 'simple refused') err("bad argument #1(url) to 'simple_http.get' (string expected, got no value)", simple_http.get) err("bad argument #3(timeout) to 'simple_http.post' (opt.number expected, got table)", simple_http.post, B, 5, {})
sys.log('CHECKS ' .. n) sys.log('HTTP OK')

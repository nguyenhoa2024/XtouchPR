-- s.__req of http.*_stream: the async_http_request_object of the original 1.3.8-20261225. Shapes and messages as it answered on 2026-12-25
-- (iPhone 6s, iOS 15.8.5) for a small page of its own web server and for a port nobody listens on; here against tests/compat_net/httpd.py.
local B = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT')
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function wait(r) for _ = 1, 300 do if r:is_completion() then return end sys.msleep(10) end error('never complete', 2) end
local s = http.get_stream { url = B .. '/echo?x=1' } local r = s.__req local mt = debug.getmetatable(r)
eq(type(r), 'userdata') eq(mt.__name, 'async_http_request_object') for _, m in ipairs { 'cancel', 'is_completion', 'is_response_ready', 'progress', 'read_chunk', 'response_head', 'results' } do eq(type(mt.__index[m]), 'function', m) end
do local p = r:progress() local n = 0 for k, v in pairs(p) do n = n + 1 eq(math.type(v), 'integer', k) end eq(n, 4) for _, k in ipairs { 'count_of_bytes_expected_to_receive', 'count_of_bytes_expected_to_send', 'count_of_bytes_received', 'count_of_bytes_sent' } do eq(type(p[k]), 'number', k) end end
wait(r) eq(r:is_response_ready(), true) eq(r:is_completion(), true)
do local code, h = r:response_head() eq(code, 200) eq(type(h), 'string') eq(h:sub(1, 1), '{') eq(select('#', r:response_head()), 2) end
do local d, e = r:read_chunk() eq(type(d), 'string') eq(e, nil) eq(json.decode(d).path, '/echo?x=1') eq(select('#', r:read_chunk()), 2) d, e = r:read_chunk() eq(d, nil) eq(e, nil) end
do local code, h, e = r:results() eq(code, 200) eq(h:sub(1, 1), '{') eq(e, '') eq(select('#', r:results()), 3) end
eq(select('#', r:cancel()), 0) eq(r:is_completion(), true) eq(type(r:progress()), 'table') eq(select('#', r:cancel()), 0)
do local d, e = r:read_chunk(5) eq(d, nil) eq(e, 'request canceled') end
err("bad argument #1 to '?' (async_http_request_object expected, got no value)", mt.__index.is_completion) err("bad argument #1 to '?' (async_http_request_object expected, got number)", mt.__index.is_completion, 5)
eq(s:close(), true)
-- nobody listens
local probe = require('socket').bind('127.0.0.1', 0) local _, port = probe:getsockname() probe:close()
local s2 = http.get_stream { url = 'http://127.0.0.1:' .. math.tointeger(port) .. '/none', timeout = 3 } local r2 = s2.__req wait(r2) eq(r2:is_response_ready(), true)
do local code, h = r2:response_head() eq(code, -1) eq(h, '') local d, e = r2:read_chunk() eq(d, nil) eq(type(e), 'string') eq(e:find('NSURLErrorDomain', 1, true) ~= nil, true, e) local c2, h2, e2 = r2:results() eq(c2, -1) eq(h2, '') eq(e2, e) end
s2:close() do local d, e = r2:read_chunk() eq(d, nil) eq(e, 'request canceled', 'after the stream closed it') end
sys.log('ASYNCREQ OK')

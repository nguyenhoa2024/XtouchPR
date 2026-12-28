-- Every http.<method>_stream and its twin of a proxy session sends its own method and body; the server (tests/compat_net/httpd.py) says what arrived.
local B, n = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT'), 0
local S = http.new_proxy_session {}
for _, m in ipairs { 'copy', 'delete', 'get', 'lock', 'mkcol', 'move', 'options', 'patch', 'post', 'propfind', 'proppatch', 'put', 'trace', 'unlock' } do
  for where, f in pairs { http = http[m .. '_stream'], session = S[m .. '_stream'] } do
    local name = where .. '.' .. m .. '_stream'
    local s = f { url = B .. '/echo', headers = { A = '1' }, data = m ~= 'get' and 'x' .. m or nil } local code = s:response() assert(code == 200, name .. ': ' .. tostring(code))
    local r = json.decode(s:read()) assert(r.method == m:upper(), name .. ' sent ' .. tostring(r.method)) assert(r.headers.a == '1' and r.body == (m ~= 'get' and 'x' .. m or ''), name .. ': ' .. json.encode(r)) s:close() assert(s:is_closed())
    local ok, e = pcall(f, 'x') assert(not ok and e:find('table expected, got string', 1, true), name .. ': ' .. tostring(e)) ok, e = pcall(f) assert(not ok and e:find('got nil', 1, true) or not ok and e:find('no value', 1, true), name .. ': ' .. tostring(e))
    s = f { url = 'http://127.0.0.1:1/' } assert(s:response() == -1, name .. ': closed port') local d, why = s:read() assert(d == nil and type(why) == 'string', name)
    n = n + 1
  end
end
assert(n == 28)
sys.log('MATRIX STREAMS OK')

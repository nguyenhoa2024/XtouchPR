-- Thousands of requests of one script: sessions are used again, memory stays. Also at the same time, given up in the middle, and streams.
local B = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT')
local function kib() collectgarbage() collectgarbage() local f = io.open('/proc/self/statm') local _, r = f:read('n', 'n') f:close() return r * 4 end
local function get(p) local c, _, d = http.get(B .. (p or '/echo'), 10) assert(c == 200, p) return d end
for _ = 1, 200 do get() end
local a = kib() for _ = 1, 1500 do get() end local b = kib()
sys.log(('1500 requests: %d -> %d KiB (%+d)'):format(a, b, b - a)) assert(b - a < 3000, 'requests grow')
local n = 0 for _ = 1, 25 do local ids = {} for i = 1, 6 do ids[i] = thread.dispatch(function() assert(get '/gzip') n = n + 1 end) end for i = 1, 6 do thread.wait(ids[i], 20) end end assert(n == 150, 'at the same time: ' .. n)
for _ = 1, 20 do local s = http.get_stream { url = B .. '/drip2' } s:response(2) s:close() end
for _ = 1, 5 do local c = http.get(B .. '/slow', 0.05) assert(c ~= 200, 'time limit') end
assert(json.decode(get()).method == 'GET', 'after requests that were given up')
get('/setcookie') assert(json.decode(get()).headers.cookie, 'cookies are shared by all sessions')
-- A server that closes a kept connection just when it is used again: a question is asked again, an order is never sent twice.
get() assert(get('/drop') == 'on a new connection', 'GET is asked again')
get() local c = http.post(B .. '/drop', 10, {}, 'order=1') assert(c ~= 200, 'a lost POST is an error')
get() c = http.put(B .. '/drop', 10, {}, 'x') assert(c == 200, 'PUT on a new connection')
local got = json.decode(get '/dropped') assert(got.POST == 1 and got.PUT == 1, 'orders that arrived: ' .. json.encode(got))
sys.log('MANY OK')

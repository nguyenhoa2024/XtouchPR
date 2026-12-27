-- Arguments and results of the network modules, asked from the original (1.3.8-20261225) on 2026-12-27.
local function eq(a, b, w) if a ~= b then error(('%s: %s, expected %s'):format(w or '?', tostring(a), tostring(b)), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) if ok then error('no error', 2) end return tostring(e) end
local socket, url = require('socket'), require('socket.url')
-- an authority ends at "?" and "#" as well
local function P(s, want) local t = url.parse(s) for _, k in ipairs { 'authority', 'host', 'port', 'user', 'password', 'path', 'query', 'fragment' } do eq(t[k], want[k], s .. ' ' .. k) end end
P('http://h?x', { authority = 'h', host = 'h', query = 'x' }) P('http://h?a/b', { authority = 'h', host = 'h', query = 'a/b' }) P('http://h#a?b', { authority = 'h', host = 'h', fragment = 'a?b' })
P('http://h:8?q', { authority = 'h:8', host = 'h', port = '8', query = 'q' }) P('http://u:p@h#x@y/z', { authority = 'u:p@h', host = 'h', user = 'u', password = 'p', fragment = 'x@y/z' }) P('http://?q', { authority = '', query = 'q' })
P('http://h;p', { authority = 'h;p', host = 'h;p' }) P('http://h/p?q#f', { authority = 'h', host = 'h', path = '/p', query = 'q', fragment = 'f' })
eq(url.absolute('http://h?b', '?q#f'), 'http://h?q#f') eq(url.build(url.parse('http://h?q')), 'http://h?q')
local base = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT') local _, code = require('socket.http').request(base .. '?x=1') eq(math.type(code), 'integer', 'an address without a path')
-- functions of LuaSocket that pcall calls have their name
for _, k in ipairs { 'skip', 'sleep' } do local e = err(socket[k], {}) assert(e:find("^bad argument #1 to 'socket%.[%a.]*" .. k .. "' %(number expected, got table%)$"), e) end
local e = err(function() socket.skip('x') end) assert(e:find("bad argument #1 to '", 1, true) and e:find('(number expected, got string)', 1, true), e)
local t = socket.tcp() e = err(function() t:settimeout({}) end) assert(e:find("bad argument #1 to 'settimeout'", 1, true), e) t:close()
local u = socket.udp() u:settimeout(0) u:setsockname('127.0.0.1', 0) local a, b = u:receivefrom() eq(a, nil) eq(b, 'timeout') u:close()
-- copas, websocket
local copas = require('copas') assert(err(copas.timeout, 1):find('the callback parameter is required', 1, true)) eq(copas.timeout(0), true)
local sha1 = require('websocket.tools').sha1 eq(err(sha1), "bad argument #1 to 'websocket.tools.sha1' (string expected, got no value)") eq(err(sha1, true), "bad argument #1 to 'websocket.tools.sha1' (string expected, got boolean)") eq(sha1(1), sha1('1'))
print('OBSERVED NETGAP OK')

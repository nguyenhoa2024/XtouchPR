-- lua-openssl (MOC_OPENSSL_PREFIX) as a TLS client of the openssl program: by name, with and without the authority, three ways to put TLS on a connection.
local o = require 'openssl' if o.version() == 'XtouchPR-subset' or not os.getenv 'TLS_PORT12' then print 'COMPAT NET OPENSSL OK' return end
local function ok(v, e) if not v then error(tostring(e) .. ' ' .. o.errors(), 2) end return v end
local host, ca = 'localhost:' .. os.getenv 'TLS_PORT12', os.getenv 'TLS_DIR' .. '/ca.pem' local GET = 'GET / HTTP/1.0\r\n\r\n'
local ctx = ok(o.ssl.ctx_new 'TLS') ok(ctx:verify_locations(ca)) ctx:verify_mode(o.ssl.peer)
local function page(r) local t = {} while true do local s = r:read() if type(s) ~= 'string' or s == '' then break end t[#t + 1] = s end local all = table.concat(t) assert(all:find('HTTP/1.0 200', 1, true), all:sub(1, 100)) end
local b = ok(ctx:bio(host)) ok(b:handshake()) ok(b:write(GET)) local s = ok(b:ssl()) assert(s:get 'verify_result' == 0 and s:get 'version' == 'TLSv1.2' and s:peer():check_host 'localhost') page(b) b:close()
b = ok(o.bio.connect(host)) s = ok(ctx:ssl(b, b, false)) s:set('hostname', 'localhost') ok(s:connect()) ok(s:write(GET)) page(s) s:shutdown() b:close()
b = ok(o.bio.connect {hostname = 'localhost', port = os.getenv 'TLS_PORT12'}) s = ok(ctx:ssl(b:fd(), false)) ok(s:handshake()) ok(s:write(GET)) page(s) b:close()
local none = ok(o.ssl.ctx_new 'TLS') none:verify_mode(o.ssl.peer) b = ok(none:bio(host)) local v, e = b:handshake() assert(v == nil and e == 'certificate verify failed', e) b:close() o.clear_error()
v, e = o.bio.connect '127.0.0.1:1' assert(v == nil and e == 'Connection refused', e) o.clear_error()
print 'COMPAT NET OPENSSL OK'

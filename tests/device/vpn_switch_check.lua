-- SWITCHES THE VPN. Run in XtouchPR on an iPhone, only with the owner's agreement: connects the VPN that is chosen in Settings, disconnects it, and leaves everything as it was (also after Stop or an error).
-- About a minute. The phone may be hard to reach over Wi-Fi while the VPN runs; the script goes on alone. Run vpn_check.lua first.
-- CREATE = true also makes a configuration "XtouchPR check" (server 192.0.2.1, an address reserved for examples), chooses it, chooses the old one again and deletes it; it is never connected.
local CREATE = false
local good, bad = 0, 0
local function check(name, f, ...) local ok, e = pcall(f, ...) if ok and e ~= false then good = good + 1 print('PASS ' .. name) else bad = bad + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end end
local function info(name, ...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end print('INFO ' .. name .. ': ' .. table.concat(t, ', ')) end
local function id_of(name) for _, v in ipairs(vpnconf.list() or {}) do if v.dispName == name then return v.VPNID end end end
local function wait_state(state, ms) local t = sys.mtime() repeat local s = vpnconf.status() if s and s.state == state then return sys.mtime() - t end sys.msleep(100) until sys.mtime() - t > ms return nil, 'state after ' .. ms .. ' ms: ' .. tostring((vpnconf.status() or {}).state) end

local before, chosen, NAME = device.is_vpn_on(), vpnconf.selected(), 'XtouchPR check'
if not chosen then print 'FAIL no VPN is chosen in Settings: nothing to check' return end
local function restore() if CREATE then local mine = id_of(NAME) if vpnconf.selected() ~= chosen then vpnconf.select(chosen) end if mine then vpnconf.delete(mine) end end if device.is_vpn_on() ~= before then if before then device.turn_on_vpn() else device.turn_off_vpn() end end end
register_atexit('vpn_switch_check', restore)
info('before', before and 'on' or 'off', chosen)

check('choose the chosen one again', function() assert(vpnconf.select(chosen)) assert(vpnconf.selected() == chosen) end)
if before then check('off first', function() assert(device.turn_off_vpn()) assert(wait_state('disconnected', 15000)) end) end
check('device.turn_on_vpn', function() local t = sys.mtime() assert(device.turn_on_vpn()) info('milliseconds', sys.mtime() - t) end)
check('is_vpn_on right after', function() local on, text = device.is_vpn_on() info('is_vpn_on', on, text) return on == true and text ~= '' end)
check('connected', function() info('milliseconds', assert(wait_state('connected', 20000))) local s = vpnconf.status() info('status', s.state, s.text) return s.connected and not s.disconnected end)
sys.msleep(1000)
check('device.turn_off_vpn', function() local t = sys.mtime() assert(device.turn_off_vpn()) info('milliseconds', sys.mtime() - t) local on, text = device.is_vpn_on() info('is_vpn_on', on, text) return on == false and text == '' end)
check('vpnconf.connect at once after off', function() assert(vpnconf.connect()) info('milliseconds', assert(wait_state('connected', 20000))) end)
check('vpnconf.disconnect', function() assert(vpnconf.disconnect()) info('milliseconds', assert(wait_state('disconnected', 15000))) return device.is_vpn_on() == false end)
if CREATE then
  local n = #vpnconf.list()
  check('vpnconf.create', function() assert(id_of(NAME) == nil, 'there is one already') assert(vpnconf.create { dispName = NAME, VPNType = 'IKEv2', server = '192.0.2.1', authorization = 'check', password = 'check' }) assert(id_of(NAME), 'not in the list') return vpnconf.selected() == chosen end)
  check('vpnconf.select by name and back', function() assert(vpnconf.select(NAME)) assert(vpnconf.selected() == id_of(NAME), 'not chosen') assert(vpnconf.status().state == 'disconnected' or vpnconf.status().state == 'invalid') assert(vpnconf.select(chosen)) return vpnconf.selected() == chosen end)
  check('vpnconf.delete', function() assert(vpnconf.delete(NAME)) assert(id_of(NAME) == nil) return #vpnconf.list() == n end)
end
restore()
if before then wait_state('connected', 20000) else wait_state('disconnected', 15000) end
check('as before', function() return device.is_vpn_on() == before and vpnconf.selected() == chosen end)
print(('%d passed, %d failed'):format(good, bad))

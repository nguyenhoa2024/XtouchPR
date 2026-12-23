-- Run in XtouchPR on an iPhone (also in the original engine, which has no vpnconf.selected). Reading only: no VPN is switched, chosen, made or deleted. Prints names, numbers and states, never servers or accounts.
-- Compare the INFO lines with Settings > VPN. In the original (1.3.8, iOS 15.8.8, VPN off): is_vpn_on = false, ''; the list = com.apple.preferences.networkprivacy, Shadowrocket.
local good, bad = 0, 0
local function check(name, f, ...) local ok, e = pcall(f, ...) if ok and e ~= false then good = good + 1 print('PASS ' .. name) else bad = bad + 1 print('FAIL ' .. name .. ': ' .. tostring(e)) end end
local function info(name, ...) local t = table.pack(...) for i = 1, t.n do t[i] = type(t[i]) == 'string' and ('%q'):format(t[i]) or tostring(t[i]) end print('INFO ' .. name .. ': ' .. table.concat(t, ', ')) end

local on, text = device.is_vpn_on() info('device.is_vpn_on', on, text)
check('is_vpn_on: boolean and text', function() assert(type(on) == 'boolean' and type(text) == 'string' and (text ~= '') == on, tostring(on) .. ' ' .. tostring(text)) end)
local list, why = vpnconf.list()
check('vpnconf.list', function() assert(type(list) == 'table', why) for i, v in ipairs(list) do info('configuration ' .. i, v.dispName, v.VPNID) assert(type(v.dispName) == 'string' and v.VPNID:match '^%x+%-%x+%-%x+%-%x+%-%x+$' and #v.VPNID == 36) end assert(#list > 0, 'empty: is there no VPN in Settings?') end)
local s, status_why = vpnconf.status()
check('vpnconf.status', function() if s == nil then info('nothing chosen', status_why) return status_why == nil end info('vpnconf.status', s.state, s.text, 'connected ' .. tostring(s.connected), 'disconnected ' .. tostring(s.disconnected)) assert(type(s.text) == 'string' and s.connected == not s.disconnected) end)
if vpnconf.selected then
  local id, e = vpnconf.selected() info('vpnconf.selected', id, e)
  check('the chosen one is in the list', function() if id == nil then return s == nil end for _, v in ipairs(list) do if v.VPNID == id then info('chosen', v.dispName) return s ~= nil end end return false end)
end
check('status agrees with is_vpn_on', function() if s and s.state then return on or not (s.state == 'connected' or s.state == 'connecting' or s.state == 'reasserting') end end)
check('unknown name', function() local ok, e = vpnconf.select('no such VPN ' .. os.time()) assert(ok == false) info('its reason', e) end)
check('50 times is_vpn_on', function() local t = sys.mtime() for _ = 1, 50 do assert(device.is_vpn_on() == on) end t = (sys.mtime() - t) / 50 info('milliseconds for one', t) assert(t < 60, t) end)
print(('%d passed, %d failed'):format(good, bad))

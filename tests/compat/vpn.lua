-- device.*_vpn and vpnconf.* over the real iOS/VpnControl.c with an imitation of the system (tests/vpnfake.h): "Shadowrocket" has the tick, nothing is connected.
local NET, ROCKET, OFFICE, ODD, BROKEN, LOCKED, LAZY, PERSONAL = '4E2BF411-0000-4000-8000-000000000001', '5DFCE3B1-0000-4000-8000-000000000002', '7A000000-0000-4000-8000-000000000003', '8B000000-0000-4000-8000-000000000004',
  '9C000000-0000-4000-8000-000000000005', 'A1000000-0000-4000-8000-000000000006', 'B2000000-0000-4000-8000-000000000007', 'C3000000-0000-4000-8000-000000000008'
local function eq(a, b, what) if a ~= b then error((what or 'value') .. ': ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end
local function pack(n, ...) eq(select('#', ...), n, 'number of results') return ... end
local function wait_for(state) for _ = 1, 40 do if vpnconf.status().state == state then return end sys.msleep(10) end error('never ' .. state .. ': ' .. vpnconf.status().state, 2) end

-- as measured in the original on an iPhone (iOS 15.8.8) with the VPN off
local on, text = pack(2, device.is_vpn_on()) eq(on, false) eq(text, '')
local list = vpnconf.list() eq(list[1].dispName, 'com.apple.preferences.networkprivacy') eq(list[1].VPNID, NET) eq(list[2].dispName, 'Shadowrocket') eq(list[2].VPNID, ROCKET) eq(#list, 8) eq(list[7].dispName, 'Lazy "q"')
local s = vpnconf.status() eq(type(s), 'table') eq(s.state, 'disconnected') eq(s.connected, false) eq(s.disconnected, true) eq(s.text, 'Not Connected') eq(vpnconf.selected(), ROCKET)

-- on and off
eq(device.turn_on_vpn(), true) on, text = device.is_vpn_on() eq(on, true, 'connecting counts as on') eq(text, 'Connecting') wait_for 'connected'
s = vpnconf.status() eq(s.connected, true) eq(s.disconnected, false) on, text = device.is_vpn_on() eq(on, true) eq(text, 'Connected') eq(vpnconf.connect(), true, 'already connected')
eq(device.turn_off_vpn(), true) on, text = device.is_vpn_on() eq(on, false) eq(text, '') eq(vpnconf.connect(), true, 'at once after off') wait_for 'connected' eq(vpnconf.disconnect(), true) wait_for 'disconnected' eq(vpnconf.disconnect(), true) eq(device.turn_off_vpn(), true, 'nothing to do')

-- choose: the VPNID before the name, also a name that looks like a VPNID
eq(vpnconf.select 'Office', true) eq(vpnconf.selected(), OFFICE) eq(vpnconf.select(ODD), true) eq(vpnconf.selected(), ODD) eq(vpnconf.select(OFFICE:lower()), true) eq(vpnconf.selected(), OFFICE)
local ok, why = vpnconf.select 'nobody' eq(ok, false) assert(why:find('nobody', 1, true)) ok, why = vpnconf.select(NET) eq(ok, false) assert(why:find 'networkprivacy') eq(vpnconf.selected(), OFFICE)
ok, why = vpnconf.select 'Locked' eq(ok, false) assert(why:find 'locked') eq(vpnconf.selected(), OFFICE)
eq(vpnconf.select 'Lazy "q"', true) eq(vpnconf.selected(), LAZY, 'the tick of the other one is taken away') eq(vpnconf.select(OFFICE), true)
eq(vpnconf.select 'Personal', true) eq(vpnconf.selected(), OFFICE, 'a personal VPN comes second')
eq(vpnconf.select 'Broken', true) local t = sys.mtime() ok, why = vpnconf.connect() eq(ok, false) assert(why:find 'Broken') assert(sys.mtime() - t < 4000) eq(device.is_vpn_on(), false)

-- make and delete
eq(vpnconf.create { dispName = 'New', VPNType = 'L2TP', server = 'vpn.example.com', authorization = 'u', password = 'p', secret = 's' }, true) local made for _, v in ipairs(vpnconf.list()) do if v.dispName == 'New' then made = v.VPNID end end assert(made)
eq(vpnconf.selected(), BROKEN, 'a new one is not chosen') eq(vpnconf.delete 'New', true) eq(vpnconf.delete(made), false) eq(#vpnconf.list(), 8) ok, why = vpnconf.delete(NET) eq(ok, false) eq(#vpnconf.list(), 8, 'what is no VPN stays')
eq(vpnconf.delete(BROKEN), true) eq(vpnconf.selected(), PERSONAL) eq(vpnconf.delete 'Personal', true) eq(vpnconf.selected(), nil) eq(vpnconf.status(), nil) ok, why = vpnconf.connect() eq(ok, false) eq(vpnconf.disconnect(), false) eq(device.turn_on_vpn(), false) eq(device.turn_off_vpn(), true)
eq(device.is_vpn_on(), false) eq(vpnconf.select(ROCKET), true)

-- argument errors
eq(select(2, pcall(vpnconf.select)), "bad argument #1 to 'vpnconf.select' (string expected, got no value)") eq(vpnconf.create(5), false)

-- Getters as the original's vpnconf 0.9 answered on 2026-12-25 (1.3.8-20261225; nothing was connected, made or removed there): arguments are ignored, shapes as below.
do
  local function names(t) local ks = {} for k, v in pairs(t) do ks[#ks + 1] = k .. ':' .. type(v) end table.sort(ks) return table.concat(ks, ' ') end
  eq(vpnconf._VERSION, '0.9') eq(names(vpnconf.status()), 'connected:boolean disconnected:boolean state:string text:string') eq(names(vpnconf.status(5)), names(vpnconf.status())) eq(names(vpnconf.status('cb_none_x')), names(vpnconf.status()))
  local l = vpnconf.list() eq(type(l), 'table') eq(names(l[1]), 'VPNID:string dispName:string') eq(getmetatable(l) ~= nil, true, 'the list is marked as an array')
  eq(select('#', vpnconf.selected()), 1) eq(type(vpnconf.selected()), 'string') eq(select('#', vpnconf.selected(5)), 1) eq(vpnconf.selected(5), vpnconf.selected())
  local n = 0 for _ in pairs(vpnconf) do n = n + 1 end eq(n, 9, 'eight functions and _VERSION')
end

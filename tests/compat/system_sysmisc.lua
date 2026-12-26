-- wificonf.set_config, ethconf.set_config (the write goes to the stub of tests/hoststub.c: nothing is changed anywhere) and CPDMsgCenter.
-- None of this could be asked of the original: set_config is never called there, and CPDMsgCenter ends its script process on a wrong argument. Checks and messages are ours.
local function eq(a, b, what) if a ~= b then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function two(a, b, ...) eq(select('#', ...), 2, 'two results') local x, y = ... eq(x, a) eq(y, b) end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(want, 1, true) then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function written() local id, text = proc_get('stub.netconfig.service'), proc_get('stub.netconfig.written') proc_put('stub.netconfig.service', '') proc_put('stub.netconfig.written', '') return id, text ~= '' and plist.load(text) or nil end
proc_put('stub.netconfig', '') written()

-- ---------- wificonf.set_config ----------
do
  two(true, nil, wificonf.set_config('home', { IPv4 = { ConfigMethod = 'DHCP' } })) local id, t = written() eq(id, 'S-WIFI-HOME') eq(t.IPv4.ConfigMethod, 'DHCP') eq(next(t.IPv4, 'ConfigMethod'), nil) eq(t.DNS, nil, 'only what was given')
  -- the result of get_config, changed and handed back
  local c = wificonf.get_config('cafe 5G') c.IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.9' }, SubnetMasks = { '255.255.255.0' }, Router = '10.0.0.1' } c.DNS = { ServerAddresses = { '9.9.9.9', '2620:fe::fe' } }
  two(true, nil, wificonf.set_config(c)) id, t = written() eq(id, 'S-WIFI-CAFE') eq(t.IPv4.Addresses[1], '10.0.0.9') eq(t.IPv4.SubnetMasks[1], '255.255.255.0') eq(t.IPv4.Router, '10.0.0.1') eq(t.DNS.ServerAddresses[2], '2620:fe::fe')
  eq(t.Proxies.FTPPassive, 1) eq(t.Proxies.ExceptionsList[2], '169.254/16') eq(t.SSID, nil) eq(t.HasCustomConfig, nil)
  two(true, nil, wificonf.set_config({ DNS = {} })) id, t = written() eq(id, 'S-WIFI-HOME', 'no SSID: the network the device is on') eq(type(t.DNS), 'table') eq(next(t.DNS), nil)
  two(true, nil, wificonf.set_config('home', { Proxies = { HTTPEnable = true, HTTPProxy = 'proxy.example', HTTPPort = 8080 } })) id, t = written() eq(t.Proxies.HTTPEnable, 1) eq(t.Proxies.HTTPPort, 8080)
  two(false, 'this Wi-Fi network has no settings of its own in iOS yet (HasCustomConfig is false): change it once in Settings, then it can be written', wificonf.set_config('plain', { DNS = {} })) eq(written(), '', 'nothing written')
  two(false, 'Wi-Fi network not found in saved networks', wificonf.set_config('nowhere', { DNS = {} }))
  for _, v in ipairs { true, 7, '', '\255' } do two(false, 'SSID must be a non-empty UTF-8 string', wificonf.set_config(v, { DNS = {} })) end
  two(false, 'SSID must be a non-empty UTF-8 string', wificonf.set_config({ SSID = 5, DNS = {} }))
  for _, v in ipairs { 'x', 5, true } do two(false, 'expected a configuration table', wificonf.set_config('home', v)) end two(false, 'expected a configuration table', wificonf.set_config('home')) two(false, 'expected a configuration table', wificonf.set_config())
  two(false, 'config has none of IPv4, DNS, Proxies', wificonf.set_config('home', {})) two(false, 'config has none of IPv4, DNS, Proxies', wificonf.set_config('home', { IPv6 = { ConfigMethod = 'Automatic' } }))
  local BAD = {
    { { IPv4 = 'DHCP' }, 'IPv4 must be a table' }, { { IPv4 = {} }, "IPv4.ConfigMethod must be 'DHCP', 'BOOTP' or 'Manual'" }, { { IPv4 = { ConfigMethod = 'dhcp' } }, "IPv4.ConfigMethod must be 'DHCP', 'BOOTP' or 'Manual'" },
    { { IPv4 = { ConfigMethod = 'Manual' } }, 'IPv4.Addresses must be a list of IPv4 addresses' }, { { IPv4 = { ConfigMethod = 'Manual', Addresses = {} } }, 'IPv4.Addresses must be a list of IPv4 addresses' },
    { { IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.256' } } }, 'IPv4.Addresses must be a list of IPv4 addresses' }, { { IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.1', x = 1 } } }, 'IPv4.Addresses must be a list of IPv4 addresses' },
    { { IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.2' } } }, 'IPv4.SubnetMasks must be a list of masks, one for each address' },
    { { IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.2' }, SubnetMasks = { '255.0.0.0', '255.0.0.0' } } }, 'IPv4.SubnetMasks must be a list of masks, one for each address' },
    { { IPv4 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.2' }, SubnetMasks = { '255.0.0.0' }, Router = 'gw' } }, 'IPv4.Router must be an IPv4 address' },
    { { IPv4 = { ConfigMethod = 'DHCP', DHCPClientID = '' } }, 'IPv4.DHCPClientID must be a non-empty string' },
    { { DNS = 5 }, 'DNS must be a table' }, { { DNS = { ServerAddresses = '8.8.8.8' } }, 'DNS.ServerAddresses must be a list of IP addresses' }, { { DNS = { ServerAddresses = { 'dns.example' } } }, 'DNS.ServerAddresses must be a list of IP addresses' },
    { { DNS = { SearchDomains = { '' } } }, 'DNS.SearchDomains must be a list of domain names' }, { { DNS = { DomainName = 5 } }, 'DNS.DomainName must be a non-empty string' },
    { { Proxies = 'x' }, 'Proxies must be a table' }, { { Proxies = { 5 } }, 'Proxies must have text keys' }, { { Proxies = { HTTPPort = 1.5 } }, 'Proxies.HTTPPort must be text, a whole number or a list of text' },
    { { Proxies = { ExceptionsList = { 5 } } }, 'Proxies.ExceptionsList must be text, a whole number or a list of text' }, { { Proxies = { X = { a = 'b' } } }, 'Proxies.X must be text, a whole number or a list of text' } }
  for i, b in ipairs(BAD) do local r, e = wificonf.set_config('home', b[1]) eq(r, false, i) eq(e, b[2], i) end eq(written(), '', 'a config that fails a check writes nothing')
  -- one bad part: nothing of the config is written
  two(false, 'DNS must be a table', wificonf.set_config('home', { IPv4 = { ConfigMethod = 'DHCP' }, DNS = 5 })) eq(written(), '')
  proc_put('stub.netconfig', 'readonly') two(false, 'network configuration: iOS refused to lock the network settings (Permission denied)', wificonf.set_config('home', { DNS = {} })) eq(written(), '')
  proc_put('stub.netconfig', 'none') two(false, 'network configuration: iOS does not let this application read it', wificonf.set_config('home', { DNS = {} })) proc_put('stub.netconfig', '')
end

-- ---------- ethconf.set_config ----------
do
  two(true, nil, ethconf.set_config('en2', { IPv4 = { ConfigMethod = 'Manual', Addresses = { '172.16.0.2' }, SubnetMasks = { '255.255.0.0' } }, IPv6 = { ConfigMethod = 'Manual', Addresses = { 'fd00::2' }, PrefixLength = { 64 }, Router = 'fd00::1' } }))
  local id, t = written() eq(id, 'S-ETH') eq(t.IPv4.Addresses[1], '172.16.0.2') eq(t.IPv4.Router, nil) eq(t.IPv6.PrefixLength[1], 64) eq(math.type(t.IPv6.PrefixLength[1]), 'integer') eq(t.IPv6.Router, 'fd00::1')
  local c = ethconf.get_config('en0') c.DNS = { ServerAddresses = { '1.1.1.1' }, SearchDomains = { 'lan' } } two(true, nil, ethconf.set_config(c)) id, t = written() eq(id, 'S-WIFI-HOME', 'the interface of the config') eq(t.DNS.SearchDomains[1], 'lan') eq(t.Interface, nil) eq(t.UserDefinedName, nil)
  eq(t.IPv4.ConfigMethod, 'Manual', 'the parts get_config gave go back as they are') eq(t.IPv6.ConfigMethod, 'Automatic')
  two(true, nil, ethconf.set_config('', { DNS = {} })) eq((written()), 'S-WIFI-HOME', "'' is the service the device reaches the network through") two(true, nil, ethconf.set_config(nil, { DNS = {} })) eq((written()), 'S-WIFI-HOME')
  two(false, "no network service found for interface 'zz9'", ethconf.set_config('zz9', { DNS = {} })) for _, v in ipairs { true, 7 } do two(false, 'interface name must be a UTF-8 string', ethconf.set_config(v, { DNS = {} })) end
  two(false, 'expected a configuration table', ethconf.set_config('en0')) two(false, 'config has none of IPv4, IPv6, DNS, Proxies', ethconf.set_config('en0', {}))
  for _, b in ipairs { { { IPv6 = 5 }, 'IPv6 must be a table' }, { { IPv6 = { ConfigMethod = 'DHCP' } }, "IPv6.ConfigMethod must be 'Automatic', 'LinkLocal' or 'Manual'" }, { { IPv6 = { ConfigMethod = 'Manual', Addresses = { '10.0.0.1' } } }, 'IPv6.Addresses must be a list of IPv6 addresses' },
    { { IPv6 = { ConfigMethod = 'Manual', Addresses = { 'fd00::2' }, PrefixLength = { 129 } } }, 'IPv6.PrefixLength must be a list of whole numbers 0 to 128, one for each address' },
    { { IPv6 = { ConfigMethod = 'Manual', Addresses = { 'fd00::2' }, PrefixLength = { 64 }, Router = '10.0.0.1' } }, 'IPv6.Router must be an IPv6 address' } } do two(false, b[2], ethconf.set_config('en2', b[1])) end
  eq(written(), '')
end

-- ---------- CPDMsgCenter ----------
do
  local before = {} for k in pairs(_G) do before[k] = true end
  local C = require('CPDMsgCenter') eq(type(C), 'function') eq(debug.getinfo(C, 'u').nparams + (debug.getinfo(C, 'u').isvararg and 1 or 0), 1) for k in pairs(_G) do eq(before[k], true, 'new global ' .. tostring(k)) end
  local c = C('com.example.centre') local names = {} for k in pairs(c) do names[#names + 1] = k end table.sort(names) eq(table.concat(names, ' '), 'center registerMessage sendMessage sendMessageAndReceiveReply start') eq(c.center, 'com.example.centre') eq(getmetatable(c), nil)
  assert(C('com.example.centre') ~= c, 'a table of its own each time')
  err("bad argument #1 to 'CPDMsgCenter' (string expected, got no value)", C) err("bad argument #1 to 'CPDMsgCenter' (string expected, got number)", C, 5)
  err("bad argument #1 to 'registerMessage' (string expected, got no value)", c.registerMessage) err("bad argument #2 to 'registerMessage' (function expected, got no value)", c.registerMessage, 'ask') err("bad argument #2 to 'registerMessage' (function expected, got string)", c.registerMessage, c, 'ask', 'x')
  err("bad argument #1 to 'sendMessage' (string expected, got table)", c.sendMessage, {}) err("bad argument #2 to 'sendMessageAndReceiveReply' (table expected, got number)", c.sendMessageAndReceiveReply, c, 'ask', 5)
  if cpdistributed_messaging_center_send_message == nil then                                -- this build has no CPDistributedMessagingCenter: every call says so
    two(false, 'CPDistributedMessagingCenter: not available here', c.registerMessage('ask', function() end)) two(false, 'CPDistributedMessagingCenter: not available here', c.start()) two(false, 'CPDistributedMessagingCenter: not available here', c:sendMessage('ask'))
    two(false, 'CPDistributedMessagingCenter: not available here', c.sendMessageAndReceiveReply('ask', {}))
    -- the wiring, with the natives played by Lua functions: a centre of this name and its registered functions
    local centres, G = {}, 'cpdistributed_messaging_center_'
    _G[G .. 'register_callback'] = function(n, m, f) centres[n] = centres[n] or { fns = {} } centres[n].fns[m] = f return true end
    _G[G .. 'run_server'] = function(n) centres[n] = centres[n] or { fns = {} } centres[n].on = true return true end
    _G[G .. 'send_message'] = function(n, m, info) local s = centres[n] if not (s and s.on and s.fns[m]) then return false end s.fns[m](m, info) return true end
    _G[G .. 'send_message_and_receive_reply'] = function(n, m, info) local s = centres[n] if not (s and s.on and s.fns[m]) then return nil end return s.fns[m](m, info) end
    local got eq(c.registerMessage('ask', function(m, info) got = m return { answer = (info.n or 0) + 1 } end), true) eq(c:registerMessage('tell', function(m, info) got = info.word end), true)
    local other = C('com.example.centre') eq(other.sendMessage('tell', { word = 'early' }), false, 'not started') eq(c.start(), true) eq(c:start(), true)
    eq(other.sendMessageAndReceiveReply('ask', { n = 41 }).answer, 42) eq(got, 'ask') eq(other:sendMessageAndReceiveReply('ask').answer, 1, 'no info: an empty table') eq(other:sendMessage('tell', { word = 'hi' }), true) eq(got, 'hi')
    eq(C('com.example.other').sendMessageAndReceiveReply('ask', {}), nil, 'another centre')
    for _, n in ipairs { 'register_callback', 'run_server', 'send_message', 'send_message_and_receive_reply' } do _G[G .. n] = nil end
  end
end
print('system_sysmisc ok')

-- The calls of iOS/VpnControl.c made from Lua, for a build that does not have that file yet (0.10): does iOS accept them from this app? Run in XtouchPR on an iPhone. As it stands it only reads.
-- SWITCH = true connects the VPN that is chosen in Settings, waits, and disconnects it. SAVE = true saves the chosen configuration as it is (its tick set again, which it already has).
-- Both only with the owner's agreement. Not when a VPN is on already.
local SWITCH, SAVE = false, false
local ffi, objc = require 'ffi', require 'objc'
ffi.cdef 'void *dlsym(void *, const char *);'
local function fn(t, n) local p = ffi.C.dlsym(ffi.cast('void *', -2), n) assert(p ~= nil, n) return ffi.cast(t, p) end
local create, get, release = fn('void *(*)(const unsigned char *, int)', 'ne_session_create'), fn('void (*)(void *, void *, void *)', 'ne_session_get_status'), fn('void (*)(void *)', 'ne_session_release')
local start, stop = fn('void (*)(void *)', 'ne_session_start'), fn('void (*)(void *)', 'ne_session_stop')
local STATE = { [0] = 'invalid', 'disconnected', 'connecting', 'connected', 'reasserting', 'disconnecting' }
local queue = dispatch_get_global_queue(0)
local function wait(f, ms) for _ = 1, ms // 5 do if f() then return true end sys.msleep(5) end return false end

local manager, list, got, failed = objc.NEConfigurationManager:sharedManagerForAllUsers()
manager:loadConfigurationsWithCompletionQueue_handler(ffi.cast('id', queue), objc.block(function(a, e) if a ~= nil then a:retain() end list, failed, got = a, e ~= nil, true end, 'v@@'))
assert(wait(function() return got end, 5000), 'no answer to the list') assert(not failed and list ~= nil, 'no list')
local chosen
for _, c in objc.ipairs(list) do local v = c:VPN() local on = v ~= nil and v:isEnabled() == true print(tostring(c:name()), tostring(c:identifier():UUIDString()), v ~= nil and 'VPN' or 'no VPN', on and 'chosen' or '') if on and (not chosen or ffi.tonumber(c:grade()) == 1) then chosen = c end end
if not chosen then print 'no VPN is chosen' return end
local id = ffi.new 'unsigned char[16]' chosen:identifier():getUUIDBytes(id)
local value local answer = ffi.cast('void *', objc.block(function(v) value = v end, 'v@?i'))
local function state(command) local s = create(id, 1) assert(s ~= nil, 'no session') if command then command(s) end value = nil get(s, queue, answer) assert(wait(function() return value end, 3000), 'no answer to the state') release(s) return STATE[value] or tostring(value) end
local first = state() print('state', first)

if SAVE then
  local done, why chosen:VPN():setEnabled(true)
  manager:saveConfiguration_withCompletionQueue_handler(chosen, ffi.cast('id', queue), objc.block(function(e) why = e ~= nil and tostring(e:localizedDescription()) .. ' (' .. tostring(e:code()) .. ')' or 'no error' done = true end, 'v@?@'))
  print('save', wait(function() return done end, 15000) and why or 'no answer')
end
if SWITCH and first == 'disconnected' then
  register_atexit('vpn_session_probe', function() if state() ~= 'disconnected' then state(stop) end end)
  local t, last = sys.mtime(), state(start) print('0 ms', last)
  while sys.mtime() - t < 15000 and last ~= 'connected' do sys.msleep(20) local s = state() if s ~= last then last = s print(sys.mtime() - t .. ' ms', s) end end
  sys.msleep(1000) t = sys.mtime() last = state(stop) print('stop', last)
  while sys.mtime() - t < 15000 and last ~= 'disconnected' do sys.msleep(20) local s = state() if s ~= last then last = s print(sys.mtime() - t .. ' ms', s) end end
end
print 'done'

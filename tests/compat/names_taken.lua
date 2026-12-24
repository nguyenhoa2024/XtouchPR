-- A script may keep its own things in names of the engine: `app = 'com.x'`, `type = 3`, `file = io.open(…)`. The functions of the original do not look at them, so ours must not either.
local G, rawset, pcall, print, ipairs, tostring, assert = _G, rawset, pcall, print, ipairs, tostring, assert
local home = os.getenv('HOME') .. '/names' os.execute('mkdir -p ' .. home) file.writes(home .. '/a', 'x') package.path = home .. '/?.lua'
local F = {} for _, n in ipairs { 'sys', 'file', 'http', 'screen', 'touch', 'key', 'app', 'thread', 'image', 'json', 'table', 'require', 'moveTo', 'httpGet', 'readFile', 'isFrontApp', 'mSleep' } do F[n] = _G[n] end
local concat, pack = table.concat, table.pack
local n = 0
local calls = {
  function() n = n + 1 F.file.writes(home .. '/m' .. n .. '.lua', 'return 7') return F.require('m' .. n) end,
  function() return F.file.copy(home .. '/a', home .. '/b', 'o') end, function() return F.file.zip(home .. '/a.zip', home .. '/a') end, function() return F.sys.mkdir_p(home .. '/c/d') end, function() return F.sys.clear_dir(home .. '/c') end,
  function() local t = F.touch.on(1, 1) t:move(9, 9) t:off() return true end, function() return F.moveTo(1, 1, 9, 9) end, function() return F.key.press('A') end,
  function() return (F.http.get('http://127.0.0.1:1/', 1)) end, function() return F.httpGet('http://127.0.0.1:1/', 1) end, function() return (F.http.post { url = 'http://127.0.0.1:1/', json = { a = 1 }, timeout = 1 }) end,
  function() local r = 0 F.thread.wait(F.thread.dispatch(function() F.sys.msleep(1) r = 1 end)) return r end, function() return F.isFrontApp('a.b') end, function() return (F.sys.alert('x', 1)) end, function() return F.readFile(home .. '/a')[1] end,
  function() local i = F.image.new(9, 9) i:cv_resize(4, 4) return i:size() end, function() return (F.app.run('a.b')) end,
}
local function answers() local all = {} for i, f in ipairs(calls) do local a = pack(pcall(f)) for k = 1, a.n do a[k] = tostring(a[k]):gsub('0x%x+', '') end all[i] = concat(a, ' ', 1, a.n) end return all end
answers() local want = answers()
for _, name in ipairs { 'app', 'file', 'json', 'http', 'key', 'sys', 'screen', 'touch', 'math', 'table', 'os', 'type', 'select', 'next', 'pairs', 'error', 'coroutine', 'tostring', 'tonumber', 'load', 'debug' } do
  local old = G[name] rawset(G, name, 'com.apple.x') local got = answers() rawset(G, name, old)
  for i, w in ipairs(want) do assert(got[i] == w, name .. ' #' .. i .. ': ' .. got[i] .. ' instead of ' .. w) end
end
-- … and functions of Lua's own libraries (called as methods of a text they stay those of the script).
for _, f in ipairs { 'table.concat', 'table.insert', 'table.sort', 'table.unpack', 'table.pack', 'table.remove', 'math.floor', 'math.max', 'math.min', 'math.type', 'string.format', 'string.char', 'coroutine.create', 'coroutine.resume', 'os.time', 'os.rename' } do
  local lib, name = f:match('^(%a+)%.(%a+)$') local t = G[lib] local old = t[name] t[name] = function() end local got = {} for i = 2, #calls do local a = pack(pcall(calls[i])) for k = 1, a.n do a[k] = tostring(a[k]):gsub('0x%x+', '') end got[i] = concat(a, ' ', 1, a.n) end t[name] = old      -- not the first one: require puts the functions back
  for i = 2, #calls do assert(got[i] == want[i], f .. ' #' .. i .. ': ' .. got[i] .. ' instead of ' .. want[i]) end
end

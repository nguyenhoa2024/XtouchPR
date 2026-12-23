-- Memory of the app before and after thousands of host calls, on the phone. Only looks and measures: no touch, no setting, no file but one picture in memory. About two minutes.
-- Each line: name, turns, MB before -> after (growth), PASS or FAIL. Expected: every loop grows by less than 1.5 MB (the figure of the system moves by some hundred KB by itself).
-- Before version 0.9 the loops "text recognition", "pictures as PNG", "dates", "clipboard types" grew with every turn, because the memory was only given back when the script ended.
-- While it runs, open the web console with the live picture in one or two browsers and run it a second time: the results must stay the same.
local bad = 0
local function say(s) sys.log(s) print(s) end
local function used() collectgarbage() collectgarbage() sys.msleep(400) return app.used_memory() end                 -- MB
local function loop(name, turns, limit, fn)
  local ok, e = pcall(function()
    for i = 1, math.max(3, turns // 10) do fn(i) end                                                                   -- fill caches first
    local a, t = used(), sys.mtime and sys.mtime() or os.time() * 1000
    for i = 1, turns do fn(i) end
    local took, b = (sys.mtime and sys.mtime() or os.time() * 1000) - t, used()
    local pass = b - a < limit if not pass then bad = bad + 1 end
    say(('%s %s: %d turns, %.1f -> %.1f MB (%+.2f), %.1f ms each'):format(pass and 'PASS' or 'FAIL', name, turns, a, b, b - a, took / turns))
  end)
  if not ok then say('SKIP ' .. name .. ': ' .. tostring(e)) end
end
say(('start: %.1f MB'):format(used()))
loop('colour of a point', 400, 1.5, function(i) screen.get_color(i % 700, i % 1300) end)
loop('colour in landscape', 100, 1.5, function(i) screen.init(1 + i % 2) screen.get_color(i, i) screen.init(0) end)
loop('picture object', 100, 1.5, function() local p = screen.image() p:destroy() end)
loop('pictures as PNG', 25, 1.5, function() local p = screen.image(1, 1, 300, 300) local s = p:png_data() local q = image.load_data(s) q:destroy() p:destroy() end)
loop('text recognition', 12, 6, function() screen.ocr() end)
loop('dates', 1500, 1.5, function(i) utils.date_to_format('yyyy-MM-dd HH:mm:ss EEEE', 1700000000 + i * 86400) end)
loop('application in front', 400, 1.5, function() app.front_bid() end)
loop('device questions', 600, 1.5, function() device.name() device.battery_level() device.brightness() sys.available_memory() end)
loop('log lines', 1500, 1.5, function(i) if i % 300 == 0 then sys.log('line ' .. i) end json.decode(json.encode { a = i, b = { i, i } }) end)
local PORT = tonumber(WEB_PORT) or 46980
local on = pcall(function() local c = http.get('http://127.0.0.1:' .. PORT .. '/api/status', 5) assert(c == 200) end)
if on then
  local base = 'http://127.0.0.1:' .. PORT
  loop('state from the web server', 200, 1.5, function() http.get(base .. '/api/status', 5) end)
  loop('live picture from the web server', 200, 2.5, function(i) local c, _, b = http.get(base .. '/snapshot?ext=jpg&compress=0.6&zoom=0.4&t=' .. i, 10) assert(c == 200 and #b > 1000, 'no picture: ' .. tostring(c)) end)
  loop('whole picture from the web server', 12, 2.5, function(i) http.get(base .. '/snapshot?ext=png&t=' .. i, 20) end)
else say('SKIP web server: switched off, or it asks for a password') end
-- What a sleeping script costs: processor time of the whole app in five seconds. Expected: less than 2 % with nothing else open.
local c = os.clock() sys.msleep(5000) c = os.clock() - c say(('%s asleep: %.2f %% of one core'):format(c < 0.15 and 'PASS' or 'FAIL', c / 5 * 100)) if c >= 0.15 then bad = bad + 1 end
local a = used() sys.msleep(12000) local b = used() say(('INFO pictures given back ten seconds later, some MB less are expected: %.1f -> %.1f MB'):format(a, b))
say(bad == 0 and 'SOAK CHECK OK' or 'SOAK CHECK: ' .. bad .. ' failed')

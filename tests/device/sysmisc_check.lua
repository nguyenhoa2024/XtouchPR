-- ui_element.observe (the AXObserver of iOS/CompatElements.c), the handle of dispatch_source_register_callback, CPDMsgCenter and the argument checks of set_config, on the phone in our own app.
-- Prints "PASS name", "FAIL name: why" or "INFO …". About 12 seconds; touches nothing: the only things shown are two toasts of its own. NOTHING of the network is written: set_config is only
-- called with configs that fail its checks. Report: log/sysmisc_check.txt, written after every line. Texts of the screen are not printed, only their lengths.
local lines = {}
local function say(s) lines[#lines + 1] = s print(s) file.writes(XXT_HOME_PATH .. '/log/sysmisc_check.txt', table.concat(lines, '\n') .. '\n') end
local function check(name, f) local ok, v, why = pcall(f) if ok and v then say('PASS ' .. name .. (type(v) == 'string' and ' (' .. v .. ')' or '')) else say('FAIL ' .. name .. ': ' .. tostring(not ok and v or why or v)) end end
local U = require('ui_element')

-- ---------- observe ----------
local got, ob = {}, nil
check('observe opens', function() ob = U.observe({ 'screen_changed', 'layout_changed', 'announcement', 'page_scrolled' }, function(...) got[#got + 1] = table.pack(...) end) return ob:is_running(), ob:last_error() end)
say('INFO observer: ' .. tostring(ob and ob:is_running()) .. ', last_error ' .. tostring(ob and ob:last_error()))
if ob then
  sys.msleep(1500) say('INFO calls while idle: ' .. #got)
  sys.toast('sysmisc_check') sys.msleep(2000) sys.toast('', 0) sys.msleep(1000) say('INFO calls after a toast: ' .. #got)
  for i = 1, math.min(#got, 8) do local a = got[i] local e = a[2]
    say(('INFO call %d: token %s, element %s, data %s, pid %s'):format(i, tostring(a[1]), type(e) == 'table' and ('{text#%d traits %s frame %s,%s,%s,%s}'):format(#(e.text or ''), table.concat(e.traitsDescription or {}, '+'), tostring(e.x), tostring(e.y), tostring(e.width), tostring(e.height)) or tostring(e),
      a[3] and ('text#' .. #tostring(a[3])) or 'nil', tostring(a[4]))) end
  check('something arrived (a toast, or anything the system announced)', function() return #got > 0, 'no notification in 4.5 s: see last_error above; iOS may post none for a toast' end)
  check('add and remove', function() local a, b = ob:add('announcement') local c, d = ob:remove('announcement') local e, f = ob:add('layout_changed', app.pid_for_bid('com.apple.springboard')) return a == true and b == 0 and c == true and d == 0 and e == true, tostring(b) .. ' ' .. tostring(d) .. ' ' .. tostring(f) end)
  for i = 1, #got do local e = got[i][2] if type(e) == 'table' then check('expand', function() local x, why = U.expand(e) if x then local alive = x.handleAlive U.release(x) return alive == true end return why == 'target not found' and 'gone meanwhile' or false, why end) break end end
  check('close', function() return ob:close() == true and ob:is_running() == false and select(2, ob:add('announcement')) == 'AXObserverAddNotification failed: AXError -25203' end)
  local n = #got sys.toast('sysmisc_check 2') sys.msleep(1500) sys.toast('', 0) check('nothing after close', function() return #got == n, #got - n .. ' more' end)
end
check('elements still read after the observer', function() local l, why = U.list_text_elements({ pid = app.pid_for_bid('com.apple.springboard') }) return type(l) == 'table' and #l > 0, why end)

-- ---------- the handle of a dispatch source ----------
check('dispatch source handle', function()
  local q, sum = dispatch_queue_create('sysmisc.check', DISPATCH_QUEUE_SERIAL), 0
  local h = dispatch_source_register_callback('sysmisc_check', DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q, function(data) sum = sum + data end)
  h:merge_data(5) sys.msleep(100) if sum ~= 5 then return false, 'merged 5, got ' .. sum end
  h:suspend() h:merge_data(2) sys.msleep(100) if sum ~= 5 then return false, 'arrived while suspended' end h:resume() h:resume() sys.msleep(100) if sum ~= 7 then return false, 'after resume ' .. sum end
  local a, b, c = h:get_data(), h:get_handle(), h:get_mask() h:suspend() h:release() h:merge_data(1) sys.msleep(50)
  return sum == 7 and h:get_data() == nil and dispatch_source_register_callback('sysmisc_check') == false, ('%s %s %s'):format(tostring(a), tostring(b), tostring(c))
end)
check('timer source handle', function()
  local n = 0 local h = dispatch_source_register_callback('sysmisc_tick', DISPATCH_SOURCE_TYPE_TIMER, 20, 20, nil, function() n = n + 1 end) sys.msleep(200) local ran = n h:suspend() sys.msleep(150) local held = n h:resume() sys.msleep(100) local again = n h:release() sys.msleep(100)
  return ran >= 3 and held - ran <= 1 and again > held and n - again <= 1, ('%d %d %d %d'):format(ran, held, again, n)
end)

-- ---------- CPDMsgCenter: a centre of this script, asked by itself ----------
check('CPDMsgCenter', function()
  local C = require('CPDMsgCenter') local c = C('com.xtouchpr.sysmisc-check')
  local ok, why = c.registerMessage('ask', function(_, t) return { answer = (t.n or 0) + 1 } end) if not ok then return false, why end
  ok, why = c.start() if not ok then return false, why end
  local r = C('com.xtouchpr.sysmisc-check'):sendMessageAndReceiveReply('ask', { n = 41 }) pcall(cpdistributed_messaging_center_stop_server, 'com.xtouchpr.sysmisc-check')
  return r and r.answer == 42, r and tostring(r.answer) or 'no reply'
end)

-- ---------- set_config: only configs that fail the checks; nothing is written ----------
check('wificonf.set_config refuses a bad config', function() local a, b = wificonf.set_config({ IPv4 = { ConfigMethod = 'Manual' } }) local c, d = wificonf.set_config('sysmisc_check_no_such_network', { DNS = {} }) return a == nil and b == 'IPv4.Addresses must be a list of IPv4 addresses' and c == nil and d == 'Wi-Fi network not found in saved networks', tostring(b) .. ' / ' .. tostring(d) end)
check('ethconf.set_config refuses a bad config', function() local a, b = ethconf.set_config('en0', { DNS = 5 }) local c, d = ethconf.set_config('zz9', { DNS = {} }) return a == nil and b == 'DNS must be a table' and c == nil and d == "no network service found for interface 'zz9'", tostring(b) .. ' / ' .. tostring(d) end)
say('INFO the write of set_config is NOT tested here: it changes the network of the phone. The owner tries it on a network of his own: local c = wificonf.get_config() c.DNS = { ServerAddresses = { "1.1.1.1" } } print(wificonf.set_config(c)), then looks in Settings and sets it back.')
say('DONE')

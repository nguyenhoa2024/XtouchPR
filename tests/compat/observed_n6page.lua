-- key.send_text and key.press of another task while sys.input_box of the same script is open: the text goes into its first field, as in the original. "nobody answers": tests/hoststub.c keeps the box open.
local function eq(a, b, m) if a ~= b then error(('%s got %s, expected %s'):format(m or '', tostring(a), tostring(b)), 2) end end
local N = 'nobody answers'
local function with(press, f, ...) local w = thread.dispatch(function() sys.msleep(60) press() end) local from = sys.mtime() local r = table.pack(f(...)) thread.kill(w) if sys.mtime() - from > 2500 then error('nobody closed it', 2) end for i = 1, r.n do r[i] = (math.type(r[i]) or '') .. tostring(r[i]) end return table.concat(r, '|') end
local function T(...) local all = { ... } return function() for _, s in ipairs(all) do if s:sub(1, 1) == '<' then key.press(s:sub(2)) else eq(select('#', key.send_text(s)), 0) end sys.msleep(20) end sys.msleep(300) sys.dismiss_alerts() end end
eq(with(T('Ab 1!~', '<RETURN'), sys.input_box, 't', N, 'h', '', 'OK', 'No'), 'Ab 1!~|integer0')
eq(proc_get('stub.alert_text'), '{"texts":["Ab 1!~"]}', 'and the window shows it') proc_put('stub.alert_text', '')
eq(with(T('x\n'), sys.input_box, 't', N, 'h', 'dflt', 'OK', 'No'), 'dfltx|integer0', 'behind the text that was there; the line end is the RETURN key')
eq(with(T('ab\b\b', '<BACKSPACE', '<A', '<ESCAPE'), sys.input_box, 't', N, 'h', 'việ', 'OK', 'No'), 'via|integer1', 'backspace takes a whole letter')
eq(with(T('\b\b\b'), sys.input_box, 't', N, 'h', 'a'), '|float3.0', 'closed without an answer: nothing') eq(with(T('1', '<RETURN', '2', '<RETURN'), sys.input_box, 't', N, { 'h1', 'h2' }, { 'x', 'y' }, 'OK', 'No'), 'x1|y2|integer0', 'RETURN goes to the second field')
eq(with(function() key.down('LEFTSHIFT') key.down('A') key.up('A') key.up('LEFTSHIFT') key.down('B') key.up('B') sys.msleep(30) key.press('RETURN') end, sys.input_box, 't', N), 'Ab|integer0', 'Shift held by hand')
eq(with(function() sys.msleep(10) key.send_text('q', 60) end, sys.input_box, 't', 'm', 'h', 'd', 'OK', 'No'), 'd|integer1', 'a box answered before the key')
eq(with(T('zz', '<RETURN'), sys.alert, N, 5, 't', 'A', 'B'), 'integer0', 'a box without a field takes no letters')
print 'OBSERVED N6PAGE OK'

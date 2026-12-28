-- Valid calls of names that other tests only refuse. Expectations: the public documentation of each name and what can be read back; reasons are texts of XtouchPR.
local wrong = {} local function T(name, f) local ok, e = pcall(f) if not ok then wrong[#wrong + 1] = name .. ': ' .. tostring(e) end end
local function eq(a, b, n) if a ~= b then error(('%s: %s, expected %s'):format(n, tostring(a), tostring(b)), 2) end end
local function none(n, ...) eq(select('#', ...), 0, n .. ': results') end
local function err(part, f, ...) local ok, e = pcall(f, ...) if ok or not tostring(e):find(part, 1, true) then error(('want error %q, got %s %s'):format(part, tostring(ok), tostring(e)), 2) end end
local dir = os.tmpname() os.remove(dir) lfs.mkdir(dir) local function put(n, s) file.writes(dir .. '/' .. n, s) return dir .. '/' .. n end
-- the screen: a picture of the test, black with a "1" of 3 x 5 dots at 40,50
local frame = image.new(200, 100) for _, d in ipairs { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, 2 }, { 1, 3 }, { 0, 4 }, { 1, 4 }, { 2, 4 } } do frame:set_color(40 + d[1], 50 + d[2], 0xffffff) end local ONE = '4fc@001$1$8$5$3'
local real_image, real_color = screen.image, screen.get_color screen.image = function(l, t, r, b) if not l then return frame:copy() end return frame:crop(l, t, r, b) end screen.get_color = function(x, y) return frame:get_color(x, y) end
T('dictionaries of dots', function()
  local line = ONE for n, f in pairs { addTSOcrDict = addTSOcrDict, addDmOcrDict = addDmOcrDict } do local i, e = f(put('dict.txt', '\xEF\xBB\xBF' .. line)) eq(math.type(i), 'integer', n .. ' ' .. tostring(e)) local k = f(put('dict.txt', line)) eq(k, i + 1, n .. ', the next number') err('dict file not found', f, '/none') err('string expected', f) err('string expected', f, {}) end
  local i = addDmOcrDictEx { line } eq(math.type(i), 'integer', 'addDmOcrDictEx') err('table expected', addDmOcrDictEx) err('table expected', addDmOcrDictEx, 'x') local s, e = dmOcrText(i, 30, 40, 60, 70, 'FFFFFF,000000', 90) eq(s, '1', 'dmOcrText ' .. tostring(e)) err('invalid dict index', dmOcrText, 9999, 0, 0, 20, 20, 'FFFFFF,000000', 90) err('expected', dmOcrText)
  local d, why = matrix_dict.load_file(put('dict.txt', line)) assert(d, why) assert(d:count() == 1, d:dump()) d, why = matrix_dict.load_file '/none' eq(d, nil, 'load_file') assert(why:find("cannot open file '/none'", 1, true), why) d = matrix_dict.load_file(put('empty', '')) eq(d and d:dump(), '', 'load_file of an empty file') err('string expected', matrix_dict.load_file)
end)
T('accelerometer', function() none('simulate', accelerometer.simulate(0, 0, -1)) none('simulate', accelerometer.simulate(0.5, 1, 2, 3, 'more')) err("bad argument #4(opt) to 'accelerometer.simulate'", accelerometer.simulate, 0, 0, 0, {}) err('expected', accelerometer.simulate, 0, 0) end)
T('dm', function()
  local dm = require 'dm' put('one.txt', ONE) local function boxes(n, list) eq(#list, 1, n) eq(list[1].x .. ',' .. list[1].y, '40,50', n) end
  for _, w in ipairs { { 'SetPath', 'SetDict', 'LoadDict', 'UseDict', 'FindStr', 'FindMatrix', 'Ocr' }, { 'setPath', 'setDict', 'loadDict', 'useDict', 'findStr', 'findMatrix', 'ocr' }, { 'set_path', 'set_dict', 'load_dict', 'use_dict', 'find_str', 'find_matrix', 'ocr' } } do
    local path, set, load, use, find, matrix, ocr = dm[w[1]], dm[w[2]], dm[w[3]], dm[w[4]], dm[w[5]], dm[w[6]], dm[w[7]]
    none(w[1], path(dir)) err('không phải thư mục', path, '/none') err('string expected', path) none(w[2], set(1, 'one.txt')) err('không phải tệp', set, 1, 'none.txt') err('integer expected', set, 'x', 'one.txt') none(w[3], load(2, ONE)) err('LoadDict', load, 2, '') err('string expected', load, 2)
    for k = 1, 2 do none(w[4], use(k)) local s, b = ocr(30, 40, 60, 70, 'FFFFFF-000000', 0.9) eq(s, '1', w[7]) boxes(w[7], b) local ok, x, y, list = find(30, 40, 60, 70, '1|2', 'FFFFFF-000000', 0.9) eq(ok, true, w[5]) eq(x .. ',' .. y, '40,50', w[5]) boxes(w[5], list) ok, x, y, list = find(0, 0, 0, 0, '2', 'FFFFFF-000000', 1) eq(tostring(ok) .. x .. y .. #list, 'false-1-10', w[5] .. ', not there') end
    local ok, x, y = matrix(30, 40, 60, 70, ONE, 'FFFFFF-000000', 0.9) eq(tostring(ok) .. x .. ',' .. y, 'true40,50', w[6]) err('ma trận rỗng', matrix, 30, 40, 60, 70, ' ', 'FFFFFF-000000', 0.9) use(9) err('chưa nạp từ điển', ocr, 0, 0, 9, 9, 'FFFFFF-000000', 1) err('bad argument rect', ocr, 9, 9, 0, 0, 'FFFFFF-000000', 1) err('RRGGBB-LLLLLL', find, 0, 0, 9, 9, '1', 'red', 1) err('number expected', ocr)
  end
end)
T('pictures', function()
err('table expected', imageOperMerge) err('string expected', imageOperMerge, {})
err('expected', screen.get_color_rgb) err('expected', screen.is_color)
end)
T('cloud', function() for n, f in pairs { cloudOcrInit = cloudOcrInit, cloudOcrText = cloudOcrText, cloudOcrTextEx = cloudOcrTextEx } do local r, e = f(1, 2) eq(r, nil, n) assert(e:find('not available', 1, true), e) end end)
T('terminals', function()
  local posix, unistd, unix = require 'posix', require 'posix.unistd', require 'unix' local m, s = posix.openpty() assert(math.type(m) == 'integer' and math.type(s) == 'integer', s) eq(posix.isatty(s) == true or posix.isatty(s) == 1, true, 'openpty') unistd.write(m, 'gõ\n') eq((unistd.read(s, 10)), 'gõ\n', 'a line goes through')
  local child = posix.fork() if child == 0 then local go = false posix.signal(10, function() go = true end) local ok = pcall(function() posix.setpid('s') local C = require 'posix.fcntl' local t = C.open(require 'posix'.ttyname(s), C.O_RDWR) local me = unistd.getpgrp() local a, b = unistd.tcgetpgrp(t), posix.tcgetpgrp(t) assert(a == me and b == me) assert(unistd.tcsetpgrp(t, me) == 0) assert(posix.tcsetpgrp(t, me) == 0) assert(unix.tcgetpgrp(t) == me) assert(unix.tcgetsid(t) == me) assert(unix.tcsetpgrp(t, me)) for _ = 1, 3000 do if go then break end posix.nanosleep(0, 1000000) end end) posix._exit(ok and 7 or 8) end
  do local t = sys.mtime() while posix.tcgetpgrp(m) ~= child and sys.mtime() - t < 3000 do sys.msleep(5) end eq(posix.tcgetpgrp(m), child, 'tcgetpgrp, asked of the other end') eq(unistd.tcgetpgrp(m), child, 'posix.unistd') eq(unix.tcgetpgrp(m), child, 'unix.tcgetpgrp') eq(unix.tcgetsid(m), child, 'unix.tcgetsid') posix.kill(child, 10) end
  local _, how, code = posix.wait(child) eq(how, 'exited', 'the child') eq(code, 7, 'tcgetpgrp, tcsetpgrp and tcgetsid of its own terminal') unistd.close(m) unistd.close(s) local x, y = require 'posix.util'.openpty() assert(math.type(x) == 'integer' and math.type(y) == 'integer') unistd.close(x) unistd.close(y)
  local r, e, c = unix.setgroups {} assert(r or c and c > 0, e) err('expected', unix.setgroups) child = posix.fork() if child == 0 then local ok, id = pcall(unix.setsid) posix._exit(ok and id == posix.getpid 'pid' and 7 or 8) end _, how, code = posix.wait(child) eq(code, 7, 'setsid')
  local q = require 'posix.sys.msg' local id, e2 = q.msgget(q.IPC_PRIVATE or 0, 0x1b6) if id then eq(math.type(id), 'integer', 'msgget') if q.msgctl then q.msgctl(id, q.IPC_RMID or 0) end else assert(e2) end
end)
if pcall(require, 'lsqlite3') then T('sqlite classes', function() for _, S in ipairs { require 'lsqlite3', require 'sz'.sqlite3 } do err('', S.__newindex, S, 'own_name', 5) end end) end
T('xui', function() for _, n in ipairs { 'show_ui', 'ui_show', 'setup_ui', 'ui_setup', 'reload_ui', 'ui_reload' } do local ok, r, e = pcall(xpp[n]) assert(ok and (r == nil or r == false) and (e == nil or type(e) == 'string') or not ok and type(r) == 'string', n) end end)
T('matcher', function() local m = screen.compile { { { 1, 1, 0xffffff } }, { { 2, 2, 0 } } } eq(#m, 2, 'uimatcher, how many') assert(tostring(m):find('{1,1,0xffffff,90}', 1, true), tostring(m)) m:destroy() eq(tostring(m), 'uimatcher: destroyed', 'uimatcher') end)
T('watcher', function() local r, e = xxtouch_start_watcher() eq(r, false, 'xxtouch_start_watcher') assert(e:find('no watcher', 1, true), e) local s, w = _G.xxtouch_restart() assert(not s and w) end)
T('regex', function() local r = assert(require 'unix'.regcomp 'a+') eq(tostring(r), 'a+', 'regex_t') end)
T('unix.ioctl', function() local unix = require 'unix' local S = require 'posix.sys.socket' local l = assert(S.socket(S.AF_INET, S.SOCK_STREAM, 0)) eq(unix.ioctl(l, unix.SIOCATMARK), false, 'SIOCATMARK: no urgent data') require 'posix.unistd'.close(l) local r, e, c = unix.ioctl(99, unix.SIOCATMARK) eq(r, nil, 'ioctl of a closed file') eq(c, 9, 'EBADF') err('no file descriptor', unix.ioctl) end)
T('btmac', function() local v = require 'sz'.system.btmac() assert(v == nil or type(v) == 'string') end)
os.execute('rm -rf ' .. dir) if #wrong > 0 then error(table.concat(wrong, '\n'), 0) end sys.log('CALLS OK')

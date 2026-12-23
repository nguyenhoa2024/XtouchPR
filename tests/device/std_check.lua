-- Std part (strings, JSON, files, programs, posix) on a phone, inside XtouchPR. Prints "PASS name" or "FAIL name -> what came back"; the same lines go to log/std_check.txt.
-- Safe by design: valid arguments only, works in log/std_check_d and removes exactly the files it made, starts only harmless programs it finds, changes no setting.
-- Values marked (orig) were recorded from the original engine on an iPhone 6s, iOS 15.8.8.
local out, fails = {}, 0
local function put(s) out[#out + 1] = s print(s) end
local function show(v) v = type(v) == 'string' and ('%q'):format(v) or tostring(v) return #v > 120 and v:sub(1, 120) .. '...' or v end
local function check(name, want, f, ...)
  local r = table.pack(pcall(f, ...)) local ok = r[1] if ok then if type(want) == 'function' then ok = want(table.unpack(r, 2, r.n)) and true or false else ok = r[2] == want end end
  if ok then put('PASS ' .. name) else fails = fails + 1 local g = {} for i = 1, r.n do g[i] = show(r[i]) end put('FAIL ' .. name .. ' -> ' .. table.concat(g, ', ')) end
end
local function text(v) return type(v) == 'string' and v ~= '' end
local D = XXT_LOG_PATH .. '/std_check_d' file.mkdir_p(D)

put('info shell ' .. SHELL_EXE_PATH .. (file.is_executable(SHELL_EXE_PATH) and '' or ' (none on this device: built-in shell)')) put('info uid ' .. sys.getuid() .. ' program ' .. tostring(get_exe_path()))
-- strings that need the system (orig)
check('aes128_encrypt', '1d25821c3e311eea2d4dd8633a25c1b5', function() return string.tohex(string.aes128_encrypt('abc', '0123456789abcdef')) end) check('aes128_decrypt', 'abc', function() return string.aes128_decrypt(string.aes128_encrypt('abc', '0123456789abcdef'), '0123456789abcdef') end) check('aes128 with flag', 'abc', function() return string.aes128(string.aes128('abc', 'k'), 'k', true) end)
check('fromgbk', '你好', string.fromgbk, '\xc4\xe3\xba\xc3') check('fromgbk invalid', function(v, e) return v == nil and e == 'invalid gbk string' end, string.fromgbk, '\xff\xff') check('qr_encode', function(i) return type(i) == 'userdata' and i:size() > 20 end, string.qr_encode, 'abc')
check('lzma (liblzma of iOS)', 'hello hello', function() return string.unlzma(assert(string.lzma('hello hello'))) end) check('deflate', 'hello hello', function() return string.inflate(string.deflate('hello hello')) end) check('zlib', 'abc', function() local z = require 'zlib' return (z.inflate()((z.deflate()('abc', 'finish')))) end)
check('iconv', '你', function() return (require('iconv').new('utf-8', 'gbk'):iconv('\xc4\xe3')) end)
-- files (orig)
check('path ~', '/var/mobile/x', file.path.normalize, '~/x') check('resolve_symlinks', '/var/tmp/y', file.path.resolve_symlinks, '/var/tmp/x/../y') check('is_deletable /', false, file.is_deletable, '/') check('is_executable dyld', true, file.is_executable, '/usr/lib/dyld') check('exists folder', 'directory', file.exists, '/var/mobile')
check('reads folder', function(v, e) return v == nil and e == 'Not a file' end, file.reads, '/var/mobile') check('CR LF lines', 'a\r\nb', function() file.set_lines(D .. '/l', { 'a', 'b' }) return file.reads(D .. '/l') end) check('lfs.attributes', 'link', lfs.symlinkattributes, '/var', 'mode') check('zip', '1', function() file.writes(D .. '/f', '1') assert(file.zip(D .. '/z.zip', { { D .. '/f', 'f' } })) assert(file.unzip(D .. '/z.zip', D .. '/u')) return file.reads(D .. '/u/f') end)
check('remove_all_xattrs', true, sys.remove_all_xattrs, D .. '/f') check('tmpname', function(n) local ok = file.exists(n) == 'file' os.remove(n) return ok end, os.tmpname)
-- programs
check('os.execute true', function(a, b, c) return a == true and b == 'exit' and c == 0 end, os.execute, 'true') check('os.execute exit 3', function(a, b, c) return a == false and b == 'exit' and c == 3 end, os.execute, 'exit 3')
check('os.run', function(a, b, c, o, e) return a == false and c == 4 and o == 'hi\n' and e == 'err\n' end, os.run, 'echo hi; echo err >&2; exit 4') check('io.popen', 'a', function() local f = io.popen('echo a; echo b') local l = f:read('l') f:close() return l end) check('io.popen write', 'x', function() local f = io.popen('cat > "' .. D .. '/p"', 'w') f:write('x') f:close() return file.reads(D .. '/p') end)
check('shell files', 'one\n', function() os.execute('mkdir -p "' .. D .. '/s" && echo one > "' .. D .. '/s/a" && cp "' .. D .. '/s/a" "' .. D .. '/s/b"') return file.reads(D .. '/s/b') end)
local prog for _, p in ipairs { '/usr/bin/true', '/bin/ls', '/bin/ps', '/usr/sbin/nvram', '/sbin/launchd', '/var/jb/usr/bin/true' } do if file.is_executable(p) then put('info program ' .. p) prog = prog or (p ~= '/sbin/launchd' and p) end end
if prog and prog:find('true$') then check('posix_spawn (sys.task)', 0, function() local t = sys.task(prog) t:launch() t:wait_until_exit() return t:termination_status() end) else put('info posix_spawn not checked: no harmless program found') end
-- posix, signals, time (orig: ms is a float, nano an integer)
check('posix', 'directory', function() return require('posix').stat('/var/mobile', 'type') end) check('posix constants', 45, function() return require('posix').ENOTSUP end) check('posix.sys.msg', 'function', function() return type(require('posix.sys.msg').msgget) end)
check('signal', 30, function() local p, got = require 'posix' p.signal(p.SIGUSR1, function(s) got = s end) p.raise(p.SIGUSR1) p.signal(p.SIGUSR1, nil) return got end) check('mach_absolute_ms', 'float', function() return math.type(mach_absolute_ms()) end) check('mach_absolute_nano', 'integer', function() return math.type(mach_absolute_nano()) end) check('dlopen', 'userdata', function() return type(sys.dlopen('/usr/lib/libz.dylib')) end)
-- language (orig)
check('"10" + 5', '15.0', function() return tostring('10' + 5) end) check('json', '{"a":[]}', function() return json.encode(json.decode('{"a":[]}')) end) check('sys.time', 'float', function() return math.type(sys.time()) end) check('debug.sethook', true, function() local n = 0 debug.sethook(function() n = n + 1 end, 'l') local a = 1
  a = 2 debug.sethook() return n > 0 end)
for _, n in ipairs { 'u/f', 'u', 's/a', 's/b', 's', 'z.zip', 'l', 'f', 'p' } do os.remove(D .. '/' .. n) end os.remove(D)
local function save() file.writes(XXT_LOG_PATH .. '/std_check.txt', table.concat(out, '\n') .. '\n') end save()
-- last, with the results already saved: a child process of the app that ends at once
check('fork works, or says why not', function(v, e, n) return v == 7 or (v == nil and type(e) == 'string' and n == 1) end, function() local p = require 'posix' local k, e, n = p.fork() if k == nil then put('info fork: ' .. tostring(e)) return nil, e, n end if k == 0 then p._exit(7) end return select(3, p.wait(k)) end)
put(fails == 0 and 'STD CHECK: ALL PASS' or 'STD CHECK: ' .. fails .. ' FAIL') save()

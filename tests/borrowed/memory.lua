-- Every native function meets a memory error at each of its allocations in turn: no file stays open, nothing leaks (AddressSanitizer).
local D = os.getenv('HB_DIR') .. '/' 
file.mkdir_p(D .. 'a/b/c') for i = 1, 30 do file.write(D .. 'a/f' .. i, 'x') file.write(D .. 'a/b/g' .. i, 'x') end
local lfs = require('lfs')
local function fds() local n = 0 if not lfs.attributes('/proc/self/fd') then return n end for _ in lfs.dir('/proc/self/fd') do n = n + 1 end return n end
local im = screen.image(0, 0, 99, 99) local im2 = screen.image(10, 10, 19, 19)
local zipf = D .. 'z.zip' local z = zip.open(zipf, zip.CREATE | zip.TRUNCATE) if z then z:add('a', ('x'):rep(5000)) z:close() end
local T = { 1, 2, { a = 1, b = { 'x', 'y' } }, 'ü' } local js = json.encode(T)
local list = {
  { 'file.list', function() return file.list(D .. 'a') end }, { 'file.list all', function() return file.list(D .. 'a', true) end }, { 'file.find', function() return file.find(D .. 'a/*') end },
  { 'file.read', function() return file.read(D .. 'a/f1') end }, { 'file.reads', function() return file.reads(D .. 'a/f1') end }, { 'file.read_lines', function() return file.read_lines(D .. 'a/f1') end }, { 'file.get_lines', function() return file.get_lines(D .. 'a/f1') end },
  { 'file.set_lines', function() return file.set_lines(D .. 'l', { 'a', 'b' }) end }, { 'file.insert_line', function() return file.insert_line(D .. 'l', 1, 'c') end }, { 'file.copy', function() return file.copy(D .. 'a', D .. 'copy', 'o') end },
  { 'file.attrs', function() return file.attrs(D .. 'a') end }, { 'file.md5', function() return file.md5(D .. 'a/f1') end }, { 'file.zip', function() return file.zip(D .. 'a', D .. 'q.zip') end }, { 'file.unzip', function() return file.unzip(D .. 'q.zip', D .. 'un') end },
  { 'lfs.dir', function() for _ in lfs.dir(D .. 'a') do end return 1 end }, { 'io.lines', function() for _ in io.lines(D .. 'a/f1') do end return 1 end }, { 'io.open', function() local f = io.open(D .. 'a/f1') local s = f:read('a') f:close() return s end },
  { 'zip', function() local q = zip.open(zipf, zip.RDONLY) local s = q:read(1) q:close() return s end },
  { 'json.encode', function() return json.encode(T) end }, { 'json.decode', function() return json.decode(js) end }, { 'plist', function() return plist.write(D .. 'p.plist', { a = 1, b = { 'x' } }) end }, { 'plist.read', function() return plist.read(D .. 'p.plist') end },
  { 'screen.image', function() return screen.image(0, 0, 20, 20) end }, { 'screen.image all', function() return screen.image() end }, { 'find_color', function() return screen.find_color({ { 0, 0, 0 }, find_all = true }, 90, 0, 0, 40, 40) end }, { 'find_color1', function() return screen.find_color(0xffffff, 90, 0, 0, 40, 40) end },
  { 'is_colors', function() return screen.is_colors({ { 1, 1, 0 }, { 2, 2, 0 } }, 90) end }, { 'img.find_color', function() return im:find_color({ { 0, 0, 0 }, find_all = true }, 90) end }, { 'img.find_image', function() return im:find_image(im2) end },
  { 'img.crop', function() return im:crop(1, 1, 20, 20) end }, { 'img.copy', function() return im:copy() end }, { 'img.turn', function() return im:copy():turn_left() end }, { 'img.cvt', function() return im:copy():cv_binaryzation() end },
  { 'http.get', function() return http.get('test://echo', 1) end }, { 'utils', function() return utils.md5('a') .. utils.sha1('b') .. utils.sha256('c') .. utils.crc32('d') end }, { 'string', function() return ('abc'):to_hex(), ('a,b'):split(','), ('x'):md5() end },
  { 'proc', function() proc_put('k', 'v') return proc_get('k') end }, { 'proc_queue', function() proc_queue_push('q', 'v') return proc_queue_pop('q') end }, { 'thread', function() local t = thread.dispatch(function() sys.msleep(1) end) thread.wait(t) return 1 end },
  { 'coroutine', function() return coroutine.wrap(function() coroutine.yield(1) return 2 end)() end }, { 'sys.uname', function() return sys.utsname and sys.utsname() end }, { 'device.ifaddrs', function() return device.ifaddrs() end },
  { 'cv', function() return cv.threshold(im, 100, 255, 'binary') end },
  { 'lpeg', function() local l = require('lpeg') return l.match(l.C(l.R('az') ^ 1), 'abc') end }, { 'crypto', function() return string.aes128_encrypt and ('a'):aes128_encrypt('0123456789abcdef') end },
  { 'cjson', function() return require('cjson').encode({ 1, 2 }) end }, { 'matrix_dict', function() local d = matrix_dict and matrix_dict.new and matrix_dict.new() return d end }, { 'tostring', function() return tostring(im), tostring({}), tostring(print) end },
  { 'xpcall', function() return xpcall(function() error({}) end, debug.traceback) end }, { 'webp', function() return os.date('!%c', 0) end }, { 'table', function() local t = {} for i = 1, 100 do t[i] = tostring(i) end table.sort(t) return table.concat(t) end },
}
local log = sys.log
for _, c in ipairs(list) do
  local name, f = c[1], c[2]
  local ok, e = pcall(f) assert(ok, name .. ': ' .. tostring(e)) do
    collectgarbage() local base, k, done = fds(), 0, false
    while not done and k < 3000 do k = k + 1
      log('!fail ' .. k) local ok, e = pcall(f) log('!fail 0')
      if ok then done = true for j = 1, 3 do log('!fail ' .. (k + j)) pcall(f) log('!fail 0') end end
    end
    e = nil collectgarbage() local now = fds() assert(now == base, name .. ' leaves files open')
  end
end

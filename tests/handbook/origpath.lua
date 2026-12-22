-- Hard-coded paths of the original app: when the home folder lives elsewhere, /var/mobile/Media/1ferver/... must reach it through every API that takes a path (Lua/mocpath.h).
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local H, O = XXT_HOME_PATH, '/var/mobile/Media/1ferver' assert(H ~= O and file.exists(H)) local lfs = require('lfs')
eq(XXT_SCRIPTS_PATH, H .. '/lua/scripts') eq(XXT_LUA_PATH, H .. '/lua') eq(XXT_RES_PATH, H .. '/res') eq(XXT_LOG_PATH, H .. '/log') eq(XXT_LIB_PATH, H .. '/lib') eq(XXT_MODELS_PATH, H .. '/models') eq(XXT_TESSDATA_PATH, H .. '/tessdata')

assert(sys.mkdir_p(O .. '/lua/scripts/op/b')) eq(file.is_dir(H .. '/lua/scripts/op/b'), true) local p, real = O .. '/lua/scripts/op/t.lua', H .. '/lua/scripts/op/t.lua' assert(file.writes(p, 'return 41 + 1'))
for _, r in ipairs { H, O, '/private' .. O, '/var/jb' .. O } do eq(file.reads(r .. '/lua/scripts/op/t.lua'), 'return 41 + 1', r) end
eq(dofile(p), 42) eq(loadfile(p)(), 42) local f = assert(io.open(p, 'a')) f:write(' ') f:close() local n = 0 for _ in io.lines(p) do n = n + 1 end eq(n, 1) eq(file.size(p), 14) eq(file.exists(p), 'file') eq(file.md5(p), file.md5(real))
eq(#file.list(O .. '/lua/scripts/op'), 2) eq(file.find(O .. '/lua/scripts/op/*.lua')[1], p) eq(file.find(H .. '/lua/scripts/op/*.lua')[1], real) eq(lfs.attributes(p, 'mode'), 'file') local seen = {} for e in lfs.dir(O .. '/lua/scripts/op') do seen[e] = true end assert(seen['t.lua'] and seen.b)
eq(sys.realpath(p), sys.realpath(real)) eq(sys.stat(p).st_size, 14) assert(sys.lchmod(p, 384)) eq(file.attrs(p, 'permissions'), 'rw-------') assert(file.touch(p, 1000, 2000)) eq(file.attrs(real, 'modification'), 2000)

file.mkdir_p(O .. '/res') assert(file.copy(p, O .. '/res/c.lua')) assert(os.rename(O .. '/res/c.lua', O .. '/res/d.lua')) assert(file.move(O .. '/res/d.lua', H .. '/res/e.lua')) eq(file.exists(O .. '/res/e.lua'), 'file')
assert(file.link(O .. '/res/e.lua', O .. '/res/lk', true)) eq(file.reads(H .. '/res/lk'), 'return 41 + 1 ') assert(os.remove(O .. '/res/lk'))
assert(file.zip(O .. '/res/z.zip', { { O .. '/res/e.lua', 'x.lua' } })) assert(file.unzip(O .. '/res/z.zip', O .. '/res/out')) eq(file.reads(H .. '/res/out/x.lua'), 'return 41 + 1 ')
for _, x in ipairs { 'e.lua', 'z.zip', 'out' } do assert(file.remove(O .. '/res/' .. x), x) eq(file.exists(H .. '/res/' .. x), false) end
assert(plist.write(O .. '/res/a.plist', { a = 1 })) eq(plist.read(H .. '/res/a.plist').a, 1) assert(json.dump(O .. '/res/a.json', { 7 })) eq(json.load(H .. '/res/a.json')[1], 7) assert(http.download('test://echo', O .. '/res/h')) eq(file.reads(H .. '/res/h'), 'GET|')
local here = file.currentdir() assert(file.chdir(O .. '/res')) eq(file.exists('a.plist'), 'file') eq(sys.realpath('.'), sys.realpath(H .. '/res')) assert(file.chdir(here)) for _, x in ipairs { 'a.plist', 'a.json', 'h' } do assert(file.remove(O .. '/res/' .. x)) end

file.writes(H .. '/lua/opmod.lua', 'return { name = "ok" }') package.path = O .. '/lua/?.lua;' .. package.path eq(require('opmod').name, 'ok') assert(file.remove(O .. '/lua/opmod.lua'))

-- the layout of the original exists before the script writes anything
for _, d in ipairs { 'lua/scripts', 'res', 'log', 'lib', 'models', 'tessdata', 'caches' } do eq(file.is_dir(H .. '/' .. d), true, d) end
-- replacing an existing file by a download, and calls without a wrapper of their own (access, truncate, mkpath)
file.writes(O .. '/res/old', 'old') assert(http.download('test://echo', O .. '/res/old')) eq(file.reads(H .. '/res/old'), 'GET|') local unix = require('unix') local d = O .. '/res/old'
assert(unix.access(d, unix.R_OK)) assert(unix.truncate(d, 2)) eq(file.reads(d), 'GE') assert(unix.mkpath(O .. '/res/u/v')) eq(file.is_dir(H .. '/res/u/v'), true) eq(unix.stat(d, 'size'), 2) assert(unix.chmod(d, '0600')) assert(unix.rename(d, O .. '/res/u/n')) eq(file.reads(H .. '/res/u/n'), 'GE')
assert(file.remove(O .. '/res/u'))
eq(path.remap_legacy('/private' .. O .. '/res/a'), H .. '/res/a') eq(path.remap_legacy('/private/var/mobile/x'), '/private/var/mobile/x')

-- other spellings of the same folder; ".." that leaves it keeps the meaning it has in the original
file.writes(H .. '/res/s', 's') for _, q in ipairs { '//var/mobile/Media/1ferver/res/s', '/var/mobile//Media/./1ferver//res/s', O .. '/lua/../res/s', '/./private/var/mobile/Media/1ferver/res/./s' } do eq(file.reads(q), 's', q) end
for _, q in ipairs { O .. '/../home/res/s', O .. '/lua/../../home/res/s', O .. '/res/../../' .. H:match('[^/]+$') .. '/res/s' } do eq(file.exists(q), false, q) end assert(file.remove(H .. '/res/s'))
eq(file.exists(O .. '/' .. ('a'):rep(5000)), false) eq(file.exists(O .. '/res\0x'), false)

-- only that folder: look-alikes and the parent stay untouched
for _, q in ipairs { '/var/mobile/Media/1ferverX/a', '/var/mobile/Media', 'var/mobile/Media/1ferver', '/x/var/mobile/Media/1ferver' } do eq(file.exists(q), false, q) end assert(not file.writes('/var/mobile/Media/1ferver2', 'x'))
assert(file.remove(O .. '/lua/scripts/op')) eq(file.exists(H .. '/lua/scripts/op'), false)

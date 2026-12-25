-- mv of the built-in shell (Lua/compat/std_more.lua) between two volumes. Where rename() cannot do it, mv copies; a folder that is in the way and holds something is never removed for that
-- (coreutils 8.32: "inter-device move failed: 'a' to 'b/a'; unable to remove target: Directory not empty"). tests/box.sh gives /tmp a volume of its own.
os.setenv('MOC_NO_SHELL', '1')
local here = file.currentdir() .. '/mvv' file.mkdir_p(here) lfs.chdir(here)
local far = '/tmp/moc-mvv-' .. tostring(sys.getpid and sys.getpid() or os.time())
local function run(cmd) local ok, how, c, o, e = os.run(cmd) return c, o, e end
local function text(p) local f = io.open(p, 'rb') if not f then return nil end local s = f:read('a') f:close() return s end
run('rm -rf ' .. far .. ' src dst') assert(lfs.mkdir(far), 'no second place')
if lfs.attributes(far, 'dev') == lfs.attributes(here, 'dev') then lfs.rmdir(far) print('shell_mv_volumes: one volume only, nothing to test') return end
-- a folder onto a folder of the same name that holds files: refused, both stay whole
run('mkdir -p src/data ' .. far .. '/data && echo new > src/data/n && echo kept > ' .. far .. '/data/old')
local c, o, e = run('mv src/data ' .. far)
assert(c == 1 and o == '' and e == "mv: inter-device move failed: 'src/data' to '" .. far .. "/data'; unable to remove target: Directory not empty\n", e)
assert(text(far .. '/data/old') == 'kept\n' and text('src/data/n') == 'new\n' and not text(far .. '/data/n'), 'the folder in the way was touched')
c, o, e = run('mv -T src/data ' .. far .. '/data') assert(c == 1 and e:find('unable to remove target: Directory not empty', 1, true) and text(far .. '/data/old') == 'kept\n' and text('src/data/n') == 'new\n', e)
-- an empty folder in the way is replaced, as rename() does on one volume
run('rm ' .. far .. '/data/old') c, o, e = run('mv src/data ' .. far)
assert(c == 0 and e == '' and text(far .. '/data/n') == 'new\n' and not lfs.attributes('src/data'), e)
-- a file over a file, and a folder to a free name
run('echo one > src/f && echo two > ' .. far .. '/f') c, o, e = run('mv src/f ' .. far .. '/f') assert(c == 0 and e == '' and text(far .. '/f') == 'one\n' and not text('src/f'), e)
run('mkdir -p src/tree/in && echo deep > src/tree/in/x') c, o, e = run('mv src/tree ' .. far .. '/moved') assert(c == 0 and e == '' and text(far .. '/moved/in/x') == 'deep\n' and not lfs.attributes('src/tree'), e)
-- and back again
c, o, e = run('mv ' .. far .. '/moved src/back') assert(c == 0 and text('src/back/in/x') == 'deep\n', e)
run('rm -rf ' .. far .. ' src') lfs.chdir('..') run('rm -rf mvv')
print('shell_mv_volumes ok')

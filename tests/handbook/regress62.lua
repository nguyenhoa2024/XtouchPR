-- 0.41: a relative path and a full one that contain each other are recognised; overwrite makes the new one beside the old one first (a Stop in the middle leaves the old one)
local lfs = require('lfs') local R = file.currentdir() .. '/r62' file.remove(R) lfs.mkdir(R) lfs.mkdir(R .. '/data') file.writes(R .. '/data/f.txt', 'f')
local old = lfs.currentdir() assert(lfs.chdir(R))
local ok, e = file.copy('data', R .. '/data/sub') assert(ok == false and tostring(e):find('Invalid argument'), tostring(e))
assert(not lfs.attributes(R .. '/data/sub'), 'nothing made')
local ok2, e2 = file.move('data', R .. '/data/sub2', 'm') assert(ok2 == false, 'move into itself refused: ' .. tostring(e2)) assert(not lfs.attributes(R .. '/data/sub2'))
local ok3 = file.copy('data', 'copy') assert(ok3 == true and file.reads(R .. '/copy/f.txt') == 'f')
lfs.chdir(old)
-- overwrite: folder over folder, file over folder, folder over file; nothing with ".moc-" stays
lfs.mkdir(R .. '/a') file.writes(R .. '/a/new.txt', 'new') lfs.mkdir(R .. '/b') file.writes(R .. '/b/old.txt', 'old')
assert(file.copy(R .. '/a', R .. '/b', 'o') == true) assert(file.reads(R .. '/b/new.txt') == 'new' and not lfs.attributes(R .. '/b/old.txt') and file.reads(R .. '/a/new.txt') == 'new')
file.writes(R .. '/one', '1') assert(file.copy(R .. '/one', R .. '/b', 'o') == true and file.reads(R .. '/b') == '1')
assert(file.move(R .. '/a', R .. '/b', 'o') == true and file.reads(R .. '/b/new.txt') == 'new' and not lfs.attributes(R .. '/a'))
lfs.mkdir(R .. '/c') file.writes(R .. '/c/x', 'x') assert(file.move(R .. '/one', R .. '/c', 'o') == true and file.reads(R .. '/c') == '1' and not lfs.attributes(R .. '/one'))
for _, n in ipairs(file.list(R)) do assert(not n:find('%.moc%-'), 'left behind: ' .. n) end
-- a source that cannot be copied leaves the target as it was
lfs.mkdir(R .. '/keep') file.writes(R .. '/keep/k', 'k')
local okx = file.copy(R .. '/none', R .. '/keep', 'o') assert(okx == false and file.reads(R .. '/keep/k') == 'k')
file.remove(R) print('ok rel')

-- sys.chmod, sys.lchmod, sys.chown, sys.lchown, sys.lchmod_r, sys.lchown_r, sys.lchownmod_r with arguments left out or wrong:
-- what 1.3.8 answered and left on the disk of the phone on 25 Dec 2026, in a folder of its own.
local function eq(a, b, w) if a ~= b or math.type(a) ~= math.type(b) then error((w and w .. ': ' or '') .. 'got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return tostring(e) end
local R = file.currentdir() .. '/observed-rights' lfs.mkdir(R) lfs.mkdir(R .. '/d') do local f = assert(io.open(R .. '/d/f', 'w')) f:write('x') f:close() end
local function st(p) return lfs.symlinkattributes(R .. '/' .. p, 'permissions') end local function both(w, t) eq(st('d'), w, t) eq(st('d/f'), w, t) end
local D, F = R .. '/d', R .. '/d/f'

-- rights: text of three or four octal digits, the nine letters, a whole number; nothing or '' is 0
eq(sys.lchmod_r(D, '750'), 0) both('rwxr-x---', '750')
eq(sys.lchmod_r(D, 'rwx------'), 0) both('rwx------', 'letters') eq(sys.lchmod_r(D, 'rwxr-x---'), 0) both('rwxr-x---', 'letters 2')
eq(sys.lchmod_r(D, '0700'), 0) both('rwx------', '0700') eq(sys.lchmod_r(D, 493.0), 0) both('rwxr-xr-x', '493.0')
eq(err(sys.lchmod_r, D, 'rwx'), "bad argument #2 to 'sys.lchmod_r' (invalid mode: `rwx` contains invalid character 'r' at position 1)")
eq(err(sys.lchmod_r, D, '78'), "bad argument #2 to 'sys.lchmod_r' (invalid mode: `78` length is not 9 or 4)")
eq(err(sys.lchmod_r, D, '12345'), "bad argument #2 to 'sys.lchmod_r' (invalid mode: `12345` length is not 9 or 4)")
eq(err(sys.lchmod_r, D, 'rwxrwxrwz'), "bad argument #2 to 'sys.lchmod_r' (invalid mode: `rwxrwxrwz` contains invalid character 'z' at position 9)")
for _, v in ipairs { true, {}, 755.5 } do eq(err(sys.lchmod_r, D, v), "bad argument #2 to 'sys.lchmod_r' (invalid mode: must be a integer or a string)") end
eq(err(sys.lchmod_r, {}, 493), "bad argument #1 to 'sys.lchmod_r' (string expected, got table)") eq(err(sys.lchmod_r), "bad argument #1 to 'sys.lchmod_r' (string expected, got no value)")
eq(sys.lchmod_r(5, 493), 0) both('rwxr-xr-x', 'still')
eq(err(sys.lchmod), "bad argument #1 to 'sys.lchmod' (string expected, got no value)") eq(err(sys.lchmod, F, 'rwx'), "bad argument #2 to 'sys.lchmod' (invalid mode: `rwx` contains invalid character 'r' at position 1)")
eq(err(sys.chmod, F, 755.5), "bad argument #2 to 'sys.chmod' (invalid mode: must be a integer or a string)")
eq(err(sys.chmod, F, 1.5), "bad argument #2 to 'sys.chmod' (invalid mode: must be a integer or a string)")
eq(err(sys.chmod, F, '75'), "bad argument #2 to 'sys.chmod' (invalid mode: `75` length is not 9 or 4)") eq(err(sys.chmod, F, '7'), "bad argument #2 to 'sys.chmod' (invalid mode: `7` length is not 9 or 4)")
eq(err(sys.chmod, F, 'rwxr-xr-s'), "bad argument #2 to 'sys.chmod' (invalid mode: `rwxr-xr-s` contains invalid character 's' at position 9)") eq(err(sys.chmod, F, 'wrxrwxrwx'), "bad argument #2 to 'sys.chmod' (invalid mode: `wrxrwxrwx` contains invalid character 'w' at position 1)")
eq(sys.chmod(F, 'rwsr-xr-t'), 0) eq(st('d/f'), 'rwxr-xr-x') eq(sys.chmod(F, 'rwxr-sr-x'), 0) eq(sys.chmod(F, 'rwSr-Sr-T'), 0) eq(st('d/f'), 'rw-r--r--') eq(sys.chmod(F, 493), 0)

-- owner and group: left out, they stay
local uid, gid = lfs.attributes(D, 'uid'), lfs.attributes(D, 'gid')
eq(sys.lchown_r(D, uid), 0) eq(sys.lchown_r(D), 0) eq(sys.lchown_r(D, nil, gid), 0) eq(lfs.attributes(F, 'uid'), uid) eq(lfs.attributes(F, 'gid'), gid) both('rwxr-xr-x', 'owner only')
eq(err(sys.lchown_r), "bad argument #1 to 'sys.lchown_r' (string expected, got no value)") eq(err(sys.lchown_r, D, 'x', 'y'), "bad argument #2 to 'sys.lchown_r' (number expected, got string)")
eq(err(sys.lchown_r, D, 1.5, 20), "bad argument #2 to 'sys.lchown_r' (number has no integer representation)")
eq(sys.lchown(F, uid), 0) eq(sys.lchown(F), 0) eq(sys.chown(F, uid), 0) eq(err(sys.lchown), "bad argument #1 to 'sys.lchown' (string expected, got no value)") eq(lfs.attributes(F, 'gid'), gid)
eq(err(sys.lchownmod_r), "bad argument #1 to 'sys.lchownmod_r' (string expected, got no value)")
eq(err(sys.lchownmod_r, D, uid, gid, 'rwx'), "bad argument #4 to 'sys.lchownmod_r' (invalid mode: `rwx` contains invalid character 'r' at position 1)") both('rwxr-xr-x', 'refused')

-- rights left out: all of them are taken away (the folder last, so the file inside is reached)
eq(sys.lchmod(F), 0) eq(st('d/f'), '---------') eq(sys.lchmod(F, 420), 0) eq(sys.chmod(F), 0) eq(st('d/f'), '---------') eq(sys.lchmod(F, 420), 0)
local function gone(t) eq(st('d'), '---------', t) eq(sys.lchmod(D, 493), 0) eq(st('d/f'), '---------', t) eq(sys.lchmod_r(D, 493), 0) both('rwxr-xr-x', t) end      -- the file is looked at once the folder can be entered again
eq(sys.lchmod_r(D), 0) gone('none') eq(sys.lchmod_r(D, nil), 0) gone('nil') eq(sys.lchmod_r(D, ''), 0) both('rwxr-xr-x', 'empty')
eq(sys.lchownmod_r(D, uid, gid), 0) gone('ownmod three') eq(sys.lchownmod_r(D, uid), 0) gone('ownmod two') eq(sys.lchownmod_r(D), 0) gone('ownmod one')
os.remove(F) lfs.rmdir(D) lfs.rmdir(R) eq(lfs.attributes(R, 'mode'), nil)
print('observed_rights ok')

-- Copies, archives and limits that only the phone can show (24 Dec 2026). Files of its own folder only; every line of the log ends with OK or WRONG.
local W = '/var/mobile/Media/1ferver/log/cb_files_check' file.mkdir_p(W .. '/s/in') local wrong = 0
local function is(name, got, want) local ok = got == want if not ok then wrong = wrong + 1 end sys.log(name .. ': ' .. tostring(got) .. (ok and ' OK' or ' WRONG, want ' .. tostring(want))) end
local function put(p, x) local f = assert(io.open(p, 'wb')) f:write(x) f:close() end local function at(p, k) return lfs.symlinkattributes(W .. '/' .. p, k) end
-- dates and rights (a clone of the file system, Lua/moctree.c)
put(W .. '/s/a', 'hello') put(W .. '/s/in/b', 'b') sys.chmod(W .. '/s/a', 488) lfs.touch(W .. '/s/a', 1000000000, 1100000000) lfs.touch(W .. '/s/in', 1000000003, 1100000003) lfs.touch(W .. '/s', 1000000004, 1100000004)
is('copy', file.copy(W .. '/s', W .. '/t'), true) is('date of a file', at('t/a', 'modification'), 1100000000) is('date of its reading', at('t/a', 'access'), 1000000000) is('rights', at('t/a', 'permissions'), 'rwxr-x---') is('date of a folder', at('t/in', 'modification'), 1100000003) is('date of the copy', at('t', 'modification'), 1100000004)
lfs.link('a', W .. '/s/ln', true) is('chmod through a link', sys.chmod(W .. '/s/ln', 384), 0) is('the file behind it', at('s/a', 'permissions'), 'rw-------')
-- names in archives of other systems: code page 437, GBK, Shift-JIS as Foundation guesses them (iOS/CompatSystem.c)
local function make(p, list) local a, c, off = {}, {}, 0 for _, e in ipairs(list) do local n, d = e[1], 'x' local k = utils.crc32(d) if type(k) == 'string' then k = tonumber(k, 16) end
  local h = string.pack('<c4I2I2I2I2I2I4I4I4I2I2', 'PK\3\4', 20, 0, 0, 0x6000, 0x5261, k, 1, 1, #n, 0) .. n .. d a[#a + 1] = h c[#c + 1] = string.pack('<c4I2I2I2I2I2I2I4I4I4I2I2I2I2I2I4I4', 'PK\1\2', e[2], 20, 0, 0, 0x6000, 0x5261, k, 1, 1, #n, 0, 0, 0, 0, 0x81A40000, off) .. n off = off + #h end
  local z = table.concat(c) put(p, table.concat(a) .. z .. string.pack('<c4I2I2I2I2I4I4I2', 'PK\5\6', 0, 0, #list, #list, #z, off, 0)) end
make(W .. '/n.zip', { { 'caf\130', 20 }, { '\214\208\206\196\206\196\188\254.txt', 0x0314 }, { '\131\101\131\88\131\103', 0x0314 } }) is('unzip', file.unzip(W .. '/n.zip', W .. '/n'), true)
for _, n in ipairs { 'café', '中文文件.txt', 'テスト' } do is('name ' .. n, file.exists(W .. '/n/' .. n), 'file') end
-- an archive of ours has no digest any more
is('zip', file.zip(W .. '/s.zip', W .. '/s/a'), true) local z = file.reads(W .. '/s.zip') is('extra field', string.unpack('<I2', z, z:find('PK\1\2', 1, true) + 30), 20)
is('list from the inside out', file.list(W .. '/t', true)[#file.list(W .. '/t', true)], W .. '/t') is('find with hidden files', #file.find(W .. '/*') >= 4, true)
is('every process has a path', (function() for _, p in ipairs(getProcess()) do if type(p.path) ~= 'string' then return p.id end end return 'yes' end)(), 'yes') is('memory limit', bypass_jetsam(sys.getpid()), true)
is('cleaned', file.remove('/var/mobile/Media/1ferver/log/cb_files_check'), true) sys.log(wrong == 0 and 'files_check: all OK' or 'files_check: ' .. wrong .. ' WRONG')

-- Against tests/compat_net/ftpd.py. The expected values are the answers of the original engine to the same calls (2026-12-23).
local F = 'ftp://127.0.0.1:' .. os.getenv('FTP_PORT')
local function eq(a, b, n) if a ~= b then error(('%s: %q, expected %q'):format(n, tostring(a), tostring(b)), 2) end end
local function two(n, x, y, a, b) eq(a, x, n) eq(b, y, n .. ' (2)') end
eq(ftp.list(F .. '/d/'), '-rw-r--r-- 1 u g        9 Jan  1 2020 b.txt\r\ndrwxr-xr-x 1 u g        0 Jan  1 2020 sub\r\n', 'list d/')
eq(ftp.list(F .. '/d'), ftp.list(F .. '/d/'), 'list without the last slash') eq(ftp.list(F .. '/d', 5), ftp.list(F .. '/d/'), 'list, timeout')
two('list none', nil, 'Access denied to remote resource', ftp.list(F .. '/zz/')) two('list login', nil, 'Login denied', ftp.list((F .. '/d/'):gsub('//', '//bad:pw@', 1), nil))
two('list refused', nil, "Couldn't connect to server", ftp.list('ftp://127.0.0.1:1/'))
eq(ftp.size(F .. '/a.txt'), 5, 'size') eq(math.type(ftp.size(F .. '/d/b.txt', 3)), 'integer', 'size type')
two('size none', nil, 'No such file `' .. F .. '/none`.', ftp.size(F .. '/none')) two('size dir', nil, 'No such file `' .. F .. '/d/`.', ftp.size(F .. '/d/')) two('size refused', nil, "Couldn't connect to server", ftp.size('ftp://127.0.0.1:1/a'))
two('rmf', true, nil, ftp.rmf(F .. '/rmf_one.txt')) two('rmf again', false, 'No such file `' .. F .. '/rmf_one.txt`.', ftp.rmf(F .. '/rmf_one.txt')) two('rmf timeout', true, nil, ftp.rmf(F .. '/rmf_two.txt', 5))
eq((ftp.rmf(F .. '/d')), false, 'a folder is not deleted') eq((ftp.rmf(F .. '/')), false, 'nor the root') assert(ftp.list(F .. '/d/'):find('b.txt', 1, true))
for _, n in ipairs { 'list', 'size', 'rmf' } do local ok, e = pcall(ftp[n]) eq(ok, false, n) assert(e:find('bad argument #1 to ', 1, true) and e:find('(string expected, got no value)', 1, true), e) end
local p = os.getenv('FTP_TMP') .. '/dl' local ok, i = ftp.download(F .. '/a.txt', p) eq(ok, true, 'download') eq(i.resource_size .. ' ' .. i.size_download .. ' ' .. i.start_pos, '5 5 0', 'info') eq(file.reads(p), 'hello', 'data')
two('download none', false, 'No such file `' .. F .. '/none`.', ftp.download(F .. '/none', p)) two('download refused', false, "Couldn't connect to server", ftp.download('ftp://127.0.0.1:1/a', p))
sys.log('FTP OK')

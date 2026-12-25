-- require('no_os_execute'): what module 0.4.3 of 1.3.8 answered and left on the disk of the phone on 25 Dec 2026, in a folder of its own. Not called there: respring.
local function eq(a, b, w) if a ~= b or math.type(a) ~= math.type(b) then error((w and w .. ': ' or '') .. 'got ' .. tostring(a) .. ', want ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return tostring(e) end
local function put(p, x) local f = assert(io.open(p, 'wb')) f:write(x) f:close() end local function got(p) local f = io.open(p, 'rb') if not f then return nil end local x = f:read('a') f:close() return x end
local function count(...) return select('#', ...) end
local function said(t, w) eq(type(t), 'table', w) return table.concat(t, ' | ') end
local function tree(p, out, pre) out, pre = out or {}, pre or '' local names = {} if pcall(function() for n in lfs.dir(p) do if n ~= '.' and n ~= '..' then names[#names + 1] = n end end end) then table.sort(names) for _, n in ipairs(names) do out[#out + 1] = pre .. n if lfs.symlinkattributes(p .. '/' .. n, 'mode') == 'directory' then tree(p .. '/' .. n, out, pre .. n .. '/') end end end return table.concat(out, ' ') end
local M = require 'no_os_execute' local R = file.currentdir() .. '/observed-noexec' local function at(p, k) return lfs.symlinkattributes(R .. '/' .. p, k) end
eq(M._VERSION, '0.4.3') eq(require 'no_os_execute', M) eq(getmetatable(M), nil)
do local n = 0 for k, v in pairs(M) do n = n + 1 end eq(n, 12) for k in ('clear_dirs cp_r killall lchmod_r lchown_r lchownmod_r mkdir_p respring rm_rf run_cmd system'):gmatch('%S+') do eq(type(M[k]), 'function', k) end end

-- mkdir_p: any number of folders, never an answer, no complaint about what cannot be made
eq(count(M.mkdir_p(R .. '/a/i', R .. '/b/i', R .. '/emptyd')), 0) eq(at('a/i', 'mode'), 'directory') eq(at('b/i', 'mode'), 'directory') eq(at('emptyd', 'mode'), 'directory')
eq(count(M.mkdir_p()), 0) eq(count(M.mkdir_p(R .. '/a/i')), 0) eq(count(M.mkdir_p('')), 0)
put(R .. '/a/same', 'A') put(R .. '/b/same', 'B') put(R .. '/b/onlyB', 'b') put(R .. '/a/i/onlyA', 'a') put(R .. '/a/.hidden', 'h') lfs.link('same', R .. '/a/ln', true) lfs.link(R .. '/nowhere', R .. '/a/broken', true)
eq(count(M.mkdir_p(R .. '/a/same/x')), 0) eq(at('a/same', 'mode'), 'file') eq(count(M.mkdir_p(5)), 0) os.remove('5')
eq(err(M.mkdir_p, {}), "bad argument #1 to '?' (string expected, got table)")

-- cp_r(from, to): a list of complaints, empty when all went well. Rights and dates are not carried over; links inside stay links, a link given by name is followed.
sys.chmod(R .. '/a/same', 384) lfs.touch(R .. '/a/same', 1000000000, 1100000000)
eq(said(M.cp_r(R .. '/a', R .. '/n')), '') eq(tree(R .. '/n'), '.hidden broken i i/onlyA ln same') eq(at('n/ln', 'target'), 'same') eq(at('n/broken', 'target'), R .. '/nowhere') eq(got(R .. '/n/i/onlyA'), 'a')
assert(at('n/same', 'permissions') ~= 'rw-------') assert(at('n/same', 'modification') ~= 1100000000)
eq(said(M.cp_r(R .. '/a', R .. '/b')), '') eq(tree(R .. '/b'), 'a a/.hidden a/broken a/i a/i/onlyA a/ln a/same i onlyB same') eq(got(R .. '/b/same'), 'B')             -- an existing folder receives it under its own name
eq(said(M.cp_r(R .. '/a', R .. '/b')), '') put(R .. '/b/a/same', 'changed') put(R .. '/b/a/extra', 'x')
eq(said(M.cp_r(R .. '/a', R .. '/b')), '') eq(tree(R .. '/b'), 'a a/.hidden a/broken a/extra a/i a/i/onlyA a/ln a/same i onlyB same') eq(got(R .. '/b/a/same'), 'A') eq(got(R .. '/b/a/extra'), 'x')   -- merged: files replaced, others kept
eq(said(M.cp_r(R .. '/a/same', R .. '/f1')), '') eq(got(R .. '/f1'), 'A')
put(R .. '/f2', 'old') sys.chmod(R .. '/f2', 416) eq(said(M.cp_r(R .. '/a/same', R .. '/f2')), '') eq(got(R .. '/f2'), 'A') eq(at('f2', 'permissions'), 'rw-r-----')       -- a file that is there keeps its rights
eq(said(M.cp_r(R .. '/a/same', R .. '/emptyd')), '') eq(tree(R .. '/emptyd'), 'same')
eq(said(M.cp_r(R .. '/a', R .. '/f1')), ('cannot overwrite non-directory "%s" with directory "%s"'):format(sys.realpath(R .. '/f1'), sys.realpath(R .. '/a'))) eq(at('f1', 'mode'), 'file')
eq(said(M.cp_r(R .. '/a', R .. '/no/such/place')), ('cannot create directory "%s": No such file or directory'):format(R .. '/no/such/place')) eq(at('no', 'mode'), nil)
eq(said(M.cp_r(R .. '/a/ln', R .. '/ln2')), '') eq(at('ln2', 'mode'), 'file') eq(got(R .. '/ln2'), 'A')
eq(said(M.cp_r(R .. '/a', R .. '/a')), R .. '/a == ' .. R .. '/a') eq(tree(R .. '/a'), '.hidden broken i i/onlyA ln same')
eq(said(M.cp_r(R .. '/a/', R .. '/slash')), '') eq(tree(R .. '/slash'), '.hidden broken i i/onlyA ln same')
eq(said(M.cp_r(R .. '/nope', R .. '/copy2')), ('No such file or directory "%s"'):format(R .. '/nope')) eq(at('copy2', 'mode'), nil)
eq(said(M.cp_r('', R .. '/e1')), 'No such file or directory ""') eq(said(M.cp_r(5, R .. '/e2')), 'No such file or directory "5"')
eq(said(M.cp_r(R .. '/a/same', R .. '/x1', R .. '/x2')), '') eq(got(R .. '/x1'), 'A') eq(at('x2', 'mode'), nil)                                               -- what follows the second name is not read
eq(err(M.cp_r), "bad argument #1 to '?' (string expected, got no value)") eq(err(M.cp_r, R .. '/a'), "bad argument #2 to '?' (string expected, got no value)")
-- ours only: a folder copied into itself arrives once (the original nested it until the path was too long)
eq(said(M.cp_r(R .. '/emptyd', R .. '/emptyd/in')), '') eq(tree(R .. '/emptyd'), 'in in/same same')

-- clear_dirs: empties every folder named, hidden items too; the folder stays; a link to a folder empties that folder
put(R .. '/b/.dot', 'd') eq(said(M.clear_dirs(R .. '/b')), '') eq(tree(R .. '/b'), '') eq(at('b', 'mode'), 'directory')
lfs.link(R .. '/n', R .. '/lnd', true) eq(said(M.clear_dirs(R .. '/lnd')), '') eq(tree(R .. '/n'), '') eq(at('lnd', 'mode'), 'link')
eq(said(M.clear_dirs()), '') eq(said(M.clear_dirs(5)), 'not a directory "5"')
eq(said(M.clear_dirs(R .. '/slash', R .. '/nope')), ('not a directory "%s"'):format(R .. '/nope')) eq(tree(R .. '/slash'), '')
eq(said(M.clear_dirs(R .. '/a/same')), ('not a directory "%s"'):format(R .. '/a/same')) eq(got(R .. '/a/same'), 'A')

-- rm_rf: every name given; a link goes, not what it points to
eq(said(M.rm_rf(R .. '/lnd')), '') eq(at('lnd', 'mode'), nil) eq(at('n', 'mode'), 'directory')
eq(said(M.rm_rf(R .. '/f1')), '') eq(at('f1', 'mode'), nil)
eq(said(M.rm_rf(R .. '/f2', R .. '/nope', R .. '/emptyd')), ('%s: No such file or directory "%s"'):format(R .. '/nope', R .. '/nope')) eq(at('f2', 'mode'), nil) eq(at('emptyd', 'mode'), nil)
eq(said(M.rm_rf()), '') eq(err(M.rm_rf, 5), "bad argument #1 to '?' (path too short)") eq(err(M.rm_rf, {}), "bad argument #1 to '?' (string expected, got table)")

-- rights and owner: the functions of `sys` with their complaints, but no answer
eq(count(M.lchmod_r(R .. '/a', 700)), 0) eq(at('a', 'permissions'), 'rwx------') eq(at('a/i', 'permissions'), 'rwx------') eq(at('a/same', 'permissions'), 'rwx------')
eq(count(M.lchmod_r(R .. '/a', '755')), 0) eq(at('a/same', 'permissions'), 'rwxr-xr-x') eq(count(M.lchmod_r(R .. '/a', 1755)), 0) eq(count(M.lchmod_r(R .. '/a', 755.0)), 0) eq(at('a', 'permissions'):sub(1, 8), 'rwxr-xr-')
eq(count(M.lchmod_r(R .. '/nope', 700)), 0)
eq(err(M.lchmod_r, R .. '/a', 448), "bad argument #2 to '?' (mode value range 0000 ~ 7777, field range 0 ~ 7, got 0448)") eq(err(M.lchmod_r, R .. '/a', 'rwx'), "bad argument #2 to '?' (integer expected, got string)")
eq(err(M.lchmod_r, R .. '/a', -1), "bad argument #2 to '?' (mode value range 0000 ~ 7777, got -1)") eq(err(M.lchmod_r, R .. '/a', 77777), "bad argument #2 to '?' (mode value range 0000 ~ 7777, got 77777)")
eq(err(M.lchmod_r), "bad argument #1 to '?' (string expected, got no value)") eq(err(M.lchmod_r, R .. '/a'), "bad argument #2 to '?' (integer expected, got no value)") eq(err(M.lchmod_r, R .. '/a', 755.5), "bad argument #2 to '?' (integer expected, got float)") eq(err(M.lchmod_r, {}, 755), "bad argument #1 to '?' (string expected, got table)") eq(count(M.lchmod_r(5, 755)), 0)
-- `sys.lchmod_r` itself takes the number as it is, or octal digits as text
eq(sys.lchmod_r(R .. '/a', 448), 0) eq(at('a/same', 'permissions'), 'rwx------') eq(sys.lchmod_r(R .. '/a', '755'), 0) eq(at('a/same', 'permissions'), 'rwxr-xr-x')
do local uid, gid = at('a', 'uid'), at('a', 'gid')
  eq(count(M.lchown_r(R .. '/a', uid, gid)), 0) eq(count(M.lchown_r(R .. '/a', tostring(uid), tostring(gid))), 0) eq(count(M.lchown_r(R .. '/nope', uid, gid)), 0) eq(at('a/same', 'uid'), uid)
  eq(err(M.lchown_r), "bad argument #1 to '?' (string expected, got no value)") eq(err(M.lchown_r, R .. '/a', uid), "bad argument #3 to '?' (integer expected, got no value)") eq(err(M.lchown_r, R .. '/a', 'mobile', 'mobile'), "bad argument #2 to '?' (integer expected, got string)")
  eq(count(M.lchownmod_r(R .. '/a', uid, gid, 750)), 0) eq(at('a/i', 'permissions'), 'rwxr-x---')
  eq(err(M.lchownmod_r, R .. '/a', uid, gid), "bad argument #4 to '?' (integer expected, got no value)") eq(err(M.lchownmod_r, R .. '/a', uid, gid, 493), "bad argument #4 to '?' (mode value range 0000 ~ 7777, field range 0 ~ 7, got 0493)") eq(err(M.lchownmod_r), "bad argument #1 to '?' (string expected, got no value)")
end

-- programs: spawn.run and spawn.system (the test program without the ffi part has no `spawn`: tests/ffi/blocks.lua runs these there)
if pcall(require, 'spawn') then local function three(...) eq(count(...), 3) local a, b, c = ... return tostring(a) .. ' ' .. tostring(b) .. ' ' .. tostring(c) end
  local yes = lfs.attributes('/bin/true') and '/bin/true' or lfs.attributes('/usr/bin/true') and '/usr/bin/true'
  if yes then eq(three(M.run_cmd(yes)), 'true exit 0') eq(three(M.run_cmd(yes:gsub('true$', 'false'), 'x')), 'nil exit 1') end
  eq(three(M.run_cmd(R .. '/no-such-program')), 'nil No such file or directory 2')
  if lfs.attributes('/bin/sh') then eq(three(M.system('exit 3')), 'nil exit 3') eq(three(M.system('true')), 'true exit 0') else eq(three(M.system('true')), 'nil No such file or directory 2') end
end
eq(count(M.killall(0, 'observed-noexec-no-such-process')), 0) eq(count(M.killall(0)), 0)
eq(err(M.killall), "bad argument #1 to '?' (integer expected, got no value)") eq(err(M.killall, 'x'), "bad argument #1 to '?' (integer expected, got string)")
eq(said(M.rm_rf(R)), '') eq(lfs.attributes(R), nil) eq(said(M.rm_rf(R)), ('%s: No such file or directory "%s"'):format(R, R))
-- dm: the version the original's module names
eq(require('dm')._VERSION, '0.1.2')

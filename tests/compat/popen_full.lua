-- A full disk (here: a limit for the size of files) is an error of io.popen, never a shortened output that looks whole.
os.setenv('MOC_NO_SHELL', '1')                                      -- the built-in shell, as on a phone without /bin/sh
local R = require 'posix.sys.resource'
local S = require 'posix.signal'
S.signal(25, S.SIG_IGN)                                             -- SIGXFSZ (25 on Linux and Darwin): the write gives EFBIG instead
local before = R.getrlimit(R.RLIMIT_FSIZE)
assert(io.popen('echo whole'):read('a') == 'whole\n')
assert(R.setrlimit(R.RLIMIT_FSIZE, {rlim_cur = 1024, rlim_max = before.rlim_max}) == 0)
local ok, why = pcall(function()
    local f, err = io.popen('seq 1 5000')
    if f then local s = f:read('a') f:close() return #s end
    return err
end)
R.setrlimit(R.RLIMIT_FSIZE, before)
assert(ok, why)
assert(type(why) == 'string' and why:lower():find('file too large', 1, true), tostring(why))
assert(io.popen('echo again'):read('a') == 'again\n')

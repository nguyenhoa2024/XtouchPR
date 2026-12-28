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
-- dpopen of the built-in shell: once the text for the command or its output could not be stored, every later read, wclose and close says so; the command runs once at most and close still closes the file.
local function limited(fn) assert(R.setrlimit(R.RLIMIT_FSIZE, {rlim_cur = 1024, rlim_max = before.rlim_max}) == 0) local r = table.pack(pcall(fn)) R.setrlimit(R.RLIMIT_FSIZE, before) return r end
local function failed(what, words, fn) local ok, e = pcall(fn) assert(not ok and tostring(e):find(words, 1, true) and tostring(e):lower():find('file too large', 1, true), what .. ': ' .. tostring(ok) .. ' ' .. tostring(e)) end
local function runs() local f = io.open('duo_runs') if not f then return 0 end local s = f:read('a') f:close() return #s // 2 end
local ways = { read = function(p) return p:read('a') end, wclose = function(p) return p:wclose() end, close = function(p) return p:close() end }
for first, go in pairs(ways) do
    for _, case in ipairs { { 'input', 'echo x >> duo_runs; cat', ('i'):rep(2000), 0 }, { 'output', 'echo x >> duo_runs; seq 1 5000', '', 1 } } do
        local kind, cmd, input, ran = table.unpack(case) local what = kind .. ' lost, first ' .. first os.remove('duo_runs')
        local p = assert(dpopen.open(cmd)) if p:getpid() ~= 0 then break end                              -- a real shell: nothing of this applies
        if #input > 0 then assert(p:write(input)) end
        local r = limited(function() return go(p) end) failed(what, kind .. ' of the command', function() if not r[1] then error(r[2], 0) end return table.unpack(r, 2) end)
        if first ~= 'close' then for _ = 1, 2 do for _, k in ipairs { 'read', 'wclose' } do failed(what .. ', then ' .. k, kind .. ' of the command', function() return ways[k](p) end) end end
            failed(what .. ', then close', kind .. ' of the command', function() return p:close() end) end
        assert(io.type(p) == 'closed file', what .. ': still open') assert(runs() == ran, what .. ': ran ' .. runs() .. ' times')
    end
end
os.remove('duo_runs')
do local p = dpopen.open('cat; exit 3') p:write('abc') assert(p:read('a') == 'abc') local a, b, c = p:close() assert(a == nil and b == 'exit' and c == 3, tostring(c)) end

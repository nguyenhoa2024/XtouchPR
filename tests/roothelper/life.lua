-- The helper as a script sees it: its state, its death in the middle of a script, children of the script next to it.
local ROOT, APART = os.getenv('ROOT_TEST'), os.getenv('ROOT_APART') == '1' local posix, psig, pw = require 'posix', require 'posix.signal', require 'posix.sys.wait'
local function eq(a, b, m) if a ~= b then error((m or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local s = root_state() eq(type(s.pid), 'number') assert(s.pid > 0 and s.who:find('pid ' .. s.pid, 1, true)) eq(s.uid, sys.geteuid()) eq(s.errno, 0) eq(s.step, '') assert(s.starts >= 1 and s.calls >= 1)
-- waiting for "any child" is about the script's children: none is left, the helper does not count
local pid, e, n = pw.wait(-1) eq(pid, nil) eq(n, 10, e) local mine = posix.fork() if mine == 0 then posix._exit(7) end local got, how, code = pw.wait(-1) eq(got, mine) eq(how, 'exited') eq(code, 7) eq(root_state().pid, s.pid)
local d = ROOT .. '/life' assert(file.mkdir_p(d)) assert(file.writes(d .. '/f', 'text')) if APART then assert(sys.lchmod(d, 0)) end
for i = 1, 6 do eq(psig.kill(root_state().pid, 9), 0) eq(file.reads(d .. '/f'), 'text', 'after death ' .. i) eq(file.writes(d .. '/g' .. i, 'x'), true) eq(file.size(d .. '/g' .. i), 1) end
if APART then assert(root_state().starts >= s.starts + 6) end
-- signals: a script cannot hurt the app by its own number, and what it has started it can end
eq(psig.kill(sys.getpid(), 0), 0) local p = assert(start_daemon({ 'sleep', '30' })) eq(psig.kill(p, 15), 0) local _, w = pw.wait(p) eq(w, 'killed') local ok, why = psig.kill(p, 15) eq(ok, nil) assert(why:find('No such process'), why)
-- several levels, copies out and in, rename, list, then exactly these
assert(file.mkdir_p(d .. '/1/2/3')) assert(file.writes(d .. '/1/2/3/t', 'a')) assert(file.appends(d .. '/1/2/3/t', 'b')) assert(file.copy(d .. '/1/2/3/t', ROOT .. '/out')) eq(file.reads(ROOT .. '/out'), 'ab') assert(file.copy(ROOT .. '/out', d .. '/1/2/back')) assert(os.rename(d .. '/1/2/back', d .. '/1/2/there')) eq(#file.list(d .. '/1/2'), 2) eq(file.exists(d .. '/1/2/3/none'), false) eq(sys.realpath(d .. '/1/../1/2/there'), sys.realpath(ROOT) .. '/life/1/2/there')
assert(file.remove(d .. '/1/2/3/t')) assert(file.remove(d .. '/1/2/3')) assert(file.remove(d .. '/1/2/there')) assert(file.remove(ROOT .. '/out')) if APART then assert(sys.lchmod(d, 448)) end assert(sys.rm_rf(d)) eq(file.exists(d), false)
sys.log('ROOT SCRIPT OK')

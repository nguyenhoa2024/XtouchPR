-- JavaScript (require 'jscore') reaches the original's home folder like every other API: fs, process.chdir, dofile and child modules through Lua/mocpath.h.
local ok, jsc = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(jsc)) return end local c = jsc.context()
local H, O = XXT_HOME_PATH, '/var/mobile/Media/1ferver' assert(H ~= O)
local function js(code) local v, e = c:eval(code) if v == nil then error(tostring(e) .. '\n' .. code, 2) end return tostring(v:to_string()) end
local function eq(a, b) if tostring(a) ~= tostring(b) then error(tostring(a) .. ' ~= ' .. tostring(b), 2) end end
js("var fs = require('fs'), O = '" .. O .. "/res/jp', H = '" .. H .. "/res/jp'; 1")
js "fs.mkdirSync(O, { recursive: true }); fs.writeFileSync(O + '/a.txt', 'one'); 1" eq(file.reads(H .. '/res/jp/a.txt'), 'one')
for _, r in ipairs { 'O', 'H', "'/private' + O", "'/var/jb' + O" } do eq(js("fs.readFileSync(" .. r .. " + '/a.txt', 'utf8')"), 'one') end
eq(js "fs.existsSync(O + '/a.txt') && fs.statSync(O + '/a.txt').size", 3) eq(js "fs.readdirSync(O).join()", 'a.txt')
js "fs.copyFileSync(O + '/a.txt', O + '/b.txt'); fs.renameSync(O + '/b.txt', O + '/c.txt'); fs.utimesSync(O + '/c.txt', 1000, 2000); fs.truncateSync(O + '/c.txt', 2); fs.chmodSync(O + '/c.txt', 384); 1"
eq(file.reads(H .. '/res/jp/c.txt'), 'on') eq(file.attrs(H .. '/res/jp/c.txt', 'permissions'), 'rw-------')
js "fs.utimesSync(O + '/c.txt', 1000, 2000.5); fs.symlinkSync(O + '/a.txt', O + '/l'); 1" eq(js "fs.statSync(O + '/c.txt').mtimeMs", 2000500) eq(js "fs.realpathSync(O + '/a.txt') === fs.realpathSync(H + '/a.txt')", true)
file.writes(H .. '/res/jp/m.js', 'module.exports = 42') file.writes(H .. '/res/jp/d.js', 'globalThis.jp = 6 * 7') eq(js "require(O + '/m.js')", 42) assert(c:dofile(O .. '/res/jp/d.js')) eq(js 'jp', 42)
-- a folder is not an empty script
local v, e = c:dofile(H .. '/res/jp') assert(v == nil and tostring(e):find('Cannot find module', 1, true), tostring(e))
eq(js "try { fs.readFileSync(O + '/none'); 'read' } catch (x) { x.code }", 'ENOENT')
js "fs.rmSync(O, { recursive: true }); 1" eq(file.exists(H .. '/res/jp'), false)

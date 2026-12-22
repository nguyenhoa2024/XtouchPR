-- Hard-coded paths of the original app in the bundled libraries (the rest: tests/handbook/origpath.lua).
local H, O = XXT_HOME_PATH, '/var/mobile/Media/1ferver' assert(H ~= O)
local sqlite3 = require('sqlite3') local db = assert(sqlite3.open(O .. '/res/orig.db')) assert(db:exec('CREATE TABLE t(a)') == sqlite3.OK) db:close() assert(file.size(H .. '/res/orig.db') > 0)
-- FTP opens the local file before it connects: with a closed port only the missing file is a file error
local function unreadable(p) local ok, e = ftp.upload(p, 'ftp://127.0.0.1:1/x') assert(not ok and type(e) == 'string') return e:find('không đọc được tệp', 1, true) ~= nil end
assert(not unreadable(O .. '/res/orig.db')) assert(not unreadable(H .. '/res/orig.db')) assert(unreadable(O .. '/res/none.db'))
assert(file.remove(O .. '/res/orig.db')) assert(not file.exists(H .. '/res/orig.db'))

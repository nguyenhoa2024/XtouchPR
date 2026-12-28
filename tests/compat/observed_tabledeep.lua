-- table_deep.dump_t: what 1.3.8-20261225 answered on 28 Dec 2026 to values that are no table (asked through pcall; the place in front of the message is not compared). For tables it writes the text of table.deep_dump.
local D = require('table_deep').dump_t
local function no(want, ...) local ok, e = pcall(D, ...) e = tostring(e):gsub('^[^ ]+:%d+: ', '') assert(not ok and e == want, tostring(ok) .. ' ' .. e) end
no("bad argument #1 to 'for iterator' (table expected, got number)", 5)
no('table index is nil') no('table index is nil', nil)
assert(D({ 7 }):match '^{ %-%- table: 0x%x+\n\t%[1%] = 7,\n}\n$', D({ 7 }))

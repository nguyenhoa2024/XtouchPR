local iconv = require('iconv')
assert(iconv == require('iconv') and iconv.VERSION:find('^iconv') and iconv.ERROR_INVALID == 2 and iconv.ERROR_INCOMPLETE == 3)
local a, e = iconv.new('utf-8', 'khong-co-bang-ma') assert(a == nil and e == nil)
local cd = assert(iconv.open('utf-8', 'utf-16le'))
local s, why = cd:iconv('a\0b') assert(s == 'a' and why == iconv.ERROR_INCOMPLETE)
cd = iconv.new('gbk', 'utf-8') s, why = cd:iconv('中') assert(s == '\xD6\xD0' and why == nil)
cd = iconv.new('utf-8', 'gbk') s, why = cd:iconv('ab\xff\xff') assert(s == 'ab' and why == iconv.ERROR_INVALID)
-- dài hơn bộ đệm trong (256 byte) nhiều lần, hai chiều
local long = ('Tiếng Việt 中文 ắ'):rep(5000)
local up, down = iconv.new('utf-16be', 'utf-8'), iconv.new('utf-8', 'utf-16be')
assert(down:iconv((up:iconv(long))) == long)
-- đóng hai lần không hỏng; dùng sau khi đóng -> ERROR_FINALIZED
local close = getmetatable(cd).__gc
assert(close(cd) == true and close(cd) == nil) s, why = cd:iconv('x') assert(s == '' and why == iconv.ERROR_FINALIZED)
assert(not pcall(iconv.iconv, io.stdout, 'x') and not pcall(iconv.new))
for i = 1, 3000 do iconv.new('utf-8', 'gbk') end collectgarbage()
do -- one result when it works, one nil when there is no such name (original, 2026-12-26)
  local I = require('iconv') local c = I.new('UTF-8', 'ISO-8859-1') assert(select('#', c:iconv('a\233')) == 1 and c:iconv('a\233') == 'a\195\169') assert(select('#', I.new('no-such', 'UTF-8')) == 1)
end

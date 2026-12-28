-- image.cv.stitch_long: the argument errors 1.3.8-20261225 gave on 28 Dec 2026. How it joins pictures differs (docs/api/notes.tsv): pages of 110 and 130 rows that share 40 gave 190 rows there and give the right 200 here.
local cv = require 'image.cv' local P = "bad argument #1 to 'image.cv.stitch_long' ("
local function no(want, ...) local ok, e = pcall(cv.stitch_long, ...) e = tostring(e):gsub('^[^ ]+:%d+: ', '') assert(not ok and e == P .. want .. ')', tostring(ok) .. ' ' .. e) end
no('table expected, got no value') no('table expected, got nil', nil) no('table expected, got number', 5) no('table expected, got string', 'x') no('images table is empty', {}) no('images must be an array of valid image_object', { 5 })
local one = cv.stitch_long { image.new(60, 200) } assert(one:width() == 60 and one:height() == 200)

local u = require 'unix'
for _, n in ipairs { '0', '3', 3.0, 3 } do
  assert(#u.arc4random_buf(n) == tonumber(n))
end
assert(not pcall(u.arc4random_buf, 1.5))

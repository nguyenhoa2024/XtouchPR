-- What the original (1.3.8, iPhone 6s, iOS 15.8.8) answered to these scripts on 24 Dec 2026: modules and functions that had not been compared before. Each part is a script and its answers, "name <tab> results".
-- Answers left out: those that depend on the device, the time or the jailbreak, and those that differ on purpose (docs/COMPAT-STD.md). RSA: std_rsa.lua, which makes its own keys.
local HOME = file.currentdir() .. '/observed-cx/' file.mkdir_p(HOME)
local HEAD = [====[
local function s(v, d) d = d or 0 if type(v) == 'table' then if d > 2 then return '{…}' end local k = {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local o = {} for i, a in ipairs(k) do if i > 14 then o[#o + 1] = '…' break end o[#o + 1] = tostring(a) .. '=' .. s(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif type(v) == 'string' then return ('%q'):format(#v > 90 and v:sub(1, 90) .. '…' .. #v or v):gsub('\\\n', '\\n') elseif type(v) == 'function' or type(v) == 'userdata' or type(v) == 'thread' then return type(v) end return math.type(v) and math.type(v) .. ' ' .. tostring(v) or tostring(v) end
local function t(name, f, ...) local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = (s(r[i]):gsub('0x%x+', '0x')) end print(name, table.concat(o, ' | ')) end
local L = LOG local B = 'com.apple.calculator'
]====]
local wrong, count = {}, 0
local printer = print
local function part(name, script, answers)
  local got, order = {}, {}
  local env = setmetatable({ LOG = HOME, PRINT0 = printer }, { __index = _G, __newindex = _G })
  env.print = function(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]):gsub(HOME:gsub('%p', '%%%0'), '/var/mobile/Media/1ferver/log/') end order[#order + 1] = table.concat(t, '\t') got[order[#order]] = true end
  local f = assert(load('\n' .. HEAD .. script, '', 't', env)) local co = pcall(f)
  for line in answers:gmatch('[^\n]+') do count = count + 1 if not got[line] then local key, near = line:match('^[^\t]*'), nil for _, l in ipairs(order) do if l:match('^[^\t]*') == key then near = l end end wrong[#wrong + 1] = name .. '\n  original ' .. line .. '\n  ours     ' .. tostring(near) end end
end

part('argchecker: types and defaults', [====[
local A = require 'argchecker'
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- check_value: a function of a script that checks its argument
local function cv(...) return A.check_value(...) end
local function user1(...) local v = A.check_value(1, 'string', ...) return v end
local function user2(...) local v = A.check_value(2, 'number', ...) return v end
e('cv str ok', function() return user1('x') end) e('cv str num', function() return user1(5) end) e('cv str nil', function() local v = user1(nil) return v end) e('cv str none', function() local v = user1() return v end) e('cv str tab', function() local v = user1({}) return v end)
e('cv num ok', function() return user2(5) end) e('cv num str', function() return user2('5') end) e('cv num bad', function() local v = user2('x') return v end) e('cv extra', function() return A.check_value(1, 'string', 'a', 'b', 'c') end)
for _, k in ipairs { 'string', 'number', 'integer', 'boolean', 'table', 'function', 'userdata', 'nil', 'any', 'opt.string', 'string.number', 'number.string', 'string|number', 'string.table.function', 'float', 'thread', 'zzz', '', 'opt', 'opt.integer', 'integer.string', 'string.nil', 'file', 'array', 'object' } do
  e('cv ' .. k .. ' <- none', function() local v = A.check_value(1, k) return v end)
  for _, v in ipairs { 'x', '12', 7, 7.5, true, {}, print } do e('cv ' .. k .. ' <- ' .. type(v) .. (type(v) ~= 'function' and type(v) ~= 'table' and tostring(v) or ''), function() local r = A.check_value(1, k, v) return r end) end
  e('cv ' .. k .. ' <- nil', function() local v = A.check_value(1, k, nil) return v end)
end
e('cv no args', function() local v = A.check_value() return v end) e('cv one', function() local v = A.check_value(1) return v end) e('cv kind num', function() local v = A.check_value(1, 5, 'x') return v end) e('cv n str', function() local v = A.check_value('two', 'table', 'x') return v end) e('cv n nil', function() local v = A.check_value(nil, 'table', 'x') return v end)
t('cv pcall', A.check_value, 1, 'table', 'x') t('cv pcall ok', A.check_value, 1, 'string', 'x')
-- opt_value
for _, k in ipairs { 'string', 'number', 'integer', 'table', 'opt.string', 'string.number' } do
  e('ov ' .. k .. ' none', function() local v = A.opt_value(1, k, 'dflt') return v end) e('ov ' .. k .. ' nil', function() local v = A.opt_value(1, k, 'dflt', nil) return v end)
  for _, v in ipairs { 'x', '12', 7, 7.5, false, {} } do e('ov ' .. k .. ' ' .. type(v), function() local r = A.opt_value(1, k, 'dflt', v) return r end) end
end
e('ov swapped', function() local v = A.opt_value(1, 'dflt', 'string', 'x') return v end) e('ov swapped n', function() local v = A.opt_value(1, 'dflt', 'string', nil) return v end) e('ov no args', function() local v = A.opt_value() return v end) e('ov nodef', function() return A.opt_value(1, 'string') end)
-- the _ex forms
local X = A.check_value_ex
e('cx a', function() local v = X(1, 'name', 'fn', 'string', {}) return v end) e('cx b', function() local v = X(1, 'string', 'name', 'fn', {}) return v end) e('cx c', function() local v = X('fn', 1, 'name', 'string', {}) return v end) e('cx d', function() local v = X(1, 'string', 'fn', 'name', {}) return v end) e('cx e', function() local v = X('string', 1, 'name', 'fn', {}) return v end)
e('cx f', function() local v = X(1, 'fn', 'string', 'name', {}) return v end) e('cx num level', function() local v = X(1, 'string', 1, 'name', {}) return v end) e('cx level2', function() local v = X(1, 'string', 2, 'name', {}) return v end) e('cx level3', function() local v = X(1, 'string', 'name', 2, {}) return v end) e('cx none', function() local v = X(1, 'string', 'name', 'fn') return v end)
e('cx ok', function() return X(1, 'string', 'name', 'fn', 'v') end) e('cx ok2', function() return X(1, 'name', 'fn', 'string', 'v') end) e('cx no', function() local v = X() return v end)
local O = A.opt_value_ex
e('ox a', function() local v = O(1, 'name', 'fn', 'string', 'dflt', {}) return v end) e('ox b', function() local v = O(1, 'string', 'dflt', 'name', 'fn', {}) return v end) e('ox c', function() local v = O(1, 'string', 'name', 'fn', 'dflt', {}) return v end) e('ox a nil', function() return O(1, 'name', 'fn', 'string', 'dflt', nil) end) e('ox b nil', function() return O(1, 'string', 'dflt', 'name', 'fn', nil) end) e('ox c nil', function() return O(1, 'string', 'name', 'fn', 'dflt', nil) end)
e('ox d', function() local v = O(1, 'string', 1, 'name', 'dflt', {}) return v end) e('ox e', function() local v = O(1, 'string', 'dflt', 1, 'name', {}) return v end) e('ox f', function() local v = O(1, 'string', 'dflt', 'name', 1, {}) return v end) e('ox no', function() local v = O() return v end)
-- bad_arg
local Z = A.bad_arg
local function u(...) Z(...) end
e('ba a', function() u(1, 'name', 'fn', 'string', 'nil', 1) end) e('ba b', function() u(1, 'fn', 'string', 'nil') end) e('ba c', function() u(1, 'string', 'nil') end) e('ba d', function() u(1, 'string') end) e('ba e', function() u(1) end) e('ba f', function() u() end) e('ba g', function() u(1, 'A', 'B', 'C', 'D', 'E') end)
e('ba h', function() u('fn', 1, 'string', 'nil') end) e('ba i', function() u(2, 'A', 'B', 'C', 'D', 1) end) e('ba j', function() u(2, 'A', 'B', 'C', 'D', 2) end) e('ba k', function() u(2, 'A', 'B', 'C', 'D', 3) end) e('ba l', function() u(2, 'A', 'B', 1, 'D', 'E') end) e('ba m', function() u(2, 'A', 1, 'C', 'D', 'E') end) e('ba n', function() u(2, 'A', 'B', 'C', 'D', 0) end)
t('ba pcall', Z, 1, 'A', 'B', 'C', 'D')
e('ba 5', function() u(2, nil, 'B', 'C', 'D') end) e('ba 6', function() u(2, 'A', nil, 'C', 'D') end) e('ba 7', function() u(2, 'A', 'B', nil, 'D') end) e('ba 8', function() u(2, 'A', 'B', 'C', nil) end)
]====], [====[
cv str ok	2	true | "x"
cv str num	2	true | "5"
cv str nil	2	false | "[string \"\"]:11: bad argument #1 to upvalue 'user1' (string expected, got nil)"
cv str none	2	false | "[string \"\"]:11: bad argument #1 to upvalue 'user1' (string expected, got no value)"
cv str tab	2	false | "[string \"\"]:11: bad argument #1 to upvalue 'user1' (string expected, got table)"
cv num ok	2	false | "bad argument #2 to '?' (number expected, got no value)"
cv num str	2	false | "bad argument #2 to '?' (number expected, got no value)"
cv num bad	2	false | "[string \"\"]:12: bad argument #2 to upvalue 'user2' (number expected, got no value)"
cv extra	2	true | "a"
cv string <- none	2	false | "bad argument #1 to '?' (string expected, got no value)"
cv string <- stringx	2	true | "x"
cv string <- string12	2	true | "12"
cv string <- number7	2	true | "7"
cv string <- number7.5	2	true | "7.5"
cv string <- booleantrue	2	false | "bad argument #1 to '?' (string expected, got boolean)"
cv string <- table	2	false | "bad argument #1 to '?' (string expected, got table)"
cv string <- function	2	false | "bad argument #1 to '?' (string expected, got function)"
cv string <- nil	2	false | "bad argument #1 to '?' (string expected, got nil)"
cv number <- none	2	false | "bad argument #1 to '?' (number expected, got no value)"
cv number <- stringx	2	false | "bad argument #1 to '?' (number expected, got string)"
cv number <- string12	2	true | integer 12
cv number <- number7	2	true | integer 7
cv number <- number7.5	2	true | float 7.5
cv number <- booleantrue	2	false | "bad argument #1 to '?' (number expected, got boolean)"
cv number <- table	2	false | "bad argument #1 to '?' (number expected, got table)"
cv number <- function	2	false | "bad argument #1 to '?' (number expected, got function)"
cv number <- nil	2	false | "bad argument #1 to '?' (number expected, got nil)"
cv integer <- none	2	false | "bad argument #1 to '?' (integer expected, got no value)"
cv integer <- stringx	2	false | "bad argument #1 to '?' (integer expected, got string)"
cv integer <- string12	2	true | integer 12
cv integer <- number7	2	true | integer 7
cv integer <- number7.5	2	false | "bad argument #1 to '?' (integer expected, got float)"
cv integer <- booleantrue	2	false | "bad argument #1 to '?' (integer expected, got boolean)"
cv integer <- table	2	false | "bad argument #1 to '?' (integer expected, got table)"
cv integer <- function	2	false | "bad argument #1 to '?' (integer expected, got function)"
cv integer <- nil	2	false | "bad argument #1 to '?' (integer expected, got nil)"
cv boolean <- none	2	false | "bad argument #1 to '?' (boolean expected, got no value)"
cv boolean <- stringx	2	false | "bad argument #1 to '?' (boolean expected, got string)"
cv boolean <- string12	2	false | "bad argument #1 to '?' (boolean expected, got string)"
cv boolean <- number7	2	false | "bad argument #1 to '?' (boolean expected, got integer)"
cv boolean <- number7.5	2	false | "bad argument #1 to '?' (boolean expected, got float)"
cv boolean <- booleantrue	2	true | true
cv boolean <- table	2	false | "bad argument #1 to '?' (boolean expected, got table)"
cv boolean <- function	2	false | "bad argument #1 to '?' (boolean expected, got function)"
cv boolean <- nil	2	false | "bad argument #1 to '?' (boolean expected, got nil)"
cv table <- none	2	false | "bad argument #1 to '?' (table expected, got no value)"
cv table <- stringx	2	false | "bad argument #1 to '?' (table expected, got string)"
cv table <- string12	2	false | "bad argument #1 to '?' (table expected, got string)"
cv table <- number7	2	false | "bad argument #1 to '?' (table expected, got integer)"
cv table <- number7.5	2	false | "bad argument #1 to '?' (table expected, got float)"
cv table <- booleantrue	2	false | "bad argument #1 to '?' (table expected, got boolean)"
cv table <- table	2	true | {}
cv table <- function	2	false | "bad argument #1 to '?' (table expected, got function)"
cv table <- nil	2	false | "bad argument #1 to '?' (table expected, got nil)"
cv function <- none	2	false | "bad argument #1 to '?' (function expected, got no value)"
cv function <- stringx	2	false | "bad argument #1 to '?' (function expected, got string)"
cv function <- string12	2	false | "bad argument #1 to '?' (function expected, got string)"
cv function <- number7	2	false | "bad argument #1 to '?' (function expected, got integer)"
cv function <- number7.5	2	false | "bad argument #1 to '?' (function expected, got float)"
cv function <- booleantrue	2	false | "bad argument #1 to '?' (function expected, got boolean)"
cv function <- table	2	false | "bad argument #1 to '?' (function expected, got table)"
cv function <- function	2	true | function
cv function <- nil	2	false | "bad argument #1 to '?' (function expected, got nil)"
cv userdata <- none	2	false | "bad argument #1 to '?' (userdata expected, got no value)"
cv userdata <- stringx	2	false | "bad argument #1 to '?' (userdata expected, got string)"
cv userdata <- string12	2	false | "bad argument #1 to '?' (userdata expected, got string)"
cv userdata <- number7	2	false | "bad argument #1 to '?' (userdata expected, got integer)"
cv userdata <- number7.5	2	false | "bad argument #1 to '?' (userdata expected, got float)"
cv userdata <- booleantrue	2	false | "bad argument #1 to '?' (userdata expected, got boolean)"
cv userdata <- table	2	false | "bad argument #1 to '?' (userdata expected, got table)"
cv userdata <- function	2	false | "bad argument #1 to '?' (userdata expected, got function)"
cv userdata <- nil	2	false | "bad argument #1 to '?' (userdata expected, got nil)"
cv nil <- none	2	false | "bad argument #1 to '?' (nil expected, got no value)"
cv nil <- stringx	2	false | "bad argument #1 to '?' (nil expected, got string)"
cv nil <- string12	2	false | "bad argument #1 to '?' (nil expected, got string)"
cv nil <- number7	2	false | "bad argument #1 to '?' (nil expected, got integer)"
cv nil <- number7.5	2	false | "bad argument #1 to '?' (nil expected, got float)"
cv nil <- booleantrue	2	false | "bad argument #1 to '?' (nil expected, got boolean)"
cv nil <- table	2	false | "bad argument #1 to '?' (nil expected, got table)"
cv nil <- function	2	false | "bad argument #1 to '?' (nil expected, got function)"
cv nil <- nil	2	true | nil
cv any <- none	2	false | "bad argument #1 to '?' (any expected, got no value)"
cv any <- stringx	2	false | "bad argument #1 to '?' (any expected, got string)"
cv any <- string12	2	false | "bad argument #1 to '?' (any expected, got string)"
cv any <- number7	2	false | "bad argument #1 to '?' (any expected, got integer)"
cv any <- number7.5	2	false | "bad argument #1 to '?' (any expected, got float)"
cv any <- booleantrue	2	false | "bad argument #1 to '?' (any expected, got boolean)"
cv any <- table	2	false | "bad argument #1 to '?' (any expected, got table)"
cv any <- function	2	false | "bad argument #1 to '?' (any expected, got function)"
cv any <- nil	2	false | "bad argument #1 to '?' (any expected, got nil)"
cv opt.string <- none	2	false | "bad argument #1 to '?' (opt.string expected, got no value)"
cv opt.string <- stringx	2	true | "x"
cv opt.string <- string12	2	true | "12"
cv opt.string <- number7	2	true | "7"
cv opt.string <- number7.5	2	true | "7.5"
cv opt.string <- booleantrue	2	false | "bad argument #1 to '?' (opt.string expected, got boolean)"
cv opt.string <- table	2	false | "bad argument #1 to '?' (opt.string expected, got table)"
cv opt.string <- function	2	false | "bad argument #1 to '?' (opt.string expected, got function)"
cv opt.string <- nil	2	false | "bad argument #1 to '?' (opt.string expected, got nil)"
cv string.number <- none	2	false | "bad argument #1 to '?' (string.number expected, got no value)"
cv string.number <- stringx	2	true | "x"
cv string.number <- string12	2	true | "12"
cv string.number <- number7	2	true | integer 7
cv string.number <- number7.5	2	true | float 7.5
cv string.number <- booleantrue	2	false | "bad argument #1 to '?' (string.number expected, got boolean)"
cv string.number <- table	2	false | "bad argument #1 to '?' (string.number expected, got table)"
cv string.number <- function	2	false | "bad argument #1 to '?' (string.number expected, got function)"
cv string.number <- nil	2	false | "bad argument #1 to '?' (string.number expected, got nil)"
cv number.string <- none	2	false | "bad argument #1 to '?' (number.string expected, got no value)"
cv number.string <- stringx	2	true | "x"
cv number.string <- string12	2	true | "12"
cv number.string <- number7	2	true | integer 7
cv number.string <- number7.5	2	true | float 7.5
cv number.string <- booleantrue	2	false | "bad argument #1 to '?' (number.string expected, got boolean)"
cv number.string <- table	2	false | "bad argument #1 to '?' (number.string expected, got table)"
cv number.string <- function	2	false | "bad argument #1 to '?' (number.string expected, got function)"
cv number.string <- nil	2	false | "bad argument #1 to '?' (number.string expected, got nil)"
cv string|number <- none	2	false | "bad argument #1 to '?' (string|number expected, got no value)"
cv string|number <- stringx	2	true | "x"
cv string|number <- string12	2	true | "12"
cv string|number <- number7	2	true | integer 7
cv string|number <- number7.5	2	true | float 7.5
cv string|number <- booleantrue	2	false | "bad argument #1 to '?' (string|number expected, got boolean)"
cv string|number <- table	2	false | "bad argument #1 to '?' (string|number expected, got table)"
cv string|number <- function	2	false | "bad argument #1 to '?' (string|number expected, got function)"
cv string|number <- nil	2	false | "bad argument #1 to '?' (string|number expected, got nil)"
cv string.table.function <- none	2	false | "bad argument #1 to '?' (string.table.function expected, got no value)"
cv string.table.function <- stringx	2	true | "x"
cv string.table.function <- string12	2	true | "12"
cv string.table.function <- number7	2	true | "7"
cv string.table.function <- number7.5	2	true | "7.5"
cv string.table.function <- booleantrue	2	false | "bad argument #1 to '?' (string.table.function expected, got boolean)"
cv string.table.function <- table	2	true | {}
cv string.table.function <- function	2	true | function
cv string.table.function <- nil	2	false | "bad argument #1 to '?' (string.table.function expected, got nil)"
cv float <- none	2	false | "bad argument #1 to '?' (float expected, got no value)"
cv float <- stringx	2	false | "bad argument #1 to '?' (float expected, got string)"
cv float <- string12	2	false | "bad argument #1 to '?' (float expected, got string)"
cv float <- number7	2	false | "bad argument #1 to '?' (float expected, got integer)"
cv float <- number7.5	2	false | "bad argument #1 to '?' (float expected, got float)"
cv float <- booleantrue	2	false | "bad argument #1 to '?' (float expected, got boolean)"
cv float <- table	2	false | "bad argument #1 to '?' (float expected, got table)"
cv float <- function	2	false | "bad argument #1 to '?' (float expected, got function)"
cv float <- nil	2	false | "bad argument #1 to '?' (float expected, got nil)"
cv thread <- none	2	false | "bad argument #1 to '?' (thread expected, got no value)"
cv thread <- stringx	2	false | "bad argument #1 to '?' (thread expected, got string)"
cv thread <- string12	2	false | "bad argument #1 to '?' (thread expected, got string)"
cv thread <- number7	2	false | "bad argument #1 to '?' (thread expected, got integer)"
cv thread <- number7.5	2	false | "bad argument #1 to '?' (thread expected, got float)"
cv thread <- booleantrue	2	false | "bad argument #1 to '?' (thread expected, got boolean)"
cv thread <- table	2	false | "bad argument #1 to '?' (thread expected, got table)"
cv thread <- function	2	false | "bad argument #1 to '?' (thread expected, got function)"
cv thread <- nil	2	false | "bad argument #1 to '?' (thread expected, got nil)"
cv zzz <- none	2	false | "bad argument #1 to '?' (zzz expected, got no value)"
cv zzz <- stringx	2	false | "bad argument #1 to '?' (zzz expected, got string)"
cv zzz <- string12	2	false | "bad argument #1 to '?' (zzz expected, got string)"
cv zzz <- number7	2	false | "bad argument #1 to '?' (zzz expected, got integer)"
cv zzz <- number7.5	2	false | "bad argument #1 to '?' (zzz expected, got float)"
cv zzz <- booleantrue	2	false | "bad argument #1 to '?' (zzz expected, got boolean)"
cv zzz <- table	2	false | "bad argument #1 to '?' (zzz expected, got table)"
cv zzz <- function	2	false | "bad argument #1 to '?' (zzz expected, got function)"
cv zzz <- nil	2	false | "bad argument #1 to '?' (zzz expected, got nil)"
cv  <- none	2	false | "bad argument #1 to '?' ( expected, got no value)"
cv  <- stringx	2	false | "bad argument #1 to '?' ( expected, got string)"
cv  <- string12	2	false | "bad argument #1 to '?' ( expected, got string)"
cv  <- number7	2	false | "bad argument #1 to '?' ( expected, got integer)"
cv  <- number7.5	2	false | "bad argument #1 to '?' ( expected, got float)"
cv  <- booleantrue	2	false | "bad argument #1 to '?' ( expected, got boolean)"
cv  <- table	2	false | "bad argument #1 to '?' ( expected, got table)"
cv  <- function	2	false | "bad argument #1 to '?' ( expected, got function)"
cv  <- nil	2	false | "bad argument #1 to '?' ( expected, got nil)"
cv opt <- none	2	false | "bad argument #1 to '?' (opt expected, got no value)"
cv opt <- stringx	2	false | "bad argument #1 to '?' (opt expected, got string)"
cv opt <- string12	2	false | "bad argument #1 to '?' (opt expected, got string)"
cv opt <- number7	2	false | "bad argument #1 to '?' (opt expected, got integer)"
cv opt <- number7.5	2	false | "bad argument #1 to '?' (opt expected, got float)"
cv opt <- booleantrue	2	false | "bad argument #1 to '?' (opt expected, got boolean)"
cv opt <- table	2	false | "bad argument #1 to '?' (opt expected, got table)"
cv opt <- function	2	false | "bad argument #1 to '?' (opt expected, got function)"
cv opt <- nil	2	false | "bad argument #1 to '?' (opt expected, got nil)"
cv opt.integer <- none	2	false | "bad argument #1 to '?' (opt.integer expected, got no value)"
cv opt.integer <- stringx	2	false | "bad argument #1 to '?' (opt.integer expected, got string)"
cv opt.integer <- string12	2	true | integer 12
cv opt.integer <- number7	2	true | integer 7
cv opt.integer <- number7.5	2	false | "bad argument #1 to '?' (opt.integer expected, got float)"
cv opt.integer <- booleantrue	2	false | "bad argument #1 to '?' (opt.integer expected, got boolean)"
cv opt.integer <- table	2	false | "bad argument #1 to '?' (opt.integer expected, got table)"
cv opt.integer <- function	2	false | "bad argument #1 to '?' (opt.integer expected, got function)"
cv opt.integer <- nil	2	false | "bad argument #1 to '?' (opt.integer expected, got nil)"
cv integer.string <- none	2	false | "bad argument #1 to '?' (integer.string expected, got no value)"
cv integer.string <- stringx	2	true | "x"
cv integer.string <- string12	2	true | "12"
cv integer.string <- number7	2	true | integer 7
cv integer.string <- number7.5	2	true | "7.5"
cv integer.string <- booleantrue	2	false | "bad argument #1 to '?' (integer.string expected, got boolean)"
cv integer.string <- table	2	false | "bad argument #1 to '?' (integer.string expected, got table)"
cv integer.string <- function	2	false | "bad argument #1 to '?' (integer.string expected, got function)"
cv integer.string <- nil	2	false | "bad argument #1 to '?' (integer.string expected, got nil)"
cv string.nil <- none	2	false | "bad argument #1 to '?' (string.nil expected, got no value)"
cv string.nil <- stringx	2	true | "x"
cv string.nil <- string12	2	true | "12"
cv string.nil <- number7	2	true | "7"
cv string.nil <- number7.5	2	true | "7.5"
cv string.nil <- booleantrue	2	false | "bad argument #1 to '?' (string.nil expected, got boolean)"
cv string.nil <- table	2	false | "bad argument #1 to '?' (string.nil expected, got table)"
cv string.nil <- function	2	false | "bad argument #1 to '?' (string.nil expected, got function)"
cv string.nil <- nil	2	true | nil
cv file <- none	2	false | "bad argument #1 to '?' (file expected, got no value)"
cv file <- stringx	2	false | "bad argument #1 to '?' (file expected, got string)"
cv file <- string12	2	false | "bad argument #1 to '?' (file expected, got string)"
cv file <- number7	2	false | "bad argument #1 to '?' (file expected, got integer)"
cv file <- number7.5	2	false | "bad argument #1 to '?' (file expected, got float)"
cv file <- booleantrue	2	false | "bad argument #1 to '?' (file expected, got boolean)"
cv file <- table	2	false | "bad argument #1 to '?' (file expected, got table)"
cv file <- function	2	false | "bad argument #1 to '?' (file expected, got function)"
cv file <- nil	2	false | "bad argument #1 to '?' (file expected, got nil)"
cv array <- none	2	false | "bad argument #1 to '?' (array expected, got no value)"
cv array <- stringx	2	false | "bad argument #1 to '?' (array expected, got string)"
cv array <- string12	2	false | "bad argument #1 to '?' (array expected, got string)"
cv array <- number7	2	false | "bad argument #1 to '?' (array expected, got integer)"
cv array <- number7.5	2	false | "bad argument #1 to '?' (array expected, got float)"
cv array <- booleantrue	2	false | "bad argument #1 to '?' (array expected, got boolean)"
cv array <- table	2	false | "bad argument #1 to '?' (array expected, got table)"
cv array <- function	2	false | "bad argument #1 to '?' (array expected, got function)"
cv array <- nil	2	false | "bad argument #1 to '?' (array expected, got nil)"
cv object <- none	2	false | "bad argument #1 to '?' (object expected, got no value)"
cv object <- stringx	2	false | "bad argument #1 to '?' (object expected, got string)"
cv object <- string12	2	false | "bad argument #1 to '?' (object expected, got string)"
cv object <- number7	2	false | "bad argument #1 to '?' (object expected, got integer)"
cv object <- number7.5	2	false | "bad argument #1 to '?' (object expected, got float)"
cv object <- booleantrue	2	false | "bad argument #1 to '?' (object expected, got boolean)"
cv object <- table	2	false | "bad argument #1 to '?' (object expected, got table)"
cv object <- function	2	false | "bad argument #1 to '?' (object expected, got function)"
cv object <- nil	2	false | "bad argument #1 to '?' (object expected, got nil)"
cv no args	2	false | "[string \"\"]:18: bad argument #1(arg_count) to field 'check_value' (number expected, got ni…92"
cv one	2	false | "[string \"\"]:18: bad argument #2(expected_type) to field 'check_value' (string expected, go…96"
cv kind num	2	false | "[string \"\"]:18: bad argument #2(expected_type) to field 'check_value' (string expected, go…99"
cv n str	2	false | "[string \"\"]:18: bad argument #1(arg_count) to field 'check_value' (number expected, got st…95"
cv n nil	2	false | "[string \"\"]:18: bad argument #1(arg_count) to field 'check_value' (number expected, got ni…92"
cv pcall	false | "[string \"\"]:3: bad argument #1 to global 'pcall' (table expected, got string)"
cv pcall ok	true | "x"
ov string none	2	true | "dflt"
ov string nil	2	true | "dflt"
ov string string	2	true | "x"
ov string string	2	true | "12"
ov string number	2	true | "7"
ov string number	2	true | "7.5"
ov string boolean	2	false | "bad argument #1 to '?' (opt.string expected, got boolean)"
ov string table	2	false | "bad argument #1 to '?' (opt.string expected, got table)"
ov number none	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number nil	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number boolean	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov number table	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (number expected, got st…95"
ov integer none	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer nil	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer boolean	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov integer table	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (integer expected, got s…96"
ov table none	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table nil	2	false | "[string \"\"]:22: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table string	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table number	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table boolean	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov table table	2	false | "[string \"\"]:23: bad argument #3(default_val) to field 'opt_value' (table expected, got str…94"
ov opt.string none	2	true | "dflt"
ov opt.string nil	2	true | "dflt"
ov opt.string string	2	true | "x"
ov opt.string string	2	true | "12"
ov opt.string number	2	true | "7"
ov opt.string number	2	true | "7.5"
ov opt.string boolean	2	false | "bad argument #1 to '?' (opt.opt.string expected, got boolean)"
ov opt.string table	2	false | "bad argument #1 to '?' (opt.opt.string expected, got table)"
ov string.number none	2	true | "dflt"
ov string.number nil	2	true | "dflt"
ov string.number string	2	true | "x"
ov string.number string	2	true | "12"
ov string.number number	2	true | integer 7
ov string.number number	2	true | float 7.5
ov string.number boolean	2	false | "bad argument #1 to '?' (opt.string.number expected, got boolean)"
ov string.number table	2	false | "bad argument #1 to '?' (opt.string.number expected, got table)"
ov swapped	2	false | "[string \"\"]:25: bad argument #3(default_val) to field 'opt_value' (dflt expected, got stri…93"
ov swapped n	2	false | "[string \"\"]:25: bad argument #3(default_val) to field 'opt_value' (dflt expected, got stri…93"
ov no args	2	false | "[string \"\"]:25: bad argument #1(arg_count) to field 'opt_value' (number expected, got nil)"
ov nodef	2	true | nil
cx a	2	false | "[string \"\"]:28: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx b	2	false | "[string \"\"]:28: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx c	2	false | "bad argument #1name to 'fn' (string expected, got table)"
cx d	2	false | "[string \"\"]:28: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx e	2	false | "bad argument #1name to 'string' (fn expected, got table)"
cx f	2	false | "[string \"\"]:29: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx num level	2	false | "[string \"\"]:29: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx level2	2	false | "[string \"\"]:29: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx level3	2	false | "[string \"\"]:29: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx none	2	false | "[string \"\"]:29: bad argument #1(field) to upvalue 'X' (string expected, got number)"
cx ok	2	false | "bad argument #1(field) to 'check_value_ex' (string expected, got number)"
cx ok2	2	false | "bad argument #1(field) to 'check_value_ex' (string expected, got number)"
cx no	2	false | "[string \"\"]:30: bad argument #1(field) to upvalue 'X' (string expected, got nil)"
ox a	2	false | "[string \"\"]:32: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox b	2	false | "[string \"\"]:32: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox c	2	false | "[string \"\"]:32: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox a nil	2	false | "bad argument #1(field) to 'opt_value_ex' (string expected, got number)"
ox b nil	2	false | "bad argument #1(field) to 'opt_value_ex' (string expected, got number)"
ox c nil	2	false | "bad argument #1(field) to 'opt_value_ex' (string expected, got number)"
ox d	2	false | "[string \"\"]:33: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox e	2	false | "[string \"\"]:33: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox f	2	false | "[string \"\"]:33: bad argument #1(field) to upvalue 'O' (string expected, got number)"
ox no	2	false | "[string \"\"]:33: bad argument #1(field) to upvalue 'O' (string expected, got nil)"
ba h	2	false | "[string \"\"]:38: bad argument #1string to upvalue 'u' (nil expected, got nil)"
]====])

part('argchecker: names, levels, positions', [====[
local A = require 'argchecker' local X, O, Z = A.check_value_ex, A.opt_value_ex, A.bad_arg
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
e('i 7.0', function() return A.check_value(1, 'integer', 7.0) end) e('i "7.0"', function() return A.check_value(1, 'integer', '7.0') end) e('i "7.5"', function() return A.check_value(1, 'integer', '7.5') end) e('i 0x10', function() return A.check_value(1, 'integer', '0x10') end) e('i " 12 "', function() return A.check_value(1, 'integer', ' 12 ') end) e('i 1e30', function() return A.check_value(1, 'integer', 1e30) end) e('n "0x1p4"', function() return A.check_value(1, 'number', '0x1p4') end)
e('si 7.0', function() return A.check_value(1, 'string.integer', 7.0) end) e('ni "7"', function() return A.check_value(1, 'boolean.integer', '7') end) e('ti "x"', function() return A.check_value(1, 'table.integer', 'x') end) e('ud file', function() return A.check_value(1, 'userdata', io.stdout) end) e('file', function() return A.check_value(1, 'table', io.stdout) end) e('co', function() return A.check_value(1, 'table', coroutine.create(print)) end) e('string,number', function() return A.check_value(1, 'string,number', 5) end) e('string number', function() return A.check_value(1, 'string number', 5) end) e('stringnumber', function() return A.check_value(1, 'stringnumber', 5) end) e('String', function() return A.check_value(1, 'String', '5') end)
e('n0', function() return A.check_value(0, 'string', 'x') end) e('n-1', function() return A.check_value(-1, 'string', 'x', 'y') end) e('n1.0', function() return A.check_value(1.0, 'string', 'x', 'y') end) e('n1.5', function() return A.check_value(1.5, 'string', 'x', 'y') end) e('n"1"', function() return A.check_value('1', 'string', 'x', 'y') end) e('n3', function() return A.check_value(3, 'string', 'x', 'y') end) e('n3nil', function() return A.check_value(3, 'string', 'x', 'y', nil) end) e('n2', function() return A.check_value(2, 'number', 'x', 5, 6) end)
-- _ex as (field, arg_count, arg_name, expected_type, …)
local function f(...) local v = X('mod.fn', 1, '(src)', 'string', ...) return v end
e('x ok', f, 'v') e('x num', f, 5) e('x nil', f, nil) e('x none', f) e('x tab', f, {}) e('x line', function() local v = f({}) return v end) e('x tail', function() return f({}) end)
local M = { f = f } function M:g(...) local v = X('mod.g', 1, '(a)', 'string', ...) return v end e('x field', function() local v = M.f({}) return v end) e('x method', function() local v = M:g({}) return v end) gff = f e('x global', function() local v = gff({}) return v end) gff = nil do local lf = f e('x local', function() local lf = f local v = lf({}) return v end) end
e('x name nil', function() local v = X('mod.fn', 1, nil, 'string', {}) return v end) e('x name num', function() local v = X('mod.fn', 1, 5, 'string', {}) return v end) e('x type nil', function() local v = X('mod.fn', 1, '(n)', nil, {}) return v end) e('x n nil', function() local v = X('mod.fn', nil, '(n)', 'string', {}) return v end) e('x n str', function() local v = X('mod.fn', 'a', '(n)', 'string', {}) return v end) e('x fn nil', function() local v = X(nil, 1, '(n)', 'string', {}) return v end) e('x fn nil ok', function() local v = X(nil, 1, '(n)', 'string', 'k') return v end) e('x fn num', function() local v = X(5, 1, '(n)', 'string', {}) return v end) e('x 2nd', function() local v = X('mod.fn', 2, '(n)', 'integer', 1, 2.5) return v end)
e('x type tab', function() local v = X('mod.fn', 1, '(n)', {}, {}) return v end) e('x name tab', function() local v = X('mod.fn', 1, {}, 'string', {}) return v end)
local function g(...) local v = O('mod.fn', 1, '(src)', 'string', 'dfl', ...) return v end
e('o ok', g, 'v') e('o num', g, 5) e('o nil', g, nil) e('o none', g) e('o tab', g, {}) e('o line', function() local v = g({}) return v end)
e('o def', function() local v = O('mod.fn', 1, '(n)', 'string', 5, nil) return v end) e('o def2', function() local v = O('mod.fn', 1, '(n)', 'string', {}, nil) return v end) e('o defi', function() local v = O('mod.fn', 1, '(n)', 'integer', 5.0, nil) return v end) e('o defi2', function() local v = O('mod.fn', 1, '(n)', 'integer', '5') return v end) e('o defnil', function() return O('mod.fn', 1, '(n)', 'integer', nil) end) e('o def bad', function() local v = O('mod.fn', 1, '(n)', 'integer', 'x', 3) return v end) e('o name nil', function() local v = O('mod.fn', 1, nil, 'string', nil, {}) return v end) e('o type nil', function() local v = O('mod.fn', 1, '(n)', nil, nil, {}) return v end) e('o n nil', function() local v = O('mod.fn', nil, '(n)', 'string', nil, {}) return v end) e('o fn nil', function() local v = O(nil, 1, '(n)', 'string', nil, {}) return v end)
e('ov d5', function() local v = A.opt_value(1, 'string', 5) return v end) e('ov di', function() local v = A.opt_value(1, 'integer', 5.0) return v end) e('ov ds', function() local v = A.opt_value(1, 'number', '5') return v end) e('ov n', function() local v = A.opt_value('x', 'number', 5) return v end) e('ov k', function() local v = A.opt_value(1, 5, 5) return v end) e('ov false', function() local v = A.opt_value(1, 'boolean', true, false) return v end) e('ov 3', function() local v = A.opt_value(3, 'boolean', true, 1, 2) return v end)
-- bad_arg(field, arg_count, arg_name, expected, got[, level])
local function b(...) Z(...) end local function b2(...) b(...) end
for _, l in ipairs { 'none', 0, 1, 2, 3, 4, 5 } do local lv = l ~= 'none' and l or nil e('b ' .. l, function() b2('mod.fn', 1, '(src)', 'string', 'nil', lv) end) e('b direct ' .. l, function() Z('mod.fn', 1, '(src)', 'string', 'nil', lv) end) e('b short ' .. l, function() local x = b('mod.fn', 1, '(src)', 'string', 'nil', lv) end) end
e('b noname', function() local x = b('mod.fn', 1, nil, 'string', 'nil') end) e('b no got', function() local x = b('mod.fn', 1, '(s)', 'string') end) e('b no want', function() local x = b('mod.fn', 1, '(s)') end) e('b no fn', function() local x = b(nil, 1, '(s)', 'string', 'nil') end) e('b numbers', function() local x = b('f', 1, 2, 3, 4) end) e('b "1"', function() local x = b('f', '1', '', 'a', 'b') end) e('b 1.5', function() local x = b('f', 1.5, '', 'a', 'b') end) e('b lvl str', function() local x = b('f', 1, '', 'a', 'b', '1') end) e('b lvl bad', function() local x = b('f', 1, '', 'a', 'b', 'x') end) e('b tab', function() local x = b('f', 1, '', {}, 'b') end) t('b pcall', Z, 'f', 1, '', 'a', 'b')
print(type(A), getmetatable(A), A == functor.argth, tostring(functor):sub(1, 9), type(getmetatable(functor)))
]====], [====[
i 7.0	2	true | integer 7
i "7.0"	2	true | integer 7
i "7.5"	2	false | "S:6: bad argument #1 to global 'xpcall' (integer expected, got string)"
i 0x10	2	true | integer 16
i " 12 "	2	true | integer 12
i 1e30	2	false | "S:6: bad argument #1 to global 'xpcall' (integer expected, got float)"
n "0x1p4"	2	true | float 16.0
si 7.0	2	true | integer 7
ni "7"	2	true | integer 7
ti "x"	2	false | "S:6: bad argument #1 to global 'xpcall' (table.integer expected, got string)"
ud file	2	true | userdata
file	2	false | "S:6: bad argument #1 to global 'xpcall' (table expected, got userdata)"
co	2	false | "S:6: bad argument #1 to global 'xpcall' (table expected, got thread)"
string,number	2	true | integer 5
string number	2	true | integer 5
stringnumber	2	true | integer 5
String	2	false | "S:6: bad argument #1 to global 'xpcall' (String expected, got string)"
n-1	2	true | "y"
n1.0	2	true | "x"
n"1"	2	false | "bad argument #1(arg_count) to 'check_value' (number expected, got string)"
n3	2	false | "S:6: bad argument #3 to global 'xpcall' (string expected, got no value)"
n3nil	2	false | "S:6: bad argument #3 to global 'xpcall' (string expected, got nil)"
n2	2	true | integer 5
x ok	2	true | "v"
x num	2	true | "5"
x nil	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
x none	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got no value)"
x tab	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got table)"
x line	2	false | "S:12: bad argument #1(src) to upvalue 'f' (string expected, got table)"
x tail	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got table)"
x field	2	false | "S:13: bad argument #1(src) to field 'f' (string expected, got table)"
x method	2	false | "S:13: bad argument #1(a) to method 'g' (string expected, got table)"
x global	2	false | "S:13: bad argument #1(src) to global 'gff' (string expected, got table)"
x local	2	false | "S:13: bad argument #1(src) to local 'lf' (string expected, got table)"
x name nil	2	false | "S:14: bad argument #3(mean) to upvalue 'X' (string expected, got nil)"
x name num	2	false | "S:14: bad argument #3(mean) to upvalue 'X' (string expected, got number)"
x type nil	2	false | "S:14: bad argument #4(expected_type) to upvalue 'X' (string expected, got nil)"
x n nil	2	false | "S:14: bad argument #2(arg_count) to upvalue 'X' (number expected, got nil)"
x n str	2	false | "S:14: bad argument #2(arg_count) to upvalue 'X' (number expected, got string)"
x fn nil	2	false | "S:14: bad argument #1(field) to upvalue 'X' (string expected, got nil)"
x fn nil ok	2	false | "S:14: bad argument #1(field) to upvalue 'X' (string expected, got nil)"
x fn num	2	false | "S:14: bad argument #1(field) to upvalue 'X' (string expected, got number)"
x 2nd	2	false | "bad argument #2(n) to 'mod.fn' (integer expected, got float)"
x type tab	2	false | "S:15: bad argument #4(expected_type) to upvalue 'X' (string expected, got table)"
x name tab	2	false | "S:15: bad argument #3(mean) to upvalue 'X' (string expected, got table)"
o ok	2	true | "v"
o num	2	true | "5"
o nil	2	true | "dfl"
o none	2	true | "dfl"
o tab	2	false | "bad argument #1(src) to 'mod.fn' (opt.string expected, got table)"
o line	2	false | "S:17: bad argument #1(src) to upvalue 'g' (opt.string expected, got table)"
o def	2	false | "S:18: bad argument #5(default_val) to upvalue 'O' (string expected, got number)"
o def2	2	false | "S:18: bad argument #5(default_val) to upvalue 'O' (string expected, got table)"
o defi	2	true | float 5.0
o defi2	2	true | "5"
o defnil	2	true | nil
o def bad	2	false | "S:18: bad argument #5(default_val) to upvalue 'O' (integer expected, got string)"
o name nil	2	false | "S:18: bad argument #3(mean) to upvalue 'O' (string expected, got nil)"
o type nil	2	false | "S:18: bad argument #4(expected_type) to upvalue 'O' (string expected, got nil)"
o n nil	2	false | "S:18: bad argument #2(arg_count) to upvalue 'O' (number expected, got nil)"
o fn nil	2	false | "S:18: bad argument #1(field) to upvalue 'O' (string expected, got nil)"
ov d5	2	false | "S:19: bad argument #3(default_val) to field 'opt_value' (string expected, got number)"
ov di	2	true | float 5.0
ov ds	2	false | "S:19: bad argument #3(default_val) to field 'opt_value' (number expected, got string)"
ov n	2	false | "S:19: bad argument #1(arg_count) to field 'opt_value' (number expected, got string)"
ov k	2	false | "S:19: bad argument #2(expected_type) to field 'opt_value' (string expected, got number)"
ov false	2	true | false
ov 3	2	true | true
b none	2	false | "S:21: bad argument #1(src) to upvalue 'b' (string expected, got nil)"
b direct none	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b short none	2	false | "S:22: bad argument #1(src) to upvalue 'b' (string expected, got nil)"
b 0	2	false | "S:21: bad argument #1(src) to upvalue 'b' (string expected, got nil)"
b direct 0	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b short 0	2	false | "S:22: bad argument #1(src) to upvalue 'b' (string expected, got nil)"
b 1	2	false | "S:22: bad argument #1(src) to upvalue 'b2' (string expected, got nil)"
b direct 1	2	false | "S:6: bad argument #1(src) to global 'xpcall' (string expected, got nil)"
b short 1	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b 2	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b direct 2	2	false | "S:22: bad argument #1(src) to local 'e' (string expected, got nil)"
b short 2	2	false | "S:6: bad argument #1(src) to global 'xpcall' (string expected, got nil)"
b 3	2	false | "S:6: bad argument #1(src) to global 'xpcall' (string expected, got nil)"
b direct 3	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b short 3	2	false | "S:22: bad argument #1(src) to local 'e' (string expected, got nil)"
b 4	2	false | "S:22: bad argument #1(src) to local 'e' (string expected, got nil)"
b short 4	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b 5	2	false | "bad argument #1(src) to 'mod.fn' (string expected, got nil)"
b noname	2	false | "S:23: bad argument #1nil to upvalue 'b' (string expected, got nil)"
b no got	2	false | "S:23: bad argument #1(s) to upvalue 'b' (string expected, got nil)"
b no want	2	false | "S:23: bad argument #1(s) to upvalue 'b' (nil expected, got nil)"
b no fn	2	false | "S:23: bad argument #1(s) to upvalue 'b' (string expected, got nil)"
b numbers	2	false | "S:23: bad argument #12 to upvalue 'b' (3 expected, got 4)"
b "1"	2	false | "S:23: bad argument #1 to upvalue 'b' (a expected, got b)"
b lvl str	2	false | "bad argument #1 to 'f' (a expected, got b)"
b lvl bad	2	false | "S:23: bad argument #1 to upvalue 'b' (a expected, got b)"
b tab	2	false | "S:23: bad argument #1 to upvalue 'b' (table: 0x expected, got b)"
b pcall	false | "[string \"\"]:3: bad argument #1 to global 'pcall' (a expected, got b)"
]====])

part('functor, make_print', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
local function show(...) local o = table.pack(...) for i = 1, o.n do o[i] = tostring(o[i]) end return '<' .. table.concat(o, ',', 1, o.n) .. '>' end
local F = functor
e('is module', function() return F.is(F), F.is(show), F.is(nil), F.is(5) end) e('is none', function() return F.is() end)
e('make', function() local f = F(show) return type(f), F.is(f), f(1, 2), (tostring(f):gsub('0x%x+', '0x')) end)
e('make mt', function() local f = F(show) local m = getmetatable(f) return type(m), m and m.__name, m and type(m.__index), m and type(m.__call), m and type(m.__tostring), m and type(m.__gc) end)
e('make keys', function() local f = F(show) if type(f) ~= 'table' then return 'no table' end return f end)
for _, v in ipairs { 'x', 5, true, {}, setmetatable({}, { __call = function(_, a) return 'called ' .. tostring(a) end }) } do e('make ' .. type(v) .. _, function() local f = F(v) return type(f), f(7) end) end e('make nil', function() local v = F(nil) return v end) e('make none', function() local v = F() return v end) e('make two', function() return F(show, 1)(2) end) e('make functor', function() local a = F(show) local b = F(a) return a == b, b(3) end)
e('placeholders', function() local a, b, c = F.placeholders() return type(a), type(b), type(c), select('#', F.placeholders()) end) e('placeholders 3', function() return select('#', F.placeholders(3)), type((F.placeholders(3))) end) e('placeholders 0', function() return select('#', F.placeholders(0)) end) e('placeholders -1', function() return select('#', F.placeholders(-1)) end) e('placeholders x', function() return select('#', F.placeholders('x')) end) e('placeholders 20', function() return select('#', F.placeholders(20)) end) e('placeholders 300', function() return select('#', F.placeholders(300)) end) e('placeholders 2,3', function() return select('#', F.placeholders(2, 3)) end) e('placeholders keys', function() local a = F.placeholders(1) return a, (tostring(a):gsub('0x%x+', '0x')) end)
e('ph same', function() local a, b = F.placeholders(2) local c, d = F.placeholders(2) return a == c, b == d, a == b, getmetatable(a) ~= nil end)
local _1, _2, _3 = F.placeholders(3)
e('bind 0', function() return F.bind(show)(1, 2) end) e('bind a', function() return F.bind(show, 'a')(1, 2) end) e('bind a b', function() return F.bind(show, 'a', 'b')(1, 2) end) e('bind a b none', function() return F.bind(show, 'a', 'b')() end)
e('bind _1', function() return F.bind(show, _1)(1, 2) end) e('bind _2 _1', function() return F.bind(show, _2, _1)(1, 2) end) e('bind _2 _1 3', function() return F.bind(show, _2, _1)(1, 2, 3) end) e('bind _1 _1', function() return F.bind(show, _1, _1)(1, 2, 3) end) e('bind a _1', function() return F.bind(show, 'a', _1)(1, 2) end) e('bind _1 a', function() return F.bind(show, _1, 'a')(1, 2) end) e('bind _2', function() return F.bind(show, _2)(1, 2, 3) end) e('bind _3 none', function() return F.bind(show, _3)(1) end) e('bind _1 none', function() return F.bind(show, _1)() end) e('bind _1 nil a', function() return F.bind(show, _1, nil, 'a')(1) end) e('bind nil', function() return F.bind(show, nil)(1) end) e('bind a nil', function() return F.bind(show, 'a', nil)(1) end) e('bind nil end', function() return F.bind(show, _1)(nil, nil) end)
e('bind type', function() local b = F.bind(show, 1) return type(b), F.is(b), (tostring(b):gsub('0x%x+', '0x')) end) e('bind bad', function() local b = F.bind('x') return b end) e('bind nil f', function() local b = F.bind(nil) return b end) e('bind none', function() local b = F.bind() return b end) e('bind table', function() local b = F.bind({}, 1) return b end) e('bind call', function() local b = F.bind(setmetatable({}, { __call = function(_, a) return 'called ' .. tostring(a) end }), 1) return b() end) e('bind functor', function() local b = F.bind(F(show), 1) return b(2) end) e('bind bind', function() local b = F.bind(F.bind(show, _2, _1), 'x') return b(2) end) e('bind error', function() local b = F.bind(error, 'boom') b() end) e('bind results', function() return select('#', F.bind(function() return 1, nil, nil end)()) end)
e('call err', function() local b = F(function(x) error('inner') end) b() end) e('call err2', function() local b = F(function(x) return x.y end) return b() end)
e('chain ..', function() local a, b = F(function(x) return x + 1 end), F(function(x) return x * 2 end) return (a .. b)(3) end) e('chain >>', function() local a, b = F(function(x) return x + 1 end), F(function(x) return x * 2 end) return (a >> b)(3) end) e('chain *', function() local a, b = F(function(x) return x + 1 end), F(function(x) return x * 2 end) return (a * b)(3) end) e('chain +', function() local a, b = F(function(x) return x + 1 end), F(function(x) return x * 2 end) return (a + b)(3) end) e('eq', function() return F(show) == F(show) end) e('len', function() return #F(show) end) e('index', function() return F(show).fn, F(show).x end) e('newindex', function() local f = F(show) f.x = 1 return f.x end) e('mod newindex', function() F.x = 1 return rawget(F, 'x'), F.x end) F.x = nil e('mod index', function() return F.nothing end) e('pairs', function() local o = {} for k, v in pairs(F) do o[#o + 1] = k .. type(v) end table.sort(o) return table.concat(o, ' ') end) e('mod str', function() return type(F), type(getmetatable(F)), rawlen(F) end)
-- make_print
local mp = require 'make_print'
e('mp type', function() local p = mp() return type(p), (tostring(p):gsub('0x%x+', '0x')), type(getmetatable(p)) end) e('mp keys', function() local p = mp() local o = {} for k, v in pairs(p) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end) e('mp mt', function() local m = getmetatable(mp()) local o = {} for k, v in pairs(m or {}) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)
local p = mp()
e('mp call', function() return select('#', p(1, nil, 'x', 1.5, true)) end) e('mp out', function() return p.out() end) e('mp out2', function() return p.out() end) e('mp out n', function() return select('#', p.out()) end) e('mp none', function() p() return p.out() end) e('mp nl', function() p('a\n') p('b') return p.out() end) e('mp tab', function() p('a\tb', 'c') return p.out() end) e('mp tostring', function() p(setmetatable({}, { __tostring = function() return 'obj' end })) return p.out() end) e('mp bad tostring', function() p(setmetatable({}, { __tostring = function() return 5 end })) return p.out() end) e('mp table', function() p({}, print) return (p.out():gsub('0x%x+', '0x')) end)
e('mp limit get', function() return p.limit() end) e('mp limit x', function() return p.limit('x') end) e('mp limit nil', function() return p.limit(nil) end) e('mp limit 10', function() return p.limit(10) end) e('mp lim a', function() p('0123456789abcdef') return p.out() end) e('mp lim b', function() p('012') p('345') p('678') p('9ab') return p.out() end) e('mp lim c', function() for i = 1, 30 do p(i) end return p.out() end) e('mp limit 0', function() local r = table.pack(p.limit(0)) p('abc') return r.n, r[1], p.out() end) e('mp limit -1', function() local r = table.pack(p.limit(-1)) p('abc') return r.n, r[1], p.out() end) e('mp limit 1.5', function() local r = table.pack(p.limit(1.5)) p('abc') return r.n, r[1], p.out() end) e('mp limit "20"', function() local r = table.pack(p.limit('20')) p('abc') return r.n, r[1], p.out() end)
e('mp args', function() local q = mp(5) q('0123456789') return q.out() end) e('mp out arg', function() p.limit(1000) p('abc') p('def') return p.out(2), p.out() end) e('mp out:', function() p('abc') return p:out() end) e('mp big', function() local q = mp() for i = 1, 3000 do q(('x'):rep(999)) end return #q.out() end) e('mp big one', function() local q = mp() q(('x'):rep(5000000)) return #q.out() end) e('mp two', function() local a, b = mp(), mp() a('a') b('b') return a.out(), b.out() end) e('mp many', function() local q = mp() for i = 1, 5000 do q(i) end local o = q.out() return #o, o:sub(1, 12), o:sub(-12) end)
]====], [====[
is module	5	true | true | true | nil | nil
is none	2	true | nil
make	5	true | "table" | true | "<table: 0x,1,2>" | "table: 0x"
make mt	7	true | "table" | nil | "table" | "function" | "nil" | "nil"
make keys	2	true | {}
make string1	2	false | "S:12: bad argument #1 to 'F' (function expected, got string)"
make number2	2	false | "S:12: bad argument #1 to 'F' (function expected, got number)"
make boolean3	2	false | "S:12: bad argument #1 to 'F' (function expected, got boolean)"
make table4	2	false | "S:12: bad argument #1 to 'F' (function expected, got table)"
make table5	2	false | "S:12: bad argument #1 to 'F' (function expected, got table)"
make nil	2	false | "S:12: bad argument #1 to 'F' (function expected, got nil)"
make none	2	false | "S:12: bad argument #1 to 'F' (function expected, got no value)"
make two	2	true | "<table: 0x,2>"
make functor	2	false | "S:12: bad argument #1 to 'F' (function expected, got table)"
placeholders	2	false | "S:13: bad argument #1 to 'placeholders' (number expected, got no value)"
placeholders 3	3	true | integer 1 | "table"
placeholders 0	2	false | "S:13: invalid placeholders index (1~1000 expected, got 0)"
placeholders -1	2	false | "S:13: invalid placeholders index (1~1000 expected, got -1)"
placeholders x	2	false | "S:13: bad argument #1 to 'placeholders' (number expected, got string)"
placeholders 20	2	true | integer 1
placeholders 300	2	true | integer 1
placeholders 2,3	2	true | integer 1
placeholders keys	3	true | {} | "placeholder: 0x"
ph same	5	true | true | true | false | true
bind 0	2	true | "<>"
bind a	2	true | "<a>"
bind a b	2	true | "<a,b>"
bind a b none	2	true | "<a,b>"
bind _1	2	false | "S:17: bad argument #1 to 'bind' (placeholders are not continuous)"
bind _2 _1	2	false | "S:17: bad argument #2 to 'bind' (placeholders are not continuous)"
bind _2 _1 3	2	false | "S:17: bad argument #2 to 'bind' (placeholders are not continuous)"
bind _1 _1	2	false | "S:17: bad argument #2 to 'bind' (placeholders are not continuous)"
bind a _1	2	false | "S:17: bad argument #2 to 'bind' (placeholders are not continuous)"
bind _1 a	2	false | "S:17: bad argument #1 to 'bind' (placeholders are not continuous)"
bind _2	2	true | "<>"
bind _3 none	2	true | "<>"
bind _1 none	2	false | "S:17: bad argument #1 to 'bind' (placeholders are not continuous)"
bind _1 nil a	2	false | "S:17: bad argument #1 to 'bind' (placeholders are not continuous)"
bind nil	2	true | "<>"
bind a nil	2	true | "<a>"
bind nil end	2	false | "S:17: bad argument #1 to 'bind' (placeholders are not continuous)"
bind type	4	true | "function" | true | "function: 0x"
bind bad	2	false | "S:18: bad argument #1 to 'bind' (functor expected, got string)"
bind nil f	2	false | "S:18: bad argument #1 to 'bind' (functor expected, got nil)"
bind none	2	false | "S:18: bad argument #1 to 'bind' (functor expected, got no value)"
bind table	2	false | "S:18: bad argument #1 to 'bind' (functor expected, got table)"
bind call	2	true | "called 1"
bind functor	2	true | "<table: 0x,1>"
bind bind	2	false | "S:18: bad argument #2 to 'bind' (placeholders are not continuous)"
bind results	2	true | integer 3
call err	2	false | "S:19: inner"
call err2	2	true | nil
chain ..	2	false | "S:20: attempt to concatenate a table value (local 'a')"
chain >>	2	false | "S:20: attempt to perform bitwise operation on a table value (local 'a')"
chain *	2	false | "S:20: attempt to perform arithmetic on a table value (local 'a')"
chain +	2	false | "S:20: attempt to perform arithmetic on a table value (local 'a')"
eq	2	true | false
len	2	true | integer 0
index	3	true | nil | nil
newindex	2	true | integer 1
mod newindex	3	true | nil | nil
mod index	2	true | nil
pairs	2	true | ""
mod str	4	true | "table" | "table" | integer 0
mp type	4	true | "table" | "table: 0x" | "table"
mp keys	2	true | "limit:function out:function"
mp mt	2	true | "__call:function"
mp call	2	true | integer 0
mp out	2	true | "1\9nil\9x\0091.5\9true"
mp out2	2	true | ""
mp out n	2	true | integer 1
mp none	2	true | ""
mp nl	2	true | "a\n\nb"
mp tab	2	true | "a\9b\9c"
mp tostring	2	true | "{ -- obj\n}\n"
mp bad tostring	2	true | "{ -- 5\n}\n"
mp table	2	true | "{ -- table: 0x\n}\n\9function: 0x"
mp limit get	2	true | integer 4194304
mp limit x	2	false | "bad argument #1 to 'print.limit' (number expected, got string)"
mp limit nil	2	false | "bad argument #1 to 'print.limit' (number expected, got nil)"
mp limit 10	2	true | integer 10
mp lim a	2	true | ""
mp lim b	2	true | "345\n678\n9ab"
mp lim c	2	true | "26\n27\n28\n29\n30"
mp limit 0	4	true | integer 1 | integer 0 | ""
mp limit -1	4	true | integer 1 | integer -1 | ""
mp limit 1.5	4	true | integer 1 | integer 1 | ""
mp limit "20"	4	true | integer 1 | integer 20 | "abc"
mp args	2	true | "0123456789"
mp out arg	3	true | "abc\ndef" | ""
mp out:	2	true | "abc"
mp big	2	true | integer 2999999
mp big one	2	true | integer 0
mp two	3	true | "a" | "b"
mp many	4	true | integer 23892 | "1\n2\n3\n4\n5\n6\n" | "98\n4999\n5000"
]====])

part('functor: place holders, tables in print', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
local function show(...) local o = table.pack(...) for i = 1, o.n do o[i] = tostring(o[i]) end return '<' .. table.concat(o, ',', 1, o.n) .. '>' end
local F = functor local P = F.placeholders local _1, _2, _3 = P(1), P(2), P(3)
e('is', function() return F.is(_1), F.is(F.bind(show)), F.is(show), F.is(print), F.is('x'), F.is(setmetatable({}, { __call = function() end })) end)
e('_1', function() return F.bind(show, _1)(1, 2) end) e('_2 _1', function() return F.bind(show, _2, _1)(1, 2) end) e('_2 _1 3', function() return F.bind(show, _2, _1)(1, 2, 3) end) e('_1 _1', function() return F.bind(show, _1, _1)(1, 2, 3) end) e('a _1', function() return F.bind(show, 'a', _1)(1, 2) end) e('_1 a', function() return F.bind(show, _1, 'a')(1, 2) end) e('_2 only', function() local b = F.bind(show, _2) return b(1, 2, 3) end) e('_1 _3', function() local b = F.bind(show, _1, _3) return b(1, 2, 3) end) e('_1 none', function() return F.bind(show, _1)() end) e('_1 nil a', function() return F.bind(show, _1, nil, 'a')(1) end) e('nil _1', function() return F.bind(show, nil, _1)(1) end) e('a nil', function() return F.bind(show, 'a', nil)(1) end) e('a nil b', function() return F.bind(show, 'a', nil, 'b')(1) end) e('_1 _2 nil', function() return F.bind(show, _1, _2)(nil, nil) end) e('_1 _2 x nil', function() return F.bind(show, _1, _2)(1) end) e('_3 _2 _1', function() return F.bind(show, _3, _2, _1)('a', 'b', 'c') end) e('_1 _2 _1', function() return F.bind(show, _1, _2, _1)('a', 'b', 'c') end)
e('nest', function() local g = F.bind(show, _2, _1) return F.bind(g, 'x', _1)(9) end) e('nest arg', function() local g = F.bind(function(x) return x * 2 end, _1) return F.bind(show, g, _1)(9) end) e('nest is functor', function() local g = F.bind(function(x) return x * 2 end, _1) return F.is(g), type(g) end) e('nest call arg', function() local g = F.bind(function() return 7 end) return F.bind(show, g)() end)
e('bind err line', function() local b = F.bind(function(x) error('boom') end, 1) b() end) e('bind err idx', function() local b = F.bind(function(x) return x.y.z end, 1) b() end) e('bind err obj', function() local b = F.bind(function(x) error({ 5 }) end, 1) b() end) e('bind err fn', function() local b = F.bind(error, 'boom', 0) b() end) e('bind str fn', function() return F.bind(string.rep, _1, 3)('ab') end) e('bind method', function() local q = { v = 3 } function q:get(k) return self.v + k end return F.bind(q.get, q, _1)(4) end)
e('ph 1000', function() return tostring(P(1000)):sub(1, 11) end) e('ph 1001', function() local x = P(1001) return x end) e('ph 1.5', function() local x = P(1.5) return tostring(x):sub(1, 11) end) e('ph 2.0', function() return P(2.0) == P(2) end) e('ph "2"', function() local x = P('2') return x == P(2) end) e('ph index', function() return P(1).x, P(1)[1] end) e('ph call', function() return P(1)(5) end) e('ph add', function() local x = P(1) + 1 return x end) e('ph mt', function() local m = getmetatable(P(1)) local o = {} for k, v in pairs(m) do o[#o + 1] = tostring(k) .. type(v) end table.sort(o) return table.concat(o, ' ') end)
e('bind line', function() local b = F.bind(5) return b end) e('bind ft', function() return F.bind(F(function(self, a, b) return type(self), a, b end), _1, 'k')('m', 'n') end) e('functor mt', function() local f = F(show) local m, o = getmetatable(f), {} for k, v in pairs(m) do o[#o + 1] = tostring(k) .. type(v) end table.sort(o) return table.concat(o, ' '), m == getmetatable(F(show)) end)
local p = require('make_print')()
e('mp p p', function() p() p() return p.out() end) e('mp a p b', function() p('a') p() p('b') return p.out() end) e('mp line', function() local x = p.limit('x') return x end) e('mp line2', function() local x = p.limit(nil) return x end) e('mp lim', function() p.limit(5) p('abc') p('de') p('') p('') return p.out() end) e('mp lim2', function() p('abc') p('def') p('g') return p.out() end) e('mp lim3', function() p('abc') p('defghi') p('g') return p.out() end) e('mp lim4', function() p.limit(100) p('abc') p('def') p.limit(4) return p.out() end) e('mp lim5', function() p('a') p('b') p('c') p('d') p('e') return p.out() end) e('mp lim big', function() return p.limit(1e30) end) p.limit(1000)
e('mp nested', function() p({ 1, 2, { a = 1 } }, 'x') return (p.out():gsub('0x%x+', '0x')) end) e('mp keyed', function() p({ b = 'q' }) return (p.out():gsub('0x%x+', '0x')) end) e('mp ud', function() p(io.stdout, coroutine.create(print)) return (p.out():gsub('0x%x+', '0x')) end) e('mp ts err', function() p(setmetatable({}, { __tostring = function() error('no') end })) return p.out() end) e('mp mt name', function() p(setmetatable({}, { __name = 'N' })) return (p.out():gsub('0x%x+', '0x')) end) e('mp jn', function() p(json.null, functor, 1e15, 2^63, 0/0, -0.0) return (p.out():gsub('0x%x+', '0x')) end)
-- minirsa
local R = require 'minirsa'
for _, n in ipairs { 'private_decrypt', 'private_encrypt', 'private_sign', 'public_decrypt', 'public_encrypt', 'public_verify' } do e(n .. ' none', function() local r = R[n]() return r end) e(n .. ' a', function() local r = R[n]('abc') return r end) e(n .. ' nil', function() local r = R[n](nil, 'k') return r end) e(n .. ' tab', function() local r = R[n]({}, 'k', 'x') return r end) e(n .. ' b tab', function() local r = R[n]('abc', {}, 'x') return r end) end
for _, n in ipairs { 'private_sign', 'public_verify' } do e(n .. ' ab', function() local r = R[n]('abc', 'def') return r end) end
]====], [====[
is	7	true | false | true | true | true | false | true
_1	2	true | "<1>"
_2 _1	2	true | "<2,1>"
_2 _1 3	2	true | "<2,1>"
_1 _1	2	true | "<1,1>"
a _1	2	true | "<a,1>"
_1 a	2	true | "<1,a>"
_2 only	2	false | "S:9: bad argument #1 to 'bind' (placeholders are not continuous)"
_1 _3	2	false | "S:9: bad argument #2 to 'bind' (placeholders are not continuous)"
_1 none	2	false | "error in closure '?' (bind at line 9) : need 1 params, got 0"
_1 nil a	2	true | "<1>"
nil _1	2	true | "<>"
a nil	2	true | "<a>"
a nil b	2	true | "<a>"
_1 _2 nil	2	true | "<>"
_1 _2 x nil	2	false | "error in closure '?' (bind at line 9) : need 2 params, got 1"
_3 _2 _1	2	true | "<c,b,a>"
_1 _2 _1	2	true | "<a,b,a>"
nest	2	true | "<9,x>"
nest arg	2	true | "<function: 0x,9>"
nest is functor	3	true | true | "function"
nest call arg	2	true | "<function: 0x>"
bind str fn	2	true | "ababab"
bind method	2	true | integer 7
ph 1000	2	true | "placeholder"
ph 1001	2	false | "S:12: invalid placeholders index (1~1000 expected, got 1001)"
ph 1.5	2	false | "S:12: invalid placeholders index (integer expected, got float)"
ph 2.0	2	true | true
ph "2"	2	false | "S:12: bad argument #1 to 'P' (number expected, got string)"
ph index	3	true | nil | nil
ph call	2	false | "S:12: attempt to call a table value"
ph add	2	false | "S:12: attempt to perform arithmetic on a table value"
ph mt	2	true | "__tostringfunction"
bind line	2	false | "S:13: bad argument #1 to 'bind' (functor expected, got number)"
bind ft	4	true | "table" | "m" | "k"
functor mt	3	true | "__callfunction __indextable" | false
mp p p	2	true | "\n"
mp a p b	2	true | "a\n\nb"
mp line	2	false | "S:15: bad argument #1 to field 'limit' (number expected, got string)"
mp line2	2	false | "S:15: bad argument #1 to field 'limit' (number expected, got nil)"
mp lim	2	true | "abc\nde\n\n"
mp lim2	2	true | "def\ng"
mp lim3	2	true | "g"
mp lim4	2	true | "abc\ndef"
mp lim5	2	true | "b\nc\nd\ne"
mp lim big	2	true | float 1e+30
mp nested	2	true | "{ -- table: 0x\n\9[1] = 1,\n\9[2] = 2,\n\9[3] = { -- table: 0x\n\9\9a = 1,\n\9},\n}\n\9x"
mp keyed	2	true | "{ -- table: 0x\n\9b = \"q\",\n}\n"
mp ud	2	true | "file (0x)\9thread: 0x"
mp ts err	2	false | "S:16: no"
mp mt name	2	true | "{ -- table: 0x\n}\n"
private_decrypt none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
private_decrypt a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
private_decrypt nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
private_decrypt tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
private_decrypt b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
private_encrypt none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
private_encrypt a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
private_encrypt nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
private_encrypt tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
private_encrypt b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
private_sign none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
private_sign a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
private_sign nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
private_sign tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
private_sign b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
public_decrypt none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
public_decrypt a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
public_decrypt nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
public_decrypt tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
public_decrypt b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
public_encrypt none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
public_encrypt a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
public_encrypt nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
public_encrypt tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
public_encrypt b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
public_verify none	2	false | "S:19: bad argument #1 to '?' (string expected, got no value)"
public_verify a	2	false | "S:19: bad argument #2 to '?' (string expected, got no value)"
public_verify nil	2	false | "S:19: bad argument #1 to '?' (string expected, got nil)"
public_verify tab	2	false | "S:19: bad argument #1 to '?' (string expected, got table)"
public_verify b tab	2	false | "S:19: bad argument #2 to '?' (string expected, got table)"
private_sign ab	2	true | nil
public_verify ab	2	false | "S:20: bad argument #3 to '?' (string expected, got no value)"
]====])

part('the global print', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
e('gp type', function() return type(PRINT0), (tostring(PRINT0):gsub('0x%x+', '0x')), type(getmetatable(PRINT0)) end) e('gp out0', function() return type(PRINT0.out()) end)
e('gp call', function() return select('#', PRINT0('a', 1, nil)) end) e('gp out', function() return PRINT0.out() end) e('gp two', function() PRINT0('a') PRINT0('b') return PRINT0.out() end) e('gp tab', function() PRINT0({ 1, x = 'y' }) return (PRINT0.out():gsub('0x%x+', '0x')) end) e('gp limit', function() return PRINT0.limit() end) e('gp limit x', function() local x = PRINT0.limit('x') return x end) e('gp none', function() PRINT0() return PRINT0.out() end) e('gp a none b', function() PRINT0('a') PRINT0() PRINT0('b') return PRINT0.out() end)
e('gp ts', function() PRINT0(setmetatable({}, { __tostring = function() return 'obj' end })) return PRINT0.out() end) e('gp img', function() PRINT0(io.stdout) return (PRINT0.out():gsub('0x%x+', '0x')) end) e('gp keys', function() local o = {} for k, v in pairs(PRINT0) do o[#o + 1] = tostring(k) .. type(v) end table.sort(o) return table.concat(o, ' ') end) e('gp mt', function() local o = {} for k, v in pairs(getmetatable(PRINT0)) do o[#o + 1] = tostring(k) .. type(v) end table.sort(o) return table.concat(o, ' ') end) e('gp nlog', function() nLog('from nlog') return PRINT0.out() end) e('gp dp', function() local r = table.deep_print({ 5 }) return type(r), (PRINT0.out():gsub('0x%x+', '0x')) end) e('gp dd', function() return (table.deep_dump({ 5, a = { b = 1 } }):gsub('0x%x+', '0x')) end) e('gp lim', function() PRINT0.limit(5) PRINT0('abc') PRINT0('de') PRINT0('f') local r = PRINT0.out() PRINT0.limit(4194304) return r end) e('gp big', function() PRINT0(('x'):rep(4194305)) return #PRINT0.out() end)
e('gp nested', function() PRINT0({ { 1 }, 'x' }, 'z') return (PRINT0.out():gsub('0x%x+', '0x')) end) e('gp nl', function() PRINT0('a\n') PRINT0('b\n') return PRINT0.out() end) e('gp num', function() PRINT0(1.0, 1e100, -0.0, 3 // 1) return PRINT0.out() end)
]====], [====[
gp type	4	true | "table" | "table: 0x" | "table"
gp out0	2	true | "string"
gp call	2	true | integer 0
gp out	2	true | "a\0091\9nil"
gp two	2	true | "a\nb"
gp tab	2	true | "{ -- table: 0x\n\9[1] = 1,\n\9x = \"y\",\n}\n"
gp limit	2	true | integer 4194304
gp limit x	2	false | "S:7: bad argument #1 to field 'limit' (number expected, got string)"
gp none	2	true | ""
gp a none b	2	true | "a\n\nb"
gp ts	2	true | "{ -- obj\n}\n"
gp img	2	true | "file (0x)"
gp keys	2	true | "limitfunction outfunction"
gp mt	2	true | "__callfunction"
gp nlog	2	true | ""
gp dp	3	true | "string" | "{ -- table: 0x\n\9[1] = 5,\n}\n"
gp dd	2	true | "{ -- table: 0x\n\9[1] = 5,\n\9a = { -- table: 0x\n\9\9b = 1,\n\9},\n}\n"
gp lim	2	true | "de\nf"
gp nested	2	true | "{ -- table: 0x\n\9[1] = { -- table: 0x\n\9\9[1] = 1,\n\9},\n\9[2] = \"x\",\n}\n\9z"
gp nl	2	true | "a\n\nb\n"
gp num	2	true | "1.0\0091e+100\9-0.0\0093"
]====])

part('os, sys, spin_*, path_*', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
local hx = function(v) return (tostring(v):gsub('0x%x+', '0x'):gsub('%d%d%d+', 'N')) end
e('tmpname', function() local n = os.tmpname() local h = io.open(n) if h then h:close() end return n:gsub('[%w]+$', 'X'), #n, h ~= nil, lfs.attributes(n, 'size') end)
e('tmpname 2', function() return os.tmpname() == os.tmpname(), select('#', os.tmpname()) end)
for _, a in ipairs { 'C', 'POSIX', 'en_US', 'en_US.UTF-8', 'zh_CN.UTF-8', '', 'xx' } do for _, c in ipairs { 'all', 'collate', 'ctype', 'monetary', 'numeric', 'time' } do e('sl ' .. a .. ' ' .. c, function() local r = os.setlocale(a, c) os.setlocale('C') return r end) end end
e('sl nil', function() return os.setlocale(nil), os.setlocale(nil, 'ctype'), os.setlocale(5) end) e('sl tab', function() local x = os.setlocale({}) return x end)
e('sys.port', function() return select('#', sys.port()), sys.port(), sys.port(5) end)
for _, n in ipairs { 'spin_lock', 'spin_unlock', 'spin_trylock' } do e(n .. ' none', function() local x = _G[n]() return x end) e(n .. ' nil', function() local x = _G[n](nil) return x end) e(n .. ' str', function() local x = _G[n]('x') return x end) e(n .. ' tab', function() local x = _G[n]({}) return x end) e(n .. ' bool', function() local x = _G[n](true) return x end) end e('spin line', function() spin_lock() end)
e('file()', function() local x = file() return x end) e('file(p)', function() local x = file(L .. 'nofile') return x end) e('file mt', function() local m = getmetatable(file) return type(m) end) e('sys()', function() local x = sys() return x end)
e('mob', function() return run_with_mobile_sync(function(...) return sys.getuid(), sys.geteuid(), select('#', ...), ... end, 1, nil, 'c') end) e('mob after', function() return sys.getuid(), sys.geteuid() end) e('mob none', function() local x = run_with_mobile_sync() return x end) e('mob str', function() local x = run_with_mobile_sync('echo 1') return x end) e('mob nil', function() local x = run_with_mobile_sync(nil) return x end) e('mob err', function() local x = run_with_mobile_sync(function() error('boom') end) return x end) e('mob err after', function() return sys.geteuid() end) e('mob tab', function() local x = run_with_mobile_sync({}) return x end) e('mob none res', function() return select('#', run_with_mobile_sync(function() end)) end)
e('mlp', function() return maxline_pcall(100, function(a) return a, 2 end, 1) end) e('mlp over', function() return maxline_pcall(10, function() for i = 1, 100 do
 local x = i
 end return 'end' end) end) e('mlp none', function() local x = maxline_pcall() return x end) e('mlp nof', function() local x = maxline_pcall(5) return x end) e('mlp str', function() local x = maxline_pcall('x', print) return x end) e('mlp err', function() return maxline_pcall(100, function() error('in') end) end) e('mlp f1', function() local x = maxline_pcall(print, 5) return x end)
e('lcd', function() local d = lua_closure_dump(function(a) return a + 1 end) return type(d), type(load(d)), load(d)(4) end) e('lcd none', function() local x = lua_closure_dump() return x end) e('lcd str', function() local x = lua_closure_dump('x') return x end) e('lcd c', function() local x = lua_closure_dump(print) return x end) e('lcd up', function() local u = 5 local d = lua_closure_dump(function() return u end) return type(d), pcall(load(d)) end)
e('env', function() local v = get_environ() return type(v), #v > 0, type(v[1]), type(v.HOME) end) e('exe', function() return get_exe_path() == nil, type(get_exe_dir()), type(get_exe_environ()) end) e('mach', function() return math.type(mach_absolute_time()), math.type(mach_absolute_ms()), math.type(mach_absolute_nano()) end)
e('memstr', function() local x = memory_read_str() return x end) e('memw', function() local x = memory_write_str() return x end) e('p2i', function() local x = pointer_to_int() return x end) e('i2p', function() local x = int_to_pointer() return x end) e('i2p v', function() return type(int_to_pointer(4096)), pointer_to_int(int_to_pointer(4096)), hx(int_to_pointer(4096)) end) e('p2i s', function() local x = pointer_to_int('x') return x end) e('p2i i', function() local x = pointer_to_int(5) return x end)
e('home', function() return XXTHomeDirectory() end) e('gca', function() local x = get_call_address() return x end) e('userPath', function() return userPath and userPath() end)
for _, n in ipairs { 'path_add_component', 'path_add_extension', 'path_by_appending_path_component', 'path_by_deleting_last_path_component', 'path_components', 'path_extension', 'path_last_component', 'path_normalize', 'path_remove_extension', 'path_remove_last_component', 'path_resolve_symlinks' } do local f = _G[n] e(n .. ' none', function() local x = f() return x end) e(n .. ' 1', function() return f('/a/b.c/d.txt') end) e(n .. ' 2', function() return f('/a/b.c/d.txt', 'e') end) e(n .. ' rel', function() return f('../x//./y/', '..') end) e(n .. ' empty', function() return f('', '') end) e(n .. ' root', function() return f('/', 'x') end) e(n .. ' tab', function() local x = f({}, {}) return x end) e(n .. ' num', function() return f(5, 6) end) end
]====], [====[
tmpname	5	true | "/tmp/lua_X" | integer 15 | true | integer 0
tmpname 2	3	true | false | integer 1
sl C all	2	true | "C"
sl C collate	2	true | "C"
sl C ctype	2	true | "C"
sl C monetary	2	true | "C"
sl C numeric	2	true | "C"
sl C time	2	true | "C"
sl en_US all	2	true | nil
sl en_US collate	2	true | nil
sl en_US ctype	2	true | nil
sl en_US monetary	2	true | nil
sl en_US numeric	2	true | nil
sl en_US time	2	true | nil
sl zh_CN.UTF-8 all	2	true | nil
sl zh_CN.UTF-8 collate	2	true | nil
sl zh_CN.UTF-8 ctype	2	true | nil
sl zh_CN.UTF-8 monetary	2	true | nil
sl zh_CN.UTF-8 numeric	2	true | nil
sl zh_CN.UTF-8 time	2	true | nil
sl xx all	2	true | nil
sl xx collate	2	true | nil
sl xx ctype	2	true | nil
sl xx monetary	2	true | nil
sl xx numeric	2	true | nil
sl xx time	2	true | nil
sl nil	4	true | "C" | "C" | nil
sl tab	2	false | "S:10: bad argument #1 to 'setlocale' (string expected, got table)"
sys.port	4	true | integer 1 | integer 46952 | integer 46952
spin_lock none	2	false | "S:12: bad argument #1 to '?' (number expected, got no value)"
spin_lock nil	2	false | "S:12: bad argument #1 to '?' (number expected, got nil)"
spin_lock str	2	false | "S:12: bad argument #1 to '?' (number expected, got string)"
spin_lock tab	2	false | "S:12: bad argument #1 to '?' (number expected, got table)"
spin_lock bool	2	false | "S:12: bad argument #1 to '?' (number expected, got boolean)"
spin_unlock none	2	false | "S:12: bad argument #1 to '?' (number expected, got no value)"
spin_unlock nil	2	false | "S:12: bad argument #1 to '?' (number expected, got nil)"
spin_unlock str	2	false | "S:12: bad argument #1 to '?' (number expected, got string)"
spin_unlock tab	2	false | "S:12: bad argument #1 to '?' (number expected, got table)"
spin_unlock bool	2	false | "S:12: bad argument #1 to '?' (number expected, got boolean)"
spin_trylock none	2	false | "S:12: bad argument #1 to '?' (number expected, got no value)"
spin_trylock nil	2	false | "S:12: bad argument #1 to '?' (number expected, got nil)"
spin_trylock str	2	false | "S:12: bad argument #1 to '?' (number expected, got string)"
spin_trylock tab	2	false | "S:12: bad argument #1 to '?' (number expected, got table)"
spin_trylock bool	2	false | "S:12: bad argument #1 to '?' (number expected, got boolean)"
spin line	2	false | "S:12: bad argument #1 to 'spin_lock' (number expected, got no value)"
file()	2	false | "S:13: bad argument #1(path) to global 'file' (string expected, got no value)"
file(p)	2	true | {__file_name__meta="/var/mobile/Media/1ferver/log/nofile"}
file mt	2	true | "table"
sys()	2	false | "S:13: attempt to call a table value (global 'sys')"
mob none	2	false | "S:14: bad argument #1 to 'run_with_mobile_sync' (function expected, got no value)"
mob str	2	false | "S:14: bad argument #1 to 'run_with_mobile_sync' (function expected, got string)"
mob nil	2	false | "S:14: bad argument #1 to 'run_with_mobile_sync' (function expected, got nil)"
mob err	2	true | false
mob tab	2	false | "S:14: bad argument #1 to 'run_with_mobile_sync' (function expected, got table)"
mob none res	2	true | integer 1
mlp	4	true | true | integer 1 | integer 2
mlp over	3	true | false | "S:15: too many line (max 10)"
mlp none	2	false | "S:17: bad argument #1 to global 'maxline_pcall' (number expected, got no value)"
mlp nof	2	false | "S:17: bad argument #2 to global 'maxline_pcall' (function expected, got no value)"
mlp str	2	false | "S:17: bad argument #1 to global 'maxline_pcall' (number expected, got string)"
mlp err	3	true | false | "S:17: in"
mlp f1	2	false | "S:17: bad argument #1 to global 'maxline_pcall' (number expected, got function)"
lcd	4	true | "string" | "function" | integer 5
lcd none	2	false | "S:18: bad argument #1 to global 'lua_closure_dump' (function expected, got no value)"
lcd str	2	false | "S:18: bad argument #1 to global 'lua_closure_dump' (function expected, got string)"
env	5	true | "table" | true | "string" | "nil"
exe	4	true | false | "string" | "table"
mach	4	true | "integer" | "float" | "integer"
memstr	2	false | "S:20: bad argument #1 to 'memory_read_str' (userdata expected, got no value)"
memw	2	false | "S:20: bad argument #1 to 'memory_write_str' (userdata expected, got no value)"
p2i	2	false | "S:20: bad argument #1 to 'pointer_to_int' (userdata expected, got no value)"
i2p	2	false | "S:20: bad argument #1 to 'int_to_pointer' (number expected, got no value)"
i2p v	4	true | "userdata" | integer 4096 | "userdata: 0x"
p2i s	2	false | "S:20: bad argument #1 to 'pointer_to_int' (userdata expected, got string)"
p2i i	2	true | integer 5
gca	2	true | ""
path_add_component none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_add_component 2	2	true | "/a/b.c/d.txt/e"
path_add_component rel	2	true | "../x/./y/.."
path_add_component empty	2	true | ""
path_add_component root	2	true | "/x"
path_add_component tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_add_component num	2	true | "5/6"
path_add_extension none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_add_extension 2	2	true | "/a/b.c/d.txt.e"
path_add_extension rel	2	true | nil
path_add_extension empty	2	true | ""
path_add_extension root	2	true | nil
path_add_extension tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_add_extension num	2	true | "5.6"
path_by_appending_path_component none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_by_appending_path_component 2	2	true | "/a/b.c/d.txt/e"
path_by_appending_path_component rel	2	true | "../x/./y/.."
path_by_appending_path_component empty	2	true | ""
path_by_appending_path_component root	2	true | "/x"
path_by_appending_path_component tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_by_appending_path_component num	2	true | "5/6"
path_by_deleting_last_path_component none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_by_deleting_last_path_component 1	2	true | "/a/b.c"
path_by_deleting_last_path_component 2	2	true | "/a/b.c"
path_by_deleting_last_path_component rel	2	true | "../x/."
path_by_deleting_last_path_component empty	2	true | ""
path_by_deleting_last_path_component root	2	true | "/"
path_by_deleting_last_path_component tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_by_deleting_last_path_component num	2	true | ""
path_components none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_components 1	2	true | {1="/",2="a",3="b.c",4="d.txt"}
path_components 2	2	true | {1="/",2="a",3="b.c",4="d.txt"}
path_components rel	2	true | {1="..",2="x",3=".",4="y",5="/"}
path_components empty	2	true | {}
path_components root	2	true | {1="/"}
path_components tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_components num	2	true | {1="5"}
path_extension none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_extension 1	2	true | "txt"
path_extension 2	2	true | "txt"
path_extension rel	2	true | ""
path_extension empty	2	true | ""
path_extension root	2	true | ""
path_extension tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_extension num	2	true | ""
path_last_component none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_last_component 1	2	true | "d.txt"
path_last_component 2	2	true | "d.txt"
path_last_component rel	2	true | "y"
path_last_component empty	2	true | ""
path_last_component root	2	true | "/"
path_last_component tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_last_component num	2	true | "5"
path_normalize none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_normalize 1	2	true | "/a/b.c/d.txt"
path_normalize 2	2	true | "/a/b.c/d.txt"
path_normalize rel	2	true | "../x/y"
path_normalize empty	2	true | ""
path_normalize root	2	true | "/"
path_normalize tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_normalize num	2	true | "5"
path_remove_extension none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_remove_extension 1	2	true | "/a/b.c/d"
path_remove_extension 2	2	true | "/a/b.c/d"
path_remove_extension rel	2	true | "../x/./y"
path_remove_extension empty	2	true | ""
path_remove_extension root	2	true | "/"
path_remove_extension tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_remove_extension num	2	true | "5"
path_remove_last_component none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_remove_last_component 1	2	true | "/a/b.c"
path_remove_last_component 2	2	true | "/a/b.c"
path_remove_last_component rel	2	true | "../x/."
path_remove_last_component empty	2	true | ""
path_remove_last_component root	2	true | "/"
path_remove_last_component tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_remove_last_component num	2	true | ""
path_resolve_symlinks none	2	false | "S:22: bad argument #1 to 'f' (string expected, got no value)"
path_resolve_symlinks 1	2	true | "/a/b.c/d.txt"
path_resolve_symlinks 2	2	true | "/a/b.c/d.txt"
path_resolve_symlinks rel	2	true | "../x/y"
path_resolve_symlinks empty	2	true | ""
path_resolve_symlinks root	2	true | "/"
path_resolve_symlinks tab	2	false | "S:22: bad argument #1 to 'f' (string expected, got table)"
path_resolve_symlinks num	2	true | "5"
]====])

part('file(path), maxline_pcall, extensions', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
local P = L .. 'cx_f1' local f = file(P)
e('mt', function() local m = getmetatable(f) local o = {} for k, v in pairs(m) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' '), m == getmetatable(file(P)), type(m.__index), m.__index == file end) e('file mt', function() local m = getmetatable(file) local o = {} for k, v in pairs(m) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return table.concat(o, ' ') end)
e('idx', function() local m = getmetatable(f) local i = m.__index if type(i) ~= 'table' then return type(i) end local o = {} for k, v in pairs(i) do o[#o + 1] = tostring(k) .. ':' .. type(v) end table.sort(o) return #o, table.concat(o, ' ') end) for _, n in ipairs { 'appends', 'reads', 'writes', 'path', 'open', 'close', 'read', 'write', 'lines', 'name', 'exists', 'size', 'zip' } do e('f.' .. n, function() return type(f[n]) end) end
e('tostring', function() return tostring(f):gsub('0x%x+', '0x'), tostring(file):sub(1, 6) end) e('eq', function() return f == file(P), f == P end) e('..', function() return f .. 'x' end) e('#', function() return #f end)
for _, a in ipairs { 5, '', 'rel', L, L .. 'nofile' } do e('file(' .. tostring(a) .. ')', function() local x = file(a) return x end) end for _, a in ipairs { {}, true, print } do e('file bad ' .. type(a), function() local x = file(a) return x end) end e('file nil', function() local x = file(nil) return x end) e('file two', function() local x = file(P, 'w') return x end) e('file f', function() local x = file(f) return x end)
e('exists0', function() return f:exists() end) e('reads0', function() return f:reads() end) e('writes', function() return f:writes('one\ntwo\nthree') end) e('reads', function() return f:reads() end) e('exists', function() return f:exists() end) e('size', function() return f:size() end) e('appends', function() return f:appends('\nfour') end) e('get_line', function() return f:get_line(2) end) e('get_lines', function() return f:get_lines() end) e('line_count', function() return f:line_count() end) e('set_line', function() return f:set_line(1, 'ONE') end) e('insert_line', function() return f:insert_line(1, 'zero') end) e('insert_lines', function() return f:insert_lines(1, { 'a', 'b' }) end) e('remove_line', function() return f:remove_line(1) end) e('set_lines', function() return f:set_lines({ 'x', 'y' }) end) e('reads2', function() return f:reads() end)
e('md5', function() return f:md5(), f:sha1(), f:crc32() end) e('sha256', function() return f:sha256() end) e('is_file', function() return f:is_file(), f:is_dir(), f:is_symlink() end) e('perm', function() return f:is_readable(), f:is_writable(), f:is_executable(), f:is_deletable() end) e('attrs', function() local a = f:attrs() return type(a), type(a) == 'table' and a.mode, type(a) == 'table' and a.size end) e('lattrs', function() return type(f:lattrs()) end) e('touch', function() return f:touch() end) e('list', function() return f:list() end) e('mkdir_p', function() return f:mkdir_p() end) e('path', function() return f.path end) e('currentdir', function() return f:currentdir() end)
e('path()', function() return f:path() end) e('last', function() return f:last_component() end) e('p.last', function() return f.path:last_component() end) e('p.last2', function() return f.path.last_component(f) end) e('meta', function() return f.__file_name__meta end) e('unknown', function() return f.nothing end) e('unknown()', function() return f:nothing() end) e('set', function() f.x = 5 return f.x end)
e('copy', function() return f:copy(L .. 'cx_f2'), file.reads(L .. 'cx_f2') end) e('file.reads(f)', function() local x = file.reads(f) return x end) e('file.size(f)', function() local x = file.size(f) return x end) e('io.open(f)', function() local x = io.open(f) return x end) e('string arg', function() local x = file.reads(P) return x end) e('extra', function() return f:reads('a', 'b') end) e('bad arg', function() local x = f:writes() return x end) e('bad arg2', function() local x = f:get_line('x') return x end) e('bad arg3', function() local x = f:writes({}) return x end) e('dot', function() local x = f.reads() return x end) e('dot other', function() local x = f.reads('x') return x end) e('copy bad', function() local x = f:copy() return x end)
e('changed name', function() local g = file(P) g.__file_name__meta = L .. 'cx_f2' return g:exists(), g:reads() end) e('dir', function() return file(L):is_dir(), type(file(L):list()) end) e('noext', function() return file('x').path.extension end)
os.remove('/var/mobile/Media/1ferver/log/cx_f1') os.remove('/var/mobile/Media/1ferver/log/cx_f2')
-- maxline_pcall: which line fails
for n = 0, 7 do e('ml ' .. n, function() local at = {} local r = table.pack(maxline_pcall(n, function()
 at[1] = 1
 at[2] = 2
 at[3] = 3
 at[4] = 4
 return 'fin' end)) return #at, r[1], r[2] end) end e('ml ok', function() local x = 0 for i = 1, 3 do x = x + 1 end return x end) e('ml "5"', function() return maxline_pcall('5', function() return 1 end) end) e('ml 5.5', function() return maxline_pcall(5.5, function() return 1 end) end) e('ml -1', function() return maxline_pcall(-1, function() return 1 end) end) e('ml args', function() return maxline_pcall(50, function(...) return select('#', ...), ... end, nil, 2, nil) end) e('ml call', function() return maxline_pcall(50, setmetatable({}, { __call = function() return 1 end })) end) e('ml C', function() return maxline_pcall(5, math.floor, 5.5) end) e('ml nested fn', function() local function g()
 local a = 1
 local b = 2
 return a + b end return maxline_pcall(3, function()
 g()
 g() return 'ok' end) end)
for _, x in ipairs { 'txt', '.txt', '..', '.', '', 'a/b', '/', ' ', 'a.b', 'tar.gz', '\0', 'é' } do e('ext ' .. x, function() return path_add_extension('/a/b', x), file.path.add_extension('/a/b', x), path_add_extension('/a/b/', x), path_add_extension('', x), path_add_extension('/', x) end) end
]====], [====[
mt	5	true | "__index:table appends:function attrs:function chdir:function copy:function crc32:function …661" | true | "table" | false
file mt	2	true | "__call:function"
idx	3	true | integer 39 | "__index:table appends:function attrs:function chdir:function copy:function crc32:function …661"
f.appends	2	true | "function"
f.reads	2	true | "function"
f.writes	2	true | "function"
f.path	2	true | "nil"
f.open	2	true | "nil"
f.close	2	true | "nil"
f.read	2	true | "nil"
f.write	2	true | "nil"
f.lines	2	true | "nil"
f.name	2	true | "nil"
f.exists	2	true | "function"
f.size	2	true | "function"
f.zip	2	true | "function"
tostring	3	true | "table: 0x" | "table:"
eq	3	true | false | false
..	2	false | "S:9: attempt to concatenate a table value (upvalue 'f')"
#	2	true | integer 0
file(5)	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got number)"
file()	2	true | {__file_name__meta=""}
file(rel)	2	true | {__file_name__meta="rel"}
file(/var/mobile/Media/1ferver/log/)	2	true | {__file_name__meta="/var/mobile/Media/1ferver/log/"}
file(/var/mobile/Media/1ferver/log/nofile)	2	true | {__file_name__meta="/var/mobile/Media/1ferver/log/nofile"}
file bad table	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got table)"
file bad boolean	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got boolean)"
file bad function	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got function)"
file nil	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got nil)"
file two	2	true | {__file_name__meta="/var/mobile/Media/1ferver/log/cx_f1"}
file f	2	false | "S:10: bad argument #1(path) to global 'file' (string expected, got table)"
writes	2	true | true
reads	2	true | "one\ntwo\nthree"
exists	2	true | "file"
size	2	true | integer 13
appends	2	true | true
get_line	2	true | "two"
get_lines	2	true | {1="one",2="two",3="three",4="four"}
line_count	2	true | integer 4
set_line	2	true | true
insert_line	2	true | true
insert_lines	2	true | true
remove_line	3	true | true | "a"
set_lines	2	true | true
reads2	2	true | "x\13\ny"
md5	4	true | "e65975bbb212f40b0b9224d0ed17136d" | "c17a587f1d5e6d0ea62dd0437bed8f3f7a39eafc" | integer 1411507502
sha256	2	true | "b81d54de3d39c210c9579f8b7f4c0cf68d4394a068c150ae6d2556371675b32d"
is_file	4	true | true | false | false
perm	5	true | true | true | false | true
attrs	4	true | "table" | "file" | integer 4
lattrs	2	true | "table"
touch	2	true | true
list	3	true | nil | "Not a directory"
path	2	true | nil
path()	2	false | "S:13: attempt to call a nil value (method 'path')"
last	2	false | "S:13: attempt to call a nil value (method 'last_component')"
p.last	2	false | "S:13: attempt to index a nil value (field 'path')"
p.last2	2	false | "S:13: attempt to index a nil value (field 'path')"
meta	2	true | "/var/mobile/Media/1ferver/log/cx_f1"
unknown	2	true | nil
unknown()	2	false | "S:13: attempt to call a nil value (method 'nothing')"
set	2	true | integer 5
copy	3	true | true | "x\13\ny"
file.reads(f)	2	true | "x\13\ny"
file.size(f)	2	true | integer 4
io.open(f)	2	false | "S:14: bad argument #1 to 'open' (string expected, got table)"
string arg	2	true | "x\13\ny"
extra	2	true | "x\13\ny"
bad arg	2	false | "S:14: bad argument #2(data) to method 'writes' (string expected, got no value)"
bad arg2	2	false | "S:14: bad argument #2(line_number) to method 'get_line' (integer expected, got string)"
bad arg3	2	false | "S:14: bad argument #2(data) to method 'writes' (string expected, got table)"
dot	2	false | "S:14: bad argument #1(file_name) to field 'reads' (string expected, got no value)"
dot other	2	true | nil
copy bad	2	false | "S:14: bad argument #2(dst_path) to method 'copy' (string expected, got no value)"
changed name	3	true | "file" | "x\13\ny"
dir	3	true | true | "table"
noext	2	false | "S:15: attempt to index a nil value (field 'path')"
ml 0	4	true | integer 0 | false | "S:19: too many line (max 0)"
ml 1	4	true | integer 1 | false | "S:20: too many line (max 1)"
ml 2	4	true | integer 2 | false | "S:21: too many line (max 2)"
ml 3	4	true | integer 3 | false | "S:22: too many line (max 3)"
ml 4	4	true | integer 4 | false | "S:23: too many line (max 4)"
ml 5	4	true | integer 4 | true | "fin"
ml 6	4	true | integer 4 | true | "fin"
ml 7	4	true | integer 4 | true | "fin"
ml ok	2	true | integer 3
ml "5"	3	true | true | integer 1
ml 5.5	3	true | true | integer 1
ml -1	3	true | false | "S:23: too many line (max -1)"
ml args	6	true | true | integer 3 | nil | integer 2 | nil
ml C	3	true | true | integer 5
ml nested fn	3	true | false | "S:26: too many line (max 3)"
ext txt	6	true | "/a/b.txt" | "/a/b.txt" | "/a/b.txt" | nil | nil
ext .txt	6	true | "/a/b..txt" | "/a/b..txt" | "/a/b..txt" | nil | nil
ext ..	6	true | nil | nil | nil | nil | nil
ext .	6	true | nil | nil | nil | nil | nil
ext 	6	true | "/a/b" | "/a/b" | "/a/b/" | "" | "/"
ext a/b	6	true | nil | nil | nil | nil | nil
ext /	6	true | nil | nil | nil | nil | nil
ext  	6	true | nil | nil | nil | nil | nil
ext a.b	6	true | "/a/b.a.b" | "/a/b.a.b" | "/a/b.a.b" | nil | nil
ext tar.gz	6	true | "/a/b.tar.gz" | "/a/b.tar.gz" | "/a/b.tar.gz" | nil | nil
ext é	6	true | "/a/b.é" | "/a/b.é" | "/a/b.é" | nil | nil
]====])

part('file(path) as an argument', [====[
local f = file(L .. 'cx_g1')
local o = {} for k in pairs(getmetatable(f)) do o[#o + 1] = tostring(k) end table.sort(o) for i = 1, #o, 8 do print('fm ' .. i, table.concat(o, ' ', i, math.min(i + 7, #o))) end
local m = getmetatable(f) for k, v in pairs(file) do if m[k] ~= v then print('not same ' .. k, type(v), type(m[k])) end end
local a, b = file(L .. 'cx_g1'), file(L .. 'cx_g2')
t('w', a.writes, a, 'data') t('copy obj', a.copy, a, b) t('copy str,obj', file.copy, L .. 'cx_g1', b) t('exists b', b.exists, b) t('link obj', a.link, a, L .. 'cx_g3') t('link obj2', a.link, a, b) t('zip', function() return file(L .. 'cx_g4.zip'):zip(L .. 'cx_g1') end) t('zip obj', function() return file(L .. 'cx_g4.zip'):zip(a) end) t('zip obj src', function() return file.zip(L .. 'cx_g5.zip', a) end) t('unzip', function() return file(L .. 'cx_g4.zip'):unzip(L .. 'cx_gd') end) t('move', function() return file(L .. 'cx_g2'):move(L .. 'cx_g6') end) t('move obj', function() return file(L .. 'cx_g6'):move(file(L .. 'cx_g7')) end)
t('chdir', function() local c = file.currentdir() local r = table.pack(file(L):chdir()) local n = file.currentdir() file.chdir(c) return r[1], n, file.currentdir() end) t('find', function() return type(file.find), file(L):find('cx_g1') end)
for _, x in ipairs { 'file.path.last_component', 'path_last_component', 'lfs.attributes', 'file_manager.is_readable', 'json.load', 'plist.read', 'image.load_file', 'dofile', 'loadfile', 'io.lines', 'sys.mtime', 'sys.stat' } do local g = load('return ' .. x)() t('obj ' .. x, g, a) end
t('obj plain table', file.reads, { __file_name__meta = L .. 'cx_g1' }) t('obj empty', file.reads, {}) t('obj num', file.reads, { __file_name__meta = 5 }) t('obj ret', file.exists, { __file_name__meta = L .. 'cx_g1' }) t('obj mt', file.reads, setmetatable({}, { __index = { __file_name__meta = L .. 'cx_g1' } }))
for _, k in ipairs { 'appends', 'attrs', 'chdir', 'crc32', 'get_line', 'is_dir', 'is_readable', 'lattrs', 'list', 'md5', 'mkdir_p', 'touch', 'size', 'exists', 'copy', 'link', 'zip', 'unzip' } do t('tab ' .. k, function() local x = file[k]({}, {}) return x end) end
os.remove('/var/mobile/Media/1ferver/log/cx_g1') os.remove('/var/mobile/Media/1ferver/log/cx_g2') os.remove('/var/mobile/Media/1ferver/log/cx_g3') os.remove('/var/mobile/Media/1ferver/log/cx_g4.zip') os.remove('/var/mobile/Media/1ferver/log/cx_g5.zip') os.remove('/var/mobile/Media/1ferver/log/cx_g6') os.remove('/var/mobile/Media/1ferver/log/cx_g7') os.remove('/var/mobile/Media/1ferver/log/cx_gd/cx_g1') lfs.rmdir('/var/mobile/Media/1ferver/log/cx_gd') print('left', file.exists(L .. 'cx_g1'), file.exists(L .. 'cx_gd'))
]====], [====[
fm 1	__index appends attrs chdir copy crc32 currentdir exists
fm 9	get_line get_lines insert_line insert_lines is_deletable is_dir is_executable is_file
fm 17	is_readable is_symlink is_writable lattrs line_count link list md5
fm 25	mkdir_p move reads remove remove_line set_line set_lines sha1
fm 33	sha256 sha512 size touch unzip writes zip
not same find	function	nil
not same path	table	nil
w	true | true
copy obj	true | true
copy str,obj	true | false | "Target exists"
exists b	true | "file"
link obj	true | true
link obj2	true | nil | "File exists" | integer 17
zip	true | true
zip obj	true | true
zip obj src	true | true
unzip	true | true
move	true | true
move obj	true | true
find	false | "[string \"\"]:10: attempt to call a nil value (method 'find')"
obj file.path.last_component	false | "bad argument #1 to 'path_last_component' (string expected, got table)"
obj path_last_component	false | "bad argument #1 to 'path_last_component' (string expected, got table)"
obj lfs.attributes	false | "bad argument #1 to 'lfs.attributes' (string expected, got table)"
obj file_manager.is_readable	true | true
obj plist.read	false | "bad argument #1 to 'plist.read' (string expected, got table)"
obj image.load_file	false | "bad argument #1 to 'image.load_file' (string expected, got table)"
obj dofile	false | "bad argument #1 to 'dofile' (string expected, got table)"
obj loadfile	false | "bad argument #1 to 'loadfile' (string expected, got table)"
obj io.lines	false | "bad argument #1 to 'io.lines' (string expected, got table)"
obj plain table	false | "bad argument #1(file_name) to 'file.reads' (string expected, got table)"
obj empty	false | "bad argument #1(file_name) to 'file.reads' (string expected, got table)"
obj num	false | "bad argument #1(file_name) to 'file.reads' (string expected, got table)"
obj ret	false | "bad argument #1(file_name) to 'file.exists' (string expected, got table)"
obj mt	false | "bad argument #1(file_name) to 'file.reads' (string expected, got table)"
tab appends	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab attrs	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab chdir	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab crc32	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab get_line	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab is_dir	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab is_readable	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab lattrs	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab md5	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab mkdir_p	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab touch	false | "[string \"\"]:13: bad argument #1(path) to field '?' (string expected, got table)"
tab size	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab exists	false | "[string \"\"]:13: bad argument #1(file_name) to field '?' (string expected, got table)"
tab copy	false | "[string \"\"]:13: bad argument #1(src_path) to field '?' (string expected, got table)"
tab link	false | "[string \"\"]:13: bad argument #1(src_path) to field '?' (string expected, got table)"
tab zip	false | "[string \"\"]:13: bad argument #1(zip_path) to field '?' (string expected, got table)"
tab unzip	false | "[string \"\"]:13: bad argument #1(zip_path) to field '?' (string expected, got table)"
]====])

part('dpopen', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- the shell of the jailbreak with echo, cat, exit; no files are touched
local D = dpopen
local SH = SHELL_EXE_PATH print('SH', (SH:gsub('jbroot%-%w+', 'jbroot-X'))) local function sh(c) return D.start(SH, '-c', c) end
local hx = function(v) return (tostring(v):gsub('0x%x+', '0x'):gsub('%d%d%d+', 'N')) end
local function all(...) return select('#', ...), ... end
e('read', function() local p = sh('echo hi; echo two; echo three') return p:read('l'), p:read('L'), p:read('a'), p:read('l'), p:read('a'), all(p:close()) end)
e('cat', function() local q = sh('cat') local w = table.pack(q:write('abc\n', 5, '\nlast')) return w.n, w[1] == q, all(D.wclose(q)) end)
e('cat full', function() local q = sh('cat') q:write('abc\n', 5, '\nlast') q:wclose() return q:read('a'), all(D.close(q)) end) e('cat flush', function() local q = sh('cat') q:write('abc\n') q:flush() local a = q:read('l') q:write('def\n') q:flush() local b = q:read('l') q:wclose() return a, b, q:read('l'), all(q:close()) end) e('cat no flush', function() local q = sh('cat') q:write('abc\n') local a = q:read('l') return a, all(q:close()) end)
e('lines', function() local q = sh('echo a; echo b') local o = {} for l in q:lines() do o[#o + 1] = l end return o, all(q:close()) end) e('n', function() local q = sh('echo 12345 77 abc') return q:read(3), q:read('n'), q:read('n'), q:read(100), q:read(1), all(q:close()) end) e('default', function() local q = sh('echo one; echo two') return q:read(), q:read('L'), q:read(), all(q:close()) end)
e('write closed', function() local q = sh('cat') q:wclose() local r = table.pack(q:write('x')) local f = table.pack(q:flush()) q:close() return r.n, r[1] == q, r[2], f.n, f[1] == q, f[2], f[3] end) e('wclose twice', function() local q = sh('cat') return all(q:wclose()), all(q:wclose()), all(q:close()) end)
e('exit 3', function() local q = sh('exit 3') return all(q:close()) end) e('kill', function() local q = sh('kill -9 $$') return all(q:close()) end) e('stderr', function() local q = sh('echo err 1>&2; echo out') return q:read('a'), all(q:close()) end)
e('nonblock', function() local q = sh('sleep 0.4; echo late') local s = table.pack(D.setnonblock(q, true)) local a = table.pack(q:read('l')) sys.msleep(700) local b = table.pack(q:read('l')) return s.n, s[1], a.n, a[1], a[2], a[3], b.n, b[1], b[2], all(q:close()) end) e('nonblock off', function() local q = sh('sleep 0.2; echo late') return all(q:setnonblock(false)), q:read('l'), all(q:close()) end) e('nb nil', function() local q = sh('true') local x = q:setnonblock(nil) return x end)
e('close running', function() local t0 = sys.mtime() local q = sh('sleep 0.5; echo x') local r = table.pack(q:close()) return r.n, r[1], r[2], r[3], sys.mtime() - t0 < 450 and 'at once' or 'waited' end)
e('fd', function() local q = sh('cat') return all(q:getfd()) end) e('fd/pid args', function() local q = sh('cat') return D.getpid(q) == q:getpid(), D.getfd(q) == q:getfd(), q:getpid() > 1 end)
e('io funcs', function() return D.isdpopen(io.stdout), pcall(D.getpid, io.stdout) end) e('io fd', function() return pcall(D.getfd, io.stdout) end) e('io wclose', function() return pcall(function() local f = io.open(SH, 'r') local a, b, c = D.wclose(f) f:close() return a, b, c end) end) e('io close', function() local f = io.open(SH, 'r') return all(D.close(f)) end) e('is after', function() local q = sh('true') q:close() return D.isdpopen(q), hx(q) end) e('closed fns', function() local q = sh('true') q:close() return pcall(D.getpid, q) end) e('closed fd', function() local q = sh('true') q:close() return pcall(q.getfd, q) end) e('closed wc', function() local q = sh('true') q:close() return pcall(q.wclose, q) end)
e('start bad', function() return all(D.start('/no/such/program')) end) e('start num', function() return all(D.start(5)) end) e('start args', function() local q = D.start(SH, '-c', 'echo $0 $1 $2', 'zero', 5, 'two words') return q:read('a'), q:close() end) e('start tabarg', function() local q = D.start(SH, {}) return q end) e('start nilarg', function() local q = D.start(SH, '-c', nil) return q end) e('seek', function() local q = sh('echo x') return all(q:seek('set', 0)) end) e('setvbuf', function() local q = sh('echo x') return all(q:setvbuf('no')) end)
e('env', function() local q = sh('echo $HOME; pwd') return q:read('a') end) e('popen kinds', function() local q = io.popen('echo x') local a, b = pcall(D.isdpopen, q) local c, d = pcall(D.getpid, q) q:close() return a, b, c, type(d) end) e('big', function() local q = sh('cat') local s = ('0123456789'):rep(500) q:write(s) q:wclose() return #q:read('a'), all(q:close()) end)
]====], [====[
read	10	true | "hi" | "two\n" | "three\n" | nil | "" | integer 3 | true | "exit" | integer 0
cat	7	true | integer 1 | true | integer 3 | true | "exit" | integer 0
cat full	6	true | "abc\n5\nlast" | integer 3 | true | "exit" | integer 0
cat flush	8	true | "abc" | "def" | nil | integer 3 | true | "exit" | integer 0
cat no flush	6	true | "abc" | integer 3 | true | "exit" | integer 0
lines	6	true | {1="a",2="b"} | integer 3 | true | "exit" | integer 0
n	10	true | "123" | integer 45 | integer 77 | " abc\n" | nil | integer 3 | true | "exit" | integer 0
default	8	true | "one" | "two\n" | nil | integer 3 | true | "exit" | integer 0
write closed	8	true | integer 1 | true | nil | integer 3 | false | "Broken pipe" | integer 32
wclose twice	7	true | integer 3 | integer 3 | integer 3 | true | "exit" | integer 0
exit 3	5	true | integer 3 | nil | "exit" | integer 3
kill	5	true | integer 3 | nil | "signal" | integer 9
stderr	6	true | "out\n" | integer 3 | true | "exit" | integer 0
nonblock off	7	true | integer 1 | "late" | integer 3 | true | "exit" | integer 0
nb nil	2	false | "S:17: bad argument #1 to 'setnonblock' (boolean expected, got nil)"
fd/pid args	4	true | true | true | true
io funcs	4	true | false | true | integer 0
io fd	3	true | true | integer 1
is after	3	true | false | "file (closed)"
closed fns	3	true | true | integer 0
closed fd	3	true | true | integer -1
closed wc	5	true | true | nil | "Bad file descriptor" | integer 9
start bad	5	true | integer 3 | nil | "/no/such/program: No such file or directory" | integer 2
start num	5	true | integer 3 | nil | "5: No such file or directory" | integer 2
start args	5	true | "zero 5 two words\n" | true | "exit" | integer 0
start tabarg	2	false | "S:21: bad argument #2 to 'start' (string expected, got table)"
start nilarg	2	false | "S:21: bad argument #3 to 'start' (string expected, got nil)"
setvbuf	3	true | integer 1 | true
popen kinds	5	true | true | true | true | "number"
big	6	true | integer 5000 | integer 3 | true | "exit" | integer 0
]====])

part('starting programs: arguments; os.run; sys.task', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- commands: echo, cat, exit, sleep; start and launch functions with missing or wrong arguments only (they raise before anything starts)
local D, SH = dpopen, SHELL_EXE_PATH local function sh(c) return D.start(SH, '-c', c) end
local function v(...) return select('#', ...), ... end local function clean(m) return (tostring(m):gsub('/private/var/containers/Bundle/Application/%.jbroot%-%w+', 'JB'):gsub('0x%x+', '0x')) end
e('wclose vals', function() local q = sh('cat') return v(q:wclose()) end) e('wclose twice', function() local q = sh('cat') q:wclose() return v(q:wclose()) end) e('wclose exit3', function() local q = sh('exit 3') return v(q:wclose()) end) e('close vals', function() local q = sh('exit 3') q:wclose() return v(q:close()) end)
local bad = { none = table.pack(), ['nil'] = table.pack(nil), tab = table.pack({}), bool = table.pack(true) }
for _, n in ipairs { 'start_daemon', 'start_cmd_daemon', 'start_daemon_write', 'root_start', 'fork_dostring', 'launch_remove', 'launch_start_lua_daemon', 'launch_stop_lua_daemon' } do for _, k in ipairs { 'none', 'nil', 'tab', 'bool' } do local a = bad[k] e(n .. ' ' .. k, function() local x = _G[n](table.unpack(a, 1, a.n)) return x end) end end
for _, k in ipairs { 'none', 'nil', 'bool' } do local a = bad[k] e('launch_submit ' .. k, function() local x = launch_submit(table.unpack(a, 1, a.n)) return x end) end
e('kac tab', function() local x = kill_all_children({}) return x end) e('kac bool', function() local x = kill_all_children(true) return x end) e('kac str', function() local x = kill_all_children('x') return x end)
for _, n in ipairs { 'nohup', 'signal', 'task', 'task0', 'dlopen', 'remove_all_xattrs', 'setuid', 'seteuid', 'setgid', 'setegid', 'setpgid', 'lchmod', 'lchown', 'chmod', 'set_language', 'set_locale' } do for _, k in ipairs { 'none', 'nil', 'tab' } do if not (n == 'nohup' and k ~= 'tab') and not (n == 'setpgid' and k ~= 'tab') then local a = bad[k] e('sys.' .. n .. ' ' .. k, function() local x = sys[n](table.unpack(a, 1, a.n)) return x end) end end end
-- os.run with a limit
e('run', function() return v(os.run('echo out; echo err >&2; exit 3')) end) e('run lim', function() local t0 = sys.mtime() local r = table.pack(os.run('echo a; sleep 2; echo b', 0.5)) local d = sys.mtime() - t0 return r.n, r[1], r[2], r[3], r[4], r[5], d < 1500 and 'cut' or 'full' end) e('run lim1', function() local t0 = sys.mtime() local r = table.pack(os.run('echo a; sleep 2; echo b', 1)) local d = sys.mtime() - t0 return r.n, r[1], r[2], r[3], r[4], r[5], d < 1500 and 'cut' or 'full' end) e('run lim 5000', function() local t0 = sys.mtime() local r = table.pack(os.run('echo a', 5000)) return r.n, r[1], r[2], r[3], r[4], r[5] end) e('run lim0', function() return v(os.run('echo a', 0)) end) e('run lim-1', function() return v(os.run('echo a', -1)) end) e('run lim s', function() local x = os.run('echo a', 'x') return x end) e('run lim t', function() local x = os.run('echo a', {}) return x end) e('run none', function() local x = os.run() return x end) e('run nil', function() local x = os.run(nil) return x end) e('run 3', function() return v(os.run('cat', nil, 'input')) end) e('run 2s', function() return v(os.run('cat', 'input')) end)
e('ping', function() return v(xxtouch_ping()) end) e('toast none', function() local x = local_toast() return x end) e('toast tab', function() local x = local_toast({}) return x end) e('pose none', function() local x = local_pose() return x end) e('pose tab', function() local x = local_pose({}) return x end) e('msgtest?', function() return type(msgtest) end)
-- sys.task
local E = jbroot('/bin/echo') e('echo?', function() return file.exists(E), file.exists(jbroot('/usr/bin/echo')), file.exists(jbroot('/bin/cat')), file.exists(jbroot('/usr/bin/cat')) end)
e('task obj', function() local k = sys.task(SH, '-c', 'echo x') local m = getmetatable(k) return type(k), clean(k), type(m), k:pid(), k:is_running() end) e('task mt', function() local k = sys.task(SH) local m = debug.getmetatable(k) local o = {} for a, b in pairs(m) do o[#o + 1] = tostring(a) .. ':' .. type(b) .. (type(b) == 'string' and b or '') end table.sort(o) return table.concat(o, ' ') end) e('task idx', function() local m = debug.getmetatable(sys.task(SH)).__index local o = {} for a in pairs(m) do o[#o + 1] = tostring(a) end table.sort(o) return #o, table.concat(o, ' ', 1, #o // 2) end) e('task idx2', function() local m = debug.getmetatable(sys.task(SH)).__index local o = {} for a in pairs(m) do o[#o + 1] = tostring(a) end table.sort(o) return table.concat(o, ' ', #o // 2 + 1) end)
e('task before', function() local k = sys.task(SH) return v(k:termination_status()) end) e('task before r', function() local k = sys.task(SH) return v(k:termination_reason()) end) e('task b kill', function() local k = sys.task(SH) return v(k:kill()) end) e('task b int', function() local k = sys.task(SH) return v(k:interrupt()) end) e('task b term', function() local k = sys.task(SH) return v(k:terminate()) end) e('task streams', function() local k = sys.task(SH) return type(k:stdin()), type(k:stdout()), type(k:stderr()), clean(k:stdin()), clean(k:stdout()) end) e('task wd', function() local k = sys.task(SH) return v(k:work_dir()) end) e('task env', function() local k = sys.task(SH) local x = k:env() return type(x), type(x) == 'table' and type(x.PATH) end)
e('task run', function() local k = sys.task(SH, '-c', 'echo out; echo err >&2; exit 4') local l = table.pack(k:launch()) local w = table.pack(k:wait_until_exit()) return l.n, l[1], w.n, w[1], k:termination_status(), k:termination_reason(), k:stdout():read(), k:stderr():read(), k:is_running(), k:pid() > 1 end)
e('task pipe mt', function() local m = debug.getmetatable(sys.task(SH):stdin()) local o = {} for a, b in pairs(m) do o[#o + 1] = tostring(a) .. ':' .. type(b) .. (type(b) == 'string' and b or '') end if type(m.__index) == 'table' then for a in pairs(m.__index) do o[#o + 1] = '.' .. a end end table.sort(o) return table.concat(o, ' ') end)
e('task cat', function() local k = sys.task(SH, '-c', 'cat') k:launch() local i = k:stdin() local w = table.pack(i:write('hello')) local c = table.pack(i:wclose()) k:wait_until_exit() return w.n, w[1], w[2], c.n, c[1], c[2], k:stdout():read(), k:termination_status() end)
]====], [====[
wclose vals	5	true | integer 3 | true | "exit" | integer 0
wclose exit3	5	true | integer 3 | true | "exit" | integer 0
close vals	5	true | integer 3 | nil | "exit" | integer 3
start_daemon nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
start_daemon bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
start_cmd_daemon none	2	false | "S:11: bad argument #1 to '?' (string expected, got no value)"
start_cmd_daemon nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
start_cmd_daemon bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
start_daemon_write none	2	true | integer -1
start_daemon_write nil	2	true | integer -1
start_daemon_write tab	2	true | integer -1
start_daemon_write bool	2	true | integer -1
root_start nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
root_start bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
fork_dostring none	2	false | "S:11: bad argument #1(code) to field '?' (string expected, got no value)"
fork_dostring nil	2	false | "S:11: bad argument #1(code) to field '?' (string expected, got nil)"
fork_dostring tab	2	false | "S:11: bad argument #1(code) to field '?' (string expected, got table)"
fork_dostring bool	2	false | "S:11: bad argument #1(code) to field '?' (string expected, got boolean)"
launch_remove none	2	false | "S:11: bad argument #1 to '?' (string expected, got no value)"
launch_remove nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
launch_remove tab	2	false | "S:11: bad argument #1 to '?' (string expected, got table)"
launch_remove bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
launch_start_lua_daemon none	2	false | "S:11: bad argument #1 to '?' (string expected, got no value)"
launch_start_lua_daemon nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
launch_start_lua_daemon tab	2	false | "S:11: bad argument #1 to '?' (string expected, got table)"
launch_start_lua_daemon bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
launch_stop_lua_daemon none	2	false | "S:11: bad argument #1 to '?' (string expected, got no value)"
launch_stop_lua_daemon nil	2	false | "S:11: bad argument #1 to '?' (string expected, got nil)"
launch_stop_lua_daemon tab	2	false | "S:11: bad argument #1 to '?' (string expected, got table)"
launch_stop_lua_daemon bool	2	false | "S:11: bad argument #1 to '?' (string expected, got boolean)"
launch_submit none	2	true | integer -1
launch_submit nil	2	true | integer -1
launch_submit bool	2	true | integer -1
kac tab	2	false | "S:13: bad argument #1 to 'kill_all_children' (number expected, got table)"
kac bool	2	false | "S:13: bad argument #1 to 'kill_all_children' (number expected, got boolean)"
kac str	2	false | "S:13: bad argument #1 to 'kill_all_children' (number expected, got string)"
sys.nohup tab	2	true | nil
sys.signal none	2	false | "S:14: bad argument #1 to '?' (number expected, got no value)"
sys.signal nil	2	false | "S:14: bad argument #1 to '?' (number expected, got nil)"
sys.signal tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.task none	2	true | userdata
sys.task nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.task tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
sys.task0 none	2	true | userdata
sys.task0 nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.task0 tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
sys.dlopen none	2	false | "S:14: bad argument #1 to '?' (string expected, got no value)"
sys.dlopen nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.dlopen tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
sys.remove_all_xattrs none	2	false | "S:14: bad argument #1 to '?' (string expected, got no value)"
sys.remove_all_xattrs nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.remove_all_xattrs tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
sys.setuid none	2	false | "S:14: bad argument #1 to '?' (number expected, got no value)"
sys.setuid nil	2	false | "S:14: bad argument #1 to '?' (number expected, got nil)"
sys.setuid tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.seteuid none	2	false | "S:14: bad argument #1 to '?' (number expected, got no value)"
sys.seteuid nil	2	false | "S:14: bad argument #1 to '?' (number expected, got nil)"
sys.seteuid tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.setgid none	2	false | "S:14: bad argument #1 to '?' (number expected, got no value)"
sys.setgid nil	2	false | "S:14: bad argument #1 to '?' (number expected, got nil)"
sys.setgid tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.setegid none	2	false | "S:14: bad argument #1 to '?' (number expected, got no value)"
sys.setegid nil	2	false | "S:14: bad argument #1 to '?' (number expected, got nil)"
sys.setegid tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.setpgid tab	2	false | "S:14: bad argument #1 to '?' (number expected, got table)"
sys.set_language none	2	false | "S:14: bad argument #1 to '?' (string expected, got no value)"
sys.set_language nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.set_language tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
sys.set_locale none	2	false | "S:14: bad argument #1 to '?' (string expected, got no value)"
sys.set_locale nil	2	false | "S:14: bad argument #1 to '?' (string expected, got nil)"
sys.set_locale tab	2	false | "S:14: bad argument #1 to '?' (string expected, got table)"
run	7	true | integer 5 | false | "exit" | integer 3 | "out\n" | "err\n"
run lim	8	true | integer 5 | false | "killed" | integer 9 | "a\n" | "" | "cut"
run lim1	8	true | integer 5 | false | "killed" | integer 9 | "a\n" | "" | "cut"
run lim 5000	7	true | integer 5 | true | "exit" | integer 0 | "a\n" | ""
run lim0	7	true | integer 5 | true | "exit" | integer 0 | "a\n" | ""
run lim-1	7	true | integer 5 | true | "exit" | integer 0 | "a\n" | ""
run lim s	2	false | "S:16: bad argument #2 to field 'run' (opt.number expected, got string)"
run lim t	2	false | "S:16: bad argument #2 to field 'run' (opt.number expected, got table)"
run none	2	false | "S:16: bad argument #1 to field 'run' (string.table expected, got no value)"
run nil	2	false | "S:16: bad argument #1 to field 'run' (string.table expected, got nil)"
run 3	7	true | integer 5 | true | "exit" | integer 0 | "input" | ""
run 2s	2	false | "S:16: bad argument #2 to field 'run' (opt.number expected, got string)"
toast none	2	false | "S:17: bad argument #1 to 'local_toast' (string expected, got no value)"
toast tab	2	false | "S:17: bad argument #1 to 'local_toast' (string expected, got table)"
pose none	2	false | "S:17: bad argument #1 to 'local_pose' (number expected, got no value)"
pose tab	2	false | "S:17: bad argument #1 to 'local_pose' (number expected, got table)"
task obj	6	true | "userdata" | "userdata: 0x" | "table" | integer 0 | false
task idx2	2	true | "set_gid set_pgid set_qos set_stderr set_stdin set_stdout set_uid set_work_dir stderr stdin…182"
task before	4	true | integer 2 | nil | "XXTTask: task not launched"
task before r	4	true | integer 2 | nil | "XXTTask: task not launched"
task b kill	3	true | integer 1 | false
task b int	4	true | integer 2 | false | "XXTTask: task not launched"
task b term	4	true | integer 2 | false | "XXTTask: task not launched"
task streams	6	true | "userdata" | "userdata" | "userdata" | "userdata: 0x" | "userdata: 0x"
task env	3	true | "table" | "nil"
task run	11	true | integer 1 | true | integer 1 | true | integer 4 | "exit" | "out\n" | "err\n" | false | true
task cat	9	true | integer 1 | true | nil | integer 1 | true | nil | "hello" | integer 0
]====])

part('sys.task', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- commands: echo, cat, exit, sleep of the jailbreak's shell; no files, no other processes
local SH = SHELL_EXE_PATH local function v(...) return select('#', ...), ... end local function clean(m) return (tostring(m):gsub('/private/var/containers/Bundle/Application/%.jbroot%-%w+', 'JB'):gsub('0x%x+', '0x')) end
local function K(c) return sys.task(SH, '-c', c) end
do local o = {} for a, b in pairs(debug.getmetatable(sys.task(SH))) do o[#o + 1] = a .. ':' .. type(b) end table.sort(o) for i = 1, #o, 6 do print('tm ' .. i, table.concat(o, ' ', i, math.min(#o, i + 5))) end end
do local m = debug.getmetatable(sys.task(SH):stdin()) local o = {} for a, b in pairs(m) do o[#o + 1] = a .. ':' .. tostring(type(b) == 'string' and b or type(b)) end table.sort(o) for i = 1, #o, 6 do print('pm ' .. i, table.concat(o, ' ', i, math.min(#o, i + 5))) end end
e('args', function() local k = sys.task(SH, 'a', 'b') return v(k:args()) end) e('args0', function() local k = sys.task0(SH, 'a', 'b') return v(k:args()) end) e('args none', function() local k = sys.task() return v(k:args()) end) e('exe', function() local k = sys.task(SH, 'a') return clean(k:exe_path()), select('#', k:exe_path()) end) e('exe0', function() local k = sys.task0(SH, 'zero', 'a') return clean(k:exe_path()), k:args() end) e('exe none', function() local k = sys.task() return v(k:exe_path()) end)
e('ids', function() local k = sys.task(SH) return k:uid(), k:gid(), k:pgid(), k:qos() end) e('set ids', function() local k = sys.task(SH) return v(k:set_uid(501)) end) e('set ids2', function() local k = sys.task(SH) return v(k:set_gid(501)) end) e('set pgid', function() local k = sys.task(SH) return v(k:set_pgid(0)) end) e('set qos', function() local k = sys.task(SH) local r = table.pack(k:set_qos(9)) return r.n, r[1], k:qos() end) e('env e', function() local k = sys.task(SH) return k:env(), v(k:set_env({ A = 'x', B = 5 })) end) e('env g', function() local k = sys.task(SH) k:set_env({ A = 'x' }) return k:env() end)
e('uid run', function() local k = K('id -u') k:set_uid(501) k:launch() k:wait_until_exit() return k:stdout():read(), k:stderr():read() end) e('uid run0', function() local k = K('id -u; id -g') k:launch() k:wait_until_exit() return k:stdout():read() end) e('env run', function() local k = K('echo $A,$HOME') k:set_env({ A = 'x' }) k:launch() k:wait_until_exit() return k:stdout():read() end) e('env none', function() local k = K('echo $HOME') k:launch() k:wait_until_exit() return k:stdout():read() end) e('wd', function() local k = K('pwd') local r = table.pack(k:set_work_dir('/var')) k:launch() k:wait_until_exit() return r.n, r[1], k:work_dir(), k:stdout():read() end)
e('bad exe', function() local k = sys.task('/no/such') return v(k:launch()) end) e('bad exe2', function() local k = sys.task('/no/such') k:launch() return v(k:wait_until_exit()) end) e('launch none', function() local k = sys.task() return v(k:launch()) end) e('launch twice', function() local k = K('true') k:launch() local r = table.pack(k:launch()) k:wait_until_exit() return r.n, r[1], r[2] end) e('launch again', function() local k = K('true') k:launch() k:wait_until_exit() return v(k:launch()) end) e('wait before', function() local k = K('true') return v(k:wait_until_exit()) end) e('wait twice', function() local k = K('exit 2') k:launch() k:wait_until_exit() return v(k:wait_until_exit()) end) e('set after', function() local k = K('true') k:launch() local r = table.pack(pcall(k.set_env, k, {})) k:wait_until_exit() return r.n, r[1], r[2] end) e('set after2', function() local k = K('sleep 0.2') k:launch() local r = table.pack(pcall(function() return k:set_stdin('/dev/null') end)) k:wait_until_exit() return r.n, r[1], r[2] end)
e('kill', function() local k = K('sleep 5') k:launch() local a = table.pack(k:termination_status()) local r = table.pack(k:kill()) k:wait_until_exit() return a[1], a[2], r.n, r[1], k:termination_status(), k:termination_reason() end) e('term', function() local k = K('sleep 5') k:launch() local r = table.pack(k:terminate()) k:wait_until_exit() return r.n, r[1], k:termination_status(), k:termination_reason() end) e('int', function() local k = K('sleep 5') k:launch() local r = table.pack(k:interrupt()) k:wait_until_exit() return r.n, r[1], k:termination_status(), k:termination_reason() end) e('kill after', function() local k = K('true') k:launch() k:wait_until_exit() return v(k:kill()) end) e('kill after2', function() local k = K('true') k:launch() k:wait_until_exit() return v(k:terminate()) end) e('susp', function() local k = K('sleep 0.3; echo z') k:launch() local a = table.pack(k:suspend()) sys.msleep(500) local r = k:is_running() local b = table.pack(k:resume()) k:wait_until_exit() return a.n, a[1], a[2], r, b.n, b[1], b[2], k:stdout():read() end) e('susp before', function() local k = K('true') return v(k:suspend()) end) e('resume before', function() local k = K('true') return v(k:resume()) end) e('release', function() local k = K('sleep 0.2') k:launch() return v(k:release()) end) e('rel before', function() local k = K('true') return v(k:release()) end)
e('pipe read empty', function() local k = K('sleep 0.3; echo q') k:launch() local a = table.pack(k:stdout():read()) local b = table.pack(k:stdout():read('nb')) k:wait_until_exit() local c = table.pack(k:stdout():read()) local d = table.pack(k:stdout():read()) return a.n, a[1], a[2], b.n, b[1], b[2], c.n, c[1], d.n, d[1], d[2] end) e('pipe read fmt', function() local k = K('echo one; echo two') k:launch() k:wait_until_exit() return k:stdout():read(3), k:stdout():read('l'), k:stdout():read('a') end) e('pipe read closed', function() local k = K('true') local o = k:stdout() local a = table.pack(o:rclose()) local b = table.pack(o:read()) local c = table.pack(o:rclose()) return a.n, a[1], b.n, b[1], b[2], c.n, c[1], c[2] end) e('pipe wclose2', function() local k = K('true') local o = k:stdin() local a = table.pack(o:wclose()) local b = table.pack(o:write('x')) local c = table.pack(o:wclose()) return a.n, a[1], b.n, b[1], b[2], c.n, c[1], c[2] end) e('pipe w num', function() local k = K('cat') k:launch() local r = table.pack(k:stdin():write(5)) local s = table.pack(pcall(function() return k:stdin():write() end)) k:stdin():wclose() k:wait_until_exit() return r.n, r[1], s[1], s[2], k:stdout():read() end) e('pipe fds', function() local k = K('true') local o = k:stdin() return math.type(o:get_rfd()), math.type(o:get_wfd()), v(o:close()) end) e('pipe same', function() local k = K('true') return k:stdin() == k:stdin() end)
e('std', function() local k = K('true') local r = table.pack(k:set_stdin('std')) return r.n, r[1], k:stdin() end) e('null', function() local k = K('cat; echo e') k:set_stdin('/dev/null') k:launch() k:wait_until_exit() return k:stdin(), k:stdout():read() end) e('chain', function() local a, b = K('echo chained'), K('cat') b:set_stdin(a:stdout()) b:launch() a:launch() a:wait_until_exit() b:wait_until_exit() return b:stdout():read() end) e('bad stream', function() local k = K('true') return v(k:set_stdin(5)) end) e('bad stream2', function() local k = K('true') return v(k:set_stdin({})) end) e('stdin open', function() local t0 = sys.mtime() local k = K('echo a') k:launch() k:wait_until_exit() return sys.mtime() - t0 < 1000, k:stdout():read() end)
e('task args', function() local x = sys.task(SH, 5, 'b') return x:args() end) e('task tab', function() local x = sys.task(SH, {}) return x end) e('m self', function() local k = sys.task(SH) local x = k.launch() return x end) e('m self2', function() local k = sys.task(SH) local x = k.launch({}) return x end) e('wd bad', function() local k = sys.task(SH) local x = k:set_work_dir() return x end) e('env bad', function() local k = sys.task(SH) local x = k:set_env('x') return x end) e('unknown', function() local k = sys.task(SH) return k.zzz end) e('set field', function() local k = sys.task(SH) k.zzz = 1 return k.zzz end)
e('run tab', function() return v(os.run({ SH, '-c', 'echo t $0', 'z' })) end) e('run tab str', function() return v(os.run({ 'echo a', 'echo b' })) end) e('run tab empty', function() return v(os.run({})) end) e('run in num', function() return v(os.run('cat', 2, 5)) end) e('run in tab', function() local x = os.run('cat', 2, {}) return x end) e('run nofile', function() return v(os.run({ '/no/such' })) end) e('run kill', function() return v(os.run('kill -9 $$')) end) e('run 4th', function() return v(os.run('cat', 1, 'in', 'x')) end)
]====], [====[
args	3	true | integer 1 | {1="a",2="b"}
args0	3	true | integer 1 | {1="a",2="b"}
args none	3	true | integer 1 | {}
exe none	3	true | integer 1 | nil
ids	5	true | integer 0 | integer 0 | integer 0 | integer 0
set ids	3	true | integer 1 | true
set ids2	3	true | integer 1 | true
set pgid	3	true | integer 1 | true
set qos	4	true | integer 1 | true | integer 9
env e	4	true | {} | integer 1 | true
env g	2	true | {A="x"}
env run	2	true | "x,\n"
bad exe	4	true | integer 2 | false | "The file “such” couldn’t be opened because there is no such file."
bad exe2	3	true | integer 1 | true
launch none	4	true | integer 2 | false | "The launch path is not set."
launch twice	2	false | "S:14: calling 'launch' on bad self (task is launched)"
launch again	2	false | "S:14: calling 'launch' on bad self (task is launched)"
wait before	3	true | integer 1 | true
wait twice	3	true | integer 1 | true
set after	4	true | integer 2 | false | "bad argument #1 to '?' (task is launched)"
kill	7	true | nil | "XXTTask: task still running" | integer 1 | true | integer 9 | "signal"
term	5	true | integer 1 | true | integer 15 | "signal"
int	5	true | integer 1 | true | integer 2 | "signal"
kill after	3	true | integer 1 | true
kill after2	3	true | integer 1 | true
susp	9	true | integer 1 | true | nil | true | integer 1 | true | nil | "z\n"
susp before	3	true | integer 1 | false
resume before	3	true | integer 1 | false
release	2	true | integer 0
rel before	2	true | integer 0
pipe read empty	12	true | integer 1 | "q\n" | nil | integer 1 | "" | nil | integer 1 | "" | integer 1 | "" | nil
pipe read fmt	2	false | "S:16: bad argument #1 to 'read' (invalid option)"
pipe fds	5	true | "integer" | "integer" | integer 1 | true
std	4	true | integer 0 | nil | "std"
null	3	true | "/dev/null" | "e\n"
chain	2	true | "chained\n"
bad stream	2	false | "S:17: bad argument #1 to 'set_stdin' (XXTNSPipePtrMeta expected, got number)"
bad stream2	2	false | "S:17: bad argument #1 to 'set_stdin' (XXTNSPipePtrMeta expected, got table)"
stdin open	3	true | true | "a\n"
task args	2	true | {1="5",2="b"}
task tab	2	false | "S:18: bad argument #2 to 'task' (string expected, got table)"
m self	2	false | "S:18: bad argument #1 to 'launch' (XXTTask2PtrMeta expected, got no value)"
m self2	2	false | "S:18: bad argument #1 to 'launch' (XXTTask2PtrMeta expected, got table)"
wd bad	2	false | "S:18: bad argument #1 to 'set_work_dir' (string expected, got no value)"
env bad	2	false | "S:18: bad argument #1 to 'set_env' (table expected, got string)"
unknown	2	true | nil
set field	2	false | "S:18: attempt to index a userdata value (local 'k')"
run tab	7	true | integer 5 | true | "exit" | integer 0 | "t z\n" | ""
]====])

part('thread: set_block, set_no_block', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- tasks of this script only
local function v(...) return select('#', ...), ... end local now = sys.mtime
for _, n in ipairs { 'set_block', 'set_no_block' } do for _, a in ipairs { { n = 0 }, { n = 1 }, { n = 1, 1.5 }, { n = 1, 99999 }, { n = 1, true } } do e(n .. ' ' .. a.n .. type(a[1]) .. tostring(a[1]), function() return v(thread[n](table.unpack(a, 1, a.n))) end) end end e('strict none', function() local x = thread.set_strict_sleep() return x end) e('strict nil', function() local x = thread.set_strict_sleep(nil) return x end)
local n, stop = 0, false local id = thread.dispatch(function() while not stop do n = n + 1 sys.msleep(10) end end)
local function ticks(name, f) n = 0 local t0 = now() local r = table.pack(pcall(f)) local d, c = now() - t0, n print('ticks ' .. name, r[1], r[1] and '' or tostring(r[2]), 'time ' .. (d < 60 and '<60' or d < 280 and '~200' or d < 600 and '<600' or 'long'), c == 0 and 'none' or c < 5 and 'few' or 'many') end
ticks('plain', function() sys.msleep(200) end) local me = thread.current_id() print('me', me, id - me)
e('block(id)', function() return v(thread.set_block(id)) end) ticks('block(id)', function() sys.msleep(200) end) e('noblock(id)', function() return v(thread.set_no_block(id)) end) ticks('noblock(id)', function() sys.msleep(200) end)
stop = true
]====], [====[
set_block 0nilnil	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got no value)"
set_block 1nilnil	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got nil)"
set_block 1number1.5	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got float)"
set_block 1number99999	2	true | integer 0
set_block 1booleantrue	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got boolean)"
set_no_block 0nilnil	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got no value)"
set_no_block 1nilnil	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got nil)"
set_no_block 1number1.5	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got float)"
set_no_block 1number99999	2	true | integer 0
set_no_block 1booleantrue	2	false | "S:8: bad argument #1(tid) to field '?' (integer expected, got boolean)"
strict none	2	false | "S:8: bad argument #1 to field 'set_strict_sleep' (boolean expected, got no value)"
strict nil	2	false | "S:8: bad argument #1 to field 'set_strict_sleep' (boolean expected, got nil)"
ticks plain	true		time ~200	many
me	1	1
block(id)	2	true | integer 0
ticks block(id)	true		time ~200	many
noblock(id)	2	true | integer 0
ticks noblock(id)	true		time ~200	many
]====])

part('functions named as the calling line does', [====[
-- wrong or missing arguments only, each known to raise (recorded before through pcall) or without its required arguments: how is the function named when a line of the script calls it?
TMP = L .. "cx_"
local E = {
  [==[intToRgb()]==],
  [==[intToRgb('zz')]==],
  [==[intToRgb({})]==],
  [==[rgbToInt(1,2)]==],
  [==[rgbToInt()]==],
  [==[rgbToInt('a','2','3')]==],
  [==[jsonDecode()]==],
  [==[strSplit('abc','')]==],
  [==[strSplit()]==],
  [==[deepCopyTable()]==],
  [==[deepCopyTable(5)]==],
  [==[deepCopyTable('x')]==],
  [==[checkTable()]==],
  [==[checkTable('x')]==],
  [==[checkTable('{"a":1}')]==],
  [==[isDay()]==],
  [==[isDay(1)]==],
  [==[isDay(6,18)]==],
  [==[isDay('a')]==],
  [==[isFileExist()]==],
  [==[readFile()]==],
  [==[readFile(TMP)]==],
  [==[readFileString()]==],
  [==[writeFileString(TMP..'ts_b.txt')]==],
  [==[writeFileString()]==],
  [==[writeFile(TMP..'ts_c.txt',{1,true,2.5},'w')]==],
  [==[writeFile(TMP..'ts_c.txt','abc')]==],
  [==[writeFile()]==],
  [==[writeFile(TMP..'ts_c.txt')]==],
  [==[plistWrite()]==],
  [==[plistWrite(TMP..'ts_p.plist')]==],
  [==[plistWrite(TMP..'ts_p.plist','x')]==],
  [==[mSleep()]==],
  [==[mSleep('a')]==],
  [==[mSleep(nil)]==],
  [==[strSplit('a,b,c,d', ',', 'x')]==],
  [==[strSplit('a,b,c,d', ',', 1.5)]==],
  [==[strSplit(nil, ',')]==],
  [==[strSplit({}, ',')]==],
  [==[strSplit('a', {})]==],
  [==[deepCopyTable(1.5)]==],
  [==[deepCopyTable(true)]==],
  [==[deepCopyTable(nil)]==],
  [==[readFile(nil)]==],
  [==[readFile({})]==],
  [==[writeFileString(nil,'a')]==],
  [==[writeFileString('/x',nil)]==],
  [==[writeFileString('/x',{})]==],
  [==[rgbToInt(1,nil,2)]==],
  [==[intToRgb(nil)]==],
  [==[intToRgb(true)]==],
  [==[checkTable(nil)]==],
  [==[keepScreen(1)]==],
  [==[keepScreen(0)]==],
  [==[keepScreen('x')]==],
  [==[getColor()]==],
  [==[getColor(1)]==],
  [==[getColor('a',1)]==],
  [==[getColorRGB()]==],
  [==[getColorRGB('a',1)]==],
  [==[isColor(150,150,0xff0000,'a')]==],
  [==[isColor(150,150)]==],
  [==[isColor()]==],
  [==[multiColor({{150,150,0xff0000},{305,105,0x00e000}},{dim=80})]==],
  [==[multiColor({{150,150,0xff0000},{305,105,0x00e000}},{main=0x202020})]==],
  [==[multiColor({})]==],
  [==[multiColor()]==],
  [==[multiColor('a')]==],
  [==[multiColor({{150,150}})]==],
  [==[multiColor({{150,150,0xff0000}},'a')]==],
  [==[multiColor({{x=150,y=150,c=0xff0000}})]==],
  [==[findColor()]==],
  [==[findColor('a')]==],
  [==[findColorFuzzy()]==],
  [==[findColorInRegion(0x00ff00)]==],
  [==[findColorInRegion(0x00ff00,0,0)]==],
  [==[findColorInRegion()]==],
  [==[findColorInRegionFuzzy(0x00fa00)]==],
  [==[findColorInRegionFuzzy(0x00fa00,90)]==],
  [==[findColorInRegionFuzzy()]==],
  [==[findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90)]==],
  [==[findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233")]==],
  [==[findMultiColorInRegionFuzzy(0xffffff)]==],
  [==[findMultiColorInRegionFuzzy()]==],
  [==[findMultiColorInRegionFuzzy({500,300,0xffffff,510,300,0x112233},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzyExt()]==],
  [==[findMultiColorInRegionFuzzyExt(0xffffff,"10|0|0x112233",90)]==],
  [==[findMultiColorInRegionFuzzyByTable()]==],
  [==[findMultiColorInRegionFuzzyByTable({},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({0xffffff,"10|0|0x112233"},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({{0,0,0xffffff},{10,0,0x112233}},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({{500,300,0xffffff},{510,300,0x112233}},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({{0xffffff,0},{10,0,0x112233,0}},90,0,0,749,1333)]==],
  [==[findMultiColorInRegionFuzzy({0xffffff,{{10,0,0x112233}}},90,0,0,749,1333)]==],
  [==[sys.toast()]==],
  [==[sys.toast('x', true)]==],
  [==[sys.alert()]==],
  [==[sys.alert('x', {})]==],
  [==[sys.msleep()]==],
  [==[sys.msleep('x')]==],
  [==[sys.sleep()]==],
  [==[sys.net_time({})]==],
  [==[sys.mkdir_p()]==],
  [==[sys.free_disk_space({})]==],
  [==[sys.realpath()]==],
  [==[sys.mode_to_permstr()]==],
  [==[sys.permstr_to_mode()]==],
  [==[sys.MGCopyAnswer()]==],
  [==[sys.lchmod()]==],
  [==[sys.lchmod('x')]==],
  [==[sys.lchown()]==],
  [==[sys.log()]==],
  [==[sys.input_text()]==],
  [==[sys.version(5)]==],
  [==[sys.ctlbyname()]==],
  [==[sys.getenv and sys.getenv()]==],
  [==[thread.dispatch()]==],
  [==[thread.dispatch(5)]==],
  [==[thread.timer_start()]==],
  [==[thread.timer_start(1)]==],
  [==[thread.kill('x')]==],
  [==[thread.wait()]==],
  [==[thread.wait('x')]==],
  [==[thread.wait(1)]==],
  [==[thread.register_event()]==],
  [==[thread.register_event('x')]==],
  [==[thread.unregister_event()]==],
  [==[thread.set_daemon()]==],
  [==[thread.set_daemon(1)]==],
  [==[thread.msleep()]==],
  [==[thread.sleep()]==],
  [==[app.run()]==],
  [==[app.run({})]==],
  [==[app.bundle_path()]==],
  [==[app.localized_name()]==],
  [==[app.pid_for_bid()]==],
  [==[app.is_running()]==],
  [==[app.data_path()]==],
  [==[app.group_info()]==],
  [==[app.png_data_for_bid()]==],
  [==[app.open_url()]==],
  [==[app.used_memory()]==],
  [==[app.bid_for_pid()]==],
  [==[app.bid_for_pid('x')]==],
  [==[app.localized_name({})]==],
  [==[app.bundle_path({})]==],
  [==[screen.get_color()]==],
  [==[screen.get_color(1)]==],
  [==[screen.get_color_rgb()]==],
  [==[screen.find_color()]==],
  [==[screen.find_color('x')]==],
  [==[screen.is_colors()]==],
  [==[screen.is_colors({})]==],
  [==[screen.image('x')]==],
  [==[screen.ocr_text('x')]==],
  [==[screen.find_image()]==],
  [==[screen.rotate_xy()]==],
  [==[screen.unrotate_xy()]==],
  [==[screen.keep(5)]==],
  [==[screen.init('x')]==],
  [==[screen.multi_col_tap and 1]==],
  [==[touch.on()]==],
  [==[touch.on('x', 1)]==],
  [==[touch.tap()]==],
  [==[touch.tap('x')]==],
  [==[touch.on(1)]==],
  [==[key.press()]==],
  [==[key.down()]==],
  [==[key.up()]==],
  [==[key.send_text()]==],
  [==[key.press({})]==],
  [==[image.load_file()]==],
  [==[image.load_data()]==],
  [==[image.load_file({})]==],
  [==[image.is()]==],
  [==[image.new_text_image()]==],
  [==[image.new()]==],
  [==[image.qr_decode()]==],
  [==[json.decode()]==],
  [==[json.encode()]==],
  [==[json.decode({})]==],
  [==[plist.read()]==],
  [==[plist.write()]==],
  [==[plist.write('x')]==],
  [==[plist.load()]==],
  [==[plist.dump()]==],
  [==[plist.data_convert()]==],
  [==[http.get()]==],
  [==[http.get({})]==],
  [==[http.post()]==],
  [==[http.head()]==],
  [==[http.download()]==],
  [==[http.download('x')]==],
  [==[http.request()]==],
  [==[http.delete()]==],
  [==[http.put()]==],
  [==[http.new_proxy_session()]==],
  [==[ftp.download()]==],
  [==[ftp.upload()]==],
  [==[ftp.cmd()]==],
  [==[ftp.download('x')]==],
  [==[table.deep_copy()]==],
  [==[table.deep_dump()]==],
  [==[table.deep_print()]==],
  [==[table.load_string()]==],
  [==[utils.qr_encode()]==],
  [==[utils.hotp_next()]==],
  [==[utils.date_from_format()]==],
  [==[utils.launch_args(5)]==],
  [==[proc_put()]==],
  [==[proc_put('cx')]==],
  [==[proc_get()]==],
  [==[proc_queue_push()]==],
  [==[proc_queue_push('cx')]==],
  [==[proc_take()]==],
  [==[proc_queue_size()]==],
  [==[proc_queue_pop()]==],
  [==[proc_queue_clear()]==],
  [==[proc_queue_read()]==],
  [==[proc_queue_pop_front()]==],
  [==[proc_queue_pop_value()]==],
  [==[proc_queue_count_value()]==],
  [==[proc_dict_run()]==],
  [==[proc_get({})]==],
  [==[pasteboard.write()]==],
  [==[pasteboard.write({})]==],
  [==[register_atexit()]==],
  [==[register_atexit('x')]==],
  [==[register_atexit('x', 5)]==],
  [==[webview.eval()]==],
  [==[webview.eval({})]==],
  [==[webview.show(5)]==],
  [==[webview.destroy('x')]==],
  [==[notify_post()]==],
  [==[NSLog()]==],
  [==[jbroot({})]==],
  [==[rootfs({})]==],
  [==[nLog()]==],
  [==[dialog():add_label()]==],
  [==[dialog():add_input()]==],
  [==[dialog():add_switch()]==],
  [==[dialog():add_picker()]==],
  [==[dialog():add_radio()]==],
  [==[dialog():add_checkbox()]==],
  [==[dialog():add_image()]==],
  [==[dialog():add_range()]==],
  [==[dialog():title({})]==],
  [==[dialog():set_config()]==],
  [==[dialog():timeout()]==],
  [==[dialog():set_size()]==],
  [==[matrix_dict()]==],
  [==[matrix_dict.new and matrix_dict.new()]==],
  [==[dm and dm.load and 1]==],
  [==[notification_center_post()]==],
  [==[post_distributed_notification()]==],
  [==[hid_event_register_callback()]==],
  [==[path_normalize()]==],
  [==[lfs.attributes()]==],
  [==[lfs.dir()]==],
  [==[lfs.mkdir()]==],
  [==[string.md5()]==],
  [==[string.starts_with()]==],
  [==[string.random({})]==],
  [==[utf8.char('x')]==],
  [==[math.floor()]==],
}
for _, e in ipairs(E) do local f, why = load('local x = ' .. e .. ' return x', '=w') if not f then print(e, 'SYNTAX', why) else local ok, m = pcall(f) print(e, ok and 'NO ERROR ' .. type(m) or tostring(m):gsub('0x%x+', '0x')) end end TMP = nil
]====], [====[
intToRgb()	w:1: bad argument #1 to global 'intToRgb' (number expected, got no value)
intToRgb('zz')	w:1: bad argument #1 to global 'intToRgb' (number expected, got string)
intToRgb({})	w:1: bad argument #1 to global 'intToRgb' (number expected, got table)
rgbToInt(1,2)	w:1: bad argument #3 to global 'rgbToInt' (number expected, got no value)
rgbToInt()	w:1: bad argument #1 to global 'rgbToInt' (number expected, got no value)
rgbToInt('a','2','3')	w:1: bad argument #1 to global 'rgbToInt' (number expected, got string)
jsonDecode()	w:1: bad argument #1(json) to global 'jsonDecode' (string expected, got no value)
strSplit('abc','')	bad argument #1 to 'split' (separator cannot be empty)
strSplit()	w:1: bad argument #1 to global 'strSplit' (string expected, got no value)
deepCopyTable()	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got no value)
deepCopyTable(5)	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got integer)
deepCopyTable('x')	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got string)
checkTable()	w:1: bad argument #1 to global 'checkTable' (table expected, got no value)
checkTable('x')	w:1: bad argument #1 to global 'checkTable' (table expected, got string)
checkTable('{"a":1}')	w:1: bad argument #1 to global 'checkTable' (table expected, got string)
isDay()	w:1: bad argument #1 to global 'isDay' (table expected, got no value)
isDay(1)	w:1: bad argument #1 to global 'isDay' (table expected, got integer)
isDay(6,18)	w:1: bad argument #1 to global 'isDay' (table expected, got integer)
isDay('a')	w:1: bad argument #1 to global 'isDay' (table expected, got string)
isFileExist()	w:1: bad argument #1 to global 'isFileExist' (string expected, got no value)
readFile()	w:1: bad argument #1 to global 'readFile' (string expected, got no value)
readFile(TMP)	NO ERROR nil
readFileString()	w:1: bad argument #1 to global 'readFileString' (string expected, got no value)
writeFileString(TMP..'ts_b.txt')	w:1: bad argument #2 to global 'writeFileString' (string expected, got no value)
writeFileString()	w:1: bad argument #1 to global 'writeFileString' (string expected, got no value)
writeFile(TMP..'ts_c.txt',{1,true,2.5},'w')	invalid value (boolean) at index 2 in table for 'concat'
writeFile(TMP..'ts_c.txt','abc')	w:1: bad argument #2 to global 'writeFile' (table expected, got string)
writeFile()	w:1: bad argument #1 to global 'writeFile' (string expected, got no value)
writeFile(TMP..'ts_c.txt')	w:1: bad argument #2 to global 'writeFile' (table expected, got no value)
plistWrite()	w:1: bad argument #1(file_name) to global 'plistWrite' (string expected, got no value)
plistWrite(TMP..'ts_p.plist')	w:1: bad argument #2(table) to global 'plistWrite' (table expected, got no value)
plistWrite(TMP..'ts_p.plist','x')	w:1: bad argument #2(table) to global 'plistWrite' (table expected, got string)
mSleep()	w:1: bad argument #1(millisecond) to global 'mSleep' (number expected, got no value)
mSleep('a')	w:1: bad argument #1(millisecond) to global 'mSleep' (number expected, got string)
mSleep(nil)	w:1: bad argument #1(millisecond) to global 'mSleep' (number expected, got nil)
strSplit('a,b,c,d', ',', 'x')	w:1: bad argument #3 to global 'strSplit' (opt.number expected, got string)
strSplit('a,b,c,d', ',', 1.5)	bad argument #2 to '?' (number has no integer representation)
strSplit(nil, ',')	w:1: bad argument #1 to global 'strSplit' (string expected, got nil)
strSplit({}, ',')	w:1: bad argument #1 to global 'strSplit' (string expected, got table)
strSplit('a', {})	w:1: bad argument #2 to global 'strSplit' (opt.string expected, got table)
deepCopyTable(1.5)	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got float)
deepCopyTable(true)	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got boolean)
deepCopyTable(nil)	w:1: bad argument #1 to global 'deepCopyTable' (table expected, got nil)
readFile(nil)	w:1: bad argument #1 to global 'readFile' (string expected, got nil)
readFile({})	w:1: bad argument #1 to global 'readFile' (string expected, got table)
writeFileString(nil,'a')	w:1: bad argument #1 to global 'writeFileString' (string expected, got nil)
writeFileString('/x',nil)	w:1: bad argument #2 to global 'writeFileString' (string expected, got nil)
writeFileString('/x',{})	w:1: bad argument #2 to global 'writeFileString' (string expected, got table)
rgbToInt(1,nil,2)	w:1: bad argument #2 to global 'rgbToInt' (number expected, got nil)
intToRgb(nil)	w:1: bad argument #1 to global 'intToRgb' (number expected, got nil)
intToRgb(true)	w:1: bad argument #1 to global 'intToRgb' (number expected, got boolean)
checkTable(nil)	w:1: bad argument #1 to global 'checkTable' (table expected, got nil)
keepScreen(1)	w:1: bad argument #1(keep) to global 'keepScreen' (opt.boolean expected, got integer)
keepScreen(0)	w:1: bad argument #1(keep) to global 'keepScreen' (opt.boolean expected, got integer)
keepScreen('x')	w:1: bad argument #1(keep) to global 'keepScreen' (opt.boolean expected, got string)
getColor()	w:1: bad argument #1(x) to global 'getColor' (number expected, got no value)
getColor(1)	w:1: bad argument #2(y) to global 'getColor' (number expected, got no value)
getColor('a',1)	w:1: bad argument #1(x) to global 'getColor' (number expected, got string)
getColorRGB()	w:1: bad argument #1(x) to global 'getColorRGB' (number expected, got no value)
getColorRGB('a',1)	w:1: bad argument #1(x) to global 'getColorRGB' (number expected, got string)
isColor(150,150,0xff0000,'a')	w:1: bad argument #4 to global 'isColor' (opt.number expected, got string)
isColor(150,150)	w:1: bad argument #3 to global 'isColor' (number expected, got no value)
isColor()	w:1: bad argument #1 to global 'isColor' (number expected, got no value)
multiColor({{150,150,0xff0000},{305,105,0x00e000}},{dim=80})	w:1: bad argument #2 to global 'multiColor' (opt.number expected, got table)
multiColor({{150,150,0xff0000},{305,105,0x00e000}},{main=0x202020})	w:1: bad argument #2 to global 'multiColor' (opt.number expected, got table)
multiColor({})	w:1: 提交数据表为空
multiColor()	w:1: bad argument #1 to global 'multiColor' (table expected, got no value)
multiColor('a')	w:1: bad argument #1 to global 'multiColor' (table expected, got string)
multiColor({{150,150}})	w:1: 提交的内容有异常数据:1
multiColor({{150,150,0xff0000}},'a')	w:1: bad argument #2 to global 'multiColor' (opt.number expected, got string)
multiColor({{x=150,y=150,c=0xff0000}})	w:1: 提交的内容有异常数据:1
findColor()	w:1: bad argument #1 to global 'findColor' (number expected, got no value)
findColor('a')	w:1: bad argument #1 to global 'findColor' (number expected, got string)
findColorFuzzy()	w:1: bad argument #1 to global 'findColorFuzzy' (number expected, got no value)
findColorInRegion(0x00ff00)	w:1: bad argument #2 to global 'findColorInRegion' (number expected, got no value)
findColorInRegion(0x00ff00,0,0)	w:1: bad argument #4 to global 'findColorInRegion' (number expected, got no value)
findColorInRegion()	w:1: bad argument #1 to global 'findColorInRegion' (number expected, got no value)
findColorInRegionFuzzy(0x00fa00)	w:1: bad argument #2 to global 'findColorInRegionFuzzy' (number expected, got no value)
findColorInRegionFuzzy(0x00fa00,90)	w:1: bad argument #3 to global 'findColorInRegionFuzzy' (number expected, got no value)
findColorInRegionFuzzy()	w:1: bad argument #1 to global 'findColorInRegionFuzzy' (number expected, got no value)
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233",90)	w:1: bad argument #4 to global 'findMultiColorInRegionFuzzy' (number expected, got no value)
findMultiColorInRegionFuzzy(0xffffff,"10|0|0x112233")	w:1: bad argument #3 to global 'findMultiColorInRegionFuzzy' (number expected, got no value)
findMultiColorInRegionFuzzy(0xffffff)	w:1: bad argument #2 to global 'findMultiColorInRegionFuzzy' (string expected, got no value)
findMultiColorInRegionFuzzy()	w:1: bad argument #1 to global 'findMultiColorInRegionFuzzy' (number expected, got no value)
findMultiColorInRegionFuzzy({500,300,0xffffff,510,300,0x112233},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzyExt()	w:1: bad argument #1 to global 'findMultiColorInRegionFuzzyExt' (number expected, got no value)
findMultiColorInRegionFuzzyExt(0xffffff,"10|0|0x112233",90)	w:1: bad argument #4 to global 'findMultiColorInRegionFuzzyExt' (number expected, got no value)
findMultiColorInRegionFuzzyByTable()	w:1: bad argument #1(color) to global 'findMultiColorInRegionFuzzyByTable' (integer.table expected, got no value)
findMultiColorInRegionFuzzyByTable({},90,0,0,749,1333)	bad argument #1 to '?' (integer or table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} or table as {{x:integer, y:integer, {color:integer[, color_offset:integer]}}, ...} expected)
findMultiColorInRegionFuzzy({0xffffff,"10|0|0x112233"},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzy({{0,0,0xffffff},{10,0,0x112233}},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzy({{500,300,0xffffff},{510,300,0x112233}},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzy({},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzy({{0xffffff,0},{10,0,0x112233,0}},90,0,0,749,1333)	w:1: 传入点色不正确
findMultiColorInRegionFuzzy({0xffffff,{{10,0,0x112233}}},90,0,0,749,1333)	w:1: 传入点色不正确
sys.toast()	w:1: bad argument #1(text) to field 'toast' (string expected, got no value)
sys.toast('x', true)	w:1: bad argument #2(options) to field 'toast' (opt.integer.table expected, got boolean)
sys.alert()	w:1: bad argument #1(text) to field 'alert' (value expected)
sys.alert('x', {})	w:1: bad argument #2(timeout) to field 'alert' (opt.opt.number expected, got table)
sys.msleep()	w:1: bad argument #1(millisecond) to field 'msleep' (number expected, got no value)
sys.msleep('x')	w:1: bad argument #1(millisecond) to field 'msleep' (number expected, got string)
sys.sleep()	w:1: bad argument #1(second) to field 'sleep' (number expected, got no value)
sys.net_time({})	w:1: bad argument #1 to field 'net_time' (opt.number expected, got table)
sys.mkdir_p()	w:1: bad argument #1 to 'mkdir_p' (string expected, got no value)
sys.free_disk_space({})	w:1: bad argument #1(root_dir) to field 'free_disk_space' (opt.string expected, got table)
sys.realpath()	w:1: bad argument #1 to 'realpath' (string expected, got no value)
sys.mode_to_permstr()	w:1: bad argument #1 to 'mode_to_permstr' (number expected, got no value)
sys.permstr_to_mode()	w:1: bad argument #1 to 'permstr_to_mode' (invalid mode: must be a integer or a string)
sys.MGCopyAnswer()	w:1: bad argument #1 to 'MGCopyAnswer' (string expected, got no value)
sys.lchmod()	w:1: bad argument #1 to 'lchmod' (string expected, got no value)
sys.lchown()	w:1: bad argument #1 to 'lchown' (string expected, got no value)
sys.log()	NO ERROR nil
sys.input_text()	w:1: bad argument #1(text) to field 'input_text' (string expected, got no value)
sys.version(5)	NO ERROR string
sys.ctlbyname()	w:1: bad argument #1 to 'ctlbyname' (string expected, got no value)
sys.getenv and sys.getenv()	NO ERROR nil
thread.dispatch()	w:1: bad argument #1(callback) to field 'dispatch' (function expected, got no value)
thread.dispatch(5)	w:1: bad argument #1(callback) to field 'dispatch' (function expected, got number)
thread.timer_start()	w:1: bad argument #1(time) to field 'timer_start' (number expected, got no value)
thread.timer_start(1)	w:1: bad argument #2(callback) to field 'timer_start' (function expected, got no value)
thread.kill('x')	w:1: bad argument #1(thread_id) to field 'kill' (number expected, got string)
thread.wait()	w:1: bad argument #1(thread_id) to field 'wait' (number expected, got no value)
thread.wait('x')	w:1: bad argument #1(thread_id) to field 'wait' (number expected, got string)
thread.wait(1)	w:1: thread.wait: cannot wait for current thread
thread.register_event()	w:1: bad argument #1(event_name) to field 'register_event' (string expected, got no value)
thread.register_event('x')	w:1: bad argument #2(callback) to field 'register_event' (function expected, got no value)
thread.unregister_event()	w:1: bad argument #1(event_name) to field 'unregister_event' (string expected, got no value)
thread.set_daemon()	w:1: bad argument #1(tid) to field 'set_daemon' (integer expected, got no value)
thread.set_daemon(1)	w:1: bad argument #2(is_daemon) to field 'set_daemon' (boolean expected, got no value)
thread.msleep()	NO ERROR nil
thread.sleep()	NO ERROR nil
app.run()	w:1: bad argument #1(bundle_id) to field 'run' (string expected, got no value)
app.run({})	w:1: bad argument #1(bundle_id) to field 'run' (string expected, got table)
app.pid_for_bid()	w:1: bad argument #1(bundle_id) to field 'pid_for_bid' (string expected, got no value)
app.is_running()	w:1: bad argument #1(bundle_id) to field 'is_running' (string expected, got no value)
app.group_info()	w:1: bad argument #1 to 'group_info' (string expected, got no value)
app.png_data_for_bid()	w:1: bad argument #1 to 'png_data_for_bid' (string expected, got no value)
app.open_url()	w:1: bad argument #1(url or bid) to field 'open_url' (string expected, got no value)
app.bid_for_pid()	w:1: bad argument #1(pid) to field 'bid_for_pid' (number expected, got no value)
app.bid_for_pid('x')	w:1: bad argument #1(pid) to field 'bid_for_pid' (number expected, got string)
app.localized_name({})	w:1: bad argument #1 to 'localized_name' (string expected, got table)
app.bundle_path({})	w:1: bad argument #1(bundle_id) to field 'bundle_path' (string expected, got table)
screen.get_color()	w:1: bad argument #1(x) to field 'get_color' (number expected, got no value)
screen.get_color(1)	w:1: bad argument #2(y) to field 'get_color' (number expected, got no value)
screen.get_color_rgb()	w:1: bad argument #1(x) to field 'get_color_rgb' (number expected, got no value)
screen.find_color()	w:1: bad argument #1(color) to field 'find_color' (integer.table expected, got no value)
screen.find_color('x')	w:1: bad argument #1(color) to field 'find_color' (integer.table expected, got string)
screen.is_colors()	w:1: bad argument #1(colors) to field 'is_colors' (table expected, got no value)
screen.is_colors({})	w:1: bad argument #1(colors) to field 'is_colors' (table as {{x:integer, y:integer, color:integer}, ...} expected, got {})
screen.image('x')	w:1: bad argument #1(left) to field 'image' (opt.integer expected, got string)
screen.ocr_text('x')	w:1: bad argument #1(start_x) to field 'ocr_text' (number expected, got string)
screen.find_image()	w:1: bad argument #1(image) to field 'find_image' (string.image expected, got no value)
screen.rotate_xy()	w:1: bad argument #1(x) to field 'rotate_xy' (number expected, got no value)
screen.unrotate_xy()	w:1: bad argument #1(x) to field 'unrotate_xy' (number expected, got no value)
screen.keep(5)	w:1: bad argument #1(keep) to field 'keep' (opt.boolean expected, got integer)
screen.init('x')	w:1: bad argument #1(orien) to field 'init' (number expected, got string)
screen.multi_col_tap and 1	NO ERROR nil
touch.on()	w:1: bad argument #1(x) to field 'on' (number expected, got no value)
touch.on('x', 1)	w:1: bad argument #1(x) to field 'on' (number expected, got string)
touch.tap()	w:1: bad argument #1(x) to field 'tap' (number expected, got no value)
touch.tap('x')	w:1: bad argument #1(x) to field 'tap' (number expected, got string)
touch.on(1)	w:1: bad argument #2(y) to field 'on' (number expected, got no value)
key.press()	w:1: bad argument #1(key_code) to field 'press' (string.number expected, got no value)
key.down()	w:1: bad argument #1(key_code) to field 'down' (string.number expected, got no value)
key.up()	w:1: bad argument #1(key_code) to field 'up' (string.number expected, got no value)
key.send_text()	w:1: bad argument #1(text) to field 'send_text' (string expected, got no value)
key.press({})	w:1: bad argument #1(key_code) to field 'press' (string.number expected, got table)
image.load_file()	w:1: bad argument #1 to 'load_file' (string expected, got no value)
image.load_data()	w:1: bad argument #1 to 'load_data' (string expected, got no value)
image.load_file({})	w:1: bad argument #1 to 'load_file' (string expected, got table)
image.is()	NO ERROR boolean
image.new_text_image()	w:1: bad argument #1 to 'new_text_image' (string expected, got no value)
image.new()	w:1: bad argument #1(width) to field 'new' (number expected, got no value)
image.qr_decode()	w:1: attempt to call a nil value (field 'qr_decode')
json.decode()	w:1: bad argument #1(json) to field 'decode' (string expected, got no value)
json.encode()	w:1: bad argument #1 to 'encode' (expected 1 argument)
json.decode({})	w:1: bad argument #1(json) to field 'decode' (string expected, got table)
plist.read()	w:1: bad argument #1 to 'read' (string expected, got no value)
plist.write()	w:1: bad argument #1(file_name) to field 'write' (string expected, got no value)
plist.write('x')	w:1: bad argument #2(table) to field 'write' (table expected, got no value)
plist.load()	w:1: bad argument #1 to 'load' (string expected, got no value)
plist.dump()	w:1: bad argument #1 to 'dump' (table expected, got no value)
plist.data_convert()	w:1: bad argument #1 to 'data_convert' (string expected, got no value)
http.get()	w:1: bad argument #1(session) to field 'get' (http_session_object expected, got nil)
http.get({})	w:1: bad argument #1 to field 'get' (field `url` must be a string)
http.post()	w:1: bad argument #1(session) to field 'post' (http_session_object expected, got nil)
http.head()	w:1: bad argument #1(session) to field 'head' (http_session_object expected, got nil)
http.request()	w:1: bad argument #1(session) to field 'request' (http_session_object expected, got nil)
http.delete()	w:1: bad argument #1(session) to field 'delete' (http_session_object expected, got nil)
http.put()	w:1: bad argument #1(session) to field 'put' (http_session_object expected, got nil)
http.new_proxy_session()	w:1: bad argument #1 to 'new_proxy_session' (table expected, got no value)
ftp.download()	w:1: bad argument #1 to field 'download' (string expected, got no value)
ftp.upload()	w:1: bad argument #1 to field 'upload' (string expected, got no value)
ftp.cmd()	w:1: bad argument #1 to field 'cmd' (string expected, got no value)
ftp.download('x')	w:1: bad argument #2 to field 'download' (string expected, got no value)
table.deep_copy()	w:1: bad argument #1 to field 'deep_copy' (table expected, got no value)
table.deep_dump()	w:1: bad argument #1 to field 'deep_dump' (table expected, got no value)
table.deep_print()	w:1: bad argument #1 to field 'deep_print' (table expected, got no value)
table.load_string()	w:1: bad argument #1 to field 'load_string' (string expected, got no value)
utils.qr_encode()	w:1: bad argument #1 to 'qr_encode' (string expected, got no value)
utils.hotp_next()	w:1: bad argument #1 to 'hotp_next' (string expected, got no value)
utils.date_from_format()	w:1: bad argument #1 to 'date_from_format' (string expected, got no value)
utils.launch_args(5)	NO ERROR table
proc_put()	w:1: bad argument #1 to 'proc_put' (string expected, got no value)
proc_put('cx')	NO ERROR string
proc_get()	w:1: bad argument #1 to 'proc_get' (string expected, got no value)
proc_queue_push()	w:1: bad argument #1 to 'proc_queue_push' (string expected, got no value)
proc_queue_push('cx')	w:1: bad argument #2 to 'proc_queue_push' (string expected, got no value)
proc_take()	w:1: bad argument #1 to 'proc_take' (string expected, got no value)
proc_queue_size()	w:1: bad argument #1 to 'proc_queue_size' (string expected, got no value)
proc_queue_pop()	w:1: bad argument #1 to 'proc_queue_pop' (string expected, got no value)
proc_queue_clear()	w:1: bad argument #1 to 'proc_queue_clear' (string expected, got no value)
proc_queue_read()	w:1: bad argument #1 to 'proc_queue_read' (string expected, got no value)
proc_queue_pop_front()	w:1: bad argument #1 to 'proc_queue_pop_front' (string expected, got no value)
proc_queue_pop_value()	w:1: bad argument #1 to 'proc_queue_pop_value' (string expected, got no value)
proc_queue_count_value()	w:1: bad argument #1 to 'proc_queue_count_value' (string expected, got no value)
proc_dict_run()	w:1: bad argument #1 to 'proc_dict_run' (string expected, got no value)
proc_get({})	w:1: bad argument #1 to 'proc_get' (string expected, got table)
pasteboard.write()	w:1: bad argument #1(data) to field 'write' (string expected, got no value)
register_atexit()	w:1: bad argument #1 to global 'register_atexit' (string expected, got no value)
register_atexit('x')	w:1: bad argument #2 to global 'register_atexit' (function.nil expected, got no value)
register_atexit('x', 5)	w:1: bad argument #2 to global 'register_atexit' (function.nil expected, got integer)
webview.eval()	w:1: bad argument #1(js) to field 'eval' (string expected, got no value)
webview.eval({})	w:1: bad argument #1(js) to field 'eval' (string expected, got table)
webview.show(5)	w:1: bad argument #1(config) to field 'show' (table expected, got integer)
webview.destroy('x')	w:1: bad argument #1(wv_id) to field 'destroy' (opt.integer expected, got string)
NSLog()	NO ERROR nil
jbroot({})	w:1: bad argument #1 to 'jbroot' (string expected, got table)
rootfs({})	w:1: bad argument #1 to 'rootfs' (string expected, got table)
nLog()	NO ERROR nil
dialog():add_label()	w:1: bad argument #1(label) to method 'add_label' (string expected, got no value)
dialog():add_input()	w:1: bad argument #1(label) to method 'add_input' (string expected, got no value)
dialog():add_switch()	w:1: bad argument #1(label) to method 'add_switch' (string expected, got no value)
dialog():add_picker()	w:1: bad argument #1(label) to method 'add_picker' (string expected, got no value)
dialog():add_radio()	w:1: bad argument #1(label) to method 'add_radio' (string expected, got no value)
dialog():add_checkbox()	w:1: bad argument #1(label) to method 'add_checkbox' (string expected, got no value)
dialog():add_image()	w:1: bad argument #1(image) to method 'add_image' (table.string.userdata expected, got no value)
dialog():add_range()	w:1: bad argument #1(label) to method 'add_range' (string expected, got no value)
dialog():title({})	w:1: bad argument #1(title) to method 'title' (string expected, got table)
dialog():set_config()	w:1: bad argument #1(config_name) to method 'set_config' (string expected, got no value)
dialog():timeout()	w:1: bad argument #1(timeout_s) to method 'timeout' (number expected, got no value)
dialog():set_size()	NO ERROR table
matrix_dict()	w:1: attempt to call a table value (global 'matrix_dict')
matrix_dict.new and matrix_dict.new()	NO ERROR userdata
dm and dm.load and 1	NO ERROR nil
path_normalize()	w:1: bad argument #1 to 'path_normalize' (string expected, got no value)
lfs.attributes()	w:1: bad argument #1 to 'attributes' (string expected, got no value)
lfs.dir()	w:1: bad argument #1 to 'dir' (string expected, got no value)
lfs.mkdir()	w:1: bad argument #1 to 'mkdir' (string expected, got no value)
string.md5()	w:1: bad argument #1 to 'md5' (string expected, got no value)
string.starts_with()	w:1: bad argument #1(src) to field 'starts_with' (string expected, got no value)
string.random({})	w:1: bad argument #1(src) to field 'random' (string expected, got table)
utf8.char('x')	w:1: bad argument #1 to 'char' (number expected, got string)
math.floor()	w:1: bad argument #1 to 'floor' (number expected, got no value)
]====])

part('rights, limits of os.run, extensions', [====[
local function e(name, f, ...) local r = table.pack(xpcall(f, function(m) return m end, ...)) local o = {} for i = 1, r.n do o[i] = (s(type(r[i]) == 'string' and r[i]:gsub('%[string ""%]', 'S') or r[i]):gsub('0x%x+', '0x')) end print(name, r.n, table.concat(o, ' | ')) end
-- os.run, lchmod, file names
e('run in tab', function() local x = os.run('cat', 2, {}) return x end) e('run in num', function() return os.run('cat', 2, 5) end) e('run kill', function() return os.run('kill -9 $$') end) e('run big limit err', function() return os.run('echo x >&2; sleep 3', 0.4) end) e('run stdin limit', function() return os.run('cat; sleep 3', 0.4, 'abc') end)
file.writes(L .. 'cx_m', 'x') e('lchmod', function() return sys.lchmod(L .. 'cx_m') end) e('perm', function() return file.attrs(L .. 'cx_m').permissions end) e('lchmod 2', function() return sys.lchmod(L .. 'cx_m', 384) end) e('perm2', function() return file.attrs(L .. 'cx_m').permissions end) e('lchmod s', function() return sys.lchmod(L .. 'cx_m', '0644') end) e('perm3', function() return file.attrs(L .. 'cx_m').permissions end) e('lchmod rw', function() return sys.lchmod(L .. 'cx_m', 'rwxr-xr-x') end) e('perm4', function() return file.attrs(L .. 'cx_m').permissions end) e('lchmod bad', function() return sys.lchmod(L .. 'cx_m', 'zz') end) e('lchmod no', function() return sys.lchmod(L .. 'cx_no', 384) end) e('chmod', function() return sys.chmod(L .. 'cx_m', 384) end) e('chmod no', function() return sys.chmod(L .. 'cx_no', 384) end) e('chmod 1', function() return sys.chmod(L .. 'cx_m') end) e('lchown', function() return sys.lchown(L .. 'cx_m', 501, 501) end) e('lchown no', function() return sys.lchown(L .. 'cx_no', 501, 501) end) e('lchown 1', function() local x = sys.lchown(L .. 'cx_m') return x end) e('lchmod_r', function() return sys.lchmod_r(L .. 'cx_m', 420) end) e('lchown_r', function() return sys.lchown_r(L .. 'cx_m', 501, 501) end) e('lchownmod_r', function() return sys.lchownmod_r(L .. 'cx_m', 501, 501, 420) end) e('lchmod_r no', function() return sys.lchmod_r(L .. 'cx_no', 420) end) e('xattrs', function() return sys.remove_all_xattrs(L .. 'cx_m') end) e('xattrs no', function() return sys.remove_all_xattrs(L .. 'cx_no') end)
os.remove('/var/mobile/Media/1ferver/log/cx_m')
for _, x in ipairs { 'a b', 'txt.', 'a..b', 'ü', 'A_1-', '~', 'x\ty', 'x\n' } do e('ext ' .. x, function() return path_add_extension('/a/b', x), path_extension('/a/b.' .. x) end) end
e('dd ts', function() return (table.deep_dump(setmetatable({ 1 }, { __tostring = function() return 'obj' end })):gsub('0x%x+', '0x')) end) e('dd ts nl', function() return (table.deep_dump(setmetatable({ 1 }, { __tostring = function() return 'a\nb' end })):gsub('0x%x+', '0x')) end) e('dd inner', function() return (table.deep_dump({ x = setmetatable({ 1 }, { __tostring = function() return 'in' end }) }):gsub('0x%x+', '0x')) end)
e('sys.sec', function() return thread.sleep() end) e('nohup', function() return select('#', sys.nohup()) end) e('gidpid', function() return sys.getpgid(0) == sys.getpgid(), sys.getppid and type(sys.getppid()) end) e('dlopen no', function() return sys.dlopen('/no/such.dylib') end) e('sys.setpgid', function() local x = sys.setpgid('x') return x end)
e('msgtest', function() return debug.getinfo(msgtest, 'S').what end) e('sigs', function() local x = sys.signal('x') return x end) e('sig 2', function() local x = sys.signal(31, {}) return x end) e('sig 3', function() local x = sys.signal(31, 'x') return x end)
]====], [====[
run in num	6	true | true | "exit" | integer 0 | "5" | ""
run kill	6	true | false | "signal" | integer 9 | "" | ""
run big limit err	6	true | false | "killed" | integer 9 | "" | "x\n"
run stdin limit	6	true | false | "killed" | integer 9 | "abc" | ""
lchmod 2	2	true | integer 0
perm2	2	true | "rw-------"
lchmod s	2	true | integer 0
perm3	2	true | "rw-r--r--"
lchmod rw	2	true | integer 0
perm4	2	true | "rwxr-xr-x"
chmod	2	true | integer 0
lchmod_r	2	true | integer 0
xattrs	2	true | true
ext a b	3	true | nil | ""
ext txt.	3	true | nil | ""
ext a..b	3	true | "/a/b.a..b" | "b"
ext ü	3	true | "/a/b.ü" | "ü"
ext A_1-	3	true | "/a/b.A_1-" | "A_1-"
ext ~	3	true | "/a/b.~" | "~"
ext x	y	3	true | "/a/b.x\9y" | "x\9y"
dd ts	2	true | "{ -- obj\n\9[1] = 1,\n}\n"
dd ts nl	2	true | "{ -- a\nb\n\9[1] = 1,\n}\n"
dd inner	2	true | "{ -- table: 0x\n\9x = { -- in\n\9\9[1] = 1,\n\9},\n}\n"
sys.sec	1	true
]====])

file.remove(HOME) assert(count == 1399, count) if #wrong > 0 then error(#wrong .. ' of ' .. count .. ' answers differ:\n' .. table.concat(wrong, '\n', 1, math.min(#wrong, 20)), 0) end
sys.log('observed_cx: ' .. count .. ' answers')
-- A script that is itself marked with set_no_block ends at its next wait when no other task keeps it alive. Nothing may follow.
thread.set_no_block(thread.dispatch(function() sys.msleep(1e6) end)) thread.set_no_block(thread.current_id()) sys.msleep(20) error('the script went on')

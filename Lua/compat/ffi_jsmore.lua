-- The Lua half of the xxt modules of a jscore context (Lua/compat/jsnode/xxt.js): call(target, name, json of the arguments) -> json of the results. XtouchPR's own code.
-- target: a global table or module of the script ("screen", "sys", ...), "_G" (a global function), "$m" (method `name` of the object given first), "$c" (call the function given first),
-- "$g" (field `name` of the object given first), "$f" (forget the handles whose numbers follow). Arguments: a JSON array; {"$b": hex} is a string of bytes, {"$h": n} an object handed out before.
-- Results: a JSON array of everything the function returned (a table whose keys are exactly 1..#t is a list, any other table an object). A string that is not UTF-8 goes as {"$b": hex}; userdata, functions and threads stay here and go as {"$h": n, "$t": type name}.
local handles, last = {}, 0
local ok, json = pcall(require, 'cjson') if not ok or type(json) ~= 'table' then json = require('json') end
local null = json.null
local escapes = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
local function control(c) return escapes[c] or ('\\u%04x'):format(c:byte()) end
local function hex(c) return ('%02x'):format(c:byte()) end
local encode
local function text(s) if utf8.len(s) then return '"' .. s:gsub('[%c"\\\127]', control) .. '"' end return '{"$b":"' .. s:gsub('.', hex) .. '"}' end
function encode(v, seen)
  local t = type(v)
  if v == nil or v == null then return 'null' end
  if t == 'boolean' then return v and 'true' or 'false' end
  if t == 'number' then
    if math.type(v) == 'integer' then return ('%d'):format(v) end
    if v ~= v or v == math.huge or v == -math.huge then return 'null' end
    return ('%.17g'):format(v)
  end
  if t == 'string' then return text(v) end
  if t == 'table' then
    if seen[v] then error('a table that contains itself cannot go to JavaScript', 0) end
    seen[v] = true
    local out, n = {}, #v
    local list = true
    for k in pairs(v) do if not (math.type(k) == 'integer' and k >= 1 and k <= n) then list = false break end end          -- a list: only keys 1..#v (an empty table is a list)
    if list then for i = 1, n do out[i] = encode(v[i], seen) end seen[v] = nil return '[' .. table.concat(out, ',') .. ']' end
    local keys = {}
    for k in pairs(v) do local kt = type(k) if kt == 'string' or kt == 'number' then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)          -- one order every time
    for i, k in ipairs(keys) do out[i] = text(tostring(k)) .. ':' .. encode(v[k], seen) end
    seen[v] = nil
    return '{' .. table.concat(out, ',') .. '}'
  end
  last = last + 1 handles[last] = v
  local mt = getmetatable(v)
  return ('{"$h":%d,"$t":%s}'):format(last, text(type(mt) == 'table' and type(rawget(mt, '__name')) == 'string' and rawget(mt, '__name') or t))
end
local function decode(v)
  if v == null then return nil end
  if type(v) ~= 'table' then return v end
  local b, h = rawget(v, '$b'), rawget(v, '$h')
  if type(b) == 'string' then return (b:gsub('%x%x', function(x) return string.char(tonumber(x, 16)) end)) end
  if h ~= nil then local o = handles[h] if o == nil then error('this object of the script is gone', 0) end return o end
  local out = {}
  for k, x in pairs(v) do out[k] = decode(x) end
  return out
end
-- Names of the JavaScript modules that no Lua module has (seen on 1.3.8-20261225, 29 Dec 2026): always texts, empty when the device has none. Made here: a number of the device may be too long for JavaScript.
local function about(key, form) return function() local v = sys.MGCopyAnswer(key) if v == nil then return '' end return form and math.type(v) == 'integer' and form:format(v) or tostring(v) end end
local ONLY = { ['device.ecid'] = about('UniqueChipID', '%016X'), ['device.chipid'] = about('ChipID', '%08X'), ['device.imei'] = about('InternationalMobileEquipmentIdentity'), ['device.bluetooth_mac'] = about('BluetoothAddress') }
return function(target, name, j)
  local list = json.decode(j)
  local n, args = #list, {}
  for i = 1, n do args[i] = decode(list[i]) end
  if target == '$f' then for i = 1, n do handles[args[i]] = nil end return '[]' end
  local f
  if target == '$m' or target == '$g' then
    local o = args[1]
    if o == nil then error('no object', 0) end
    f = o[name]
    if target == '$g' then return '[' .. encode(f, {}) .. ']' end
    if f == nil then error(name .. ' is not a method of this object', 0) end
  elseif target == '$c' then f = args[1] for i = 1, n do args[i] = args[i + 1] end n = n - 1
  else
    local t = _G
    if target ~= '_G' then t = _G[target] if type(t) ~= 'table' then local found, m = pcall(require, target) t = found and m or nil end end
    f = (type(t) == 'table' or type(t) == 'userdata') and t[name] or nil
    if f == nil then f = ONLY[target .. '.' .. name] end
    if f == nil then error(target .. '.' .. name .. ' is not available here', 0) end
    if type(f) ~= 'function' then return '[' .. encode(f, {}) .. ']' end
  end
  local r = table.pack(pcall(f, table.unpack(args, 1, n)))
  if not r[1] then                                                         -- the error as the script would see it, without this file's position and with the function's own name
    local e = r[2]
    if type(e) == 'string' then e = e:gsub('^ffi_jsmore%.lua:%d+: ', ''):gsub("^(bad argument #%d+ to )'%?'", "%1'" .. (target:sub(1, 1) == '$' and name or target .. '.' .. name) .. "'") end
    error(e, 0)
  end
  local out = {}
  for i = 2, r.n do out[i - 1] = encode(r[i], {}) end
  return '[' .. table.concat(out, ',') .. ']'
end, handles

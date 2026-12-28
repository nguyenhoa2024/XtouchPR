-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
local base = file.currentdir()
local dir = base .. '/codex-' .. utils.gen_uuid()
assert(file.mkdir_p(dir))
assert(file.chdir(dir))
local function outcome(f, ...)
    local r = table.pack(pcall(f, ...))
    if not r[1] then return "!" .. tostring(r[2]):gsub("^.-:%d+: ", "") end
    local t = {}
    for i = 2, r.n do
        local v = r[i]
        t[i-1] = type(v) == "boolean" and tostring(v) or type(v)
    end
    return "(" .. table.concat(t, ",") .. ")"
end
local function probe(name, f, ...)
    local expected = {...}
    local actual = {outcome(f), outcome(f,nil), outcome(f,""), outcome(f,"雪"), outcome(f,"雪",nil,nil,nil,nil,"extra")}
    for i, v in ipairs(actual) do
        assert(v == (expected[i] or expected[#expected]), name .. " case " .. i .. " got " .. v)
    end
end

probe("plist.data_convert", plist.data_convert, "!bad argument #1 to 'plist.data_convert' (string expected, got no value)", "!bad argument #1 to 'plist.data_convert' (string expected, got nil)", "(nil)")
probe("plist.dump", plist.dump, "!bad argument #1 to 'plist.dump' (table expected, got no value)", "!bad argument #1 to 'plist.dump' (table expected, got nil)", "!bad argument #1 to 'plist.dump' (table expected, got string)")
probe("plist.load", plist.load, "!bad argument #1 to 'plist.load' (string expected, got no value)", "!bad argument #1 to 'plist.load' (string expected, got nil)", "(nil)")
probe("plist.read", plist.read, "!bad argument #1 to 'plist.read' (string expected, got no value)", "!bad argument #1 to 'plist.read' (string expected, got nil)", "(nil,string)")
probe("plist.write", plist.write, "!bad argument #1(file_name) to 'plist.write' (string expected, got no value)", "!bad argument #1(file_name) to 'plist.write' (string expected, got nil)", "!bad argument #2(table) to 'plist.write' (table expected, got no value)", "!bad argument #2(table) to 'plist.write' (table expected, got no value)", "!bad argument #2(table) to 'plist.write' (table expected, got nil)")

local t = {k='雪'}
for _, format in ipairs{'xml','XML','binary','openstep'} do
    assert(plist.load(plist.dump(t,format)).k == t.k, format)
end
assert(not pcall(plist.dump,t,'Binary'))
assert(plist.write('p',t,true) and file.reads('p'):sub(1,8)=='bplist00')
assert(plist.write('p',t,'other') and file.reads('p'):find('<plist'))
assert(plist.read('p').k == t.k)
assert(plist.load(plist.data_convert(plist.dump(t),'binary')).k == t.k)
local empty = plist.load('<plist><array/></plist>')
assert(getmetatable(empty) == json.array_mt and json.encode(empty) == '[]')
for _, v in ipairs{1,1.5} do
    local ok, message = pcall(plist.write,'p',v)
    assert(not ok and message:find('table expected, got '..math.type(v),1,true))
end
assert(file.chdir(base))
assert(file.remove(dir))

-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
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

probe("table.deep_copy", table.deep_copy, "!bad argument #1 to 'table.deep_copy' (table expected, got no value)", "!bad argument #1 to 'table.deep_copy' (table expected, got nil)", "!bad argument #1 to 'table.deep_copy' (table expected, got string)")
probe("table.deep_dump", table.deep_dump, "!bad argument #1 to 'table.deep_dump' (table expected, got no value)", "!bad argument #1 to 'table.deep_dump' (table expected, got nil)", "!bad argument #1 to 'table.deep_dump' (table expected, got string)")
probe("table.load_string", table.load_string, "!bad argument #1 to 'table.load_string' (string expected, got no value)", "!bad argument #1 to 'table.load_string' (string expected, got nil)", "()")

local original = setmetatable({a={'雪'}},{__index={b=1}})
local copy = table.deep_copy(original)
assert(copy.b == 1 and copy.a ~= original.a and copy.a[1]=='雪')
assert(table.load_string(table.deep_dump(copy)).a[1]=='雪')

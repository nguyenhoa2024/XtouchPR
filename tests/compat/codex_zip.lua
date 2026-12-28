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

probe("zip.open", zip.open, "!bad argument #1 to 'zip.open' (string expected, got no value)", "!bad argument #1 to 'zip.open' (string expected, got nil)", "(nil,string)")

local z = assert(zip.open('archive.zip',zip.CREATE))
assert(z:add('雪.txt','hello'))
z:close()
z = assert(zip.open('archive.zip',zip.RDONLY))
assert(z:name(1)=='雪.txt')
z:close()
assert(file.chdir(base))
assert(file.remove(dir))

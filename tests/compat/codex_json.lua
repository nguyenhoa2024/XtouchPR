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

probe("json.decode", json.decode, "!bad argument #1(json) to 'json.decode' (string expected, got no value)", "!bad argument #1(json) to 'json.decode' (string expected, got nil)", "(nil,string)")
probe("json.encode", json.encode, "!bad argument #1 to 'jsonEncode' (expected 1 argument)", "(string)")
probe("json.load", json.load, "!bad argument #1 to 'read' (string expected, got nil)", "!bad argument #1 to 'read' (string expected, got nil)", "(nil,string)")
probe("json.dump", json.dump, "!bad argument #1 to 'write' (string expected, got nil)", "!bad argument #1 to 'write' (string expected, got nil)", "(false,string)", "(true)")

assert(json.decode('null') == json.null and json.decode('null',false) == nil)
assert(json.encode('\255') == '"\255"')
local _, count = json.encode({[1]=1,['1']=2}):gsub('"1":','')
assert(count == 2)
assert(json.dump('j',{x='雪'}) and json.load('j').x == '雪')
assert(file.chdir(base))
assert(file.remove(dir))

-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
local ok, sqlite = pcall(require, 'sqlite3')
if not ok then
    assert(sqlite:find("require('sqlite3')", 1, true) and sqlite:find("lsqlite3", 1, true))
    return -- minimal handbook build
end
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

probe("sqlite.open", sqlite.open, "!bad argument #1 to 'sqlite3.open' (string expected, got no value)", "!bad argument #1 to 'sqlite3.open' (string expected, got nil)", "(userdata)")
probe("sqlite.open_memory", sqlite.open_memory, "(userdata)")
probe("sqlite.version", sqlite.version, "(string)")

local db = assert(sqlite.open('雪.db'))
assert(db:exec("CREATE TABLE t(x); INSERT INTO t VALUES ('雪')") == sqlite.OK)
assert(db:exec('SELECT * FROM missing') == sqlite.ERROR)
assert(db:errmsg():find('no such table: missing',1,true))
db:close()
db = assert(sqlite.open('雪.db'))
for row in db:nrows('SELECT x FROM t') do assert(row.x=='雪') end
db:close()
assert(file.chdir(base))
assert(file.remove(dir))

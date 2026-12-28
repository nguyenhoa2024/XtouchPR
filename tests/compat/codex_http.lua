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

probe("http.delete", http.delete, "!bad argument #1(session) to 'http.delete' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.delete' (http_session_object expected, got nil)", "(number,string,string)")
probe("http.download", http.download, "!bad argument #1 to '?' (string expected, got no value)", "!bad argument #1 to '?' (string expected, got no value)", "!bad argument #2 to '?' (string expected, got no value)")
probe("http.get", http.get, "!bad argument #1(session) to 'http.get' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.get' (http_session_object expected, got nil)", "(number,string,string)")
probe("http.head", http.head, "!bad argument #1(session) to 'http.head' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.head' (http_session_object expected, got nil)", "(number,string,string)")
probe("http.post", http.post, "!bad argument #1(session) to 'http.post' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.post' (http_session_object expected, got nil)", "(number,string,string)")
probe("http.put", http.put, "!bad argument #1(session) to 'http.put' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.put' (http_session_object expected, got nil)", "(number,string,string)")
probe("http.table_to_form_urlencoded", http.table_to_form_urlencoded, "(nil)")
probe("httpGet", httpGet, "!bad argument #1(session) to 'http.get' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.get' (http_session_object expected, got nil)", "(string)")
probe("httpPost", httpPost, "!bad argument #1(session) to 'http.post' (http_session_object expected, got nil)", "!bad argument #1(session) to 'http.post' (http_session_object expected, got nil)", "(string)")

assert(http.table_to_form_urlencoded({a='雪'}) == 'a=%E9%9B%AA')

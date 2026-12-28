-- PC edge cases. Expected columns: missing, nil, empty, Unicode, extra arguments.
local function outcome(f, ...)
    local r = table.pack(pcall(f, ...))
    if not r[1] then return "!" .. tostring(r[2]):gsub("string%.fromgbk","string.from_gbk"):gsub("string%.fromhex","string.from_hex"):gsub("string%.tohex","string.to_hex"):gsub("^.-:%d+: ", "") end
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

probe("string.aes128_decrypt", string.aes128_decrypt, "!bad argument #1 to 'string.aes128_decrypt' (string expected, got no value)", "!bad argument #1 to 'string.aes128_decrypt' (string expected, got nil)", "!bad argument #2 to 'string.aes128_decrypt' (string expected, got no value)", "!bad argument #2 to 'string.aes128_decrypt' (string expected, got no value)", "!bad argument #2 to 'string.aes128_decrypt' (string expected, got nil)")
probe("string.aes128_encrypt", string.aes128_encrypt, "!bad argument #1 to 'string.aes128_encrypt' (string expected, got no value)", "!bad argument #1 to 'string.aes128_encrypt' (string expected, got nil)", "!bad argument #2 to 'string.aes128_encrypt' (string expected, got no value)", "!bad argument #2 to 'string.aes128_encrypt' (string expected, got no value)", "!bad argument #2 to 'string.aes128_encrypt' (string expected, got nil)")
probe("string.atrim", string.atrim, "!bad argument #1 to 'string.atrim' (string expected, got no value)", "!bad argument #1 to 'string.atrim' (string expected, got nil)", "(string)")
probe("string.base64_decode", string.base64_decode, "!bad argument #1 to 'string.base64_decode' (string expected, got no value)", "!bad argument #1 to 'string.base64_decode' (string expected, got nil)", "(string)")
probe("string.base64_encode", string.base64_encode, "!bad argument #1 to 'string.base64_encode' (string expected, got no value)", "!bad argument #1 to 'string.base64_encode' (string expected, got nil)", "(string)")
probe("string.compare_version", string.compare_version, "!bad argument #1 to 'string.compare_version' (string expected, got no value)", "!bad argument #1 to 'string.compare_version' (string expected, got nil)", "!bad argument #2 to 'string.compare_version' (string expected, got no value)", "!bad argument #2 to 'string.compare_version' (string expected, got no value)", "!bad argument #2 to 'string.compare_version' (string expected, got nil)")
probe("string.decode_uri", string.decode_uri, "!bad argument #1(src) to 'string.decode_uri' (string expected, got no value)", "!bad argument #1(src) to 'string.decode_uri' (string expected, got nil)", "(string)")
probe("string.decode_uri_component", string.decode_uri_component, "!bad argument #1(src) to 'string.decode_uri_component' (string expected, got no value)", "!bad argument #1(src) to 'string.decode_uri_component' (string expected, got nil)", "(string)")
probe("string.encode_uri", string.encode_uri, "!bad argument #1(src) to 'string.encoder' (string expected, got no value)", "!bad argument #1(src) to 'string.encoder' (string expected, got nil)", "(string)")
probe("string.encode_uri_component", string.encode_uri_component, "!bad argument #1(src) to 'string.encoder' (string expected, got no value)", "!bad argument #1(src) to 'string.encoder' (string expected, got nil)", "(string)")
probe("string.ends_with", string.ends_with, "!bad argument #1(src) to 'string.ends_with' (string expected, got no value)", "!bad argument #1(src) to 'string.ends_with' (string expected, got nil)", "!bad argument #2(suffix) to 'string.ends_with' (string expected, got no value)", "!bad argument #2(suffix) to 'string.ends_with' (string expected, got no value)", "!bad argument #2(suffix) to 'string.ends_with' (string expected, got nil)")
probe("string.from_gbk", string.from_gbk, "!bad argument #1 to 'string.from_gbk' (string expected, got no value)", "!bad argument #1 to 'string.from_gbk' (string expected, got nil)", "(nil,string)")
probe("string.from_hex", string.from_hex, "!bad argument #1 to 'string.from_hex' (string expected, got no value)", "!bad argument #1 to 'string.from_hex' (string expected, got nil)", "(string)", "(nil,string)")
probe("string.hmac_sha1", string.hmac_sha1, "!bad argument #1 to '?' (string expected, got nil)", "!bad argument #1 to '?' (string expected, got nil)", "!bad argument #2 to '?' (string expected, got nil)")
probe("string.hmac_sha256", string.hmac_sha256, "!bad argument #1 to '?' (string expected, got nil)", "!bad argument #1 to '?' (string expected, got nil)", "!bad argument #2 to '?' (string expected, got nil)")
probe("string.lpad", string.lpad, "!bad argument #1(src) to 'string.pad_start' (string expected, got no value)", "!bad argument #1(src) to 'string.pad_start' (string expected, got nil)", "!bad argument #2(length) to 'string.pad_start' (integer expected, got no value)", "!bad argument #2(length) to 'string.pad_start' (integer expected, got no value)", "!bad argument #2(length) to 'string.pad_start' (integer expected, got nil)")
probe("string.ltrim", string.ltrim, "!bad argument #1 to 'string.ltrim' (string expected, got no value)", "!bad argument #1 to 'string.ltrim' (string expected, got nil)", "(string)")
probe("string.md5", string.md5, "!bad argument #1 to 'md5String' (string expected, got no value)", "!bad argument #1 to 'md5String' (string expected, got nil)", "(string)")
probe("string.random", string.random, "!bad argument #1(src) to 'string.random' (string expected, got no value)", "!bad argument #1(src) to 'string.random' (string expected, got nil)", "!bad argument #1 to 'string.random' (non-empty string expected, got '')", "(string)")
probe("string.rpad", string.rpad, "!bad argument #1(src) to 'string.pad_end' (string expected, got no value)", "!bad argument #1(src) to 'string.pad_end' (string expected, got nil)", "!bad argument #2(length) to 'string.pad_end' (integer expected, got no value)", "!bad argument #2(length) to 'string.pad_end' (integer expected, got no value)", "!bad argument #2(length) to 'string.pad_end' (integer expected, got nil)")
probe("string.rtrim", string.rtrim, "!bad argument #1 to 'string.rtrim' (string expected, got no value)", "!bad argument #1 to 'string.rtrim' (string expected, got nil)", "(string)")
probe("string.sha1", string.sha1, "!bad argument #1 to 'string.sha1' (string expected, got no value)", "!bad argument #1 to 'string.sha1' (string expected, got nil)", "(string)")
probe("string.split", string.split, "!bad argument #1 to 'string.split' (string expected, got no value)", "!bad argument #1 to 'string.split' (string expected, got nil)", "!bad argument #2 to 'string.split' (string expected, got no value)", "!bad argument #2 to 'string.split' (string expected, got no value)", "!bad argument #2 to 'string.split' (string expected, got nil)")
probe("string.starts_with", string.starts_with, "!bad argument #1(src) to 'string.starts_with' (string expected, got no value)", "!bad argument #1(src) to 'string.starts_with' (string expected, got nil)", "!bad argument #2(prefix) to 'string.starts_with' (string expected, got no value)", "!bad argument #2(prefix) to 'string.starts_with' (string expected, got no value)", "!bad argument #2(prefix) to 'string.starts_with' (string expected, got nil)")
probe("string.strip_utf8_bom", string.strip_utf8_bom, "!bad argument #1(src) to 'string.strip_utf8_bom' (string expected, got no value)", "!bad argument #1(src) to 'string.strip_utf8_bom' (string expected, got nil)", "(string)")
probe("string.to_hex", string.to_hex, "!bad argument #1 to 'string.to_hex' (string expected, got no value)", "!bad argument #1 to 'string.to_hex' (string expected, got nil)", "(string)")
probe("string.trim", string.trim, "!bad argument #1 to 'string.trim' (string expected, got no value)", "!bad argument #1 to 'string.trim' (string expected, got nil)", "(string)")

assert(string.compare_version('-1','0') < 0)
assert(string.decode_uri('%2F%3F') == '%2F%3F')
assert(string.lpad('雪abc',2) == '雪abc' and string.rpad('abc',1) == 'abc')
assert(string.from_hex(string.to_hex('雪')) == '雪')
assert(string.base64_decode(string.base64_encode('雪')) == '雪')
assert(string.decode_uri_component(string.encode_uri_component('雪?')) == '雪?')
assert(string.trim(' 雪 ') == '雪')
assert(string.starts_with('雪!', '雪') and string.ends_with('!雪','雪'))
probe("string.find", string.find, "!bad argument #1 to 'string.find' (string expected, got no value)", "!bad argument #1 to 'string.find' (string expected, got nil)", "!bad argument #2 to 'string.find' (string expected, got no value)", "!bad argument #2 to 'string.find' (string expected, got no value)", "!bad argument #2 to 'string.find' (string expected, got nil)")
assert(string.find('ab cd','%s%s') == nil and string.find(' a ','[^%s]') == 2)

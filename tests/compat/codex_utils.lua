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

probe("utils.add_contacts", utils.add_contacts, "!bad argument #1(contacts) to 'utils.add_contacts' (table expected, got no value)", "!bad argument #1(contacts) to 'utils.add_contacts' (table expected, got nil)", "!bad argument #1(contacts) to 'utils.add_contacts' (table expected, got string)")
probe("utils.date_from_format", utils.date_from_format, "!bad argument #1 to 'utils.date_from_format' (string expected, got no value)", "!bad argument #1 to 'utils.date_from_format' (string expected, got nil)", "!bad argument #2 to 'utils.date_from_format' (string expected, got no value)", "!bad argument #2 to 'utils.date_from_format' (string expected, got no value)", "!bad argument #2 to 'utils.date_from_format' (string expected, got nil)")
probe("utils.date_from_rfc1123", utils.date_from_rfc1123, "!bad argument #1 to 'utils.date_from_rfc1123' (string expected, got no value)", "!bad argument #1 to 'utils.date_from_rfc1123' (string expected, got nil)", "(nil,string)")
probe("utils.date_from_rfc3339", utils.date_from_rfc3339, "!bad argument #1 to 'utils.date_from_rfc3339' (string expected, got no value)", "!bad argument #1 to 'utils.date_from_rfc3339' (string expected, got nil)", "(nil,string)")
probe("utils.date_to_format", utils.date_to_format, "!bad argument #1 to 'utils.date_to_format' (string expected, got no value)", "!bad argument #1 to 'utils.date_to_format' (string expected, got nil)", "!bad argument #2 to 'utils.date_to_format' (number expected, got no value)", "!bad argument #2 to 'utils.date_to_format' (number expected, got no value)", "!bad argument #2 to 'utils.date_to_format' (number expected, got nil)")
probe("utils.date_to_rfc1123", utils.date_to_rfc1123, "!bad argument #1 to 'utils.date_to_rfc1123' (number expected, got no value)", "!bad argument #1 to 'utils.date_to_rfc1123' (number expected, got nil)", "!bad argument #1 to 'utils.date_to_rfc1123' (number expected, got string)")
probe("utils.date_to_rfc3339", utils.date_to_rfc3339, "!bad argument #1 to 'utils.date_to_rfc3339' (number expected, got no value)", "!bad argument #1 to 'utils.date_to_rfc3339' (number expected, got nil)", "!bad argument #1 to 'utils.date_to_rfc3339' (number expected, got string)")
probe("utils.gen_uuid", utils.gen_uuid, "(string)")
probe("utils.hotp_counter", utils.hotp_counter, "!bad argument #1 to 'utils.hotp_counter' (number expected, got no value)", "!bad argument #1 to 'utils.hotp_counter' (number expected, got nil)", "!bad argument #1 to 'utils.hotp_counter' (number expected, got string)")
probe("utils.hotp_next", utils.hotp_next, "!bad argument #1 to 'utils.hotp_next' (string expected, got no value)", "!bad argument #1 to 'utils.hotp_next' (string expected, got nil)", "(nil,string)")
probe("utils.is_launch_via_app", utils.is_launch_via_app, "(false)")
probe("utils.launch_args", utils.launch_args, "(table)")
probe("utils.qr_encode", utils.qr_encode, "!bad argument #1 to 'utils.qr_encode' (string expected, got no value)", "!bad argument #1 to 'utils.qr_encode' (string expected, got nil)", "!bad argument #1 to 'string.qr_encode' (length > 0 and zero terminated string expected)", "(userdata)")
probe("utils.remove_all_contacts", utils.remove_all_contacts, "(false,string)")
probe("utils.totp_next", utils.totp_next, "!bad argument #1 to 'utils.totp_next' (number expected, got no value)", "!bad argument #1 to 'utils.totp_next' (number expected, got nil)", "!bad argument #1 to 'utils.totp_next' (number expected, got string)")
probe("utils.video_to_album", utils.video_to_album, "!bad argument #1(path) to 'utils.video_to_album' (string expected, got no value)", "!bad argument #1(path) to 'utils.video_to_album' (string expected, got nil)", "(false,string)")
probe("utils.open_code_scanner", utils.open_code_scanner, "(nil,string)", "(nil,string)", "(false)")

assert(utils.date_from_rfc1123('Thu, 01 Jan 1970 00:00:00 GMT') == 0)
assert(utils.date_from_rfc3339('1970-01-01T01:00:00+01:00') == 0)
assert(utils.date_from_rfc3339(utils.date_to_rfc3339(123456)) == 123456)
assert(utils.date_from_rfc1123(utils.date_to_rfc1123(123456)) == 123456)
for _, bad in ipairs{'雪','a b','%xz'} do
    local url = 'otpauth://hotp/'..bad..'?secret=ABCDEFGH'
    assert(utils.hotp_counter(1,url) == nil)
    assert(utils.hotp_next(url) == nil)
    assert(utils.totp_next(0,(url:gsub('hotp','totp',1))) == nil)
end

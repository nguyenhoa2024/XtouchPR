-- LuaSec additions of the original: which names a certificate stands for (checkhost), with every option word. Answers of the original on a phone, 2026-12-28.
-- Throw-away certificates made for this test (their keys were never kept): A many names, B and C only a common name, D a common name and an address, E a common name and another name.
local CERTS = { A = [[
-----BEGIN CERTIFICATE-----
MIICTzCCAfagAwIBAgIUOqI+HnxGAbziQRN58trzcCo1v/swCgYIKoZIzj0EAwIw
FTETMBEGA1UEAwwKcGxhaW4udGVzdDAeFw0yNjEyMjcxODE2MjhaFw0zNjEyMjQx
ODE2MjhaMBUxEzARBgNVBAMMCnBsYWluLnRlc3QwWTATBgcqhkjOPQIBBggqhkjO
PQMBBwNCAASUMSFZ1XoKLiexWHclajzNcDYyTPQX8AoiqIpDXom/ux9vJp7LN1un
OYRy73qbqI09zGmZtvHg0JeuyrRdvvp/o4IBIjCCAR4wHQYDVR0OBBYEFOm1U3ky
xHpuCCHnxi+rLPuCkleAMB8GA1UdIwQYMBaAFOm1U3kyxHpuCCHnxi+rLPuCkleA
MA8GA1UdEwEB/wQFMAMBAf8wgcoGA1UdEQSBwjCBv4IPY2IudGVzdC5leGFtcGxl
gg4qLndpbGQuZXhhbXBsZYIPZioucGFydC5leGFtcGxlghAqby5wYXJ0Mi5leGFt
cGxlgg9hKmIubWlkLmV4YW1wbGWCBSouY29tghF4bi0tKi5pZG4uZXhhbXBsZYIP
Ki4qLnR3by5leGFtcGxlgg54LiouaW4uZXhhbXBsZYIVZGVlcC5zdWIuaG9zdC5l
eGFtcGxlhwR/AAABhxAAAAAAAAAAAAAAAAAAAAABMAoGCCqGSM49BAMCA0cAMEQC
IBI9tOZMeAkzIEFzO/5kWtKUsQ8anZxZQSf7t6nXDjJvAiA2JGqgf15eBtMCnMSr
nmcvCw6t49fuyzWDflORgruqWw==
-----END CERTIFICATE-----
]], B = [[
-----BEGIN CERTIFICATE-----
MIIBiTCCAS+gAwIBAgIUTbkxk8EvgbejYg+Ut9F4tyiDRL0wCgYIKoZIzj0EAwIw
GjEYMBYGA1UEAwwPb25seS5jbi5leGFtcGxlMB4XDTI2MTIyNzE4MTYyOFoXDTM2
MTIyNDE4MTYyOFowGjEYMBYGA1UEAwwPb25seS5jbi5leGFtcGxlMFkwEwYHKoZI
zj0CAQYIKoZIzj0DAQcDQgAEhpitAtT6ptE1mHzjWc/BHif1i2W4jf9VkGfCLaPZ
ky0wiQmQUjrLfe320Bev3iu3oUd25fCsCVAT0arM5FD24qNTMFEwHQYDVR0OBBYE
FPpnunP//Jz8r0x13p9NDykvbqWrMB8GA1UdIwQYMBaAFPpnunP//Jz8r0x13p9N
DykvbqWrMA8GA1UdEwEB/wQFMAMBAf8wCgYIKoZIzj0EAwIDSAAwRQIgSnt4P908
CyfCn/49sohnav1gaScb8pfLVmuG6MZcFUwCIQDTgwWRazygcddwwG0zYwuGmHxv
3nHHT61EWSFXsxjxXA==
-----END CERTIFICATE-----
]], C = [[
-----BEGIN CERTIFICATE-----
MIIBizCCATGgAwIBAgIUV7Z+KU7DGeXP4431zyyTiHIep8kwCgYIKoZIzj0EAwIw
GzEZMBcGA1UEAwwQKi5jbndpbGQuZXhhbXBsZTAeFw0yNjEyMjcxODE2MjhaFw0z
NjEyMjQxODE2MjhaMBsxGTAXBgNVBAMMECouY253aWxkLmV4YW1wbGUwWTATBgcq
hkjOPQIBBggqhkjOPQMBBwNCAAQZT8PmfmYPEzjADZGo3XDpkX8YfRD0YGneGmaZ
mi1NVhpZkSlY9ykngrQLGFUiTUQ34SKmFFQKNiOJbu/2N9t/o1MwUTAdBgNVHQ4E
FgQUmKI6ywzkdCSA4DcABOyKzSWN7T8wHwYDVR0jBBgwFoAUmKI6ywzkdCSA4DcA
BOyKzSWN7T8wDwYDVR0TAQH/BAUwAwEB/zAKBggqhkjOPQQDAgNIADBFAiEA9ImF
UAtAzAe1gUg2dx92zkNoVWVAfCf4UMt9DxSttcgCICwOW2ey/QlUgE6V61YXKa0N
ciVrpP5OOQsk1WLQYFTP
-----END CERTIFICATE-----
]], D = [[
-----BEGIN CERTIFICATE-----
MIIBjzCCATagAwIBAgIUEApW+bAimzlcJTyNKa2ZZon7UtYwCgYIKoZIzj0EAwIw
FTETMBEGA1UEAwwKY24uZXhhbXBsZTAeFw0yNjEyMjcxODE2MjhaFw0zNjEyMjQx
ODE2MjhaMBUxEzARBgNVBAMMCmNuLmV4YW1wbGUwWTATBgcqhkjOPQIBBggqhkjO
PQMBBwNCAAQDF6vUFYC+GSXMhBubzcsl0VS/+8PJURU3SrjysdXuzGPzXPzgDhKJ
OrDHzj6om1qDMi9pk0hnqPL2lIeAUpceo2QwYjAdBgNVHQ4EFgQU2WvlwnWOK2wn
/4GXEHNl+a4O8LowHwYDVR0jBBgwFoAU2WvlwnWOK2wn/4GXEHNl+a4O8LowDwYD
VR0TAQH/BAUwAwEB/zAPBgNVHREECDAGhwR/AAABMAoGCCqGSM49BAMCA0cAMEQC
IFz7ILEhUK4D1D3Hi1QLoWAVJVuG+wjFlmm+FmyZllV2AiAL/FVrnbeE3K6CZHpl
7BFYzdWa5OWWHg6JVOGC1x0w+Q==
-----END CERTIFICATE-----
]], E = [[
-----BEGIN CERTIFICATE-----
MIIBmjCCAT+gAwIBAgIUV88WHtgUDJahGfYs29RDTN/ezCowCgYIKoZIzj0EAwIw
FTETMBEGA1UEAwwKY24uZXhhbXBsZTAeFw0yNjEyMjcxODE2MjhaFw0zNjEyMjQx
ODE2MjhaMBUxEzARBgNVBAMMCmNuLmV4YW1wbGUwWTATBgcqhkjOPQIBBggqhkjO
PQMBBwNCAAReV6nQKvE337Ljl1SNDo8Uyw9BuO5oraSoYASONGxKfQv4aZHIhhTT
gUA1CqGw38kCsEGzJ41UEdOmHXUQZ2M1o20wazAdBgNVHQ4EFgQUIlG/bz5HOkxi
rATB+yiXHTOrePswHwYDVR0jBBgwFoAUIlG/bz5HOkxirATB+yiXHTOrePswDwYD
VR0TAQH/BAUwAwEB/zAYBgNVHREEETAPgg1vdGhlci5leGFtcGxlMAoGCCqGSM49
BAMCA0kAMEYCIQCcimusGTueqdDPJU2FD/Wd9MB3x9kyyduYqoqNN57r3gIhAI0H
sN/r075UWpvUnviRf0Q5rhjwPVkysKw3eiV48Il1
-----END CERTIFICATE-----
]] }
local H={'cb.test.example','CB.Test.Example','cb.test.example.','.test.example','.example','a.wild.example','a.b.wild.example','wild.example','.wild.example','*.wild.example','a_b.wild.example','-.wild.example','xn--a.wild.example','foo.part.example','f.part.example','f*.part.example','fx.y.part.example','foo.part2.example','o.part2.example','axb.mid.example','ab.mid.example','a.com','xn--z.idn.example','a.b.two.example','x.y.in.example','deep.sub.host.example','.host.example','.sub.host.example','.','..','','127.0.0.1','::1','plain.test','only.cn.example','.cn.example','a.cnwild.example','cn.example','other.example','cb.test.example\0'}
local F={{},{'no_wildcards'},{'no_partial_wildcards'},{'multi_label_wildcards'},{'single_label_subdomains'},{'always_check_subject'},{'never_check_subject'},{'always_check_subject','never_check_subject'},{'no_partial_wildcards','multi_label_wildcards','single_label_subdomains'}}
local WANT = {
  A = { '1101110011011111011000000111000000000001', '1101100011000001000000000111000000000001', '1101110011011001000000000111000000000001', '1101111011011111011000000111000000000001', '1101010011011111011000000101000000000001', '1101110011011111011000000111000001000001', '1101110011011111011000000111000000000001', '1101110011011111011000000111000000000001', '1101011011011001000000000101000000000001' },
  B = { '0000100000000000000000000000000000110000', '0000100000000000000000000000000000110000', '0000100000000000000000000000000000110000', '0000100000000000000000000000000000110000', '0000000000000000000000000000000000110000', '0000100000000000000000000000000000110000', '0000000000000000000000000000000000000000', '0000000000000000000000000000000000000000', '0000000000000000000000000000000000110000' },
  C = { '0000100000000000000000000000000000001000', '0000100000000000000000000000000000000000', '0000100000000000000000000000000000001000', '0000100000000000000000000000000000001000', '0000000000000000000000000000000000001000', '0000100000000000000000000000000000001000', '0000000000000000000000000000000000000000', '0000000000000000000000000000000000000000', '0000000000000000000000000000000000001000' },
  D = { '0000100000000000000000000000000000000100', '0000100000000000000000000000000000000100', '0000100000000000000000000000000000000100', '0000100000000000000000000000000000000100', '0000100000000000000000000000000000000100', '0000100000000000000000000000000000000100', '0000000000000000000000000000000000000000', '0000000000000000000000000000000000000000', '0000100000000000000000000000000000000100' },
  E = { '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000110', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010', '0000100000000000000000000000000000000010' },
}
local function eq(a, b, w) if a ~= b then error(('%s: got %s, want %s'):format(w, tostring(a), tostring(b)), 2) end end
local x509, socket, ssl = require 'ssl.x509', require 'socket', require 'ssl'
for n, rows in pairs(WANT) do
  local c = assert(x509.load(CERTS[n]))
  for fi, f in ipairs(F) do
    eq(#rows[fi], #H, 'length') for i, h in ipairs(H) do eq(c:checkhost(h, table.unpack(f)), rows[fi]:sub(i, i) == '1', n .. ' ' .. table.concat(f, ' ') .. ' ' .. h) end
    for _, h in ipairs { 'cb.test.example\0x', '\0' } do local a, b = c:checkhost(h, table.unpack(f)) eq(a, nil, 'NUL') eq(b, 'error checking hostname (malformed name)', 'NUL') end
  end
end
local srv = assert(socket.bind('127.0.0.1', 0)) local _, p = srv:getsockname() local t = socket.tcp() assert(t:connect('127.0.0.1', p)) local c = assert(ssl.wrap(t, { mode = 'client', protocol = 'any', verify = 'none' }))
for _, h in ipairs { 'a\0b', 'a\0' } do local a, b = c:sethost(h) eq(a, nil, 'sethost') eq(b, 'malformed hostname (embedded NUL)', 'sethost') end
for _, h in ipairs { '', '1.2.3.4', '::1', '1.2.3', 'a b', ('x'):rep(300), '.', '\255' } do eq(c:sethost(h), true, 'sethost') end
c:close() srv:close()
local say = sys and sys.log or print say('CERTHOST OK')

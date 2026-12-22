-- Ví dụ trong handbook gốc (trang open-source/*), chép nguyên văn; chỉ thay đường dẫn máy thật và địa chỉ Internet bằng thư mục tạm / máy chủ cục bộ.
local dir, port, out = os.getenv('EXT_DIR'), os.getenv('HTTP_PORT'), {}
sys.alert = function(s) out[#out + 1] = tostring(s) end
sys.toast = sys.alert
local function sample(code, subst)
  out = {}
  for a, b in pairs(subst or {}) do local n code, n = code:gsub(a:gsub('%p', '%%%0'), (b:gsub('%%', '%%%%'))) assert(n > 0, a) end
  assert(load(code, '=vidu'))()
  return table.unpack(out)
end
local function save(name, s) local f = assert(io.open(dir .. '/' .. name, 'wb')) f:write(s) f:close() return dir .. '/' .. name end

-- luaiconv
local one = '/var/mobile/1.txt'
assert(sample([[
local iconv = require("iconv")
local cd = iconv.new("utf-8", "gbk") -- 新建一个 GBK 编码到 UTF8 编码的转换器
local f = io.open("/var/mobile/1.txt", "rb")
local s = f:read("*a")
f:close()
sys.alert(cd:iconv(s))
]], {[one] = save('1.txt', '\xD6\xD0\xCE\xC4 abc')}) == '中文 abc')
assert(sample([[
local iconv = require("iconv")
local cd = iconv.new("utf-8", "utf-16le") -- 新建一个 UTF-16LE 编码到 UTF8 编码的转换器
local f = io.open("/var/mobile/1.txt", "rb")
local s = f:read("*a")
f:close()
sys.alert(cd:iconv(s))
]], {[one] = save('1.txt', '\x2D\x4E\x87\x65a\0')}) == '中文a')
assert(sample([[
local iconv = require("iconv")
local cd = iconv.new("utf-8", "utf-16be") -- 新建一个 UTF-16BE 编码到 UTF8 编码的转换器
local f = io.open("/var/mobile/1.txt", "rb")
local s = f:read("*a")
f:close()
sys.alert(cd:iconv(s))
]], {[one] = save('1.txt', '\x4E\x2D\x65\x87\0a')}) == '中文a')

-- lua-openssl
sample [[
local cipher = require("openssl").cipher
local key = "1234567890abcdef" -- AES-128 需要 16 字节密钥
local plaintext = "hello xxtouch"
local encrypted = assert(cipher.encrypt("aes-128-ecb", plaintext, key))
local decrypted = assert(cipher.decrypt("aes-128-ecb", encrypted, key))
assert(decrypted == plaintext)
]]
sample [[
local cipher = require("openssl").cipher
local key = "1234567890abcdef" -- AES-128 需要 16 字节密钥
local iv = "abcdef1234567890"  -- AES-128-CBC 需要 16 字节 IV
local plaintext = "hello xxtouch"
local encrypted = assert(cipher.encrypt("aes-128-cbc", plaintext, key, iv))
local decrypted = assert(cipher.decrypt("aes-128-cbc", encrypted, key, iv))
assert(decrypted == plaintext)
]]
sample [[
local openssl = require("openssl")
local cipher = openssl.cipher
local evp = assert(cipher.get("aes-128-gcm"))
local key = openssl.random(16)
local iv = openssl.random(12)
local aad = "xxtouch"
local plaintext = "hello xxtouch"
local tag_len = 16
local enc = assert(evp:encrypt_new())
assert(enc:ctrl(cipher.EVP_CTRL_GCM_SET_IVLEN, #iv))
assert(enc:init(key, iv))
assert(enc:update(aad, true))
local encrypted = assert(enc:update(plaintext))..assert(enc:final())
local tag = assert(enc:ctrl(cipher.EVP_CTRL_GCM_GET_TAG, tag_len))
local dec = assert(evp:decrypt_new())
assert(dec:ctrl(cipher.EVP_CTRL_GCM_SET_IVLEN, #iv))
assert(dec:init(key, iv))
assert(dec:update(aad, true))
local decrypted = assert(dec:update(encrypted))
assert(dec:ctrl(cipher.EVP_CTRL_GCM_SET_TAG, tag))
decrypted = decrypted..assert(dec:final())
assert(decrypted == plaintext)
]]

-- lcurl
local lines = {}
local a = print.out and print.out() -- xả phần in cũ
assert(sample([[
local curl = require('lcurl')
local e = curl.easy()
--
print(e:escape('abcd$%^&*()'))                 -- 输出 "abcd%24%25%5E%26%2A%28%29"
--
print(e:unescape('abcd%24%25%5E%26%2A%28%29')) -- 输出 "abcd$%^&*()"
--
sys.alert(print.out())
]]):gsub('%s+$', '') == 'abcd%24%25%5E%26%2A%28%29\nabcd$%^&*()')
local HTTPGET = [[
function httpGet(url) -- 也能请求 ftp 资源 (该函数已内置，此处仅用于演示 lcurl 的用法)
    if (url:sub(1, 6) ~= "ftp://" and
        url:sub(1, 8) ~= "https://" and
        url:sub(1, 7) ~= "http://") then
        url = "https://"..url
    end
    local curl = require("curl.safe")
    local buffer_t = {}
    local write_f = function(s)
        buffer_t[#buffer_t + 1] = s
    end
    local noerr, err = pcall(function()
        curl.easy()
            :setopt(curl.OPT_URL, url)
            :setopt(curl.OPT_CONNECTTIMEOUT, 60)
            :setopt_writefunction(write_f)
        :perform()
    end)
    if (noerr) then
        return table.concat(buffer_t)
    else
        return nil, err
    end
end
]]
sample(HTTPGET)
assert(httpGet('http://127.0.0.1:' .. port .. '/ngan?a=1') == 'abcdxyz')
assert(httpGet('ftp://127.0.0.1:' .. os.getenv('FTP_PORT') .. '/thu%20muc/tep.txt') == 'noi dung ftp\n')

-- LuaSocket
assert(sample([[
local socket = require("socket")
local sock = socket.tcp()
sock:settimeout(0.2) -- 设置连接超时秒数
if (sock:connect("220.181.57.217", 80)) then
    sock:close() -- 关闭连接
    sys.alert("能连上")
else
    sys.alert("超时了")
end
]], {['"220.181.57.217", 80'] = '"127.0.0.1", ' .. port}) == '能连上')
local page = sample([[
local socket = require('socket')
local sock = socket.tcp()
local ip = assert(socket.dns.toip('www.baidu.com'), '域名解析失败')
sock:settimeout(10)
assert(sock:connect(ip, 80) == 1, '连接失败或超时')
assert(
    sock:send(
        'GET / HTTP/1.1\r\n'..
        'Host: www.baidu.com\r\n'..
        'Accept: */*\r\n'..
        'Connection: close\r\n'..
        '\r\n'
    ),
    '发送数据超时'
)
local buf = {}
repeat
    local chunk, status, partial = sock:receive(4096)
    if (chunk) then
        buf[#buf + 1] = chunk
    else
        if (partial) then
            buf[#buf + 1] = partial
        end
    end
until status == "closed"
sock:close()
sys.alert(table.concat(buf))
]], {["toip('www.baidu.com')"] = "toip('localhost')", ['connect(ip, 80)'] = 'connect(ip, ' .. port .. ')'})
assert(page:find('^HTTP/1.1 200 OK\r\n') and page:find('GET / HTTP/1.1\r\nHost: www.baidu.com\r\n', 1, true))

-- LuaSQLite3 (cơ sở dữ liệu mẫu cùng cấu trúc cột với sms.db)
do
  local db = assert(require('sqlite3').open(dir .. '/sms.db'))
  assert(db:exec [[CREATE TABLE message(handle_id INTEGER, text TEXT, date INTEGER); CREATE TABLE handle(id TEXT);
    INSERT INTO handle(id) VALUES('+8613800138000'),('10086'); INSERT INTO message VALUES(2,'余额 5 元',500000000),(1,'xin chào',500000060000000000);]] == 0)
  assert(db:close() == 0)
end
os.setlocale = nil
local sms = sample([=[
local sqlite3 = require('sqlite3')
--
local db = sqlite3.open('/private/var/mobile/Library/SMS/sms.db')
--
local handle_map = {}
local messages = {}
local APPLE_EPOCH_OFFSET = 978307200
--
db:exec('select handle_id, text, date from message', function (ud, ncols, values, names)
    local date_num = tonumber(values[3])
    if date_num > os.time() * (1000^2) then
        date_num = date_num // (1000^3)
    elseif date_num > os.time() * 1000 then
        date_num = date_num // (1000^2)
    elseif date_num > os.time() * 2 then
        date_num = date_num // 1000
    end
    messages[#messages + 1] = {
        handle_id = values[1],
        text = values[2],
        date = os.date("%Y-%m-%d %H:%M:%S", APPLE_EPOCH_OFFSET + date_num)
    }
    return sqlite3.OK
end)
--
db:exec('select ROWID, id from handle', function (ud, ncols, values, names)
    handle_map[values[1]] = values[2]
    return sqlite3.OK
end)
db:close()
--
for _,v in ipairs(messages) do
    v.id = handle_map[v.handle_id]
    v.handle_id = nil
end
--
local results = {}
for _,v in ipairs(messages) do
    results[#results + 1] = string.format("[%s](%s):%s", v.date, v.id, v.text)
end
--
sys.toast(table.concat(results, '\n'))
]=], {['/private/var/mobile/Library/SMS/sms.db'] = dir .. '/sms.db'})
assert(sms:match('%](%(10086%):余额 5 元)\n') and sms:match('%(%+8613800138000%):xin chào$'), sms)

-- lunix: chown về đúng uid/gid của mình (trên iPhone là 501)
local unix = require('unix')
sample([[
local unix = require("unix")
unix.chown("/var/mobile/Media/1ferver/1ferver.conf", 501, 501)
unix.chmod("/var/mobile/Media/1ferver/1ferver.conf", 6 * 8^2 + 4 * 8^1 + 4 * 8^0)
]], {['/var/mobile/Media/1ferver/1ferver.conf'] = save('1ferver.conf', 'x'), ['501, 501'] = unix.getuid() .. ', ' .. unix.getgid()})
assert(unix.stat(dir .. '/1ferver.conf', 'mode') & 511 == 420)

-- LuaFileSystem + LuaCJSON (đã có từ trước)
local seen = {} for f in require('lfs').dir(dir) do seen[f] = true end assert(seen['1.txt'] and seen['..'])
assert(require('cjson').encode({1}) == '[1]')

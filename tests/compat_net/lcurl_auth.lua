-- lcurl: what curl 8.24.0 no longer has or needs another library for: NTLM, SMB, SCP and SFTP. The other side: authd.py (AUTHD_PORT, AUTHD_DIR) and OpenSSH's server (SSHD_PORT, SSHD_DIR, SSHD_USER; sshd.sh).
local curl = require 'lcurl' local P, DIR = math.tointeger(tonumber(os.getenv 'AUTHD_PORT')), os.getenv 'AUTHD_DIR'
local function eq(a, b, w) if a ~= b then error(('%s: got %s, expected %s'):format(w, tostring(a), tostring(b)), 2) end end
local function read(p) local f = io.open(p, 'rb') if not f then return nil end local s = f:read 'a' f:close() return s end local function write(p, s) local f = assert(io.open(p, 'wb')) f:write(s) f:close() end
local function pat(n) return (('0123456789abcdef'):rep(n // 16 + 1)):sub(1, n) end
local function go(o, more) local t = {} o.writefunction, o.timeout_ms = o.writefunction or function(s) t[#t + 1] = s end, o.timeout_ms or 15000 local e = curl.easy(o) local ok, err = pcall(e.perform, e) local x = more and more(e) e:close() if ok then return table.concat(t), x end return tostring(err):match '%]%[([%u_%d]+)%]', x end
local function reader(s, n) local i = 1 return function(k) if i > #s then return '' end local r = s:sub(i, i + math.min(k, n or 16384) - 1) i = i + #r return r end end
local v = curl.version_info() for _, p in ipairs { 'SMB', 'SMBS' } do eq(v.protocols[p], true, p) end eq(v.features.NTLM, true, 'NTLM')

-- NTLM: version 2 with target information, version 1 without; with a body; over a kept connection; several wanted; a wrong password; as proxy; e-mail
local A, U = 'http://127.0.0.1:' .. P, 'DOMAIN\\user:SecREt01' local code = function(e) return e:getinfo_response_code() end
for _, w in ipairs { 'v2', 'v1' } do
  local b, c = go({ url = A .. '/' .. w .. '/a', httpauth = curl.AUTH_NTLM, userpwd = U }, code) eq(c, 200, w) assert(b:find('^GET /' .. w .. '/a 0 conn%d+$'), b)
  b, c = go({ url = A .. '/' .. w .. '/p', httpauth = curl.AUTH_NTLM, userpwd = U, postfields = pat(50000) }, code) eq(c, 200, w .. ' post') assert(b:find('^POST /' .. w .. '/p 50000 '), b)
  b, c = go({ url = A .. '/' .. w .. '/a', httpauth = curl.AUTH_NTLM, userpwd = 'DOMAIN\\user:secret01' }, code) eq(c, 401, w .. ' wrong password') eq(b, 'no', w)
  b, c = go({ url = 'http://some.test/' .. w, proxy = A, proxyauth = curl.AUTH_NTLM, proxyuserpwd = U }, code) eq(c, 200, w .. ' proxy') assert(b:find('^GET http://some.test/' .. w .. ' 0 '), b)
end
eq(select(2, go({ url = A .. '/v2/a', httpauth = curl.AUTH_BASIC | curl.AUTH_NTLM, userpwd = U }, code)), 200, 'chosen from two') eq(select(2, go({ url = A .. '/v2/a', httpauth = curl.AUTH_ANY, userpwd = U }, code)), 200, 'any') eq(select(2, go({ url = A .. '/v2/a', userpwd = U }, code)), 401, 'basic only')
do local out = {} local e = curl.easy { httpauth = curl.AUTH_NTLM, userpwd = U, writefunction = function(s) out[#out + 1] = s end } for i = 1, 3 do e:setopt_url(A .. '/v2/' .. i) e:perform() eq(e:getinfo_response_code(), 200, 'kept ' .. i) end eq(out[#out]:match 'conn%d+', out[#out - 1]:match 'conn%d+', 'the same connection')
  e:setopt_userpwd 'DOMAIN\\other:x' e:perform() eq(e:getinfo_response_code(), 401, 'another user does not get the connection of the first') e:close() end
eq(go { url = 'smtp://127.0.0.1:' .. P + 2, userpwd = U, mail_from = '<a@x>', mail_rcpt = { '<b@x>' }, upload = true, readfunction = reader 'Subject: x\r\n\r\nhi\r\n' }, '', 'mail') eq(read(DIR .. '/mail.txt'), 'Subject: x\r\n\r\nhi\r\n', 'its text') eq(go { url = 'smtp://127.0.0.1:' .. P + 2, userpwd = 'user:x', mail_from = '<a@x>', mail_rcpt = { '<b@x>' }, upload = true, readfunction = reader 'x' }, 'LOGIN_DENIED', 'mail, wrong password')

-- SMB
local M, big = 'smb://127.0.0.1:' .. P + 1 .. '/share/', pat(200001) write(DIR .. '/small.txt', 'hello') write(DIR .. '/big.bin', big) write(DIR .. '/empty', '')
eq(go { url = M .. 'small.txt', userpwd = U }, 'hello', 'smb') eq(go { url = M .. 'big.bin', userpwd = U } == big, true, 'smb, several packets') eq(go { url = M .. 'empty', userpwd = U }, '', 'smb, empty') eq(go { url = M .. 'small.txt', userpwd = 'DOMAIN/user:SecREt01' }, 'hello', 'domain/user')
eq(go { url = M .. 'nothing', userpwd = U }, 'REMOTE_FILE_NOT_FOUND', 'no file') eq(go { url = M .. 'secret', userpwd = U }, 'REMOTE_ACCESS_DENIED', 'no access') eq(go { url = M .. 'small.txt', userpwd = 'user:x' }, 'LOGIN_DENIED', 'wrong password') eq(go { url = M:gsub('share', 'other') .. 'x', userpwd = U }, 'REMOTE_FILE_NOT_FOUND', 'no share') eq(go { url = M:gsub('/share/', '/'), userpwd = U }, 'URL_MALFORMAT', 'only a server')
eq(go { url = M .. 'up.bin', userpwd = U, upload = true, infilesize = #big, readfunction = reader(big, 7000) }, '', 'smb upload') eq(read(DIR .. '/up.bin') == big, true, 'what arrived') eq(go { url = M .. 'up2.bin', userpwd = U, upload = true, readfunction = reader 'x' }, 'SEND_ERROR', 'size not known')

-- SFTP with a password or questions (paramiko)
if os.getenv 'AUTHD_SFTP' and v.protocols.SFTP then local F = 'sftp://127.0.0.1:' .. P + 3 .. '/'
  eq(go { url = F .. 'small.txt', userpwd = 'user:SecREt01' }, 'hello', 'password') eq(go { url = F .. 'small.txt', userpwd = 'asked:SecREt01' }, 'hello', 'questions') eq(go { url = F .. 'small.txt', userpwd = 'user:x' }, 'LOGIN_DENIED', 'wrong') eq(go { url = F .. 'big.bin', userpwd = 'user:SecREt01' } == big, true, 'big') end

-- SCP and SFTP with OpenSSH
if not os.getenv 'SSHD_PORT' then eq(v.protocols.SFTP or v.protocols.SCP, nil, 'no libssh2 in this build') sys.log('LCURL AUTH OK') return end
eq(v.protocols.SFTP and v.protocols.SCP, true, 'scp, sftp') assert(v.libssh_version:find '^libssh2/', v.libssh_version) assert(curl.version():find ' libssh2/', curl.version())
local K, who = os.getenv 'SSHD_DIR', os.getenv 'SSHD_USER' .. ':' local R = K .. '/files/' local H = '127.0.0.1:' .. os.getenv 'SSHD_PORT' write(R .. 'a.txt', 'hello') write(R .. 'big', big) write(R .. 'with space', 'sp')
local function S(kind, path, o) o = o or {} o.url, o.userpwd = kind .. '://' .. H .. (path:find '^/' and path or R .. path), o.userpwd or who o.ssh_private_keyfile = o.ssh_private_keyfile or K .. '/ed' return o end
for _, kind in ipairs { 'sftp', 'scp' } do
  for _, k in ipairs { 'ed', 'rsa', 'pem', 'ec' } do eq(go(S(kind, 'a.txt', { ssh_private_keyfile = K .. '/' .. k })), 'hello', kind .. ' ' .. k) end
  for _, k in ipairs { 'ed_pw', 'pem_pw' } do eq(go(S(kind, 'a.txt', { ssh_private_keyfile = K .. '/' .. k, keypasswd = 'secret' })), 'hello', kind .. ' ' .. k) eq(go(S(kind, 'a.txt', { ssh_private_keyfile = K .. '/' .. k, keypasswd = 'x' })), 'LOGIN_DENIED', kind .. ' ' .. k .. ' wrong') end
  eq(go(S(kind, 'a.txt', { ssh_public_keyfile = K .. '/ed.pub' })), 'hello', 'both files') eq(go(S(kind, 'a.txt', { ssh_private_keyfile = K .. '/stranger' })), 'LOGIN_DENIED', 'a key the server does not know') eq(go(S(kind, 'a.txt', { ssh_private_keyfile = K .. '/none' })), 'LOGIN_DENIED', 'no key file')
  eq(go(S(kind, 'big')) == big, true, 'big') eq(go(S(kind, 'big', { ssh_compression = true })) == big, true, 'compressed') eq(go(S(kind, 'with%20space')), 'sp', 'space')
  eq(go(S(kind, 'up_' .. kind, { upload = true, infilesize = #big, readfunction = reader(big, 7000) })), '', kind .. ' upload') eq(read(R .. 'up_' .. kind) == big, true, 'what arrived') eq(go(S(kind, 'nothing')), 'REMOTE_FILE_NOT_FOUND', 'no file')
  -- the key of the server
  local pub = read(K .. '/host.pub'):match '^%S+%s+(%S+)' local md5 = string.md5(require 'mime'.unb64(pub)) eq(go(S(kind, 'a.txt', { ssh_host_public_key_md5 = md5 })), 'hello', 'md5') eq(go(S(kind, 'a.txt', { ssh_host_public_key_md5 = ('0'):rep(32) })), 'PEER_FAILED_VERIFICATION', 'another md5')
  local kh = K .. '/known' write(kh, '[127.0.0.1]:' .. H:match '%d+$' .. ' ' .. read(K .. '/host.pub')) eq(go(S(kind, 'a.txt', { ssh_knownhosts = kh })), 'hello', 'known_hosts') write(kh, '[127.0.0.1]:' .. H:match '%d+$' .. ' ' .. read(K .. '/ed.pub')) eq(go(S(kind, 'a.txt', { ssh_knownhosts = kh })), 'PEER_FAILED_VERIFICATION', 'changed') write(kh, '') eq(go(S(kind, 'a.txt', { ssh_knownhosts = kh })), 'PEER_FAILED_VERIFICATION', 'not known')
end
-- only SFTP: folders, ranges, going on, commands, the time of the file, folders made on the way
local list = go(S('sftp', '')) assert(list:find 'a%.txt' and list:find '\n', list) local names = go(S('sftp', '', { dirlistonly = true })) assert(('\n' .. names):find '\na%.txt\n', names) eq(go(S('sftp', 'big', { range = '5-9' })), '56789', 'range') eq(go(S('sftp', 'big', { resume_from = 200000 })), '0', 'going on') write(R .. 'part', 'abc') eq(go(S('sftp', 'part', { upload = true, append = true, readfunction = reader 'def' })), '', 'append') eq(read(R .. 'part'), 'abcdef', 'both parts')
eq(go(S('sftp', 'n1/n2/x', { upload = true, readfunction = reader 'x' })), 'REMOTE_FILE_NOT_FOUND', 'no folder') eq(go(S('sftp', 'n1/n2/x', { upload = true, ftp_create_missing_dirs = true, readfunction = reader 'x' })), '', 'folders made') eq(read(R .. 'n1/n2/x'), 'x', 'inside')
eq(go(S('sftp', 'a.txt', { nobody = true, quote = { 'mkdir ' .. R .. 'q', 'rename ' .. R .. 'part ' .. R .. 'q/part', 'chmod 600 ' .. R .. 'q/part', 'symlink ' .. R .. 'a.txt ' .. R .. 'q/link' } })), '', 'commands') eq(read(R .. 'q/part'), 'abcdef', 'renamed') eq(read(R .. 'q/link'), 'hello', 'link') eq(go(S('sftp', 'a.txt', { postquote = { 'rm ' .. R .. 'q/part', 'rm ' .. R .. 'q/link', 'rmdir ' .. R .. 'q' } })), 'hello', 'after') eq(read(R .. 'q/part'), nil, 'gone') eq(go(S('sftp', 'a.txt', { quote = { 'rm ' .. R .. 'none' } })), 'QUOTE_ERROR', 'a command that fails') eq(go(S('sftp', 'a.txt', { quote = { '*rm ' .. R .. 'none' } })), 'hello', 'may fail')
eq(select(2, go(S('sftp', 'a.txt', { filetime = true }), function(e) return e:getinfo_filetime() end)), lfs.attributes(R .. 'a.txt', 'modification'), 'filetime')
-- the script decides about the server's key; the answer is written to the file
do local kh, seen = K .. '/known2', {} os.remove(kh) local o = S('sftp', 'a.txt', { ssh_knownhosts = kh }) local e = curl.easy(o) local t = {} e:setopt_writefunction(function(s) t[#t + 1] = s end) if e.setopt_ssh_keyfunction then e:setopt_ssh_keyfunction(function(...) seen = { ... } return curl.KHSTAT_FINE_ADD_TO_FILE end) e:perform() eq(table.concat(t), 'hello', 'accepted') assert(read(kh):find('[127.0.0.1]:', 1, true), 'written') end e:close() end
do local m, n = curl.multi(), 0 for i = 1, 5 do m:add_handle(curl.easy(S('sftp', 'big', { writefunction = function(s) n = n + #s end }))) end while m:perform() > 0 do m:wait(100) end eq(n, 5 * #big, 'several at once') m:close() end
do local e = curl.easy(S('sftp', 'a.txt', { writefunction = function() end })) for i = 1, 3 do e:perform() eq(e:getinfo_num_connects(), i == 1 and 1 or 0, 'the connection is kept') end e:close() end
eq(go(S('sftp', 'big', { writefunction = function() return false end })), 'WRITE_ERROR', 'given up')
sys.log('LCURL AUTH OK')

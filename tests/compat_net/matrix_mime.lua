-- mime, mime.core and lyaml with the C parts of LuaSocket and libyaml: what 1.3.8-20261225 answered on 28 Dec 2026.
-- "?" = executed but not compared (platform, version text or a message of our own).
function S(v, d) d = d or 0 local t = type(v)
  if t == 'string' then if #v > 300 then return ('str#%d:%q'):format(#v, v:sub(1, 80)) end return ('%q'):format(v):gsub('\\\n', '\\n') .. '' end
  if t == 'number' then return (math.type(v) == 'float' and 'f:' or '') .. tostring(v) end
  if t == 'table' and d < 4 then local k, o = {}, {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for i, a in ipairs(k) do if i > 25 then o[#o + 1] = '…' .. #k break end o[#o + 1] = tostring(a) .. '=' .. S(v[a], d + 1) end return '{' .. table.concat(o, ', ') .. '}' .. (getmetatable(v) and 'MT' or '') end
  if t == 'function' or t == 'userdata' or t == 'thread' or t == 'table' then return (tostring(v):gsub(': 0x%x+', ': PTR'):gsub(': builtin: %d+', ': PTR'):gsub(': %(nil%)', ': PTR')) end
  return tostring(v) end
local function R(ok, ...) local n, o = select('#', ...), {} for i = 1, n do o[i] = S((select(i, ...))) end return (ok and '' or 'ERR ') .. (n == 0 and '(none)' or table.concat(o, ' , ')) end
local function plain(s) if not utf8.len(s) then s = s:gsub('[\128-\255]', function(c) return ('\\x%02x'):format(c:byte()) end) end return (s:gsub('[%w/._-]*%.lua:%d+', 'L'):gsub("%(local '[%w_]+'%)", '(local)'):gsub('(%[string \\"\\"%]:)%d+', '%1')) end      -- where a module lies is not compared
local wrong, n = {}, 0
local function check(text) for line in text:gmatch('[^\n]+') do local e, want = line:match('^(.-) => (.*)$') local got = R(pcall(assert(load('return ' .. e)))) n = n + 1 if want ~= '?' and plain(got) ~= plain(want) then wrong[#wrong + 1] = e .. '\n  original ' .. want .. '\n  ours     ' .. got end end end
check [=[
require('mime').dot(2, '.a\r\n.b') => "..a\13\n..b" , f:0.0
require('mime').dot(0, '.a') => ".a" , f:0.0
require('mime').dot() => ERR "[string \"return require('mime').dot()\"]:1: bad argument #1 to 'dot' (number expected, got no value)"
require('mime').eol(0, 'a\nb\r\nc\r') => "a\13\nb\13\nc\13\n" , f:13.0
require('mime').eol(0, 'a\nb', '\n') => "a\nb" , f:0.0
require('mime').eol(13, '\nb') => "b" , f:0.0
require('mime').eol() => ERR "[string \"return require('mime').eol()\"]:1: bad argument #1 to 'eol' (number expected, got no value)"
require('mime').eol(0, nil) => nil , f:0.0
require('mime').wrp(4, 'abcdefgh', 4) => "abcd\13\nefgh" , f:0.0
require('mime').wrp(76, nil) => nil , f:76.0
require('mime').wrp(2, 'ab\r\ncd', 3) => "ab\13\ncd" , f:1.0
require('mime').wrp() => ERR "[string \"return require('mime').wrp()\"]:1: bad argument #1 to 'wrp' (number expected, got no value)"
require('mime').qpwrp(5, 'abc=3Dde', 5) => "abc=\13\n=3Dd=\13\ne" , f:4.0
require('mime').qpwrp(76, nil) => nil , f:76.0
require('mime').qpwrp() => ERR "[string \"return require('mime').qpwrp()\"]:1: bad argument #1 to 'qpwrp' (number expected, got no value)"
require('mime').unqp('a=3D=\r\nb') => "a=b" , nil
require('mime').unqp('a=4', '1') => "aA" , ""
require('mime').unqp(nil) => nil , nil
require('mime').unqp('=zz') => "=zz" , nil
require('mime').normalize()('a\nb') => "a\13\nb"
require('mime').normalize('\n')('a\r\nb') => "a\nb"
require('mime').stuff()('.a\r\n.b') => "..a\13\n..b"
require('mime').encodet.base64()('abc') => "YWJj"
require('mime').encodet['quoted-printable']()('a=é') => "a=3D=C3=A9"
require('mime').encodet['quoted-printable']('binary')('a\r\n') => "a=0D=0A"
require('mime').decodet.base64()('YWJj') => "abc"
require('mime').decodet['quoted-printable']()('a=3D') => "a="
require('mime').wrapt.text(3)('abcdef') => "abc\13\ndef"
require('mime').wrapt.base64()(('x'):rep(80)) => "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\13\nxxxx"
require('mime').wrapt.default()(('x'):rep(80)) => "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx\13\nxxxx"
require('mime').wrapt['quoted-printable']()(('x'):rep(80)) => "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx=\13\nxxxxx"
require('mime').encode('nothing') => ERR "[string \"\"]:9: unknown key (nothing)"
require('mime.core').dot(2, '.a') => "..a" , f:0.0
require('mime.core').eol(0, '\r') => "\13\n" , f:13.0
require('mime.core').wrp(1, 'ab', 2) => "a\13\nb" , f:1.0
require('mime.core').qpwrp(1, 'ab', 2) => "=\13\na=\13\nb" , f:1.0
require('mime.core').unqp('=41') => "A" , nil
require('lyaml.functional').isnull(require('lyaml').null) => true
]=]
if #wrong > 0 then error(#wrong .. ' of ' .. n .. ' answers differ from the original:\n' .. table.concat(wrong, '\n'), 0) end
sys.log('MATRIX OK')

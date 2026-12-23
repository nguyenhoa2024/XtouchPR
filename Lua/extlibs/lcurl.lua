-- require('lcurl' | 'lcurl.safe' | 'curl' | 'curl.safe' | 'cURL' | 'cURL.safe') — tập con tương thích của Lua-cURLv3 (easy + form, theo tài liệu
-- lcurl.ldoc/curl.ldoc, README và thư mục test của kho đó), tự viết trên http/ftp có sẵn của engine (URLSession). Không có libcurl.
-- Khác libcurl, vì host là URLSession: LUÔN đi theo chuyển hướng (FOLLOWLOCATION = false -> lỗi) và dùng kho cookie chung của ứng dụng; thân phản hồi
-- (tối đa 64 MiB) về đủ rồi mới gọi WRITEFUNCTION theo khúc 16 KiB; header do host gộp, dòng trạng thái dựng lại; CONNECTTIMEOUT tính tới lúc máy chủ
-- bắt đầu trả lời hoặc nhận thân. Tuỳ chọn không có ở đây -> lỗi E_UNKNOWN_OPTION nêu tên, không bao giờ bỏ qua âm thầm. multi/share/mime: chưa hỗ trợ.
-- Số hằng theo include/curl/curl.h công khai.
local NAME, X = ...
if X.lcurl then return X.lcurl(NAME) end                               -- bản thường và bản .safe dùng chung metatable (đối tượng, lỗi so sánh được với nhau)
local function numbers(s) local t, r = {}, {} for k, v in s:gmatch('(%S+)=(%d+)') do v = math.tointeger(tonumber(v)) t[k] = v r[v] = r[v] or k end return t, r end
local OPT, OPTNAME = numbers [[
ABSTRACT_UNIX_SOCKET=10264 ACCEPTTIMEOUT_MS=212 ACCEPT_ENCODING=10102 ADDRESS_SCOPE=171 ALTSVC=10287 ALTSVC_CTRL=286 APPEND=50 AUTOREFERER=58 BUFFERSIZE=98 CAINFO=10065
CAPATH=10097 CERTINFO=172 CHUNK_BGN_FUNCTION=20198 CHUNK_END_FUNCTION=20199 CONNECTTIMEOUT=78 CONNECTTIMEOUT_MS=156 CONNECT_ONLY=141 CONNECT_TO=10243 COOKIE=10022
COOKIEFILE=10031 COOKIEJAR=10082 COOKIELIST=10135 COOKIESESSION=96 CRLF=27 CRLFILE=10169 CURLU=10282 CUSTOMREQUEST=10036 DEBUGFUNCTION=20094 DEFAULT_PROTOCOL=10238
DIRLISTONLY=48 DISALLOW_USERNAME_IN_URL=278 DNS_CACHE_TIMEOUT=92 DNS_INTERFACE=10221 DNS_LOCAL_IP4=10222 DNS_LOCAL_IP6=10223 DNS_SERVERS=10211 DNS_SHUFFLE_ADDRESSES=275
DNS_USE_GLOBAL_CACHE=91 DOH_URL=10279 EGDSOCKET=10077 EXPECT_100_TIMEOUT_MS=227 FAILONERROR=45 FILETIME=69 FNMATCH_FUNCTION=20200 FOLLOWLOCATION=52 FORBID_REUSE=75
FRESH_CONNECT=74 FTPPORT=10017 FTPSSLAUTH=129 FTP_ACCOUNT=10134 FTP_ALTERNATIVE_TO_USER=10147 FTP_CREATE_MISSING_DIRS=110 FTP_FILEMETHOD=138 FTP_RESPONSE_TIMEOUT=112
FTP_SKIP_PASV_IP=137 FTP_SSL_CCC=154 FTP_USE_EPRT=106 FTP_USE_EPSV=85 FTP_USE_PRET=188 GSSAPI_DELEGATION=210 HAPPY_EYEBALLS_TIMEOUT_MS=271 HAPROXYPROTOCOL=274 HEADER=42
HEADERFUNCTION=20079 HEADEROPT=229 HSTS=10300 HSTS_CTRL=299 HTTP09_ALLOWED=285 HTTP200ALIASES=10104 HTTPAUTH=107 HTTPGET=80 HTTPHEADER=10023 HTTPPOST=10024
HTTPPROXYTUNNEL=61 HTTP_CONTENT_DECODING=158 HTTP_TRANSFER_DECODING=157 HTTP_VERSION=84 IGNORE_CONTENT_LENGTH=136 INFILESIZE=14 INFILESIZE_LARGE=30115 INTERFACE=10062
IPRESOLVE=113 ISSUERCERT=10170 ISSUERCERT_BLOB=40295 KEEP_SENDING_ON_ERROR=245 KEYPASSWD=10026 KRBLEVEL=10063 LOCALPORT=139 LOCALPORTRANGE=140 LOGIN_OPTIONS=10224
LOW_SPEED_LIMIT=19 LOW_SPEED_TIME=20 MAIL_AUTH=10217 MAIL_FROM=10186 MAIL_RCPT=10187 MAIL_RCPT_ALLLOWFAILS=290 MAXAGE_CONN=288 MAXCONNECTS=71 MAXFILESIZE=114
MAXFILESIZE_LARGE=30117 MAXREDIRS=68 MAX_RECV_SPEED_LARGE=30146 MAX_SEND_SPEED_LARGE=30145 MIMEPOST=10269 NETRC=51 NETRC_FILE=10118 NEW_DIRECTORY_PERMS=160
NEW_FILE_PERMS=159 NOBODY=44 NOPROGRESS=43 NOPROXY=10177 NOSIGNAL=99 PASSWORD=10174 PATH_AS_IS=234 PINNEDPUBLICKEY=10230 PIPEWAIT=237 PORT=3 POST=47 POSTFIELDS=10015 POSTFIELDSIZE=60 POSTFIELDSIZE_LARGE=30120
POSTQUOTE=10039 POSTREDIR=161 PREQUOTE=10093 PRE_PROXY=10262 PROGRESSFUNCTION=20056 PROTOCOLS=181 PROXY=10004 PROXYAUTH=111 PROXYHEADER=10228 PROXYPASSWORD=10176
PROXYPORT=59 PROXYTYPE=101 PROXYUSERNAME=10175 PROXYUSERPWD=10006 PROXY_CAINFO=10246 PROXY_CAPATH=10247 PROXY_CRLFILE=10260 PROXY_ISSUERCERT=10296
PROXY_ISSUERCERT_BLOB=40297 PROXY_KEYPASSWD=10258 PROXY_PINNEDPUBLICKEY=10263 PROXY_SERVICE_NAME=10235 PROXY_SSLCERT=10254 PROXY_SSLCERTTYPE=10255
PROXY_SSLCERT_BLOB=40293 PROXY_SSLKEY=10256 PROXY_SSLKEYTYPE=10257 PROXY_SSLKEY_BLOB=40294 PROXY_SSLVERSION=250 PROXY_SSL_CIPHER_LIST=10259 PROXY_SSL_OPTIONS=261
PROXY_SSL_VERIFYHOST=249 PROXY_SSL_VERIFYPEER=248 PROXY_TLS13_CIPHERS=10277 PROXY_TLSAUTH_PASSWORD=10252 PROXY_TLSAUTH_TYPE=10253 PROXY_TLSAUTH_USERNAME=10251
PROXY_TRANSFER_MODE=166 PUT=54 QUOTE=10028 RANDOM_FILE=10076 RANGE=10007 READFUNCTION=20012 REDIR_PROTOCOLS=182 REFERER=10016 REQUEST_TARGET=10266 RESOLVE=10203
RESUME_FROM=21 RESUME_FROM_LARGE=30116 RTSP_CLIENT_CSEQ=193 RTSP_REQUEST=189 RTSP_SERVER_CSEQ=194 RTSP_SESSION_ID=10190 RTSP_STREAM_URI=10191 RTSP_TRANSPORT=10192
SASL_AUTHZID=10289 SASL_IR=218 SEEKFUNCTION=20167 SERVICE_NAME=10236 SHARE=10100 SOCKS5_AUTH=267 SOCKS5_GSSAPI_NEC=180 SOCKS5_GSSAPI_SERVICE=10179 SSH_AUTH_TYPES=151
SSH_COMPRESSION=268 SSH_HOST_PUBLIC_KEY_MD5=10162 SSH_KEYFUNCTION=20184 SSH_KNOWNHOSTS=10183 SSH_PRIVATE_KEYFILE=10153 SSH_PUBLIC_KEYFILE=10152 SSLCERT=10025
SSLCERTTYPE=10086 SSLCERT_BLOB=40291 SSLENGINE=10089 SSLENGINE_DEFAULT=90 SSLKEY=10087 SSLKEYTYPE=10088 SSLKEY_BLOB=40292 SSLVERSION=32 SSL_CIPHER_LIST=10083
SSL_EC_CURVES=10298 SSL_ENABLE_ALPN=226 SSL_ENABLE_NPN=225 SSL_FALSESTART=233 SSL_OPTIONS=216 SSL_SESSIONID_CACHE=150 SSL_VERIFYHOST=81 SSL_VERIFYPEER=64
SSL_VERIFYSTATUS=232 STREAM_DEPENDS=10240 STREAM_DEPENDS_E=10241 STREAM_WEIGHT=239 SUPPRESS_CONNECT_HEADERS=265 TCP_FASTOPEN=244 TCP_KEEPALIVE=213 TCP_KEEPIDLE=214
TCP_KEEPINTVL=215 TCP_NODELAY=121 TELNETOPTIONS=10070 TFTP_BLKSIZE=178 TFTP_NO_OPTIONS=242 TIMECONDITION=33 TIMEOUT=13 TIMEOUT_MS=155 TIMEVALUE=34 TIMEVALUE_LARGE=30270
TLS13_CIPHERS=10276 TLSAUTH_PASSWORD=10205 TLSAUTH_TYPE=10206 TLSAUTH_USERNAME=10204 TRAILERFUNCTION=20283 TRANSFERTEXT=53 TRANSFER_ENCODING=207 UNIX_SOCKET_PATH=10231
UNRESTRICTED_AUTH=105 UPKEEP_INTERVAL_MS=281 UPLOAD=46 UPLOAD_BUFFERSIZE=280 URL=10002 USERAGENT=10018 USERNAME=10173 USERPWD=10005 USE_SSL=119 VERBOSE=41
WILDCARDMATCH=197 WRITEFUNCTION=20011 XOAUTH2_BEARER=10220]]
local INFO, INFONAME = numbers [[
APPCONNECT_TIME=3145761 APPCONNECT_TIME_T=6291512 CERTINFO=4194338 CONDITION_UNMET=2097187 CONNECT_TIME=3145733 CONNECT_TIME_T=6291508 CONTENT_LENGTH_DOWNLOAD=3145743
CONTENT_LENGTH_DOWNLOAD_T=6291471 CONTENT_LENGTH_UPLOAD=3145744 CONTENT_LENGTH_UPLOAD_T=6291472 CONTENT_TYPE=1048594 COOKIELIST=4194332 EFFECTIVE_METHOD=1048634
EFFECTIVE_URL=1048577 FILETIME=2097166 FILETIME_T=6291470 FTP_ENTRY_PATH=1048606 HEADER_SIZE=2097163 HTTPAUTH_AVAIL=2097175 HTTP_CONNECTCODE=2097174 HTTP_VERSION=2097198
LASTSOCKET=2097181 LOCAL_IP=1048617 LOCAL_PORT=2097194 NAMELOOKUP_TIME=3145732 NAMELOOKUP_TIME_T=6291507 NUM_CONNECTS=2097178 OS_ERRNO=2097177 PRETRANSFER_TIME=3145734
PRETRANSFER_TIME_T=6291509 PRIMARY_IP=1048608 PRIMARY_PORT=2097192 PROTOCOL=2097200 PROXYAUTH_AVAIL=2097176 PROXY_ERROR=2097211 PROXY_SSL_VERIFYRESULT=2097199
REDIRECT_COUNT=2097172 REDIRECT_TIME=3145747 REDIRECT_TIME_T=6291511 REDIRECT_URL=1048607 REQUEST_SIZE=2097164 RESPONSE_CODE=2097154 RETRY_AFTER=6291513
RTSP_CLIENT_CSEQ=2097189 RTSP_CSEQ_RECV=2097191 RTSP_SERVER_CSEQ=2097190 RTSP_SESSION_ID=1048612 SCHEME=1048625 SIZE_DOWNLOAD=3145736 SIZE_DOWNLOAD_T=6291464
SIZE_UPLOAD=3145735 SIZE_UPLOAD_T=6291463 SPEED_DOWNLOAD=3145737 SPEED_DOWNLOAD_T=6291465 SPEED_UPLOAD=3145738 SPEED_UPLOAD_T=6291466 SSL_ENGINES=4194331
SSL_VERIFYRESULT=2097165 STARTTRANSFER_TIME=3145745 STARTTRANSFER_TIME_T=6291510 TOTAL_TIME=3145731 TOTAL_TIME_T=6291506 HTTP_CODE=2097154]]
local ERRS = [[
OK=0 UNSUPPORTED_PROTOCOL=1 FAILED_INIT=2 URL_MALFORMAT=3 NOT_BUILT_IN=4 COULDNT_RESOLVE_PROXY=5 COULDNT_RESOLVE_HOST=6 COULDNT_CONNECT=7 WEIRD_SERVER_REPLY=8
FTP_WEIRD_SERVER_REPLY=8 REMOTE_ACCESS_DENIED=9 FTP_ACCEPT_FAILED=10 FTP_WEIRD_PASS_REPLY=11 FTP_ACCEPT_TIMEOUT=12 FTP_WEIRD_PASV_REPLY=13 FTP_WEIRD_227_FORMAT=14
FTP_CANT_GET_HOST=15 FTP_COULDNT_SET_TYPE=17 PARTIAL_FILE=18 FTP_COULDNT_RETR_FILE=19 QUOTE_ERROR=21 HTTP_RETURNED_ERROR=22 WRITE_ERROR=23 UPLOAD_FAILED=25 READ_ERROR=26
OUT_OF_MEMORY=27 OPERATION_TIMEDOUT=28 FTP_PORT_FAILED=30 FTP_COULDNT_USE_REST=31 RANGE_ERROR=33 HTTP_POST_ERROR=34 SSL_CONNECT_ERROR=35 BAD_DOWNLOAD_RESUME=36
FILE_COULDNT_READ_FILE=37 LDAP_CANNOT_BIND=38 LDAP_SEARCH_FAILED=39 FUNCTION_NOT_FOUND=41 ABORTED_BY_CALLBACK=42 BAD_FUNCTION_ARGUMENT=43 INTERFACE_FAILED=45
TOO_MANY_REDIRECTS=47 UNKNOWN_OPTION=48 UNKNOWN_TELNET_OPTION=48 TELNET_OPTION_SYNTAX=49 PEER_FAILED_VERIFICATION=60 GOT_NOTHING=52 SSL_ENGINE_NOTFOUND=53
SSL_ENGINE_SETFAILED=54 SEND_ERROR=55 RECV_ERROR=56 SSL_CERTPROBLEM=58 SSL_CIPHER=59 SSL_CACERT=60 BAD_CONTENT_ENCODING=61 LDAP_INVALID_URL=62 FILESIZE_EXCEEDED=63
USE_SSL_FAILED=64 SEND_FAIL_REWIND=65 SSL_ENGINE_INITFAILED=66 LOGIN_DENIED=67 TFTP_NOTFOUND=68 TFTP_PERM=69 REMOTE_DISK_FULL=70 TFTP_ILLEGAL=71 TFTP_UNKNOWNID=72
REMOTE_FILE_EXISTS=73 TFTP_NOSUCHUSER=74 CONV_FAILED=75 CONV_REQD=76 SSL_CACERT_BADFILE=77 REMOTE_FILE_NOT_FOUND=78 SSH=79 SSL_SHUTDOWN_FAILED=80 AGAIN=81
SSL_CRL_BADFILE=82 SSL_ISSUER_ERROR=83 FTP_PRET_FAILED=84 FTP_BAD_FILE_LIST=87 RTSP_CSEQ_ERROR=85 RTSP_SESSION_ERROR=86 CHUNK_FAILED=88 NO_CONNECTION_AVAILABLE=89
HTTP2=16 SSL_PINNEDPUBKEYNOTMATCH=90 SSL_INVALIDCERTSTATUS=91 HTTP2_STREAM=92 RECURSIVE_API_CALL=93 AUTH_ERROR=94 HTTP3=95 QUIC_CONNECT_ERROR=96 PROXY=97]]
local FLAGS = 'AUTH_NONE=0 AUTH_BASIC=1 AUTH_DIGEST=2 AUTH_GSSNEGOTIATE=4 AUTH_NEGOTIATE=4 AUTH_NTLM=8 AUTH_DIGEST_IE=16 AUTH_NTLM_WB=32 AUTH_BEARER=64 AUTH_ANY=-17 AUTH_ANYSAFE=-18 PROTO_HTTP=1 PROTO_HTTPS=2 PROTO_FTP=4 PROTO_FTPS=8 PROTO_ALL=-1 READFUNC_PAUSE=268435457 READFUNC_ABORT=268435456 WRITEFUNC_PAUSE=268435457 PAUSE_RECV=1 PAUSE_RECV_CONT=0 PAUSE_SEND=4 PAUSE_SEND_CONT=0 PAUSE_ALL=5 PAUSE_CONT=0'

-- ---------- lỗi ----------
local CAT = {EASY = 'CURL-EASY', MULTI = 'CURL-MULTI', SHARE = 'CURL-SHARE', FORM = 'CURL-FORM', URL = 'CURL-URL'}
local E, ENAME = {}, {}
for name, no in ERRS:gmatch('(%S+)=(%d+)') do no = tonumber(no) E[name] = no ENAME[no] = ENAME[no] or name end
local MSG = {[0] = 'No error', [1] = 'Unsupported protocol', [3] = 'URL using bad/illegal format or missing URL', [4] = 'Feature not built in', [6] = "Couldn't resolve host name",
  [7] = "Couldn't connect to server", [9] = 'Access denied to remote resource', [19] = "FTP: couldn't retrieve (RETR failed) the specified file", [22] = 'HTTP response code said error',
  [23] = 'Failed writing received data to disk/application', [26] = 'Failed to open/read local data from file/application', [28] = 'Timeout was reached', [35] = 'SSL connect error',
  [42] = 'Operation was aborted by an application callback', [47] = 'Number of redirects hit maximum amount', [48] = 'An unknown option was passed in to libcurl',
  [56] = 'Failure when receiving data from the peer', [60] = 'SSL peer certificate or SSH remote key was not OK', [61] = 'Unrecognized or bad HTTP Content or Transfer-Encoding',
  [63] = 'Maximum file size exceeded', [67] = 'Login denied'}
local Err = {__name = 'LcURL Error'} Err.__index = Err
local function new_error(cat, no, detail, hidden) return setmetatable({_c = cat, _n = no, _d = detail, _h = hidden}, Err) end
function Err:no() return self._n end
function Err:name() return self._c == CAT.EASY and ENAME[self._n] or (self._n == 0 and 'OK' or 'UNKNOWN') end
function Err:msg() local m = self._c == CAT.EASY and MSG[self._n] or self:name():lower():gsub('_', ' ') return self._d and not self._h and m .. ' — ' .. self._d or m end      -- after "—": what XtouchPR cannot do; what the system said about a failed transfer is in detail() only
function Err:detail() return self._d end
function Err:category() return self._c end
Err.mnemo, Err.cat = Err.name, Err.category
function Err.__tostring(e) return ('[%s][%s] %s (%d)'):format(e._c, e:name(), e:msg(), e._n) end
function Err.__eq(a, b) return getmetatable(a) == getmetatable(b) and a._c == b._c and a._n == b._n end

local null = json.null
local getinfo = debug.getinfo
local function bad(i, what, lv)                                          -- numbers and names as for a method written in C
  lv = lv or 2 local at = getinfo(lv, 'n') if at and at.namewhat == 'method' then i = i - 1 end error(('bad argument #%d%s (%s)'):format(i, at and at.name and " to '" .. at.name .. "'" or '', what), lv + 1)
end
local calling                                                            -- the option apply() is working on
local function obad(what, lv) error(("bad argument #1 to 'setopt_%s' (%s)"):format(tostring(calling):lower(), what), (lv or 2) + 1) end

-- ---------- multipart/form-data ----------
local Form = {__name = 'LcURL HTTPPost'} Form.__index = Form
local EXT = {gif = 'image/gif', jpg = 'image/jpeg', jpeg = 'image/jpeg', png = 'image/png', svg = 'image/svg+xml', txt = 'text/plain', htm = 'text/html', html = 'text/html', pdf = 'application/pdf', xml = 'application/xml'}
local function form_part(self, p, a, b)                                -- (type?, headers?) ở cuối
  if self._closed then error('LcURL HTTPPost: đã giải phóng', 3) end
  if type(a) == 'table' then a, b = nil, a end
  p.type, p.headers = a ~= null and a or p.type, b
  if type(p.name) ~= 'string' or p.name:find('[\r\n]') then bad(1, 'string expected', 3) end
  for _, h in ipairs(p.headers or {}) do if type(h) ~= 'string' or h:find('[\r\n]') then error('LcURL HTTPPost: header không hợp lệ', 3) end end
  self[#self + 1] = p
  return self
end
function Form:add_content(name, content, ct, headers) if type(content) ~= 'string' then bad(2, 'string expected') end return form_part(self, {name = name, data = content}, ct, headers) end
function Form:add_buffer(name, file, content, ct, headers) if type(file) ~= 'string' or type(content) ~= 'string' then bad(2, 'string expected') end return form_part(self, {name = name, file = file, data = content}, ct, headers) end
function Form:add_file(name, path, ct, file, headers)
  if type(path) ~= 'string' then bad(2, 'string expected') end
  if type(file) == 'table' then file, headers = nil, file end if type(ct) == 'table' then ct, headers = nil, ct end
  return form_part(self, {name = name, path = path, file = file ~= null and file or path:match('([^/]*)$')}, ct, headers)
end
function Form:add_stream(name, ...)                                    -- (name[, filename[, type[, headers]]], size, reader[, ctx]); đọc hết khi gửi
  local t, n = {...}, 0
  for i = 1, select('#', ...) do if type(t[i]) == 'number' then n = i break end end
  if n == 0 then bad(2, 'stream size expected') end
  local file, ct, headers for i = 1, n - 1 do local v = t[i] if type(v) == 'table' then headers = v elseif not file then file = v ~= null and v or nil else ct = v end end
  local r, ctx = t[n + 1], t[n + 2]
  if type(r) ~= 'function' then ctx = r r = r and r.read end
  if type(r) ~= 'function' then bad(n + 2, 'reader expected') end
  return form_part(self, {name = name, file = file, size = t[n], reader = r, ctx = ctx}, ct, headers)
end
function Form:add(desc)                                                -- bảng mô tả của module cURL
  for name, d in pairs(desc) do
    if type(d) == 'string' then self:add_content(name, d)
    elseif d.stream then
      local r, len = d.stream, d.length or (type(d.stream) ~= 'function' and d.stream.length and d.stream:length())
      if not len then error('cURL.form: stream cần length', 2) end
      local ctx if type(r) ~= 'function' then ctx, r = r, r.read end
      form_part(self, {name = name, file = d.name, size = len, reader = r, ctx = ctx}, d.type, d.headers)
    elseif d.file then self:add_file(name, d.file, d.type, d.name, d.headers)
    elseif d.data then self:add_buffer(name, d.name or name, d.data, d.type, d.headers)
    else self:add_content(name, d[1] or d.content, d.type, d.headers) end
  end
  return self
end
function Form:free() self._closed = true for i = #self, 1, -1 do self[i] = nil end end
Form.__tostring = function(f) return ('LcURL HTTPPost (%p)'):format(f) end
local LIMIT = 64 << 20
-- -> dữ liệu | nil, lỗi (đối tượng hoặc thứ callback trả)
local function drain(cb, ctx, want, has)                               -- has: đã khai ngữ cảnh (giá trị có thể là false/nil)
  if has == nil then has = ctx ~= nil end
  local t, n = {}, 0
  while not want or n < want do
    local ask = want and math.min(16384, want - n) or 16384                                    -- biết kích thước: không đọc lấn sang dữ liệu phía sau của tệp
    local r = has and table.pack(cb(ctx, ask)) or table.pack(cb(ask))
    local s = r[1]
    if s == nil then if r.n > 1 then return nil, r[2] end break end
    if type(s) ~= 'string' then return nil, new_error(CAT.EASY, 42) end
    if s == '' then break end
    t[#t + 1], n = s, n + #s
    if n > LIMIT then return nil, new_error(CAT.EASY, 63, 'dữ liệu gửi vượt 64 MiB') end
  end
  local s = table.concat(t)
  if want then if #s < want then return nil, new_error(CAT.EASY, 26, 'bộ đọc trả thiếu dữ liệu') end s = s:sub(1, want) end
  return s
end
local function quoted(s) return (s:gsub('[\\"]', '\\%0'):gsub('[\r\n]', ' ')) end
local function form_body(self)
  if self._closed then return nil, new_error(CAT.EASY, 43, 'form đã giải phóng') end
  local b, t = ('-'):rep(24) .. X.hexenc(X.random(8)), {}
  for _, p in ipairs(self) do
    local data, e = p.data
    if p.path then local f = io.open(p.path, 'rb') if not f then return nil, new_error(CAT.EASY, 26, p.path) end local why data, why = f:read('a') f:close() if not data then return nil, new_error(CAT.EASY, 26, p.path .. ': ' .. tostring(why)) end end
    if p.reader then data, e = drain(p.reader, p.ctx, p.size) if not data then return nil, e end end
    local ct = p.type or p.file and (EXT[(p.file:match('%.(%w+)$') or ''):lower()] or 'application/octet-stream')
    t[#t + 1] = ('--%s\r\nContent-Disposition: form-data; name="%s"%s\r\n%s'):format(b, quoted(p.name), p.file and '; filename="' .. quoted(p.file) .. '"' or '', ct and 'Content-Type: ' .. ct .. '\r\n' or '')
    for _, h in ipairs(p.headers or {}) do t[#t + 1] = h .. '\r\n' end
    t[#t + 1] = '\r\n' t[#t + 1] = data t[#t + 1] = '\r\n'
  end
  t[#t + 1] = '--' .. b .. '--\r\n'
  return table.concat(t), b
end
function Form:get(w, ctx)
  local s, e = form_body(self) if not s then error(e, 2) end
  if w == nil then return s end
  if type(w) ~= 'function' then ctx, w = w, w.write end
  if ctx ~= nil then w(ctx, s) else w(s) end
  return self
end

-- ---------- easy ----------
local Easy = {__name = 'LcURL Easy'}
local function fail(self, no, detail, hidden)
  local e = new_error(CAT.EASY, no, detail, hidden)
  if self._safe then return nil, e end
  error(e, 0)
end
local function alive(self) if getmetatable(self) ~= Easy then bad(1, 'LcURL Easy expected', 3) end if self._closed then error('LcURL Easy: đã đóng', 3) end return self end

-- mỗi tuỳ chọn: hàm(self, giá trị, tham số thêm…) -> nil khi xong | mã lỗi, lý do. Sai KIỂU thì ném lỗi như lcurl.
local OPTS = {}
local function long(v) if v == true then return 1 elseif v == false then return 0 end return type(v) == 'number' and math.tointeger(v) or obad('number expected', 4) end
local function text(v) if type(v) ~= 'string' then obad('string expected', 4) end if v:find('[\r\n%z]') then error('lcurl: giá trị chứa xuống dòng hoặc byte 0', 4) end return v end
for _, n in ipairs {'CONNECTTIMEOUT', 'CONNECTTIMEOUT_MS', 'TIMEOUT', 'TIMEOUT_MS'} do
  local key, scale = n:gsub('_MS$', ''), n:find('_MS$') and 1 or 1000
  OPTS[n] = function(self, v) v = long(v) if v < 0 then return 43, n .. ' phải >= 0' end self[key] = v * scale end
end
for _, n in ipairs {'URL', 'USERAGENT', 'REFERER', 'COOKIE', 'CUSTOMREQUEST', 'USERPWD', 'USERNAME', 'PASSWORD', 'RANGE'} do OPTS[n] = function(self, v) if v == null then self[n] = nil else self[n] = text(v) end end end
function OPTS.HTTPHEADER(self, v)
  if v == null then self.HTTPHEADER = nil return end
  if type(v) ~= 'table' then obad('table expected', 3) end
  local t = {} for i, h in ipairs(v) do t[i] = text(h) end self.HTTPHEADER = t
end
function OPTS.HTTPGET(self, v) if long(v) ~= 0 then self._how = 'GET' end end
function OPTS.NOBODY(self, v) if long(v) ~= 0 then self._how = 'HEAD' elseif self._how == 'HEAD' then self._how = 'GET' end end
function OPTS.POST(self, v) if long(v) ~= 0 then self._how = 'POST' elseif self._how == 'POST' then self._how = 'GET' end end
function OPTS.UPLOAD(self, v) if long(v) ~= 0 then self._how = 'PUT' elseif self._how == 'PUT' then self._how = 'GET' end end
OPTS.PUT = OPTS.UPLOAD
function OPTS.POSTFIELDS(self, v, n)
  if v == null then self.POSTFIELDS = nil return end
  if type(v) ~= 'string' then obad('string expected', 3) end
  if n ~= nil then n = long(n) if n > #v then bad(3, 'data length too big', 3) end v = v:sub(1, n) end
  self.POSTFIELDS, self._form, self._how = v, nil, 'POST'
end
function OPTS.POSTFIELDSIZE(self, v) v = long(v) self.POSTFIELDSIZE = v >= 0 and v or nil end
OPTS.POSTFIELDSIZE_LARGE = OPTS.POSTFIELDSIZE
function OPTS.HTTPPOST(self, v) if v == null then self._form = nil return end if getmetatable(v) ~= Form or v._closed then obad('LcURL HTTPPost expected', 3) end self._form, self.POSTFIELDS, self._how = v, nil, 'POST' end
function OPTS.INFILESIZE(self, v) v = long(v) self.INFILESIZE = v >= 0 and v or nil end
OPTS.INFILESIZE_LARGE = OPTS.INFILESIZE
for _, n in ipairs {'HEADER', 'FAILONERROR'} do OPTS[n] = function(self, v) self[n] = long(v) ~= 0 end end
function OPTS.NOPROGRESS(self, v) self._progress_on = long(v) == 0 end
for n, m in pairs {WRITEFUNCTION = 'write', READFUNCTION = 'read', HEADERFUNCTION = 'header', PROGRESSFUNCTION = 'progress'} do
  OPTS[n] = function(self, ...)
    local cnt, f, ctx = select('#', ...), ...
    if cnt == 0 or f == nil then obad('no function present', 3) end
    if cnt > 2 then bad(4, 'no arguments expected', 3) end
    if f == null then if ctx ~= nil and ctx ~= null then bad(3, 'no context allowed when set callback to null', 3) end self['_' .. n] = nil return end
    if type(f) ~= 'function' then
      if type(f) ~= 'table' and type(f) ~= 'userdata' then error('invalid object type', 3) end
      if cnt == 1 and type(f[m]) == 'function' then ctx, cnt, f = f, 2, f[m]
      elseif type(getmetatable(f)) ~= 'table' or not getmetatable(f).__call then obad('method not found in object', 3) end      -- print của engine là bảng gọi được
    end
    self['_' .. n] = {f = f, ctx = ctx, has = cnt == 2}
  end
end
-- Tuỳ chọn chỉ nhận giá trị trùng với điều host iOS luôn làm; giá trị khác -> lỗi rõ ràng.
local function fixed(name, ok, why) OPTS[name] = function(_, v) if not ok(long(v)) then return 48, name .. ': ' .. why end end end
fixed('FOLLOWLOCATION', function(v) return v ~= 0 end, 'iOS luôn đi theo chuyển hướng, không tắt được')
fixed('VERBOSE', function(v) return v == 0 end, 'không có nhật ký giao thức')
fixed('SSL_VERIFYPEER', function(v) return v ~= 0 end, 'không cho tắt kiểm chứng chứng chỉ TLS')
fixed('SSL_VERIFYHOST', function(v) return v ~= 0 end, 'không cho tắt kiểm chứng tên máy TLS')
fixed('HTTPAUTH', function(v) return v == 1 end, 'chỉ hỗ trợ AUTH_BASIC')
fixed('NOSIGNAL', function() return true end)                          -- host không dùng tín hiệu
function OPTS.ACCEPT_ENCODING(self, v)
  if v == null then self._encoding = nil return end
  v = text(v):lower()
  if v == 'identity' then self._encoding = v return end
  for e in v:gmatch('[^%s,]+') do if e ~= 'gzip' and e ~= 'deflate' and e ~= 'br' and e ~= 'identity' then return 48, 'ACCEPT_ENCODING: iOS chỉ tự giải gzip/deflate/br' end end
  self._encoding = nil                                                 -- iOS tự xin và tự giải nén
end

local function apply(self, name, ...)
  local f = OPTS[name] if not f then return fail(self, 48, name .. ': chưa hỗ trợ trong XtouchPR') end
  calling = name local no, why = f(self, ...) if no then return fail(self, no, why) end
  return self
end
local function reset(self) for k in pairs(OPT) do self[k] = nil end for _, k in ipairs {'_how', '_form', '_encoding', '_progress_on', '_WRITEFUNCTION', '_READFUNCTION', '_HEADERFUNCTION', '_PROGRESSFUNCTION'} do self[k] = nil end return self end
local M_ = {}                                                          -- phương thức
function M_:setopt(opt, ...)
  alive(self)
  if type(opt) == 'table' then
    for k, v in pairs(opt) do
      local name = type(k) == 'number' and OPTNAME[k] or type(k) == 'string' and OPT[k:upper()] and k == k:lower() and k:upper()
      if not name then return fail(self, 48, tostring(k)) end
      local ok, e = apply(self, name, v) if not ok then return nil, e end
    end
    return self
  end
  local name = OPTNAME[math.tointeger(opt) or bad(2, 'number expected, got ' .. type(opt))]
  if not name then return fail(self, 48, tostring(opt)) end
  return apply(self, name, ...)
end
for name in pairs(OPT) do
  M_['setopt_' .. name:lower()] = function(self, ...) return apply(alive(self), name, ...) end
  M_['unsetopt_' .. name:lower()] = function(self)
    alive(self) if not OPTS[name] then return fail(self, 48, name .. ': chưa hỗ trợ trong XtouchPR') end
    self[name:gsub('_MS$', ''):gsub('_LARGE$', '')], self['_' .. name] = nil, nil
    local how = ({ POST = 'POST', UPLOAD = 'PUT', PUT = 'PUT', NOBODY = 'HEAD', HTTPGET = 'GET' })[name] if how and self._how == how then self._how = nil end          -- bỏ tuỳ chọn phương thức = đặt nó về false
    if name == 'HTTPPOST' then self._form = nil elseif name == 'ACCEPT_ENCODING' then self._encoding = nil elseif name == 'NOPROGRESS' then self._progress_on = nil end
    return self
  end
end
function M_:unsetopt(opt) local name = OPTNAME[math.tointeger(opt) or 0] if not name then return fail(alive(self), 48, tostring(opt)) end return M_['unsetopt_' .. name:lower()](self) end
function M_:reset() return reset(alive(self)) end
function M_:close() self._closed = true reset(self) self._info = nil end
function M_:escape(s) alive(self) if type(s) ~= 'string' then bad(2, 'string expected') end return X.urlenc(s) end
function M_:unescape(s) alive(self) if type(s) ~= 'string' then bad(2, 'string expected') end return (s:gsub('%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)) end
function M_:setdata(v) self.data = v return self end
function M_:getdata() return self.data end

-- Gọi callback ghi/header: không trả gì hoặc giá trị đúng (khác số) hoặc đúng số byte = tiếp tục. -> true | nil, lỗi
local function feed(cb, s)
  local r = cb.has and table.pack(cb.f(cb.ctx, s)) or table.pack(cb.f(s))
  if r.n == 0 then return true end
  local v = r[1]
  if v == nil and r.n > 1 then return nil, r[2], true end
  if type(v) == 'number' and v == #s or type(v) ~= 'number' and v then return true end
  return nil, new_error(CAT.EASY, 23)
end
local function callback_error(self, e, own) if own or getmetatable(e) ~= Err or self._safe then return nil, e end error(e, 0) end
local STDOUT = {f = function(s) io.write(s) end}
local function deliver(self, head, body)
  local w = self._WRITEFUNCTION or STDOUT
  for _, line in ipairs(head) do
    if self._HEADERFUNCTION then local ok, e, own = feed(self._HEADERFUNCTION, line) if not ok then return callback_error(self, e, own) end end
    if self.HEADER then local ok, e, own = feed(w, line) if not ok then return callback_error(self, e, own) end end
  end
  for i = 1, #body, 16384 do local ok, e, own = feed(w, body:sub(i, i + 16383)) if not ok then return callback_error(self, e, own) end end
  return self
end
local function split_url(self)
  local u = self.URL if not u or u == '' then return nil, 3, 'chưa đặt URL' end
  if u:find('[%s%c]') then return nil, 3, 'URL chứa khoảng trắng' end
  local scheme, rest = u:match('^([%a][%w+.-]*)://(.*)$')
  if not scheme then scheme, rest = u:lower():find('^ftp%.') and 'ftp' or 'http', u end               -- như libcurl: đoán theo tên máy
  scheme, rest = scheme:lower(), rest:gsub('#.*$', '')
  local auth, path = rest:match('^([^/?]*)(.*)$')
  local cred, host = auth:match('^(.*)@([^@]*)$') host = host or auth
  if host == '' or host:sub(1, 1) == ':' then return nil, 3, 'URL thiếu tên máy' end
  local un = function(s) return s and M_.unescape(self, s) end
  local user, pass if cred then user, pass = cred:match('^([^:]*):?(.*)$') user, pass = un(user), un(pass) end
  if self.USERPWD then user, pass = self.USERPWD:match('^([^:]*):?(.*)$') end
  user, pass = self.USERNAME or user, self.PASSWORD or pass
  return {scheme = scheme, host = host, path = path, user = user, pass = pass or (user and '')}
end
local HOSTERR = {[-1000] = 3, [-1001] = 28, [-1002] = 1, [-1003] = 6, [-1006] = 6, [-1004] = 7, [-1009] = 7, [-1005] = 56, [-1007] = 47, [-1015] = 61, [-1016] = 61, [-1022] = 7,
  [-1200] = 35, [-1201] = 60, [-1202] = 60, [-1203] = 60, [-1204] = 60, [-1205] = 35, [-1206] = 35}
local function host_error(e)                                           -- host chỉ cho thông báo + mã NSURLError trong [ ]; không nhận ra -> 56
  e = tostring(e)
  local no = HOSTERR[tonumber(e:match('%[(%-?%d+)%]$')) or 0]
  if no then return no, e, true end
  for pat, n in pairs {['hết thời gian chờ'] = 28, ['url không hợp lệ'] = 3, ['vượt giới hạn'] = 63, ['phân giải'] = 6, ['không kết nối'] = 7, ['đăng nhập'] = 67, ['không đọc được tệp'] = 19, ['không vào được'] = 9,
    ['không lấy được danh sách'] = 19} do if e:find(pat, 1, true) then return n, e, true end end
  return 56, e, true
end
local sleep, tick = sys.msleep, sys.tick
-- PROGRESSFUNCTION(tổng tải, đã tải, tổng gửi, đã gửi). -> true | nil, 42 | nil, nil, giá trị callback trả
local function progress(self, ...)
  local p = self._progress_on and self._PROGRESSFUNCTION if not p then return true end
  local r = p.has and table.pack(p.f(p.ctx, ...)) or table.pack(p.f(...))
  if r.n == 0 or r[1] == true or r[1] == 1 then return true end
  if r[1] == nil and r.n > 1 then return nil, nil, r[2] end
  return nil, 42
end
-- Chờ job; tác vụ khác vẫn chạy, bấm Dừng thì ném lỗi như sys.msleep. -> true | nil, mã | nil, nil, kết quả callback
local function wait(self, job, t0)
  local conn, total, live = self.CONNECTTIMEOUT or 0, self.TIMEOUT or 0, false
  if conn == 0 then conn = 300000 end                                  -- mặc định của libcurl
  while not job:done() do
    local sent, up, got, down = job:event()
    if sent then
      live = true
      local ok, no, own = progress(self, math.max(math.tointeger(down // 1) or 0, 0), got, math.max(up, 0), sent)
      if not ok then job:cancel() return nil, no, own end
      job:ack(false)
    end
    local ms = tick() - t0
    if total > 0 and ms >= total or not live and ms >= conn then job:cancel() return nil, 28 end
    sleep(4)
  end
  return true
end
local function done_info(self, t0, code, body, headers, sent)
  local s = math.max((tick() - t0) / 1000, 1e-6)
  self._info = {RESPONSE_CODE = code, HTTP_CODE = code, TOTAL_TIME = s, SIZE_DOWNLOAD = #body + 0.0, SIZE_UPLOAD = sent + 0.0, SPEED_DOWNLOAD = #body / s, SPEED_UPLOAD = sent / s}
  local i = self._info
  i.SIZE_DOWNLOAD_T, i.SIZE_UPLOAD_T, i.SPEED_DOWNLOAD_T, i.SPEED_UPLOAD_T, i.TOTAL_TIME_T = #body, sent, i.SPEED_DOWNLOAD // 1 | 0, i.SPEED_UPLOAD // 1 | 0, s * 1e6 // 1 | 0
  for k, v in pairs(headers or {}) do
    k = k:lower()
    if k == 'content-type' then i.CONTENT_TYPE = v elseif k == 'content-length' then local n = math.tointeger(tonumber(v)) i.CONTENT_LENGTH_DOWNLOAD, i.CONTENT_LENGTH_DOWNLOAD_T = n and n + 0.0, n end
  end
  i.CONTENT_LENGTH_DOWNLOAD, i.CONTENT_LENGTH_DOWNLOAD_T = i.CONTENT_LENGTH_DOWNLOAD or -1.0, i.CONTENT_LENGTH_DOWNLOAD_T or -1
end
local function http(self, u)
  local how, body, ct = self._how or 'GET', nil, nil
  if how == 'POST' or how == 'PUT' then
    if how == 'POST' and self._form then
      local b, e = form_body(self._form) if not b then return callback_error(self, e) end
      body, ct = b, 'multipart/form-data; boundary=' .. e
    elseif how == 'POST' and self.POSTFIELDS then
      body, ct = self.POSTFIELDS, 'application/x-www-form-urlencoded'
      if self.POSTFIELDSIZE then if self.POSTFIELDSIZE > #body then return fail(self, 43, 'POSTFIELDSIZE lớn hơn dữ liệu') end body = body:sub(1, self.POSTFIELDSIZE) end
    elseif self._READFUNCTION then
      local cb, e = self._READFUNCTION
      body, e = drain(cb.f, cb.ctx, how == 'PUT' and self.INFILESIZE or how == 'POST' and self.POSTFIELDSIZE or nil, cb.has)
      if not body then return callback_error(self, e, getmetatable(e) ~= Err) end
      if how == 'POST' then ct = 'application/x-www-form-urlencoded' end
    elseif how == 'PUT' then return fail(self, 26, 'UPLOAD cần READFUNCTION')
    else body, ct = '', 'application/x-www-form-urlencoded' end
  end
  local h, low = {}, {}
  local function set(name, value) local k = name:lower() if low[k] then h[low[k]] = nil end low[k] = value and name or nil if value then h[name] = value end end
  if self.USERAGENT then set('User-Agent', self.USERAGENT) end
  if self.REFERER then set('Referer', self.REFERER) end
  if self.COOKIE then set('Cookie', self.COOKIE) end
  if self.RANGE then set('Range', 'bytes=' .. self.RANGE) end
  if self._encoding then set('Accept-Encoding', self._encoding) end
  if u.user then set('Authorization', 'Basic ' .. X.b64enc(u.user .. ':' .. u.pass)) end
  if ct then set('Content-Type', ct) end
  local mine = {}
  for _, line in ipairs(self.HTTPHEADER or {}) do                       -- "Tên: giá trị"; "Tên:" bỏ header; "Tên;" header rỗng; trùng tên thì nối bằng ", "
    local name, sep, value = line:match('^([^:;%s]+)([:;])%s*(.-)%s*$')
    if name then
      local k = name:lower()
      if sep == ';' then set(name, '') elseif value == '' then set(name, nil)
      elseif mine[k] then h[low[k]] = h[low[k]] .. (k == 'cookie' and '; ' or ', ') .. value else set(name, value) end
      mine[k] = low[k] ~= nil
    end
  end
  local url = u.scheme .. '://' .. u.host .. (u.path:sub(1, 1) == '/' and '' or '/') .. u.path
  url = url:gsub('[\128-\255"<>\\^`{|}]', function(c) return ('%%%02X'):format(c:byte()) end)
  local t0, limit = tick(), self.TIMEOUT or 0
  local job <close>, err = X.http(self.CUSTOMREQUEST or how, url, h, body ~= '' and body or nil, limit > 0 and limit / 1000 + 1 or 2147483, nil, 100)
  if not job then return fail(self, host_error(err)) end
  local ok, no, mine_e = wait(self, job, t0)
  if not ok then if no then return fail(self, no) end return nil, mine_e end
  local data, code, headers = X.http_result(job)
  if not data then return fail(self, host_error(code)) end
  if how == 'HEAD' then data = '' end
  ok, no, mine_e = progress(self, #data, #data, body and #body or 0, body and #body or 0)            -- lần cuối với số đủ, như libcurl
  if not ok then if no then return fail(self, no) end return nil, mine_e end
  done_info(self, t0, code, data, headers, body and #body or 0)
  if self.FAILONERROR and code >= 400 then return fail(self, 22, 'HTTP ' .. code, true) end
  -- Host cho bảng header, không cho dòng trạng thái/thứ tự: dựng lại "HTTP/1.1 <mã>" rồi các dòng theo thứ tự tên.
  local names, head = {}, {('HTTP/1.1 %d \r\n'):format(code)}
  for k in pairs(headers) do names[#names + 1] = k end table.sort(names)
  for _, k in ipairs(names) do head[#head + 1] = k .. ': ' .. headers[k] .. '\r\n' end
  head[#head + 1] = '\r\n'
  return deliver(self, head, data)
end
local function ftp(self, u)
  if self._how == 'PUT' then return fail(self, 48, 'gửi tệp lên ftp:// bằng lcurl chưa hỗ trợ (dùng ftp.upload)') end
  if self.CUSTOMREQUEST or self.RANGE or self._how == 'HEAD' or self._how == 'POST' then return fail(self, 48, 'ftp:// chỉ hỗ trợ tải về đơn giản') end
  local host, port = u.host:match('^(.-):(%d+)$') host = host or u.host
  local path = M_.unescape(self, (u.path:gsub('^/', ''):gsub(';type=%a$', '')))
  if path:find('[\r\n%z]') or (u.user or ''):find('[\r\n%z]') or (u.pass or ''):find('[\r\n%z]') then return fail(self, 3, 'URL không hợp lệ') end
  local t0, total, conn = tick(), self.TIMEOUT or 0, self.CONNECTTIMEOUT or 0
  local ms = math.min(total > 0 and total or 300000, conn > 0 and conn or 300000)
  local job <close>, err = X.ftp_start(host, tonumber(port) or 21, u.user, u.pass, path, '', ms, nil)
  if not job then return fail(self, host_error(err)) end
  while not job:done() do if total > 0 and tick() - t0 >= total then job:cancel() return fail(self, 28) end sleep(4) end
  local data, e = X.ftp_result(job)
  if not data then return fail(self, host_error(e)) end
  done_info(self, t0, 226, data, nil, 0)
  return deliver(self, {}, data)
end
function M_:perform(opt)
  alive(self)
  if type(opt) == 'table' then local ok, e = self:setopt(opt) if not ok then return nil, e end end
  self._info = nil
  local u, no, why = split_url(self) if not u then return fail(self, no, why, true) end
  if u.scheme == 'http' or u.scheme == 'https' then return http(self, u) end
  if u.scheme == 'ftp' then return ftp(self, u) end
  return fail(self, 1, u.scheme, true)
end
local GIVES = {'RESPONSE_CODE', 'HTTP_CODE', 'TOTAL_TIME', 'TOTAL_TIME_T', 'SIZE_DOWNLOAD', 'SIZE_DOWNLOAD_T', 'SIZE_UPLOAD', 'SIZE_UPLOAD_T', 'SPEED_DOWNLOAD', 'SPEED_DOWNLOAD_T', 'SPEED_UPLOAD', 'SPEED_UPLOAD_T',
  'CONTENT_TYPE', 'EFFECTIVE_URL', 'CONTENT_LENGTH_DOWNLOAD', 'CONTENT_LENGTH_DOWNLOAD_T'}
local CAN = {} for _, n in ipairs(GIVES) do CAN[n] = true end
local function info(self, name)
  if not CAN[name] then return fail(self, 48, 'INFO_' .. name .. ': iOS không cho biết, chưa hỗ trợ trong XtouchPR') end
  local v = self._info and self._info[name]
  if name == 'EFFECTIVE_URL' then return self._info and self.URL or '' end                             -- where redirects led is not known
  if v == nil then if name == 'CONTENT_TYPE' then return nil end return (name:find('_T$') or name:find('CODE$')) and 0 or 0.0 end      -- before perform
  return v
end
function M_:getinfo(id) local name = INFONAME[math.tointeger(id) or bad(2, 'number expected')] if not name then return fail(alive(self), 48, tostring(id)) end return info(alive(self), name) end
for name in pairs(INFO) do M_['getinfo_' .. name:lower()] = function(self) return info(alive(self), name) end end
for _, n in ipairs {'pause', 'upkeep', 'mime'} do M_[n] = function() error('lcurl easy:' .. n .. ': chưa hỗ trợ trong XtouchPR', 2) end end
Easy.__index = M_
Easy.__gc = nil
Easy.__tostring = function(e) return ('LcURL Easy (%p)'):format(e) end

-- ---------- multi ----------
-- The handles are run one after the other, one for each perform(): loops written for libcurl ("until perform() is 0, then info_read()") give the same results, only not at the same time.
local Multi = {__name = 'LcURL Multi'} Multi.__index = Multi
local function open(m) if getmetatable(m) ~= Multi then bad(1, 'LcURL Multi expected', 3) end if m._closed then error('LcURL Multi: closed', 3) end return m end
local function drop(list, e) for i = #list, 1, -1 do if list[i] == e or type(list[i]) == 'table' and list[i].easy == e then table.remove(list, i) end end end
function Multi:add_handle(e) open(self) alive(e) drop(self._todo, e) self._todo[#self._todo + 1] = e return self end
function Multi:remove_handle(e) open(self) drop(self._todo, e) drop(self._done, e) return self end
function Multi:perform()
  open(self) local e = table.remove(self._todo, 1)
  if e then
    local r = table.pack(pcall(M_.perform, e)) if not r[1] and getmetatable(r[2]) ~= Err then error(r[2], 0) end
    local ok = r[1] and r[2] and true or nil self._done[#self._done + 1] = {easy = e, ok = ok, err = not ok and (r[1] and r[3] or r[2]) or nil}
  end
  return #self._todo + 0.0
end
function Multi:info_read(remove) open(self) local d = table.remove(self._done, 1) if not d then return 0.0 end if remove then self:remove_handle(d.easy) end return d.easy, d.ok, d.err end
function Multi:wait() open(self) return 0.0 end
function Multi:timeout() open(self) return #self._todo > 0 and 0.0 or -1.0 end
function Multi:setdata(v) self.data = v return self end
function Multi:getdata() return self.data end
function Multi:setopt() return open(self) end                          -- limits of connections: nothing to do here
for _, n in ipairs {'chunk_length_penalty_size', 'content_length_penalty_size', 'max_concurrent_streams', 'max_host_connections', 'max_pipeline_length', 'max_total_connections', 'maxconnects', 'pipelining', 'pipelining_server_bl', 'pipelining_site_bl'} do Multi['setopt_' .. n] = Multi.setopt end
for _, n in ipairs {'socket_action', 'setopt_socketfunction', 'setopt_timerfunction'} do Multi[n] = function() error('lcurl multi:' .. n .. ': chưa hỗ trợ trong XtouchPR', 2) end end
function Multi:close() self._todo, self._done, self._closed = {}, {}, true end
Multi.__tostring = function(m) return ('LcURL Multi (%p)'):format(m) end
function Multi:iperform()                                              -- for data, kind, easy in m:iperform(): "response" (status), "header" (line), "data" (piece), "done" (status) or "error" (object)
  local q, at = {}, 1 open(self)
  local function put(v, kind, e) q[#q + 1] = {v, kind, e} end
  for _, e in ipairs(self._todo) do
    e:setopt_writefunction(function(s) put(s, 'data', e) return true end)
    e:setopt_headerfunction(function(s) local code = s:match('^HTTP/%S+ (%d+)') if code then put(math.tointeger(tonumber(code)), 'response', e) end put(s, 'header', e) return true end)
  end
  return function()
    while not q[at] do
      if #self._todo == 0 then return nil end self:perform()
      local d = table.remove(self._done) if d.ok then put(d.easy:getinfo_response_code(), 'done', d.easy) else put(d.err, 'error', d.easy) end
    end
    local v = q[at] q[at] = nil at = at + 1 return v[1], v[2], v[3]
  end
end

-- ---------- module ----------
-- The other constants of curl.h that the original's module has. The options they belong to are refused by name when this module cannot do them.
local MORE = [[
ALTSVC_H1=8 ALTSVC_H2=16 ALTSVC_H3=32 ALTSVC_READONLYFILE=4 AUTH_GSSAPI=4 AUTH_ONLY=2147483648 CSELECT_ERR=4 CSELECT_IN=1 CSELECT_OUT=2 E_FORM_DISABLED=7
E_FORM_ILLEGAL_ARRAY=6 E_FORM_INCOMPLETE=5 E_FORM_MEMORY=1 E_FORM_NULL=3 E_FORM_OK=0 E_FORM_OPTION_TWICE=2 E_FORM_UNKNOWN_OPTION=4 E_MULTI_ADDED_ALREADY=7
E_MULTI_BAD_EASY_HANDLE=2 E_MULTI_BAD_HANDLE=1 E_MULTI_BAD_SOCKET=5 E_MULTI_CALL_MULTI_PERFORM=-1 E_MULTI_INTERNAL_ERROR=4 E_MULTI_OK=0 E_MULTI_OUT_OF_MEMORY=3
E_MULTI_RECURSIVE_API_CALL=8 E_MULTI_UNKNOWN_OPTION=6 E_OBSOLETE20=20 E_OBSOLETE24=24 E_OBSOLETE29=29 E_OBSOLETE32=32 E_OBSOLETE40=40 E_OBSOLETE44=44 E_OBSOLETE46=46
E_OBSOLETE50=50 E_OBSOLETE51=51 E_OBSOLETE57=57 E_SHARE_BAD_OPTION=1 E_SHARE_INVALID=3 E_SHARE_IN_USE=2 E_SHARE_NOMEM=4 E_SHARE_NOT_BUILT_IN=5 E_SHARE_OK=0
E_URL_BAD_HANDLE=1 E_URL_BAD_PARTPOINTER=2 E_URL_BAD_PORT_NUMBER=4 E_URL_MALFORMED_INPUT=3 E_URL_NO_FRAGMENT=17 E_URL_NO_HOST=14 E_URL_NO_OPTIONS=13 E_URL_NO_PASSWORD=12
E_URL_NO_PORT=15 E_URL_NO_QUERY=16 E_URL_NO_SCHEME=10 E_URL_NO_USER=11 E_URL_OK=0 E_URL_OUT_OF_MEMORY=7 E_URL_UNKNOWN_PART=9 E_URL_UNSUPPORTED_SCHEME=5 E_URL_URLDECODE=6
E_URL_USER_NOT_ALLOWED=8 FILETYPE_DEVICE_BLOCK=3 FILETYPE_DEVICE_CHAR=4 FILETYPE_DIRECTORY=1 FILETYPE_DOOR=7 FILETYPE_FILE=0 FILETYPE_NAMEDPIPE=5 FILETYPE_SOCKET=6
FILETYPE_SYMLINK=2 FILETYPE_UNKNOWN=8 FTPAUTH_DEFAULT=0 FTPAUTH_SSL=1 FTPAUTH_TLS=2 FTPMETHOD_DEFAULT=0 FTPMETHOD_MULTICWD=1 FTPMETHOD_NOCWD=2 FTPMETHOD_SINGLECWD=3
FTPSSL_CCC_ACTIVE=2 FTPSSL_CCC_NONE=0 FTPSSL_CCC_PASSIVE=1 FTP_CREATE_DIR=1 FTP_CREATE_DIR_LAST=3 FTP_CREATE_DIR_NONE=0 FTP_CREATE_DIR_RETRY=2 GSSAPI_DELEGATION_FLAG=2
GSSAPI_DELEGATION_NONE=0 GSSAPI_DELEGATION_POLICY_FLAG=1 HEADER_SEPARATE=1 HEADER_UNIFIED=0 HTTP_VERSION_1_0=1 HTTP_VERSION_1_1=2 HTTP_VERSION_2=3 HTTP_VERSION_2TLS=4
HTTP_VERSION_2_0=3 HTTP_VERSION_2_PRIOR_KNOWLEDGE=5 HTTP_VERSION_3=30 HTTP_VERSION_NONE=0 INFO_DATA_IN=3 INFO_DATA_OUT=4 INFO_HEADER_IN=1 INFO_HEADER_OUT=2
INFO_SSL_DATA_IN=5 INFO_SSL_DATA_OUT=6 INFO_TEXT=0 IPRESOLVE_V4=1 IPRESOLVE_V6=2 IPRESOLVE_WHATEVER=0 KHMATCH_MISMATCH=1 KHMATCH_MISSING=2 KHMATCH_OK=0 KHSTAT_DEFER=3
KHSTAT_FINE=1 KHSTAT_FINE_ADD_TO_FILE=0 KHSTAT_FINE_REPLACE=4 KHSTAT_REJECT=2 KHTYPE_DSS=3 KHTYPE_ECDSA=4 KHTYPE_ED25519=5 KHTYPE_RSA=2 KHTYPE_RSA1=1 LOCK_DATA_CONNECT=5
LOCK_DATA_COOKIE=2 LOCK_DATA_DNS=3 LOCK_DATA_SSL_SESSION=4 OPT_MULTI_CHUNK_LENGTH_PENALTY_SIZE=30010 OPT_MULTI_CONTENT_LENGTH_PENALTY_SIZE=30009 OPT_MULTI_MAXCONNECTS=6
OPT_MULTI_MAX_CONCURRENT_STREAMS=16 OPT_MULTI_MAX_HOST_CONNECTIONS=7 OPT_MULTI_MAX_PIPELINE_LENGTH=8 OPT_MULTI_MAX_TOTAL_CONNECTIONS=13 OPT_MULTI_PIPELINING=3
OPT_MULTI_PIPELINING_SERVER_BL=10012 OPT_MULTI_PIPELINING_SITE_BL=10011 OPT_MULTI_SOCKETFUNCTION=20001 OPT_MULTI_TIMERFUNCTION=20004 OPT_SHARE_SHARE=1 OPT_SHARE_UNSHARE=2
OT_BLOB=7 OT_CBPTR=6 OT_FLAG_ALIAS=1 OT_FUNCTION=8 OT_LONG=0 OT_OBJECT=3 OT_OFF_T=2 OT_SLIST=5 OT_STRING=4 OT_VALUES=1 POLL_IN=1 POLL_INOUT=3 POLL_NONE=0 POLL_OUT=2
POLL_REMOVE=4 PROGRESSFUNC_CONTINUE=268435457 PROTO_DICT=512 PROTO_FILE=1024 PROTO_GOPHER=33554432 PROTO_IMAP=4096 PROTO_IMAPS=8192 PROTO_LDAP=128 PROTO_LDAPS=256
PROTO_MQTT=268435456 PROTO_POP3=16384 PROTO_POP3S=32768 PROTO_RTMP=524288 PROTO_RTMPE=2097152 PROTO_RTMPS=8388608 PROTO_RTMPT=1048576 PROTO_RTMPTE=4194304
PROTO_RTMPTS=16777216 PROTO_RTSP=262144 PROTO_SCP=16 PROTO_SFTP=32 PROTO_SMB=67108864 PROTO_SMBS=134217728 PROTO_SMTP=65536 PROTO_SMTPS=131072 PROTO_TELNET=64
PROTO_TFTP=2048 PROXY_HTTP=0 PROXY_HTTPS=2 PROXY_HTTP_1_0=1 PROXY_SOCKS4=4 PROXY_SOCKS4A=6 PROXY_SOCKS5=5 PROXY_SOCKS5_HOSTNAME=7 PX_BAD_ADDRESS_TYPE=1 PX_BAD_VERSION=2
PX_CLOSED=3 PX_GSSAPI=4 PX_GSSAPI_PERMSG=5 PX_GSSAPI_PROTECTION=6 PX_IDENTD=7 PX_IDENTD_DIFFER=8 PX_LONG_HOSTNAME=9 PX_LONG_PASSWD=10 PX_LONG_USER=11 PX_NO_AUTH=12
PX_OK=0 PX_RECV_ADDRESS=13 PX_RECV_AUTH=14 PX_RECV_CONNECT=15 PX_RECV_REQACK=16 PX_REPLY_ADDRESS_TYPE_NOT_SUPPORTED=17 PX_REPLY_COMMAND_NOT_SUPPORTED=18
PX_REPLY_CONNECTION_REFUSED=19 PX_REPLY_GENERAL_SERVER_FAILURE=20 PX_REPLY_HOST_UNREACHABLE=21 PX_REPLY_NETWORK_UNREACHABLE=22 PX_REPLY_NOT_ALLOWED=23
PX_REPLY_TTL_EXPIRED=24 PX_REPLY_UNASSIGNED=25 PX_REQUEST_FAILED=26 PX_RESOLVE_HOST=27 PX_SEND_AUTH=28 PX_SEND_CONNECT=29 PX_SEND_REQUEST=30 PX_UNKNOWN_FAIL=31
PX_UNKNOWN_MODE=32 PX_USER_REJECTED=33 RTSPREQ_ANNOUNCE=3 RTSPREQ_DESCRIBE=2 RTSPREQ_GET_PARAMETER=8 RTSPREQ_OPTIONS=1 RTSPREQ_PAUSE=6 RTSPREQ_PLAY=5 RTSPREQ_RECEIVE=11
RTSPREQ_RECORD=10 RTSPREQ_SETUP=4 RTSPREQ_SET_PARAMETER=9 RTSPREQ_TEARDOWN=7 SOCKET_TIMEOUT=-1 SSH_AUTH_AGENT=16 SSH_AUTH_ANY=-1 SSH_AUTH_DEFAULT=-1 SSH_AUTH_GSSAPI=32
SSH_AUTH_HOST=4 SSH_AUTH_KEYBOARD=8 SSH_AUTH_NONE=0 SSH_AUTH_PASSWORD=2 SSH_AUTH_PUBLICKEY=1 SSLOPT_ALLOW_BEAST=1 SSLOPT_NATIVE_CA=16 SSLOPT_NO_PARTIALCHAIN=4
SSLOPT_NO_REVOKE=2 SSLOPT_REVOKE_BEST_EFFORT=8 SSLVERSION_DEFAULT=0 SSLVERSION_MAX_DEFAULT=65536 SSLVERSION_MAX_NONE=0 SSLVERSION_MAX_TLSv1_0=262144
SSLVERSION_MAX_TLSv1_1=327680 SSLVERSION_MAX_TLSv1_2=393216 SSLVERSION_MAX_TLSv1_3=458752 SSLVERSION_SSLv2=2 SSLVERSION_SSLv3=3 SSLVERSION_TLSv1=1 SSLVERSION_TLSv1_0=4
SSLVERSION_TLSv1_1=5 SSLVERSION_TLSv1_2=6 SSLVERSION_TLSv1_3=7 TLSAUTH_SRP=1 UPART_FRAGMENT=9 UPART_HOST=5 UPART_OPTIONS=4 UPART_PASSWORD=3 UPART_PATH=7 UPART_PORT=6
UPART_QUERY=8 UPART_SCHEME=1 UPART_URL=0 UPART_USER=2 UPART_ZONEID=10 USESSL_ALL=3 USESSL_CONTROL=2 USESSL_NONE=0 USESSL_TRY=1 U_APPENDQUERY=256 U_DEFAULT_PORT=1
U_DEFAULT_SCHEME=4 U_DISALLOW_USER=32 U_GUESS_SCHEME=512 U_NON_SUPPORT_SCHEME=8 U_NO_AUTHORITY=1024 U_NO_DEFAULT_PORT=2 U_PATH_AS_IS=16 U_URLDECODE=64 U_URLENCODE=128]]
local function module(safe)
  local M = {null = null, _NAME = 'Lua-cURL', _VERSION = '0.3.13-XtouchPR', _LICENSE = 'tự viết, giao diện theo Lua-cURLv3'}
  for k, v in pairs(OPT) do M['OPT_' .. k] = v end
  for k, v in pairs(INFO) do M['INFO_' .. k] = v end
  for k, v in pairs(E) do M['E_' .. k] = v end
  for k, v in MORE:gmatch('(%S+)=(%-?%d+)') do if M[k] == nil then M[k] = math.tointeger(tonumber(v)) end end
  for k, v in pairs(CAT) do if k ~= 'URL' then M['ERROR_' .. k] = v end end
  for k, v in FLAGS:gmatch('(%S+)=(%-?%d+)') do M[k] = math.tointeger(tonumber(v)) end
  for k, v in pairs(M) do if type(v) == 'number' then M[k] = v + 0.0 end end                              -- floats in the original
  function M.easy(opt)
    local e = setmetatable({_safe = safe}, Easy)
    if type(opt) == 'table' then local ok, why = e:setopt(opt) if not ok then return nil, why end end
    return e
  end
  function M.form(desc) local f = setmetatable({}, Form) return type(desc) == 'table' and f:add(desc) or f end
  function M.error(cat, no)
    no = math.tointeger(no) or bad(2, 'number expected')
    for _, c in pairs(CAT) do if c == cat then return new_error(cat, no) end end
    bad(1, 'invalid option \'' .. tostring(cat) .. '\'')
  end
  function M.version() return 'XtouchPR-subset (URLSession, không có libcurl)' end
  function M.version_info(what)                                        -- số phiên bản 0: không phải libcurl
    local t = {version = '0.0.0', version_num = 0, host = 'iOS', ssl_version = 'Secure Transport / Network.framework', libz_version = '', protocols = {HTTP = true, HTTPS = true, FTP = true}, features = {SSL = true, LIBZ = true, IPV6 = true}}
    if what == nil then return t end return t[what]
  end
  function M.multi() return setmetatable({_todo = {}, _done = {}}, Multi) end
  M.easy_init, M.multi_init, M.share_init, M._COPYRIGHT = M.easy, M.multi, function() return M.share() end, 'XtouchPR'                          -- names of Lua-cURL 2
  for _, n in ipairs {'share', 'url', 'init', 'ieasy_options', 'easy_option_by_id', 'easy_option_by_name'} do M[n] = function() error('lcurl.' .. n .. ': chưa hỗ trợ trong XtouchPR', 2) end end
  return M
end
-- lcurl, curl, cURL: ném đối tượng lỗi; lcurl.safe, curl.safe, cURL.safe: trả nil, lỗi. Bốn tên cùng một tệp.
local made = {}
function X.lcurl(name) local safe = name:find('%.safe$') ~= nil made[safe] = made[safe] or module(safe) return made[safe] end
return X.lcurl(NAME)

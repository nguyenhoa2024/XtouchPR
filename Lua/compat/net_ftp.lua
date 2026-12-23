-- ftp.list / size / rmf, and the original's (libcurl) wording for the failures scripts look at. Loaded at the first use; returns the functions.
local P, get, put, cmd_ = ...
local error = P.error                                                    -- names functions as the calling line does (Lua/handbook/handbook.lua)
local un = string.decode_uri_component
local TEXT = {
  ['ftp: không kết nối được server'] = "Couldn't connect to server", ['ftp: không phân giải được host'] = "Couldn't resolve host name", ['ftp: đăng nhập thất bại'] = 'Login denied',
  ['ftp.cmd: không vào được thư mục trong URL'] = 'Access denied to remote resource', ['ftp: máy chủ từ chối truyền tệp'] = 'missing',
}
local function missing(url) return ('No such file `%s`.'):format(url) end
local function text(e, url) local t = TEXT[e] if t == 'missing' then return missing(url) end return t or e end
-- One command session. `cmd` starting with \1: control channel only.
local function run(url, timeout, folder, cmd)
  local auth, path = url:match('^[Ff][Tt][Pp]://([^/]*)(.*)$') if not auth then return nil, 'Unsupported protocol' end
  local cred, hostport = auth:match('^(.*)@([^@]*)$') hostport = hostport or auth
  local user, pass if cred then user, pass = cred:match('^([^:]*):?(.*)$') end
  local host, port = hostport:match('^(.-):(%d+)$') host = host or hostport
  local seconds = timeout == nil and 10 or tonumber(timeout) if not seconds or not (seconds > 0 and seconds <= 3600) then seconds = 10 end
  path = un((path:gsub('^/', ''))) if host == '' or path:find('[\r\n%z]') then return nil, 'URL using bad/illegal format or missing URL' end
  if folder and path ~= '' and path:sub(-1) ~= '/' then path = path .. '/' end
  local job <close>, e = P.ftp_start(host, tonumber(port) or 21, user and un(user), pass and un(pass), folder and path or '', cmd and '\1' .. cmd .. ' ' .. path or '', math.ceil(seconds * 1000), nil)
  if not job then return nil, e end
  while not job:done() do sys.msleep(4) end
  local r, why = P.ftp_result(job) if not r then return nil, text(why, url) end return r
end
local function url_of(v, name) if type(v) == 'number' then v = tostring(v) end if type(v) ~= 'string' then error(("bad argument #1 to '%s' (string expected, got %s)"):format(name, v == nil and 'no value' or type(v)), 3) end return v end
local M = {}
function M.list(url, timeout) return run(url_of(url, 'list'), timeout, true) end
function M.size(url, timeout)
  url = url_of(url, 'size') local r, e = run(url, timeout, false, 'SIZE') if not r then return nil, e end
  local n = r:match('^213 +(%d+)') if not n or url:sub(-1) == '/' then return nil, missing(url) end return math.tointeger(tonumber(n))
end
-- As in the original: the size is asked first, which fails for a folder, so only a single file is ever deleted.
function M.rmf(url, timeout)
  url = url_of(url, 'rmf') local n, e = M.size(url, timeout) if not n then return false, e end
  local r, why = run(url, timeout, false, 'DELE') if not r then return false, why end
  if not r:match('^2') then return false, 'Quote command returned error' end return true
end
function M.download(...) local r = table.pack(get(...)) if not r[1] then r[2] = text(r[2], (...)) end return table.unpack(r, 1, r.n) end
function M.upload(...) local r = table.pack(put(...)) if not r[1] then r[2] = text(r[2], (select(2, ...))) end return table.unpack(r, 1, r.n) end
function M.cmd(...) local r = table.pack(cmd_(...)) if not r[1] then r[2] = text(r[2], (...)) end return table.unpack(r, 1, r.n) end
return M

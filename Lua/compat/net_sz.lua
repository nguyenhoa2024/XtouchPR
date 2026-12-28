-- require 'sz': re-exports what the engine already has (mapping taken from the original by comparing function identities, 2026-12-23). Built when it is required.
-- sz.http, sz.i82.http and sz.ftp are functions of their own on LuaSocket, as 1.3.8-20261225 showed on 28 Dec 2026 (tests/compat_net/observed_refstd_net.lua).
local SYSTEM = [[MGCopyAnswer alert available_memory cfversion chmod chown clear_dir ctlbyname dismiss_alerts dlopen free_disk_space getegid geteuid getgid getpgid getpid getppid getuid halt hide_keyboard
 input_box input_text kill killall killall_except_self language lchmod lchmod_r lchown lchown_r lchownmod_r log memory_info mgcopyanswer mkdir_p mode_to_permstr msleep mtime net_time nohup permstr_to_mode port
 realpath reboot remove_all_xattrs rm_rf rnd set_language set_locale setegid seteuid setgid setpgid setuid signal sleep task task0 time time_of_day toast version xtversion zeversion]]
local function same_as(sock)                                                                        -- szocket.*: the same modules under a second name
  for _, k in ipairs { '', '.core', '.url', '.headers', '.tp', '.http', '.smtp', '.ftp', '.unix', '.serial' } do
    if package.loaded['szocket' .. k] == nil then package.preload['szocket' .. k] = package.preload['szocket' .. k] or function() return require(sock .. k) end end
  end
end
-- http: get(url), post(url, body) -> the body of an answer 200, else nil.  i82: get(url, seconds, headers), post(url, seconds, headers, body) -> status, headers (a table, names in lower case), body.
local function request(method, url, seconds, headers, body)
  local http, ltn12 = require 'socket.http', require 'ltn12' local out, h = {}, { ['User-Agent'] = 'sz.so', ['Content-Type'] = 'application/x-www-form-urlencoded' }
  for k, v in pairs(type(headers) == 'table' and headers or {}) do for old in pairs(h) do if old:lower() == tostring(k):lower() then h[old] = nil end end h[k] = v end
  if body ~= nil then body = tostring(body) h['Content-Length'] = #body end
  local req = { url = url, method = method, headers = h, source = body and ltn12.source.string(body) or nil, sink = ltn12.sink.table(out) }
  local before = http.TIMEOUT seconds = tonumber(seconds) if seconds then http.TIMEOUT = seconds end
  local ok, r, status, got = pcall(function() return http.request(req) end)
  http.TIMEOUT = before if not ok then error(r, 0) end if not r then return -1, {}, '', status end return status, got, table.concat(out)
end
local function only(status, _, body) if status == 200 then return body end return nil end
local HTTP = { get = function(url) return (only(request('GET', url))) end, post = function(url, body) return (only(request('POST', url, nil, nil, body == nil and '' or body))) end }
local I82 = { get = function(url, seconds, headers) return request('GET', url, seconds, headers) end, post = function(url, seconds, headers, body) return request('POST', url, seconds, headers, body == nil and '' or body) end }
-- download(url, file) -> true | nil, reason.  upload(file, url of a folder) -> bytes sent | nil, reason: the file keeps its name.
local function remote(url)
  local codec = require 'socket.url'
  local u, why = codec.parse(url)
  if not u or not u.host then return nil, why or 'missing hostname' end
  if u.user then u.user = codec.unescape(u.user) end
  if u.password then u.password = codec.unescape(u.password) end
  return u
end
local function download(url, path)
  assert(url) assert(path)
  local u, why = remote(url)
  if not u then return nil, why end
  -- The file is touched only when all of the data is here. LuaSocket decodes the path once.
  local out = {} u.sink = require 'ltn12'.sink.table(out)
  local ok, e = require 'socket.ftp'.get(u) if not ok then return nil, e end
  local f <close>, err = io.open(path, 'wb') if not f then return nil, err end
  ok, e = f:write(table.concat(out)) if not ok then return nil, e end
  ok, e = f:close() if not ok then return nil, e end
  return true
end
local function upload(path, url)
  assert(path) assert(url)
  local f <close>, err = io.open(path, 'rb')
  if not f then return nil, err end
  local u, why = remote(url)
  if not u then return nil, why end
  local folder = u.path or '/'
  if folder:sub(-1) ~= '/' and not folder:match('%%2[fF]$') then folder = folder .. '/' end
  u.path = folder .. require('socket.url').escape(path:match('[^/]*$'))
  u.source = require 'ltn12'.source.file(f)
  local sent, e = require 'socket.ftp'.put(u)
  if not sent then return nil, e end
  return sent + 0.0
end
return function()
  same_as('socket')
  local system = {} for k in SYSTEM:gmatch('%S+') do system[k] = sys[k] end
  for k, v in pairs(sys) do if system[k] == nil then system[k] = v end end      -- every name of sys, as in the original (1.3.8-20261225: 81 names of sys, the same functions)
  system.osversion, system.localwifiaddr, system.xtversion = sys.version, device.ifaddrs, sys.zeversion or sys.xtversion
  if sys.mgcopyanswer then system.btmac = function() return sys.mgcopyanswer('BluetoothAddress') end end
  local sz = {
    _VERSION = '1.5.6', _AUTHOR = 'havonz', _DESCRIPTION = 'szlib for XXTouch', system = system, json = json, cjson = require 'cjson', cjson_safe = require 'cjson.safe', null = json.null, plist = plist,
    http = HTTP, i82 = { http = I82 }, pos = rawget(_G, 'pos'), color = rawget(_G, 'color'),
    ftp = { _VERSION = '1.1', _AUTHOR = '苏泽', download = download, upload = upload, cmd = function(...) return ftp.cmd(...) end, try_connect = function(url, timeout) local r, e = ftp.list(url, timeout) if r then return true end return false, e end },
  }
  local ok, db = pcall(require, 'sqlite3') if ok then sz.sqlite3 = db end return sz
end

-- require 'sz': re-exports what the engine already has (mapping taken from the original by comparing function identities, 2026-12-23). Built when it is required.
-- Not compared with the original (no public documentation): the results of sz.http.*, sz.i82.http.* and sz.ftp.*; they are those of http.* and ftp.*.
local SYSTEM = [[MGCopyAnswer alert available_memory cfversion chmod chown clear_dir ctlbyname dismiss_alerts dlopen free_disk_space getegid geteuid getgid getpgid getpid getppid getuid halt hide_keyboard
 input_box input_text kill killall killall_except_self language lchmod lchmod_r lchown lchown_r lchownmod_r log memory_info mgcopyanswer mkdir_p mode_to_permstr msleep mtime net_time nohup permstr_to_mode port
 realpath reboot remove_all_xattrs rm_rf rnd set_language set_locale setegid seteuid setgid setpgid setuid signal sleep task task0 time time_of_day toast version xtversion zeversion]]
local function same_as(sock)                                                                        -- szocket.*: the same modules under a second name
  for _, k in ipairs { '', '.core', '.url', '.headers', '.tp', '.http', '.smtp', '.ftp', '.unix', '.serial' } do
    if package.loaded['szocket' .. k] == nil then package.preload['szocket' .. k] = package.preload['szocket' .. k] or function() return require(sock .. k) end end
  end
end
return function()
  same_as('socket')
  local system = {} for k in SYSTEM:gmatch('%S+') do system[k] = sys[k] end
  for k, v in pairs(sys) do if system[k] == nil then system[k] = v end end      -- every name of sys, as in the original (1.3.8-20261225: 81 names of sys, the same functions)
  system.osversion, system.localwifiaddr, system.xtversion = sys.version, device.ifaddrs, sys.zeversion or sys.xtversion
  if sys.mgcopyanswer then system.btmac = function() return sys.mgcopyanswer('BluetoothAddress') end end
  local sz = {
    _VERSION = '1.5.6', _AUTHOR = 'havonz', _DESCRIPTION = 'szlib for XXTouch', system = system, json = json, cjson = require 'cjson', cjson_safe = require 'cjson.safe', null = json.null, plist = plist,
    http = { get = http.get, post = http.post }, i82 = { http = { get = http.get, post = http.post } }, pos = rawget(_G, 'pos'), color = rawget(_G, 'color'),
    ftp = { _VERSION = '1.1', _AUTHOR = '苏泽', download = ftp.download, upload = ftp.upload, cmd = ftp.cmd, try_connect = function(url, timeout) local r, e = ftp.list(url, timeout) if r then return true end return false, e end },
  }
  local ok, db = pcall(require, 'sqlite3') if ok then sz.sqlite3 = db end return sz
end

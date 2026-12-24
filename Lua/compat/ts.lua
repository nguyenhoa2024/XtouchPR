-- TouchSprite style global names, pos, color. See compat.h.
-- Start-up only makes one small forwarder per name; the functions are in ts_body.lua, compiled at the first call of any of them.
local P, N = ...

local M, I = {}
for k in ('screen touch app device sys file key image json clear utils clipboard ftp io os table utf8 debug matrix_dict gps vpnconf plist accelerometer httpGet'):gmatch('%S+') do M[k] = _G[k] end      -- a script may use these names for its own globals
local pos, methods
local globals = {}                                                        -- once the functions are there they take the place of their forwarders, so that errors can name them
local function load_body() I = N.body()(P, N, M, pos) for name, f in next, globals do if rawget(_G, name) == f and I[name] then _G[name] = I[name] end end return I end
local function forward(name) return function(...) if not I then load_body() end N.first = name return I[name](...) end end

pos, methods = N.objects(color, forward 'pixel', forward 'pixels')
for name in ('click dbclick double_click touch_move_to touchMoveTo'):gmatch('%S+') do pos[name] = N.direct(forward('pos.' .. name)) methods[name] = pos[name] end
for name in ('isUI isNotUI gmatchUI cmpMultiPosColor'):gmatch('%S+') do pos[name] = forward('pos.' .. name) end
_G.pos = pos
for name, real in next, { tap = 'tap', touchDown = 'old_down', touchMove = 'old_move', touchUp = 'old_up' } do if rawget(_G, name) == nil then _G[name] = M.touch[real] end end
for name in ([[
addContactToAB addDmOcrDict addDmOcrDictEx addTSOcrDict addTSOcrDictEx appBundlePath appDataPath appIsRunning appKill appRun appRunning batteryStatus bypass_jetsam catchTouchPoint changeSpeed
checkScriptAuth checkTable clearAllPhotos clearCookies clearIDFAV clearKeyChain clearPasteboard clipText closeApp closeLog cloudOcrInit cloudOcrText cloudOcrTextEx connectToWifi copyText crc32File
deepCopyTable DelAllPhoto delFile deviceIsAuth deviceIsLock dialogInput dialogRet dmFindText dmOcrText doublePressHomeKey fakeGPS findColor findColorFuzzy findColorInRegion findColorInRegionFuzzy
findImage findImageFuzzy findImageInRegion findImageInRegionFuzzy findMultiColorInRegionFuzzy findMultiColorInRegionFuzzyByTable findMultiColorInRegionFuzzyExt frontAppBid ftpFileSize ftpGet ftpPut
getAppName getBacklightLevel getColor getColorRGB getDeviceID getDeviceOrient getDeviceType getInstalledApps getMemoryInfo getNetIP getNetTime getOSType getOSVer getProccess getProcess getRndNum
getScreenColorBits getScreenResolution getScreenSize getStrNum getTSVer getUserApp getVersion getVPNStatus imageOperMerge init initLog inputStr inputText intToRgb ipaInstall ipaUninstall isColor isDay
isFileExist isFrontApp jsonDecode jsonEncode keepScreen localOcrText lockDevice log logDebug lua_exit lua_restart luaExit luaExitIfCall md5File md5String memoryRead memorySearch memoryWrite moveTo
moveTowards moveZoomIn moveZoomOut mSleep mTime multiColor multiColTap notifyMessage notifyVibrate notifyVoice NSLog ocrText openURL playAudio plistRead plistWrite pressHomeKey randomTap readFile
readFileString readPasteboard removeAllContactsFromAB resetIDLETimer rgbToInt rotateScreen runApp saveImageToAlbum saveVideoToAlbum setAirplaneMode setAutoLockTime setBacklightLevel setBTEnable
setCellularDataEnable setDeviceOrient setRotationLockEnable setScreenResolution setScreenScale setVolumeLevel setVPNEnable setWifiEnable sha1File sha256File sha512File shakeDevice showFloatButton
snapAndSave snapshot snapshotRegion snapshotScreen strSplit sysLog toast tsFindText tsOcrText unlockDevice userPath vibrator whoAmI wLog writeFile writeFileString
writePasteboard XXTHomeDirectory
]]):gmatch('%S+') do if rawget(_G, name) == nil then globals[name] = forward(name) _G[name] = globals[name] end end
md5String = string.md5                                                    -- one function in the original
-- The original's tables are loaded modules as well: `local touch = require 'touch'` stands at the top of many scripts.
for _, name in ipairs { 'accelerometer', 'app', 'clear', 'device', 'ftp', 'gps', 'http', 'key', 'pasteboard', 'sys', 'thread', 'touch', 'utils', 'webview' } do local t = rawget(_G, name) if type(t) == 'table' and package.loaded[name] == nil then package.loaded[name] = t end end

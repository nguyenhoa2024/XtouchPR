-- alerthelper: the patterns work; the rules need something that presses the buttons of system alerts, which this app does not have.
local M = { _VERSION = '0.8.4' }
local function plain(s) if type(s) == 'number' then s = tostring(s) end if type(s) ~= 'string' then error(("bad argument #1 (string expected, got %s)"):format(s == nil and 'no value' or type(s)), 3) end return (s:gsub('[%^%$%(%)%%%.%[%]%*%+%-%?]', '%%%0')) end
function M.plainPattern(s) return plain(s) end
function M.equalPattern(s) return '^' .. plain(s) .. '$' end
function M.getRules() return nil end
function M.clearRules() end
function M.setRules() return nil, 'alerthelper: XtouchPR không tự bấm nút của hộp thoại hệ thống' end
return M

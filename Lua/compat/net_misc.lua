-- alerthelper: the patterns work; the rules need something that presses the buttons of system alerts, which this app does not have.
local M = { _VERSION = '0.8.4' }
local function plain(str) return (str:gsub('[%^%$%(%)%%%.%[%]%*%+%-%?]', '%%%0')) end      -- only texts: a number is an error in the original (observed 2026-12-25)
function M.plainPattern(s) return plain(s) end
function M.equalPattern(s) return '^' .. plain(s) .. '$' end
function M.getRules() return nil end
function M.clearRules() end
function M.setRules() return nil, 'alerthelper: XtouchPR không tự bấm nút của hộp thoại hệ thống' end
return M

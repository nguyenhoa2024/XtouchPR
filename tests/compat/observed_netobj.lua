-- Network objects, app(...) and small modules of the original 1.3.8-20261225: the answers it gave on 2026-12-25 (iPhone 6s, iOS 15.8.5, not jailbroken),
-- app(...) is in tests/compat/system_appobj.lua (it needs the applications of tests/compat/system_host.h).
local function eq(a, b, what) if a ~= b or math.type(a) ~= math.type(b) then error(('%s: got %s, want %s'):format(what or '?', tostring(a), tostring(b)), 2) end end
local function err(want, f, ...) local ok, e = pcall(f, ...) if ok or e ~= want then error(('want error %q, got %s %s'):format(want, tostring(ok), tostring(e)), 2) end end
local function count(...) return select('#', ...) end


-- ---------- dialog: the default titles follow the interface language (the test host says "vi", as the phone did) ----------
do
  local D = require('xui_dialog') eq(rawequal(D, dialog), true) eq(sys.interface_language(), 'vi')
  eq(D.title, 'Cấu hình tập lệnh') eq(D.submit_title, 'Gửi') eq(D.close_title, 'X')
end

-- ---------- XXTEnv: true, and no new global ----------
do
  local before = {} for k in pairs(_G) do before[k] = true end eq(require('XXTEnv'), true) for k in pairs(_G) do eq(before[k], true, 'new global ' .. tostring(k)) end
  for _, k in ipairs { 'XXT_HOME_PATH', 'XXT_LOG_PATH', 'XXT_LUA_PATH', 'XXT_RES_PATH', 'XXT_SCRIPTS_PATH', 'XXT_SYSTEM_PATH', 'XXT_PKG_TYPE' } do eq(type(_G[k]), 'string', k) end
end
print('observed_netobj ok')

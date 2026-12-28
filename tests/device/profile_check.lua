-- profile.list and profile.fetch give dictionaries since the version after 0.49: older ones fail here. Run it in XtouchPR. Prints PASS/FAIL per check and writes them to log/profile_check.txt.
-- Reads only. Nothing private is printed: names, types and lengths, no values.
local target, bad, n = (XXT_LOG_PATH or file.currentdir()) .. '/profile_check.txt', 0, 0 local report = assert(io.open(target, 'w'))
local function line(s) print(s) report:write(s, '\n') report:flush() end
local function check(name, f) local ok, e = pcall(f) n = n + 1 if not ok then bad = bad + 1 end line((ok and 'PASS ' or 'FAIL ') .. name .. (ok and '' or ': ' .. tostring(e))) end
local function eq(a, b, w) if a ~= b then error((w or 'value') .. ': ' .. tostring(a) .. ', expected ' .. tostring(b), 2) end end

check('profile.list, profile.fetch', function()
  for _, p in ipairs(profile.list()) do eq(type(p), 'table', 'profile') eq(type(p.PayloadIdentifier), 'string', 'PayloadIdentifier') assert(p.InstallDate == nil or p.InstallDate:find('^Date<|:|>%d%d%d%d%-'), 'InstallDate') eq(profile.fetch(p.PayloadIdentifier).PayloadUUID, p.PayloadUUID, 'fetch') end
  eq(profile.fetch('none.such.profile'), nil)
end)
line(('%d checks, %d failed'):format(n, bad)) report:close()

-- Moc — self-test chạy trong tab "Tự động hóa" trên iPhone thật.
-- Ghi PASS/FAIL từng chức năng. Touch/Key chỉ "gửi" (hiệu lực thật cần quyền HID).
local pass, fail = 0, 0
local function ok(name, cond)
  if cond then pass = pass + 1 sys.log('PASS ' .. name)
  else fail = fail + 1 sys.log('FAIL ' .. name) end
end

-- Screen
local w, h = screen.snapshot()
ok('snapshot', type(w) == 'number' and w > 0 and h > 0)
local r, g, b = screen.color(0, 0)
ok('color', type(r) == 'number' and r >= 0 and r <= 255)
local fx = screen.find_color(r, g, b, 0)
ok('find_color', fx == nil or type(fx) == 'number')
ok('is_colors', screen.is_colors({ { 0, 0, r, g, b } }, 8) == true)
ok('ocr', type(screen.ocr()) == 'string')

-- Sys
local t0 = sys.tick(); sys.msleep(120); local dt = sys.tick() - t0
ok('tick/msleep', dt >= 100 and dt < 2000)

-- Touch/Key (gửi lệnh; cần quyền HID để có hiệu lực thực tế)
touch.tap(w // 2, h // 2)
sys.log('touch.tap đã gửi (cần quyền HID để thực sự chạm)')
key.press('VOLUME_DOWN')
sys.log('key.press đã gửi (cần quyền HID để thực sự bấm)')

sys.log('TOTAL ' .. pass .. ' PASS / ' .. fail .. ' FAIL')
sys.toast('Self-test: ' .. pass .. ' PASS / ' .. fail .. ' FAIL')

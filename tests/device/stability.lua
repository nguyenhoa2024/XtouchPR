-- Moc — kiểm thử độ ổn định (phát hiện rò rỉ/treo qua thời gian dài).
-- Đổi DURATION_MIN: 60 (1h), 360 (6h), 1440 (24h). Bấm "Dừng" để ngắt bất cứ lúc nào.
local DURATION_MIN = 60

local t0 = sys.tick()
local dur = DURATION_MIN * 60 * 1000
local w, h = screen.snapshot()
local n = 0
local nextbeat = t0
while sys.tick() - t0 < dur do
  n = n + 1
  screen.snapshot()                         -- kiểm rò rỉ buffer chụp theo thời gian
  local _ = screen.find_color(255, 255, 255, 20)
  touch.tap(w // 2, h // 2)
  sys.msleep(500)
  if sys.tick() >= nextbeat then
    sys.log('heartbeat n=' .. n .. ' t=' .. ((sys.tick() - t0) // 1000) .. 's')
    nextbeat = sys.tick() + 60000           -- nhịp mỗi 60s
  end
end
sys.log('Stability xong: ' .. n .. ' vòng / ' .. DURATION_MIN .. ' phút')
sys.toast('Stability done: ' .. n)

-- Smoothness of the script list: a finger scrolls it up and down while the script asks the main thread for an answer after every move. The time of the answer is how long the main
-- thread was busy; more than 16 ms costs a picture. Needs the tab "Script của tôi" on the screen, taps nothing (every touch moves at once), changes nothing. About 12 seconds.
-- Result: log and log/scroll_probe.txt.
local out = {}
local function say(s) sys.log(s) out[#out + 1] = s end
if app.bid() ~= app.front_bid() then app.run(app.bid()) sys.msleep(1500) end
local w, h = screen.size()
local function answer() local t = sys.mtime() app.is_front() return sys.mtime() - t end
local function report(name, all)
  if #all == 0 then return say(name .. ': nothing measured') end
  table.sort(all)
  local over, long = 0, 0
  for _, v in ipairs(all) do if v > 16 then over = over + 1 end if v > 50 then long = long + 1 end end
  say(('%s: %d answers, middle %d ms, 95%% %d ms, longest %d ms, over 16 ms: %d, over 50 ms: %d'):format(name, #all, all[(#all + 1) // 2], all[math.max(1, #all * 95 // 100)], all[#all], over, long))
end
local function rest(ms) local all, stop = {}, sys.mtime() + ms while sys.mtime() < stop do all[#all + 1] = answer() sys.msleep(8) end return all end
local function add(to, from) for _, v in ipairs(from) do to[#to + 1] = v end end
report('at rest', rest(1500))
local drag, glide = {}, {}
for round = 1, 6 do
  local up = round % 2 == 1
  local y, step = up and h * 0.80 or h * 0.35, (up and -1 or 1) * h * 0.018
  local finger = touch.on(w * 0.4, y)
  for _ = 1, 24 do y = y + step finger = finger:move(w * 0.4, y) or finger drag[#drag + 1] = answer() sys.msleep(8) end
  finger:off()
  add(glide, rest(900))
end
report('finger moves', drag) report('list glides', glide)
file.writes(XXT_HOME_PATH .. '/log/scroll_probe.txt', table.concat(out, '\n') .. '\n')

local BAD, turn = {}, 0 for line in io.lines(DIR .. 'gcbad.txt') do local name, x, y, w, h = line:match('(%S+) (%S+) (%S+) (%S+) (%S+)') BAD[#BAD + 1] = { readppm(DIR .. name .. '.ppm'), { x = tonumber(x), y = tonumber(y), width = tonumber(w), height = tonumber(h) }, line } end
local function refused() turn = turn + 1 local b = BAD[turn] if b then local ok, e = pcall(cv.imgproc.grab_cut, b[1], b[2], 1) if ok or e ~= "bad argument #2 to '?' (invalid rectangle)" then out('not refused: ' .. b[3] .. ' ' .. tostring(e)) end end return b end
for line in io.lines(DIR .. 'gc.txt') do local name, x, y, w, h, n = line:match('(%S+) (%S+) (%S+) (%S+) (%S+) (%S+)') local img = readppm(DIR .. name .. '.ppm')
  local mask refused()
  for pass = 0, 1 do
    local ok, m, bm, fm
    if pass == 0 then ok, m, bm, fm = pcall(cv.imgproc.grab_cut, img, { x = tonumber(x), y = tonumber(y), width = tonumber(w), height = tonumber(h) }, tonumber(n))
    else local mw, mh = mask:size() for i = 0, mw * mh - 1 do if i % 7 == 0 then mask:set(i // mw, i % mw, (i // 7) % 4) end end ok, m, bm, fm = pcall(cv.imgproc.grab_cut, img, mask, tonumber(n)) end
    if not ok then out(name .. ' error ' .. tostring(m)) break end
    mask = m local c, sum = { [0] = 0, 0, 0, 0 }, 0 local b = m:bytes() for i = 1, #b do local v = b:byte(i) c[v] = c[v] + 1 sum = (sum * 31 + v) % 1000000007 end
    out(('%s %d %d %d %d %d'):format(name, c[0], c[1], c[2], c[3], sum))
    for _, q in ipairs { bm, fm } do local t = {} for k = 0, 64 do t[#t + 1] = ('%.9g '):format(q:get(0, k)) end out(table.concat(t)) end
  end
end
while refused() do end

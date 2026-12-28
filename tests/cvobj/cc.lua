local last, cc
for line in io.lines(LIST .. 'cc.txt') do local cx, im = line:match('(%S+) (%S+)')
  if cx ~= last then if cc then cc:release() end cc = nil last = cx local e cc, e = cv.objdetect.cascade_classifier(cx) if not cc then out(cx .. ' noload') end end
  if cc then local img = readpgm(im) local r = cc:detect_multi_scale(img) table.sort(r, function(a, b) if a.y ~= b.y then return a.y < b.y end if a.x ~= b.x then return a.x < b.x end return a.width < b.width end)
    local t = {} for i, q in ipairs(r) do t[i] = (' %d,%d,%d,%d'):format(q.x, q.y, q.width, q.height) end
    out(('%s %s %d:'):format(cx:match('[^/]+$'), im:match('[^/]+$'), #r) .. table.concat(t)) end
end

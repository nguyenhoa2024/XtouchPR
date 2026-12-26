for i = 0, 59 do local name = DIR .. ('lsd%02d.pgm'):format(i) local m = readpgm(name) local ok, l = pcall(cv.imgproc.line_segment_detector, m)
  if not ok then out(name:match("[^/]+$") .. ' error') else out(name:match("[^/]+$") .. ' ' .. #l) for _, s in ipairs(l) do out(('%.9g %.9g %.9g %.9g'):format(s.x1, s.y1, s.x2, s.y2)) end end end

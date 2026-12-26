for line in io.lines(DIR .. 'ar.txt') do local name, dn = line:match('(%S+) (%S+)') local img = readpgm(DIR .. name .. '.pgm')
  local ok, found, rej = pcall(cv.aruco.detect_markers, img, dn)
  if not ok then out(name .. ' error ' .. tostring(found)) else
    out(('%s %s %d %d'):format(name, dn, #found, #rej))
    for _, m in ipairs(found) do local t = { 'id ' .. m.id } for q = 1, 4 do t[#t + 1] = ('%.9g,%.9g'):format(m.corners[q].x, m.corners[q].y) end out(table.concat(t, ' ')) end
    for _, m in ipairs(rej) do local t = { 'rej' } for q = 1, 4 do t[#t + 1] = ('%.9g,%.9g'):format(m[q].x, m[q].y) end out(table.concat(t, ' ')) end
  end
end

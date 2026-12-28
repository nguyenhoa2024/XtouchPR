cv.objdetect.hog_descriptor():compute(cv.mat.from_bytes(128, 64, 'uint8', ('\0'):rep(8192)))   -- as oracle.cpp: the first object of a process sets the limit of the vector loop for all
local function fnv(m) local d = m:bytes() local h = 1469598103934665603 for i = 1, #d, 4 do h = (h ~ string.unpack('<I4', d, i)) * 1099511628211 end return ('%016x'):format(h), d end
for line in io.lines(LIST .. 'hog.txt') do local im, mo = line:match('(%S+) (%S+)')
  local img = im:match('%.ppm$') and readppm(im) or readpgm(im) local h, e if mo == '-' then h = cv.objdetect.hog_descriptor() else h, e = cv.objdetect.hog_descriptor(mo) end
  local name = im:match('[^/]+$') .. ' ' .. mo:match('[^/]+$')
  if not h then out(name .. ' noload ' .. tostring(e)) else
    local ok, d = pcall(h.compute, h, img)
    if not ok then out(name .. (tostring(d):find('smaller than the HOG window', 1, true) and ' small' or ' error ' .. tostring(d))) else
      local hash, bytes = fnv(d) local n = #bytes // 4 local t = {} for k = 0, n - 1, os.getenv('HOGDUMP') and 1 or n // 7 + 1 do t[#t + 1] = (' %.9g'):format((string.unpack('<f', bytes, 4 * k + 1))) end
      out(('%s compute %d %s'):format(name, n, hash) .. table.concat(t))
      local r, w = h:detect_multi_scale(img) t = {} for i, q in ipairs(r) do t[i] = (' %d,%d,%d,%d,%.17g'):format(q.x, q.y, q.width, q.height, w[i]) end
      out(('%s detect %d:'):format(name, #r) .. table.concat(t)) end end
end
for path in io.lines(LIST .. 'hogerr.txt') do local h, e = cv.objdetect.hog_descriptor(path) out(path:match('[^/]+$') .. (h and ' ok' or ' error ' .. tostring(e):gsub('^.-/modules/', '/modules/'):gsub('\n$', ''))) end
for line in io.lines(LIST .. 'hogo.txt') do local im, mo, hit, sx, sy, sc, gr = line:match('(%S+) (%S+) (%S+) (%S+) (%S+) (%S+) (%S+)') hit, sx, sy, sc, gr = tonumber(hit), tonumber(sx), tonumber(sy), tonumber(sc), tonumber(gr)
  local img = im:match('%.ppm$') and readppm(im) or readpgm(im) local h if mo == '-' then h = cv.objdetect.hog_descriptor() else h = cv.objdetect.hog_descriptor(mo) end
  local r, w = h:detect_multi_scale(img, { hit_threshold = hit, stride_x = sx, stride_y = sy, scale = sc, group_threshold = gr }) local t = {} for i, q in ipairs(r) do t[i] = (' %d,%d,%d,%d,%.17g'):format(q.x, q.y, q.width, q.height, w[i]) end
  out(('%s %s %.17g %d %d %.17g %.17g detect %d:'):format(im:match('[^/]+$'), mo:match('[^/]+$'), hit, sx, sy, sc, gr, #r) .. table.concat(t)) h:release()
end

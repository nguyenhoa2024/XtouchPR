-- cv.imgcodecs with damaged and cut picture files of every kind it reads (tests/fuzz.c, built with ASan/UBSan): the answer is a matrix or nil and a reason, never a crash. Also pictures written at odd sizes.
local seed = tonumber(FUZZ_SEED) or 1 math.randomseed(seed)
local R, cv = math.random, require('image.cv') local mat, code = cv.mat, cv.imgcodecs
local function pick(t) return t[R(#t)] end
local function noise(h, w, t, c) local m = mat.zeros(h, w, t .. 'c' .. c) local flat = R(3) for _ = 1, flat == 1 and 3 or math.min(h * w, 3000) do m:set(R(0, h - 1), R(0, w - 1), R(0, 255), R(0, c - 1)) end return m end
local kinds, files = { '.png', '.bmp', '.webp', '.hdr', '.pic', '.ras', '.sr', '.ppm', '.pgm', '.pam', '.jpg', '.tiff' }, {}
for _, ext in ipairs(kinds) do for _, c in ipairs { 1, 3, 4 } do for _, t in ipairs { 'uint8', 'uint16', 'float32' } do for _ = 1, 3 do
  local o = ({ nil, { 64, R(-5, 105) }, { 80, 0 }, { 16, R(0, 9) } })[R(4)] local ok, s = pcall(code.imencode, ext, noise(R(1, 40), R(1, 60), t, c), o) if ok and type(s) == 'string' and #s > 0 then files[#files + 1] = s end end end end end
for _, h in ipairs { 'P1 3 2 1 0 1 0 1 0', 'P2 2 2 15 1 2 3 15', 'P3 1 1 255 1 2 3', 'P4 9 2 \1\2\3\4', 'II*\0\8\0\0\0\2\0\0\1\3\0\1\0\0\0\4\0\0\0', 'MM\0*\0\0\0\8', '#?RGBE\nFORMAT=32-bit_rle_rgbe\n\n-Y 2 +X 9\n\2\2\0\9' .. ('\137\7'):rep(4) .. '\2\2\0\9' .. ('\009123456789'):rep(4) } do files[#files + 1] = h end
local read = 0
for _, s in ipairs(files) do local ok, m = pcall(code.imdecode, s, -1) if ok and m then read = read + 1 end end
local edge = { '\0', '\255', '\127', '\128', '\1', '\0\0\0\0', '\255\255\255\255', '\127\255\255\255', '\255\255\255\127', '\0\0\1\0', '4294967295', '65535', '-1', '1e9' }
for i = 1, tonumber(FUZZ_N) or 2000 do
  local s = pick(files) if FUZZ_TRACE then sys.log('> ' .. s:sub(1, 12):gsub('%c', '.')) end
  for _ = 1, R(0, 3) do local k, at = R(6), R(1, math.max(1, R(2) == 1 and math.min(#s, 64) or #s))
    if k == 1 then s = s:sub(1, at) elseif k == 2 then s = s:sub(1, at) .. s:sub(at + R(1, 9)) elseif k == 3 then local e = pick(edge) s = s:sub(1, at) .. e .. s:sub(at + 1) elseif k == 4 then local e = pick(edge) s = s:sub(1, at - 1) .. e .. s:sub(at + #e)
    else s = s:sub(1, at - 1) .. string.char(R(0, 255)) .. s:sub(at + 1) end end
  local flag = pick { -1, 0, 1, 2, 4, 6, 17, 33, 65, 128, 1 << 40 } local c0 = os.clock() local ok, m = pcall(code.imdecode, s, flag) if ok and m then pcall(m.get, m, 0, 0) end
  if R(8) == 1 then pcall(image.load_data, s) end if os.clock() - c0 > 20 then error('slow picture') end
end
sys.log(#files, 'files', read, 'read')

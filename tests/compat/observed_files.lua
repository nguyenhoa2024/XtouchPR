-- Functions that change files: answers of the original (version 1.3.8, iOS 15.8.8) to the same script in both apps, 24 Dec 2026. Only files of its own folder.
local function eq(a, b, m) if a ~= b or math.type(a) ~= math.type(b) then error((m and m .. ': ' or '') .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function err(f, ...) local ok, e = pcall(f, ...) assert(not ok, 'no error') return tostring(e) end
local function put(p, x) local f = assert(io.open(p, 'wb')) f:write(x) f:close() end local function got(p) local f = io.open(p, 'rb') if not f then return nil end local x = f:read('a') f:close() return x end
local R = file.currentdir() .. '/observed-files/' file.mkdir_p(R)
do -- lines: 1001 results of 11 texts, each with 10 line numbers
local function s(v, d) d = d or 0 if type(v) == 'table' then if d > 2 then return '{…}' end local k = {} for a in pairs(v) do k[#k + 1] = a end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local o = {} for i, a in ipairs(k) do if i > 14 then o[#o + 1] = '…' break end o[#o + 1] = tostring(a) .. '=' .. s(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif type(v) == 'string' then return ('%q'):format(#v > 90 and v:sub(1, 90) .. '…' .. #v or v):gsub('\\\n', '\\n') elseif type(v) == 'function' or type(v) == 'userdata' or type(v) == 'thread' then return type(v) end return math.type(v) and math.type(v) .. ' ' .. tostring(v) or tostring(v) end

local L, P, out = R, R .. 'a.txt', {} local function print(...) local a = table.pack(...) for i = 1, a.n do a[i] = tostring(a[i]) end out[#out + 1] = table.concat(a, '\t') end
local function t(name, f, ...) local r = table.pack(pcall(f, ...)) local o = {} for i = 1, r.n do o[i] = (s(r[i]):gsub('0x%x+', '0x')) end print(name, table.concat(o, ' | ')) end
local function n(name, f, ...) local a = table.pack(...) t(name, function() local r = table.pack(f(table.unpack(a, 1, a.n))) return r.n, table.unpack(r, 1, r.n) end) end
local function put(x) local f = assert(io.open(P, 'wb')) f:write(x) f:close() end local function got() local f = io.open(P, 'rb') if not f then return nil end local x = f:read('a') f:close() return x end
local bodies = { '', '\n', 'a', 'a\n', 'a\nb\nc', 'a\nb\nc\n', 'a\r\nb\r\nc', 'a\r\nb\n', '\n\na', 'a\rb', 'a\n\n' }
for i, b in ipairs(bodies) do put(b) n('lc ' .. i, file.line_count, P) n('gls ' .. i, file.get_lines, P) for _, k in ipairs { 0, 1, 2, 3, 4, 5, -1, -2, -9 } do n('gl ' .. i .. ' ' .. k, file.get_line, P, k) end end
for i, b in ipairs(bodies) do for _, k in ipairs { 0, 1, 2, 3, 4, 5, 9, -1, -2, -9 } do
  put(b) n('sl ' .. i .. ' ' .. k, file.set_line, P, k, 'X') print(' ->', (('%q'):format(got())):gsub('\\\n', '\\n'):gsub('\\?\r', '\\r'))
  put(b) n('il ' .. i .. ' ' .. k, file.insert_line, P, k, 'X') print(' ->', (('%q'):format(got())):gsub('\\\n', '\\n'):gsub('\\?\r', '\\r'))
  put(b) n('ils ' .. i .. ' ' .. k, file.insert_lines, P, k, { 'X', 'Y' }) print(' ->', (('%q'):format(got())):gsub('\\\n', '\\n'):gsub('\\?\r', '\\r'))
  put(b) n('rl ' .. i .. ' ' .. k, file.remove_line, P, k) print(' ->', (('%q'):format(got())):gsub('\\\n', '\\n'):gsub('\\?\r', '\\r')) end end
eq(#out, 1001) eq(utils.md5(table.concat(out, '\n')), '7453c9b5721ea36f83cbd0dacc07f6c6')
end
do -- lines: odd arguments
  local P = R .. 'b' local function after(f, ...) put(P, 'a\nb') local ok = f(P, ...) return got(P), ok end
  eq(after(file.set_line, 1, nil), 'nil\r\nb') eq(after(file.set_line, 1, true), 'true\r\nb') eq(after(file.insert_line, 1, nil), 'nil\r\na\r\nb') eq(after(file.set_line, '1', 'x'), 'x\r\nb') eq(after(file.set_line, 1.0, 'x'), 'x\r\nb')
  for k, want in next, { [0] = 'a\r\nb\r\n', '\r\na\r\nb', 'a\r\n\r\nb', 'a\r\nb\r\n', [5] = 'a\r\nb\r\n\r\n\r\n', [-1] = 'a\r\n\r\nb' } do eq(after(file.insert_lines, k, {}), want, 'an empty list is an empty line') end
  eq(after(file.insert_line, 'text'), 'a\r\nb\r\ntext', 'form of older XtouchPR scripts')
  eq(err(file.set_line, P, 1), "bad argument #3(content) to 'file.set_line' (value expected, got no value)") eq(err(file.set_line, P, 'x', 'y'), "bad argument #2(line_number) to 'file.set_line' (integer expected, got string)") eq(err(file.set_line, P, 1.5, 'y'), "bad argument #2(line_number) to 'file.set_line' (integer expected, got float)")
  eq(err(file.insert_line, P, 1), "bad argument #3(content) to 'file.insert_line' (value expected, got no value)") eq(err(file.insert_lines, P, 1), "bad argument #3(content) to 'file.insert_lines' (table expected, got no value)")
  put(P, 'keep') assert(err(file.set_lines, P, { 'a', nil, 'c' }):find("invalid value (nil) at index 2 in table for 'concat'", 1, true)) eq(got(P), 'keep')                                      -- the original has emptied the file by then
  for _, f in ipairs { 'set_line', 'insert_line' } do local ok, e = file[f](R, 1, 'x') eq(ok, false) eq(e, 'Not a file') end local ok, e = file.set_lines(R, { 'x' }) eq(ok, false) eq(e, R .. ': Is a directory')
end
do -- copy, move, remove: modes and reasons
  local function seed() file.remove(R .. 'm') for _, d in ipairs { 'A', 'B' } do file.mkdir_p(R .. 'm/' .. d .. '/i') put(R .. 'm/' .. d .. '/same', d) put(R .. 'm/' .. d .. '/i/same', d) end put(R .. 'm/A/onlyA', 'a') put(R .. 'm/B/onlyB', 'b') put(R .. 'm/A/i/onlyA', 'a') return R .. 'm/A', R .. 'm/B' end
  local function kind(p) return lfs.symlinkattributes(p, 'mode') end
  for mode, want in next, { o = 'A nil', overwrite = 'A nil', m = 'B file', merge = 'B file', om = 'A file', mo = 'A file', ['overwrite-merge'] = 'A file', ['merge-overwrite'] = 'A file' } do
    local a, b = seed() eq(file.copy(a, b, mode), true) eq(got(b .. '/same') .. ' ' .. tostring(kind(b .. '/onlyB')), want, mode) eq(got(b .. '/i/onlyA'), 'a') eq(got(a .. '/same'), 'A')
    a, b = seed() eq(file.move(a, b, mode), true) eq(got(b .. '/same') .. ' ' .. tostring(kind(b .. '/onlyB')), want, mode) eq(kind(a), want:sub(1, 1) == 'B' and 'directory' or nil, 'what was not taken stays')
    a, b = seed() put(R .. 'm/f', 'f') local ok, e = file.copy(R .. 'm/f', b, mode)                    -- a file onto a folder
    if mode:sub(1, 1) == 'm' and not mode:find('o') then eq(ok, false) eq(e, 'merge mode only supports directories') else eq(ok, true) eq(got(b), 'f') end
    a, b = seed() put(R .. 'm/f', 'f') ok, e = file.move(a, R .. 'm/f', mode)                          -- a folder onto a file
    if mode:sub(1, 1) == 'm' and not mode:find('o') then eq(ok, false) eq(e, 'merge target exists and is not a directory') eq(got(R .. 'm/f'), 'f') else eq(ok, true) eq(got(R .. 'm/f/same'), 'A') eq(kind(a), nil) end
  end
  local a, b = seed() for _, mode in ipairs { '', false } do local ok, e = file.copy(a, b, mode or nil) eq(ok, false) eq(e, 'Target exists') end eq(got(b .. '/same'), 'B')
  eq(file.copy(b .. '/i', b, 'm'), true) eq(got(b .. '/onlyA'), nil) a, b = seed() eq(file.move(a .. '/i', a, 'om'), true) eq(got(a .. '/onlyA'), 'a') eq(got(a .. '/same'), 'A') eq(kind(a .. '/i'), nil)       -- a folder into the one above it
  a, b = seed() eq((file.copy(a, a .. '/i/in')), false) eq(kind(a .. '/i/in'), nil) eq((file.move(a, a .. '/i', 'om')), false) eq((file.copy(a, a, 'o')), false) eq(got(a .. '/same'), 'A', 'the original removes it first and has nothing left to copy')
  assert(err(file.copy, a, b, 'x'):find("bad argument #3 to 'file_manager_copy' (invalid option 'x')", 1, true)) eq(err(file.copy, a, b, true), "bad argument #3(mode) to 'file.copy' (string expected, got boolean)") eq(err(file.move, a, b, 5), "bad argument #3(mode) to 'file.move' (string expected, got number)")
  local function why(want, f, ...) local ok, e = f(...) eq(ok, false) assert(e:gsub('0x%x+', '0x'):find(want, 1, true), e) end local no, posix = R .. 'none', 'NSUnderlyingError=0x {Error Domain=NSPOSIXErrorDomain Code=%d "%s"}}'
  why('Error Domain=NSCocoaErrorDomain Code=4 "“none” couldn’t be removed." UserInfo={NSUserStringVariant=(\n    Remove\n), NSFilePath=' .. no .. ', ' .. posix:format(2, 'No such file or directory'), file.remove, no)
  why('Error Domain=NSCocoaErrorDomain Code=512 "“none” couldn’t be removed."', file.remove, R .. 'b/none') why(posix:format(20, 'Not a directory'), file.remove, R .. 'b/none')
  why('Error Domain=NSCocoaErrorDomain Code=260 "The file “none” couldn’t be opened because there is no such file." UserInfo={NSFilePath=' .. no .. ', ' .. posix:format(2, 'No such file or directory'), file.copy, no, R .. 'q') why('Code=256 "The file “none” couldn’t be opened."', file.copy, R .. 'b/none', R .. 'q')
  why('Error Domain=NSCocoaErrorDomain Code=4 "The file “b” doesn’t exist." UserInfo={NSSourceFilePathErrorKey=' .. R .. 'b, NSUserStringVariant=(\n    Copy\n), NSDestinationFilePath=' .. R .. 'nd/q, NSFilePath=' .. R .. 'b, ', file.copy, R .. 'b', R .. 'nd/q') why('Code=512 "“b” couldn’t be copied to “same”."', file.copy, R .. 'b', a .. '/same/q')
  why('Code=4 "“none” couldn’t be moved to “m” because either the former doesn’t exist, or the folder containing the latter doesn’t exist."', file.move, no, R .. 'm/q') why('Code=512 "“b” couldn’t be moved to “same”."', file.move, R .. 'b', a .. '/same/q') why('Source path does not exist', file.copy, no, b, 'm')
  why('Code=516 "The file “b” couldn’t be saved in the folder “observed-files” because a file with the same name already exists."', file.mkdir_p, R .. 'b') why('Code=512 "The file “b” couldn’t be saved in the folder “observed-files”."', file.mkdir_p, R .. 'b/x/y')
  local ok, e = file.chdir(no) eq(ok, nil) eq(e, "Unable to change working directory to '" .. no .. "'\nNo such file or directory\n")
  put(R .. 'k1', '1') put(R .. 'k2', '2') eq(file_manager_copy(R .. 'k1', R .. 'k2', 'o'), true) eq(got(R .. 'k2'), '1') eq(select(2, file_manager_move(R .. 'k1', R .. 'k2')), 'Target exists') assert(err(file_manager_copy, R .. 'k1', R .. 'k2', 'O'):find("bad argument #3 to 'file_manager_copy' (invalid option 'O')", 1, true))
end
do -- zip
  local Z = R .. 'z/' file.mkdir_p(Z .. 's/sub') file.mkdir_p(Z .. 'out') put(Z .. 's/sub/f', 'ff') put(Z .. 's/a', '1') put(Z .. 'out/g', 'gggg') lfs.link('sub', Z .. 's/ls', true) lfs.link('a', Z .. 's/la', true) lfs.link('../none', Z .. 's/broken', true)
  local function tree(d) local o = {} local function go(x, pre) local e = {} for a in lfs.dir(x) do if a ~= '.' and a ~= '..' then e[#e + 1] = a end end table.sort(e) for _, a in ipairs(e) do local m = lfs.symlinkattributes(x .. '/' .. a) o[#o + 1] = pre .. a .. (m.mode == 'directory' and '/' or ':' .. m.size) if m.mode == 'directory' then go(x .. '/' .. a, pre .. a .. '/') end end end if lfs.attributes(d, 'mode') ~= 'directory' then return 'none' end go(d, '') return table.concat(o, ' ') end
  local k = 0 local function round(list) k = k + 1 local z, o = Z .. k .. '.zip', Z .. 'o' .. k eq(file.zip(z, list), true) eq(lfs.attributes(z, 'permissions'), 'rwxr-xr-x') eq(file.unzip(z, o), true) return tree(o) end
  eq(round(Z .. 's'), 's/ s/a:1 s/la:1 s/ls/ s/sub/ s/sub/f:2') eq(round { { Z .. 'out', 'x/' } }, 'x/ x/g:4') eq(round { { Z .. 's/sub', 'd/e' }, { Z .. 'out/g' } }, 'd/ d/e/ d/e/f:2 g:4') eq(round { { Z .. 'out/g', '/abs/g' }, { Z .. 'out/g', '../up' } }, 'abs/ abs/g:4 up:4')
  eq(round { { Z .. 'none', 'n' } }, 'none') eq(round { 1, true, Z .. 'out/g' }, 'g:4') eq(round { Z .. 'out/g', nil, Z .. 's/a' }, 'a:1 g:4') eq(round {}, 'none') eq(round { file = Z .. 'out/g' }, 'none')
  eq(file.zip(Z .. 's/self.zip', Z .. 's'), true) eq(file.unzip(Z .. 's/self.zip', Z .. 'os'), true) eq(tree(Z .. 'os'), 's/ s/a:1 s/la:1 s/ls/ s/sub/ s/sub/f:2') for _, to in ipairs { Z .. 'out', Z .. 'nd/x.zip' } do local ok, e = file.zip(to, Z .. 's/a') eq(ok, false) eq(e, 'Failed to open .zip') end eq(file.exists(Z .. 'nd'), false)
  eq(file_manager_zip(Z .. 'm.zip', Z .. 'out'), true) eq(file_manager_unzip(Z .. 'm.zip', Z .. 'mo'), true) eq(tree(Z .. 'mo'), 'out/ out/g:4') eq(file_manager_zip(Z .. 'm.zip', { { Z .. 'out/g', 'h' } }), true) assert(err(file_manager_zip, Z .. 'm.zip'):find("bad argument #2 to 'file_manager_zip' (table expected, got no value)", 1, true))
  eq(err(file.zip, Z .. 'q.zip', Z .. 'out/g', 5), "bad argument #3(password) to 'file.zip' (string expected, got number)") eq(err(file.unzip, Z .. 'm.zip', nil), "bad argument #2(dst_path) to 'file.unzip' (string expected, got nil)")
end
do -- opened for appending: reading begins at the end
  local P = R .. 'k' put(P, 'xyz') local f = io.open(P, 'a+') eq(f:seek(), 3) eq(f:read('a'), '') f:write('q') eq(f:seek(), 4) f:seek('set', 1) eq(f:read(1), 'y') f:close() eq(got(P), 'xyzq') f = io.open(P, 'a') eq(f:seek(), 4) f:close()
  eq(file.touch(P, nil, 7), true) eq(lfs.attributes(P, 'access'), 0) eq(lfs.attributes(P, 'modification'), 7) eq(file.path.normalize('~/x'), '/var/root/x') eq(err(os.setenv, 'A'), "bad argument #2 to 'os.setenv' (string expected, got no value)")
  eq(err(plist.write, P), "bad argument #2(table) to 'plist.write' (table expected, got no value)") eq((plist.write(R .. 'nd/p', {})), false)
end
do -- a missing argument is "no value", also when the message is put together in C
  for _, c in ipairs { { screen.init, '#1(orien) to \'screen.init\' (number' }, { screen.get_color, '#1(x) to \'screen.get_color\' (number' }, { screen.is_colors, '#1(colors) to \'screen.is_colors\' (table' }, { screen.find_color, '#1(color) to \'screen.find_color\' (integer.table' }, { image.new, '#1(width) to \'image.new\' (number' } } do eq(err(c[1]), 'bad argument ' .. c[2] .. ' expected, got no value)') end
  eq(err(image.new, 5), "bad argument #2(height) to 'image.new' (number expected, got no value)") eq(err(screen.get_color, 1, 'x'), "bad argument #2(y) to 'screen.get_color' (number expected, got string)")
end
file.remove(R) eq(file.exists(R), false) sys.log('files as the original changes them')

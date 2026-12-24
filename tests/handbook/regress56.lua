-- Hồi quy các lỗi review chéo đợt 56 tìm ra (phần chạy không cần thư viện ngoài).
do local from, new = coreml.tensor_from_table, coreml.tensor local function sizes(v) local s = {} while type(v) == 'table' do s[#s + 1] = #v v = v[1] end return s end      -- the library wants shape and data_type, as the original does; here they may be left out
  function coreml.tensor_from_table(d, o) o = o or {} return from(d, { shape = o.shape or sizes(d), data_type = o.data_type or 'float32' }) end function coreml.tensor(o) o.data_type = o.data_type or 'float32' return new(o) end end
local function eq(a, b, what) if a ~= b then error((what or '') .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b), 2) end end
local function list(a, b, what) eq(#a, #b, (what or '') .. ' số phần tử') for i = 1, #b do eq(a[i], b[i], (what or '') .. '[' .. i .. ']') end end
local function refuse(what, f, ...) if type(f) ~= 'function' then error(what .. ': function expected', 2) end local ok, a, e = pcall(f, ...) if not ok then e, a = a, nil end if a ~= nil or type(e) ~= 'string' then error(what .. ': nil and a reason or an error expected, got ' .. tostring(a), 2) end return e end      -- wrong arguments are raised, as in the original
local function V(t, e) if not t then error('nil: ' .. tostring(e), 2) end return t:to_table() end
local function T(v, ty, shape) return assert(coreml.tensor_from_table(v, { data_type = ty, shape = shape })) end

-- nối: danh sách đổi giữa hai lần đọc
local small, big, reads = T({ 1, 2 }), T({ 1, 2, 3, 4, 5, 6, 7, 8 }), 0
local shifty = setmetatable({}, { __len = function() return 2 end, __index = function(_, i) reads = reads + 1 return reads > 2 and big or small end })
list(V(coreml.concat(shifty, 1)), { 1, 2, 1, 2 }, 'nối') eq(reads, 2, 'chỉ đọc một lần')

-- kích thước có chiều 0 kèm chiều khổng lồ; phép toán trên tensor rỗng xong ngay
refuse('tràn bước nhảy', function() return coreml.tensor { shape = { 0, 1 << 40, 1 << 40 } } end) refuse('tràn khi reshape', function() return T({ 1 }):slice(1, 1, 0):reshape({ 0, 1 << 40, 1 << 40 }) end)
local empty = assert(require('onnxruntime').tensor('float32', { 1 << 28, 0 })) local t0 = os.clock() for _, f in ipairs { 'softmax', 'normalize', 'sort' } do local r = empty[f](empty, 2) eq((f == 'sort' and r.values or r):size(), 0, f) end eq(empty:sum(1):size(), 0) eq(empty:sum(), 0.0) assert(os.clock() - t0 < 1, 'tensor rỗng phải xong ngay')

-- số nguyên 64 bit giữ đủ bit
if package.loaded.onnxruntime or pcall(require, 'onnxruntime') and require('onnxruntime').tensor then
  local ort = require('onnxruntime') local a, b = 9007199254740993, 9007199254740992
  local x = assert(ort.tensor('int64', { 3 }, { b, a, -a })) list(V(x), { b, a, -a }) list(V(x:sort().values), { -a, b, a }, 'sắp xếp') list(V(x:topk(1).values), { a }, 'topk') list(V(x:topk(1).indices), { 2 })
  eq(x:max(), a + 0.0) eq(x:min(), -a + 0.0) eq(x:sum(), b + 0.0) eq(x:argmax(), 2) list(V(x:add(ort.tensor('int64', { 1 }, { 1 }))), { a, a + 1, -b }, 'cộng') eq(x:add(1):type(), 'double') list(V(x:mul(ort.tensor('int64', { 1 }, { 3 }))), { 3 * b, 3 * a, -3 * a }, 'nhân') list(V(ort.where(T({ 1, 0, 1 }), x, 7)), { b, 7, -b }, 'chọn') list(V(x:clamp(0, 1e18)), { b, a, 0 }, 'kẹp')
  local y = assert(ort.tensor('int64', { 3 }, 0)) y:copy_from_bytes(('<i8i8i8'):pack(a, b, -a)) list(V(y), { a, b, -a }, 'chép byte') y:fill(a) list(V(y), { a, a, a }, 'điền')
  local u = assert(x:to('uint64')) list(V(u), { b, b, 0 }, 'sang uint64') list(V(u:to('int64')), { b, a, 0 })
  refuse('matmul vô hướng', function() return ort.tensor('float32', {}, { 1 }):matmul(ort.tensor('float32', { 1, 1 }, { 1 })) end)
end
-- chỉ số phải là số nguyên hữu hạn
local rows = T({ { 1, 2 }, { 3, 4 } }) refuse('chỉ số lẻ', function() return rows:gather(1, T({ 1.5 })) end) refuse('chỉ số nan', function() return rows:gather(1, T({ 0 / 0 })) end) refuse('chỉ số vô cực', function() return rows:gather(1, T({ 1 / 0 })) end) list(V(rows:gather(1, T({ 2, 1 }))), { 3, 4, 1, 2 })
local loop = {} loop[1] = loop refuse('bảng tự chứa', function() return coreml.tensor_from_table(loop) end)

-- the pad entry (0 when none is named) is left out of a decoded text, as in the original
local path = file.currentdir() .. '/vocab-byte.txt' local lines = {} for b = 0, 255 do lines[b + 1] = tostring(b) end file.writes(path, table.concat(lines, '\n') .. '\n')
local by = assert(coreml.new_byte_tokenizer({ vocab_path = path, clean_text = false, context_length = 8 }))
eq(by:decode(assert(by:encode('A\0B', { padding = false, output = 'table' }))), 'AB') eq(by:decode(assert(by:encode('AB', { output = 'table' }))), 'AB')
-- cắt đúng chuỗi được phép
refuse('only_first', function() return by:encode('A', { pair_text = 'BCDEFGHIJK', truncation = 'only_first', max_length = 4 }) end) refuse('only_second', function() return by:encode('ABCDEFGH', { pair_text = 'B', truncation = 'only_second', max_length = 4 }) end) refuse('only_second thiếu cặp', function() return by:encode('ABCDEFGH', { truncation = 'only_second', max_length = 4 }) end)
list(by:encode('ABCD', { pair_text = 'EF', truncation = 'only_first', max_length = 4, output = 'table' }), { 65, 66, 69, 70 }) list(by:encode('AB', { pair_text = 'EFGH', truncation = 'only_second', max_length = 4, output = 'table' }), { 65, 66, 69, 70 }) list(by:encode('ABCD', { pair_text = 'EFGH', max_length = 4, output = 'table' }), { 65, 66, 69, 70 })
file.remove(path)
-- ghép cặp: kết quả như định nghĩa, thời gian không bùng nổ
local merges, words = file.currentdir() .. '/merges.txt', file.currentdir() .. '/vocab-bpe.json'
file.writes(merges, '#version: 0.2\na a\naa aa\nb c\nab c\naaaa aaaa\n') file.writes(words, json.encode({ a = 0, aa = 1, aaaa = 2, aaaaaaaa = 3, b = 4, c = 5, bc = 6, ['<|endoftext|>'] = 7 }))
local g = assert(coreml.new_bpe_tokenizer({ vocab_path = words, merges_path = merges, context_length = 60000 })) local function ids(s) return assert(g:encode(s, { padding = false, output = 'table' })) end
list(ids('aaa'), { 1, 0 }) list(ids('aaaaaaa'), { 2, 1, 0 }) list(ids('abcbc'), { 0, 6, 6 }) t0 = os.clock() local long = ids(('a'):rep(40001)) eq(#long, 5001) eq(long[1], 3) eq(long[5001], 0) assert(os.clock() - t0 < 5, 'BPE chuỗi dài quá chậm: ' .. (os.clock() - t0))
file.remove(merges) file.remove(words)
local sp = file.currentdir() .. '/spm.model' local function field(k, s) return string.char(k << 3 | 2) .. (function(n) local o = '' while n > 127 do o = o .. string.char(n & 127 | 128) n = n >> 7 end return o .. string.char(n) end)(#s) .. s end
local function piece(p, score, kind) return field(1, field(1, p) .. '\x15' .. ('<f'):pack(score) .. '\x18' .. string.char(kind or 1)) end
file.writes(sp, piece('<unk>', 0, 2) .. piece('a', -1) .. piece('aa', -2) .. piece('aaa', -3) .. piece('b', -4) .. piece('ab', -1.5) .. field(2, '\x18\x02') .. field(3, '\x18\0')) local m = assert(coreml.new_sentencepiece_tokenizer({ model_path = sp, context_length = 60000 }))
list(assert(m:encode('aab', { padding = false, output = 'table' })), { 0, 1, 5 }, 'điểm cao trước') list(assert(m:encode('aaaa', { padding = false, output = 'table' })), { 0, 2, 2 }) t0 = os.clock() eq(#assert(m:encode(('a'):rep(40000), { padding = false, output = 'table' })), 20001) assert(os.clock() - t0 < 5, 'SentencePiece chuỗi dài quá chậm') file.remove(sp)

-- OpenStep: không bỏ sót khoá, từ chối như XML
for _, f in ipairs { 'xml', 'binary', 'openstep' } do local m = plist.load(plist.dump({ [1] = 'A', name = 'B' }, f)) eq(m['1'] .. m.name, 'AB', f .. ' trộn') eq(#plist.load(plist.dump({ 'A', nil, 'B' }, f)), 2, f .. ' thưa') eq(tostring(plist.load(plist.dump({ [true] = 1 }, f))['1']), '1', f .. ' khoá lạ') assert(plist.dump({ a = { 'x', 'y' }, b = {} }, f), f) end
eq(plist.load(plist.dump({ a = { 'x', 'y' } }, 'openstep')).a[2], 'y')

-- tác vụ chết vì lỗi: <close> chạy TRƯỚC hàm xử lý lỗi
local order = {} thread.dispatch(function() local r <close> = setmetatable({}, { __close = function() order[#order + 1] = 'đóng' end }) sys.msleep(1) error('hỏng') end, function(e) order[#order + 1] = tostring(e):match('hỏng$') end) thread.run_loop(200) eq(table.concat(order, ','), 'đóng,hỏng')
-- cử chỉ bị thread.kill giữa chừng phải nhả ngón
for i = 1, 40 do local id = thread.dispatch(function() touch.tap(10, 10, 5000) end) thread.pump() assert(thread.kill(id)) end assert(not select(2, touch.tap(5, 5, 1))) for i = 1, 40 do assert(not pcall(touch.swipe, 1, 1, 'x', 2)) assert(touch.swipe(1, 1, 2, 2, 1, 1)) end
-- hẹn giờ một lần còn chờ thì script chưa kết thúc (tests/handbook.c kiểm dòng này); hẹn giờ lặp thì không giữ
timer.every(5, function() end) timer.after(60, function() sys.log('HẸN GIỜ xong') end)

-- Answers of the original (1.3.8 on the phone, 24 Dec 2026): sample_logits, the order of its limits and what it refuses.
local WANT = {} for l in ([==[
sl	true | "232 124 334 414 431 414 421 323 313 421"
sl k	true | "231 312 332 332 331 332 311 212 232 311"
sl p	true | "232 414 332 432 331 434 411 314 334 311"
sl mp	true | "232 434 332 432 331 434 431 334 334 331"
sl kp	true | "232 414 332 432 331 434 411 314 334 311"
sl neg	true | {2,3,1}
sl 0	true | {2,2,1}
sl big	true | {3,2,4}
sl f	false | "attempt to index a nil value"
sl x	true | nil | "field `seed` must be an integer"
sl 1.5	true | nil | "field `seed` must be an integer"
sm 1	true | "232 334 332 332 331 334 331 234 234 331"
sm 2	true | "231 332 332 332 331 332 331 232 232 331"
sm 3	true | "232 334 332 332 331 334 331 234 234 331"
sm 4	true | "232 334 332 332 331 334 331 234 234 331"
sm 5	true | "231 232 232 232 231 232 231 232 232 231"
sm 6	true | "232 234 232 232 231 234 231 234 234 231"
sm 7	true | "232 124 334 414 431 414 421 323 313 421"
sm 8	false | "attempt to index a nil value"
sm 9	true | "232 124 334 414 431 414 421 323 313 421"
sm 10	false | "attempt to index a nil value"
sm 11	true | "232 124 334 414 431 414 421 323 313 421"
sm 12	false | "attempt to index a nil value"
sm 13	false | "attempt to index a nil value"
sm 14	true | "232 124 334 414 431 414 421 323 313 421"
sm 15	true | "231 232 232 232 231 232 231 232 232 231"
sm 16	false | "attempt to index a nil value"
sm 17	false | "attempt to index a nil value"
sm 18	true | "231 232 232 232 231 232 231 232 232 231"
sx 1	true | "nil" | "field `top_k` must be an integer"
sx 2	true | "nil" | "field `top_k` must be an integer"
sx 3	true | "nil" | "field `top_p` must be a number"
sx 4	true | "nil" | "field `min_p` must be a number"
sx 5	true | "nil" | "field `temperature` must be a number"
sx 6	true | "userdata" | nil
sx 7	true | "nil" | "field `seed` must be an integer"
sx 8	true | "nil" | "field `argmax` must be a boolean"
sx 9	true | "nil" | "field `argmax` must be a boolean"
sl 5	false | "bad argument #2 to '?' (table expected, got number)"
sl nan	true | "number"]==] .. '\n'):gmatch('(.-)\n') do local k, v = l:match('^(.-)\t(.*)$') if k then WANT[k] = v end end local seen, wrong = 0, {}
local function show(v, d) d = d or 0 local t = type(v) if t == 'string' then return #v > 160 and 'S' .. #v .. v:sub(1, 150):gsub('\n', '~') or (('%q'):format(v):gsub('\n', '~')) elseif t == 'number' then return math.type(v) == 'integer' and tostring(v) or ('%.6g'):format(v) .. 'f' elseif t == 'table' then if d > 4 then return '{…}' end local o, n = {}, 0 for i, x in ipairs(v) do n = i if i <= 12 then o[i] = show(x, d + 1) end end if n > 12 then o[13] = '…' .. n end local k = {} for a in pairs(v) do if math.type(a) ~= 'integer' or a < 1 or a > n then k[#k + 1] = a end end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) for _, a in ipairs(k) do o[#o + 1] = (type(a) == 'string' and a or '[' .. show(a) .. ']') .. '=' .. show(v[a], d + 1) end return '{' .. table.concat(o, ',') .. '}' elseif t == 'userdata' then local z = tostring(v):gsub('0x%x+', '0x') if v.to_table and v.shape then local ok, r = pcall(function() return (v.data_type or v.type)(v) .. show(v:shape()) .. show(v:to_table()) end) if ok then return 'T:' .. r end end return z end return (tostring(v):gsub('0x%x+', '0x')) end
local function near(a, b) local x, y = {}, {} local function cut(s, t) return (s:gsub('%-?%d+%.?%d*e?[-+]?%d*', function(n) t[#t + 1] = tonumber(n) or 0 return '#' end)) end if cut(a, x) ~= cut(b, y) or #x ~= #y then return false end for i, v in ipairs(x) do if math.abs(v - y[i]) > 1e-4 * math.max(1, math.abs(v)) then return false end end return true end
local function t(name, f, ...) local a = table.pack(pcall(f, ...)) for i = 1, a.n do a[i] = show(a[i], 0) end local got, want = (table.concat(a, ' | ', 1, a.n):gsub('0x%x+', '0x'):gsub('%[string [^%]]*%]:%d+: ', ''):sub(1, 900)), WANT[name] if not want then return end seen = seen + 1 if got ~= want and not near(got, want) then wrong[#wrong + 1] = name .. '\n   got ' .. got .. '\n  want ' .. want end end
local G = assert(coreml.tensor_from_table({ .1, .5, .3, .2, .3, .1, .9, .2, .5, .5, .1, .4 }, { shape = { 3, 4 }, data_type = 'float32' })) local function seq(o) local r = {} for i = 1, 10 do o.seed = i r[i] = table.concat(coreml.sample_logits(G, o):to_table(), '') end return table.concat(r, ' ') end t('sl', seq, {}) t('sl k', seq, { top_k = 2 }) t('sl p', seq, { top_p = .6 }) t('sl mp', seq, { min_p = .7 }) t('sl kp', seq, { top_k = 3, top_p = .7, temperature = 2 }) t('sl neg', function() return coreml.sample_logits(G, { seed = -3 }):to_table() end) t('sl 0', function() return coreml.sample_logits(G, { seed = 0 }):to_table() end) t('sl big', function() return coreml.sample_logits(G, { seed = 1 << 40 }):to_table() end) t('sl f', function() return coreml.sample_logits(G, { seed = 5.0 }):to_table() end) t('sl x', coreml.sample_logits, G, { seed = 'x' }) t('sl 1.5', coreml.sample_logits, G, { seed = 1.5 })
for i, o in ipairs { { top_p = .7, min_p = .7 }, { top_p = .5, min_p = .6 }, { top_p = .85, min_p = .75 }, { top_k = 3, min_p = .8, top_p = .9 }, { top_k = 2, min_p = .9 }, { top_p = .8, min_p = .8, temperature = .5 }, { top_k = 0 }, { top_k = -1 }, { top_k = 99 }, { top_p = 0 }, { top_p = 1 }, { top_p = 1.5 }, { top_p = -1 }, { min_p = 0 }, { min_p = 1 }, { min_p = 2 }, { min_p = -1 }, { temperature = 1e-9 } } do t('sm ' .. i, seq, o) end
for i, o in ipairs { { top_k = 'x' }, { top_k = 1.5 }, { top_p = 'x' }, { min_p = {} }, { temperature = 'x' }, { temperature = '0.5' }, { seed = '5' }, { argmax = 1 }, { argmax = 0 } } do t('sx ' .. i, function() local a, b = coreml.sample_logits(G, o) if type(a) == 'userdata' and (o.seed or o.argmax) then return a, b end return type(a), b end) end t('sl 5', coreml.sample_logits, G, 5) t('sl nan', function() return type((coreml.sample_logits(coreml.tensor_from_table({ 0 / 0, 1 }, { shape = { 2 }, data_type = 'float32' }), { seed = 1 }))) end)
if #wrong > 0 then error(#wrong .. ' of ' .. seen .. ':\n' .. table.concat(wrong, '\n')) end assert(seen > 28, seen)

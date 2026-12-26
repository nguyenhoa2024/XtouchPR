-- Calls and answers recorded from the newest original (XXTouch 1.3.8-20261225, 26 Dec 2026). Generated from those recordings: do not change an answer to make the test pass.
-- One line per call: code, tab, answer as Q prints it. Only calls that compute or read; the lines of a block depend on each other.
local function S(v,d) d=d or 0 local t=type(v)
 if t=='string' then if #v>300 then return ('str#%d:%s'):format(#v,(v:sub(1,60):gsub('[^\32-\126]','.'))) end return 's'..('%q'):format(v):gsub('\\\n','\\n'):gsub('[^\32-\126]',function(c) return ('\\x%02x'):format(c:byte()) end)
 elseif t=='number' then return (math.type(v)=='integer' and 'i' or 'f')..tostring(v)
 elseif t=='boolean' or t=='nil' then return tostring(v)
 elseif t=='table' then if d>3 then return '{..}' end local k={} for a in next,v do k[#k+1]=a end
  table.sort(k,function(a,b) if type(a)==type(b) and (type(a)=='number' or type(a)=='string') then return a<b end return type(a)..tostring(a)<type(b)..tostring(b) end)
  local o={} for i=1,math.min(#k,40) do o[i]=(type(k[i])=='string' and k[i] or '['..S(k[i],9)..']')..'='..S(v[k[i]],d+1) end
  return '{'..(#k>40 and '#'..#k..':' or '')..table.concat(o,',')..'}'..(getmetatable(v) and '+mt' or '')
 else return t..':'..tostring(v) end end
local function run(c) local f,e=load('local __r = table.pack('..c..') return __r','=q') if not f then f,e=load(c..' return {n=0}','=q') end if not f then return nil,e end
 local t=sys.time and sys.time() or 0 local r=table.pack(pcall(f)) return r end
local function Q(c, print) local r,e=run(c) if not r then print(c,'=> SYNTAX',e) return end
 if not r[1] then print(c,'=> ERR',S(r[2])) return end r=r[2] local o={} for i=1,r.n do o[i]=S(r[i]) end print(c,'=> '..(r.n or '?')..': '..table.concat(o,' | ')) end
local bad, total = {}, 0
local function block(name, setup, text)
  assert(load(setup, '=setup'))()
  for line in text:gmatch('[^\n]+') do
    local code, want = line:match('^([^\t]*)\t(.*)$') local got
    Q(code, function(_, a, b) got = b and a .. '\t' .. b or a end) total = total + 1
    if got ~= want then bad[#bad + 1] = name .. ': ' .. code .. '\n     original ' .. want .. '\n     ours     ' .. tostring(got) end
  end
end
block('img3', [====[
do local w,h=40,30 local t={} for y=0,h-1 do for x=0,w-1 do t[#t+1]=string.char((x*6)%256,(y*8)%256,((x*y)*3)%256,255) end end P=table.concat(t) end
function I() local m=image.new(40,30) for y=0,29 do for x=0,39 do m:set_color(x,y,((x*6)%256)*65536+((y*8)%256)*256+(x*y*3)%256) end end return m end
IM=I() W=image.new(3,2)
function H(m) if type(m)~='userdata' then return m end local w,h=m:size() local s=5381 for y=0,h-1 do for x=0,w-1 do local c,a=m:get_color(x,y) s=(s*33+c*3+(a or 0))%4294967296 end end return w,h,s end
]====], [====[
H(I():binaryzation('cx000000-303030'))	=> 3: i40 | i30 | i3840531494
H(I():binaryzation('000000-303030'))	=> 3: i40 | i30 | i320171502
H(I():binaryzation('000000-303030,ffffff-505050'))	=> 3: i40 | i30 | i113433181
H(I():binaryzation('000000'))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation('cx000000'))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation('zz'))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation(''))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation('000000-303030|ffffff-606060'))	=> 3: i40 | i30 | i2717437022
H(I():binaryzation('0-3158064'))	=> 3: i40 | i30 | i3193532632
H(I():binaryzation('000000,303030'))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation('#000000-303030'))	=> 3: i40 | i30 | i3840531494
H(I():binaryzation('000000-303030 , ffffff-505050'))	=> 3: i40 | i30 | i113433181
H(I():binaryzation('000000-303030;ffffff-505050'))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{'a','b'}}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{'0','3158064'}}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{'000000','303030'}}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{0,'0x303030'}}))	=> 3: i40 | i30 | i1393187762
H(I():binaryzation({{'0x0','0x303030'}}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{0,'x'}}))	=> 3: i40 | i30 | i1393187762
H(I():binaryzation({{0,{}}}))	=> 3: i40 | i30 | i1393187762
H(I():binaryzation({{0,true}}))	=> 3: i40 | i30 | i1393187762
H(I():binaryzation({{-1,0x303030}}))	=> 3: i40 | i30 | i3840531494
H(I():binaryzation({{0,-0x303030}}))	=> 3: i40 | i30 | i4135784919
H(I():binaryzation({'0'}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({0,0x303030}))	=> 3: i40 | i30 | i1247824213
H(I():binaryzation({{0,0x303030,1}}))	=> 3: i40 | i30 | i320171502
H(I():binaryzation({csim_mode=true,{0,'80'}}))	=> 3: i40 | i30 | i4214729797
H(I():binaryzation({csim_mode=true,{0}}))	=> 3: i40 | i30 | i4214729797
H(I():binaryzation({csim_mode='x',{0,80}}))	=> 3: i40 | i30 | i1393187762
H(I():binaryzation({csim_mode=true,csim_algorithm='DE2000',{0,80}}))	=> 3: i40 | i30 | i3175153575
H(I():binaryzation({csim_mode=true,csim_algorithm='nope',{0,80}}))	=> 3: i40 | i30 | i3175153575
H(I():binaryzation({csim_mode=true,csim_algorithm=1,{0,80}}))	=> 3: i40 | i30 | i1792156863
H(I():binaryzation({csim_mode=true,csim_algorithm='XXTouch',{0,80}}))	=> 3: i40 | i30 | i3175153575
H(I():cv_binaryzation())	=> 3: i40 | i30 | i1364161896
H(I():cv_binaryzation('100'))	=> 3: i40 | i30 | i1364161896
H(I():cv_binaryzation('x'))	=> ERR	s"q:1: bad argument #1 to 'cv_binaryzation' (number expected, got string)"
H(I():cv_binaryzation(0))	=> 3: i40 | i30 | i4069366248
H(I():cv_binaryzation(1))	=> 3: i40 | i30 | i4069366248
H(I():cv_binaryzation(127))	=> 3: i40 | i30 | i121638133
H(I():cv_binaryzation(128))	=> 3: i40 | i30 | i2629918960
H(I():cv_binaryzation(255))	=> 3: i40 | i30 | i1247824213
H(I():cv_binaryzation(1.9))	=> 3: i40 | i30 | i4069366248
H(I():cv_binaryzation(0/0))	=> 3: i40 | i30 | i4069366248
H(I():replace_color(0,1,90))	=> 3: i40 | i30 | i1664539352
H(I():replace_color(0,1,100))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(0,1,101))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(0,1,-1))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(0,1,nil))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(0,1,{}))	=> ERR	s"q:1: bad argument #3 to 'replace_color' (field `color_sim` type error, integer expected)"
H(I():replace_color(0,1,true))	=> ERR	s"q:1: bad argument #3 to 'replace_color' (field `color_sim` type error, integer expected)"
H(I():replace_color(0,1,50))	=> 3: i40 | i30 | i1166515555
H(I():replace_color(0,1,50.0))	=> 3: i40 | i30 | i1166515555
H(I():replace_color('0','1'))	=> ERR	s"q:1: bad argument #1 to 'replace_color' (field `from` color type error, integer expected)"
H(I():replace_color(0,'0xff'))	=> ERR	s"q:1: bad argument #2 to 'replace_color' (field `to` color offset type error, integer expected)"
H(I():replace_color(0.5,1))	=> ERR	s"q:1: bad argument #-2 to 'replace_color' (number has no integer representation)"
H(I():replace_color(0,1.5))	=> ERR	s"q:1: bad argument #-2 to 'replace_color' (number has no integer representation)"
H(I():replace_color(0,0x1ffffff))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(0,-1))	=> 3: i40 | i30 | i1857256409
H(I():replace_color(nil,1))	=> ERR	s"q:1: bad argument #1 to 'replace_color' (field `from` color type error, integer expected)"
H(I():replace_color(0,1,90,'DE2000'))	=> ERR	s"q:1: bad argument #4 to 'replace_color' (number expected, got string)"
I():resize(20.5,15):size()	=> ERR	s"q:1: bad argument #1 to 'resize' (number has no integer representation)"
I():resize(20.0,15):size()	=> 2: i20 | i15
I():resize('20','15'):size()	=> 2: i20 | i15
(function() local m=I() local a=m:resize(20,15) return a==m,m:size() end)()	=> 3: true | i20 | i15
(function() local m=I() local a=m:crop(1,1,5,5) return a==m,m:size() end)()	=> 3: false | i40 | i30
(function() local m=I() local a=m:turn_left() return a==m,m:size() end)()	=> 3: true | i30 | i40
(function() local m=I() local a=m:binaryzation({{0,0x303030}}) return a==m,m:size() end)()	=> 3: true | i40 | i30
(function() local m=I() local a=m:replace_color(0,1) return a==m,m:size() end)()	=> 3: true | i40 | i30
(function() local m=I() local a=m:draw_image(W) return a==m,m:size() end)()	=> 3: true | i40 | i30
(function() local m=I() local a=m:cv_binaryzation() return a==m,m:size() end)()	=> 3: true | i40 | i30
(function() local m=I() local a=m:cv_resize(5,5) return a==m,m:size() end)()	=> 3: true | i5 | i5
getmetatable(I():qr_scan())	=> 1: nil
json.encode(I():qr_scan())	=> 1: s"{}"
]====])
block('img5', [====[
CS={0x000000,0x010101,0x101010,0x202020,0x303030,0x313131,0x404040,0x505050,0x808080,0xafafaf,0xcfcfcf,0xffffff,0xff0000,0x00ff00,0x0000ff,0x300000,0x003000,0x000030,0x123456,0x100000}
function R() local m=image.new(#CS,1) for i,c in ipairs(CS) do m:set_color(i-1,0,c) end return m end
function B(o) local m=R():binaryzation(o) local s='' for i=0,#CS-1 do local c,a=m:get_color(i,0) s=s..(c==0 and '.' or c==0xffffff and '#' or ('[%06x]'):format(c)) end return s end
function CB(v) local m=R():cv_binaryzation(v) local s='' for i=0,#CS-1 do local c=m:get_color(i,0) s=s..(c==0 and '.' or c==0xffffff and '#' or ('[%06x]'):format(c)) end return s end
]====], [====[
B({})	=> 1: s"...................."
B(5)	=> 1: s"..###############.#."
B(0)	=> 1: s".###################"
B('cx000000-303030')	=> 1: s"..........##........"
B('000000-303030')	=> 1: s"#####..........###.#"
B('000000')	=> 1: s"...................."
B('101010')	=> 1: s"...................."
B('cx101010')	=> 1: s"...................."
B('zz')	=> 1: s"...................."
B('')	=> 1: s"...................."
B('0-3158064')	=> 1: s"###.............####"
B('0-303030')	=> 1: s"#####..........###.#"
B('0-30')	=> 1: s"#................#.."
B('000000,303030')	=> 1: s"...................."
B('#000000-303030')	=> 1: s"..........##........"
B('303030-101010')	=> 1: s"...####............."
B('303030-101010,cfcfcf-101010')	=> 1: s"...####...#........."
B('303030-101010|cfcfcf-101010')	=> 1: s"...####...#........."
B('303030-101010;cfcfcf-101010')	=> 1: s"...................."
B('303030-101010 cfcfcf-101010')	=> 1: s"...................."
B(' 303030-101010 ')	=> 1: s"...####............."
B(' 303030 - 101010 ')	=> 1: s"...####............."
B('303030-101010-1')	=> 1: s"...................."
B('303030-')	=> 1: s"####################"
B('-101010')	=> 1: s"...........#........"
B('303030-zz')	=> 1: s"####################"
B('zz-101010')	=> 1: s"...........#........"
B('cf-10')	=> 1: s"...................."
B('123456-0')	=> 1: s"..................#."
B('123456')	=> 1: s"...................."
B('1193046-0')	=> 1: s"...................."
B('cx303030-101010')	=> 1: s"...........#........"
B('x303030-101010')	=> 1: s"...........#........"
B('ffffffff-101010')	=> 1: s"...........#........"
B('303030,cfcfcf-101010')	=> 1: s"..........#........."
B(,)	=> SYNTAX	q:1: unexpected symbol near ','
B('cfcfcf-101010,303030')	=> 1: s"..........#........."
B({'303030-101010'})	=> 1: s"...................."
B({{'303030-101010'}})	=> 1: s"...................."
B({{'303030','101010'}})	=> 1: s"...................."
B({{'a','b'}})	=> 1: s"...................."
B({{0x303030,'101010'}})	=> 1: s"....#..............."
B({{0x303030,'0x101010'}})	=> 1: s"....#..............."
B({{0x303030,'1052688'}})	=> 1: s"....#..............."
B({{'3158064',0x101010}})	=> 1: s"...................."
B({{'0x303030',0x101010}})	=> 1: s"...................."
B({{0x303030,'x'}})	=> 1: s"....#..............."
B({{0x303030}})	=> 1: s"....#..............."
B({{0x303030,{}}})	=> 1: s"....#..............."
B({{0x303030,true}})	=> 1: s"....#..............."
B({{true,0x101010}})	=> 1: s"...................."
B({{{},1}})	=> 1: s"...................."
B({0x303030})	=> 1: s"...................."
B({{0x303030,-1}})	=> 1: s"####################"
B({{0x303030,1.0}})	=> 1: s"....#..............."
B({csim_mode=true,{0,80}})	=> 1: s"###............###.#"
B({csim_mode=true,{0,'80'}})	=> 1: s"####################"
B({csim_mode=true,{0,'x'}})	=> 1: s"####################"
B({csim_mode=true,{0,90}})	=> 1: s"##.................#"
B({csim_mode=true,{0,'90'}})	=> 1: s"####################"
B({csim_mode=true,{0,100}})	=> 1: s"#..................."
B({csim_mode=true,{0,0}})	=> 1: s"####################"
B({csim_mode=true,{0}})	=> 1: s"####################"
B({csim_mode=1,{0,80}})	=> 1: s"#................#.."
B({csim_mode=0,{0,80}})	=> 1: s"#................#.."
B({csim_mode=false,{0,80}})	=> 1: s"#................#.."
B({csim_mode='true',{0,80}})	=> 1: s"#................#.."
B({white_background=1,{0,0x303030}})	=> 1: s"#####..........###.#"
B({white_background='x',{0,0x303030}})	=> 1: s"#####..........###.#"
B({white_background=false,{0,0x303030}})	=> 1: s"#####..........###.#"
CB(nil)	=> 1: s"........####.#......"
CB(0)	=> 1: s".###################"
CB('0')	=> 1: s"........####.#......"
CB(100)	=> 1: s"........####.#......"
CB('100')	=> 1: s"........####.#......"
CB(100.5)	=> 1: s"........####.#......"
CB(100.99)	=> 1: s"........####.#......"
CB('100.5')	=> 1: s"........####.#......"
CB(-1)	=> 1: s"####################"
CB('-1')	=> 1: s"........####.#......"
CB(255)	=> 1: s"...................."
CB('255')	=> 1: s"........####.#......"
CB(256)	=> 1: s"...................."
CB(0/0)	=> 1: s".###################"
CB(1/0)	=> 1: s"...................."
CB(60)	=> 1: s"......########......"
CB('60')	=> 1: s"........####.#......"
CB(1)	=> 1: s"..##################"
CB(2)	=> 1: s"..##################"
]====])
block('img6', [====[
local m=image.new(8,8) for y=0,7 do for x=0,7 do m:set_color(x,y,0x061006) end end M=m
]====], [====[
M:is_colors({{1,1,397318}})	=> 1: true
M:is_color(1,1,397318)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,397318}})	=> 2: i0 | i0
M:is_colors({{1,1,397574}})	=> 1: true
M:is_color(1,1,397574)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,397574}})	=> 2: i-1 | i-1
M:is_colors({{1,1,397830}})	=> 1: true
M:is_color(1,1,397830)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,397830}})	=> 2: i-1 | i-1
M:is_colors({{1,1,398086}})	=> 1: true
M:is_color(1,1,398086)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,398086}})	=> 2: i-1 | i-1
M:is_colors({{1,1,398342}})	=> 1: true
M:is_color(1,1,398342)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,398342}})	=> 2: i-1 | i-1
M:is_colors({{1,1,398598}})	=> 1: true
M:is_color(1,1,398598)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,398598}})	=> 2: i-1 | i-1
M:is_colors({{1,1,398854}})	=> 1: true
M:is_color(1,1,398854)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,398854}})	=> 2: i-1 | i-1
M:is_colors({{1,1,399110}})	=> 1: true
M:is_color(1,1,399110)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,399110}})	=> 2: i-1 | i-1
M:is_colors({{1,1,399366}})	=> 1: true
M:is_color(1,1,399366)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,399366}})	=> 2: i-1 | i-1
M:is_colors({{1,1,399622}})	=> 1: true
M:is_color(1,1,399622)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,399622}})	=> 2: i-1 | i-1
M:is_colors({{1,1,399878}})	=> 1: true
M:is_color(1,1,399878)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,399878}})	=> 2: i-1 | i-1
M:is_colors({{1,1,400134}})	=> 1: true
M:is_color(1,1,400134)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,400134}})	=> 2: i-1 | i-1
M:is_colors({{1,1,400390}})	=> 1: true
M:is_color(1,1,400390)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:find_color({{0,0,400390}})	=> 2: i-1 | i-1
M:is_colors({{1,1,397830}},100)	=> 1: true
M:is_colors({{1,1,528904,100}})	=> 1: false
M:is_color(1,1,397320,100)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,397830}},99)	=> 1: true
M:is_colors({{1,1,528904,99}})	=> 1: false
M:is_color(1,1,397320,99)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,397830}},98)	=> 1: true
M:is_colors({{1,1,528904,98}})	=> 1: true
M:is_color(1,1,397320,98)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,397830}},97)	=> 1: true
M:is_colors({{1,1,528904,97}})	=> 1: true
M:is_color(1,1,397320,97)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,397830}},95)	=> 1: true
M:is_colors({{1,1,528904,95}})	=> 1: true
M:is_color(1,1,397320,95)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,397830}},90)	=> 1: true
M:is_colors({{1,1,528904,90}})	=> 1: true
M:is_color(1,1,397320,90)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},100)	=> 1: false
M:is_colors({{1,1,726283,100}})	=> 1: false
M:is_color(1,1,397323,100)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},99)	=> 1: false
M:is_colors({{1,1,726283,99}})	=> 1: false
M:is_color(1,1,397323,99)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},98)	=> 1: true
M:is_colors({{1,1,726283,98}})	=> 1: false
M:is_color(1,1,397323,98)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},97)	=> 1: true
M:is_colors({{1,1,726283,97}})	=> 1: false
M:is_color(1,1,397323,97)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},95)	=> 1: true
M:is_colors({{1,1,726283,95}})	=> 1: true
M:is_color(1,1,397323,95)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398598}},90)	=> 1: true
M:is_colors({{1,1,726283,90}})	=> 1: true
M:is_color(1,1,397323,90)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},100)	=> 1: false
M:is_colors({{1,1,923662,100}})	=> 1: false
M:is_color(1,1,397326,100)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},99)	=> 1: false
M:is_colors({{1,1,923662,99}})	=> 1: false
M:is_color(1,1,397326,99)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},98)	=> 1: false
M:is_colors({{1,1,923662,98}})	=> 1: false
M:is_color(1,1,397326,98)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},97)	=> 1: true
M:is_colors({{1,1,923662,97}})	=> 1: false
M:is_color(1,1,397326,97)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},95)	=> 1: true
M:is_colors({{1,1,923662,95}})	=> 1: false
M:is_color(1,1,397326,95)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,399366}},90)	=> 1: true
M:is_colors({{1,1,923662,90}})	=> 1: true
M:is_color(1,1,397326,90)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},100)	=> 1: false
M:is_colors({{1,1,1121041,100}})	=> 1: false
M:is_color(1,1,397329,100)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},99)	=> 1: false
M:is_colors({{1,1,1121041,99}})	=> 1: false
M:is_color(1,1,397329,99)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},98)	=> 1: false
M:is_colors({{1,1,1121041,98}})	=> 1: false
M:is_color(1,1,397329,98)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},97)	=> 1: false
M:is_colors({{1,1,1121041,97}})	=> 1: false
M:is_color(1,1,397329,97)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},95)	=> 1: true
M:is_colors({{1,1,1121041,95}})	=> 1: false
M:is_color(1,1,397329,95)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400134}},90)	=> 1: true
M:is_colors({{1,1,1121041,90}})	=> 1: false
M:is_color(1,1,397329,90)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},100)	=> 1: false
M:is_colors({{1,1,1318420,100}})	=> 1: false
M:is_color(1,1,397332,100)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},99)	=> 1: false
M:is_colors({{1,1,1318420,99}})	=> 1: false
M:is_color(1,1,397332,99)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},98)	=> 1: false
M:is_colors({{1,1,1318420,98}})	=> 1: false
M:is_color(1,1,397332,98)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},97)	=> 1: false
M:is_colors({{1,1,1318420,97}})	=> 1: false
M:is_color(1,1,397332,97)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},95)	=> 1: true
M:is_colors({{1,1,1318420,95}})	=> 1: false
M:is_color(1,1,397332,95)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,400902}},90)	=> 1: true
M:is_colors({{1,1,1318420,90}})	=> 1: false
M:is_color(1,1,397332,90)	=> ERR	s"q:1: bad argument #1 to 'is_color' (table as {{x:integer, y:integer, color:integer[, color_sim:integer]}, ...} expected)"
M:is_colors({{1,1,398342},{5,5,0},max_miss=1})	=> 1: true
M:is_colors({max_miss=0,{1,1,0x061006},{5,5,0}})	=> 1: true
M:is_colors({max_miss='1',{1,1,0x061006},{5,5,0}})	=> 1: true
M:is_colors({max_miss=-1,{1,1,0x061006}})	=> 1: true
M:is_colors({max_miss=5,{1,1,1},{5,5,0}})	=> 1: true
M:is_colors({1,2,3})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, color:integer[, color_sim:integer]} expected got number)"
M:is_colors({{'1','2','398342'}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {*x:integer*, y:integer, color:integer[, color_sim:integer]} expected got {*x:string*, y:?, color:?[, color_sim:?]})"
M:is_colors({{1,'2',3}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, *y:integer*, color:integer[, color_sim:integer]} expected got {1, *y:string*, color:?[, color_sim:?]})"
M:is_colors({{1,2,'3'}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 2, *color:string*[, color_sim:?]})"
M:is_colors({{1,2,3,'4'}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, color:integer[, *color_sim:integer*]} expected got {1, 2, 0x000003, *color_sim:string*})"
M:is_colors({{1,2,3,{}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, color:integer[, *color_sim:integer*]} expected got {1, 2, 0x000003, *color_sim:table*})"
M:is_colors({{1.5,2,3}})	=> ERR	s"q:1: bad argument #-2 to 'is_colors' (number has no integer representation)"
M:is_colors({{1,2}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 2, *color:nil*[, color_sim:?]})"
M:is_colors({{1}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, *y:integer*, color:integer[, color_sim:integer]} expected got {1, *y:nil*, color:?[, color_sim:?]})"
M:is_colors({{}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {*x:integer*, y:integer, color:integer[, color_sim:integer]} expected got {*x:nil*, y:?, color:?[, color_sim:?]})"
M:is_colors({{1,1,0x061006},{'1',1,0}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [2] type error, table as {*x:integer*, y:integer, color:integer[, color_sim:integer]} expected got {*x:string*, y:?, color:?[, color_sim:?]})"
M:is_colors({{1,1,0x061006},5})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [2] type error, table as {x:integer, y:integer, color:integer[, color_sim:integer]} expected got number)"
M:is_colors({5})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, color:integer[, color_sim:integer]} expected got number)"
M:is_colors({'x'})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, color:integer[, color_sim:integer]} expected got string)"
M:is_colors({{nil,1,1}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {*x:integer*, y:integer, color:integer[, color_sim:integer]} expected got {*x:nil*, y:?, color:?[, color_sim:?]})"
M:is_colors({{1,1,0x061006},{1,1,true}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [2] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:boolean*[, color_sim:?]})"
M:is_colors({{1,1,{0x061006,0x010101}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{0x061106,0x010101}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{0x061206,0x010101}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{0x061206}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{'x'}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,{0x061206,'x'}}})	=> ERR	s"q:1: bad argument #1 to 'is_colors' (index [1] type error, table as {x:integer, y:integer, *color:integer*[, color_sim:integer]} expected got {1, 1, *color:table*[, color_sim:?]})"
M:is_colors({{1,1,0x061006,100,5}})	=> 1: true
M:is_colors({{1,1,0x061006,99.5}})	=> ERR	s"q:1: bad argument #-2 to 'is_colors' (number has no integer representation)"
M:is_colors({{8,8,0}})	=> 1: true
M:is_colors({{7,7,0x061006}})	=> 1: true
M:is_colors({{-1,0,0}})	=> 1: true
M:is_colors({csim_algorithm='DE2000',{1,1,0x071006,95}})	=> 1: true
M:is_colors({csim_algorithm='nope',{1,1,0x071006,95}})	=> 1: true
M:is_colors({xy_tolerance=1,{1,1,0x061006}})	=> 1: true
M:is_colors({xy_tolerance='x',{1,1,0x061006}})	=> 1: true
M:is_colors({csim=90,{1,1,0x091006}})	=> 1: true
]====])
block('img8', [====[
local seed=7 local function rnd(n) seed=(seed*1103515245+12345)%2147483648 return seed//65536%n end
BG=image.new(60,50) for y=0,49 do for x=0,59 do BG:set_color(x,y,rnd(256)*65536+rnd(256)*256+rnd(256)) end end
T1=BG:crop(20,15,32,25) T2=T1:copy() T2:set_color(3,3,0) T2:set_color(4,4,0xffffff) T3=T1:copy() for i=0,9 do for j=0,5 do T3:set_color(j,i,rnd(16777216)) end end
BG:draw_image(T2,{left=2,top=3}) BIG=image.new(80,80) FL=image.new(5,5) MK=image.new(12,10) for y=0,9 do for x=0,11 do MK:set_color(x,y,x>5 and 0xffffff or 0) end end
function H(m) local w,h=m:size() local s=5381 for y=0,h-1 do for x=0,w-1 do local c,a=m:get_color(x,y) s=(s*33+c*3+(a or 0))%4294967296 end end return w,h,s end
]====], [====[
BG:find_image(T1)	=> 2: i20 | i15
BG:find_image(T1,95)	=> 2: i20 | i15
BG:find_image(T1,'95')	=> 2: i20 | i15
BG:find_image(T1,100)	=> 2: i20 | i15
BG:find_image(T1,0)	=> 2: i20 | i15
BG:find_image(T1,-1)	=> 2: i20 | i15
BG:find_image(T1,50,0,0,10,10)	=> 2: i-1 | i-1
BG:find_image(T1,95,20,15,32,25)	=> 2: i20 | i15
BG:find_image(T1,95,21,15,32,25)	=> 2: i-1 | i-1
BG:find_image(T1,95,20,15,31,24)	=> 2: i-1 | i-1
BG:find_image(T1,95,0,0,60,50)	=> 2: i20 | i15
BG:find_image(T2)	=> 2: i2 | i3
BG:find_image(T2,99)	=> 2: i2 | i3
BG:find_image(T3,50)	=> 2: i20 | i15
BG:find_image(T3,20)	=> 2: i20 | i15
BG:find_image(T3)	=> 2: i-1 | i-1
BG:find_image(BIG)	=> 2: i-1 | i-1
BG:find_image(BIG,0)	=> 2: i-1 | i-1
BG:find_image(FL)	=> 2: i-1 | i-1
BG:find_image(FL,0)	=> 2: i-1 | i-1
BG:find_image(FL,-100)	=> 2: i0 | i0
BG:find_image(T1,{})	=> 2: i20 | i15
BG:find_image(T1,{confidence_threshold=99.9})	=> 2: i20 | i15
BG:find_image(T1,{downscale=1})	=> 2: i20 | i15
BG:find_image(T1,{downscale=0})	=> 2: i-1 | i-1
BG:find_image(T1,{downscale=2})	=> 2: i20 | i15
BG:find_image(T1,{find_all=true},20,15,40,40)	=> 1: {[i1]={confidence=f100.0,x=i20,y=i15}}
BG:find_image(T1,{find_all=1})	=> ERR	s"q:1: bad argument #2(options.find_all) to method 'find_image' (opt.boolean expected, got integer)"
BG:find_image(T1,{confidence_threshold='x'})	=> ERR	s"q:1: bad argument #2(options.confidence_threshold) to method 'find_image' (opt.number.nil expected, got string)"
BG:find_image('x')	=> ERR	s"q:1: bad argument #1(image) to method 'find_image' (string.image expected, got invalid image data)"
BG:find_image('')	=> ERR	s"q:1: bad argument #1(image) to method 'find_image' (string.image expected, got invalid length base64 string)"
BG:find_image(T1,95,'a')	=> ERR	s"q:1: bad argument #3(start_x) to method 'find_image' (opt.integer.nil expected, got string)"
BG:find_image(T1,95,1.5,0,20,20)	=> ERR	s"q:1: bad argument #3(start_x) to method 'find_image' (opt.integer.nil expected, got float)"
BG:find_image(T1,95,nil,nil,40,40)	=> 2: i20 | i15
BG:cv_find_image(T1)	=> 3: i20 | i15 | f100.0
BG:cv_find_image(T2)	=> 3: i2 | i3 | f100.0
BG:cv_find_image(FL)	=> 3: i0 | i0 | f-100.0
BG:cv_find_image(BIG)	=> ERR	s"q:1: calling 'cv_find_image' on bad self (self width < template image width)"
BG:cv_find_image()	=> ERR	s"q:1: bad argument #1 to 'cv_find_image' (image_object expected, got no value)"
BG:cv_find_image(5)	=> ERR	s"q:1: bad argument #1 to 'cv_find_image' (image_object expected, got number)"
H(BG:copy():replace_color(0x808080,1,90,1))	=> 3: i60 | i50 | i2614607352
H(BG:copy():replace_color(0x808080,1,90,2))	=> 3: i60 | i50 | i4208328293
H(BG:copy():replace_color(0x808080,1,90,0))	=> 3: i60 | i50 | i1763699790
H(BG:copy():replace_color(0x808080,1,90,3))	=> 3: i60 | i50 | i1763699790
H(BG:copy():replace_color(0x808080,1,90,1.5))	=> ERR	s"q:1: bad argument #4 to 'replace_color' (number has no integer representation)"
H(BG:copy():replace_color(0x808080,1,90,nil))	=> 3: i60 | i50 | i1763699790
H(BG:copy():replace_color(0x808080,1,nil,1))	=> 3: i60 | i50 | i2416572693
H(BG:copy():replace_color(0x808080,1,80,1,5))	=> 3: i60 | i50 | i1739200134
H(BG:copy():replace_color(0x808080,1,80))	=> 3: i60 | i50 | i2121034498
H(BG:copy():replace_color(0x808080,1,70))	=> 3: i60 | i50 | i1035666008
H(BG:copy():replace_color(0x808080,1,70,1))	=> 3: i60 | i50 | i1454057075
H(BG:copy():replace_color(0x808080,1,70,2))	=> 3: i60 | i50 | i874953662
]====])
block('otp', [====[
X="otpauth://totp/Demo:cbbehav2?secret=JBSWY3DPEHPK3PXP&issuer=Demo&digits=6&period=30&algorithm=SHA1" N="otpauth://totp/Demo:cbbehav2?issuer=Demo"
]====], [====[
utils.totp_next(0,X)	=> 1: s"282760"
utils.totp_next(0,X,5)	=> 1: s"328482"
utils.totp_next(0,X,'x')	=> 1: s"328482"
utils.totp_next(0,X,'JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,X,'')	=> 1: s"282760"
utils.totp_next(0,X,nil)	=> 1: s"282760"
utils.totp_next(0,X,{})	=> ERR	s"q:1: bad argument #3 to 'totp_next' (string expected, got table)"
utils.totp_next(0,N)	=> 2: nil | s"missing secret"
utils.totp_next(0,N,'JBSWY3DPEHPK3PXP')	=> 1: s"282760"
utils.totp_next(0,N,5)	=> 1: s"328482"
utils.totp_next(0,N,'!!')	=> 2: nil | s"invalid base32 secret"
utils.totp_next(60,X)	=> 1: s"602287"
utils.totp_next(60,X,'JBSWY3DP')	=> 1: s"268349"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=jbswy3dp')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSW Y3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?secret=JBSW%20Y3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSW-Y3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3D=')	=> 1: s"812822"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3D')	=> 1: s"812822"
utils.totp_next(0,'otpauth://totp/a?secret=J')	=> 1: s"328482"
utils.totp_next(0,'otpauth://totp/a?secret=JB')	=> 1: s"049242"
utils.totp_next(0,'otpauth://totp/a?secret=JBS1')	=> 2: nil | s"invalid base32 secret"
utils.totp_next(0,'otpauth://totp/a?secret=')	=> 2: nil | s"missing secret"
utils.totp_next(0,'otpauth://totp/a?secret==')	=> 1: s"328482"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP====')	=> 1: s"050147"
utils.totp_next(0,'otpauth://TOTP/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'OTPAUTH://totp/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth:totp/a?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'http://totp/a?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,' otpauth://totp/a?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=0')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=1')	=> 1: s"7"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=8')	=> 1: s"05252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=9')	=> 1: s"005252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=10')	=> 1: s"0005252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=11')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=x')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=6.5')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=-1')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&period=0')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&period=60')	=> 1: s"409098"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&period=x')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&period=-5')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&algorithm=sha256')	=> 1: s"261276"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&algorithm=SHA512')	=> 1: s"682746"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&algorithm=md5')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&algorithm=HmacSHA256')	=> 1: s"252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&DIGITS=8')	=> 1: s"05252187"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&Period=60')	=> 1: s"409098"
utils.totp_next(90,'otpauth://totp/a?secret=JBSWY3DP&digits=8&digits=7')	=> 1: s"5252187"
utils.totp_next(0,'otpauth://totp/a?SECRET=JBSWY3DP')	=> 1: s"050147"
]====])
block('otp2', [====[

]====], [====[
utils.totp_next(0,'otpauth://totp/aéb?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=é&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a|b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=|&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a{b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer={&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a}b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=}&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a<b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=<&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a"b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer="&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a^b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=^&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a`b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=`&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a\\b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=\\&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a[b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=[&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a]b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=]&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a#b?secret=JBSWY3DP')	=> 2: nil | s"missing secret"
utils.totp_next(0,'otpauth://totp/a?issuer=#&secret=JBSWY3DP')	=> 2: nil | s"missing secret"
utils.totp_next(0,'otpauth://totp/a%b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=%&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a%zzb?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=%zz&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a+b?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?issuer=+&secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a\tb?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=\t&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a中b?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?issuer=中&secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp/a?secret=JBSW+Y3DP')	=> 2: nil | s"invalid base32 secret"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP#x')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?x&secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://user@totp/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp:80/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&secret=JB')	=> 1: s"049242"
]====])
block('ut2', [====[

]====], [====[
getStrNum('�')	=> 2: nil | i1
getStrNum('a�b')	=> 2: nil | i2
getStrNum('é中')	=> 1: i2
getStrNum('abc',2)	=> 1: i2
getStrNum('abc',2,2)	=> 1: i1
getStrNum('abc',-1)	=> 1: i1
getStrNum('abc',5)	=> ERR	s"q:1: bad argument #2 to 'getStrNum' (initial position out of string)"
getStrNum('abc',1,9)	=> ERR	s"q:1: bad argument #3 to 'getStrNum' (final position out of string)"
getStrNum('é',2)	=> 2: nil | i2
getStrNum('abc',nil,2)	=> 1: i2
getStrNum('�',1,1,true)	=> 2: nil | i1
getStrNum('abc',1.5)	=> ERR	s"q:1: bad argument #2 to 'getStrNum' (number has no integer representation)"
getmetatable(path_components('a/b'))==json.array_mt	=> 1: true
getmetatable(string.path_components('a/b'))==json.array_mt	=> ERR	s"q:1: attempt to call a nil value (field 'path_components')"
('a/b'):path_components()	=> ERR	s"q:1: attempt to call a nil value (method 'path_components')"
jsonEncode(nil,nil)	=> ERR	s"q:1: bad argument #1 to 'jsonEncode' (expected 1 argument)"
jsonEncode(json.null)	=> 1: s"null"
jsonDecode('1',2)	=> 1: i1
json.decode('1',2)	=> 1: i1
json.decode('1',false)	=> 1: i1
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP#x#y')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp:x/a?secret=JBSWY3DP')	=> 2: nil | s"invalid otpauth totp url"
utils.totp_next(0,'otpauth://totp:/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://u:p@totp/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://to%74p/a?secret=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp#?secret=JBSWY3DP')	=> 2: nil | s"missing secret"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP?')	=> 2: nil | s"invalid base32 secret"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&digits=')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&digits=+8')	=> 1: s"65050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&digits=%208')	=> 1: s"65050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&digits=0x8')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JBSWY3DP&digits=8.0')	=> 1: s"65050147"
utils.totp_next(0,'otpauth://totp/a?secret')	=> 2: nil | s"missing secret"
utils.totp_next(0,'otpauth://totp/a?sec%72et=JBSWY3DP')	=> 1: s"050147"
utils.totp_next(0,'otpauth://totp/a?secret=JB%0ASWY3DP')	=> 2: nil | s"invalid base32 secret"
]====])
block('rs1', [====[
function E1() local m=image.new(16,1) for x=0,15 do m:set_color(x,0,x==8 and 0xffffff or 0) end return m end
function L(m) local w,h=m:size() local s={} for y=0,h-1 do for x=0,w-1 do s[#s+1]=('%02x'):format(m:get_color(x,y)&255) end end return table.concat(s) end
function E2() local m=image.new(16,1) for x=0,15 do m:set_color(x,0,x>=8 and 0xffffff or 0) end return m end
]====], [====[
L(E1():resize(8,1))	=> 1: s"0001002372000400"
L(E1():resize(12,1))	=> 1: s"000000000016ba0004000000"
L(E1():resize(15,1))	=> 1: s"000000000006009b89000500000000"
L(E1():resize(17,1))	=> 1: s"0000000002001500a0b400140002000000"
L(E1():resize(24,1))	=> 1: s"0000000000000200080e0030f2a000001500000200000000"
L(E1():resize(32,1))	=> 1: s"00000000000000010200000c1200004ae5e54a0000120c000002010000000000"
L(E1():resize(64,1))	=> 1: s"000000000000000000000000000000010202000000000611150b000000002275c6f8f8c67522000000000b151106000000000202010000000000000000000000"
L(E1():resize(3,1))	=> 1: s"002f04"
L(E2():resize(8,1))	=> 1: s"0001000ef1fffeff"
L(E2():resize(12,1))	=> 1: s"000000000008f7ffffffffff"
L(E2():resize(32,1))	=> 1: s"0000000000000001020000080c000037c8fffff3f7fffffdfeffffffffffffff"
L(E2():resize(5,1))	=> 1: s"040080fffb"
L(E1():resize(16,2))	=> 1: s"0000000000000000ff000000000000000000000000000000ff00000000000000"
L(E1():resize(32,2))	=> 1: s"00000000000000010200000c1200004ae5e54a0000120c00000201000000000000000000000000010200000c1200004ae5e54a0000120c000002010000000000"
]====])
block('rs3', [====[
function L(m) local w,h=m:size() local s={} for y=0,h-1 do for x=0,w-1 do s[#s+1]=('%02x'):format(m:get_color(x,y)&255) end end return table.concat(s) end
function V(n,h) local m=image.new(n,h) for y=0,h-1 do for x=0,n-1 do m:set_color(x,y,x==n//2 and 0xffffff or 0) end end return m end
]====], [====[
L(V(9,1):resize(6,2))	=> 1: s"0e006b6b000e0e006b6b000e"
L(V(9,1):resize(6,1))	=> 1: s"040068680004"
L(V(18,1):resize(12,2))	=> 1: s"00000005001fa2000900010000000005001fa20009000100"
L(V(18,1):resize(12,1))	=> 1: s"00000001001da20004000000"
L(V(9,1):resize(3,2))	=> 1: s"005500005500"
L(V(9,1):resize(7,2))	=> 1: s"000001c7010000000001c7010000"
L(V(9,1):resize(4,2))	=> 1: s"0047470000474700"
L(V(10,1):resize(6,2))	=> 1: s"0600238f00090600238f0009"
L(V(16,1):resize(8,2))	=> 1: s"00060025720009000006002572000900"
L(V(27,1):resize(18,2))	=> 1: s"0000000001000e006b6b000e0001000000000000000001000e006b6b000e000100000000"
L(V(30,1):resize(20,2))	=> 1: s"0000000000000005001fa20009000100000000000000000000000005001fa2000900010000000000"
L(V(9,2):resize(6,2))	=> 1: s"040068680004040068680004"
L(V(9,2):resize(6,3))	=> 1: s"0e006b6b000e0e006b6b000e0e006b6b000e"
L(V(40,1):resize(30,1))	=> 1: s"000000000000000000000000000016ba0004000000000000000000000000"
]====])
block('thr2', [====[
K='cb_behav2_k' L={} LOG=function(x) L[#L+1]=tostring(x) end
]====], [====[
thread.wait()	=> ERR	s"q:1: bad argument #1(thread_id) to field 'wait' (number expected, got no value)"
thread.wait(nil)	=> ERR	s"q:1: bad argument #1(thread_id) to field 'wait' (number expected, got nil)"
thread.wait(true)	=> ERR	s"q:1: bad argument #1(thread_id) to field 'wait' (number expected, got boolean)"
thread.wait({})	=> ERR	s"q:1: bad argument #1(thread_id) to field 'wait' (number expected, got table)"
thread.wait('x')	=> ERR	s"q:1: bad argument #1(thread_id) to field 'wait' (number expected, got string)"
thread.register_event()	=> ERR	s"q:1: bad argument #1(event_name) to field 'register_event' (string expected, got no value)"
thread.register_event(nil)	=> ERR	s"q:1: bad argument #1(event_name) to field 'register_event' (string expected, got nil)"
thread.register_event(true)	=> ERR	s"q:1: bad argument #1(event_name) to field 'register_event' (string expected, got boolean)"
thread.register_event({})	=> ERR	s"q:1: bad argument #1(event_name) to field 'register_event' (string expected, got table)"
thread.register_event('x')	=> ERR	s"q:1: bad argument #2(callback) to field 'register_event' (function expected, got no value)"
thread.unregister_event()	=> ERR	s"q:1: bad argument #1(event_name) to field 'unregister_event' (string expected, got no value)"
thread.unregister_event(nil)	=> ERR	s"q:1: bad argument #1(event_name) to field 'unregister_event' (string expected, got nil)"
thread.unregister_event(true)	=> ERR	s"q:1: bad argument #1(event_name) to field 'unregister_event' (string expected, got boolean)"
thread.unregister_event({})	=> ERR	s"q:1: bad argument #1(event_name) to field 'unregister_event' (string expected, got table)"
thread.unregister_event('x')	=> ERR	s"q:1: bad argument #2 to field 'unregister_event' (number expected, got no value)"
thread.timer_start()	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got no value)"
thread.timer_start(nil)	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got nil)"
thread.timer_start(true)	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got boolean)"
thread.timer_start({})	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got table)"
thread.timer_start('x')	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got string)"
thread.current_id()	=> 1: i1
thread.current_id(1)	=> 1: i1
thread.disabled()	=> 1: false
thread.wait(9999)	=> 1: true
thread.wait(9999,0.1)	=> 1: true
thread.kill(9999)	=> 1: false
thread.kill('9999')	=> ERR	s"q:1: bad argument #1(thread_id) to field 'kill' (number expected, got string)"
thread.wait(1.5)	=> 1: true
thread.timer_stop(9999)	=> 1: false
thread.timer_stop('x')	=> ERR	s"q:1: bad argument #1(thread_id) to field 'timer_stop' (number expected, got string)"
thread.timer_stop({})	=> ERR	s"q:1: bad argument #1(thread_id) to field 'timer_stop' (number expected, got table)"
thread.unregister_event('cb_none',1)	=> 0: 
thread.unregister_event('cb_none')	=> ERR	s"q:1: bad argument #2 to field 'unregister_event' (number expected, got no value)"
thread.unregister_event('cb_none','x')	=> ERR	s"q:1: bad argument #2 to field 'unregister_event' (number expected, got string)"
thread.register_event('cb_none')	=> ERR	s"q:1: bad argument #2(callback) to field 'register_event' (function expected, got no value)"
thread.register_event('cb_none',5)	=> ERR	s"q:1: bad argument #2(callback) to field 'register_event' (function expected, got number)"
(function() local n=0 local t=thread.timer_start('0.05',function() n=n+1 end) sys.msleep(300) return n end)()	=> ERR	s"q:1: bad argument #1(time) to field 'timer_start' (number expected, got string)"
coroutine.isyieldable()	=> 1: true
select(2,coroutine.running())	=> 1: false
thread.yield()	=> 0: 
type(thread.sleep)	=> 1: s"function"
proc_put()	=> ERR	s"q:1: bad argument #1 to 'proc_put' (string expected, got no value)"
proc_put(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_put' (string expected, got nil)"
proc_put(true)	=> ERR	s"q:1: bad argument #1 to 'proc_put' (string expected, got boolean)"
proc_put({})	=> ERR	s"q:1: bad argument #1 to 'proc_put' (string expected, got table)"
proc_get()	=> ERR	s"q:1: bad argument #1 to 'proc_get' (string expected, got no value)"
proc_get(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_get' (string expected, got nil)"
proc_get(true)	=> ERR	s"q:1: bad argument #1 to 'proc_get' (string expected, got boolean)"
proc_get({})	=> ERR	s"q:1: bad argument #1 to 'proc_get' (string expected, got table)"
proc_take()	=> ERR	s"q:1: bad argument #1 to 'proc_take' (string expected, got no value)"
proc_take(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_take' (string expected, got nil)"
proc_take(true)	=> ERR	s"q:1: bad argument #1 to 'proc_take' (string expected, got boolean)"
proc_take({})	=> ERR	s"q:1: bad argument #1 to 'proc_take' (string expected, got table)"
proc_queue_push()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push' (string expected, got no value)"
proc_queue_push(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push' (string expected, got nil)"
proc_queue_push(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push' (string expected, got boolean)"
proc_queue_push({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push' (string expected, got table)"
proc_queue_push_front()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push_front' (string expected, got no value)"
proc_queue_push_front(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_push_front' (string expected, got nil)"
proc_queue_pop()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop' (string expected, got no value)"
proc_queue_pop(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop' (string expected, got nil)"
proc_queue_pop(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop' (string expected, got boolean)"
proc_queue_pop({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop' (string expected, got table)"
proc_queue_pop_back()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_back' (string expected, got no value)"
proc_queue_pop_back(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_back' (string expected, got nil)"
proc_queue_pop_back(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_back' (string expected, got boolean)"
proc_queue_pop_back({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_back' (string expected, got table)"
proc_queue_clear()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_clear' (string expected, got no value)"
proc_queue_clear(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_clear' (string expected, got nil)"
proc_queue_clear(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_clear' (string expected, got boolean)"
proc_queue_clear({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_clear' (string expected, got table)"
proc_queue_size()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_size' (string expected, got no value)"
proc_queue_size(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_size' (string expected, got nil)"
proc_queue_size(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_size' (string expected, got boolean)"
proc_queue_size({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_size' (string expected, got table)"
proc_queue_read()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_read' (string expected, got no value)"
proc_queue_read(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_read' (string expected, got nil)"
proc_queue_read(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_read' (string expected, got boolean)"
proc_queue_read({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_read' (string expected, got table)"
proc_queue_count_value()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_count_value' (string expected, got no value)"
proc_queue_count_value(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_count_value' (string expected, got nil)"
proc_queue_count_value(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_count_value' (string expected, got boolean)"
proc_queue_count_value({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_count_value' (string expected, got table)"
proc_queue_pop_value()	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_value' (string expected, got no value)"
proc_queue_pop_value(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_value' (string expected, got nil)"
proc_queue_pop_value(true)	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_value' (string expected, got boolean)"
proc_queue_pop_value({})	=> ERR	s"q:1: bad argument #1 to 'proc_queue_pop_value' (string expected, got table)"
proc_dict_run()	=> ERR	s"q:1: bad argument #1 to 'proc_dict_run' (string expected, got no value)"
proc_dict_run(nil)	=> ERR	s"q:1: bad argument #1 to 'proc_dict_run' (string expected, got nil)"
proc_dict_run(true)	=> ERR	s"q:1: bad argument #1 to 'proc_dict_run' (string expected, got boolean)"
proc_dict_run({})	=> ERR	s"q:1: bad argument #1 to 'proc_dict_run' (string expected, got table)"
proc_get(K)	=> 1: s""
proc_put(K,'a')	=> 1: s""
proc_get(K)	=> 1: s"a"
proc_put(K,'b')	=> 1: s"a"
proc_get(K,1)	=> 1: s"b"
proc_put(K,5)	=> 1: s"b"
proc_get(K)	=> 1: s"5"
proc_put(K,1.5)	=> 1: s"5"
proc_get(K)	=> 1: s"1.5"
proc_put(K,true)	=> ERR	s"q:1: bad argument #2 to 'proc_put' (string expected, got boolean)"
proc_put(K,{})	=> ERR	s"q:1: bad argument #2 to 'proc_put' (string expected, got table)"
proc_put(K,'x\0y')	=> 1: s"1.5"
proc_get(K)	=> 1: s"x\0y"
proc_take(K)	=> 1: s"x\0y"
proc_take(K)	=> 1: s""
proc_put(K,'')	=> 1: s""
proc_get(K)	=> 1: s""
proc_put(K,nil)	=> 1: s""
proc_put(K)	=> 1: s""
proc_get(K)	=> 1: s""
proc_put(5,6)	=> 1: s""
proc_get('5')	=> 1: s"6"
proc_put('5','')	=> 1: s"6"
proc_queue_size(K)	=> 1: i0
proc_queue_push(K,'a')	=> 1: i1
proc_queue_push(K,'b')	=> 1: i2
proc_queue_push(K,'a')	=> 1: i3
proc_queue_push(K,5)	=> 1: i4
proc_queue_push(K,{})	=> ERR	s"q:1: bad argument #2 to 'proc_queue_push' (string expected, got table)"
proc_queue_push(K,nil)	=> ERR	s"q:1: bad argument #2 to 'proc_queue_push' (string expected, got nil)"
proc_queue_push(K)	=> ERR	s"q:1: bad argument #2 to 'proc_queue_push' (string expected, got no value)"
proc_queue_size(K)	=> 1: i4
proc_queue_read(K)	=> 1: {[i1]=s"a",[i2]=s"b",[i3]=s"a",[i4]=s"5"}
proc_queue_count_value(K,'a')	=> 1: i2
proc_queue_count_value(K,'zz')	=> 1: i0
proc_queue_count_value(K)	=> ERR	s"q:1: bad argument #2 to 'proc_queue_count_value' (string expected, got no value)"
proc_queue_pop_value(K,'a')	=> 1: i2
proc_queue_pop_value(K,'zz')	=> 1: i0
proc_queue_size(K)	=> 1: i2
proc_queue_pop(K)	=> 1: s"b"
proc_queue_pop_back(K)	=> 1: s"5"
proc_queue_pop(K)	=> 1: s""
proc_queue_pop(K)	=> 1: s""
proc_queue_pop_back(K)	=> 1: s""
proc_queue_push_front(K,'1')	=> 1: i1
proc_queue_push_front(K,'2')	=> 1: i2
proc_queue_read(K)	=> 1: {[i1]=s"2",[i2]=s"1"}
proc_queue_pop_front(K)	=> 1: s"2"
proc_queue_clear(K)	=> 1: {[i1]=s"1"}
proc_queue_clear(K)	=> 1: {}
proc_queue_read(K)	=> 1: {}
proc_queue_size(K)	=> 1: i0
proc_queue_push(K,'')	=> 1: i0
proc_queue_size(K)	=> 1: i0
proc_queue_pop(K)	=> 1: s""
proc_queue_push(K,'x',1)	=> 1: i1
proc_queue_push(K,'y',1)	=> 1: i1
proc_queue_read(K)	=> 1: {[i1]=s"y"}
proc_queue_clear(K)	=> 1: {[i1]=s"y"}
proc_dict_run(K,function(d) return type(d) end)	=> 2: nil | s"[string \"proc_dict_run\"]:1: syntax error near <eof>"
proc_dict_run(K,5)	=> 2: nil | s"[string \"proc_dict_run\"]:1: syntax error near <eof>"
proc_queue_clear(K)	=> 1: {}
proc_take(K)	=> 1: s""
]====])
assert(#bad == 0, #bad .. ' of ' .. total .. ' answers differ from the original:\n' .. table.concat(bad, '\n', 1, math.min(#bad, 20)))
print(('observed_behav2: %d answers as the original'):format(total))

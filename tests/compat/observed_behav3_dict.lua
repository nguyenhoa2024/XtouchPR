-- Calls and answers recorded from the newest original (XXTouch 1.3.8-20261225, 27 Dec 2026). Generated from those recordings: do not change an answer to make the test pass.
-- One line per call: code, tab, answer as Q prints it. Only calls that compute or read, and files of this test's own folder; the lines of a block depend on each other.
local function S(v,d) d=d or 0 local t=type(v)
 if t=='string' then if #v>300 then return ('str#%d:%s'):format(#v,(v:sub(1,60):gsub('[^\32-\126]','.'))) end return 's'..('%q'):format(v):gsub('\\\n','\\n'):gsub('[^\32-\126]',function(c) return ('\\x%02x'):format(c:byte()) end)
 elseif t=='number' then return (math.type(v)=='integer' and 'i' or 'f')..tostring(v)
 elseif t=='boolean' or t=='nil' then return tostring(v)
 elseif t=='table' then if d>3 then return '{..}' end local k={} for a in next,v do k[#k+1]=a end
  table.sort(k,function(a,b) if type(a)==type(b) and (type(a)=='number' or type(a)=='string') then return a<b end return type(a)..tostring(a)<type(b)..tostring(b) end)
  local o={} for i=1,math.min(#k,40) do o[i]=(type(k[i])=='string' and k[i] or '['..S(k[i],9)..']')..'='..S(v[k[i]],d+1) end
  return '{'..(#k>40 and '#'..#k..':' or '')..table.concat(o,',')..'}'..(getmetatable(v) and (rawequal(getmetatable(v),json.array_mt) and '+A' or rawequal(getmetatable(v),json.empty_array_mt) and '+E' or '+mt') or '')
 else return t..':'..tostring(v) end end
local function run(c) local f,e=load('local __r = table.pack('..c..') return __r','=q') if not f then f,e=load(c..' return {n=0}','=q') end if not f then return nil,e end
 local t=sys.time and sys.time() or 0 local r=table.pack(pcall(f)) return r end
local function Q(c, print) local r,e=run(c) if not r then print(c,'=> SYNTAX',e) return end
 if not r[1] then print(c,'=> ERR',S(r[2])) return end r=r[2] local o={} for i=1,r.n do o[i]=S(r[i]) end print(c,'=> '..(r.n or '?')..': '..table.concat(o,' | ')) end
do local say = print print = function(...) return say(...) end end      -- a function here, as in a script; the harness has a table
local bad, total = {}, 0
local function block(name, setup, text)
  assert(load(setup, '=setup'))()
  for line in text:gmatch('[^\n]+') do
    local code, want = line:match('^([^\t]*)\t(.*)$') local got
    Q(code, function(_, a, b) got = b and a .. '\t' .. b or a end) total = total + 1
    if got ~= want then bad[#bad + 1] = name .. ': ' .. code .. '\n     original ' .. want .. '\n     ours     ' .. tostring(got) end
  end
end
block('ts6', [====[
IM=image.new(8,8) for y=0,7 do for x=0,7 do IM:set_color(x,y,0xffffff) end end DD=matrix_dict.load_string('FFFF$A$16$4$4')
]====], [====[
addDmOcrDictEx{'FFFF$A$16$4$4'}	=> 1: i1
dmOcrText(1,10,20,17,27,'ffffff-ffffff',90)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,'000000-ffffff',90)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,'808080-7f7f7f',90)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,'808080-808080|000000-000000',90)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,'000000',90)	=> 2: s"" | {}
dmFindText(1,'A',10,20,17,27,'ffffff-ffffff',90)	=> 3: i-1 | i-1 | {}
dmFindText(1,'AA',10,20,17,27,'ffffff-ffffff',90)	=> 3: i-1 | i-1 | {}
dmFindText(1,'',10,20,17,27,'ffffff-ffffff',90)	=> 3: i-1 | i-1 | {}
tsOcrText(1,10,20,17,27,'ffffff-ffffff',90)	=> 2: s"" | {}
tsFindText(1,'A',10,20,17,27,'ffffff-ffffff',90)	=> 3: i-1 | i-1 | {}
dmOcrText(1,10,20,17,27,'ffffff-ffffff',0.9)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,'ffffff-ffffff',101)	=> 2: s"" | {}
dmOcrText(1,10,20,17,27,5,90)	=> 2: s"" | {}
tsOcrText==dmOcrText,tsFindText==dmFindText,addTSOcrDict==addDmOcrDict,addTSOcrDictEx==addDmOcrDictEx	=> 4: true | true | true | true
dmFindText(1,'A',10,20,17,27,'ffffff-ffffff',90,1)	=> 3: i-1 | i-1 | {}
dmOcrText(1,17,27,10,20,'ffffff-ffffff',90)	=> 2: s"" | {}
IM:dm_find_str(DD,'')	=> 3: i-1 | i-1 | {}
IM:dm_find_str(DD,'zz')	=> 3: i-1 | i-1 | {}
matrix_dict.load_string()	=> ERR	s"q:1: bad argument #1 to 'load_string' (string expected, got no value)"
matrix_dict.load_string(nil)	=> ERR	s"q:1: bad argument #1 to 'load_string' (string expected, got nil)"
matrix_dict.load_string({})	=> ERR	s"q:1: bad argument #1 to 'load_string' (string expected, got table)"
matrix_dict.load_file()	=> ERR	s"q:1: bad argument #1 to 'load_file' (string expected, got no value)"
matrix_dict.load_file(nil)	=> ERR	s"q:1: bad argument #1 to 'load_file' (string expected, got nil)"
matrix_dict.load_file(5)	=> 2: nil | s"cannot open file '5': No such file or directory"
matrix_dict.load_file({})	=> ERR	s"q:1: bad argument #1 to 'load_file' (string expected, got table)"
matrix_dict.load_file('')	=> 2: nil | s"cannot open file '': No such file or directory"
matrix_dict.load_file('/nope')	=> 2: nil | s"cannot open file '/nope': No such file or directory"
DD:size()	=> 1: i1
DD:dump()	=> 1: s"FFFF$A$16$4$4"
DD:copy():size()	=> 1: i1
DD:remove('A')	=> 1: false
DD:size()	=> 1: i1
DD:add_with_string('FFFF$B$16$4$4')	=> 1: i1
DD:add_with_file('/nope')	=> 1: i0
DD:add_with_dict(DD)	=> 1: i0
DD:add_with_dict(5)	=> ERR	s"q:1: bad argument #1 to 'add_with_dict' (matrix_dict_object expected, got number)"
DD:size()	=> 1: i2
DD:remove(5)	=> 1: false
DD:remove()	=> ERR	s"q:1: bad argument #1 to 'remove' (string expected, got no value)"
DD:dump(1)	=> 1: s"FFFF$B$16$4$4\nFFFF$A$16$4$4"
]====])
assert(#bad == 0, #bad .. ' of ' .. total .. ' answers differ from the original:\n' .. table.concat(bad, '\n', 1, math.min(#bad, 20)))
print(('observed_behav3: %d answers as the original'):format(total))

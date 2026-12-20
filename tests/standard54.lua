local t=table.pack(3,1,2)
table.sort(t)
table.insert(t,4)
assert(table.remove(t)==4 and t.n==3)
table.move(t,1,2,2)
assert(string.format('%d%d%d',table.unpack(t))=='112')
assert(string.unpack('>I2',string.pack('>I2',258))==258 and string.packsize('>I2')==2)
assert(string.char(65):byte()==65 and ('ab'):upper():reverse():lower()=='ba')
assert(type(string.dump(function() end))=='string')
for i=0,255 do
  local s=string.char(i)..'Az'
  local a,b=s:find('z')
  local bytes={}
  for c in s:gmatch('.') do table.insert(bytes,c:byte()) end
  table.sort(bytes)
  print(table.concat(bytes,','),a,b,s:sub(2):match('%a+'),s:rep(2):len(),
        s:gsub('A','_'):byte(),s:reverse():byte(),s:upper():byte(),s:lower():byte())
end

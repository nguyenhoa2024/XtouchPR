local s=' \tab c\r\n'
assert(s:trim()=='ab c' and s:ltrim()=='ab c\r\n' and s:rtrim()==' \tab c')
assert(('   '):trim()=='' and (''):rtrim()=='')
assert(string.starts==string.starts_with and string.ends==string.ends_with)
assert(s:starts(' ') and s:ends('\n') and s:ends('') and s:contains('b c'))
assert(string.split==string.explode and string.join(('a,,'):explode(','))=='a,,')
assert(not pcall(string.split,'á😀','') and #('a.*.*'):split('.*')==3)
assert(('abc'):capitalize()=='Abc' and ('a b'):title()=='A B')
assert(('aaa'):count('aa')==1 and ('aa'):count('')==0)
assert(('a.b'):replace('.','%')=='a%b' and ('x'):replace('','z')=='x')
assert(('é'):pad_left(2)==' é' and ('é'):pad_right(2,'好')=='é好')
assert(table.concat(('a\r\nb\n'):lines(),',')=='a,b')
local a={x=false,[7]=2}
assert(table.size(a)==2 and table.is_empty({}) and not table.is_empty(a))
assert(table.contains(a,false) and not table.contains(a,'x'))
assert(table.contains(table.keys(a),'x') and table.contains(table.values(a),2))
local b=table.merge(a,{x=true})
assert(b.x and b[7]==2 and not a.x)
a.self=a a[b]=b a.shared=b a.null=json.null
local c=table.clone(a)
assert(c~=a and c.self==c and c.shared~=b and c[c.shared]==c.shared and c.null==json.null)
for _,f in ipairs{table.clone,table.merge,table.contains,table.size,table.keys,table.values,table.is_empty,string.split,string.trim,string.rtrim} do
  assert(not pcall(f,false))
end

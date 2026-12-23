local C,N,opts,each,lines,tick,left=...
local function chars(s)
  local classes={blank=' \t',xdigit='0-9A-Fa-f',cntrl='\0-\31\127',graph='!-~',print=' -~',punct='!-/:-@[-`{-~',lower='a-z',upper='A-Z',digit='0-9',space=' \t\n\r\v\f',alpha='a-zA-Z',alnum='a-zA-Z0-9'}
  return (s:gsub('%[:(%a+):%]',classes):gsub('\\([0-7][0-7]?[0-7]?)',function(x) return string.char(tonumber(x,8)%256) end)
    :gsub('\\(.)',{n='\n',r='\r',t='\t'}):gsub('(.)%-(.)',function(x,y)
      local t={}
      for i=x:byte(),y:byte() do t[#t+1]=string.char(i) end
      return table.concat(t)
    end))
end
C.tr=function(_,argv,s,out,err)
  local f,a=opts(argv)
  if not a[1] or not (a[2] or f.d or f.s) then err('tr: missing operand\n') return 1 end
  local x,y=chars(a[1]),chars(a[2] or '')
  local map,squeeze={},{}
  if f.c or f.C then
    local t={}
    for i=0,255 do if not x:find(string.char(i),1,true) then t[#t+1]=string.char(i) end end
    x=table.concat(t)
  end
  for i=1,#x do map[x:sub(i,i)]=f.d and '' or a[2] and y:sub(math.min(i,#y),math.min(i,#y)) or x:sub(i,i) end
  for c in (a[2] and y or x):gmatch('.') do squeeze[c]=true end
  local prev
  local function translate(s)
  for i=1,#s,32768 do
    tick()
    out((s:sub(i,i+32767):gsub('.',function(c)
      c=map[c] or c
      if c=='' or f.s and squeeze[c] and prev==c then return '' end
      prev=c return c
    end)))
  end
  end
  if type(s)=='table' then for part in s.pull,s do translate(part) end else translate(s) end
end
C.cut=function(_,argv,input,out,err)
  local f,a=opts(argv,{d=true,f=true,b=true,c=true})
  local ranges={}
  for r in (f.f or f.b or f.c or ''):gmatch('[^,]+') do
    local l,h=r:match('^(%d*)%-(%d*)$')
    if tonumber(r) then l,h=r,r end
    if not l then return 1 end
    ranges[#ranges+1]={tonumber(l) or 1,tonumber(h) or math.huge}
  end
  if #ranges==0 then return 1 end
  local d=f.d or '\t'
  if #d~=1 then return 1 end
  return each('cut',a,input,err,function(s)
    local function records()
      if type(s)=='table' then return s:records() end
      return ipairs(lines(s))
    end
    for i,line in records() do
      if i%256==1 then tick() end
      if f.f and not line:find(d,1,true) then
        if not f.s then out(line..'\n') end
      else
        local t,n={},0
        for v in (f.f and line..d or line):gmatch(f.f and '(.-)'..d:gsub('%W','%%%0') or '.') do
          n=n+1
          local selected=false
          for _,r in ipairs(ranges) do if n>=r[1] and n<=r[2] then selected=true break end end
          if selected~=not not f.complement then t[#t+1]=v end
        end
        out(table.concat(t,f.f and d or '')..'\n')
      end
    end
  end)
end
C.base64=function(_,argv,input,out,err)
  local f,a=opts(argv,{w=true,i=true})
  if f.i then a[1]=f.i end
  local bad=false
  local code=each('base64',a,input,err,function(s)
    if f.d or f.D or f.decode then
      local ok,v=pcall(utils.base64_decode,(s:gsub('%s','')))
      if ok and v then out(v) else bad=true err('base64: invalid input\n') end
    else
      local v=utils.base64_encode(s)
      local w=math.tointeger(f.w or 76)
      if not w or w<0 then bad=true elseif w==0 then out(v)
      else for i=1,#v,w do out(v:sub(i,i+w-1)..'\n') end end
    end
  end)
  return bad and 1 or code
end
for _,name in ipairs{'rev','tac'} do
  C[name]=function(_,argv,input,out,err)
    return each(name,{table.unpack(argv,2)},input,err,function(s)
      local t=lines(s)
      for i,l in ipairs(t) do out((name=='rev' and l:reverse() or t[#t-i+1])..'\n') end
    end)
  end
end
C.grep=function(_,argv,input,out,err)
  local pats,args,explicit={}, {'grep'},false
  local i=2
  while argv[i] do
    local v=argv[i]
    if v=='--' then for j=i,#argv do args[#args+1]=argv[j] end break end
    local flags,key,pat=v:match('^%-([iEFPabchHlnLoqrsRvwxyz]*)([ef])(.*)$')
    if key then
      if flags~='' then args[#args+1]='-'..flags end
      if pat=='' then i=i+1 pat=argv[i] end
      if not pat then return 2 end
      explicit=true
      if key=='f' then
        local data=file.reads(pat)
        if not data then err('grep: '..pat..': No such file or directory\n') return 2 end
        for _,line in ipairs(lines(data)) do pats[#pats+1]=line end
      else
        for _,line in ipairs(lines(pat..'\n')) do pats[#pats+1]=line end
      end
    else args[#args+1]=v end
    i=i+1
  end
  local f,a=opts(args,{m=true,A=true,B=true,C=true,num='C'})
  if not explicit then
    local pat=table.remove(a,1)
    if not pat then return 2 end
    pats=lines(pat..'\n')
  end
  if f.s then err=function() end end
  local delim=f.z and '\0' or '\n'
  local fnmatch=require('posix.fnmatch').fnmatch
  local function matches(pattern,name)
    return pattern and fnmatch(pattern,name)==0
  end
  if f.r or f.R then
    local paths={}
    local seen={}
    local function visit(path,root)
      tick()
      local mode=lfs.symlinkattributes(path,'mode')
      local name=path:match('[^/]+$') or path
      if mode=='link' and (root or f.R) then mode=lfs.attributes(path,'mode') end
      if mode=='directory' then
        if matches(f['exclude-dir'],name) then return end
        local info=lfs.attributes(path)
        local id=info.dev..':'..info.ino
        if seen[id] then return end
        seen[id]=true
        f.H=true
        local names={}
        for n in lfs.dir(path) do if n~='.' and n~='..' then names[#names+1]=n end end
        table.sort(names)
        for _,n in ipairs(names) do visit(path=='.' and n or path..'/'..n) end
        seen[id]=nil
      elseif mode~='link' and not matches(f.exclude,name) and (not f.include or matches(f.include,name)) then paths[#paths+1]=path end
    end
    if #a==0 then a[1]='.' end
    for _,path in ipairs(a) do visit(path,true) end
    a=paths
    if #a==0 then return 1 end
  end
  local regex={}
  for j,p in ipairs(pats) do
    if f.F then
      local text=f.i and p:lower() or p
      regex[j]=function(s,i) return s:find(text,i,true) end
    else
      if f.P then p=p:gsub('\\([dDsSwW])',{d='[0-9]',D='[^0-9]',s='[[:space:]]',S='[^[:space:]]',w='[[:alnum:]_]',W='[^[:alnum:]_]'}) end
      if f.E and not p:find('\\%$') then
        p=p:gsub('%$%+$','$'):gsub('%$%{[1-9]%d*,?%d*%}$','$')
      end
      regex[j]=N.shell_regex(p,f.E or f.P,f.i)
    end
    if not regex[j] then err('grep: invalid regular expression\n') return 2 end
  end
  local function match(s,pos)
    local x,y
    for _,re in ipairs(regex) do
      local a,b=re(s,pos)
      if a and (not x or a<x or a==x and b>y) then x,y=a,b end
    end
    return x,y
  end
  local hit=false
  if type(input)=='table' and #a>0 then input=input:all() end
  local code=each('grep',a,input,err,function(s,p)
    local offsets,offset={},0
    local stream=type(s)=='table'
    local t,count,last=type(s)=='table' and {} or lines(s),0,0
    if f.z and not stream then
      t={}
      for v in (s:sub(-1)==delim and s or s=='' and '' or s..delim):gmatch('([^%z]*)%z') do t[#t+1]=v end
    end
    local function nextline(_,i)
      if type(s)~='table' then if t[i+1] then return i+1,t[i+1] end return end
      local l,nl=s:line(delim)
      if nl or #l>0 then return i+1,l end
    end
    local before,after=tonumber(f.B or f.C) or 0,tonumber(f.A or f.C) or 0
    local function emit(i,v,sep,delta)
      out(((#a>1 or f.H) and not f.h and (p or '(standard input)')..sep or '')..(f.n and i..sep or '')..(f.b and (offsets[i]+(delta or 0))..sep or '')..v..delim)
    end
    for i,line in nextline,nil,0 do
      offsets[i],offsets[i-before-1]=offset,nil
      offset=offset+#line+1
      if stream then t[i]=line t[i-before-1]=nil end
      if i%512==1 then tick() end
      local l=f.F and f.i and line:lower() or line
      local found,j,parts=false,1,{}
      while j<=#l+1 do
        local x,y=match(l,j)
        if not x then break end
        if (not f.x or x==1 and y==#l) and (not f.w or (x==1 or not l:sub(x-1,x-1):match('[%w_]')) and not l:sub(y+1,y+1):match('[%w_]')) then
          found=true
          if not f.o then break end
          if y>=x then parts[#parts+1]={line:sub(x,y),x-1} end
        end
        j=math.max(x+1,y+1)
      end
      local selected=found~=(f.v==true) and count<(tonumber(f.m) or math.huge)
      if selected then hit=true count=count+1 end
      if not (f.q or f.c or f.l or f.L) then
        if selected then
          if f.o then
            if not f.v then for _,v in ipairs(parts) do emit(i,v[1],':',v[2]) end end
          else
            if before+after>0 and last>0 and i-before>last+1 then out('--\n') end
            for k=math.max(last+1,i-before),i-1 do emit(k,t[k],'-') end
            emit(i,line,':') last=i
          end
        elseif count>0 and i<=last+after and not f.o then emit(i,line,'-') after=after-1 last=i
        end
      end
      if selected then after=tonumber(f.A or f.C) or 0 end
      if selected and (f.q or f.l or f.L or count==tonumber(f.m) and after==0) then break end
    end
    if not f.q then
      if f.l and count>0 or f.L and count==0 then out((p or '(standard input)')..'\n')
      elseif f.c and not (f.l or f.L) then out(((#a>1 or f.H) and not f.h and (p or '(standard input)')..':' or '')..count..'\n') end
    end
  end)
  return f.q and hit and 0 or code~=0 and 2 or hit and 0 or 1
end
for name,flag in pairs{egrep='-E',fgrep='-F'} do
  C[name]=function(st,a,...) table.insert(a,2,flag) return C.grep(st,a,...) end
end
C.stat=function(_,argv,_,out,err)
  local f,a=opts(argv,{f=true,c=true})
  local code=0
  for _,p in ipairs(a) do
    local v=(f.L and lfs.attributes or lfs.symlinkattributes)(p)
    if not v then code=1 err('stat: '..p..': No such file or directory\n')
    else
      local mode=0
      for i=1,9 do mode=mode*2+(v.permissions:sub(i,i)=='-' and 0 or 1) end
      local function stamp(t) return os.date('%Y-%m-%d %H:%M:%S',t)..'.000000000 '..os.date('%z',t) end
      local bits=({file=0x8000,directory=0x4000,link=0xa000,socket=0xc000})[v.mode] or 0
      local fields={['%']='%',s=v.size,n=p,N="'"..p.."'",i=v.ino,u=v.uid,g=v.gid,
        U=({[0]='root',[501]='mobile'})[v.uid] or 'UNKNOWN',G=({[0]='wheel',[501]='mobile'})[v.gid] or 'UNKNOWN',
        Y=v.modification,X=v.access,Z=v.change,a=('%o'):format(mode),f=('%x'):format(bits+mode),
        A=(({directory='d',link='l',socket='s'})[v.mode] or '-')..v.permissions,
        F=v.mode=='file' and (v.size==0 and 'regular empty file' or 'regular file') or v.mode=='link' and 'symbolic link' or v.mode,
        h=v.nlink,b=v.blocks or 0,B=512,o=v.blksize or 4096,d=v.dev,D=('%x'):format(v.dev),w='-',W=0,
        x=stamp(v.access),y=stamp(v.modification),z=stamp(v.change)}
      local fmt=f.f or f.c
      if f.f then fields.N=p fields.z=v.size fields.m=v.modification fields.l=v.nlink end
      if not fmt then
        fmt=('  File: %%n\n  Size: %-10s\tBlocks: %-10s IO Block: %-6s %%F\nDevice: %%d\tInode: %-10s  Links: %%h\nAccess: (%%04a/%%A)  Uid: (%%5u/%%8U)   Gid: (%%5g/%%8G)\nAccess: %%x\nModify: %%y\nChange: %%z\n Birth: %%w'):format(v.size,fields.b,fields.o,v.ino)
      end
      out(fmt:gsub('%%(%d*)([%%a-zA-Z])',function(width,c)
        local value=tostring(fields[c] or '?')
        return string.rep(width:sub(1,1)=='0' and '0' or ' ',math.min(4096,tonumber(width) or 0)-#value)..value
      end)..'\n')
    end
  end
  return code
end
for _,name in ipairs{'pgrep','pidof'} do
  C[name]=function(_,argv,_,out,err)
    local f,a=opts(argv)
    if not a[1] then return 2 end
    local re=N.shell_regex(a[1],true,f.i)
    if not re then return 2 end
    local list,e=app.all_procs()
    if not list then err(name..': '..tostring(e)..'\n') return 1 end
    local t={}
    for _,p in ipairs(list) do
      local x,y=re(p.name)
      if name=='pidof' and p.name==a[1] or name=='pgrep' and x and (not f.x or x==1 and y==#p.name) then
        t[#t+1]=p.pid..((f.l or f.a) and ' '..p.name or '')
      end
    end
    if f.c then out(#t..'\n') elseif #t>0 then out(table.concat(t,name=='pidof' and ' ' or '\n')..'\n') end
    return #t==0 and 1 or 0
  end
end
C.curl=function(_,argv,_,out,err)
  local h,form,args={}, {}, {'curl'}
  local i=2
  while argv[i] do
    local kind,v=argv[i]:match('^%-([HF])(.*)$')
    if kind then
      if v=='' then i=i+1 v=argv[i] end
      if not v then return 2 end
      if kind=='H' then
        local k,val=v:match('^([^:]+):%s*(.*)')
        if k then h[k]=val end
      else
        local k,val=v:match('^([^=]+)=(.*)')
        if not k then return 2 end
        if val:sub(1,1)=='@' then val=file.reads(val:sub(2)) if not val then return 26 end end
        form[k]=val
      end
    else args[#args+1]=argv[i] end
    i=i+1
  end
  local f,a=opts(args,{d=true,X=true,o=true,w=true,m=true})
  local url=a[1]
  if not url then return 2 end
  if f.d and f.d:sub(1,1)=='@' then f.d=file.reads(f.d:sub(2)) if not f.d then return 26 end end
  local timeout=tonumber(f.m) or 30
  if left() then timeout=math.min(timeout,math.max(0.001,left()/1000)) end
  local status,headers,body=http.request(f.X or (f.I and 'HEAD' or (f.d or next(form)) and 'POST' or 'GET'),
    {url=url,headers=h,multipart=next(form) and form or nil,data=f.d,timeout=timeout})
  tick()
  if not status or status<0 then if not f.s then err('curl: request failed\n') end return 7 end
  body=body or ''
  if f.I or f.i then
    local t={'HTTP/1.1 '..status}
    for k,v in pairs(type(headers)=='table' and headers or json.decode(headers or '{}') or {}) do t[#t+1]=k..': '..tostring(v) end
    body=table.concat(t,'\r\n')..'\r\n\r\n'..body
  end
  local dest=f.o or f.O and url:match('^[^?]+'):match('([^/]+)$')
  if dest and dest~='-' then if not file.writes(dest,body) then return 23 end else out(body) end
  if f.w then out((f.w:gsub('%%{http_code}',tostring(status)):gsub('\\n','\n'))) end
end
C.wget=function(st,argv,input,out,err)
  local f,a=opts(argv,{O=true})
  local cmd={'curl',f.q and '-sL' or '-L'}
  if f.O then cmd[3],cmd[4]='-o',f.O else cmd[3]='-O' end
  cmd[#cmd+1]=a[1]
  return C.curl(st,cmd,input,out,err)
end

for _,name in ipairs{'fold','nl','strings','xxd','od','hexdump','cksum','gzip','gunzip'} do
  C[name]=function(_,argv,input,out,err)
    local f,a=opts(argv,{w=true,n=true,c=name=='xxd',num=name=='strings' and 'n' or 'w'})
    local failed=false
    local code=each(name,a,input,err,function(s,p)
      if name=='gzip' or name=='gunzip' then
        local decompress=f.d or name=='gunzip'
        local z=require('zlib')
        local ok,data,done=pcall(function()
          if decompress then return z.inflate(31)(s) end
          return z.deflate(6,31)(s,'finish')
        end)
        if not ok or not done then failed=true err(name..': invalid stream\n') return end
        if f.c or not p or p=='-' then out(data) return end
        local dest=decompress and p:gsub('%.gz$','') or p..'.gz'
        if p==dest or file.exists(dest) and not f.f or not file.writes(dest,data) then failed=true return end
        if not f.k then os.remove(p) end
      elseif name=='cksum' then
        local crc=0
        local function add(b)
          crc=crc ~ (b<<24)
          for _=1,8 do crc=((crc<<1) ~ ((crc & 0x80000000)~=0 and 0x04c11db7 or 0)) & 0xffffffff end
        end
        for i=1,#s do if i%16384==1 then tick() end add(s:byte(i)) end
        local n=#s
        while n>0 do add(n&255) n=n>>8 end
        out((~crc & 0xffffffff)..' '..#s..(p and ' '..p or '')..'\n')
      elseif name=='strings' then
        for v in s:gmatch('[ -~\t]+') do if #v>=(tonumber(f.n) or 4) then out(v..'\n') end end
      elseif name=='xxd' and f.r and f.p then
        out((s:gsub('%s',''):gsub('%x%x',function(h) return string.char(tonumber(h,16)) end)))
      elseif name=='xxd' or name=='od' or name=='hexdump' then
        local width=math.tointeger(f.c or (f.p and 30 or 16))
        if not width or width<1 or width>65536 then failed=true return end
        for j=1,#s,width do
          if (j-1)//width%512==0 then tick() end
          local b=s:sub(j,j+width-1)
          local hex=b:gsub('.',function(c) return ('%02x'):format(c:byte()) end)
          if f.p then out(hex..'\n')
          elseif name=='xxd' then out(('%08x: %s  %s\n'):format(j-1,(hex:gsub('....','%0 '):gsub(' $',''))..(' '):rep(2*(width-#b)+(width-1)//2-(#b-1)//2),b:gsub('[^ -~]','.')))
          elseif name=='od' then out(('%07o'):format(j-1)..hex:gsub('..',' %0')..'\n')
          else
            local h=hex:gsub('..','%0 '):gsub('^'..('.'):rep(24),'%0 ')
            out(('%08x  %-49s |%s|\n'):format(j-1,h,b:gsub('[^ -~]','.')))
          end
        end
        if name~='xxd' then out((name=='od' and '%07o\n' or '%08x\n'):format(#s)) end
      else
        local n=0
        local width=math.tointeger(f.w or 80)
        if not width or width<=0 then failed=true return end
        for _,l in ipairs(lines(s)) do
          if name=='nl' then
            if l=='' then out('       \n') else n=n+1 out(('%6d\t%s\n'):format(n,l)) end
          elseif l=='' then out('\n')
          else for j=1,#l,width do out(l:sub(j,j+width-1)..'\n') end end
        end
      end
    end)
    return failed and 1 or code
  end
end

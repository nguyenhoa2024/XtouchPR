-- Ustar regular files and directories. Never follow links during extraction.
local C,N,opts,each,lines,tick=...
local function pad(s,n) return s..('\0'):rep(n-#s) end
local function oct(v,n) return ('%0'..(n-1)..'o'):format(v)..'\0' end
local function checksum(h)
  local sum=0
  for i=1,512 do sum=sum+(i>=149 and i<=156 and 32 or h:byte(i)) end
  return sum
end
local function safe(root,name)
  if name:sub(1,1)=='/' or name=='' then return end
  local p=root
  for part in name:gmatch('[^/]+') do
    if part=='..' then return end
    if part~='.' then
      p=p..'/'..part
      if lfs.symlinkattributes(p,'mode')=='link' then return end
    end
  end
  return p
end
C.tar=function(_,argv,input,out,err)
  if argv[2] and argv[2]:sub(1,1)~='-' then argv[2]='-'..argv[2] end
  local f,a=opts(argv,{f=true,C=true})
  local archive,root=f.f or '-',f.C or '.'
  local function bad(msg) err('tar: '..msg..'\n') return 1 end
  if f.c then
    if #a==0 then return bad('missing file operand') end
    local t={}
    local function add(name)
      tick()
      local p=safe(root,name)
      local v=p and lfs.symlinkattributes(p)
      if not v or (v.mode~='file' and v.mode~='directory') then return false end
      local dir=v.mode=='directory'
      if dir then name=name:gsub('/$','')..'/' end
      local data=dir and '' or file.reads(p)
      if not data or #name>100 or #data>8589934591 then return false end
      local h=pad(pad(name,100)..oct(N.str_mode(v.permissions),8)..oct(0,8)..oct(0,8)..oct(#data,12)
        ..oct(v.modification,12)..(' '):rep(8)..(dir and '5' or '0')..pad('',100)..'ustar\00000',512)
      t[#t+1]=h:sub(1,148)..('%06o\0 '):format(checksum(h))..h:sub(157)
      t[#t+1]=data
      t[#t+1]=pad('',(-#data)%512)
      if f.v then err(name..'\n') end
      if dir then
        local children={}
        for n in lfs.dir(p) do if n~='.' and n~='..' then children[#children+1]=n end end
        table.sort(children)
        for _,n in ipairs(children) do if not add(name..n) then return false end end
      end
      return true
    end
    for _,name in ipairs(a) do if not add(name) then return bad('cannot archive '..name) end end
    t[#t+1]=pad('',1024)
    local s=table.concat(t)
    if f.z then s=require('zlib').deflate(6,31)(s,'finish') end
    if archive=='-' then out(s) elseif not file.writes(archive,s) then return bad('cannot write archive') end
    return
  end
  if not (f.x or f.t) then return bad('expected -c, -t or -x') end
  local s=archive=='-' and input or file.reads(archive)
  if not s then return bad('cannot read archive') end
  if f.z or s:sub(1,2)=='\31\139' then
    local ok,data,done=pcall(require('zlib').inflate(31),s)
    if not ok or not done then return bad('invalid gzip stream') end
    s=data
  end
  local i=1
  while i+511<=#s do
    tick()
    local h=s:sub(i,i+511)
    if h==pad('',512) then return end
    local function number(j,n) return tonumber(h:sub(j,j+n-1):match('%d+') or '',8) end
    local size=number(125,12)
    if not size or i+511+size>#s or number(149,8)~=checksum(h) then return bad('invalid archive') end
    local name=h:sub(1,100):match('^[^%z]*')
    local prefix=h:sub(346,500):match('^[^%z]*')
    if prefix~='' then name=prefix..'/'..name end
    local kind=h:sub(157,157)
    if f.t or f.v then out(name..'\n') end
    if f.x then
      local p=safe(root,name)
      if not p then return bad('unsafe path') end
      if kind=='5' then file.mkdir_p(p)
      elseif (kind=='0' or kind=='\0') and p~=root then
        file.mkdir_p(p:match('^(.+)/'))
        if not file.writes(p,s:sub(i+512,i+511+size)) then return bad('cannot write '..name) end
      else return bad('unsupported entry') end
    end
    i=i+512+size+(-size)%512
  end
  return bad('truncated archive')
end

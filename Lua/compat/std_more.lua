-- More programs of the built-in shell: text, checksums, files, system, openssl. std_shell.lua loads this part when one of them is called first. See compat.h.
-- Options, messages and exit codes follow GNU coreutils, util-linux, gzip and debianutils; programs only Darwin has follow Darwin.
local C,N,tick,call,Reader,getvar=...
local attr,sattr=lfs.attributes,lfs.symlinkattributes
local concat,insert,remove,unpack=table.concat,table.insert,table.remove,table.unpack
local tointeger=math.tointeger

-- ---------- options, input, output ----------
local function die(msg,code) error({more=msg,code=code},0) end           -- ends the command; `def` prints the message
local function q(s) s=tostring(s) if s:find("'",1,true) then if not s:find('["$`\\]') then return '"'..s..'"' end s=s:gsub("'","'\\''") end return "'"..s.."'" end
local function qq(s) return '‘'..tostring(s)..'’' end                     -- the quotes of coreutils and find around arguments
local function qf(p) return p:find('[^%w_./,:@%%+=~-]') and q(p) or p end                     -- a file name in front of a message: quoted when it has unusual characters
local function why(e) return (tostring(e):match('[^:]*$'):gsub('^%s+','')) end       -- the system's words without the path
-- getopt_long. short: "ab:c::#" ("#" = "-5" is a value of its own), "+" in front: the first operand ends the options. long: "name width:=w color::" (=w: the same as -w).
local function getopt(x,v,short,long)
  local f,a,list,names,known,i={},{}, {},{},{},2
  local first=short:sub(1,1)=='+'
  for n,arg,key in long:gmatch('([%w%-]+)(:*)=?(%S*)') do names[#names+1]=n known[n]={arg,key~='' and key or n} end
  local function bad(s) die(s..(x.hint and '\n'..x.hint or "\nTry '"..x.name.." --help' for more information.")) end
  local function put(k,val) f[k]=val list[#list+1]={k,val} end
  while v[i] do
    local s=v[i]
    if s=='--' then for j=i+1,#v do a[#a+1]=v[j] end break end
    local n=s:match('^%-%-([^=]+)')
    if n then
      local k=known[n]
      if not k then
        local hits={}
        for _,m in ipairs(names) do if m:sub(1,#n)==n then hits[#hits+1]=m end end
        if not hits[1] then
          if n=='help' then x.out('Usage: '..x.name..' [OPTION]... [ARGUMENT]...\n') die('',0) end
          if n=='version' then x.out(x.name..' (XtouchPR)\n') die('',0) end
          bad("unrecognized option '"..s.."'")
        end
        k=known[hits[1]]
        for _,m in ipairs(hits) do if known[m][2]~=k[2] then bad("option '"..s.."' is ambiguous; possibilities: '--"..concat(hits,"' '--").."'") end end
        n=hits[1]
      end
      local val=s:match('=(.*)$')
      if k[1]=='' and val then bad("option '--"..n.."' doesn't allow an argument") end
      if k[1]==':' and not val then i=i+1 val=v[i] if not val then bad("option '--"..n.."' requires an argument") end end
      put(k[2],val or true)
    elseif s:match('^%-%d') and short:find('#',1,true) then
      local d,rest=s:match('^%-(%d+)(.*)$') put('#',d..rest)
    elseif s:match('^%-.') then
      local j=2
      while j<=#s do
        local c=s:sub(j,j)
        local p=c~=':' and c~='#' and c~='+' and short:find(c,1,true)
        if not p then bad("invalid option -- '"..c.."'") end
        if short:sub(p+1,p+1)==':' then
          local val=s:sub(j+1)
          if val=='' then
            if short:sub(p+2,p+2)==':' then val=true
            else i=i+1 val=v[i] if not val then bad("option requires an argument -- '"..c.."'") end end
          end
          put(c,val) break
        end
        put(c,true) j=j+1
      end
    elseif first then for j=i,#v do a[#a+1]=v[j] end break
    else a[#a+1]=s end
    i=i+1
  end
  return f,a,list
end
-- def(names, short, long, fn(x,f,a,list), [exit code of wrong usage]). x.out and x.err write, x.input = stdin as a string or Reader (text() makes it a string), x.code = what fn returns later when it
-- returns nothing. short == nil: fn gets the arguments as they are.
local function def(names,short,long,fn,usage)
  for name in names:gmatch('%S+') do
    C[name]=function(st,v,input,out,err)
      local buf,size={},0
      local function flush() if size>0 then local s=concat(buf) buf,size={},0 out(s) end end
      local x={st=st,name=name,argv=v,input=input,code=0,flush=flush,raw=err}
      function x.out(s) buf[#buf+1]=s size=size+#s if size>32768 then flush() end end
      function x.err(s,code) flush() err(name..': '..s..'\n') x.code=code or 1 end
      local ok,c=pcall(function()
        if short then return fn(x,getopt(x,v,short,long or '')) end
        return fn(x,v)
      end)
      if not ok and type(c)=='table' and c.more then
        if c.more~='' then x.err(c.more) end
        ok,c=true,c.code or usage or 1
      end
      flush()
      if not ok then error(c,0) end
      return c or x.code
    end
  end
end
Reader.__close=function(r) if r.mine then r.file:close() end end
local EMPTY={read=function() end}
local ZERO={read=function(_,n) return ('\0'):rep(tonumber(n) or 65536) end,seek=function() return 0 end,close=function() end}      -- /dev/zero: io.open does not open what never ends
local function stdin(x)                                                   -- one Reader for all uses of "-"
  if type(x.input)=='string' then x.input=setmetatable({chunk=x.input,pos=1,file=EMPTY},Reader) end
  return x.input
end
local function text(x) return stdin(x):all() end
local function open(p)
  if p=='/dev/zero' then return setmetatable({file=ZERO,mine=true},Reader) end
  if attr(p,'mode')=='directory' then return nil,'Is a directory' end
  local h,e=io.open(p,'rb')
  if not h then return nil,why(e) end
  return setmetatable({file=h,mine=true},Reader)
end
local function source(x,p) if p=='-' or p=='/dev/stdin' or p=='/dev/fd/0' then return stdin(x) end return open(p) end
local function each(x,a,fn,msg)                                           -- fn(Reader, path or nil) for every operand, no operand or "-" = stdin. msg: how a file that cannot be read is reported
  for _,p in ipairs(a[1] and a or {'-'}) do
    tick()
    local r<close>,e=source(x,p)
    if r then fn(r,a[1] and p)
    else x.err((msg or '%s: %s'):format(msg and p or qf(p),e)) end
  end
end
local function slurp(x,p)                                                 -- a whole file, "-" = stdin
  if p=='-' then return text(x) end
  local r<close>,e=open(p)
  if not r then return nil,e end
  return r:all()
end
local function save(p,s,mode)
  local h<close>,e=io.open(p,mode or 'wb')
  if not h then return nil,why(e) end
  local ok ok,e=h:write(s) if ok then ok,e=h:flush() end
  if not ok then return nil,why(e) end
  return true
end
local function take(r,n)                                                  -- n bytes, fewer only at the end of the input
  local t,got={},0
  while got<n do
    if not r.chunk then r.chunk,r.pos=r:pull(),1 if not r.chunk then break end end
    local s=r.chunk:sub(r.pos,r.pos+n-got-1)
    r.pos=r.pos+#s got=got+#s t[#t+1]=s
    if r.pos>#r.chunk then r.chunk=nil end
  end
  return concat(t)
end
local function rows(s,sep)                                                -- a list of lines; the second value: the last one has no newline
  local t,i={},1
  while i<=#s do
    local j=s:find(sep or '\n',i,true)
    t[#t+1]=s:sub(i,(j or 0)-1)
    if not j then return t,true end
    i=j+1
    if #t%4096==0 then tick() end
  end
  return t,false
end
local function count(s,max) local n=type(s)=='string' and s:match('^%d+$') and tointeger(s) if n and n<=(max or math.maxinteger) then return n end end
local UNIT={[''] = 1,b=512,c=1,w=2}
for i,k in ipairs{'K','M','G','T','P','E'} do UNIT[k],UNIT[k..'iB'],UNIT[k..'B']=1<<10*i,1<<10*i,tointeger(1000.0^i) end
UNIT.k,UNIT.kB=UNIT.K,UNIT.KB
local function bytes(s,plain)                                             -- "10", "4K", "1MB", "2x512", "3b"; plain: without the units and products of dd
  if plain and s:find('[xbcw]') then return end
  local n=1
  for part in (s..'x'):gmatch('(.-)x') do
    local d,u=part:match('^(%d+)(%a*)$')
    d=tointeger(d)
    if not d or not UNIT[u] or d>math.maxinteger//UNIT[u] or d>0 and n>math.maxinteger//(d*UNIT[u]) then return end
    n=n*d*UNIT[u]
  end
  return n
end
local ssl                                                                 -- require('openssl'): hashes, HMAC, AES, random bytes
local function O() ssl=ssl or require('openssl') return ssl end
local pool,at='',1
local function random(n)                                                  -- 0…n-1 from the system; math.random belongs to the script
  local top=math.maxinteger-math.maxinteger%n
  while true do
    if at>#pool then pool,at=O().random(4096),1 end
    local r=string.unpack('<i8',pool,at)&math.maxinteger
    at=at+8
    if r<top then return r%n end
  end
end

-- ---------- text ----------
do  -- expand, unexpand
  local function stops(list)                                              -- "8", "1,5,9", "2,/4", "2,+4" -> next(column, index) -> column or nil after the last stop, index
    local t,each_,plus={},nil,nil
    for _,s in ipairs(list) do
      for w in s:gmatch('[^, \t]+') do
        local mark,d,rest=w:match('^([/+]?)(%d*)(.*)$')
        if rest~='' then die((rest:match('^[/+]') and q(rest:sub(1,1))..' specifier not at start of number: ' or 'tab size contains invalid character(s): ')..q(rest)) end
        if mark~='' then if each_ or plus then die(q(mark)..' specifier only allowed with the last value') end if mark=='/' then each_=tonumber(d) else plus=tonumber(d) end
        elseif d~='' then
          d=tointeger(d) or die('tab stop is too large '..q(d))
          if d==0 then die('tab size cannot be 0') elseif t[1] and d<=t[#t] then die('tab sizes must be ascending') end
          t[#t+1]=d
        end
      end
    end
    local size=not t[1] and (each_ or plus or 8) or #t==1 and not each_ and not plus and t[1]
    if size==0 then size=8 end
    return function(col,i)
      if size then return col+size-col%size,i end
      while t[i] do if col<t[i] then return t[i],i end i=i+1 end
      if each_ then return col+each_-col%each_,i end
      if plus then return col+plus-(col-t[#t])%plus,i end
      return nil,i
    end
  end
  local function tabs(f,list)
    local t={}
    for _,o in ipairs(list) do if o[1]=='t' or o[1]=='#' then t[#t+1]=o[2] end end
    return stops(t)
  end
  def('expand','it:#','initial=i tabs:=t',function(x,f,a,list)
    local next_=tabs(f,list)
    each(x,a,function(r)
      for i,l,nl in r:records() do
        if i%256==0 then tick() end
        if l:find('\t',1,true) then
          local t,col,k,p={},0,1,1
          while p<=#l do
            local j=l:find('[\t\b]',p) or #l+1
            local s=l:sub(p,j-1)
            if f.i and s:find('[^ ]') then t[#t+1]=l:sub(p) break end
            t[#t+1]=s col=col+#s
            local c=l:sub(j,j)
            if c=='\t' then
              local to to,k=next_(col,k)
              to=to or col+1
              t[#t+1]=(' '):rep(to-col) col=to
            elseif c=='\b' then
              t[#t+1]=c col=math.max(0,col-1) k=math.max(1,k-1)
              if f.i then t[#t+1]=l:sub(j+1) break end
            end
            p=j+1
          end
          l=concat(t)
        end
        x.out(nl and l..'\n' or l)
      end
    end)
  end)
  def('unexpand','at:#','all=a first-only tabs:=t',function(x,f,a,list)
    local next_,whole=tabs(f,list),(f.a or f.t) and not f['first-only']
    each(x,a,function(r)
      for i,l,nl in r:records() do
        if i%256==0 then tick() end
        if l:find(whole and '[ \t]' or '^[ \t]') then
          local t,col,k,p,stop,pend,one,before={},0,1,1,0,{},false,true
          while p<=#l do
            local c,on=l:sub(p,p),true
            local blank=c==' ' or c=='\t'
            local hold=false
            if blank then
              local to to,k=next_(col,k)
              if not to then on=false                                     -- behind the last stop everything stays
              else
                stop=to
                if c=='\t' then col=stop if pend[1] then pend[1]='\t' end
                else
                  col=col+1
                  if not (before and col==stop) then
                    if col==stop then one=true end
                    pend[#pend+1]=c before=true hold=true
                  else pend[1]='\t' c='\t' end
                end
                if not hold then for j=#pend,one and 2 or 1,-1 do pend[j]=nil end end
              end
            elseif c=='\b' then col=math.max(0,col-1) stop=col k=math.max(1,k-1)
            else col=col+1 end
            if not hold then
              if pend[1] then
                if #pend>1 and one then pend[1]='\t' end
                t[#t+1]=concat(pend) pend={} one=false
              end
              before=blank
              if not on or not whole and not blank then t[#t+1]=l:sub(p) break end
              t[#t+1]=c
            end
            p=p+1
          end
          if #pend>1 and one then pend[1]='\t' end
          l=concat(t)..concat(pend)
        end
        x.out(nl and l..'\n' or l)
      end
    end)
  end)
end

do  -- fmt: the line breaks of GNU fmt, chosen by the same costs
  local MAX=math.huge
  local function sq(n) return n*n end
  local function short(n) return sq(n*10) end
  local LINE,SENTENCE,NOBREAK,PAREN,PUNCT=sq(70),sq(50),sq(600),sq(40),sq(40)
  def('fmt','csutw:p:g:#','crown-margin=c split-only=s tagged-paragraph=t uniform-spacing=u width:=w prefix:=p goal:=g',function(x,f,a,list)
    local width=f.w or f['#']
    local function num(s,max) return count(s,max) or die("invalid width: "..q(s)..(tointeger(s) and ': Numerical result out of range' or '')) end
    local goal=f.g and num(f.g,width and num(width,2500) or 75)
    local most=width and num(width,2500) or goal and goal+10 or 75
    goal=goal or most*187//200
    local prefix,lead=f.p or '',0
    lead=#prefix:match('^ *') prefix=prefix:sub(lead+1)
    local full=#prefix prefix=prefix:gsub(' +$','')
    each(x,a,function(r)
      local l,p,nl                                                        -- the line, the next byte in it
      local tabs,other,first,indent,nextindent,col,last=false,0,0,0,0,0,0
      local function getc()                                               -- nil at the end of the file
        if not l then l,nl=r:line() p=1 if not nl and l=='' then l='' nl=nil return end end
        local c=l:sub(p,p) p=p+1
        if c=='' then if nl then l=nil return '\n' end p=#l+1 return end
        return c
      end
      local function space(c)
        while true do
          if c==' ' then col=col+1 elseif c=='\t' then tabs=true col=(col//8+1)*8 else return c end
          c=getc()
        end
      end
      local function getprefix()
        col=0
        local c=space(getc())
        if prefix=='' then nextindent=math.min(lead,col)
        else
          nextindent=col
          for k=1,#prefix do if c~=prefix:sub(k,k) then return c end col=col+1 c=getc() end
          c=space(c)
        end
        return c
      end
      local at_=0
      local function pad(n)
        local to=at_+n
        if tabs then local t=to//8*8 if at_+1<t then while at_<t do x.out('\t') at_=(at_//8+1)*8 end end end
        if at_<to then x.out((' '):rep(to-at_)) at_=to end
      end
      local words={}
      local function putline(i,ind)
        at_=0 pad(indent) x.out(prefix) at_=at_+#prefix pad(ind-at_)
        local e=words[i].next-1
        for k=i,e do x.out(words[k].text) at_=at_+#words[k].text if k<e then pad(words[k].space) end end
        last=at_ x.out('\n')
      end
      local function plan()                                               -- best breaks from the end to the front
        local n=#words
        words[n+1]={cost=0,len=most}
        for s=n,1,-1 do
          if s%256==0 then tick() end
          local best,len,w=MAX,s==1 and first or other,s
          local this=words[s]
          len=len+#this.text
          repeat
            w=w+1
            local nxt=words[w]
            local cost=nxt.cost
            if w<=n then
              cost=cost+short(goal-len)
              if nxt.next<=n then cost=cost+short(len-nxt.line)/2 end
            end
            if s==1 and last>0 then cost=cost+short(len-last)/2 end
            if cost<best then best=cost this.next=w this.line=len end
            if w>n then break end
            len=len+words[w-1].space+#nxt.text
          until len>=most
          local b,prev=LINE,words[s-1]
          if prev then
            if prev.period then b=prev.final and b-SENTENCE or b+NOBREAK
            elseif prev.punct then b=b-PUNCT
            elseif s>2 and words[s-2].final then b=b+sq(200)//(#prev.text+2) end
          end
          if this.paren then b=b-PAREN elseif this.final then b=b+sq(150)//(#this.text+2) end
          this.cost=best+b
        end
      end
      local function same(c) return nextindent==indent and col>=nextindent+full and c~='\n' and c~=nil end
      local function setother(s)
        if f.s then other=first
        elseif f.c then other=s and col or first
        elseif f.t then if s and col~=first then other=col elseif other==first then other=first==0 and 3 or 0 end
        else other=first end
      end
      local size=0
      local function flush()                                              -- a paragraph too long for the memory of the original is cut where it hurts least
        plan()
        local n,split,best,i=#words-1,#words,MAX,words[1].next
        while i<=n do
          local w=words[i]
          local c=w.cost-words[w.next].cost
          if c<best then split,best=i,c end
          best=best+9
          i=w.next
        end
        i=1 while i<split do putline(i,i==1 and first or other) i=words[i].next end
        words=table.move(words,split,n,1,{})
        size=0 for _,w in ipairs(words) do size=size+#w.text end
      end
      local function getline(c)
        repeat
          local t={}
          repeat
            t[#t+1]=c size=size+1
            if size>=5000 and words[1] then setother(true) flush() end
            c=getc()
          until not c or c:find('%s')
          local s=concat(t)
          col=col+#s
          local core=s:gsub('[%)%]\'"]+$','')
          if core=='' then core=s:sub(1,1) end
          local w={text=s,paren=s:find('^[%([\'`"]')~=nil,punct=s:find('%p$')~=nil,period=core:find('[.?!]$')~=nil}
          local start=col
          c=space(c)
          w.space=col-start
          w.final=not c or w.period and (c=='\n' or w.space>1)
          if c=='\n' or not c or f.u then w.space=w.final and 2 or 1 end
          words[#words+1]=w
          if #words>=999 then setother(true) flush() end
        until c=='\n' or not c
        return getprefix()
      end
      local c=getprefix()
      while true do
        tick()
        last=0
        while c=='\n' or not c or nextindent<indent or col<nextindent+full do
          at_=0
          if col>nextindent or c and c~='\n' then
            pad(nextindent)
            local s=prefix:sub(1,math.max(0,col-at_)) x.out(s) at_=at_+#s
            if c and c~='\n' then pad(col-at_) end
            if not c and col>=nextindent+#prefix then x.out('\n') end
          end
          while c and c~='\n' do x.out(c) c=getc() end
          if not c then return end
          x.out('\n')
          c=getprefix()
          if nextindent<indent then indent=nextindent end
        end
        indent,first=nextindent,col
        words,size={},0
        c=getline(c)
        setother(same(c))
        if f.s then
        elseif f.c then if same(c) then repeat c=getline(c) until not (same(c) and col==other) end
        elseif f.t then if same(c) and col~=first then repeat c=getline(c) until not (same(c) and col==other) end
        else while same(c) and col==other do c=getline(c) end end
        words[#words].period,words[#words].final=true,true
        local keep=c
        plan()
        local n,i=#words-1,1
        while i<=n do putline(i,i==1 and first or other) i=words[i].next end
        c=keep
      end
    end,'cannot open '.."'%s'"..' for reading: %s')
  end)
end

def('join','a:e:i1:2:j:o:t:v:z','ignore-case=i check-order nocheck-order header zero-terminated=z',function(x,f,a,list)
  if #a<2 then die(#a==0 and 'missing operand\nTry \'join --help\' for more information.' or 'missing operand after '..q(a[1])..'\nTry \'join --help\' for more information.') end
  if a[3] then die('extra operand '..q(a[3])..'\nTry \'join --help\' for more information.') end
  if a[1]=='-' and a[2]=='-' then die('both files cannot be standard input') end
  local function field(s) local n=count(s) if not n or n==0 then die('invalid field number: '..q(s)) end return n end
  local key={field(f['1'] or f.j or '1'),field(f['2'] or f.j or '1')}
  local lone,format={},nil
  for _,o in ipairs(list) do
    local k,v=o[1],o[2]
    if k=='a' or k=='v' then
      if v~='1' and v~='2' then die('invalid file number: '..q(v)) end
      lone[tonumber(v)]=true
    elseif k=='o' and v~='auto' then
      format=format or {}
      for w in v:gmatch('[^, \t]+') do
        local file,n=w:match('^([12])%.(%d+)$')
        if w=='0' then format[#format+1]={0}
        elseif file and tonumber(n)>0 then format[#format+1]={tonumber(file),tonumber(n)}
        else die(w:match('^[^012]') and 'invalid file number in field spec: '..q(w) or w:match('^%d%.') and 'invalid field number: '..q(w:sub(3)) or 'invalid field specifier: '..q(w)) end
      end
    end
  end
  local sep=f.t if sep=='\\0' then sep='\0' elseif sep and #sep>1 then die('multi-character tab '..q(sep)) end
  local eol,filler=f.z and '\0' or '\n',f.e or ''
  local blank=f.z and '[ \t\n]' or '[ \t]'
  local function split(l)
    local t,i={},1
    if sep=='' then t[1]=l
    elseif sep then
      while true do local j=l:find(sep,i,true) t[#t+1]=l:sub(i,(j or 0)-1) if not j then break end i=j+1 end
    else
      i=l:find('[^'..blank:sub(2,-2)..']') if not i then return t end
      while true do
        local j,e=l:find(blank..'+',i)
        t[#t+1]=l:sub(i,(j or 0)-1)
        if not j then break end
        i=e+1
        if i>#l then t[#t+1]='' break end
      end
    end
    return t
  end
  local r1<close>,e1=source(x,a[1])
  if not r1 then die(a[1]..': '..e1) end
  local r2<close>,e2=source(x,a[2])
  if not r2 then die(a[2]..': '..e2) end
  local odd,warned=false,{}
  local side={{r=r1,n=0,k=1},{r=r2,n=0,k=2}}
  local function step(s)                                                  -- the next line of a side; reports wrong order as the original does
    local l,nl=s.r:line(eol)
    if not nl and l=='' then s.now=nil return end
    s.n=s.n+1
    if s.n%1024==0 then tick() end
    local t=split(l)
    local w=t[key[s.k]] or ''
    t.key=f.i and w:lower() or w
    if s.prev and not f['nocheck-order'] and (f['check-order'] or odd) and not warned[s.k] and t.key<s.prev then
      x.err(a[s.k]..':'..s.n..': is not sorted: '..l)
      if f['check-order'] then die('',1) end
      warned[s.k]=true
    end
    s.prev=t.key s.now=t
    return t
  end
  local auto={}
  local function put(l1,l2)
    local t={}
    local function add(l,n) local s=l and l[n] t[#t+1]=s and s~='' and s or filler end
    if format then for _,o in ipairs(format) do if o[1]==0 then if l1 then add(l1,key[1]) else add(l2,key[2]) end else add(o[1]==1 and l1 or o[1]==2 and l2 or nil,o[2]) end end
    else
      add(l1 or l2,key[l1 and 1 or 2])
      for k,l in ipairs{l1 or false,l2 or false} do
        if l or auto[k] then for n=1,auto[k] or #l do if n~=key[k] then add(l,n) end end end
      end
    end
    x.out(concat(t,sep and sep~='' and sep or ' ')..eol)
  end
  local s,t=side[1],side[2]
  step(s) step(t)
  if f.o=='auto' then auto={s.now and #s.now or 0,t.now and #t.now or 0} end
  if f.header and (s.now or t.now) then
    put(s.now,t.now) s.prev,t.prev=nil,nil
    if s.now then step(s) end if t.now then step(t) end
  end
  while s.now and t.now do
    local x1,x2=s.now.key,t.now.key
    if x1<x2 then if lone[1] then put(s.now,nil) end odd=true step(s)
    elseif x2<x1 then if lone[2] then put(nil,t.now) end odd=true step(t)
    else
      local g1,g2={},{}
      repeat g1[#g1+1]=s.now step(s) until not s.now or s.now.key~=x1
      repeat g2[#g2+1]=t.now step(t) until not t.now or t.now.key~=x2
      if not f.v then for _,l in ipairs(g1) do for _,m in ipairs(g2) do put(l,m) end end end
    end
  end
  for k,z in ipairs(side) do                                              -- the rest of the longer side, also to look at its order
    if lone[k] or not f['nocheck-order'] then
      while z.now do if lone[k] then put(k==1 and z.now or nil,k==2 and z.now or nil) end step(z) end
    end
  end
  if warned[1] or warned[2] then x.err('input is not in sorted order') end
end)

def('csplit','b:f:kn:sqz','suffix-format:=b prefix:=f keep-files=k digits:=n silent=s quiet=s elide-empty-files=z suppress-matched',function(x,f,a)
  if #a<2 then die((a[1] and 'missing operand after '..q(a[1]) or 'missing operand').."\nTry 'csplit --help' for more information.") end
  local digits=count(f.n or '2',100) or die('invalid number: '..q(f.n))
  local pattern=f.b or '%0'..digits..'d'
  if f.b then
    local seen=0
    for c in f.b:gsub('%%%%',''):gmatch("%%[%d%.%-+ #0']*(.?)") do seen=seen+1 if not c:find('^[diuoxX]$') then die(c=='' and 'missing conversion specifier in suffix' or 'invalid conversion specifier in suffix: '..c) end end
    if seen==0 then die('missing % conversion specification in suffix') elseif seen>1 then die('too many % conversion specifications in suffix') end
    pattern=pattern:gsub("'",''):gsub('[iu]$','d')
  end
  local specs,last={},0
  for i=2,#a do
    local s=a[i]
    local mark,re,off=s:match('^([/%%])(.*)%1([^/%%]*)$')
    if re then
      off=off=='' and 0 or tointeger(off:match('^[+-]?%d+$') and tonumber(off)) or die(s..': integer expected after delimiter')
      specs[#specs+1]={re=N.shell_regex(re) or die(s..': invalid regular expression'),off=off,skip=mark=='%',text=s,times=0}
    elseif s:match('^[/%%]') then die(s..': closing delimiter '..q(s:sub(1,1))..' missing')
    elseif s:match('^{.*}$') and specs[1] then
      local n=s:sub(2,-2)
      specs[#specs].times=n=='*' and math.huge or count(n) or die(s..': integer required between '..q('{')..' and '..q('}'))
    else
      local n=count(s) or die(q(s)..': invalid pattern')
      if n==0 then die('0: line number must be greater than zero') end
      if n<last then die('line number '..q(s)..' is smaller than preceding line number, '..last) end
      if n==last then x.err('warning: line number '..q(s)..' is the same as preceding line number',0) end
      last=n specs[#specs+1]={line=n,text=s,times=0}
    end
  end
  local data,e=slurp(x,a[1])
  if not data then die('cannot open '..q(a[1])..' for reading: '..e) end
  local list,open_end=rows(data)
  local pos,cur,made,out_=1,0,{},nil                                      -- next line to write, the line looked at last, files, the open one
  local function put(to) for i=pos,to-1 do out_[#out_+1]=list[i]..(i==#list and open_end and '' or '\n') end pos=math.max(pos,to) end
  local function finish()
    local s=concat(out_) out_=nil
    if f.z and s=='' then return end
    local name=(f.f or 'xx')..pattern:format(#made)
    local ok,why_=save(name,s)
    if not ok then die(name..': '..why_) end
    made[#made+1]=name
    if not f.s and not f.q then x.out(#s..'\n') end
  end
  local ok,err=pcall(function()
    for _,p in ipairs(specs) do
      local k=0
      while k<=p.times do
        tick()
        local function lost(what) die(q(p.text)..': '..what..(k>0 and ' on repetition '..k or '')) end
        if p.line then
          local to=p.line*(k+1)
          out_={}
          if f['suppress-matched'] and pos>#list then lost('line number out of range') end
          if to>#list+1 then put(#list+1) finish() if p.times==math.huge then return end lost('line number out of range') end
          put(to) finish()
          if f['suppress-matched'] then pos=pos+1 elseif pos>#list then if p.times==math.huge then return end lost('line number out of range') end
          cur=pos-1
        else
          if not p.skip then out_={} end
          local hit
          repeat cur=cur+1 until cur>#list or p.re(list[cur])
          hit=cur<=#list
          if not hit then
            if not p.skip then put(#list+1) finish() else pos=#list+1 end
            if p.times==math.huge then return end
            lost('match not found')
          end
          local to=cur+p.off
          if to>#list+1 or to<pos then lost('line number out of range') end
          if p.skip then pos=to else put(to) finish() end
          if p.off>0 then cur=to end
          if f['suppress-matched'] then pos=pos+1 end
        end
        k=k+1
      end
    end
    out_={} put(#list+1) finish()
  end)
  if not ok then
    if not f.k then x.flush() for _,name in ipairs(made) do os.remove(name) end end
    error(err,0)
  end
end)

def('shuf','ei:n:o:rz','echo=e input-range:=i head-count:=n output:=o random-source: repeat=r zero-terminated=z',function(x,f,a,list)
  local sep,items,lo,size=f.z and '\0' or '\n',nil,nil,nil
  local want=math.huge
  for _,o in ipairs(list) do if o[1]=='n' then want=math.min(want,count(o[2]) or die('invalid line count: '..q(o[2]))) end end
  if f.i then
    if f.e then die("cannot combine -e and -i options\nTry 'shuf --help' for more information.") end
    if a[1] then die('extra operand '..q(a[1]).."\nTry 'shuf --help' for more information.") end
    local s,e=f.i:match('^(%d+)%-(%d+)$')
    lo,e=tointeger(s),tointeger(e)
    if not lo or not e or lo>e+1 then die('invalid input range: '..q(f.i)) end
    size=e-lo+1
  elseif f.e then items=a size=#a
  else
    if a[2] then die('extra operand '..q(a[2]).."\nTry 'shuf --help' for more information.") end
    local s,e=slurp(x,a[1] or '-')
    if not s then die(a[1]..': '..e) end
    items=rows(s,sep) size=#items
  end
  local rnd=random
  if f['random-source'] then
    local s,e=slurp(x,f['random-source'])
    if not s then die(f['random-source']..': '..e) end
    local p=1
    rnd=function(n)
      local k,m=0,1
      while m<n do k=(k<<8)|(s:byte(p) or die(f['random-source']..': end of file')) p=p+1 m=m<<8 end
      return k%n
    end
  end
  local out=x.out
  local h<close> =f.o and (io.open(f.o,'wb') or die(f.o..': '..why(select(2,io.open(f.o,'wb'))))) or nil
  if h then out=function(s) h:write(s) end end
  if f.r then
    if size==0 and want>0 then die('no lines to repeat') end
    local i=0
    while i<want do i=i+1 if i%256==0 then tick() end local k=rnd(size) out((items and items[k+1] or lo+k)..sep) end
    return
  end
  local swap={}                                                           -- Fisher and Yates; only moved places are kept, so a wide range costs nothing
  for i=0,math.min(want,size)-1 do
    if i%256==0 then tick() end
    local j=i+rnd(size-i)
    local v=swap[j] or j
    swap[j]=swap[i] or i swap[i]=nil
    out((items and items[v+1] or lo+v)..sep)
  end
end)

def('tsort','','',function(x,_,a)
  if a[2] then die('extra operand '..q(a[2]).."\nTry 'tsort --help' for more information.") end
  local s,e=slurp(x,a[1] or '-')
  if not s then die(a[1]..': '..e) end
  local item,names,first={},{},nil
  local function get(w) if not item[w] then item[w]={name=w,n=0,to={}} names[#names+1]=w end return item[w] end
  for w in s:gmatch('[^ \t\n]+') do
    local i=get(w)
    if not first then first=i else if first~=i then insert(first.to,1,i) i.n=i.n+1 end first=nil end
  end
  if first then die((a[1] or '-')..': input contains an odd number of tokens') end
  table.sort(names)
  local left=#names
  while left>0 do
    local queue={}
    for _,w in ipairs(names) do local i=item[w] if i.n==0 and not i.done then queue[#queue+1]=i end end
    local k=1
    while queue[k] do
      local i=queue[k] k=k+1
      if k%256==0 then tick() end
      x.out(i.name..'\n') i.done=true left=left-1
      for _,t in ipairs(i.to) do t.n=t.n-1 if t.n==0 then queue[#queue+1]=t end end
    end
    if left>0 then                                                        -- print one loop and cut it
      x.err((a[1] or '-')..': input contains a loop:')
      local loop
      repeat
        for _,w in ipairs(names) do
          tick()
          local i=item[w]
          if i.n>0 then
            if not loop then loop=i
            else
              local stop
              for p,t in ipairs(i.to) do
                if t==loop then
                  if i.link then
                    while loop do
                      local nxt=loop.link
                      x.err(loop.name)
                      if loop==i then t.n=t.n-1 remove(i.to,p) break end
                      loop.link=nil loop=nxt
                    end
                    while loop do local nxt=loop.link loop.link=nil loop=nxt end
                    stop=true
                  else i.link=loop loop=i end
                  break
                end
              end
              if stop then break end
            end
          end
        end
      until not loop
    end
  end
end)

do  -- numfmt
  local UNITS='KMGTPEZY'
  local BASE={auto=1000,si=1000,iec=1024,['iec-i']=1024}
  local function num(v) return tointeger(v) and ('%d'):format(tointeger(v)) or ('%.0f'):format(v) end
  local ROUND={up=math.ceil,down=math.floor,['from-zero']=function(v) return v<0 and math.floor(v) or math.ceil(v) end,
    ['towards-zero']=function(v) return v<0 and math.ceil(v) or math.floor(v) end,nearest=function(v) return v<0 and math.ceil(v-0.5) or math.floor(v+0.5) end}
  local function pick(what,v,ok) if ok[v] then return v end die('invalid argument '..q(v)..' for '..q('--'..what)..'\nValid arguments are:\n  - '..concat(ok.list,"\n  - ").."\nTry 'numfmt --help' for more information.") end
  local function set(s) local t={list={}} for w in s:gmatch('%S+') do t[w]=true t.list[#t.list+1]=q(w) end return t end
  def('numfmt','d:z','from: from-unit: to: to-unit: round: padding: suffix: grouping delimiter:=d field: debug header:: format: invalid: zero-terminated=z',function(x,f,a)
    local from=pick('from',f.from or 'none',set'none auto si iec iec-i')
    local to=pick('to',f.to or 'none',set'none si iec iec-i')
    local round=ROUND[pick('round',f.round or 'from-zero',set'up down from-zero towards-zero nearest')]
    local bad=pick('invalid',f.invalid or 'abort',set'abort fail warn ignore')
    local function unit(s)
      if not s then return 1 end
      local d,u=s:match('^(%d*)(%a*)$')
      local p=u and u~='' and UNITS:find(u:sub(1,1),1,true)
      local n=d and (d=='' and 1 or tointeger(d))
      if not n or n==0 or u~='' and (not p or #u>1 and u:sub(2)~='i') then die('invalid unit size: '..q(s)) end
      return u=='' and n or n*(#u>1 and 1024 or 1000)^p
    end
    local fu,tu=unit(f['from-unit']),unit(f['to-unit'])
    local width,left,prec,pre,post,zero=0,false,nil,'','',false
    if f.padding then width=tointeger(f.padding:match('^%-?%d+$') and tonumber(f.padding)) if not width or width==0 then die('invalid padding value '..q(f.padding)) end left=width<0 width=math.abs(width) end
    if f.format then
      if f.grouping then die('--grouping cannot be combined with --format') end
      local b,flags,w,p,e=f.format:gsub('%%%%','\1'):match("^([^%%]*)%%([' 0-]*)(%-?%d*)(%.?%d*)f([^%%]*)$")
      if not b then
        if not f.format:gsub('%%%%',''):find('%%') then die('format '..q(f.format)..' has no % directive') end
        if f.format:gsub('%%%%',''):gsub('%%','',1):find('%%') then die('format '..q(f.format)..' has too many % directives') end
        die('invalid format '..q(f.format)..', directive must be %[0][\'][-][N][.][N]f')
      end
      pre,post=b:gsub('\1','%%'),e:gsub('\1','%%')
      zero=flags:find('0') and true
      if w~='' and w~='0' then if flags:find('-') or w:sub(1,1)=='-' then left=true end width=math.abs(tonumber(w)) end
      if p~='' then prec=tonumber(p:sub(2)) or 0 end
    end
    local fields={}
    if f.field then
      for w in f.field:gmatch('[^,]+') do
        local b,e=w:match('^(%d*)%-(%d*)$')
        if w:match('^%d+$') then b,e=w,w end
        if not b or b=='0' then die(b and 'fields are numbered from 1' or 'invalid field value '..q(w)) end
        fields[#fields+1]={tonumber(b) or 1,tonumber(e) or math.huge}
      end
    else fields[1]={1,1} end
    if f.d and #f.d>1 then die('the delimiter must be a single character') end
    local failed=false
    local function convert(s,n)                                           -- one field; nil = left as it is
      local p=s
      local suffix=f.suffix
      if suffix and #p>#suffix and p:sub(-#suffix)==suffix then p=p:sub(1,-#suffix-1) end
      local gap=#p:match('^[ \t]*')
      local pad=width
      if pad==0 and not f.d and (gap>0 or n>1) then pad=#s end
      p=p:sub(gap+1)
      local sign,int,frac,rest=p:match('^(%-?)(%d*)(%.?%d*)(.*)$')
      local msg
      if int=='' and frac=='' or frac=='.' then msg='invalid number: '..q(p)
      elseif #int:gsub('^0+','')>27 then msg='value too large to be converted: '..q(p) end
      local v,places=0,0
      if not msg then
        v=frac=='' and tointeger(int) or tonumber(int..frac) or tonumber(int)
        if frac~='' then places=#frac-1 end
        if sign=='-' then v=-v end
        local more=rest:gsub('^[ \t]+','')
        if more~='' then
          local k=UNITS:find(more:sub(1,1),1,true)
          if not k then msg='invalid suffix in input: '..q(p)
          elseif from=='none' then msg='rejecting suffix in input: '..q(p)..' (consider using --from)'
          else
            local base,used=BASE[from],1
            if from=='auto' and more:sub(2,2)=='i' then base,used=1024,2
            elseif from=='iec-i' then if more:sub(2,2)=='i' then used=2 else msg="missing 'i' suffix in input: "..q(p)..' (e.g Ki/Mi/Gi)' end end
            v=v*(base+0.0)^k places=0
            if not msg and #more>used then msg='invalid suffix in input '..q(p)..': '..q(more:sub(used+1)) end
          end
        elseif from=='iec-i' then msg="missing 'i' suffix in input: "..q(p)..' (e.g Ki/Mi/Gi)' end
      end
      if msg then
        if bad=='abort' then die(msg,2) end
        if bad~='ignore' then x.err(msg,0) if bad=='fail' then failed=true end end
        return
      end
      if fu~=1 or tu~=1 then v=v*fu/tu end
      local s_
      local function digits_(v,n) return ('%'..(zero and '0'..width or '')..'.'..n..'f'):format(v) end
      if to=='none' then
        local digits=prec or places
        if math.abs(v)>=1e18 and digits+18>18 then
          msg='value too large to be printed: '..q(('%g'):format(v))..' (consider using --to)'
          if bad=='abort' then die(msg,2) end if bad~='ignore' then x.err(msg,0) if bad=='fail' then failed=true end end return
        end
        if math.type(v)=='integer' and digits==0 then s_=zero and ('%0'..width..'d'):format(v) or tostring(v)
        else local m=10.0^digits s_=digits_(digits==0 and round(v) or round(v*m)/m,digits) end
      else
        local base,k=BASE[to]+0.0,0
        v=v+0.0
        while math.abs(v)>=base and k<#UNITS do v=v/base k=k+1 end
        local digits=prec and math.min(k*3,prec) or math.abs(v)<10 and 1 or 0
        local m=10.0^digits
        v=round(v*m)/m
        if math.abs(v)>=base and k<#UNITS then v=v/base k=k+1 end
        s_=digits_(v,prec or v~=0 and math.abs(v)<10 and k>0 and 1 or 0)
        if k>0 then s_=s_..UNITS:sub(k,k)..(to=='iec-i' and 'i' or '') end
      end
      if suffix then s_=s_..suffix end
      if #s_<pad then s_=left and s_..(' '):rep(pad-#s_) or (' '):rep(pad-#s_)..s_ end
      return pre..s_..post
    end
    local function line(l)
      local t,i,n={},1,1
      while true do
        local j,e
        if f.d then j=l:find(f.d,i,true) e=j
        else local w=l:match('^[ \t\n]*[^ \t\n]*()',i) if w<=#l then j,e=w,w end end
        local s=l:sub(i,(j or 0)-1)
        for _,r in ipairs(fields) do if n>=r[1] and n<=r[2] then s=convert(s,n) or s break end end
        t[#t+1]=s
        if not j then break end
        t[#t+1]=f.d or ' ' i=e+1 n=n+1
      end
      return concat(t)
    end
    local eol=f.z and '\0' or '\n'
    if a[1] then for _,w in ipairs(a) do x.out(line(w)..eol) end
    else
      local head=f.header==true and 1 or f.header and (count(f.header) or die('invalid header value '..q(f.header))) or 0
      local r=stdin(x)
      while true do
        tick()
        local l,nl=r:line(eol)
        if not nl and l=='' then break end
        if head>0 then head=head-1 else l=line(l) end
        x.out(l..(nl and eol or ''))
      end
    end
    if failed then return 2 end
  end)
end

do  -- factor: small divisors, then Pollard's rho with Miller and Rabin's test
  local function mul(a,b,m)
    if a<1<<31 and b<1<<31 then return a*b%m end
    local r=0
    local step=m<1<<31 and 31 or m<1<<47 and 16 or m<1<<55 and 8 or 1
    local mask=(1<<step)-1
    for k=(63+step-1)//step*step-step,0,-step do
      if step==1 then r=r>=m-r and r-(m-r) or r+r if b>>k&1==1 then r=r>=m-a and r-(m-a) or r+a end
      else r=((r<<step)%m+a*((b>>k)&mask)%m)%m end
    end
    return r
  end
  local function pow(b,e,m) local r=1 b=b%m while e>0 do if e&1==1 then r=mul(r,b,m) end b=mul(b,b,m) e=e>>1 end return r end
  local function prime(n)
    if n<2 then return false end
    for _,p in ipairs{2,3,5,7,11,13,17,19,23,29,31,37} do if n%p==0 then return n==p end end
    local d,s=n-1,0
    while d&1==0 do d=d>>1 s=s+1 end
    for _,a in ipairs{2,3,5,7,11,13,17,19,23,29,31,37} do
      local y=pow(a,d,n)
      if y~=1 and y~=n-1 then
        local ok=false
        for _=2,s do y=mul(y,y,n) if y==n-1 then ok=true break end end
        if not ok then return false end
      end
    end
    return true
  end
  local function gcd(a,b) while b~=0 do a,b=b,a%b end return a end
  local function split(n,t)
    if n==1 then return end
    if prime(n) then t[#t+1]=n return end
    for c=1,n do
      local y,z,g=2,2,1
      local function f(v) v=mul(v,v,n) return v>=n-c and v-(n-c) or v+c end
      while g==1 do
        local p,sy,sz=1,y,z
        for _=1,128 do y=f(y) z=f(f(z)) local d=math.abs(y-z) if d~=0 then p=mul(p,d,n) end end
        tick()
        g=gcd(p,n)
        if g==n then g=1 y,z=sy,sz repeat y=f(y) z=f(f(z)) g=gcd(math.abs(y-z),n) until g~=1 end
      end
      if g~=n then split(g,t) return split(n//g,t) end
    end
  end
  def('factor','h','exponents=h',function(x,f,a)
    local function one(w)
      local d=w:match('^%+?(%d+)$')
      local n=tointeger(d)
      if not d then return x.err(q(w)..' is not a valid positive integer') end
      if not n then return x.err(q(w)..' is too large') end
      local s,t={},{}
      local r,p=n,2
      if r>1 then while p<=r//p and p<3000 do while r%p==0 do t[#t+1]=p r=r//p end p=p==2 and 3 or p+2 end if p>r//p then if r>1 then t[#t+1]=r end else split(r,t) end end
      table.sort(t)
      local i=1
      while t[i] do local k=i while t[k+1]==t[i] do k=k+1 end if f.h then s[#s+1]=t[i]..(k>i and '^'..k-i+1 or '') else for _=i,k do s[#s+1]=t[i] end end i=k+1 end
      x.out(n..':'..(s[1] and ' ' or '')..concat(s,' ')..'\n')
    end
    if a[1] then for _,w in ipairs(a) do one(w) end return end
    for w in text(x):gmatch('%S+') do tick() one(w) end
  end)
end

def('jot','rcnb:w:s:p:','',function(x,f,a)                                -- jot [reps [begin [end [step]]]] of BSD
  local function dec(s) return #(s:match('%.(%d*)$') or '') end
  local function num(i,what) local s=a[i] if s==nil or s=='-' then return end return tonumber(s) or (what=='begin' or what=='end') and #s==1 and s:byte() or die('bad '..what..' value: '..s) end
  if #a>4 then die('usage: jot [-cnr] [-b word] [-w word] [-s string] [-p precision] [reps [begin [end [s]]]]') end
  local reps,from,to,by=num(1,'reps'),num(2,'begin'),num(3,'end'),num(4,'s')
  local prec=tonumber(f.p) or math.max(from and dec(a[2]) or 0,to and dec(a[3]) or 0)
  if reps then reps=math.floor(reps) end
  if f.r then from=from or 1 to=to or 100 reps=reps or 100
  else
    if not from and not to then from=1 reps=reps or 100 by=by or 1
    elseif not from then reps=reps or 100 by=by or 1 from=to-reps*by+by
    elseif not to then reps=reps or 100 by=by or 1
    elseif by then
      if by==0 then reps=reps or 0 else local n=math.floor((to-from+by)/by) if n<=0 then die('impossible stepsize') end reps=reps and reps>0 and math.min(reps,n) or n end
    elseif reps then if reps==0 then die('infinite sequences cannot be bounded') end by=reps==1 and 0 or (to-from)/(reps-1)
    else by=to>from and 1 or -1 reps=math.floor((to-from+by)/by) end
  end
  local fmt=f.w
  if fmt then
    local flags,c=fmt:gsub('%%%%',''):match('%%([-+ #0-9.]*l*)(%a)')
    if not c then fmt=fmt:gsub('%%$','%%%%')..'%.'..prec..'f'
    else fmt=fmt:gsub('%%([-+ #0-9.]*)l*(%a)',function(m,k) return '%'..m..(k=='D' and 'd' or k=='O' and 'o' or k=='U' and 'd' or k=='u' and 'd' or k) end) end
    fmt={fmt,c and c:find('[dDiuUoOxXc]') and true,flags}
  end
  local i=0
  while reps==0 or i<reps do
    if i%256==0 then tick() end
    local v
    if f.r then local span=to-from+(prec==0 and 1 or 0) v=from+(random(1<<53)/2.0^53)*span if prec==0 then v=math.floor(v) end
    else v=from+i*by end
    if i>0 then x.out(f.s or '\n') end
    if f.b then x.out(f.b)
    elseif fmt then x.out(fmt[1]:format(fmt[2] and math.floor(v) or v))
    elseif f.c then x.out(string.char(math.floor(v)&255))
    else x.out(('%.'..prec..'f'):format(v)) end
    i=i+1
  end
  if not f.n then x.out('\n') end
end)

do  -- pr
  def('pr',nil,nil,function(x,v)
    local args,cols,first,last={'pr'},nil,1,math.huge
    for i=2,#v do                                                         -- -COLUMN and +FIRST[:LAST] are no usual options
      local c,rest=v[i]:match('^%-(%d+)(.*)$')
      local b,e=v[i]:match('^%+(%d+):?(%d*)$')
      local prev=v[i-1]
      if c and not (prev:match('^%-[a-zA-Z]*[hlowWND]$')) then cols=tonumber(c) if rest~='' then args[#args+1]='-'..rest end
      elseif b then first,last=tonumber(b),tonumber(e) or math.huge
      else args[#args+1]=v[i] end
    end
    local f,a=getopt(x,args,'acdD:e::fFh:i::Jl:mn::N:o:rs::S::tTvw:W:','pages: columns: across=a show-control-chars=c double-space=d date-format:=D expand-tabs::=e form-feed=F header:=h output-tabs::=i join-lines=J length:=l merge=m number-lines::=n first-line-number:=N indent:=o no-file-warnings=r separator::=s sep-string::=S omit-header=t omit-pagination=T show-nonprinting=v width:=w page-width:=W')
    local function num(k,what,least) local n=count(f[k]) if not n or n<(least or 1) then die("'"..what.."' invalid number of "..(k=='l' and 'lines' or 'characters')..': '..q(f[k])) end return n end
    if f.pages then local b,e=f.pages:match('^(%d+):?(%d*)$') if not b then die('invalid page range '..q(f.pages)) end first,last=tonumber(b),tonumber(e) or math.huge end
    if f.columns then cols=count(f.columns) or die('invalid number of columns: '..q(f.columns)) end
    if cols==0 then die('invalid number of columns: '..q('0')) end
    if cols and f.m then die('cannot specify number of columns when printing in parallel') end
    if f.a and f.m then die('cannot specify both printing across and printing in parallel') end
    local many=cols and cols>1 or f.m
    local length,width,margin=f.l and num('l','-l PAGE_LENGTH') or 66,f.W and num('W','-W PAGE_WIDTH') or f.w and num('w','-w PAGE_WIDTH') or 72,f.o and num('o','-o MARGIN',0) or 0
    local bare=f.t or f.T
    local body=length if not bare and length>10 then body=length-10 elseif length<=10 then bare=true end
    if f.d then body=math.max(1,body//2) end
    local feed=f.f or f.F
    local sep,cut=' ',many or f.W
    if f.s then sep=f.s==true and '\t' or f.s cut=(f.w or f.W) and true or false
    elseif f.S then sep=f.S==true and '' or f.S
    elseif f.J then sep='\t' end
    if f.J then cut=false end
    local given=f.s or f.S or f.J
    local digits,mark=5,'\t'
    if f.n and f.n~=true then local c,d=f.n:match('^(%D?)(%d*)$') if not c then die("'-n' extra characters or invalid number in the argument: "..q(f.n)) end mark=c~='' and c or mark digits=tonumber(d) or 5 end
    local gap=mark=='\t' and 8-digits%8 or 1
    local numw=f.n and digits+gap or 0
    local function layout(n) local w=(width-(f.m and numw or 0)-(n-1)*#sep)//n if w<1 then die('page width too narrow') end return w end
    local tabs=many or f.i
    local tabw=f.i and f.i~=true and tonumber(f.i:match('%d+$')) or 8
    local intab,inw='\t',8
    if f.e and f.e~=true then local c,d=f.e:match('^(%D?)(%d*)$') intab=c~='' and c or intab inw=tonumber(d) or 8 end
    local function clean(l,limit)                                         -- one line of input as it is printed, cut to the width of its column
      if f.e and l:find(intab,1,true) then
        local t,col={},0
        for i=1,#l do local c=l:sub(i,i) if c==intab then local n=inw-col%inw t[#t+1]=(' '):rep(n) col=col+n elseif c=='\b' then t[#t+1]=c col=math.max(0,col-1) else t[#t+1]=c col=col+1 end end
        l=concat(t)
      end
      if f.v or f.c then l=l:gsub('[%c\127-\255]',function(c) local b=c:byte() if c=='\t' and not f.v or c=='\b' and not f.v then return c end if f.v or b>=128 then return ('\\%03o'):format(b) end return '^'..string.char(b~64) end) end
      if not limit or #l<=limit and not l:find('\t',1,true) then return l end
      local col=0
      for i=1,#l do local c=l:byte(i) col=c==9 and (col//8+1)*8 or c==8 and math.max(0,col-1) or col+1 if col>limit then return l:sub(1,i-1) end end
      return l
    end
    local line_no=f.N and tointeger(f.N:match('^%-?%d+$') and tonumber(f.N)) or 1
    if f.N and not tonumber(f.N) then die("'-N NUMBER' invalid starting line number: "..q(f.N)) end
    local col=0
    local function space(to)                                              -- moves to a column, with tabs as pr does
      if tabs then while to-col>1 and (col//tabw+1)*tabw<=to do x.out('\t') col=(col//tabw+1)*tabw end end
      if to>col then x.out((' '):rep(to-col)) col=to end
    end
    local function put(s)                                                 -- text; with tabs also its runs of spaces are written as tabs, and those at the end are left out
      if not tabs then x.out(s) col=col+#s return end
      for gap_,w in s:gmatch('( *)([^ ]*)') do if w~='' then space(col+#gap_) x.out(w) col=col+#w:gsub('\t','') end end                       -- a tab of the text does not count, as in the original
    end
    local function number() local s=('%'..digits..'d'):format(line_no) line_no=line_no+1 return s:sub(-digits) end
    local function header(name,when,page)
      if bare or page<first or page>last then return end
      local d=os.date(f.D or '%Y-%m-%d %H:%M',when) local p='Page '..page
      local free=math.max(0,width-#d-#name)
      local room=math.max(0,free-#p)
      x.out('\n\n'..(' '):rep(margin)..d..(' '):rep(math.max(1,room>>1))..name..(' '):rep(math.max(1,room-(room>>1)))..p..'\n\n\n')
    end
    local function footer(left,page) if bare or page<first or page>last then return end if feed then x.out('\f') else x.out(('\n'):rep(left+5)) end end
    local function show(cells,n,page)                                     -- one output line; cells[i]=nil: nothing there
      if page<first or page>last then return end
      col=0
      local colw=layout(n)
      if margin>0 then x.out((' '):rep(margin)) end
      local pos=0
      if f.n and (f.m or not many) then local s=number() x.out(s) col=#s if many then space(col+gap) pos=col else x.out(mark) col=col+gap end end
      local start=pos
      for i=1,n do
        local c=cells[i]
        if c then
          if i>1 then
            if given then
              if cut then space(start-#sep) end
              x.out(sep) col=col+#sep
            else space(start) end
          end
          c=clean(c,cut and colw)
          put(c)
        elseif f.m and i>1 then if cut then space(start-#sep) end if given then x.out(sep) col=col+#sep else space(start) end end
        start=start+colw+#sep
      end
      x.out(f.d and '\n\n' or '\n')
    end
    local function textof(l) if f.n and many and not f.m then local s=number()..(mark=='\t' and (' '):rep(gap) or mark) return s..l end return l end
    local function open_(p)
      if p=='-' then return stdin(x),os.time(),'' end
      local r,e=open(p)
      if not r then if not f.r then x.err(p..': '..e) end x.code=1 return end
      return r,attr(p,'modification'),p
    end
    if f.m then
      local rs={} for _,p in ipairs(a[1] and a or {'-'}) do local r=open_(p) if r then rs[#rs+1]=r end end
      local g<close> =setmetatable({},{__close=function() for _,r in ipairs(rs) do Reader.__close(r) end end})
      local n=#rs if n==0 then return end
      layout(n)
      local page,live=1,n
      local ended={}
      local function row() local t,any={},false for i,r in ipairs(rs) do if not ended[i] then local l,nl=r:line() if nl or l~='' then t[i]=l any=true else ended[i]=true end end end return any and t end
      local t=row()
      while t do
        tick()
        header(f.h or '',os.time(),page)
        local k=0
        while t and k<body do show(t,n,page) k=k+1 t=row() end
        footer((body-k)*(f.d and 2 or 1)+(f.d and (length-10)%2 or 0),page)
        page=page+1
      end
      live=nil
      return
    end
    for _,p in ipairs(a[1] and a or {'-'}) do
      local r<close>,when,name=open_(p)
      if r then
        if f.N==nil then line_no=1 else line_no=tonumber(f.N) end
        local page,n=1,cols or 1
        local pending
        local function next_() local l,nl if pending then l,pending=pending,nil return l end l,nl=r:line() if nl or l~='' then return l end end
        local l=next_()
        while l do
          tick()
          local list,feedpage={},false
          while l and #list<body*n do
            local i=l:find('\f',1,true)
            if i then local rest=l:sub(i+1) if i>1 then list[#list+1]=l:sub(1,i-1) end if rest~='' then pending=rest end feedpage=true l=next_() break end
            list[#list+1]=l l=next_()
          end
          header(f.h or name,when,page)
          local shown=0
          if n==1 then for _,s in ipairs(list) do show({s},1,page) shown=shown+1 end
          elseif f.a then
            for i=1,#list,n do local t={} for k=1,n do if list[i+k-1] then t[k]=textof(list[i+k-1]) end end show(t,n,page) shown=shown+1 end
          else
            if #list==body*n then                                         -- a full page: every column has all lines
              for i,s in ipairs(list) do list[i]=textof(s) end
              for i=1,body do local t={} for k=1,n do t[k]=list[(k-1)*body+i] end show(t,n,page) end shown=body
            else
              for i,s in ipairs(list) do list[i]=textof(s) end
              local start,at_1={},1
              for k=1,n do start[k]=at_1 at_1=at_1+#list//n+(k<=#list%n and 1 or 0) end start[n+1]=at_1
              for i=1,(#list+n-1)//n do local t={} for k=1,n do if start[k]+i-1<start[k+1] then t[k]=list[start[k]+i-1] end end show(t,n,page) shown=shown+1 end
            end
          end
          if feedpage and f.t and not f.T and l then x.out('\f') end
          footer((body-shown)*(f.d and 2 or 1)+(f.d and (length-10)%2 or 0),page)
          page=page+1
        end
      end
    end
  end)
end

do  -- ptx: an index of all words in their context, the usual output of the GNU version
  def('ptx','AF:GM:ORS:TW:b:fg:i:o:rtw:','auto-reference=A flag-truncation:=F traditional=G macro-name:=M format: right-side-refs=R sentence-regexp:=S word-regexp:=W break-file:=b ignore-case=f gap-size:=g ignore-file:=i only-file:=o references=r typeset-mode=t width:=w',function(x,f,a)
    if f.G or f.O or f.T or f.format or f.W or f.S or f.b then die('only the plain output of GNU ptx is supported') end
    local gap,width=count(f.g or '3') or die('invalid gap width: '..q(f.g)),count(f.w or (f.t and '100' or '72')) or die('invalid line width: '..q(f.w))
    local mark=f.F or '/'
    local function set(p) if not p then return end local s,e=slurp(x,p) if not s then die(p..': '..e) end local t={} for _,w in ipairs((rows(s))) do t[f.f and w:upper() or w]=true end return t end
    local ignore,only=set(f.i),set(f.o)
    local texts,occ,longest={},{},0
    for k,p in ipairs(a[1] and a or {'-'}) do
      local s,e=slurp(x,p)
      if not s then die(p..': '..e) end
      texts[k]=s
      local from=1
      while from<=#s do                                                   -- one context: a sentence, with -r one line
        tick()
        local stop,nxt
        if f.r then stop=s:find('\n',from,true) or #s+1 nxt=stop+1
        else
          local i=from
          while true do
            local b,e=s:find('[.?!][%]"\')}]*',i)
            if not b then stop,nxt=#s+1,#s+1 break end
            if e==#s or s:find('^[\t\n]',e+1) or s:find('^  ',e+1) then stop=e+1 nxt=s:match('^[ \t\n]*()',e+1) break end
            i=b+1
          end
        end
        local ref,rs,re=nil,nil,nil
        local body=from
        if f.r then rs,re=s:match('^()[^ \t\n]*()',from) ref=s:sub(rs,re-1) body=s:match('^[ \t]*()',re) end
        local last=stop while last>body and s:find('^%s',last-1) do last=last-1 end
        local i=body
        while true do
          local b,e=s:find('%a+',i)
          if not b or b>=last then break end
          local w=f.f and s:sub(b,e):upper() or s:sub(b,e)
          longest=math.max(longest,e-b+1)
          if not (ignore and ignore[w]) and (not only or only[w]) then occ[#occ+1]={w=w,b=b,e=e+1,left=body,right=last,k=k,n=#occ,ref=ref} end
          i=e+1
        end
        from=nxt
      end
    end
    if f.A then local line,at_1={},{} for k,s in ipairs(texts) do line[k],at_1[k]=1,1 end for _,o in ipairs(occ) do local s=texts[o.k] while true do local j=s:find('\n',at_1[o.k],true) if not j or j>=o.b then break end line[o.k]=line[o.k]+1 at_1[o.k]=j+1 end o.ref=(a[1] and a[o.k]~='-' and a[o.k] or '')..':'..line[o.k] end end
    table.sort(occ,function(p,s) if p.w~=s.w then return p.w<s.w end return p.n<s.n end)
    local refw=0
    for _,o in ipairs(occ) do refw=math.max(refw,#(o.ref or '')) end
    local hasref=f.A or f.r
    if f.A and not f.R and a[1] and a[1]~='-' then refw=refw+1 end
    if hasref and not f.R then width=math.max(0,width-refw-gap) end
    local half=width//2
    local beforew,keyw=math.max(0,half-gap-2*#mark),half-2*#mark
    for n,o in ipairs(occ) do
      if n%64==0 then tick() end
      local s=texts[o.k]
      local function step(i,limit) if s:find('^%a',i) then return math.min(limit,s:match('^%a+()',i)) end return i+1 end
      local function backward(i,stop) while i>stop and s:find('^%s',i-1) do i=i-1 end return i end
      local function forward(i) return s:match('^%s*()',i) end
      local cur,kend=o.e,o.e
      while cur<o.right and cur<=o.b+keyw do kend=cur cur=step(cur,o.right) end
      if cur<=o.b+keyw then kend=cur end
      local keycut=mark~='' and kend<o.right
      kend=backward(kend,o.b)
      local lstart=o.left
      if o.b-lstart>half+longest then lstart=step(o.b-half-longest,o.b) end
      local bs,be=lstart,backward(o.b,lstart)
      while bs+beforew<be do bs=step(bs,be) end
      local beforecut=mark~='' and backward(bs,1)>o.left
      bs=forward(bs)                                                      -- may pass the end: that makes room for the text behind the word
      local tailw,ts,te,tailcut=beforew-(be-bs)-gap,1,1,false
      if tailw>0 then
        ts=forward(kend) te=ts cur=te
        while cur<o.right and cur<ts+tailw do te=cur cur=step(cur,o.right) end
        if cur<ts+tailw then te=cur end
        if te>ts then keycut=false tailcut=mark~='' and te<o.right end
        te=backward(te,ts)
      end
      local headw,hs,he,headcut=keyw-(kend-o.b)-gap,1,1,false
      if headw>0 then
        he=backward(bs,1) hs=lstart
        while hs+headw<he do hs=step(hs,he) end
        if he>hs then beforecut=false headcut=mark~='' and hs>o.left end
        hs=math.min(forward(hs),math.max(hs,he))
      end
      local function part(i,j) return i<j and s:sub(i,j-1):gsub('%s',' ') or '' end
      local function pad(k) return (' '):rep(math.max(0,k)) end
      local m=#mark
      local t={}
      if hasref and not f.R then t[1]=o.ref..(f.A and ':' or '')..pad(refw+gap-#o.ref-(f.A and 1 or 0)) elseif not hasref then t[1]=pad(gap) end
      if ts<te then t[#t+1]=part(ts,te)..(tailcut and mark or '')..pad(half-gap-(be-bs)-(beforecut and m or 0)-(te-ts)-(tailcut and m or 0))
      else t[#t+1]=pad(half-gap-(be-bs)-(beforecut and m or 0)) end
      t[#t+1]=(beforecut and mark or '')..part(bs,be)..pad(gap)..part(o.b,kend)..(keycut and mark or '')
      if hs<he then t[#t+1]=pad(half-(kend-o.b)-(keycut and m or 0)-(he-hs)-(headcut and m or 0))..(headcut and mark or '')..part(hs,he)
      elseif hasref and f.R then t[#t+1]=pad(half-(kend-o.b)-(keycut and m or 0)) end
      if hasref and f.R then t[#t+1]=pad(gap)..o.ref end
      x.out(concat(t)..'\n')
    end
  end)
end

-- ---------- checksums and encodings ----------
def('sum','rs','sysv=s',function(x,f,a)
  local sysv for _,o in ipairs(select(3,getopt(x,x.argv,'rs','sysv=s'))) do sysv=o[1]=='s' end
  each(x,a,function(r,p)
    local v,n=0,0
    for s in r.pull,r do
      n=n+#s
      for i=1,#s do
        local b=s:byte(i)
        if sysv then v=v+b else v=((v>>1)+((v&1)<<15)+b)&0xffff end
        if i%16384==0 then tick() end
      end
    end
    if sysv then v=v&0xffffffff v=(v&0xffff)+(v>>16) v=(v&0xffff)+(v>>16) x.out(('%d %d%s\n'):format(v,(n+511)//512,p and ' '..p or ''))
    else x.out(('%05d %5d%s\n'):format(v,(n+1023)//1024,p and #a>1 and ' '..p or '')) end
  end)
end)

local blake                                                               -- blake(length in bytes) -> object with update, final (hex)
do
  local IV={0x6a09e667f3bcc908,0xbb67ae8584caa73b,0x3c6ef372fe94f82b,0xa54ff53a5f1d36f1,0x510e527fade682d1,0x9b05688c2b3e6c1f,0x1f83d9abfb41bd6b,0x5be0cd19137e2179}
  local S={}
  for row in ('0123456789abcdef ea489fd61c02b753 b8c052fdae367194 7931dcbe265a40f8 905724afe1bc683d 2c6a0b834d75fe19 c51fed4a0763928b db7ec13950f4862a 6fe9b308c2d714a5 a2847615fb9e3cd0'):gmatch('%S+') do
    local t={} for c in row:gmatch('.') do t[#t+1]=tonumber(c,16)+1 end S[#S+1]=t
  end
  S[11],S[12]=S[1],S[2]
  local G={{1,5,9,13},{2,6,10,14},{3,7,11,15},{4,8,12,16},{1,6,11,16},{2,7,12,13},{3,8,9,14},{4,5,10,15}}
  local function block(h,s,p,n,last)
    local m,v={string.unpack('<i8i8i8i8i8i8i8i8i8i8i8i8i8i8i8i8',s,p)},table.move(IV,1,8,9,{unpack(h,1,8)})
    v[13]=v[13]~n if last then v[15]=~v[15] end
    for i=1,12 do
      local o=S[i]
      for k=1,8 do
        local g=G[k]
        local ia,ib,ic,id=g[1],g[2],g[3],g[4]
        local a,b,c,d=v[ia],v[ib],v[ic],v[id]
        a=a+b+m[o[2*k-1]] d=d~a d=d>>32|d<<32 c=c+d b=b~c b=b>>24|b<<40
        a=a+b+m[o[2*k]] d=d~a d=d>>16|d<<48 c=c+d b=b~c b=b>>63|b<<1
        v[ia],v[ib],v[ic],v[id]=a,b,c,d
      end
    end
    for i=1,8 do h[i]=h[i]~v[i]~v[i+8] end
  end
  blake=function(len)
    local h,rest,n={unpack(IV)},'',0
    h[1]=h[1]~0x01010000~len
    return {update=function(_,s)
      s=rest..s
      local p=1
      while #s-p+1>128 do n=n+128 block(h,s,p,n) p=p+128 if n%8192==0 then tick() end end
      rest=s:sub(p)
    end,final=function()
      n=n+#rest block(h,rest..('\0'):rep(128-#rest),1,n,true)
      return (string.pack('<i8i8i8i8i8i8i8i8',unpack(h,1,8)):sub(1,len):gsub('.',function(c) return ('%02x'):format(c:byte()) end))
    end}
  end
end
do  -- md5sum … b2sum
  local LONG=' binary=b check=c text=t warn=w zero=z tag ignore-missing quiet status strict'
  local function sums(name,alg,label,size)
    def(name,name=='b2sum' and 'bcl:twz' or 'bctwz',(name=='b2sum' and 'length:=l' or '')..LONG,function(x,f,a)
      local len=size
      if f.l then
        local n=count(f.l) or die('invalid length: '..q(f.l))
        if n%8~=0 then die('invalid length: '..q(f.l)..'\n'..x.name..': length is not a multiple of 8') end
        if n>512 then die('invalid length: '..q(f.l)..'\n'..x.name..": maximum digest length for 'BLAKE2b' is 512 bits") end
        len=n==0 and size or n//8
      end
      local function usage(s) die(s.."\nTry '"..x.name.." --help' for more information.") end
      if f.tag and f.c then usage('the --tag option is meaningless when verifying checksums') end
      if f.z and f.c then usage('the --zero option is not supported when verifying checksums') end
      for _,k in ipairs{'ignore-missing','status','w','quiet','strict'} do if f[k] and not f.c then usage('the --'..(k=='w' and 'warn' or k)..' option is meaningful only when verifying checksums') end end
      local function digest(r,bytes_)
        local h=alg and O().digest.new(alg) or blake(bytes_ or len)
        for s in r.pull,r do h:update(s) end
        return h:final()
      end
      if not f.c then
        return each(x,a,function(r,p)
          p=p or '-'
          local h=digest(r)
          local esc=''
          if not f.z and p:find('[\\\n]') then esc='\\' p=p:gsub('[\\\n]',{['\\']='\\\\',['\n']='\\n'}) end
          local eol=f.z and '\0' or '\n'
          if f.tag then x.out(esc..label..(len<size and '-'..len*8 or '')..' ('..p..') = '..h..eol)
          else x.out(esc..h..(f.b and ' *' or '  ')..p..eol) end
        end)
      end
      local single
      each(x,a,function(r,list)
        list=list and list~='-' and qf(list) or "'standard input'"
        local wrong,unread,mismatch,good,seen,n=0,0,0,false,false,0
        local kind=name=='b2sum' and 'BLAKE2' or label
        for _,l in r:records() do
          n=n+1 tick()
          l=l:gsub('\r$','')
          if l:sub(1,1)~='#' then
            local esc,rest=l:match('^[ \t]*(\\?)(.*)$')
            local h,p,bits
            p,h=rest:match('^'..label..'%-?%d* ?%((.*)%) ?= ?(%x+)$')
            if p then bits=rest:match('^'..label..'%-(%d+)') if name~='b2sum' and bits then h=nil end
            else
              local h1,one,p1=rest:match('^(%x+) ([ *]?)(.+)$')
              if h1 and #h1~=size*2 and name~='b2sum' then h1=nil end
              if h1 and one=='' then if single~=false then single=true h,p=h1,p1 end                           -- "hash name": the first line decides between the two forms
              elseif h1 then if single then h,p=h1,one..p1 else single=false h,p=h1,p1 end end
            end
            if h and (name=='b2sum' and #h%2==0 and #h>0 and #h<=128 and (not bits or #h*4==tonumber(bits)) or #h==size*2) then
              seen=true
              if esc~='' then p=p:gsub('\\(.)',{n='\n',['\\']='\\'}) end
              local s<close>,e=source(x,p)
              if not s then
                if not (f['ignore-missing'] and not sattr(p)) then
                  x.err(qf(p)..': '..e) unread=unread+1
                  if not f.status then x.out(p..': FAILED open or read\n') end
                end
              else
                local same=digest(s,#h//2)==h:lower()
                if same then good=true else mismatch=mismatch+1 end
                if not f.status and not (same and f.quiet) then x.out(p..(same and ': OK\n' or ': FAILED\n')) end
              end
            else
              wrong=wrong+1
              if f.w then x.err(list..': '..n..': improperly formatted '..kind..' checksum line',x.code) end
            end
          end
        end
        if not seen then return x.err(list..': no properly formatted '..kind..' checksum lines found') end
        if not f.status then
          local function warn(k,one,many) if k>0 then x.err('WARNING: '..k..' '..(k==1 and one or many),x.code) end end
          warn(wrong,'line is improperly formatted','lines are improperly formatted')
          warn(unread,'listed file could not be read','listed files could not be read')
          warn(mismatch,'computed checksum did NOT match','computed checksums did NOT match')
          if f['ignore-missing'] and not good then x.err(list..': no file was verified') end
        end
        if mismatch>0 or unread>0 or f.strict and wrong>0 or f['ignore-missing'] and not good then x.code=1 end
      end)
    end)
  end
  sums('md5sum','md5','MD5',16) sums('sha1sum','sha1','SHA1',20) sums('sha224sum','sha224','SHA224',28) sums('sha256sum','sha256','SHA256',32)
  sums('sha384sum','sha384','SHA384',48) sums('sha512sum','sha512','SHA512',64) sums('b2sum',nil,'BLAKE2b',64)
end

local coder                                                               -- coder(name) -> encode(s), decode(s) for whole groups, group sizes
do
  local upper='ABCDEFGHIJKLMNOPQRSTUVWXYZ'
  local MAP={base64=upper..upper:lower()..'0123456789+/',base64url=upper..upper:lower()..'0123456789-_',base32=upper..'234567',base32hex='0123456789ABCDEFGHIJKLMNOPQRSTUV',base16='0123456789ABCDEF',
    base2msbf='01',base2lsbf='01',z85='0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-:+=^!/*?&<>()[]{}@%$#'}
  local KIND={base64={6,3,4},base32={5,5,8},base16={4,1,2},base2={1,1,8}}   -- bits a character, bytes and characters of a group
  coder=function(name)
    local map=MAP[name]
    local val={} for i=1,#map do val[map:byte(i)]=i-1 end
    if name=='base16' then for i=10,15 do val[('%x'):format(i):byte()]=i end end
    if name=='z85' then
      return function(s)
        if #s%4~=0 then return nil,'invalid input (length must be multiple of 4 characters)' end
        return (s:gsub('....',function(w) local n,t=string.unpack('>I4',w),{} for i=5,1,-1 do t[i]=map:sub(n%85+1,n%85+1) n=n//85 end return concat(t) end))
      end,function(s)
        local t={}
        for i=1,#s,5 do
          local n=0
          for k=i,i+4 do local v=val[s:byte(k)] if not v then return concat(t),true end n=n*85+v end
          if n>0xffffffff then return concat(t),true end
          t[#t+1]=string.pack('>I4',n)
        end
        return concat(t)
      end,4,5
    end
    local bits,from,to=unpack(KIND[name:match('^base%d+$') and name~='base2' and name or name:match('^base%d%d') or 'base2'])
    local lsb=name=='base2lsbf'
    local pads=bits>4
    local fmt='>I'..from
    local two={} local n2=1<<bits                                         -- two characters at once
    for i=0,n2*n2-1 do local h,l=i>>bits,i&(n2-1) two[i]=map:sub(h+1,h+1)..map:sub(l+1,l+1) end
    local function one(s) local n,t=string.unpack(fmt,s),{} for k=to//2,1,-1 do t[k]=two[n&(n2*n2-1)] n=n>>2*bits end local r=concat(t) return lsb and r:reverse() or r end
    local function encode(s)
      local t,full={},#s-#s%from
      for i=1,full,from do t[#t+1]=one(s:sub(i,i+from-1)) end
      if full<#s then
        local rest=s:sub(full+1)
        local chars=(#rest*8+bits-1)//bits
        t[#t+1]=one(rest..('\0'):rep(from-#rest)):sub(1,chars)..('='):rep(to-chars)
      end
      return concat(t)
    end
    local function decode(s)                                              -- s: whole groups; second value: there was an error
      local t={}
      for i=1,#s,to do
        local n,k=0,0
        while k<to do
          local v=val[s:byte(lsb and i+to-1-k or i+k)]
          if not v then break end
          n=n<<bits|v k=k+1
        end
        if k==to then t[#t+1]=string.pack(fmt,n)
        else
          local whole=k*bits//8
          t[#t+1]=string.pack(fmt,n<<bits*(to-k)):sub(1,pads and whole or 0)
          if not pads or whole==0 or (whole*8+bits-1)//bits~=k or s:sub(i+k,i+to-1)~=('='):rep(to-k) then return concat(t),true end
        end
      end
      return concat(t)
    end
    return encode,decode,from,to
  end
end
def('base32 basenc','diw:','decode=d ignore-garbage=i wrap:=w base64 base64url base32 base32hex base16 base2msbf base2lsbf z85',function(x,f,a,list)
  local kind=x.name=='base32' and 'base32'
  for _,o in ipairs(list) do if o[1]:match('^base') or o[1]=='z85' then kind=o[1] end end
  if x.name=='base32' and kind~='base32' then die("unrecognized option '--"..kind.."'\nTry 'base32 --help' for more information.") end
  if not kind then die("missing encoding type\nTry 'basenc --help' for more information.") end
  if a[2] then die('extra operand '..q(a[2]).."\nTry '"..x.name.." --help' for more information.") end
  local width=count(f.w or '76') or die('invalid wrap size: '..q(f.w))
  local encode,decode,_,to=coder(kind)
  local r<close>,e=source(x,a[1] or '-')
  if not r then die(a[1]..': '..e) end
  if f.d then
    local rest=''
    local junk=kind=='z85' and '[^0-9A-Za-z.:+=^!/*?&<>()%[%]{}@%%$#%-]' or kind=='base16' and '[^0-9A-F]' or kind:match('^base2.sbf') and '[^01]' or kind=='base64' and '[^A-Za-z0-9+/=]' or kind=='base64url' and '[^A-Za-z0-9_=%-]' or kind=='base32' and '[^A-Z2-7=]' or '[^0-9A-V=]'
    for s in r.pull,r do
      tick()
      s=rest..s:gsub(f.i and junk or '\n','')
      local full=#s-#s%to
      local d,bad=decode(s:sub(1,full))
      x.out(d)
      if bad then die('invalid input') end
      rest=s:sub(full+1)
    end
    if rest~='' then if not kind:match('^base32') then x.out((decode(rest..('\1'):rep(to-#rest)))) end die('invalid input') end
    return
  end
  local col=0
  while true do
    tick()
    local s=take(r,61440)
    if s=='' then break end
    local d,bad=encode(s)
    if not d then die(bad) end
    if width==0 then x.out(d)
    else
      local i=1
      while i<=#d do
        local part=d:sub(i,i+width-col-1)
        x.out(part) col=col+#part i=i+#part
        if col==width then x.out('\n') col=0 end
      end
    end
  end
  if col>0 then x.out('\n') end
end)

-- ---------- dd, truncate, shred ----------
local function human(n,base)                                              -- as "1.5 MB", "1.4 MiB": one digit behind the point below 10, rounded to the nearest
  local k,v=0,n+0.0
  local units=base==1000 and {'','k','M','G','T','P','E'} or {'','Ki','Mi','Gi','Ti','Pi','Ei'}
  while v>=base and k<6 do v=v/base k=k+1 end
  local s=(k>0 and v<9.95) and ('%.1f'):format(v) or ('%.0f'):format(v)
  if tonumber(s)>=base then k=k+1 s='1.0' end
  return s..' '..units[k+1]..'B',k
end
def('dd',nil,nil,function(x,v)
  local o={}
  local function hint(s) die(s.."\nTry 'dd --help' for more information.") end
  for i=2,#v do
    local k,s=v[i]:match('^(%a+)=(.*)$')
    if v[i]=='--help' or v[i]=='--version' then x.out('Usage: dd [OPERAND]...\n') return end
    if v[i]~='--' then
      if not k or not (' if of bs ibs obs cbs count skip seek iseek oseek conv iflag oflag status '):find(' '..k..' ',1,true) then hint('unrecognized operand '..q(v[i])) end
      k=k=='iseek' and 'skip' or k=='oseek' and 'seek' or k
      if o[k] and (k=='conv' or k:match('flag$')) then s=o[k]..','..s end o[k]=s
    end
  end
  local function flags(k,ok,what) local t={} for w in (o[k] or ''):gmatch('[^,]+') do if not (' '..ok..' '):find(' '..w..' ',1,true) then hint('invalid '..what..': '..q(w)) end t[w]=true end return t end
  local conv=flags('conv','ascii ebcdic ibm block unblock lcase ucase sparse swab sync excl nocreat notrunc noerror fdatasync fsync','conversion')
  for _,w in ipairs{'ascii','ebcdic','ibm','block','unblock'} do if conv[w] then die('conversion '..q(w)..' is not supported') end end
  local iflag=flags('iflag','append direct directory dsync sync fullblock nonblock noatime nocache noctty nofollow binary text count_bytes skip_bytes seek_bytes','input flag')
  local oflag=flags('oflag','append direct directory dsync sync fullblock nonblock noatime nocache noctty nofollow binary text seek_bytes','output flag')
  if o.status and not (' none noxfer progress '):find(' '..o.status..' ',1,true) then hint('invalid status level: '..q(o.status)) end
  local function num(k,default) if not o[k] then return default end return bytes(o[k]) or die('invalid number: '..q(o[k])) end
  local function size(k,default) local n=num(k,default) if n<1 then die('invalid number: '..q(o[k])) end return n end
  local bs=size('bs',512)
  local ibs,obs=o.bs and bs or size('ibs',512),o.bs and bs or size('obs',512)
  local limit,skip,seek=num('count'),num('skip',0),num('seek',0)
  if limit and not iflag.count_bytes then limit=limit*ibs end
  if not iflag.skip_bytes then skip=skip*ibs end
  if not oflag.seek_bytes then seek=seek*obs end
  if skip<0 or seek<0 or limit and limit<0 then die('invalid number: value too large') end
  local start=N.mach_ms()
  local r<close>,e=source(x,o['if'] or '-')
  if not r then die('failed to open '..q(o['if'])..': '..(e=='Is a directory' and e or e)) end
  local dest=x.out
  local file_
  if o.of=='/dev/stdout' or o.of=='/dev/fd/1' then o.of=nil end
  if o.of then
    local there=attr(o.of)
    if there and conv.excl then die('failed to open '..q(o.of)..': File exists') end
    if not there and conv.nocreat then die('failed to open '..q(o.of)..': No such file or directory') end
    if there and there.mode=='directory' then die('failed to open '..q(o.of)..': Is a directory') end
    file_,e=io.open(o.of,oflag.append and 'ab' or there and (conv.notrunc or seek>0) and 'r+b' or 'wb')
    if not file_ then die('failed to open '..q(o.of)..': '..why(e)) end
  end
  local guard<close> =setmetatable({},{__close=function() if file_ then file_:close() end end})
  if file_ then
    if seek>0 and not oflag.append then
      if not conv.notrunc and attr(o.of,'mode')=='file' then require('posix.unistd').truncate(o.of,seek) end
      file_:seek('set',seek)
    end
    dest=function(s) local ok,m=file_:write(s) if not ok then die('writing to '..q(o.of)..': '..why(m)) end end
  end
  if skip>0 then
    if r.mine and r.file:seek('end') and attr(o['if'],'mode')=='file' then
      if skip>(attr(o['if'],'size') or 0) and o.status~='none' then x.err(o['if']..': cannot skip to specified offset',0) end
      r.file:seek('set',skip)
    else
      if r.mine then r.file:seek('set',0) end
      local left=skip
      while left>0 do tick() local s=take(r,math.min(left,65536)) if s=='' then if o.status~='none' then x.err("'standard input': cannot skip to specified offset",0) end break end left=left-#s end
    end
  end
  local got,put,odd=0,0,nil
  local step=ibs>=65536 and math.min(ibs,1<<20) or 65536//ibs*ibs         -- whole blocks at once
  while not limit or got<limit do
    tick()
    local s=take(r,limit and math.min(step,limit-got) or step)
    if s=='' then break end
    got=got+#s
    if conv.sync and #s%ibs~=0 and got%ibs~=0 then s=s..('\0'):rep(ibs-got%ibs) end
    if conv.swab then s=s:gsub('(.)(.)','%2%1') end
    if conv.ucase then s=s:upper() elseif conv.lcase then s=s:lower() end
    put=put+#s
    dest(s)
  end
  if file_ then local ok,m=file_:flush() if not ok then die('writing to '..q(o.of)..': '..why(m)) end end
  if o.status~='none' then
    x.flush()
    x.raw(('%d+%d records in\n%d+%d records out\n'):format(got//ibs,got%ibs>0 and 1 or 0,put//obs,put%obs>0 and 1 or 0))
    if o.status~='noxfer' then
      local t=math.max((N.mach_ms()-start)/1000,1e-6)
      local si,k=human(put,1000)
      local iec,j=human(put,1024)
      x.raw(('%d byte%s%s copied, %.6g s, %s/s\n'):format(put,put==1 and '' or 's',k==0 and '' or j==0 and ' ('..si..')' or ' ('..si..', '..iec..')',t,(human(put/t,1000))))
    end
  end
end)

def('truncate','cor:s:','no-create=c io-blocks=o reference:=r size:=s',function(x,f,a)
  local function hint(s) die(s.."\nTry 'truncate --help' for more information.") end
  local op,n
  if f.s then
    local m,s=f.s:match('^%s*([+%-<>/%%]?)%s*(.*)$')
    op=m n=bytes(s:gsub('^%d+[mgt]',string.upper),true) if not n then die('Invalid number: '..q(f.s:gsub('^%s*[<>/%%]?',''))) end
    if (op=='/' or op=='%') and n==0 then die('division by zero') end
  end
  if f.r and f.s and op=='' then hint('you must specify a relative '..q('--size')..' with '..q('--reference')) end
  if f.o and not f.s then hint(q('--io-blocks')..' was specified but '..q('--size')..' was not') end
  if not f.s and not f.r then hint('you must specify either '..q('--size')..' or '..q('--reference')) end
  if not a[1] then hint('missing file operand') end
  local base
  if f.r then base=attr(f.r,'size') or die('cannot stat '..q(f.r)..': No such file or directory') end
  local truncate=require('posix.unistd').truncate
  for _,p in ipairs(a) do
    tick()
    local st=attr(p)
    local e
    if st and st.mode=='directory' then e='Is a directory'
    elseif not st and not f.c then local h h,e=io.open(p,'ab') if h then h:close() e=nil else e=why(e) end end
    if e then x.err('cannot open '..q(p)..' for writing: '..e)
    elseif st or not f.c then
      local old=base or st and st.size or 0
      local k=n and f.o and n*(st and st.blksize or 4096) or n
      local new=not op and base or op=='' and k or op=='+' and old+k or op=='-' and math.max(0,old-k) or op=='<' and math.min(old,k) or op=='>' and math.max(old,k) or op=='/' and old//k*k or (old+k-1)//k*k
      local ok,m=truncate(p,new)
      if not ok then x.err('failed to truncate '..q(p)..' at '..new..' bytes: '..why(m)) end
    end
  end
end)

def('shred','fn:s:uvxz','force=f iterations:=n size:=s remove::=u verbose=v exact=x zero=z random-source:',function(x,f,a)
  if not a[1] then die("missing file operand\nTry 'shred --help' for more information.") end
  local passes=count(f.n or '3') or die('invalid number of passes: '..q(f.n))
  local size=f.s and (bytes(f.s) or die('invalid file size: '..q(f.s)))
  for _,p in ipairs(a) do
    local st=attr(p)
    if st and st.mode=='file' and f.f and not N.access(p,2) then sys.lchmod(p,N.str_mode(st.permissions)|128) end
    local h,e
    if st and st.mode~='file' then e=st.mode=='directory' and 'Is a directory' or 'invalid file type'
    elseif not st then e='No such file or directory' else h,e=io.open(p,'r+b') e=e and why(e) end
    if not h then x.err(p..': '..(e=='invalid file type' and e or 'failed to open for writing: '..e))
    else
      local g<close> =h
      local len=size or st.size
      if not size and not f.x then len=(len+4095)//4096*4096 end
      local total=passes+(f.z and 1 or 0)
      for k=1,total do
        local zero=k>passes
        if f.v then x.err(('%s: pass %d/%d (%s)...'):format(p,k,total,zero and '000000' or 'random'),x.code) end
        h:seek('set',0)
        local left=len
        while left>0 do
          tick()
          local n=math.min(left,65536)
          local ok,m=h:write(zero and ('\0'):rep(n) or O().random(n))
          if not ok then x.err(p..': error writing at offset '..len-left..': '..why(m)) break end
          left=left-n
        end
        h:flush()
      end
      if f.u then
        if f.v then x.err(p..': removing',x.code) end
        if len~=st.size or true then require('posix.unistd').truncate(p,0) end
        local dir,name=p:match('^(.*/)([^/]*)$') dir,name=dir or '',name or p
        local now=p
        for n=#name,1,-1 do                                               -- the name goes as well: shorter and shorter runs of "0"
          local to=dir..('0'):rep(n)
          if not sattr(to) and os.rename(now,to) then if f.v then x.err(now..': renamed to '..to,x.code) end now=to end
        end
        local ok,m=os.remove(now)
        if not ok then x.err(p..': failed to remove: '..why(m)) elseif f.v then x.err(p..': removed',x.code) end
      end
    end
  end
end)

-- ---------- files ----------
local unistd=require('posix.unistd')
local function modes(spec,old,mask)                                       -- "644", "u=rw,go+r" -> mode, nil when it is none; mask: the umask, for clauses that name nobody
  if spec:match('^[0-7]+$') then local n=tonumber(spec,8) return n<=4095 and n or nil end
  local m=old
  for clause in (spec..','):gmatch('(.-),') do
    local who,ops=clause:match('^([ugoa]*)([+=%-].*)$')
    if not who then return end
    local keep=who=='' and mask or 0
    if who=='' or who:find('a') then who='ugo' end
    for op,what in ops:gmatch('([+=%-])([^+=%-]*)') do
      if not what:match('^[rwxXst]*$') and not what:match('^[ugo]$') then return end
      for w in who:gmatch('.') do
        local shift=({u=6,g=3,o=0})[w]
        local bits=(what:find('r') and 4 or 0)|(what:find('w') and 2 or 0)|(what:find('[xX]') and 1 or 0)
        if what:match('^[ugo]$') then bits=m>>({u=6,g=3,o=0})[what]&7 end
        local set=bits<<shift&~keep
        if op=='=' then m=m&~(7<<shift)|set elseif op=='+' then m=m|set else m=m&~set end
      end
    end
  end
  return m
end
local umask=require('posix.sys.stat').umask
local function masked() local m=umask(18) umask(m) return m end
local function hintless(x,s) die(s..'\n'..(x.name:match('diff') and x.name..': ' or '').."Try '"..x.name.." --help' for more information.") end
local function operands(x,a,least,most)
  if #a<least then hintless(x,a[1] and 'missing operand after '..qq(a[#a]) or 'missing operand') end
  if most and #a>most then hintless(x,'extra operand '..qq(a[most+1])) end
end
def('link','','',function(x,_,a)
  operands(x,a,2,2)
  local ok,e=unistd.link(a[1],a[2])
  if not ok then die('cannot create link '..q(a[2])..' to '..q(a[1])..': '..why(e)) end
end)
def('unlink','','',function(x,_,a)
  operands(x,a,1,1)
  local ok,e=unistd.unlink(a[1])
  if not ok then die('cannot unlink '..q(a[1])..': '..why(e)) end
end)
def('mkfifo','m:Z','mode:=m',function(x,f,a)
  operands(x,a,1)
  local mode=f.m and (modes(f.m,438,masked()) or die('invalid mode'))
  for _,p in ipairs(a) do
    local ok,e=require('posix.sys.stat').mkfifo(p,mode or 438)
    if not ok then x.err('cannot create fifo '..q(p)..': '..why(e)) elseif mode then sys.lchmod(p,mode) end
  end
end)
def('mknod','m:Z','mode:=m',function(x,f,a)
  local mode=f.m and (modes(f.m,438,masked()) or die('invalid mode'))
  local kind=a[2] and a[2]:sub(1,1)
  if kind and kind~='p' and #a<4 and #a>1 then hintless(x,'missing operand after '..q(a[#a])..'\nSpecial files require major and minor device numbers.') end
  if kind=='p' and a[3] then hintless(x,'extra operand '..q(a[3])..'\nFifos do not have major and minor device numbers.') end
  operands(x,a,2,nil)
  if kind=='p' then
    local ok,e=require('posix.sys.stat').mkfifo(a[1],mode or 438)
    if not ok then die(a[1]..': '..why(e)) elseif mode then sys.lchmod(a[1],mode) end
    return
  end
  if not kind:find('[bcu]') then hintless(x,'invalid device type '..q(a[2])) end
  if not count(a[3]) then die('invalid major device number '..q(a[3])) elseif not count(a[4]) then die('invalid minor device number '..q(a[4])) end
  die(a[1]..': Operation not permitted')
end)
local GROUPS={wheel=0,daemon=1,mobile=501}
local function group(s) local ok,g=pcall(require('posix.grp').getgrnam,s) return tointeger(s) or ok and g and g.gr_gid or GROUPS[s] end
-- ls, mkdir, rmdir, rm, cp, mv, ln, touch, chmod, chown (coreutils 8.32, output that is no terminal)
local function tail(p) p=p:gsub('(.)/+$','%1') return p=='/' and p or p:match('[^/]*$') end
local function below(d,n) return (d:sub(-1)=='/' and d or d..'/')..n end
local function inside(d) local l={} for n in lfs.dir(d) do if n~='.' and n~='..' then l[#l+1]=n end end table.sort(l) return l end
local function asked(x,s) x.flush() x.raw(s) local l=stdin(x):line() return l and l:match('^[yY]')~=nil end
local function perms(st) return N.str_mode(st.permissions) end
local function same(p,to) local u,w=attr(p),attr(to) return u and w and u.dev==w.dev and u.ino==w.ino end
local function user(id) local ok,u=pcall(require('posix.pwd').getpwuid,id) return ok and u and u.pw_name or id==0 and 'root' or id==501 and 'mobile' or tostring(id) end
local function team(id) local ok,g=pcall(require('posix.grp').getgrgid,id) return ok and g and g.gr_name or id==0 and 'wheel' or id==501 and 'mobile' or tostring(id) end
local function userid(s) local ok,u=pcall(require('posix.pwd').getpwnam,s) return ok and u and u.pw_uid or ({root=0,mobile=501})[s] or tointeger(s),ok and u and u.pw_gid end
local KIND={directory='d',link='l',socket='s',['named pipe']='p',['char device']='c',['block device']='b'}
def('ls','aAlnogGhis1dRrtSXUfFpmcuqQbNCxkLHvBZw:I:T:','all=a almost-all=A author directory=d classify::=F file-type=p human-readable=h inode=i kibibytes=k numeric-uid-gid=n no-group=G quote-name=Q literal=N recursive=R reverse=r size=s sort: time: time-style: full-time color:: width:=w ignore:=I hide: dereference=L dereference-command-line=H indicator-style: group-directories-first si format: escape=b hide-control-chars=q show-control-chars=N',function(x,f,a,list)
  local form,order,by=nil,nil,nil
  for _,o in ipairs(list) do local k,v=o[1],o[2]
    if k=='l' or k=='n' or k=='o' or k=='g' or k=='full-time' then form='l' elseif k=='1' then if form~='l' then form='1' end elseif k=='m' then form='m' elseif k=='C' or k=='x' then form='1'
    elseif k=='format' then form=({long='l',verbose='l',commas='m',['single-column']='1'})[v] or '1'
    elseif k=='t' or k=='S' or k=='X' or k=='U' or k=='v' then order=k elseif k=='f' then order='U' f.a=true elseif k=='sort' then order=({time='t',size='S',extension='X',none='U',version='v'})[v]
    elseif k=='c' or k=='u' then by=k elseif k=='time' then by=({ctime='c',status='c',atime='u',access='u',use='u'})[v] end end
  local long=form=='l' if (by) and not order and not long then order='t' end
  local mark=f.F or f['indicator-style']=='classify' local slash=f.p or f['indicator-style']=='slash' or f['indicator-style']=='file-type'
  local field=by=='c' and 'change' or by=='u' and 'access' or 'modification' local now=os.time()
  local need=long or f.s or f.i or mark or slash or order=='t' or order=='S' or f['group-directories-first']
  local function big(n,round) if not (f.h or f.si) then return tostring(n) end local b,i=f.si and 1000 or 1024,1 local v=n while v>=b and i<9 do v=v/b i=i+1 end if i==1 then return tostring(tointeger(v) or v) end return (math.ceil(v*10)<100 and ('%.1f'):format(math.ceil(v*10)/10) or tostring(math.ceil(v)))..(f.si and ' kMGTPEZ' or ' KMGTPEZ'):sub(i,i) end
  local function show(n) if f.Q then return '"'..n:gsub('[%c"\\]',function(c) return ({['\n']='\\n',['\t']='\\t',['\r']='\\r',['"']='\\"',['\\']='\\\\'})[c] or ('\\%03o'):format(c:byte()) end)..'"' elseif f.b then return (n:gsub('[%c \\]',function(c) return ({['\n']='\\n',['\t']='\\t',['\r']='\\r',[' ']='\\ ',['\\']='\\\\'})[c] or ('\\%03o'):format(c:byte()) end)) elseif f.q then return (n:gsub('%c','?')) end return n end
  local function sign(st,p,target) local m=target and attr(p,'mode') or st.mode if m=='directory' then return '/' end if not mark then return '' end
    if m=='link' then return long and '' or '@' elseif m=='named pipe' then return '|' elseif m=='socket' then return '=' end local w=target and attr(p) or st return m=='file' and w.permissions:find('x') and '*' or '' end
  local function entry(name,path,follow)
    local e={name=name,path=path} if need or follow~=nil then e.st=(f.L or follow) and attr(path) or sattr(path) end return e end
  local function sorted(t)
    if order=='U' then return t end
    local key if order=='t' then key=function(e) return field=='modification' and e.st and e.st.mode~='link' and N.mtime_ns(e.path) or (e.st and e.st[field] or 0)*1000000000 end
    elseif order=='S' then key=function(e) return e.st and e.st.size or 0 end end
    if key then for _,e in ipairs(t) do e.key=key(e) end table.sort(t,function(u,v) if u.key~=v.key then return u.key>v.key end return u.name<v.name end)
    elseif order=='X' then for _,e in ipairs(t) do e.key=e.name:match('^.+(%.[^.]*)$') or e.name:match('^%.[^.]*$') and '' or '' end table.sort(t,function(u,v) if u.key~=v.key then return u.key<v.key end return u.name<v.name end)
    else table.sort(t,function(u,v) return u.name<v.name end) end
    if f.r then for i=1,#t//2 do t[i],t[#t+1-i]=t[#t+1-i],t[i] end end
    if f['group-directories-first'] then local d,o={},{} for _,e in ipairs(t) do local g=e.st and (e.st.mode=='directory' or e.st.mode=='link' and attr(e.path,'mode')=='directory') and d or o g[#g+1]=e end table.move(o,1,#o,#d+1,d) return d end
    return t
  end
  local function when(t)
    local style=f['full-time'] and 'full-iso' or f['time-style'] or ''
    if style=='full-iso' then return os.date('%Y-%m-%d %H:%M:%S',t)..'.000000000 '..os.date('%z',t) elseif style=='long-iso' then return os.date('%Y-%m-%d %H:%M',t) elseif style:sub(1,1)=='+' then return os.date(style:sub(2),t) end
    local recent=t<=now and t>now-15778476
    if style=='iso' then return os.date(recent and '%m-%d %H:%M' or '%Y-%m-%d ',t) end return os.date(recent and '%b %e %H:%M' or '%b %e  %Y',t)
  end
  local function blocks(st) return ((st.blocks or 0)+1)//2 end
  local function size_of(n) return f.h and big(n*1024) or tostring(n) end
  local function print(t,total)
    if total and (long or f.s) then local n=0 for _,e in ipairs(t) do n=n+(e.st and e.st.blocks or 0) end x.out('total '..size_of((n+1)//2)..'\n') end
    local w={} local lines={}
    for i,e in ipairs(t) do local st=e.st or {} local r={}
      if f.i then r[#r+1]={tostring(st.ino or '?')} end if f.s then r[#r+1]={size_of(blocks(st))} end
      if long then
        r[#r+1]={(KIND[st.mode] or '-')..(st.permissions or '?????????')} r[#r+1]={tostring(st.nlink)}
        if not f.g then r[#r+1]={f.n and tostring(st.uid) or user(st.uid),not f.n} end if not f.o and not f.G then r[#r+1]={f.n and tostring(st.gid) or team(st.gid),not f.n} end
        r[#r+1]={big(st.size or 0)} r[#r+1]={when(st[field] or 0)}
      end
      for k,c in ipairs(r) do w[k]=math.max(w[k] or 0,#c[1]) end lines[i]=r
    end
    local col=0
    for i,e in ipairs(t) do
      local s={} for k,c in ipairs(lines[i]) do s[k]=c[2] and c[1]..(' '):rep(w[k]-#c[1]) or (' '):rep(w[k]-#c[1])..c[1] end
      local name=show(e.name)
      if e.st and (mark or slash) then if long and e.st.mode=='link' then elseif slash and not mark then if e.st.mode=='directory' then name=name..'/' elseif f.p==nil or f['indicator-style']=='file-type' then end else name=name..sign(e.st,e.path) end end
      if long and e.st and e.st.mode=='link' then name=name..' -> '..show(e.st.target or '')..((mark or slash) and attr(e.path) and sign(e.st,e.path,true) or '') end
      if form=='m' then local last=i==#t local len=#name+(last and 0 or 2) if col>0 and col+len>=(tonumber(f.w) or 80) then x.out('\n') col=0 end x.out(name..(last and '\n' or ', ')) col=col+len
      else s[#s+1]=name x.out(concat(s,' ')..'\n') end
    end
  end
  local function listing(dir,head)
    tick()
    local ok,it,st=pcall(lfs.dir,dir) if not ok then x.err('cannot open directory '..q(dir)..': '..why(it),2) return end
    if head then x.out(show(dir)..':\n') end
    local t={}
    for n in it,st do if n:sub(1,1)~='.' and not (n:sub(-1)=='~' and f.B) or f.a or f.A and n~='.' and n~='..' then
      if not (f.I and require('posix.fnmatch').fnmatch(f.I,n,0)==0) and not (f.hide and not f.a and not f.A and require('posix.fnmatch').fnmatch(f.hide,n,0)==0) then t[#t+1]=entry(n,below(dir,n)) end end end
    t=sorted(t) print(t,true)
    if f.R then for _,e in ipairs(t) do if e.name~='.' and e.name~='..' and (f.L and attr or sattr)(e.path,'mode')=='directory' then x.out('\n') listing(e.path,true) end end end
  end
  if not a[1] then a[1]='.' end
  local dirs,files={},{}
  for _,p in ipairs(a) do
    local st=sattr(p) if st and st.mode=='link' and (f.H or f.L or not long and not f.d and not f.F) then st=attr(p) or st end
    if p=='' or not st then x.err('cannot access '..q(p)..': '..why(select(2,sattr(p)) or 'No such file or directory'),2)
    elseif st.mode=='directory' and not f.d then dirs[#dirs+1]={name=p,path=p,st=st} else files[#files+1]=entry(p,p,f.H or false) end
  end
  if files[1] then print(sorted(files)) if dirs[1] then x.out('\n') end end
  for i,d in ipairs(sorted(dirs)) do if i>1 then x.out('\n') end listing(d.path,#a>1 or f.R) end
end,2)
def('mkdir','pm:vZ','parents=p mode:=m verbose=v context',function(x,f,a)
  operands(x,a,1)
  local mode=f.m and (modes(f.m,511,masked()) or die('invalid mode '..qq(f.m)))
  for _,p in ipairs(a) do
    if f.p then
      local at,bad=1,nil
      while not bad do
        local i=p:find('/',at,true) local d=i and p:sub(1,i-1) or p
        if d~='' and d~='.' and d:sub(-1)~='/' then
          local ok,e=lfs.mkdir(d)
          if ok then if not i and mode then sys.lchmod(d,mode) end if f.v then x.out('mkdir: created directory '..q(d)..'\n') end
          elseif attr(d,'mode')~='directory' then x.err('cannot create directory '..qq(d)..': '..(attr(d,'mode') and (i and 'Not a directory' or 'File exists') or why(e))) bad=true end
        end
        if not i then break end at=i+1
      end
    else
      local ok,e=lfs.mkdir(p) if not ok then x.err('cannot create directory '..qq(p)..': '..why(e)) else if mode then sys.lchmod(p,mode) end if f.v then x.out('mkdir: created directory '..q(p)..'\n') end end
    end
  end
end)
def('rmdir','pv','parents=p verbose=v ignore-fail-on-non-empty',function(x,f,a)
  operands(x,a,1)
  local function one(p,up)
    if f.v then x.out('rmdir: removing directory, '..q(p)..'\n') end
    local ok,e if sattr(p,'mode')=='link' then ok,e=nil,'Not a directory' else ok,e=lfs.rmdir(p) end if ok then return true end
    if not (f['ignore-fail-on-non-empty'] and why(e)=='Directory not empty') then x.err('failed to remove '..(up and 'directory ' or '')..q(p)..': '..why(e)) end
  end
  for _,p in ipairs(a) do local ok=one(p) p=p:gsub('(.)/+$','%1') while ok and f.p and p:find('/',2,true) do p=p:match('^(.*)/[^/]*$'):gsub('(.)/+$','%1') if p=='' then break end ok=one(p,true) end end
end)
def('rm','fiIrRdv','force=f interactive::=i recursive=r one-file-system no-preserve-root preserve-root:: dir=d verbose=v',function(x,f,a,list)
  local ask,quiet=false,false for _,o in ipairs(list) do if o[1]=='f' then ask,quiet=false,true elseif o[1]=='i' then ask,quiet=o[2]~='never',false elseif o[1]=='I' then quiet=false end end
  local deep=f.r or f.R if not a[1] then if f.f then return 0 end operands(x,a,1) end
  if f.I and (#a>3 or deep) and not asked(x,('rm: remove %d argument%s%s? '):format(#a,#a==1 and '' or 's',deep and ' recursively' or '')) then return 0 end
  local function gone(p,e) x.err('cannot remove '..q(p)..': '..why(e)) return false end
  local function one(p)
    tick() local st=sattr(p)
    if st.mode=='directory' then
      local l=inside(p)
      if ask and l[1] and not asked(x,'rm: descend into directory '..q(p)..'? ') then return false end
      local all=true for _,n in ipairs(l) do if not one(below(p,n)) then all=false end end
      if ask and not asked(x,'rm: remove directory '..q(p)..'? ') then return false end
      local ok,e=lfs.rmdir(p) if not ok then if all or not ask then gone(p,e) end return false end
      if f.v then x.out('removed directory '..q(p)..'\n') end return true
    end
    if ask and not asked(x,'rm: remove '..(st.mode=='link' and 'symbolic link' or st.mode=='file' and (st.size==0 and 'regular empty file' or 'regular file') or st.mode)..' '..q(p)..'? ') then return false end
    local ok,e=os.remove(p) if not ok then return gone(p,e) end if f.v then x.out('removed '..q(p)..'\n') end return true
  end
  for _,given in ipairs(a) do
    local p=given:gsub('(.)/+$','%1') local st=given~='' and sattr(p) local last=p:match('[^/]*$')
    if st and st.mode=='link' and given:sub(-1)=='/' then x.err('cannot remove '..q(given)..': Not a directory') goto next end
    if deep and (last=='.' or last=='..') then x.err("refusing to remove '.' or '..' directory: skipping "..q(given))
    elseif not st then if not quiet then x.err('cannot remove '..q(given)..': '..why(select(2,sattr(p)) or 'No such file or directory')) end
    elseif st.mode=='directory' and not deep and not (f.d and not inside(p)[1]) then x.err('cannot remove '..q(given)..(f.d and ': Directory not empty' or ': Is a directory'))
    elseif deep and not f['no-preserve-root'] and st.mode=='directory' and (sys.realpath(p) or ''):gsub('^/rootfs$','/')=='/' then x.err('it is dangerous to operate recursively on '..q(given)..(p=='/' and '' or " (same as '/')")) x.err('use --no-preserve-root to override this failsafe')
    elseif ask or f.v or st.mode~='directory' then one(p)
    else local ok,e=file.remove(p) if not ok then gone(p,tostring(e):match('NSPOSIXErrorDomain Code=%d+ "(.-)"') or e) end end
    ::next::
  end
end)
local function destination(x,f,a,name)                                    -- -> folder or nil, the operands in front of it
  if not a[1] then hintless(x,'missing file operand') end
  if f.t then if attr(f.t,'mode')~='directory' then die('target '..q(f.t)..' is not a directory') end return f.t,a end
  if not a[2] and not (name=='ln') then hintless(x,'missing destination file operand after '..q(a[1])) end
  if f.T then if a[3] then hintless(x,'extra operand '..q(a[3])) end return nil,a end
  local last=a[#a] if a[2] and attr(last,'mode')=='directory' and not (f.nd and sattr(last,'mode')=='link') then a[#a]=nil return last,a end
  if a[3] then die('target '..q(last)..(not sattr(last) and ': No such file or directory' or ' is not a directory')) end return nil,a
end
local function backup(f,to) if f.b and sattr(to) then os.rename(to,to..'~') return ' (backup: '..q(to..'~')..')' end return '' end
local function keep(p,to,st,what)                                         -- owner first: it takes the special bits away
  if what.owner then sys.lchown(to,st.uid,st.gid) end if st.mode~='link' then if what.mode then sys.lchmod(to,perms(st)) end if what.time then lfs.touch(to,st.access,st.modification) end end
end
local function bytes_to(p,to,st,f,new)                                    -- -> true or nil, why
  local h,e=io.open(p,'rb') if not h then return nil,'cannot open '..q(p)..' for reading: '..why(e) end
  local o,m=io.open(to,'wb') if not o and f.f then os.remove(to) o,m=io.open(to,'wb') new=true end
  if not o then h:close() return nil,(new and 'cannot create regular file ' or 'cannot create regular file ')..q(to)..': '..why(m) end
  local bad while true do tick() local s=h:read(1048576) if not s then break end local ok,w=o:write(s) if not ok then bad=w break end end
  h:close() local ok,w=o:close() if not ok then bad=bad or w end if bad then return nil,'error writing '..q(to)..': '..why(bad) end
  if new then sys.lchmod(to,perms(st)&~masked()&511) end return true
end
def('cp','abdfHilLnprRstuvxPS:TZ','archive=a backup::=b copy-contents force=f interactive=i link=l dereference=L no-clobber=n no-dereference=P preserve::=pp no-preserve: parents recursive=r reflink:: remove-destination sparse: strip-trailing-slashes symbolic-link=s suffix:=S target-directory:=t no-target-directory=T update=u verbose=v one-file-system=x attributes-only',function(x,f,a,list)
  f.t=nil local follow for _,o in ipairs(list) do local k=o[1] if k=='L' or k=='P' or k=='H' then follow=k elseif k=='d' or k=='a' then follow='P' elseif k=='t' then f.t=o[2]~=true and o[2] or remove(a,1) elseif k=='i' then f.n=nil elseif k=='n' then f.i=nil end end
  local deep=f.r or f.R or f.a follow=follow or (deep and 'P' or 'L')
  local what={} if f.p or f.a or f.pp==true then what={mode=true,time=true,owner=true} elseif f.pp then for w in f.pp:gmatch('%a+') do if w=='all' then what={mode=true,time=true,owner=true} elseif w=='mode' then what.mode=true elseif w=='timestamps' then what.time=true elseif w=='ownership' then what.owner=true end end end
  local into into,a=destination(x,f,a,'cp') local lastone=not into and remove(a) or nil
  local function one(p,to,top)
    tick()
    local look=(follow=='L' or follow=='H' and top) and attr or sattr local st=look(p)
    if not st then x.err('cannot stat '..q(p)..': '..why(select(2,look(p)) or 'No such file or directory')) return end
    if st.mode=='directory' and not deep then x.err('-r not specified; omitting directory '..q(p)) return end
    local there=sattr(to) if there and there.mode=='link' and st.mode~='link' and attr(to) then there=attr(to) end
    if there then
      if st.mode~='link' and same(p,to) and not (f.l or f.s) and st.mode~='directory' then x.err(q(p)..' and '..q(to)..' are the same file') return end
      if there.mode=='directory' and st.mode~='directory' then x.err('cannot overwrite directory '..q(to)..' with non-directory') return end
      if st.mode=='directory' and there.mode~='directory' then x.err('cannot overwrite non-directory '..q(to)..' with directory '..q(p)) return end
      if st.mode~='directory' then
        if f.n then x.err('not replacing '..q(to)) return true end if f.u and (N.mtime_ns(p) or 0)<=(N.mtime_ns(to) or 0) then return true end      -- the words of coreutils 9, which the jailbreak has
        if f.i and not asked(x,'cp: overwrite '..q(to)..'? ') then if f.v then x.out('skipped '..q(to)..'\n') end x.code=1 return end
      end
    end
    if st.mode=='directory' then
      local real,target=sys.realpath(p) or p,sys.realpath(to) or below(sys.realpath(to:match('^(.*)/[^/]*$') or '.') or '',tail(to))
      if top and (target..'/'):sub(1,#real+1)==real..'/' then x.err('cannot copy a directory, '..q(p)..', into itself, '..q(to)) return end
      if not there then local ok,e=lfs.mkdir(to) if not ok then x.err('cannot create directory '..q(to)..': '..why(e)) return end if f.v then x.out(q(p)..' -> '..q(to)..'\n') end end
      for _,n in ipairs(inside(p)) do one(below(p,n),below(to,n)) end
      if not there then sys.lchmod(to,perms(st)&~(what.mode and 0 or masked())&511) end keep(p,to,st,what) return true
    end
    local saved='' if there then saved=backup(f,to) if saved~='' then there=nil end end
    if f['remove-destination'] and there then os.remove(to) there=nil end
    local ok,e
    if f.l then if there and (f.f or f.i) then os.remove(to) end ok,e=unistd.link(p,to) if not ok then e='cannot create hard link '..q(to)..' to '..q(p)..': '..why(e) end
    elseif f.s then if there and f.f then os.remove(to) end ok,e=lfs.link(p,to,true) if not ok then e='cannot create symbolic link '..q(to)..': '..why(e) end
    elseif st.mode=='link' then if there then os.remove(to) end ok,e=lfs.link(st.target,to,true) if not ok then e='cannot create symbolic link '..q(to)..': '..why(e) end
    elseif f['attributes-only'] then ok=there~=nil if not ok then ok=save(to,'','ab') end
    elseif st.mode=='named pipe' and deep then ok,e=require('posix.sys.stat').mkfifo(to,438)
    else ok,e=bytes_to(p,to,st,f,not there) end
    if not ok then x.err(e) return end
    if f.v then x.out(q(p)..' -> '..q(to)..saved..'\n') end
    if not f.l and not f.s then keep(p,to,st,what) end return true
  end
  for _,p in ipairs(a) do
    if f['strip-trailing-slashes'] then p=p:gsub('(.)/+$','%1') end
    if into and f.parents then
      local rel=p:gsub('^/+',''):gsub('/+$','') local at=1 while true do local i=rel:find('/',at,true) if not i then break end local d=below(into,rel:sub(1,i-1)) if not attr(d,'mode') then lfs.mkdir(d) if f.v then x.out((p:sub(1,1)=='/' and '/' or '')..rel:sub(1,i-1)..' -> '..d..'\n') end end at=i+1 end
      one(p,below(into,rel),true)
    else one(p,into and below(into,tail(p)) or lastone,true) end
  end
end)
def('mv','bfinS:t:TuvZ','backup::=b force=f interactive=i no-clobber=n strip-trailing-slashes suffix:=S target-directory:=t no-target-directory=T update=u verbose=v',function(x,f,a,list)
  for _,o in ipairs(list) do if o[1]=='f' then f.i,f.n=nil,nil elseif o[1]=='i' then f.n=nil elseif o[1]=='n' then f.i=nil end end
  local into into,a=destination(x,f,a,'mv') local lastone=not into and remove(a) or nil
  for _,given in ipairs(a) do
    tick() local p=given:gsub('(.)/+$','%1') local to=into and below(into,tail(p)) or lastone local st,there=sattr(p),sattr(to:gsub('(.)/+$','%1'),nil)
    local target=there and there.mode=='link' and attr(to) or there
    if not st then x.err('cannot stat '..q(given)..': '..why(select(2,sattr(p)) or 'No such file or directory')) goto next end
    if there and there.ino==st.ino and there.dev==st.dev and (st.mode=='directory' or sys.realpath(p)==sys.realpath(to)) then x.err(st.mode=='directory' and 'cannot move '..q(given)..' to a subdirectory of itself, '..q(below(to,tail(p))) or q(given)..' and '..q(to)..' are the same file') goto next end
    if to:sub(-1)=='/' and there and target.mode~='directory' then x.err('cannot stat '..q(to)..': Not a directory') goto next end
    if there then
      if target.mode=='directory' and there.mode=='directory' and st.mode~='directory' then x.err('cannot overwrite directory '..q(to)..' with non-directory') goto next end
      if st.mode=='directory' and there.mode~='directory' then x.err('cannot overwrite non-directory '..q(to)..' with directory '..q(given)) goto next end
      if f.n then x.err('not replacing '..q(to)) goto next end if f.u and (N.mtime_ns(p) or 0)<=(N.mtime_ns(to) or 0) then goto next end
      if f.i and not asked(x,'mv: overwrite '..q(to)..'? ') then x.code=1 goto next end
    end
    if st.mode=='directory' then
      local real,target_=sys.realpath(p) or p,below(sys.realpath(to:gsub('(.)/+$','%1'):match('^(.*)/[^/]*$') or '.') or '',tail(to))
      if (target_..'/'):sub(1,#real+1)==real..'/' then x.err('cannot move '..q(given)..' to a subdirectory of itself, '..q(to)) goto next end
    end
    do
      local saved=there and backup(f,to) or '' local ok,e=os.rename(p,(to:gsub('(.)/+$','%1')))
      if not ok and why(e):find('[Cc]ross%-device') then
        -- Between two volumes the files are copied. What is in the way is taken out first, but a folder only when it is empty: rename() on one volume refuses a folder that holds something too.
        local clear,ce=true if there then local t=to:gsub('(.)/+$','%1') if there.mode=='directory' then clear,ce=lfs.rmdir(t) else clear,ce=os.remove(t) end end
        if not clear then x.err('inter-device move failed: '..q(given)..' to '..q(to)..'; unable to remove target: '..why(ce)) goto next end
        ok,e=file.move(p,to)
      end
      if not ok then x.err('cannot move '..q(given)..' to '..q(to)..': '..why(e)) elseif f.v then x.out('renamed '..q(given)..' -> '..q(to)..saved..'\n') end
    end
    ::next::
  end
end)
def('ln','bdFfinrsS:t:TvLP','backup::=b directory=d force=f interactive=i logical=L no-dereference=n physical=P relative=r symbolic=s suffix:=S target-directory:=t no-target-directory=T verbose=v',function(x,f,a)
  f.nd=f.n local into if not a[1] then hintless(x,'missing file operand') end
  if not a[2] and not f.t then into='.' else into,a=destination(x,f,a,'ln') end local lastone=not into and remove(a) or nil
  for _,p in ipairs(a) do
    tick() local to=into and (into=='.' and not f.t and tail(p) or below(into,tail(p))) or lastone local source=p local there=sattr(to)
    if not f.s then
      local st=(f.L and attr or sattr)(p)
      if not st then x.err('failed to access '..q(p)..': '..why(select(2,sattr(p)) or 'No such file or directory')) goto next end
      if st.mode=='directory' then x.err(p..': hard link not allowed for directory') goto next end
    elseif f.r then
      local from,at=sys.realpath(p) or (p:sub(1,1)=='/' and p or below(sys.realpath('.') or '',p)),sys.realpath(to:match('^(.*)/[^/]*$') or '.') or '/' local u,w={}, {} for c in from:gmatch('[^/]+') do u[#u+1]=c end for c in at:gmatch('[^/]+') do w[#w+1]=c end
      local i=1 while u[i] and u[i]==w[i] do i=i+1 end source=('../'):rep(#w-i+1)..concat(u,'/',i) source=source:gsub('(.)/+$','%1') if source=='' then source='.' end
    end
    do
      local saved=''
      if there then
        if there.mode=='directory' and (f.f or f.i) then x.err(to..': cannot overwrite directory') goto next end
        if f.f and there.mode~='link' and sys.realpath(p)==sys.realpath(to) then x.err(q(p)..' and '..q(to)..' are the same file') goto next end
        if f.i and not f.f then if not asked(x,'ln: replace '..q(to)..'? ') then goto next end os.remove(to) elseif f.b then saved=backup(f,to) elseif f.f then os.remove(to) end
      end
      local ok,e if f.s then ok,e=lfs.link(source,to,true) else ok,e=unistd.link(p,to) end
      if not ok then x.err('failed to create '..(f.s and 'symbolic' or 'hard')..' link '..q(to)..(not f.s and why(e)~='File exists' and ' => '..q(p) or '')..': '..why(e)) elseif f.v then x.out((saved~='' and saved:match("%('?backup: (.-)%)") and '' or '')..q(to)..(f.s and ' -> ' or ' => ')..q(source)..'\n') end
    end
    ::next::
  end
end)
local function moment(s,utc)                                                 -- touch -d, date -d: the forms scripts use
  local n=s:match('^%s*@(%-?%d+%.?%d*)%s*$') if n then return tointeger(math.floor(tonumber(n))) end
  local now=os.time() local t=os.date(utc and '!*t' or '*t',now) local rest=' '..s:lower()..' ' local zone,given=utc and 0 or nil,nil
  rest=rest:gsub('[ t](%d%d?):(%d%d):?(%d*)%.?%d*%s*([zutcgm]*)([+-]?%d?%d?:?%d?%d?) ',function(h,m,sec,z,o) t.hour,t.min,t.sec=tonumber(h),tonumber(m),tonumber(sec) or 0 given=true if z=='z' or z=='utc' or z=='gmt' then zone=0 end local sg,oh,om=o:match('^([+-])(%d%d):?(%d*)$') if sg then zone=(sg=='-' and -1 or 1)*(tonumber(oh)*3600+(tonumber(om) or 0)*60) end return ' ' end,1)
  local day rest=rest:gsub('(%d%d%d%d)[-/](%d%d?)[-/](%d%d?)',function(y,m,d) t.year,t.month,t.day=tonumber(y),tonumber(m),tonumber(d) day=true return ' ' end,1)
  if not day then rest=rest:gsub('^ (%d%d%d%d)(%d%d)(%d%d) ',function(y,m,d) t.year,t.month,t.day=tonumber(y),tonumber(m),tonumber(d) day=true return ' ' end,1) end
  if day and not given then t.hour,t.min,t.sec=0,0,0 end
  rest=rest:gsub(' (now) ',' '):gsub(' (today) ',' '):gsub(' (yesterday) ',function() t.day=t.day-1 return ' ' end):gsub(' (tomorrow) ',function() t.day=t.day+1 return ' ' end)
  local bad for sign,k,unit,ago in rest:gmatch('([+-]?)%s*(%d*)%s*(%a+)%s*(a?g?o?)') do
    local key=({sec='sec',second='sec',min='min',minute='min',hour='hour',day='day',week='week',month='month',year='year',fortnight='two'})[(unit:gsub('s$',''))] if unit=='ago' then elseif not key then bad=true else local v=(tonumber(k) or 1)*((sign=='-')~=(ago=='ago') and -1 or 1) if key=='week' then t.day=t.day+7*v elseif key=='two' then t.day=t.day+14*v else t[key]=t[key]+v end end end
  if bad or rest:gsub('[+-]?%s*%d*%s*%a+',''):find('[^%s]') then return end
  t.isdst=nil if zone then local u=os.time(t) local off=os.time(os.date('*t',u))-os.time(os.date('!*t',u)) return u+off-zone end return os.time(t)
end
def('touch','acd:fhmr:t:','no-create=c date:=d no-dereference=h reference:=r time:',function(x,f,a)
  local when,access
  if f.r then local st=attr(f.r) or die('failed to get attributes of '..q(f.r)..': No such file or directory') when,access=st.modification,st.access
  elseif f.d then when=moment(f.d) or die('invalid date format '..qq(f.d)) access=when
  elseif f.t then local all,s=f.t:match('^(%d+)%.?(%d*)$') if not all or #all%2>0 or #all<8 or #all>12 or #s>0 and #s~=2 then die('invalid date format '..qq(f.t)) end local c,m,d,h,i=all:match('^(%d-)(%d%d)(%d%d)(%d%d)(%d%d)$') if #all>8 then c,m,d,h,i=all:sub(1,#all-8),all:sub(-8,-7),all:sub(-6,-5),all:sub(-4,-3),all:sub(-2) end local y=#c==4 and tonumber(c) or #c==2 and (tonumber(c)<69 and 2000 or 1900)+tonumber(c) or os.date('*t').year when=os.time{year=y,month=tonumber(m),day=tonumber(d),hour=tonumber(h),min=tonumber(i),sec=tonumber(s) or 0} access=when end
  if not a[1] then hintless(x,'missing file operand') end
  local only_a,only_m=f.a or f.time=='access' or f.time=='atime' or f.time=='use',f.m or f.time=='modify' or f.time=='mtime' if only_a and only_m then only_a,only_m=nil,nil end
  for _,p in ipairs(a) do
    local st=attr(p)
    if not st and not f.c then local ok,e=save(p,'','ab') if not ok then x.err('cannot touch '..q(p)..': '..why(e)) goto next end st=attr(p) end
    if st then local ok,e if not when and not only_a and not only_m then ok,e=lfs.touch(p) else local now=when or os.time() ok,e=lfs.touch(p,only_m and st.access or access or now,only_a and st.modification or now) end if not ok then x.err('setting times of '..q(p)..': '..why(e)) end end
    ::next::
  end
end)
local function spell(m) local s='' for b=8,0,-1 do s=s..(m>>b&1>0 and ('xwr'):sub(b%3+1,b%3+1) or '-') end return s end
def('chmod',nil,nil,function(x,v)
  local spec,given for i=2,#v do if v[i]=='--' then break end if v[i]:match('^%-[rwxXstugoa,]+$') or v[i]:match('^%-[0-7]+$') then spec=v[i] given={unpack(v)} remove(given,i) break end end
  local f,a=getopt(x,given or v,'cfvR','changes=c silent=f quiet=f verbose=v recursive=R reference: preserve-root no-preserve-root')
  if f.reference then local st=attr(f.reference) or die('failed to get attributes of '..q(f.reference)..': No such file or directory') spec=('%o'):format(perms(st)) elseif not spec then spec=remove(a,1) end
  if not spec then hintless(x,'missing operand') elseif not a[1] then hintless(x,'missing operand after '..qq(spec)) end
  local mask=masked() if not modes(spec:gsub('X','x'),0,mask) then hintless(x,'invalid mode: '..qq(spec)) end
  local function one(p,top)
    tick() local st=(top and attr or sattr)(p)
    if not st then if not f.f then if sattr(p) then x.err('cannot operate on dangling symlink '..q(p)) else x.err('cannot access '..q(p)..': '..why(select(2,sattr(p)) or 'No such file or directory')) end end x.code=1 return end
    if st.mode=='link' then return end
    local old=perms(st) local s=spec if s:find('X') then s=s:gsub('X',(st.mode=='directory' or old&73>0) and 'x' or '') end local new=modes(s,old,mask)
    local ok,e=sys.lchmod(top and sattr(p,'mode')=='link' and sys.realpath(p) or p,new)
    if not ok then if not f.f then x.err('changing permissions of '..q(p)..': '..why(e)) end x.code=1
    elseif f.v or f.c and new~=old then x.out(new==old and ('mode of %s retained as %04o (%s)\n'):format(q(p),old,spell(old)) or ('mode of %s changed from %04o (%s) to %04o (%s)\n'):format(q(p),old,spell(old),new,spell(new))) end
    if f.R and st.mode=='directory' then local ok2,l=pcall(inside,p) if not ok2 then x.err('cannot read directory '..q(p)..': '..why(l)) else for _,n in ipairs(l) do one(below(p,n)) end end end
  end
  for _,p in ipairs(a) do one(p,true) end
end)
def('chown','cfhHLPRv','changes=c silent=f quiet=f no-dereference=h dereference recursive=R reference: from: verbose=v preserve-root no-preserve-root',function(x,f,a)
  local spec=not f.reference and remove(a,1) if not f.reference and not spec then hintless(x,'missing operand') elseif not a[1] then hintless(x,f.reference and 'missing operand' or 'missing operand after '..qq(spec)) end
  local uid,gid,title=-1,-1,nil
  if f.reference then local st=attr(f.reference) or die('failed to get attributes of '..q(f.reference)..': No such file or directory') uid,gid=st.uid,st.gid
  else
    local u,sep,g=spec:match('^([^:]*)(:?)(.*)$') if sep=='' and not userid(u) and u:find('.',1,true) then u,g=u:match('^([^.]*)%.(.*)$') sep='.' end
    if u~='' then local n,login=userid(u) uid=n or die('invalid user: '..qq(spec)) if sep~='' and g=='' then gid=login or n==0 and 0 or n==501 and 501 or die('invalid spec: '..qq(spec)) end end
    if g~='' then gid=group(g) or die('invalid group: '..qq(spec)) end
  end
  local function named(u,g) return (uid>=0 and user(u) or '')..(gid>=0 and ':'..team(g) or '') end
  local function one(p,top)
    tick() local st=((f.h or not top) and sattr or attr)(p)
    if not st then if not f.f then if sattr(p) then x.err('cannot dereference '..q(p)..': No such file or directory') else x.err('cannot access '..q(p)..': '..why(select(2,sattr(p)) or 'No such file or directory')) end end x.code=1 return end
    local ok,e if f.h or not top or sattr(p,'mode')~='link' then ok,e=sys.lchown(p,uid,gid) else ok,e=unistd.chown(p,uid,gid) end
    if not ok then if not f.f then x.err('changing ownership of '..q(p)..': '..why(e)) end x.code=1
    else local changed=uid>=0 and st.uid~=uid or gid>=0 and st.gid~=gid if f.v or f.c and changed then x.out(changed and 'changed ownership of '..q(p)..' from '..named(st.uid,st.gid)..' to '..named(uid,gid)..'\n' or 'ownership of '..q(p)..' retained as '..named(st.uid,st.gid)..'\n') end end
    if f.R and sattr(p,'mode')=='directory' then local ok2,l=pcall(inside,p) if not ok2 then x.err('cannot read directory '..q(p)..': '..why(l)) else for _,n in ipairs(l) do one(below(p,n)) end end end
  end
  for _,p in ipairs(a) do one(p,true) end
end)
-- find (findutils 4.8): the whole expression language
def('find',nil,nil,function(x,v)
  local fn=require('posix.fnmatch').fnmatch local i,paths,follow=2,{},'P'
  while v[i]=='-H' or v[i]=='-L' or v[i]=='-P' or v[i]=='-O3' or v[i]=='-E' do follow=v[i]:sub(2,2) i=i+1 end
  while v[i] and v[i]:sub(1,1)~='-' and v[i]~='(' and v[i]~=')' and v[i]~='!' do paths[#paths+1]=v[i] i=i+1 end if not paths[1] then paths[1]='.' end
  local least,most,deep,action,quit,same_dev,now=0,math.huge,false,false,false,false,os.time() local plus={}
  local function value(o) i=i+1 if v[i]==nil then die('missing argument to `'..o.."'") end return v[i] end
  local function amount(s,o) local sign,n,unit=s:match('^([+-]?)(%d+%.?%d*)(%a?)$') if not n then die('invalid argument `'..s.."' to `"..o.."'") end n=tonumber(n) return function(m) if sign=='+' then return m>n elseif sign=='-' then return m<n end return m==n end,unit end
  local function age(o,key,by) local s=value(o) local ok=amount(s,o) return function(e) return ok((now-e.st[key])//by) end end
  local function newer(o,ref) local t=N.mtime_ns(ref) or die(qq(ref)..': No such file or directory') return function(e) return (e.st.mode~='link' and N.mtime_ns(e.path) or e.st.modification*1000000000)>t end end
  local TYPE={f='file',d='directory',l='link',p='named pipe',s='socket',b='block device',c='char device'}
  local function text(e,s2)
    local function put(k,w) local st=e.st
      if k=='p' then return e.path elseif k=='f' then return tail(e.path) elseif k=='h' then return e.path:match('^(.*)/[^/]*$') or '.' elseif k=='P' then return (e.path:sub(#e.top+1):gsub('^/+','')) elseif k=='H' then return e.top elseif k=='d' then return tostring(e.depth)
      elseif k=='s' then return tostring(st.size) elseif k=='k' then return tostring(((st.blocks or 0)+1)//2) elseif k=='b' then return tostring(st.blocks or 0) elseif k=='m' then return ('%o'):format(perms(st)) elseif k=='M' then return (KIND[st.mode] or '-')..st.permissions elseif k=='l' then return st.target or '' elseif k=='i' then return tostring(st.ino) elseif k=='n' then return tostring(st.nlink)
      elseif k=='u' then return user(st.uid) elseif k=='g' then return team(st.gid) elseif k=='U' then return tostring(st.uid) elseif k=='G' then return tostring(st.gid) elseif k=='y' then return (KIND[st.mode] or 'f') elseif k=='D' then return tostring(st.dev)
      elseif k=='t' or k=='a' or k=='c' then return os.date('%a %b %e %H:%M:%S.0000000000 %Y',st[({t='modification',a='access',c='change'})[k]]) elseif k=='%' then return '%' end end
    s2=s2:gsub('\\(.)',function(c) return ({n='\n',t='\t',r='\r',['0']='\0',['\\']='\\',a='\a',b='\b',f='\f',v='\v'})[c] or '\\'..c end)
    return (s2:gsub('%%([TAC])(.)',function(k,c) local t=e.st[({T='modification',A='access',C='change'})[k]] if c=='@' then return t..'.0000000000' elseif c=='+' then return os.date('%Y-%m-%d+%H:%M:%S.0000000000',t) end return os.date('%'..c,t) end):gsub('%%([-0]?%d*)(.)',function(w,k) local r=put(k) if not r then return '%'..w..k end return w~='' and ('%'..w..'s'):format(r) or r end))
  end
  local parse,fnm_
  local function run(e,words,one) local a={} for k,w in ipairs(words) do a[k]=w:gsub('{}',(e:gsub('%%','%%%%'))) end x.flush() return call(x.st,a,'',x.out,x.raw)==0 end
  local function primary()
    local o=v[i] if o==nil then return end
    if o=='(' then i=i+1 local f=parse() if v[i]~=')' then die("invalid expression; I was expecting to find a ')' somewhere but did not see one.") end i=i+1 return f or die("invalid expression; empty parentheses are not allowed.") end
    if o=='!' or o=='-not' then i=i+1 local f=primary() or die('expected an expression after '..q(o)) return function(e) return not f(e) end end
    local r
    if o=='-name' or o=='-iname' then local w=value(o) local fold=o=='-iname' r=function(e) local n=tail(e.path) return fold and fnm_(w:lower(),n:lower()) or not fold and fnm_(w,n) end
    elseif o=='-path' or o=='-wholename' or o=='-ipath' or o=='-iwholename' then local w=value(o) local fold=o:sub(2,2)=='i' r=function(e) if fold then return fn(w:lower(),e.path:lower(),0)==0 end return fn(w,e.path,0)==0 end
    elseif o=='-regex' or o=='-iregex' then local w=value(o) local re=N.shell_regex('^('..w:gsub('\\([()|{}])','%1')..')$',o=='-iregex') r=function(e) return re and re(e.path)~=nil end
    elseif o=='-lname' then local w=value(o) r=function(e) return e.st.target~=nil and fn(w,e.st.target,0)==0 end
    elseif o=='-type' or o=='-xtype' then local set={} local w=value(o) for c in w:gmatch('[^,]') do set[TYPE[c] or die('Unknown argument to -type: '..c)]=true end r=function(e) return set[o=='-xtype' and attr(e.path,'mode') or e.st.mode]==true end
    elseif o=='-empty' then r=function(e) if e.st.mode=='file' then return e.st.size==0 end if e.st.mode~='directory' then return false end local ok,l=pcall(inside,e.path) return ok and not l[1] end
    elseif o=='-size' then local ok,unit=amount(value(o),o) local by=({c=1,w=2,b=512,['']=512,k=1024,M=1048576,G=1073741824})[unit] or die('invalid -size type `'..unit.."'") r=function(e) return ok((e.st.size+by-1)//by) end
    elseif o=='-mtime' then r=age(o,'modification',86400) elseif o=='-atime' then r=age(o,'access',86400) elseif o=='-ctime' then r=age(o,'change',86400) elseif o=='-mmin' then r=age(o,'modification',60) elseif o=='-amin' then r=age(o,'access',60) elseif o=='-cmin' then r=age(o,'change',60)
    elseif o=='-newer' or o=='-newermm' then r=newer(o,value(o)) elseif o=='-newermt' then local w=value(o) local t=moment(w) or die("I cannot figure out how to interpret "..qq(w)..' as a date or time') r=function(e) return e.st.modification>t end
    elseif o=='-perm' then local w=value(o) local how=w:match('^[-/+]') if how then w=w:sub(2) end local m=modes(w,0,0) or die('invalid mode '..qq(v[i])) r=function(e) local p=perms(e.st) if how=='-' then return p&m==m elseif how then return m==0 or p&m~=0 end return p==m end
    elseif o=='-user' or o=='-uid' then local w=value(o) local id=userid(w) or die(qq(w)..' is not the name of a known user') r=function(e) return e.st.uid==id end elseif o=='-group' or o=='-gid' then local w=value(o) local id=group(w) or die(qq(w)..' is not the name of an existing group') r=function(e) return e.st.gid==id end
    elseif o=='-nouser' then r=function(e) return user(e.st.uid)==tostring(e.st.uid) end elseif o=='-nogroup' then r=function(e) return team(e.st.gid)==tostring(e.st.gid) end
    elseif o=='-links' then local ok=amount(value(o),o) r=function(e) return ok(e.st.nlink) end elseif o=='-inum' then local ok=amount(value(o),o) r=function(e) return ok(e.st.ino) end elseif o=='-samefile' then local w=value(o) local st=attr(w) or die(qq(w)..': No such file or directory') r=function(e) return e.st.ino==st.ino and e.st.dev==st.dev end
    elseif o=='-readable' then r=function(e) return N.access(e.path,4) end elseif o=='-writable' then r=function(e) return N.access(e.path,2) end elseif o=='-executable' then r=function(e) return N.access(e.path,1) end
    elseif o=='-maxdepth' then most=count(value(o)) or die('Expected a positive decimal integer argument to -maxdepth, but got '..q(v[i])) r=function() return true end elseif o=='-mindepth' then least=count(value(o)) or die('Expected a positive decimal integer argument to -mindepth, but got '..q(v[i])) r=function() return true end
    elseif o=='-depth' or o=='-d' then deep=true r=function() return true end elseif o=='-xdev' or o=='-mount' then same_dev=true r=function() return true end elseif o=='-follow' then follow='L' r=function() return true end elseif o=='-true' or o=='-noleaf' or o=='-daystart' or o=='-ignore_readdir_race' or o=='-warn' or o=='-nowarn' then r=function() return true end elseif o=='-false' then r=function() return false end
    elseif o=='-regextype' then value(o) r=function() return true end
    elseif o=='-print' then action=true r=function(e) x.out(e.path..'\n') return true end elseif o=='-print0' then action=true r=function(e) x.out(e.path..'\0') return true end
    elseif o=='-printf' then action=true local w=value(o) r=function(e) x.out(text(e,w)) return true end
    elseif o=='-ls' then action=true r=function(e) local st=e.st x.out(('%9d %6d %s %3d %-8s %-8s %8d %s %s%s\n'):format(st.ino,((st.blocks or 0)+1)//2,(KIND[st.mode] or '-')..st.permissions,st.nlink,user(st.uid),team(st.gid),st.size,os.date('%b %e %H:%M',st.modification),e.path,st.target and ' -> '..st.target or '')) return true end
    elseif o=='-prune' then r=function(e) e.prune=true return true end elseif o=='-quit' then action=action r=function() quit=true return true end
    elseif o=='-delete' then action=true deep=true r=function(e) if e.path=='.' then return true end local ok,m if e.st.mode=='directory' then ok,m=lfs.rmdir(e.path) else ok,m=os.remove(e.path) end if not ok then x.err('cannot delete '..qq(e.path)..': '..why(m)) end return ok and true or false end
    elseif o=='-exec' or o=='-execdir' or o=='-ok' then
      action=true local words={} i=i+1 while v[i] and v[i]~=';' and not (v[i]=='+' and words[#words]=='{}') do words[#words+1]=v[i] i=i+1 end if not v[i] or not words[1] then die('missing argument to `'..o.."'") end
      if v[i]=='+' then words[#words]=nil local all={} plus[#plus+1]=function() if all[1] then local a={unpack(words)} table.move(all,1,#all,#a+1,a) x.flush() if call(x.st,a,'',x.out,x.raw)~=0 then x.code=1 end end all={} end r=function(e) all[#all+1]=e.path if #all>=5000 then plus[#plus]() end return true end
      elseif o=='-ok' then r=function(e) if not asked(x,'< '..words[1]..' ... '..e.path..' > ? ') then return false end return run(e.path,words) end
      else r=function(e) return run(e.path,words) end end
    else if o==')' then return end die(o:sub(1,1)=='-' and 'unknown predicate `'..o.."'" or 'paths must precede expression: `'..o.."'") end
    i=i+1 return r
  end
  local function both() local f=primary() if not f then return end while v[i] and v[i]~=')' and v[i]~='-o' and v[i]~='-or' and v[i]~=',' do if v[i]=='-a' or v[i]=='-and' then i=i+1 end local a,b=f,primary() or die('expected an expression after '..q('-a')) f=function(e) return a(e) and b(e) end end return f end
  function parse() local f=both() while v[i]=='-o' or v[i]=='-or' or v[i]==',' do local comma=v[i]==',' i=i+1 local a,b=f,both() or die('expected an expression after '..q('-o')) f=comma and function(e) a(e) return b(e) end or function(e) return a(e) or b(e) end end return f end
  function fnm_(w,n) return fn(w,n,0)==0 end
  local test=parse() if v[i] then die(v[i]==')' and "invalid expression; you have too many ')'" or 'paths must precede expression: `'..v[i].."'") end
  local function visit(p,depth,top,dev)
    tick() local st=(follow=='L' or follow=='H' and depth==0) and attr(p) or sattr(p)
    if not st then x.err(qq(p)..': '..why(select(2,sattr(p)) or 'No such file or directory')) return end
    local e={path=p,st=st,depth=depth,top=top}
    local function look() if depth>=least and not quit then local yes=true if test then yes=test(e) end if yes and not action then x.out(p..'\n') end end end
    if not deep then look() end
    if st.mode=='directory' and depth<most and not e.prune and not quit and not (same_dev and dev and st.dev~=dev) then
      local ok,l=pcall(function() local t={} for n in lfs.dir(p) do if n~='.' and n~='..' then t[#t+1]=n end end table.sort(t) return t end) if not ok then x.err(qq(p)..': '..why(l)) else for _,n in ipairs(l) do if quit then break end visit(below(p,n),depth+1,top,dev or st.dev) end end
    end
    if deep then look() end
  end
  for _,p in ipairs(paths) do if not quit then visit(p,0,p) end end for _,f in ipairs(plus) do f() end
end)
def('date','d:f:I::Rr:s:u','date:=d iso-8601::=I rfc-3339: rfc-email=R reference:=r set:=s utc=u universal=u',function(x,f,a)
  local sec,usec=nil,0
  if f.r then sec=attr(f.r,'modification') or die(f.r..': No such file or directory') usec=(N.mtime_ns(f.r) or 0)//1000%1000000 elseif f.d then sec=moment(f.d,f.u) or die('invalid date '..qq(f.d))
  elseif f.s then moment(f.s) die('cannot set date: Operation not permitted') else local ms=sys.mtime() sec,usec=ms//1000,ms%1000*1000 end
  if a[1] and a[1]:sub(1,1)~='+' then if a[1]:match('^%d+%.?%d*$') then die('cannot set date: Operation not permitted') end die('invalid date '..qq(a[1])) end if a[2] then hintless(x,'extra operand '..qq(a[2])) end
  local fmt=a[1] and a[1]:sub(2) or f.R and '%a, %d %b %Y %H:%M:%S %z' or f['rfc-3339'] and ({date='%Y-%m-%d',seconds='%Y-%m-%d %H:%M:%S%:z',ns='%Y-%m-%d %H:%M:%S.%N%:z'})[f['rfc-3339']] or f.I and ({hours='%Y-%m-%dT%H%:z',minutes='%Y-%m-%dT%H:%M%:z',seconds='%Y-%m-%dT%H:%M:%S%:z',ns='%Y-%m-%dT%H:%M:%S,%N%:z'})[f.I] or f.I and '%Y-%m-%d' or '%a %b %e %H:%M:%S %Z %Y'
  local z=f.u and '!' or '' local function one(k) return os.date(z..'%'..k,sec) end
  x.out((fmt:gsub('%%(:*)([-_0^#]?)(%d*)([%a%%+])',function(colons,flag,width,k)
    local r if k=='%' then return '%' elseif k=='N' then r=('%09d'):format(usec*1000) if width~='' then return r:sub(1,tonumber(width)) end return r elseif k=='s' then r=tostring(sec) elseif k=='P' then r=one('p'):lower() elseif k=='q' then r=tostring((tonumber(one('m'))+2)//3) elseif k=='k' then r=('%2d'):format(tonumber(one('H'))) elseif k=='l' then r=('%2d'):format(tonumber(one('I')))
    elseif k=='z' then r=f.u and '+0000' or one('z') if #colons>0 then r=r:sub(1,3)..':'..r:sub(4) end elseif k=='Z' then r=f.u and 'UTC' or one('Z') elseif ('aAbBcCdDeFgGhHIjmMnprRStTuUVwWxXyYT'):find(k,1,true) then local ok ok,r=pcall(one,k) if not ok then return end else return end
    if flag=='-' then r=r:gsub('^[ 0]+(%w)','%1') elseif flag=='_' then r=r:gsub('^0+(%d)',function(d) return (' '):rep(#r-#(r:match('^0+(%d.*)')))..d end) elseif flag=='^' then r=r:upper() end
    if width~='' and #r<tonumber(width) then r=(flag=='_' and ' ' or '0'):rep(tonumber(width)-#r)..r end return r end))..'\n')
end)
def('od','A:abcdDfFhHij:lLN:oOsS::t:vw::xX','address-radix:=A skip-bytes:=j read-bytes:=N format:=t output-duplicates=v width::=w endian: strings::=S',function(x,f,a,list)
  local kinds={} for _,o in ipairs(list) do local k,w=o[1],o[2] local t=({a='a',b='o1',c='c',d='u2',D='u4',h='x2',H='x4',i='d4',l='d8',L='d8',o='o2',O='o4',s='d2',x='x2',X='x4',f='f4',F='f8'})[k] if k=='t' then t=w end if t then for c,n,z in t:gmatch('([acdfoux])([%dCSILFD]*)(z?)') do kinds[#kinds+1]={c,c=='a' and 1 or c=='c' and 1 or tonumber(n) or ({C=1,S=2,I=4,L=8,F=4,D=8})[n] or (c=='f' and 8 or 4),z=='z'} end end end
  if not kinds[1] then kinds[1]={'o',2} end
  local s=a[1] and concat((function() local t={} for _,p in ipairs(a) do local d,e=slurp(x,p) if d then t[#t+1]=d else x.err(p..': '..e) end end return t end)()) or text(x) if a[1] and s=='' and x.code~=0 then return x.code end
  local from=f.j and (bytes(f.j) or tointeger(tonumber(f.j))) or 0 local stop=f.N and (bytes(f.N) or tointeger(tonumber(f.N))) if from>#s then die('cannot skip past end of combined input') end s=s:sub(from+1,stop and from+stop or -1)
  local row=f.w and (f.w==true and 32 or tointeger(tonumber(f.w))) or 16 local radix=f.A or 'o' local function at(n) return radix=='n' and '' or (radix=='x' and '%06x' or radix=='d' and '%07d' or '%07o'):format(n) end
  local CELL={a=3,c=3} local function digits(k,n) if k=='x' then return 2*n elseif k=='o' then return ({[1]=3,[2]=6,[4]=11,[8]=22})[n] elseif k=='u' then return ({[1]=3,[2]=5,[4]=10,[8]=20})[n] elseif k=='d' then return ({[1]=4,[2]=6,[4]=11,[8]=20})[n] elseif k=='f' then return n==4 and 15 or 24 end return 3 end
  local size=1 for _,k in ipairs(kinds) do size=math.max(size,k[2]) end local widest=0 for _,k in ipairs(kinds) do widest=math.max(widest,(digits(k[1],k[2])+1)*(size//k[2])) end
  local NAME={[0]='nul','soh','stx','etx','eot','enq','ack','bel','bs','ht','nl','vt','ff','cr','so','si','dle','dc1','dc2','dc3','dc4','nak','syn','etb','can','em','sub','esc','fs','gs','rs','us','sp',[127]='del'} local ESC={[0]='\\0',[7]='\\a',[8]='\\b',[9]='\\t',[10]='\\n',[11]='\\v',[12]='\\f',[13]='\\r'}
  local before,star
  for i=1,#s,row do
    if i//row%256==0 then tick() end local r=s:sub(i,i+row-1)
    if r==before and #r==row and not f.v then if not star then x.out('*\n') star=true end
    else
      star=false before=r
      for n,k in ipairs(kinds) do
        local c,w=k[1],k[2] local cells={} local cell=widest//(size//w)
        for j=1,row,w do
          local d=r:sub(j,j+w-1) if d=='' then break end d=d..('\0'):rep(w-#d) local t
          if c=='c' then local b=d:byte() t=ESC[b] or b>=32 and b<127 and d or ('%03o'):format(b) elseif c=='a' then local b=d:byte()&127 t=NAME[b] or string.char(b)
          elseif c=='f' then t=(w==4 and '%.8g' or '%.17g'):format((string.unpack(w==4 and '<f' or '<d',d))) else local u=string.unpack((c=='d' and '<i' or '<I')..w,d) t=c=='x' and ('%0'..2*w..'x'):format(u) or c=='o' and ('%0'..digits('o',w)..'o'):format(u) or ('%d'):format(u) end
          cells[#cells+1]=(' '):rep(cell-#t)..t
        end
        local line=concat(cells) if k[3] then line=line..(' '):rep(cell*(row//w)-#line)..'  >'..r:gsub('[^ -~]','.')..'<' end
        x.out((n==1 and at(from+i-1) or (' '):rep(#at(0)))..line..'\n')
      end
    end
  end
  if radix~='n' then x.out(at(from+#s)..'\n') end
end)
-- head, tail, sort (coreutils)
local function parts_of(x,a,f,fn) local many,first=(#a>1 or f.v) and not f.q,true for _,p in ipairs(a[1] and a or {'-'}) do tick() local r<close>,e=source(x,p) if not r then x.err('cannot open '..q(p)..' for reading: '..e) elseif p~='-' and attr(p,'mode')=='directory' then x.err('error reading '..q(p)..': Is a directory') else if many then x.out((first and '' or '\n')..'==> '..(p=='-' and 'standard input' or p)..' <==\n') end first=false fn(r,p) end end end
def('head','n:c:qv#z','lines:=n bytes:=c quiet=q silent=q verbose=v zero-terminated=z',function(x,f,a,list)
  local by,n='n',10 for _,o in ipairs(list) do if o[1]=='n' or o[1]=='c' then by=o[1] n=o[2]:match('^%-') and (bytes(o[2]:sub(2),true) and -(bytes(o[2]:sub(2),true))) or bytes((o[2]:gsub('^%+','')),true) or die('invalid number of '..(by=='n' and 'lines' or 'bytes')..': '..qq(o[2])) if o[2]:match('^%-0*$') then n=nil end elseif o[1]=='#' then by,n='n',tointeger(tonumber(o[2]:match('^%d+'))) end end
  parts_of(x,a,f,function(r)
    if not n then while true do local s=r:pull() if not s then break end x.out(s) end return end
    if n>=0 then if by=='c' then local left=n while left>0 do local s=take(r,math.min(left,65536)) if s=='' then break end x.out(s) left=left-#s end else for k=1,n do local l,nl=r:line(f.z and '\0') if not nl and l=='' then break end x.out(l..(nl and (f.z and '\0' or '\n') or '')) if not nl then break end end end return end
    if by=='c' then local s=r:all() x.out(s:sub(1,math.max(0,#s+n))) return end
    local hold,k={},0 while true do local l,nl=r:line() if not nl and l=='' then break end k=k+1 hold[k]=l..(nl and '\n' or '') local out=hold[k+n] if out then x.out(out) hold[k+n]=nil end if not nl then break end end
  end)
end)
def('tail','n:c:qvfFr#z','lines:=n bytes:=c quiet=q silent=q verbose=v follow::=f retry pid: sleep-interval: zero-terminated=z',function(x,f,a,list)
  local by,n,from='n',10,false for _,o in ipairs(list) do if o[1]=='n' or o[1]=='c' then by=o[1] from=o[2]:sub(1,1)=='+' n=bytes((o[2]:gsub('^[+-]','')),true) or die('invalid number of '..(by=='n' and 'lines' or 'bytes')..': '..qq(o[2])) elseif o[1]=='#' then by,n,from='n',tointeger(tonumber(o[2]:match('^%d+'))),false end end
  if a[1] and a[1]:match('^%+%d+$') and #a<=2 then from,n=true,tointeger(tonumber(a[1]:sub(2))) remove(a,1) end
  parts_of(x,a,f,function(r,p)
    if from then if by=='c' then take(r,math.max(0,n-1)) else for _=1,n-1 do local l,nl=r:line() if not nl then break end end end while true do local s=r:pull() if not s then break end x.out(s) end return end
    if n==0 then return end
    local s if r.file and p~='-' and attr(p,'mode')=='file' then                                      -- from the end: a log may be large
      local h=r.file local size=h:seek('end') local at=size local t={} local lines_=0
      while at>0 do tick() local k=math.min(65536,at) at=at-k h:seek('set',at) local b=h:read(k) or '' insert(t,1,b) if by=='c' then if size-at>=n then break end else lines_=lines_+select(2,b:gsub('\n','')) if lines_>n then break end end end s=concat(t)
    else s=r:all() end
    if by=='c' then x.out(s:sub(-n)) return end
    local at,k=#s,0 if s:sub(-1)=='\n' then at=at-1 end while at>0 do if s:byte(at)==10 then k=k+1 if k==n then break end end at=at-1 end x.out(s:sub(at+1))
  end)
end)
def('sort','bcCdfghik:Mmno:rRsS:t:T:uVz','ignore-leading-blanks=b check::=c dictionary-order=d ignore-case=f general-numeric-sort=g human-numeric-sort=h ignore-nonprinting=i key:=k month-sort=M merge=m numeric-sort=n output:=o random-sort=R reverse=r stable=s field-separator:=t unique=u version-sort=V zero-terminated=z buffer-size:=S parallel: temporary-directory:=T sort:',function(x,f,a,list)
  if f.sort then f[({['general-numeric']='g',['human-numeric']='h',month='M',numeric='n',random='R',version='V'})[f.sort] or die('invalid argument '..qq(f.sort)..' for '..qq('--sort'))]=true end
  local keys={} for _,o in ipairs(list) do if o[1]=='k' then
    local f1,c1,o1,f2,c2,o2=o[2]:match('^(%d+)%.?(%d*)(%a*),?(%d*)%.?(%d*)(%a*)$') if not f1 or f1=='0' then die('invalid number at field start: invalid count at start of '..qq(o[2])) end
    local k={tonumber(f1),tonumber(c1) or 1,tonumber(f2),tonumber(c2) or 0} for c in (o1..o2):gmatch('.') do k[c]=true k.own=true end k.b1=o1:find('b')~=nil k.b2=o2:find('b')~=nil keys[#keys+1]=k end end
  if #keys==0 then keys[1]={1,1,nil,0} end for _,k in ipairs(keys) do if not k.own then for _,c in ipairs{'b','d','f','g','h','i','M','n','r','R','V'} do k[c]=f[c] end k.b1,k.b2=f.b,f.b end end
  local sep=f.t if sep=='\\0' then sep='\0' end local nl=f.z and '\0' or '\n'
  for _,p in ipairs(a) do if p~='-' and not attr(p) then x.err('cannot read: '..p..': No such file or directory',2) return 2 end end
  local function cut(l,k)
    if k[1]==1 and not k[3] and k[2]==1 then return l end
    local from,to=1,#l
    if sep then
      for _=2,k[1] do local i=l:find(sep,from,true) if not i then from=#l+1 break end from=i+#sep end
      if k[3] then local at=1 for _=2,k[3] do local i=l:find(sep,at,true) if not i then at=nil break end at=i+#sep end if at then local i=l:find(sep,at,true) to=k[4]>0 and math.min(at+k[4]-1,i and i-1 or #l) or i and i-1 or #l end end
    else
      for _=2,k[1] do local _,e=l:find('^[ \t]*[^ \t]+',from) if not e then from=#l+1 break end from=e+1 end
      if k[3] then local at=1 for _=2,k[3] do local _,e=l:find('^[ \t]*[^ \t]+',at) if not e then at=#l+1 break end at=e+1 end if k[4]>0 then if k.b2 then at=select(2,l:find('^[ \t]*',at))+1 end to=math.min(at+k[4]-1,#l) else to=select(2,l:find('^[ \t]*[^ \t]*',at)) or #l end end
    end
    if k.b1 or k.b then from=(select(2,l:find('^[ \t]*',from)) or from-1)+1 end return l:sub(from+k[2]-1,to)
  end
  local MONTH={JAN=1,FEB=2,MAR=3,APR=4,MAY=5,JUN=6,JUL=7,AUG=8,SEP=9,OCT=10,NOV=11,DEC=12} local SCALE={K=1,k=1,M=2,G=3,T=4,P=5,E=6} local salt=f.R and random(1<<40)
  local function version(u,w) local i,j=1,1 while true do local a1,b1=u:match('^%D*',i),w:match('^%D*',j) if a1~=b1 then return a1<b1 and -1 or 1 end i,j=i+#a1,j+#b1 local d1,d2=u:match('^%d+',i),w:match('^%d+',j) if not d1 or not d2 then if d1==d2 then return 0 end return d1 and 1 or -1 end local n1,n2=d1:gsub('^0+',''),d2:gsub('^0+','') if #n1~=#n2 then return #n1<#n2 and -1 or 1 elseif n1~=n2 then return n1<n2 and -1 or 1 end i,j=i+#d1,j+#d2 end end
  local function ready(s,k)
    if k.n then return tonumber(s:match('^%s*(%-?%d*%.?%d*)')) or 0 elseif k.g then return tonumber((s:match('^%s*(%S+)') or '')) or tonumber(s:match('^%s*([+-]?%d*%.?%d*)')) or -math.huge
    elseif k.h then local n,u=s:match('^%s*(%-?%d*%.?%d*)(%a?)') n=tonumber(n) or 0 return (n<0 and -1 or 1)*((SCALE[u] or 0)*1e30+math.abs(n))*(n==0 and 0 or 1) elseif k.M then return MONTH[s:match('^%s*(%a?%a?%a?)'):upper()] or 0 elseif k.R then return N.crc32(s,salt&0xffffffff) end
    if k.d then s=s:gsub('[^%w%s]','') end if k.i then s=s:gsub('[^ -~]','') end if k.f then s=s:upper() end return s
  end
  local all={}
  for _,p in ipairs(a[1] and a or {'-'}) do local r<close>,e=source(x,p) if not r then x.err('cannot read: '..p..': '..e,2) return 2 end while true do local l,more=r:line(nl) if not more and l=='' then break end local row={l,#all+1} for i,k in ipairs(keys) do row[i+2]=ready(cut(l,k),k) end all[#all+1]=row if #all%1024==0 then tick() end if not more then break end end end
  local function order(u,w) for i,k in ipairs(keys) do local b,c=u[i+2],w[i+2] if b~=c then local less if k.V then local v=version(b,c) if v~=0 then less=v<0 end else less=b<c end if less~=nil then if k.r then less=not less end return less and -1 or 1 end end end return 0 end
  local n=0 local function before(u,w) n=n+1 if n%4096==0 then tick() end local c=order(u,w) if c~=0 then return c<0 end if not f.s and not f.u and u[1]~=w[1] then if f.r then return u[1]>w[1] end return u[1]<w[1] end return u[2]<w[2] end
  if f.c or f.C then for i=2,#all do local c=order(all[i-1],all[i]) if c==0 and not f.s and not f.u and all[i-1][1]~=all[i][1] then c=(all[i-1][1]<all[i][1])~=(f.r==true) and -1 or 1 end if c>0 or f.u and c==0 then if not f.C and f.c~='quiet' and f.c~='silent' then x.err((a[1] or '-')..':'..i..': disorder: '..all[i][1]) end return 1 end end return 0 end
  table.sort(all,before)
  local o,put if f.o then local e o,e=io.open(f.o,'wb') if not o then x.err('open failed: '..f.o..': '..why(e),2) return 2 end put=function(s2) o:write(s2) end else put=x.out end
  local last for _,r in ipairs(all) do if not f.u or not last or order(last,r)~=0 then put(r[1]..nl) last=r end end if o then o:close() end
end,2)
def('hexdump','bcCdn:os:vx','canonical=C length:=n skip:=s no-squeezing=v',function(x,f,a)
  local s=a[1] and '' or text(x) for _,p in ipairs(a) do local d,e=slurp(x,p) if d then s=s..d else x.err(p..': '..e) end end local from=f.s and tointeger(tonumber(f.s)) or 0 s=s:sub(from+1,f.n and from+(tointeger(tonumber(f.n)) or 0) or -1)
  local before,star
  for i=1,#s,16 do if i//16%256==0 then tick() end local r=s:sub(i,i+15)
    if r==before and #r==16 and not f.v then if not star then x.out('*\n') star=true end else star=false before=r
      if f.C then local h=r:gsub('.',function(c) return ('%02x '):format(c:byte()) end) x.out(('%08x  %-24s %-24s |%s|\n'):format(from+i-1,h:sub(1,24),h:sub(25),r:gsub('[^ -~]','.')))
      else local t={} for j=1,16,2 do local c=r:sub(j,j+1) t[#t+1]=c=='' and '    ' or ('%04x'):format((string.unpack('<I2',c..'\0'))) end x.out(('%07x %s\n'):format(from+i-1,concat(t,' '))) end end end
  if #s>0 then x.out((f.C and '%08x\n' or '%07x\n'):format(from+#s)) end
end)
def('chgrp','cfhHLPRv','changes=c silent=f quiet=f no-dereference=h dereference recursive=R reference: verbose=v preserve-root no-preserve-root',function(x,f,a)
  local name=f.reference or remove(a,1)
  if not name then hintless(x,'missing operand') elseif not a[1] then hintless(x,f.reference and 'missing operand' or 'missing operand after '..q(name)) end
  local gid
  if f.reference then gid=attr(f.reference,'gid') or die('failed to get attributes of '..q(f.reference)..': No such file or directory')
  else gid=group(name) or die('invalid group: '..q(name)) end
  local function one(p)
    tick()
    local st=(f.h or f.R) and sattr(p) or attr(p)
    if not st then if not f.f then x.err('cannot access '..q(p)..': No such file or directory') end x.code=1 return end
    local ok,e
    if f.h or f.R then ok,e=sys.lchown(p,-1,gid) else ok,e=unistd.chown(p,-1,gid) end
    if not ok then if not f.f then x.err('changing group of '..q(p)..': '..why(e)) end x.code=1
    elseif f.v or f.c and st.gid~=gid then
      local g=require('posix.grp').getgrgid(st.gid)
      x.out(st.gid==gid and 'group of '..q(p)..' retained as '..(g and g.gr_name or gid)..'\n' or 'changed group of '..q(p)..' from '..(g and g.gr_name or st.gid)..' to '..name..'\n')
    end
    if f.R and sattr(p,'mode')=='directory' then
      local l={} for n in lfs.dir(p) do if n~='.' and n~='..' then l[#l+1]=n end end table.sort(l)
      for _,n in ipairs(l) do one(p:gsub('/+$','')..'/'..n) end
    end
  end
  for _,p in ipairs(a) do one(p) end
end)
do
  local FLAG={nodump=1,uchg=2,uappnd=4,opaque=8,hidden=0x8000,arch=0x10000,schg=0x20000,sappnd=0x40000}
  for k,v in pairs{uchange=2,uimmutable=2,uappend=4,archived=0x10000,schange=0x20000,simmutable=0x20000,sappend=0x40000} do FLAG[k]=v end
  def('chflags','RHLPfhvx','',function(x,f,a)
    if #a<2 then x.raw('usage: chflags [-fhvx] [-R [-H | -L | -P]] flags file ...\n') return 1 end
    local spec=remove(a,1)
    local n=spec:match('^[0-7]+$') and tonumber(spec,8)
    local set,clear=0,0
    if not n then
      for w in spec:gmatch('[^,]+') do
        local bit=FLAG[w] or w=='dump' and 1 or FLAG[w:match('^no(.+)$') or '']
        if not bit then die('invalid flag: '..w) end
        if (w:sub(1,2)=='no')~=(bit==1) then clear=clear|bit else set=set|bit end
      end
    end
    local function one(p)
      tick()
      local old,e=N.more_attr('r',p,'',f.h and 1)
      local new=n or old and old&~clear|set
      local ok=old
      if ok and new~=old then ok,e=N.more_attr('f',p,'',f.h and 1,new) end
      if not ok then if not f.f then x.err(p..': '..why(e)) end elseif f.v and new~=old then x.out(p..'\n') end
      if f.R and sattr(p,'mode')=='directory' then for k in lfs.dir(p) do if k~='.' and k~='..' then one(p:gsub('/+$','')..'/'..k) end end end
    end
    for _,p in ipairs(a) do one(p) end
  end)
  local USAGE=[[
usage: xattr [-l] [-r] [-s] [-v] [-x] file [file ...]
       xattr -p [-l] [-r] [-s] [-v] [-x] attr_name file [file ...]
       xattr -w [-r] [-s] [-x] attr_name attr_value file [file ...]
       xattr -d [-r] [-s] attr_name file [file ...]
       xattr -c [-r] [-s] file [file ...]
]]
  def('xattr','lrsvxpwdch','help=h',function(x,f,a)
    if f.h then x.out(USAGE) return end
    local need=(f.p or f.d) and 1 or f.w and 2 or 0
    if #a<=need then x.out('Not enough arguments for option -'..(f.p and 'p' or f.w and 'w' or f.d and 'd' or f.c and 'c' or 'l')..'. Expected at least '..need+1 ..' but got '..#a..'\n\n'..USAGE) return 1 end
    local key,value=need>0 and remove(a,1) or nil,nil
    if f.w then value=remove(a,1) if f.x then value=value:gsub('%s','') if #value%2==1 or value:find('%X') then die('attribute value is not a hex string') end value=value:gsub('%x%x',function(h) return string.char(tonumber(h,16)) end) end end
    local many=f.v or f.r or #a>1
    local function hex(s,long)
      local t={}
      for i=1,#s,16 do
        local b=s:sub(i,i+15)
        local h=b:gsub('.',function(c) return ('%02X '):format(c:byte()) end)
        t[#t+1]=long and ('%08X  %-48s |%s|\n'):format(i-1,h,b:gsub('[^ -~]','.')) or h:gsub(' $','')..'\n'
      end
      if long then t[#t+1]=('%08x\n'):format(#s) end
      return concat(t)
    end
    local function show(p,k)
      local s,e=N.more_attr('p',p,k,f.s and 1)
      if not s then return x.err(p..': No such xattr: '..k,1,e) end
      local raw=s:find('%z') and not s:match('^[^%z]*%z$')
      local head=(many and p..': ' or '')..(f.l and k..':' or '')
      if f.x or f.l and raw then x.out((head~='' and head:gsub(' $','')..'\n' or '')..hex(s,f.l)) else x.out(head..(f.l and ' ' or '')..s:gsub('%z$','')..'\n') end
    end
    local function one(p)
      tick()
      if not (f.s and sattr or attr)(p) then return x.err('No such file: '..p) end
      if f.p then show(p,key)
      elseif f.w or f.d then
        local ok,e=N.more_attr(f.w and 'w' or 'd',p,key,f.s and 1,value)
        if not ok then if f.d and not N.more_attr('p',p,key,f.s and 1) then x.err(p..': No such xattr: '..key) else x.err(p..': '..why(e)) end end
      else
        local names,e=N.more_attr('l',p,'',f.s and 1)
        if not names then return x.err(p..': '..why(e)) end
        for k in names:gmatch('[^%z]+') do
          if f.c then local ok,m=N.more_attr('d',p,k,f.s and 1) if not ok then x.err(p..': '..why(m)) end
          elseif f.l then show(p,k)
          else x.out((many and p..': ' or '')..k..'\n') end
        end
      end
      if f.r and sattr(p,'mode')=='directory' then for k in lfs.dir(p) do if k~='.' and k~='..' then one(p:gsub('/+$','')..'/'..k) end end end
    end
    for _,p in ipairs(a) do one(p) end
  end)
end
def('pathchk','pP','portability',function(x,f,a)
  operands(x,a,1)
  local basic,extra=f.p or f.portability,f.P or f.portability
  for _,p in ipairs(a) do
    local function check()
      if extra and (p:match('^%-') or p:find('/-',1,true)) then return "leading '-' in a component of file name "..q(p) end
      if (basic or extra) and p=='' then return 'empty file name' end
      if basic then local c=p:match('[^%w._/-]') if c then return 'nonportable character '..q(c)..' in file name '..q(p) end
      elseif sattr(p) then return
      elseif p=='' then return q(p)..': No such file or directory' end
      local most,part=basic and 256 or 4096,basic and 14 or 255
      if #p>=most then return 'limit '..most-1 ..' exceeded by length '..#p..' of file name '..q(p) end
      for w in p:gmatch('[^/]+') do if #w>part then return 'limit '..part..' exceeded by length '..#w..' of file name component '..q(w) end end
    end
    local e=check()
    if e then x.err(e) end
  end
end)
def('tempfile','d:m:n:p:s:','directory:=d mode:=m name:=n prefix:=p suffix:=s',function(x,f)
  local mode=f.m and (modes(f.m,384) or die("Invalid mode '"..f.m.."'.  Mode must be octal.")) or 384
  local p=f.n
  if p then
    if sattr(p) then die("open: File exists") end
    local ok,e=save(p,'') if not ok then die('open: '..e) end
  else
    local env=getvar(x.st,'TMPDIR')
    local function good(d) return d and d~='' and file.is_dir(d) and file.is_writable(d) and d end
    local dir=(good(env) or good(f.d) or '/tmp'):gsub('(.)/+$','%1')
    repeat
      p=dir..'/'..(f.p or 'file'):sub(1,5)..('......'):gsub('.',function() local n=random(62)+1 return ('0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'):sub(n,n) end)..(f.s or '')
    until not sattr(p)
    local ok,e=save(p,'') if not ok then die('open: '..e) end
  end
  sys.lchmod(p,mode)
  x.raw('WARNING: tempfile is deprecated; consider using mktemp instead.\n')
  x.out(p..'\n')
end)

local function patterns(list,f)                                           -- locate's test for a path
  local t={}
  for _,p in ipairs(list) do
    if f.r or f.regex then t[#t+1]=N.shell_regex(p,f.regex,f.i) or die('invalid regular expression: '..q(p))
    elseif p:find('[*?[]') then
      local ps=f.i and p:lower() or p
      t[#t+1]=function(s) return require('posix.fnmatch').fnmatch(ps,s,0)==0 end
    else local ps=f.i and p:lower() or p t[#t+1]=function(s) return s:find(ps,1,true) end end
  end
  return function(s) if f.i and not (f.r or f.regex) then s=s:lower() end for _,m in ipairs(t) do if not m(s) == not f.A then else return not f.A end end return not not f.A end
end
local function database() return (XXT_HOME_PATH or '/var/mobile/Media/1ferver')..'/caches/locatedb' end
def('updatedb','U:o:e:f:','localpaths:=U database-root:=U netpaths: output:=o prunepaths:=e add-prunepaths:=e prunefs:=f findoptions: old-format dbformat: localuser: netuser:',function(x,f)
  local skip={['/dev']=true,['/proc']=true,['/sys']=true,['/tmp']=true,['/private/var/tmp']=true}
  for p in (f.e or ''):gmatch('%S+') do skip[p:gsub('(.)/+$','%1')]=true end
  local path=f.o or getvar(x.st,'LOCATE_PATH') or database()
  if not f.o then file.mkdir_p(path:match('^(.*)/') or '.') end
  local h,e=io.open(path..'.new','wb')
  if not h then die(path..': '..why(e)) end
  local n=0
  local function walk(d)
    if skip[d] then return end
    h:write(d,'\0')
    if sattr(d,'mode')~='directory' then return end
    local ok,it,obj=pcall(lfs.dir,d)
    if not ok then return end
    local l={}
    for k in it,obj do if k~='.' and k~='..' then l[#l+1]=k end end
    table.sort(l)
    local base=d=='/' and '/' or d..'/'
    for _,k in ipairs(l) do
      n=n+1 if n%64==0 then tick() end
      if sattr(base..k,'mode')=='directory' then walk(base..k) elseif not skip[base..k] then h:write(base..k,'\0') end
    end
  end
  local ok,m=pcall(function() for p in (f.U or '/'):gmatch('%S+') do walk((p:gsub('(.)/+$','%1'))) end end)
  local wrote=h:close()
  if not ok or not wrote then os.remove(path..'.new') if ok then die(path..': write error') end error(m,0) end
  local done,m2=os.rename(path..'.new',path)
  if not done then os.remove(path..'.new') die(path..': '..why(m2)) end
end)
def('locate','AbcieEl:n:qrswd:0','all=A basename=b wholename=w count=c ignore-case=i existing=e non-existing=E limit:=l null=0 quiet=q regex regexp=r database:=d statistics=S',function(x,f,a)
  local path=f.d or getvar(x.st,'LOCATE_PATH') or database()
  if not a[1] then die('no pattern to search for specified') end
  local r<close>,e=open(path)
  if not r then die(path..': '..e..(e:match('^No such') and not f.d and '\nrun updatedb first' or '')) end
  local limit=(f.l or f.n) and (count(f.l or f.n) or die('invalid value '..q(f.l or f.n)..' of --limit')) or math.huge
  if f.i then for i,p in ipairs(a) do a[i]=p end end
  local hit,n,i=patterns(a,f),0,0
  while n<limit do
    local p,z=r:line('\0')
    if not z then break end
    i=i+1 if i%512==0 then tick() end
    if hit(f.b and p:match('[^/]*$') or p) and (not f.e or sattr(p)) and (not f.E or not sattr(p)) then n=n+1 if not f.c then x.out(p..(f['0'] and '\0' or '\n')) end end
  end
  if f.c then x.out(n..'\n') end
  return n>0 and 0 or 1
end)

do  -- diff3, sdiff
  -- The changes between two lists of lines, as GNU diff finds them (the same middle point search and the same choice among equal lines): {first,last in a, first,last in b}…, last<first = nothing there.
  local function hunks(a,b)
    local n,m=#a,#b
    local ca,cb={[-1]=false},{[-1]=false}                                 -- changed lines, counted from 0
    local lo,hi=0,0
    while lo<n and lo<m and a[lo+1]==b[lo+1] do lo=lo+1 end
    while hi<n-lo and hi<m-lo and a[n-hi]==b[m-hi] do hi=hi+1 end
    for i=0,n do ca[i]=false end for i=0,m do cb[i]=false end
    local ina,inb={},{}
    for i=lo,n-hi-1 do ina[a[i+1]]=true end for i=lo,m-hi-1 do inb[b[i+1]]=true end
    local X,Y,rx,ry={},{},{},{}                                           -- lines that exist on both sides, and their numbers
    for i=lo,n-hi-1 do if inb[a[i+1]] then rx[#X]=i X[#X+1]=a[i+1] else ca[i]=true end end
    for i=lo,m-hi-1 do if ina[b[i+1]] then ry[#Y]=i Y[#Y+1]=b[i+1] else cb[i]=true end end
    local limit=math.max(256,math.floor(math.sqrt(#X+#Y)))
    local function middle(x0,x1,y0,y1)
      local fd,bd={},{}
      local dmin,dmax,fmid,bmid=x0-y1,x1-y0,x0-y0,x1-y1
      local fmin,fmax,bmin,bmax=fmid,fmid,bmid,bmid
      local odd=(fmid-bmid)&1==1
      fd[fmid],bd[bmid]=x0,x1
      for c=1,math.huge do
        tick()
        if fmin>dmin then fmin=fmin-1 fd[fmin-1]=-1 else fmin=fmin+1 end
        if fmax<dmax then fmax=fmax+1 fd[fmax+1]=-1 else fmax=fmax-1 end
        for d=fmax,fmin,-2 do
          local x if fd[d-1]<fd[d+1] then x=fd[d+1] else x=fd[d-1]+1 end
          while x<x1 and x-d<y1 and X[x+1]==Y[x-d+1] do x=x+1 end
          fd[d]=x
          if odd and bmin<=d and d<=bmax and bd[d]<=x then return x,x-d end
        end
        if bmin>dmin then bmin=bmin-1 bd[bmin-1]=math.maxinteger else bmin=bmin+1 end
        if bmax<dmax then bmax=bmax+1 bd[bmax+1]=math.maxinteger else bmax=bmax-1 end
        for d=bmax,bmin,-2 do
          local x if bd[d-1]<bd[d+1] then x=bd[d-1] else x=bd[d+1]-1 end
          while x0<x and y0<x-d and X[x]==Y[x-d] do x=x-1 end
          bd[d]=x
          if not odd and fmin<=d and d<=fmax and x<=fd[d] then return x,x-d end
        end
        if c>=limit then                                                  -- too many differences for the exact answer: split at the diagonal that got furthest
          local best,bx=-1,nil
          for d=fmax,fmin,-2 do local x=math.min(fd[d],x1) if y1<x-d then x=y1+d end if best<x+x-d then best,bx=x+x-d,x end end
          local far,ex=math.maxinteger,nil
          for d=bmax,bmin,-2 do local x=math.max(x0,bd[d]) if x-d<y0 then x=y0+d end if x+x-d<far then far,ex=x+x-d,x end end
          if x1+y1-far<best-(x0+y0) then return bx,best-bx end
          return ex,far-ex
        end
      end
    end
    local function compare(x0,x1,y0,y1)
      while x0<x1 and y0<y1 and X[x0+1]==Y[y0+1] do x0,y0=x0+1,y0+1 end
      while x0<x1 and y0<y1 and X[x1]==Y[y1] do x1,y1=x1-1,y1-1 end
      if x0==x1 then for y=y0,y1-1 do cb[ry[y]]=true end
      elseif y0==y1 then for x=x0,x1-1 do ca[rx[x]]=true end
      else
        local x,y=middle(x0,x1,y0,y1)
        compare(x0,x,y0,y) return compare(x,x1,y,y1)
      end
    end
    compare(0,#X,0,#Y)
    local function settle(line,mine,other,last)                           -- among equal lines a change moves to the end, or to where the other side changed too
      local i,j=0,0
      while true do
        while i<last and not mine[i] do while other[j] do j=j+1 end j=j+1 i=i+1 end
        if i>=last then return end
        local start=i
        repeat i=i+1 until not mine[i]
        while other[j] do j=j+1 end
        local size,match
        repeat
          tick()
          size=i-start
          while start>0 and line[start]==line[i] do
            start=start-1 mine[start]=true i=i-1 mine[i]=false
            while mine[start-1] do start=start-1 end
            repeat j=j-1 until not other[j]
          end
          match=other[j-1] and i or last
          while i<last and line[start+1]==line[i+1] do
            mine[start]=false start=start+1 mine[i]=true i=i+1
            while mine[i] do i=i+1 end
            j=j+1 while other[j] do match=i j=j+1 end
          end
        until size==i-start
        while match<i do start=start-1 mine[start]=true i=i-1 mine[i]=false repeat j=j-1 until not other[j] end
      end
    end
    settle(a,ca,cb,n) settle(b,cb,ca,m)
    local t={}
    local i,j=0,0
    while i<n or j<m do
      if ca[i] or cb[j] then
        local s,u=i,j
        while ca[i] do i=i+1 end while cb[j] do j=j+1 end
        t[#t+1]={s+1,i,u+1,j}
      else i,j=i+1,j+1 end
    end
    return t
  end
  local function load3(x,a)
    local t={}
    for i,p in ipairs(a) do
      local s,e=slurp(x,p)
      if not s then
        if x.name=='diff3' then die(p..': '..e,2) end
        x.raw('diff: '..p..': '..e..'\n')
      end
      local l,cut=rows(s or '')
      if cut then l[#l]=l[#l]..'\0' l.cut=true end                        -- a last line without newline is another line
      t[i]=l t.bad=t.bad or not s
    end
    if t.bad then die('',2) end
    return t
  end
  local function show(s) if s:sub(-1)=='\0' then return s:sub(1,-2) end return s..'\n' end
  -- diff: what `hunks` finds, as GNU diff prints it: normal, unified (-u, -U n), context (-c, -C n), folders (-r, -N)
  def('diff','qrNsaiwbBuU:cC:L:y','brief=q recursive=r new-file=N report-identical-files=s text=a ignore-case=i ignore-all-space=w ignore-space-change=b ignore-blank-lines=B unified::=U context::=C label:=L side-by-side=y strip-trailing-cr expand-tabs minimal speed-large-files color::',function(x,f,a,list)
    if #a<2 then hintless(x,a[1] and "missing operand after "..q(a[1]) or "missing operand after 'diff'") end if a[3] then hintless(x,"extra operand "..q(a[3])) end
    if f.y then local v={'sdiff'} for i=2,#x.argv do local o=x.argv[i] if o~='-y' and o~='--side-by-side' then v[#v+1]=o end end x.flush() return C.sdiff(x.st,v,x.input,x.out,x.raw) end
    local width=f.U==true and 3 or tointeger(tonumber(f.U)) or f.u and 3 local context=f.C==true and 3 or tointeger(tonumber(f.C)) or f.c and 3
    for _,k in ipairs{'U','C'} do if f[k] and f[k]~=true and not tointeger(tonumber(f[k])) then hintless(x,"invalid context length '"..f[k].."'") end end
    local labels={} for _,o in ipairs(list) do if o[1]=='L' then labels[#labels+1]=o[2] end end
    local options={} for i=2,#x.argv do local o=x.argv[i] if o=='--' then break end if o~=a[1] and o~=a[2] then options[#options+1]=o end end      -- the line above each pair of files in a folder shows them
    local function kind(p) return p~='-' and attr(p,'mode') end
    local function key(l)
      if f['strip-trailing-cr'] then l=l:gsub('\r$','') end if f.i then l=l:lower() end if f.w then l=l:gsub('%s+','') elseif f.b then l=l:gsub('%s+$',''):gsub('%s+',' ') end return l
    end
    local function split(s) local t={} for l in s:gmatch('([^\n]*)\n') do t[#t+1]=l end local rest=s:match('[^\n]+$') if rest then t[#t+1]=rest end return t,rest~=nil end
    local function stamp(p,label) if label then return label end
      local ns=N.mtime_ns(p) if p=='-' or not ns then ns=os.time()*1000000000 end return p..'\t'..os.date('%Y-%m-%d %H:%M:%S',ns//1000000000)..('.%09d '):format(ns%1000000000)..os.date('%z',ns//1000000000) end
    local function files(p1,p2,head)                                      -- 0 = equal, 1 = different, 2 = trouble
      local s1,e1 if p1 then s1,e1=slurp(x,p1) else s1='' end local s2,e2 if p2 then s2,e2=slurp(x,p2) else s2='' end
      if not s1 or not s2 then if not s1 then x.err(p1..': '..e1,2) end if not s2 then x.err(p2..': '..e2,2) end return 2 end
      local n1,n2=p1 or head[1],p2 or head[2]
      if s1==s2 then if f.s then x.out('Files '..n1..' and '..n2..' are identical\n') end return 0 end
      if not f.a and (s1:sub(1,4096):find('\0',1,true) or s2:sub(1,4096):find('\0',1,true)) then x.out((f.q and 'Files ' or 'Binary files ')..n1..' and '..n2..' differ\n') return 1 end
      local A,open1=split(s1) local B,open2=split(s2) local ka,kb={},{} for i,l in ipairs(A) do ka[i]=key(l) end for i,l in ipairs(B) do kb[i]=key(l) end
      if not f.w and not f.b then if open1 then ka[#A]=ka[#A]..'\n' end if open2 then kb[#B]=kb[#B]..'\n' end end      -- a last line without its line break equals only another one
      local t=hunks(ka,kb)
      if f.B then local keep={} for _,h in ipairs(t) do local solid for i=h[1],h[2] do solid=solid or A[i]~='' end for i=h[3],h[4] do solid=solid or B[i]~='' end if solid then keep[#keep+1]=h end end t=keep end
      if not t[1] then if f.s then x.out('Files '..n1..' and '..n2..' are identical\n') end return 0 end
      if f.q then x.out('Files '..n1..' and '..n2..' differ\n') return 1 end
      if head and head.line then x.out(head.line..'\n') end
      local function line(mark,T,i,last) x.out(mark..T[i]..'\n') if i==#T and last then x.out('\\ No newline at end of file\n') end end
      local around=width or context
      if not around then
        local function range(u,v) return v<=u and tostring(v) or u..','..v end
        for _,h in ipairs(t) do tick()
          local op=h[2]<h[1] and 'a' or h[4]<h[3] and 'd' or 'c' x.out(range(h[1],h[2])..op..range(h[3],h[4])..'\n')
          for i=h[1],h[2] do line('< ',A,i,open1) end if op=='c' then x.out('---\n') end for i=h[3],h[4] do line('> ',B,i,open2) end
        end
        return 1
      end
      x.out((width and '--- ' or '*** ')..stamp(n1,labels[1])..'\n'..(width and '+++ ' or '--- ')..stamp(n2,labels[2])..'\n')
      local i=1
      while t[i] do tick()
        local j=i while t[j+1] and t[j+1][1]-t[j][2]-1<=2*around do j=j+1 end                       -- changes that share their surroundings
        local a1,a2=math.max(1,t[i][1]-around),math.min(#A,t[j][2]+around) local b1,b2=math.max(1,t[i][3]-around),math.min(#B,t[j][4]+around)
        if width then
          local function range(u,v) return v<u and v..',0' or v==u and tostring(v) or u..','..v-u+1 end
          x.out('@@ -'..range(a1,a2)..' +'..range(b1,b2)..' @@\n') local at=a1
          for k=i,j do local h=t[k] for l=at,h[1]-1 do line(' ',A,l,open1) end for l=h[1],h[2] do line('-',A,l,open1) end for l=h[3],h[4] do line('+',B,l,open2) end at=h[2]+1 end
          for l=at,a2 do line(' ',A,l,open1) end
        else
          local function range(u,v) return v<=u and tostring(v) or u..','..v end local function side(T,last,c,from,to,mark)
            local any for k=i,j do any=any or t[k][c+1]>=t[k][c] end if not any then return end local at=from
            for k=i,j do local h=t[k] for l=at,h[c]-1 do line('  ',T,l,last) end local m=h[1]<=h[2] and h[3]<=h[4] and '! ' or mark for l=h[c],h[c+1] do line(m,T,l,last) end at=h[c+1]+1 end
            for l=at,to do line('  ',T,l,last) end
          end
          x.out('***************\n*** '..range(a1,a2)..' ****\n') side(A,open1,1,a1,a2,'- ') x.out('--- '..range(b1,b2)..' ----\n') side(B,open2,3,b1,b2,'+ ')
        end
        i=j+1
      end
      return 1
    end
    local function folders(d1,d2)
      local code,t1,t2,l=0,{},{},{} for k,d in ipairs{d1,d2} do local have=k==1 and t1 or t2 for n in lfs.dir(d) do if n~='.' and n~='..' then have[n]=true if k==1 or not t1[n] then l[#l+1]=n end end end end table.sort(l)
      local b1,b2=d1:gsub('(.)/+$','%1')..'/',d2:gsub('(.)/+$','%1')..'/'
      for _,n in ipairs(l) do tick()
        local p1,p2=t1[n] and b1..n,t2[n] and b2..n local k1,k2=p1 and kind(p1),p2 and kind(p2) local c=0
        if not (p1 and p2) and not f.N then x.out('Only in '..(p1 and d1 or d2)..': '..n..'\n') c=1
        elseif k1=='directory' and k2=='directory' then if f.r then c=folders(p1,p2) else x.out('Common subdirectories: '..p1..' and '..p2..'\n') end
        elseif k1=='directory' or k2=='directory' then
          if p1 and p2 then local function word(k) return k=='directory' and 'a directory' or 'a regular file' end x.out('File '..p1..' is '..word(k1)..' while file '..p2..' is '..word(k2)..'\n') c=1 end
        else c=files(p1,p2,{b1..n,b2..n,line='diff '..concat(options,' ')..(options[1] and ' ' or '')..b1..n..' '..b2..n}) end
        code=math.max(code,c)
      end
      return code
    end
    local p1,p2=a[1],a[2] local k1,k2=kind(p1),kind(p2)
    if k1=='directory' and k2=='directory' then return folders(p1,p2) end
    if k1=='directory' and p2~='-' then p1=p1:gsub('(.)/+$','%1')..'/'..p2:match('[^/]*$') elseif k2=='directory' and p1~='-' then p2=p2:gsub('(.)/+$','%1')..'/'..p1:match('[^/]*$') end
    return files(p1,p2)
  end,2)
  def('diff3','AeExX3mTiaL:','show-all=A ed=e show-overlap=E easy-only=3 merge=m text=a label:=L initial-tab=T strip-trailing-cr overlap-only=x',function(x,f,a,list)
    operands(x,a,3,3)
    if a[1]=='-' and a[2]=='-' or a[3]=='-' and (a[1]=='-' or a[2]=='-') then die("'-' specified for more than one input file",2) end
    local label,kinds={},0
    for _,o in ipairs(list) do if o[1]=='L' then label[#label+1]=o[2] end end
    for _,k in ipairs{'A','e','E','x','X','3'} do if f[k] then kinds=kinds+1 end end
    local script=kinds>0 and not f.m
    local older,flag=f.A or f.m and kinds==0,f.A or f.E or f.m and kinds==0                 -- show the old lines; mark conflicts
    if kinds>1 or f.i and f.m or label[1] and not flag and not f.X then hintless(x,'incompatible options') end
    if #label>3 then die('too many file label options',2) end
    for i=1,3 do label[i]=label[i] or a[i] end
    local t=load3(x,a)
    local base=(script or f.m) and 2 or 3                                 -- the file the other two are compared with
    local side=5-base
    local function changes(k)
      local h=hunks(t[k],t[base])
      local l=h[#h]
      if l and script then for n,last in pairs{[k]=l[2],[base]=l[4]} do if t[n].cut and last==#t[n] then x.err('No newline at end of file',x.code) end end end
      for i,b in ipairs(h) do h[i]={b[3],b[4],b[1],b[2]} end
      return h
    end
    local one,two=changes(1),changes(side)
    local blocks,i,j={},1,1
    local function place(h,k,line) return k>1 and line+h[k-1][4]-h[k-1][2] or line end                         -- where a line of the base stands behind the first k-1 changes
    while one[i] or two[j] do
      tick()
      local lo=math.min(one[i] and one[i][1] or math.huge,two[j] and two[j][1] or math.huge)
      local hi,si,sj=lo-1,i,j
      while one[i] and one[i][1]<=hi+1 or two[j] and two[j][1]<=hi+1 do
        if one[i] and one[i][1]<=hi+1 then hi=math.max(hi,one[i][2]) i=i+1 else hi=math.max(hi,two[j][2]) j=j+1 end
      end
      local b={{place(one,si,lo),place(one,i,hi+1)-1},[base]={lo,hi},[side]={place(two,sj,lo),place(two,j,hi+1)-1}}
      local function eq(k,l)
        if b[k][2]-b[k][1]~=b[l][2]-b[l][1] then return false end
        for n=0,b[k][2]-b[k][1] do if t[k][b[k][1]+n]~=t[l][b[l][1]+n] then return false end end
        return true
      end
      b.odd=eq(2,3) and 1 or eq(1,3) and 2 or eq(1,2) and 3 or 0          -- the file that stands alone
      blocks[#blocks+1]=b
    end
    local function lines_(k,b,pre) for n=b[k][1],b[k][2] do x.out((pre or '')..show(t[k][n])) if t[k][n]:sub(-1)=='\0' and pre then x.out('\n\\ No newline at end of file\n') end end end
    local function wanted(b)                                              -- nil = not in this output, true = a conflict
      if b.odd==2 then if older then return true end elseif b.odd==3 then if not f.x and not f.X then return false end elseif b.odd==0 and not f['3'] then return flag or false end
    end
    local conflict=0
    if f.m then
      local at_1=1
      for _,b in ipairs(blocks) do
        local bad=wanted(b)
        if bad~=nil then
          for n=at_1,b[1][1]-1 do x.out(show(t[1][n])) end
          at_1=b[1][2]+1
          if bad then
            conflict=1
            if b.odd==0 then x.out('<<<<<<< '..label[1]..'\n') lines_(1,b) end
            if older then x.out((b.odd==0 and '||||||| ' or '<<<<<<< ')..label[2]..'\n') lines_(2,b) end
            x.out('=======\n')
          end
          lines_(3,b)
          if bad then x.out('>>>>>>> '..label[3]..'\n') end
        end
      end
      for n=at_1,#t[1] do x.out(show(t[1][n])) end
      return conflict
    end
    if script then
      local function dotted(k,b) local dot=false for n=b[k][1],b[k][2] do local s=t[k][n]:gsub('%z$','') if s:sub(1,1)=='.' then dot=true s='.'..s end x.out(s..'\n') end return dot end
      local function finish(dot,from,n) x.out('.\n') if dot then x.out(from..(n~=1 and ','..from+n-1 or '')..'s/^\\.//\n') end end
      for k=#blocks,1,-1 do
        local b=blocks[k]
        local bad=wanted(b)
        local lo,hi=b[1][1],b[1][2]
        local function size(n) return b[n][2]-b[n][1]+1 end
        if bad then
          conflict=1
          x.out(hi..'a\n')
          local dot=false
          if b.odd==0 then
            if older then x.out('||||||| '..label[2]..'\n') dot=dotted(2,b) end
            x.out('=======\n') dot=dotted(3,b) or dot
          end
          x.out('>>>>>>> '..label[3]..'\n') finish(dot,hi+2,size(2)+size(3)+1)
          x.out(lo-1 ..'a\n<<<<<<< '..label[b.odd==0 and 1 or 2]..'\n')
          dot=false
          if b.odd==2 then dot=dotted(2,b) x.out('=======\n') end
          finish(dot,lo+1,size(2))
        elseif bad==false then
          if size(3)==0 then x.out((lo==hi and lo or lo..','..hi)..'d\n')
          else x.out(hi<lo and hi..'a\n' or (lo==hi and lo or lo..','..hi)..'c\n') finish(dotted(3,b),lo,size(3)) end
        end
      end
      if f.i then x.out('w\nq\n') end
      return conflict
    end
    for _,b in ipairs(blocks) do
      x.out('===='..(b.odd>0 and b.odd or '')..'\n')
      for _,k in ipairs(b.odd==2 and {1,3,2} or {1,2,3}) do
        local lo,hi=b[k][1],b[k][2]
        x.out(k..':'..(hi<lo and lo-1 ..'a' or hi==lo and lo..'c' or lo..','..hi..'c')..'\n')
        if k~=(b.odd==1 and 2 or b.odd>0 and 1 or 0) then lines_(k,b,f.T and '\t' or '  ') end
      end
    end
  end,2)
  def('sdiff','iEZbWBI:ao:lstw:dH','ignore-case=i ignore-all-space=W ignore-space-change=b left-column=l suppress-common-lines=s width:=w expand-tabs=t output:=o minimal=d text=a strip-trailing-cr',function(x,f,a)
    operands(x,a,2,2)
    if f.o then die('merging with -o needs a terminal',2) end
    local t=load3(x,a)
    local cmp={t[1],t[2]}
    if f.i or f.W or f.b then
      for k=1,2 do local l={} for i,s in ipairs(t[k]) do if f.W then s=s:gsub('[ \t]+','') elseif f.b then s=s:gsub('[ \t]+',' '):gsub(' $','') end l[i]=f.i and s:lower() or s end cmp[k]=l end
    end
    local width=count(f.w or '130') or die('invalid width '..q(f.w),2)
    local tab=f.t and 1 or 8
    local off=(width>>1)+((tab+3)>>1)+(width&(tab+3)&1)
    off=off-off%tab
    local half=(off<=3 or width<=off) and 0 or math.min(off-3,width-off)
    local second=half>0 and off or width
    local function go(from,to) if not f.t then local stop=from+8-from%8 while stop<=to do x.out('\t') from=stop stop=stop+8 end end if to>from then x.out((' '):rep(to-from)) return to end return math.max(from,to) end
    local function part(s)                                                -- cut to the column; returns how far it went
      local col,at_1=0,0
      for i=1,#s do
        local c=s:sub(i,i)
        if c=='\t' then
          local n=8-col%8
          if col==at_1 then if f.t then local k=math.min(n,half-at_1) if k>0 then x.out((' '):rep(k)) at_1=at_1+k end elseif at_1+n<half then x.out('\t') at_1=at_1+n end end
          col=col+n
        else if col<half then if at_1<col then x.out((' '):rep(col-at_1)) at_1=col end x.out(c) at_1=at_1+1 end col=col+1 end
      end
      return at_1
    end
    local function line(l,sep,r)
      local nl,col=false,0
      if l then nl=l:sub(-1)~='\0' col=part((l:gsub('%z$',''))) end
      if sep~=' ' then
        col=go(col,(half+second-1)//2)+1
        if sep=='|' and nl~=(r:sub(-1)~='\0') then sep=nl and '/' or '\\' end
        x.out(sep)
      end
      if r then nl=nl or r:sub(-1)~='\0' r=r:gsub('%z$','') if r~='' then go(col,second) part(r) end end
      if nl then x.out('\n') end
    end
    local i,j=1,1
    local function same(to) while i<=to do if not f.s then if f.l then line(t[1][i],'(',nil) else line(t[1][i],' ',t[2][j]) end end i,j=i+1,j+1 end end
    local h=hunks(cmp[1],cmp[2])
    for _,b in ipairs(h) do
      same(b[1]-1)
      while i<=b[2] or j<=b[4] do
        if i<=b[2] and j<=b[4] then line(t[1][i],'|',t[2][j]) i,j=i+1,j+1
        elseif i<=b[2] then line(t[1][i],'<',nil) i=i+1 else line(nil,'>',t[2][j]) j=j+1 end
      end
    end
    same(#t[1])
    return h[1] and 1 or 0
  end,2)
end

def('run-parts','a:u:v','test list verbose=v report arg:=a umask:=u regex: reverse exit-on-error lsbsysinit new-session stdin',function(x,f,a,list)
  if not a[1] then die('missing operand\nTry `run-parts --help\' for more information.') end
  if a[2] then die('expected operand') end
  local dir=a[1]:gsub('(.)/+$','%1')
  local ok,it,obj=pcall(lfs.dir,dir)
  if not ok then die('failed to open directory '..dir..': '..(attr(dir) and 'Not a directory' or 'No such file or directory')) end
  local re=f.regex and (N.shell_regex(f.regex,true) or die('failed to compile regular expression'))
  local names,args={},{}
  for k in it,obj do if k~='.' and k~='..' and (re and re(k) or not re and k:match('^[%w_-]+$')) then names[#names+1]=k end end
  table.sort(names)
  for _,o in ipairs(list) do if o[1]=='a' then args[#args+1]=o[2] end end
  local old=umask(f.u and (tonumber(f.u,8) or die('bad umask value')) or 18) umask(f.u and tonumber(f.u,8) or 18)
  local g<close> =setmetatable({},{__close=function() umask(old) end})
  for i=1,#names do
    local p=dir..'/'..names[f.reverse and #names+1-i or i]
    local st=attr(p)
    if not st then x.err('component '..p..' is a broken symbolic link',x.code)
    elseif st.mode=='file' then
      if f.list then x.out(p..'\n')
      elseif file.is_executable(p) then
        if f.test then x.out(p..'\n')
        else
          if f.v then x.err('executing '..p..(args[1] and ' '..concat(args,' ') or ''),x.code) end
          local head='' do local h<close> =io.open(p,'rb') head=h and h:read(128) or '' end
          local sh=head:match('^#![^\n]*/([bd]?a?sh)%f[%s]')
          x.flush()
          local out,said=nil,false
          if f.report then out=function(s) if not said and s~='' then said=true x.out(p..':\n') end x.out(s) end else out=x.out end
          local c=sh and C[sh=='bash' and 'bash' or 'sh'](x.st,{sh=='bash' and 'bash' or 'sh',p,unpack(args)},text(x),out,x.raw) or not sh and call(x.st,{p,unpack(args)},text(x),out,x.raw) or 0
          if c~=0 then x.err(p..' exited with return code '..c) if f['exit-on-error'] then return c end end
        end
      end
    elseif st.mode~='directory' then x.err('component '..p..' is not an executable plain file') end
  end
end)
local pack                                                                -- pack(kind, data, level) of the compressed files below
def('savelog','m:u:g:c:r:CdD:tlphjJ123456789x:nq','',function(x,f,a)
  local keep=count(f.c or '7')
  if not keep or keep<2 then die('count must be at least 2',2) end
  if f.j then die("Compression binary not available, please make sure 'bzip2' is installed",2) end
  local dot,level=f.J and '.xz' or '.gz',9
  for n=1,9 do if f[tostring(n)] then level=n end end
  local function fix(p)
    local uid=f.u and (tointeger(f.u) or (require('posix.pwd').getpwnam(f.u) or {}).pw_uid) or -1
    local gid=f.g and group(f.g) or -1
    if uid~=-1 or gid~=-1 then sys.lchown(p,uid,gid) end
    if f.m then sys.lchmod(p,modes(f.m,N.str_mode(attr(p,'permissions') or 'rw-r--r--')) or 420) end
  end
  local function move(from,to) if attr(from,'mode')=='file' then os.rename(from,to) end end
  local function squeeze(p) local s=slurp(x,p) local z=s and pack(dot,s,level) if z and save(p..dot,z) then os.remove(p) return true end end
  for _,p in ipairs(a) do
    tick()
    local st=attr(p)
    local dir=(p:match('^(.*)/[^/]*$') or '.') if dir=='' then dir='/' end
    if f.r then dir=f.r:sub(1,1)=='/' and f.r or dir..'/'..f.r end
    local base=dir..'/'..p:match('[^/]*$')
    local function touch(name) local ok=save(name,'','ab') if ok then fix(name) return true end x.err('could not touch '..name,4) end
    if st and st.mode~='file' then x.err(p..' is not a regular file',3)
    elseif f.n and (not st or st.size==0) then if f.t and not st then touch(p) end
    elseif st or touch(p) then
      if not file.is_dir(dir) then file.mkdir_p(dir) end
      if not file.is_writable(dir) then x.err('directory '..dir..' is not writable',7)
      else
        os.remove(base..'.'..keep-1) os.remove(base..'.'..keep-1 ..dot)
        for n=keep-2,1,-1 do move(base..'.'..n..dot,base..'.'..n+1 ..dot) move(base..'.'..n,base..'.'..n+1) end
        if attr(base..'.0','mode')=='file' then
          if f.l then os.rename(base..'.0',base..'.1') fix(base..'.1') elseif squeeze(base..'.0') then os.rename(base..'.0'..dot,base..'.1'..dot) fix(base..'.1'..dot) end
        end
        if f.C then
          local l={}
          for k in lfs.dir(dir) do local n=k:sub(1,#p:match('[^/]*$')+1)==p:match('[^/]*$')..'.' and k:sub(#p:match('[^/]*$')+2) if n and n:match('^%d') and (f.l or n:sub(-3)==dot) then l[#l+1]={dir..'/'..k,attr(dir..'/'..k,'modification')} end end
          table.sort(l,function(u,v) return u[2]>v[2] end)
          for n=keep,#l do os.remove(l[n][1]) end
        end
        local fresh=f.p or f.t or f.u or f.g or f.m
        local now=attr(p)
        os.rename(p,base..'.0')
        if fresh then
          touch(p)
          if f.p then sys.lchown(p,now.uid,now.gid) sys.lchmod(p,N.str_mode(now.permissions)) end
        end
        fix(base..'.0')
        local last=base..'.0'
        if f.d or f.D then last=base..'.'..os.date(f.D or '%Y%m%d%H%M%S') os.rename(base..'.0',last) end
        if f.x then
          local c=call(x.st,{'env','FILE='..last,'sh','-c',f.x},'',x.out,x.raw)
          if c~=0 and not f.q then x.raw('Hook script failed with exit code '..c..'.\n') end
        end
        if not f.q then x.out("Rotated `"..p.."' at "..os.date('%a %b %e %H:%M:%S %Z %Y')..'.\n') end
      end
    end
  end
end)
def('dir',nil,nil,function(x,v)                                           -- ls -C -b, in columns of 80 characters
  local args,wide={'ls'},tonumber(getvar(x.st,'COLUMNS')) or 80
  for i=2,#v do args[i]=v[i] if v[i]:match('^%-%a*[l1]') then wide=nil end end
  local function raw(s) x.raw((s:gsub('^ls: ',x.name..': '))) end
  if not wide then return C.ls(x.st,args,x.input,x.out,raw) end
  local t={}
  local c=C.ls(x.st,args,x.input,function(s) t[#t+1]=s end,raw)
  local block={}
  local function put()
    if not block[1] then return end
    local n=#block
    local best,widths=n,nil
    for cols=math.max(1,math.min(n,wide//3)),1,-1 do                      -- the most columns that fit
      local r,w,sum=(n+cols-1)//cols,{},0
      for j=1,cols do w[j]=3 end
      for k=1,n do local j=(k-1)//r+1 w[j]=math.max(w[j],#block[k]+(j<cols and 2 or 0)) end
      for _,m in ipairs(w) do sum=sum+m end
      if sum<wide or cols==1 then best,widths=r,w break end
    end
    for r=1,best do
      local col,k,j=0,r,1
      local start=0
      while block[k] do
        while col<start do if start//8>(col+1)//8 then x.out('\t') col=(col//8+1)*8 else x.out(' ') col=col+1 end end
        x.out(block[k]) col=col+#block[k]
        start=start+widths[j] k,j=k+best,j+1
      end
      x.out('\n')
    end
    block={}
  end
  for _,l in ipairs((rows(concat(t)))) do
    if l=='' or l:sub(-1)==':' and #v>2 then put() x.out(l..'\n') else block[#block+1]=l:gsub('[%c\\ ]',function(ch) return ch==' ' and '\\ ' or ch=='\\' and '\\\\' or ({['\n']='\\n',['\t']='\\t'})[ch] or ('\\%03o'):format(ch:byte()) end) end
  end
  put()
  return c
end)
def('vdir',nil,nil,function(x,v) return C.ls(x.st,{'ls','-l',unpack(v,2)},x.input,x.out,function(s) x.raw((s:gsub('^ls: ','vdir: '))) end) end)

-- ---------- system ----------
def('umask',nil,nil,function(x,v)                                         -- S.run and "( )" put the old mask back (st.mask, std_shell.lua)
  local st,k=x.st,2
  local sym,again
  while v[k] and v[k]:match('^%-[Sp]+$') do sym=sym or v[k]:find('S') again=again or v[k]:find('p') k=k+1 end
  local old=umask(18) umask(old)
  if not v[k] then
    if sym then
      local t={}
      for i,w in ipairs{'u','g','o'} do local b=~old>>(9-3*i)&7 t[i]=w..'='..(b&4>0 and 'r' or '')..(b&2>0 and 'w' or '')..(b&1>0 and 'x' or '') end
      x.out((again and 'umask -S ' or '')..concat(t,',')..'\n')
    else x.out((again and 'umask ' or '')..('%04o\n'):format(old)) end
    return
  end
  if v[k]:match('^%-.') then x.raw('sh: 1: umask: Illegal option '..v[k]:sub(1,2)..'\n') return 2 end
  local new
  if v[k]:match('^%d') then new=v[k]:match('^[0-7]+$') and tonumber(v[k],8)&511 if not new then x.raw('sh: 1: umask: Illegal number: '..v[k]..'\n') return 2 end
  else new=modes(v[k],~old&511) if not new then x.raw('sh: 1: umask: Illegal mode: '..v[k]..'\n') return 2 end new=~new&511 end
  if not rawget(st,'mask') then st.mask=old end
  umask(new)
end)
def('printenv','+0','null=0',function(x,f,a)
  local function get(k) return k:match('^[%a_][%w_]*$') and getvar(x.st,k) or os.getenv(k) end
  local eol=f['0'] and '\0' or '\n'
  if not a[1] then
    for _,l in ipairs(N.environ()) do local k=l:match('^[^=]*') x.out(k..'='..(get(k) or '')..eol) end
    return
  end
  for _,k in ipairs(a) do local v=not k:find('=',1,true) and get(k) if v then x.out(v..eol) else x.code=1 end end
end,2)
local function sysctl(k) local ok,v=pcall(sys.ctlbyname,k) return ok and v or nil end
local DARWIN=sys.utsname().sysname=='Darwin'
local function cpu()                                                      -- "arm64" and "arm64e" as Darwin's arch says it
  if not DARWIN then return sys.utsname().machine end
  local sub=tonumber(sysctl('hw.cpusubtype') or 0) or 0
  return sub&0xffffff==2 and 'arm64e' or 'arm64'
end
def('arch','','',function(x,_,a) operands(x,a,0,0) x.out(cpu()..(DARWIN and '' or '\n')) end)
def('machine',nil,nil,function(x) x.out(cpu()..(DARWIN and '' or '\n')) end)
def('nproc','','all ignore:',function(x,f,a)
  operands(x,a,0,0)
  local skip=f.ignore and (count(f.ignore) or die('invalid number: '..q(f.ignore))) or 0
  local n=N.more_conf(f.all and '_NPROCESSORS_CONF' or 'NPROC') or 1
  if not f.all then
    local want,most=count(getvar(x.st,'OMP_NUM_THREADS')),count(getvar(x.st,'OMP_THREAD_LIMIT'))
    if want and want>0 then n=want end
    if most and most>0 then n=math.min(n,most) end
  end
  x.out(math.max(1,n-skip)..'\n')
end)
def('pagesize',nil,nil,function(x) x.out(N.more_conf('PAGESIZE')..'\n') end)
def('hostid','','',function(x,_,a) operands(x,a,0,0) x.out(('%08x\n'):format(N.more_conf('HOSTID')&0xffffffff)) end)
def('getconf','av:','',function(x,f,a)
  local names=N.more_conf()
  if f.a then
    for _,k in ipairs(names) do local v,kind=N.more_conf(k,a[1] or '.') if kind then x.out(('%-35s%s\n'):format(k,v or 'undefined')) end end
    return
  end
  if not a[1] or a[3] then x.raw('Usage: getconf [-v specification] variable_name [pathname]\n       getconf -a [pathname]\n') return 2 end
  local v,kind=N.more_conf(a[1],a[2])
  if not kind then x.raw('getconf: Unrecognized variable `'..a[1].."'\n") return 2 end
  if type(kind)=='number' then x.raw('getconf: '..(a[2] and 'pathconf: '..a[2] or 'sysconf')..': '..v..'\n') return 3 end
  if kind=='path' and not a[2] then x.raw('Usage: getconf [-v specification] variable_name [pathname]\n       getconf -a [pathname]\n') return 2 end
  if kind~='path' and a[2] then x.raw('getconf: Unrecognized variable `'..a[1].."'\n") return 2 end
  x.out((v or 'undefined')..'\n')
end)
def('hostinfo',nil,nil,function(x)
  local u,m=sys.utsname(),N.more_memory()
  local all,on=N.more_conf('_NPROCESSORS_CONF'),N.more_conf('_NPROCESSORS_ONLN')
  local list={} for i=0,on-1 do list[#list+1]=i end
  local tasks,threads,load,factor=N.more_pset()
  if not tasks then
    local ok,procs=pcall(app.all_procs)
    tasks,load=ok and procs and #procs or 0,N.more_load()
    factor=load<on and on-load or on/(load+1)
  end
  x.out(('Mach kernel version:\n\t %s\nKernel configured for up to %d processors.\n%d processors are physically available.\n%d processors are logically available.\n'):format(u.version,all,tonumber(sysctl('hw.physicalcpu')) or all,on)
    ..('Processor type: %s\nProcessors active: %s\nPrimary memory available: %.2f gigabytes\n'):format(cpu()=='arm64e' and 'arm64e (ARM64E)' or cpu()=='arm64' and 'arm64 (arm64 v8)' or cpu(),concat(list,' '),m.total/2^30)
    ..('Default processor set: %d tasks, %s%d processors\nLoad average: %.2f, Mach factor: %.2f\n'):format(tasks,threads and threads..' threads, ' or '',on,load,factor))
end)
def('memory_pressure','Ql:p:s:S','',function(x,f)
  if f.l or f.p or f.S then die('changing the memory pressure of the device is not supported') end
  local m=N.more_memory()                                                 -- bytes, page size and numbers of pages
  x.out(('The system has %d (%d pages with a page size of %d).\n'):format(m.total,m.total//m.page,m.page))
  if not f.Q then
    x.out('\nStats: \n')
    for _,k in ipairs{'free','purgeable','purged'} do x.out('Pages '..k..': '..(m[k] or 0)..' \n') end
    x.out('\nSwap I/O:\nSwapins: '..(m.swapins or 0)..' \nSwapouts: '..(m.swapouts or 0)..' \n\nPage Q counts:\n')
    for _,k in ipairs{'active','inactive','speculative','throttled','wired down'} do x.out('Pages '..k..': '..(m[k] or 0)..' \n') end
    x.out('\nCompressor Stats:\nPages used by compressor: '..(m.compressor or 0)..' \nPages decompressed: '..(m.decompressed or 0)..' \nPages compressed: '..(m.compressed or 0)..' \n\nFile I/O:\nPageins: '..(m.pageins or 0)..' \nPageouts: '..(m.pageouts or 0)..' \n\n')
  end
  x.out(('System-wide memory free percentage: %d%%\n'):format(m.level))
end)
def('sw_vers',nil,nil,function(x,v)
  local path='/System/Library/CoreServices/SystemVersion.plist'
  local ok,t=pcall(plist.read,path)
  if not ok or type(t)~='table' then die('cannot read '..path) end
  local KEY={{'productname','ProductName','ProductName'},{'productversion','ProductVersion','ProductVersion'},{'buildversion','BuildVersion','ProductBuildVersion'},{'productversionextra','ProductVersionExtra','ProductVersionExtra'}}
  if v[2] then
    local want=v[2]:gsub('^%-%-?',''):lower()
    for _,k in ipairs(KEY) do if k[1]==want then if t[k[3]] then x.out(t[k[3]]..'\n') end return end end
    x.raw('Usage: sw_vers [-productName|-productVersion|-buildVersion]\n') return 1
  end
  for i=1,3 do x.out(('%-16s%s\n'):format(KEY[i][2]..':',t[KEY[i][3]] or '')) end
end)
do  -- who is there
  local function users_() local t={} for _,u in ipairs(N.more_users()) do t[#t+1]=u end table.sort(t,function(p,k) return p.time<k.time end) return t end
  def('groups','','',function(x,_,a)
    local grp=require('posix.grp')
    local function name(id) local g=grp.getgrgid(id) if g then return g.gr_name end x.err('cannot find name for group ID '..id) return tostring(id) end
    if not a[1] then
      if N.shell_uid()==0 and N.geteuid()~=0 then return C.id(x.st,{'id','-Gn'},'',x.out,x.raw) end
      local t={} for i,id in ipairs(N.more_groups()) do t[i]=name(id) end
      x.out(concat(t,' ')..'\n') return
    end
    for _,u in ipairs(a) do
      local l=N.more_groups(u)
      if not l then x.err(q(u)..': no such user')
      else local t={} for i,id in ipairs(l) do t[i]=name(id) end x.out(u..' : '..concat(t,' ')..'\n') end
    end
  end)
  def('logname','','',function(x,_,a) operands(x,a,0,0) x.out((N.more_login() or die('no login name'))..'\n') end)
  def('users','','',function(x) local t={} for _,u in ipairs(users_()) do t[#t+1]=u.user end table.sort(t) if t[1] then x.out(concat(t,' ')..'\n') end end)
  def('who','abdHlmpqrstTuw','all=a boot=b dead=d heading=H login=l lookup process=p count=q runlevel=r short=s time=t users=u mesg=T message=T writable=T',function(x,f,a)
    local l=users_()
    if f.q then local t={} for i,u in ipairs(l) do t[i]=u.user end x.out(concat(t,' ')..'\n# users='..#t..'\n') return end
    if f.m or #a==2 then return end                                       -- "am i": no terminal
    if f.H then x.out('NAME     '..((f.T or f.w) and '  ' or '')..'LINE         TIME        '..(f.u and ' IDLE          PID' or '')..' COMMENT\n') end
    if f.b or f.r or f.d or f.l or f.p or f.t then if not (f.a or f.u or f.s) then return end end
    for _,u in ipairs(l) do x.out(('%-8s%s %-12s %s%s%s\n'):format(u.user,(f.T or f.w) and ' ?' or '',u.line,os.date('%b %e %H:%M',u.time),f.u and (' %5s %11d'):format('?',u.pid) or '',u.host~='' and ' ('..u.host..')' or '')) end
  end)
  def('pinky','lbhpsfwiq','',function(x,f,a)
    if f.l then
      if not a[1] then hintless(x,'no username specified; at least one must be specified when using -l') end
      for _,n in ipairs(a) do
        local p=require('posix.pwd').getpwnam(n)
        x.out(('Login name: %-28s'):format(n)..'In real life: '..(p and ' '..(p.pw_gecos or ''):match('^[^,]*') or ' ???')..'\n')
        if p and not f.b then x.out(('Directory: %-29sShell:  %s\n'):format(p.pw_dir,p.pw_shell)) end
        x.out('\n')
      end
      return
    end
    if not f.f then x.out(('%-8s%s %-9s%s\n'):format('Login',f.w and '' or ' '..('%-19s'):format('Name'),' TTY',(f.i or f.q) and '' or '      Idle   When         Where')) end
    for _,u in ipairs(users_()) do
      local p=require('posix.pwd').getpwnam(u.user)
      x.out(('%-8s %-19s  %-9s %-6s %s %s\n'):format(u.user,p and (p.pw_gecos or ''):match('^[^,]*') or '        ???',u.line,'',os.date('%Y-%m-%d %H:%M',u.time),u.host))
    end
  end)
  def('w','husfoipV','no-header=h no-current=u short=s from=f old-style=o ip-addr=i pids=p',function(x,f)
    local l=users_()
    if not f.h then
      local n=math.floor(N.mach_ms()/60000)
      local up=(n>=1440 and n//1440 ..(n>=2880 and ' days, ' or ' day, ') or '')..(n%1440>=60 and ('%2d:%02d'):format(n//60%24,n%60) or n%60 ..' min')
      local a1,a2,a3=N.more_load()
      x.out((' %s up %s, %2d user%s,  load average: %.2f, %.2f, %.2f\nUSER     TTY      FROM             LOGIN@   IDLE%s WHAT\n'):format(os.date('%H:%M:%S'),up,#l,#l==1 and ' ' or 's',a1,a2,a3,f.s and '' or '   JCPU   PCPU'))
    end
    for _,u in ipairs(l) do x.out(('%-8.8s %-8.8s %-16.16s %-7s   ?  %s  -\n'):format(u.user,u.line,u.host=='' and '-' or u.host,os.date(os.time()-u.time<43200 and '%H:%M' or os.time()-u.time<604800 and '%a%H' or '%d%b%y',u.time),f.s and '' or '     ?      ?  ')) end
  end)
  def('last',nil,nil,function(x)
    for _,u in ipairs(users_()) do x.out(('%-8.8s %-12.12s %-16.16s %s   still logged in\n'):format(u.user,u.line,u.host,os.date('%a %b %e %H:%M',u.time))) end
    x.out('\nwtmp begins '..os.date('%a %b %e %H:%M:%S %Y',os.time()-math.floor(N.mach_ms()/1000))..'\n')
  end)
end
local function rest(x,v,i,code)                                           -- runs the command behind the options
  if not v[i] then hintless(x,'missing operand') end
  x.flush()
  return call(x.st,{unpack(v,i)},x.input,x.out,x.raw),code
end
def('stdbuf','+i:o:e:','input:=i output:=o error:=e',function(x,f,a)
  for _,k in ipairs{'i','o','e'} do
    local m=f[k]
    if m and m~='L' and not bytes(m) then die('invalid mode '..q(m)) end
    if m=='L' and k=='i' then hintless(x,'line buffering stdin is meaningless') end
  end
  if not a[1] then hintless(x,'missing operand') end
  if not next(f) then hintless(x,'you must specify a buffering mode option') end
  return (rest(x,a,1))
end,125)
def('taskpolicy','+d:t:l:c:g:bBasxXp:m:','',function(x,f,a) if f.p and not a[1] then return end if not a[1] then x.raw('Usage: taskpolicy [-x|-X] [-d <policy>] [-g policy] [-c clamp] [-b] [-t <tier>]\n                  [-l <tier>] [-a] [-s] <program> [<pargs> [...]]\n       taskpolicy [-b|-B] [-t <tier>] [-l <tier>] -p pid\n') return 64 end return (rest(x,a,1)) end)
def('chroot','+','groups: userspec: skip-chdir',function(x,_,a)
  if not a[1] then hintless(x,'missing operand') end
  die('cannot change root directory to '..q(a[1])..': '..(attr(a[1]) and 'Operation not permitted' or 'No such file or directory'))
end,125)
def('renice',nil,nil,function(x,v)                                        -- as BSD: nothing is printed when it works
  local which,k='p',2
  if v[k]=='--relative' or v[k]=='-n' or v[k]=='--priority' then k=k+1 end
  local value=v[k] and v[k]:match('^[+-]?%d+$') and tonumber(v[k])
  if not v[k] or not v[k+1] then
    x.raw('usage: renice priority     [[-p] pid ...] [[-g] pgrp ...] [[-u] user ...]\n       renice -n increment [[-p] pid ...] [[-g] pgrp ...] [[-u] user ...]\n') return 1
  end
  if not value then die('bad '..(k==3 and 'increment' or 'priority')..' value: '..v[k]) end
  for i=k+1,#v do
    local o=v[i]
    if o=='-p' or o=='--pid' then which='p' elseif o=='-g' or o=='--pgrp' then which='g' elseif o=='-u' or o=='--user' then which='u'
    else
      local id=count(o) or which=='u' and (require('posix.pwd').getpwnam(o) or {}).pw_uid
      if not id then x.err(which=='u' and o..': unknown user' or 'bad value: '..o)
      elseif not (which=='p' and (id==sys.getpid() or id==0)) then        -- the script's own process is the app: nothing is changed there
        local old,e=N.more_prio(which,id)
        if not old then x.err(id..': getpriority: '..e)
        else old,e=N.more_prio(which,id,k==3 and old+value or value) if not old then x.err(id..': setpriority: '..e) end end
      end
    end
  end
end)
def('wait4path',nil,nil,function(x,v)
  if #v~=2 then x.raw('usage: wait4path <object on mount point>\n') return 1 end
  while not attr(v[2]) do tick() sys.msleep(50) end
end)
def('getent','s:i','service:=s no-idn=i',function(x,_,a)
  local db=a[1]
  local function hint(m) x.raw(m..'\n') x.out("Try `getent --help' or `getent --usage' for more information.\n") return 1 end
  if not db then return hint('getent: wrong number of arguments') end
  local FILE={services='/etc/services',protocols='/etc/protocols',networks='/etc/networks',rpc='/etc/rpc',shells='/etc/shells'}
  if db=='passwd' or db=='group' then
    if not a[2] then for _,l in ipairs(N.more_account(db)) do x.out(l..'\n') end end
    for i=2,#a do local l=N.more_account(db,count(a[i]) or a[i]) if l then x.out(l..'\n') else x.code=2 end end
  elseif db=='hosts' or db=='ahosts' or db=='ahostsv4' or db=='ahostsv6' then
    if not a[2] then
      if db~='hosts' then x.raw('Enumeration not supported on '..db..'\n') return 3 end
      for l in (file.reads('/etc/hosts') or ''):gmatch('[^\n]+') do local ip,names=l:gsub('#.*',''):match('^%s*(%S+)%s+(.-)%s*$') if ip then x.out(('%-15s %s\n'):format(ip,names)) end end
      return
    end
    for i=2,#a do
      local hit
      local list=db=='hosts' and N.more_host(a[i]) or db~='hosts' and N.more_host(a[i],db) or nil
      for k,h in ipairs(list or {}) do
        hit=true
        if db=='hosts' then x.out(('%-15s %s\n'):format(h[1],h[2])) else for _,t in ipairs{'STREAM','DGRAM','RAW'} do x.out(('%-15s %-6s %s\n'):format(h[1],t,k==1 and t=='STREAM' and h[2] or ''):gsub(' +\n$',k==1 and t=='STREAM' and '%0' or '%0')) end end
      end
      if not hit then x.code=2 end
    end
  elseif FILE[db] then
    local found={}
    for l in (file.reads(FILE[db]) or ''):gmatch('[^\n]+') do
      local w={} for k in l:gsub('#.*',''):gmatch('%S+') do w[#w+1]=k end
      if w[2] or db=='shells' and w[1] then
        local text_=('%-21s %s'):format(w[1],concat(w,' ',2))
        if not a[2] then x.out(text_..'\n') end
        for i=2,#a do
          local key,proto=a[i]:match('^([^/]+)/?(.*)$')
          local num,pr=(w[2] or ''):match('^(%d+)/?(.*)$')
          local yes=key==w[1] or key==num for k=3,#w do yes=yes or key==w[k] end
          if yes and (proto=='' or proto==pr) and not found[i] then found[i]=true x.out(text_..'\n') end
        end
      end
    end
    for i=2,#a do if not found[i] then x.code=2 end end
  else return hint('Unknown database: '..db) end
end)
def('getopt',nil,nil,function(x,v)                                        -- util-linux; without options of its own the old form "getopt optstring args"
  local short,longs,name,alt,quiet,silent,raw,own,k=nil,{},'getopt',false,false,false,false,true,2
  local function usage(s) x.raw('getopt: '..s.."\nTry 'getopt --help' for more information.\n") return 2 end
  local old=v[2] and v[2]:sub(1,1)~='-' or getvar(x.st,'GETOPT_COMPATIBLE')~=nil
  if not v[2] then return usage('missing optstring argument') end
  if old then short,raw,k=v[2]:gsub('^[+-]',''),true,3 if v[k]=='--' and false then k=k+1 end
  else
    local x2={name='getopt',out=x.out}
    local ok,f,a,list=pcall(getopt,x2,v,'+ao:l:n:qQTus:hV','options:=o longoptions:=l name:=n quiet=q quiet-output=Q test=T unquoted=u shell:=s alternative=a')
    if not ok then if type(f)=='table' and f.more then if f.more~='' then x.err(f.more) return 2 end return f.code end error(f,0) end
    if f.T then return 4 end
    short,alt,quiet,silent,raw=f.o,f.a,f.q,f.Q,f.u
    name=f.n or name
    for _,o in ipairs(list) do if o[1]=='l' then for w in o[2]:gmatch('[^,%s]+') do local n,arg=w:match('^(.-)(:*)$') longs[#longs+1]={n,arg} end end end
    if f.s and not (' sh bash csh tcsh '):find(' '..f.s..' ',1,true) then x.err('unknown shell after -s or --shell argument') return 2 end
    local args=a
    if not short then if not a[1] then return usage('missing optstring argument') end short=remove(args,1) end
    v,k={unpack(args)},1
    own=not (f.s=='csh' or f.s=='tcsh')
  end
  local keep=short:sub(1,1) if keep=='+' or keep=='-' then short=short:sub(2) else keep=getvar(x.st,'POSIXLY_CORRECT') and '+' or '' end
  local colon=short:sub(1,1)==':' if colon then short=short:sub(2) quiet=true end
  local t,after,code={},{},0
  local function quote(s) if raw then return s end s=s:gsub("'","'\\''") if not own then s=s:gsub("[! \t]","'\\%0'"):gsub('\n','\\n') end return "'"..s.."'" end
  local function bad(s) code=1 if not quiet then x.raw(name..': '..s..'\n') end end
  local function add(s) t[#t+1]=s end
  local function long(s,dash)
    local n,val=s:match('^([^=]*)=(.*)$') n=n or s
    local hit,many
    for _,o in ipairs(longs) do if o[1]==n then hit,many=o,nil break elseif n~='' and o[1]:sub(1,#n)==n then if hit then many=many or {hit[1]} many[#many+1]=o[1] else hit=o end end end
    if many then local w={} for i,m in ipairs(many) do w[i]="'"..dash..m.."'" end bad("option '"..dash..s.."' is ambiguous; possibilities: "..concat(w,' ')) return true end
    if not hit then return false end
    if hit[2]=='' then if val then bad("option '"..dash..hit[1].."' doesn't allow an argument") else add('--'..hit[1]) end
    else
      if hit[2]==':' and not val then k=k+1 val=v[k] if not val then bad("option '"..dash..hit[1].."' requires an argument") return true end end
      add('--'..hit[1]) add(quote(val or ''))
    end
    return true
  end
  while v[k] do
    local s=v[k]
    if s=='--' then for i=k+1,#v do after[#after+1]=v[i] end break
    elseif s:sub(1,2)=='--' then if not long(s:sub(3),'--') then bad("unrecognized option '"..s.."'") end
    elseif s:sub(1,1)=='-' and #s>1 then
      local first=s:sub(2,2)
      if not (alt and longs[1] and (#s>2 or not short:find(first,1,true)) and long(s:sub(2),'-')) then
        if alt and longs[1] and not short:find(first,1,true) then bad("unrecognized option '"..s.."'")
        else
          local i=2
          while i<=#s do
            local c=s:sub(i,i)
            local p=c~=':' and short:find(c,1,true)
            if not p then bad("invalid option -- '"..c.."'") i=i+1
            elseif short:sub(p+1,p+1)==':' then
              local val=s:sub(i+1)
              if val=='' and short:sub(p+2,p+2)~=':' then k=k+1 val=v[k] end
              if not val then bad("option requires an argument -- '"..c.."'")
              else add('-'..c) add(quote(val)) end
              break
            else add('-'..c) i=i+1 end
          end
        end
      end
    elseif keep=='+' then for i=k,#v do after[#after+1]=v[i] end break
    elseif keep=='-' then add(quote(s))
    else after[#after+1]=s end
    k=k+1
  end
  if not silent then
    for _,s in ipairs(t) do x.out(' '..s) end
    x.out(' --') for _,s in ipairs(after) do x.out(' '..quote(s)) end x.out('\n')
  end
  return code
end)
def('dmesg',nil,nil,function(x)
  local s,e=N.more_dmesg()
  if not s then die('read kernel buffer failed: '..why(e)) end
  x.out(s)
end)
local function power(x,kind) x.flush() local ok,e=sys[kind]() if not ok then die(tostring(e)) end end      -- the same calls as sys.halt and sys.reboot
def('halt','fhlnpqwd','force=f halt poweroff=p',function(x,f,a) operands(x,a,0,0) if f.w then return end return power(x,'halt') end)           -- options first: "--help" must not end anything
def('shutdown','hrcskofnPHt:','halt=H poweroff=P reboot=r',function(x,f,a)
  if f.c or f.k then return end
  local when=a[1] or 'now'
  if when~='now' and when~='+0' and when~='0' then die('only "now" is supported as the time') end
  return power(x,f.r and 'reboot' or 'halt')
end)
do  -- terminal
  local function term(x,name) local t=name or getvar(x.st,'TERM') return t~='' and t or nil end
  local function size(x) return tonumber(getvar(x.st,'LINES')) or 24,tonumber(getvar(x.st,'COLUMNS')) or 80 end
  def('clear','T:Vx','',function(x,f)
    local t=term(x,f.T)
    if not t then x.raw('TERM environment variable not set.\n') return 1 end
    x.out('\27[H\27[2J'..(f.x and '' or '\27[3J'))
  end)
  def('reset',nil,nil,function(x) x.out('\27c\27[!p\27[?3;4l\27[4l\27>') end)
  def('tty','s','silent=s quiet=s',function(x,f,a) operands(x,a,0,0) if not f.s then x.out('not a tty\n') end return 1 end,2)
  def('stty',nil,nil,function(x,v)                                        -- there is no terminal: settings are accepted, questions get the usual answers
    local r,c=size(x)
    if v[2]=='size' then x.out(r..' '..c..'\n')
    elseif v[2]=='speed' then x.out('9600\n')
    elseif v[2]=='-g' or v[2]=='--save' then x.out('500:5:bf:8a3b:3:1c:7f:15:4:0:1:0:11:13:1a:0:12:f:17:16:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0\n')
    elseif v[2]=='-a' or v[2]=='--all' then x.out('speed 9600 baud; rows '..r..'; columns '..c..'; line = 0;\n')
    elseif not v[2] then x.out('speed 9600 baud; line = 0;\n') end
  end)
  local CAP={sgr0='\27(B\27[m',bold='\27[1m',dim='\27[2m',sitm='\27[3m',ritm='\27[23m',smul='\27[4m',rmul='\27[24m',blink='\27[5m',rev='\27[7m',smso='\27[7m',rmso='\27[27m',invis='\27[8m',op='\27[39;49m',
    clear='\27[H\27[2J\27[3J',home='\27[H',el='\27[K',el1='\27[1K',ed='\27[J',civis='\27[?25l',cnorm='\27[?12l\27[?25h',cvvis='\27[?12;25h',cuu1='\27[A',cud1='\n',cub1='\b',cuf1='\27[C',sc='\0277',rc='\0278',bel='\a',cr='\r',
    smcup='\27[?1049h\27[22;0;0t',rmcup='\27[?1049l\27[23;0;0t',ind='\n',ri='\27M',flash='\27[?5h$<100/>\27[?5l',smkx='\27[?1h\27=',rmkx='\27[?1l\27>',dl1='\27[M',il1='\27[L',dch1='\27[P',smam='\27[?7h',rmam='\27[?7l',ht='\t',nel='\27E',
    kcuu1='\27OA',kcud1='\27OB',kcuf1='\27OC',kcub1='\27OD',khome='\27OH',kend='\27OF',kbs='\b',kdch1='\27[3~'}
  local ARG={cuu='%dA',cud='%dB',cuf='%dC',cub='%dD',ech='%dX',dch='%dP',ich='%d@',il='%dL',dl='%dM',indn='%dS',rin='%dT'}
  def('tput','+ST:Vx','',function(x,f,a)
    local t=term(x,f.T)
    if not t then die('No value for $TERM and no -T specified',2) end
    if not a[1] and not f.S then x.raw('usage: tput [-V] [-S] [-T term] capname\n') return 2 end
    local many=t:find('256color') and 256 or t:find('^xterm') and 8 or t:find('^linux') and 8 or t:find('^screen') and 8 or t:find('^tmux') and 8 or t:find('^ansi') and 8 or -1
    local function one(l)
      local op=l[1]
      local n=function(i) return tointeger(l[i] or 0) or 0 end
      if op=='cols' then local _,c=size(x) x.out(c..'\n')
      elseif op=='lines' then x.out((size(x))..'\n')
      elseif op=='colors' then x.out(many..'\n')
      elseif op=='longname' then x.out(t) 
      elseif op=='setaf' or op=='setab' then
        local c,g=n(2),op=='setaf' and 3 or 4
        x.out(many==256 and (c<8 and ('\27[%d%dm'):format(g,c) or c<16 and ('\27[%d%dm'):format(g+6,c-8) or ('\27[%d8;5;%dm'):format(g,c)) or many>0 and ('\27[%d%dm'):format(g,c) or '')
      elseif op=='cup' then x.out(('\27[%d;%dH'):format(n(2)+1,n(3)+1))
      elseif op=='hpa' then x.out(('\27[%dG'):format(n(2)+1)) elseif op=='vpa' then x.out(('\27[%dd'):format(n(2)+1)) elseif op=='csr' then x.out(('\27[%d;%dr'):format(n(2)+1,n(3)+1))
      elseif op=='reset' or op=='init' then x.out((op=='reset' and '\27c' or '')..'\27[!p\27[?3;4l\27[4l\27>')
      elseif ARG[op] then x.out('\27['..ARG[op]:format(n(2)))
      elseif CAP[op] then x.out((CAP[op]:gsub('%$<%d+/?>','')))
      elseif op=='am' or op=='bce' or op=='km' or op=='xenl' or op=='mir' or op=='msgr' then return 0
      elseif op=='hc' or op=='os' or op=='hs' then return 1
      else die('unknown terminfo capability '..q(op),4) end
      return 0
    end
    if f.S then local c=0 for l in text(x):gmatch('[^\n]+') do local w={} for s in l:gmatch('%S+') do w[#w+1]=s end if w[1] then c=one(w) end end return c end
    return one(a)
  end)
  def('dircolors','bcp','sh=b bourne-shell=b csh=c c-shell=c print-database=p',function(x,f,a)
    if f.p then x.out('# Configuration file for dircolors\nTERM xterm*\nRESET 0\nDIR 01;34\nLINK 01;36\nFIFO 40;33\nSOCK 01;35\nEXEC 01;32\n') return end
    local shell=getvar(x.st,'SHELL') or ''
    local value=''
    if a[1] then
      local s,e=slurp(x,a[1]) if not s then die(a[1]..': '..e) end
      local KEY={NORMAL='no',NORM='no',FILE='fi',RESET='rs',DIR='di',LNK='ln',LINK='ln',SYMLINK='ln',ORPHAN='or',MISSING='mi',FIFO='pi',PIPE='pi',SOCK='so',BLK='bd',BLOCK='bd',CHR='cd',CHAR='cd',DOOR='do',EXEC='ex',SETUID='su',SETGID='sg',STICKY='st',OTHER_WRITABLE='ow',STICKY_OTHER_WRITABLE='tw',CAPABILITY='ca',MULTIHARDLINK='mh'}
      for l in s:gmatch('[^\n]+') do
        local k,v=l:gsub('%s*#.*$',''):match('^%s*(%S+)%s+(.-)%s*$')
        if k and k:upper()~='TERM' and k:upper()~='COLOR' then value=value..(k:sub(1,1)=='.' and '*'..k or k:sub(1,1)=='*' and k or KEY[k:upper()] or k)..'='..v..':' end
      end
    end
    if f.c or not f.b and shell:match('csh$') then x.out("setenv LS_COLORS '"..value.."'\n") else x.out("LS_COLORS='"..value.."';\nexport LS_COLORS\n") end
  end)
end

-- ---------- compressed files ----------
local expandz                                                             -- expandz(Reader, sink [, plain files too, only the first member]) -> true, or nil and what is wrong
do
  local function lzw(r,sink)                                              -- .Z of compress(1)
    local head=take(r,1):byte()
    if not head then return nil,'unexpected end of file' end
    local top,clear=head&31,head&128>0
    if top<9 or top>16 then return nil,'compressed with '..top..' bits, can only handle 16 bits' end
    local width,acc,have,used=9,0,0,0                                     -- used: codes read in this width; the writer fills groups of eight
    local prefix,suffix={},{}
    local free,old,first=clear and 257 or 256,nil,nil
    local t,n={},0
    local buf,p='',1
    local function byte() if p>#buf then tick() buf,p=take(r,16384),1 end p=p+1 return buf:byte(p-1) end
    local function skip()                                                 -- to the end of the group of eight codes
      local left=(8-used%8)%8*width
      while left>have do local b=byte() if not b then return end acc=acc|b<<have have=have+8 end
      acc=acc>>left have=have-left used=0
    end
    while true do
      while have<width do local b=byte() if not b then break end acc=acc|b<<have have=have+8 end
      if have<width then break end
      local code=acc&((1<<width)-1)
      acc=acc>>width have=have-width used=used+1
      if clear and code==256 then skip() width=9 free,old=257,nil
      else
        local c=code
        local s={}
        if not old then if code>255 then return nil,'invalid compressed data--format violated' end
        elseif code>=free then
          if code>free then return nil,'invalid compressed data--format violated' end
          s[1]=string.char(first) c=old
        end
        while c>255 do s[#s+1]=string.char(suffix[c]) c=prefix[c] end
        first=c
        s[#s+1]=string.char(c)
        t[#t+1]=concat(s):reverse() n=n+#s
        if old and free<1<<top then
          prefix[free],suffix[free]=old,first free=free+1
          if free>=1<<width and width<top then skip() width=width+1 end
        end
        old=code
        if n>65536 then sink(concat(t)) t,n={},0 end
      end
    end
    sink(concat(t))
    return true
  end
  expandz=function(r,sink,plain,single)
    local magic=take(r,2)
    if magic=='' then if plain then return true end return nil,'unexpected end of file' end
    if magic=='\31\157' then return lzw(r,sink) end
    if magic~='\31\139' then
      if plain then sink(magic) for s in r.pull,r do sink(s) end return true end
      return nil,'not in gzip format'
    end
    local z=require('zlib')
    while true do                                                         -- one round for each member
      local head=take(r,8)
      if #head<8 then return nil,'unexpected end of file' end
      local flag=head:byte(2)
      if head:byte(1)~=8 then return nil,'unknown method '..head:byte(1)..' -- not supported' end
      if flag&4>0 then local n=take(r,2) if #n<2 then return nil,'unexpected end of file' end take(r,(string.unpack('<I2',n))) end
      for _,bit in ipairs{8,16} do if flag&bit>0 then local _,ended=r:line('\0') if not ended then return nil,'unexpected end of file' end end end
      if flag&2>0 then take(r,2) end
      local inflate,before,crc,size=z.inflate(-15),0,0,0
      local kept,room={},16<<20                                           -- what was read, to find the part in front of an error
      while true do
        if not r.chunk then r.chunk,r.pos=r:pull(),1 end
        if not r.chunk then return nil,'unexpected end of file' end
        local s=r.chunk:sub(r.pos)
        r.chunk=nil
        if kept then kept[#kept+1]=s room=room-#s if room<0 then kept=nil end end
        local ok,data,eof,from=pcall(inflate,s)
        if not ok then
          if kept then local all=N.inflate(concat(kept)) if all then sink(all:sub(size+1)) end end
          return nil,'invalid compressed data--format violated'
        end
        sink(data) crc,size=N.crc32(data,crc),size+#data
        if eof then r.chunk,r.pos=s:sub(from-before+1),1 break end
        before=from
        tick()
      end
      local tail=take(r,8)
      if #tail<8 then return nil,'unexpected end of file' end
      local want,len=string.unpack('<I4I4',tail)
      local bad=(want~=crc and '\0invalid compressed data--crc error' or '')..(len~=size&0xffffffff and '\0invalid compressed data--length error' or '')
      if bad~='' then return nil,bad:sub(2) end
      if single then return true end
      local two,zeros=nil,0
      repeat two=take(r,1) if two=='\0' then zeros=zeros+1 end until two~='\0'
      two=two..take(r,1)
      if two~='\31\139' then
        if plain then sink(('\0'):rep(zeros)..two) for s in r.pull,r do sink(s) end return true end
        if two=='' then return true end
        return nil,'decompression OK, trailing garbage ignored'
      end
    end
  end
end
local function complain(x,p,m) x.flush() for w in (m..'\0'):gmatch('(.-)%z') do x.raw('\ngzip: '..(p=='-' and 'stdin' or p)..': '..w..'\n') end end
local function shrink(s)                                                  -- .Z: codes of 9 to 16 bits, the table stays as it is when it is full
  local dict,free,width,used,acc,have,t={},257,9,0,0,0,{'\31\157\144'}
  local function bits() while have>=8 do t[#t+1]=string.char(acc&255) acc=acc>>8 have=have-8 end end
  local function put(c) acc=acc|c<<have have=have+width used=used+1 bits() end
  local cur=s:byte(1)
  if not cur then return t[1] end
  for i=2,#s do
    if i%16384==0 then tick() end
    local b=s:byte(i)
    local nxt=dict[cur<<8|b]
    if nxt then cur=nxt
    else
      put(cur)
      if free<65536 then
        dict[cur<<8|b]=free free=free+1
        if free>1<<width and width<16 then local pad=(8-used%8)%8*width while pad>0 do local k=math.min(pad,8) have=have+k pad=pad-k bits() end width=width+1 used=0 end
      end
      cur=b
    end
  end
  put(cur)
  if have>0 then t[#t+1]=string.char(acc&255) end
  return concat(t)
end
pack=function(kind,s,level)
  if kind=='.xz' then return N.xz(s,level) elseif kind=='.lzma' then return N.lzma(s,level) elseif kind=='.Z' then return shrink(s) end
  local ok,z,done=pcall(require('zlib').deflate(level or 6,31),s,'finish')
  return ok and done and z or nil
end
local function unz(x,p,quiet)                                             -- the contents of a file, compressed or not; reports what is wrong as gzip does. Second value: there was an error; quiet: no warnings
  local r<close>,e=source(x,p)
  if not r then x.raw('gzip: '..p..': '..e..'\n') return end
  local t={}
  local ok,m=expandz(r,function(s) t[#t+1]=s end,true)
  local warning=not ok and m:find('^decompression OK')
  if not ok and not (warning and quiet) then complain(x,p,m) end
  return concat(t),not ok and not warning
end
local function named(p) if p=='-' or attr(p) then return p end if attr(p..'.Z') then return p..'.Z' end return p:match('%.%w+$') and p or p..'.gz' end          -- the file meant by a name without its suffix
def('gzip gunzip','cdfhklLnNqrS:tvV#','stdout=c to-stdout=c decompress=d uncompress=d force=f keep=k list=l license=L no-name=n name=N quiet=q recursive=r suffix:=S test=t verbose=v fast best synchronous rsyncable',function(x,f,a)
  local dot,unpack_=f.S or '.gz',f.d or x.name=='gunzip' local level=f.fast and 1 or f.best and 9 or tonumber((f['#'] or '6'):sub(-1)) or 6 if level<1 then level=1 end
  local function said(m,code) x.flush() x.raw('gzip: '..m..'\n') if code==1 or x.code==0 then x.code=code or 1 end end
  local listed=0 local sum,packed=0,0
  local function one(p)
    tick()
    if p=='-' then
      if f.t then local ok,m=expandz(stdin(x),function() end) if not ok then complain(x,p,m) x.code=1 end
      elseif unpack_ then local ok,m=expandz(stdin(x),x.out,true) if not ok then complain(x,p,m) x.code=1 end
      else local z,r=require('zlib').deflate(level,31),stdin(x) while true do local s=r:pull() if not s then break end x.out((z(s))) end x.out((z('','finish'))) end return
    end
    local given=p if (unpack_ or f.l or f.t) and not attr(p) and attr(p..dot) then p=p..dot end
    local st=attr(p) if not st then said(given..((unpack_ or f.l or f.t) and not given:find('%.gz$') and dot or '')..': No such file or directory',1) return end
    if st.mode=='directory' then if f.r then for _,n in ipairs(inside(p)) do one(below(p,n)) end else said(p..' is a directory -- ignored',2) end return end
    if st.mode~='file' and not f.f then said(p..' is not a directory or a regular file - ignored',2) return end
    if f.l then
      local h=io.open(p,'rb') if h:read(2)~='\31\139' then h:close() said('\ngzip: '..p..': not in gzip format',1) return end h:seek('end',-8) local _,size=string.unpack('<I4I4',h:read(8) or ('\0'):rep(8)) h:close()
      if listed==0 and not f.q then x.out('         compressed        uncompressed  ratio uncompressed_name\n') end listed=listed+1 sum,packed=sum+size,packed+st.size
      x.out(('%19d %19d %5.1f%% %s\n'):format(st.size,size,size==0 and 0 or 100-100*(st.size-18-#p:match('[^/]*$')+#dot)/size,(p:gsub('%'..dot..'$','')))) return
    end
    local r<close>,e=open(p) if not r then said(p..': '..e,1) return end
    if f.t then local ok,m=expandz(r,function() end) if not ok then complain(x,p,m) x.code=1 elseif f.v then x.flush() x.raw(p..':\t OK\n') end return end
    local to if not f.c then
      if unpack_ then if p:sub(-#dot)==dot then to=p:sub(1,-#dot-1) elseif p:find('%.tgz$') then to=p:gsub('%.tgz$','.tar') else said(p..': unknown suffix -- ignored',2) return end
      else if p:sub(-#dot)==dot then said(p..' already has '..dot..' suffix -- unchanged',2) return end to=p..dot end
      if attr(to) and not f.f then if not asked(x,'gzip: '..to..' already exists; do you wish to overwrite (y or n)? ') then x.raw('\tnot overwritten\n') x.code=2 return end end
      if attr(to) then os.remove(to) end
    end
    local o=to and io.open(to,'wb') if to and not o then said(to..': '..why(select(2,io.open(to,'wb'))),1) return end
    local size,bad=0,nil local function sink(s) size=size+#s if o then if not o:write(s) then bad='No space left on device' end else x.out(s) end end
    local ok,m=true,nil if unpack_ then ok,m=expandz(r,sink,true) else local z=require('zlib').deflate(level,31) while true do tick() local s=r:pull() if not s then break end sink((z(s))) end sink((z('','finish'))) end
    if o and not o:close() then bad='No space left on device' end
    if not ok and not m:find('^decompression OK') then complain(x,p,m) x.code=1 if to then os.remove(to) end return end if not ok then complain(x,p,m) if x.code==0 then x.code=2 end end
    if bad then said(to..': '..bad,1) os.remove(to) return end
    if to then sys.lchown(to,st.uid,st.gid) sys.lchmod(to,perms(st)) lfs.touch(to,st.access,st.modification) if not f.k then os.remove(p) end end
    if f.v then local big,small=unpack_ and size or st.size,unpack_ and st.size or size x.flush() x.raw(('%s:\t%5.1f%%%s\n'):format(p,big==0 and 0 or 100-100*small/big,to and (f.k and ' -- created ' or ' -- replaced with ')..to or '')) end
  end
  for _,p in ipairs(a[1] and a or {'-'}) do one(p) end if listed>1 and not f.q then x.out(('%19d %19d %5.1f%% (totals)\n'):format(packed,sum,sum==0 and 0 or 100-100*packed/sum)) end
end)
def('rev','','',function(x,_,a) for _,p in ipairs(a[1] and a or {'-'}) do local r<close>,e=source(x,p) if not r then x.err('cannot open '..p..': '..e) else while true do tick() local l,nl=r:line() if l=='' and not nl then break end local t={} if utf8.len(l) then for _,c in utf8.codes(l) do insert(t,1,utf8.char(c)) end l=concat(t) else l=l:reverse() end x.out(l..(nl and '\n' or '')) if not nl then break end end end end end)
def('fold','bsw:#','bytes=b spaces=s width:=w',function(x,f,a)
  local w=count(f.w or f['#'] or '80') if not w or w==0 then die('invalid number of columns: '..qq(f.w or f['#'])) end
  for _,p in ipairs(a[1] and a or {'-'}) do local r<close>,e=source(x,p) if not r then x.err(p..': '..e) else while true do tick() local l,nl=r:line() if l=='' and not nl then break end
    while #l>w do local at=w if f.s then local b=l:sub(1,w):match('^.*[ \t]()') if b then at=b-1 end end x.out(l:sub(1,at)..'\n') l=l:sub(at+1) end x.out(l..(nl and '\n' or '')) if not nl then break end end end end
end)
def('zcat','cdfhlkLnNqrS:tvV#','force=f',function(x,f,a)
  for _,p in ipairs(a[1] and a or {'-'}) do
    tick()
    p=named(p)
    local r<close>,e=source(x,p)
    if not r then
      if e=='Is a directory' then x.err(p..' is a directory -- ignored',2) else x.raw('gzip: '..p..': '..e..'\n') x.code=1 end
    else
      local ok,m=expandz(r,x.out,f.f)
      if not ok then complain(x,p,m) x.code=m:find('^decomp') and 2 or 1 end
    end
  end
end)
def('zless zmore',nil,nil,function(x,v)
  for i=2,math.max(#v,2) do local p=v[i] or '-' if p=='-' or not p:match('^[-+]') then local s=unz(x,p) if s then x.out(s) else x.code=1 end end end
end)
def('uncompress','cfvkdqb:','',function(x,f,a)
  if not a[1] or f.c or a[1]=='-' then if f.f then insert(a,1,'-f') end return C.zcat(x.st,{'zcat',unpack(a)},x.input,x.out,x.raw) end
  for _,p in ipairs(a) do
    p=named(p)
    local to=p:match('^(.+)%.Z$') or p:match('^(.+)%.gz$')
    if not attr(p) then x.raw('gzip: '..p..': No such file or directory\n') x.code=1
    elseif not to then x.raw('gzip: '..p..': unknown suffix -- ignored\n') x.code=2
    elseif attr(to) and not f.f then x.raw('gzip: '..to..' already exists;	not overwritten\n') x.code=2
    else
      local s,bad=unz(x,p)
      if not s or bad then x.code=1 else local ok,e=save(to,s) if not ok then x.raw('gzip: '..to..': '..e..'\n') x.code=1 else if not f.k then os.remove(p) end if f.v then x.raw(p..':\t -- replaced with '..to..'\n') end end end
    end
  end
end)
def('compress','cfvb:d','',function(x,f,a)
  if f.d then return C.uncompress(x.st,{'uncompress',f.c and '-c' or f.v and '-v' or '-q',unpack(a)},x.input,x.out,x.raw) end
  if not a[1] or a[1]=='-' then x.out(shrink(text(x))) return end
  for _,p in ipairs(a) do
    local s,e=slurp(x,p)
    if not s then x.err(p..': '..e)
    elseif f.c then x.out(shrink(s))
    elseif attr(p..'.Z') and not f.f then x.err(p..'.Z already exists; not overwritten')
    else
      local z=shrink(s)
      if #z>=#s and not f.f then if f.v then x.raw(p..': file would grow; left unmodified\n') end x.code=2
      else
        local ok,m=save(p..'.Z',z)
        if not ok then x.err(p..'.Z: '..m) else os.remove(p) if f.v then x.raw(('%s: %.0f%% compression\n'):format(p,100-#z*100/#s)) end end
      end
    end
  end
end)
for name,flag in pairs{zgrep=false,zegrep='-E',zfgrep='-F'} do
  def(name,nil,nil,function(x,v)
    local args,a,pat,only,head,i={'grep',flag or nil},{},nil,nil,nil,2
    while v[i] do
      local s=v[i]
      if s=='--' then for k=i+1,#v do a[#a+1]=v[k] end break end
      if s:match('^%-.') then
        local short=s:match('^%-(%a+)$')
        if short and short:find('l') or s=='--files-with-matches' then only='l' elseif short and short:find('L') or s=='--files-without-match' then only='L' end
        if short and short:find('h') or s=='--no-filename' then head=false elseif short and short:find('H') or s=='--with-filename' then head=true end
        if s=='-e' or s=='--regexp' then i=i+1 pat=v[i] or '' elseif s:match('^%-e.') then pat=s:sub(3) elseif s:match('^%-%-regexp=') then pat=s:sub(10)
        elseif s=='-f' or s:match('^%-%-file=') then local p=s=='-f' and v[i+1] or s:sub(8) if s=='-f' then i=i+1 end pat=(slurp(x,p) or die(p..': No such file or directory',2)):gsub('\n$','')
        elseif s:match('^%-[ABCm]$') then args[#args+1]=s i=i+1 args[#args+1]=v[i]
        elseif short and short~='h' and short~='H' then args[#args+1]='-'..short:gsub('[lLhH]','') if args[#args]=='-' then args[#args]=nil end
        elseif not short then args[#args+1]=s end
      else a[#a+1]=s end
      i=i+1
    end
    if not pat then pat=remove(a,1) end
    if not pat then x.raw('/usr/bin/'..name..': missing pattern; try `'..name.." --help' for help\n") return 2 end
    args[#args+1]='-e' args[#args+1]=pat
    if not a[1] then a[1]='-' end
    if head==nil then head=#a>1 end
    x.code=1
    local bad
    for _,p in ipairs(a) do
      tick()
      p=named(p)
      local s,broken=unz(x,p,true)
      if not s or broken then bad=true end
      if s then
        local t={}
        local c=C.grep(x.st,{unpack(args)},s,function(o) t[#t+1]=o end,x.raw) or 0
        if c>1 then bad=true elseif c==0 and only~='L' or c==1 and only=='L' then x.code=0 end
        if only then if (c==0)==(only=='l') then x.out((p=='-' and '(standard input)' or p)..'\n') end
        elseif head then for _,l in ipairs((rows(concat(t)))) do x.out((p=='-' and '(standard input)' or p)..':'..l..'\n') end
        else x.out(concat(t)) end
      end
    end
    if bad then return 2 end
  end)
end
def('zcmp zdiff',nil,nil,function(x,v)
  local args,a={x.name:sub(2)},{}
  for i=2,#v do if v[i]:match('^%-.') then args[#args+1]=v[i] else a[#a+1]=v[i] end end
  if not a[1] or a[3] then x.raw('/usr/bin/'..x.name..': invalid number of operands; try `'..x.name.." --help' for help\n") return 2 end
  if not a[2] then a[2]=a[1]:match('^(.+)%.gz$') or a[1]:match('^(.+)%.Z$') or a[1]:gsub('%.tgz$','.tar') if a[2]==a[1] then x.raw('/usr/bin/'..x.name..': '..a[1]..': unknown compressed file extension\n') return 2 end end
  local one,bad=unz(x,a[1]) if not one or bad then return 2 end
  local two two,bad=unz(x,a[2]) if not two or bad then return 2 end
  local p=N.tmpname()
  local g<close> =setmetatable({},{__close=function() os.remove(p) end})
  save(p,one)
  args[#args+1]=p args[#args+1]='-'
  local function named(put) return function(s) local i=s:find(p,1,true) if i then s=s:sub(1,i-1)..'/dev/fd/5'..s:sub(i+#p) end put(s) end end
  return C[args[1]](x.st,args,two,named(x.out),named(x.raw))
end)
def('zforce',nil,nil,function(x,v)
  for i=2,#v do
    local p=v[i]
    local h<close> =attr(p,'mode')=='file' and io.open(p,'rb') or nil
    if not h then x.err(p..': No such file or directory')
    elseif h:read(2)=='\31\139' and not p:match('%.gz$') and not p:match('%.[tT][gG][zZ]$') and not p:match('[-_.]z$') then
      local ok,e=os.rename(p,p..'.gz') if ok then x.out(p..' -- replaced with '..p..'.gz\n') else x.err(p..': '..why(e)) end
    end
  end
end)
def('znew','tvfPK9','',function(x,f,a)
  for _,p in ipairs(a) do
    local to=p:gsub('%.Z$','')..'.gz'
    if not p:match('%.Z$') then x.err(p..' has no .Z suffix -- file ignored')
    elseif not attr(p) then x.err(p..': No such file or directory')
    elseif attr(to) and not f.f then x.err(to..' already exists') 
    else
      local s,bad=unz(x,p)
      local z=s and not bad and pack('.gz',s,f['9'] and 9 or 6)
      if not z then x.code=1
      elseif f.K and #z>=attr(p,'size') then if f.v then x.out(p..': kept, gz is larger\n') end
      else local ok,e=save(to,z) if ok then os.remove(p) if f.v then x.out(p..' -- replaced with '..to..'\n') end else x.err(to..': '..e) end end
    end
  end
end)
do  -- xz, lzma: liblzma of the system
  local WHAT={['7']='File format not recognized',['8']='Unsupported options',['9']='Compressed data is corrupt',['10']='Unexpected end of input'}
  local SUFFIX={{'%.xz$',''},{'%.txz$','.tar'},{'%.lzma$',''},{'%.tlz$','.tar'}}
  def('xz unxz xzcat lzma unlzma lzcat','zdtlkfcqvQe0123456789T:F:S:C:M:hHV','compress=z decompress=d uncompress=d test=t list=l keep=k force=f stdout=c to-stdout=c quiet=q verbose=v no-warn=Q extreme=e threads:=T format:=F suffix:=S check:=C memlimit:=M single-stream no-sparse robot',function(x,f,a,list)
    local mode=x.name:match('cat$') and 'd' or x.name:match('^un') and 'd' or 'z'
    local level=6
    for _,o in ipairs(list) do if o[1]:match('^[zdtl]$') then mode=o[1] elseif o[1]:match('^%d$') then level=tonumber(o[1]) end end
    local lz=f.F=='lzma' or f.F=='alone' or not f.F and x.name:find('lz')
    if f.F and not (' auto xz lzma alone '):find(' '..f.F..' ',1,true) then die(f.F..': Unknown file format type') end
    if f.e then level=level|1<<31 end
    local stdout=f.c or x.name:match('cat$')
    local suffix=f.S or lz and '.lzma' or '.xz'
    if mode=='l' and not a[1] then a[1]='-' end
    local total={0,0,0}
    for _,p in ipairs(a[1] and a or {'-'}) do
      tick()
      local named=p~='-'
      local shown=named and p or '(stdin)'
      local to
      local st=named and (f.f and attr or sattr)(p)
      local e,late
      if named and not st then e='No such file or directory'
      elseif named and st.mode=='directory' then e='Is a directory, skipping'
      elseif named and st.mode~='file' and not stdout and mode~='t' and mode~='l' then e='Is a symbolic link, skipping'
      elseif named and not stdout and mode=='z' then
        if p:match('%.xz$') or p:match('%.txz$') or p:match('%.lzma$') or p:match('%.tlz$') then e='File already has '..q(p:match('%.%a+$'))..' suffix, skipping' end
        to=p..suffix
      elseif named and not stdout and mode=='d' then
        for _,s in ipairs(SUFFIX) do local n,k=p:gsub(s[1],s[2]) if k>0 and not to then to=n end end
        if f.S and not to and p:sub(-#f.S)==f.S then to=p:sub(1,-#f.S-1) end
        if not to then late='Filename has an unknown suffix, skipping' end
      end
      if not named and mode=='l' then x.err('--list does not support reading from standard input')
      elseif e then x.err(p..': '..e,(e:find('skipping') and x.code~=1) and 2 or 1)
      else
        local s,m=slurp(x,p)
        local z,part
        if not s then x.err(p..': '..m)
        elseif mode=='z' then z,m=(lz and N.lzma or N.xz)(s,level)
        else
          z,m,part=N.unxz(s)
          if s=='' then z,m=nil,mode=='d' and '7' or '10' end
          if not z and part and mode=='d' and stdout then x.out(part) end
          if not z and stdout and f.f and m and m:match('^7') then z=s end
        end
        if s and not z then x.err(shown..': '..(WHAT[(m or ''):match('^%d+')] or m or 'failed'))
        elseif late then x.err(p..': '..late,x.code~=1 and 2 or 1)
        elseif s and mode=='l' then
          if total[1]==0 then x.out('Strms  Blocks   Compressed Uncompressed  Ratio  Check   Filename\n') end
          total[1],total[2],total[3]=total[1]+1,total[2]+#s,total[3]+#z
          local function size(n) return n<10240 and n..' B' or n<10240*1024 and ('%.1f KiB'):format(n/1024) or ('%.1f MiB'):format(n/1048576) end
          local check=({[0]='None',[1]='CRC32',[4]='CRC64',[10]='SHA-256'})[s:byte(8)&15] or '?'
          x.out(('%5d %7d %12s %12s  %5s  %-7s %s\n'):format(1,#z>0 and 1 or 0,size(#s),size(#z),#z==0 and '---' or ('%.3f'):format(#s/#z),check,shown))
        elseif s and mode~='t' then
          if not to then x.out(z)
          elseif sattr(to) and not f.f then x.err(to..': File exists')
          else
            local ok,why_=save(to,z)
            if not ok then x.err(to..': '..why_)
            else sys.lchmod(to,N.str_mode(st.permissions)) if not f.k then os.remove(p) end end
          end
        end
      end
    end
  end)
end
do  -- funzip, zipinfo
  def('funzip','P:','',function(x,f,a)
    local r<close>,e=source(x,a[1] or '-')
    if not r then die("cannot open input file: "..a[1],3) end
    local head=take(r,4)
    if head:sub(1,2)=='\31\139' then
      local more=take(r,65536)
      r.chunk,r.pos=head..more,1
      local ok,m=expandz(r,x.out,false,true)
      if not ok then x.flush() x.raw('funzip error: '..(m:find('^unexpected') and 'gzip file ended prematurely' or m:gsub('%z.*',''))..'\n') return 3 end
      return
    end
    if head~='PK\3\4' then x.raw('funzip error: input not a zip or gzip file\n') return 3 end
    local h=take(r,26)
    if #h<26 then x.raw('funzip error: input not a zip or gzip file\n') return 3 end
    local _,flag,method,_,_,crc,csize,_,n,k=string.unpack('<I2I2I2I2I2I4I4I4I2I2',h)
    take(r,n+k)
    if flag&1>0 then x.raw('funzip error: cannot decrypt entry\n') return 3 end
    if method~=0 and method~=8 then x.raw('funzip error: first entry not deflated or stored--cannot unpack\n') return 3 end
    if method==0 then
      while csize>0 do local s=take(r,math.min(csize,65536)) if s=='' then x.raw('funzip error: unexpected end of file\n') return 3 end x.out(s) csize=csize-#s end
      local more=take(r,4)
      if more=='PK\3\4' then x.flush() x.raw('funzip warning: zipfile has more than one entry--rest ignored\n') end
    else
      local z=require('zlib').inflate(-15)
      local done,before,s
      while not done do
        s=r:pull()
        if not s then x.raw('funzip error: unexpected end of file\n') return 3 end
        local ok,data,eof,from=pcall(z,s)
        if not ok then x.raw('funzip error: invalid compressed data--format violated\n') return 3 end
        x.out(data)
        if eof then done=true s=s:sub(from-(before or 0)+1) else before=from end
      end
      if s:find('^PK\3\4') or flag&8>0 and s:find('PK\3\4',1,true) then x.flush() x.raw('funzip warning: zipfile has more than one entry--rest ignored\n') end
    end
    e=crc
  end)
  local function permille(size,csize)                                     -- the saving in percent, rounded as the original does: first to 0.1, then towards zero
    local r=((size-csize)*1000+(size>=csize and size//2 or -(size//2)))/size
    r=(r<0 and math.ceil(r) or math.floor(r))+5
    return tointeger(r<0 and math.ceil(r/10) or r//10)
  end
  def('zipinfo','12smlvhMtTzx:C','',function(x,f,a)
    local p=remove(a,1)
    if not p then die('missing zip file',10) end
    local s
    for _,n in ipairs{p,p..'.zip',p..'.ZIP'} do if attr(n,'mode')=='file' then p=n s=slurp(x,n) break end end
    if not s then x.out('zipinfo:  cannot find or open '..p..', '..p..'.zip or '..p..'.ZIP.\n') return 9 end
    local at_
    for i=math.max(#s-21,1),math.max(1,#s-65557),-1 do if s:sub(i,i+3)=='PK\5\6' then at_=i break end end
    if not at_ or #s<at_+21 then x.raw('['..p..']\n  End-of-central-directory signature not found.  Either this file is not\n  a zipfile, or it constitutes one disk of a multi-part archive.  In the\n  latter case the central directory and zipfile comment will be found on\n  the last disk(s) of this archive.\nzipinfo:  cannot find zipfile directory in one of '..p..' or\n          '..p..'.zip, and cannot find '..p..'.ZIP, period.\n') return 9 end
    local _,_,_,entries,_,pos,_=string.unpack('<I2I2I2I2I4I4I2',s,at_+4)
    if pos==0xffffffff or entries==0xffff then                            -- zip64
      local loc=at_-20
      if loc>0 and s:sub(loc,loc+3)=='PK\6\7' then local e64=string.unpack('<I8',s,loc+8)+1 if s:sub(e64,e64+3)=='PK\6\6' then entries,_,pos=string.unpack('<I8I8I8',s,e64+32) end end
    end
    local want={} for i,w in ipairs(a) do want[i]=function(n) return require('posix.fnmatch').fnmatch(w,n,0)==0 end end
    local names=f['1'] or f['2']
    local list=not f.h and not f.t or f.s or f.l or f.m
    if f['1'] or a[1] then list=true end
    local top=f.h or not f.t and not names and not a[1] and (not f.h and not f.t)
    local tail=f.t or not f.h and not names and not a[1]
    if top then x.out('Archive:  '..p..'\nZip file size: '..#s..' bytes, number of entries: '..entries..'\n') end
    local HOST={[0]='fat','ami','vms','unx','cms','atr','hpf','mac','zzz','cpm','t20','ntf','qds','aco','vft','mvs','be ','nsk','ths','osx'}
    local METHOD={[0]='stor','shrk','re:1','re:2','re:3','re:4','i#:#','tokn','def#','d64#','dcli',[12]='bzp2',[14]='lzma',[93]='zstd',[95]='xz  ',[98]='ppmd',[99]='aes '}
    local i,n,un,comp=pos+1,0,0,0
    for _=1,entries do
      tick()
      if s:sub(i,i+3)~='PK\1\2' or #s<i+45 then x.raw('error:  expected central file header signature not found (file #'..n+1 ..').\n') return 3 end
      local ver,host,_,flag,method,time,date,_,csize,size,nl,xl,cl,_,int,ext=string.unpack('<I1I1I2I2I2I2I2I4I4I4I2I2I2I2I2I4',s,i+4)
      local name,extra=s:sub(i+46,i+45+nl),s:sub(i+46+nl,i+45+nl+xl)
      local k=1
      while k+3<=#extra do
        local id,len=string.unpack('<I2I2',extra,k)
        if id==1 then local o=k+4 if size==0xffffffff and o+7<=#extra then size=string.unpack('<I8',extra,o) o=o+8 end if csize==0xffffffff and o+7<=#extra then csize=string.unpack('<I8',extra,o) end end
        k=k+4+len
      end
      i=i+46+nl+xl+cl
      local yes=not want[1] for _,w in ipairs(want) do yes=yes or w(name) end
      if yes then
        n,un,comp=n+1,un+size,comp+csize-(flag&1>0 and 12 or 0)
        if list and names then x.out(name..'\n')
        elseif list then
          local mode=ext>>16
          local perm
          if host==3 or host==19 or host==0 and mode&448==(256|(ext&1==0 and 128 or 0)|(ext&16)<<2) then
            perm=({[0x4000]='d',[0x8000]='-',[0xa000]='l',[0x1000]='p',[0x2000]='c',[0x6000]='b',[0xc000]='s'})[mode&0xf000] or '?'
            for b=8,0,-1 do perm=perm..(mode>>b&1>0 and ('xwr'):sub(b%3+1,b%3+1) or '-') end
          else perm=(ext&16>0 and 'd' or '-')..'r'..(ext&1>0 and '-' or 'w')..((ext&16>0 or (' com exe btm cmd bat '):find(' '..(name:match('%.([^.]*)$') or '?'):lower()..' ',1,true)) and 'x' or '-')..(ext&32>0 and 'a' or '-')..(ext&2>0 and 'h' or '-')..(ext&4>0 and 's' or '-')..'   ' end
          local how=METHOD[method] or ('u%03d'):format(method)
          if method==8 or method==9 then how=how:gsub('#',({[0]='N','X','F','S'})[flag>>1&3]) end
          local kind=int&1>0 and 't' or 'b' if flag&1>0 then kind=kind:upper() end
          local mid=f.l and ('%8d '):format(csize) or f.m and ('%3d%% '):format(size>0 and permille(size,csize) or 0) or ''
          local when=('%02d-%s-%02d %02d:%02d'):format((date>>9)%100,({'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'})[date>>5&15] or '???',date&31,time>>11,time>>5&63)
          when=('%02d'):format(((date>>9)+80)%100)..when:sub(3)
          if f.T then when=('%04d%02d%02d.%02d%02d%02d'):format((date>>9)+1980,date>>5&15,date&31,time>>11,time>>5&63,(time&31)*2) end
          x.out(('%-10s %2d.%d %s %8d %s%s%s%s%s %s %s\n'):format(perm,ver//10,ver%10,HOST[host] or '???',size,kind,xl>0 and (flag&8>0 and 'X' or 'x') or flag&8>0 and 'l' or '-',f.m and '' or ' ',mid,how,when,name))
        end
      end
    end
    if tail then
      local r=un==0 and 0 or math.floor((un-comp)*1000/un+0.5)
      x.out(('%d file%s, %d bytes uncompressed, %d bytes compressed:  %s%d.%d%%\n'):format(n,n==1 and '' or 's',un,comp,r<0 and '-' or '',math.abs(r)//10,math.abs(r)%10))
    end
    if want[1] and n==0 then x.raw('caution: filename not matched:  '..a[1]..'\n') return 11 end
  end)
end

-- ---------- unzip 6.00, zip 3.0 (Info-ZIP): the words, the rights and the codes of the real programs ----------
do
  local fnm=function(w,n,fold) if fold then w,n=w:lower(),n:lower() end return require('posix.fnmatch').fnmatch(w,n,0)==0 end
  local function central(p)                                               -- the list at the end of the archive -> entries, or nil and whether the file is there
    local h=io.open(p,'rb') if not h then return nil end
    local size=h:seek('end') local from=math.max(0,size-65557) h:seek('set',from) local t=h:read('a') or ''
    local e for i=#t-21,1,-1 do if t:byte(i)==80 and t:sub(i,i+3)=='PK\5\6' then e=i break end end
    if not e then h:close() return nil,true end
    local n,len,pos=string.unpack('<I2I4I4',t,e+10) local note=t:sub(e+22,e+21+string.unpack('<I2',t,e+20))
    if pos==0xffffffff or n==0xffff or len==0xffffffff then local l=e-20 if l>0 and t:sub(l,l+3)=='PK\6\7' then h:seek('set',(string.unpack('<I8',t,l+8))) local r=h:read(56) or '' if r:sub(1,4)=='PK\6\6' then n,len,pos=string.unpack('<I8I8I8',r,33) end end end
    h:seek('set',pos) local c=h:read(len) or '' h:close()
    local out,i={note=note,size=size},1
    for k=1,n do
      if c:sub(i,i+3)~='PK\1\2' or #c<i+45 then return nil,true end
      local ver,host,_,flag,method,time,date,crc,csize,usize,nl,xl,cl,_,int,ext=string.unpack('<I1I1I2I2I2I2I2I4I4I4I2I2I2I2I2I4',c,i+4)
      local name,extra=c:sub(i+46,i+45+nl),c:sub(i+46+nl,i+45+nl+xl) local j=1
      while j+3<=#extra do local id,m=string.unpack('<I2I2',extra,j) if id==1 then local o=j+4 if usize==0xffffffff and o+7<=#extra then usize=string.unpack('<I8',extra,o) o=o+8 end if csize==0xffffffff and o+7<=#extra then csize=string.unpack('<I8',extra,o) end end j=j+4+m end
      i=i+46+nl+xl+cl
      out[k]={i=k,name=name,flag=flag,method=method,time=time,date=date,crc=crc,csize=csize,size=usize,mode=(host==3 or host==19) and ext>>16 or 0,host=host,folder=name:find('[/\\]$')~=nil}
    end
    return out
  end
  local function when(e) return ('%04d-%02d-%02d %02d:%02d'):format((e.date>>9)+1980,e.date>>5&15,e.date&31,e.time>>11,e.time>>5&63) end
  local function stamp(e) return os.time{year=(e.date>>9)+1980,month=math.max(1,e.date>>5&15),day=math.max(1,e.date&31),hour=e.time>>11,min=e.time>>5&63,sec=(e.time&31)*2} end
  local USAGE='Usage: unzip [-Z] [-opts[modifiers]] file[.zip] [list] [-x xlist] [-d exdir]\n'
  def('unzip',nil,nil,function(x,v)
    local f,k,dir={q=0},2,nil
    while v[k] and v[k]:sub(1,1)=='-' and v[k]~='-' do
      local s,j=v[k],2
      if s:sub(1,2)=='-Z' then return C.zipinfo(x.st,{'zipinfo',s~='-Z' and '-'..s:sub(3) or nil,unpack(v,k+1)},x.input,x.out,x.raw) end
      while j<=#s do local c=s:sub(j,j)
        if c=='d' or c=='P' then local w=s:sub(j+1) if w=='' then k=k+1 w=v[k] end if not w then x.raw('error:  must specify directory to which to extract with -d option\n') return 10 end if c=='d' then dir=w else f.P=w end break
        elseif c=='q' then f.q=f.q+1 elseif ('plftuvznoajcCLXKUVMbTDW:^sO'):find(c,1,true) then f[c]=true else x.raw(USAGE) return 10 end j=j+1
      end k=k+1
    end
    local p=v[k] if not p then x.out('UnZip 6.00 of 20 April 2009, by Info-ZIP.  XtouchPR.\n\n'..USAGE) return f.v and 0 or 0 end
    local want,leave,to={},{},nil to=want k=k+1
    while v[k] do if v[k]=='-x' then to=leave elseif v[k]=='-d' then k=k+1 dir=v[k] elseif v[k]:sub(1,2)=='-d' and #v[k]>2 and to==want then dir=v[k]:sub(3) else to[#to+1]=v[k] end k=k+1 end
    local file_ for _,n in ipairs{p,p..'.zip',p..'.ZIP'} do if attr(n,'mode')=='file' then file_=n break end end
    if not file_ then x.raw('unzip:  cannot find or open '..p..', '..p..'.zip or '..p..'.ZIP.\n') return 9 end
    local list=central(file_) local quiet=f.p or f.q>0
    if not quiet then x.out('Archive:  '..file_..'\n') end
    if not list then
      x.flush() x.raw((quiet and '['..file_..']\n' or '')..'  End-of-central-directory signature not found.  Either this file is not\n  a zipfile, or it constitutes one disk of a multi-part archive.  In the\n  latter case the central directory and zipfile comment will be found on\n  the last disk(s) of this archive.\n')
      x.raw('unzip:  cannot find zipfile directory in one of '..p..' or\n        '..p..'.zip, and cannot find '..p..'.ZIP, period.\n') return 9
    end
    if f.z then x.out(list.note..(list.note~='' and '\n' or '')) return 0 end
    if not quiet and list.note~='' then x.out(list.note..'\n') end
    local hit,chosen={},{}
    for _,e in ipairs(list) do
      local yes=not want[1] for i,w in ipairs(want) do if fnm(w,e.name,f.C) then yes=true hit[i]=true end end
      if yes then for i,w in ipairs(leave) do if fnm(w,e.name,f.C) then yes=false hit[-i]=true end end end
      if yes then chosen[#chosen+1]=e end
    end
    local code=0 local function worse(c) if c>code then code=c end end
    local function missed() for i,w in ipairs(want) do if not hit[i] then x.flush() x.raw('caution: filename not matched:  '..w..'\n') worse(11) end end for i,w in ipairs(leave) do if not hit[-i] then x.flush() x.raw('caution: excluded filename not matched:  '..w..'\n') end end end
    if f.l or f.v then
      local un,comp=0,0 local head=f.q<2
      local function cut(a,b) return a==0 and 0 or math.floor((a-b)*100/a+0.5) end
      if f.v then
        if head then x.out(' Length   Method    Size  Cmpr    Date    Time   CRC-32   Name\n--------  ------  ------- ---- ---------- ----- --------  ----\n') end
        for _,e in ipairs(chosen) do un,comp=un+e.size,comp+e.csize x.out(('%8d  %-7s%8d %3d%% %s %08x  %s\n'):format(e.size,e.method==0 and 'Stored' or e.method==8 and 'Defl:'..({[0]='N','X','F','S'})[e.flag>>1&3] or ('Unk:%03d'):format(e.method),e.csize,cut(e.size,e.csize),when(e),e.crc,e.name)) end
        if head then x.out(('--------          -------  ---                            -------\n%8d         %8d %3d%%                            %d file%s\n'):format(un,comp,cut(un,comp),#chosen,#chosen==1 and '' or 's')) end
      else
        if head then x.out('  Length      Date    Time    Name\n---------  ---------- -----   ----\n') end
        for _,e in ipairs(chosen) do un=un+e.size x.out(('%9d  %s   %s\n'):format(e.size,when(e),e.name)) end
        if head then x.out(('---------                     -------\n%9d                     %d file%s\n'):format(un,#chosen,#chosen==1 and '' or 's')) end
      end
      missed() return code
    end
    local z=zip.open(file_,zip.RDONLY,f.P) if not z then x.raw('error:  '..file_..': '..(io.open(file_,'rb') and 'bad zipfile' or 'cannot open')..'\n') return 3 end
    local locked=z:locked()
    local function shut() for _,e in ipairs(chosen) do if e.flag&1>0 and locked and not e.folder then x.flush() x.raw(('   skipping: %-22s  %s\n'):format(e.name,f.P and 'incorrect password' or 'unable to get password')) e.skip=true worse(f.P and 1 or 5) end end end
    if f.p or f.c then
      shut() for _,e in ipairs(chosen) do if not e.folder and not e.skip then
        if f.c and not f.p and not quiet then x.out((e.method==0 and ' extracting: ' or '  inflating: ')..('%-22s  \n'):format(e.name)) end
        local ok,why=z:each(e.i,function(s) x.out(s) end) if f.c and not f.p then x.out('\n') end if not ok then x.flush() x.raw(('%-22s bad CRC\n'):format(e.name)) worse(2) end end end
      z:close() missed() return code
    end
    if f.t then
      shut() local bad=0
      for _,e in ipairs(chosen) do if not e.skip then
        if not quiet then x.out(('    testing: %-22s  '):format(e.name)) end
        local crc=0 local ok=e.folder or z:each(e.i,function(s) crc=N.crc32(s,crc) end)
        if ok then if not quiet then x.out(' OK\n') end else bad=bad+1 worse(2) x.out(quiet and ('%-22s  bad CRC %08x  (should be %08x)\n'):format(e.name,crc,e.crc) or (' bad CRC %08x  (should be %08x)\n'):format(crc,e.crc)) end end end
      if bad>0 then x.out('At least one error was detected in '..file_..'.\n') elseif f.q<2 then x.out(#chosen==#list and 'No errors detected in compressed data of '..file_..'.\n' or ('No errors detected in %s for the %d file%s tested.\n'):format(file_,#chosen,#chosen==1 and '' or 's')) end
      z:close() missed() return code
    end
    if dir and dir~='' then dir=dir:gsub('(.)/+$','%1') if attr(dir,'mode')~='directory' and not lfs.mkdir(dir) then x.flush() x.raw('checkdir:  cannot create extraction directory: '..dir..'\n           '..(attr(dir,'mode') and 'File exists' or 'No such file or directory')..'\n') z:close() return 2 end end
    local base=dir and dir~='' and dir..'/' or ''
    local links,folders,all,none,slashes={},{},f.o,f.n,false
    local function parents(path) local at=#base+1 while true do local i=path:find('/',at,true) if not i then return end local d=path:sub(1,i-1) if d~='' and not attr(d,'mode') then lfs.mkdir(d) sys.lchmod(d,493) end at=i+1 end end
    local function answer() local l,more=stdin(x):line() if l~='' or more then return l end end
    for _,e in ipairs(chosen) do
      tick()
      local name=e.name
      if name:find('\\',1,true) and not name:find('/',1,true) then if not slashes then slashes=true x.flush() x.raw('warning:  '..file_..' appears to use backslashes as path separators\n') worse(1) end name=name:gsub('\\','/') end
      if name:sub(1,1)=='/' then x.flush() x.raw('warning:  stripped absolute path spec from '..e.name..'\n') worse(1) name=name:gsub('^/+','') end
      local parts,up={},false for w in name:gmatch('[^/]+') do if w=='..' then up=true elseif w~='.' then parts[#parts+1]=w end end
      if up then x.flush() x.raw('warning:  skipped "../" path component(s) in '..e.name..'\n') worse(1) end
      name=concat(parts,'/') if f.j then name=parts[#parts] or '' end if f.L then name=name:lower() end
      local path=base..name
      if name=='' then
      elseif e.folder then
        if not f.j then
          if attr(path,'mode')~='directory' and not f.f then parents(path) if lfs.mkdir(path) then sys.lchmod(path,493) if not quiet then x.out('   creating: '..path..'/\n') end end end
          folders[#folders+1]={path,e}
        end
      elseif e.flag&1>0 and locked then x.flush() x.raw(('   skipping: %-22s  %s\n'):format(e.name,f.P and 'incorrect password' or 'unable to get password')) worse(f.P and 1 or 5)
      else
        local old,go=(lfs.symlinkattributes(path) or {}),true
        if old.mode then
          if f.u or f.f then go=stamp(e)>(old.modification or 0) end
          if go and not all then
            if none then go=false else
              while true do
                x.flush() x.raw('replace '..path..'? [y]es, [n]o, [A]ll, [N]one, [r]ename: ') local a=answer()
                if not a then x.raw(' NULL\n(EOF or read error, treating as "[N]one" ...)\n') none=true go=false worse(1) break end
                local c=a:sub(1,1) if c=='y' or c=='Y' then break elseif c=='n' then go=false break elseif c=='A' then all=true break elseif c=='N' then none=true go=false break elseif c=='r' or c=='R' then x.raw('new name: ') local w=answer() if w and w~='' then path=base..w old={} break end
                else x.raw('error:  invalid response ['..a..']\n') end
              end
            end
          end
        elseif f.f then go=false end
        if go then
          parents(path) local link=e.mode&0xF000==0xA000 local word=(e.method==0 and link and '    linking: ' or e.method==0 and ' extracting: ' or '  inflating: ')..('%-22s '):format(path)
          if old.mode=='directory' then x.flush() x.raw('error:  cannot delete old '..path..'\n        Is a directory\n') worse(50)
          else
            if old.mode then os.remove(path) end
            if link then
              local t={} local ok=z:each(e.i,function(s) t[#t+1]=s end) local target=concat(t) if not quiet then x.out(word..' -> '..target..' \n') end if not ok then worse(2) end links[#links+1]={path,target}
            else
              local h,why=io.open(path,'wb')
              if not h then x.flush() x.raw('error:  cannot create '..path..'\n        '..tostring(why):gsub('^.*: ','')..'\n') worse(50)
              else
                local crc,full=0,false local ok=z:each(e.i,function(s) if not h:write(s) then full=true return false end crc=N.crc32(s,crc) end) if not h:close() then full=true end
                if not quiet then x.out(word) end
                if full then x.flush() x.raw('\n'..path..':  write error (disk full?).  Continue? (y/n/^C) \nwarning:  '..path..' is probably truncated\n') z:close() return 50 end
                if ok then if not quiet then x.out(' \n') end else worse(2) x.out((quiet and path or '')..('  bad CRC %08x  (should be %08x)\n'):format(crc,e.crc)) end
                sys.lchmod(path,e.mode~=0 and e.mode&511 or 420) local t=stamp(e) lfs.touch(path,t,t)
              end
            end
          end
        end
      end
    end
    z:close()
    if links[1] then if not quiet then x.out('finishing deferred symbolic links:\n') end for _,l in ipairs(links) do if not quiet then x.out(('  %-22s -> %s\n'):format(l[1],l[2])) end lfs.link(l[2],l[1],true) end end
    for i=#folders,1,-1 do local p,e=folders[i][1],folders[i][2] if e.mode~=0 then sys.lchmod(p,e.mode&511) end local t=stamp(e) lfs.touch(p,t,t) end
    missed() return code
  end)
  -- An archive that exists is kept: files of the same name are replaced, the others stay (what comes from it is unpacked and packed again).
  def('zip',nil,nil,function(x,v)
    local f,files,out,inc,k={},{},{},{},2
    local takes=nil
    while v[k] do local s=v[k]
      if s=='-x' or s=='-i' then takes=s=='-x' and out or inc
      elseif s:match('^%-[xi].') then local t=s:sub(2,2)=='x' and out or inc t[#t+1]=s:sub(3) takes=t
      elseif s=='@' and takes then takes=nil
      elseif s=='-P' or s=='-b' or s=='-t' or s=='-n' or s=='-tt' or s=='-s' or s=='-O' or s=='--out' then k=k+1 f[s:gsub('^%-+','')]=v[k] or ''
      elseif s=='--password' then k=k+1 f.P=v[k] elseif s=='--symlinks' then f.y=true elseif s=='--recurse-paths' then f.r=true elseif s=='--junk-paths' then f.j=true elseif s=='--quiet' then f.q=true
      elseif s=='-FS' then f.FS=true elseif s=='-sf' then f.sf=true
      elseif s:sub(1,1)=='-' and #s>1 then takes=nil for c in s:sub(2):gmatch('.') do f[c]=true end if s:find('P') and #s>2 then k=k+1 f.P=v[k] end
      elseif takes then takes[#takes+1]=s else files[#files+1]=s end
      k=k+1
    end
    local dest=remove(files,1)
    local function failed(code,m) x.flush() x.raw('\nzip error: '..m..'\n') return code end
    if not dest then x.out('Copyright (c) 1990-2008 Info-ZIP - Type \'zip "-L"\' for software license.\nZip 3.0 (July 5th 2008). Usage:\nzip [-options] [-b path] [-t mmddyyyy] [-n suffixes] [zipfile list] [-xi list]\n') return 0 end
    if not dest:match('[^/]%.[^/]*$') then dest=dest..'.zip' end
    if f['@'] then for l in text(x):gmatch('[^\n]+') do files[#files+1]=l end end
    local old=attr(dest,'mode')=='file' and central(dest)
    if attr(dest,'mode')=='file' and not old and attr(dest,'size')>0 then return failed(3,"Zip file structure invalid ("..dest..")") end
    local have,entries={},{}
    for _,e in ipairs(old or {}) do have[e.name]=e entries[#entries+1]={name=e.name,old=e} end
    local function match(list,n) for _,w in ipairs(list) do if fnm(w,n) then return true end end end
    local function plain(p) p=p:gsub('^/+','') local t={} for w in p:gmatch('[^/]+') do if w=='..' and not t[1] then elseif w~='.' then t[#t+1]=w end end return concat(t,'/') end
    local work=N.tmpname()..'.d' local at_={} for i,e in ipairs(entries) do at_[e.name]=i end
    if f.d then                                                          -- delete entries
      local n=0 for i=#entries,1,-1 do if match(files,entries[i].name) then n=n+1 if not f.q then out[#out+1]=entries[i].name end remove(entries,i) end end
      if n==0 then for _,w in ipairs(files) do x.raw('\tzip warning: name not matched: '..w..'\n') end return failed(12,'Nothing to do! ('..dest..')') end
      for i=#out,1,-1 do x.out('deleting: '..out[i]..'\n') end
    else
      local added=0
      local function put(path,name,folder)
        if name=='' or out[1] and match(out,name) or inc[1] and not match(inc,name) then return end
        if path==dest then return end
        local e=have[name] if e and (f.u or f.f) and stamp(e)>=(attr(path,'modification') or 0)-1 or f.f and not e then return end
        added=added+1 local at=at_[name] local new={name=name,path=path,folder=folder,new=true,update=e~=nil}
        if at then entries[at]=new else entries[#entries+1]=new at_[name]=#entries end
      end
      local function add(p,name)
        tick() local mode=attr(p,'mode')
        if mode=='directory' then
          if not f.j then name=name:gsub('/+$','') if name~='' and not f.D then put(p,name..'/',true) end end
          if f.r then local l={} for n in lfs.dir(p) do if n~='.' and n~='..' then l[#l+1]=n end end table.sort(l) for _,n in ipairs(l) do local q=(p:gsub('/+$',''))..'/'..n add(p=='.' and n or q,f.j and n or name=='' and n or name..'/'..n) end end
        elseif mode=='file' then put(p,f.j and p:match('[^/]*$') or name) end
      end
      for _,p in ipairs(files) do
        if not attr(p,'mode') then x.flush() x.raw('\tzip warning: name not matched: '..p..'\n') else add(p,plain(p)) end
      end
      if not files[1] and not f['@'] then if not old then return failed(12,'Nothing to do! ('..dest..')') end return 0 end
      if added==0 then if f.u or f.f then return 0 end return failed(12,'Nothing to do! ('..(f.r and 'try: zip -r '..dest..' . -i '..concat(files,' ') or dest)..')') end
    end
    if f.d and not entries[1] then os.remove(dest) x.out('\tzip warning: zip file empty\n') return 0 end
    local old_z=old and zip.open(dest,zip.RDONLY,f.P) local list={}
    for i,e in ipairs(entries) do
      if e.new then list[#list+1]=e.folder and {false,e.name,e.path} or {e.path,e.name}
      else
        local t=work..'/'..i file.mkdir_p(work)
        if e.old.folder then lfs.mkdir(t) else local h=io.open(t,'wb') local ok=h and old_z:each(e.old.i,function(s) h:write(s) end) if h then h:close() end if not ok then old_z:close() file.remove(work) return failed(3,'cannot read '..e.name..' in '..dest) end end
        if e.old.mode~=0 then sys.lchmod(t,e.old.mode&511) end local w=stamp(e.old) lfs.touch(t,w,w) list[#list+1]=e.old.folder and {false,e.name,t} or {t,e.name}
      end
    end
    if old_z then old_z:close() end
    local ok,why=file.zip(dest,list,f.P) if attr(work,'mode') then file.remove(work) end
    if not ok then return failed(15,'Could not create output file ('..dest..'): '..tostring(why)) end
    sys.lchmod(dest,420)
    if not f.q and not f.d then
      local now={} for _,e in ipairs(central(dest) or {}) do now[e.name]=e end
      for _,e in ipairs(entries) do if e.new then local c=now[e.name] or {size=0,csize=0} local less=c.size>c.csize and (1+200*(c.size-c.csize)//c.size)//2 or 0
        x.out((e.update and 'updating: ' or '  adding: ')..e.name..(less>0 and (' (deflated %d%%)\n'):format(less) or ' (stored 0%)\n')) end end
    end
    if f.m then for i=#entries,1,-1 do local e=entries[i] if e.new then if e.folder then lfs.rmdir(e.path) else os.remove(e.path) end end end end
    return 0
  end)
end

-- ---------- tar 1.34: any size, gzip and xz, long names, links, rights, owners ----------
do
  local ZERO512=('\0'):rep(512)
  local function field(n,w) if n<0 or n>=8^(w-1) then local t={} for i=w,2,-1 do t[i]=string.char(n&255) n=n>>8 end t[1]='\128' return concat(t) end return ('%0'..(w-1)..'o\0'):format(n) end
  local function header(name,e,kind,size,link)
    local h=name:sub(1,100)..('\0'):rep(100-#name)..field(e.perm or 0,8)..field(e.uid or 0,8)..field(e.gid or 0,8)..field(size,12)..field(e.modification or 0,12)..'        '..kind..(link or ''):sub(1,100)..('\0'):rep(100-#(link or ''))
      ..'ustar  \0'..(e.uname or ''):sub(1,31)..('\0'):rep(32-math.min(31,#(e.uname or '')))..(e.gname or ''):sub(1,31)..('\0'):rep(32-math.min(31,#(e.gname or ''))) h=h..('\0'):rep(512-#h)
    local sum=0 for i=1,512,64 do for _,b in ipairs{h:byte(i,i+63)} do sum=sum+b end end return h:sub(1,148)..('%06o\0 '):format(sum)..h:sub(157)
  end
  local function number(s) local b=s:byte(1) if b and b>=128 then local n=b&127 if b==255 then n=-1 end for i=2,#s do n=n<<8|s:byte(i) end return n end return tonumber(s:match('[0-7]+') or '0',8) end
  local LONG='create=c extract=x get=x list=t append=r update=u file:=f gzip=z gunzip=z ungzip=z bzip2=j xz=J auto-compress=a verbose=v directory:=C dereference=h preserve-permissions=p same-permissions=p keep-old-files=k skip-old-files strip-components: exclude: files-from:=T exclude-from:=X to-stdout=O touch=m absolute-names=P same-owner no-same-owner no-same-permissions numeric-owner overwrite remove-files wildcards no-wildcards no-recursion one-file-system owner: group: mode: format: posix totals warning: sort: ignore-failed-read hard-dereference recursive-unlink unlink-first=U anchored no-anchored numeric-ids checkpoint: null'
  def('tar',nil,nil,function(x,v)
    if v[2] and v[2]:sub(1,1)~='-' then                                  -- "tar czf file": the letters take their values from the next words, in their order
      local w,k={'tar'},3 for c in v[2]:gmatch('.') do w[#w+1]='-'..c if ('fCTXbHKLNVgIF'):find(c,1,true) then w[#w+1]=v[k] k=k+1 end end for i=k,#v do w[#w+1]=v[i] end v=w
    end
    local exclude,names,dir={},{},nil local rest={'tar'}
    x.hint="Try 'tar --help' or 'tar --usage' for more information."
    local f,_,list=getopt(x,v,'cxtrudAf:zjJavC:hpkT:X:OmPUSWGBiwnsRb:H:K:L:N:V:g:I:F:o',LONG)
    -- operands and -C in the order they were given
    do local k=2 while v[k] do local w=v[k]
      if w=='--' then for i=k+1,#v do names[#names+1]={v[i],dir} end break
      elseif w:match('^%-%-') then local n=w:match('^%-%-([^=]+)') local val=w:match('=(.*)$') local known=(' '..LONG..' '):match(' '..n:gsub('%-','%%-')..'(:?)') if known==':' and not val then k=k+1 val=v[k] end if n=='directory' then dir=val elseif n=='exclude' then exclude[#exclude+1]=val end
      elseif w:match('^%-.') then local j=2 while j<=#w do local c=w:sub(j,j) if ('fCTXbHKLNVgIF'):find(c,1,true) then local val=w:sub(j+1) if val=='' then k=k+1 val=v[k] end if c=='C' then dir=val end break end j=j+1 end
      else names[#names+1]={w,dir} end k=k+1 end end
    local last=dir
    local function finish() if x.failed then x.flush() x.raw('tar: Exiting with failure status due to previous errors\n') return 2 end return 0 end
    local function wrong(m) x.flush() x.raw('tar: '..m..'\n') x.failed=true end
    local function fatal(m) x.flush() x.raw('tar: '..m..'\ntar: Error is not recoverable: exiting now\n') return 2 end
    local modes_=(f.c and 1 or 0)+(f.x and 1 or 0)+(f.t and 1 or 0)+(f.r and 1 or 0)+(f.u and 1 or 0)
    if modes_~=1 then x.raw(modes_==0 and "tar: You must specify one of the '-Acdtrux', '--delete' or '--test-label' options\n"..x.hint..'\n' or "tar: You may not specify more than one '-Acdtrux', '--delete' or  '--test-label' option\n"..x.hint..'\n') return 2 end
    for _,o in ipairs{f.X} do for l in (slurp(x,o) or ''):gmatch('[^\n]+') do exclude[#exclude+1]=l end end
    if f.T then for l in ((slurp(x,f.T) or '')):gmatch(f.null and '[^%z]+' or '[^\n]+') do names[#names+1]={l,last} end end
    local fn=require('posix.fnmatch').fnmatch
    local function excluded(n) n=n:gsub('/+$','') for _,w in ipairs(exclude) do w=w:gsub('/+$','') if fn(w,n,0)==0 then return true end if not f.anchored then for i in n:gmatch('/()') do if fn(w,n:sub(i),0)==0 then return true end end end end end
    local archive=f.f or '-'
    if f.c or f.r or f.u then
      if not names[1] then if f.T then else x.raw('tar: Cowardly refusing to create an empty archive\n'..x.hint..'\n') return 2 end end
      local how=f.z and 'z' or f.J and 'J' or f.j and 'j' or f.a and (archive:match('%.t?gz$') and 'z' or archive:match('%.t?xz$') and 'J' or archive:match('%.tbz2?$') or archive:match('%.bz2$') and 'j') or nil
      if how=='j' then x.raw('tar (child): bzip2: Cannot exec: No such file or directory\ntar (child): Error is not recoverable: exiting now\n') return 2 end
      local file_,e,at=nil,nil,0
      if archive~='-' then
        if f.r or f.u then
          file_=io.open(archive,'r+b') if file_ then while true do local h=file_:read(512) if not h or #h<512 or h==ZERO512 then break end if h:sub(1,2)=='\31\139' then file_:close() return fatal('Cannot update compressed archives') end at=at+512+(number(h:sub(125,136))+511)//512*512 file_:seek('set',at) end file_:seek('set',at) else file_,e=io.open(archive,'wb') end
        else file_,e=io.open(archive,'wb') end
        if not file_ then return fatal(archive..': Cannot open: '..why(e)) end
      end
      local full,held,total=nil,{},at
      local function raw(s) if s=='' then return end if file_ then local ok,m=file_:write(s) if not ok then full=full or why(m) end else x.out(s) end end
      local z=how=='z' and require('zlib').deflate(6,31) local put=z and function(s) total=total+#s raw((z(s))) end or how=='J' and function(s) total=total+#s held[#held+1]=s end or function(s) total=total+#s raw(s) end
      local stripped,seen,own=false,{},archive~='-' and attr(archive) or {}
      local function long(n,kind) put(header('././@LongLink',{},kind,#n+1)) put(n..'\0'..('\0'):rep(-(#n+1)%512)) end
      local function add(p,name)
        tick() if excluded(name) then return end
        local st=(f.h and attr or sattr)(p)
        if not st then wrong(name..': Cannot stat: '..why(select(2,sattr(p)) or 'No such file or directory')) return end
        if own.ino and st.ino==own.ino and st.dev==own.dev then x.flush() x.raw('tar: '..name..': file is the archive; not dumped\n') return end
        local shown=name if not f.P then local s2=name:gsub('^/+','') if s2~=name then if not stripped then stripped=true x.flush() x.raw("tar: Removing leading `/' from member names\n") end name=s2 end end
        if name=='' then name='./' end
        st.perm=perms(st) st.uname,st.gname=user(st.uid),team(st.gid) if st.uname==tostring(st.uid) then st.uname='' end if st.gname==tostring(st.gid) then st.gname='' end
        if f.owner then st.uid=userid(f.owner:match('^[^:]*')) or 0 st.uname=f.owner:match('^[^:]*') end if f.group then st.gid=group(f.group:match('^[^:]*')) or 0 st.gname=f.group:match('^[^:]*') end if f.mode then st.perm=modes(f.mode,st.perm,masked()) or st.perm end
        local kind,link,h='0',nil,nil
        if st.mode=='directory' then kind='5' if name:sub(-1)~='/' then name=name..'/' end
        elseif st.mode=='link' then kind,link='2',st.target elseif st.mode=='named pipe' then kind='6' elseif st.mode=='socket' then x.flush() x.raw('tar: '..shown..': socket ignored\n') return
        elseif st.nlink>1 and seen[st.dev..':'..st.ino] then kind,link='1',seen[st.dev..':'..st.ino]
        else h=io.open(p,'rb') if not h then wrong(shown..': Cannot open: '..why(select(2,io.open(p,'rb')))) return end if st.nlink>1 then seen[st.dev..':'..st.ino]=name end end
        if f.v then local s2=(st.mode=='directory' and shown:sub(-1)~='/') and shown..'/' or shown if archive=='-' then x.flush() x.raw(s2..'\n') else x.out(s2..'\n') end end
        if link and #link>100 then long(link,'K') end if #name>100 then long(name,'L') end
        local size=h and st.size or 0 put(header(name,st,kind,size,link))
        if h then
          local left=size while left>0 do tick() local d=h:read(math.min(left,262144)) if not d then x.flush() wrong(('%s: File shrank by %d bytes; padding with zeros'):format(shown,left)) while left>0 do local n=math.min(left,262144) put(('\0'):rep(n)) left=left-n end break end put(d) left=left-#d end
          h:close() put(('\0'):rep(-size%512))
        end
        if st.mode=='directory' and not f['no-recursion'] then local ok,l=pcall(inside,p) if not ok then wrong(shown..': Cannot open: '..why(l)) else for _,n in ipairs(l) do add(below(p,n),below(shown,n)) end end end
        if f['remove-files'] and not x.failed then if st.mode=='directory' then lfs.rmdir(p) else os.remove(p) end end
      end
      for _,n in ipairs(names) do local p=n[1] add(n[2] and p:sub(1,1)~='/' and below(n[2],p) or p,p) end
      put(ZERO512..ZERO512) put(('\0'):rep(-(total)%10240))
      if z then raw((z('','finish'))) elseif how=='J' then raw(N.xz(concat(held))) end
      if file_ and not file_:close() or full then return fatal(archive..': Cannot write: '..(full or 'No space left on device')) end
      return finish()
    end
    -- reading
    local r,e if archive=='-' then r=stdin(x) else r,e=open(archive) end if not r then return fatal(archive..': Cannot open: '..tostring(e)) end
    local head=take(r,6) r=setmetatable({chunk=head,pos=1,under=r,pull=function(self) if self.chunk then local c=self.chunk:sub(self.pos) self.chunk=nil if c~='' then return c end end return self.under:pull() end},{__index=Reader})
    if head:sub(1,2)=='\31\139' then
      local inner,z,ended=r,require('zlib').inflate(31),false
      r=setmetatable({pull=function(self) if self.chunk then local c=self.chunk:sub(self.pos) self.chunk=nil if c~='' then return c end end
        while not ended do local c=inner:pull() if not c then self.short=true return end local ok,d,eof,used=pcall(z,c) if not ok then self.short=true ended=true return end if eof then local over=#c-(used-(self.used or 0)) self.used=0 if over>1 and c:sub(-over,-over+1)=='\31\139' then inner.chunk,inner.pos=c:sub(-over),1 z=require('zlib').inflate(31) else ended=true end else self.used=used end if d~='' then return d end end end},{__index=Reader})
    elseif head=='\xFD7zXZ\0' then local ok,d=pcall(N.unxz,r:all()) if not ok or not d then return fatal('Child returned status 1') end r=setmetatable({chunk=d,pos=1},{__index=Reader})
    elseif head:sub(1,3)=='BZh' then x.raw('tar (child): bzip2: Cannot exec: No such file or directory\ntar (child): Error is not recoverable: exiting now\n') return 2 end
    local want,found={},{} for i,n in ipairs(names) do want[i]=n[1]:gsub('(.)/+$','%1') end
    local function chosen(n) if not want[1] then return true end n=n:gsub('(.)/+$','%1') local yes=false for i,w in ipairs(want) do if n==w or n:sub(1,#w+1)==w..'/' or f.wildcards and fn(w,n,0)==0 then found[i]=true yes=true end end return yes end
    local base=last and last~='' and last..'/' or '' if f.x and last and attr(last,'mode')~='directory' then return fatal(last..': Cannot open: No such file or directory') end
    local strip=count(f['strip-components'] or '0') or 0 local root=N.shell_uid()==0 local exact=f.p or root and not f['no-same-permissions'] local owners=(f['same-owner'] or root) and not f['no-same-owner'] and not f.o local mask=exact and 0 or masked()
    local wide,first,cut,lname,llink,pax,late,links=19,true,false,nil,nil,{}, {},{}
    local function skip(n) while n>0 do local d=take(r,math.min(n,262144)) if d=='' then r.short=true return end n=n-#d end end
    while true do
      tick() local h=take(r,512)
      if #h<512 then if #h>0 or first then x.flush() if first and not r.short then x.raw('tar: This does not look like a tar archive\n') x.failed=true else return fatal('Unexpected EOF in archive') end elseif r.short then x.raw('\ngzip: stdin: unexpected end of file\n') return fatal('Child returned status 1') end break end
      if h==ZERO512 then break end
      local sum=0 for i=1,512,64 do for _,b in ipairs{h:byte(i,i+63)} do sum=sum+b end end for i=149,156 do sum=sum-h:byte(i)+32 end
      if number(h:sub(149,156))~=sum then x.flush() if first then x.raw('tar: This does not look like a tar archive\n') x.raw('tar: Skipping to next header\n') x.failed=true break end return fatal('Skipping to next header') end
      first=false
      local kind,size=h:sub(157,157),number(h:sub(125,136)) local name,link=h:sub(1,100):match('^[^%z]*'),h:sub(158,257):match('^[^%z]*')
      if kind=='L' or kind=='K' then local d=take(r,size) skip(-size%512) if kind=='L' then lname=d:match('^[^%z]*') else llink=d:match('^[^%z]*') end
      elseif kind=='x' or kind=='g' then local d=take(r,size) skip(-size%512) local i=1 local t=kind=='x' and {} or pax while i<=#d do local n=tointeger(d:match('^(%d+) ',i)) if not n or n<4 then break end local k,val=d:sub(i,i+n-2):match('^%d+ ([^=]*)=(.*)$') if k then t[k]=val end i=i+n end if kind=='x' then t=setmetatable(t,{__index=pax}) x.pax=t end
      else
        local pf=h:sub(346,500):match('^[^%z]*') if pf~='' and h:sub(258,263)=='ustar\0' then name=pf..'/'..name end local t=x.pax or pax
        name,link=t.path or lname or name,t.linkpath or llink or link size=tointeger(tonumber(t.size or '')) or size lname,llink,x.pax=nil,nil,nil
        if name:sub(-1)=='/' and (kind=='0' or kind=='\0') then kind='5' end
        local perm,uid,gid,when=number(h:sub(101,108))&4095,number(h:sub(109,116)),number(h:sub(117,124)),math.floor(tonumber(t.mtime or '') or number(h:sub(137,148))) local un,gn=h:sub(266,297):match('^[^%z]*'),h:sub(298,329):match('^[^%z]*') un,gn=t.uname or un,t.gname or gn
        local data=(kind=='0' or kind=='\0' or kind=='7') and size or 0 if kind=='1' or kind=='2' or kind=='5' then data=kind=='5' and 0 or data end
        local take_it=chosen(name) and not excluded(name)
        if take_it and (f.t or f.v) then
          local line=name
          if f.t and f.v then
            local u,g=(un~='' and not f['numeric-owner']) and un or tostring(uid),(gn~='' and not f['numeric-owner']) and gn or tostring(gid) local sz=tostring(size) local w=#u+1+#g+1+#sz if w>wide then wide=w end
            line=(({['2']='l',['5']='d',['1']='h',['6']='p',['3']='c',['4']='b'})[kind] or '-')..spell(perm&511)..' '..u..'/'..g..' '..(' '):rep(wide-w)..sz..' '..os.date('%Y-%m-%d %H:%M',when)..' '..name..(kind=='2' and ' -> '..link or kind=='1' and ' link to '..link or '')
          end
          if f.O then x.flush() x.raw(line..'\n') else x.out(line..'\n') end
        end
        local left=data
        if take_it and f.x then
          local n=name
          if strip>0 then local parts={} for c in n:gmatch('[^/]+') do parts[#parts+1]=c end n=concat(parts,'/',strip+1) end
          if n:sub(1,1)=='/' and not f.P then n=n:gsub('^/+','') if not cut then cut=true x.flush() x.raw("tar: Removing leading `/' from member names\n") end end
          local up=false for c in n:gmatch('[^/]+') do if c=='..' then up=true end end
          if n=='' then elseif up and not f.P then wrong(name..": Member name contains '..'")
          elseif f.O then if data>0 then while left>0 do local d=take(r,math.min(left,262144)) if d=='' then break end x.out(d) left=left-#d end end
          else
            local p=(n:sub(1,1)=='/' and '' or base)..n:gsub('(.)/+$','%1') local st=sattr(p)
            do local at=#base+1 while true do local i=p:find('/',at,true) if not i then break end local d=p:sub(1,i-1) if d~='' and not attr(d,'mode') then lfs.mkdir(d) end at=i+1 end end
            local function bad(e2) wrong(name..': Cannot open: '..why(e2)) end
            if kind=='5' then
              if not (st and st.mode=='directory') and not (st and attr(p,'mode')=='directory') then if st then os.remove(p) end local ok,m=lfs.mkdir(p) if not ok then wrong(name..': Cannot mkdir: '..why(m)) end end
              late[#late+1]={p,perm&~mask,when,uid,gid}
            elseif st and f.k then if not f['skip-old-files'] then wrong(name..': Cannot open: File exists') end
            elseif st and f['skip-old-files'] then
            elseif st and st.mode=='directory' then wrong(name..': Cannot open: Is a directory')
            else
              if st and not f.overwrite then os.remove(p) end
              if kind=='2' then if link:sub(1,1)=='/' or (link..'/'):find('../',1,true) then links[#links+1]={link,p,uid,gid,name} else local ok,m=lfs.link(link,p,true) if not ok then wrong(name..': Cannot create symlink to '..q(link)..': '..why(m)) elseif owners then sys.lchown(p,uid,gid) end end
              elseif kind=='1' then local to=base..(strip>0 and concat((function() local a2={} for c in link:gmatch('[^/]+') do a2[#a2+1]=c end return a2 end)(),'/',strip+1) or link:gsub('^/+','')) local ok,m=unistd.link(to,p) if not ok then wrong(name..': Cannot hard link to '..q(link)..': '..why(m)) end
              elseif kind=='6' then require('posix.sys.stat').mkfifo(p,perm&~mask)
              elseif kind=='0' or kind=='\0' or kind=='7' then
                local o,m=io.open(p,'wb')
                if not o then bad(m) else
                  local ok=true while left>0 do tick() local d=take(r,math.min(left,262144)) if d=='' then break end left=left-#d ok,m=o:write(d) if not ok then break end end if not o:close() then ok=false end
                  if not ok then wrong(name..': Cannot write: '..why(m or 'No space left on device')) end
                  if owners then sys.lchown(p,userid(un~='' and un or '-') or uid,un~='' and group(gn) or gid) end sys.lchmod(p,perm&~mask) if not f.m then lfs.touch(p,when,when) end
                end
              end
            end
          end
        end
        if left>0 then skip(left) end skip(-data%512)
        if r.short then x.flush() if head:sub(1,2)=='\31\139' then x.raw('\ngzip: stdin: unexpected end of file\n') end return fatal('Unexpected EOF in archive') end
      end
    end
    for _,l in ipairs(links) do local ok,m=lfs.link(l[1],l[2],true) if not ok then wrong(l[5]..': Cannot create symlink to '..q(l[1])..': '..why(m)) elseif owners then sys.lchown(l[2],l[3],l[4]) end end
    for i=#late,1,-1 do local d=late[i] if owners then sys.lchown(d[1],d[4],d[5]) end sys.lchmod(d[1],d[2]) if not f.m then lfs.touch(d[1],d[3],d[3]) end end
    for i,n in ipairs(names) do if not found[i] and want[1] then wrong(n[1]..': Not found in archive') end end
    return finish()
  end)
end

-- ---------- openssl: digests, enc, base64, rand ----------
do
  local MD={md5='MD5',sha1='SHA1',sha224='SHA2-224',sha256='SHA2-256',sha384='SHA2-384',sha512='SHA2-512'}
  local ALIAS={['sha2-224']='sha224',['sha2-256']='sha256',['sha2-384']='sha384',['sha2-512']='sha512',['sha-1']='sha1',['sha-256']='sha256',['sha-512']='sha512',ssl3md5='md5',['ssl3-sha1']='sha1'}
  local function md_of(s) s=s:lower() s=ALIAS[s] or s return MD[s] and s end
  local function cipher_of(s)
    s=s:lower()
    local bits,mode=s:match('^aes%-?(%d+)%-?(%a*)$')
    if bits~='128' and bits~='192' and bits~='256' then return end
    if mode=='' then mode='cbc' end
    if (' cbc ecb ctr cfb ofb '):find(' '..mode..' ',1,true) then return 'aes-'..bits..'-'..mode,tonumber(bits)//8,mode end
  end
  local function derive(md,pw,salt,len,iter)                              -- PBKDF2 with iter, EVP_BytesToKey without
    local key,last,block='','',1
    local h=O().digest
    while #key<len do
      if iter then
        local hm=O().hmac
        local u=hm.hmac(md,salt..string.pack('>I4',block),pw,true)
        local n=#u//4
        local fmt='>'..('I4'):rep(n)
        local acc={string.unpack(fmt,u)} acc[n+1]=nil
        for j=2,iter do
          if j%256==0 then tick() end
          u=hm.hmac(md,u,pw,true)
          local w={string.unpack(fmt,u)}
          for k=1,n do acc[k]=acc[k]~w[k] end
        end
        last=string.pack(fmt,unpack(acc,1,n)) block=block+1
      else last=h.digest(md,last..pw..salt,true) end
      key=key..last
    end
    return key:sub(1,len)
  end
  local function unhex(x,s,len,what)
    if #s>len*2 then x.raw('hex string is too long, ignoring excess\n') s=s:sub(1,len*2)
    elseif #s<len*2 then x.raw('hex string is too short, padding with zero bytes to length\n') end
    if s:find('%X') then x.raw('non-hex digit\ninvalid hex '..what..' value\n') die('') end
    s=s..('0'):rep(len*2-#s)
    return (s:gsub('%x%x',function(h) return string.char(tonumber(h,16)) end))
  end
  local function hexup(s) return (s:gsub('.',function(c) return ('%02X'):format(c:byte()) end)) end
  def('openssl',nil,nil,function(x,v)
    local cmd=v[2]
    if not cmd then x.raw('openssl: a command is needed: dgst, enc, base64, rand or version\n') return 1 end
    if cmd=='version' then x.out('OpenSSL 3.0.8 compatible subset (XtouchPR)\n') return end
    local named=md_of(cmd)
    local alg=cipher_of(cmd)
    if not named and not alg and cmd~='dgst' and cmd~='enc' and cmd~='base64' and cmd~='rand' then
      if cmd=='help' or cmd=='list' then x.out('dgst enc base64 rand version md5 sha1 sha224 sha256 sha384 sha512 aes-128-cbc aes-192-cbc aes-256-cbc aes-128-ecb aes-192-ecb aes-256-ecb\n') return end
      x.raw("Invalid command '"..cmd..'\'; type "help" for a list.\n') return 1
    end
    local function use(s) x.raw(cmd..': '..s..'\n'..cmd..': Use -help for summary.\n') die('') end
    local VALUE=(named or cmd=='dgst') and ' out hmac mac macopt rand sign verify prverify signature keyform passin sigopt engine provider '
      or cmd=='rand' and ' out rand ' or ' in out pass k K S iv md iter kfile bufsize rand engine provider '
    local f,a,md={},{},named or 'sha256'
    local i=3
    while v[i] do
      local s=v[i]
      if s=='--' then for k=i+1,#v do a[#a+1]=v[k] end break end
      if a[1] or not s:match('^%-.') then a[#a+1]=s
      else
        local k=s:gsub('^%-%-?','')
        if VALUE:find(' '..k..' ',1,true) then i=i+1 if not v[i] then use('Option -'..k..' needs a value') end f[k]=v[i] if k=='macopt' then local kind,val=v[i]:match('^(%a+):(.*)$') f[kind or '']=val end
        elseif (named or cmd=='dgst') and md_of(k) then md=md_of(k)
        elseif not named and cmd~='dgst' and cmd~='rand' and cipher_of(k) then alg=k
        elseif (named or cmd=='dgst') and not (' hex binary r c d debug hex non-fips-allow '):find(' '..k..' ',1,true) then x.raw(cmd..': Unknown option or message digest: '..k..'\n'..cmd..': Use -help for summary.\n') return 1
        elseif not named and cmd~='dgst' and cmd~='rand' and not (' a A base64 d e nosalt salt nopad p P pbkdf2 none v debug z '):find(' '..k..' ',1,true) then x.raw(cmd..': Unknown '..(cmd=='enc' and 'cipher' or 'option or cipher')..': '..k..'\n'..cmd..': Use -help for summary.\n') return 1
        elseif cmd=='rand' and not (' hex base64 '):find(' '..k..' ',1,true) then use('Unknown option: '..s) return 1
        else f[k]=true end
      end
      i=i+1
    end
    local h
    if f.out then local e h,e=io.open(f.out,'wb') if not h then x.raw('Can\'t open "'..f.out..'" for writing, '..why(e)..'\n') return 1 end end
    local file_<close> =h
    local out=h and function(s) h:write(s) end or x.out

    if named or cmd=='dgst' then
      if f.sign or f.verify or f.prverify then die('dgst: signatures are not supported') end
      local mac=f.hmac or f.mac and (f.key or f.hexkey and unhex(x,f.hexkey,#f.hexkey//2,'key'))
      if f.mac and not mac then x.raw('no MAC key given\n') return 1 end
      local name=MD[md]
      if mac and a[1] then name='HMAC-'..name end
      for _,p in ipairs(a[1] and a or {false}) do
        local r<close>,e=source(x,p or '-')
        if not r then x.raw(p..': '..e..'\n') x.code=1
        else
          local d=mac and O().hmac.new(md,mac) or O().digest.new(md)
          for s in r.pull,r do d:update(s) end
          if f.binary then out(d:final(true))
          else
            local s=d:final()
            if f.r then out(s..' *'..(p or 'stdin')..'\n') else out(name..'('..(p or 'stdin')..')= '..(f.c and s:gsub('(%x%x)','%1:',#s//2-1) or s)..'\n') end
          end
        end
      end
      return
    end
    local function b64sink(to)                                            -- lines of 64 characters, with -A one line without an end
      local rest=''
      return function(s)
        s=rest..s
        local n=#s//48*48
        rest=s:sub(n+1)
        for k=1,n,12288 do local e=utils.base64_encode(s:sub(k,math.min(n,k+12287))) to(f.A and e or (e:gsub(('.'):rep(64),'%0\n'))) end
      end,function() if rest~='' then to(utils.base64_encode(rest)..(f.A and '' or '\n')) rest='' end end
    end
    if cmd=='rand' then
      local n=a[1]
      if not n then use('Extra (unknown) options or missing length') end
      if not n:match('^%-?%d+$') then use('Can\'t parse "'..n..'" as a number') end
      n=tointeger(n)
      if not n or n<=0 then x.raw('rand: Use -help for summary.\n') return 1 end
      local put,done=out,nil
      if f.base64 then put,done=b64sink(out) end
      while n>0 do
        tick()
        local s=O().random(math.min(n,49152)) n=n-#s
        if f.hex then out((s:gsub('.',function(c) return ('%02x'):format(c:byte()) end))) else put(s) end
      end
      if f.hex then out('\n') elseif done then done() end
      return
    end
    if a[1] then use('Extra option: "'..a[1]..'"') end
    if cmd=='base64' then f.a=true end
    f.a=f.a or f.base64
    if f.none then alg=nil end
    local r<close>,e=source(x,f['in'] or '-')
    if not r then x.raw('Can\'t open "'..f['in']..'" for reading, '..e..'\n') return 1 end
    -- where the bytes come from (base64 removed) and where they go (base64 added)
    local pull=function() return r:pull() end
    if f.a and f.d then
      local rest=''
      local over
      pull=function()
        while not over do
          tick()
          local s=r:pull()
          over=not s
          s=rest..(s or ''):gsub('[ \t\r\n]','')
          local eq=s:find('=',1,true)
          if eq then s=s:sub(1,eq-1+(-(eq-1))%4) over=true end
          local n=#s//4*4
          rest=s:sub(n+1)
          s=s:sub(1,n)
          if s:find('[^%w+/=]') then over=true return nil end
          if n>0 then return utils.base64_decode(s) end
        end
      end
    end
    local put,done=out,nil
    if f.a and not f.d then put,done=b64sink(out) end
    if not alg then
      if cmd=='enc' and not f.a and not f.none then die('') end
      for s in pull do tick() put(s) end
      if done then done() end
      return
    end
    local name,len,mode=cipher_of(alg)
    local pw=f.k
    if f.kfile then local s,m=slurp(x,f.kfile) if not s then x.raw('Can\'t open file '..f.kfile..'\n') return 1 end pw=s:match('^[^\r\n]*') e=m end
    if f.pass then
      local kind,s=f.pass:match('^(%a+):(.*)$')
      if kind=='pass' then pw=s elseif kind=='env' then pw=getvar(x.st,s) elseif kind=='file' then pw=(slurp(x,s) or ''):match('^[^\r\n]*') elseif f.pass=='stdin' or kind=='fd' and s=='0' then pw=stdin(x):line() end
      if not pw then x.raw('Invalid password argument, starting with "'..(kind or f.pass)..(kind and ':' or '')..'"\nError getting password\n') return 1 end
    end
    local iv_len=mode=='ecb' and 0 or 16
    local key,iv
    local head,first='',''
    if pw then
      if f.md and not md_of(f.md) then x.raw('enc: Unknown message digest: '..f.md..'\nenc: Use -help for summary.\n') return 1 end
      local iter=f.iter and (count(f.iter) or use('Can\'t parse "'..f.iter..'" as a number')) or f.pbkdf2 and 10000 or nil
      if iter==0 then use('Non-positive number "0" for option -iter') end
      if not iter then x.raw('*** WARNING : deprecated key derivation used.\nUsing -iter or -pbkdf2 would be better.\n') end
      local salt=''
      if not f.nosalt then
        if f.S then salt=unhex(x,f.S,8,'salt')
        elseif f.d then
          while #first<16 do local s=pull() if not s then break end first=first..s end
          if #first<16 then x.raw('error reading input file\n') return 1 end
          if first:sub(1,8)~='Salted__' then x.raw('bad magic number\n') return 1 end
          salt,first=first:sub(9,16),first:sub(17)
        else salt=O().random(8) head='Salted__'..salt end
      end
      local s=derive(md_of(f.md or 'sha256'),pw,salt,len+iv_len,iter)
      key,iv=s:sub(1,len),s:sub(len+1)
      if (f.p or f.P) and salt~='' then x.out('salt='..hexup(salt)..'\n') end
    end
    if f.iv and iv_len>0 then iv=unhex(x,f.iv,iv_len,'iv') end
    if f.K then key=unhex(x,f.K,len,'key') if iv_len>0 and not iv then x.raw('iv undefined\n') return 1 end end
    if not key then x.raw('enter '..name:upper()..' encryption password:\nbad password read\n') return 1 end
    if f.p or f.P then
      x.out('key='..hexup(key)..'\n'..(iv_len>0 and 'iv ='..hexup(iv)..'\n' or ''))
      if f.P then return end
    end
    local ctx=O().cipher.new(name,not f.d,key,iv_len>0 and iv or nil,not f.nopad)
    put(head)
    if first~='' then put(ctx:update(first) or '') end
    for s in pull do tick() put(ctx:update(s) or '') end
    local last=ctx:final()
    if last then put(last) end
    if done then done() end
    if not last then x.flush() x.raw('bad decrypt\n') return 1 end
  end)
end

-- ---------- processes, kernel values: the forms of Darwin ----------
do
  local names={[0]='root',[501]='mobile'}
  local function user(id) if not names[id] then local l=N.more_account('passwd',id) names[id]=l and l:match('^[^:]*') or tostring(id) end return names[id] end
  local function clock(t) t=math.floor(t*100+0.5) return ('%3d:%02d.%02d'):format(t//6000,t//100%60,t%100) end
  local function began(p) local age=os.time()-p.start if age<86400 then return (os.date('%I:%M%p',p.start):gsub('^0',' ')) elseif age<604800 then return os.date('%a%I%p',p.start) end return (os.date('%e%b%y',p.start)) end
  local function since(p) local t=math.max(0,os.time()-p.start) local d,h,m,s=t//86400,t//3600%24,t//60%60,t%60
    return d>0 and ('%02d-%02d:%02d:%02d'):format(d,h,m,s) or h>0 and ('%02d:%02d:%02d'):format(h,m,s) or ('%02d:%02d'):format(m,s) end
  local memory
  local function need(p) if p.asked==nil then p.asked=true p.time,p.rss,p.vsz,p.running,p.pri=N.more_task(p.pid) p.time,p.rss,p.vsz=p.time or 0,p.rss or 0,p.vsz or 0 end return p end
  local function share(p) return need(p).time*100/math.max(1,os.time()-p.start) end
  -- key -> header, width (negative: left aligned, 0: as wide as the longest value), value
  local K={
    pid={'PID',5,function(p) return p.pid end}, ppid={'PPID',5,function(p) return p.ppid end}, pgid={'PGID',5,function(p) return p.pgid end}, sess={'SESS',6,function() return 0 end},
    uid={'UID',5,function(p) return p.uid end}, ruid={'RUID',5,function(p) return p.ruid or p.uid end}, gid={'GID',5,function(p) return p.rgid or 0 end}, rgid={'RGID',5,function(p) return p.rgid or 0 end},
    user={'USER',0,function(p) return user(p.uid) end}, ruser={'RUSER',0,function(p) return user(p.ruid or p.uid) end},
    comm={'COMM',0,function(p) return p.path end}, ucomm={'UCOMM',0,function(p) return p.name end}, command={'COMMAND',0,function(p) return p.cmd end}, args={'ARGS',0,function(p) return p.cmd end},
    etime={'ELAPSED',11,since}, time={'TIME',9,function(p) return clock(need(p).time) end}, start={'STARTED',7,began}, lstart={'STARTED',-28,function(p) return os.date('%a %b %e %H:%M:%S %Y',p.start) end},
    stat={'STAT',-4,function(p) return (p.p_stat==5 and 'Z' or p.p_stat==4 and 'T' or (need(p).running or 0)>0 and 'R' or 'S')..(p.pgid==p.pid and 's' or '') end},
    rss={'RSS',6,function(p) return need(p).rss//1024 end}, vsz={'VSZ',8,function(p) return need(p).vsz//1024 end},
    ['%cpu']={'%CPU',5,function(p) return ('%.1f'):format(share(p)) end}, ['%mem']={'%MEM',4,function(p) memory=memory or tonumber((N.more_sysctl('hw.memsize'))) or 0 return ('%.1f'):format(memory>0 and need(p).rss*100/memory or 0) end},
    tt={'  TT ',-5,function() return '  ??' end}, tty={'TTY',-8,function() return '??' end}, pri={'PRI',3,function(p) return need(p).pri or 31 end}, addr={'ADDR',16,function() return 0 end}, cpu={'CPU',3,function() return 0 end}, ni={'NI',2,function(p) return (N.more_prio('p',p.pid)) or 0 end}, flags={'F',8,function(p) return ('%x'):format(p.p_flag or 0) end},
    c={'C',3,function() return 0 end}, wchan={'WCHAN',-6,function() return '-' end},
  }
  for k,v in pairs{state='stat',cputime='time',pcpu='%cpu',pmem='%mem',rssize='rss',vsize='vsz',rsz='rss',nice='ni',f='flags',tname='tty',logname='user',ucmd='ucomm',cmd='command',stime='start',session='sess'} do K[k]=K[v] end
  local FORMS={
    plain={K.pid,K.tty,K.time,{'CMD',0,K.command[3]}}, bsd={K.pid,K.tt,K.stat,K.time,K.command}, u={K.user,K.pid,K['%cpu'],K['%mem'],K.vsz,K.rss,K.tt,K.stat,K.start,K.time,K.command},
    f={K.uid,K.pid,K.ppid,K.c,{'STIME',-7,began},K.tty,K.time,{'CMD',0,K.command[3]}}, U={K.uid,K.pid,K.tty,K.time,{'CMD',0,K.command[3]}},
    j={K.user,K.pid,K.ppid,K.pgid,K.sess,{'JOBC',4,function() return 0 end},K.stat,K.tt,K.time,K.command}, l={K.uid,K.pid,K.ppid,K.flags,K.cpu,K.pri,K.ni,{'SZ',8,K.vsz[3]},K.rss,K.wchan,{'   S',-4,K.stat[3]},K.addr,K.tty,K.time,{'CMD',0,K.command[3]}},
    v={K.pid,K.stat,K.time,{'SL',3,function() return 0 end},{'RE',3,function() return 0 end},{'PAGEIN',6,function() return 0 end},K.vsz,K.rss,{'LIM',5,function() return '-' end},{'TSIZ',8,function() return 0 end},K['%cpu'],K['%mem'],K.command},
  }
  local USAGE='usage: ps [-AaCcEefhjlMmrSTvwXx] [-O fmt | -o fmt] [-G gid[,gid...]]\n          [-g grp[,grp...]] [-u [uid,uid...]]\n          [-p pid[,pid...]] [-t tty[,tty...]] [-U user[,user...]]\n       ps [-L]\n'
  def('ps',nil,nil,function(x,v)
    local form,all,pids,users,cols,sort,short=nil,false,nil,nil,nil,nil,false
    local function bad(s) x.flush() x.raw(s..USAGE) die('',1) end
    local function list(s) local t={} for w in s:gmatch('[^%s,]+') do t[#t+1]=w end return t end
    local function columns(s)
      cols=cols or {}
      for _,w in ipairs(list(s)) do local k,head=w:match('^([^=]*)=(.*)$') local d=K[(k or w):lower()] if not d then local t={} for n in pairs(K) do t[#t+1]=n end table.sort(t) x.out(concat(t,' ')..'\n') die('no valid keywords; valid keywords:',1) end
        cols[#cols+1]={head or d[1],d[2],d[3]} end
    end
    local i=2
    while v[i] do
      local s,bsd=v[i],false
      if s:sub(1,1)~='-' then if s:match('^%d+$') then if i==2 then form='bsd' end s='-p'..s elseif i>2 then bad('ps: illegal argument: '..s..'\n') else bsd=true s='-'..s end elseif s=='-aux' or s=='-auxw' or s=='-auxww' then bsd=true end
      local j=2
      while j<=#s do
        local c=s:sub(j,j) j=j+1
        local function arg() local r=s:sub(j) j=#s+1 if r=='' then i=i+1 r=v[i] if not r then bad('ps: option requires an argument -- '..c..'\n') end end return r end
        if c=='A' or c=='e' or c=='x' or c=='X' then all=true if bsd and not form then form='bsd' end
        elseif c=='a' then all=all or bsd if bsd and not form then form='bsd' end
        elseif c=='u' and bsd then form='u' sort=sort or 'cpu'
        elseif c=='u' or c=='U' then users=users or {} for _,w in ipairs(list(arg())) do local id=tointeger(tonumber(w)) if not id then local l=N.more_account('passwd',w) id=l and tointeger(tonumber(l:match('^[^:]*:[^:]*:(%d+)'))) if not id then die('No user named \''..w..'\'',1) end end users[id]=true end form=form or 'U'
        elseif c=='p' then pids=pids or {} for _,w in ipairs(list(arg())) do local id=tointeger(tonumber(w)) if not id then die('Invalid process id: '..w,1) end pids[id]=true end
        elseif c=='o' then columns(arg()) elseif c=='O' then columns('pid') columns(arg()) columns('tty,stat,time,command')
        elseif c=='f' or c=='j' or c=='l' or c=='v' then form=c
        elseif c=='c' then short=true elseif c=='r' then sort='cpu' elseif c=='m' then sort='memory'
        elseif c=='G' or c=='g' or c=='t' then arg()
        elseif c=='L' then local t={} for n in pairs(K) do t[#t+1]=n end table.sort(t) x.out(concat(t,' ')..'\n') return
        elseif not ('CEhMSTw'):find(c,1,true) then bad('ps: illegal option -- '..c..'\n') end
      end
      i=i+1
    end
    cols=cols or FORMS[form or 'plain']
    local raw,e=app.all_procs() if not raw then die(tostring(e),1) end
    local l={} for _,p in ipairs(raw) do
      if p.pid>0 and (pids and pids[p.pid] or users and users[p.uid] or not pids and not users and all) then
        p.path=p.path or p.name p.cmd=short and p.name or p.cmd or p.path if short then p.path=p.name end p.start=(p.p_starttime or 0)//1000000 p.uid=p.uid or 0 p.ppid=p.ppid or 0 p.pgid=p.pgid or p.pid l[#l+1]=p end
    end
    table.sort(l,function(a,b) if sort=='cpu' then local m,n=share(a),share(b) if m~=n then return m>n end elseif sort=='memory' then local m,n=need(a).rss,need(b).rss if m~=n then return m>n end end return a.pid<b.pid end)
    local rows,w={},{} for c,d in ipairs(cols) do w[c]=d[2]==0 and -#d[1] or d[2] end
    for r,p in ipairs(l) do local t={} for c,d in ipairs(cols) do local s=tostring(d[3](p)) t[c]=s if d[2]==0 and #s>-w[c] then w[c]=-#s end end rows[r]=t if r%64==0 then tick() end end
    local function line(t) local o={} for c,s in ipairs(t) do o[c]=c==#t and w[c]<=0 and s or ('%'..w[c]..'s'):format(s) end x.out(concat(o,' ')..'\n') end
    local head,any={},false for c,d in ipairs(cols) do head[c]=d[1] any=any or d[1]~='' end if any then line(head) end
    for _,t in ipairs(rows) do line(t) end
    if (pids or users) and not l[1] then return 1 end
  end)

  def('uptime',nil,nil,function(x,v)
    if v[2] then die("invalid option -- '"..v[2]:gsub('^%-*',''):sub(1,1).."'\nTry 'uptime --help' for more information.",1) end
    local boot=N.more_sysctl('kern.boottime') boot=boot and tonumber(boot:match('sec = (%d+)')) or os.time()-N.mach_ms()//1000
    local t=math.max(0,os.time()-boot) local a,b,c=N.more_load()
    x.out((' %s  up %s%2d:%02d,  0 users,  load average: %.2f, %.2f, %.2f\n'):format(os.date('%H:%M:%S'),t>=86400 and (t>=172800 and '%d days ' or '%d day '):format(t//86400) or '',t//3600%24,t//60%60,a or 0,b or 0,c or 0))
  end)

  def('sysctl',nil,nil,function(x,v)
    local bare,all,quiet,only,a=false,false,false,false,{}
    for i=2,#v do local s=v[i] if s:sub(1,1)=='-' then for c in s:sub(2):gmatch('.') do if c=='n' then bare=true elseif c=='a' or c=='A' then all=true elseif c=='N' then only=true elseif c=='i' or c=='q' then quiet=true end end else a[#a+1]=s end end
    local function value(k) local s,e,n=N.more_sysctl(k) if s==nil and n==38 then local r=sys.ctlbyname(k) s=r~=nil and tostring(r):gsub('%z.*','') or nil end return s,e end      -- 38: the PC of the tests
    local function show(k,s) x.out(only and k..'\n' or bare and s..'\n' or k..': '..s..'\n') end
    if all then for _,k in ipairs(N.more_sysctl() or {}) do local s=value(k) if s then show(k,s) end tick() end return end
    if not a[1] then x.raw('usage: sysctl [-bdehiNnoqx] name[=value] ...\n       sysctl [-bdehNnoqx] -a\n') return 1 end
    for _,s in ipairs(a) do
      local k,new=s:match('^([^=]+)=(.*)$') k=k or s
      local r,e=value(k)
      if r then if new then x.err(k..': Operation not permitted') else show(k,r) end
      elseif e=='opaque' then
      elseif e and e:find('directory') then local at=k:gsub('%.$','')..'.' for _,n in ipairs(N.more_sysctl() or {}) do if n:sub(1,#at)==at then local t=value(n) if t then show(n,t) end end end
      elseif not quiet then x.flush() x.raw("sysctl: unknown oid '"..k.."'\n") x.code=1 end
    end
  end)

  def('uname','amnrsvpio','all=a kernel-name=s nodename=n kernel-release=r kernel-version=v machine=m processor=p hardware-platform=i operating-system=o',function(x,f,a)
    if a[1] then hintless(x,"extra operand "..q(a[1])) end
    local u,t=sys.utsname(),{} if not next(f) then f.s=true end
    for _,p in ipairs{{'s',u.sysname},{'n',u.nodename},{'r',u.release},{'v',u.version},{'m',u.machine},{'p',(u.sysname=='Darwin') and 'arm' or u.machine},{'i','unknown'},{'o',u.sysname=='Linux' and 'GNU/Linux' or u.sysname}} do
      if f[p[1]] or f.a and not (p[1]=='i') then t[#t+1]=p[2] end
    end
    x.out(concat(t,' ')..'\n')
  end)
end

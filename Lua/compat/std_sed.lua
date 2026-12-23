local C,N,_,each,lines,tick=...
local escapes={n='\n',t='\t',r='\r',a='\a',f='\f',v='\v'}
local function replace(op,line)
  local parts,pos,j,count={},1,1,0
  local occurrence=tonumber(op.flags:match('%d+')) or 1
  local last
  while j<=#line+1 do
    local m={op.re(line,j)}
    local x,y=m[1],m[2]
    if not x then break end
    j=math.max(y+1,x+1)
    if y>=x or last~=x then
      count=count+1
      last=y+1
      if count>=occurrence then
        parts[#parts+1]=line:sub(pos,x-1)
        local mode,once
        for _,token in ipairs(op.tokens) do
          local v=token
          if v=='&' or v=='\\0' then v=line:sub(x,y)
          elseif v:sub(1,1)=='\\' then
            local c=v:sub(2)
            v=''
            if c=='U' then mode=string.upper elseif c=='L' then mode=string.lower
            elseif c=='u' then once=string.upper elseif c=='l' then once=string.lower
            elseif c=='E' then mode,once=nil,nil
            elseif tonumber(c) then v=m[2+tonumber(c)] or ''
            else v=escapes[c] or c end
          end
          if once and #v>0 then
            parts[#parts+1]=once(v:sub(1,1)) once=nil v=v:sub(2)
          end
          parts[#parts+1]=mode and mode(v) or v
        end
        pos=y+1
        if not op.flags:find('g') then break end
      end
    end
  end
  if #parts>0 then return table.concat(parts)..line:sub(pos),true end
  return line,false
end
local function compile(s,f)
  local ops,labels,groups,i,prev={},{},{},1
  local function peek() return s:sub(i,i) end
  local function take() local c=peek() i=i+1 return c end
  local function scan(p) local v=s:match('^'..p,i) or '' i=i+#v return v end
  local function space() scan('[ \t]*') end
  local function field(d,regex)
    local t={}
    while i<=#s do
      local c=take()
      if c==d then return table.concat(t) end
      if c=='\\' then
        local b=take()
        if regex and escapes[b] then c=escapes[b]
        elseif b==d and not b:find('[%w&]') then c=b else c=c..b end
      end
      t[#t+1]=c
    end
    error('unterminated command')
  end
  local function regex(p,flags)
    if p~='' then prev=assert(N.shell_regex(p,f.E or f.r,flags:find('[Ii]')~=nil,flags:find('[Mm]')~=nil)) end
    return assert(prev)
  end
  local function address()
    space()
    if peek()=='/' then take() local p=field('/',true) return {re=regex(p,scan('[IM]*'))} end
    if peek()=='$' then take() return {last=true} end
    local kind=scan('[+~]?')
    local n=tonumber(scan('%d+'))
    if n then
      local step
      if peek()=='~' then take() step=tonumber(scan('%d+')) end
      return {n=n,kind=kind,step=step}
    end
  end
  while i<=#s do
    scan('[%s;]*')
    if i>#s then break end
    local op={a=address()}
    space()
    if peek()==',' then take() op.b=assert(address()) space() end
    if peek()=='!' then take() op.neg=true space() end
    local c=take()
    op.c=c
    ops[#ops+1]=op
    if c=='s' or c=='y' then
      local d=take()
      local p,r=field(d,true),field(d,false)
      if c=='s' then
        op.flags=scan('[%dgpiImM]*')
        op.re=regex(p,op.flags)
        op.tokens={}
        local j=1
        while j<=#r do
          local v=r:match('^\\.',j) or r:match('^[^&\\]+',j) or r:sub(j,j)
          op.tokens[#op.tokens+1]=v j=j+#v
        end
        space()
        if peek()=='w' then take() space() op.write=scan('[^\n]+') end
      else
        op.map={}
        r=r:gsub('\\(.)',escapes)
        assert(#p==#r)
        for j=1,#p do op.map[p:sub(j,j)]=r:sub(j,j) end
      end
    elseif c=='{' then groups[#groups+1]=op
    elseif c=='}' then table.remove(groups).skip=#ops+1
    elseif c:find('[:btT]') then
      space() op.label=scan('[^%s;}]*')
      if c==':' then labels[op.label]=#ops+1 end
    elseif c:find('[qQ]') then space() op.code=tonumber(scan('%d*')) or 0
    elseif c:find('[aic]') then
      space()
      if peek()=='\\' then take() if peek()=='\n' then take() end end
      local t={}
      repeat
        local v=scan('[^\n]*')
        local more=v:sub(-1)=='\\' and i<=#s
        if more then take() v=v:sub(1,-2) end
        t[#t+1]=v:gsub('\\(.)',escapes)
      until not more
      op.text=table.concat(t,'\n')..'\n'
    elseif c:find('[rwRW#]') then space() op.path=scan('[^\n]*') if c=='w' or c=='W' then op.write=op.path end
    elseif not c:find('[pdDnN=hHgGxzPl]') then error('unknown command') end
  end
  assert(#groups==0)
  for _,op in ipairs(ops) do
    if op.label and op.c~=':' then op.jump=op.label=='' and #ops+1 or assert(labels[op.label]) end
  end
  return ops
end
local function matches(a,n,l,last)
  if not a then return true end
  if a.re then return a.re(l)~=nil end
  if a.last then return last end
  return n==a.n or a.step and a.step>0 and n>=a.n and (n-a.n)%a.step==0
end
local function selected(op,n,l,last)
  local yes=op.active or matches(op.a,n,l,last)
  if op.b and yes then
    if not op.active then
      op.active=true
      if op.b.kind=='+' then op.finish=n+op.b.n
      elseif op.b.kind=='~' then op.finish=n+op.b.n-n%op.b.n end
      if op.b.re then return not op.neg end
    end
    if op.finish and n>=op.finish or not op.finish and
      (op.b.n and not op.b.step and n>=op.b.n or matches(op.b,n,l,last)) then op.active=false end
  end
  if op.neg then return not yes end
  return yes
end
local function inplace(path,data,backup)
  local fd,tmp=require('posix.stdlib').mkstemp(path..'.XXXXXX')
  if not fd then return false end
  N.close(fd)
  if file.writes(tmp,data) and (not backup or os.rename(path,path..backup)) then
    if os.rename(tmp,path) then return true end
    if backup then os.rename(path..backup,path) end
  end
  os.remove(tmp)
  return false
end
C.sed=function(_,argv,input,out,err)
  local f,a,scripts,k,backup={},{},{},2
  while k<=#argv do
    local v=argv[k]
    if v=='--' then for j=k+1,#argv do a[#a+1]=argv[j] end break
    elseif v=='--posix' then f.posix=true
    elseif v:match('^%-.') then
      for j=2,#v do
        local c=v:sub(j,j)
        if c=='e' or c=='f' then
          local arg=v:sub(j+1)
          if arg=='' then k=k+1 arg=argv[k] end
          if not arg then return 1 end
          if c=='f' then arg=file.reads(arg) if not arg then return 4 end end
          scripts[#scripts+1]=arg break
        end
        f[c]=true
        if c=='i' then if j<#v then backup=v:sub(j+1) end break end
      end
    else a[#a+1]=v end
    k=k+1
  end
  if #scripts==0 then scripts[1]=table.remove(a,1) end
  if not scripts[1] or f.i and #a==0 then return 1 end
  local script=table.concat(scripts,'\n')
  local ok,ops=pcall(compile,script,f)
  if not ok then err('sed: invalid script\n') return 1 end
  local sep=f.z and '\0' or '\n'
  local hold,n,quit,failed='',0,nil,false
  local files <close> = setmetatable({},{__close=function(t) for _,h in pairs(t) do h:close() end end})
  for _,op in ipairs(ops) do
    if op.write and not files[op.write] then files[op.write]=io.open(op.write,'wb') if not files[op.write] then return 4 end end
    op.active=op.b and op.a.n==0
  end
  local index=0
  local code=each('sed',a,input,err,function(s,path)
    if quit then return end
    index=index+1
    if f.s or f.i then
      hold,n='',0
      for _,op in ipairs(ops) do op.active=op.b and op.a.n==0 op.row=0 end
    end
    local stream=type(s)=='table'
    local pos,queue,buf=1,{},{}
    local function read()
      if stream then
        local v,nl=s:line(sep)
        if nl or #v>0 then return v,nl and sep or '' end
      elseif pos<=#s then
        local j=s:find(sep,pos,true)
        local v=s:sub(pos,(j or #s+1)-1)
        pos=(j or #s)+1
        return v,j and sep or ''
      end
    end
    local pending=false
    local function emit(v)
      if pending then v=sep..v pending=false end
      if f.i then buf[#buf+1]=v else out(v) end
    end
    local function flush()
      for _,v in ipairs(queue) do emit(v) end
      queue={}
    end
    local l,nl,last,look,ending,changed
    local function advance()
      flush()
      if look then l,nl=look,ending else l,nl=read() end
      if not l then return false end
      n=n+1 changed=false
      if script:find('$',1,true) then look,ending=read() last=not look and (f.s or f.i or index>=#a) end
      return true
    end
    local function printline() emit(l..nl) pending=nl=='' end
    while not quit and advance() do
      local pc,drop=1,false
      while ops[pc] do
        tick()
        local op=ops[pc]
        pc=pc+1
        local c=op.c
        if not selected(op,n,l,last) then pc=op.skip or pc
        elseif c=='s' then
          local hit
          l,hit=replace(op,l)
          if hit then
            changed=true
            if op.flags:find('p') then printline() end
            if op.write then files[op.write]:write(l,nl) end
          end
        elseif c=='y' then l=l:gsub('.',op.map)
        elseif c=='b' then pc=op.jump
        elseif c=='t' or c=='T' then
          if changed==(c=='t') then pc=op.jump end
          changed=false
        elseif c=='h' then hold=l
        elseif c=='H' then hold=hold..sep..l
        elseif c=='g' then l=hold
        elseif c=='G' then l=l..sep..hold
        elseif c=='x' then l,hold=hold,l
        elseif c=='z' then l=''
        elseif c=='d' then drop=true break
        elseif c=='D' then
          local j=l:find(sep,1,true)
          if not j then drop=true break end
          l=l:sub(j+1) pc=1
        elseif c=='n' or c=='N' then
          local old=l
          if c=='n' and not f.n then printline() end
          if not advance() then l=old drop=c=='n' or f.posix break end
          if c=='N' then l=old..sep..l end
        elseif c=='p' then printline()
        elseif c=='P' or c=='W' or c=='w' then
          local j=c~='w' and l:find(sep,1,true)
          local v=j and l:sub(1,j) or l..nl
          if c=='P' then emit(v) else files[op.write]:write(v) end
        elseif c=='=' then emit(n..sep)
        elseif c=='l' then emit(l:gsub('[^ -~]',function(b) return ({['\t']='\\t',['\n']='\\n',['\r']='\\r'})[b] or ('\\%03o'):format(b:byte()) end)..'$'..sep)
        elseif c=='i' then emit(op.text)
        elseif c=='a' then queue[#queue+1]=op.text
        elseif c=='c' then if not op.active then emit(op.text) end drop=true break
        elseif c=='r' then queue[#queue+1]=file.reads(op.path) or ''
        elseif c=='R' then
          op.rows=op.rows or lines(file.reads(op.path) or '')
          op.row=(op.row or 0)+1
          if op.rows[op.row] then queue[#queue+1]=op.rows[op.row]..'\n' end
        elseif c=='q' or c=='Q' then quit=op.code drop=c=='Q' break end
      end
      if not drop and not f.n then printline() end
    end
    flush()
    if f.i and not inplace(path,table.concat(buf),backup) then failed=true end
  end)
  return failed and 4 or quit or code==0 and 0 or 2
end

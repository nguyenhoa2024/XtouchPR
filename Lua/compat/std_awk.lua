local C,N,opts,each,lines,tick=...
-- AWK expressions compile to closures over the current record.
C.awk=function(_,argv,input,out,err)
  local f,a=opts(argv,{F=true,v=true,f=true})
  local src
  if f.f then src=file.reads(f.f) else src=table.remove(a,1) end
  if not src then return 2 end
  local vars={RS='\n',FS=f.F or ' ',OFS=' ',ORS='\n',NR=0,NF=0,FNR=0}
  if f.v then local k,v=f.v:match('^(%w+)=(.*)') if not k then return 2 end vars[k]=v end
  local fields,arrays={},{}
  local tokens,i={},1
  local double={['==']=1,['!=']=1,['>=']=1,['<=']=1,['++']=1,['--']=1,['+=']=1,['-=']=1,['&&']=1,['||']=1}
  while i<=#src do
    local c=src:sub(i,i)
    local v=src:match('^[%a_][%w_]*',i) or src:match('^%d+%.?%d*',i)
    if v then i=i+#v
    elseif c=='"' then
      local j=i+1
      while j<=#src and src:sub(j,j)~='"' do j=j+(src:sub(j,j)=='\\' and 2 or 1) end
      if j>#src then return 2 end
      v=src:sub(i,j-1):gsub('\\(.)',{n='\n',t='\t',r='\r',['"']='"',['\\']='\\'})
      i=j+1
    elseif c=='/' and (#tokens==0 or tokens[#tokens]=='}' or tokens[#tokens]==';') then
      local j=src:find('/',i+1,true)
      if not j then return 2 end
      v=src:sub(i,j-1) i=j+1
    elseif c:match('%s') then i=i+1 if c=='\n' then v=';' end
    else v=double[src:sub(i,i+1)] and src:sub(i,i+1) or c i=i+#v end
    if v then tokens[#tokens+1]=v end
  end
  i=1
  local function take(w)
    local t=tokens[i]
    if not t or w and t~=w then error('awk syntax',0) end
    i=i+1 return t
  end
  local function accept(w) if tokens[i]==w then i=i+1 return true end end
  local function num(x) return tonumber(x) or 0 end
  local function truth(x) return x~=nil and x~='' and x~=0 and x~=false end
  local prec={['||']=1,['&&']=2,['==']=3,['!=']=3,['>']=3,['<']=3,['>=']=3,['<=']=3,
    ['+']=4,['-']=4,['*']=5,['/']=5,['%']=5}
  local function calc(op,x,y)
    if op=='+' then return num(x)+num(y) elseif op=='-' then return num(x)-num(y)
    elseif op=='*' then return num(x)*num(y) elseif op=='/' then return num(x)/num(y)
    elseif op=='%' then return num(x)%num(y) end
    if tonumber(x) and tonumber(y) then x,y=num(x),num(y) else x,y=tostring(x),tostring(y) end
    return (op=='==' and x==y or op=='!=' and x~=y or op=='>' and x>y or op=='<' and x<y
      or op=='<=' and x<=y or op=='>=' and x>=y) and 1 or 0
  end
  local expr,read_record
  local function arguments()
    local args={}
    repeat args[#args+1]=expr(1) until not accept(',')
    return function()
      local t={}
      for j,get in ipairs(args) do t[j]=get() end
      return t
    end
  end
  local funcs={toupper=string.upper,tolower=string.lower,length=function(x) return #tostring(x or fields[0] or '') end,
    int=function(x) return math.modf(num(x)) end,substr=function(x,j,n) return x:sub(j,n and j+n-1) end,
    index=function(x,y) return x:find(y,1,true) or 0 end,sprintf=string.format}
  expr=function(min)
    local t=take()
    local get,set
    if t=='getline' then
      local name=tokens[i] and tokens[i]:match('^[%a_][%w_]*$') and take()
      get=function() return read_record and read_record(name) or 0 end
    elseif t=='$' then local k=expr(6) get=function() return fields[num(k())] or '' end
    elseif t=='(' then get=expr(1) take(')')
    elseif t=='-' then local v=expr(6) get=function() return -num(v()) end
    elseif t:sub(1,1)=='"' then get=function() return t:sub(2) end
    elseif t:sub(1,1)=='/' then local re=assert(N.shell_regex(t:sub(2),true)) get=function() return re(fields[0]) end
    elseif tonumber(t) then get=function() return tonumber(t) end
    elseif t:match('^[%a_]') then
      if accept('[') then
        local key=expr(1) take(']')
        arrays[t]=arrays[t] or {}
        get=function() return arrays[t][key()] or '' end
        set=function(v) arrays[t][key()]=v end
      elseif accept('(') then
        local args=tokens[i]~=')' and arguments() or function() return {} end
        take(')')
        get=function() return (funcs[t](table.unpack(args()))) end
      else get=function() return vars[t] or '' end set=function(v) vars[t]=v end end
    else error('awk expression',0) end
    while (prec[tokens[i]] or 0)>=min do
      local op,left=take(),get
      local right=expr(prec[op]+1)
      get=function()
        if op=='&&' then return truth(left()) and truth(right()) and 1 or 0 end
        if op=='||' then return (truth(left()) or truth(right())) and 1 or 0 end
        return calc(op,left(),right())
      end
      set=nil
    end
    return get,set
  end
  local function statement()
    if accept('{') then
      local list={}
      while not accept('}') do if not accept(';') then list[#list+1]=statement() end end
      return function() for _,fn in ipairs(list) do if fn() then return true end end end
    elseif tokens[i]=='for' or tokens[i]=='while' then
      local counted=take()=='for'
      take('(')
      local init,step
      if counted then init=statement() take(';') end
      local cond=expr(1)
      if counted then take(';') step=statement() end
      take(')')
      local body=statement()
      return function()
        if init then init() end
        local n=0
        while truth(cond()) do
          n=n+1
          if n%256==0 then tick() end
          if body() then return true end
          if step then step() end
        end
      end
    elseif accept('if') then
      take('(') local cond=expr(1) take(')')
      local yes=statement()
      accept(';')
      local no=accept('else') and statement()
      return function() if truth(cond()) then return yes() elseif no then return no() end end
    elseif accept('return') then
      local result=expr(1)
      return function() error({returned=result()},0) end
    elseif accept('next') then return function() return true end
    elseif tokens[i]=='print' or tokens[i]=='printf' then
      local fmt=take()=='printf'
      local args
      if tokens[i]~=';' and tokens[i]~='}' then args=arguments() end
      return function()
        local t=args and args() or {fields[0]}
        if fmt then out(string.format(table.unpack(t))) else out(table.concat(t,vars.OFS)..vars.ORS) end
      end
    end
    local get,set=expr(1)
    if not set then return function() get() end end
    local op=take()
    if op=='++' or op=='--' then return function() set(num(get())+(op=='++' and 1 or -1)) end end
    assert(op=='=' or op=='+=' or op=='-=')
    local value=expr(1)
    return function() if op=='=' then set(value()) else set(calc(op:sub(1,1),get(),value())) end end
  end
  local function run()
    local begin,body,finish={},{},{}
    while tokens[i] do
      if accept('function') then
        local name,params=take(),{}
        take('(')
        if not accept(')') then
          repeat params[#params+1]=take() until not accept(',')
          take(')')
        end
        local fn=statement()
        funcs[name]=function(...)
          local saved={}
          for j,k in ipairs(params) do saved[j]=vars[k] vars[k]=select(j,...) or '' end
          local ok,result=pcall(fn)
          for j,k in ipairs(params) do vars[k]=saved[j] end
          if ok then return '' end
          if type(result)=='table' and result.returned~=nil then return result.returned end
          error(result,0)
        end
      elseif not accept(';') then
        local list=accept('BEGIN') and begin or accept('END') and finish or body
        local cond
        if tokens[i]~='{' then cond=expr(1) end
        local fn=tokens[i]=='{' and statement() or function() out(fields[0]..vars.ORS) end
        list[#list+1]=function() if not cond or truth(cond()) then return fn() end end
      end
    end
    local begun=false
    local function startup()
      if begun then return end
      begun=true
      for _,fn in ipairs(begin) do fn() end
    end
    local code=each('awk',a,input,err,function(s,p)
      vars.FILENAME=p or '-'
      local pos,j,matcher,rs=1,0
      vars.FNR=0
      read_record=function(name)
        local l
        if type(s)=='table' and vars.RS=='\n' then
          local nl
          l,nl=s:line()
          if not nl and l=='' then return 0 end
        else
          if type(s)=='table' then s=s:all() end
          if pos>#s then return 0 end
          if rs~=vars.RS then
            rs=vars.RS
            matcher=#rs~=1 and assert(N.shell_regex(rs=='' and '\n\n+' or rs,true))
          end
          local x,y
          if matcher then x,y=matcher(s,pos) else x,y=s:find(rs,pos,true) end
          if x and y<x then x,y=nil,nil end
          l=s:sub(pos,(x or #s+1)-1)
          pos=(y or #s)+1
        end
        j=j+1
        if j%256==1 then tick() end
        vars.NR,vars.FNR=vars.NR+1,j
        if name then vars[name]=l return 1 end
        fields={[0]=l}
        if vars.FS==' ' then for w in l:gmatch('%S+') do fields[#fields+1]=w end
        elseif vars.FS=='' then for w in l:gmatch('.') do fields[#fields+1]=w end
        elseif l~='' then
          local re
          if #vars.FS>1 then re=assert(N.shell_regex(vars.FS,true)) end
          local start=1
          repeat
            local x,y
            if re then
              x,y=re(l,start)
              if x and y<x then x,y=nil,nil end
            else x,y=l:find(vars.FS,start,true) end
            fields[#fields+1]=l:sub(start,(x or #l+1)-1)
            start=y and y+1
          until not start
        end
        vars.NF=#fields
        return 1
      end
      startup()
      if #body==0 and #finish==0 then return end
      while read_record()==1 do
        for _,fn in ipairs(body) do if fn() then break end end
      end
    end)
    startup()
    read_record=nil
    for _,fn in ipairs(finish) do fn() end
    return code
  end
  local ok,result=pcall(run)
  if ok then return result end
  if type(result)=='table' then error(result,0) end
  err('awk: invalid program\n') return 2
end

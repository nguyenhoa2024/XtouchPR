local C,N,opts,each,lines,tick=...
C.sed=function(_,argv,input,out,err)
  local backup
  for i,v in ipairs(argv) do
    if v=='--' then break end
    if v:match('^%-i%.') then backup=v:sub(3) argv[i]='-i' break end
  end
  local hold=''
  local f,a=opts(argv,{e=true})
  local script=f.e or table.remove(a,1)
  if not script then return 1 end
  local ops={}
  for text in script:gmatch('[^;\n]+') do
    local addr,cmd=text:match('^%s*([%d,$~]*)(.*)$')
    local pred
    if cmd:sub(1,1)=='/' then
      local p,rest=cmd:match('^/([^/]*)/(.*)$')
      if not p then return 1 end
      pred=N.shell_regex(p,f.E or f.r)
      if not pred then return 1 end
      cmd=rest
    end
    local first,step=addr:match('^(%d+)~(%d+)$')
    if step and tonumber(step)==0 then return 1 end
    local op={first=tonumber(first),step=tonumber(step),addr=addr,pred=pred,cmd=cmd}
    if cmd:sub(1,1)=='s' then
      local d=cmd:sub(2,2):gsub('%W','%%%0')
      local p,r,flags=cmd:sub(3):match('^(.-)'..d..'(.-)'..d..'([%dgpiI]*)$')
      if not p or d=='' then return 1 end
      op.re=N.shell_regex(p,f.E or f.r,flags:find('[iI]'))
      if not op.re then return 1 end
      op.r,op.flags=r,flags
    elseif not cmd:match('^[pdq=hHgGxzP]$') then err('sed: unsupported command\n') return 1 end
    ops[#ops+1]=op
  end
  local failed=false
  local code=each('sed',a,input,err,function(s,path)
    if f.s or f.i then
      hold=''
      for _,op in ipairs(ops) do op.done=false end
    end
    if (f.z or f.i) and type(s)=='table' then s=s:all() end
    if type(s)=='table' and script:find('$',1,true) then s=s:all() end
    local t,buf=type(s)=='table' and {} or lines(s),{}
    if f.z then
      t={}
      for record in (s:sub(-1)=='\0' and s or s=='' and '' or s..'\0'):gmatch('([^%z]*)%z') do t[#t+1]=record end
    end
    local function records()
      if type(s)=='table' then return s:records() end
      return ipairs(t)
    end
    local function emit(v) if f.i then buf[#buf+1]=v else out(v) end end
    for i,l,newline in records() do
      if i%256==1 then tick() end
      local drop,quit=false,false
      local sep=f.z and '\0' or '\n'
      local nl=(newline==false or i==#t and s:sub(-1)~=sep) and '' or sep
      for _,op in ipairs(ops) do
        local lo,hi=op.addr:match('^(%d+),([%d$]+)$')
        local range=op.addr=='0,' and op.pred and not op.done
        if range and op.pred(l) then op.done=true end
        if range or op.first and i>=op.first and (i-op.first)%op.step==0 or (op.addr=='' or tonumber(op.addr)==i or op.addr=='$' and i==#t or lo and i>=tonumber(lo) and i<=(tonumber(hi) or #t)) and (not op.pred or op.pred(l)) then
          if op.re then
            local parts,pos,j={},1,1
            local occurrence=tonumber(op.flags:match('%d+')) or 1
            local count=0
            while j<=#l+1 do
              local m={op.re(l,j)}
              local x,y=m[1],m[2]
              if not x or x==pos and y<x and #parts>0 then break end
              count=count+1
              if count<occurrence then j=math.max(y+1,x+1) else
              parts[#parts+1]=l:sub(pos,x-1)
              parts[#parts+1]=op.r:gsub('([&\\])([0-9]?)',function(c,n)
                if c=='&' then return l:sub(x,y)..n end
                if n~='' then return m[2+tonumber(n)] end
              end)
              pos,j=y+1,math.max(y+1,x+1)
              if not op.flags:find('g') then break end
              end
            end
            if #parts>0 then
              l=table.concat(parts)..l:sub(pos)
              if op.flags:find('p') then emit(l..nl) end
            end
          elseif op.cmd=='h' then hold=l
          elseif op.cmd=='H' then hold=hold..sep..l
          elseif op.cmd=='g' then l=hold
          elseif op.cmd=='G' then l=l..sep..hold
          elseif op.cmd=='x' then l,hold=hold,l
          elseif op.cmd=='z' then l=''
          elseif op.cmd=='P' then emit((l:match('^[^'..sep..']*') or '')..nl)
          elseif op.cmd=='d' then drop=true break
          elseif op.cmd=='p' then emit(l..nl)
          elseif op.cmd=='=' then emit(i..'\n')
          elseif op.cmd=='q' then quit=true break end
        end
      end
      if not drop and not f.n then emit(l..nl) end
      if quit then break end
    end
    if f.i and (not path or backup and not file.writes(path..backup,s) or not file.writes(path,table.concat(buf))) then failed=true end
  end)
  return failed and 1 or code
end

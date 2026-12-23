-- A small shell for os.execute, os.run and io.popen on systems that have none (stock iOS has no /bin/sh). See compat.h.
-- Syntax: ; & && || | ( ) { } ! quotes, $VAR ${VAR} ${VAR:-x} $(…) `…` $((…)) $? $$ ~ globs, > >> < 2> 2>&1 &>, if/while/until/for, VAR=x command. Also functions, case and here-documents.
-- Commands: the C table below, then programs found in PATH. Pipeline readers pull chunks from coroutine producers.
local P, N = ...
local S, C = {}, {}
local attr, sattr = lfs.attributes, lfs.symlinkattributes

-- ---------- words ----------
local OPS = { '&&', '||', '2>&1', '1>&2', '>&2', '&>', '2>>', '2>', '1>', '>>', '<<<', '<<-', '<<', '>|', '>', '<', ';', '&', '|', '(', ')' }
local function lex(src,document,bash)                                                  -- tokens: {op=} or {parts…}; a part is {text=, quoted=} or {expr=, quoted=}
  local t, i, n = {}, 1, #src
  local function fail(m) error({ shell = m }, 0) end
  local function dollar(q)                                               -- at '$' or '`': returns a part and the next position
    if src:sub(i, i) == '`' then local e = src:find('`', i + 1, true) or fail('unexpected end of file while looking for matching ``\'') local p = { cmd = src:sub(i + 1, e - 1), quoted = q } i = e + 1 return p end
    if src:sub(i, i + 2) == '$((' then
      local j,depth=i+3,0
      while j<=n do
        local c=src:sub(j,j)
        if c=='(' then depth=depth+1
        elseif c==')' then
          if depth==0 and src:sub(j+1,j+1)==')' then
            local p={math=src:sub(i+3,j-1),quoted=q}
            i=j+2 return p
          end
          depth=depth-1
        end
        j=j+1
      end
      fail("missing '))'")
    end
    if src:sub(i, i + 1) == '$(' then
      local d, j, quote = 1, i + 2, nil
      while j <= n and d > 0 do local c = src:sub(j, j) if quote then if c == quote then quote = nil elseif c == '\\' and quote == '"' then j = j + 1 end elseif c == "'" or c == '"' then quote = c elseif c == '\\' then j = j + 1 elseif c == '(' then d = d + 1 elseif c == ')' then d = d - 1 end j = j + 1 end
      if d > 0 then fail('unexpected end of file while looking for matching `)\'') end local p = { cmd = src:sub(i + 2, j - 2), quoted = q } i = j return p
    end
    local braces=src:match('^%$(%b{})',i)
    if braces then
      local e=braces:sub(2,-2)
      local name,op,alt=e:match('^([%w_]+)(:?[%-=%+%?])(.*)$')
      i=i+#braces+1
      return {var=name or e,op=op,alt=alt,quoted=q}
    end
    local v, j = src:match('^%$([%a_][%w_]*)()', i) if not v then v, j = src:match('^%$([%?%$#@%*!%d])()', i) end
    if v then i = j return { var = v, quoted = q } end
    i = i + 1 return { text = '$', quoted = q }
  end
  if document then
    local parts={}
    while i<=n do
      local c=src:sub(i,i)
      if c=='$' or c=='`' then parts[#parts+1]=dollar(true)
      elseif c=='\\' and src:sub(i+1,i+1):match('[\\$`\n]') then
        local literal=src:sub(i+1,i+1)
        parts[#parts+1]={text=literal=='\n' and '' or literal,quoted=true}
        i=i+2
      else
        local j=src:find('[\\$`]',i+1) or n+1
        parts[#parts+1]={text=src:sub(i,j-1),quoted=true}
        i=j
      end
    end
    return parts
  end
  local docs = {}
  while true do
    i = src:match('^[ \t]*()', i) or i if i > n then break end
    local c = src:sub(i, i)
    if src:sub(i, i + 1) == '\\\n' then i = i + 2
    elseif c == '\n' then t[#t + 1] = { op = ';', nl = true } i = i + 1
      for _, k in ipairs(docs) do
        local w = t[k]
        if not w or not w[1] or not w[1].text then fail('invalid here-documents') end
        local start = i
        while true do
          if i > n then fail('unterminated here-documents') end
          local j = src:find('\n', i, true) or n + 1
          local strip=t[k-1].op=='<<-'
          local line=src:sub(i,j-1)
          if (strip and line:gsub('^	+','') or line)==w[1].text then
            local body = src:sub(start,i-1)
            if strip then body=body:gsub('^\t+',''):gsub('\n\t+','\n') end
            t[k] = {{text=body, quoted=true, interpolate=not w[1].quoted}}
            i = j + 1
            break
          end
          i = j + 1
        end
      end
      docs = {}
    elseif src:sub(i,i+1)=='((' then
      local j=src:find('))',i+2,true) or fail('missing ))')
      t[#t+1]={{text='((',quoted=true}}
      t[#t+1]={{text=src:sub(i+2,j-1),quoted=true}}
      i=j+2
    elseif c == '#' then i = src:find('\n', i, true) or n + 1
    else
      local op=src:match('^%d*[<>]&[%d-]+',i) or src:match('^%d+>>?',i) or src:match('^%d+<',i)
      if not op then for _,o in ipairs(OPS) do if src:sub(i,i+#o-1)==o then op=o break end end end
      if op then if op == '<<-' or op == '<<' then docs[#docs+1] = #t+2 end t[#t + 1] = { op = op } i = i + #op
      else
        local w = {}
        local function lit(s, q) local l = w[#w] if l and l.text and l.quoted == q then l.text = l.text .. s else w[#w + 1] = { text = s, quoted = q } end end
        while i <= n do
          c = src:sub(i, i)
          if c:find('[ \t\n;&|<>()]') then break end
          if bash and src:sub(i,i+1)=="$'" then
            i=i+2
            local chars={}
            while i<=n and src:sub(i,i)~="'" do
              local b=src:sub(i,i) i=i+1
              if b=='\\' then
                local code=src:match('^x%x%x?',i) or src:match('^[0-7][0-7]?[0-7]?',i)
                if code then
                  b=string.char((code:sub(1,1)=='x' and tonumber(code:sub(2),16) or tonumber(code,8))%256)
                  i=i+#code
                else
                  local c=src:sub(i,i) i=i+1
                  b=({n='\n',t='\t',r='\r',b='\b',a='\a',v='\v',f='\f',e='\27',["'"]="'",['\\']='\\',['"']='"'})[c] or '\\'..c
                end
              end
              chars[#chars+1]=b
            end
            if i>n then fail('unexpected end of file') end
            lit(table.concat(chars),true) i=i+1
          elseif c == "'" then local e = src:find("'", i + 1, true) or fail('unexpected end of file while looking for matching `\'\'') lit(src:sub(i + 1, e - 1), true) i = e + 1
          elseif c == '"' then
            i = i + 1 if src:sub(i,i)=='"' then lit('',true) end
            while true do
              if i > n then fail('unexpected end of file while looking for matching `"\'') end
              c = src:sub(i, i)
              if c == '"' then i = i + 1 break elseif c == '\\' and src:sub(i + 1, i + 1):find('["\\$`\n]') then if src:sub(i + 1, i + 1) ~= '\n' then lit(src:sub(i + 1, i + 1), true) end i = i + 2
              elseif c == '$' or c == '`' then w[#w + 1] = dollar(true) else local e = src:find('["\\$`]', i + 1) or n + 1 lit(src:sub(i, e - 1), true) i = e end
            end
          elseif c == '\\' then if src:sub(i+1,i+1)~='\n' then lit(src:sub(i+1,i+1),true) end i=i+2
          elseif c == '$' or c == '`' then w[#w + 1] = dollar(false)
          else local e = src:find("[ \t\n;&|<>()'\"\\$`]", i + 1) or n + 1 lit(src:sub(i, e - 1), false) i = e end
        end
        t[#t + 1] = w
      end
    end
  end
  if #docs > 0 then fail('unterminated here-documents') end
  return t
end

-- ---------- grammar ----------
local RESERVED = { ['if'] = 1, ['then'] = 1, ['elif'] = 1, ['else'] = 1, ['fi'] = 1, ['while'] = 1, ['until'] = 1, ['do'] = 1, ['done'] = 1, ['for'] = 1, ['in'] = 1, ['{'] = 1, ['}'] = 1, ['!'] = 1 }
local function parse(src,bash)
  local t, i = lex(src,false,bash), 1
  local list
  local function fail(tok) local s = tok and (tok.nl and 'newline' or tok.op or tok[1] and tok[1].text) or 'end of file' error({ shell = 'syntax error near unexpected token `' .. tostring(s) .. "'" }, 0) end
  local function word(k) local w = t[k or i] return w and not w.op and #w == 1 and w[1].text and not w[1].quoted and w[1].text or nil end
  local function skip() while t[i] and t[i].op == ';' and t[i].nl do i = i + 1 end end
  local function want(s) if word() ~= s then fail(t[i]) end i = i + 1 end
  local REDIR = { ['>|']={1,'w'}, ['<<-']={0,'doc'}, ['<<<']={0,'string'}, ['<<']={0,'doc'}, ['>'] = { 1, 'w' }, ['1>'] = { 1, 'w' }, ['>>'] = { 1, 'a' }, ['2>'] = { 2, 'w' }, ['2>>'] = { 2, 'a' }, ['<'] = { 0, 'r' }, ['&>'] = { -1, 'w' } }
  local function redirs(node)
    while t[i] and t[i].op do
      local o = t[i].op
      local n,dir,dest=o:match('^(%d*)([<>])&([%d-]+)$')
      local num,op=o:match('^(%d+)([<>]+)$')
      if num then REDIR[o]={tonumber(num),op=='<' and 'r' or op=='>>' and 'a' or 'w'} end
      if dir then
        node.redir[#node.redir+1]={dup=tonumber(n) or (dir=='<' and 0 or 1),to=tonumber(dest) or dest,read=dir=='<'}
        i=i+1
      elseif REDIR[o] then i = i + 1 if not t[i] or t[i].op then fail(t[i]) end node.redir[#node.redir + 1] = { fd = REDIR[o][1], mode = REDIR[o][2], file = t[i], force=o=='>|' } i = i + 1 else break end
    end
  end
  local function command()
    local node, w = { redir = {} }, word()
    if w=='[[' then
      node.kind,node.parts='conditional',{}
      i=i+1
      while word()~=']]' do
        if not t[i] then fail(nil) end
        node.parts[#node.parts+1]=t[i]
        i=i+1
      end
      i=i+1
    elseif w and t[i+1] and t[i+1].op == '(' and t[i+2] and t[i+2].op == ')' then
      node.kind, node.name = 'function', w
      i = i+3 skip() want('{') node.body = list({['}']=1}) want('}')
    elseif w == 'case' then
      node.kind, node.subject, node.arms = 'case', t[i+1], {}
      i=i+2 skip() want('in') skip()
      while word() ~= 'esac' do
        local arm = {}
        if t[i] and t[i].op == '(' then i=i+1 end
        repeat
          if not t[i] or t[i].op then fail(t[i]) end
          arm[#arm+1]=t[i] i=i+1
          if not t[i] or t[i].op ~= '|' then break end
          i=i+1
        until false
        if not t[i] or t[i].op ~= ')' then fail(t[i]) end
        i=i+1 arm.body=list({esac=1, arm=true}) node.arms[#node.arms+1]=arm skip()
      end
      i=i+1
    elseif t[i] and t[i].op == '(' then i = i + 1 node.kind, node.body = 'sub', list({}) if not t[i] or t[i].op ~= ')' then fail(t[i]) end i = i + 1
    elseif w == '{' then i = i + 1 node.kind, node.body = 'group', list({ ['}'] = 1 }) want('}')
    elseif w == 'if' then
      i = i + 1 node.kind, node.arms = 'if', {}
      repeat local c = list({ ['then'] = 1 }) want('then') node.arms[#node.arms + 1] = { c, list({ ['elif'] = 1, ['else'] = 1, ['fi'] = 1 }) } local x = word() if x ~= 'elif' and x ~= 'else' and x ~= 'fi' then fail(t[i]) end i = i + 1 if x == 'else' then node.other = list({ ['fi'] = 1 }) want('fi') x = 'fi' end until x ~= 'elif'
    elseif w == 'while' or w == 'until' then i = i + 1 node.kind, node.neg = 'while', w == 'until' node.cond = list({ ['do'] = 1 }) want('do') node.body = list({ done = 1 }) want('done')
    elseif w == 'for' then
      i = i + 1 node.kind, node.name = 'for', word() if not node.name then fail(t[i]) end i = i + 1 skip()
      node.words = {} if word() == 'in' then i = i + 1 while t[i] and not t[i].op do node.words[#node.words + 1] = t[i] i = i + 1 end end
      if t[i] and t[i].op == ';' then i = i + 1 end skip() want('do') node.body = list({ done = 1 }) want('done')
    else
      node.kind, node.set, node.words = 'simple', {}, {}
      if w and RESERVED[w] and w ~= 'in' then fail(t[i]) end
      while t[i] do
        if t[i].op then local k = i redirs(node) if i == k then break end
        else
          local a = t[i] local name, rest if #node.words == 0 and a[1].text and not a[1].quoted then name, rest = a[1].text:match('^([%a_][%w_]*)=(.*)$') end
          if bash and name and rest=='' and t[i+1] and t[i+1].op=='(' then
            i=i+2
            local values={}
            while t[i] and not t[i].op do values[#values+1]=t[i] i=i+1 end
            if not t[i] or t[i].op~=')' then fail(t[i]) end
            node.set[#node.set+1]={name,{},values} i=i+1
          elseif name then local v = { { text = rest, quoted = true } } for k = 2, #a do v[k] = a[k] end node.set[#node.set + 1] = { name, v } else node.words[#node.words + 1] = a end i = i + 1
        end
      end
      if #node.words == 0 and #node.set == 0 and #node.redir == 0 then fail(t[i]) end
      return node
    end
    redirs(node) return node
  end
  local function pipeline() local neg while word() == '!' do neg = not neg i = i + 1 end local p = { command(), neg = neg } while t[i] and t[i].op == '|' do i = i + 1 skip() p[#p + 1] = command() end return p end
  function list(stop)
    local l = {} 
    while true do
      while t[i] and t[i].op == ';' do
        if stop.arm and not t[i].nl and t[i-1] and t[i-1].op == ';' then i=i+1 return l end
        i=i+1
      end
      if not t[i] or t[i].op == ')' or stop[word() or 0] == 1 then return l end
      local e = { pipe = pipeline(), join = l.next } l.next = nil l[#l + 1] = e
      local o = t[i] and t[i].op
      if o == '&&' or o == '||' then l.next = o i = i + 1 skip() if not t[i] then fail(nil) end elseif o == '&' then e.back = true i = i + 1 elseif o == ';' then i = i + 1 elseif t[i] and o ~= ')' then fail(t[i]) end
    end
  end
  local l = list({}) if t[i] then fail(t[i]) end return l
end

-- ---------- expansion ----------
local run_list
local function getvar(st, name)
  if name=='PPID' then return tostring(sys.getppid()) end
  if name == '?' then return tostring(st.code) elseif name=='!' then return tostring(st.lastjob or '') elseif name == '$' then return tostring(sys.getpid()) elseif name == '#' then return tostring(#st.args) elseif name == '0' then return st.zero or 'sh' elseif name == '@' or name == '*' then return table.concat(st.args,' ') elseif name:find('^%d+$') then return st.args[tonumber(name)] or '' end
  local v = st.var[name] if v == nil then v = os.getenv(name) end return v
end
local function arith(st, s)
  local name,inc=s:match('^%s*([%a_][%w_]*)%s*([+-][+-])%s*$')
  if name then
    local old=tonumber(getvar(st,name)) or 0
    st.var[name]=tostring(old+(inc=='++' and 1 or -1))
    return tostring(old)
  end
  local key,op,rhs=s:match('^%s*([%a_][%w_]*)%s*([+*/%%-]?)=([^=].*)$')
  if key then
    local v=arith(st,op=='' and rhs or key..op..'('..rhs..')')
    st.var[key]=v
    return v
  end
  s = s:gsub('%$?([%a_][%w_]*)', function(v) return '(' .. (tonumber(getvar(st, v) or '') or 0) .. ')' end)
  if s:find('[^%d%s%+%-%*/%%%(%)<>=!&|%^~]') then error({ shell = s .. ': syntax error in expression' }, 0) end
  s = s:gsub('/', '//'):gsub('!=', '~='):gsub('&&', ' and '):gsub('||', ' or ')
  local f = load('return ' .. s, '=expr', 't', {}) local ok, v = pcall(f or error) if not ok then error({ shell = 'syntax error in expression' }, 0) end
  if v == true then return '1' elseif not v then return '0' end return tostring(math.tointeger(v) or v)
end
local function to_pattern(s)                                             -- shell pattern -> Lua pattern; \x is a literal x, "[" without "]" too
  s=s:gsub('%[:(%a+):%]',{digit='0-9',alpha='a-zA-Z',lower='a-z',upper='A-Z',alnum='a-zA-Z0-9',xdigit='a-fA-F0-9'})
  local out, i = {}, 1
  while i <= #s do
    local c = s:sub(i, i) local set, after = s:match('^%[(!?%]?[^%]]*)%]()', i)
    if c == '\\' then out[#out + 1] = s:sub(i + 1, i + 1):gsub('%W', '%%%0') i = i + 2
    elseif c == '*' then out[#out + 1] = '.*' i = i + 1 elseif c == '?' then out[#out + 1] = '.' i = i + 1
    elseif set and set ~= '' and set ~= '!' then out[#out + 1] = '[' .. set:gsub('^!', '^'):gsub('[%%%]]', '%%%0') .. ']' i = after
    else out[#out + 1] = c:gsub('%W', '%%%0') i = i + 1 end
  end
  return '^' .. table.concat(out) .. '$'
end
local function wildcard(s) return s:find('[%*%?]') or s:find('%[[^%]]+%]') end
local function glob(st, w)                                               -- w: list of {char text, special}
  local pat = '' for _, p in ipairs(w) do pat = pat .. (p[2] and p[1] or p[1]:gsub('[%*%?%[\\]', '\\%0')) end
  local parts_, found = {}, { pat:sub(1, 1) == '/' and '/' or '' } for c in pat:gmatch('[^/]+') do parts_[#parts_ + 1] = c end
  for k, c in ipairs(parts_) do
    local nxt, plain = {}, not wildcard((c:gsub('\\.', ''))) local name = c:gsub('\\(.)', '%1')
    for _, dir in ipairs(found) do
      local base = dir == '' and '' or dir:sub(-1) == '/' and dir or dir .. '/'
      if plain then if sattr(base .. name, 'mode') then nxt[#nxt + 1] = base .. name end
      else
        local m, l = to_pattern(c), {}
        local ok, it, obj = pcall(lfs.dir, base == '' and '.' or base)
        if ok then for f in it, obj do if f ~= '.' and f ~= '..' and (f:sub(1, 1) ~= '.' or c:sub(1, 1) == '.') and f:match(m) then l[#l + 1] = f end end end
        table.sort(l) for _, f in ipairs(l) do if k == #parts_ or attr(base .. f, 'mode') == 'directory' then nxt[#nxt + 1] = base .. f end end
      end
    end
    found = nxt
  end
  if #found == 0 or found[1] == '' then return nil end
  if pat:sub(-1) == '/' and #parts_ > 0 then                             -- "*/": only folders, and the slash stays
    local l = {} for _, f in ipairs(found) do if attr(f, 'mode') == 'directory' then l[#l + 1] = f .. '/' end end if #l == 0 then return nil end return l
  end
  return found
end
local expand
local function child(st)
  local sub=setmetatable({},{__index=st})
  for _,k in ipairs{'funcs','var','args','arrays','readonly'} do
    sub[k]={}
    for name,v in pairs(st[k]) do sub[k][name]=v end
  end
  return sub
end
local function value(st, p)
  if p.cmd then local out = {} local sub=child(st) sub.depth=st.depth+1 if sub.depth > 40 then error({ shell = 'too many levels' }, 0) end
    local dir=lfs.currentdir()
    local ok,rc=pcall(run_list,sub,parse(p.cmd,st.bash),'',function(s) out[#out+1]=s end,st.err)
    lfs.chdir(dir)
    if not ok and not (type(rc)=='table' and rc.exit) then error(rc,0) end
    st.code=ok and rc or rc.exit return (table.concat(out):gsub('\n+$', '')) end
  if p.math then return arith(st, p.math) end
  if st.bash then
    local len,key,index=p.var:match('^(#?)([%w_]+)%[([%d@*]+)%]$')
    if key then
      local arr=st.arrays[key] or {getvar(st,key)}
      if index=='@' or index=='*' then return len=='#' and tostring(#arr) or table.concat(arr,' ') end
      local v=arr[tonumber(index)+1] or ''
      return len=='#' and tostring(#v) or v
    end
    local name=p.var:match('^!([%w_]+)$')
    if name then return getvar(st,getvar(st,name) or '') or '' end
    local k,mode=p.var:match('^([%w_]+)([%^,]+)$')
    if k then
      local v=getvar(st,k) or ''
      return (v:gsub('.',mode:sub(1,1)=='^' and string.upper or string.lower,#mode==1 and 1 or #v))
    end
  end
  local key, spec = p.var:match('^([%w_]+)([#:%%/].*)$')
  if p.var:match('^#[%w_]+$') then return tostring(#(getvar(st,p.var:sub(2)) or '')) end
  if key then
    local x = getvar(st,key) or ''
    local start,len = spec:match('^:(%-?%d+):?(%d*)$')
    if start then start=tonumber(start) if start<0 then start=#x+start end return x:sub(start+1,start+(tonumber(len) or #x)) end
    local mode,pat,rep = spec:match('^(//?)([^/]+)/?(.*)$')
    if mode then return (x:gsub(to_pattern(pat):sub(2,-2),function() return rep end,#mode==2 and #x or 1)) end
    local prefix = spec:sub(1,1)=='#'
    local long = spec:sub(1,1)==spec:sub(2,2)
    local pattern=spec:sub(long and 3 or 2)
    if not pattern:find('[*?%[]') then
      if prefix and x:sub(1,#pattern)==pattern then return x:sub(#pattern+1) end
      if not prefix and x:sub(#x-#pattern+1)==pattern then return x:sub(1,#x-#pattern) end
      return x
    end
    if pattern=='*' then return long and '' or x end
    local m=to_pattern(pattern)
    if prefix and pattern:sub(1,1)=='*' and not pattern:sub(2):find('[*?%[]') then
      local pat=pattern:sub(2)
      local _,j=x:find(pat,1,true)
      if j and long then j=#x-x:reverse():find(pat:reverse(),1,true)+1 end
      return j and x:sub(j+1) or x
    end
    if not prefix and pattern:sub(-1)=='*' and not pattern:sub(1,-2):find('[*?%[]') then
      local pat=pattern:sub(1,-2)
      local i=x:find(pat,1,true)
      if not i then return x end
      if not long then i=#x-x:reverse():find(pat:reverse(),1,true)-#pat+2 end
      return x:sub(1,i-1)
    end
    for j=0,#x do
      local n=long and #x-j or j
      if prefix and x:sub(1,n):match(m) then return x:sub(n+1) end
      if not prefix and x:sub(#x-n+1):match(m) then return x:sub(1,#x-n) end
    end
    return x
  end
  local v = getvar(st, p.var) local op = p.op
  if op then
    local empty=v==nil or op:sub(1,1)==':' and v==''
    op=op:sub(-1)
    if op=='+' and empty then return '' end
    if empty or op=='+' then
      local alt=p.alt
      if alt:find('[%$"`]') then
        if alt:sub(1,1)=='"' and alt:sub(-1)=='"' then alt=alt:sub(2,-2) end
        alt=expand(st,lex(alt,true),true)
      end
      if op=='?' then error({shell=p.var..': '..(alt=='' and 'parameter not set' or alt)},0) end
      if op=='=' then st.var[p.var]=alt end
      return alt
    end
  end
  if st.u and v==nil and not op then error({shell=p.var..': parameter not set'},0) end
  return v or ''
end
expand=function(st, w, single)                                     -- one word -> list of arguments (or one string)
  if st.bash and not single and #w==1 and w[1].text and not w[1].quoted then
    local pre,body,post=w[1].text:match('^(.-){([^{}]+)}(.*)$')
    if body then
      local a,b=body:match('^(%-?%d+)%.%.(%-?%d+)$')
      local items={}
      if a then
        a,b=tonumber(a),tonumber(b)
        if math.abs(b-a)>100000 then error({shell='brace expansion too large'},0) end
        for j=a,b,a<=b and 1 or -1 do items[#items+1]=pre..j..post end
      elseif body:find(',',1,true) then
        for v in (body..','):gmatch('(.-),') do items[#items+1]=pre..v..post end
      end
      if #items>0 then return items end
    end
  end
  if not single and #w==1 and w[1].quoted and w[1].var=='@' then return st.args end
  local out, cur, any = {}, {}, false
  for k, p in ipairs(w) do
    if p.text then
      local s = p.text if k == 1 and not p.quoted and s:sub(1, 1) == '~' and (s == '~' or s:sub(2, 2) == '/') then s = (getvar(st, 'HOME') or '/var/mobile') .. s:sub(2) end
      cur[#cur + 1] = { s, not p.quoted } if p.quoted or s ~= '' then any = true end
    else
      local v = value(st, p)
      local array=st.bash and p.var and p.var:match('^([%w_]+)%[@%]$')
      if (array or p.var=='@') and p.quoted and not single then
        for j,arg in ipairs(array and (st.arrays[array] or {getvar(st,array)}) or st.args) do
          if j>1 then out[#out+1]=cur cur={} end
          cur[#cur+1]={arg,false} any=true
        end
      elseif p.quoted or single then cur[#cur + 1] = { v, false } any = true
      else
        local sep=getvar(st,'IFS') or ' \t\n'
        local i,start,space=1,1,false
        while i<=#v do
          local c=v:sub(i,i)
          if sep:find(c,1,true) then
            if start<i then cur[#cur+1]={v:sub(start,i-1),true} any=true end
            local ws=c:find('[ \t\n]')
            if any or not ws and not space then out[#out+1]=cur cur={} end
            space=ws and (space or any) or false
            any,start=false,i+1
          end
          i=i+1
        end
        if start<=#v then cur[#cur+1]={v:sub(start),true} any=true end
      end
    end
  end
  if any then out[#out + 1] = cur end
  local res = {}
  for _, c in ipairs(out) do
    local s, wild = '', false for _, x in ipairs(c) do s = s .. x[1] if x[2] and wildcard(x[1]) then wild = true end end
    local g = wild and not st.f and not single and glob(st, c) if g then for _, f in ipairs(g) do res[#res + 1] = f end else res[#res + 1] = s end
  end
  if single then return table.concat(res, ' ') end return res
end

-- ---------- running ----------
-- timeout: the moment (N.mach_ms) at which everything below the command ends. Asked before each command, each file and each folder; a program outside is ended with its group.
local limits = setmetatable({}, { __mode = 'k' })                        -- by task: two tasks can run commands at the same time
local function left() local l = limits[coroutine.running()] return l and l - N.mach_ms() end                       -- milliseconds, nil = no limit
local function tick() sys.msleep(0) local l = left() if l and l <= 0 then error({ late = true }, 0) end end        -- Stop works here too
-- A reader resumes its upstream command only when it needs another chunk.
local Reader={}
Reader.__index=Reader
function Reader:pull()
  if self.chunk then
    local rest=self.chunk:sub(self.pos)
    self.chunk=nil
    if #rest>0 then return rest end
  end
  if self.file then
    tick()
    local data,reason=self.file:read(65536)
    if reason then error({shell=reason},0) end
    return data
  end
  while coroutine.status(self.co)~='dead' do
    self.started=true
    local ok,v=coroutine.resume(self.co)
    if not ok then
      if type(v)=='table' and v.exit then return end
      error(v,0)
    end
    if coroutine.status(self.co)~='dead' and v and #v>0 then return v end
  end
end
function Reader:line(delim,limit)
  local parts={}
  while true do
    if not self.chunk then self.chunk,self.pos=self:pull(),1 end
    if not self.chunk then return table.concat(parts),false end
    local j=self.chunk:find(delim or '\n',self.pos,true)
    if limit then
      local available=(j or #self.chunk+1)-self.pos
      if available>=limit then
        parts[#parts+1]=self.chunk:sub(self.pos,self.pos+limit-1)
        self.pos=self.pos+limit
        return table.concat(parts),true
      end
      limit=limit-available
    end
    if j then
      parts[#parts+1]=self.chunk:sub(self.pos,j-1)
      self.pos=j+1
      return table.concat(parts),true
    end
    parts[#parts+1]=self.chunk:sub(self.pos)
    self.chunk=nil
  end
end
function Reader:records()
  local i=0
  return function()
    local l,nl=self:line()
    if nl or #l>0 then i=i+1 return i,l,nl end
  end
end
function Reader:all()
  local t={}
  for s in self.pull,self do t[#t+1]=s end
  return table.concat(t)
end
local streaming={sort=true,sed=true,cut=true,awk=true,head=true,read=true,cat=true,tr=true,grep=true,egrep=true,fgrep=true,
  echo=true,printf=true,yes=true,['true']=true,['false']=true,[':']=true}
-- True builtins have no path. Every other command of ours answers as the program it stands for: /usr/bin/<name>, also with the other usual folders in front, as long as no real file is there.
local BUILTIN, SPECIAL, TWIN, FOLDER = {}, {}, {}, {}
for w in ('. : break continue eval exec exit export readonly return set shift times trap unset'):gmatch('%S+') do BUILTIN[w] = true SPECIAL[w] = true end
for w in ('[ alias bg cd chdir command echo false fc fg getopts hash jobs kill local printf pwd read test true type ulimit umask unalias wait (( let source declare typeset shopt mapfile readarray builtin'):gmatch('%S+') do BUILTIN[w] = true end
for w in ('[ echo false kill printf pwd test true'):gmatch('%S+') do TWIN[w] = true end          -- builtins that are programs too
for w in ('/bin/ /sbin/ /usr/bin/ /usr/sbin/ /usr/local/bin/'):gmatch('%S+') do FOLDER[w] = true FOLDER['/var/jb' .. w] = true end
local function ours(path)                                               -- "/bin/sed" -> "sed" when that is a command of ours and not a file
  local dir, name = path:match('^(/.*/)([^/]+)$')
  if dir and FOLDER[dir] and C[name] and (not BUILTIN[name] or TWIN[name]) and not attr(path, 'mode') then return name end
end
local function program(name)                                            -- the path `which` prints
  if name:find('/', 1, true) then
    if ours(name) or attr(name, 'mode') == 'file' and file.is_executable(name) then return name end
  elseif C[name] and (not BUILTIN[name] or TWIN[name]) then return N.which(name) or '/usr/bin/' .. name
  elseif name ~= '' then return (N.which(name)) end
end
local function external(st, argv, input, out, err)
  local prog, e, c = N.which(argv[1]) if not prog then
    err((st.bash and 'bash: line 1: ' or 'sh: 1: ')..argv[1]..(st.bash and ': command not found\n' or ': not found\n'))
    return 127
  end
  local ir, iw = N.pipe() local r, w = N.pipe() local er, ew = N.pipe() if not er then err('cannot create pipes\n') return 126 end
  local env = {} for _, l in ipairs(N.environ()) do local k, v = l:match('^([^=]*)=(.*)$') if k then env[k] = v end end for k, v in next, st.var do env[k] = v end
  local pid pid, e = N.spawn(prog, argv, { stdin = ir, stdout = w, stderr = ew, env = env }) N.close(ir) N.close(w) N.close(ew)
  if not pid then N.close(iw) N.close(r) N.close(er) err(argv[1] .. ': ' .. e .. '\n') return 126 end
  local o, x, late = N.capture(r, er, left() and math.max(0, left()) / 1000, iw, input) out(o) err(x) if late then N.kill_group(pid, 9, true) end
  local how, code = N.wait(pid) if late then error({ late = true }, 0) end return how == 'signal' and 128 + code or code
end
local function call(st, argv, input, out, err, plain)                          -- one command with its arguments -> exit code
  tick()
  local body=not plain and st.funcs[argv[1]]
  if body then
    if st.depth>=40 then return 1 end
    local args,locals=st.args,st.locals
    st.args,st.locals,st.depth={table.unpack(argv,2)},{},st.depth+1
    local ok,c=pcall(run_list,st,body,input,out,err)
    for k,v in pairs(st.locals) do st.var[k]=v[1] end
    st.args,st.locals,st.depth=args,locals,st.depth-1
    if ok then return c end
    if type(c)=='table' and c.ret then return c.ret end
    error(c,0)
  end
  local name=argv[1]:find('/',1,true) and ours(argv[1]) or argv[1]
  if type(input)=='table' and not streaming[name] then input=input:all() end
  if name:find('/',1,true) and file.is_executable(argv[1]) and attr(argv[1],'mode')=='file' then
    local script <close> = io.open(argv[1],'rb')
    if script and (script:read(64) or ''):match('^#!%s*/bin/bash%s') then
      return C.bash(st,{'bash',table.unpack(argv)},input,out,err) or 0
    end
  end
  local f = C[name]
  if not BUILTIN[name] then st.hashed[name]=true end
  if f then if TWIN[name] or name=='basename' then argv[1]=name end return f(st, argv, input, out, err) or 0 end return external(st, argv, input, out, err)
end
local function simple(st, node, input, out, err)
  local argv, saved = {}, nil
  for _, w in ipairs(node.words) do for _, a in ipairs(expand(st, w)) do argv[#argv + 1] = a end end
  for _, s in ipairs(node.set) do
    local name=s[1]
    if st.readonly[name] then error({shell=name..': is read only'},0) end
    local v=expand(st,s[2],true)
    if s[3] then
      local values={}
      for _,word in ipairs(s[3]) do
        for _,arg in ipairs(expand(st,word)) do values[#values+1]=arg end
      end
      st.arrays[name]=values v=values[1] or ''
    end
    if st.x and #argv==0 then err('+ '..name..'='..v..'\n') end
    if #argv > 0 then saved = saved or {} saved[#saved + 1] = { s[1], st.var[s[1]] } end st.var[s[1]] = v if #argv == 0 and os.getenv(s[1]) then N.setenv(s[1], v) end end
  if #argv == 0 then return 0 end
  if argv[1]=='exec' and argv[2] then
    table.remove(argv,1)
    error({exit=call(st,argv,input,out,err)},0)
  end
  if st.x then err('+ '..table.concat(argv,' ')..'\n') end
  local code = call(st, argv, input, out, err)
  if saved then for _, s in ipairs(saved) do st.var[s[1]] = s[2] end end
  return code
end
local targets=setmetatable({},{__mode="k"})
local function exec(st, node, input, out, err)
  local saved, cursor=st.fds,st.cursor
  local fd=setmetatable({[0]={data=input,cursor=cursor},[1]=out,[2]=err},{__index=saved})
  if not saved and st.persist then
    for k,v in pairs(st.persist) do fd[k]=v end
  end
  local guard <close> = setmetatable({}, {__close=function(files)
    st.fds,st.cursor=saved,cursor
    for _,f in ipairs(files) do f:close() end
  end})
  for _,r in ipairs(node.redir) do
    if r.dup then
      local v=fd[r.to]
      if r.to=='-' then v=false
      elseif not v or r.read and type(v)~='table' or not r.read and type(v)~='function' then
        err('sh: '..tostring(r.to)..': Bad file descriptor\n') return 1
      end
      fd[r.dup]=v
    else
      local name=expand(st,r.file,true)
      if r.mode=='string' or r.mode=='doc' or r.mode=='r' then
        local s=name
        if r.mode=='string' then s=s..'\n'
        elseif r.mode=='doc' then
          if r.file[1].interpolate then s=expand(st,lex(s,true),true) end
        else
          local e
          if name=='/dev/null' then s='' else s,e=file.reads(name) end
          if not s then
            local reason=e and e:match('[^:]*$'):gsub('^%s+','') or 'No such file'
            err('sh: 1: cannot open '..name..': '..reason:gsub(' or directory$','')..'\n')
            return 2
          end
        end
        fd[r.fd]={data=s,cursor={pos=1}}
      else
        local put=function() end
        if name~='/dev/null' then
          if st.C and not r.force and r.mode=='w' and attr(name,'mode')=='file' then
            err('sh: 1: cannot create '..name..': File exists\n') return 2
          end
          local f,e=io.open(name,r.mode=='a' and 'ab' or 'wb')
          if not f then err('sh: '..tostring(e)..'\n') return 1 end
          guard[#guard+1]=f
          put=function(s) if s~='' then f:write(s) end end
          targets[put]=name
        end
        if r.fd==-1 then fd[1],fd[2]=put,put else fd[r.fd]=put end
      end
    end
  end
  if node.kind=='simple' and #node.words==1 and node.words[1][1].text=='exec' then
    local persistent={}
    for k,v in pairs(st.persist or {}) do persistent[k]=v end
    for _,r in ipairs(node.redir) do
      local key=r.dup or r.fd
      if key==-1 then persistent[1],persistent[2]=fd[1],fd[2] else persistent[key]=fd[key] end
    end
    st.persist=persistent
    for i=#guard,1,-1 do
      local handle=table.remove(guard)
      handle:setvbuf('no')
      st.handles[#st.handles+1]=handle
    end
    return 0
  end
  st.fds=fd
  if type(fd[0])=='table' then input,st.cursor=fd[0].data,fd[0].cursor else input='' end
  local function discard() end
  out,err=fd[1] or discard,fd[2] or discard
  local code = 0
  if node.kind=='conditional' then
    local group,done,args=true,false,{'test'}
    local function test()
      local neg=args[2]=='!'
      if neg then table.remove(args,2) end
      local x,op,y=args[2],args[3],args[4]
      local hit
      if op=='=~' and y then
        local re=N.shell_regex(y,true)
        if not re then return nil end
        hit=re(x)~=nil
      elseif (op=='==' or op=='=' or op=='!=') and y then
        hit=(x:match(to_pattern(y))~=nil)~=(op=='!=')
      else hit=(C.test(st,args,input,out,err) or 0)==0 end
      return hit~=neg
    end
    for j=1,#node.parts+1 do
      local w=node.parts[j] or {op='||'}
      if w.op=='&&' or w.op=='||' then
        if group and not done then group=test() end
        if group==nil then return 2 end
        if w.op=='||' then done,group=done or group,true end
        args={'test'}
      elseif not done and group then args[#args+1]=w.op or expand(st,w,true) end
    end
    code=done and 0 or 1
  elseif node.kind=='function' then st.funcs[node.name]=node.body
  elseif node.kind=='case' then
    local x=expand(st,node.subject,true)
    for _,arm in ipairs(node.arms) do
      local hit=false
      for _,w in ipairs(arm) do
        local parts={}
        for _,part in ipairs(w) do
          local v=expand(st,{part},true)
          parts[#parts+1]=part.quoted and v:gsub('[%*%?%[\\]', '\\%0') or v
        end
        if x:match(to_pattern(table.concat(parts))) then hit=true break end
      end
      if hit then code=run_list(st,arm.body,input,out,err) break end
    end
  elseif node.kind == 'simple' then code = simple(st, node, input, out, err)
  elseif node.kind == 'group' then code = run_list(st, node.body, input, out, err)
  elseif node.kind == 'sub' then local sub=child(st) local dir = lfs.currentdir() local ok, c = pcall(run_list, sub, node.body, input, out, err) lfs.chdir(dir) if not ok then if type(c) == 'table' and c.exit then c = c.exit else error(c, 0) end end code = c
  elseif node.kind == 'if' then local done for _, a in ipairs(node.arms) do if run_list(st, a[1], input, out, err,true) == 0 then code = run_list(st, a[2], input, out, err) done = true break end end if not done and node.other then code = run_list(st, node.other, input, out, err) end
  elseif node.kind == 'while' then while (run_list(st, node.cond, input, out, err,true) == 0) ~= node.neg do sys.msleep(0) local ok, c = pcall(run_list, st, node.body, input, out, err) if ok then code = c elseif type(c) == 'table' and c.loop then if c.levels>1 then c.levels=c.levels-1 error(c,0) end code = 0 if c.loop == 'break' then break end else error(c, 0) end end
  elseif node.kind == 'for' then local all = {} for _, w in ipairs(node.words) do for _, a in ipairs(expand(st, w)) do all[#all + 1] = a end end
    for _, a in ipairs(all) do st.var[node.name] = a local ok, c = pcall(run_list, st, node.body, input, out, err) if ok then code = c elseif type(c) == 'table' and c.loop then if c.levels>1 then c.levels=c.levels-1 error(c,0) end code = 0 if c.loop == 'break' then break end else error(c, 0) end end
  end
  return code
end
C.yes=function(_,a,_,out)
  local line=(a[2] and table.concat(a,' ',2) or 'y')..'\n'
  local block=line:rep(math.max(1,8192//#line))
  while true do tick() out(block) end
end
local function pipeline(st,nodes,input,out,err)
  local dir=lfs.currentdir()
  st=child(st)
  local readers,statuses={},{}
  local data=input
  for k=1,#nodes-1 do
    local node,source=nodes[k],data
    local sub=child(st) sub.cursor={pos=1}
    local co=coroutine.create(function()
      statuses[k]=exec(sub,node,source,coroutine.yield,err)
      return statuses[k]
    end)
    limits[co]=limits[coroutine.running()]
    data=setmetatable({co=co},Reader)
    readers[k]=data
  end
  local cursor=st.cursor
  st.cursor={pos=1}
  local ok,code=pcall(exec,st,nodes[#nodes],data,out,err)
  st.cursor=cursor
  for k=#readers,1,-1 do
    local co=readers[k].co
    if coroutine.status(co)=='suspended' then
      -- Start commands with side effects even if the consumer ignored stdin.
      if not readers[k].started and ok then
        local success,v=coroutine.resume(co)
        if not success and not (type(v)=='table' and v.exit) then ok,code=false,v end
      end
      coroutine.close(co)
    end
    if st.pipefail and code==0 and statuses[k] then code=statuses[k] end
  end
  lfs.chdir(dir)
  if not ok then error(code,0) end
  return code
end
function run_list(st, l, input, out, err, condition)
  local code = 0
  for index, e in ipairs(l) do
    if not (e.join == '&&' and code ~= 0 or e.join == '||' and code == 0) then
      if e.back then
        local sub=setmetatable({jobs={},background=true,var=setmetatable({},{__index=st.var})},{__index=st})
        local job={co=coroutine.create(function() sub.background=coroutine.running() return run_list(sub,{{pipe=e.pipe}},'',out,err) end)}
        limits[job.co]=limits[coroutine.running()]
        st.jobs[#st.jobs+1]=job
        st.lastjob=#st.jobs
        local ok,value=coroutine.resume(job.co)
        if not ok and type(value)=='table' and value.late then error(value,0) end
        job.value=value
        code=0
      elseif #e.pipe==1 then code=exec(st,e.pipe[1],input,out,err)
      else code=pipeline(st,e.pipe,input,out,err) end
      if e.pipe.neg then code = code == 0 and 1 or 0 end st.code = code
      local nextcmd=l[index+1]
      if st.e and code~=0 and not condition and not e.pipe.neg and
        not (nextcmd and (nextcmd.join=='&&' or nextcmd.join=='||')) then error({exit=code},0) end
    end
  end
  return code
end
function S.run(cmd, input, zero, args, bash)                                               -- -> exit code, stdout, stderr
  local o, e, dir = {}, {}, lfs.currentdir()
  local handles <close> = setmetatable({},{__close=function(list)
    for _,handle in ipairs(list) do handle:close() end
  end})
  local st = { hashed={}, arrays={},readonly={}, handles=handles,bash=bash, jobs={}, cursor={pos=1}, zero=zero, args=args or {}, funcs={}, var = {}, code = 0, depth = 0 } st.err = function(s) e[#e + 1] = s end
  local ok, code = pcall(function() return run_list(st, parse(cmd,bash), input, function(s) o[#o + 1] = s end, st.err) end)
  if st.onexit and (ok or type(code)=='table' and code.exit) then
    st.code=ok and code or code.exit
    local success,result=pcall(run_list,st,st.onexit,input,function(s) o[#o+1]=s end,st.err)
    if not success then ok,code=false,result end
  end
  for _,job in ipairs(st.jobs) do
    if coroutine.status(job.co)=='suspended' then coroutine.close(job.co) end
  end
  lfs.chdir(dir)
  if not ok then if type(code) == 'table' and code.late then code.out, code.err = table.concat(o), table.concat(e) error(code, 0) elseif type(code) == 'table' and code.exit then code = code.exit elseif type(code) == 'table' and code.shell then local msg=code.shell
    if msg:match('^unexpected end') then msg='Syntax error: Unterminated quoted string'
    elseif msg:match('^syntax error near') then
      local token=msg:match("`(.*)'$")
      msg='Syntax error: '..(token=='end of file' and 'end of file' or '"'..token..'"')..' unexpected'
    end
    e[#e + 1] = 'sh: 1: ' .. msg .. '\n' code = 2 else error(code, 0) end end
  return code & 255, table.concat(o), table.concat(e)
end

-- ---------- commands ----------
local function opts(argv, with)                                          -- "-rf", "-n 5", "-n5", "--": flags and operands; with: letters that take a value
  local f, a, k = {}, {}, 2
  while argv[k] do
    local s = argv[k]
    if s == '--' then for i = k + 1, #argv do a[#a + 1] = argv[i] end break end
    if s:match('^%-%-%a') then f[s:sub(3):match('^[^=]*')] = s:match('=(.*)$') or true
    elseif s:match('^%-[^%-%s]') and not s:match('^%-%d') or with and with.num and s:match('^%-%d+$') then
      if with and with.num and s:match('^%-%d+$') then f[with.num] = s:sub(2)
      else local i = 2 while i <= #s do local c = s:sub(i, i) if with and with[c] then local v = s:sub(i + 1) if v == '' then k = k + 1 v = argv[k] end f[c] = v break end f[c] = true i = i + 1 end end
    else a[#a + 1] = s end
    k = k + 1
  end
  return f, a
end
local function why(e) return tostring(e):gsub('^.-: (%u[^:]*)$', '%1') end
local function each_input(argv0, a, input, err, fn)                      -- files, "-" or stdin
  local code = 0 if #a == 0 then fn(input, nil) end
  for _,p in ipairs(a) do
    tick()
    local stream=(argv0=='grep' or argv0=='sort' or argv0=='sed') and p~='-' and attr(p,'mode')=='file'
    local handle <close> = stream and io.open(p,'rb') or nil
    local s,e
    if p=='-' then s=input
    elseif handle then s=setmetatable({file=handle},Reader)
    else s,e=file.reads(p) end
    if s then fn(s,p)
    else
      err(argv0..': '..p..': '..(e=='Not a file' and 'Is a directory' or 'No such file or directory')..'\n')
      code=1
    end
  end
  return code
end
local function lines(s) local t = {} for l in (s:sub(-1) == '\n' and s or s == '' and '' or s .. '\n'):gmatch('([^\n]*)\n') do t[#t + 1] = l end return t end
C[':'] = function() end C['true'] = C[':'] C['false'] = function() return 1 end
local function escapes(s,bash)
  local stop=false
  local map={['\\']='\\',n='\n',r='\r',t='\t',a='\a',b='\b',f='\f',v='\v',e='\27'}
  s=s:gsub('\\(.)([0-7]?[0-7]?[0-7]?)',function(c,n)
    if c=='c' then stop=true return '\\c' end
    if c=='0' then return string.char((tonumber(n,8) or 0)%256) end
    if c=='e' and not bash then return end
    if map[c] then return map[c]..n end
  end)
  return stop and s:match('^(.-)\\c') or s,stop
end
C.echo=function(st,a,_,out)
  local k,nl,esc=2,'\n',not st.bash
  if st.bash then
    while a[k] and a[k]:match('^%-[neE]+$') do
      for flag in a[k]:gmatch('%a') do
        if flag=='n' then nl='' else esc=flag=='e' end
      end
      k=k+1
    end
  elseif a[k]=='-n' then k,nl=3,'' end
  local s,stop=table.concat(a,' ',k)
  if esc then s,stop=escapes(s,st.bash) end
  out(s..(stop and '' or nl))
end
C.printf = function(_, a, _, out, err)
  local f = a[2] if not f then err('printf: usage: printf format [arguments]\n') return 2 end local k = 3
  repeat local start = k local stop=false local s = f:gsub('\\([0-7][0-7]?[0-7]?)', function(o) return string.char(tonumber(o, 8) & 255) end):gsub('\\x(%x%x?)', function(h) return string.char(tonumber(h, 16)) end):gsub('\\([\\nrtabfve"])', { ['\\'] = '\1', n = '\n', r = '\r', t = '\t', a = '\a', b = '\b', f = '\f', v = '\v', e = '\27', ['"'] = '"' })
    s = s:gsub('%%([%-%+ 0#]*%*?%d*%.?%*?%d*)([%a%%])', function(m, c) if c == '%' then return '%' end if m:find('*',1,true) then
        m=m:gsub('%.?%*',function(field)
          local n=math.tointeger(a[k]) or 0 k=k+1
          if #field==2 then return n<0 and '' or '.'..n end
          return tostring(n)
        end)
      end
      local v = a[k] k = k + 1
      if c=='q' then return (v or '')=='' and "''" or (v:gsub('([^%w_./%-])','\\%1')) end
      if c=='b' then v,stop=escapes(v or '',true) end
      if c == 's' or c == 'b' then return ('%' .. m .. 's'):format(v or '') elseif c == 'c' then return ('%'..m..'c'):format((v or ''):byte() or 0) elseif c:find('[dixXou]') then return ('%' .. m .. (c=='i' and 'd' or c)):format(math.tointeger(tonumber(v or 0)) or 0) elseif c:find('[feEgG]') then return ('%' .. m .. c):format(tonumber(v or 0) or 0) end end)
    out((s:gsub('\1', '\\')))
  until stop or k > #a or k == start
end
C.let=function(st,a)
  local result
  for i=2,#a do result=arith(st,a[i]) end
  return tonumber(result)==0 and 1 or 0
end
C['((']=function(st,a) return tonumber(arith(st,a[2]))==0 and 1 or 0 end
C.trap=function(st,a)
  if a[3]~='EXIT' and a[3]~='0' then return 1 end
  st.onexit=nil
  if a[2]~='-' then st.onexit=parse(a[2]) end
end
-- What a name is, in the words of dash; short: only what `command -v` prints. nil = nothing of that name.
local KEYWORD={} for w in ('! { } case do done elif else esac fi for if in then until while'):gmatch('%S+') do KEYWORD[w]=true end
local function describe(st,n,short)
  if KEYWORD[n] or st.bash and n=='[[' then return short and n or n..' is a shell keyword' end
  if st.funcs[n] then return short and n or n..(st.bash and ' is a function' or ' is a shell function') end
  if BUILTIN[n] then return short and n or n..(SPECIAL[n] and not st.bash and ' is a special shell builtin' or ' is a shell builtin') end
  local p=program(n)
  if not p then return end
  local seen=st.hashed[n]
  st.hashed[n]=true
  return short and p or seen and not n:find('/',1,true) and n..(st.bash and ' is hashed ('..p..')' or ' is a tracked alias for '..p) or n..' is '..p
end
C.type=function(st,a,_,out,err)
  local code,k,mode=0,2,nil
  while a[k] and a[k]:match('^%-[atpP]+$') do mode=a[k]:match('[tpP]') k=k+1 end      -- dash has no options here; -t is known from bash
  for i=k,#a do
    local n=a[i]
    local text=describe(st,n)
    if not text then
      code=st.bash and 1 or 127
      if not mode then if st.bash then err('bash: line 1: type: '..n..': not found\n') else out(n..': not found\n') end end
    elseif mode=='t' then out((text:match('keyword$') or text:match('function$') or BUILTIN[n] and 'builtin' or 'file')..'\n')
    elseif mode then local p=program(n) if p and not BUILTIN[n] then out(p..'\n') end
    else out(text..'\n') end
  end
  return code
end
C.exit = function(st, a) error({ exit = math.tointeger(tonumber(a[2] or st.code)) or 2 }, 0) end
C['break'] = function(_,a) error({ levels=tonumber(a[2]) or 1, loop = 'break' }, 0) end C.continue = function(_,a) error({ levels=tonumber(a[2]) or 1, loop = 'continue' }, 0) end
C.cd = function(st, a, _, _, err) local d = a[2] or getvar(st, 'HOME') or '/' local ok = lfs.chdir(d) if not ok then err('cd: ' .. d .. ': No such file or directory\n') return 1 end end
C.pwd = function(_, _, _, out) out(lfs.currentdir() .. '\n') end
C.readonly=function(st,a)
  for i=2,#a do
    local name,v=a[i]:match('^([%a_][%w_]*)=(.*)$')
    if name then st.var[name]=v else name=a[i] end
    st.readonly[name]=true
  end
end
C.export = function(st, a) for k = 2, #a do local n, v = a[k]:match('^([%a_][%w_]*)=?(.*)$') if n then if a[k]:find('=', 1, true) then st.var[n] = v end N.setenv(n, st.var[n] or '') end end end
C.unset = function(st, a) if a[2]=='-f' then for i=3,#a do st.funcs[a[i]]=nil end return end for k = 2, #a do st.var[a[k]] = nil if os.getenv(a[k]) then N.setenv(a[k], nil) end end end
C.env = function(st, _, _, out) for _, l in ipairs(N.environ()) do out(l .. '\n') end end
C.set=function(st,a)
  local i=2
  while a[i] do
    if a[i]=='--' then st.args={table.unpack(a,i+1)} return end
    local sign,flags=a[i]:match('^([+-])(.+)$')
    if not sign then st.args={table.unpack(a,i)} return end
    if flags=='o' and a[i+1]=='pipefail' then st.pipefail=sign=='-' i=i+1
    else for key in flags:gmatch('[euxfC]') do st[key]=sign=='-' end end
    i=i+1
  end
end
C.getopts=function(st,a)
  if not a[3] then return 2 end
  local spec,name=a[2],a[3]
  local args=a[4] and {table.unpack(a,4)} or st.args
  local index=math.tointeger(st.var.OPTIND or 1) or 1
  local word=args[index]
  if not word or not word:match('^%-.') or word=='--' then
    if word=='--' then index=index+1 end
    st.var.OPTIND=tostring(index) st.var[name]='?' return 1
  end
  local pos=st.optpos or 2
  local flag=word:sub(pos,pos)
  local j=spec:find(flag,1,true)
  st.var.OPTARG=nil
  if not j or flag==':' then st.var[name]='?' st.var.OPTARG=flag
  else
    st.var[name]=flag
    if spec:sub(j+1,j+1)==':' then
      if pos<#word then st.var.OPTARG=word:sub(pos+1)
      elseif args[index+1] then index=index+1 st.var.OPTARG=args[index]
      else st.var[name]=spec:sub(1,1)==':' and ':' or '?' st.var.OPTARG=flag end
      pos=#word
    end
  end
  if pos>=#word then index=index+1 st.optpos=nil else st.optpos=pos+1 end
  st.var.OPTIND=tostring(index)
end
C.shift=function(st,a)
  local n=math.tointeger(a[2] or 1)
  if not n or n<0 or n>#st.args then return 1 end
  st.args={table.unpack(st.args,n+1)}
end
C['local']=function(st,a)
  if not st.locals then return 1 end
  for i=2,#a do
    local k,v=a[i]:match('^([%w_]+)=?(.*)$')
    if not k then return 1 end
    st.locals[k]=st.locals[k] or {st.var[k]} st.var[k]=v
  end
end
C['return']=function(st,a) error({ret=tonumber(a[2]) or st.code},0) end
C.eval=function(st,a,input,out,err) return run_list(st,parse(table.concat(a,' ',2)),input,out,err) end
C.source=function(st,a,input,out,err)
  local src=a[2] and file.reads(a[2])
  if not src or st.depth>=40 then return 1 end
  local old=st.args
  if a[3] then st.args={table.unpack(a,3)} end
  st.depth=st.depth+1
  local ok,c=pcall(run_list,st,parse(src),input,out,err)
  st.args,st.depth=old,st.depth-1
  if ok then return c end
  if type(c)=='table' and c.ret then return c.ret end
  error(c,0)
end
C['.']=C.source
C.read=function(st,a,input)
  input=input or ''
  local f,names=opts(a,{n=true,d=true,p=true,t=true})
  local delim=f.d=='' and '\0' or (f.d or '\n'):sub(1,1)
  local limit=math.tointeger(f.n)
  if f.n and (not limit or limit<0) then return 2 end
  local line,j
  if type(input)=='table' then line,j=input:line(delim,limit)
  else
    local p=st.cursor.pos
    j=input:find(delim,p,true)
    if limit and limit<=(j or #input+1)-p then
      line=input:sub(p,p+limit-1) st.cursor.pos=p+limit j=true
    else
      st.cursor.pos=(j or #input)+1
      line=input:sub(p,(j or #input+1)-1)
    end
  end
  local i=1
  a=names
  if not f.r then line=line:gsub('\\(.)','%1') end
  if not a[i] then st.var.REPLY=line
  else
    local sep=getvar(st,'IFS') or ' \t\n'
    local ws=sep==' \t\n'
    if ws then line=line:match('^%s*(.-)%s*$') end
    local m=ws and '%s+' or '['..sep:gsub('%W','%%%0')..']'
    local pos=1
    for k=i,#a do
      local b,e
      if k<#a and sep~='' then b,e=line:find(m,pos) end
      st.var[a[k]]=line:sub(pos,(b or #line+1)-1)
      pos=(e or #line)+1
    end
  end
  return j and 0 or 1
end
C.test = function(st, a, _, _, err)
  local t = { table.unpack(a, 2) } if a[1] == '[' then if t[#t] ~= ']' then err("[: missing `]'\n") return 2 end t[#t] = nil end
  if not st.bash and #t==3 and t[2]=='==' then
    err('sh: 1: '..a[1]..': '..t[1]..': unexpected operator\n') return 2
  end
  local un = { ['-e'] = function(p) return attr(p, 'mode') or ours(p) end, ['-f'] = function(p) return file.is_file(p) or ours(p)~=nil end, ['-d'] = file.is_dir, ['-L'] = file.is_symlink, ['-h'] = file.is_symlink, ['-r'] = function(p) return file.is_readable(p) or ours(p)~=nil end, ['-w'] = file.is_writable, ['-x'] = function(p) return file.is_executable(p) or ours(p)~=nil end, ['-s'] = function(p) return (attr(p, 'size') or 0) > 0 or ours(p)~=nil end, ['-z'] = function(s) return s == '' end, ['-n'] = function(s) return s ~= '' end }
  local num = { ['-eq'] = function(x, y) return x == y end, ['-ne'] = function(x, y) return x ~= y end, ['-lt'] = function(x, y) return x < y end, ['-le'] = function(x, y) return x <= y end, ['-gt'] = function(x, y) return x > y end, ['-ge'] = function(x, y) return x >= y end }
  if #t==3 then
    local x,op,y=t[1],t[2],t[3]
    if op=='-nt' or op=='-ot' or op=='-ef' then
      local a,b=attr(x),attr(y)
      if not a or not b then return 1 end
      local yes=op=='-nt' and a.modification>b.modification or op=='-ot' and a.modification<b.modification
        or op=='-ef' and a.dev==b.dev and a.ino==b.ino
      return yes and 0 or 1
    end
    if op=='<' or op=='>' then return (op=='<' and x<y or op=='>' and x>y) and 0 or 1 end
    if num[op] and (not math.tointeger(x) or not math.tointeger(y)) then
      err('sh: 1: '..a[1]..': Illegal number: '..(not math.tointeger(x) and x or y)..'\n') return 2
    end
  end
  for flag,kind in pairs({['-p']='named pipe',['-S']='socket',['-b']='block device',['-c']='char device'}) do
    un[flag]=function(p) return attr(p,'mode')==kind end
  end
  local i, orx = 1, nil
  local function prim()
    if t[i] == '!' then i = i + 1 return not prim() end if t[i] == '(' then i = i + 1 local v = orx() i = i + 1 return v end
    local op = t[i + 1] if op == '=' or op == '==' then i = i + 3 return t[i - 3] == t[i - 1] elseif op == '!=' then i = i + 3 return t[i - 3] ~= t[i - 1] elseif num[op or 0] and t[i + 2] then i = i + 3 return num[op](tonumber(t[i - 3]) or 0, tonumber(t[i - 1]) or 0) end
    if un[t[i] or 0] and t[i + 1] then i = i + 2 return un[t[i - 2]](t[i - 1]) and true or false end i = i + 1 return (t[i - 1] or '') ~= ''
  end
  local function andx() local v = prim() while t[i] == '-a' do i = i + 1 local w = prim() v = v and w end return v end
  function orx() local v = andx() while t[i] == '-o' do i = i + 1 local w = andx() v = v or w end return v end
  return orx() and 0 or 1
end C['['] = C.test
C.wait=function(st,a)
  local function finish(job)
    while coroutine.status(job.co)~='dead' do
      tick()
      local delay=job.value-N.mach_ms()
      if delay>0 then sys.msleep(math.min(delay,left() or delay)) tick() end
      local ok,v=coroutine.resume(job.co)
      if not ok and type(v)=='table' and v.late then error(v,0) end
      job.value=v
    end
    return type(job.value)=='table' and job.value.exit or tonumber(job.value) or 1
  end
  if a[2] then
    local job=st.jobs[tonumber(a[2])]
    if not job then return 127 end
    return finish(job)
  end
  for _,job in ipairs(st.jobs) do finish(job) end
end
C.sleep = function(st, a) local s = 0 for k = 2, #a do local n, u = a[k]:match('^([%d%.]+)([smhd]?)$') s = s + (tonumber(n) or 0) * (({ m = 60, h = 3600, d = 86400 })[u] or 1) end s = s * 1000 if st.background and st.background==coroutine.running() then coroutine.yield(N.mach_ms()+s) return end local l = left() if l and s >= l then sys.msleep(math.max(0, l)) tick() end sys.msleep(s) end
C.cat = function(_, a, input, out, err) local _, f = opts(a)
  if type(input)=='table' then
    if #f==0 then for s in input.pull,input do out(s) end return end
    input=input:all()
  end
  local target=targets[out] and attr(targets[out])
  if not target then return each_input('cat',f,input,err,out) end
  local status=0
  for _,name in ipairs(f) do
    local info=attr(name)
    if info and info.mode=='file' and info.ino==target.ino and info.dev==target.dev then
      err('cat: '..name..': input file is output file\n') status=1
    end
  end
  if status==1 then return status end
  return each_input('cat',f,input,err,out)
end
local function account(id,group)
  if id==0 then return group and 'wheel' or 'root' end
  return id==501 and 'mobile' or tostring(id)
end
C.ls = function(_, argv, _, out, err)
  local f, a = opts(argv) local code = 0 if #a == 0 then a[1] = '.' end
  local function listing(names,dir)
    local rows,widths,blocks={},{0,0,0,0},0
    for _,name in ipairs(names) do
      if not f.l and not f.n then out(name..'\n')
      else
        local path=dir and dir..'/'..name or name
        local s=sattr(path)
        if s then
          local kind=({directory='d',link='l',socket='s',['named pipe']='p',
            ['char device']='c',['block device']='b'})[s.mode] or '-'
          local age=os.time()-s.modification
          local row={tostring(s.nlink),f.n and tostring(s.uid) or account(s.uid),
            f.n and tostring(s.gid) or account(s.gid,true),tostring(s.size),
            mode=kind..s.permissions,name=name..(s.target and ' -> '..s.target or ''),
            date=os.date((age>15778476 or age<0) and '%b %e  %Y' or '%b %e %H:%M',s.modification)}
          for i,v in ipairs(row) do widths[i]=math.max(widths[i],#v) end
          rows[#rows+1]=row
          blocks=blocks+(s.blocks or 0)
        end
      end
    end
    if dir and (f.l or f.n) then out('total '..math.ceil(blocks/2)..'\n') end
    for _,row in ipairs(rows) do
      for i,v in ipairs(row) do
        local pad=string.rep(' ',widths[i]-#v)
        row[i]=(i==1 or i==4) and pad..v or v..pad
      end
      out(row.mode..' '..table.concat(row,' ')..' '..row.date..' '..row.name..'\n')
    end
  end
  local function show(d, head) if head then out(d .. ':\n') end local l = {} for n in lfs.dir(d) do if f.a or (f.A and n ~= '.' and n ~= '..') or n:sub(1, 1) ~= '.' then l[#l + 1] = n end end
    if f.t then local m = {} for _, n in ipairs(l) do m[n] = sattr(d .. '/' .. n, 'modification') or 0 end table.sort(l, function(x, y) if m[x] == m[y] then return x < y end return m[x] > m[y] end) else table.sort(l) end
    if f.r then for i = 1, #l // 2 do l[i], l[#l + 1 - i] = l[#l + 1 - i], l[i] end end listing(l,d)
    if f.R then for _, n in ipairs(l) do local p = d .. '/' .. n if n ~= '.' and n ~= '..' and sattr(p, 'mode') == 'directory' then out('\n') show(p, true) end end end end
  local dirs,files = {},{} for _, p in ipairs(a) do local m = (f.l or f.n) and sattr(p,'mode') or attr(p, 'mode') or sattr(p, 'mode') if not m then err("ls: cannot access '"..p.."': No such file or directory\n") code = 2 elseif m == 'directory' and not f.d then dirs[#dirs + 1] = p else files[#files+1]=p end end
  table.sort(files)
  listing(files)
  for i, d in ipairs(dirs) do if i > 1 or #files>0 then out('\n') end local ok, e = pcall(show, d, #a > 1 or f.R) if not ok then err('ls: ' .. d .. ': ' .. why(e) .. '\n') code = 1 end end return code
end
C.mkdir = function(_, argv, _, _, err) local f, a = opts(argv, { m = true }) local code = 0 for _, p in ipairs(a) do local ok, e if f.p then ok, e = file.mkdir_p(p) else ok, e = lfs.mkdir(p) end if ok and f.m then sys.lchmod(p, tonumber(f.m, 8)) end if not ok then err('mkdir: ' .. p .. ': ' .. why(e) .. '\n') code = 1 end end return code end
C.rmdir = function(_, argv, _, _, err) local _, a = opts(argv) local code = 0 for _, p in ipairs(a) do local ok, e = lfs.rmdir(p) if not ok then err('rmdir: ' .. p .. ': ' .. e .. '\n') code = 1 end end return code end
C.rm = function(_, argv, _, _, err) local f, a = opts(argv) local code = 0 for _, p in ipairs(a) do local m = p ~= '' and sattr(p, 'mode') local bad
    if not m then if not f.f or p == '' then bad = 'No such file or directory' end elseif m == 'directory' and not (f.r or f.R) then bad = 'is a directory' else local ok, e = file.remove(p) if not ok then bad = why(e) end end
    if bad then err('rm: ' .. p .. ': ' .. bad .. '\n') code = 1 end end return code end
local function copier(name, act) return function(_, argv, _, _, err)
  local f, a = opts(argv) local code, dst = 0, a[#a] if #a < 2 then err(name .. ': missing file operand\n') return 1 end a[#a] = nil local into = attr(dst, 'mode') == 'directory'
  if #a > 1 and not into then err(name .. ': ' .. dst .. ' is not a directory\n') return 1 end
  for _, p in ipairs(a) do local m = sattr(p, 'mode') local to = into and dst:gsub('(.)/+$', '%1') .. '/' .. file.name(p) or dst local ok, e
    if not m then e = 'No such file or directory' elseif name == 'cp' and m == 'directory' and not (f.r or f.R or f.a) then e = 'is a directory (not copied)'
    elseif f.n and sattr(to, 'mode') then ok = true elseif sattr(to, 'mode') == 'directory' and m == 'directory' and name == 'cp' then ok, e = act(p, to, 'om') else ok, e = act(p, to, sattr(to, 'mode') and 'o' or nil) end
    if not ok then err(name .. ': ' .. p .. ': ' .. why(e) .. '\n') code = 1 end end return code end end
C.cp, C.mv = copier('cp', function(...) return file.copy(...) end), copier('mv', function(...) return file.move(...) end)
C.ln = function(_, argv, _, _, err) local f, a = opts(argv) local from, to = a[1], a[2] or a[1] and file.name(a[1]) if not from then err('ln: missing file operand\n') return 1 end if attr(to, 'mode') == 'directory' and not f.n then to = to .. '/' .. file.name(from) end if f.f and sattr(to, 'mode') and sattr(to, 'mode') ~= 'directory' then os.remove(to) end local ok, e = lfs.link(from, to, f.s == true) if not ok then err('ln: ' .. to .. ': ' .. e .. '\n') return 1 end end
C.touch = function(_, argv, _, _, err) local _, a = opts(argv) local code = 0 for _, p in ipairs(a) do local ok, e if attr(p, 'mode') then ok, e = lfs.touch(p) else local h h, e = io.open(p, 'ab') ok = h if h then h:close() end end if not ok then err('touch: ' .. tostring(e) .. '\n') code = 1 end end return code end
C.chmod = function(_, argv, _, _, err)
  local a, rec = {}, false for k = 2, #argv do if argv[k] == '-R' then rec = true else a[#a + 1] = argv[k] end end local spec, code = table.remove(a, 1), 0
  local function mode(p) local n = spec and spec:match('^[0-7]+$') and tonumber(spec, 8) if n then return n end local m = N.str_mode(attr(p, 'permissions') or '---------')
    for who, op, what in (spec or ''):gmatch('([ugoa]*)([%+%-=])([rwxX]*)') do if who == '' then who = 'a' end local bits = 0 for i, c in ipairs { 'r', 'w', 'x' } do if what:find(c) then bits = bits | (4 >> (i - 1)) end end
      for s, sh in next, { u = 6, g = 3, o = 0 } do if who:find(s) or who:find('a') then local b = bits << sh if op == '+' then m = m | b elseif op == '-' then m = m & ~b else m = m & ~(7 << sh) | b end end end end return m end
  local function go(p) local ok, e = sys.lchmod(p, mode(p)) if not ok then err('chmod: ' .. p .. ': ' .. tostring(e or 'failed') .. '\n') code = 1 end if rec and sattr(p, 'mode') == 'directory' then for n in lfs.dir(p) do if n ~= '.' and n ~= '..' then go(p .. '/' .. n) end end end end
  for _, p in ipairs(a) do if not sattr(p, 'mode') then err('chmod: ' .. p .. ': No such file or directory\n') code = 1 elseif rec and spec and spec:match('^[0-7]+$') then local ok, e = sys.lchmod_r(p, tonumber(spec, 8)) if not ok then err('chmod: ' .. tostring(e) .. '\n') code = 1 end else go(p) end end return code
end
C.chown = function(_, argv, _, _, err) local f, a = opts(argv) local who, code = table.remove(a, 1), 0 local u, g = (who or ''):match('^([^:%.]*)[:%.]?(.*)$') local ids = { root = 0, mobile = 501, wheel = 0, [''] = -1 } u, g = ids[u] or tonumber(u), ids[g] or tonumber(g)
  if not u or not g then err('chown: ' .. tostring(who) .. ': illegal owner\n') return 1 end for _, p in ipairs(a) do local ok, e if f.R then ok, e = sys.lchown_r(p, u, g) else ok, e = sys.lchown(p, u, g) end if not ok then err('chown: ' .. p .. ': ' .. tostring(e or 'failed') .. '\n') code = 1 end end return code end
local function ends(name, last) C[name] = function(_, argv, input, out, err) local f, a = opts(argv, { n = true, c = true, num = 'n' }) local n = tonumber((tostring(f.n or 10):gsub('^%-', ''))) or 10
  if type(input)=='table' then
    if #a==0 and not last then
      local left=math.tointeger(f.c or n)
      if not left then return 1 end
      while left>0 do
        local s=input:pull()
        if not s then break end
        if f.c then out(s:sub(1,left)) left=left-#s
        else
          local pos=0
          while left>0 do
            local j=s:find('\n',pos+1,true)
            if not j then break end
            pos=j left=left-1
          end
          out(left==0 and s:sub(1,pos) or s)
        end
      end
      return
    end
    input=input:all()
  end
  local first=true
  return each_input(name, a, input, err, function(s,p)
    if f.v or #a>1 and not f.q then
      out((first and '' or '\n')..'==> '..(p or 'standard input')..' <==\n')
      first=false
    end
    if f.c then local c = tonumber(f.c) or 0 return out(last and (c > 0 and s:sub(-c) or '') or s:sub(1, c)) end local l = lines(s) local i, j = 1, math.min(n, #l) if last then i, j = math.max(#l - n + 1, 1), #l end if tostring(f.n):sub(1, 1) == '+' and last then i = tonumber(f.n) end for k = i, j do out(l[k] .. (k==#l and s:sub(-1)~='\n' and '' or '\n')) end end) end end ends('head', false) ends('tail', true)
C.wc=function(_,argv,input,out,err)
  local f,a=opts(argv)
  if not (f.l or f.w or f.c or f.m) then f.l,f.w,f.c=true,true,true end
  local totals={0,0,0,0}
  local width=7
  if #a>0 then
    local size=0
    for _,p in ipairs(a) do size=size+(attr(p,'size') or 0) end
    width=#tostring(size)
  end
  local function emit(v,p)
    local fields={}
    for i,key in ipairs{'l','w','m','c'} do
      if f[key] then fields[#fields+1]=tostring(v[i]) end
    end
    if #fields>1 or #a>1 then
      for i,x in ipairs(fields) do fields[i]=string.rep(' ',width-#x)..x end
    end
    out(table.concat(fields,' ')..(p and ' '..p or '')..'\n')
  end
  local code=each_input('wc',a,input,err,function(s,p)
    local counts={0,0,#s,#s}
    if f.l then counts[1]=select(2,s:gsub('\n','')) end
    if f.w then counts[2]=select(2,s:gsub('%S+','')) end
    for i,x in ipairs(counts) do totals[i]=totals[i]+x end
    emit(counts,p)
  end)
  if #a>1 then emit(totals,'total') end
  return code
end
for _,name in ipairs{"tr","grep","egrep","fgrep","sed","cut","awk","tar","rev","tac","base64","stat","pgrep","pidof","curl","wget","fold","nl","strings","xxd","od","hexdump","cksum","gzip","gunzip"} do
  C[name]=function(...)
    N.part(({awk=true,sed=true,tar=true})[name] and name or "filters")(C,N,opts,each_input,lines,tick,left)
    return C[name](...)
  end
end
C.mktemp=function(_,argv,_,out,err)
  local f,a=opts(argv,{p=true})
  local path=a[1] or 'tmp.XXXXXXXXXX'
  if f.p or not a[1] then path=(f.p or os.getenv('TMPDIR') or '/tmp')..'/'..path end
  if not path:match('XXXXXX$') then err('mktemp: too few Xs\n') return 1 end
  local lib=require('posix.stdlib')
  local p,e
  if f.d then p,e=lib.mkdtemp(path)
  else
    local fd,v=lib.mkstemp(path)
    if fd then N.close(fd) p=v else e=v end
  end
  if not p then err('mktemp: '..tostring(e)..'\n') return 1 end
  out(p..'\n')
end
local function human(bytes)
  local i=1
  while bytes>=1024 and i<7 do bytes=bytes/1024 i=i+1 end
  if i==1 then return tostring(math.ceil(bytes)) end
  return (bytes<10 and ('%.1f'):format(math.ceil(bytes*10)/10) or tostring(math.ceil(bytes)))..(' KMGTPE'):sub(i,i)
end
C.df=function(_,argv,_,out,err)
  local f,a=opts(argv)
  local lib=require('posix.sys.statvfs')
  out(f.h and 'Filesystem Size Used Avail Use% Mounted on\n' or 'Filesystem 1024-blocks Used Available Use% Mounted on\n')
  for _,p in ipairs(#a==0 and {'/'} or a) do
    local v,e=lib.statvfs(p)
    if not v then err('df: '..tostring(e)..'\n') return 1 end
    local unit=v.f_frsize/1024
    local used=v.f_blocks-v.f_bfree
    local function size(n) return f.h and human(n*v.f_frsize) or math.ceil(n*unit) end
    out(('%s %s %s %s %d%% %s\n'):format(p,size(v.f_blocks),size(used),size(v.f_bavail),math.ceil(100*used/math.max(1,used+v.f_bavail)),p))
  end
end
C.expr=function(_,a,_,out,err)
  local x,op,y=a[2],a[3],a[4]
  local v
  if not op then v=x
  elseif x=='length' then v=#op
  elseif x=='substr' and tonumber(y) and tonumber(a[5]) then v=op:sub(y,tonumber(y)+tonumber(a[5])-1)
  elseif x=='index' and y then v=op:find('['..y:gsub('%W','%%%0')..']') or 0
  elseif op==':' and y then
    local re=N.shell_regex('^'..y)
    if not re then return 2 end
    local _,n,cap=re(x)
    v=y:find('\\(',1,true) and (cap or '') or n or 0
  elseif tonumber(x) and tonumber(y) and op:match('^[+*/%%-]$') then
    if tonumber(y)==0 and (op=='/' or op=='%') then return 2 end
    v=arith({var={}},x..op..y)
  elseif y then
    if tonumber(x) and tonumber(y) then x,y=tonumber(x),tonumber(y) end
    v=(op=='=' and x==y or op=='!=' and x~=y or op=='>' and x>y or op=='<' and x<y or op=='<=' and x<=y or op=='>=' and x>=y) and 1 or 0
  end
  if not v then err('expr: syntax error\n') return 2 end
  out(v..'\n') return (v=='' or tonumber(v)==0) and 1 or 0
end
C.paste=function(_,argv,input,out,err)
  local f,a=opts(argv,{d=true})
  local rows,n={},0
  local d=f.d or '\t'
  local code=each_input('paste',a,input,err,function(s)
    local t=lines(s)
    if f.s then out(table.concat(t,d)..'\n')
    else rows[#rows+1]=t n=math.max(n,#t) end
  end)
  for i=1,n do
    local t={}
    for j,r in ipairs(rows) do t[j]=r[i] or '' end
    out(table.concat(t,d)..'\n')
  end
  return code
end
C.comm=function(_,argv,input,out,err)
  local files,skip={},{}
  for i=2,#argv do
    if argv[i]:match('^%-[123]+$') then for n in argv[i]:gmatch('%d') do skip[tonumber(n)]=true end
    else files[#files+1]=argv[i] end
  end
  local t={}
  if #files~=2 or each_input('comm',files,input,err,function(s) t[#t+1]=lines(s) end)~=0 then return 1 end
  local i,j=1,1
  while t[1][i] or t[2][j] do
    local x,y=t[1][i],t[2][j]
    local col=x==y and 3 or (not y or x and x<y) and 1 or 2
    if not skip[col] then
      local prefix=''
      for k=1,col-1 do if not skip[k] then prefix=prefix..'\t' end end
      out(prefix..(col==2 and y or x)..'\n')
    end
    if col~=2 then i=i+1 end
    if col~=1 then j=j+1 end
  end
end
C.split=function(_,argv,input,_,err)
  local f,a=opts(argv,{l=true,b=true,a=true})
  local width,n=math.tointeger(f.a or 2),math.tointeger(f.b or f.l or 1000)
  if not width or width<1 or width>32 or not n or n<1 then return 1 end
  local s=input
  if a[1] and a[1]~='-' then s=file.reads(a[1]) end
  if not s then return 1 end
  local j,index=1,0
  while j<=#s do
    tick()
    local stop=math.min(#s,j+n-1)
    if not f.b then
      stop=j-1
      for _=1,n do stop=s:find('\n',stop+1,true) or #s if stop>=#s then break end end
    end
    local val,suffix,base=index,'',f.d and 10 or 26
    for _=1,width do suffix=string.char((f.d and 48 or 97)+val%base)..suffix val=val//base end
    local p=(a[2] or 'x')..suffix
    if val>0 or p==a[1] or not file.writes(p,s:sub(j,stop)) then err('split: cannot write '..p..'\n') return 1 end
    j,index=stop+1,index+1
  end
end
C.plutil=function(_,argv,_,out,err)
  local op,key=argv[2],argv[3]
  local p=argv[#argv]
  local dest=p
  for i=2,#argv do if argv[i]=='-o' then dest=argv[i+1] end end
  local function write(v)
    if dest=='-' then out(v) return 0 end
    return file.writes(dest,v) and 0 or 1
  end
  if op=='-convert' then
    local raw=file.reads(p)
    if not raw then return 1 end
    local v
    if key=='json' then v=json.encode(plist.read(p))
    elseif key=='xml1' or key=='binary1' then v=plist.data_convert(raw,key=='binary1' and 'binary' or 'xml') end
    if not v then return 1 end
    return write(v)
  end
  local root=plist.read(p)
  if type(root)~='table' then return 1 end
  if op=='-p' then out(json.encode(root)..'\n') return 0 end
  if op=='-lint' then out(p..': OK\n') return 0 end
  local t,k=root,nil
  for part in key:gmatch('[^.]+') do
    if k then t=t[k] end
    if type(t)~='table' then return 1 end
    k=tonumber(part) and tonumber(part)+1 or part
  end
  if not k or t[k]==nil then return 1 end
  if op=='-extract' then
    local v=t[k]
    if argv[4]=='json' then out(json.encode(v)..'\n')
    elseif argv[4]=='xml1' then out(plist.dump(v))
    else out(tostring(v)..'\n') end
    return
  elseif op=='-remove' then
    if type(k)=='number' then table.remove(t,k) else t[k]=nil end
  elseif op=='-replace' then
    local kind,v=argv[4],argv[5]
    if kind=='-integer' or kind=='-float' then v=tonumber(v)
    elseif kind=='-bool' then v=v=='true' or v=='YES' or v=='1'
    elseif kind~='-string' then return 1 end
    if v==nil then return 1 end
    t[k]=v
  else return 1 end
  return plist.write(dest,root) and 0 or 1
end
C.defaults=function(_,a,_,out,err)
  local op,p,key=a[2],a[3],a[4]
  if not p then return 1 end
  if not p:find('/',1,true) then p=(os.getenv('HOME') or '')..'/Library/Preferences/'..p..'.plist' end
  local t=plist.read(p)
  if not t and op=='write' and not file.exists(p) then t={} end
  if type(t)~='table' then return 1 end
  if op=='read' then
    local v=t
    if key then v=t[key] end
    if v==nil then return 1 end
    out((type(v)=='table' and json.encode(v) or tostring(v))..'\n') return
  elseif not key then return 1
  elseif op=='delete' then if t[key]==nil then return 1 end t[key]=nil
  elseif op=='write' then
    local v=a[5]
    if v=='-int' or v=='-float' then v=tonumber(a[6])
    elseif v=='-bool' then v=a[6]=='true' or a[6]=='YES' or a[6]=='1'
    elseif v=='-string' then v=a[6] end
    if v==nil then return 1 end
    t[key]=v
  else return 1 end
  return plist.write(p,t) and 0 or 1
end
C.sort=function(_,argv,input,out,err)
  local f,a=opts(argv,{k=true,t=true})
  local all={}
  local start=tonumber((f.k and f.k:match('^%d+')))
  local stop=tonumber((f.k and f.k:match(',(%d+)')))
  local numeric=f.n or f.k and f.k:find('n')
  local reverse=f.r or f.k and f.k:find('r')
  local code=each_input('sort',a,input,err,function(s)
    local function records()
      if type(s)=='table' then return s:records() end
      return ipairs(lines(s))
    end
    for i,l in records() do
      if i%1024==0 then tick() end
      local key=l
      if start then
        local t={}
        for v in (f.t and l..f.t or l):gmatch(f.t and '(.-)'..f.t:gsub('%W','%%%0') or '%S+') do t[#t+1]=v end
        key=table.concat(t,f.t or ' ',start,math.min(stop or #t,#t))
      end
      if numeric then key=tonumber(key:match('^%s*(%-?[%d%.]+)')) or 0 end
      all[#all+1]={key,l,#all}
    end
  end)
  local comparisons=0
  table.sort(all,function(x,y)
    comparisons=comparisons+1
    if comparisons%4096==0 then tick() end
    if x[1]==y[1] and f.u then return x[3]<y[3] end
    if reverse then x,y=y,x end
    if x[1]==y[1] then return x[2]<y[2] end
    return x[1]<y[1]
  end)
  local prev
  for i,row in ipairs(all) do if i%1024==0 then tick() end if not f.u or prev~=row[1] then out(row[2]..'\n') end prev=row[1] end
  return code
end
C.uniq = function(_, argv, input, out, err) local f, a = opts(argv) return each_input('uniq', a, input, err, function(s) local prev, n local function put() if prev and (not f.d or n>1) and (not f.u or n==1) then out((f.c and ('%7d '):format(n) or '') .. prev .. '\n') end end for _, l in ipairs(lines(s)) do if l == prev or f.i and prev and l:lower()==prev:lower() then n = n + 1 else put() prev, n = l, 1 end end put() end) end
C.tee = function(_, argv, input, out, err) local f, a = opts(argv) out(input) local code = 0 for _, p in ipairs(a) do local ok, e = (f.a and file.appends or file.writes)(p, input) if not ok then err('tee: ' .. tostring(e) .. '\n') code = 1 end end return code end
C.seq=function(_,argv,_,out,err)
  local f,a=opts(argv,{s=true})
  local first,step,last=1,1,tonumber(a[#a])
  if #a>=2 then first=tonumber(a[1]) end
  if #a==3 then step=tonumber(a[2]) end
  if not first or not step or not last or step==0 or #a>3 then err('seq: invalid argument\n') return 1 end
  local prec=0
  if #a>1 then
    for i=1,#a-1 do prec=math.max(prec,#(a[i]:match('%.(%d+)$') or '')) end
  end
  local width=f.w and math.max(#tostring(first),#tostring(last)) or 0
  local fmt='%0'..width..'.'..math.min(prec,90)..'f'
  local started=false
  for i=first,last,step do
    tick()
    out((started and (f.s or '\n') or '')..fmt:format(i))
    started=true
  end
  if started then out('\n') end
end
C.basename = function(_, a, _, out) local n = file.name(a[2] or '') if a[3] and n ~= a[3] and n:sub(-#a[3]) == a[3] then n = n:sub(1, -#a[3] - 1) end out(n .. '\n') end C.dirname = function(_, a, _, out) out(file.dir(a[2] or '') .. '\n') end
for _,name in ipairs{'readlink','realpath'} do
  C[name]=function(_,argv,_,out,err)
    local f,a=opts(argv)
    local code=0
    for _,p in ipairs(a) do
      local v
      if name=='realpath' or f.f or f.e then v=sys.realpath(p)
      else v=(sattr(p) or {}).target end
      if v then out(v..(f.n and '' or '\n')) else code=1 end
    end
    return code
  end
end
C.date=function(_,argv,_,out)
  local f,a=opts(argv,{r=true,d=true})
  local when=f.r and (tonumber(f.r) or attr(f.r,'modification')) or f.d and tonumber(f.d:match('^@(%-?%d+)$'))
  if (f.r or f.d) and not when then return 1 end
  local fmt=a[1] and a[1]:match('^%+(.*)') or '%a %b %e %H:%M:%S %Z %Y'
  local ok,v=pcall(os.date,(f.u and '!' or '')..fmt:gsub('%%s',tostring(when or os.time())),when or os.time())
  if not ok then return 1 end
  out(v..'\n')
end
C.zip=function(_,argv,_,_,err)
  local f,a=opts(argv,{P=true})
  local dest=table.remove(a,1)
  if not dest or not a[1] then return 1 end
  if not dest:match('%.zip$') then dest=dest..'.zip' end
  local entries={}
  for _,p in ipairs(a) do entries[#entries+1]={p,f.j and file.name(p) or p} end
  local ok,e=file.zip(dest,entries,f.P)
  if not ok then err('zip: '..tostring(e)..'\n') return 1 end
end
C.sqlite3=function(_,argv,input,out,err)
  local f,a=opts(argv,{separator=true})
  if not a[1] then return 1 end
  local ok,sq=pcall(require,'sqlite3')
  if not ok then err('sqlite3: unavailable\n') return 1 end
  local db,_,e=sq.open(a[1])
  if not db then err('sqlite3: '..tostring(e)..'\n') return 1 end
  local success,rc=pcall(function()
    return db:exec(a[2] or input,function(_,n,values,names)
      tick()
      if f.header then out(table.concat(names,'|')..'\n') f.header=nil end
      local row={}
      for i=1,n do row[i]=values[i] or '' end
      out(table.concat(row,f.csv and ',' or '|')..'\n')
      return 0
    end)
  end)
  local msg=db:errmsg()
  db:close()
  if not success and type(rc)=='table' then error(rc,0) end
  if not success or rc~=0 then err('sqlite3: '..tostring(msg)..'\n') return 1 end
end
C.sysctl=function(_,argv,_,out,err)
  local f,a=opts(argv)
  local code=0
  for _,k in ipairs(a) do
    local v=sys.ctlbyname(k)
    if v==nil then code=1 err('sysctl: unknown oid '..k..'\n')
    else out((f.n and '' or k..': ')..tostring(v)..'\n') end
  end
  return code
end
C.md5=function(_,argv,input,out,err)
  local f,a=opts(argv,{s=true})
  if f.s then input=f.s end
  return each_input('md5',a,input,err,function(s,p)
    out((not f.q and (p or f.s) and 'MD5 ('..(p or '"'..f.s..'"')..') = ' or '')..utils.md5(s)..'\n')
  end)
end
C.shasum=function(st,argv,input,out,err)
  local f,a=opts(argv,{a=true})
  local cmd=C['sha'..(f.a or '1')..'sum']
  if not cmd then return 1 end
  table.insert(a,1,'shasum')
  return cmd(st,a,input,out,err)
end
C.cmp=function(_,argv,input,out,err)
  local f,a=opts(argv)
  local function read(p) if p=='-' then return input end return p and file.reads(p) end
  local x,y=read(a[1]),read(a[2])
  if not x or not y then if not f.s then err('cmp: missing file\n') end return 2 end
  if x==y then return 0 end
  if not f.s then
    local j,line=1,1
    while j<=#x and x:byte(j)==y:byte(j) do
      if j%65536==0 then tick() end
      if x:byte(j)==10 then line=line+1 end
      j=j+1
    end
    if j>#x or j>#y then err('cmp: EOF on '..(#x<#y and a[1] or a[2])..'\n')
    else out(('%s %s differ: byte %d, line %d\n'):format(a[1],a[2],j,line)) end
  end
  return 1
end
C.diff=function(_,argv,input,out,err)
  local f,a=opts(argv)
  if #a~=2 then return 2 end
  local data={}
  if each_input('diff',a,input,err,function(s) data[#data+1]=s end)~=0 then return 2 end
  if data[1]==data[2] then return 0 end
  if f.q then out('Files '..a[1]..' and '..a[2]..' differ\n') return 1 end
  local x,y=lines(data[1]),lines(data[2])
  local first,lastx,lasty=1,#x,#y
  local function same(i,j)
    return x[i]==y[j] and (i<#x or data[1]:sub(-1)=='\n')==(j<#y or data[2]:sub(-1)=='\n')
  end
  while first<=lastx and first<=lasty and same(first,first) do first=first+1 end
  while lastx>=first and lasty>=first and same(lastx,lasty) do lastx,lasty=lastx-1,lasty-1 end
  local function emit(t,k,from,to,prefix)
    for j=from,to do
      if j%512==1 then tick() end
      out(prefix..t[j]..'\n')
      if j==#t and data[k]:sub(-1)~='\n' then out('\\ No newline at end of file\n') end
    end
  end
  if f.u then
    local start=math.max(1,first-3)
    local function range(n)
      local count=n-start+1
      if count==0 then return (start-1)..',0' end
      return start..(count==1 and '' or ','..count)
    end
    local stop=math.min(#x,lastx+3)
    out('--- '..a[1]..'\n+++ '..a[2]..'\n@@ -'..range(stop)..' +'..range(math.min(#y,lasty+3))..' @@\n')
    emit(x,1,start,first-1,' ')
    emit(x,1,first,lastx,'-')
    emit(y,2,first,lasty,'+')
    emit(x,1,lastx+1,stop,' ')
  else
    local function range(n) return n<=first and tostring(n) or first..','..n end
    local op=first>lastx and 'a' or first>lasty and 'd' or 'c'
    out(range(lastx)..op..range(lasty)..'\n')
    emit(x,1,first,lastx,'< ')
    if op=='c' then out('---\n') end
    emit(y,2,first,lasty,'> ')
  end
  return 1
end
C.du=function(_,argv,_,out,err)
  local f,a=opts(argv,{d=true})
  local code=0
  local function visit(p,d)
    tick()
    local v=sattr(p)
    if not v then code=1 err("du: cannot access '"..p.."': "..'No such file or directory\n') return 0 end
    local size=not f.b and not f['apparent-size'] and v.blocks and v.blocks*512 or v.size
    if v.mode=='directory' then
      for n in lfs.dir(p) do if n~='.' and n~='..' then size=size+visit(p..'/'..n,d+1) end end
    end
    if d==0 or not f.s and (f.a or v.mode=='directory') and d<=(tonumber(f.d) or math.huge) then
      local unit=f.m and 1048576 or 1024
      out((f.h and human(size) or f.b and size or math.ceil(size/unit))..'\t'..p..'\n')
    end
    return size
  end
  for _,p in ipairs(#a==0 and {'.'} or a) do visit(p,0) end
  return code
end
C.find=function(st,a,_,out,err)
  local roots,groups,group={}, {},{}
  local k,depth,mindepth=2,math.huge,0
  local format,root
  local action,batch={},{}
  local grouped,zero,del,neg=false,false,false,false
  local code=0
  local function bad(o) err('find: invalid argument '..tostring(o)..'\n') return 1 end
  while a[k] and a[k]:sub(1,1)~='-' and a[k]~='!' do roots[#roots+1]=a[k] k=k+1 end
  while a[k] do
    local o=a[k]
    k=k+1
    if o=='-exec' then
      while a[k] and a[k]~=';' and a[k]~='+' do action[#action+1]=a[k] k=k+1 end
      if not a[k] or not action[1] then return bad(o) end
      grouped=a[k]=='+'
      if grouped and (#action<2 or table.remove(action)~='{}') then return bad(o) end
      k=k+1
    elseif o=='-printf' then
      if not a[k] then return bad(o) end
      format=escapes(a[k],false) k=k+1
    elseif o=='-print0' then zero=true
    elseif o=='-delete' then del=true
    elseif o=='-print' or o=='-a' then
    elseif o=='-not' or o=='!' then neg=not neg
    elseif o=='-o' then
      if #group==0 then return bad(o) end
      groups[#groups+1]=group group={}
    elseif o=='-mindepth' or o=='-maxdepth' then
      local n=tonumber(a[k]) k=k+1
      if not n then return bad(o) end
      if o=='-maxdepth' then depth=n else mindepth=n end
    else
      local v=a[k]
      if o~='-empty' then if not v then return bad(o) end k=k+1 end
      local test
      if o=='-name' or o=='-iname' or o=='-path' then
        local pat=to_pattern(o=='-iname' and v:lower() or v)
        test=function(p)
          local x=o=='-path' and p or file.name(p)
          return (o=='-iname' and x:lower() or x):match(pat)
        end
      elseif o=='-type' then
        local mode=({f='file',d='directory',l='link'})[v]
        if not mode then return bad(v) end
        test=function(_,s) return s.mode==mode end
      elseif o=='-empty' then
        test=function(p,s)
          if s.mode=='file' then return s.size==0 end
          if s.mode~='directory' then return false end
          local iter,obj=lfs.dir(p)
          for n in iter,obj do if n~='.' and n~='..' then obj:close() return false end end
          return true
        end
      elseif o=='-newer' then
        local time=attr(v,'modification')
        if not time then return bad(v) end
        test=function(_,s) return s.modification>time end
      elseif o=='-size' or o=='-mtime' then
        local sign,n,unit=v:match('^([+-]?)(%d+)([ckMGb]?)$')
        if not n then return bad(v) end
        n=tonumber(n)
        local scale=({c=1,k=1024,M=1048576,G=1073741824})[unit] or 512
        test=function(_,s)
          local x=o=='-size' and math.ceil(s.size/scale) or math.floor((os.time()-s.modification)/86400)
          return sign=='+' and x>n or sign=='-' and x<n or sign=='' and x==n
        end
      else return bad(o) end
      local invert=neg neg=false
      group[#group+1]=function(p,s) return (not not test(p,s))~=invert end
    end
  end
  if neg or #groups>0 and #group==0 then return bad('expression') end
  groups[#groups+1]=group
  local function matches(p,s)
    for _,g in ipairs(groups) do
      local ok=true
      for _,test in ipairs(g) do if not test(p,s) then ok=false break end end
      if ok then return true end
    end
  end
  local function go(p,d)
    tick()
    local s=sattr(p)
    if not s then code=1 err('find: '..p..': No such file or directory\n') return end
    local hit=d>=mindepth and matches(p,s)
    if hit and not del then
      if grouped then batch[#batch+1]=p
      elseif action[1] then
        local args={}
        for j,v in ipairs(action) do args[j]=v:gsub('{}',function() return p end) end
        call(st,args,'',out,err)
      elseif format then
        local mode=0
        for i=1,9 do mode=mode*2+(s.permissions:sub(i,i)=='-' and 0 or 1) end
        local fields={p=p,P=d==0 and '' or p:sub(#root:gsub('/$','')+2),H=root,
          f=file.name(p),h=p:match('^(.*)/') or '.',s=s.size,d=d,i=s.ino,n=s.nlink,
          m=('%o'):format(mode),u=account(s.uid),g=account(s.gid,true),U=s.uid,G=s.gid,
          y=({directory='d',file='f',link='l',socket='s'})[s.mode] or '?', ['%']='%'}
        out((format:gsub('%%(.)',fields)))
      else out(p..(zero and '\0' or '\n')) end
    end
    if s.mode=='directory' and d<depth then
      local ok,it,obj=pcall(lfs.dir,p)
      if not ok then code=1 err('find: '..tostring(it)..'\n') return end
      local children={}
      for x in it,obj do if x~='.' and x~='..' then children[#children+1]=x end end
      table.sort(children)
      for _,x in ipairs(children) do go(p:gsub('/$','')..'/'..x,d+1) end
    end
    if del and hit and d>0 then
      local ok,e=os.remove(p)
      if not ok then err('find: '..tostring(e)..'\n') code=1 end
    end
  end
  for _,p in ipairs(#roots==0 and {'.'} or roots) do root=p go(p,0) end
  if #batch>0 then
    for _,p in ipairs(batch) do action[#action+1]=p end
    if call(st,action,'',out,err)~=0 then code=1 end
  end
  return code
end
C.which=function(_,a,_,out)
  local code=#a<2 and 1 or 0
  for k=2,#a do
    local p=a[k]~='-a' and program(a[k])
    if p then out(p..'\n') elseif a[k]~='-a' then code=1 end
  end
  return code
end
C.command=function(st,a,input,out,err)                                   -- [-p] [-v | -V] name…; without -v: runs the name, functions left aside
  local k,mode=2,nil
  while a[k] and a[k]:match('^%-[pvV]+$') do mode=a[k]:match('[vV]') or mode k=k+1 end
  if a[k]=='--' then k=k+1 end
  if not a[k] then return 0 end
  if mode then
    local found
    for i=k,st.bash and #a or k do                                       -- dash looks at one name only
      local text=describe(st,a[i],mode=='v')
      if text then out(text..'\n') found=true
      elseif mode=='V' then if st.bash then err('bash: line 1: command: '..a[i]..': not found\n') else out(a[i]..': not found\n') end end
    end
    return found and 0 or st.bash and 1 or 127
  end
  return call(st,{table.unpack(a,k)},input,out,err,true)
end
C.uname = function(_, argv, _, out) local f = opts(argv) local u = sys.utsname() local t = {} local function add(k, v) if f[k] or f.a then t[#t + 1] = v end end if not next(f) then f.s = true end add('s', u.sysname) add('n', u.nodename) add('r', u.release) add('v', u.version) add('m', u.machine) out(table.concat(t, ' ') .. '\n') end
C.id=function(_,argv,_,out)
  local f=opts(argv)
  local u=N.shell_uid()
  local g=u==0 and 0 or N.getegid()
  local user,group=account(u),account(g,true)
  if f.u then out((f.n and user or u)..'\n')
  elseif f.g or f.G then out((f.n and group or g)..'\n')
  else out(('uid=%d(%s) gid=%d(%s) groups=%d(%s)\n'):format(u,user,g,group,g,group)) end
end
C.whoami = function(_, _, _, out) out(({ [0] = 'root', [501] = 'mobile' })[N.shell_uid()] or tostring(N.shell_uid())) out('\n') end C.hostname = function(_, _, _, out) out(sys.utsname().nodename .. '\n') end C.sync = function() end
for _,h in ipairs{'md5','sha1','sha256'} do
  C[h..'sum']=function(_,argv,input,out,err)
    local f,a=opts(argv)
    local failed=false
    local code=each_input(h..'sum',a,input,err,function(s,p)
      if not f.c then out(utils[h](s)..'  '..(p or '-')..'\n') return end
      local count=0
      for line in s:gmatch('[^\n]+') do
        local digest,name=line:match('^(%x+) [ *](.+)$')
        if digest then
          count=count+1
          local data=file.reads(name)
          local ok=data and utils[h](data)==digest:lower()
          if not ok then failed=true end
          if not f.status and not (ok and f.quiet) then out(name..(ok and ': OK\n' or ': FAILED\n')) end
        end
      end
      if count==0 then failed=true err(h..'sum: no properly formatted checksum lines found\n') end
    end)
    return failed and 1 or code
  end
end
local function signal(a)                                                 -- "-9", "-KILL", "-s KILL" in front; what follows are targets, also negative ones (process groups)
  local n = a[2] and a[2]:match('^%-(.+)$') if not n then return 15 end table.remove(a, 2) if n == 's' then n = table.remove(a, 2) or '' end
  return tonumber(n) or ({ KILL = 9, TERM = 15, HUP = 1, INT = 2, STOP = 17, CONT = 19 })[n:gsub('^SIG', '')] or 15
end
C.pkill=function(_,argv,_,_,err)
  local sig=15
  if argv[2] and argv[2]:match('^%-[%dA-Z]+$') then sig=signal(argv) end
  local f,a=opts(argv)
  if #a~=1 then return 2 end
  local re=N.shell_regex(a[1],true,f.i)
  if not re then return 2 end
  local list,e=app.all_procs()
  if not list then err('pkill: '..tostring(e)..'\n') return 1 end
  local code=1
  for _,p in ipairs(list) do
    tick()
    local x,y=re(p.name)
    if x and (not f.x or x==1 and y==#p.name) and p.pid~=sys.getpid() and p.pid>1 then
      if sys.kill(p.pid,sig) then code=0 end
    end
  end
  return code
end
C.launchctl=function(_,a,_,out,err)
  if a[2]~='list' and a[2]~='kill' then return 1 end
  local key=a[2]=='kill' and a[4] or a[3]
  if a[2]=='kill' and not a[4] then return 1 end
  local jobs,e=launch_list(key and key:match('[^/]+$'))
  if not jobs then err('launchctl: '..tostring(e)..'\n') return 1 end
  if a[2]=='kill' then
    local pid=jobs[1] and jobs[1].pid
    local sig=tonumber(a[3]) or ({TERM=15,KILL=9,HUP=1,INT=2})[a[3]:gsub('^SIG','')]
    if not sig or not pid or pid<=1 then return 1 end
    return sys.kill(pid,sig) and 0 or 1
  end
  out('PID\tStatus\tLabel\n')
  for _,j in ipairs(jobs) do out((j.pid or '-')..'\t'..(j.status or 0)..'\t'..j.label..'\n') end
end
for _,name in ipairs{'reboot','ldrestart','sbreload','respring'} do
  C[name]=function(_,a,_,_,err)
    if #a>1 then return 1 end
    local ok,e
    if name=='reboot' then ok,e=sys.reboot()
    elseif name=='ldrestart' then ok,e=sys.reboot('userspace')
    else ok,e=P.root('power',{how='respring'}) end
    if not ok then err(name..': '..tostring(e)..'\n') return 1 end
  end
end
C.kill = function(_, a, _, _, err) local s, code = signal(a), 0 for k = 2, #a do local p = math.tointeger(tonumber(a[k])) local ok, e if not p then e = 'illegal process id' else ok, e = sys.kill(p, s) end if not ok then err('kill: ' .. a[k] .. ': ' .. tostring(e) .. '\n') code = 1 end end return code end
C.killall = function(_, a, _, _, err) local s = signal(a) if #a < 2 then err('killall: no process name given\n') return 1 end local ok, e = sys.killall(s, table.unpack(a, 2)) if not ok then err('killall: ' .. tostring(e) .. '\n') return 1 end end
C.uptime=function(_,_,_,out)
  local n=math.floor(N.mach_ms()/60000)
  out(('%s up %d days, %02d:%02d\n'):format(os.date('%H:%M:%S'),n//1440,n//60%24,n%60))
end
C.ps = function(_, argv, _, out, err) local l, e = app.all_procs() if not l then err('ps: ' .. tostring(e) .. '\n') return 1 end local aux=argv[2]=='aux' or argv[2]=='-aux'
  out(aux and 'USER PID COMMAND\n' or '  PID CMD\n')
  for _,p in ipairs(l) do
    out((aux and tostring(p.uid or '?')..' ' or '')..('%5d %s\n'):format(p.pid,p.name))
  end
end
C.uiopen = function(_, a, _, _, err) if not a[2] then err('usage: uiopen URL\n') return 1 end local ok, e = app.open_url(a[2]) if ok == false or ok == nil then err('uiopen: ' .. tostring(e) .. '\n') return 1 end end
C.open = function(_, a, _, _, err) if not a[2] then err('usage: open BUNDLE_ID\n') return 1 end local ok, e = app.run(a[2]) if ok == false or ok == nil or (type(ok) == 'number' and ok ~= 0) then err('open: ' .. tostring(e or 'failed') .. '\n') return 1 end end
C.uicache = function(_, _, _, _, err) local ok, e = P.root('package', { ['do'] = 'refresh' }) if ok then return 0 end err('uicache: ' .. e .. '\n') return 1 end      -- by TrollStore, which registers its applications again; SpringBoard restarts
C.unzip = function(_, argv, _, _, err) local f, a = opts(argv, { d = true, P = true }) local ok, e = file.unzip(a[1] or '', f.d or '.', f.P) if not ok then err('unzip: ' .. tostring(e) .. '\n') return 1 end end
C.sh = function(st, a, input, out, err) local k = 2 while a[k] and a[k]:match('^%-') and a[k] ~= '-c' do k = k + 1 end local text if a[k] == '-c' then text = a[k + 1] elseif a[k] then text = file.reads(a[k]) else text = input end if not text then err('sh: ' .. tostring(a[k]) .. ': No such file or directory\n') return 127 end
  local ok, code, o, e = pcall(S.run, text, a[k] and input or '',a[a[k]=='-c' and k+2 or k],{table.unpack(a,a[k]=='-c' and k+3 or k+1)},a[1]:match('bash$')~=nil or (a[k]~='-c' and text:match('^#!%s*/bin/bash%f[%W]'))) if not ok then if type(code) == 'table' and code.late then out(code.out or '') err(code.err or '') code.out, code.err = nil, nil end error(code, 0) end
  out(o) err(e) return code end C.bash = C.sh
-- timeout [-s signal] [-k time] time command…: 124 when the time was over. What the command has written until then stays.
C.timeout = function(st, a, input, out, err)
  local k = 2
  while a[k] and a[k]:match('^%-.') do
    local o = a[k] k = k + 1 if o == '--' then break end
    if o == '-s' or o == '-k' or o == '--signal' or o == '--kill-after' then k = k + 1
    elseif not (o:match('^%-[skfv]') or o:match('^%-%-signal=') or o:match('^%-%-kill%-after=') or o == '--foreground' or o == '--preserve-status' or o == '--verbose') then err("timeout: unrecognized option '" .. o .. "'\n") return 125 end
  end
  if not a[k] or not a[k + 1] then err('timeout: missing operand\n') return 125 end
  local n, u = a[k]:match('^([%d%.]+)([smhd]?)$') n = tonumber(n) if not n then err("timeout: invalid time interval '" .. a[k] .. "'\n") return 125 end
  local me = coroutine.running() local old, mine = limits[me], n > 0 and N.mach_ms() + n * (({ m = 60, h = 3600, d = 86400 })[u] or 1) * 1000 or nil      -- 0 = no limit
  if mine and (not old or mine < old) then limits[me] = mine end
  local done, code = pcall(call, st, { table.unpack(a, k + 1) }, input, out, err) limits[me] = old
  if done then return code end if type(code) == 'table' and code.late and not (old and N.mach_ms() >= old) then return 124 end error(code, 0)
end
local function before(valued) return function(st, a, input, out, err) local k = 2 while a[k] and a[k]:match('^%-.') do k = k + (valued[a[k]] and 2 or 1) end if not a[k] then return 0 end return call(st, { table.unpack(a, k) }, input, out, err) end end
C.nohup, C.nice, C.sudo, C.ionice = before {}, before { ['-n'] = 1 }, before { ['-u'] = 1, ['-g'] = 1 }, before { ['-c'] = 1, ['-n'] = 1 }        -- the shell has the rights of root already
C.time = function(st, a, input, out, err) local t = N.mach_ms() local code = a[2] and call(st, { table.unpack(a, 2) }, input, out, err) or 0 t = (N.mach_ms() - t) / 1000 err(('\nreal\t%dm%.3fs\n'):format(t // 60, t % 60)) return code end
local environment = C.env C.env = function(st, a, input, out, err)       -- env [NAME=value…] [command…]
  local k, set = 2, {} while a[k] and (a[k]:match('^[%a_][%w_]*=') or a[k] == '-i') do local n, v = a[k]:match('^([^=]*)=(.*)$') if n then set[#set + 1] = { n, st.var[n] } st.var[n] = v end k = k + 1 end
  local ok, code = pcall(a[k] and call or environment, st, a[k] and { table.unpack(a, k) } or a, input, out, err)
  if not a[k] then for _, x in ipairs(set) do out(x[1] .. '=' .. st.var[x[1]] .. '\n') end end for _, x in ipairs(set) do st.var[x[1]] = x[2] end if not ok then error(code, 0) end return code or 0
end
C.xargs = function(st, argv, input, out, err)                            -- -n -I -0 -d -r; -r skips empty input
  local f, k = {}, 2 while argv[k] and argv[k]:match('^%-.') do local c, v = argv[k]:match('^%-([nIdLPs])(.*)$') if c then if v == '' then k = k + 1 v = argv[k] end f[c] = v else f[argv[k]:sub(2)] = true end k = k + 1 end
  local cmd, items, bad = { table.unpack(argv, k) }, {}, 0 if #cmd == 0 then cmd[1] = 'echo' end
  local cut = f['0'] and '\0' or f.d and (({ ['\\n'] = '\n', ['\\t'] = '\t', ['\\0'] = '\0' })[f.d] or f.d:sub(1, 1)) or f.I and '\n'
  if cut then for w in (input .. (input:sub(-1) == cut and '' or cut)):gmatch('(.-)' .. cut:gsub('[%p%z]', '%%%0')) do if w ~= '' then items[#items + 1] = f.I and w:gsub('^%s+', '') or w end end
  else
    local w,open,escape=nil,nil,false
    for i=1,#input+1 do
      if i%32768==1 then tick() end
      local c=input:sub(i,i)
      if escape then w[#w+1]=c escape=false
      elseif open then if c==open then open=nil else w[#w+1]=c end
      elseif c=='\\' then w=w or {} escape=true
      elseif c=='"' or c=="'" then open,w=c,w or {}
      elseif c=='' or c:match('%s') then
        if w then items[#items+1]=table.concat(w) w=nil end
      else w=w or {} w[#w+1]=c end
    end
    if open then err('xargs: unmatched quote\n') return 1 end
  end
  local step=f.I and 1 or math.tointeger(f.n or f.L or 5000)
  if not step or step<1 then return 1 end
  for i = 1, (#items==0 and not f.r and not f.I) and 1 or #items, step do
    local a = {} if f.I then for j, w in ipairs(cmd) do a[j] = w:gsub(f.I:gsub('%p', '%%%0'), (items[i]:gsub('%%', '%%%%'))) end else for j, w in ipairs(cmd) do a[j] = w end for j = i, math.min(#items, i + step - 1) do a[#a + 1] = items[j] end end
    local code = call(st, a, '', out, err) if code ~= 0 then bad = code == 127 and 127 or 123 end
  end
  return bad
end
return S

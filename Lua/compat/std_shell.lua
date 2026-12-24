-- A small shell for os.execute, os.run and io.popen on systems that have none (stock iOS has no /bin/sh). See compat.h.
-- std_lang.lua is the language, std_builtins.lua the commands that belong to it, this file has the programs (the C table below); other names are looked for in PATH.
-- A command: C.name = function(state, argv, input, out, err) -> exit code. input: a text, or a Reader for the names in L.STREAM; out, err: functions that take a text.
local P, N = ...
-- Jailbreaks that hide themselves (RootHide) show their shell the real disk as "/rootfs", so scripts written there say `rm -rf /rootfs/var/mobile/...` in os.execute and io.popen (file.* and io.open take the
-- plain path there too). On a system without that folder the name means the disk itself: every command of this shell, redirections, patterns and `cd` included. All parts of the shell see these libraries.
if not lfs.attributes('/rootfs', 'mode') then
  local function real(p) if type(p) == 'string' and p:sub(1, 7) == '/rootfs' and (#p == 7 or p:byte(8) == 47) then return #p < 9 and '/' or p:sub(8) end return p end
  local function one(f) return f and function(p, ...) return f(real(p), ...) end end
  local function two(f) return f and function(p, q, ...) return f(real(p), real(q), ...) end end
  local function with(lib, ones, twos)
    local t = {} for n in ones:gmatch('%S+') do t[n] = one(lib[n]) end for n in (twos or ''):gmatch('%S+') do t[n] = two(lib[n]) end return setmetatable(t, { __index = lib })
  end
  local env, zip, resolve, load = _ENV, file.zip, sys.realpath, require
  env.lfs = with(lfs, 'attributes symlinkattributes dir mkdir rmdir chdir touch setmode', 'link')
  env.io, env.os = with(io, 'open lines'), with(os, 'remove', 'rename')
  env.file = with(file, 'reads writes appends exists remove mkdir_p is_dir is_file is_symlink is_readable is_writable is_executable is_deletable list size attrs lattrs md5 sha1 touch', 'copy move link unzip')
  function env.file.zip(to, list, ...)
    if type(list) == 'table' then local t = {} for k, v in next, list do if type(v) == 'table' then v = { real(v[1]), table.unpack(v, 2) } else v = real(v) end t[k] = v end list = t end return zip(real(to), real(list), ...)
  end
  env.zip = with(_ENV.zip, 'open')
  env.sys = with(sys, 'lchmod lchmod_r lchown lchown_r lchownmod_r chmod chown mkdir_p clear_dir rm_rf remove_all_xattrs')
  function env.sys.realpath(p) local r, e = resolve(real(p)) if r and real(p) ~= p then r = '/rootfs' .. (r == '/' and '' or r) end return r, e end
  local modules = { ['posix.stdlib'] = { 'mkstemp mkdtemp' }, ['posix.sys.statvfs'] = { 'statvfs' }, ['posix.sys.stat'] = { 'chmod mkfifo mkdir stat lstat' }, ['posix.unistd'] = { 'truncate chown unlink access readlink rmdir chdir', 'link' }, sqlite3 = { 'open' } }
  function env.require(name) local m, w = load(name), modules[name] if w and type(m) == 'table' then if not w.made then w.made = with(m, w[1], w[2]) end return w.made end return m end
  local spawn, xattr = N.spawn, N.more_attr
  N = with(N, 'access mtime_ns which')
  function N.spawn(prog, argv, o) local t = {} for k, v in next, argv do t[k] = real(v) end return spawn(real(prog), t, o) end
  function N.more_attr(op, p, ...) return xattr(op, real(p), ...) end
end
local S, C = {}, {}
local attr, sattr = lfs.attributes, lfs.symlinkattributes
local L = N.part('lang')(P, N, C)
N.part('builtins')(P, N, C, L)
local Reader, limits, left, tick, call, getvar, escapes = L.Reader, L.limits, L.left, L.tick, L.call, L.get, L.escapes
local streaming = L.STREAM                                               -- names of the commands that take a Reader as it is
local function external(st, argv)                                        -- a program that is not one of ours: input, output and errors go through this process
  local fds, input = st.fds, ''
  local out, err = L.output(st, 1), L.output(st, 2)
  local prog = L.which(st, argv[1])
  if not prog then
    local slash = argv[1]:find('/', 1, true)
    local bad = slash and attr(argv[1], 'mode') or not slash and L.forbidden(st, argv[1])
    if bad then L.warn(st, argv[1] .. ': ' .. (st.bash and bad == 'directory' and 'Is a directory' or 'Permission denied')) return 126 end
    L.warn(st, argv[1] .. ': ' .. (st.bash and (slash and 'No such file or directory' or 'command not found') or 'not found'))
    return 127
  end
  do                                                                     -- scripts for a shell run in this one
    local f <close> = io.open(prog, 'rb')
    local line = f and f:read(256) or ''
    local shell = line:match('^#!%s*[%w/%.]*/(b?a?s?h)%f[%s%z]') or line:match('^#!%s*[%w/%.]*/env%s+(b?a?s?h)%f[%s%z]')
    if shell == 'sh' or shell == 'bash' or not line:find('^#!') and not line:find('%z') and not line:find('^\127ELF') and not line:find('^[\xCA\xCE\xCF\xFE]') then
      return C.sh(st, { shell == 'bash' and 'bash' or 'sh', prog, table.unpack(argv, 2) }, fds[0], out, err)
    end
  end
  local r = fds[0]
  if type(r) == 'table' then
    if r ~= st.loopsource then input = r:all() elseif r.chunk then input = r.chunk:sub(r.pos) end      -- inside `while read` it sees what is there and leaves it to the loop
  end
  local ir, iw = N.pipe() local rd, w = N.pipe() local er, ew = N.pipe() if not er then err('cannot create pipes\n') return 126 end
  local pid, e = N.spawn(prog, argv, { stdin = ir, stdout = w, stderr = ew, env = L.environment(st) }) N.close(ir) N.close(w) N.close(ew)
  if not pid then N.close(iw) N.close(rd) N.close(er) L.warn(st, argv[1] .. ': ' .. e) return 126 end
  local o, x, late = N.capture(rd, er, left() and math.max(0, left()) / 1000, iw, input) if o ~= '' then out(o) end if x ~= '' then err(x) end if late then N.kill_group(pid, 9, true) end
  local how, code = N.wait(pid) if late then error({ late = true }, 0) end return how == 'signal' and 128 + code or code
end
L.setexternal(external)

function S.run(cmd, input, zero, args, bash)                             -- -> exit code, stdout, stderr
  local o, e, n, k = {}, {}, 0, 0
  local ok, code = pcall(L.start, cmd, { input = L.reader(input or ''), out = function(s) n = n + 1 o[n] = s end, err = function(s) k = k + 1 e[k] = s end, zero = zero, args = args, bash = bash })
  if not ok then if type(code) == 'table' and code.late then code.out, code.err = table.concat(o), table.concat(e) end error(code, 0) end
  return code, n == 1 and o[1] or table.concat(o), table.concat(e)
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
local function why(e) e = tostring(e) return e:match('NSPOSIXErrorDomain Code=%d+ "(.-)"') or (e:gsub('^.-: (%u[^:]*)$', '%1')) end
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
C.sleep = function(st, a, _, _, err)
  if not a[2] then err('sleep: missing operand\n') return 1 end
  local s = 0
  for k = 2, #a do local n, u = a[k]:match('^([%d%.]+)([smhd]?)$') n = tonumber(n) if not n then err("sleep: invalid time interval '" .. a[k] .. "'\n") return 1 end s = s + n * (({ m = 60, h = 3600, d = 86400 })[u] or 1) end
  L.pause(st, s * 1000)
end
C.yes = function(_, a, _, out)
  local line = (a[2] and table.concat(a, ' ', 2) or 'y') .. '\n'
  local block = line:rep(math.max(1, 8192 // #line))
  while true do tick() out(block) end
end
C.cat = function(_, a, input, out, err)                                  -- -n -b -s -E -T -v -A
  local f, names = opts(a)
  local target, n, last, blank = L.targets[out] and attr(L.targets[out]), 0, '', 0
  if f.A then f.v, f.E, f.T = true, true, true end if f.e then f.v, f.E = true, true end if f.t then f.v, f.T = true, true end
  local plain = not (f.n or f.number or f.b or f.s or f.E or f.T or f.v)
  local function put(s)
    if plain then return out(s) end
    local t = {}
    for l, nl in s:gmatch('([^\n]*)(\n?)') do
      if l ~= '' or nl ~= '' then
        if last == '' and l == '' and nl ~= '' then blank = blank + 1 else blank = 0 end
        if not (f.s and blank > 1) then
          if last == '' and ((f.n or f.number) and not f.b or f.b and l ~= '') then n = n + 1 t[#t + 1] = ('%6d\t'):format(n) end
          if f.v then l = l:gsub('[\0-\8\11-\31\127-\255]', function(c) local b = c:byte() local m = b > 127 and 'M-' or '' b = b & 127 return m .. (b == 127 and '^?' or b < 32 and not (m ~= '' and false) and '^' .. string.char(b + 64) or string.char(b)) end) end
          if f.T then l = l:gsub('\t', '^I') end
          t[#t + 1] = l .. (nl ~= '' and f.E and '$' or '') .. nl
        end
        last = nl == '' and 'x' or ''
      end
    end
    out(table.concat(t))
  end
  local code = 0
  if #names == 0 then names[1] = '-' end
  for _, name in ipairs(names) do
    if target then L.flush() end
    local info = name ~= '-' and target and attr(name)
    if name == '-' or name == '/dev/stdin' then
      if type(input) == 'table' then
        local from = input.path and target and attr(input.path)
        if from and from.ino == target.ino and from.dev == target.dev and from.size > 0 and input.file and input.file:seek() < from.size then err('cat: -: input file is output file\n') code = 1
        else for s in input.pull, input do put(s) end if input.reason then err('cat: -: ' .. input.reason .. '\n') input.reason = nil code = 1 end end
      elseif input ~= '' then put(input) end
    elseif info and info.mode == 'file' and info.ino == target.ino and info.dev == target.dev and info.size > 0 then err('cat: ' .. name .. ': input file is output file\n') code = 1
    elseif each_input('cat', { name }, '', err, put) ~= 0 then code = 1 end
  end
  return code
end
local function account(id,group)
  if id==0 then return group and 'wheel' or 'root' end
  return id==501 and 'mobile' or tostring(id)
end
C.ls = function(_, argv, _, out, err)
  local given = {} for i, w in ipairs(argv) do if w == '--' then table.move(argv, i, #argv, #given + 1, given) break end if i > 1 and w:match('^%-[^%-]') then w = w:gsub('1', '') end if w ~= '-' then given[#given + 1] = w end end      -- "-1": what it does anyway
  local f, a = opts(given) local code = 0 if #a == 0 then a[1] = '.' end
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
    N.part(({awk='awk',sed='sed',tar='tar',grep='grep',egrep='grep',fgrep='grep'})[name] or "filters")(C,N,opts,each_input,lines,tick,left,L)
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
C.expr=function(st,a,_,out,err)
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
    v=tostring(L.arith(st,x..op..y))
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
        local pat=L.pattern(o=='-iname' and v:lower() or v)
        test=function(p)
          local x=o=='-path' and p or file.name(p)
          return L.matches(pat,o=='-iname' and x:lower() or x)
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
C.which=function(st,a,_,out)
  local code=#a<2 and 1 or 0
  for k=2,#a do
    local p=a[k]~='-a' and L.program(st,a[k])
    if p then out(p..'\n') elseif a[k]~='-a' then code=1 end
  end
  return code
end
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
C.killall = function(_, a, _, _, err) local s = signal(a) if #a < 2 then err('killall: no process name given\n') return 1 end local ok, e = sys.killall(s, table.unpack(a, 2)) if not ok then err('killall: ' .. tostring(e) .. '\n') return 1 end end
C.uiopen = function(_, a, _, _, err) if not a[2] then err('usage: uiopen URL\n') return 1 end local ok, e = app.open_url(a[2]) if ok == false or ok == nil then err('uiopen: ' .. tostring(e) .. '\n') return 1 end end
C.open = function(_, a, _, _, err) if not a[2] then err('usage: open BUNDLE_ID\n') return 1 end local ok, e = app.run(a[2]) if ok == false or ok == nil or (type(ok) == 'number' and ok ~= 0) then err('open: ' .. tostring(e or 'failed') .. '\n') return 1 end end
C.uicache = function(_, _, _, _, err) local ok, e = P.root('package', { ['do'] = 'refresh' }) if ok then return 0 end err('uicache: ' .. e .. '\n') return 1 end      -- by TrollStore, which registers its applications again; SpringBoard restarts
C.sh = function(st, a, input, out, err)                                  -- sh [-c] [-exu…] [-o name] [text | file] [arguments]
  local bash, k, opt, text, inline, stdin = a[1]:match('bash$') ~= nil, 2, {}, nil, false, false
  while a[k] and a[k]:match('^[-+].') do
    local s = a[k] k = k + 1
    if s == '--' then break end
    if bash and s:match('^%-%-') then if s == '--rcfile' or s == '--init-file' then k = k + 1 end
    else for c in s:sub(2):gmatch('.') do
      if c == 'c' then inline = true elseif c == 'o' then local name = a[k] k = k + 1 if name == 'pipefail' then opt.pipefail = true end for _, f in ipairs(L.FLAGS) do if f[1] == name then opt[f[2]] = s:sub(1, 1) == '-' or nil end end
      elseif c == 's' then stdin = true
      elseif not (c == 'l' or c == 'i') then
        local known = bash or c == 'p' for _, f in ipairs(L.FLAGS) do if f[2] == c then known = true opt[c] = s:sub(1, 1) == '-' or nil end end
        if not known then err(a[1] .. ': 0: Illegal option -' .. c .. '\n') return 2 end
      end
    end end
  end
  local zero, script = a[1], false
  if inline then
    text = a[k] if not text then err(bash and a[1] .. ': -c: option requires an argument\n' or a[1] .. ': 0: -c requires an argument\n') return 2 end
    if a[k + 1] then zero = a[k + 1] end k = k + 2
  elseif a[k] and not stdin then
    text = attr(a[k], 'mode') ~= 'directory' and file.reads(a[k])
    if not text then err(bash and a[1] .. ': ' .. a[k] .. ': No such file or directory\n' or a[1] .. ': 0: cannot open ' .. a[k] .. ': No such file\n') return bash and 127 or 2 end
    zero, script = a[k], true k = k + 1
    if text:match('^#!%s*/bin/bash%f[%W]') then bash = true end
  else text = type(input) == 'table' and input:all() or input input = L.reader('') end
  if type(input) == 'string' then input = L.reader(input) end
  return L.start(text, { input = input, out = out, err = err, zero = zero, args = { table.unpack(a, k) }, bash = bash, script = script, opt = opt, parent = st })
end
C.bash = C.sh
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
C.env = function(st, a, input, out, err)                                 -- env [-i] [-u NAME] [NAME=value…] [command…]
  local k, s = 2, L.substate(st)
  s.fds = st.fds
  while a[k] do
    local n, v = a[k]:match('^([^=]*)=(.*)$')
    if a[k] == '-i' or a[k] == '-' then for x in next, L.environment(st) do s.exp[x] = false end
    elseif a[k] == '-u' then k = k + 1 L.unset(s, a[k] or '')
    elseif n then s.var[n] = v s.exp[n] = true
    else break end
    k = k + 1
  end
  if a[k] then return call(s, { table.unpack(a, k) }, input, out, err) end
  local t = {} for n, v in next, L.environment(s) do t[#t + 1] = n .. '=' .. v end table.sort(t)
  for _, l in ipairs(t) do out(l .. '\n') end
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
-- std_more.lua: loaded when one of these is called first. They take a pipeline's Reader as it is.
for name in ([[
  unzip zip arch b2sum base32 basenc chflags chgrp chroot clear compress csplit dd diff3 dir dircolors dmesg expand factor fmt funzip getconf getent getopt groups halt hostid hostinfo join jot last link locate
  logname lzcat lzma machine md5sum memory_pressure mkfifo mknod nproc numfmt openssl pagesize pathchk pinky pr printenv ptx renice reset run-parts savelog sdiff sha1sum sha224sum sha256sum sha384sum
  sha512sum shred shuf shutdown stdbuf stty sum sw_vers taskpolicy tempfile tput truncate tsort tty umask uncompress unexpand unlink unlzma unxz updatedb users vdir w wait4path who xattr xz xzcat
  zcat zcmp zdiff zegrep zfgrep zforce zgrep zipinfo zless zmore znew ps uptime sysctl uname]]):gmatch('%S+') do
  streaming[name]=true
  C[name]=function(...) N.part('more')(C,N,tick,call,Reader,getvar) return C[name](...) end
end
return S

-- Standalone Lua 5.4, no network.
package = {loaded={string=string,table=table,lfs={}, socket={}, cjson={}, ['cjson.safe']={}}, preload={}}
function require(k) return assert(package.loaded[k], k) end
sys, device, json, lfs = {}, {}, {}, require 'lfs'
local failed = 0
local function test(name, f)
  local ok,e = pcall(f)
  print(name,ok,e)
  if not ok then failed=failed+1 end
end
local N = {userdata=function(mt) return setmetatable({},mt) end, pipe=function() return 3,4 end}
local X = assert(loadfile('Lua/compat/std_extra.lua'))({},N,{})
test('launch cleanup',function()
  local t=X.task('/bin/true')
  t:set_stdout('out')
  local open=0
  N.open=function() open=open+1 return 5 end
  N.close=function(fd) if fd==5 then open=open-1 end end
  N.spawn=function() error('spawn') end
  assert(not pcall(t.launch,t) and open==0)
end)
test('reads',function()
  local p=X.task0('test'):stdin()
  local s='abcdef'
  N.read=function() local r=s s='' return r end
  assert(p:read(0)=='' and p:read(2)=='ab' and p:read('nb')=='cdef')
  s='xyz'
  assert(p:read(10)=='xyz')
  s='abc'
  assert(p:read(-1)=='abc')
  s='xyz'
  assert(p:read(1)=='x')
  p:close()
  assert(p:read(1)==nil)
end)
test('release while running',function()
  for _,make in ipairs{X.task,X.task0} do
    local fd,closed=100,{}
    N.pipe=function() fd=fd+2 return fd-1,fd end
    N.spawn=function() return 55 end
    N.close=function(n) closed[n]=true end
    local t=make('/bin/true')
    local out=t:stdout()
    assert(t:launch())
    t:release()
    t:release()
    assert(closed[104] and not closed[out:get_rfd()])
    assert(not pcall(t.pid,t))
    out:close()
  end
end)
local M=X.no_os_execute
test('blame',function()
  local _,e=pcall(function() M.rm_rf('') end)
  assert(e:match("engine_cleanup.lua:%d+: bad argument #1 to 'rm_rf'"),e)
  for _,f in ipairs{M.rm_rf,function() return M.rm_rf('') end} do
    local _,err=pcall(f,'')
    assert(err:match("^bad argument #1 to '%?'"),err)
  end
end)
local ftp,http,ltn={},{TIMEOUT=30},{sink={},source={}}
package.loaded['socket.url']=dofile('third_party/luasocket/lua/url.lua')
package.loaded['socket.ftp'],package.loaded['socket.http'],package.loaded.ltn12=ftp,http,ltn
local sz=dofile('Lua/compat/net_sz.lua')()
test('timeout',function()
  ltn.sink.table=function() error('sink') end
  assert(not pcall(sz.i82.http.get,'url',2) and http.TIMEOUT==30)
end)
local file='tests/engine_cleanup.lua'
local url='ftp://host/a%2520b/'
test('upload close',function()
  local held
  ltn.source.file=function(f) held=f return function() end end
  ftp.put=function() error('transfer') end
  assert(not pcall(sz.ftp.upload,file,url) and io.type(held)=='closed file')
end)
test('path',function()
  ftp.put=function(t)
    local arg=t.argument or require('socket.url').unescape(t.path:sub(2))
    assert(arg=='a%20b/engine_cleanup.lua',arg)
    return 1
  end
  assert(sz.ftp.upload(file,url)==1)
end)
test('write failure',function()
  ltn.sink.table=function(out) return function(chunk) if chunk then out[#out+1]=chunk end return 1 end end
  ftp.get=function(t) return t.sink('data') end
  local real,closed=io.open,false
  io.open=function() return setmetatable({write=function() return nil,'full' end},{__close=function() closed=true end}) end
  local ok,e=sz.ftp.download(url,'unused')
  io.open=real
  assert(not ok and e=='full' and closed)
end)
assert(failed==0)

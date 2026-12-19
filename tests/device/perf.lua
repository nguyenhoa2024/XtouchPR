-- Automation tab. Install bench.zip from BENCHMARK-PLAN in Documents.
local profile=false -- true for case 24 under Instruments
local runs = 30
-- Case 21 uses the sandbox preload loader. Run this prefix alone in a fresh state.
local modules={}
for i=1,10 do
  local name="bench"..i
  local payload=string.rep(string.char(i),4096)
  package.preload[name]=function() return {data=payload} end
  modules[i]=name
end
local before=sys.tick()
for i,name in ipairs(modules) do
  local value=require(name)
  assert(value==require(name) and #value.data==4096 and value.data:byte()==i)
end
print("preload",sys.tick()-before,"ms")
local function measure(label,fn)
  for i=0,runs do
    local ok,ms=pcall(fn)
    if not ok then print('FAIL',label,i) return end
    print(label,i,ms,'ms')
  end
end
local function timed(fn)
  local start=sys.tick()
  local result=fn()
  return sys.tick()-start,result
end
local black,white=string.char(0,0,0,255),string.rep(string.char(255),4)
local rows={}
for y=1,1080 do
  local a,b=black,white
  if ((y-1)//16)%2==1 then a,b=b,a end
  rows[y]=((a:rep(16)..b:rep(16)):rep(60))
end
rows[12]=rows[12]:sub(1,40)..white:rep(3)..rows[12]:sub(53)
local frame=assert(image.new(1920,1080,table.concat(rows)))
local tpl=assert(frame:crop(1,1,64,64))
measure('resize',function()
  local ms,r=timed(function() return cv.resize(frame,960,540) end)
  assert(r:width()==960 and r:height()==540)
  return ms
end)
measure('match_template',function()
  local t=sys.tick()
  local x,y,s=cv.match_template(frame,tpl)
  local ms=sys.tick()-t
  assert(x==1 and y==1 and s>0.99)
  return ms
end)
local function pipeline()
  local g=assert(cv.cvt_color(frame,'rgb2gray'))
  local b=assert(cv.threshold(g,100,255,'binary'))
  return assert(cv.canny(b,50,150))
end
measure('edges',function()
  local ms,r=timed(pipeline)
  assert(r:width()==1920)
  return ms
end)
measure('ocr',function()
  screen.snapshot()
  local ms,r=timed(screen.ocr)
  assert(type(r)=='string' and #r<=16383)
  return ms
end)
measure('zip',function()
  local root=assert(app.data_path())..'/'
  local z=assert(zip.open(root..'bench.zip'))
  local dir=root..utils.gen_uuid()
  assert(not file.exists(dir))
  local ms,n=timed(function() return z:extract(dir) end)
  assert(n==100)
  for i=1,n do
    local name=tostring(i)
    assert(z:name(i)==name)
    local f=dir..'/'..name
    assert(file.read(f)==assert(z:read(i)) and z:size(i)==262144)
    assert(file.remove(f))
  end
  z:close()
  assert(file.remove(dir))
  return ms
end)

if profile then
  local start=sys.tick()
  local count=0
  repeat
    screen.snapshot()
    assert(screen.ocr())
    assert(pipeline())
    count=count+1
  until sys.tick()-start>=300000
  print('alternating',count,sys.tick()-start,'ms')
end

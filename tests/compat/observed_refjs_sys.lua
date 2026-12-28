-- JavaScript functions of the jscore runtime with real arguments: what XXTouch 1.3.8-20261225111225 answered, one eval a line in one context per section (28 Dec 2026).
-- Lines: `JavaScript expression`, then `=> the original's answer` as JSON text (undef, NaN, 5n and bytes written out by $N below), then for each place where we answer something else ON PURPOSE
-- `~ index our answer | reason` (index into the array of the answer, * for the whole). `=> ?` was not answered or not asked, `~ ?` cannot be replayed on the PC: both with the reason, neither is counted as compared.
-- Not to be run on the original as a whole: it was asked there in small batches.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local PHONE = file.currentdir() == '/'      -- the iPhone: files go to the log folder, and what only a PC answers in another way must be the original's answer there
local DIR = rawget(_G, 'REFJS_D') or (PHONE and XXT_LOG_PATH .. '/' or '') .. 'cb_refjs_d'
local PRE = [=====[var D=__DIR__;
function $N(v,d){var t=typeof v,i,o,k;
if(v===undefined)return 'undef';if(v===null||t==='boolean')return v;if(t==='string')return v.split(D).join('<D>').slice(0,1500);
if(t==='number')return v!==v||v===1/0||v===-1/0?String(v):v===0&&1/v<0?'-0':v;if(t==='bigint')return v+'n';if(t==='symbol')return v.toString();if(t==='function')return '[fn '+v.name+']';
var c=Object.prototype.toString.call(v).slice(8,-1);
if(v instanceof Error)return E(v);
if(ArrayBuffer.isView(v)||c==='ArrayBuffer'){var u=c==='ArrayBuffer'?new Uint8Array(v):new Uint8Array(v.buffer,v.byteOffset,v.byteLength),h='';for(i=0;i<u.length&&i<200;i++)h+=(u[i]<16?'0':'')+u[i].toString(16);return(c==='Uint8Array'&&Buffer.isBuffer(v)?'Buffer':c)+'('+u.length+'):'+h}
if(c==='Date')return 'date:'+(+v);if(c==='RegExp')return String(v);
if(c==='Map'||c==='Set')return[c].concat(Array.from(v).map(function(x){return $N(x,d+1)}));
if(d>5)return '...';if(typeof v.on==='function'&&typeof v.emit==='function')return '[emitter]';if(Array.isArray(v))return v.slice(0,150).map(function(x){return $N(x,d+1)});
if(d>=0&&(typeof Headers==='function'&&v instanceof Headers))return '[Headers]';if(typeof Request==='function'&&v instanceof Request)return '[Request]';if(typeof Response==='function'&&v instanceof Response)return '[Response]';if(typeof ReadableStreamDefaultReader==='function'&&v instanceof ReadableStreamDefaultReader)return '[Reader]';
o={};k=Object.keys(v);for(i=0;i<k.length&&i<80;i++)o[k[i]]=$N(v[k[i]],d+1);return c==='Object'?o:[c,o]}
function E(e){return e&&typeof e==='object'?('THROW '+e.name+': '+e.message+(e.code!==undefined?' ['+e.code+']':'')).split(D).join('<D>'):'THROW value '+String(e)}
function X(f){try{return f()}catch(e){return E(e)}}
function CB(f){return new Promise(function(ok){f(function(){ok([].slice.call(arguments))})})}
function on(t,n){return new Promise(function(ok){t.on(n,function(){ok([].slice.call(arguments))})})}
function J(v){try{return JSON.stringify($N(v,0))}catch(e){return 'JSON '+E(e)}}
function Q(f){globalThis.__r=undefined;var r;try{r=f()}catch(e){__r=E(e);return}if(r&&typeof r==='object'&&typeof r.then==='function')r.then(function(v){__r=J(v)},function(e){__r='REJECT '+E(e)});else __r=J(r)}
]=====]
-- OpenSSL 1.1.1, the version of the application: other numbers and words in its own error texts; the old ciphers are there, as in the original. The PC has version 3 as well.
-- `~11 answer | reason`: only with 1.1.1; `~P index answer | reason`: only on the iPhone.
local V11 = js.context():eval("(function(){try{require('crypto').createPrivateKey('x')}catch(e){return String(String(e.message).indexOf('error:0909006C')>=0)}return 'false'})()"):to_string() == 'true'
local bad, count = {}, {equal = 0, purpose = 0, open = 0}
local function same(c, got, want, over)
  c:set('__g', got) c:set('__w', want) c:set('__o', over) c:set('__v11', V11)
  return c:eval([[(function () {
    function norm(v) { if (__v11 && typeof v === 'string') return v.replace(/error:[0-9A-F]{8}:.*$/, 'error of OpenSSL'); if (Array.isArray(v)) return v.map(norm); if (v && typeof v === 'object') { var o = {}; Object.keys(v).sort().forEach(function (k) { o[k] = norm(v[k]) }); return o } return v }
    function parse(t) { try { return JSON.parse(t) } catch (e) { return t } }
    var g = parse(__g), w = parse(__w), o = JSON.parse(__o);
    Object.keys(o).forEach(function (i) { if (i === '*') w = parse(o[i]); else w[i] = JSON.parse(o[i]) });
    return JSON.stringify(norm(g)) === JSON.stringify(norm(w)) ? 'same' : JSON.stringify(g) + '\\n   want ' + JSON.stringify(w) })()]]):to_string()
end
local quote = function(s) return '"' .. s:gsub('[%c"\\]', function(ch) return ('\\u%04x'):format(ch:byte()) end) .. '"' end
local function section(name, setup, lines)
  local c, asked, want, over, at = js.context(), nil, nil, {}, 0
  local function ev(s, from) local v, e = c:eval(s, from) if not v then bad[#bad + 1] = name .. ': ' .. tostring(e) .. '\n   ' .. s:sub(1, 200) end return v end
  ev((PRE:gsub('__DIR__', function() return quote(DIR) end)) .. '\n;D=require("path").resolve(D);require("fs").rmSync(D,{recursive:true,force:true});require("fs").mkdirSync(D,{recursive:true});0')
  ev(setup .. '\n0')
  local function finish()
    if not asked then return end
    at = at + 1      -- the name tells tests/apitrace whether the calls in this line are answered as the original answers
    ev('Q(function(){return (' .. asked .. '\n)});0', 'refjs-' .. (next(over) and 'differs' or 'equal') .. '-' .. name:gsub('[^%w]+', '_') .. '-' .. at .. '.js')
    local got for _ = 1, 4000 do local v = c:eval('__r') if v and not v:is_undefined() then got = v:to_string() break end sys.msleep(5) end
    local o, n = {}, 0 for i, t in pairs(over) do n = n + 1 o[n] = quote(i) .. ':' .. quote(t) end
    local r = same(c, got or 'TIMEOUT', want, '{' .. table.concat(o, ',') .. '}')
    if r ~= 'same' then bad[#bad + 1] = name .. ': ' .. asked:sub(1, 300) .. '\n   got  ' .. r:sub(1, 1500) else count[n > 0 and 'purpose' or 'equal'] = count[n > 0 and 'purpose' or 'equal'] + 1 end
    asked, over = nil, {}
  end
  for l in lines:gmatch('[^\n]+') do
    if l:sub(1, 5) == '=> ?' .. ' ' then asked = nil count.open = count.open + 1
    elseif l:sub(1, 3) == '=> ' then want = l:sub(4)
    elseif l:sub(1, 4) == '~ ? ' then asked = nil count.open = count.open + 1
    elseif l:sub(1, 4) == '~11 ' then if V11 then over['*'] = l:match('^~11 (.*) | ') end
    elseif l:sub(1, 3) == '~P ' then if PHONE then local i, t = l:match('^~P (%S+) (.*) | ') over[i] = t end
    elseif l:sub(1, 2) == '~ ' then local i, t, why = l:match('^~ (%S+) (.*) | (.*)$') if not (V11 and why:find('old ciphers', 1, true) or PHONE and (why:find('on the PC', 1, true) or why:find('PC of the test', 1, true) or why:find('operating system byte', 1, true))) then over[i] = t end
    else finish() asked = l end
  end
  finish() ev('require("fs").rmSync(D,{recursive:true,force:true});0')
end

section("plist", [=====[var P=plist,NP=__jsc_native_plist;function f(n){return D+'/'+n}]=====], [=====[
[typeof P,P===NP,P===require('plist'),P===require('xxt:plist')]
=> ["object",true,true,true]
P.dumpSync('a')
=> [null,"plist.dumpSync: root must be Array or Object"]
P.dumpSync({a:'x',b:true,c:['1','2'],d:{e:'f'}})
=> ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>a</key>\n\t<string>x</string>\n\t<key>b</key>\n\t<true/>\n\t<key>c</key>\n\t<array>\n\t\t<string>1</string>\n\t\t<string>2</string>\n\t</array>\n\t<key>d</key>\n\t<dict>\n\t\t<key>e</key>\n\t\t<string>f</string>\n\t</dict>\n</dict>\n</plist>\n",null]
P.dumpSync([1.5,'q'])
=> ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<array>\n\t<real>1.5</real>\n\t<string>q</string>\n</array>\n</plist>\n",null]
P.dumpSync({})
=> ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict/>\n</plist>\n",null]
P.loadSync(P.dumpSync({a:'x',b:true,c:['1','2'],d:{e:'f'},n:7,m:1.25})[0])
=> [{"d":{"e":"f"},"b":true,"n":7,"c":["1","2"],"a":"x","m":1.25},null]
P.loadSync('<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>i</key><integer>42</integer><key>r</key><real>2.5</real><key>f</key><false/><key>s</key><string>é</string></dict></plist>')
=> [{"r":2.5,"i":42,"s":"é","f":false},null]
P.loadSync('not a plist <')
=> [null,"plist.loadSync: The data couldn’t be read because it isn’t in the correct format."]
P.dump({a:'x'})
=> "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>a</key>\n\t<string>x</string>\n</dict>\n</plist>\n"
P.load('<plist version="1.0"><array><string>z</string><true/></array></plist>')
=> ["z",true]
[P.writeSync(f('a.plist'),{k:'v',l:['1']}),fs.readFileSync(f('a.plist'),'utf8').indexOf('<key>k</key>')>0,P.readSync(f('a.plist'))]
=> [[true,null],true,[{"k":"v","l":["1"]},null]]
P.write(f('b.plist'),{k:'w'}).then(function(r){return P.read(f('b.plist')).then(function(v){return [r,v]})})
=> [true,{"k":"w"}]
P.read(f('none.plist'))
=> REJECT THROW Error: plist.read: read file failed
P.dataConvertSync(P.dumpSync({a:'x'})[0],'xml')
=> ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>a</key>\n\t<string>x</string>\n</dict>\n</plist>\n",null]
P.dataConvertSync(Buffer.from(P.dumpSync({a:'x'})[0]),'binary')
=> ["ArrayBuffer(50):62706c6973743030d1010251615178080b0d000000000000010100000000000000030000000000000000000000000000000f",null]
P.dataConvert(P.dumpSync({a:'x'})[0],'xml')
=> "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>a</key>\n\t<string>x</string>\n</dict>\n</plist>\n"
P.dumpSync({a:'x'},'binary')
=> ["ArrayBuffer(50):62706c6973743030d1010251615178080b0d000000000000010100000000000000030000000000000000000000000000000f",null]
[P.readSync(f('none.plist')),P.readSync(f('c.plist')),P.writeSync(f('no/such/x.plist'),{a:'x'})]
=> [[null,"plist.readSync: read file failed"],[null,"plist.readSync: read file failed"],[false,"plist.writeSync: write file failed"]]
P.dump('a')
=> REJECT THROW Error: plist.dump: root must be Array or Object
P.load('not a plist <')
=> REJECT THROW Error: plist.load: The data couldn’t be read because it isn’t in the correct format.
]=====])
section("proc", [=====[var K='cb_refjs_v',L='cb_refjs_q',M='cb_refjs_r';]=====], [=====[
proc_put(K,'one')
=> ""
proc_get(K)
=> "one"
proc_put(K,'two')
=> "one"
procDict.get(K)
=> "two"
procDict.put(K,'')
=> "two"
proc_get(K) /* 2 */
=> ""
proc_queue_push(L,'a')
=> 1
proc_queue_push_back(L,'b')
=> 2
proc_queue_push_front(L,'z')
=> 3
proc_queue_read(L)
=> ["z","a","b"]
proc_queue_count_value(L,'a')
=> 1
proc_queue_pop(L)
=> "z"
proc_queue_pop_back(L)
=> "b"
proc_queue_pop_front(L)
=> "a"
proc_queue_pop(L) /* 2 */
=> ""
Promise.all([proc_queue_push(L,'p'),proc_queue_push(L,'q'),proc_queue_push(L,'p')])
=> [1,2,3]
proc_queue_pop_value(L,'p')
=> 2
proc_queue_read(L) /* 2 */
=> ["q"]
proc_queue_clear(L)
=> ["q"]
proc_queue_read(L) /* 3 */
=> []
procDict.queuePush(M,'a')
=> 1
procDict.queuePushBack(M,'b')
=> 2
procDict.queuePushFront(M,'z')
=> 3
procDict.queueRead(M)
=> ["z","a","b"]
procDict.queueCountValue(M,'a')
=> 1
procDict.queuePop(M)
=> "z"
procDict.queuePopBack(M)
=> "b"
procDict.queuePopFront(M)
=> "a"
Promise.all([procDict.queuePush(M,'p'),procDict.queuePush(M,'q')])
=> [1,2]
procDict.queuePopValue(M,'p')
=> 1
procDict.queueClear(M)
=> ["q"]
procDict.queueRead(M) /* 2 */
=> []
proc_dict_run('return 1+1')
=> "2"
procDict.run("return 'a'")
=> "a"
]=====])
section("console", [=====[]=====], [=====[
[console.log('cb %s','a'),console.info('b'),console.debug('c'),console.warn('d'),console.error('e'),console.trace('f'),console.dir({a:1}),console.dirxml({a:1})]
=> ["undef","undef","undef","undef","undef","undef","undef","undef"]
[console.count('cb'),console.count('cb'),console.countReset('cb'),console.countReset('cb_none'),console.assert(true,'x'),console.assert(false,'cb')]
=> ["undef","undef","undef","undef","undef","undef"]
[console.time('cb'),console.timeLog('cb','x'),console.timeEnd('cb'),console.timeEnd('cb_none'),console.timeStamp('cb')]
=> ["undef","undef","undef","undef","undef"]
[console.group('cb'),console.groupCollapsed('cc'),console.groupEnd(),console.groupEnd(),console.groupEnd(),console.table([{a:1},{a:2}]),console.table(5)]
=> ["undef","undef","undef","undef","undef","undef","undef"]
[NSLog('cb refjs'),NSLog('a','b')]
=> ["undef","undef"]
[console.clear(),typeof console.clear]
=> ["undef","function"]
[require('assert').ok(1),require('module')===require('module'),typeof require('form-data')]
=> ["undef",true,"function"]
[typeof console.log===typeof console.info,Object.prototype.toString.call(console),X(function(){return console.log()}),X(function(){return console.log(null,undefined,5n)})]
=> [true,"[object console]","undef","undef"]
]=====])
section("canvas", [=====[var CV=require('canvas'),wt=function(t){return new Promise(function(ok){setTimeout(ok,t)})};function px(c,x,y){return Array.from(c.getImageData(x,y,1,1).data)}]=====], [=====[
[createCanvas===CV.createCanvas,createImageData===CV.createImageData,Canvas===CV.Canvas,Image===CV.Image,ImageData===CV.ImageData,Path2D===CV.Path2D,CanvasGradient===CV.CanvasGradient,CanvasPattern===CV.CanvasPattern,CanvasRenderingContext2D===CV.CanvasRenderingContext2D,loadImage===CV.loadImage,registerFont===CV.registerFont,deregisterAllFonts===CV.deregisterAllFonts]
=> [true,true,true,true,true,true,true,true,true,true,true,true]
(function(){var c=createCanvas(8,6),x=c.getContext('2d');x.fillStyle='#ff0000';x.fillRect(0,0,4,6);return [c.width,c.height,px(x,0,0),px(x,5,0),c instanceof Canvas,x instanceof CanvasRenderingContext2D]})()
=> [8,6,[255,0,0,255],[0,0,0,0],true,true]
(function(){var c=CV.createCanvas(4,4),x=c.getContext('2d');x.fillStyle='rgba(0,0,255,1)';x.fillRect(1,1,2,2);return [px(x,0,0),px(x,1,1)]})()
=> [[0,0,0,0],[0,0,255,255]]
(function(){var c=new Canvas(5,7);return [c.width,c.height,Object.prototype.toString.call(c)]})()
=> THROW TypeError: Canvas constructor is not supported, use createCanvas(width, height)
(function(){var c=new CV.Canvas(3,2);return [c.width,c.height]})()
=> THROW TypeError: Canvas constructor is not supported, use createCanvas(width, height)
(function(){var d=createImageData(2,2);return [d.width,d.height,d.data.length,d instanceof ImageData,Object.prototype.toString.call(d.data)]})()
=> [2,2,16,true,"[object Uint8ClampedArray]"]
(function(){var d=CV.createImageData(new Uint8ClampedArray([1,2,3,4,5,6,7,8]),2,1);return [d.width,d.height,Array.from(d.data)]})()
=> [2,1,[1,2,3,4,5,6,7,8]]
(function(){var d=new ImageData(3,1),e=new CV.ImageData(new Uint8ClampedArray(8),1,2);return [d.width,d.height,e.width,e.height]})()
=> [3,1,1,2]
(function(){var x=createCanvas(4,4).getContext('2d'),p=new Path2D();p.rect(0,0,2,2);x.fillStyle='#00ff00';x.fill(p);var q=new CV.Path2D(p);return [px(x,1,1),px(x,3,3),q instanceof Path2D]})()
=> [[0,255,0,255],[0,0,0,0],true]
(function(){var x=createCanvas(4,1).getContext('2d'),g=x.createLinearGradient(0,0,4,0);g.addColorStop(0,'#000');g.addColorStop(1,'#000');x.fillStyle=g;x.fillRect(0,0,4,1);var p=x.createPattern(createCanvas(2,2),'repeat');return [px(x,0,0),g instanceof CanvasGradient,p instanceof CanvasPattern]})()
=> [[0,0,0,255],false,false]
~ 1 true | the objects are instances of their global classes, as in a browser
~ 2 true | the objects are instances of their global classes, as in a browser
[X(function(){return new CanvasGradient()}),X(function(){return new CanvasPattern()}),X(function(){return new CanvasRenderingContext2D()})]
=> ["THROW TypeError: Illegal constructor","THROW TypeError: Illegal constructor","THROW TypeError: Illegal constructor"]
(function(){var i=new Image(),j=new CV.Image();return [i.width,i.height,i instanceof Image,j.width,Object.prototype.toString.call(i)]})()
=> [0,0,true,0,"[object Object]"]
(async function(){var c=createCanvas(5,3),x=c.getContext('2d');x.fillStyle='#102030';x.fillRect(0,0,5,3);fs.writeFileSync(D+'/c.png',c.toBuffer('image/png'));var i=await loadImage(D+'/c.png');var y=createCanvas(5,3).getContext('2d');y.drawImage(i,0,0);return [i.width,i.height,px(y,2,1)]})()
=> [5,3,[16,32,48,255]]
~ ? the PC engine has no picture files
(async function(){var c=createCanvas(5,3);var i=await CV.loadImage(c.toBuffer('image/png'));return [i.width,i.height]})()
=> [5,3]
loadImage(D+'/none.png')
=> REJECT THROW Error: Failed to load image: <D>/none.png
[deregisterAllFonts(),CV.deregisterAllFonts()]
=> ["undef","undef"]
registerFont(D+'/none.ttf',{family:'cbrefjs'})
=> THROW TypeError: Invalid font path
CV.registerFont(D+'/none.ttf',{family:'cbrefjs'})
=> THROW TypeError: Invalid font path
typeof loadCanvas
=> "function"
loadCanvas(D+'/none.png')
=> REJECT THROW Error: Failed to load image
]=====])
section("scr", [=====[var PNG=function(){var c=require('canvas').createCanvas(6,4),x=c.getContext('2d');x.fillStyle='#ff0000';x.fillRect(0,0,6,4);return c.toBuffer('image/png')};function T(v){return v===null?'null':Array.isArray(v)?'array':typeof v==='object'?Object.prototype.toString.call(v):typeof v}]=====], [=====[
[screen.size().map(function(v){return typeof v}),T(screen.orientation()),__jsc_native_screen.size().length]
=> [["number","number"],"number",2]
[T(screen.init(0)),T(screen.init_home_on_bottom()),T(screen.init_home_on_right()),T(screen.init_home_on_left()),T(screen.init_home_on_top()),T(screen.init(0)),screen.orientation()]
=> ["undefined","undefined","undefined","undefined","undefined","undefined",0]
(async function(){return [T(await screen.keep()),T(await screen.unkeep())]})()
=> ["undefined","undefined"]
(async function(){return [T(await screen.is_color([[1,1,0xffffff]],100)),T(await screen.is_colors([[1,1,0xffffff],[2,2,0xffffff]],100)),T(await screen.find_color([[0,0,0xffffff],[1,0,0xffffff]],100))]})()
=> ["boolean","boolean","array"]
~ ? the PC engine has no screen: to be checked on the phone
(async function(){var i=await screen.image(0,0,9,9);return [T(i),typeof i.size]})()
=> ["[object Object]","function"]
~ ? the PC engine has no screen: to be checked on the phone
(async function(){var a=screen.captureCanvasSync(0,0,9,4),b=await screen.captureCanvas(0,0,9,4),c=__jsc_native_screen.captureCanvasSync(0,0,3,4),d=await __jsc_native_screen.captureCanvas(0,0,3,4);return [a.width,a.height,b.width,b.height,c.width,d.height]})()
=> [10,5,10,5,4,5]
~ ? the PC engine has no screen: to be checked on the phone
(async function(){fs.writeFileSync(D+'/i.png',PNG());var a=await image.load_file(D+'/i.png'),b=await image.load_data(PNG());return [T(a),T(b)]})()
=> ["[object Object]","[object Object]"]
~ ? the PC engine has no picture files: to be checked on the phone
image.load_file(D+'/none.png')
=> REJECT THROW Error: Failed to load image
]=====])
section("dev", [=====[function T(v){return v===null?'null':Array.isArray(v)?'array':v instanceof Error?'error':typeof v==='object'?'object':typeof v}async function A(o,l){var r=[];for(var i=0;i<l.length;i++){var v;try{v=T(await o[l[i]]())}catch(e){v='THROW'}r.push(l[i]+' '+v)}return r}]=====], [=====[
A(device,['battery_level','batteryLevel','battery_state','batteryState','brightness','getBrightness','volume','getVolume','front_orien','frontOrientation'])
=> ["battery_level number","batteryLevel number","battery_state string","batteryState string","brightness number","getBrightness number","volume number","getVolume number","front_orien number","frontOrientation number"]
A(device,['is_airplane_mode_on','isAirplaneModeOn','is_assistive_touch_on','isAssistiveTouchOn','is_auto_brightness_on','isAutoBrightnessEnabled','is_bluetooth_on','isBluetoothOn','is_data_on','isDataOn'])
=> ["is_airplane_mode_on boolean","isAirplaneModeOn boolean","is_assistive_touch_on boolean","isAssistiveTouchOn boolean","is_auto_brightness_on boolean","isAutoBrightnessEnabled boolean","is_bluetooth_on boolean","isBluetoothOn boolean","is_data_on boolean","isDataOn boolean"]
A(device,['is_mute_on','isMuteOn','is_orien_locked','isOrientationLocked','is_reduce_motion_on','isReduceMotionOn','is_reduce_motion_slide_on','isReduceMotionSlideOn','is_screen_locked','isScreenLocked'])
=> ["is_mute_on boolean","isMuteOn boolean","is_orien_locked boolean","isOrientationLocked boolean","is_reduce_motion_on boolean","isReduceMotionOn boolean","is_reduce_motion_slide_on boolean","isReduceMotionSlideOn boolean","is_screen_locked boolean","isScreenLocked boolean"]
A(device,['is_vpn_on','isVpnOn','is_wifi_on','isWifiOn','vpn_status','vpnStatus'])
=> ["is_vpn_on object","isVpnOn object","is_wifi_on boolean","isWifiOn boolean","vpn_status object","vpnStatus object"]
A(app,['front_bid','frontBid','front_pid','frontPid','now_playing_bid','nowPlayingBid'])
=> ["front_bid string","frontBid string","front_pid number","frontPid number","now_playing_bid string","nowPlayingBid string"]
A(app,['bundles','all_procs','allProcs'])
=> ["bundles array","all_procs array","allProcs array"]
(async function(){var S='com.apple.springboard',o=[];o.push(await app.is_running(S),await app.isRunning(S),T(await app.pid_for_bid(S)),T(await app.pidForBid(S)),T(await app.bid_for_pid(1)),T(await app.bidForPid(1)));return o})()
=> [true,true,"number","number","string","string"]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){var S='com.apple.Preferences';return [await app.localized_name(S),await app.localizedName(S),T(await app.bundle_path(S)),T(await app.bundlePath(S)),T(await app.team_id(S)),T(await app.teamId(S)),T(await app.data_path(S)),T(await app.dataPath(S))]})()
=> ["Settings","Settings","string","string","string","string","string","string"]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){var S='com.apple.Preferences';return [T(await app.group_info(S)),T(await app.groupInfo(S)),T(await app.plugin_info(S)),T(await app.pluginInfo(S)),T(await app.icon_data(S)),T(await app.iconData(S)),T(await app.entitlements(S))]})()
=> ["object","object","array","array","object","object","object"]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){var p=await app.pid_for_bid('com.apple.springboard');return [T(await app.info_for_pid(p)),T(await app.infoForPid(p)),T(await app.state_for_pid(p)),T(await app.stateForPid(p)),T(await app.used_memory(p)),T(await app.usedMemory(p))]})()
=> ["object","object","number","number","number","number"]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){var s=__jsc_native_sys;return [T(await s.cfversion()),T(await s.xtversion()),T(await s.mgcopyanswer('ProductType')),T(await s.MGCopyAnswer('ProductType')),T(await s.log('cb refjs')),await s.mgcopyanswer('cb_none')]})()
=> ["number","string","string","string","undefined",null]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){return [T(await bun_ffi.gc()),T(bun_ffi.allocArrayBuffer(8)),T(__jsc_native_bun_ffi.allocArrayBuffer(8))]})()
=> REJECT THROW Error: ffi.gc: cdata required
~ * ["undefined","object","object"] | a call without argument collects, as Bun does; the original wants a cdata
(async function(){var S='cb.refjs.none',o=[],l=['localized_name','bundle_path','data_path','team_id','group_info','plugin_info','icon_data','entitlements','pid_for_bid','is_running'];for(var i=0;i<l.length;i++){var v;try{v=await app[l[i]](S)}catch(e){v='THROW '+e.message}o.push([l[i],v===undefined?'undefined':v])}return o})()
=> [["localized_name",null],["bundle_path",null],["data_path",null],["team_id",null],["group_info",{}],["plugin_info",[]],["icon_data","Buffer(9881):89504e470d0a1a0a0000000d4948445200000078000000780806000000396436d2000000017352474200aece1ce90000006c655849664d4d002a000000080004011a0005000000010000003e011b0005000000010000004601280003000000010002000087690004000000010000004e00000000000000900000000100000090000000010002a00200040000000100000078a003000400000001000000780000000062c8bce80000000970485973000016250000162501495224f00000001c69444f540000000200"],["entitlements",null],["pid_for_bid",0],["is_running",false]]
~ 6 ["icon_data",null] | on the PC there are no icons; the iPhone gives the picture of an empty icon for an unknown app, as in the original
(async function(){var o=await device.is_vpn_on(),p=await device.vpn_status();return [Object.keys(o).map(function(k){return k+' '+T(o[k])}),Object.keys(p).map(function(k){return k+' '+T(p[k])}),JSON.stringify(o)===JSON.stringify(p)]})()
=> [["connected boolean","status string"],["connected boolean","status string"],true]
(async function(){var a=await app.info_for_pid(999999);return [T(a),a&&Object.keys(a),T(await app.state_for_pid(999999)),T(await app.used_memory(999999)),T(await app.bid_for_pid(999999))]})()
=> ["null",null,"number","number","string"]
(async function(){var S='cb.refjs.none',o=[],l=['localizedName','bundlePath','dataPath','teamId','groupInfo','pluginInfo','pidForBid','isRunning'];for(var i=0;i<l.length;i++){var v;try{v=await app[l[i]](S)}catch(e){v='THROW '+e.message}o.push([l[i],v===undefined?'undefined':v])}return o})()
=> [["localizedName",null],["bundlePath",null],["dataPath",null],["teamId",null],["groupInfo",{}],["pluginInfo",[]],["pidForBid",0],["isRunning",false]]
(async function(){return [T(await app.infoForPid(999999)),T(await app.stateForPid(999999)),T(await app.usedMemory(999999)),T(await app.bidForPid(999999))]})()
=> ["null","number","number","string"]
(async function(){var s=__jsc_native_sys;return [T(await s.version()),T(await s.cfversion()),T(await s.xtversion()),T(await s.port()),T(await s.mtime()),T(await s.log('cb refjs')),T(await s.msleep(1)),await s.mgcopyanswer('cb_none'),await s.MGCopyAnswer('cb_none')]})()
=> ["string","number","string","number","number","undefined","undefined",null,null]
[T(__jsc_native_sys.ctlbyname('hw.ncpu')),T(sys.ctlbyname('kern.ostype')),X(function(){return T(sys.ctlbyname('cb.none'))})]
=> ["object","object","THROW Error: sysctlbyname failed"]
~ ? names of Darwin, not answered by the PC
[T(bun_ffi.errno()),T(__jsc_native_bun_ffi.errno())]
=> ["number","number"]
(async function(){return [T(await app.type('com.apple.Preferences')),T(await device.type())]})()
=> ["string","string"]
~ ? the PC engine has no apps and no device answers: to be checked on the phone
(async function(){return [T(await app.type('cb.refjs.none')),T(await app.isRunning('cb.refjs.none'))]})()
=> ["null","boolean"]
]=====])
section("crypto", [=====[var C=crypto;var K16=Buffer.alloc(16,7),IV=Buffer.alloc(16,9),K32=Buffer.alloc(32,5);var RP=C.generateKeyPairSync("rsa",{modulusLength:1024});]=====], [=====[
[C.createHash('sha256').update('abc').digest('hex'),C.createHash('md5').update('a').update(Buffer.from('bc')).digest('base64'),C.createHash('sha1').update('616263','hex').digest('hex'),C.createHash('SHA512').update('').digest('hex'),C.createHash('sha384').digest('latin1').length,Buffer.isBuffer(C.createHash('md5').digest()),C.createHash('ripemd160').update('a').digest('hex')]
=> THROW Error: Digest method not supported
~11 ["ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","kAFQmDzST7DWlj99KOF/cg==","a9993e364706816aba3e25717850c26c9cd0d89d","cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e",48,true,"0bdc9d2d256b3ee9daae347be6f4dc835a467ffe"] | ripemd160 is there too; the original has not got it
(function(){var h=C.createHash('md5').update('a'),k=h.copy();return [h.update('b').digest('hex'),k.digest('hex'),X(function(){return h.digest()}),X(function(){return h.update('q')}),X(function(){return h.copy()})]})()
=> ["187ef4436122d1cc2f40dc2b92f0eba0","0cc175b9c0f1b6a831c399e269772661","THROW Error: Digest already called","THROW Error: Digest already called","[emitter]"]
~ 2 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | same text, with Node's error code added
~ 3 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | same text, with Node's error code added
~ 4 "THROW Error: Digest already called [ERR_CRYPTO_HASH_FINALIZED]" | checked when it is called, as in Node.js; the original accepts it
[X(function(){return C.createHash('nope')}),X(function(){return C.createHash()}),X(function(){return C.createHash('md5').update()}),X(function(){return C.createHash('md5').update(5)}),X(function(){return new C.Hash('md5').update('a').digest('hex')}),X(function(){return C.Hash('md5').update('a').digest('hex')}),X(function(){return C.createHash('shake128',{outputLength:4}).update('a').digest('hex')}),X(function(){return C.createHash('sha512-256').update('a').digest('hex')}),X(function(){return C.createHash('sha3-256').update('a').digest('hex')})]
=> ["THROW Error: Digest method not supported","THROW TypeError: algorithm must be a string","[emitter]","[emitter]","0cc175b9c0f1b6a831c399e269772661","0cc175b9c0f1b6a831c399e269772661","85c8de88d28866bf0868090b3961162bf82392f690d9e4730910f4af7c6ab3ee","THROW Error: Digest method not supported","80084bf2fba02475726feb2cab2d8215eab14bc6bdd8bfb2c8151257032ecd8b"]
~ 1 "THROW TypeError: algorithm must be a string [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 3 "THROW TypeError: The \"data\" argument must be of type string or an instance of Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 6 "85c8de88" | outputLength is honoured as in Node.js
~ 7 "455e518824bc0601f9fb858ff5c37d417d67c2f8e0df2babe4808858aea830f8" | a hash the original has not
[X(function(){return C.hash('md5','abc')}),X(function(){return C.hash('sha256','abc','base64')}),X(function(){return C.hash('sha1',Buffer.from('abc'),'buffer')}),X(function(){return C.hash('nope','a')}),X(function(){return C.hash('md5')})]
=> ["900150983cd24fb0d6963f7d28e17f72","ungWv48Bz+pBQUDeXa4iI7ADYaOWF3qctBD/YfIAFa0=","Buffer(20):a9993e364706816aba3e25717850c26c9cd0d89d","THROW Error: Digest method not supported","d41d8cd98f00b204e9800998ecf8427e"]
[C.createHmac('sha256','k').update('d').digest('hex'),C.createHmac('md5',Buffer.from('k')).update('d').digest('base64'),C.createHmac('sha512',C.createSecretKey(Buffer.from('k'))).update('d').digest('hex').slice(0,20),X(function(){return C.createHmac('nope','k')}),X(function(){return C.createHmac('md5')}),X(function(){return C.createHmac('md5',5)}),X(function(){return new C.Hmac('md5','k').update('d').digest('hex')}),X(function(){var h=C.createHmac('md5','k');h.digest();return h.digest('hex')})]
=> ["e7ea21c3bcb63a4da3ad78503168d36bdca0be622382ea60a108fad4e4966679","fzMO2zqE8xf3ykM9YDj/mg==","520b18b6132ed5f13207","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW TypeError: key must be provided","[emitter]","7f330edb3a84f317f7ca433d6038ff9a","THROW Error: Digest already called"]
~ 2 "75e6621bf12000a13d8d" | the right HMAC for a KeyObject; the original hashes with another key
~ 4 "THROW TypeError: key must be provided [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 5 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received type number (5) [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 7 "" | a second digest() is empty as in Node.js
(function(){var c=C.createCipheriv('aes-128-cbc',K16,IV),a=c.update('hello','utf8','hex')+c.final('hex'),d=C.createDecipheriv('aes-128-cbc',K16,IV),b=d.update(a,'hex','utf8')+d.final('utf8');return [a,b,Object.prototype.toString.call(c),c.constructor===C.Cipher,d.constructor===C.Decipher,c instanceof C.Cipher,d instanceof C.Decipher]})()
=> ["dce33d8f09d887f5aaabb384bf210468","hello","[object Cipher]",true,false,true,false]
~ 4 true | the object is an instance of its class
~ 6 true | the object is an instance of its class
(function(){return ['aes-128-ecb','aes-192-cbc','aes-256-cbc','aes-256-ctr','aes-128-cfb','aes-128-ofb','des-ede3-cbc','aes-256-gcm','chacha20-poly1305','des-cbc','rc4','bf-cbc','aes-128-ccm','camellia-128-cbc','sm4-cbc'].map(function(n){return n+' '+X(function(){var k={'aes-192-cbc':24,'des-ede3-cbc':24,'des-cbc':8}[n]||(/256|chacha/.test(n)?32:16),v=/ecb|rc4/.test(n)?null:Buffer.alloc(/des|bf/.test(n)?8:/gcm|chacha|ccm/.test(n)?12:16,3),c=C.createCipheriv(n,Buffer.alloc(k,1),v,/ccm|chacha/.test(n)?{authTagLength:16}:undefined);return c.update('data','utf8','hex')+c.final('hex')+(/gcm|chacha|ccm/.test(n)?' '+c.getAuthTag().toString('hex'):'')})})})()
=> ["aes-128-ecb a1dbcee8173bab76709a9b85b25cd68b","aes-192-cbc 24d40f7f86dec172e6ae142c52ca29b8","aes-256-cbc 059691e8a0af1ef4d6d4c64f77feb4d0","aes-256-ctr 9b5375cd","aes-128-cfb THROW Error: Unknown cipher: aes-128-cfb","aes-128-ofb THROW Error: Unknown cipher: aes-128-ofb","des-ede3-cbc 099ae52315bd7612","aes-256-gcm 9c0060fb 4f611198d09402cd338c56fff84b801d","chacha20-poly1305 ea69f22a 505dbe7460b30ff32c8633510bd96ea7","des-cbc 099ae52315bd7612","rc4 62697a6f","bf-cbc 0b0dcf22f0f8f3e7","aes-128-ccm THROW Error: Unknown cipher: aes-128-ccm","camellia-128-cbc THROW Error: Unknown cipher: camellia-128-cbc","sm4-cbc THROW Error: Unknown cipher: sm4-cbc"]
~ 4 "aes-128-cfb 025d737a" | a cipher the original has not
~ 5 "aes-128-ofb 025d737a" | a cipher the original has not
~ 9 "des-cbc THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | old ciphers live in a part of OpenSSL the PC does not load, as in Node.js 20
~ 10 "rc4 THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | old ciphers live in a part of OpenSSL the PC does not load, as in Node.js 20
~ 11 "bf-cbc THROW Error: error:0308010C:digital envelope routines::unsupported [ERR_OSSL_EVP_UNSUPPORTED]" | old ciphers live in a part of OpenSSL the PC does not load, as in Node.js 20
~ 12 "aes-128-ccm 07b6a3ca 4e391967aac76d88ab94a67a33828381" | a cipher the original has not
~ 13 "camellia-128-cbc d16022638176f4dbc0da539ad4df72f2" | a cipher the original has not
~ 14 "sm4-cbc 5d99bcafd1674a46e67c683aaf9fa9b6" | a cipher the original has not
(function(){var c=C.createCipheriv('aes-256-gcm',K32,IV.subarray(0,12));c.setAAD(Buffer.from('aad'));var a=c.update('secret','utf8','hex')+c.final('hex'),t=c.getAuthTag(),d=C.createDecipheriv('aes-256-gcm',K32,IV.subarray(0,12));d.setAAD(Buffer.from('aad'));d.setAuthTag(t);var b=d.update(a,'hex','utf8')+d.final('utf8'),e=C.createDecipheriv('aes-256-gcm',K32,IV.subarray(0,12));e.setAuthTag(Buffer.alloc(16));e.update(a,'hex');return [a,t,b,X(function(){return e.final()})]})()
=> ["a0ec46c21a93","Buffer(16):820a66a3eecc5430e256b489c597bfc0","secret","THROW Error: Decryption failed"]
[X(function(){return C.createCipheriv('nope',K16,IV)}),X(function(){return C.createCipheriv('aes-128-cbc',K32,IV)}),X(function(){return C.createCipheriv('aes-128-cbc',K16,Buffer.alloc(3))}),X(function(){return C.createCipheriv('aes-128-cbc',K16)}),X(function(){return C.createCipheriv('aes-128-cbc')}),X(function(){return C.createCipheriv()}),X(function(){return C.createCipheriv('aes-128-cbc',K16,null)}),X(function(){var d=C.createDecipheriv('aes-128-cbc',K16,IV);d.update('0011','hex');return d.final()}),X(function(){var d=C.createDecipheriv('aes-128-cbc',K16,IV);d.update(Buffer.alloc(16));return d.final()}),X(function(){var c=C.createCipheriv('aes-128-cbc',K16,IV);c.setAutoPadding(false);c.update('a');return c.final()})]
=> ["[emitter]","[emitter]","[emitter]","[emitter]","THROW TypeError: key must be provided","THROW TypeError: algorithm must be a string","[emitter]","THROW Error: Decryption failed","THROW Error: Decryption failed","THROW Error: Encryption failed"]
~ 0 "THROW Error: Unknown cipher [ERR_CRYPTO_UNKNOWN_CIPHER]" | checked when it is called, as in Node.js; the original accepts it
~ 1 "THROW RangeError: Invalid key length [ERR_CRYPTO_INVALID_KEYLEN]" | checked when it is called, as in Node.js; the original accepts it
~ 2 "THROW TypeError: Invalid initialization vector [ERR_CRYPTO_INVALID_IV]" | checked when it is called, as in Node.js; the original accepts it
~ 3 "THROW TypeError: The \"iv\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 4 "THROW TypeError: key must be provided [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 5 "THROW TypeError: algorithm must be a string [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 6 "THROW TypeError: Invalid initialization vector [ERR_CRYPTO_INVALID_IV]" | checked when it is called, as in Node.js; the original accepts it
~ 7 "THROW Error: error:1C80006B:Provider routines::wrong final block length [ERR_OSSL_WRONG_FINAL_BLOCK_LENGTH]" | the text and code of OpenSSL as in Node.js
~ 8 "THROW Error: error:1C800064:Provider routines::bad decrypt [ERR_OSSL_BAD_DECRYPT]" | the text and code of OpenSSL as in Node.js
~ 9 "THROW Error: error:1C80006B:Provider routines::wrong final block length [ERR_OSSL_WRONG_FINAL_BLOCK_LENGTH]" | the text and code of OpenSSL as in Node.js
[C.pbkdf2Sync('p','s',10,16,'sha1'),C.pbkdf2Sync(Buffer.from('p'),Buffer.from('s'),1,8,'sha256'),X(function(){return C.pbkdf2Sync('p','s',0,16,'sha1')}),X(function(){return C.pbkdf2Sync('p','s',1,16,'nope')}),X(function(){return C.pbkdf2Sync('p','s',1,16)}),X(function(){return C.pbkdf2Sync('p','s',1,-1,'md5')})]
=> ["Buffer(16):bc9be2c2dbfc9a160d9bd1ca9683e4b1","Buffer(8):372cc9815244c4a2","THROW RangeError: The value of \"iterations\" is out of range. It must be >= 1 && <= 2147483647. Received 0 [ERR_OUT_OF_RANGE]","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW TypeError: The \"digest\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]","THROW RangeError: The value of \"keylen\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]"]
CB(function(cb){C.pbkdf2('p','s',10,16,'sha1',cb)})
=> [null,"Buffer(16):bc9be2c2dbfc9a160d9bd1ca9683e4b1"]
X(function(){return C.pbkdf2('p','s',10,16,'nope',function(){})})
=> "undef"
[C.scryptSync('p','s',16),C.scryptSync('p','s',16,{N:1024,r:8,p:1}),X(function(){return C.scryptSync('p','s',16,{N:3})}),X(function(){return C.scryptSync('p','s')})]
=> ["Buffer(16):4329787752e75d1de359a05806e492d4","Buffer(16):c0ed26d3daf65eab8e4d293216af3fc6","THROW RangeError: Invalid scrypt params [ERR_CRYPTO_INVALID_SCRYPT_PARAMS]","THROW RangeError: The value of \"keylen\" is out of range. It must be >= 0 && <= 2147483647. Received undefined [ERR_OUT_OF_RANGE]"]
~ 3 "THROW TypeError: The \"keylen\" argument must be of type number. Received undefined [ERR_INVALID_ARG_TYPE]" | another kind of error, Node's
CB(function(cb){C.scrypt('p','s',16,cb)})
=> [null,"Buffer(16):4329787752e75d1de359a05806e492d4"]
CB(function(cb){C.scrypt('p','s',16,{N:16},cb)})
=> [null,"Buffer(16):4efe92b5bba5ee1837b4b02b67dc2dbd"]
[X(function(){return C.hkdfSync('sha256','k','s','i',20)}),X(function(){return C.hkdfSync('nope','k','s','i',20)}),X(function(){return C.hkdfSync('sha256','k','s','i',99999)})]
=> ["Buffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54","THROW TypeError: Invalid digest: nope [ERR_CRYPTO_INVALID_DIGEST]","THROW Error: Invalid key length"]
~ 2 "THROW RangeError: Invalid key length [ERR_CRYPTO_INVALID_KEYLEN]" | Node's kind of error, same text
CB(function(cb){C.hkdf('sha256','k','s','i',20,cb)})
=> [null,"Buffer(20):02b0929a9d46e9236e23320ea2a8c3b46b410a54"]
[C.randomBytes(5).length,Buffer.isBuffer(C.randomBytes(1)),C.randomBytes(0).length,X(function(){return C.randomBytes(-1)}),X(function(){return C.randomBytes('a')}),C.randomInt(5)<5,C.randomInt(3,4),X(function(){return C.randomInt(4,3)}),X(function(){return C.randomInt()}),/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/.test(C.randomUUID()),C.randomFillSync(Buffer.alloc(4)).length,C.getRandomValues(new Uint8Array(3)).length,X(function(){return C.getRandomValues([1])}),X(function(){return C.randomFillSync('a')}),X(function(){return C.randomInt(1.5)})]
=> [5,true,0,"THROW RangeError: The value of \"size\" is out of range. It must be >= 0 && <= 2147483647. Received -1 [ERR_OUT_OF_RANGE]","THROW TypeError: The \"size\" argument must be of type number. Received type string ('a') [ERR_INVALID_ARG_TYPE]",true,3,"THROW RangeError: min must be less than max [ERR_OUT_OF_RANGE]","THROW TypeError: min and max must be safe integers [ERR_INVALID_ARG_TYPE]",true,4,3,"THROW TypeError: Expected a TypedArray","THROW TypeError: buffer must be a TypedArray or ArrayBuffer","THROW TypeError: min and max must be safe integers [ERR_INVALID_ARG_TYPE]"]
~ 13 "THROW TypeError: buffer must be a TypedArray or ArrayBuffer [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
CB(function(cb){C.randomBytes(4,function(e,b){cb(e,b.length)})})
=> [null,4]
CB(function(cb){C.randomFill(Buffer.alloc(6),function(e,b){cb(e,b.length)})})
=> [null,6]
CB(function(cb){C.randomInt(1,2,cb)})
=> [null,1]
[C.timingSafeEqual(Buffer.from('a'),Buffer.from('a')),C.timingSafeEqual(Buffer.from('a'),Buffer.from('b')),X(function(){return C.timingSafeEqual(Buffer.from('a'),Buffer.from('bc'))}),X(function(){return C.timingSafeEqual('a','a')})]
=> [true,false,"THROW RangeError: Input buffers must have the same byte length [ERR_CRYPTO_TIMING_SAFE_EQUAL_LENGTH]","THROW TypeError: The \"buf1\" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]"]
[C.getHashes().indexOf('sha256')>=0,C.getCiphers().indexOf('aes-128-cbc')>=0,C.getCurves().indexOf('prime256v1')>=0,C.getFips(),X(function(){return C.setFips(0)}),X(function(){return C.setFips(false)}),C.getHashes().length>10,C.getCiphers().length>20,C.getCurves().length>3]
=> [true,true,true,0,"undef","undef",true,true,true]
(function(){var k=C.createSecretKey(Buffer.from('key!'));return [k.type,k.symmetricKeySize,k.export(),k.export({format:'jwk'}),k instanceof C.KeyObject,Object.prototype.toString.call(k),X(function(){return C.createSecretKey()}),X(function(){return C.createSecretKey('6b','hex').export()}),X(function(){return C.createSecretKey('kk').export()}),k.equals(C.createSecretKey(Buffer.from('key!'))),X(function(){return new C.KeyObject()})]})()
=> ["secret",4,"Buffer(4):6b657921","Buffer(4):6b657921",true,"[object KeyObject]","THROW TypeError: undefined is not an object (evaluating 'Buffer.isBuffer(key)')","Buffer(1):6b","Buffer(2):6b6b",true,["KeyObject",{"_type":"undef","_key":"undef","_options":{}}]]
~ 3 {"kty":"oct","k":"a2V5IQ"} | the jwk form is honoured as in Node.js
~ 6 "THROW TypeError: The \"key\" argument must be an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 10 "THROW TypeError: The argument 'type' is invalid. Received undefined [ERR_INVALID_ARG_VALUE]" | checked when it is called, as in Node.js; the original accepts it
(function(){var k=C.generateKeySync('aes',{length:128}),h=C.generateKeySync('hmac',{length:64});return [k.type,k.symmetricKeySize,h.symmetricKeySize,X(function(){return C.generateKeySync('aes',{length:5})}),X(function(){return C.generateKeySync('nope',{length:128})}),X(function(){return C.generateKeySync('hmac',{length:3})})]})()
=> ["secret",16,8,"THROW Error: Invalid AES key length. Must be 128, 192, or 256 bits","THROW Error: Unsupported key type: nope. Supported types: aes, hmac","THROW Error: Invalid HMAC key length. Must be between 8 and 65536 bits"]
~ 3 "THROW TypeError: Invalid AES key length. Must be 128, 192, or 256 bits [ERR_INVALID_ARG_VALUE]" | Node's kind of error, same text
~ 4 "THROW TypeError: Unsupported key type: nope. Supported types: aes, hmac [ERR_INVALID_ARG_VALUE]" | Node's kind of error, same text
~ 5 "THROW RangeError: Invalid HMAC key length. Must be between 8 and 65536 bits [ERR_OUT_OF_RANGE]" | Node's kind of error, same text
CB(function(cb){C.generateKey('aes',{length:256},function(e,k){cb(e,k&&k.symmetricKeySize)})})
=> [null,32]
(function(){var p=C.generateKeyPairSync('rsa',{modulusLength:1024}),m=Buffer.from('msg');var s=C.sign('sha256',m,p.privateKey);return [p.publicKey.type,p.privateKey.type,p.publicKey.asymmetricKeyType,p.publicKey.asymmetricKeyDetails,s.length,C.verify('sha256',m,p.publicKey,s),C.verify('sha256',Buffer.from('q'),p.publicKey,s)]})()
=> ["undef","undef","undef","undef",128,true,false]
~ 0 "public" | key pairs are KeyObjects as in Node.js; the original gives PEM text
~ 1 "private" | key pairs are KeyObjects as in Node.js; the original gives PEM text
~ 2 "rsa" | key pairs are KeyObjects as in Node.js; the original gives PEM text
~ 3 {"modulusLength":1024,"publicExponent":"65537n"} | key pairs are KeyObjects as in Node.js; the original gives PEM text
(function(){var m=Buffer.from('msg'),e=C.publicEncrypt(RP.publicKey,m),f=C.privateEncrypt(RP.privateKey,m);return [e.length,C.privateDecrypt(RP.privateKey,e).toString(),f.length,C.publicDecrypt(RP.publicKey,f).toString(),X(function(){return C.privateDecrypt(RP.privateKey,Buffer.alloc(128))}),X(function(){return C.publicEncrypt(RP.publicKey,Buffer.alloc(200))}),X(function(){return C.publicEncrypt('junk',m)})]})()
=> [128,"msg",128,"msg","THROW Error: RSA decryption failed","THROW Error: RSA encryption failed","THROW Error: Invalid public key"]
~ 4 "THROW Error: error:02000079:rsa routines::oaep decoding error [ERR_OSSL_RSA_OAEP_DECODING_ERROR]" | the text and code of OpenSSL as in Node.js
~ 5 "THROW Error: error:0200006E:rsa routines::data too large for key size [ERR_OSSL_RSA_DATA_TOO_LARGE_FOR_KEY_SIZE]" | the text and code of OpenSSL as in Node.js
~ 6 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | the text and code of OpenSSL as in Node.js
(function(){var s=C.createSign('SHA256');s.update('a');s.write('b');s.end();var g=s.sign(RP.privateKey),v=C.createVerify('SHA256');v.update('ab');var w=C.createVerify('RSA-SHA256');w.update('zz');return [g.length,v.verify(RP.publicKey,g),w.verify(RP.publicKey,g),s instanceof C.Sign,v instanceof C.Verify,X(function(){return C.createSign('nope')}),X(function(){return C.createSign()}),X(function(){return C.createSign('SHA1').sign()}),X(function(){return new C.Sign('SHA1') instanceof C.Sign}),X(function(){return new C.Verify('SHA1') instanceof C.Verify})]})()
=> [128,true,false,true,true,"[emitter]","THROW TypeError: algorithm must be a string","THROW TypeError: undefined is not an object (evaluating 'privateKey.key')",true,true]
~ 5 "THROW TypeError: Invalid digest [ERR_CRYPTO_INVALID_DIGEST]" | checked when it is called, as in Node.js; the original accepts it
~ 6 "THROW TypeError: The \"algorithm\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 7 "THROW Error: No key provided to sign [ERR_CRYPTO_SIGN_KEY_REQUIRED]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(function(){var a=RP.publicKey.export({type:'spki',format:'pem'}),b=RP.privateKey.export({type:'pkcs8',format:'pem'}),c=RP.publicKey.export({type:'pkcs1',format:'der'}),d=RP.privateKey.export({format:'jwk'});return [a.split('\n')[0],b.split('\n')[0],Buffer.isBuffer(c),Object.keys(d).sort(),C.createPublicKey(a).equals(RP.publicKey),C.createPrivateKey(b).equals(RP.privateKey),C.createPublicKey(b).type,C.createPublicKey(RP.privateKey).type,C.createPublicKey({key:c,format:'der',type:'pkcs1'}).type,C.createPrivateKey({key:d,format:'jwk'}).type]})()
=> THROW TypeError: RP.publicKey.export is not a function. (In 'RP.publicKey.export({type:'spki',format:'pem'})', 'RP.publicKey.export' is undefined)
~ * ["-----BEGIN PUBLIC KEY-----","-----BEGIN PRIVATE KEY-----",true,["d","dp","dq","e","kty","n","p","q","qi"],true,true,"public","public","public","private"] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
[X(function(){return C.createPublicKey('junk')}),X(function(){return C.createPrivateKey('junk')}),X(function(){return C.createPublicKey()}),X(function(){return C.createPrivateKey(5)}),X(function(){return RP.publicKey.export()}),X(function(){return C.sign('sha256',Buffer.from('a'))}),X(function(){return C.verify('sha256',Buffer.from('a'),RP.publicKey)})]
=> [["KeyObject",{"_type":"public","_key":"junk","_options":{}}],["KeyObject",{"_type":"private","_key":"junk","_options":{}}],"THROW TypeError: Key must be a string or object","THROW TypeError: Key must be a string or object","THROW TypeError: RP.publicKey.export is not a function. (In 'RP.publicKey.export()', 'RP.publicKey.export' is undefined)","THROW TypeError: undefined is not an object (evaluating 'privateKey.key')",false]
~ 0 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | the text and code of OpenSSL as in Node.js
~ 1 "THROW Error: error:1E08010C:DECODER routines::unsupported [ERR_OSSL_UNSUPPORTED]" | the text and code of OpenSSL as in Node.js
~ 2 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, DataView, KeyObject, or CryptoKey. Received undefined [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 3 "THROW TypeError: The \"key\" argument must be of type string or an instance of ArrayBuffer, Buffer, TypedArray, or DataView. Received type number (5) [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
~ 4 "THROW TypeError: The \"options\" argument must be of type object. Received undefined [ERR_INVALID_ARG_TYPE]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 5 "THROW Error: No key provided to sign [ERR_CRYPTO_SIGN_KEY_REQUIRED]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 6 "THROW TypeError: The \"signature\" argument must be an instance of Buffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | checked when it is called, as in Node.js; the original accepts it
(function(){return ['ec','ed25519','x25519'].map(function(t){return X(function(){var p=C.generateKeyPairSync(t,t==='ec'?{namedCurve:'P-256'}:undefined),m=Buffer.from('m');var r=[t,p.publicKey.asymmetricKeyType,p.publicKey.asymmetricKeyDetails];if(t!=='x25519'){var s=C.sign(t==='ec'?'sha256':null,m,p.privateKey);r.push(t==='ec'?s.length>60:s.length,C.verify(t==='ec'?'sha256':null,m,p.publicKey,s))}return r})})})()
=> [["ec","undef","undef",true,true],"THROW Error: Signing failed",["x25519","undef","undef"]]
~ 0 ["ec","ec",{"namedCurve":"prime256v1"},true,true] | key pairs are KeyObjects as in Node.js; the original gives PEM text
~ 1 ["ed25519","ed25519",{},64,true] | Ed25519 signs here; the original fails
~ 2 ["x25519","x25519",{}] | key pairs are KeyObjects as in Node.js; the original gives PEM text
CB(function(cb){C.generateKeyPair('rsa',{modulusLength:1024,publicKeyEncoding:{type:'spki',format:'pem'},privateKeyEncoding:{type:'pkcs1',format:'pem'}},function(e,a,b){cb(e,typeof a==='string'&&a.split('\n')[0],typeof b==='string'&&b.split('\n')[0])})})
=> [null,"-----BEGIN RSA PUBLIC KEY-----","-----BEGIN RSA PRIVATE KEY-----"]
~ 1 "-----BEGIN PUBLIC KEY-----" | spki is honoured; the original writes pkcs1
[X(function(){return C.generateKeyPairSync('nope')}),X(function(){return C.generateKeyPairSync('rsa')}),X(function(){return C.generateKeyPairSync('ec',{namedCurve:'zz'})})]
=> ["THROW Error: Unsupported key type: nope. Supported: rsa, ec, x25519, ed25519, x448, ed448",{"privateKey":"-----BEGIN RSA PRIVATE KEY-----\nMIIEowIBAAKCAQEA3finOti6X+wzsXpHLn0ZR8/6I1QaZPXLyQ383Ug44ClRIF89\nsWV4KP6/EIf0u17qeWzn/YTczN/EGHnwWJlsW/1wP9M1dFi+njYxc3vsk3DQjapO\nHfujmRt3+UIeISZlH/3YpPrfYf1YQvoGcsueBeaFBnipvJ2juflfu5q0JTaJoVby\n82s0lYo2UWrlNLWdYErj+Xo7RwFy6VdQD131De9k/WwyE4Q3TvNJ/g/JndYuvwYg\n9o+tlTZl+CBsy4m8Q+D/9wfPGAYYxIvfxAZ/nXkVMxX0ctK57+phTPSVzHdRYLmg\nH0KnPAmJRU7fPsp15h08BtkhhbnTvx0sBopEOQIDAQABAoIBAENmiYD45j7SPjAZ\n7RtUqSSBJncrxof5itOWB745e+u1IAkwYk9HfGEWWXXvkoSCobgVNaxpd5JOMAEu\npaiBjcGxBzCaNZUKjXcFBacHbiKnEuyxVd8M1fRbvuZVCUkPm41HS01tT/81KmPL\n/8FDyswH30TDxuabB2glLMiOhTz27ZpBUV7AdQFVycdOUPwMhcRLNjSEJtP1bVgW\nqQtr7AvZrnjruKJVh/fro1st5uDBWEvY9DMmnJx5c06As2EZcjrGc4T0LR0pv32m\nTBvoQYircHL6+P2APFkHeFpTq36NTCOUGgsjFIQeXhLKMyy4DUPhv8tA8Elnkr2B\nds2HdgECgYEA9/sETybuYFg9s9yXh4TRanC2QK2UmYT46WXZEvzL/rbMxtYZynOD\nIBDc28kMd98t9mFJeTYPG2phvTfKDx+f0mSfcAqCirEB/ghf0AgI6C56ENTa0Pc6\njq099fuVTUI6EdtuEhY6aaIQ1U3Adb+lF+EZVYVmBMVjq2ilvBayRakCgYEA5SZP\nm9Ju4yOV81btgKXJUJ3APdOCEglMZH8RVyJ1QYW7uYv+3p6JHT6OSKiR4YifxIU9\nc8dcgKHTK3QT29+Dx4wXpX3+hoH+ieP6IBHD465uM617kEHlIBPz4Cd8VVMD8Ql8\nXe65GpHAsHP5++gTy3hX/FyzIY7jTZQ2cVbVBBECgYAHuviAaytFL5sEz1yd6eMJ\nWWglDgQy4PVNeVJSCDVnxFUP4b6+E+nDhyMLavILjpaFNrUupSPFbASN/H49CHRX\n/7EEsh8tqaTxQVuTRZzZeBFwEuKbXwmhRv9GeshFt0nOIrQEtlKt1lKGA717LjU8\nUFUU2Gq8vVaFEmcQPPjjuQKBgHn/56qCYt8zdwZTZad0nLX7BvrjvQB1SuLGdCj8\nA4ma9dNXoZ5MsZuMTpyIgwKchtNOTOVzYuBpR9B+wIPzgGmhQIWviu96DlbDtcuV\nKcHygGGrH3oyWxa1CMZyv1N+Gz8dWcV477whlYFcfd+MM93EeLO3dveK56HKIyI8\npLTBAoGBAOmtV6K4XQ2pDr0hq7GcUo0KzTykEG","publicKey":"-----BEGIN RSA PUBLIC KEY-----\nMIIBCgKCAQEA3finOti6X+wzsXpHLn0ZR8/6I1QaZPXLyQ383Ug44ClRIF89sWV4\nKP6/EIf0u17qeWzn/YTczN/EGHnwWJlsW/1wP9M1dFi+njYxc3vsk3DQjapOHfuj\nmRt3+UIeISZlH/3YpPrfYf1YQvoGcsueBeaFBnipvJ2juflfu5q0JTaJoVby82s0\nlYo2UWrlNLWdYErj+Xo7RwFy6VdQD131De9k/WwyE4Q3TvNJ/g/JndYuvwYg9o+t\nlTZl+CBsy4m8Q+D/9wfPGAYYxIvfxAZ/nXkVMxX0ctK57+phTPSVzHdRYLmgH0Kn\nPAmJRU7fPsp15h08BtkhhbnTvx0sBopEOQIDAQAB\n-----END RSA PUBLIC KEY-----\n"},"THROW Error: EC key generation failed. Supported curves: P-256, P-384, P-521"]
~ 0 "THROW TypeError: Unsupported key type: nope. Supported: rsa, ec, x25519, ed25519, x448, ed448 [ERR_INVALID_ARG_VALUE]" | Node's kind of error, same text
~ 1 {"publicKey":["KeyObject",{}],"privateKey":["KeyObject",{}]} | key pairs are KeyObjects as in Node.js; the original gives PEM text
~ 2 "THROW TypeError: EC key generation failed. Supported curves: P-256, P-384, P-521 [ERR_CRYPTO_INVALID_CURVE]" | Node's kind of error, same text
(function(){var a=C.createECDH('prime256v1'),b=C.createECDH('prime256v1');a.generateKeys();b.generateKeys();var c=C.createECDH('secp384r1');c.setPrivateKey(Buffer.alloc(48,1));return [a.computeSecret(b.getPublicKey()).equals(b.computeSecret(a.getPublicKey())),a.getPublicKey('hex','compressed').length,a.getPublicKey().length,a.getPrivateKey().length,c.getPublicKey('hex'),a instanceof C.ECDH,X(function(){return C.createECDH('nope')}),X(function(){return a.computeSecret(Buffer.from('a'))}),X(function(){return new C.ECDH('prime256v1').generateKeys().length})]})()
=> [true,130,65,32,null,true,"THROW Error: Unsupported curve: nope","THROW Error: ECDH computation failed",65]
~ 1 66 | the compressed form is honoured; the original writes the long one
~ 4 "0443e3af2a0db9086750976877650f426d2157a45e10de646ff857198b226df0d4b2243408e03ba711d9c34c51cb344413dd12e3cea20d5112f06b0831d2ea139ba34061f8310e9744fd18d915ef34f6f2c670e34c63eeb80bcc613ecb91f2c196" | the public key belongs to the private key that was set; the original has none
~ 6 "THROW TypeError: Unsupported curve: nope [ERR_CRYPTO_INVALID_CURVE]" | Node's kind of error, same text
~ 7 "THROW Error: ECDH computation failed [ERR_CRYPTO_ECDH_INVALID_PUBLIC_KEY]" | same text, with Node's error code added
(function(){var c=C.createECDH('prime256v1');c.setPrivateKey(Buffer.alloc(32,1));var u=c.getPublicKey(),z=C.ECDH.convertKey(u,'prime256v1',undefined,undefined,'compressed');return [z,C.ECDH.convertKey(z,'prime256v1',undefined,'hex','uncompressed'),X(function(){return C.ECDH.convertKey('zz','prime256v1')}),X(function(){return C.ECDH.convertKey(u,'nope')})]})()
=> THROW TypeError: key is required
~ * ["Buffer(33):026ff03b949241ce1dadd43519e6960e0a85b41a69a05c328103aa2bce1594ca16","046ff03b949241ce1dadd43519e6960e0a85b41a69a05c328103aa2bce1594ca163c4f753a55bf01dc53f6c0b0c7eee78b40c6ff7d25a96e2282b989cef71c144a","THROW TypeError: Invalid key format","THROW TypeError: Unsupported curve: nope"] | the keys can be converted here; in the original the public key is missing after setPrivateKey
(function(){var p=C.generateKeyPairSync('x25519'),q=C.generateKeyPairSync('x25519');return [C.diffieHellman({privateKey:p.privateKey,publicKey:q.publicKey}).equals(C.diffieHellman({privateKey:q.privateKey,publicKey:p.publicKey})),X(function(){return C.diffieHellman()}),X(function(){return C.diffieHellman({})})]})()
=> [true,"THROW TypeError: options must be an object","THROW TypeError: privateKey and publicKey are required"]
~ 1 "THROW TypeError: options must be an object [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 2 "THROW TypeError: privateKey and publicKey are required [ERR_INVALID_ARG_VALUE]" | same text, with Node's error code added
(function(){var P=C.createDiffieHellman(Buffer.from('ffffffffffffffffc90fdaa22168c234c4c6628b80dc1cd129024e088a67cc74020bbea63b139b22514a08798e3404ddef9519b3cd3a431b302b0a6df25f14374fe1356d6d51c245e485b576625e7ec6f44c42e9a63a3620ffffffffffffffff','hex'),2);P.setPrivateKey(Buffer.from('05','hex'));P.generateKeys();return [P.getGenerator('hex'),P.getPrime().length,P.getPublicKey('hex').length>0,P.verifyError,P instanceof C.DiffieHellman,X(function(){return C.createDiffieHellman()}),X(function(){return C.createDiffieHellman(5)})]})()
=> ["02",96,true,0,true,"THROW Error: Failed to create DH parameters","THROW Error: Prime length must be between 512 and 8192"]
[C.checkPrimeSync(Buffer.from([7])),C.checkPrimeSync(Buffer.from([8])),C.checkPrimeSync(7n)]
=> [true,false,true]
CB(function(cb){C.checkPrime(Buffer.from([11]),cb)})
=> [null,true]
CB(function(cb){C.checkPrime(12n,cb)})
=> [null,false]
[X(function(){return C.generatePrimeSync(16).byteLength}),X(function(){return typeof C.generatePrimeSync(16,{bigint:true})}),X(function(){return C.checkPrimeSync(C.generatePrimeSync(32))}),X(function(){return Object.prototype.toString.call(C.generatePrimeSync(16))})]
=> [2,"bigint",true,"[object Uint8Array]"]
CB(function(cb){C.generatePrime(24,function(e,p){cb(e,p&&p.byteLength)})})
=> [null,3]
C.subtle.digest('SHA-256',Buffer.from('abc'))
=> "ArrayBuffer(32):ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
(function(){var x=new C.X509Certificate("-----BEGIN CERTIFICATE-----\nMIIB2DCCAX6gAwIBAgIUZI3zbB6awyDUvF8S1XD5UpNBdDowCgYIKoZIzj0EAwIw\nMjELMAkGA1UEBhMCWFgxDjAMBgNVBAoMBXJlZmpzMRMwEQYDVQQDDApyZWZqcy50\nZXN0MCAXDTI2MTIyODExNTgzOVoYDzIxMjYxMjA0MTE1ODM5WjAyMQswCQYDVQQG\nEwJYWDEOMAwGA1UECgwFcmVmanMxEzARBgNVBAMMCnJlZmpzLnRlc3QwWTATBgcq\nhkjOPQIBBggqhkjOPQMBBwNCAAT5y2xXXa+LgulW7HtQZ60RIFcgmSufdlMVvrfO\nlVZMXxmCpPm1qeCF6I9jpu1oQpACiIWh6DA1ZhuFM0fLCv9qo3AwbjAdBgNVHQ4E\nFgQU6aZNJOwQ/coTrH5La9y/CJP588wwHwYDVR0jBBgwFoAU6aZNJOwQ/coTrH5L\na9y/CJP588wwDwYDVR0TAQH/BAUwAwEB/zAbBgNVHREEFDASggpyZWZqcy50ZXN0\nhwR/AAABMAoGCCqGSM49BAMCA0gAMEUCIQDrkZoQuxfXIO+6YkyLI6JJTLdXbeDj\nxNbtCOl6zMShXAIgGBuk685v+qAZr7VIYT4QKulAVwRnF7VgkH1mMJk25M8=\n-----END CERTIFICATE-----\n");return [x.subject,x.issuer,x.subjectAltName,typeof x.serialNumber,x.fingerprint&&x.fingerprint.length,x.fingerprint256&&x.fingerprint256.length,typeof x.validFrom,typeof x.validTo,x.ca,x.publicKey&&x.publicKey.type,x.toString().slice(0,27),x.raw&&x.raw.length]})()
=> ["CN=refjs.test,O=refjs,C=XX","CN=refjs.test,O=refjs,C=XX","DNS:refjs.test, IP Address:127.0.0.1","string",59,95,"string","string",true,"public","-----BEGIN CERTIFICATE-----",476]
]=====])
section("dns", [=====[var srv=require('dgram').createSocket('udp4');function name(n){return Buffer.concat(n.split('.').map(function(l){return Buffer.concat([Buffer.from([l.length]),Buffer.from(l)])}).concat([Buffer.from([0])]))}function rr(type,ttl,data){var h=Buffer.alloc(12);h.writeUInt16BE(0xc00c,0);h.writeUInt16BE(type,2);h.writeUInt16BE(1,4);h.writeUInt32BE(ttl,6);h.writeUInt16BE(data.length,10);return Buffer.concat([h,data])}srv.on('error',function(e){globalThis.SE=String(e)});srv.on('message',function(m,r){var qend=12;while(m[qend])qend+=m[qend]+1;qend+=5;var type=m.readUInt16BE(qend-4),q=m.subarray(12,qend),ans=[],rcode=0,qn='';for(var i=12;m[i];i+=m[i]+1)qn+=(qn?'.':'')+m.toString('latin1',i+1,i+1+m[i]);if(qn==='nx.test')rcode=3;else if(type===1)ans=[rr(1,60,Buffer.from([10,0,0,1])),rr(1,61,Buffer.from([10,0,0,2]))];else if(type===28)ans=[rr(28,5,Buffer.from('20010db8000000000000000000000001','hex'))];else if(type===15)ans=[rr(15,5,Buffer.concat([Buffer.from([0,10]),name('mail.a.test')]))];else if(type===16)ans=[rr(16,5,Buffer.concat([Buffer.from([2]),Buffer.from('hi'),Buffer.from([3]),Buffer.from('you')]))];else if(type===33)ans=[rr(33,5,Buffer.concat([Buffer.from([0,1,0,2,0x1f,0x90]),name('srv.a.test')]))];else if(type===2)ans=[rr(2,5,name('ns1.a.test'))];else if(type===5)ans=[rr(5,5,name('c.a.test'))];else if(type===12)ans=[rr(12,5,name('ptr.a.test'))];else if(type===6)ans=[rr(6,5,Buffer.concat([name('ns.a.test'),name('admin.a.test'),Buffer.from([0,0,0,1,0,0,0,2,0,0,0,3,0,0,0,4,0,0,0,5])]))];else if(type===257)ans=[rr(257,5,Buffer.concat([Buffer.from([0,5]),Buffer.from('issue'),Buffer.from('ca.test')]))];else if(type===35)ans=[rr(35,5,Buffer.concat([Buffer.from([0,1,0,2,1,83,3]),Buffer.from('SIP'),Buffer.from([0]),name('n.a.test')]))];var h=Buffer.alloc(12);m.copy(h,0,0,2);h.writeUInt16BE(0x8180|rcode,2);h.writeUInt16BE(1,4);h.writeUInt16BE(ans.length,6);srv.send(Buffer.concat([h,q].concat(ans)),r.port,r.address)});var up=new Promise(function(ok){srv.bind(0,'127.0.0.1',function(){ok('127.0.0.1:'+srv.address().port)})}),N=__jsc_native_dns,NP=N.promises;]=====], [=====[
[N===dns,NP===require('dns/promises'),N===require('dns'),N.isIP('1.2.3.4'),N.isIP('::1'),N.isIP('x'),N.isIPv4('1.2.3.4'),N.isIPv4('::1'),N.isIPv6('::1'),N.isIPv6('1.1.1.1'),N.isIP(),N.isIPv4(5),N.isIP('fe80::1%lo0'),N.isIP('01.2.3.4')]
=> [true,true,true,4,6,0,true,false,true,false,0,false,6,4]
~ 13 0 | a number with a leading zero is no address in Node.js
CB(function(cb){N.lookup('127.0.0.1',cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){N.lookup('localhost',{family:4},cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){N.lookup('127.0.0.1',{all:true},cb)})
=> ["undef",[{"address":"127.0.0.1","family":4}]]
CB(function(cb){N.lookup('::1',cb)})
=> ["undef","::1",6]
NP.lookup('127.0.0.1')
=> {"address":"127.0.0.1","family":4}
NP.lookup('127.0.0.1',{all:true})
=> [{"address":"127.0.0.1","family":4}]
CB(function(cb){N.lookupService('127.0.0.1',80,function(e,h,s){cb(e,h,s)})})
=> ["undef","localhost","http"]
NP.lookupService('127.0.0.1',22)
=> {"hostname":"localhost","service":"ssh"}
[X(function(){return N.lookup('a')}),X(function(){return N.lookup(5,isNaN)}),X(function(){return N.lookupService('x',80,isNaN)}),X(function(){return N.lookupService('1.2.3.4','p',isNaN)}),X(function(){return N.resolve4(5,isNaN)}),X(function(){return N.resolve('a','BAD',isNaN)}),X(function(){return N.setServers(['nope'])}),X(function(){return N.setServers('1.1.1.1')}),X(function(){return N.reverse('nope',isNaN)}),X(function(){return N.resolve4('a')}),X(function(){return N.setServers()})]
=> ["THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"hostname\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The argument 'address' is invalid. Received 'x' [ERR_INVALID_ARG_VALUE]","THROW RangeError: Port should be >= 0 and < 65536. Received type string ('p'). [ERR_SOCKET_BAD_PORT]","THROW TypeError: The \"hostname\" argument must be of type string. Received type number (5) [ERR_INVALID_ARG_TYPE]","undef","THROW TypeError: Invalid IP address: nope [ERR_INVALID_IP_ADDRESS]","THROW TypeError: The \"servers\" argument must be an instance of Array. Received type string ('1.1.1.1') [ERR_INVALID_ARG_TYPE]","THROW Error: getHostByAddr EINVAL nope [EINVAL]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"servers\" argument must be an instance of Array. Received undefined [ERR_INVALID_ARG_TYPE]"]
~ 5 "THROW TypeError: The argument 'rrtype' is invalid. Received 'BAD' [ERR_INVALID_ARG_VALUE]" | an unknown record type is refused as in Node.js
(async function(){var a=await up,s=N.getServers(),r=[Array.isArray(s),N.setServers([a]),N.getServers()[0]===a];r.push(NP.setServers([a]),NP.getServers()[0]===a);return r})()
=> [true,"undef",true,"undef",true]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve4('a.test',cb)}));r.push(await CB(function(cb){N.resolve4('a.test',cb)}));r.push(await NP.resolve4('a.test').catch(E));r.push(await Q2.resolve4('a.test').catch(E));return r})()
=> [["undef",["10.0.0.1","10.0.0.2"]],["undef",["10.0.0.1","10.0.0.2"]],["10.0.0.1","10.0.0.2"],["10.0.0.1","10.0.0.2"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve6('a.test',cb)}));r.push(await CB(function(cb){N.resolve6('a.test',cb)}));r.push(await NP.resolve6('a.test').catch(E));r.push(await Q2.resolve6('a.test').catch(E));return r})()
=> [["undef",["2001:db8::1"]],["undef",["2001:db8::1"]],["2001:db8::1"],["2001:db8::1"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveMx('a.test',cb)}));r.push(await CB(function(cb){N.resolveMx('a.test',cb)}));r.push(await NP.resolveMx('a.test').catch(E));r.push(await Q2.resolveMx('a.test').catch(E));return r})()
=> [["undef",[{"priority":10,"exchange":"mail.a.test"}]],["undef",[{"priority":10,"exchange":"mail.a.test"}]],[{"priority":10,"exchange":"mail.a.test"}],[{"priority":10,"exchange":"mail.a.test"}]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveTxt('a.test',cb)}));r.push(await CB(function(cb){N.resolveTxt('a.test',cb)}));r.push(await NP.resolveTxt('a.test').catch(E));r.push(await Q2.resolveTxt('a.test').catch(E));return r})()
=> [["undef",[["hi","you"]]],["undef",[["hi","you"]]],[["hi","you"]],[["hi","you"]]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveSrv('a.test',cb)}));r.push(await CB(function(cb){N.resolveSrv('a.test',cb)}));r.push(await NP.resolveSrv('a.test').catch(E));r.push(await Q2.resolveSrv('a.test').catch(E));return r})()
=> [["undef",[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]],["undef",[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]],[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}],[{"weight":2,"name":"srv.a.test","priority":1,"port":8080}]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveNs('a.test',cb)}));r.push(await CB(function(cb){N.resolveNs('a.test',cb)}));r.push(await NP.resolveNs('a.test').catch(E));r.push(await Q2.resolveNs('a.test').catch(E));return r})()
=> [["undef",["ns1.a.test"]],["undef",["ns1.a.test"]],["ns1.a.test"],["ns1.a.test"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveCname('a.test',cb)}));r.push(await CB(function(cb){N.resolveCname('a.test',cb)}));r.push(await NP.resolveCname('a.test').catch(E));r.push(await Q2.resolveCname('a.test').catch(E));return r})()
=> [["undef",["c.a.test"]],["undef",["c.a.test"]],["c.a.test"],["c.a.test"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolvePtr('a.test',cb)}));r.push(await CB(function(cb){N.resolvePtr('a.test',cb)}));r.push(await NP.resolvePtr('a.test').catch(E));r.push(await Q2.resolvePtr('a.test').catch(E));return r})()
=> [["undef",["ptr.a.test"]],["undef",["ptr.a.test"]],["ptr.a.test"],["ptr.a.test"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveSoa('a.test',cb)}));r.push(await CB(function(cb){N.resolveSoa('a.test',cb)}));r.push(await NP.resolveSoa('a.test').catch(E));r.push(await Q2.resolveSoa('a.test').catch(E));return r})()
=> [["undef",{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}],["undef",{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}],{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"},{"nsname":"ns.a.test","serial":1,"expire":4,"minttl":5,"retry":3,"refresh":2,"hostmaster":"admin.a.test"}]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveCaa('a.test',cb)}));r.push(await CB(function(cb){N.resolveCaa('a.test',cb)}));r.push(await NP.resolveCaa('a.test').catch(E));r.push(await Q2.resolveCaa('a.test').catch(E));return r})()
=> [["undef",[{"issue":"ca.test","critical":0}]],["undef",[{"issue":"ca.test","critical":0}]],[{"issue":"ca.test","critical":0}],[{"issue":"ca.test","critical":0}]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveNaptr('a.test',cb)}));r.push(await CB(function(cb){N.resolveNaptr('a.test',cb)}));r.push(await NP.resolveNaptr('a.test').catch(E));r.push(await Q2.resolveNaptr('a.test').catch(E));return r})()
=> [["undef",[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]],["undef",[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]],[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}],[{"flags":"S","regexp":"","replacement":"n.a.test","order":1,"preference":2,"service":"SIP"}]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolveAny('a.test',cb)}));r.push(await CB(function(cb){N.resolveAny('a.test',cb)}));r.push(await NP.resolveAny('a.test').catch(E));r.push(await Q2.resolveAny('a.test').catch(E));return r})()
=> [["THROW Error: queryAny ENODATA a.test [ENODATA]"],["THROW Error: queryAny ENODATA a.test [ENODATA]"],"THROW Error: queryAny ENODATA a.test [ENODATA]","THROW Error: queryAny ENODATA a.test [ENODATA]"]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);NP.setServers([a]);r.push(await CB(function(cb){R.resolve('a.test',cb)}));r.push(await CB(function(cb){N.resolve('a.test',cb)}));r.push(await NP.resolve('a.test').catch(E));r.push(await Q2.resolve('a.test').catch(E));return r})()
=> [["undef",["10.0.0.1","10.0.0.2"]],["undef",["10.0.0.1","10.0.0.2"]],["10.0.0.1","10.0.0.2"],["10.0.0.1","10.0.0.2"]]
(async function(){var a=await up,R=new N.Resolver(),Q2=new NP.Resolver(),r=[];R.setServers([a]);Q2.setServers([a]);N.setServers([a]);r.push(await CB(function(cb){R.reverse('10.0.0.1',cb)}),await CB(function(cb){N.reverse('10.0.0.1',cb)}),await NP.reverse('10.0.0.1').catch(E),await Q2.reverse('10.0.0.1').catch(E));return r})()
=> [["undef",["ptr.a.test"]],["undef",["ptr.a.test"]],["ptr.a.test"],["ptr.a.test"]]
(async function(){var a=await up,R=new N.Resolver();R.setServers([a]);var r=[];r.push(await CB(function(cb){R.resolve4('a.test',{ttl:true},cb)}),await CB(function(cb){R.resolve('a.test','MX',cb)}),await CB(function(cb){R.resolve('a.test','AAAA',cb)}),R.getServers().length,R.cancel());return r})()
=> [["undef",[{"address":"10.0.0.1","ttl":60},{"address":"10.0.0.2","ttl":61}]],["undef",[{"priority":10,"exchange":"mail.a.test"}]],["undef",["2001:db8::1"]],1,"undef"]
(async function(){var a=await up,R=new N.Resolver();R.setServers([a]);var r=await CB(function(cb){R.resolve4('nx.test',cb)});return [r,r[0]&&r[0].syscall,r[0]&&r[0].hostname,r[0]&&r[0].errno]})()
=> [["THROW Error: queryA ENOTFOUND nx.test [ENOTFOUND]"],"queryA","nx.test","undef"]
(async function(){var a=await up,R=new NP.Resolver();R.setServers([a]);return R.resolveMx('nx.test')})()
=> REJECT THROW Error: queryMx ENOTFOUND nx.test [ENOTFOUND]
(async function(){var a=await up;return [await CB(function(cb){N._resolve4WithServers('a.test',[a],{},cb)}),await CB(function(cb){N._resolve6WithServers('a.test',[a],{},cb)}),await CB(function(cb){N._resolveWithServers('a.test','TXT',[a],{},cb)}),await CB(function(cb){N._reverseWithServers('10.0.0.1',[a],cb)})]})()
=> [["THROW Error: queryA ENOTFOUND a.test [ENOTFOUND]"],["THROW Error: queryAaaa ENOTFOUND a.test [ENOTFOUND]"],["THROW Error: queryTxt ENOTFOUND a.test [ENOTFOUND]"],["undef",["ptr.a.test"]]]
~ 0 ["undef",["10.0.0.1","10.0.0.2"]] | the server given is asked; the original finds nothing on a server with a port
~ 1 ["undef",["2001:db8::1"]] | the server given is asked; the original finds nothing on a server with a port
~ 2 ["undef",[["hi","you"]]] | the server given is asked; the original finds nothing on a server with a port
[X(function(){return typeof new N.Resolver({timeout:5,tries:1})}),X(function(){return new N.Resolver({tries:0})}),X(function(){return typeof N.Resolver()}),X(function(){return new N.Resolver().getServers().length>=0}),X(function(){return new N.Resolver().setServers('a')}),X(function(){return new N.Resolver().resolve4('a')}),X(function(){return new N.Resolver().resolve4()})]
=> ["object",{"_servers":[],"_pending":[]},"undefined",true,"THROW TypeError: servers argument must be an array","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"]
~ 1 "THROW RangeError: The value of \"options.tries\" is out of range. It must be >= 1 && <= 2147483647. Received 0 [ERR_OUT_OF_RANGE]" | checked as in Node.js
~ 2 "THROW TypeError: Class constructor Resolver cannot be invoked without 'new'" | both refuse a call without new; the text is the one of the engine
~ 4 "THROW TypeError: The \"servers\" argument must be an instance of Array. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | checked as in Node.js
~ 6 "THROW TypeError: The \"hostname\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | checked as in Node.js
]=====])
section("net", [=====[var N=__jsc_native_net,H=__jsc_native_http,HS=__jsc_native_http_server,U=require('dgram'),T=require('tls'),wait=function(t){return new Promise(function(ok){setTimeout(ok,t)})};function lis(s){return new Promise(function(ok){s.listen(0,'127.0.0.1',function(){ok(s.address().port)})})}function body(r){return new Promise(function(ok){var s='';r.on('data',function(c){s+=c});r.on('end',function(){ok(s)})})}]=====], [=====[
[N===require('net'),H===require('http'),N.isIP('1.1.1.1'),N.isIP('::'),N.isIP('q'),N.isIPv4('1.1.1.1'),N.isIPv4('::'),N.isIPv6('::'),N.isIPv6('q'),N.isIP()]
=> [true,true,4,6,0,true,false,true,false,0]
(function(){var b=new N.BlockList();return [b.addAddress('1.1.1.1'),b.addRange('2.2.2.2','2.2.2.9'),b.addSubnet('3.3.3.0',24),b.addAddress('::1','ipv6'),b.check('1.1.1.1'),b.check('2.2.2.5'),b.check('3.3.3.77'),b.check('::1','ipv6'),b.check('9.9.9.9'),b.toJSON(),N.BlockList.isBlockList(b),N.BlockList.isBlockList(5),b.fromJSON(['Address: IPv4 7.7.7.7']),b.check('7.7.7.7'),b.rules]})()
=> ["undef","undef","undef","undef",true,true,true,true,false,["Address: IPv4 1.1.1.1","Range: IPv4 2.2.2.2-2.2.2.9","Subnet: IPv4 3.3.3.0/24","Address: IPv6 ::1"],true,false,"undef",true,["Address: IPv4 1.1.1.1","Range: IPv4 2.2.2.2-2.2.2.9","Subnet: IPv4 3.3.3.0/24","Address: IPv6 ::1","Address: IPv4 7.7.7.7"]]
[X(function(){return new N.BlockList().addAddress('q')}),X(function(){return new N.BlockList().addAddress()}),X(function(){return new N.BlockList().addRange('2.2.2.9','2.2.2.2')}),X(function(){return new N.BlockList().addSubnet('1.1.1.1',99)}),X(function(){return new N.BlockList().addSubnet('1.1.1.1')}),X(function(){return new N.BlockList().check('q')}),X(function(){return new N.BlockList().check('::ffff:1.1.1.1','ipv6')}),X(function(){return N.BlockList()}),X(function(){return new N.BlockList().addAddress('1.1.1.1','zz')}),X(function(){return new N.BlockList().fromJSON(5)})]
=> ["undef","undef","undef","undef","undef",false,false,{"_rules":[],"_rulesDesc":[]},"undef","undef"]
~ 0 "THROW TypeError: Invalid address [ERR_INVALID_ADDRESS]" | checked as in Node.js; the original adds a rule that never matches
~ 1 "THROW TypeError: The \"address\" argument must be of type string. Received undefined [ERR_INVALID_ARG_TYPE]" | checked as in Node.js; the original adds a rule that never matches
~ 2 "THROW TypeError: The argument 'start' must come before end. Received { _d: { address: '2.2.2.9', port: 0, family: 'ipv4', flowlabel: 0 } } [ERR_INVALID_ARG_VALUE]" | checked as in Node.js; the original adds a rule that never matches
~ 3 "THROW RangeError: The value of \"prefix\" is out of range. It must be >= 0 && <= 32. Received 99 [ERR_OUT_OF_RANGE]" | checked as in Node.js; the original adds a rule that never matches
~ 4 "THROW TypeError: The \"prefix\" argument must be of type number. Received undefined [ERR_INVALID_ARG_TYPE]" | checked as in Node.js; the original adds a rule that never matches
~ 7 "THROW TypeError: Class constructor BlockList cannot be invoked without 'new'" | both refuse a call without new; the text is the one of the engine
~ 8 "THROW TypeError: The property 'options.family' is invalid. Received 'zz' [ERR_INVALID_ARG_VALUE]" | checked as in Node.js; the original adds a rule that never matches
(function(){var a=new N.SocketAddress({address:'1.2.3.4',port:80}),b=N.SocketAddress.parse('1.2.3.4:81'),c=N.SocketAddress.parse('[::1]:82');return [a.address,a.port,a.family,a.flowlabel,b.address,b.port,c.address,c.port,c.family,N.SocketAddress.parse('nope'),new N.SocketAddress().address,X(function(){return new N.SocketAddress({address:'q'})}),X(function(){return N.SocketAddress.parse()}),X(function(){return new N.SocketAddress({port:99999})})]})()
=> ["1.2.3.4",80,"ipv4",0,"1.2.3.4",81,"::1",82,"ipv6",{"_family":"ipv4","_address":"nope","_port":0,"_flowlabel":0},"127.0.0.1",{"_family":"ipv4","_address":"q","_port":0,"_flowlabel":0},"undef",{"_family":"ipv4","_address":"127.0.0.1","_port":99999,"_flowlabel":0}]
~ 9 {"_d":{"address":"nope","port":0,"family":"ipv4","flowlabel":0}} | private fields
~ 11 "THROW TypeError: Invalid address [ERR_INVALID_ADDRESS]" | checked as in Node.js
~ 13 "THROW RangeError: options.port should be >= 0 and < 65536. Received type number (99999). [ERR_SOCKET_BAD_PORT]" | checked as in Node.js
(async function(){var l=[],s=N.createServer(function(c){l.push('conn');c.on('data',function(d){l.push('s:'+d);c.end('bye')});c.on('error',isNaN)}),p=await lis(s);var c=N.connect(p,'127.0.0.1',function(){l.push('up');c.write('hi')});l.push(await body(c));await wait(20);s.close();return [l.sort(),c instanceof N.Socket,s instanceof N.Server,s.listening]})()
=> [["bye","conn","s:hi","up"],true,true,false]
(async function(){var s=N.createServer(function(c){c.end('x');c.on('error',isNaN)}),p=await lis(s),c=N.createConnection({port:p,host:'127.0.0.1'}),a=s.address();await on(c,'connect');var r=[c.remoteAddress,c.remotePort===p,c.remoteFamily,typeof c.localPort,a.address,a.family,c.connecting,c.readyState];r.push(await body(c));s.close();return r})()
=> ["127.0.0.1",true,"IPv4","number","127.0.0.1","IPv4",false,"open","x"]
(async function(){var s=new N.Server(function(c){c.pipe(c);c.on('error',isNaN)}),p=await lis(s),c=new N.Socket();c.connect(p,'127.0.0.1');await on(c,'connect');c.setEncoding('utf8');var r=[c.setNoDelay()===c,c.setKeepAlive(true)===c,c.setTimeout(0)===c,c.write('echo'),(await on(c,'data'))];c.end();await wait(20);r.push(c.bytesWritten,c.bytesRead,c.destroyed);c.destroy();s.close();return r})()
=> [true,true,true,true,["echo"],4,4,false]
~ 7 true | the socket is the object the methods give back, as in Node.js
(async function(){var c=N.connect(1,'127.0.0.1'),e=(await on(c,'error'))[0];return [e.code,e.syscall,e.message]})()
=> ["ECONNREFUSED","socket","Connection refused"]
~ 1 "connect" | the call that failed, as in Node.js
[X(function(){return N.connect()}),X(function(){return N.connect({})}),X(function(){return N.createConnection(70000)}),X(function(){return N.createServer('a')}),X(function(){return N.createServer().listen(-1)}),X(function(){return N.createServer().address()}),X(function(){return typeof N.Server()}),X(function(){return typeof N.Socket()}),X(function(){return new N.Socket().write('a')})]
=> ["THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"port\" argument must be specified [ERR_MISSING_ARGS]","THROW RangeError: Port should be >= 0 and < 65536. Received 70000 [ERR_SOCKET_BAD_PORT]",{"on":"[fn ]","once":"[fn ]","close":"[fn ]","closeAllConnections":"[fn ]","listen":"[fn ]","address":"[fn ]","getConnections":"[fn ]","ref":"[fn ]","unref":"[fn ]","listening":false,"maxConnections":0,"__jsc_stream_wrapped__":true,"__jsc_internal_conn__":"[fn ]","setTimeout":"[fn ]"},"THROW Error: Port should be >= 0 and < 65536. Received -1. [ERR_SOCKET_BAD_PORT]",null,"object","object",true]
~ 3 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | checked as in Node.js
~ 4 "THROW RangeError: Port should be >= 0 and < 65536. Received -1. [ERR_SOCKET_BAD_PORT]" | Node's kind of error, same text
~ 8 false | follows from the check before it
(async function(){var s=H.createServer(function(q,r){body(q).then(function(b){r.setHeader('X-A','1');r.writeHead(201,{'Content-Type':'t/x'});r.write('a');r.end(q.method+q.url+b+q.headers['x-q'])})}),p=await lis(s);var r=await new Promise(function(ok){var q=H.request({port:p,host:'127.0.0.1',path:'/p?q',method:'POST',headers:{'X-Q':'z'}},ok);q.write('B');q.end('C')});var o=[r.statusCode,r.headers['x-a'],r.headers['content-type'],await body(r),r instanceof H.IncomingMessage,s instanceof H.Server];s.close();return o})()
=> [201,"1","undef","aPOST/p?qBCz",true,true]
~ 2 "t/x" | headers of writeHead arrive after setHeader too; the original loses them
(async function(){var s=H.createServer(function(q,r){r.end(q.url)}),p=await lis(s);var a=await new Promise(function(ok){H.get('http://127.0.0.1:'+p+'/one',ok)}),b=await body(a),c=await new Promise(function(ok){H.get({port:p,host:'127.0.0.1',path:'/two'},ok)}),d=await body(c);s.close();return [a.statusCode,b,d,a.httpVersion,a.complete]})()
=> [200,"/one","/two","1.1",true]
(async function(){var o=[],s=H.createServer(function(q,r){o.push(q instanceof H.IncomingMessage,r instanceof H.ServerResponse,q.method,q.httpVersion,r.headersSent,r.statusCode,r.getHeader('q'),r.setHeader('Q',['a','b'])===r,r.getHeader('q'),r.hasHeader('Q'),r.getHeaderNames(),r.removeHeader('q'),r.hasHeader('q'),typeof r.socket);r.statusCode=404;r.end('no',function(){});o.push(r.headersSent,r.writableEnded)}),p=await lis(s);var q=H.get('http://127.0.0.1:'+p+'/'),r=(await on(q,'response'))[0];o.push(q instanceof H.ClientRequest,r.statusCode,await body(r));s.close();return o})()
=> [true,true,"GET","1.1",false,200,"undef",true,"[\"a\",\"b\"]",true,["q"],{"statusCode":404,"headersSent":true,"finished":true,"writableEnded":true,"writableFinished":true,"socket":{"encrypted":false,"remoteAddress":"127.0.0.1","remotePort":63519,"localAddress":"127.0.0.1","localPort":14116,"remoteFamily":"IPv4"},"on":"[fn ]","once":"[fn ]","setHeader":"[fn ]","getHeader":"[fn ]","removeHeader":"[fn ]","appendHeader":"[fn ]","getHeaderNames":"[fn ]","getHeaders":"[fn ]","hasHeader":"[fn ]","flushHeaders":"[fn ]","setTimeout":"[fn ]","writeHead":"[fn ]","write":"[fn ]","end":"[fn ]","req":{"method":"GET","url":"/","headers":{"user-agent":"ReportCrash (unknown version) CFNetwork/1335.0.3.4 Darwin/21.6.0","accept-language":"en-US,en;q=0.9","host":"127.0.0.1:14116","accept":"*/*","connection":"keep-alive","accept-encoding":"gzip, deflate"},"complete":true,"httpVersion":"1.1","rawHeaders":["Host","127.0.0.1:14116","Accept","*/*","Accept-Language","en-US,en;q=0.9","Connection","keep-alive","Accept-Encoding","gzip, deflate","User-Agent","ReportCrash (unknown version) CFNetwork/1335.0.3.4 Darwin/21.6.0"],"socket":{"encrypted":false,"remoteAddress":"127.0.0.1","remotePort":63519,"localAddress":"127.0.0.1","localPort":14116,"remoteFamily":"IPv4"},"on":"[fn ]","once":"[fn ]","setEncoding":"[fn ]","pause":"[fn ]","resume":"[fn ]","destroy":"[fn ]","setTimeout":"[fn ]"}},false,"object",true,true,true,404,"no"]
~ 8 ["a","b"] | the list that was set, as in Node.js
~ 11 "undef" | nothing is given back
(async function(){var q=H.request({port:1,host:'127.0.0.1'});q.end();var e=(await on(q,'error'))[0];return [e.code,e.message]})()
=> ["ECONNREFUSED","Could not connect to the server."]
[H.validateHeaderName('X-A'),X(function(){return H.validateHeaderName('a b')}),X(function(){return H.validateHeaderName('')}),X(function(){return H.validateHeaderName()}),H.validateHeaderValue('a','b'),X(function(){return H.validateHeaderValue('a','b\nc')}),X(function(){return H.validateHeaderValue('a')}),X(function(){return H.validateHeaderValue('a',5)}),H.STATUS_CODES[404],H.METHODS.indexOf('GET')>=0]
=> ["undef","THROW TypeError: Header name must be a valid HTTP token [\"a b\"] [ERR_INVALID_HTTP_TOKEN]","THROW TypeError: Header name must be a valid HTTP token [ERR_INVALID_HTTP_TOKEN]","THROW TypeError: Header name must be a valid HTTP token [ERR_INVALID_HTTP_TOKEN]","undef","THROW TypeError: Invalid character in header content [\"a\"] [ERR_INVALID_CHAR]","THROW TypeError: Invalid value \"undefined\" for header \"a\" [ERR_HTTP_INVALID_HEADER_VALUE]","undef","Not Found",true]
[X(function(){return H.request('nope')}),X(function(){return H.get('nope')}),X(function(){return typeof H.createServer()}),X(function(){return typeof new H.Server()}),X(function(){return typeof H.Server()}),X(function(){return H.createServer('a')})]
=> ["THROW TypeError: Invalid URL [ERR_INVALID_URL]","THROW TypeError: Invalid URL [ERR_INVALID_URL]","object","object","object",{"listen":"[fn ]","close":"[fn ]","address":"[fn ]","on":"[fn ]","once":"[fn ]","setTimeout":"[fn ]","ref":"[fn ]","unref":"[fn ]","getConnections":"[fn ]","timeout":0,"listening":false,"maxConnections":0,"headersTimeout":60000,"keepAliveTimeout":5000,"requestTimeout":300000,"maxBodySize":8388608}]
~ 5 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | checked as in Node.js
(async function(){var s=HS.createServer(function(q,r){r.end('S'+(q instanceof HS.IncomingMessage)+(r instanceof HS.ServerResponse))}),p=await lis(s);var a=await new Promise(function(ok){http.get('http://127.0.0.1:'+p+'/',ok)});var b=await body(a);s.close();return [b,s instanceof HS.Server,HS.Server===H.Server,HS.createServer===H.createServer,Object.keys(HS).sort()]})()
=> ["Sfalsetrue",true,true,true,["IncomingMessage","Server","ServerResponse","createServer"]]
~ 0 "Struetrue" | the request is an instance of its class
(async function(){var s=H.createServer(function(q,r){body(q).then(function(b){r.writeHead(203,{'X-B':'q','Content-Type':'application/json'});r.end(JSON.stringify([q.method,q.headers['x-c'],b]))})}),p=await lis(s),u='http://127.0.0.1:'+p+'/f';var a=await fetch(u,{method:'POST',headers:{'X-C':'v'},body:'bb'}),j=await a.json(),b=await fetch(u);var t=await b.text(),c=await fetch(new Request(u,{method:'PUT',body:'zz'}));var r=[a.status,a.ok,a.headers.get('x-b'),a.url===u,a.type,a.redirected,j,t,await c.json(),a instanceof Response];s.close();return r})()
=> [203,true,null,true,"basic","undef",["POST","v","bb"],"[\"GET\",null,\"\"]",["PUT",null,"zz"],true]
~ 2 "q" | headers of writeHead arrive with fetch; the original loses them
~ 5 false | the original has no such property; ours has the one of Node.js or the web standard
fetch('http://127.0.0.1:1/')
=> REJECT THROW TypeError: fetch failed
fetch()
=> REJECT THROW TypeError: Invalid URL: 
fetch('zz')
=> REJECT THROW TypeError: Invalid URL: zz
(async function(){var a=new AbortController();a.abort();return fetch('http://127.0.0.1:1/',{signal:a.signal})})()
=> REJECT THROW AbortError: This operation was aborted [20]
(async function(){var s=H.createServer(function(q,r){if(q.url==='/a'){r.writeHead(302,{Location:'/b'});r.end()}else r.end('B'+q.url)}),p=await lis(s),u='http://127.0.0.1:'+p;var a=await fetch(u+'/a'),m=await fetch(u+'/a',{redirect:'manual'}),e=await fetch(u+'/a',{redirect:'error'}).catch(E);var r=[a.status,a.redirected,a.url===u+'/b',await a.text(),m.status,m.headers.get('location'),e];s.close();return r})()
=> [302,"undef",false,"",302,null,"[Response]"]
~ 0 200 | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
~ 1 true | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
~ 2 true | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
~ 3 "B/b" | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
~ 5 "/b" | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
~ 6 "THROW TypeError: fetch failed" | fetch follows, refuses or shows redirects as the standard says; the original loses the Location header
(async function(){var s=H.createServer(function(q,r){r.setHeader('X-Z','1');r.end('xhr'+q.method)}),p=await lis(s);var x=new XMLHttpRequest(),l=[];x.onreadystatechange=function(){l.push(x.readyState)};x.open('POST','http://127.0.0.1:'+p+'/',true);x.setRequestHeader('a','b');await new Promise(function(ok){x.onloadend=ok;x.send('d')});s.close();return [l,x.status,x.responseText,x.getResponseHeader('x-z'),x.response]})()
=> [[1,2,3,4],200,"xhrPOST","1","xhrPOST"]
(async function(){var a=U.createSocket('udp4'),b=new U.Socket('udp4');await new Promise(function(ok){a.bind(0,'127.0.0.1',ok)});var g=on(a,'message'),n=await CB(function(cb){b.send('ping',a.address().port,'127.0.0.1',cb)}),m=await g;var r=[n,String(m[0]),m[1].address,m[1].family,m[1].size,a instanceof U.Socket,a.address().family,b.type];a.close();b.close();return r})()
=> [[null],"ping","127.0.0.1","IPv4",4,true,"IPv4","undef"]
~ 0 [null,4] | the callback gets the number of bytes as in Node.js
~ 7 "udp4" | the kind of the socket, missing in the original
[X(function(){return U.createSocket()}),X(function(){return U.createSocket('tcp')}),X(function(){return typeof U.createSocket({type:'udp4'})}),X(function(){return U.Socket('udp4')}),X(function(){return new U.Socket()})]
=> ["THROW TypeError: Missing socket type [ERR_MISSING_ARGS]","THROW TypeError: Bad socket type. Must be udp4 or udp6 [ERR_SOCKET_BAD_TYPE]","object","[emitter]","THROW TypeError: Missing socket type [ERR_MISSING_ARGS]"]
[Array.isArray(T.getCiphers()),T.getCiphers().length>3,typeof T.createSecureContext(),typeof T.createSecureContext({}),X(function(){return T.connect()}),X(function(){return typeof T.createServer()}),X(function(){return typeof new T.Server()}),X(function(){return typeof T.TLSSocket()}),X(function(){return typeof new T.TLSSocket(new N.Socket())}),X(function(){return T.createServer('a')})]
=> [true,true,"object","object","THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]","object","object","object","object",{"on":"[fn ]","once":"[fn ]","listen":"[fn ]","close":"[fn ]","closeAllConnections":"[fn ]","address":"[fn ]","getConnections":"[fn ]","ref":"[fn ]","unref":"[fn ]","addContext":"[fn ]","getTicketKeys":"[fn ]","setTicketKeys":"[fn ]","__jsc_stream_wrapped__":true,"__jsc_internal_secure__":"[fn ]","setTimeout":"[fn ]"}]
~ ? the PC build has no TLS: tests/jsnet-tls.sh checks it
(async function(){var c=T.connect({port:1,host:'127.0.0.1'}),e=(await on(c,'error'))[0];return [c instanceof T.TLSSocket,e.code,e.message]})()
=> [true,"ECONNREFUSED","Connection refused"]
~ ? the PC build has no TLS: tests/jsnet-tls.sh checks it
(async function(){var S=require('https'),q=S.request({port:1,host:'127.0.0.1'});q.end();var e=(await on(q,'error'))[0],g=S.get('https://127.0.0.1:1/'),f=(await on(g,'error'))[0];return [e.code,e.message,f.code,X(function(){return typeof S.createServer({})}),X(function(){return typeof S.createServer()}),Object.keys(S).sort()]})()
=> ["ECONNREFUSED","Could not connect to the server.","ECONNREFUSED","object","object",["createServer","get","request"]]
~ ? the PC build has no TLS: tests/jsnet-tls.sh checks it
(async function(){var L=require('internal/lookup'),HL=require('internal/http_lookup');return [X(function(){return typeof L.wrapConnect(isNaN)}),X(function(){return typeof L.wrapSend(isNaN)}),X(function(){return L.wrapConnect()}),X(function(){return HL.wrapRequest()}),X(function(){return HL.wrapRequest({})})]})()
=> ["THROW TypeError: undefined is not an object (evaluating 'options.host')","THROW TypeError: undefined is not an object (evaluating 'options.lookup')","THROW TypeError: undefined is not an object (evaluating 'options.host')","THROW TypeError: undefined is not an object (evaluating 'config.request')","[fn ]"]
~ 1 "undefined" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
~ 3 "THROW TypeError: undefined is not an object (evaluating 'setup.request')" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var W=new WebSocketServer({port:0,host:'127.0.0.1'});await on(W,'listening');var l=[],p=W.address().port;W.on('connection',function(s,q){l.push('conn',q&&q.url);s.on('message',function(m,b){l.push('srv '+m+' '+b);s.send('re:'+m)})});var c=new WebSocket('ws://127.0.0.1:'+p+'/w');await on(c,'open');c.send('hey');var m=await on(c,'message');var r=[String(m[0]),m.length,m[1],c.readyState,c.url,W.clients&&(W.clients.size||W.clients.length)];c.close(1000,'bye');var k=await on(c,'close');r.push(k[0],String(k[1]),c.readyState,l,W instanceof WebSocketServer,WebSocket.Server===WebSocketServer);W.close();return r})()
=> ["re:hey",2,false,1,"ws://127.0.0.1:63533/w",1,1000,"bye",3,["conn","/w","srv hey false"],true,true]
~ ? the port in the address is random
[X(function(){return new WebSocket()}),X(function(){return new WebSocketServer()}),X(function(){return typeof new WebSocket.Server({noServer:true})})]
=> ["THROW Error: WebSocket: url required","[emitter]","object"]
~ 1 "THROW TypeError: One and only one of the \"port\", \"server\", or \"noServer\" options must be specified" | checked as the ws package does
(async function(){var W=new WebSocketServer({port:0,host:'127.0.0.1'});await on(W,'listening');var p=W.address().port;W.on('connection',function(s,q){s.on('message',function(m){s.send('re:'+m)})});var c=new WebSocket('ws://127.0.0.1:'+p+'/w');var g=await new Promise(function(ok){c.onmessage=function(e){ok(String(e.data))};c.onopen=function(){c.send('x')};setTimeout(function(){ok('none')},3000)});c.close();W.close();return [g,c.url.replace(/\d{4,}/,'P'),c instanceof WebSocket]})()
=> ["undefined","ws://127.0.0.1:P/w",true]
~ ? the port in the address is random
(function(){var u=require('internal/net_utils');return [u.typeName([]),u.typeName(null),u.typeName('a'),X(function(){return u.validateFunction(function(){},'cb')}),X(function(){return u.validateFunction('a','cb')})]})()
=> ["array","null","string","undef","THROW TypeError: The \"cb\" argument must be of type function. Received type string [ERR_INVALID_ARG_TYPE]"]
(async function(){var W=new WebSocketServer({port:0,host:'127.0.0.1'});await on(W,'listening');var p=W.address().port;W.on('connection',function(s,q){s.on('message',function(m,b){s.send('re:'+m);s.send(Buffer.from([1,2]))})});var c=new WebSocket('ws://127.0.0.1:'+p+'/w'),l=[],d=function(n){return function(){l.push([n].concat(Array.prototype.slice.call(arguments).map(function(e){return e&&typeof e==='object'&&!Buffer.isBuffer(e)?Object.keys(e).filter(function(k){return k[0]!=='_'&&typeof e[k]!=='object'&&typeof e[k]!=='function'}).sort().map(function(k){return k+' '+e[k]}):Buffer.isBuffer(e)||typeof e==='string'?e:typeof e})))}};c.onmessage=d('onmessage');c.on('message',d('on message'));c.addEventListener&&c.addEventListener('message',d('listener'));c.onclose=d('onclose');c.on('close',d('on close'));c.onopen=function(){d('onopen').apply(null,arguments);c.send('x')};setTimeout(function(){c.close(1000,'bye')},300);await new Promise(function(ok){setTimeout(ok,700)});W.close();return l})()
=> [["onopen"],["on message","re:x","boolean"],["listener","re:x","boolean"],["onmessage","re:x","boolean"],["on message","Buffer(2):0102","boolean"],["listener","Buffer(2):0102","boolean"],["onmessage","Buffer(2):0102","boolean"],["on close","number","Buffer(3):627965"],["onclose","number","Buffer(3):627965"]]
~ ? the port in the address is random
]=====])
section("cp", [=====[var C=require('child_process'),DF='/bin/df',IOS=process.platform==='darwin',LONG=IOS?['/usr/bin/vm_stat',['5']]:['/bin/sleep',['5']];function col(s){var t='';s.on('data',function(c){t+=c});return function(){return t}}]=====], [=====[
[C.execFileSync(DF,['/']).length>20,typeof C.execFileSync(DF,['/']),Buffer.isBuffer(C.execFileSync(DF,['/'],{encoding:'buffer'}))]
=> [true,"string",false]
~ 2 true | the encoding buffer gives a Buffer as in Node.js
(function(){var r=C.spawnSync(DF,['/']);return [r.status,r.signal,String(r.stdout).length>20,String(r.stderr),typeof r.pid,r.output&&r.output.length,Object.keys(r).sort(),r.error]})()
=> [0,null,true,"","number",3,["output","pid","signal","status","stderr","stdout"],"undef"]
(function(){var r=C.spawnSync(DF,['/nope_x']);return [r.status,r.signal,String(r.stdout).length,String(r.stderr).length>5]})()
=> [1,null,0,true]
(function(){var r=C.spawnSync('/nope/x');return [r.status,r.signal,r.error,r.stdout]})()
=> [-1,null,"THROW Error: The file “x” couldn’t be opened because there is no such file.","Buffer(0):"]
~ 2 "THROW Error: The file “x” couldn’t be opened because there is no such file. [ENOENT]" | same text, with Node's error code added
X(function(){return C.execFileSync('/nope/x')})
=> "THROW Error: The file “x” couldn’t be opened because there is no such file."
~ * "THROW Error: The file “x” couldn’t be opened because there is no such file. [ENOENT]" | same text, with Node's error code added
(function(){try{C.execFileSync(DF,['/nope_x'])}catch(e){return [e.name,e.message,e.status,e.signal,String(e.stderr).length>5,Object.keys(e).sort()]}})()
=> ["Error","Command failed: 1","undef","undef",true,[]]
~ 2 1 | the original has no such property; ours has the one of Node.js or the web standard
~ 3 null | the original has no such property; ours has the one of Node.js or the web standard
~ 5 ["output","pid","signal","status","stderr","stdout"] | the fields can be listed, as in Node.js
[X(function(){return C.spawnSync()}),X(function(){return C.execSync()}),X(function(){return C.execFileSync()})]
=> [{"status":-1,"signal":null,"error":"THROW Error: spawnSync: command required"},"THROW Error: execSync: command required","THROW Error: execFileSync: file required"]
[X(function(){return C.spawn()}),X(function(){return C.exec()})]
=> ["THROW TypeError: spawn: command required","THROW TypeError: exec: command required"]
X(function(){return C.execFile()})
=> "THROW TypeError: spawn: command required"
CB(function(cb){C.execFile(DF,['/'],function(e,o,r){cb(e,typeof o,o.length>20,r)})})
=> ?  not answered by the original
CB(function(cb){C.execFile(DF,['/nope_x'],function(e,o,r){cb(e&&e.name,e&&e.message.slice(0,16),e&&e.code,e&&e.killed,e&&e.signal,typeof (e&&e.cmd),o,r.length>5)})})
=> ["Error","Command failed: ",1,false,null,"undefined","",true]
~ 5 "string" | the command is told as in Node.js; the original lacks it
CB(function(cb){C.execFile('/nope/x',function(e,o,r){cb(e,e&&e.code,o,r)})})
=> ["THROW Error: spawn failed","undef","",""]
~ 0 "THROW Error: spawn failed [ENOENT]" | same text, with Node's error code added
~ 1 "ENOENT" | the code of Node.js; the original has none
(async function(){var p=C.spawn(DF,['/']),o=col(p.stdout),l=[];p.on('exit',function(a,b){l.push('exit',a,b)});var x=await on(p,'close');return [o().length>20,x,l,typeof p.pid,p.exitCode,p.killed,p instanceof C.ChildProcess,p instanceof EventEmitter,p.spawnfile,p.spawnargs]})()
=> [true,[0,null],["exit",0,null],"number",0,false,true,true,"/bin/df",["/bin/df","/"]]
(async function(){var p=C.spawn(LONG[0],LONG[1]);await new Promise(function(ok){setTimeout(ok,50)});var k=p.kill(),x=await on(p,'close');return [k,x,p.killed,p.signalCode]})()
=> [true,[null,"SIG15"],true,"SIG15"]
(async function(){var p=C.spawn('/nope/x');var e=await on(p,'error');return [e,p.pid]})()
=> [["THROW Error: spawn failed"],null]
~ 0 ["THROW Error: spawn failed [ENOENT]"] | same text, with Node's error code added
[X(function(){return typeof new C.ChildProcess()}),X(function(){return new C.ChildProcess() instanceof EventEmitter})]
=> ["object",true]
CB(function(cb){C.exec('echo ex',cb)})
=> ["THROW Error: spawn failed","",""]
~ 0 null | there is a shell on the PC (the phone of the comparison has none)
~ 1 "ex\n" | there is a shell on the PC (the phone of the comparison has none)
~P 0 "THROW Error: spawn failed [ENOENT]" | same text, with Node's error code added
X(function(){return C.execSync('echo ex')})
=> "THROW Error: The file “sh” couldn’t be opened because there is no such file."
~ * "ex\n" | there is a shell on the PC (the phone of the comparison has none)
~P * "THROW Error: The file “sh” couldn’t be opened because there is no such file. [ENOENT]" | same text, with Node's error code added
]=====])
section("ffi", [=====[var F=bun_ffi,G=__jsc_native_bun_ffi,L1=process.platform==='linux'?'libc.so.6':'/usr/lib/libSystem.B.dylib',B=BunboxStructLite;]=====], [=====[
[F===require('bun:ffi'),F===require('ffi'),Object.keys(G).filter(function(k){return G[k]!==F[k]})]
=> [true,true,["dlopenEx","wrapId","_gc"]]
~ 2 [] | one object under both names here
(function(){var l=G.dlopen(L1,{abs:{args:['i32'],returns:'i32'},strlen:{args:['cstring'],returns:'u64'}});var p=G.dlsym(l.handle,'abs');return [l.symbols.abs(-5),l.symbols.strlen('abc'),typeof p,p===l.symbols.abs.ptr,l.close()]})()
=> [5,3,"bigint",true,"undef"]
(function(){var l=F.dlopen(L1,{abs:{args:['i32'],returns:'i32'}}),p=l.symbols.abs.ptr;var f=G.CFunction({ptr:p,args:['i32'],returns:'i32'}),k=G.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}});return [f(-7),k.symbols.q(-8),F.CFunction({ptr:p,args:['i32'],returns:'i32'})(-2),F.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}}).symbols.q(-3),F.dlsym(l.handle,'abs')===p]})()
=> THROW TypeError: CFunction: ptr required
~ * [7,8,2,3,true] | the ptr of a symbol exists here as in Bun; the original has none
(function(){var c=new G.JSCallback(function(){return 1},{args:['ptr','ptr'],returns:'i32'}),r=[typeof c.ptr,c.close()];var d=new F.JSCallback(function(){return 1},{args:[],returns:'i32'});r.push(typeof d.ptr,d.close());return r})()
=> ["bigint","undef","bigint","undef"]
(function(){var m=G.malloc(32),p=m.ptr,r=[typeof p,m.size,G.memset(p,0,32)];var b=new Uint8Array([104,105,0,9]);r.push(typeof G.memcpy(p,b,4),$N(new Uint8Array(G.toArrayBuffer(p,0,4))),$N(G.toBuffer(p,0,3)),new Uint8Array(G.toArrayBufferCopy(p,1,2)),String(G.CString(p)),typeof G.ptr(b),typeof G.ptr64(b),G.free(p));return r})()
=> THROW TypeError: memcpy src: value must be a number, BigInt, or FFI_Int64
~ * ["bigint",32,"undef","undefined","Uint8Array(4):68690009","Buffer(3):686900","Uint8Array(2):6900","hi","bigint","number","undef"] | typed arrays, BigInt and FFI_Int64 values are accepted here; the original refuses its own kinds
(function(){var m=F.malloc(32),p=m.ptr,r=[typeof p,F.memset(p,65,3)];var b=new Uint8Array([104,105,0,9]);r.push($N(new Uint8Array(F.toArrayBuffer(p,0,3))),typeof F.memcpy(p,b,4),$N(F.toBuffer(p,0,3)),new Uint8Array(F.toArrayBufferCopy(p,1,2)),String(F.CString(p)),F.string(p),typeof F.ptr(b),typeof F.ptr64(b),F.free(p));return r})()
=> THROW TypeError: memcpy src: value must be a number, BigInt, or FFI_Int64
~ * ["bigint","undef","Uint8Array(3):414141","undefined","Buffer(3):686900","Uint8Array(2):6900","hi","hi","bigint","number","undef"] | typed arrays, BigInt and FFI_Int64 values are accepted here; the original refuses its own kinds
(function(){var p=G.malloc(64).ptr,W=G.write,R=G.read;return [W.i8(p,0,-1),W.u8(p,1,200),W.i16(p,2,-300),W.u16(p,4,65000),W.i32(p,8,-70000),W.u32(p,12,4000000000),W.i64(p,16,-5),W.u64(p,24,7),W.f32(p,32,1.5),W.f64(p,40,-2.25),W.ptr(p,48,p),W.intptr(p,56,99),R.i8(p,0),R.u8(p,1),R.i16(p,2),R.u16(p,4),R.i32(p,8),R.u32(p,12),R.i64(p,16),R.u64(p,24),R.f32(p,32),R.f64(p,40),R.ptr(p,48)===p,typeof R.ptr(p,48),R.intptr(p,56),R.int64(p,16),R.uint64(p,24)]})()
=> THROW SyntaxError: Failed to parse String to BigInt
~ * ["undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef","undef",-1,200,-300,65000,-70000,4000000000,"-5n","7n",1.5,-2.25,true,"bigint","99n",-5,7] | typed arrays, BigInt and FFI_Int64 values are accepted here; the original refuses its own kinds
(function(){var p=F.malloc(64).ptr,W=F.write,R=F.read;return [W.i64(p,0,-5n),W.u64(p,8,7n),typeof R.i64(p,0),typeof R.u64(p,8),typeof R.int64(p,0),typeof R.uint64(p,8),typeof R.intptr(p,8),R.u8(p),R.u8(p,8)]})()
=> THROW SyntaxError: Failed to parse String to BigInt
~ * ["undef","undef","bigint","bigint","number","number","bigint",251,7] | typed arrays, BigInt and FFI_Int64 values are accepted here; the original refuses its own kinds
[X(function(){return new F.FFI_Int64(1)}),F.FFI_Int64(5),F.FFI_Int64('7'),F.FFI_Int64.fromHiLo(1,2),G.FFI_Int64.fromHiLo(0,9),G.FFI_Int64(6)]
=> ["THROW TypeError: Objective-C blocks called as constructors must return an object.",5,7,4294967298,9,6]
~ 0 "THROW TypeError: FFI_Int64 cannot be constructed: use a BigInt" | both a TypeError, other words
(function(){F.cdef('typedef struct { int x; double y; } rj1; enum rj2 { RA, RB = 7 }; int abs(int);');var s=F.new('rj1');s.x=3;s.y=1.5;return [F.sizeof('rj1'),F.alignof('rj1'),F.offsetof('rj1','y'),F.sizeof('int'),F.sizeof('double'),s.x,s.y,typeof F.addressof(s),F.C.RB,F.C.abs(-9)]})()
=> [16,8,8,4,8,3,1.5,"bigint",7,9]
(function(){F.cdef('typedef struct { int x; } rj3;');var s=F.new('rj3'),t=F.typeof('rj3');return [typeof t,X(function(){return F.istype('rj3',s)}),X(function(){return F.istype('int',s)}),X(function(){return F.istype(t,s)}),X(function(){return typeof F.typeof('int')}),X(function(){return F.typeof('zork_q')})]})()
=> ["object",true,false,false,"undefined","undef"]
(function(){var a=F.new('int[3]',[4,5,6]);return [a.length,a[0],a[2],F.sizeof('int'),X(function(){return F.tonumber(5n)}),X(function(){return F.tonumber('6')}),X(function(){return F.tonumber(7)}),X(function(){return F.tonumber()}),X(function(){return F.abi('64bit')}),X(function(){return F.abi('le')}),X(function(){return F.abi('32bit')}),X(function(){return F.abi('win')})]})()
=> [3,4,6,4,"5n",6,7,null,true,true,false,false]
(function(){var b=new Uint8Array(6);return [X(function(){return F.fill(b,3,7)}),b,X(function(){return F.copy(b,new Uint8Array([1,2]),2)}),b,X(function(){return F.string(new Uint8Array([97,98,0,99]))}),X(function(){return F.string(F.ptr(b),2)}),X(function(){return F.buffer(F.ptr(b),3)}),X(function(){return F.text(new Uint8Array([97,98,0]))}),X(function(){return F.cast('int',5)})]})()
=> ["undef","Uint8Array(6):000000000000","undef","Uint8Array(6):000000000000","","ArrayBuffer(2):0000","ArrayBuffer(3):000000","",{"__ffi_type":"i32","__ffi_value":5,"toNumber":"[fn toNumber]","valueOf":"[fn valueOf]"}]
~ 1 "Uint8Array(6):010207000000" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
~ 3 "Uint8Array(6):010207000000" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
~ 4 "ab" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
~ 5 "ArrayBuffer(2):0102" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
~ 6 "ArrayBuffer(3):010207" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
~ 7 "ab" | the bytes of a typed array are written and read here; the original works on a copy and changes nothing
(function(){var l=F.load(L1);F.cdef('long labs(long);');return [l.labs(-4),typeof l._handle]})()
=> [4,"bigint"]
[X(function(){return F.dlopen()}),X(function(){return F.dlopen(L1)}),X(function(){return F.malloc(0)}),X(function(){return F.ptr('a')}),X(function(){return F.CFunction({})}),X(function(){return F.sizeof('zork_q')}),X(function(){return F.new('zork_q')}),X(function(){return F.cdef()})]
=> ["THROW TypeError: dlopen: path is required","THROW TypeError: dlopen: symbols object required","THROW RangeError: malloc: size must be > 0","THROW TypeError: ptr: To convert a string to a pointer, encode it as a buffer","THROW TypeError: CFunction: ptr required","THROW Error: ffi.sizeof: unknown type \"zork_q\"","THROW Error: ffi.new: unknown type \"zork_q\"","THROW Error: ffi.cdef: declarations must be a string"]
[CDefParser.parse('int q(int a, char *b);'),CDefParser.parse('struct s { int a; float b[2]; };'),CDefParser.parse('unsigned long long int v(void);'),CDefParser.parse('typedef int I32;'),X(function(){return CDefParser.parse()}),X(function(){return CDefParser.parse('int (')})]
=> [[{"kind":"function","name":"q","returns":{"base":"int"},"args":[{"type":{"base":"int"},"name":"a"},{"type":{"base":"char","pointers":1},"name":"b"}]}],[{"kind":"struct","name":"s","fields":[{"name":"a","type":{"base":"int"}},{"name":"b","type":{"base":"float","array":2}}]}],[{"kind":"function","name":"v","returns":{"base":"unsigned long long"},"args":[{"type":{"base":"void"},"name":null}]}],[{"kind":"typedef","name":"I32","type":{"base":"int"}}],"THROW TypeError: undefined is not an object (evaluating 'input.charAt')","THROW SyntaxError: Expected \"*\" or whitespace but end of input found."]
~ 5 "THROW SyntaxError: Expected \"*\", [a-zA-Z_], or whitespace but \"(\" found." | both a SyntaxError at the same place, the list of what was expected differs
(function(){try{CDefParser.parse('int abs(int x)')}catch(e){return [e.name,e.message,e.expected,e.found,e.location,e.format([{source:undefined,text:'int abs(int x)'}]),X(function(){return e.format([])})]}})()
=> ["SyntaxError","Expected \";\" or whitespace but end of input found.",[{"type":"other","description":"whitespace"},{"type":"literal","text":";","ignoreCase":false}],null,{"source":"undef","start":{"offset":14,"line":1,"column":15},"end":{"offset":14,"line":1,"column":15}},"Error: Expected \";\" or whitespace but end of input found.\n --> undefined:1:15\n  |\n1 | int abs(int x)\n  |               ^","Error: Expected \";\" or whitespace but end of input found.\n at undefined:1:15"]
(function(){var e=new CDefParser.SyntaxError('m',['x'],'y',{source:'S',start:{offset:0,line:1,column:1},end:{offset:1,line:1,column:2}});return [e.name,e.message,e.expected,e.found,e.location,e.format([{source:'S',text:'abc'}]),X(function(){return typeof CDefParser.SyntaxError('q')})]})()
=> ["SyntaxError","m",["x"],"y",{"source":"S","start":{"offset":0,"line":1,"column":1},"end":{"offset":1,"line":1,"column":2}},"Error: m\n --> S:1:1\n  |\n1 | abc\n  | ^","object"]
(function(){var P=B.struct({a:B.bool(),b:B.i8(),c:B.u8(),d:B.i16(),e:B.u16(),f:B.i32(),g:B.u32(),h:B.i64(),i:B.u64(),j:B.f32(),k:B.f64()});var o=B.instantiate(P);o.a=true;o.b=-3;o.c=250;o.d=-300;o.e=65000;o.f=-70000;o.g=4000000000;o.h=-5n;o.i=6n;o.j=1.5;o.k=2.25;return [B.sizeOf(P),o.a,o.b,o.c,o.d,o.e,o.f,o.g,o.h,o.i,o.j,o.k,o,new Uint8Array(B.getInstanceBuffer(o)).length]})()
=> [48,true,-3,250,-300,65000,-70000,4000000000,-5,6,1.5,2.25,{"_buffer":"ArrayBuffer(48):01fdfa00d4fee8fd90eefeff00286beefbffffffffffffff06000000000000000000c03f000000000000000000000240","_baseOffset":0,"_field":{"type":"struct","fields":{"a":{"type":"bool","default":"undef"},"b":{"type":"i8","default":"undef"},"c":{"type":"u8","default":"undef"},"d":{"type":"i16","default":"undef"},"e":{"type":"u16","default":"undef"},"f":{"type":"i32","default":"undef"},"g":{"type":"u32","default":"undef"},"h":{"type":"i64","default":"undef"},"i":{"type":"u64","default":"undef"},"j":{"type":"f32","default":"undef"},"k":{"type":"f64","default":"undef"}},"order":["a","b","c","d","e","f","g","h","i","j","k"],"isUnion":false},"_pack":8,"_freed":false,"toObject":"[fn toObject]","toJSON":"[fn toJSON]","free":"[fn free]"},48]
~ 12 {"_buffer":"ArrayBuffer(48):01fdfa00d4fee8fd90eefeff00286beefbffffffffffffff06000000000000000000c03f000000000000000000000240","_baseOffset":0,"_field":{"type":"struct","fields":{"a":{"type":"bool","default":"undef"},"b":{"type":"i8","default":"undef"},"c":{"type":"u8","default":"undef"},"d":{"type":"i16","default":"undef"},"e":{"type":"u16","default":"undef"},"f":{"type":"i32","default":"undef"},"g":{"type":"u32","default":"undef"},"h":{"type":"i64","default":"undef"},"i":{"type":"u64","default":"undef"},"j":{"type":"f32","default":"undef"},"k":{"type":"f64","default":"undef"}},"order":["a","b","c","d","e","f","g","h","i","j","k"],"isUnion":false},"_pack":8,"_freed":false,"toObject":"[fn object]","toJSON":"[fn object]","free":"[fn free]"} | private fields
(function(){return ['bool','i8','u8','i16','u16','i32','u32','i64','u64','f32','f64','string','ptrAny'].map(function(k){return k+' '+X(function(){return B.sizeOf(B[k]())})})})()
=> ["bool 1","i8 1","u8 1","i16 2","u16 2","i32 4","u32 4","i64 8","u64 8","f32 4","f64 8","string 8","ptrAny 8"]
(function(){var P=B.struct({s:B.string(),p:B.ptrAny(),q:B.pointer(B.i32()),r:B.array(B.u8(),4)});var o=B.instantiate(P);o.r[1]=9;return [B.sizeOf(P),o.r[1],o.r.length,o.s,o.p,o.q,B.sizeOf(B.array(B.i32(),5)),B.sizeOf(B.pointer(B.i32()))]})()
=> [32,9,4,"0n","0n",0,20,8]
~ 5 "0n" | an empty pointer is always a BigInt here
(function(){var U=B.union({i:B.u32(),f:B.f32(),b:B.array(B.u8(),4)}),u=B.instantiate(U);u.f=1;return [B.sizeOf(U),u.i,u.f,u.b[3]]})()
=> [4,1065353216,1,63]
(function(){var P=B.struct({a:B.u8(7),b:B.u32()}),o=B.instantiate(P),b=B.getInstanceBuffer(o),v=B.view(F.ptr(new Uint8Array(b)),P);v.b=5;return [o.a,o.b,v.a,b.byteLength,X(function(){return B.instantiate()}),X(function(){return B.view()}),X(function(){return B.getInstanceBuffer({})}),X(function(){return B.sizeOf()}),X(function(){return B.struct()}),X(function(){return B.array()})]})()
=> [7,5,7,8,"THROW TypeError: undefined is not an object (evaluating 'field.fields')","THROW Error: view: ptr required","THROW Error: Instance buffer not found. Is this a valid struct instance?",8,{"type":"struct","fields":{},"order":[],"isUnion":false},{"type":"array","to":"undef","length":1}]
(function(){var l=F.dlopen(L1,{abs:{args:['i32'],returns:'i32'}}),p=l.symbols.abs.ptr64;var f=G.CFunction({ptr:p,args:['i32'],returns:'i32'}),k=G.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}});return [f(-7),k.symbols.q(-8),F.CFunction({ptr:p,args:['i32'],returns:'i32'})(-2),F.linkSymbols({q:{ptr:p,args:['i32'],returns:'i32'}}).symbols.q(-3),F.dlsym(l.handle,'abs')===l.symbols.abs.ptr]})()
=> [7,8,2,3,true]
(function(){var m=G.malloc(32),p=m.ptr,b=new Uint8Array([104,105,0,9]);G.memset(p,0,32);return [typeof G.memcpy(p,G.ptr(b),4),$N(new Uint8Array(G.toArrayBuffer(p,0,4))),$N(G.toBuffer(p,0,3)),new Uint8Array(G.toArrayBufferCopy(p,1,2)),typeof G.ptr(b),typeof G.ptr64(b),G.free(p)]})()
=> ["undefined","Uint8Array(4):68690009","Buffer(3):686900","Uint8Array(2):6900","bigint","number","undef"]
(function(){var m=F.malloc(32),p=m.ptr,b=new Uint8Array([104,105,0,9]);F.memset(p,0,32);return [typeof F.memcpy(p,F.ptr(b),4),$N(new Uint8Array(F.toArrayBuffer(p,0,4))),$N(F.toBuffer(p,0,3)),new Uint8Array(F.toArrayBufferCopy(p,1,2)),F.free(p)]})()
=> ["undefined","Uint8Array(4):68690009","Buffer(3):686900","Uint8Array(2):6900","undef"]
(function(){var p=G.malloc(64).ptr,W=G.write,R=G.read;G.memset(p,0,64);return [W.i8(p,0,-1),W.u8(p,1,200),W.i16(p,2,-300),W.u16(p,4,65000),W.i32(p,8,-70000),W.u32(p,12,4000000000),W.f32(p,32,1.5),W.f64(p,40,-2.25),R.i8(p,0),R.u8(p,1),R.i16(p,2),R.u16(p,4),R.i32(p,8),R.u32(p,12),R.f32(p,32),R.f64(p,40)]})()
=> ["undef","undef","undef","undef","undef","undef","undef","undef",-1,200,-300,65000,-70000,4000000000,1.5,-2.25]
(function(){var p=G.malloc(16).ptr,W=G.write,R=G.read;G.memset(p,0,16);return [W.i64(p,0,-5n),W.u64(p,8,7n),R.i64(p,0),R.u64(p,8),R.int64(p,0),R.uint64(p,8)]})()
=> THROW SyntaxError: Failed to parse String to BigInt
~ * ["undef","undef","-5n","7n",-5,7] | typed arrays, BigInt and FFI_Int64 values are accepted here; the original refuses its own kinds
(function(){var p=G.malloc(16).ptr,W=G.write,R=G.read;G.memset(p,0,16);return [W.ptr(p,0,p),R.ptr(p,0)===p,typeof R.ptr(p,0),W.intptr(p,8,99n),R.intptr(p,8)]})()
=> ["undef",true,"bigint","undef","99n"]
CDefParser.parse('int (*)(int)',{startRule:'TypeExpression'})
=> {"kind":"funcptr","returns":{"base":"int"},"args":[{"base":"int"}],"pointers":0}
(function(){var p=G.FFI_Int64.prototype;return X(function(){return p.add(1)})})()
=> 0
(function(){var p=G.FFI_Int64.prototype;return ['and','cmp','eq','gt','lt','mul','neg','not','or','shl','shr','sub','xor','toBigInt','toHex','toNumber'].map(function(k){return k+' '+X(function(){return p[k](1)})})})()
=> ["and 0","cmp 0","eq false","gt false","lt false","mul 0","neg 0","not 0","or 0","shl 0","shr 0","sub 0","xor 0","toBigInt undefined","toHex 0x0","toNumber 0"]
X(function(){return typeof G.FFI_Int64.prototype.toString()})
=> "string"
X(function(){return F.FFI_Int64()})
=> 0
X(function(){return F.FFI_Int64.fromHiLo()})
=> 0
(function(){var r=X(function(){return B.setupStruct({pointer:8})});return [typeof r,B.sizeOf(B.ptrAny())]})()
=> ["undefined",8]
X(function(){return typeof F._cleanup()})
=> "undefined"
]=====])
section("fs", [=====[var n=__jsc_native_fs,P=n.promises,W=function(f,s){n.writeFileSync(D+'/'+f,s===undefined?'0123456789':s);return D+'/'+f},R=function(f){return n.readFileSync(D+'/'+f,'utf8')},no=D+'/none/x',wait=function(t){return new Promise(function(ok){setTimeout(ok,t)})};]=====], [=====[
[n===fs,n===require('fs'),P===require('fs/promises'),P===fs.promises]
=> [true,true,true,true]
[n.accessSync(W('a')),X(function(){return n.accessSync(no)}),X(function(){return n.accessSync()}),n.existsSync(W('a')),n.existsSync(no),n.existsSync(),n.existsSync(5)]
=> THROW TypeError: fs.existsSync: path must be a string [ERR_INVALID_ARG_TYPE]
~ * ["undef","THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]","THROW TypeError: fs.accessSync: path must be a string [ERR_INVALID_ARG_TYPE]",true,false,false,false] | existsSync never throws, as in Node.js
CB(function(cb){n.access(W('a'),cb)})
=> [null,"undef"]
CB(function(cb){n.access(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.exists(W('a'),cb)})
=> [true]
P.access(W('a'))
=> "undef"
P.access(no)
=> REJECT THROW Error: ENOENT: No such file or directory, access '<D>/none/x' [ENOENT]
[n.writeFileSync(D+'/w1','xé'),R('w1'),n.writeFileSync(D+'/w1',Buffer.from([1,2])),n.readFileSync(D+'/w1'),n.writeFileSync(D+'/w1','6162','hex'),R('w1'),n.appendFileSync(D+'/w1','++'),R('w1'),n.appendFileSync(D+'/w2new',Buffer.from('q')),R('w2new'),X(function(){return n.writeFileSync(no,'a')}),X(function(){return n.appendFileSync(no,'a')}),X(function(){return n.writeFileSync(D+'/w1',5)}),X(function(){return n.writeFileSync()})]
=> ["undef","xé","undef","Buffer(2):0102","undef","6162","undef","6162++","undef","q","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW TypeError: fs.writeFileSync: data must be a string or an ArrayBuffer [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.writeFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 5 "ab" | the encoding is honoured as in Node.js
~ 7 "ab++" | the encoding is honoured as in Node.js
~ 13 "THROW TypeError: fs.writeFileSync: data must be a string or an ArrayBuffer [ERR_INVALID_ARG_TYPE]" | the text names the argument that is wrong
CB(function(cb){n.writeFile(D+'/w3','abc',cb)})
=> [null,"undef"]
CB(function(cb){n.appendFile(W('w4','a'),'bc',function(e){cb(e,R('w4'))})})
=> [null,"abc"]
CB(function(cb){n.readFile(W('r1'),cb)})
=> [null,"Buffer(10):30313233343536373839"]
CB(function(cb){n.readFile(W('r1'),'utf8',cb)})
=> [null,"0123456789"]
CB(function(cb){n.readFile(W('r1'),{encoding:'hex'},cb)})
=> [null,"0123456789"]
~ 1 "30313233343536373839" | the encoding is honoured as in Node.js
CB(function(cb){n.readFile(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]",null]
(async function(){var a=await P.writeFile(D+'/p1','P');var b=await P.appendFile(D+'/p1','Q');return [a,b,await P.readFile(D+'/p1','utf8'),await P.readFile(D+'/p1')]})()
=> ["undef","undef","PQ","Buffer(2):5051"]
P.readFile(no)
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
P.writeFile(no,'a')
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
P.appendFile(no,'a')
=> REJECT THROW Error: EIO: Input/output error, open '<D>/none/x' [EIO]
~ * REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT] | the true reason (ENOENT)
[n.readFileSync(W('r2')),n.readFileSync(W('r2'),'utf8'),n.readFileSync(W('r2'),{encoding:'utf8'}),X(function(){return n.readFileSync(no)}),X(function(){return n.readFileSync(D)}),X(function(){return n.readFileSync()})]
=> ["Buffer(10):30313233343536373839","0123456789","0123456789","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: EISDIR: Is a directory, open '<D>' [EISDIR]","THROW TypeError: fs.readFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
[n.chmodSync(W('c1'),0o600),n.statSync(D+'/c1').mode&511,X(function(){return n.chmodSync(no,0o600)}),X(function(){return n.chmodSync(W('c1'))})]
=> ["undef",384,"THROW Error: ENOENT: No such file or directory, chmod '<D>/none/x' [ENOENT]","THROW TypeError: fs.chmodSync: mode must be a number [ERR_INVALID_ARG_TYPE]"]
CB(function(cb){n.chmod(W('c1'),0o640,function(e){cb(e,n.statSync(D+'/c1').mode&511)})})
=> [null,416]
(async function(){return [await P.chmod(W('c1'),0o604),n.statSync(D+'/c1').mode&511]})()
=> ["undef",388]
P.chmod(no,0o600)
=> REJECT THROW Error: ENOENT: No such file or directory, chmod '<D>/none/x' [ENOENT]
(function(){var u=n.statSync(W('o1'));return [n.chownSync(D+'/o1',u.uid,u.gid),n.lchownSync(D+'/o1',u.uid,u.gid),X(function(){return n.chownSync(no,u.uid,u.gid)}),X(function(){return n.lchownSync(no,u.uid,u.gid)})]})()
=> ["undef","undef","THROW Error: ENOENT: No such file or directory, chown '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, lchown '<D>/none/x' [ENOENT]"]
CB(function(cb){var u=n.statSync(W('o1'));n.chown(D+'/o1',u.uid,u.gid,cb)})
=> [null,"undef"]
CB(function(cb){var u=n.statSync(W('o1'));n.lchown(D+'/o1',u.uid,u.gid,cb)})
=> [null,"undef"]
(async function(){var u=n.statSync(W('o1'));return [await P.chown(D+'/o1',u.uid,u.gid),await P.lchown(D+'/o1',u.uid,u.gid)]})()
=> ["undef","undef"]
[X(function(){return n.lchmodSync(W('l1'),0o600)}),n.statSync(D+'/l1').mode&511,X(function(){return n.lchmodSync(no,0o600)})]
=> ["undef",384,"THROW Error: ENOENT: No such file or directory, lchmod '<D>/none/x' [ENOENT]"]
CB(function(cb){n.lchmod(W('l1'),0o600,cb)})
=> [null,"undef"]
P.lchmod(W('l1'),0o600)
=> "undef"
[n.copyFileSync(W('s1','cp'),D+'/s2'),R('s2'),X(function(){return n.copyFileSync(no,D+'/s3')}),X(function(){return n.copyFileSync(W('s1'),D+'/s2',n.constants.COPYFILE_EXCL)}),X(function(){return n.copyFileSync(D+'/s1')})]
=> ["undef","cp","THROW Error: ENOENT: No such file or directory, copyfile '<D>/none/x' [ENOENT]","undef","THROW TypeError: fs.copyFileSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 3 "THROW Error: EEXIST: File exists, copyfile '<D>/s1' [EEXIST]" | COPYFILE_EXCL is honoured; the original overwrites the file
CB(function(cb){n.copyFile(W('s1','c2'),D+'/s4',function(e){cb(e,R('s4'))})})
=> [null,"c2"]
(async function(){return [await P.copyFile(W('s1','c3'),D+'/s5'),R('s5')]})()
=> ["undef","c3"]
P.copyFile(no,D+'/s6')
=> REJECT THROW Error: ENOENT: No such file or directory, copyfile '<D>/none/x' [ENOENT]
(function(){n.mkdirSync(D+'/t1/in',{recursive:true});W('t1/in/f','F');return [n.cpSync(D+'/t1',D+'/t2',{recursive:true}),R('t2/in/f'),X(function(){return n.cpSync(D+'/t1',D+'/t3')}),X(function(){return n.cpSync(no,D+'/t4')}),n.cpSync(D+'/t1/in/f',D+'/t5'),R('t5')]})()
=> ["undef","F","THROW Error: EISDIR: Is a directory, cp '<D>/t1' [EISDIR]","THROW Error: ENOENT: No such file or directory, cp '<D>/none/x' [ENOENT]","undef","F"]
CB(function(cb){n.mkdirSync(D+'/t1/in',{recursive:true});W('t1/in/f','F');n.cp(D+'/t1',D+'/t6',{recursive:true},function(e){cb(e,R('t6/in/f'))})})
=> [null,"F"]
(function(){var f=n.openSync(W('fd1'),'r+'),b=Buffer.alloc(4),r=[typeof f,n.readSync(f,b,0,4,2),b.toString(),n.writeSync(f,'XY',1),n.writeSync(f,Buffer.from('ZQ'),0,1,5),n.fsyncSync(f),n.fdatasyncSync(f),n.fstatSync(f).size,n.ftruncateSync(f,4),n.fstatSync(f).size,n.closeSync(f),R('fd1')];r.push(X(function(){return n.closeSync(9999)}),X(function(){return n.readSync(9999,b,0,1,0)}),X(function(){return n.fstatSync(9999)}),X(function(){return n.fsyncSync(9999)}),X(function(){return n.ftruncateSync(9999,1)}),X(function(){return n.openSync(no,'r')}),X(function(){return n.openSync(W('fd1'),'zz')}),X(function(){return n.writeSync(9999,'a')}));return r})()
=> ["number",4,"2345",2,1,"undef","undef",10,"undef",4,"undef","XY23","THROW Error: EBADF: Bad file descriptor, close [EBADF]","THROW Error: EBADF: Bad file descriptor, read [EBADF]","THROW Error: EBADF: Bad file descriptor, fstat [EBADF]","THROW Error: EBADF: Bad file descriptor, fsync [EBADF]","THROW Error: EBADF: Bad file descriptor, ftruncate [EBADF]","THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]","THROW Error: fs.openSync: invalid flags [ERR_INVALID_ARG_VALUE]","THROW Error: EBADF: Bad file descriptor, write [EBADF]"]
~ 11 "0XY3" | the position of writeSync is honoured; the original writes elsewhere
(function(){var f=n.openSync(D+'/fd2','w');var a=[n.writeSync(f,'ab'),n.writeSync(f,'cd'),n.closeSync(f),R('fd2')];f=n.openSync(D+'/fd2','a');a.push(n.writeSync(f,'ef'));n.closeSync(f);a.push(R('fd2'));f=n.openSync(D+'/fd2','r');var b=Buffer.alloc(3);a.push(n.readSync(f,b,0,3),b.toString(),n.readSync(f,b,0,3,3),b.toString(),n.readSync(f,b,0,3,100));n.closeSync(f);return a})()
=> [2,2,"undef","abcd",2,"abcdef",3,"abc",3,"def",0]
CB(function(cb){n.open(W('fd3'),'r',function(e,f){var b=Buffer.alloc(3);n.read(f,b,0,3,1,function(e2,k,b2){n.close(f,function(e3){cb(e,typeof f,e2,k,b2===b,b.toString(),e3)})})})})
=> [null,"number",null,3,true,"123",null]
CB(function(cb){n.open(no,'r',cb)})
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.open(W('fd4'),'r+',function(e,f){n.write(f,Buffer.from('WXYZ'),1,2,3,function(e2,k,b){n.fsync(f,function(e3){n.fdatasync(f,function(e4){n.ftruncate(f,6,function(e5){n.fstat(f,function(e6,s){n.closeSync(f);cb(e2,k,String(b),e3,e4,e5,e6,s&&s.size,R('fd4'))})})})})})})})
=> [null,2,"WXYZ",null,null,null,null,6,"012XY5"]
CB(function(cb){n.close(9999,cb)})
=> ["THROW Error: EBADF: Bad file descriptor, close [EBADF]",null]
CB(function(cb){n.fstat(9999,cb)})
=> ["THROW Error: EBADF: Bad file descriptor, fstat [EBADF]",null]
(function(){var s=n.statSync(W('st')),l=n.lstatSync(D+'/st');return [s.size,s.isFile(),s.isDirectory(),s.isSymbolicLink(),typeof s.mode,typeof s.mtimeMs,s.mtime instanceof Date,typeof s.ino,s.nlink,Object.keys(s).sort(),l.size,n.statSync(D).isDirectory(),X(function(){return n.statSync(no)}),X(function(){return n.lstatSync(no)}),X(function(){return n.statSync()})]})()
=> [10,true,false,false,"number","number",false,"number",1,["atime","atimeMs","blksize","blocks","ctime","ctimeMs","dev","gid","ino","isDirectory","isFile","isSymbolicLink","mode","mtime","mtimeMs","nlink","path","size","uid"],10,true,"THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]","THROW TypeError: fs.statSync: path must be a string [ERR_INVALID_ARG_TYPE]"]
~ 6 true | Dates are Dates and the methods belong to the class, as in Node.js
~ 9 ["atime","atimeMs","birthtime","birthtimeMs","blksize","blocks","ctime","ctimeMs","dev","gid","ino","mode","mtime","mtimeMs","nlink","rdev","size","uid"] | Dates are Dates and the methods belong to the class, as in Node.js
CB(function(cb){n.stat(W('st'),function(e,s){cb(e,s.size)})})
=> [null,10]
CB(function(cb){n.lstat(W('st'),function(e,s){cb(e,s.size)})})
=> [null,10]
CB(function(cb){n.stat(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.lstat(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]",null]
(async function(){return [(await P.stat(W('st'))).size,(await P.lstat(W('st'))).isFile()]})()
=> [10,true]
P.stat(no)
=> REJECT THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]
P.lstat(no)
=> REJECT THROW Error: ENOENT: No such file or directory, lstat '<D>/none/x' [ENOENT]
(function(){try{n.unlinkSync(D+'/ln');}catch(e){}try{n.unlinkSync(D+'/hl')}catch(e){}return [n.symlinkSync(W('tg'),D+'/ln'),n.readlinkSync(D+'/ln'),n.lstatSync(D+'/ln').isSymbolicLink(),n.linkSync(W('tg'),D+'/hl'),n.statSync(D+'/hl').nlink,n.realpathSync(D+'/ln').slice(-3),X(function(){return n.readlinkSync(W('tg'))}),X(function(){return n.symlinkSync('a',D+'/ln')}),X(function(){return n.linkSync(no,D+'/hl2')}),X(function(){return n.realpathSync(no)}),n.unlinkSync(D+'/ln'),n.unlinkSync(D+'/hl'),X(function(){return n.unlinkSync(no)})]})()
=> ["undef","<D>/tg",true,"undef",2,"/tg","THROW Error: EINVAL: Invalid argument, readlink '<D>/tg' [EINVAL]","THROW Error: EEXIST: File exists, symlink '<D>/ln' [EEXIST]","THROW Error: ENOENT: No such file or directory, link '<D>/none/x' [ENOENT]","THROW Error: ENOENT: No such file or directory, realpath '<D>/none/x' [ENOENT]","undef","undef","THROW Error: ENOENT: No such file or directory, unlink '<D>/none/x' [ENOENT]"]
CB(function(cb){try{n.unlinkSync(D+'/ln2')}catch(e){}n.symlink(W('tg'),D+'/ln2',function(e){n.readlink(D+'/ln2',function(e2,p){n.realpath(D+'/ln2',function(e3,q){n.unlink(D+'/ln2',function(e4){cb(e,e2,p,e3,q&&q.slice(-3),e4,n.existsSync(D+'/ln2'))})})})})})
=> [null,null,"<D>/tg",null,"/tg",null,false]
CB(function(cb){try{n.unlinkSync(D+'/hl3')}catch(e){}n.link(W('tg'),D+'/hl3',cb)})
=> [null,"undef"]
(async function(){try{n.unlinkSync(D+'/ln3')}catch(e){}try{n.unlinkSync(D+'/hl4')}catch(e){}return [await P.symlink(W('tg'),D+'/ln3'),await P.readlink(D+'/ln3'),(await P.realpath(D+'/ln3')).slice(-3),await P.link(W('tg'),D+'/hl4'),await P.unlink(D+'/ln3'),n.existsSync(D+'/ln3')]})()
=> ["undef","<D>/tg","/tg","undef","undef",false]
P.unlink(no)
=> REJECT THROW Error: ENOENT: No such file or directory, unlink '<D>/none/x' [ENOENT]
P.readlink(no)
=> REJECT THROW Error: ENOENT: No such file or directory, readlink '<D>/none/x' [ENOENT]
P.realpath(no)
=> REJECT THROW Error: ENOENT: No such file or directory, realpath '<D>/none/x' [ENOENT]
P.symlink('a',W('tg'))
=> REJECT THROW Error: EEXIST: File exists, symlink '<D>/tg' [EEXIST]
P.link(no,D+'/q')
=> REJECT THROW Error: ENOENT: No such file or directory, link '<D>/none/x' [ENOENT]
(function(){n.rmSync(D+'/m1',{recursive:true,force:true});return [n.mkdirSync(D+'/m1'),X(function(){return n.mkdirSync(D+'/m1')}),X(function(){return n.mkdirSync(D+'/m9/a/b')}),n.mkdirSync(D+'/m1/a/b',{recursive:true}),n.mkdirSync(D+'/m1/a/b',{recursive:true}),n.readdirSync(D+'/m1'),n.rmdirSync(D+'/m1/a/b'),X(function(){return n.rmdirSync(no)}),n.rmSync(D+'/m1',{recursive:true}),n.existsSync(D+'/m1'),X(function(){return n.rmSync(no)}),n.rmSync(no,{force:true}),n.rmSync(W('rf')),n.existsSync(D+'/rf'),X(function(){n.mkdirSync(D+'/m2');return n.rmSync(D+'/m2')}),n.rmdirSync(D+'/m2')]})()
=> ["undef","THROW Error: EEXIST: File exists, mkdir '<D>/m1' [EEXIST]","THROW Error: ENOENT: No such file or directory, mkdir '<D>/m9/a/b' [ENOENT]","undef","undef",["a"],"undef","THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]","undef",false,"THROW Error: ENOENT: No such file or directory, rm '<D>/none/x' [ENOENT]","undef","undef",false,"THROW Error: EISDIR: Is a directory, rm '<D>/m2' [EISDIR]","undef"]
CB(function(cb){n.rmSync(D+'/m3',{recursive:true,force:true});n.mkdir(D+'/m3',function(e){n.readdir(D+'/m3',function(e2,l){n.rmdir(D+'/m3',function(e3){cb(e,e2,l,e3,n.existsSync(D+'/m3'))})})})})
=> [null,null,[],null,false]
CB(function(cb){n.rmdir(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.readdir(no,cb)})
=> ["THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]",null]
CB(function(cb){n.mkdir(D+'/none/a/b',cb)})
=> ["THROW Error: ENOENT: No such file or directory, mkdir '<D>/none/a/b' [ENOENT]",null]
(async function(){n.rmSync(D+'/m4',{recursive:true,force:true});var a=await P.mkdir(D+'/m4');W('m4/z');W('m4/b');var l=await P.readdir(D+'/m4');await P.rm(D+'/m4',{recursive:true});var b=n.existsSync(D+'/m4');await P.mkdir(D+'/m5');var c=await P.rmdir(D+'/m5');return [a,l.sort(),b,c]})()
=> ["undef",["b","z"],false,"undef"]
P.rm(no)
=> REJECT THROW Error: ENOENT: No such file or directory, rm '<D>/none/x' [ENOENT]
P.rmdir(no)
=> REJECT THROW Error: ENOENT: No such file or directory, rmdir '<D>/none/x' [ENOENT]
P.readdir(no)
=> REJECT THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]
P.mkdir(D+'/none/a/b')
=> REJECT THROW Error: ENOENT: No such file or directory, mkdir '<D>/none/a/b' [ENOENT]
(function(){n.rmSync(D+'/m6',{recursive:true,force:true});n.mkdirSync(D+'/m6/sub',{recursive:true});W('m6/f');var l=n.readdirSync(D+'/m6',{withFileTypes:true}).sort(function(a,b){return a.name<b.name?-1:1});return [l.map(function(d){return [d.name,d.isFile(),d.isDirectory(),d.isSymbolicLink()]}),X(function(){return n.readdirSync(no)}),X(function(){return n.readdirSync(W('ff'))})]})()
=> THROW TypeError: d.isSymbolicLink is not a function. (In 'd.isSymbolicLink()', 'd.isSymbolicLink' is undefined)
~ * [[["f",true,false,false],["sub",false,true,false]],"THROW Error: ENOENT: No such file or directory, scandir '<D>/none/x' [ENOENT]","THROW Error: ENOTDIR: Not a directory, scandir '<D>/ff' [ENOTDIR]"] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){n.rmSync(D+'/m7',{recursive:true,force:true});n.mkdirSync(D+'/m7');W('m7/f');var d=n.opendirSync(D+'/m7'),a=d.readSync(),b=d.readSync();var r=[d.path,a&&a.name,b,d.closeSync()];r.push(X(function(){return n.opendirSync(no)}));return r})()
=> ["<D>/m7","f",null,"undef","THROW Error: ENOENT: No such file or directory, opendir '<D>/none/x' [ENOENT]"]
CB(function(cb){n.rmSync(D+'/m8',{recursive:true,force:true});n.mkdirSync(D+'/m8');n.opendir(D+'/m8',function(e,d){cb(e,typeof d.read,d.path);d.closeSync()})})
=> [null,"function","<D>/m8"]
(function(){var a=n.mkdtempSync(D+'/tmp-');return [a.indexOf(D+'/tmp-')===0,a.length-D.length,n.statSync(a).isDirectory(),X(function(){return n.mkdtempSync(no+'/q-')})]})()
=> [true,11,true,"THROW Error: ENOENT: No such file or directory, mkdtemp '<D>/none/x/q-' [ENOENT]"]
CB(function(cb){n.mkdtemp(D+'/tm2-',function(e,p){cb(e,p&&p.length-D.length)})})
=> [null,11]
(async function(){return (await P.mkdtemp(D+'/tm3-')).length-D.length})()
=> 11
[n.renameSync(W('n1'),D+'/n2'),n.existsSync(D+'/n1'),R('n2'),X(function(){return n.renameSync(no,D+'/n3')})]
=> ["undef",false,"0123456789","THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT]"]
CB(function(cb){n.rename(W('n1'),D+'/n4',cb)})
=> [null,"undef"]
CB(function(cb){n.rename(no,D+'/n4',cb)})
=> ["THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT]",null]
P.rename(W('n1'),D+'/n5')
=> "undef"
P.rename(no,D+'/n5')
=> REJECT THROW Error: EEXIST: File exists, rename '<D>/none/x' [EEXIST]
~ * REJECT THROW Error: ENOENT: No such file or directory, rename '<D>/none/x' [ENOENT] | the true reason (ENOENT)
[n.truncateSync(W('tr'),3),R('tr'),n.truncateSync(D+'/tr'),n.statSync(D+'/tr').size,X(function(){return n.truncateSync(no,1)})]
=> ["undef","012","undef",0,"THROW Error: ENOENT: No such file or directory, truncate '<D>/none/x' [ENOENT]"]
CB(function(cb){n.truncate(W('tr'),4,function(e){cb(e,R('tr'))})})
=> [null,"0123"]
(async function(){return [await P.truncate(W('tr'),5),R('tr')]})()
=> ["undef","01234"]
P.truncate(no,1)
=> REJECT THROW Error: ENOENT: No such file or directory, truncate '<D>/none/x' [ENOENT]
[n.utimesSync(W('ut'),1000000000,1000000001),n.statSync(D+'/ut').mtimeMs,X(function(){return n.utimesSync(no,1,1)}),n.utimesSync(D+'/ut',new Date(5000000),new Date(6000000)),n.statSync(D+'/ut').mtimeMs,n.lutimesSync(D+'/ut',1000000002,1000000003),n.statSync(D+'/ut').mtimeMs,X(function(){return n.lutimesSync(no,1,1)})]
=> ["undef",1000000001000,"THROW Error: ENOENT: No such file or directory, utimes '<D>/none/x' [ENOENT]","undef",6000000000,"undef",1000000003000,"THROW Error: ENOENT: No such file or directory, lutimes '<D>/none/x' [ENOENT]"]
~ 4 6000000 | a Date is a time in milliseconds; the original writes a year far away
CB(function(cb){n.utimes(W('ut'),1000000000,1000000001,function(e){cb(e)})})
=> [null]
CB(function(cb){n.lutimes(W('ut'),1000000000,1000000001,function(e){cb(e)})})
=> [null]
(async function(){return [await P.utimes(W('ut'),1000000000,1000000001),await P.lutimes(W('ut'),1000000000,1000000001)]})()
=> ["undef","undef"]
P.utimes(no,1,1)
=> REJECT THROW Error: ENOENT: No such file or directory, utimes '<D>/none/x' [ENOENT]
P.lutimes(no,1,1)
=> REJECT THROW Error: ENOENT: No such file or directory, lutimes '<D>/none/x' [ENOENT]
(async function(){var h=await P.open(W('fh'),'r+');var r=[Object.prototype.toString.call(h),typeof h.fd,h instanceof n.FileHandle,await h.readFile('utf8')];r.push((await h.stat()).size);var b=Buffer.alloc(2);var x=await h.read(b,0,2,4);r.push(x.bytesRead,b.toString());var y=await h.write('QQ',0);r.push(y.bytesWritten);r.push(await h.truncate(5),await h.close(),R('fh'));return r})()
=> ["[object Object]","number",true,"0123456789",10,2,"45",2,"undef","undef","01234"]
~ 10 "QQ234" | the position of write is honoured; the original writes elsewhere
P.open(no,'r')
=> REJECT THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]
(async function(){var h=await P.open(W('fh2',''),'w');var r=[await h.writeFile('hello'),await h.appendFile('!'),await h.sync(),await h.datasync(),await h.chmod(0o600),await h.utimes(1,1)];await h.close();r.push(R('fh2'));return r})()
=> REJECT THROW TypeError: h.appendFile is not a function. (In 'h.appendFile('!')', 'h.appendFile' is undefined)
~ * REJECT THROW TypeError: h.chmod is not a function. (In 'h.chmod(0o600)', 'h.chmod' is undefined) | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=n.createReadStream(W('rs')),s='',l=[];r.on('open',function(f){l.push('open',typeof f)});r.on('data',function(c){s+=c});r.on('close',function(){l.push('close')});await on(r,'end');await wait(10);return [s,l,r.path,r.bytesRead,r instanceof n.ReadStream]})()
=> ["0123456789",["open","number","close"],"<D>/rs",0,true]
~ 3 10 | bytesRead counts; the original leaves it 0
(async function(){var r=n.createReadStream(W('rs'),{start:2,end:5,encoding:'utf8'}),l=[];r.on('data',function(c){l.push(c)});await on(r,'end');return l})()
=> ["2345"]
(async function(){var r=n.createReadStream(W('rs'),{highWaterMark:4,encoding:'utf8'}),l=[];r.on('data',function(c){l.push(c)});await on(r,'end');return l})()
=> ["0123","4567","89"]
(async function(){var r=n.createReadStream(no);return on(r,'error')})()
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]"]
(async function(){var w=n.createWriteStream(D+'/ws'),a=w.write('ab');w.write(Buffer.from('c'));w.end('d');await on(w,'finish');await wait(10);return [a,R('ws'),w.bytesWritten,w.path,w instanceof n.WriteStream]})()
=> [true,"abcd",4,"<D>/ws",true]
(async function(){W('ws2');var w=n.createWriteStream(D+'/ws2',{flags:'a'});w.end('++');await on(w,'finish');await wait(10);return R('ws2')})()
=> "0123456789++"
(async function(){var w=n.createWriteStream(no);return on(w,'error')})()
=> ["THROW Error: ENOENT: No such file or directory, open '<D>/none/x' [ENOENT]"]
(async function(){var r=new n.ReadStream(W('rs3')),s='';r.on('data',function(c){s+=c});await on(r,'end');var w=new n.WriteStream(D+'/ws3');w.end('W');await on(w,'finish');await wait(10);return [s,R('ws3')]})()
=> ["0123456789","W"]
(async function(){W('wt');var l=[],w=n.watch(D+'/wt',function(e,f){l.push(e,f)});await wait(150);W('wt','new');await wait(400);w.close();return [w instanceof n.FSWatcher,l.slice(0,2)]})()
=> [true,["rename","wt"]]
~ 1 ["change","wt"] | writeFileSync writes into the file, as in Node.js; the original puts a new file in its place
[X(function(){return n.watch(no)}),X(function(){return typeof new n.FSWatcher()}),X(function(){return typeof new n.FileHandle(5)})]
=> [{"path":"<D>/none/x","on":"[fn ]","once":"[fn ]","close":"[fn ]","ref":"[fn ]","unref":"[fn ]"},"THROW TypeError: fs.watch: path must be a string [ERR_INVALID_ARG_TYPE]","object"]
~ 0 "THROW Error: ENOENT: No such file or directory, stat '<D>/none/x' [ENOENT]" | a missing file is reported as in Node.js
~ 1 "object" | a missing file is reported as in Node.js
[X(function(){return n.readFile(D+'/a')}),X(function(){return n.stat(D+'/a')}),X(function(){return n.writeFile(D+'/a','b')}),X(function(){return n.mkdir(D+'/zz1')}),X(function(){return n.unlink(D+'/zz9')})]
=> ["THROW TypeError: fs.readFile: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.stat: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.writeFile: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.mkdir: callback must be a function [ERR_INVALID_ARG_TYPE]","THROW TypeError: fs.unlink: callback must be a function [ERR_INVALID_ARG_TYPE]"]
CB(function(cb){__jsc_native_fs.rm(W('nrm'),{force:true},function(e){cb(e,fs.existsSync(D+'/nrm'))})})
=> ?  the original never calls the callback of this native function
]=====])
print(('refjs: %d equal, %d different on purpose, %d not compared'):format(count.equal, count.purpose, count.open))
if #bad > 0 then error(#bad .. ' answers changed\n' .. table.concat(bad, '\n'), 0) end

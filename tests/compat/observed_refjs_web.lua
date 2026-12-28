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
local bad, count = {}, {equal = 0, purpose = 0, open = 0}
local function same(c, got, want, over)
  c:set('__g', got) c:set('__w', want) c:set('__o', over)
  return c:eval([[(function () {
    function norm(v) { if (Array.isArray(v)) return v.map(norm); if (v && typeof v === 'object') { var o = {}; Object.keys(v).sort().forEach(function (k) { o[k] = norm(v[k]) }); return o } return v }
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
    elseif l:sub(1, 2) == '~ ' then local i, t, why = l:match('^~ (%S+) (.*) | (.*)$') if not (PHONE and (why:find('PC of the test', 1, true) or why:find('Linux here', 1, true) or why:find('operating system byte', 1, true))) then over[i] = t end
    else finish() asked = l end
  end
  finish() ev('require("fs").rmSync(D,{recursive:true,force:true});0')
end

section("web", [=====[]=====], [=====[
(async function(){var b=new Blob(['ab',new Uint8Array([99]),new Blob(['d'])],{type:'T/P'});return [b.size,b.type,await b.text(),await b.arrayBuffer(),await b.bytes(),await b.slice(1,3).text(),b.slice(1,2,'q/r').type,await b.slice(-2).text(),await b.slice().text(),b.slice(3,1).size]})()
=> [4,"t/p","abcd","ArrayBuffer(4):61626364","Uint8Array(4):61626364","bc","q/r","cd","abcd",0]
(async function(){var r=new Blob(['xyz']).stream().getReader(),a=await r.read(),b=await r.read();return [a,b]})()
=> [{"value":"Uint8Array(3):78797a","done":false},{"value":"undef","done":true}]
[new Blob().size,new Blob([]).type,new Blob([5,null,{}]).size,X(function(){return new Blob('ab').size}),X(function(){return new Blob(5).size}),X(function(){return Blob(['a'])}),new Blob(['a'],{type:'a\nb'}).type,String(new Blob())]
=> [0,"",16,"THROW TypeError: The \"sources\" argument must be of type sequence. Received type string ('ab') [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"sources\" argument must be of type sequence. Received type number (5) [ERR_INVALID_ARG_TYPE]","THROW TypeError: Class constructor Blob cannot be invoked without 'new'","","[object Blob]"]
~ 5 "THROW TypeError: Cannot call a class constructor without |new|" | both refuse a call without new; the text is the one of the engine
(async function(){var f=new File(['ab'],'n.txt',{type:'text/plain',lastModified:5});return [f.name,f.size,f.type,f.lastModified,f instanceof Blob,await f.text(),X(function(){return new File(['a'])}),X(function(){return new File()}),typeof new File([],'x').lastModified,String(f)]})()
=> ["n.txt",2,"text/plain",5,true,"ab","THROW TypeError: Failed to construct 'File': 2 arguments required, but only 1 present.","THROW TypeError: Failed to construct 'File': 2 arguments required, but only 0 present.","number","[object File]"]
(function(){var f=new FormData(),l=[];f.append('a','1');f.append('a','2');f.append('n',5);f.append('f',new Blob(['x']),'q.bin');f.set('n','6');f.forEach(function(v,k,o){l.push(k,typeof v,o===f)});return [f.get('a'),f.getAll('a'),f.get('zz'),f.getAll('zz'),f.has('n'),f.has('zz'),f.get('f').name,f.get('f') instanceof File,l,f.delete('a'),f.has('a'),Array.from(f.keys()),Array.from(f.values()).length,Array.from(f.entries()).length,Array.from(f).length]})()
=> ["1",["1","2"],null,[],true,false,"q.bin",true,["a","string",true,"a","string",true,"n","string",true,"f","object",true],"undef",false,["n","f"],2,2,2]
(function(){var f=new FormData();f.append('a','é"\n');f.append('b',new File(['q'],'z.txt',{type:'text/x'}));var m=f._toMultipartBody('BB');return [f._contentType(),f._getContentType('BB'),m.boundary,m.body,new TextDecoder().decode(f._encode())]})()
=> ["multipart/form-data; boundary=----formdata-undici-096513369141","multipart/form-data; boundary=BB","BB","Uint8Array(158):2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2261220d0a0d0ac3a9220d0a0d0a2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2262223b2066696c656e616d653d227a2e747874220d0a436f6e74656e742d547970653a20746578742f780d0a0d0a710d0a2d2d42422d2d0d0a","------formdata-undici-096513369141\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\né\"\r\n\r\n------formdata-undici-096513369141\r\nContent-Disposition: form-data; name=\"b\"; filename=\"z.txt\"\r\nContent-Type: text/x\r\n\r\nq\r\n------formdata-undici-096513369141--\r\n"]
~ ? the boundary is random
(function(){var f=new FormData();f.append('b',new Blob(['q']));f.append('c',new Blob(['q'],{type:'x/y'}),'na"me');return [f._toMultipartBody('BB').body,f._contentType(),X(function(){return f._getContentType()}),X(function(){return Object.keys(f._toMultipartBody())})]})()
=> ["Uint8Array(210):2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2262223b2066696c656e616d653d22626c6f62220d0a436f6e74656e742d547970653a206170706c69636174696f6e2f6f637465742d73747265616d0d0a0d0a710d0a2d2d42420d0a436f6e74656e742d446973706f736974696f6e3a20666f726d2d646174613b206e616d653d2263223b2066696c656e616d653d226e612532326d65220d0a436f6e74656e742d547970653a20782f790d0a0d0a71","multipart/form-data; boundary=----formdata-undici-061395460714","multipart/form-data; boundary=undefined",["boundary","body"]]
~ ? the boundary is random
[X(function(){return new FormData().append('a')}),X(function(){return new FormData().append()}),X(function(){return new FormData().append('a','b','c')}),X(function(){return new FormData().get()}),X(function(){return FormData()}),X(function(){return new FormData().forEach()}),X(function(){return new FormData({a:1}).get('a')}),X(function(){var f=new FormData();f.append('a',null);f.append('b',{});f.append('c',true);return [f.get('a'),f.get('b'),f.get('c')]})]
=> ["THROW TypeError: FormData.append: 2 arguments required, but only 1 found.","THROW TypeError: FormData.append: 2 arguments required, but 0 found.","THROW TypeError: FormData.append: Expected value (\"\"b\"\") to be an instance of Blob.","THROW TypeError: FormData.get: 1 argument required, but 0 found.","THROW TypeError: Class constructor FormData cannot be invoked without 'new'","THROW TypeError: FormData.forEach: 1 argument required, but 0 found.","THROW TypeError: FormData constructor: Argument 1 could not be converted to: undefined.",["null","[object Object]","true"]]
~ 2 "THROW TypeError: Failed to execute 'append' on 'FormData': parameter 2 is not of type 'Blob'" | both a TypeError, ours with the text of browsers
~ 4 "THROW TypeError: Cannot call a class constructor without |new|" | both refuse a call without new; the text is the one of the engine
(function(){var h=new Headers({'Content-Type':'a/b','X-A':'1'}),l=[];h.append('x-a','2');h.set('Q','3');h.append('Set-Cookie','a=1');h.append('set-cookie','b=2');h.forEach(function(v,k,o){l.push(k+'='+v,o===h)});return [h.get('content-type'),h.get('X-a'),h.get('none'),h.has('q'),h.has('zz'),h.getSetCookie(),h.delete('q'),h.has('Q'),Array.from(h.keys()),Array.from(h.values()),Array.from(h.entries()),Array.from(h),h._toObject(),l]})()
=> ["a/b","1, 2",null,true,false,["a=1","b=2"],"undef",false,["content-type","x-a"],["a/b","1, 2"],[["content-type","a/b"],["x-a","1, 2"]],[],{"content-type":"a/b","x-a":"1, 2"},["content-type=a/b",true,"x-a=1, 2",true,"q=3",true]]
~ 8 ["content-type","x-a","set-cookie","set-cookie"] | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
~ 9 ["a/b","1, 2","a=1","b=2"] | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
~ 10 [["content-type","a/b"],["x-a","1, 2"],["set-cookie","a=1"],["set-cookie","b=2"]] | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
~ 11 [["content-type","a/b"],["x-a","1, 2"],["set-cookie","a=1"],["set-cookie","b=2"]] | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
~ 12 {"content-type":"a/b","x-a":"1, 2","set-cookie":"b=2"} | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
~ 13 ["content-type=a/b",true,"x-a=1, 2",true,"q=3",true,"set-cookie=a=1",true,"set-cookie=b=2",true] | Set-Cookie is listed as the Fetch standard says; the original hides it and has no iterator entries
[X(function(){return new Headers([['a','b'],['A','c']]).get('a')}),X(function(){return new Headers(new Headers({z:'1'})).get('z')}),X(function(){return new Headers({'a b':'1'})}),X(function(){return new Headers({a:'x\ny'})}),X(function(){return new Headers().set('a')}),X(function(){return new Headers().append()}),X(function(){return new Headers().get()}),X(function(){return new Headers({a:' v '}).get('a')}),X(function(){return new Headers([['a']])}),X(function(){return new Headers(5)}),X(function(){return new Headers({a:5,b:null,c:[1,2]})._toObject()}),X(function(){return Headers()}),X(function(){return new Headers().getSetCookie()})]
=> ["b, c","1","[Headers]","[Headers]","undef","undef",null," v ","[Headers]","[Headers]",{"a":"5","b":"","c":"1,2"},"THROW TypeError: undefined is not an object (evaluating 'this._map={}')",[]]
~ 2 "THROW TypeError: Headers.append: \"a b\" is an invalid header name." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 3 "THROW TypeError: Headers.append: \"x\ny\" is an invalid header value." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 4 "THROW TypeError: Headers.set: 2 arguments required, but only 1 found." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 5 "THROW TypeError: Headers.append: 2 arguments required, but 0 found." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 6 "THROW TypeError: Headers.get: 1 argument required, but 0 found." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 7 "v" | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 8 "THROW TypeError: Headers constructor: expected name/value pair to be length 2, found 1." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 9 "THROW TypeError: Headers constructor: Argument 1 could not be converted to one of: sequence<sequence<ByteString>>, record<ByteString, ByteString>." | names, values and missing arguments are checked and values trimmed as the Fetch standard says; the original accepts them silently
~ 11 "THROW TypeError: Cannot call a class constructor without |new|" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=new Request('http://a/b?c#d',{method:'post',headers:{A:'1'},body:'xx'}),c=r.clone();return [r.url,r.method,r.headers.get('a'),r.headers.get('content-type'),await r.text(),r.bodyUsed,c.url,c.method,await c.text(),c.headers.get('A')]})()
=> ["http://a/b?c#d","POST","1",null,"xx",true,"http://a/b?c#d","POST","xx","1"]
~ 3 "application/x-www-form-urlencoded" | ours keeps the content type its XMLHttpRequest sends for text; the original has none
(function(){var r=new Request('http://a/');return [r.method,r.credentials,r.mode,r.redirect,r.cache,r.referrer,r.integrity,r.keepalive,typeof r.signal,r.body,r.bodyUsed,Object.keys(r).sort()]})()
=> ["GET","same-origin","cors","follow","undef","about:client","","undef","object",null,false,["_bodyAsyncIterable","_bodyBlob","_bodyBuffer","_bodyFormData","_bodyInit","_bodyNodeStream","_bodyStream","_bodyText","_bodyUsed","body","credentials","duplex","headers","integrity","method","mode","redirect","referrer","rejectUnauthorized","signal","timeout","url"]]
~ 4 "default" | the standard default; the original has no value
~ 7 false | the original has no such property; ours has the one of Node.js or the web standard
~ 11 [] | the original shows its private fields as own properties
[X(function(){return new Request()}),X(function(){return new Request('nope').url}),X(function(){return new Request('http://a',{method:'GET',body:'x'})}),X(function(){return new Request('http://a',{method:'x y'}).method}),X(function(){return new Request('http://a',{method:'patch'}).method}),X(function(){return Request('http://a')}),X(function(){return new Request(new Request('http://q/',{method:'PUT'})).method})]
=> ["[Request]","nope","THROW TypeError: Body not allowed for GET or HEAD","X Y","PATCH","THROW TypeError: undefined is not an object (evaluating 'this.url=url')","PUT"]
~ 0 "THROW TypeError: Request constructor: 1 argument required, but 0 found." | an invalid address is refused when the request is made; the original only fails later in fetch
~ 1 "THROW TypeError: Invalid URL: nope" | an invalid address is refused when the request is made; the original only fails later in fetch
~ 3 "THROW TypeError: 'x y' is not a valid HTTP method." | not a method name; the original accepts it
~ 5 "THROW TypeError: Cannot call a class constructor without |new|" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=new Response('hé',{status:201,statusText:'OKK',headers:{X:'y'}}),c=r.clone();return [r.status,r.statusText,r.ok,r.headers.get('x'),r.headers.get('content-type'),r.type,r.url,r.redirected,r.bodyUsed,await r.text(),r.bodyUsed,await c.arrayBuffer(),typeof c.body]})()
=> [201,"OKK",true,"y",null,"basic","","undef",false,"hé",true,"ArrayBuffer(3):68c3a9","object"]
~ 4 "text/plain;charset=UTF-8" | the Fetch standard; the original leaves the header out
~ 5 "default" | a Response made by a script is of type default
~ 7 false | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var r=new Response('{"a":[1]}');var j=await r.json(),e;try{await r.text()}catch(x){e=E(x)}return [j,e]})()
=> [{"a":[1]},"THROW TypeError: Body already consumed"]
(async function(){var j=Response.json({a:1},{status:202}),e=Response.error(),d=Response.redirect('http://a/b',301),d2=Response.redirect('http://a/b');return [j.status,j.headers.get('content-type'),await j.text(),e.type,e.status,e.ok,d.status,d.headers.get('location'),d2.status]})()
=> REJECT THROW RangeError: Invalid redirect status code
~ * [202,"application/json","{\"a\":1}","error",0,false,301,"http://a/b",302] | Response.redirect works here; the original refuses every status, 301 included
[X(function(){return Response.redirect('http://a',200)}),X(function(){return Response.redirect()}),X(function(){return Response.redirect('nope').headers.get('location')}),X(function(){return Response.json()}),X(function(){return new Response('a',{status:99})}),X(function(){return new Response('a',{status:204}).status}),X(function(){return new Response(null,{status:600})}),X(function(){return Response('a')}),X(function(){return new Response().status})]
=> ["THROW RangeError: Invalid redirect status code","THROW RangeError: Invalid redirect status code","THROW RangeError: Invalid redirect status code","[Response]","[Response]",204,"[Response]","THROW TypeError: undefined is not an object (evaluating 'this.type=options.type||'basic'')",200]
~ 1 "THROW TypeError: Response.redirect: 1 argument required, but 0 found." | checked as the Fetch standard says
~ 2 "THROW TypeError: Failed to parse URL from nope" | checked as the Fetch standard says
~ 3 "THROW TypeError: Response.json: 1 argument required, but 0 found." | checked as the Fetch standard says
~ 7 "THROW TypeError: Cannot call a class constructor without |new|" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var a=await new Response('ab').blob(),b=await new Response(new Uint8Array([1,2])).arrayBuffer(),c=await new Response(new URLSearchParams('a=1')).text(),d=new Response(new URLSearchParams('a=1')).headers.get('content-type'),e=await new Response(new Blob(['q'],{type:'w/e'})).text(),f=new Response(new Blob(['q'],{type:'w/e'})).headers.get('content-type'),g=await new Response(null).text(),h=await new Response().text();return [a.size,a.type,b,c,d,e,f,g,h]})()
=> [2,"text/plain","ArrayBuffer(2):0102","a=1",null,"q",null,"",""]
~ 1 "text/plain;charset=utf-8" | the Fetch standard; the original leaves the header out
~ 4 "application/x-www-form-urlencoded;charset=UTF-8" | the Fetch standard; the original leaves the header out
~ 6 "w/e" | the Fetch standard; the original leaves the header out
(async function(){var f=new FormData();f.append('k','v');var r=new Response(f),t=r.headers.get('content-type');var g=await new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData();return [t.replace(/boundary=.*/,'boundary='),(await r.text()).indexOf('name="k"')>0,g.get('b')]})()
=> REJECT THROW TypeError: new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData is not a function. (In 'new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData()', 'new Response('a=1&b=2',{headers:{'content-type':'application/x-www-form-urlencoded'}}).formData' is undefined)
~ * ["multipart/form-data; boundary=",true,"2"] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
new Response('zz').json()
=> REJECT THROW SyntaxError: JSON Parse error: Unexpected identifier "zz"; body[0..200]: zz
new Response('a').bytes()
=> THROW TypeError: new Response('a').bytes is not a function. (In 'new Response('a').bytes()', 'new Response('a').bytes' is undefined)
[X(function(){return new ByteLengthQueuingStrategy({highWaterMark:5}).highWaterMark}),X(function(){return new ByteLengthQueuingStrategy({highWaterMark:5}).size(new Uint8Array(3))}),X(function(){return new CountQueuingStrategy({highWaterMark:2}).size('abc')}),X(function(){return new CountQueuingStrategy({highWaterMark:2}).highWaterMark}),X(function(){return new CountQueuingStrategy()}),X(function(){return new ByteLengthQueuingStrategy()})]
=> [5,3,1,2,"THROW TypeError: init must be an object [ERR_INVALID_ARG_TYPE]","THROW TypeError: init must be an object [ERR_INVALID_ARG_TYPE]"]
~ 4 "THROW TypeError: Parameter 1 is required in 'CountQueuingStrategy'." | both a TypeError, other words
~ 5 "THROW TypeError: Parameter 1 is required in 'ByteLengthQueuingStrategy'." | both a TypeError, other words
[X(function(){return new (require('stream/web').ByteLengthQueuingStrategy)({highWaterMark:1}).size({byteLength:9})}),X(function(){return new (require('stream/web').CountQueuingStrategy)({highWaterMark:1}).size()}),require('stream/web').ReadableStream===ReadableStream,require('stream/web').TextEncoderStream===TextEncoderStream]
=> [9,1,true,true]
(async function(){var l=[],s=new ReadableStream({start:function(c){c.enqueue('a');c.enqueue('b');c.close()}});var r=s.getReader();l.push(s.locked,await r.read(),await r.read(),await r.read(),await r.closed,r.releaseLock(),s.locked);return l})()
=> [true,{"value":"a","done":false},{"value":"b","done":false},{"value":"undef","done":true},"undef","undef",false]
(async function(){var n=0,s=new ReadableStream({pull:function(c){n++;if(n>3)c.close();else c.enqueue(n)},cancel:function(w){n='c'+w}});var r=s.getReader(),a=await r.read(),b=await r.cancel('why');return [a,b,n]})()
=> [{"value":1,"done":false},"undef","cwhy"]
(async function(){var s=new ReadableStream({start:function(c){c.error(new Error('bad'))}});return s.getReader().read()})()
=> REJECT THROW Error: bad
(async function(){var n,s=new ReadableStream({cancel:function(w){n=w}});return [await s.cancel('q'),n]})()
=> ["undef","q"]
(async function(){var s=new ReadableStream({start:function(c){c.enqueue(1)}});s.getReader();return [X(function(){return s.getReader()}),X(function(){return new ReadableStream().getReader({mode:'zz'})})]})()
=> ["THROW TypeError: ReadableStream is locked [ERR_INVALID_STATE]",{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":"..."},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":"..."},"_pull":null,"_cancel":null}},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":{"_state":"readable","_closeRequested":false,"_queue":[],"_queueTotalSize":0,"_readRequests":[],"_storedError":"undef","_reader":{"_stream":"..."},"_pulling":false,"_pullAgain":false,"_started":true,"_highWaterMark":1,"_sizeAlgorithm":"[fn defaultSize]","_controller":{"_stream":"..."},"_pull":null,"_cancel":null}},"_pull":null,"_cancel":null}}]
~ 0 "THROW TypeError: This stream has already been locked for exclusive reading by another reader" | both a TypeError, other words
~ 1 "THROW TypeError: First parameter has member 'mode' that 'zz' is not a valid enumeration value for ReadableStreamReaderMode" | an unknown mode is refused as the standard says
(async function(){var l=[],s=new WritableStream({start:function(){l.push('s')},write:function(c){l.push('w'+c)},close:function(){l.push('c')}}),w=s.getWriter();l.push(s.locked,await w.write('1'),await w.write('2'),await w.close(),await w.closed);return l})()
=> ["s","w1","w2","c",true,"undef","undef","undef","undef"]
(async function(){var l=[],s=new WritableStream({abort:function(r){l.push('a'+r)}}),w=s.getWriter();l.push(await w.ready,await w.abort('why'),w.releaseLock(),s.locked);return l})()
=> ["awhy","undef","undef","undef",false]
(async function(){var s=new WritableStream({write:function(){throw new Error('no')}}),w=s.getWriter();w.closed.catch(function(){});return w.write(1)})()
=> REJECT THROW TypeError: undefined is not an object (evaluating 'w.closed.catch')
~ * REJECT THROW Error: no | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var t=new TransformStream({transform:function(c,k){k.enqueue(c+'!')},flush:function(k){k.enqueue('end')}}),w=t.writable.getWriter(),r=t.readable.getReader();w.write('a');w.close();return [await r.read(),await r.read(),await r.read()]})()
=> [{"value":"a!","done":false},{"value":"end","done":false},{"value":"undef","done":true}]
(async function(){var t=new TextEncoderStream(),w=t.writable.getWriter(),r=t.readable.getReader();w.write('hé');w.close();var a=await r.read(),b=await r.read();return [a,b,t.encoding]})()
=> [{"value":"Uint8Array(3):68c3a9","done":false},{"value":"undef","done":true},"undef"]
~ 2 "utf-8" | the standard property; the original lacks it
(async function(){var t=new TextDecoderStream(),w=t.writable.getWriter(),r=t.readable.getReader();w.write(new Uint8Array([104,0xc3]));w.write(new Uint8Array([0xa9]));w.close();var a='',x;while(!(x=await r.read()).done)a+=x.value;return [a,t.encoding]})()
=> ["hé","undef"]
~ 1 "utf-8" | the standard property; the original lacks it
(async function(){var o=[];for(var f of ['gzip','deflate','deflate-raw']){var t=new CompressionStream(f),w=t.writable.getWriter(),r=t.readable.getReader(),p=[],x;w.write(new Uint8Array([97,97,97,97,97,97]));w.close();while(!(x=await r.read()).done)p.push(Buffer.from(x.value));var z=Buffer.concat(p),u=new DecompressionStream(f),w2=u.writable.getWriter(),r2=u.readable.getReader(),q=[];w2.write(new Uint8Array(z));w2.close();while(!(x=await r2.read()).done)q.push(Buffer.from(x.value));o.push(f==='gzip'?z.subarray(10):z,Buffer.concat(q).toString())}return o})()
=> ["Buffer(13):4b4c040100f819e45a06000000","aaaaaa","Buffer(11):789c4b4c04010007fb0247","aaaaaa","Buffer(5):4b4c040100","aaaaaa"]
[X(function(){return new CompressionStream('zip')}),X(function(){return new DecompressionStream('zip')}),X(function(){return new CompressionStream()}),X(function(){return new TextDecoderStream('nope')})]
=> ["THROW TypeError: Unsupported compression format: zip","THROW TypeError: Unsupported decompression format: zip","THROW TypeError: Unsupported compression format: ","THROW RangeError: The \"nope\" encoding is not supported [ERR_ENCODING_NOT_SUPPORTED]"]
(async function(){var s=new ReadableStream({start:function(c){c.enqueue('p');c.enqueue('q');c.close()}}),l=[];for await(var x of s)l.push(x);return l})()
=> REJECT THROW TypeError: undefined is not a function (near '...x of s...')
~ * ["p","q"] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var s=new ReadableStream({start:function(c){c.enqueue('p');c.close()}}),t=s.tee();return [await t[0].getReader().read(),await t[1].getReader().read()]})()
=> REJECT THROW TypeError: s.tee is not a function. (In 's.tee()', 's.tee' is undefined)
~ * [{"value":"p","done":false},{"value":"p","done":false}] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var k,l=[],s=new ReadableStream({start:function(c){k=c}});var a=s.getReader().read();return [k.enqueue('z'),await a,k.close(),X(function(){return k.enqueue('y')}),X(function(){return k.close()})]})()
=> ["undef",{"value":"z","done":false},"undef","THROW TypeError: ReadableStream is closed [ERR_INVALID_STATE]","THROW TypeError: ReadableStream is closed [ERR_INVALID_STATE]"]
~ 3 "THROW TypeError: The stream is not in a state that permits enqueue" | both a TypeError, other words
~ 4 "THROW TypeError: The stream is not in a state that permits close" | both a TypeError, other words
(async function(){var s=new ReadableStream({start:function(c){this.c=c}});s._close();return [(await s.getReader().read())]})()
=> [{"value":"undef","done":true}]
(async function(){var s=new ReadableStream({});s._error(new Error('inner'));return s.getReader().read()})()
=> REJECT THROW Error: inner
[X(function(){return new ReadableStream()._callPullIfNeeded()}),X(function(){var p=new ReadableStream()._cancelSteps('q');return typeof p})]
=> ["undef","object"]
[X(function(){return typeof new WritableStream()._enqueue('q')}),X(function(){return typeof new WritableStream()._advanceQueue()}),X(function(){return typeof new WritableStream()._error(new Error('q'))})]
=> ["object","undefined","undefined"]
[new CryptoKey instanceof CryptoKey]
=> THROW TypeError: undefined is not an object (evaluating 'usages.slice')
~ * THROW TypeError: undefined is not an object (evaluating 'C.kHandle') | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var k=await crypto.subtle.generateKey({name:'HMAC',hash:'SHA-256'},true,['sign']);return [String(k.toString()),k instanceof CryptoKey,k.type,k.extractable,k.usages,k.algorithm]})()
=> ["[object CryptoKey]",true,"secret",true,["sign"],{"name":"HMAC","length":256}]
~ 5 {"name":"HMAC","length":512,"hash":{"name":"SHA-256"}} | the default HMAC key has the block size of the hash (512 bits) and names its hash, as the standard says
[X(function(){return new CryptoKey()}),X(function(){return CryptoKey()})]
=> ["THROW TypeError: undefined is not an object (evaluating 'usages.slice')","THROW TypeError: Properties can only be defined on Objects."]
~ 0 "THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]" | both a TypeError, other words
~ 1 "THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]" | both a TypeError, other words
[X(function(){return new XMLHttpRequest().readyState}),X(function(){return typeof XMLHttpRequest.getDefaultCookieJar()}),X(function(){return XMLHttpRequest.setDefaultCookieJar(null)}),X(function(){return XMLHttpRequest.getDefaultCookieJar()})]
=> [0,"undefined","undef","undef"]
(function(){var o={getCookieStringSync:function(){return ''},setCookieSync:function(){}},a=XMLHttpRequest.getDefaultCookieJar(),r=XMLHttpRequest.setDefaultCookieJar(o),b=XMLHttpRequest.getDefaultCookieJar()===o;XMLHttpRequest.setDefaultCookieJar(a);return [r,b,XMLHttpRequest.getDefaultCookieJar()===a,new XMLHttpRequest().cookieJar===a]})()
=> ["undef",true,true,true]
[ReadableStreamDefaultReader,ReadableStreamBYOBReader,ReadableStreamDefaultController,ReadableByteStreamController,ReadableStreamBYOBRequest,WritableStreamDefaultWriter,WritableStreamDefaultController,TransformStreamDefaultController].map(function(f){return typeof f})
=> ["function","function","function","function","function","function","function","function"]
(function(){var R=new ReadableStreamDefaultReader(new ReadableStream()),W=new WritableStreamDefaultWriter(new WritableStream()),B=new ReadableStreamBYOBReader(new ReadableStream({type:'bytes'}));return [typeof R.read,typeof W.write,typeof B.read]})()
=> THROW TypeError: ReadableStreamBYOBReader is not supported in this environment
~ * ["function","function","function"] | byte streams are implemented here
(function(){var w=require('stream/web'),R=new w.ReadableStreamDefaultReader(new w.ReadableStream()),W=new w.WritableStreamDefaultWriter(new w.WritableStream());return [typeof R.read,typeof W.write,w.ReadableStream===ReadableStream]})()
=> ["function","function",true]
(function(){var f=new FormData();f.append('a','1');f.append('b',new File(['q'],'z.txt',{type:'text/x'}));var n=function(s){return String(s).replace(/\d{6,}/g,'N')};return [n(f._contentType()),f._getContentType('BB'),f._toMultipartBody('BB').boundary,n(new TextDecoder().decode(f._encode()))]})()
=> ["multipart/form-data; boundary=----formdata-undici-N","multipart/form-data; boundary=BB","BB","------formdata-undici-N\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r\n------formdata-undici-N\r\nContent-Disposition: form-data; name=\"b\"; filename=\"z.txt\"\r\nContent-Type: text/x\r\n\r\nq\r\n------formdata-undici-N--\r\n"]
(function(){var u=URL.createObjectURL(new Blob(['a'],{type:'x/y'}));return [typeof u,String(u).slice(0,5),URL.revokeObjectURL(u)]})()
=> THROW Error: URL.createObjectURL is not supported
[String(new AbortController().signal),new AbortController().signal instanceof AbortSignal,X(function(){return new AbortSignal()})]
=> ["[object AbortSignal]",true,"THROW TypeError: Illegal constructor [ERR_ILLEGAL_CONSTRUCTOR]"]
['ReadableStreamDefaultController','ReadableByteStreamController','ReadableStreamBYOBRequest','WritableStreamDefaultController','TransformStreamDefaultController'].map(function(n){return n+' '+typeof globalThis[n]+' '+X(function(){return typeof new globalThis[n]()})})
=> ["ReadableStreamDefaultController function object","ReadableByteStreamController function THROW TypeError: ReadableByteStreamController is not supported in this environment","ReadableStreamBYOBRequest function THROW TypeError: ReadableStreamBYOBRequest is not supported in this environment","WritableStreamDefaultController function THROW TypeError: WritableStreamDefaultController is not supported in this environment","TransformStreamDefaultController function THROW TypeError: TransformStreamDefaultController is not supported in this environment"]
~ 0 "ReadableStreamDefaultController function THROW TypeError: Illegal constructor" | the controllers belong to their streams and cannot be made by a script, as the standard says
~ 1 "ReadableByteStreamController function THROW TypeError: Illegal constructor" | the controllers belong to their streams and cannot be made by a script, as the standard says
~ 2 "ReadableStreamBYOBRequest function THROW TypeError: Illegal constructor" | the controllers belong to their streams and cannot be made by a script, as the standard says
~ 3 "WritableStreamDefaultController function THROW TypeError: Illegal constructor" | the controllers belong to their streams and cannot be made by a script, as the standard says
~ 4 "TransformStreamDefaultController function THROW TypeError: Illegal constructor" | the controllers belong to their streams and cannot be made by a script, as the standard says
]=====])
section("help", [=====[]=====], [=====[
[_arrayLikeToArray([1,2,3],2),_arrayLikeToArray('abc'),_arrayLikeToArray([1],5),_unsupportedIterableToArray('ab'),_unsupportedIterableToArray(new Set([1,2])),_unsupportedIterableToArray(new Map([[1,2]])),_unsupportedIterableToArray({}),_unsupportedIterableToArray(),_unsupportedIterableToArray(new Uint8Array([4,5])),_unsupportedIterableToArray([1,2,3],2)]
=> [[1,2],["a","b","c"],[1],["a","b"],[1,2],[[1,2]],"undef","undef",[4,5],"undef"]
[_toPrimitive('5'),_toPrimitive({toString:function(){return 'q'}},'string'),_toPrimitive({valueOf:function(){return 7}}),_toPrimitive(null),_toPropertyKey('a'),_toPropertyKey(5),_toPropertyKey({toString:function(){return 'k'}}),typeof _toPropertyKey(Symbol('x')),X(function(){return _toPrimitive({[Symbol.toPrimitive]:function(){return {}}},'string')})]
=> ["5","q",7,null,"a","5","k","symbol","THROW TypeError: @@toPrimitive must return a primitive value."]
[_extends({a:1},{b:2},{a:3}),_extends({}),X(function(){return _extends()}),_extends({},null,{q:1}),_extends({a:1},'xy')]
=> [{"a":3,"b":2},{},"THROW TypeError: Object.assign requires that input parameter not be null or undefined",{"q":1},{"0":"x","1":"y","a":1}]
(function(){function A(){}var r=_createClass(A,[{key:'m',value:function(){return 4}},{key:'g',get:function(){return 5}}],[{key:'s',value:function(){return 6}}]);var o=new A();return [r===A,o.m(),o.g,A.s(),Object.keys(A.prototype),Object.getOwnPropertyDescriptor(A,'prototype').writable]})()
=> [true,4,5,6,[],false]
(function(){var o={};var r=_defineProperties(o,[{key:'a',value:1},{key:'b',value:2,enumerable:true,writable:true}]);var d=Object.getOwnPropertyDescriptor(o,'a');return [r,d.writable,d.enumerable,d.configurable,Object.keys(o),o.b]})()
=> ["undef",true,false,true,["b"],2]
(function(){var l=[],i=_createForOfIteratorHelperLoose(new Set([1,2])),s;while(!(s=i()).done)l.push(s.value);i=_createForOfIteratorHelperLoose('ab');while(!(s=i()).done)l.push(s.value);i=_createForOfIteratorHelperLoose({length:2,0:'x',1:'y'},true);while(!(s=i()).done)l.push(s.value);return [l,X(function(){return _createForOfIteratorHelperLoose({})}),X(function(){return _createForOfIteratorHelperLoose(5)})]})()
=> [[1,2,"a","b","x","y"],"THROW TypeError: Invalid attempt to iterate non-iterable instance.\nIn order to be iterable, non-array objects must have a [Symbol.iterator]() method.","THROW TypeError: Invalid attempt to iterate non-iterable instance.\nIn order to be iterable, non-array objects must have a [Symbol.iterator]() method."]
X(function(){return _readOnlyError('zz')})
=> "THROW TypeError: \"zz\" is read-only"
X(function(){return _readOnlyError()})
=> "THROW TypeError: \"undefined\" is read-only"
_asyncToGenerator(function*(a){var b=yield Promise.resolve(a+1);return b*2})(4)
=> 10
_asyncToGenerator(function*(){yield Promise.reject(new Error('in'))})()
=> REJECT THROW Error: in
new Promise(function(ok,no){var g=(function*(){return yield 5})();asyncGeneratorStep(g,function(v){ok(['done',v])},no,function(v){asyncGeneratorStep(g,ok,no,isNaN,isNaN,'next',v*2)},no,'next')})
=> 10
(function(){var o={};var r=_regeneratorDefine2(o,'k',5);var p={};_regeneratorDefine2(p,'z',6,true);return [r,o,Object.getOwnPropertyDescriptor(p,'z')]})()
=> ["undef",{"k":5},{"value":6,"writable":false,"enumerable":false,"configurable":false}]
(function(){var R=_regenerator(),f=R.m(function a(){return R.w(function(c){while(1)switch(c.n){case 0:c.n=1;return 1;case 1:c.n=2;return c.v+1;case 2:return c.a(2,'end')}},a)});var i=f();return [Object.keys(R).sort(),i.next(),i.next(10),i.next(),i.next()]})()
=> [["m","w"],{"value":1,"done":false},{"value":11,"done":false},{"value":"end","done":true},{"value":"undef","done":true}]
[require===require,X(function(){return require('fs')===fs}),X(function(){return require('nope_x')}),X(function(){return require()}),X(function(){return require('')}),X(function(){return require('node:path')===path})]
=> [true,true,"THROW Error: Cannot find module 'nope_x'","THROW TypeError: require: module ID must be a string","THROW Error: Cannot find module ''",true]
[require.isBuiltin('fs'),require.isBuiltin('node:fs'),require.isBuiltin('zz'),require.isBuiltin(),require.isBuiltin('form-data'),require.isBuiltin('bun:ffi'),require.resolve('fs'),require.resolve('node:fs'),X(function(){return require.resolve('zzz')}),X(function(){return require.resolve()}),require.resolve.paths('fs'),Array.isArray(require.resolve.paths('zz')),X(function(){return require.resolve.paths(5)})]
=> [true,true,false,false,false,true,"fs","node:fs","THROW Error: Cannot find module 'zzz'","THROW TypeError: require.resolve: module ID must be a string",null,true,"THROW TypeError: require.resolve.paths: module ID must be a string"]
[require.register('cb_r1',{v:1}),require('cb_r1').v,require._isPreloaded('cb_r1'),require._isPreloaded('cb_none'),require.preload('cb_p1','module.exports={q:__filename,w:typeof exports,z:this===module.exports}'),require._isPreloaded('cb_p1'),require('cb_p1'),require._load('cb_p1').q,require('cb_p1')===require('cb_p1'),X(function(){return require.register()}),X(function(){return require.preload('x')}),X(function(){return require._load('cb_zz')}),X(function(){return require.register('cb_r2')}),X(function(){return require('cb_r2')})]
=> ["undef",1,false,false,true,true,{"q":"cb_p1","w":"object","z":true},"cb_p1",true,"undef","THROW TypeError: require.preload: code must be a string","THROW Error: Cannot find module 'cb_zz'","undef","undef"]
(function(){var a=require.getBaseDir(),r=[typeof a];r.push(require.setBaseDir(D),require.getBaseDir());fs.writeFileSync(D+'/m1.js','exports.v=7;exports.f=__filename;exports.d=__dirname');fs.writeFileSync(D+'/m2.json','{"j":1}');r.push(X(function(){return require('./m1')}),X(function(){return require('./m2.json')}),X(function(){return require('./m2')}),X(function(){return require.resolve('./m1')}));r.push(require.setBaseDir(a),require.getBaseDir()===a,X(function(){return require.setBaseDir()}),X(function(){return require.setBaseDir(5)}));require.setBaseDir(a);return r})()
=> ["string","undef","<D>",{"v":7,"f":"<D>/m1.js","d":"<D>"},{"j":1},{"j":1},"<D>/m1.js","undef",true,"undef","undef"]
(function(){var r=[require._getEntryDir()];r.push(require._pushEntryDir('/q/w'),require._getEntryDir(),require._pushEntryDir('/e'),require._getEntryDir(),require._popEntryDir(),require._getEntryDir(),require._popEntryDir(),require._popEntryDir(),X(function(){return require._pushEntryDir()}),require._getEntryDir());require._popEntryDir();return r})()
=> ["undef",true,"/q/w",true,"/e","undef","/q/w","undef","undef",false,"undef"]
(function(){var m=require.main;var r=[require._setMain(),require._setMain('x',{id:'x'}),require.main&&require.main.id];return r})()
=> [true,false,"undef"]
~ 0 false | an internal of the original's loader; require.main stays the script here
~ 1 true | an internal of the original's loader; require.main stays the script here
~ 2 "x" | an internal of the original's loader; require.main stays the script here
(function(){var M=require('module'),q=M.createRequire(D+'/a.js');fs.writeFileSync(D+'/b1.js','module.exports="B"');return [typeof q,q('./b1'),q('fs')===fs,q.resolve('./b1'),M.isBuiltin('fs'),M.isBuiltin('node:os'),M.isBuiltin('zz'),M.wrap('1+1'),X(function(){return M.createRequire()}),X(function(){return M.createRequire('rel')}),X(function(){return M.createRequire(new URL('file://'+D+'/a.js'))('./b1')}),Array.isArray(M.builtinModules)]})()
=> ["function","B",true,"<D>/b1.js",true,true,false,"(function(exports, require, module, __filename, __dirname) { 1+1\n});","THROW TypeError: createRequire: filename must be a string","[fn localRequire]","THROW TypeError: createRequire: filename must be a string",true]
~ 9 "[fn ]" | a name without meaning
~ 10 "B" | a file URL object is accepted as in Node.js
(function(){var n=__node_internal;return [n.isThenable(Promise.resolve()),n.isThenable({then:1}),n.received([1]),n.received('a'.repeat(40)),n.received(Symbol('q')),n.received(-0),n.received(NaN),n.errInvalidArgType('a',['string','number'],null),n.errInvalidArgType('a.b','string',1),n.errMissingArgs('a','b','c'),n.errMissingArgs(),n.errOutOfRange('q','an integer',1.5),n.errOutOfRange('q',undefined,'z')]})()
=> [true,false,"an instance of Array","type string ('aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa')","type symbol (Symbol(q))","type number (0)","type number (NaN)","THROW TypeError: The \"a\" argument must be of type string,number. Received null [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"a.b\" argument must be of type string. Received type number (1) [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"a\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"undefined\" argument must be specified [ERR_MISSING_ARGS]","THROW RangeError: The value of \"q\" is out of range. It must be an integer. Received 1.5 [ERR_OUT_OF_RANGE]","THROW RangeError: The value of \"q\" is out of range. It must be undefined. Received 'z' [ERR_OUT_OF_RANGE]"]
(function(){var n=__node_internal,e=new Error('q'),r=X(function(){return n.defineErrorCode(e,'CODE_X')});return [r===e,e.code,Object.keys(e),X(function(){return n.defineErrorCode()}),X(function(){return n.defineErrorCode({},'A')})]})()
=> [true,"CODE_X",[],"undef",{}]
(function(){var u=require('internal/net_utils'),e=new Error('q');return [u.badPort(70000),u.badPort(),u.copyOwn({a:1}),u.copyOwn(),u.copyOwn(null),u.copyOwn('ab'),u.invalidArgType('n','string',5),u.invalidArgType('n','string',null),u.makeRangeError('C','m'),u.makeTypeError('C','m'),u.makeTypeError('m'),u.missingArgs('a'),u.missingArgs(),u.setErrorCode(e,'CC')===e,e.code]})()
=> ["THROW RangeError: Port should be >= 0 and < 65536. Received 70000 [ERR_SOCKET_BAD_PORT]","THROW RangeError: Port should be >= 0 and < 65536. Received undefined [ERR_SOCKET_BAD_PORT]",{"a":1},{},{},{"0":"a","1":"b"},"THROW TypeError: The \"n\" argument must be of type string. Received type number [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"n\" argument must be of type string. Received type null [ERR_INVALID_ARG_TYPE]","THROW RangeError: m [C]","THROW TypeError: m [C]","THROW TypeError:  [m]","THROW TypeError: a [ERR_MISSING_ARGS]","THROW TypeError: The \"options\" or \"port\" argument must be specified [ERR_MISSING_ARGS]",false,"CC"]
(function(){var u=require('internal/net_utils');return [u.normalizeFamily(4),u.normalizeFamily(6),u.normalizeFamily(0),u.normalizeFamily(undefined),X(function(){return u.normalizeFamily('4')}),X(function(){return u.normalizeFamily(5)}),X(function(){return u.normalizeFamily(null)}),u.normalizePort(80),X(function(){return u.normalizePort('a')}),X(function(){return u.normalizePort(-1)}),u.normalizePort(),u.typeName(1),u.typeName(null),u.typeName([]),u.typeName(5n),u.typeName(Symbol()),u.typeName(),u.validateFunction(isNaN,'q'),X(function(){return u.validateFunction(null,'q')}),X(function(){return u.validateFunction()})]})()
=> THROW TypeError: The "port" argument must be of type number. Received type undefined [ERR_INVALID_ARG_TYPE]
(function(){var u=require('internal/http_lookup');return [u.getHostname({hostname:'a'}),u.getHostname({host:'b:8'}),u.getHostname({}),X(function(){return u.getHostname()}),u.getHostname({host:'[::1]:80'}),u.replaceHostInOptions({host:'a:80'},'1.2.3.4'),u.replaceHostInOptions({},'1.2.3.4'),u.replaceHostInUrl('http://a/b','9.9.9.9'),u.replaceHostInUrl('http://a:8/b','::2'),X(function(){return u.replaceHostInUrl('nope','1.1.1.1')}),X(function(){return u.replaceHostInUrl()})]})()
=> ["a","b:8",null,null,"[::1]:80",{"host":"1.2.3.4:80"},{},"http://9.9.9.9/b","http://[::2]:8/b","nope","undef"]
(function(){var u=require('internal/lookup');return [u.isIP('1.2.3.4'),u.isIP('::1'),u.isIP('a'),u.isIP(),u.isIP('1.2.3'),typeof u.lookupSymbol]})()
=> [4,6,0,0,0,"symbol"]
CB(function(cb){require('internal/lookup').defaultLookup('127.0.0.1',{},cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){require('internal/lookup').defaultLookup('localhost',{family:4},cb)})
=> ["undef","127.0.0.1",4]
CB(function(cb){require('internal/lookup').defaultLookup('127.0.0.1',{all:true},cb)})
=> ["undef",[{"address":"127.0.0.1","family":4}]]
X(function(){return require('internal/lookup').defaultLookup('a')})
=> "THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]"
CB(function(cb){var r=require('internal/lookup').resolveHost('h.test',{family:4,lookup:function(h,o,c){c(null,'5.6.7.8',4)}},cb);if(r&&r.then)r.then(function(v){cb('promise',v)},function(e){cb('rej',e)})})
=> [null,"5.6.7.8",4]
CB(function(cb){var r=require('internal/lookup').resolveHost('1.1.1.1',{},cb);if(r&&r.then)r.then(function(v){cb('promise',v)},function(e){cb('rej',e)})})
=> [null,"1.1.1.1",4]
]=====])
section("formdata", [=====[var F=require('form-data');function NF(){var f=new F();f.setBoundary('BB');return f}]=====], [=====[
(function(){var f=NF();return [f.append('a','b'),f.append('n',5),f.append('u',Buffer.from('zz'),{filename:'q.txt',contentType:'x/y'}),f.getBuffer().toString(),f.getLengthSync(),f.hasKnownLength(),f.getHeaders(),f.getBoundary(),f.toString()]})()
=> ["undef","undef","undef","--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nb\r\n--BB\r\nContent-Disposition: form-data; name=\"n\"\r\n\r\n5\r\n--BB\r\nContent-Disposition: form-data; name=\"u\"; filename=\"q.txt\"\r\nContent-Type: x/y\r\n\r\nzz\r\n--BB--\r\n",205,true,{"content-type":"multipart/form-data; boundary=BB"},"BB","[object FormData]"]
CB(function(cb){var f=NF();f.append('a','b');f.getLength(cb)})
=> [null,61]
CB(function(cb){NF().getLength(cb)})
=> [null,0]
[NF().getLengthSync(),NF().getBuffer().toString(),NF().hasKnownLength(),NF()._lastBoundary(),new F()._generateBoundary(),/^-+[0-9a-f]+$/.test(new F().getBoundary()),NF().getHeaders({A:'1','Content-Type':'z'})]
=> [0,"--BB--\r\n",true,"--BB--\r\n","undef",true,{"content-type":"z","a":"1"}]
[NF()._multiPartHeader('a','b',{}),NF()._multiPartHeader('f',Buffer.from('q'),{filename:'a.png',knownLength:9}),NF()._multiPartHeader('f','q',{header:{'X-B':['1','2'],'Z':null}}),NF()._getContentDisposition('v',{filename:'q'}),NF()._getContentType('v',{contentType:'c'}),NF()._getContentType('v',{filename:'a.css'})]
=> ["--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n","--BB\r\nContent-Disposition: form-data; name=\"f\"; filename=\"a.png\"\r\nContent-Type: image/png\r\n\r\n","--BB\r\nContent-Disposition: form-data; name=\"f\"\r\nX-B: 1; 2\r\n\r\n","filename=\"q\"","c",null]
(function(){var f=NF();var r=[f._trackLength('a: b','cd',{}),f.getLengthSync()];r.push(f._trackLength('h',Buffer.from('xyz'),{knownLength:10}),f.getLengthSync());return r})()
=> ["undef",8,"undef",21]
CB(function(cb){NF()._lengthRetriever('abc',cb)})
=> ["Unknown stream"]
CB(function(cb){NF()._lengthRetriever(Buffer.from('ab'),cb)})
=> ["Unknown stream"]
(function(){fs.writeFileSync(D+'/lr.txt','12345');return CB(function(cb){NF()._lengthRetriever(fs.createReadStream(D+'/lr.txt'),cb)})})()
=> [null,5]
(function(){fs.writeFileSync(D+'/lr.txt','12345');return CB(function(cb){NF()._lengthRetriever(fs.createReadStream(D+'/lr.txt',{start:1,end:3}),cb)})})()
=> [null,5]
~ 1 3 | the length of the part that is read (start to end); the original gives the size of the whole file
(async function(){var f=NF(),l=[];f.append('a','b');f.append('c',Buffer.from('d'));f.on('data',function(c){l.push(Buffer.isBuffer(c)?'B'+c.toString():'S'+c)});f.on('end',function(){l.push('END')});await new Promise(function(ok){setTimeout(ok,60)});return l.join('')})()
=> ""
~ * "B--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nBbB\r\nB--BB\r\nContent-Disposition: form-data; name=\"c\"\r\nContent-Type: application/octet-stream\r\n\r\nBdB\r\nB--BB--\r\nEND" | the form is a readable stream, so data events flow as in the npm package; the original gives nothing
(async function(){var f=NF(),P=require('stream').PassThrough,p=new P(),s='';f.append('a','b');fs.writeFileSync(D+'/fd.txt','file!');f.append('q',fs.createReadStream(D+'/fd.txt'));p.on('data',function(c){s+=c});var r=f.pipe(p);await on(p,'end');return [r===p,s]})()
=> [true,"--BB\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\nb\r\n--BB\r\nContent-Disposition: form-data; name=\"q\"; filename=\"fd.txt\"\r\nContent-Type: text/plain\r\n\r\nfile!\r\n--BB--\r\n"]
(function(){fs.writeFileSync(D+'/fd.txt','file!');var f=NF();f.append('q',fs.createReadStream(D+'/fd.txt'));return [f.hasKnownLength(),X(function(){return f.getLengthSync()}),X(function(){return f.getBuffer().toString()})]})()
=> [false,"THROW Error: Cannot calculate proper length in synchronous way.","THROW Error: Cannot get buffer from FormData with stream values"]
(function(){fs.writeFileSync(D+'/fd.txt','file!');return CB(function(cb){var f=NF();f.append('q',fs.createReadStream(D+'/fd.txt'));f.getLength(cb)})})()
=> [null,110]
(function(){var f=NF();f.append('a','b');return [typeof f.pause(),typeof f.resume(),f.readable,typeof f.submit]})()
=> ["object","object",true,"function"]
(async function(){var f=NF();setTimeout(function(){f._error(new Error('ee'))},3);var r=await on(f,'error');return r})()
=> ["THROW Error: ee"]
(function(){var f=NF();f.append('a','b');return [X(function(){return typeof f._ensureStarted()}),X(function(){return typeof f._read()})]})()
=> ["undefined","undefined"]
[X(function(){return NF().append()}),X(function(){return NF().append('a')}),X(function(){return NF().append('a',[1])}),X(function(){return NF().append('a','b','f.txt')}),X(function(){return new F({maxDataSize:5}).maxDataSize}),X(function(){return NF().setBoundary()}),X(function(){return NF().submit()}),X(function(){return F().getBoundary().length})]
=> ["undef","undef","THROW Error: Arrays are not supported.","undef",5,"THROW TypeError: FormData boundary must be a string",{"path":"/","host":"localhost","method":"post","finished":false,"writableEnded":false,"writableFinished":false,"reusedSocket":false,"socket":{"remoteAddress":"localhost","remotePort":80,"localAddress":"0.0.0.0","localPort":0,"remoteFamily":"IPv4","encrypted":false},"on":"[fn ]","once":"[fn ]","setHeader":"[fn ]","getHeader":"[fn ]","removeHeader":"[fn ]","getRawHeaderNames":"[fn ]","setTimeout":"[fn ]","flushHeaders":"[fn ]","write":"[fn ]","end":"[fn ]","abort":"[fn ]","destroy":"[fn ]"},50]
~ 6 "[emitter]" | the request object of http, not comparable
(function(){var f=require('form-data')(),g=require('node:form-data')();f.append('x','1');g.append('x','1');return [f instanceof F,g instanceof F,f.getBuffer().length===g.getBuffer().length]})()
=> [true,true,true]
(async function(){var h=http.createServer(function(q,s){var b='';q.on('data',function(c){b+=c});q.on('end',function(){s.end(q.method+' '+q.url+' '+q.headers['content-type']+' '+b.length+' '+q.headers['content-length'])})});await new Promise(function(ok){h.listen(0,'127.0.0.1',ok)});var f=NF();f.append('a','b');var r=await CB(function(cb){f.submit({host:'127.0.0.1',port:h.address().port,path:'/up'},cb)}),t='';r[1].on('data',function(c){t+=c});await on(r[1],'end');h.close();return [r[0],r[1].statusCode,t]})()
=> [null,200,"POST /up multipart/form-data; boundary=BB 61 undefined"]
~ 2 "POST /up multipart/form-data; boundary=BB 61 61" | the content length is sent as the npm package does; the original leaves it out
(function(){var f=require('form-data')();return [f instanceof require('form-data'),typeof f.append]})()
=> [true,"function"]
]=====])
section("stream", [=====[var S=require('stream');function wait(n){return new Promise(function(ok){setTimeout(ok,n)})}]=====], [=====[
(async function(){var l=[],r=new S.Readable({read:function(){}});r.push('a');r.push('b');r.push(null);r.on('data',function(c){l.push(c)});r.on('end',function(){l.push('end')});r.on('close',function(){l.push('close')});await wait(20);return [l,r.readableEnded,r.destroyed,r.readable]})()
=> [["a","b","end"],"undef","undef",false]
~ 0 ["Buffer(1):61","Buffer(1):62","end","close"] | chunks are Buffers and close is emitted as in Node.js
~ 1 true | the original has no such property; ours has the one of Node.js or the web standard
~ 2 true | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var l=[],r=S.Readable.from(['x','y']);for await(var c of r)l.push(c);return l})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['x','y'])', 'S.Readable.from' is undefined)
~ * ["x","y"] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=new S.Readable({read:function(){this.push(this.n?null:'q');this.n=1},encoding:'utf8'});await on(r,'readable');return [r.read(),r.readableFlowing,r.readableLength]})()
=> ["q","undef","undef"]
~ 1 false | the original has no such property; ours has the one of Node.js or the web standard
~ 2 0 | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var l=[],w=new S.Writable({write:function(c,e,cb){l.push(c.toString(),e);cb()},final:function(cb){l.push('F');cb()}});var a=w.write('a'),b=w.write(Buffer.from('b'));w.end('c','utf8',function(){l.push('cb')});await on(w,'finish');await wait(5);return [a,b,l,w.writableEnded,w.writableFinished,w.writable]})()
=> [true,true,["a","buffer","b","utf8","c","buffer","F","cb"],"undef","undef",false]
~ 2 ["a","buffer","b","buffer","c","buffer","F","cb"] | the encoding of a Buffer chunk is 'buffer' as in Node.js
~ 3 true | the original has no such property; ours has the one of Node.js or the web standard
~ 4 true | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var l=[],w=new S.Writable({highWaterMark:3,write:function(c,e,cb){setTimeout(cb,2)}});w.on('drain',function(){l.push('drain')});l.push(w.write('ab'),w.write('cd'),w.writableLength,w.writableHighWaterMark);await wait(20);return l})()
=> [true,false,"undef","undef","drain"]
~ 2 4 | the original has no such property; ours has the one of Node.js or the web standard
~ 3 3 | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var l=[],t=new S.Transform({transform:function(c,e,cb){this.push(c.toString().toUpperCase());cb(null,'-')},flush:function(cb){this.push('Z');cb()}});t.on('data',function(c){l.push(c.toString())});t.write('a');t.end('b');await on(t,'end');return l})()
=> ["A","-","B","-","Z"]
(async function(){var p=new S.PassThrough(),l=[];p.on('data',function(c){l.push(c)});p.write('a');p.end();await on(p,'end');return l})()
=> ["Buffer(1):61"]
(async function(){var o=[],d=new S.Duplex({read:function(){this.push('r');this.push(null)},write:function(c,e,cb){o.push(c.toString());cb()}});d.on('data',function(c){o.push('d'+c)});d.end('w');await wait(15);return [o.sort(),d.allowHalfOpen]})()
=> [["dr","w"],true]
(async function(){var l=[],r=S.Readable.from(['a','b']),w=new S.Writable({objectMode:true,write:function(c,e,cb){l.push(c);cb()}});var x=await CB(function(cb){S.pipeline(r,w,cb)});return [x,l]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b'])', 'S.Readable.from' is undefined)
~ * [["undef","undef"],["a","b"]] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var l=[];var v=await S.promises.pipeline(S.Readable.from(['a','b']),new S.Transform({objectMode:true,transform:function(c,e,cb){cb(null,c+c)}}),new S.Writable({objectMode:true,write:function(c,e,cb){l.push(c);cb()}}));return [v,l]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b'])', 'S.Readable.from' is undefined)
~ * ["undef",["aa","bb"]] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
S.promises.pipeline(new S.Readable({read:function(){this.destroy(new Error('rr'))}}),new S.PassThrough())
=> REJECT THROW Error: rr
(async function(){var p=new S.PassThrough();setTimeout(function(){p.end();p.resume()},2);return [await S.promises.finished(p)]})()
=> ["undef"]
(async function(){var p=new S.PassThrough();setTimeout(function(){p.destroy(new Error('dd'))},2);return S.promises.finished(p)})()
=> REJECT THROW Error: dd
(async function(){var p=new S.PassThrough();setTimeout(function(){p.end();p.resume()},2);return CB(function(cb){var r=S.finished(p,cb);if(typeof r!=='function')cb('notfn')})})()
=> ["undef"]
~ * [] | the callback gets no argument on success as in Node.js; the original passes undefined
(async function(){var p=new S.PassThrough();setTimeout(function(){p.destroy()},2);return CB(function(cb){S.finished(p,cb)})})()
=> ["THROW Error: Premature close [ERR_STREAM_PREMATURE_CLOSE]"]
(async function(){var p=new S.PassThrough(),e;p.on('error',function(x){e=x});S.destroy(p,new Error('q'));await wait(5);return [e,p.destroyed,S.isDestroyed(p),S.isErrored(p)]})()
=> ["THROW Error: q","undef",true,true]
~ 1 true | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var a=new AbortController(),r=new S.Readable({read:function(){}}),e,x=S.addAbortSignal(a.signal,r);r.on('error',function(v){e=v});a.abort();await wait(5);return [x===r,e&&e.name,e&&e.code,r.destroyed]})()
=> [true,"AbortError",20,"undef"]
~ 2 "ABORT_ERR" | Node's text code instead of the DOM number
~ 3 true | the original has no such property; ours has the one of Node.js or the web standard
[X(function(){return S.addAbortSignal('x',new S.PassThrough())}),X(function(){return S.addAbortSignal(new AbortController().signal,{})}),X(function(){return S.finished({},isNaN)}),X(function(){return S.finished(new S.PassThrough())}),X(function(){return S.pipeline(isNaN)}),X(function(){return S.pipeline(new S.PassThrough(),isNaN)})]
=> ["[emitter]",{},"THROW TypeError: The \"stream\" argument must be of type Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"callback\" argument must be of type function. Received undefined [ERR_INVALID_ARG_TYPE]","THROW TypeError: The \"streams\" argument must be specified [ERR_MISSING_ARGS]","THROW TypeError: The \"streams\" argument must be specified [ERR_MISSING_ARGS]"]
~ 0 "THROW TypeError: The \"signal\" argument must be an instance of AbortSignal. Received type string ('x') [ERR_INVALID_ARG_TYPE]" | arguments are checked as in Node.js
~ 1 "THROW TypeError: The \"stream\" argument must be an instance of ReadableStream, WritableStream, or Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]" | arguments are checked as in Node.js
~ 2 "THROW TypeError: The \"stream\" argument must be an instance of ReadableStream, WritableStream, or Stream. Received an instance of Object [ERR_INVALID_ARG_TYPE]" | arguments are checked as in Node.js
(async function(){var r=new S.Readable({read:function(){}}),w=new S.Writable({write:function(c,e,cb){cb()}});var a=[S.isReadable(r),S.isWritable(w),S.isErrored(r),S.isDisturbed(r),S.isDestroyed(r)];r.push('a');r.read();w.end();await wait(4);return [a,S.isDisturbed(r),S.isWritable(w),S.isReadable(w),S.isErrored(),S.isDisturbed()]})()
=> [[true,true,false,false,false],true,false,true,false,false]
[S.getDefaultHighWaterMark(false),S.getDefaultHighWaterMark(true),S.getDefaultHighWaterMark(),S.setDefaultHighWaterMark(false,S.getDefaultHighWaterMark(false)),S.setDefaultHighWaterMark(true,S.getDefaultHighWaterMark(true)),S.getDefaultHighWaterMark(false)]
=> [16384,16,16384,"undef","undef",16384]
(async function(){var w=S.Readable.toWeb(S.Readable.from([Buffer.from('a')])),g=w.getReader(),a=await g.read(),b=await g.read();return [w instanceof ReadableStream,a.done,Buffer.from(a.value).toString(),b.done]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from([Buffer.from('a')])', 'S.Readable.from' is undefined)
~ * [true,false,"a",true] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=S.Readable.fromWeb(new ReadableStream({start:function(c){c.enqueue('u');c.enqueue('v');c.close()}})),l=[];r.on('data',function(c){l.push(String(c))});await on(r,'end');return [r instanceof S.Readable,l]})()
=> [true,["u","v"]]
(async function(){var l=[],w=S.Writable.toWeb(new S.Writable({write:function(c,e,cb){l.push(String(c));cb()}})),g=w.getWriter();await g.write('m');await g.close();return [w instanceof WritableStream,l]})()
=> [true,["m"]]
(async function(){var s=new S(),t=new S.Stream(),l=[];t.on('data',isNaN);s.on('x',function(v){l.push(v)});s.emit('x',3);return [S===S.Stream,l,s instanceof EventEmitter,typeof s.pipe]})()
=> REJECT THROW TypeError: Object is not a constructor (evaluating 'new S()')
[X(function(){return typeof S.Readable()}),X(function(){return typeof S.Writable()}),X(function(){return S.Duplex() instanceof S.Readable}),X(function(){return new S.Duplex() instanceof S.Writable}),X(function(){return typeof S.Transform()}),X(function(){return typeof S.PassThrough()}),X(function(){return typeof S.Stream()}),Readable===S.Readable,Writable===S.Writable,Duplex===S.Duplex,Transform===S.Transform,PassThrough===S.PassThrough]
=> ["object","object",true,false,"object","object","undefined",true,true,true,true,true]
~ 3 true | a Duplex is an instance of Writable as in Node.js
(async function(){var r=new Readable({read:function(){}});var w=new Writable({write:function(c,e,cb){cb()}});var d=new Duplex({read:function(){},write:function(c,e,cb){cb()}});var t=new Transform({transform:function(c,e,cb){cb(null,c)}});var p=new PassThrough();return [r.readableHighWaterMark,w.writableHighWaterMark,d.readableHighWaterMark,t.writableHighWaterMark,p.readableObjectMode,new Readable({objectMode:true}).readableHighWaterMark]})()
=> ["undef","undef","undef","undef","undef","undef"]
~ 0 16384 | the original has no such property; ours has the one of Node.js or the web standard
~ 1 16384 | the original has no such property; ours has the one of Node.js or the web standard
~ 2 16384 | the original has no such property; ours has the one of Node.js or the web standard
~ 3 16384 | the original has no such property; ours has the one of Node.js or the web standard
~ 4 false | the original has no such property; ours has the one of Node.js or the web standard
~ 5 16 | the original has no such property; ours has the one of Node.js or the web standard
(async function(){var r=new S.Readable();var e;r.on('error',function(x){e=x});r.read();await wait(4);return e})()
=> "undef"
~ * "THROW Error: The _read() method is not implemented [ERR_METHOD_NOT_IMPLEMENTED]" | a stream without _read reports it as Node.js does; the original stays silent
(async function(){var w=new S.Writable();var e;w.on('error',function(x){e=x});w.write('a');await wait(4);return e})()
=> "THROW Error: _write() is not implemented"
~ * REJECT THROW Error: _write() is not implemented [ERR_METHOD_NOT_IMPLEMENTED] | thrown by write() as in Node.js; the original emits error
(async function(){var w=new S.Writable({write:function(c,e,cb){cb()}});var e;w.on('error',function(x){e=x});w.end();w.write('a');await wait(4);return e})()
=> "THROW Error: write after end [ERR_STREAM_WRITE_AFTER_END]"
(async function(){var w=new S.Writable({write:function(c,e,cb){cb()}});return [X(function(){return w.write(5)}),X(function(){return w.write(null)}),X(function(){return w.write()})]})()
=> ["THROW TypeError: Invalid non-string/buffer chunk","THROW TypeError: May not write null values to stream","THROW TypeError: undefined is not an object (evaluating 'chunk.length')"]
~ 0 "THROW TypeError: Invalid non-string/buffer chunk [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 1 "THROW TypeError: May not write null values to stream [ERR_STREAM_NULL_VALUES]" | same text, with Node's error code added
~ 2 "THROW TypeError: Invalid non-string/buffer chunk [ERR_INVALID_ARG_TYPE]" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var r=new S.Readable({read:function(){}}),e;r.on('error',function(x){e=x});r.push(null);var a=X(function(){return r.push('x')});r.read();await wait(4);return [a,e]})()
=> [false,"THROW Error: stream.push() after EOF"]
~ 1 "THROW Error: stream.push() after EOF [ERR_STREAM_PUSH_AFTER_EOF]" | same text, with Node's error code added
(async function(){var r=S.Readable.from(['a','b','c']),l=[];r.on('data',function(c){l.push(c);if(l.length===1){r.pause();setTimeout(function(){l.push('R');r.resume()},5)}});await on(r,'end');return [l,r.isPaused()]})()
=> REJECT THROW TypeError: S.Readable.from is not a function. (In 'S.Readable.from(['a','b','c'])', 'S.Readable.from' is undefined)
~ * [["a","R","b","c"],false] | the original stops at a member it lacks; ours answers as Node.js or the web standard does
(async function(){var a=new S.PassThrough(),b=new S.PassThrough(),l=[];b.on('data',function(c){l.push(String(c))});a.pipe(b);a.write('1');await wait(5);a.unpipe(b);a.write('2');await wait(5);return l})()
=> ["1","2"]
~ * ["1"] | unpipe stops the flow as in Node.js; the original keeps on writing
(function(){var D1=require('string_decoder').StringDecoder,d=new D1('utf8'),e=new D1('base64'),h=new D1('hex'),u=new D1('utf16le');return [d.write(Buffer.from([0xe1,0xba])),d.write(Buffer.from([0xa1])),d.end(),d.write(Buffer.from([0xe1])),d.end(),e.write(Buffer.from('ab')),e.write(Buffer.from('c')),e.end(),h.write(Buffer.from('z')),h.end(Buffer.from('y')),u.write(Buffer.from([97])),u.write(Buffer.from([0])),u.end(),d.encoding,X(function(){return new D1('nope')}),X(function(){return new D1().encoding}),X(function(){return d.write(5)}),X(function(){return d.write('str')}),X(function(){return typeof D1('utf8')})]})()
=> ["","ạ","","","�","","YWJj","","7a","79","","a","","utf8","THROW TypeError: Unknown encoding: nope","utf8","THROW TypeError: First argument must be a Buffer or Uint8Array","THROW TypeError: First argument must be a Buffer or Uint8Array","THROW TypeError: undefined is not an object (evaluating 'this.encoding=normalizeEncoding(encoding)')"]
~ 16 "THROW TypeError: First argument must be a Buffer or Uint8Array [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 17 "str" | text is given back as in Node.js
~ 18 "undefined" | the original stops at a member it lacks; ours answers as Node.js or the web standard does
]=====])
section("zlib", [=====[var Z=require("zlib"),IN="hello hello hello hello",BI=Buffer.from(IN);function col(s,d){return new Promise(function(ok,no){var l=[];s.on("data",function(c){l.push(Buffer.from(c))});s.on("end",function(){ok(Buffer.concat(l))});s.on("error",no);s.end(d)})}]=====], [=====[
(function(){var z=Z.deflateSync(IN),y=Z.deflateSync(BI);return [(function(b){return b})(z),z.equals(y),Z.inflateSync(z).toString(),Buffer.isBuffer(Z.inflateSync(z))]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1",true,"hello hello hello hello",true]
CB(function(cb){Z.deflate(IN,function(e,z){if(e)return cb(e);Z.inflate(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(16):789ccb48cdc9c957c8402701680308b1",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createDeflate(),IN),y=await col(Z.createInflate(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1","hello hello hello hello"]
(async function(){var z=await col(new Z.Deflate(),IN),y=await col(new Z.Inflate(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.Deflate()),new Z.Deflate() instanceof Z.Deflate,typeof new Z.Inflate().flush]})()
=> ["Buffer(16):789ccb48cdc9c957c8402701680308b1","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.deflateSync()}),X(function(){return Z.deflateSync(5)}),X(function(){return Z.deflateSync(null)}),X(function(){return (function(b){return b})(Z.deflateSync(new Uint8Array([1,2])))}),X(function(){return Z.inflateSync(Buffer.from('junk junk'))}),X(function(){return Z.inflateSync(Buffer.alloc(0))}),X(function(){return Z.deflate(IN)}),X(function(){return Z.inflateSync(Z.deflateSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(10):789c6364020000060004","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","THROW Error: inflate failed [Z_BUF_ERROR]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 6 "THROW TypeError: Callback required [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
CB(function(cb){Z.inflate(Buffer.from('junk junk'),cb)})
=> ["THROW Error: incorrect header check [Z_DATA_ERROR]"]
(function(){var z=Z.deflateRawSync(IN),y=Z.deflateRawSync(BI);return [(function(b){return b})(z),z.equals(y),Z.inflateRawSync(z).toString(),Buffer.isBuffer(Z.inflateRawSync(z))]})()
=> ["Buffer(10):cb48cdc9c957c8402701",true,"hello hello hello hello",true]
CB(function(cb){Z.deflateRaw(IN,function(e,z){if(e)return cb(e);Z.inflateRaw(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(10):cb48cdc9c957c8402701",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createDeflateRaw(),IN),y=await col(Z.createInflateRaw(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(10):cb48cdc9c957c8402701","hello hello hello hello"]
(async function(){var z=await col(new Z.DeflateRaw(),IN),y=await col(new Z.InflateRaw(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.DeflateRaw()),new Z.DeflateRaw() instanceof Z.DeflateRaw,typeof new Z.InflateRaw().flush]})()
=> ["Buffer(10):cb48cdc9c957c8402701","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.deflateRawSync()}),X(function(){return Z.deflateRawSync(5)}),X(function(){return Z.deflateRawSync(null)}),X(function(){return (function(b){return b})(Z.deflateRawSync(new Uint8Array([1,2])))}),X(function(){return Z.inflateRawSync(Buffer.from('junk junk'))}),X(function(){return Z.inflateRawSync(Buffer.alloc(0))}),X(function(){return Z.deflateRaw(IN)}),X(function(){return Z.inflateRawSync(Z.deflateRawSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(4):63640200","THROW Error: invalid distance too far back [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 6 "THROW TypeError: Callback required [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
CB(function(cb){Z.inflateRaw(Buffer.from('junk junk'),cb)})
=> ["THROW Error: invalid distance too far back [Z_DATA_ERROR]"]
(function(){var z=Z.gzipSync(IN),y=Z.gzipSync(BI);return [(function(b){return b.subarray(10)})(z),z.equals(y),Z.gunzipSync(z).toString(),Buffer.isBuffer(Z.gunzipSync(z))]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000",true,"hello hello hello hello",true]
CB(function(cb){Z.gzip(IN,function(e,z){if(e)return cb(e);Z.gunzip(z,function(e2,y){cb(e,(function(b){return b.subarray(10)})(z),e2,y)})})})
=> [null,"Buffer(18):cb48cdc9c957c8402701e3513d8d17000000",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createGzip(),IN),y=await col(Z.createGunzip(),z);return [(function(b){return b.subarray(10)})(z),y.toString()]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000","hello hello hello hello"]
(async function(){var z=await col(new Z.Gzip(),IN),y=await col(new Z.Gunzip(),z);return [(function(b){return b.subarray(10)})(z),y.toString(),Object.prototype.toString.call(new Z.Gzip()),new Z.Gzip() instanceof Z.Gzip,typeof new Z.Gunzip().flush]})()
=> ["Buffer(18):cb48cdc9c957c8402701e3513d8d17000000","hello hello hello hello","[object Object]",true,"function"]
[X(function(){return Z.gzipSync()}),X(function(){return Z.gzipSync(5)}),X(function(){return Z.gzipSync(null)}),X(function(){return (function(b){return b.subarray(10)})(Z.gzipSync(new Uint8Array([1,2])))}),X(function(){return Z.gunzipSync(Buffer.from('junk junk'))}),X(function(){return Z.gunzipSync(Buffer.alloc(0))}),X(function(){return Z.gzip(IN)}),X(function(){return Z.gunzipSync(Z.gzipSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(12):636402009242ccb602000000","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: inflate failed [Z_BUF_ERROR]","THROW TypeError: Callback required","THROW Error: inflate failed [Z_BUF_ERROR]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 6 "THROW TypeError: Callback required [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
CB(function(cb){Z.gunzip(Buffer.from('junk junk'),cb)})
=> ["THROW Error: incorrect header check [Z_DATA_ERROR]"]
(function(){var z=Z.brotliCompressSync(IN),y=Z.brotliCompressSync(BI);return [(function(b){return b})(z),z.equals(y),Z.brotliDecompressSync(z).toString(),Buffer.isBuffer(Z.brotliDecompressSync(z))]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038",true,"hello hello hello hello",true]
CB(function(cb){Z.brotliCompress(IN,function(e,z){if(e)return cb(e);Z.brotliDecompress(z,function(e2,y){cb(e,(function(b){return b})(z),e2,y)})})})
=> [null,"Buffer(20):1b1600f88d946ede445586966c206f214f1ce038",null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){var z=await col(Z.createBrotliCompress(),IN),y=await col(Z.createBrotliDecompress(),z);return [(function(b){return b})(z),y.toString()]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038","hello hello hello hello"]
(async function(){var z=await col(new Z.BrotliCompress(),IN),y=await col(new Z.BrotliDecompress(),z);return [(function(b){return b})(z),y.toString(),Object.prototype.toString.call(new Z.BrotliCompress()),new Z.BrotliCompress() instanceof Z.BrotliCompress,typeof new Z.BrotliDecompress().flush]})()
=> ["Buffer(20):1b1600f88d946ede445586966c206f214f1ce038","hello hello hello hello","[object Object]",true,"undefined"]
~ 4 "function" | the method of Node.js, missing in the original
[X(function(){return Z.brotliCompressSync()}),X(function(){return Z.brotliCompressSync(5)}),X(function(){return Z.brotliCompressSync(null)}),X(function(){return (function(b){return b})(Z.brotliCompressSync(new Uint8Array([1,2])))}),X(function(){return Z.brotliDecompressSync(Buffer.from('junk junk'))}),X(function(){return Z.brotliDecompressSync(Buffer.alloc(0))}),X(function(){return Z.brotliCompress(IN)}),X(function(){return Z.brotliDecompressSync(Z.brotliCompressSync(IN).subarray(0,12))})]
=> ["THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null","Buffer(6):8b0080010203","THROW Error: Brotli decompression failed: _ERROR_FORMAT_CL_SPACE [ERR_BROTLI_DECOMPRESSION_FAILED]","THROW Error: Brotli decompression incomplete [ERR_BROTLI_DECOMPRESSION_FAILED]","THROW Error: Callback required","THROW Error: Brotli decompression incomplete [ERR_BROTLI_DECOMPRESSION_FAILED]"]
~ 0 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 1 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 2 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received null [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
CB(function(cb){Z.brotliDecompress(Buffer.from('junk junk'),cb)})
=> ["THROW Error: Brotli decompression failed: _ERROR_FORMAT_CL_SPACE [ERR_BROTLI_DECOMPRESSION_FAILED]"]
[Z.unzipSync(Z.gzipSync(IN)).toString(),Z.unzipSync(Z.deflateSync(IN)).toString(),X(function(){return Z.unzipSync(Buffer.from('junk'))}),X(function(){return Z.unzipSync(Z.deflateRawSync(IN)).toString()})]
=> ["hello hello hello hello","hello hello hello hello","THROW Error: incorrect header check [Z_DATA_ERROR]","THROW Error: incorrect header check [Z_DATA_ERROR]"]
CB(function(cb){Z.unzip(Z.gzipSync(IN),cb)})
=> [null,"Buffer(23):68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f"]
(async function(){return [(await col(Z.createUnzip(),Z.gzipSync(IN))).toString(),(await col(new Z.Unzip(),Z.deflateSync(IN))).toString()]})()
=> ["hello hello hello hello","hello hello hello hello"]
[Z.crc32('abc'),Z.crc32(Buffer.from('abc')),Z.crc32('c',Z.crc32('ab')),Z.crc32(''),X(function(){return Z.crc32()}),X(function(){return Z.crc32(5)}),X(function(){return Z.crc32('a','b')})]
=> [891568578,891568578,891568578,0,"THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined","THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView.",3904355907]
~ 4 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. Received undefined [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
~ 5 "THROW TypeError: The \"buffer\" argument must be of type string or an instance of Buffer, ArrayBuffer, TypedArray, or DataView. [ERR_INVALID_ARG_TYPE]" | same text, with Node's error code added
[0,1,6,9,-1].map(function(l){return Z.deflateSync(IN,{level:l})})
=> ["Buffer(34):7801011700e8ff68656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f680308b1","Buffer(16):7801cb48cdc9c957c8402701680308b1","Buffer(16):789ccb48cdc9c957c8402701680308b1","Buffer(16):78dacb48cdc9c957c8402701680308b1","Buffer(16):789ccb48cdc9c957c8402701680308b1"]
[X(function(){return Z.deflateSync(IN,{level:12})}),X(function(){return Z.deflateSync(IN,{windowBits:99})}),X(function(){return Z.deflateSync(IN,{memLevel:0})}),X(function(){return Z.deflateSync(IN,{strategy:2})}),X(function(){return Z.deflateSync(IN,{dictionary:Buffer.from('hello')})}),X(function(){return Z.inflateSync(Z.deflateSync(IN,{dictionary:Buffer.from('hello')}),{dictionary:Buffer.from('hello')}).toString()}),X(function(){return Z.inflateSync(Z.deflateSync(IN,{dictionary:Buffer.from('hello')}))})]
=> ["THROW RangeError: The \"level\" option is out of range.","THROW RangeError: The \"windowBits\" option is out of range.","THROW RangeError: The \"memLevel\" option is out of range.","Buffer(31):7801cb48cdc9c957c848cdc9c957c848cdc9c957c848cdc9c90700680308b1","Buffer(17):78bb062c0215cb00110a182400680308b1","hello hello hello hello","THROW Error: Dictionary needed but not provided [Z_NEED_DICT]"]
~ 0 "THROW RangeError: The \"level\" option is out of range. [ERR_OUT_OF_RANGE]" | same text, with Node's error code added
~ 1 "THROW RangeError: The \"windowBits\" option is out of range. [ERR_OUT_OF_RANGE]" | same text, with Node's error code added
~ 2 "THROW RangeError: The \"memLevel\" option is out of range. [ERR_OUT_OF_RANGE]" | same text, with Node's error code added
[X(function(){return Z.createGzip('a')}),X(function(){return typeof Z.createDeflate({level:99})}),X(function(){return typeof Z.Gzip()}),X(function(){return Z.gzipSync(IN).subarray(0,10)}),X(function(){return Z.brotliCompressSync(IN,{params:{[Z.constants.BROTLI_PARAM_QUALITY]:1}})})]
=> ["[emitter]","object","object","Buffer(10):1f8b0800000000000013","Buffer(27):0b0b8068656c6c6f2068656c6c6f2068656c6c6f2068656c6c6f03"]
~ 0 "THROW TypeError: The \"options\" argument must be of type object. Received type string ('a') [ERR_INVALID_ARG_TYPE]" | options are checked when the stream is made, as in Node.js
~ 1 "THROW RangeError: The \"level\" option is out of range. [ERR_OUT_OF_RANGE]" | options are checked when the stream is made, as in Node.js
~ 3 "Buffer(10):1f8b0800000000000003" | the operating system byte of the header (3 = Unix as Node.js writes, 19 = Darwin); every reader ignores it
]=====])
print(('refjs: %d equal, %d different on purpose, %d not compared'):format(count.equal, count.purpose, count.open))
if #bad > 0 then error(#bad .. ' answers changed\n' .. table.concat(bad, '\n'), 0) end

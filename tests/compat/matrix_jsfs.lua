-- fs of the jscore runtime, callbacks and promises: each line with the answer of the original 1.3.8-20261225 (asked 2026-12-28 on the phone). "?": executed, the answer belongs to the system. Lines that begin with
-- /*own*/ are answers of XtouchPR: the original waits for ever, multiplies dates by 1000, knows no octal text as mode or does not look at the flags there. Also assert.rejects, AbortSignal.timeout, cancelled streams.
local ok, js = pcall(require, 'jscore') if not ok then sys.log('SKIPPED: ' .. tostring(js)) return end
local D = file.currentdir() .. '/cb_js_fs' os.execute("rm -rf '" .. D .. "'")
local c, bad, n = js.context(), {}, 0
assert(c:eval('var fs=require("fs"),P=fs.promises,D=' .. ('%q'):format(D) .. ';fs.mkdirSync(D,{recursive:true});function E(e){return e&&e.name?e.name+" "+e.code+" "+e.syscall+" "+String(e.message).split(D).join("D"):e===undefined?"undef":typeof e==="string"?e.split(D).join("D"):e}function T(n){return fs.readFileSync(D+"/"+n,"utf8")}'))
local function A(code)
  local v, e = c:eval("(function(){globalThis.__r=undefined;function done(v){if(globalThis.__r===undefined)globalThis.__r=v===undefined?'undefined':JSON.stringify(v)}try{(function(){" .. code .. "})()}catch(x){done('THROW '+x.name+' '+x.code+' '+String(x.message).split(D).join('D'))}})()")
  if not v then return 'ERR ' .. tostring(e) end
  for _ = 1, 1000 do local r = c:eval('__r') if r and not r:is_undefined() then return r:to_string() end sys.msleep(5) end return 'TIMEOUT'
end
for q, want in ([=[
fs.writeFile(D+'/a.txt','hé',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,T('a.txt')])}) ==> [[null,null],"hé"]
P.writeFile(D+'/a.txt','hé').then(function(v){done(['ok',v===undefined?'undef':v,T('a.txt')])},function(e){done(['no',E(e)])}) ==> ["ok","undef","hé"]
fs.appendFile(D+'/a.txt','+1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,T('a.txt')])}) ==> [[null,null],"hé+1"]
P.appendFile(D+'/a.txt','+1').then(function(v){done(['ok',v===undefined?'undef':v,T('a.txt')])},function(e){done(['no',E(e)])}) ==> ["ok","undef","hé+1+1"]
fs.writeFile(D+'/no/a.txt','x',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT open ENOENT: No such file or directory, open 'D/no/a.txt'",null]]
P.writeFile(D+'/no/a.txt','x').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT open ENOENT: No such file or directory, open 'D/no/a.txt'"]
fs.appendFile(D+'/no/a.txt','x',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT open ENOENT: No such file or directory, open 'D/no/a.txt'",null]]
P.appendFile(D+'/no/a.txt','x').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ?
fs.access(D+'/a.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.access(D+'/a.txt').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
fs.access(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT access ENOENT: No such file or directory, access 'D/none'",null]]
P.access(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT access ENOENT: No such file or directory, access 'D/none'"]
fs.access(D+'/a.txt',fs.constants.X_OK,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> ?
P.access(D+'/a.txt',fs.constants.X_OK).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ?
fs.chmod(D+'/a.txt',384,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,(fs.statSync(D+'/a.txt').mode&511)])}) ==> [[null,null],384]
P.chmod(D+'/a.txt',384).then(function(v){done(['ok',v===undefined?'undef':v,(fs.statSync(D+'/a.txt').mode&511)])},function(e){done(['no',E(e)])}) ==> ["ok","undef",384]
fs.chmod(D+'/none',384,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT chmod ENOENT: No such file or directory, chmod 'D/none'",null]]
P.chmod(D+'/none',384).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT chmod ENOENT: No such file or directory, chmod 'D/none'"]
/*own*/fs.chmod(D+'/a.txt','644',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,(fs.statSync(D+'/a.txt').mode&511)])}) ==> [[null,null],420]
/*own*/P.chmod(D+'/a.txt','644').then(function(v){done(['ok',v===undefined?'undef':v,(fs.statSync(D+'/a.txt').mode&511)])},function(e){done(['no',E(e)])}) ==> ["ok","undef",420]
var u=fs.statSync(D+'/a.txt');fs.chown(D+'/a.txt',u.uid,u.gid,function(e){done(E(e))}) ==> null
var u=fs.statSync(D+'/a.txt');P.chown(D+'/a.txt',u.uid,u.gid).then(function(v){done(v===undefined)},function(e){done(E(e))}) ==> true
var u=fs.statSync(D+'/a.txt');done(fs.chownSync(D+'/a.txt',u.uid,u.gid)===undefined) ==> true
fs.chown(D+'/none',0,0,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT chown ENOENT: No such file or directory, chown 'D/none'",null]]
P.chown(D+'/none',0,0).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT chown ENOENT: No such file or directory, chown 'D/none'"]
fs.chownSync(D+'/none',0,0) ==> "THROW Error ENOENT ENOENT: No such file or directory, chown 'D/none'"
fs.copyFile(D+'/a.txt',D+'/b.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,T('b.txt')])}) ==> [[null,null],"hé+1+1"]
P.copyFile(D+'/a.txt',D+'/b.txt').then(function(v){done(['ok',v===undefined?'undef':v,T('b.txt')])},function(e){done(['no',E(e)])}) ==> ["ok","undef","hé+1+1"]
/*own*/fs.copyFile(D+'/a.txt',D+'/b.txt',fs.constants.COPYFILE_EXCL,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EEXIST copyfile EEXIST: File exists, copyfile 'D/a.txt'",null]]
/*own*/P.copyFile(D+'/a.txt',D+'/b.txt',fs.constants.COPYFILE_EXCL).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error EEXIST copyfile EEXIST: File exists, copyfile 'D/a.txt'"]
fs.copyFile(D+'/none',D+'/c.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT copyfile ENOENT: No such file or directory, copyfile 'D/none'",null]]
P.copyFile(D+'/none',D+'/c.txt').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT copyfile ENOENT: No such file or directory, copyfile 'D/none'"]
fs.mkdir(D+'/d1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.mkdir(D+'/d2').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
fs.mkdir(D+'/d1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EEXIST mkdir EEXIST: File exists, mkdir 'D/d1'",null]]
P.mkdir(D+'/d1').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error EEXIST mkdir EEXIST: File exists, mkdir 'D/d1'"]
fs.mkdir(D+'/e1/f/g',{recursive:true},function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.existsSync(D+'/e1/f/g')])}) ==> [[null,null],true]
P.mkdir(D+'/e2/f/g',{recursive:true}).then(function(v){done(['ok',E(v),fs.existsSync(D+'/e2/f/g')])},function(e){done(['no',E(e)])}) ==> ["ok","D/e2",true]
fs.mkdtemp(D+'/t-',function(e,p){done([E(e),p.length-D.length,p.slice(0,D.length+3)===D+'/t-',fs.statSync(p).isDirectory()]);fs.rmdirSync(p)}) ==> [null,9,true,true]
P.mkdtemp(D+'/t-').then(function(p){done([p.length-D.length,fs.statSync(p).isDirectory()]);fs.rmdirSync(p)}) ==> [9,true]
fs.symlink('a.txt',D+'/s'+(globalThis.sn=(globalThis.sn||0)+1),function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.symlink('a.txt',D+'/s'+(globalThis.sn=(globalThis.sn||0)+1)).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
fs.symlink('a.txt',D+'/s1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EEXIST symlink EEXIST: File exists, symlink 'D/s1'",null]]
fs.readlink(D+'/s1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,"a.txt"]]
P.readlink(D+'/s1').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","a.txt"]
fs.readlink(D+'/a.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EINVAL readlink EINVAL: Invalid argument, readlink 'D/a.txt'",null]]
P.readlink(D+'/a.txt').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error EINVAL readlink EINVAL: Invalid argument, readlink 'D/a.txt'"]
fs.readlink(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT readlink ENOENT: No such file or directory, readlink 'D/none'",null]]
P.readlink(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT readlink ENOENT: No such file or directory, readlink 'D/none'"]
fs.link(D+'/a.txt',D+'/l1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/l1').nlink])}) ==> [[null,null],2]
P.link(D+'/a.txt',D+'/l2').then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/l2').nlink])},function(e){done(['no',E(e)])}) ==> ["ok","undef",3]
fs.link(D+'/none',D+'/l3',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT link ENOENT: No such file or directory, link 'D/none'",null]]
P.link(D+'/none',D+'/l3').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT link ENOENT: No such file or directory, link 'D/none'"]
fs.lstat(D+'/s1',function(e,s){done([E(e),s.isSymbolicLink(),s.isFile(),s.size])}) ==> [null,true,false,5]
P.lstat(D+'/s1').then(function(s){done([s.isSymbolicLink(),s.isFile(),s.size])}) ==> [true,false,5]
fs.lstat(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT lstat ENOENT: No such file or directory, lstat 'D/none'",null]]
P.lstat(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT lstat ENOENT: No such file or directory, lstat 'D/none'"]
fs.realpath(D+'/s1',function(e,p){done([E(e),p.slice(-6)])}) ==> [null,"/a.txt"]
P.realpath(D+'/s1').then(function(p){done(p.slice(-6))}) ==> "/a.txt"
fs.realpath(D+'/none',function(e,p){done([e.name,e.code,typeof p])}) ==> ["Error","ENOENT","object"]
fs.rename(D+'/b.txt',D+'/b2.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.existsSync(D+'/b2.txt')])}) ==> [[null,null],true]
P.rename(D+'/b.txt',D+'/b2.txt').then(function(v){done(['ok',v===undefined?'undef':v,fs.existsSync(D+'/b2.txt')])},function(e){done(['no',E(e)])}) ==> ?
fs.rename(D+'/none',D+'/q',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT rename ENOENT: No such file or directory, rename 'D/none'",null]]
P.rename(D+'/none',D+'/q').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT rename ENOENT: No such file or directory, rename 'D/none'"]
fs.truncate(D+'/b2.txt',2,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/b2.txt').size])}) ==> [[null,null],2]
P.truncate(D+'/b2.txt',2).then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/b2.txt').size])},function(e){done(['no',E(e)])}) ==> ["ok","undef",2]
fs.truncate(D+'/b2.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/b2.txt').size])}) ==> [[null,null],0]
P.truncate(D+'/b2.txt').then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/b2.txt').size])},function(e){done(['no',E(e)])}) ==> ["ok","undef",0]
fs.truncate(D+'/none',1,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT truncate ENOENT: No such file or directory, truncate 'D/none'",null]]
P.truncate(D+'/none',1).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT truncate ENOENT: No such file or directory, truncate 'D/none'"]
fs.truncate(D+'/b2.txt',5,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/b2.txt').size])}) ==> [[null,null],5]
P.truncate(D+'/b2.txt',5).then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/b2.txt').size])},function(e){done(['no',E(e)])}) ==> ["ok","undef",5]
fs.utimes(D+'/a.txt',1000,2000,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/a.txt').mtimeMs])}) ==> [[null,null],2000000]
P.utimes(D+'/a.txt',1000,2000).then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/a.txt').mtimeMs])},function(e){done(['no',E(e)])}) ==> ["ok","undef",2000000]
fs.utimes(D+'/none',1,2,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT utimes ENOENT: No such file or directory, utimes 'D/none'",null]]
P.utimes(D+'/none',1,2).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT utimes ENOENT: No such file or directory, utimes 'D/none'"]
/*own*/fs.utimes(D+'/a.txt',new Date(5000),new Date(6000),function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.statSync(D+'/a.txt').mtimeMs])}) ==> [[null,null],6000]
P.utimes(D+'/a.txt',new Date(5000),new Date(6000)).then(function(v){done(['ok',v===undefined?'undef':v,fs.statSync(D+'/a.txt').mtimeMs])},function(e){done(['no',E(e)])}) ==> ["ok","undef",6000]
fs.lutimes(D+'/s1',1000,3000,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.lstatSync(D+'/s1').mtimeMs])}) ==> [[null,null],3000000]
P.lutimes(D+'/s1',1000,3000).then(function(v){done(['ok',v===undefined?'undef':v,fs.lstatSync(D+'/s1').mtimeMs])},function(e){done(['no',E(e)])}) ==> ["ok","undef",3000000]
done([fs.lutimesSync(D+'/s1',1,4)===undefined,fs.lstatSync(D+'/s1').mtimeMs,fs.statSync(D+'/a.txt').mtimeMs]) ==> [true,4000,6000]
fs.lchmod(D+'/s1',384,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,(fs.lstatSync(D+'/s1').mode&511)])}) ==> ?
P.lchmod(D+'/s1',384).then(function(v){done(['ok',v===undefined?'undef':v,(fs.lstatSync(D+'/s1').mode&511)])},function(e){done(['no',E(e)])}) ==> ?
done([fs.lchmodSync(D+'/s1',420)===undefined,fs.lstatSync(D+'/s1').mode&511]) ==> ?
/*own*/var u=fs.lstatSync(D+'/s1');fs.lchown(D+'/s1',u.uid,u.gid,function(e){done(E(e))}) ==> null
/*own*/var u=fs.lstatSync(D+'/s1');P.lchown(D+'/s1',u.uid,u.gid).then(function(){done('ok')},function(e){done(E(e))}) ==> "ok"
/*own*/var u=fs.lstatSync(D+'/s1');done(fs.lchownSync(D+'/s1',u.uid,u.gid)===undefined) ==> true
fs.readdir(D,function(e,l){done([E(e),l.sort()])}) ==> [null,["a.txt","b2.txt","d1","d2","e1","e2","l1","l2","s1","s2"]]
P.readdir(D).then(function(l){done(l.sort())}) ==> ["a.txt","b2.txt","d1","d2","e1","e2","l1","l2","s1","s2"]
fs.readdir(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT scandir ENOENT: No such file or directory, scandir 'D/none'",null]]
P.readdir(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT scandir ENOENT: No such file or directory, scandir 'D/none'"]
fs.readdir(D+'/a.txt',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOTDIR scandir ENOTDIR: Not a directory, scandir 'D/a.txt'",null]]
P.readdir(D+'/a.txt').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOTDIR scandir ENOTDIR: Not a directory, scandir 'D/a.txt'"]
/*own*/fs.readdir(D,{withFileTypes:true},function(e,l){done(l.map(function(x){return x.name+(x.isDirectory()?'/':x.isSymbolicLink()?'@':'')}).sort())}) ==> ["a.txt","b2.txt","d1/","d2/","e1/","e2/","l1","l2","s1@","s2@"]
fs.opendir(D+'/e1',function(e,d){var n=[],x;while((x=d.readSync()))n.push(x.name);d.closeSync();done([E(e),n])}) ==> [null,["f"]]
fs.opendir(D+'/none',function(e,d){done([E(e),typeof d])}) ==> ["Error ENOENT opendir ENOENT: No such file or directory, opendir 'D/none'","object"]
var f=fs.openSync(D+'/a.txt','r+');fs.fstat(f,function(e,s){fs.ftruncate(f,3,function(e2){fs.fsync(f,function(e3){fs.fdatasync(f,function(e4){fs.closeSync(f);done([E(e),s.size,E(e2),E(e3),E(e4),fs.statSync(D+'/a.txt').size])})})})}) ==> [null,7,null,null,null,3]
fs.fstat(9999,function(e,s){done([E(e),typeof s])}) ==> ["Error EBADF fstat EBADF: Bad file descriptor, fstat","object"]
fs.fsync(9999,function(e){done(E(e))}) ==> "Error EBADF fsync EBADF: Bad file descriptor, fsync"
fs.fdatasync(9999,function(e){done(E(e))}) ==> "Error EBADF fdatasync EBADF: Bad file descriptor, fdatasync"
fs.ftruncate(9999,1,function(e){done(E(e))}) ==> "Error EBADF ftruncate EBADF: Bad file descriptor, ftruncate"
fs.cp(D+'/e1',D+'/e3',{recursive:true},function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.existsSync(D+'/e3/f/g')])}) ==> [[null,null],true]
fs.cp(D+'/e1',D+'/e4',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EISDIR cp EISDIR: Is a directory, cp 'D/e1'",null]]
fs.cp(D+'/none',D+'/e4',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT cp ENOENT: No such file or directory, cp 'D/none'",null]]
fs.unlink(D+'/l1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.unlink(D+'/l2').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
fs.unlink(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT unlink ENOENT: No such file or directory, unlink 'D/none'",null]]
P.unlink(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT unlink ENOENT: No such file or directory, unlink 'D/none'"]
fs.linkSync(D+'/a.txt',D+'/l1');fs.linkSync(D+'/a.txt',D+'/l2');done(1) ==> 1
/*own*/fs.rm(D+'/l1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.rm(D+'/l2').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
/*own*/fs.rm(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT rm ENOENT: No such file or directory, rm 'D/none'",null]]
P.rm(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT rm ENOENT: No such file or directory, rm 'D/none'"]
fs.linkSync(D+'/a.txt',D+'/l1');fs.linkSync(D+'/a.txt',D+'/l2');done(1) ==> 1
fs.unlink(D+'/d1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EISDIR unlink EISDIR: Is a directory, unlink 'D/d1'",null]]
P.unlink(D+'/d1').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error EISDIR unlink EISDIR: Is a directory, unlink 'D/d1'"]
/*own*/fs.rm(D+'/d1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error EISDIR rm EISDIR: Is a directory, rm 'D/d1'",null]]
P.rm(D+'/d1').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error EISDIR rm EISDIR: Is a directory, rm 'D/d1'"]
fs.rmdir(D+'/d1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.rmdir(D+'/d2').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
fs.rmdir(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOENT rmdir ENOENT: No such file or directory, rmdir 'D/none'",null]]
P.rmdir(D+'/none').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOENT rmdir ENOENT: No such file or directory, rmdir 'D/none'"]
fs.rmdir(D+'/e1',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [["Error ENOTEMPTY rmdir ENOTEMPTY: Directory not empty, rmdir 'D/e1'",null]]
P.rmdir(D+'/e1').then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["no","Error ENOTEMPTY rmdir ENOTEMPTY: Directory not empty, rmdir 'D/e1'"]
/*own*/fs.rm(D+'/e1',{recursive:true},function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a,fs.existsSync(D+'/e1')])}) ==> [[null,null],false]
P.rm(D+'/e2',{recursive:true,force:true}).then(function(v){done(['ok',v===undefined?'undef':v,fs.existsSync(D+'/e2')])},function(e){done(['no',E(e)])}) ==> ["ok","undef",false]
/*own*/fs.rm(D+'/none',{force:true},function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done([a])}) ==> [[null,null]]
P.rm(D+'/none',{force:true}).then(function(v){done(['ok',v===undefined?'undef':v])},function(e){done(['no',E(e)])}) ==> ["ok","undef"]
done([typeof fs.FSWatcher,typeof fs.FileHandle,typeof fs.ReadStream,typeof fs.WriteStream,fs.createReadStream(D+'/a.txt').on('error',function(){}) instanceof fs.ReadStream]) ==> ["function","function","function","function",true]
done(['access','appendFile','chmod','chown','copyFile','link','lstat','mkdir','mkdtemp','readdir','readlink','realpath','rename','symlink','truncate','utimes','writeFile','lchmod','lchown','lutimes','fstat','fsync','ftruncate','fdatasync','opendir','cp'].map(function(n){try{fs[n](D+'/none');return n+' ok'}catch(x){return n+' '+x.name+' '+x.code+' '+x.message}})) ==> ["access TypeError ERR_INVALID_ARG_TYPE fs.access: callback must be a function","appendFile TypeError ERR_INVALID_ARG_TYPE fs.appendFile: callback must be a function","chmod TypeError ERR_INVALID_ARG_TYPE fs.chmod: callback must be a function","chown TypeError ERR_INVALID_ARG_TYPE fs.chown: callback must be a function","copyFile TypeError ERR_INVALID_ARG_TYPE fs.copyFile: callback must be a function","link TypeError ERR_INVALID_ARG_TYPE fs.link: callback must be a function","lstat TypeError ERR_INVALID_ARG_TYPE fs.lstat: callback must be a function","mkdir TypeError ERR_INVALID_ARG_TYPE fs.mkdir: callback must be a function","mkdtemp TypeError ERR_INVALID_ARG_TYPE fs.mkdtemp: callback must be a function","readdir TypeError ERR_INVALID_ARG_TYPE fs.readdir: callback must be a function","readlink TypeError ERR_INVALID_ARG_TYPE fs.readlink: callback must be a function","realpath TypeError ERR_INVALID_ARG_TYPE fs.realpath: callback must be a function","rename TypeError ERR_INVALID_ARG_TYPE fs.rename: callback must be a function","symlink TypeError ERR_INVALID_ARG_TYPE fs.symlink: callback must be a function","truncate TypeError ERR_INVALID_ARG_TYPE fs.truncate: callback must be a function","utimes TypeError ERR_INVALID_ARG_TYPE fs.utimes: callback must be a function","writeFile TypeError ERR_INVALID_ARG_TYPE fs.writeFile: callback must be a function","lchmod TypeError ERR_INVALID_ARG_TYPE fs.lchmod: callback must be a function","lchown TypeError ERR_INVALID_ARG_TYPE fs.lchown: callback must be a function","lutimes TypeError ERR_INVALID_ARG_TYPE fs.lutimes: callback must be a function","fstat TypeError ERR_INVALID_ARG_TYPE fs.fstat: callback must be a function","fsync TypeError ERR_INVALID_ARG_TYPE fs.fsync: callback must be a function","ftruncate TypeError ERR_INVALID_ARG_TYPE fs.ftruncate: callback must be a function","fdatasync TypeError ERR_INVALID_ARG_TYPE fs.fdatasync: callback must be a function","opendir TypeError ERR_INVALID_ARG_TYPE fs.opendir: callback must be a function","cp TypeError ERR_INVALID_ARG_TYPE fs.cp: callback must be a function"]
done([fs.access.length,fs.writeFile.length,fs.mkdir.length,fs.lstat.length,fs.cp.length]) ==> [0,0,0,0,0]
fs.access(5,function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.access: path must be a string"
P.access(5).then(function(){done('ok')},function(e){done(E(e))}) ==> "TypeError ERR_INVALID_ARG_TYPE undefined fs.promises.access: path must be a string"
fs.mkdir(undefined,function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.mkdir: path must be a string"
P.readdir().then(function(){done('ok')},function(e){done(E(e))}) ==> "TypeError ERR_INVALID_ARG_TYPE undefined fs.promises.readdir: path must be a string"
var A=require('assert');A.rejects(Promise.reject(new TypeError('m'))).then(function(v){done(v===undefined)},function(e){done(E(e))}) ==> true
var A=require('assert');A.rejects(Promise.resolve(1)).then(function(){done('ok')},function(e){done([e.name,e.code,e.message])}) ==> ["AssertionError","ERR_ASSERTION","Missing expected rejection"]
var A=require('assert');A.rejects(async function(){throw new TypeError('abc')},/abc/).then(function(){done('ok')},function(e){done([e.name,e.code,e.message])}) ==> "ok"
var A=require('assert');A.rejects(async function(){throw new TypeError('abc')},{message:'zz'}).then(function(){done('ok')},function(e){done([e.name,e.code])}) ==> ["AssertionError","ERR_ASSERTION"]
var A=require('assert');A.rejects(5).then(function(){done('ok')},function(e){done([e.name,e.code,e.message])}) ==> ["TypeError","ERR_INVALID_ARG_TYPE","The \"asyncFn\" argument must be of type function or Promise. Received type number (5)"]
var A=require('assert');A.doesNotReject(Promise.resolve(1)).then(function(v){done(v===undefined)},function(e){done(E(e))}) ==> true
var A=require('assert');A.doesNotReject(Promise.reject(new Error('q'))).then(function(){done('ok')},function(e){done([e.name,e.code,e.message])}) ==> ["AssertionError","ERR_ASSERTION","Got unwanted rejection"]
var s=AbortSignal.timeout(30);s.addEventListener('abort',function(){done([s.aborted,s.reason.name,s.reason.code,s.reason.message])}) ==> [true,"TimeoutError",23,"The operation was aborted due to timeout"]
var r=new ReadableStream({start(c){c.enqueue(1)},cancel(w){globalThis.w=w}});r.cancel('why').then(function(v){done([v===undefined,globalThis.w])},function(e){done(E(e))}) ==> [true,"why"]
var r=new ReadableStream({cancel(w){globalThis.w=w}}),d=r.getReader();d.cancel('y').then(function(v){done([v===undefined,globalThis.w,r.locked])},function(e){done(E(e))}) ==> [true,"y",true]
var r=new ReadableStream({start(c){c.enqueue('a');c.close()}}),d=r.getReader();d.read().then(function(x){return d.read().then(function(y){done([x,y])})}) ==> [{"value":"a","done":false},{"done":true}]
require('timers/promises').scheduler.yield().then(function(v){done(v===undefined)}) ==> true
new Blob(['a\u1ea1']).bytes().then(function(b){done([b instanceof Uint8Array,b.length])}) ==> [true,4]
fs.rmSync(D,{recursive:true});fs.mkdirSync(D);globalThis.sn=0;done(1) ==> 1
fs.exists(D);done(1) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.exists: callback must be a function"
fs.read(1);done(1) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.read: callback must be a function"
fs.write(1,'a');done(1) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.write: callback must be a function"
fs.read(9999,Buffer.alloc(3),0,3,0,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error EBADF read EBADF: Bad file descriptor, read",0,{"type":"Buffer","data":[0,0,0]}]
/*own*/fs.write(9999,Buffer.alloc(3),function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error EBADF write EBADF: Bad file descriptor, write",0,{"type":"Buffer","data":[0,0,0]}]
fs.readFile(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error ENOENT open ENOENT: No such file or directory, open 'D/none'",null]
fs.stat(D+'/none',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error ENOENT stat ENOENT: No such file or directory, stat 'D/none'",null]
fs.open(D+'/none','r',function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error ENOENT open ENOENT: No such file or directory, open 'D/none'",null]
fs.close(9999,function(){var a=[].slice.call(arguments);a[0]=E(a[0]);done(a)}) ==> ["Error EBADF close EBADF: Bad file descriptor, close",null]
fs.stat(D,function(e,s){done([E(e),s.isDirectory()])}) ==> [null,true]
/*own*/fs.open(D+'/w','w',function(e,f){fs.write(f,'abc',function(e,n,b){fs.close(f,function(e2){done([E(e),n,b,E(e2),T('w')])})})}) ==> [null,3,"abc",null,"abc"]
/*own*/fs.readFile(D+'/w','utf8',function(e,t){done([E(e),t])}) ==> [null,"abc"]
fs.mkdirSync(D+'/m/n',{recursive:true});done(fs.mkdirSync(D+'/m/o/p',{recursive:true})===undefined) ==> true
done(typeof fs.mkdirSync(D+'/m/q/p',{recursive:true})) ==> "undefined"
fs.mkdir(D+'/m/r/p',{recursive:true},function(e,p){done([E(e),typeof p])}) ==> [null,"undefined"]
P.mkdir(D+'/m/r/p',{recursive:true}).then(function(p){done(typeof p)}) ==> "undefined"
fs.utimesSync(D+'/none',1,2) ==> "THROW Error ENOENT ENOENT: No such file or directory, utimes 'D/none'"
fs.writeFile(D+'/w',{a:1},function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.writeFile: data must be a string or an ArrayBuffer"
P.writeFile(D+'/w',{a:1}).then(function(){done('ok')},function(e){done(E(e))}) ==> "TypeError ERR_INVALID_ARG_TYPE undefined fs.promises.writeFile: data must be a string or an ArrayBuffer"
fs.rename(D+'/w',5,function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.rename: path must be a string"
/*own*/fs.symlink(D+'/w',5,function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.symlink: path must be a string"
/*own*/fs.truncate(D+'/w','x',function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.truncate: len must be a number"
fs.utimes(D+'/w','x',1,function(e){done(E(e))}) ==> null
fs.chown(D+'/w','x',1,function(e){done(E(e))}) ==> "THROW TypeError ERR_INVALID_ARG_TYPE fs.chown: uid and gid must be numbers"
/*own*/P.open(D+'/w').then(function(f){return f.readFile('utf8').then(function(t){return f.close().then(function(){done([t,typeof f.fd])})})},function(e){done(E(e))}) ==> ["abc","number"]
/*own*/var g=require('dgram').createSocket('udp4');g.bind(0,'127.0.0.1',function(){var R=new (require('dns').Resolver)({timeout:3000,tries:1});R.setServers(['127.0.0.1:'+g.address().port]);R.resolveMx('a.test',function(e,v){g.close();done([e.code,e.syscall,v===undefined])});g.on('message',function(){R.cancel()})}) ==> ["ECANCELLED","queryMx",true]
/*own*/var g=require('dgram').createSocket('udp4');g.on('message',function(m,r){var h=Buffer.concat([m.subarray(0,2),Buffer.from([129,128,0,1,0,2,0,0,0,0]),m.subarray(12),Buffer.from([192,12,0,1,0,1,0,0,0,7,0,4,1,2,3,4]),Buffer.from([192,12,0,16,0,1,0,0,0,7,0,3,2,104,105])]);g.send(h,r.port,r.address)});g.bind(0,'127.0.0.1',function(){var R=new (require('dns').promises.Resolver)();R.setServers(['127.0.0.1:'+g.address().port]);R.resolveAny('a.test').then(function(v){g.close();done(v)},function(e){g.close();done(E(e))})}) ==> [{"address":"1.2.3.4","ttl":7,"type":"A"},{"entries":["hi"],"type":"TXT"}]
]=]):gmatch('([^\n]*) ==> ([^\n]*)') do
  local got = A(q):gsub('\n', '\\n') n = n + 1
  if want ~= '?' and got ~= want then bad[#bad + 1] = q .. '\n   got  ' .. got:sub(1, 500) .. '\n   want ' .. want:sub(1, 500) end
end
os.execute("rm -rf '" .. D .. "'")
if #bad > 0 then error(#bad .. ' of ' .. n .. ' answers differ:\n' .. table.concat(bad, '\n'), 0) end

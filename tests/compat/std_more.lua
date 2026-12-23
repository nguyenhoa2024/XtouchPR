-- Programs of Lua/compat/std_more.lua whose results tests/shell_compare.py cannot compare with this PC: fixed answers, what they leave behind, Stop and time limits.
os.setenv('MOC_NO_SHELL','1') os.setenv('MOC_STUB_RANDOM','1')
local home=file.currentdir()
local root=home..'/more'
file.mkdir_p(root) assert(lfs.chdir(root))
local function check(cmd,want,status,errs)
  local _,_,rc,s,e=os.run(cmd)
  assert(rc==(status or 0) and s==want and (not errs or e==errs),('%s: got %s %q %q'):format(cmd,rc,s,e))
end
-- openssl: known answers, formats of the original's version 3
check('printf abc | openssl md5','MD5(stdin)= 900150983cd24fb0d6963f7d28e17f72\n')
check('printf abc | openssl sha256 | cut -c1-16','SHA2-256(stdin)=\n') check('printf abc > sum; openssl sha512 -hmac k sum | cut -c1-19','HMAC-SHA2-512(sum)=\n')
check('printf abc | openssl dgst -sha256','SHA2-256(stdin)= ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad\n')
check('printf abc | openssl dgst -sha1 -hmac key','SHA1(stdin)= 4fd0b215276ef12f2b3e4c8ecac2811498b656fc\n')
check('printf abc | openssl sha1 -r','a9993e364706816aba3e25717850c26c9cd0d89d *stdin\n')
check('printf abc | openssl enc -aes-128-cbc -K 00112233445566778899aabbccddeeff -iv 00112233445566778899aabbccddeeff -a','76PXGBZTYOna3IXc38D0aQ==\n')
check('printf hello | openssl enc -aes-256-cbc -k secret -S 0011223344556677 -a','CYL1h9w2a5Vc33mwCJhsZg==\n',0,'*** WARNING : deprecated key derivation used.\nUsing -iter or -pbkdf2 would be better.\n')
for _,alg in ipairs{'aes-128-cbc','aes-192-ecb','aes-256-ctr','aes-256-cfb','aes-128-ofb'} do
  local enc='openssl enc -'..alg..' -pbkdf2 -iter 3 -pass pass:test'
  check('seq 900 | '..enc..' -a | '..enc..' -a -d | md5sum | cut -c1-32',utils.md5(select(4,os.run('seq 900')))..'\n')
  check('printf "" | '..enc..' | '..enc..' -d','')
end
local _,_,rc,_,e=os.run('printf hello | openssl enc -aes-256-cbc -k a | openssl enc -d -aes-256-cbc -k b') assert(rc==1 and e:find('bad decrypt',1,true) or rc==0)      -- a wrong key passes once in 256 times
check('openssl version | cut -d" " -f1','OpenSSL\n')
check('openssl rand -hex 16 | wc -c; openssl rand -base64 30 | wc -c','33\n41\n')
-- umask counts for one command line and one subshell
check('umask 077; touch m1; (umask 0; touch m2); touch m3; stat -c %a m1 m2 m3','600\n666\n600\n')
local before=select(4,os.run('umask'))
check('umask 0123','') assert(select(4,os.run('umask'))==before)
check('umask 027; sh -c "umask 0"; umask','0027\n')
-- shuf and tempfile leave the script's random numbers alone
math.randomseed(7) local a=math.random(1<<40) math.randomseed(7) os.run('seq 50 | shuf; tempfile -d .; jot -r 5') assert(math.random(1<<40)==a)
check('seq 200 | shuf -n 50 | sort -u | wc -l','50\n')
assert(select(4,os.run('seq 200 | shuf'))~=select(4,os.run('seq 200 | shuf')))
-- jot of BSD
for args,want in pairs{['3']='1 2 3',['3 5']='5 6 7',['3 1 10']='1 6 10',['- 1 10 3']='1 4 7 10',['3 0 1']='0 0 1',['3 0 1.0']='0.0 0.5 1.0',['3 10 1']='10 6 1',['-w x%02d 2']='x01 x02',['-w ab 2']='ab1 ab2',['-b y 2']='y y',
  ['-c 3 a']='a b c',['-p2 2']='1.00 2.00',['- - 5 1 | tail -1']='5'} do check('jot '..args,want:gsub(' ','\n')..'\n') end
check('jot -s, -n 3','1,2,3') check('jot - 10 1 2','',1,'jot: impossible stepsize\n') check('jot -r 60 4 6 | sort -u | tr "\\n" " "','4 5 6 ')
-- .Z: bytes of compress, through both directions, with full tables
check('printf abcabcabcabc | compress | xxd -p','1f9d9061c48c0938502041\n')
check('seq 40000 > z; compress z; ls z z.Z; uncompress z; tail -1 z; zcat z.Z','z.Z\n40000\n',1)
check('dd if=/dev/urandom of=r bs=1000 count=300 status=none; compress -c r > r.Z; znew -f r.Z; zcmp r.gz r && echo same','same\n')
check('printf "ab" > g; compress -v g; echo $?; ls g','2\ng\n',0,'g: file would grow; left unmodified\n')
-- xz: a damaged file, several streams, .lzma
check('seq 3000 > x; xz -k x; cat x.xz x.xz | xzcat | wc -l; lzma -c x | unlzma | md5sum | cut -c1-32','6000\n'..utils.md5(select(4,os.run('seq 3000')))..'\n')
check('head -c 200 x.xz > y.xz; xz -t y.xz; echo $?','1\n',0,'xz: y.xz: Unexpected end of input\n')
-- zipinfo
file.zip('p.zip',{{'x','d/x'}})
check('zipinfo -1 p.zip','d/x\n') check('zipinfo -t p.zip | cut -d" " -f1-5','1 file, 13893 bytes uncompressed,\n') check('zipinfo p.zip | wc -l','4\n') check('funzip < p.zip | md5sum | cut -c1-32',utils.md5(file.reads('x'))..'\n')
-- attributes
check('xattr -w user.test "a b" x && xattr x && xattr -p user.test x && xattr -l x && xattr -px user.test x && xattr -c x && xattr x','user.test\na b\nuser.test: a b\n61 20 62\n')
check('xattr -p user.none x','',1,'xattr: x: No such xattr: user.none\n') check('xattr nofile','',1,'xattr: No such file: nofile\n')
check('xattr -w -x user.bin 0001ff x; xattr -l x','user.bin:\n00000000  00 01 FF                                         |...|\n00000003\n')
if sys.utsname().sysname~='Darwin' then check('chflags uchg x','',1,'chflags: x: Operation not supported\n') end
check('chflags wrong x','',1,'chflags: invalid flag: wrong\n')
-- locate
check('mkdir -p t/a; touch t/a/file1.txt t/b.TXT; updatedb --localpaths=$(pwd)/t -o db; locate -d db file; locate -d db -i -c txt; locate -d db -b -r "^b"',root..'/t/a/file1.txt\n2\n'..root..'/t/b.TXT\n')
check('locate -d db nothing','',1) check('locate -d nodb x','',1,'locate: nodb: No such file or directory\n')
-- the device
check('machine | tr -d "\\n"',(select(4,os.run('arch')):gsub('\n',''))) check('pagesize',(select(4,os.run('getconf PAGESIZE'))))
assert(select(4,os.run('memory_pressure -Q')):match('^The system has %d+ %(%d+ pages with a page size of %d+%)%.\nSystem%-wide memory free percentage: %d+%%\n$'))
assert(select(4,os.run('hostinfo')):match('Primary memory available: [%d.]+ gigabytes\nDefault processor set: '))
local read=plist.read plist.read=function(p) assert(p=='/System/Library/CoreServices/SystemVersion.plist') return {ProductName='iPhone OS',ProductVersion='15.8.8',ProductBuildVersion='19H422'} end
check('sw_vers','ProductName:    iPhone OS\nProductVersion: 15.8.8\nBuildVersion:   19H422\n') check('sw_vers -productVersion; sw_vers --buildVersion; sw_vers -productName','15.8.8\n19H422\niPhone OS\n') plist.read=read
check('wait4path','',1,'usage: wait4path <object on mount point>\n') check('touch w4; wait4path w4; echo $?','0\n')
check('renice -n 5 $$; renice 5 999999999','',1,'renice: 999999999: getpriority: No such process\n')
check('stty size; stty -echo; stty sane; echo $?','24 80\n0\n') check('COLUMNS=100 LINES=30 tput -T xterm cols; COLUMNS=100 stty size','100\n24 100\n')
check('TERM= tput cols','',2,'tput: No value for $TERM and no -T specified\n') check('TERM= clear','',1,'TERM environment variable not set.\n')
check('taskpolicy -b echo hi','hi\n') check('chroot / ls','',125,"chroot: cannot change root directory to '/': Operation not permitted\n")
-- a script's own variables may have the names of libraries
do
  local f,s,a,l=file,sys,app,lfs
  file,sys,app,lfs=io.open('x'),1,'app',nil
  local _,_,rc,o=os.run('cat w4 > w5; ls w5; printf abc | sha1sum | cut -c1-8; expr 1 + 2; nproc > /dev/null; seq 3 | sed -n 2p | awk "{print}"')
  file:close() file,sys,app,lfs=f,s,a,l
  assert(rc==0 and o=='w5\na9993e36\n3\n2\n',o)
end
-- the end of the reader ends the writer; limits and Stop reach every loop
check('yes a b | expand | head -1; yes | dd bs=1 count=4 status=none; yes | base32 | head -1 | cut -c1-8; dd if=/dev/zero bs=1M status=none | head -c 2 | xxd -p','a b\ny\ny\nPEFHSCTZ\n0000\n')
for _,cmd in ipairs{'wait4path /nofile','dd if=/dev/zero of=/dev/null','jot 0 > /dev/null','yes | sha256sum','yes | fmt | wc','factor 9223372036854775783 9223371994482243049 9223371994482243049 9223371994482243049 9223371994482243049','dd if=/dev/zero status=none | openssl enc -aes-128-cbc -k x -pbkdf2 > /dev/null'} do
  local t=sys.mtime() local _,_,rc=os.run("timeout 0.2 sh -c '"..cmd.."'") assert(rc==124 and sys.mtime()-t<4000,cmd..' '..rc)
end
assert(lfs.chdir(home))

-- ps, uptime, sysctl, uname: the forms of Darwin, lines as the original printed them (times and sizes are 0 on a PC)
do
  local old, today = app.all_procs, os.time { year = 2026, month = 12, day = 12, hour = 23, min = 19, sec = 20 }
  app.all_procs = function() return { { pid = 0, name = 'kernel_task', uid = 0, ppid = 0, pgid = 0 }, { pid = 1, ppid = 0, pgid = 1, uid = 0, ruid = 0, name = 'launchd', path = '/sbin/launchd', cmd = '/sbin/launchd', p_stat = 2.0, p_starttime = today * 1000000 },
    { pid = 738, ppid = 1, pgid = 1, uid = 0, name = 'jailbreakd', cmd = 'jailbreakd', p_stat = 2.0, p_starttime = today * 1000000 }, { pid = 18954, ppid = 1, pgid = 18954, uid = 501, name = 'SpringBoard', path = '/a/SpringBoard', cmd = '/a/SpringBoard -x', p_stat = 2.0, p_starttime = today * 1000000 } } end
  check('ps', '  PID TTY           TIME CMD\n')
  check('ps -A | head -3', '  PID TTY           TIME CMD\n    1 ??         0:00.00 /sbin/launchd\n  738 ??         0:00.00 jailbreakd\n')
  check('ps ax | head -3', '  PID   TT  STAT      TIME COMMAND\n    1   ??  Ss     0:00.00 /sbin/launchd\n  738   ??  S      0:00.00 jailbreakd\n')
  check("ps aux | grep '[S]pring' | awk '{print $1, $2, $11, $12}'", 'mobile 18954 /a/SpringBoard -x\n')
  check('ps aux | head -1', 'USER     PID  %CPU %MEM      VSZ    RSS   TT  STAT STARTED      TIME COMMAND\n')
  check('ps -ef | grep Spring', '  501 18954     1   0 12Dec26 ??         0:00.00 /a/SpringBoard -x\n')
  check('ps -o pid,ppid,user,comm -p 1', '  PID  PPID USER COMM\n    1     0 root /sbin/launchd\n') check('ps -p 1 -o comm=', '/sbin/launchd\n') check('ps -axo pid=,comm= | tail -1', '18954 /a/SpringBoard\n')
  check('ps -p 738 > /dev/null && echo runs; ps -p 5 > /dev/null || echo gone', 'runs\ngone\n') check('ps -u 501', '  UID   PID TTY           TIME CMD\n  501 18954 ??         0:00.00 /a/SpringBoard -x\n') check('ps -y 2> /dev/null; echo $?', '1\n')
  app.all_procs = old
  check('uname -a | wc -w | tr -d " "', tostring(select(2, (sys.utsname().version):gsub('%S+', '')) + 6) .. '\n') check('sysctl no.such 2>&1; echo $?', "sysctl: unknown oid 'no.such'\n1\n") check("uptime | sed 's/[0-9]\\{1,\\}/N/g' | grep -c 'load average: N.N, N.N, N.N'", '1\n')
end

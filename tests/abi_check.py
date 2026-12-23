# So chữ ký @_cdecl (Swift) với extern (C): số đối số và lớp kiểu (i32, i64, f64, ptr). Lệch thì chạy sai âm thầm: trình liên kết không kiểm.
import re,glob,sys
root=sys.argv[1] if len(sys.argv)>1 else '.'
def split(s):
    out=[];d=0;cur=''
    for ch in s:
        if ch in '([<{': d+=1
        if ch in ')]>}': d-=1
        if ch==',' and d==0: out.append(cur); cur=''
        else: cur+=ch
    if cur.strip(): out.append(cur)
    return [x.strip() for x in out]
def cty(t):
    t=re.sub(r'/\*.*?\*/','',t).strip()
    if t in ('void',''): return None
    if '*' in t or '(*' in t or '[' in t or t.split()[0] in FN: return 'ptr'
    t=re.sub(r'\b(const|unsigned|signed|extern)\b',lambda m:'' if m.group(1) in('const','extern') else m.group(1),t).split()
    w=' '.join(t)
    if 'double' in w: return 'f64'
    if 'float' in w: return 'f32'
    if re.search(r'\b(size_t|ssize_t|int64_t|uint64_t|long|intptr_t|time_t)\b',w): return 'i64'
    if re.search(r'\b(uint8_t|char|bool|_Bool)\b',w): return 'i8'
    return 'i32'
FN={'HostCall','HttpNotify'}          # typedef con trỏ hàm ở cả hai phía
def sty(t):
    t=t.strip()
    if t in ('Void','()',''): return None
    if 'Unsafe' in t or '@convention' in t or 'OpaquePointer' in t or t.startswith('(') or t.rstrip('?!') in FN: return 'ptr'
    b=t.rstrip('?!')
    return {'Int32':'i32','UInt32':'i32','CInt':'i32','Int':'i64','UInt':'i64','Int64':'i64','UInt64':'i64','Double':'f64','Float':'f32','CChar':'i8','UInt8':'i8','Bool':'i8'}.get(b,'?'+b)
C={}
for f in glob.glob(root+'/iOS/*.[ch]')+glob.glob(root+'/Lua/extlibs/*.[ch]')+glob.glob(root+'/Lua/compat/*.[ch]')+glob.glob(root+'/iOS/*.mm'):
    s=re.sub(r'(?<!:)//[^\n]*','',open(f,encoding='utf-8').read()); s=re.sub(r'/\*.*?\*/',' ',s,flags=re.S)     # chú thích dòng trước: "/*" nằm trong "//" không mở khối
    for m in re.finditer(r'(?<![\w.>])(?:extern\s+)?((?:const\s+|unsigned\s+)*(?:int64_t|int|void|char|long|double|size_t)[\s\*]+)\(?(moc_\w+)\)?\s*\(((?:[^()]|\([^()]*\))*)\)\s*(?:__attribute__\s*\(\(\s*weak\s*\)\)\s*)?;',s):
        args=[cty(re.sub(r'\b\w+$','',a) if not a.rstrip().endswith('*') and '(' not in a and len(a.split())>1 and '*' not in a else a) for a in split(m.group(3))]
        C.setdefault(m.group(2),[]).append((f.split('/')[-1],cty(m.group(1).strip()),[a for a in args if a]))
bad=0;seen=set()
for f in glob.glob(root+'/iOS/*.swift'):
    s=open(f,encoding='utf-8').read()
    for m in re.finditer(r'@_cdecl\("(\w+)"\)\s*(?:@\w+\s*)*(?:public |private |fileprivate |internal )?func \w+\s*\(',s):
        i=m.end();d=1;j=i
        while d: d+= {'(':1,')':-1}.get(s[j],0); j+=1
        ar=[sty(a.split(':',1)[1].split('=')[0]) for a in split(s[i:j-1])]
        r=re.match(r'\s*(?:throws\s*)?->\s*([^\{]+)\{',s[j:]); ret=sty(r.group(1)) if r else None
        n=m.group(1); seen.add(n)
        for cf,cr,ca in C.get(n,[]):
            if ca!=ar or cr!=ret: bad+=1; print(f"LỆCH {n}: C({cf}) {cr} {ca} · Swift({f.split('/')[-1]}) {ret} {ar}")
        if n not in C: bad+=1; print('không thấy extern:',n,f.split('/')[-1])
# Hàm host không nằm ở Swift phải có thân ở tệp C/Objective-C++ của ứng dụng (cv: CvFallback.h/CvBridge.mm, zip: ZipBackend.c), không thì liên kết trên iOS sẽ hỏng.
native=''.join(open(f,encoding='utf-8').read() for f in glob.glob(root+'/iOS/*.mm')+glob.glob(root+'/iOS/ZipBackend.c')+glob.glob(root+'/iOS/CvFallback.h')+glob.glob(root+'/iOS/FtpBackend.c'))
for n in sorted(C):
    if n.startswith('moc_host_') and n not in seen and not re.search(r'\b'+n+r'\s*\((?:[^()]|\([^()]*\))*\)\s*\{',native): bad+=1; print('không có thân:',n)
print(f'ABI {"OK" if not bad else "HỎNG"}: {len(seen)} hàm @_cdecl, {bad} lỗi')
sys.exit(1 if bad else 0)

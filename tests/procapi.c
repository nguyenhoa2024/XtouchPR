/* moc_proc_api: /api/proc-value|proc-queue|proc-dict của Web Control trên kho proc_* THẬT, kể cả khi engine đang chạy script ở luồng khác. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#include <time.h>
#include <unistd.h>
#include "Bridge.h"
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
/* sys.log("!push 300") in a script: another thread (as the web server does) adds 300 values "sau1", "sau2"… to the queue "to"; "!join" waits for it and puts into "giua" how many of them saw the queue while it was taken apart. */
static pthread_t pusher; static long push_n, push_all, push_full, push_inside;
static void *push_values(void *arg){ (void)arg; for(long i=0;i<push_n;i++){ char b[32]; snprintf(b,sizeof b,"sau%ld",++push_all); size_t n = moc_proc_queue_push("to",b); if(n && n < (size_t)push_full) push_inside++; if(!(i%8)) usleep(100); } return NULL; }
static void memory_full(void);
void moc_host_log(const char*m){
    if(sscanf(m,"!push %ld %ld",&push_n,&push_full) == 2){ pthread_create(&pusher,NULL,push_values,NULL); return; }
    if(!strcmp(m,"!join")){ char b[32]; pthread_join(pusher,NULL); snprintf(b,sizeof b,"%ld",push_inside); moc_proc_set("giua",b); return; }
    if(!strcmp(m,"!full")){ memory_full(); return; }                                          /* from here on Lua gets no more memory in this thread */
    if(!strcmp(m,"!new")){ push_all = push_inside = 0; return; }
    printf("%s\n", m);
}
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

static int fails;
/* Từ lần cấp phát thứ g_fail_at của luồng này trở đi, mọi lần cấp phát (Lua và native) đều thất bại; 0 = tắt. */
static _Thread_local long g_fail_at, g_allocs;
static void memory_full(void){ g_allocs = 0; g_fail_at = 1; }
static int alloc_fails(void){ return g_fail_at && ++g_allocs >= g_fail_at; }
extern int (*moc_test_alloc_fails)(void);
/* want: các đoạn phải có trong câu trả lời, cách nhau bằng '|'; "!x" = không được có x. */
static void ask(int line, const char *kind, const char *op, const char *body, int code, const char *want){
    int st = 0; char *r = moc_proc_api(kind, op, body, strlen(body), &st), buf[1024], *save = NULL; int bad = st != code || !r;
    snprintf(buf, sizeof buf, "%s", want);
    for(char *w = strtok_r(buf,"|",&save); w && !bad; w = strtok_r(NULL,"|",&save)) bad = *w == '!' ? strstr(r,w+1) != NULL : strstr(r,w) == NULL;
    if(bad){ __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); printf("FAIL %d: %s/%s %s -> %d %s (muốn %d %s)\n", line, kind, op, body, st, r ? r : "NULL", code, want); }
    free(r);
}
#define ASK(...) ask(__LINE__, __VA_ARGS__)
static void *web(void *arg){
    (void)arg;
    for(int i=0;i<300;i++){
        int st; char *r = moc_proc_api("dict","run","local n = tonumber(proc_get('dem')) or 0 proc_put('dem', tostring(n + 1)) return n", 80, &st); if(st != 200 || !r || !strstr(r,"\"ok\":true")) __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); free(r);
        r = moc_proc_api("queue","push","{\"key\":\"q2\",\"value\":\"w\"}", 24, &st); if(st != 200 || !r || !strstr(r,"\"size\":") || strstr(r,"\"size\":0}")) __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); free(r);
    }
    return NULL;
}
/* /proc_put: đổi và lấy giá trị cũ trong một lần giữ khoá — mỗi giá trị phải được "nhìn thấy" đúng một lần. */
static char seen[4001];
static void *swapper(void *arg){
    int base = *(int*)arg;
    for(int i=0;i<2000;i++){
        char v[16], *old = NULL; size_t n = 0; snprintf(v,sizeof v,"%d",base+i);
        if(moc_proc_exchange("doi", v, &old, &n) || (old && strlen(old) != n)) __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST);
        __atomic_add_fetch(&seen[old ? atoi(old) : 0],1,__ATOMIC_SEQ_CST); free(old);
    }
    return NULL;
}
#if defined(__SANITIZE_THREAD__)                                                    /* TSan tìm tranh chấp giữa luồng: quét thưa là đủ. Quét từng lần cấp phát ở bản thường và ASan */
#define BUOC 97
#else
#define BUOC 1
#endif
/* Kho của khoá "loi" thành chuỗi "giá trị|phần tử,phần tử,"; lấy hết phần tử ra. */
static void kho(char *out, size_t cap){
    size_t n; char *p = moc_proc_get_copy("loi",&n); int m = snprintf(out,cap,"%s|",p ? p : ""); free(p);
    while((p = moc_proc_queue_pop("loi",&n)) != NULL){ m += snprintf(out+m,cap-(size_t)m,"%s,",p); free(p); }
}
/* Cho `op` thất bại ở TỪNG lần cấp phát (Lua và native): trả 200 thì kho phải đúng `after`, trả lỗi thì kho phải đúng `before`, so nguyên văn. */
static void nhung_loi(int line, const char *kind, const char *op, const char *body, const char *cu, int day, const char *before, const char *after){       /* day: số phần tử "z" thêm sau a, b */
    char now[2048]; int st, ok = 0, bad = 0; long total = 1L << 40;
    for(long at = total; at && !bad; at = at > total ? 1 : at == total + 1 ? 0 : at + BUOC > total + 1 ? total + 1 : at + BUOC){                 /* lượt đầu: không lỗi, chỉ đếm; rồi 1…total+1 */
        kho(now,sizeof now); moc_proc_set("loi",cu); moc_proc_queue_push("loi","a"); moc_proc_queue_push("loi","b"); for(int i=0;i<day;i++) moc_proc_queue_push("loi","z");
        int dem = at == 1L << 40;
        g_allocs = 0; g_fail_at = at == total + 1 ? at + 40 : at; char *r = moc_proc_api(kind, op, body, strlen(body), &st); g_fail_at = 0;     /* the last round must succeed: the number of allocations moves by a few with the seed of the hashes */
        if(dem) total = g_allocs;
        kho(now,sizeof now);
        if(strcmp(now, st == 200 ? after : before) || (st == 200 && !r)){ bad = 1; printf("FAIL %d: %s/%s hỏng ở lần cấp phát %ld/%ld -> %d nhưng kho: %s\n", line, kind, op, at, total, st, now); }
        ok += st == 200; free(r);
        if(dem) at = total + 2;
        else if(at == total + 1) break;
    }
    g_allocs = 0;
    if(bad || ok < 2 || total < 100){ __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); printf("FAIL %d: %s/%s: %d lần thành công, %ld lần cấp phát\n", line, kind, op, ok, total); }
}
static void lua(int line, const char *code){ char out[2048]; if(moc_auto_run(code, out, sizeof out)){ fails++; printf("FAIL %d: %s\n", line, out); } }
#define LUA(code) lua(__LINE__, code)
int main(void){
    moc_test_alloc_fails = alloc_fails;
    char out[1024];
    /* a script that ends while the memory is full, with a number, an object or nothing: an error without protection would end the whole app */
    static const char *const LAST[] = {"5.25","5","'text'","setmetatable({}, { __tostring = function() return 'x' .. 5 .. {} end })","{}"};
    for(int i=0;i<5;i++) for(int k=0;k<2;k++){ char code[300]; snprintf(code,sizeof code,k?"register_atexit('a', function() print(1) end) sys.log('!full') error(%s, 0)":"sys.log('!full') error(%s, 0)",LAST[i]); int rc = moc_auto_run(code,out,sizeof out); g_fail_at = 0; if(rc != 1){ fails++; printf("FAIL %d: %s\n",__LINE__,code); } }
    alarm(900);                                                                                /* treo (vd. vòng lặp trong __gc) -> tiến trình bị giết, không chờ mãi */
    /* ngân sách 64 MiB tính GỘP chuỗi + mảng nở ra: đúng lúc mảng 4096 ô phải nhân đôi thì không còn đủ cho cả hai */
    LUA("local v = ('x'):rep(16351 - 32) for i = 1, 4096 do assert(proc_queue_push('ns', v) == i) end assert(proc_queue_push('ns', v) == 0, 'vượt ngân sách') assert(proc_queue_size('ns') == 4096) "
        "assert(proc_queue_push('ns', v, 4096) == 4096) assert(#proc_queue_clear('ns') == 4096)");
    /* gần đầy: có trần thì bỏ phần tử cũ rồi thêm được; giá trị quá 1 MiB -> 0 */
    LUA("local m = 1048576 for i = 1, 63 do assert(proc_queue_push('to', string.char(1):rep(m)) == i) end assert(proc_queue_push('to', ('y'):rep(m)) == 0 and proc_queue_push('to', ('y'):rep(m), 63) == 63) "
        "assert(proc_queue_push_front('to', ('z'):rep(m), 63) == 63 and proc_queue_push('to', ('y'):rep(m + 1), 63) == 0 and proc_queue_size('to') == 63) assert(proc_queue_pop_front('to'):sub(1, 1) == 'z')");
    /* câu trả lời quá lớn (62 MiB ký tự điều khiển -> hơn 160 MiB JSON): báo lỗi và KHÔNG mất phần tử nào */
    ASK("queue","clear","{\"key\":\"to\"}",400,""); ASK("queue","read","{\"key\":\"to\"}",400,""); LUA("assert(proc_queue_size('to') == 62)");
    /* A script runs out of memory while the table of proc_queue_clear is built, and another thread adds values meanwhile: everything is given back, in front of what was added. */
    LUA("sys.log('!new') local hog = {} for i = 1, 200 do hog[i] = ('h'):rep(1048576) .. i end local tries = 0 "
        "repeat tries = tries + 1 sys.log('!push 300 62') local ok, e = pcall(proc_queue_clear, 'to') sys.log('!join') assert(not ok and tostring(e):find('memory'), tostring(e)) until tonumber(proc_get('giua')) > 0 or tries == 30 "
        "hog = nil collectgarbage() local them = tries * 300 assert(tonumber(proc_get('giua')) > 0, 'nobody came in between') assert(proc_queue_size('to') == 62 + them, proc_queue_size('to')) "
        "assert(proc_queue_pop_front('to'):sub(1, 1) == '\\1') for i = 2, 62 do assert(proc_queue_pop_front('to') == ('\\1'):rep(1048576), i) end "
        "for i = 1, them do assert(proc_queue_pop_front('to') == 'sau' .. i, i) end assert(proc_queue_size('to') == 0)");
    /* The same, together more than 10000 values: exactly 10000 stay, the first ones go, as when a queue is full. A finalizer in Lua never comes in between (Lua/lgc.c, nextfin). */
    LUA("sys.log('!new') local v = ('v'):rep(5000) for i = 1, 9990 do proc_queue_push('to', v .. i) end collectgarbage() local giua, them, tries = 0, 0, 0 local hog = {} for i = 1, 208 do hog[i] = ('h'):rep(1048576) .. i end "
        "for i = 1, 100 do setmetatable({}, {__gc = function() if proc_queue_size('to') < 9990 then giua = giua + 1 end them = them + 1 end}) end "
        "repeat tries = tries + 1 sys.log('!push 200 9990') local ok, e = pcall(proc_queue_clear, 'to') sys.log('!join') assert(not ok and tostring(e):find('memory'), tostring(e)) until tonumber(proc_get('giua')) > 0 or tries == 30 "
        "hog = nil collectgarbage() local all = tries * 200 assert(tonumber(proc_get('giua')) > 0, 'nobody came in between') assert(them == 100 and giua == 0, giua) "
        "assert(proc_queue_size('to') == 10000, proc_queue_size('to')) assert(proc_queue_pop_front('to') == v .. all - 9 and proc_queue_pop_back('to') == 'sau' .. all) proc_queue_clear('to')");
    /* string.rep/gsub… phải dọn rác trước khi báo hết bộ nhớ (lauxlib.c resizebox): dùng được gần hết trần 256 MiB, không dừng ở ~200 */
    LUA("local hog = {} pcall(function() for i = 1, 400 do hog[i] = ('h'):rep(1048576) .. i end end) local n = #hog hog = nil assert(n > 245, n)");
    /* bộ đệm native khi Lua hết bộ nhớ: LeakSanitizer bắt nếu bị bỏ rơi */
    LUA("local s = ('x'):rep(30 << 20) local q = '\"' .. s .. '\"' local hog = {} pcall(function() for i = 1, 400 do hog[i] = ('h'):rep(1048576) .. i end end) hog[#hog] = nil "
        "for _, f in ipairs{function() return utils.base64_encode(s) end, function() return json.encode{s} end, function() return json.decode(q) end, function() return utils.hex_encode(s) end} do "
        "local ok, e, why = pcall(f) assert((not ok or e == nil) and tostring(e or why):lower():find('memory'), tostring(e)) end");
    ASK("value","get","{\"key\":\"a\"}",200,"\"code\":0|\"key\":\"a\"|\"value\":\"\"|!encoding");
    ASK("value","put","{\"key\":\"a\",\"value\":\"Tiếng Việt\"}",200,"\"old_value\":\"\"|\"value\":\"Tiếng Việt\"");
    ASK("value","put","{\"key\":\"a\",\"value\":\"AP8=\",\"value_encoding\":\"base64\"}",200,"\"value\":\"AP8=\"|\"value_encoding\":\"base64\"|\"old_value\":\"VGnhur9uZyBWaeG7h3Q=\"");
    ASK("value","get","{\"key\":\"a\"}",200,"\"value\":\"AP8=\"|\"value_encoding\":\"base64\"");       /* byte không phải UTF-8: trả đủ dạng base64, có ghi rõ */
    ASK("value","put","{\"key\":\"a\",\"value\":\"b\"}",200,"\"old_value\":\"AP8=\"|\"value\":\"Yg==\"|\"value_encoding\":\"base64\""); ASK("value","get","{\"key\":\"a\"}",200,"\"value\":\"b\"|!encoding");
    ASK("queue","push","{\"key\":\"x\",\"value\":\"/w==\",\"value_encoding\":\"base64\"}",200,"\"size\":1|!encoding"); ASK("queue","push","{\"key\":\"x\",\"value\":\"c\"}",200,"\"size\":2");
    ASK("queue","read","{\"key\":\"x\"}",200,"\"values\":[\"/w==\",\"Yw==\"]|\"value_encoding\":\"base64\""); ASK("queue","pop-front","{\"key\":\"x\"}",200,"\"value\":\"/w==\"|base64"); ASK("queue","clear","{\"key\":\"x\"}",200,"\"values\":[\"c\"]|!encoding"); ASK("queue","read","{\"key\":\"x\"}",200,"\"values\":[]");
    ASK("value","put","{\"key\":\"a\",\"value\":\"AP8=\",\"value_encoding\":\"base64\"}",200,"\"value\":\"AP8=\"");
    static const char *const xau[] = {"AP8","A===","AP8=A","=AP8","AP9=","A"};                  /* base64 hỏng: từ chối, không ghi */
    for(size_t i=0;i<sizeof xau/sizeof *xau;i++){ char b[128]; snprintf(b,sizeof b,"{\"key\":\"a\",\"value\":\"%s\",\"value_encoding\":\"base64\"}",xau[i]); ASK("value","put",b,400,"value"); }
    ASK("value","get","{\"key\":\"YQ==\",\"key_encoding\":\"base64\",\"value_encoding\":\"base64\"}",200,"\"key\":\"YQ==\"|\"key_encoding\":\"base64\"|\"value\":\"AP8=\"");
    ASK("queue","push","{\"key\":\"q\",\"value\":\"2\"}",200,"\"size\":1"); ASK("queue","push-back","{\"key\":\"q\",\"value\":\"3\"}",200,"\"size\":2|!value");
    ASK("queue","push-front","{\"key\":\"q\",\"value\":\"1\"}",200,"\"size\":3"); ASK("queue","read","{\"key\":\"q\"}",200,"\"values\":[\"1\",\"2\",\"3\"]");
    ASK("queue","count-value","{\"key\":\"q\",\"value\":\"2\"}",200,"\"size\":1"); ASK("queue","push","{\"key\":\"q\",\"value\":\"4\",\"max_size\":2}",200,"\"size\":2");
    ASK("queue","read","{\"key\":\"q\",\"value_encoding\":\"base64\"}",200,"\"values\":[\"Mw==\",\"NA==\"]|\"value_encoding\":\"base64\"");
    ASK("queue","pop-front","{\"key\":\"q\"}",200,"\"value\":\"3\""); ASK("queue","pop","{\"key\":\"q\"}",200,"\"value\":\"4\""); ASK("queue","pop-back","{\"key\":\"q\"}",200,"\"value\":\"\"");
    ASK("queue","clear","{\"key\":\"q\"}",200,"\"values\":[]"); ASK("queue","push","{\"key\":\"q\",\"value\":\"x\"}",200,"\"size\":1"); ASK("queue","pop-value","{\"key\":\"q\",\"value\":\"x\"}",200,"\"size\":1|!\"value\"");
    ASK("dict","run","proc_put('k','v') return proc_get('k') .. #proc_queue_read('q')",200,"\"ok\":true|\"result\":\"djA=\"|\"result_encoding\":\"base64\"");
    ASK("dict","run","return nil",200,"\"result\":\"\""); ASK("dict","run","error('hỏng')",200,"\"code\":1|\"ok\":false|hỏng"); ASK("dict","run","cú pháp",200,"\"ok\":false");
    ASK("dict","run","return tostring(io) .. tostring(require) .. tostring(dofile) .. tostring(os.exit) .. type(bit32.band) .. type(utils.gen_uuid()) .. type(sys.mtime())",200,"bmlsbmlsbmlsbmlsZnVuY3Rpb25zdHJpbmdudW1iZXI=");
    ASK("dict","run","error('\\xff\\xfe hỏng')",200,"\"ok\":false|?? h???ng");                     /* lỗi có byte lạ vẫn là phản hồi JSON của giao dịch */
    time_t g = time(NULL); ASK("dict","run","GIU = setmetatable({}, {__gc = function() while true do end end}) return 1",200,"\"result\":\"MQ==\"");
    ASK("dict","run","for i = 1, 50 do setmetatable({}, {__gc = function() while true do end end}) end return ('x'):rep(3000000):sub(1, 1)",200,"\"code\"");
    ASK("dict","run","return setmetatable({}, {__tostring = function() while true do end end})",400,"quá lâu"); if(time(NULL) - g > 25){ fails++; printf("FAIL: finalizer/__tostring không bị cắt\n"); }
    time_t t = time(NULL); ASK("dict","run","while true do end",200,"giới hạn"); ASK("dict","run","while true do pcall(function() while true do end end) end",200,"giới hạn"); if(time(NULL) - t > 20){ fails++; printf("FAIL: giữ khoá quá lâu\n"); }
    ASK("dict","get","x",400,"operation not found"); ASK("value","xoa","{\"key\":\"a\"}",400,"operation not found"); ASK("queue","get","{\"key\":\"a\"}",400,"operation not found"); ASK("la","get","{\"key\":\"a\"}",400,"operation not found");
    ASK("value","get","không phải json",400,"argument error"); ASK("value","get","[]",400,"argument error"); ASK("value","get","{\"key\":5}",400,"argument error"); ASK("value","put","{\"key\":\"a\"}",400,"argument error"); ASK("value","put","{\"key\":\"a\",\"value\":5}",400,"argument error");
    ASK("value","get","{\"key\":\"\"}",400,"key"); ASK("value","get","{\"key\":\"AGE=\",\"key_encoding\":\"base64\"}",400,"key"); ASK("value","get","{\"key\":\"***\",\"key_encoding\":\"base64\"}",400,"key"); ASK("value","put","{\"key\":\"a\",\"value\":\"***\",\"value_encoding\":\"base64\"}",400,"value");
    ASK("queue","push","{\"key\":\"q\",\"value\":\"x\",\"max_size\":0}",400,"argument error"); ASK("queue","push","{\"key\":\"q\",\"value\":\"x\",\"max_size\":1.5}",400,"argument error"); ASK("queue","push","{\"key\":\"q\",\"value\":\"x\",\"max_size\":\"3\"}",400,"argument error"); ASK("queue","push","{\"key\":\"q\",\"value\":\"x\",\"max_size\":1e30}",400,"argument error"); ASK("queue","push","{\"key\":\"q\",\"value\":\"x\",\"max_size\":null}",400,"argument error"); ASK("value","get","{\"key\":null}",400,"argument error"); ASK("value","get","null",400,"argument error");
    ASK("queue","push","{\"key\":\"m3\",\"value\":\"/w==\",\"value_encoding\":\"base64\"}",200,"\"size\":1"); ASK("queue","push","{\"key\":\"m3\",\"value\":\"c\"}",200,"\"size\":2"); ASK("queue","pop-back","{\"key\":\"m3\"}",200,"\"value\":\"c\"|!encoding"); ASK("queue","pop","{\"key\":\"m3\"}",200,"\"value\":\"/w==\"|base64"); ASK("queue","read","{\"key\":\"m3\"}",200,"\"values\":[]");
    ASK("queue","push","{\"key\":\"m2\",\"value\":\"x\",\"max_size\":20000}",200,"\"size\":1"); ASK("queue","push","{\"key\":\"m2\",\"value\":\"x\",\"max_size\":1.0}",200,"\"size\":1"); ASK("queue","push","{\"key\":\"q\",\"value\":\"\"}",200,"\"size\":0");
    /* lỗi cấp phát ở BẤT KỲ chỗ nào: không có thao tác nào đổi kho rồi mà báo lỗi, hoặc báo xong mà chưa đổi */
    const char *K = "{\"key\":\"loi\"}", *V = "{\"key\":\"loi\",\"value\":\"a\"}"; char cu[128], nguyen[160], b1[160];     /* giá trị cũ dài hơn 40 byte: không nằm sẵn trong bảng chuỗi ngắn của Lua */
    memset(cu,'c',100); cu[100] = 0; snprintf(nguyen,sizeof nguyen,"%s|a,b,",cu);
#define SAU(ds) (snprintf(b1,sizeof b1,"%s|" ds,cu), b1)
    nhung_loi(__LINE__, "value","put", "{\"key\":\"loi\",\"value\":\"mới\"}", cu, 0, nguyen, "mới|a,b,"); nhung_loi(__LINE__, "queue","push", V, cu, 0, nguyen, SAU("a,b,a,")); nhung_loi(__LINE__, "queue","push-front", V, cu, 0, nguyen, SAU("a,a,b,"));
    nhung_loi(__LINE__, "queue","pop-front", K, cu, 0, nguyen, SAU("b,")); nhung_loi(__LINE__, "queue","pop", K, cu, 0, nguyen, SAU("a,")); nhung_loi(__LINE__, "queue","pop-value", V, cu, 0, nguyen, SAU("b,")); nhung_loi(__LINE__, "queue","clear", K, cu, 0, nguyen, SAU(""));
    char day8[200], day9[200]; snprintf(day8,sizeof day8,"%s|a,b,z,z,z,z,z,z,",cu); snprintf(day9,sizeof day9,"%sa,",day8);                       /* 8 phần tử = mảng vừa đầy: lần thêm này phải nở mảng */
    nhung_loi(__LINE__, "queue","push", V, cu, 6, day8, day9); snprintf(day9,sizeof day9,"%s|a,a,b,z,z,z,z,z,z,",cu); nhung_loi(__LINE__, "queue","push-front", V, cu, 6, day8, day9);
    int g1 = 1, g2 = 2001; pthread_t a, b; pthread_create(&a,NULL,swapper,&g1); pthread_create(&b,NULL,swapper,&g2); pthread_join(a,NULL); pthread_join(b,NULL);
    size_t cn = 0; char *cuoi = moc_proc_get_copy("doi",&cn); if(cuoi) seen[atoi(cuoi)]++; free(cuoi);
    for(int i=0;i<=4000;i++) if(seen[i] != 1){ fails++; printf("FAIL proc_exchange: giá trị %d được trả %d lần\n", i, seen[i]); break; }
    if(!moc_proc_exchange("", "x", NULL, NULL) || !moc_proc_exchange("k", NULL, NULL, NULL)){ fails++; printf("FAIL proc_exchange: tham số xấu\n"); }
    /* giao dịch từ web + script chạy cùng lúc: không mất lần đếm nào */
    pthread_create(&a,NULL,web,NULL); pthread_create(&b,NULL,web,NULL);
    int rc = moc_auto_run("for i=1,300 do assert(proc_dict_run([[local n = tonumber(proc_get('dem')) or 0 proc_put('dem', tostring(n + 1))]])) proc_queue_push('q2','s') end", out, sizeof out);
    pthread_join(a,NULL); pthread_join(b,NULL);
    if(rc){ fails++; printf("FAIL script: %s\n", out); }
    ASK("value","get","{\"key\":\"dem\"}",200,"\"value\":\"900\""); ASK("queue","count-value","{\"key\":\"q2\",\"value\":\"w\"}",200,"\"size\":600"); ASK("queue","count-value","{\"key\":\"q2\",\"value\":\"s\"}",200,"\"size\":300");
    rc = moc_auto_run("assert(proc_queue_push('m','1',2)==1 and proc_queue_push('m','2',2)==2 and proc_queue_push('m','3',2)==2 and table.concat(proc_queue_read('m'))=='23' and proc_queue_push_front('m','0',1)==1 and proc_queue_pop('m')=='0' and proc_queue_push('m','x',0)==1)", out, sizeof out);
    if(rc){ fails++; printf("FAIL trần: %s\n", out); }
    printf(fails ? "PROCAPI: %d lỗi\n" : "PROCAPI OK\n", fails); return fails != 0;
}

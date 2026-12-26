/* xpp.* / xui.*: gói XPP THẬT trên đĩa chạy qua engine, bộ dựng tài liệu .xui độc lập (JSON) và kho uicfg/<phân vùng>.plist.
   Dùng: xuiapi <thư mục tạm>. KHÔNG phải test giao diện (phần SwiftUI kiểm trên Xcode/thiết bị). */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/stat.h>
#include <limits.h>
#include <time.h>
#include "Bridge.h"

static int stop_after = -1;
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=390;*h=844;return 0;}
int  moc_host_should_stop(void){ if(stop_after < 0) return 0; if(stop_after == 0) return 1; stop_after--; return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

static const char *refuse;                          /* moc_host_program_check: lý do từ chối (NULL = nhận) */
int moc_host_program_check(const char *path, char *err, size_t cap){ (void)path; if(!refuse) return 0; snprintf(err, cap, "%s", refuse); return 1; }
static char events[8192];
void moc_host_xui(const char *op, const char *arg, const char *bundle){
    size_t n = strlen(events);
    snprintf(events+n, sizeof events-n, "%s(%s)@%s;", op, arg, strrchr(bundle,'/') ? strrchr(bundle,'/')+1 : bundle);
}

static int fails;
#define CHECK(c, ...) do { if(!(c)){ fails++; printf("FAIL %d: ", __LINE__); printf(__VA_ARGS__); printf("\n"); } } while(0)

static char root[PATH_MAX], home[PATH_MAX+16], pack[PATH_MAX+32];
static void put(const char *rel, const char *text){
    char p[PATH_MAX*2]; snprintf(p, sizeof p, "%s/%s", root, rel);
    for(char *q = p + strlen(root) + 1; *q; q++) if(*q == '/'){ *q = 0; mkdir(p,0755); *q = '/'; }
    FILE *f = fopen(p,"wb"); if(!f){ perror(p); exit(2); }
    fputs(text,f); fclose(f);
}
static int run_in(const char *script, const char *bundle, const char *code, char *out, size_t cap){
    moc_auto_set_context(script, bundle);
    return moc_auto_run(code, out, cap);
}
static char *doc(const char *file, const char *langs, char *err, size_t cap){ return moc_xui_document(pack, file, home, langs, err, cap); }

static const char *MAIN_XUI =
 "local v = xpp.info().BundleVersion\n"
 "return {\n"
 "  title = 'app.title', header = 'Demo ' .. v, subheader = 'fixed', defaults = 'com.demo.cfg',\n"
 "  theme = { style = 'Grouped', tintColor = '#ff8800' },\n"
 "  items = {\n"
 "    { cell = 'Switch', label = 'Enable', key = 'on', default = true, icon = 'res/icon.png' },\n"
 "    { cell = 'Group', label = 'grp', footerText = 'foot' },\n"
 "    { cell = 'Switch', label = 'YN', key = 'yn', default = 'no', trueValue = 'yes', falseValue = 'no' },\n"
 "    { cell = 'TextField', label = 'User', key = 'user', default = 'bob', maxLength = 4 },\n"
 "    { cell = 'Radio', key = 'color', options = { { title = 'red' }, { title = 'blue', value = 2 } }, default = 'red' },\n"
 "    { cell = 'Checkbox', key = 'many', options = { 'a', 'b', 'c' }, default = { 'b' }, maxCount = 2 },\n"
 "    { cell = 'Slider', key = 'vol', min = 0, max = 10, default = 3 },\n"
 "    { cell = 'Stepper', key = 'n', default = 5 },\n"
 "    { cell = 'EditableList', key = 'list', default = {} },\n"
 "    { cell = 'Switch', label = 'other', key = 'o', default = false, defaults = 'com.other' },\n"
 "    { cell = 'Button', label = 'go', action = 'OpenURL:', args = { url = 'https://example.com' } },\n"
 "    { cell = 'StaticText', label = json.encode({ w = (screen.size()), t = device.type(), c = string.compare_version('1.2', '1.10') }) },\n"
 "  },\n"
 "}\n";

static void *lock_hog(void *arg){ (void)arg; for(int i=0;i<2000;i++){ moc_xui_lock(); moc_xui_unlock(); } return NULL; }
static char *doc_base;                                                                /* tài liệu dựng lúc yên tĩnh: các lần dựng song song phải có cùng nội dung */
#if defined(__SANITIZE_THREAD__)                                                      /* TSan chậm hơn ~20 lần: hạn 5 s có thể tới trước khi cạn bộ nhớ */
#define CHAM 1
#else
#define CHAM 0
#endif
/* Thứ tự khoá trong đối tượng JSON đổi theo mầm băm của từng lua_State: so độ dài + số lần mỗi byte + thứ tự các ô (mảng `items`). */
static int same_doc(const char *x, const char *y){
    int h[256] = {0}; const char *px = x, *py = y;
    if(strlen(x) != strlen(y)) return 0;
    for(size_t i=0;x[i];i++){ h[(unsigned char)x[i]]++; h[(unsigned char)y[i]]--; }
    for(int i=0;i<256;i++) if(h[i]) return 0;
    while((px = strstr(px,"\"key\":\"")) && (py = strstr(py,"\"key\":\""))){ px += 7; py += 7; if(strncmp(px,py,strcspn(px+1,"\"")+2)) return 0; }
    return 1;
}
static void *doc_loop(void *arg){
    (void)arg;
    for(int i=0;i<40;i++){
        char err[256]; char *j = doc("main.xui","en",err,sizeof err);
        if(!j || !same_doc(j, doc_base)){ __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); printf("doc_loop: %s\n", j ? j : err); free(j); return NULL; }
        free(j);
    }
    return NULL;
}
static char ghi[PATH_MAX+32];
static void *writer(void *arg){                                                         /* ghi khoá riêng vào CÙNG tệp cấu hình với script đang chạy */
    for(int i=1;i<=60;i++){
        char err[256], args[64]; snprintf(args,sizeof args,"[\"%s\",%d]",(const char*)arg,i);
        char *j = moc_snippet_run(NULL, ghi, args, home, "", err, sizeof err);
        if(!j){ __atomic_add_fetch(&fails,1,__ATOMIC_SEQ_CST); printf("writer: %s\n",err); return NULL; }
        free(j);
    }
    return NULL;
}

int main(int argc, char **argv){
    char out[4096], err[1024], base[PATH_MAX];
    if(argc < 2 || !realpath(argv[1], base)) return 2;
    if(snprintf(root, sizeof root, "%s/xuiapi", base) >= (int)sizeof root) return 2;
    mkdir(root,0755);
    snprintf(home, sizeof home, "%s/home", root); mkdir(home,0755);
    snprintf(pack, sizeof pack, "%s/Demo.xpp", root);
    setenv("MOC_STUB_DATA", home, 1); setenv("MOC_STUB_LANGS", "vi-VN,en-US", 1);
    put("Demo.xpp/Info.lua", "\xEF\xBB\xBF" "return { BundleIdentifier = 'com.demo', BundleVersion = '1.2', BundleName = 'Demo', Executable = 'main.lua', MainInterfaceFile = 'main.xui', SupportedDeviceTypes = { 'iPhone' }, nested = { f = function() end, x = 1 } }\n");
    put("Demo.xpp/main.lua", "return 1\n");
    put("Demo.xpp/helper.lua", "return { name = 'helper' }\n");
    put("Demo.xpp/main.xui", MAIN_XUI);
    put("Demo.xpp/res/icon.png", "x");
    put("Demo.xpp/both.txt", "root"); put("Demo.xpp/vi.lproj/both.txt", "vi");
    put("Demo.xpp/vi.lproj/only.txt", "vi"); put("Demo.xpp/en.lproj/only.txt", "en"); put("Demo.xpp/Base.lproj/base.txt", "b");
    put("Demo.xpp/vi.lproj/Localizable.strings", "/* chú thích \"x\" = \"y\"; */\n\"app.title\" = \"Tiêu đề\";\n\"grp\"=\"Nhóm \\\"A\\\"\\n\\U00e9\";\n\"red\" = \"đỏ\";\nhỏng \"Enable\" ; \"Enable\" = \"Bật\";\n");
    put("Demo.xpp/en.lproj/Localizable.strings", "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>app.title</key><string>Title</string></dict></plist>");

    /* a package below the original home folder, opened before any script has run */
    put("home/lua/scripts/O.xpp/Info.lua", "return { BundleIdentifier = 'com.o', BundleName = 'O', BundleDisplayName = \"\\U4f60\\U7684\" }");
    { char *j = moc_xpp_info("/var/mobile/Media/1ferver/lua/scripts/O.xpp", err, sizeof err); CHECK(j && strstr(j,"com.o") && strstr(j,"你的"), "original path before any script, name written as in the documentation: %s %s", err, j ? j : ""); free(j); }

    /* ---- ngoài gói ---- */
    CHECK(run_in("/x/y.lua", NULL,
      "assert(next(xpp.info()) == nil) assert(xpp.bundle_path() == '/x/y.lua') assert(xpp.resource_path('a') == nil)\n"
      "for _, m in ipairs{ xpp, xui } do for k, v in pairs(m) do assert(type(v) == 'function' or k == 'xui' and v == xui, k) end end\n"
      "local n = 0 for _ in pairs(xpp) do n = n + 1 end assert(n == 12) n = 0 for _ in pairs(xui) do n = n + 1 end assert(n == 9)\n"
      "assert(xui.get('p', 'k') == nil and next(xui.read('p')) == nil and xui.clear('p') == true)\n"
      "assert(xui.set('p', 'k', { 1, 'hai', true, { a = 1.5 } }) == true)\n"
      "local t = xui.get('p', 'k') assert(t[1] == 1 and math.type(t[1]) == 'integer' and t[2] == 'hai' and t[3] == true and t[4].a == 1.5)\n"
      "assert(xui.set('p', 'z', 'Tiếng Việt <&> \"') and xui.get('p', 'z') == 'Tiếng Việt <&> \"')\n"
      "assert(not pcall(xui.set, 'p', 'k', nil) and xui.get('p', 'k')) local all = xui.read('p') all.k = nil assert(xui.write('p', all) and xui.get('p', 'k') == nil and xui.get('p', 'z'))\n"
      "assert(xui.write('p', { only = 1 }) and xui.get('p', 'z') == nil and xui.read('p').only == 1)\n"
      "assert(xui.write('p', { 1, 2 }) == true and xui.read('p')[2] == 2 and xui.write('p', { only = 1 }), 'khoá không phải chuỗi')\n"
      "assert(not pcall(xui.set, 'p', 'f', function() end) and xui.read('p').only == 1, 'giá trị không lưu được: tệp cũ nguyên')\n"
      "for _, bad in ipairs{ '', '.', '..', '../x', 'a/b', '.hidden', 'a\\0b', 'a\\nb', ('x'):rep(300) } do\n"
      "  assert(xui.set(bad, 'k', 1) == false and xui.get(bad, 'k') == nil and xui.write(bad, {}) == false and xui.clear(bad) == false and next(xui.read(bad)) == nil, bad) end\n"
      "for _, f in ipairs{ function() xui.get({}, 'k') end, function() xui.get('p') end, function() xui.set('p', '', 1) end, function() xui.write('p', 1) end, function() xui.show({}) end,\n"
      "  function() xui.setup() end, function() xpp.resource_path() end } do assert(not pcall(f)) end\n"
      "assert(sys.stat(XXT_HOME_PATH .. '/uicfg/p.plist')) assert(xui.clear('p') == true and xui.clear('p') == true and not sys.stat(XXT_HOME_PATH .. '/uicfg/p.plist'))\n"
      "xui.show('main.xui')\n", out, sizeof out) == 0, "ngoài gói: %s", out);
    CHECK(strstr(events, "changed(p)@;") && strstr(events, "show(main.xui)@;"), "sự kiện: %s", events);

    /* ---- trong gói ---- */
    events[0] = 0;
    char cwd0[PATH_MAX], cwd1[PATH_MAX]; if(!getcwd(cwd0,sizeof cwd0)) return 2;
    CHECK(run_in("main.lua", pack,
      "local i = xpp.info() assert(i.BundleIdentifier == 'com.demo' and i.SupportedDeviceTypes[1] == 'iPhone' and i.nested.x == 1 and i.nested.f == nil)\n"
      "i.BundleVersion = 'hỏng' assert(xpp.info().BundleVersion == '1.2', 'bản sao')\n"
      "local b = xpp.bundle_path() assert(b:match('/Demo%.xpp$'))\n"
      "assert(xpp.resource_path('both.txt') == b .. '/both.txt' and xpp.resource_path('only.txt') == b .. '/vi.lproj/only.txt')\n"
      "assert(xpp.resource_path('base.txt') == b .. '/Base.lproj/base.txt' and xpp.resource_path('./res//icon.png') == b .. '/res/icon.png')\n"
      "for _, bad in ipairs{ '', '/etc/passwd', '../Demo.xpp/main.lua', 'res/../main.lua', 'res', 'khong.co', 'a\\0b' } do assert(xpp.resource_path(bad) == nil, bad) end\n"
      "assert(require('helper').name == 'helper') local f = assert(io.open('res/icon.png')) f:close()\n"
      "xui.setup('main.xui')\n"
      "local c = xui.read('com.demo.cfg')\n"
      "assert(c.on == true and c.yn == 'no' and c.user == 'bob' and c.color == 'red' and #c.many == 1 and c.many[1] == 'b' and c.vol == 3 and c.n == 5 and #c.list == 0)\n"
      "assert(xui.get('com.other', 'o') == false)\n"
      "xui.write('com.demo.cfg', { on = 'sai kiểu', yn = 'yes', user = 'quá dài', color = 2, many = { 'c', 'z', 'c', 'a', 'b' }, vol = 99, n = '7', la = 'giữ', list = { 1, 'x' } })\n"
      "xui.setup('main.xui') c = xui.read('com.demo.cfg')\n"
      "assert(c.on == true and c.yn == 'yes' and c.user == 'bob' and c.color == 2 and table.concat(c.many) == 'ca' and c.vol == 10 and c.n == 7 and c.la == 'giữ' and c.list[1] == '1', json.encode(c))\n"
      "xui.show('main.xui') xui.reload() xui.dismiss() xui.setup('khong.xui')\n", out, sizeof out) == 0, "trong gói: %s", out);
    CHECK(strstr(events,"changed(com.demo.cfg)@Demo.xpp;") && strstr(events,"changed(com.other)@Demo.xpp;") && strstr(events,"show(main.xui)@Demo.xpp;reload()@Demo.xpp;dismiss()@Demo.xpp;error("), "sự kiện: %s", events);
    CHECK(getcwd(cwd1,sizeof cwd1) && !strcmp(cwd0,cwd1), "thư mục làm việc phải trả lại: %s", cwd1);
    CHECK(run_in(NULL, NULL, "assert(next(xpp.info()) == nil and xpp.bundle_path() == '' and not pcall(require, 'helper'))", out, sizeof out) == 0, "ngữ cảnh chỉ dùng một lần: %s", out);
    CHECK(run_in(NULL, pack, "error('x')", out, sizeof out) != 0 && getcwd(cwd1,sizeof cwd1) && !strcmp(cwd0,cwd1), "lỗi vẫn trả thư mục");

    /* ---- .strings: comments inside and outside strings, bare keys, broken lines, UTF-16 ---- */
    put("Demo.xpp/chu.xui", "return { title = 'T', stringsTable = 'Chu', items = { { cell = 'StaticText', label = 'A' }, { cell = 'StaticText', label = 'B' }, { cell = 'StaticText', label = 'C' }, { cell = 'StaticText', label = 'D' } } }");
    for(int k=0;k<3;k++){
        static const char body[] = "// \"A\" = \"cũ\"; don't\nA = \"//không phải chú thích\"; /* \"B\" = \"cũ\"; */ \"B\" = \"image/*\";\nhỏng hỏng = ;\n\"C\" /* giữa */ = /* x */ \"ệ😀\";\n\"D\" = tran.gia-tri;\n\"T\" = \"*/\";";
        char path[PATH_MAX+64]; snprintf(path,sizeof path,"%s/vi.lproj/Chu.strings",pack); FILE *f = fopen(path,"wb"); if(!f) return 2;
        if(!k) fputs(body,f);
        else {                                                                             /* UTF-16, both byte orders */
            fputs(k == 1 ? "\xFF\xFE" : "\xFE\xFF",f);
            for(const unsigned char *p=(const unsigned char*)body;*p;){
                unsigned c = *p, n = c < 0x80 ? 0 : c < 0xE0 ? 1 : c < 0xF0 ? 2 : 3; if(n) c &= 0x3F >> n;
                p++; while(n--) c = c << 6 | (*p++ & 0x3F);
                unsigned u[2] = { c, 0 }; int m = 1; if(c > 0xFFFF){ c -= 0x10000; u[0] = 0xD800 + (c >> 10); u[1] = 0xDC00 + (c & 0x3FF); m = 2; }
                for(int i=0;i<m;i++){ int hi = (int)(u[i] >> 8), lo = (int)(u[i] & 255); fputc(k == 1 ? lo : hi,f); fputc(k == 1 ? hi : lo,f); }
            }
        }
        fclose(f);
        char *j = moc_xui_document(pack, "chu.xui", home, "vi-VN", err, sizeof err);
        CHECK(j && strstr(j,"\"//không phải chú thích\"") && strstr(j,"\"image/*\"") && strstr(j,"\"ệ😀\"") && strstr(j,"\"tran.gia-tri\"") && strstr(j,"\"*/\"") && !strstr(j,"cũ"), ".strings kiểu %d: %s", k, j ? j : err);
        free(j);
    }

    /* ---- os.restart(đường dẫn) ---- */
    char target[PATH_MAX], code[PATH_MAX*2];
    CHECK(run_in(NULL, NULL, "local ok, e = os.restart('/khong/co.lua') assert(ok == false and e:find('Script damaged', 1, true)) ok, e = os.restart(XXT_HOME_PATH) assert(ok == false)", out, sizeof out) == 0
          && moc_auto_restart_target(target,sizeof target) != 0, "restart đường dẫn xấu: %s", out);
    CHECK(run_in(NULL, pack, "local ok, e = os.restart('main.xui') assert(ok == false and e:find('Script damaged', 1, true)) os.restart('main.lua') sys.log('KHÔNG TỚI')", out, sizeof out) == 3
          && moc_auto_restart_target(target,sizeof target) == 0 && strstr(target,"/Demo.xpp/main.lua"), "restart tương đối: %s %s", out, target);
    CHECK(moc_auto_restart_target(target,sizeof target) != 0, "đích chỉ lấy một lần");
    snprintf(code, sizeof code, "os.restart('%s/')", pack);
    CHECK(run_in(NULL, NULL, code, out, sizeof out) == 3 && moc_auto_restart_target(target,sizeof target) == 0 && !strcmp(target + strlen(target) - 9, "/Demo.xpp"), "restart gói: %s", target);
    refuse = "Gói cần iOS 99"; snprintf(code, sizeof code, "local ok, e = os.restart('%s') assert(ok == false and e:find('Script damaged', 1, true)) sys.log('chạy tiếp')", pack);
    CHECK(run_in(NULL, NULL, code, out, sizeof out) == 0 && moc_auto_restart_target(target,sizeof target) != 0, "host từ chối thì script chạy tiếp: %s", out); refuse = NULL;
    CHECK(run_in(NULL, NULL, "os.restart()", out, sizeof out) == 3 && moc_auto_restart_target(target,sizeof target) != 0, "restart chính nó");

    /* Info.lua dùng được như môi trường nạp của gốc */
    put("Env.xpp/Info.lua", "return { BundleName = type(os.time()) .. type(os.date('%Y')) .. type(os.clock()) .. device.type() .. sys.version() .. sys.xtversion() .. (screen.size()), n = json.null, bad = os.exit or os.remove or io }");
    char env_pack[PATH_MAX+32]; snprintf(env_pack, sizeof env_pack, "%s/Env.xpp", root);
    char *ej = moc_xpp_info(env_pack, err, sizeof err);
    CHECK(ej && strstr(ej,"\"BundleName\":\"numberstringnumberiPhone14,217.01.0390\"") && !strstr(ej,"\"bad\"") && !strstr(ej,"\"n\""), "Info env: %s", ej ? ej : err); free(ej);

    /* setup không đổi gì -> không ghi, không báo */
    events[0] = 0;
    CHECK(run_in(NULL, pack, "xui.setup('main.xui')", out, sizeof out) == 0 && !strstr(events,"changed"), "setup lần 2: %s %s", out, events);

    /* ---- script ghi đè hàm chuẩn / bị Dừng giữa lúc giữ khoá: khoá phải nhả ---- */
    CHECK(run_in(NULL, NULL, "assert(xui.set('q','a',1)) local s, g = string.gsub, string.gsub string.gsub = function(...) string.gsub = g xui.get('q','a') return s(...) end\n"
      "assert(xui.set('q','a',1)) string.gsub = g assert(xui.get('q','a') == 1) pcall = nil type = nil xui.get('q','a') xui.set('q','a',2)", out, sizeof out) == 0, "ghi đè: %s", out);
    for(int i = 0; i < 60; i++){ stop_after = i; run_in(NULL, NULL, "for i = 1, 1e9 do xui.set('q', 'k' .. i % 7, i) end", out, sizeof out); }
    stop_after = -1;
    pthread_t t; pthread_create(&t, NULL, lock_hog, NULL); pthread_join(t, NULL);                     /* treo ở đây = khoá bị rò */
    CHECK(run_in(NULL, NULL, "assert(xui.get('q','a') == 2)", out, sizeof out) == 0, "sau Dừng: %s", out);
    char cmd[PATH_MAX*2]; snprintf(cmd, sizeof cmd, "ls -A '%s/uicfg' | grep -c tmp", home);
    FILE *p = popen(cmd,"r"); int tmps = -1; if(p){ if(fscanf(p,"%d",&tmps) != 1) tmps = -1; pclose(p); }
    CHECK(tmps == 0, "tệp tạm còn sót: %d", tmps);

    /* ---- bộ dựng tài liệu ---- */
    char *j = doc("main.xui", "vi-VN,en", err, sizeof err);
    CHECK(j, "document: %s", err);
    if(j){
        const char *want[] = { "\"title\":\"Tiêu đề\"", "\"header\":\"Demo 1.2\"", "\"label\":\"Bật\"", "\"label\":\"Nhóm \\\"A\\\"\\né\"", "\"title\":\"đỏ\"", "\"value\":\"red\"",
            "/Demo.xpp/res/icon.png\"", "\"file\":\"main.xui\"", "\"action\":\"OpenURL:\"", "\\\"w\\\":390", "\\\"c\\\":-1", "\"defaults\":\"com.other\"" };
        for(size_t i = 0; i < sizeof want/sizeof *want; i++) CHECK(strstr(j, want[i]), "thiếu %s\n   trong %s", want[i], j);
        CHECK(strstr(j, "\"items\":[{") && strstr(j,"\"cell\":\"Group\""), "nhóm đầu");
        free(j);
    }
    j = doc("main.xui", "en", err, sizeof err); CHECK(j && strstr(j,"\"title\":\"Title\""), "chuỗi dạng plist: %s", j ? j : err); free(j);
    struct { const char *name, *text, *why; } bad[] = {
        { "e1.xui", "return 1", "phải trả về một bảng" }, { "e2.xui", "return {", "near <eof>" }, { "e3.xui", "error('tự lỗi')", "tự lỗi" },
        { "e4.xui", "return { items = { { label = 'x' } } }", "thiếu \"cell\"" }, { "e5.xui", "return { items = { { cell = 'Radio' } } }", "thiếu options" },
        { "e6.xui", "while true do end", "quá lâu" }, { "e7.xui", "while true do pcall(function() while true do end end) end", "quá lâu" },
        { "e8.xui", "local t = {} t.t = t return { items = {}, x = t }", "lặp vòng" }, { "e9.xui", "return { items = { { cell = 'Switch', defaults = '../x' } } }", "defaults" },
        { "e10.xui", "return { title = os and 'os' or io and 'io' or require and 'r' or load and 'l' or file and 'f' or error('không có') }", "không có" },
        { "e11.xui", "\x1bLua", "biên dịch" }, { "e12.xui", "local s = 'x' while true do s = s .. s end", "memory" },
        { "e13.xuic", "x", "mã hoá" }, { "e14.lua", "return {}", ".xui" } };
    for(size_t i = 0; i < sizeof bad/sizeof *bad; i++){
        char rel[128]; snprintf(rel, sizeof rel, "Demo.xpp/%s", bad[i].name); put(rel, bad[i].text);
        j = doc(bad[i].name, "en", err, sizeof err);
        CHECK(!j && strstr(err, bad[i].why), "%s: [%s] muốn có [%s]", bad[i].name, err, bad[i].why); free(j);
    }
    CHECK(!doc("../Demo.xpp/main.xui", "", err, sizeof err) && !doc("", "", err, sizeof err) && !doc("khong.xui", "", err, sizeof err), "tên tệp");
    j = moc_xpp_info(pack, err, sizeof err); CHECK(j && strstr(j,"\"Executable\":\"main.lua\""), "info: %s", j ? j : err); free(j);
    CHECK(!moc_xpp_info(home, err, sizeof err) && strstr(err,"Info.lua"), "info thiếu: %s", err);
    CHECK(!moc_xpp_info("", err, sizeof err), "info rỗng");

    /* ---- bộ dựng: đường dẫn tương đối theo gói (không theo thư mục làm việc), <data>, __gc lặp, tham số lớn ---- */
    put("Demo.xpp/cfg.plist", "<plist version=\"1.0\"><dict><key>ten</key><string>trong gói</string><key>d</key><data>AAEC</data></dict></plist>");
    put("Demo.xpp/rel.xui", "local t = assert(plist.read('cfg.plist')) return { title = t.ten .. #t.d, items = {} }");
    j = doc("rel.xui", "en", err, sizeof err); CHECK(j && strstr(j, "trong gói3"), "plist tương đối: %s", j ? j : err); free(j);
    put("Demo.xpp/gc.xui", "for i = 1, 3 do setmetatable({}, { __gc = function() while true do end end }) end return { title = 'xong', items = {} }");
    time_t t0 = time(NULL); j = doc("gc.xui", "en", err, sizeof err); CHECK(time(NULL) - t0 <= 7, "__gc lặp giữ bộ dựng quá lâu"); free(j);
    /* hết bộ nhớ và ném lỗi không phải chuỗi: thành lỗi thường, không làm chết tiến trình */
    put("Demo.xpp/mem.xui", "local t = {} local ok = pcall(function() while true do t[#t + 1] = ('x'):rep(100000) .. #t end end) error(12345.5)");
    j = doc("mem.xui", "en", err, sizeof err); CHECK(!j && (strstr(err, "12345") || strstr(err, "bộ nhớ") || strstr(err, "memory") || (CHAM && strstr(err, "quá lâu"))), "lỗi số khi cạn bộ nhớ: %s", err); free(j);
    put("Demo.xpp/tab.xui", "error({})"); j = doc("tab.xui", "en", err, sizeof err); CHECK(!j && err[0], "lỗi dạng bảng: %s", err); free(j);
    char *huge = malloc(80u << 20); memset(huge, ' ', 80u << 20); huge[0] = '['; huge[(80u << 20) - 2] = ']'; huge[(80u << 20) - 1] = 0;
    CHECK(!moc_snippet_run(NULL, "/x/a.snippet", huge, home, "", err, sizeof err) && strstr(err, "quá lớn"), "tham số 80 MiB: %s", err); free(huge);
    /* ---- kho: trần 4 MiB như lúc đọc; hỏng thì không ghi đè ---- */
    CHECK(run_in(NULL, NULL, "assert(xui.set('to', 'k', 1) and xui.set('to', 'x', ('a'):rep(5 * 1024 * 1024)) == false and xui.get('to', 'k') == 1 and xui.write('to', { x = ('a'):rep(5 * 1024 * 1024) }) == false and xui.get('to', 'k') == 1)", out, sizeof out) == 0, "trần kho: %s", out);
    /* ---- thư mục gói không vào được: không chạy ---- */
    char gone[PATH_MAX+32]; snprintf(gone, sizeof gone, "%s/khong-co.xpp", root);
    CHECK(run_in(NULL, gone, "sys.log('KHÔNG ĐƯỢC CHẠY')", out, sizeof out) == 1 && strstr(out, "không vào được thư mục gói") && getcwd(cwd1,sizeof cwd1) && !strcmp(cwd0,cwd1), "gói mất: %s", out);

    /* ---- .snippet ---- */
    put("Demo.xpp/s.snippet", "return { name = 'Thử', description = 'd', output = 'o.txt', arguments = { { type = 'poscolor', title = 'T' }, { type = 'loc', hint = 'h', default = { latitude = 1.5, longitude = 2 } } },\n"
        " generator = function(pc, loc, extra) assert(extra == nil) return ('%d,%d,0x%06x %.1f %s'):format(pc[1], pc[2], pc[3], loc.latitude, xpp.info().BundleName) end }");
    j = moc_snippet_info(pack, "s.snippet", home, "vi", err, sizeof err);
    CHECK(j && strstr(j,"\"name\":\"Thử\"") && strstr(j,"\"output\":\"o.txt\"") && strstr(j,"\"type\":\"loc\"") && !strstr(j,"generator"), "snippet: %s", j ? j : err); free(j);
    j = moc_snippet_run(pack, "s.snippet", "[[512,373,3940235],{\"latitude\":1.5,\"longitude\":2}]", home, "vi", err, sizeof err);
    CHECK(j && !strcmp(j,"{\"value\":\"512,373,0x3c1f8b 1.5 Demo\"}"), "snippet chạy: %s", j ? j : err); free(j);
    put("ngoai.snippet", "return { arguments = { { type = 'key' } }, default = 'HOME', generator = function(k) xui.set('snip', 'k', k) return { k, xpp.bundle_path():match('[^/]*$') } end }");
    char outside[PATH_MAX+32]; snprintf(outside, sizeof outside, "%s/ngoai.snippet", root);
    j = moc_snippet_info(NULL, outside, home, "", err, sizeof err); CHECK(j && strstr(j,"\"default\":\"HOME\""), "default ở gốc: %s", j ? j : err); free(j);
    j = moc_snippet_run("", outside, "[\"POWER\"]", home, "", err, sizeof err); CHECK(j && !strcmp(j,"{\"value\":[\"POWER\",\"ngoai.snippet\"]}"), "ngoài gói: %s", j ? j : err); free(j);
    CHECK(run_in(NULL, NULL, "assert(xui.get('snip', 'k') == 'POWER')", out, sizeof out) == 0, "snippet ghi cấu hình: %s", out);
    struct { const char *text, *why; } sbad[] = { { "return {}", "generator" }, { "return { generator = function() end, arguments = { { type = 'la' } } }", "la" }, { "return { generator = function() end, arguments = 3 }", "mảng" } };
    for(size_t i = 0; i < sizeof sbad/sizeof *sbad; i++){ put("xau.snippet", sbad[i].text); snprintf(outside, sizeof outside, "%s/xau.snippet", root);
        j = moc_snippet_info(NULL, outside, home, "", err, sizeof err); CHECK(!j && strstr(err, sbad[i].why), "snippet xấu %zu: %s", i, err); free(j); }
    put("xau.snippet", "return { generator = function() while true do end end }");
    j = moc_snippet_run(NULL, outside, "[]", home, "", err, sizeof err); CHECK(!j && strstr(err,"quá lâu"), "generator lặp: %s", err); free(j);
    j = moc_snippet_run(NULL, outside, "không phải json", home, "", err, sizeof err); CHECK(!j, "args hỏng"); free(j);
    /* null giữ chỗ (kể cả ở cuối); tham số phải là mảng */
    put("xau.snippet", "return { generator = function(...) local t = table.pack(...) return ('%d:%s,%s,%s'):format(t.n, tostring(t[1]), tostring(t[2]), tostring(t[3])) end }");
    struct { const char *args, *want; } nulls[] = { {"[null,5,null]","{\"value\":\"3:nil,5,nil\"}"}, {"[]","{\"value\":\"0:nil,nil,nil\"}"}, {"[1,[null,2],null]",NULL}, {" [ 7 ] ","{\"value\":\"1:7,nil,nil\"}"} };
    for(size_t i = 0; i < sizeof nulls/sizeof *nulls; i++){ j = moc_snippet_run(NULL, outside, nulls[i].args, home, "", err, sizeof err); CHECK(j && (nulls[i].want ? !strcmp(j, nulls[i].want) : strstr(j,"\"3:1,table") != NULL), "args %s: %s", nulls[i].args, j ? j : err); free(j); }
    const char *notarr[] = { "{\"a\":1}", "{}", "null", "5", "\"x\"", "[1] 2", "[1", "" };
    for(size_t i = 0; i < sizeof notarr/sizeof *notarr; i++){ j = moc_snippet_run(NULL, outside, notarr[i], home, "", err, sizeof err); CHECK(!j && strstr(err,"mảng"), "không phải mảng %s: %s", notarr[i], j ? j : err); free(j); }
    j = moc_snippet_info(NULL, "/etc/passwd", home, "", err, sizeof err); CHECK(!j && strstr(err,".snippet"), "đuôi: %s", err); free(j);

    /* ---- dựng tài liệu ở luồng khác trong khi script chạy ---- */
    doc_base = doc("main.xui","en",err,sizeof err); CHECK(doc_base != NULL, "%s", err); if(!doc_base) return 1;
    put("ghi.snippet", "return { generator = function(k, n) xui.set('com.demo.cfg', k, n) return n end }"); snprintf(ghi, sizeof ghi, "%s/ghi.snippet", root);
    pthread_t a, b2, w1, w2; pthread_create(&a,NULL,doc_loop,NULL); pthread_create(&b2,NULL,doc_loop,NULL); pthread_create(&w1,NULL,writer,"w1"); pthread_create(&w2,NULL,writer,"w2");
    CHECK(run_in(NULL, pack, "for i = 1, 200 do xui.set('com.demo.cfg','n', i % 90 + 1) end xui.setup('main.xui') assert(xui.get('com.demo.cfg','la') == 'giữ')", out, sizeof out) == 0, "song song: %s", out);
    pthread_join(a,NULL); pthread_join(b2,NULL); pthread_join(w1,NULL); pthread_join(w2,NULL); free(doc_base);
    CHECK(run_in(NULL, NULL, "local g = function(k) return xui.get('com.demo.cfg', k) end assert(g('n') == 21 and g('w1') == 60 and g('w2') == 60 and g('la') == 'giữ', tostring(g('n')) .. ' ' .. tostring(g('w1')) .. ' ' .. tostring(g('w2')))", out, sizeof out) == 0, "không mất lần ghi nào: %s", out);

    if(fails){ printf("XUIAPI: %d lỗi\n", fails); return 1; }
    printf("XUIAPI OK\n"); return 0;
}

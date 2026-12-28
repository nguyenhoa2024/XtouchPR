/* Lua/handbook/handbook.lua + phần C của nó, trong engine thật. Ví dụ lấy từ handbook công khai được kiểm nguyên văn; số đối chiếu khác: RFC 4226/6238, Python (hmac, plistlib, datetime, zipfile).
   Tham số: thư mục tạm, rồi các tệp tests/handbook/*.lua (mỗi tệp chạy như một script riêng; ném lỗi = hỏng). */
#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <time.h>
#include <pthread.h>
#include "Bridge.h"
#include "mlhost.h"
#include "compat/system_host.h"
#include "inputhost.h"
#include "jspdf_cg.h"
static char logs[65536]; static size_t logn;
void moc_host_log(const char*m){ size_t n = strlen(m); if(logn + n + 2 < sizeof logs){ memcpy(logs+logn,m,n); logn += n; logs[logn++] = '\n'; logs[logn] = 0; } }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=750;*h=1334;return 0;}
static atomic_int g_stop, g_pause;
int  moc_host_should_stop(void){return g_stop;}
int  moc_host_should_pause(void){return g_pause;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){
    if(mb<8 || (strcmp(p,"/res/1.png") && strcmp(p,"/2.png"))) return 1;
    *w=2; *h=1; *r=malloc(8); if(!*r) return 1;
    memset(*r,255,8); return 0;
}
/* reads what the encoder of jspdf_cg.h writes: only the first four pixels are kept there */
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){
    char t[200]; double q; int at = 0; if(l<5 || l>=sizeof t || memcmp(d,"\x89PNG ",5)) return 1;
    memcpy(t,d,l); t[l]=0; if(sscanf(t+5,"%d %d %lf %n",w,h,&q,&at)<3 || *w<1 || *h<1 || (size_t)*w * (size_t)*h * 4 > mb) return 1;
    *r=calloc((size_t)*w * (size_t)*h, 4); if(!*r) return 1;
    for(int i=0; i<*w * *h * 4; i++){ unsigned v; if(sscanf(t+5+at+i*2,"%2x",&v)!=1) break; (*r)[i]=(unsigned char)v; } return 0;
}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
/* host giả ghi lại lời gọi */
static char pb_last[4096];
int moc_host_pasteboard_items(const char *op, const char *payload, char **out, char *err, size_t cap){
    (void)err;(void)cap; snprintf(pb_last,sizeof pb_last,"%s %s",op,payload);
    *out = strdup(!strcmp(op,"clear") ? "[{\"type\":\"public.utf8-plain-text\",\"data\":\"eGluAGNow6Bv\"}]" : ""); return 0;
}
int moc_host_encode_jpeg(int w,int h,const unsigned char*rgba,double q,unsigned char**out,size_t*n){ char b[64]; int k = snprintf(b,sizeof b,"JPEG %dx%d %.2f %d",w,h,q,rgba[0]); *out = malloc(64); memcpy(*out,b,(size_t)k); *n = (size_t)k; return 0; }

/* What Vision would have found: the JSON of the environment variable MOC_TEST_CODES (tests/compat/observed_behav3.lua); everything else says no, as without a phone. */
int moc_host_vision(const char *kind,const unsigned char *a,int w,int h,const unsigned char *b,int ow,int oh,const char *o,char **out){
    const char *codes=getenv("MOC_TEST_CODES"); (void)a;(void)w;(void)h;(void)b;(void)ow;(void)oh;(void)o; int ok=codes && *codes && !strcmp(kind,"codes"); *out=strdup(ok?codes:"Vision"); return !ok;
}
int moc_host_qr_decode(int w,int h,const unsigned char *rgba,char *out,size_t cap){
    (void)w; (void)h; (void)rgba; (void)out; (void)cap; return 1;
}
/* A "QR" of 21 cells with one empty cell around it, as Core Image gives it: three corner squares; for "abc" the cells of the real one (level L, mask 7). */
int moc_host_qr_encode(const char *t,int scale,int *w,int *h,unsigned char **out){
    static const char ABC[] = "#######..#.##.########.....#.##.#..#.....##.###.#.##..#.#.###.##.###.#..#.#..#.###.##.###.#.#...#.#.###.##.....#.#..##.#.....########.#.#.#.#######........#####........##.#..##.##...###.##.####...#.##...#..#.###.######.##.##......#...#.#.....#.....#..####.#####...#.#.#...#........##.#...###..########.#....#.#...#.#.....#..#.###.###..##.###.#....#..###.####.###.#.##.#.....#####.###.#.....#...#...##.....#.#....##.#.#..#######.#.###...####.";
    if(scale != 1 || !strcmp(t,"hỏng")) return 1;
    *w = *h = 23; unsigned char *p = malloc(23*23*4); if(!p) return 1; memset(p,255,23*23*4);
    for(int y=0;y<21;y++) for(int x=0;x<21;x++) if(!strcmp(t,"abc") ? ABC[y*21+x] == '#' : (x < 7 && y < 7) || (x >= 14 && y < 7) || (x < 7 && y >= 14)) memset(p + ((y+1)*23+x+1)*4, 0, 3);
    *out = p; return 0;
}
/* The real iOS/VpnControl.c with an imitation of the system (tests/vpnfake.h). What iOS/NetworkHost.swift does: the key out of the spec, "ok" into the answer. */
#define MOC_VPN_FAKE
#include "VpnControl.c"
static char *vpn_answer(const char *kind,const char *spec,void *ctx,int (*cancelled)(void*)){
    char key[200] = ""; const char *k = strstr(spec, strcmp(kind,"vpn_create") ? "\"key\":\"" : "\"dispName\":\"");
    if(k){ k = strchr(k,':') + 2; size_t n = 0; for(; *k && *k != '"' && n < sizeof key - 1; k++){ if(*k == '\\' && k[1]) k++; key[n++] = *k; } }
    char *r = moc_vpn_run(kind, key, NULL, ctx, cancelled), *out = malloc(strlen(r) + 32);
    sprintf(out, "{\"ok\":%s%s%s", strncmp(r,"{\"error\"",8) ? "true" : "false", r[1] == '}' ? "" : ",", r + 1); free(r); return out;
}
/* Wi-Fi giả: nhớ spec cuối; "sai" -> iOS từ chối. */
static char net_last[1024];
int moc_host_network(const char *kind,const char *spec,char **out,void *ctx,int (*cancelled)(void*)){
    snprintf(net_last,sizeof net_last,"%s %s",kind,spec);
    if(!strncmp(kind,"vpn_",4)){ *out = vpn_answer(kind, spec, ctx, cancelled); return 0; }
    /* other applications: "com.tencent.mqq" runs as 501, "com.idle" is installed only; everything is refused while the environment variable is set */
    if(!strncmp(kind,"sys_",4)){
        int mqq = strstr(spec,"com.tencent.mqq") != NULL, idle = strstr(spec,"com.idle") != NULL; const char *r = "{\"ok\":true}";
        if(getenv("SYS_REFUSED")) r = "{\"ok\":false,\"error\":\"refused\"}";
        else if(!strcmp(kind,"sys_apps")) r = "{\"ok\":true,\"list\":[\"com.tencent.mqq\",\"com.idle\",\"com.apple.springboard\"]}";
        else if(!strcmp(kind,"sys_front")) r = "{\"ok\":true,\"bid\":\"com.tencent.mqq\"}";
        else if(!strcmp(kind,"sys_pid")) r = mqq ? "{\"ok\":true,\"pid\":501}" : "{\"ok\":true,\"pid\":0}";
        else if(!strcmp(kind,"sys_run")) r = mqq || idle ? "{\"ok\":true,\"code\":0}" : "{\"ok\":true,\"code\":7}";
        else if(!strcmp(kind,"sys_app")) r = mqq ? "{\"ok\":true,\"name\":\"QQ\",\"bundle\":\"/b/QQ.app\",\"data\":\"/d/qq\",\"groups\":{\"group.qq\":\"/g/qq\"}}" : "{\"ok\":true}";
        else if(!strcmp(kind,"sys_procs")) r = "{\"ok\":true,\"list\":[{\"pid\":501,\"name\":\"QQ\"},{\"pid\":60,\"name\":\"SpringBoard\"}]}";
        else if(!strcmp(kind,"sys_memory")) r = strstr(spec,"501") ? "{\"ok\":true,\"bytes\":104857600}" : "{\"ok\":true}";
        else if(!strcmp(kind,"sys_locked")) r = "{\"ok\":true,\"locked\":false}";
        else if(!strcmp(kind,"sys_switch")) r = "{\"ok\":true,\"on\":true}";
        else if(!strcmp(kind,"sys_wifi")) r = "{\"ok\":true,\"SSID\":\"home\",\"channel\":36,\"hidden\":false}";
        else if(!strcmp(kind,"sys_answer") && strstr(spec,"hid reports")){ char *s = malloc(9000); snprintf(s, 9000, "{\"ok\":true,\"value\":\"%d %s\"}", input_devices, input_reports); *input_reports = 0; *out = s; return 0; }
        else if(!strcmp(kind,"sys_answer") && strstr(spec,"host record")){                 /* the application records (iOS/TouchRecorder.swift): "host record" begins, "host recorded" ends */
            char *got = strstr(spec,"host recorded") ? moc_record_end() : NULL, *s = malloc(9000); int n = snprintf(s, 9000, "{\"ok\":true,\"value\":\"%d ", got ? 0 : moc_record_begin(1));
            for(const char *p = got ? got : ""; *p && n < 8990; p++) if(*p != '"' && *p != '\n') s[n++] = *p;
            strcpy(s + n, "\"}"); free(got); *out = s; return 0; }
        else if(!strcmp(kind,"sys_answer")) r = strstr(spec,"SerialNumber") ? "{\"ok\":true,\"value\":\"F17\"}" : "{\"ok\":true}";
        *out = strdup(r); return 0;
    }
    if(!strcmp(kind,"input_observe")){                                       /* ui_element.observe: watchers by number; what "arrives" is the list in ax_events.json, taken once; every change is noted in ax_asked.txt */
        static int made, open_[64]; const char *at = strstr(spec,"\"id\":"); int id = at ? atoi(at + 5) : 0, live = id > 0 && id < 64 && open_[id];
        if(strstr(spec,"\"op\":\"open\"")){
            FILE *no = fopen("ax_noobserver", "rb"); if(no){ fclose(no); *out = strdup("{\"ok\":false,\"error\":\"ui_element.observe: this iOS gives no accessibility observer\"}"); return 0; }
            if(made >= 63){ *out = strdup("{\"ok\":false,\"error\":\"too many\"}"); return 0; }
            char b[64]; open_[++made] = 1; snprintf(b, sizeof b, "{\"ok\":true,\"id\":%d}", made); *out = strdup(b); return 0;
        }
        if(strstr(spec,"\"op\":\"add\"") || strstr(spec,"\"op\":\"remove\"")){
            FILE *log = fopen("ax_asked.txt", "ab"); if(log){ fprintf(log, "%s\n", spec); fclose(log); }
            *out = strdup(live ? "{\"ok\":true,\"code\":0}" : "{\"ok\":true,\"code\":-25203}"); return 0;
        }
        if(strstr(spec,"\"op\":\"take\"")){
            FILE *f = live ? fopen("ax_events.json", "rb") : NULL;
            if(!f){ *out = strdup(live ? "{\"ok\":true,\"running\":true,\"json\":\"[]\"}" : "{\"ok\":true,\"running\":false,\"json\":\"[]\"}"); return 0; }
            char *s = malloc(1 << 18), *o = s; int c; o += sprintf(o, "{\"ok\":true,\"running\":true,\"json\":\"");
            while((c = fgetc(f)) != EOF && o - s < (1 << 18) - 16){ if(c == '"' || c == '\\') *o++ = '\\'; if(c >= 32) *o++ = (char)c; }
            fclose(f); remove("ax_events.json"); strcpy(o, "\"}"); *out = s; return 0;
        }
        if(live && strstr(spec,"\"op\":\"close\"")) open_[id] = 0;
        *out = strdup("{\"ok\":true}"); return 0;
    }
    if(!strcmp(kind,"input_springboard")){ FILE *f = fopen("ax_springboard.json", "rb"); char b[200] = ""; if(f){ size_t n = fread(b, 1, sizeof b - 1, f); b[n] = 0; fclose(f); } *out = strdup(f ? b : "{\"ok\":false,\"error\":\"none\"}"); return 0; }
    if(!strcmp(kind,"input_elements")){                                      /* a page with a title, a text field, a switch that is on, a slider at half, two equal buttons and one below the screen */
#define WIFI "{\"text\":\"Wi-Fi\",\"value\":\"1\",\"x\":0,\"y\":240,\"width\":750,\"height\":80,\"centerPoint\":{\"x\":375,\"y\":280},\"traits\":9007199254740993,\"traitsDescription\":[\"Button\",\"Toggle\"],\"isVisible\":true}"
        static const char LIST[] = "{\"text\":\"Title\",\"x\":10,\"y\":40,\"width\":300,\"height\":60,\"centerPoint\":{\"x\":160,\"y\":70},\"traits\":65600,\"traitsDescription\":[\"StaticText\",\"Header\"],\"isVisible\":true,\"bundleId\":\"com.a\"},"
            "{\"text\":\"Search\",\"x\":10,\"y\":140,\"width\":300,\"height\":60,\"centerPoint\":{\"x\":160,\"y\":170},\"traits\":2359296,\"traitsDescription\":[\"TextEntry\",\"IsEditing\"],\"hasTextEntry\":true,\"isVisible\":true},"
            WIFI ","
            "{\"text\":\"Volume\",\"value\":\"50%%\",\"x\":0,\"y\":340,\"width\":750,\"height\":80,\"centerPoint\":{\"x\":375,\"y\":380},\"traits\":4096,\"traitsDescription\":[\"Adjustable\"],\"isVisible\":true},"
            "{\"text\":\"Next\",\"x\":0,\"y\":440,\"width\":100,\"height\":80,\"centerPoint\":{\"x\":50,\"y\":480},\"traits\":1,\"traitsDescription\":[\"Button\"],\"isVisible\":true,\"children\":[{\"text\":\"Next\",\"x\":0,\"y\":440,\"width\":50,\"height\":80,\"centerPoint\":{\"x\":25,\"y\":480},\"traits\":1,\"traitsDescription\":[\"Button\"],\"isVisible\":true}]},"
            "{\"text\":\"Below\",\"x\":0,\"y\":2440,\"width\":100,\"height\":80,\"centerPoint\":{\"x\":50,\"y\":2480},\"traits\":1,\"traitsDescription\":[\"Button\"],\"isVisible\":false}";
        if(strstr(spec,"\"pid\":1,") || strstr(spec,"\"pid\":1}")){ *out = strdup("{\"ok\":false,\"error\":\"none\"}"); return 0; }
        {   /* tests/compat/observed_uielem.lua feeds its own trees: ax_tree.json (the list of an application), ax_at.json (the element at a place); every question is noted in ax_asked.txt */
            FILE *f = fopen("ax_tree.json", "rb");
            if(f){
                FILE *log = fopen("ax_asked.txt", "ab"); if(log){ fprintf(log, "%s\n", spec); fclose(log); }
                if(strstr(spec,"\"x\":")){ fclose(f); f = fopen("ax_at.json", "rb"); }
                if(!f || strstr(spec,"\"pid\":99999")){ if(f) fclose(f); *out = strdup("{\"ok\":false,\"error\":\"none\"}"); return 0; }
                char *s = malloc(1 << 20), *o = s; int c; o += sprintf(o, "{\"ok\":true,\"json\":\"");
                while((c = fgetc(f)) != EOF && o - s < (1 << 20) - 16){ if(c == '"' || c == '\\') *o++ = '\\'; if(c >= 32) *o++ = (char)c; }
                fclose(f); strcpy(o, "\"}"); *out = s; return 0;
            }
        }
        const char *from = strstr(spec,"\"x\":") ? WIFI : LIST;                                /* at a place: the whole element that is there */ int hits = strstr(spec,"\"hits\":true") != NULL, hidden = strstr(spec,"\"no_visible\":true") != NULL;
        char *s = malloc(sizeof LIST * 4), *o = s; o += sprintf(o, "{\"ok\":true,\"json\":\"[");                       /* like the host: the list is a text inside the answer */
        for(const char *p = from; *p; p++){
            if(hidden && !strncmp(p, ",\"isVisible\":", 13)){ p += strcspn(p + 1, ",}"); continue; }
            if(hits && !strncmp(p, "\"centerPoint\":", 14)){ int n = (int)(strchr(p,'}') - p) - 13, y = atoi(strstr(p,"\"y\":") + 4); for(const char *q = "\"hitVerified\":true,\"canHit\":"; *q; q++){ if(*q == '"') *o++ = '\\'; *o++ = *q; } o += sprintf(o, "%s,\\\"hitTestPoint\\\":", y < 1334 ? "true" : "false"); for(int i = 0; i < n; i++){ if(p[14+i] == '"') *o++ = '\\'; *o++ = p[14+i]; } *o++ = ','; }
            if(*p == '%' && p[1] == '%') continue;
            if(*p == '"') *o++ = '\\';
            *o++ = *p;
        }
        strcpy(o, "]\"}");
        *out = s; return 0;
    }
    *out = strdup(strstr(spec,"sai") ? "{\"ok\":false,\"error\":\"từ chối\"}" : !strcmp(kind,"wifi_info") ? "{\"ok\":true,\"SSID\":\"nhà\"}" : "{\"ok\":true}"); return 0;
}
static char contacts[2048];
int moc_host_contacts_add(const char *list,char *err,size_t cap){ snprintf(contacts,sizeof contacts,"%s",list); if(strstr(list,"lỗi")){ snprintf(err,cap,"đầy"); return 1; } return 0; }
int moc_host_contacts_remove_all(char *err,size_t cap){ snprintf(err,cap,"từ chối"); return 1; }
static int fails;
static void run(int line, const char *code, int want_rc, const char *want){
    char out[4096]; int rc = moc_auto_run(code, out, sizeof out);
    if(rc != want_rc || (want && !strstr(out,want))){ fails++; printf("FAIL %d: rc=%d %s\n", line, rc, out); }
}
#define OK(code) run(__LINE__, code, 0, NULL)
/* âm thanh, đèn, nguồn sự kiện: đếm bật/tắt để kiểm engine trả lại đúng trạng thái khi script xong */
static int out_torch, out_sound, out_events, torch_stuck;
int moc_host_device_action(const char *key, double arg, char **err){ if(strcmp(key,"flash")) return 0; if(torch_stuck && !arg){ torch_stuck--; if(err) *err = strdup("đèn bận"); return 1; } out_torch = arg != 0; return 0; }
int moc_host_play_file(const char *path, int loops, char **err){ (void)path; (void)loops; (void)err; out_sound = 1; return 0; }
int moc_host_stop_sound(void){ out_sound = 0; return 0; }
int moc_host_event_source(const char *name){ out_events = name != NULL; return 0; }
static void quiet(int line){ if(input_devices || input_seen){ fails++; printf("FAIL %d: input still watched (%d) or virtual devices open (%d) after the script\n", line, input_seen != NULL, input_devices); input_devices = 0; input_seen = NULL; } if(out_torch || out_sound || out_events){ fails++; printf("FAIL %d: còn bật sau khi script xong: đèn %d, âm thanh %d, sự kiện %d\n", line, out_torch, out_sound, out_events); out_torch = out_sound = out_events = 0; } }
static void *stopper(void *a){ usleep(*(int*)a * 1000); g_stop = 1; return NULL; }
static void *pauser(void *a){ (void)a; usleep(100000); g_pause = 1; usleep(600000); g_pause = 0; return NULL; }
int main(int argc, char **argv){
    if(argc < 2) return 2;
    static char lua[320][262144]; int files = argc - 2; if(files > 320){ printf("too many files\n"); return 2; }
    for(int i=0;i<files;i++){ FILE *f = fopen(argv[i+2],"rb"); if(!f) return 2; size_t n = fread(lua[i],1,sizeof lua[i] - 1,f); fclose(f); if(!n || n == sizeof lua[i] - 1) return 2; }
    if(chdir(argv[1])) return 2;
    char pre[1024]; snprintf(pre,sizeof pre,"%s",argv[1]); setenv("HB_DIR",pre,1);
    { char home[1100]; snprintf(home,sizeof home,"%s/home",argv[1]); mkdir(home,0755); setenv("MOC_STUB_DATA",home,1); }
#if !defined HB_ORT && !defined HB_FILES                                    /* HB_FILES: only the files given (tests/cvoracle/engine.sh); tests/ort-real.sh: chỉ chạy các tệp được đưa vào */
    /* HTTP. Results as the original engine 1.3.8 gave them (2026-12-23), where they differ from the handbook: a failure is -1, "", text; head has a third value "";
       httpGet/httpPost give "" on failure; a missing upload_file is an argument error. */
    OK("local u='test://echo' local f='test://fail'\n"
       "for _,v in ipairs{'get','post','put','delete','head'} do local fn=http[v] local r=table.pack(fn{url=u,headers={Cookie='a=b'}})\n"
       "assert(r.n==3 and r[1]==200 and json.decode(r[2]).Cookie=='a=b')\n"
       "local c,h,b,e=fn{url=f} assert(c==-1 and h=='' and type(b)=='string' and b~='' and e==nil) end\n"
       "for _,v in ipairs{'patch','options','trace','mkcol','copy','move','lock','unlock','propfind','proppatch'} do assert(select(3,http[v](u,5,{A='1'},'BODY'))==v:upper()..'|BODY') end\n"
       "assert(http.get(u,0)==-1 and select('#',http.get(u,-1))==3 and select(2,http.get(u,0))==nil)\n"
       "for _,c in ipairs{{nil,nil,'bad argument #1(session) to \\'http.get\\' (http_session_object expected, got nil)'},{u,'x','bad argument #2(timeout) to \\'http.get\\' (opt.number expected, got string)'},{{},nil,'bad argument #1 to field \\'get\\' (field `url` must be a string)'}} do local ok,e=pcall(http.get,c[1],c[2]) assert(not ok and e:find(c[3],1,true),e) end\n"
       "assert(select('#',httpGet(u,3))==1 and httpGet(u,3)=='GET|' and httpPost(u,'text',3)=='POST|text')\n"
       "for _,r in ipairs{{httpGet(f,1)},{httpPost(f,'',1)}} do assert(r[1]=='' and r[2]==nil) end");
    OK("local u='test://inspect/你好 %20?x=1&y=%xx#z' local c,h,b=http.get{url=u,params={a='1&2'}}\n"
       "assert(next(json.decode(h))==nil and b=='10|test://inspect/%E4%BD%A0%E5%A5%BD%20%20?x=1&y=%25xx&a=1%262#z',b)\n"
       "assert(select(3,http.get(u,1.5,nil,true))=='1.5|'..u and select(3,http.post(u,2,nil,'',true))=='2|'..u)");
    OK("local u='test://echo' local p=file.currentdir()..'/upload' assert(file.write(p,'ab\\0c'))\n"
       "for _,v in ipairs{'delete','post','put'} do local fn=http[v] local prefix=v:upper()..'|' local c,h,b=fn(u,10,nil,{a='1&2'})\n"
       "assert(b==prefix..'a=1%262' and json.decode(h)['Content-Type']=='application/x-www-form-urlencoded')\n"
       "local o={url=u,multipart={key='value'},data='hello',json={n=4},upload_file=p} c,h,b=fn(o)\n"
       "local boundary=json.decode(h)['Content-Type']:match('boundary=(.+)') assert(boundary and b==prefix..'--'..boundary..'\\r\\nContent-Disposition: form-data; name=\"key\"\\r\\n\\r\\nvalue\\r\\n--'..boundary..'--\\r\\n')\n"
       "o.multipart=nil assert(select(3,fn(o))==prefix..'hello') o.data=nil c,h,b=fn(o) assert(json.decode(h)['Content-Type']=='application/json' and b==prefix..'{\\n  \"n\" : 4\\n}')\n"
       "o.json=nil assert(select(3,fn(o))==prefix..'ab\\0c') o.upload_file=p..'.missing' local ok,e=pcall(fn,o) assert(not ok and e:find('field `upload_file` must be a valid file path',1,true)) end\n"
       "local c,h,b=http.get{url=u,download_file=p} assert(b==p and file.read(p)=='GET|')");
    OK("local co=coroutine.running() local calls=0 local function progress(t) calls=calls+1 assert(coroutine.running()==co)\n"
       "for _,k in ipairs{'sent','received','expected_to_send','expected_to_receive'} do assert(type(t['count_of_bytes_'..k])=='number') end end\n"
       "assert(http.post{url='test://echo',data='x',progress=progress,progress_interval_ms=60000}==200 and calls==0)");
    run(__LINE__, "thread.dispatch(function() error('in a task') end) for i = 1, 3 do pcall(sys.msleep, 5) end error('not reached')", 1, "in a task");      /* no pcall of the script catches it */
    run(__LINE__, "thread.dispatch(function() error(setmetatable({}, { __tostring = function() return 'as text' end })) end) sys.msleep(20)", 1, "as text");
    logn = 0; run(__LINE__, "register_atexit('a', function() thread.dispatch(function() error('too late') end) sys.msleep(30) end)", 0, ""); if(!strstr(logs,"too late")){ fails++; printf("FAIL atexit: a task's error is not in the log: %s\n", logs); }
    run(__LINE__, "thread.dispatch(function() sys.msleep(5) error('after the end') end)", 1, "after the end");
    OK("assert(http.get{url='test://echo',progress=function() error('progress error') end}==200) assert(http.get{url='test://echo',progress=5}==200)");       /* as in the original: an error in it is no error of the request */
    /* chuỗi */
    OK("local function eq(a, b, n) assert(a == b, (n or '') .. ' ' .. tostring(a) .. ' ~= ' .. tostring(b)) end\n"
       "eq(string.lpad('ff', 6, '0'), '0000ff') eq(string.lpad('100', 6, '0'), '000100') eq(string.lpad('1234', 6, '0'), '001234') eq(string.lpad('123', 6, 'xy'), 'xyx123')\n"
       "eq(string.rpad('ff', 6, '0'), 'ff0000') eq(string.rpad('100', 6, '0'), '100000') eq(string.rpad('1234', 6, '0'), '123400') eq(string.rpad('123', 6, 'xy'), '123xyx')\n"
       "eq(string.lpad('abc', 5), '  abc') eq(string.rpad('abc', 2, '0'), 'abc') eq(('7'):lpad(3, '0'), '007') eq(string.lpad('a', 5, ''), 'a') assert(not pcall(string.lpad, {}, 5)) assert(not pcall(string.lpad, 'a', 1e12))\n"
       "local b = '\\xEF\\xBB\\xBFXXTouch' eq(#b, 10) eq(string.strip_utf8_bom(b), 'XXTouch') eq(string.strip_utf8_bom('x'), 'x')\n"
       "eq(string.hmac_sha1('hello world', 'secret'), '03376ee7ad7bbfceee98660439a4d8b125122a5a') eq(string.hmac_sha256('hello world', 'secret'), '734cc62f32841568f45715aeb9f4d7891324e6d948e4c6c60c0621cdac48623a')\n"
       "eq(string.encode_uri('https://www.example.com/测试'), 'https://www.example.com/%E6%B5%8B%E8%AF%95') eq(string.decode_uri('https://www.example.com/%E6%B5%8B%E8%AF%95'), 'https://www.example.com/测试')\n"
       "eq(string.decode_uri_component('https://www.example.com/%E6%B5%8B%E8%AF%95'), 'https://www.example.com/测试') eq(string.encode_uri('a b?x=1&y=#z\"'), 'a%20b?x=1&y=#z%22') eq(string.decode_uri('%41%2F%3f%20'), 'A%2F%3f ') eq(string.decode_uri_component('%2F%zz%'), '/%zz%')\n"
       "for _, s in ipairs{'', 'a/b c', 'ệ😀%', ';,/?:@&=+$#'} do eq(string.decode_uri(string.encode_uri(s)), s) eq(string.decode_uri_component(string.encode_uri_component(s)), s) end");
    OK("local function eq(a, b) assert(a == b, a) end eq(crypto.digest('sha512', ('a'):rep(0)), 'cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e') eq(crypto.digest('sha512', ('abc'):rep(1)), 'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f') eq(crypto.digest('sha512', ('x'):rep(111)), '9a2a120825c2319867758ec277924f6faa254968bf752046dacdd948d8ad299b10359fd04bfd7d3810b5fa1b16a294236138baff981cbb85248478053ac4d3dd') eq(crypto.digest('sha512', ('x'):rep(112)), 'a3722b515ef40c910f2419f6e0da8ca51d410114ce6272faae64045f9e9f630e7fa8dd5a3243c9860b899d148c3da4bc0f9e07454542604d030bb55531fe0d5b') eq(crypto.digest('sha512', ('x'):rep(127)), '1d5a8893e7b7ed83d485d26f88cfb846f3760279916976fe538e539fc16f7cd19ba3e1c2cd5fda78749a74205755cdf694e8fa90b2bfed8815f406af76c1d7bf') eq(crypto.digest('sha512', ('x'):rep(128)), 'e2e22f8422b54b06e35c3ea30a383d1de7a8fbc27992923074103117020d8dd7024c3ecf7d6d1a15a6de5a75ff32fb486b9e8ced4c02ffe05822bf2cb734d0e0') eq(crypto.digest('sha512', ('y'):rep(1000)), '73dd02355138a49153201b1c323b18a1f3f4dffd65431a994e7a26fc834a69f4fd97174c97fa44416c0490ad418a7a87c106c3a008860189891e73a74f9a1fd8') ");
    /* đường dẫn */
    OK("local p = file.path local function eq(a, b) assert(a == b, tostring(a) .. ' ~= ' .. tostring(b)) end\n"
       "eq(p.add_component('/usr/local', 'bin'), '/usr/local/bin') eq(p.add_component('/', 'tmp'), '/tmp') eq(p.add_component('a//', '/b'), 'a/b')\n"
       "eq(p.add_extension('/path/to/file', 'txt'), '/path/to/file.txt') eq(p.add_extension('/path/to/file.tar', 'gz'), '/path/to/file.tar.gz') eq(p.add_extension('/path/to/file.txt', 'bak'), '/path/to/file.txt.bak') eq(p.add_extension('/path/to/file', '.txt'), '/path/to/file..txt')\n"
       "eq(table.concat(p.components('/usr/local/bin'), '|'), '/|usr|local|bin') eq(table.concat(p.components('a//b/'), '|'), 'a|b|/')\n"
       "eq(p.extension('/path/to/file.txt'), 'txt') eq(p.extension('/path/to/archive.tar.gz'), 'gz') eq(p.extension('/path/to/file'), '') eq(p.extension('/a/.bashrc'), '') eq(p.extension('/a.b/c'), '')\n"
       "eq(p.last_component('/usr/local/bin'), 'bin') eq(p.last_component('/'), '/') eq(p.normalize('/usr/local/../bin/./script'), '/usr/bin/script') eq(p.normalize('//tmp///file/'), '/tmp/file') eq(p.normalize('/../a'), '/a') eq(p.normalize('../a/..'), '../a/..') eq(p.normalize('a/..'), 'a/..')\n"
       "eq(p.remove_extension('/path/to/file.txt'), '/path/to/file') eq(p.remove_extension('/path/to/archive.tar.gz'), '/path/to/archive.tar') eq(p.remove_extension('/path/to/file'), '/path/to/file')\n"
       "eq(p.remove_last_component('/usr/local/bin'), '/usr/local') eq(p.remove_last_component('/usr'), '/') eq(p.remove_last_component('/'), '/')\n"
       "for _, f in ipairs{'components', 'extension', 'last_component', 'normalize', 'remove_extension', 'remove_last_component', 'resolve_symlinks'} do local a = p[f]('') assert(a == '' or f == 'components' and #a == 0, f) assert(not pcall(p[f], nil), f) end\n"
       "eq(p.add_extension('/a', ''), '/a') assert(p.add_extension('/a', 'x/y') == nil) eq(p.add_component('/a', ''), '/a')");
    /* tệp */
    OK("local d = file.currentdir() assert(file.mkdir_p(d .. '/a/b/c') and file.mkdir_p(d .. '/a/b/c')) assert(file.writes(d .. '/a/t.txt', 'xin chào')) assert(file.link('t.txt', d .. '/a/lk', true)) assert(file.link(d .. '/a/t.txt', d .. '/a/hard'))\n"
       "local at = file.attrs(d .. '/a/lk') assert(at.mode == 'file' and at.size == #'xin chào' and at.nlink == 2 and at.target == nil and at.permissions:match('^rw[%-x]'), json.encode(at)) local l = file.lattrs(d .. '/a/lk') assert(l.mode == 'link' and l.target == 't.txt')\n"
       "assert(file.attrs(d .. '/a', 'mode') == 'directory' and #file.attrs(d .. '/a', 'permissions') == 9) local t = {x = 1} assert(file.attrs(d .. '/a', t) == t and t.x == 1 and t.mode == 'directory') local n, e = file.attrs(d .. '/khong') assert(n == nil and type(e) == 'string')\n"
       "assert(file.mkdir_p(d .. '/m', 501, 501, '0750') and file.attrs(d .. '/m', 'permissions') == 'rwxr-x---') assert(file.mkdir_p(d .. '/m2') and file.attrs(d .. '/m2', 'permissions') == 'rwxrwxrwx') assert(not file.mkdir_p(d .. '/a/t.txt/x') and not file.mkdir_p('') and not file.mkdir_p(d .. '/m3', 1, 1, 'xyz'))\n"
       "assert(file.path.resolve_symlinks(d .. '/a/lk') == sys.realpath(d) .. '/a/t.txt') assert(file.path.resolve_symlinks(d .. '/a/b/../lk') == sys.realpath(d) .. '/a/t.txt') assert(file.path.resolve_symlinks(d .. '/a/moi/x') == sys.realpath(d) .. '/a/moi/x')\n"
       "assert(file.chdir('a') and file.currentdir() == d .. '/a' and file.exists('t.txt')) local ok, err = file.chdir('khong-co') assert(not ok and type(err) == 'string') assert(require('lfs').chdir('b'))");
    { char now[1024]; if(!getcwd(now,sizeof now) || strcmp(now,argv[1])){ fails++; printf("FAIL: thư mục làm việc không được trả lại sau script: %s\n", now); } }
    /* zip (backend STORE của hoststub): đủ mục, tên trong zip, lỗi không để lại tệp dở */
    OK("local d = file.currentdir() assert(file.writes(d .. '/a/b/hai.bin', '\\0\\1\\2')) assert(file.zip(d .. '/z1.zip', d .. '/a')) assert(file.unzip(d .. '/z1.zip', d .. '/ra/sau')) assert(file.reads(d .. '/ra/sau/a/t.txt') == 'xin chào' and file.reads(d .. '/ra/sau/a/b/hai.bin') == '\\0\\1\\2' and file.reads(d .. '/ra/sau/a/lk') == 'xin chào')\n"
       "assert(file.zip(d .. '/z2.zip', {{d .. '/a/t.txt', 'x/y.txt'}})) assert(file.unzip(d .. '/z2.zip', d .. '/ra2') and file.reads(d .. '/ra2/x/y.txt') == 'xin chào')\n"
       "assert(file.zip(d .. '/z2.zip', {{d .. '/khong', 'a'}, {d .. '/a/t.txt'}}) and file.unzip(d .. '/z2.zip', d .. '/ra3') and file.reads(d .. '/ra3/t.txt') == 'xin chào' and #file.list(d .. '/ra3') == 1 and not file.exists(d .. '/z2.zip.moc-tmp'))\n"
       "local ok, e = file.unzip(d .. '/khong.zip', d .. '/x') assert(ok == false and type(e) == 'string')");
    /* ngày giờ */
    OK("local u = utils local function eq(a, b) assert(a == b, tostring(a) .. ' ~= ' .. tostring(b)) end\n"
       "eq(u.date_from_rfc1123('Mon, 09 Jun 2025 17:40:00 GMT'), 1749490800.0) eq(u.date_from_rfc3339('2025-06-09T17:40:00.000Z'), 1749490800.0) eq(u.date_to_rfc1123(1749490800), 'Mon, 09 Jun 2025 17:40:00 GMT') eq(u.date_to_rfc3339(1749490800), '2025-06-09T17:40:00.000Z')\n"
       "eq(math.type(u.date_from_rfc3339('2025-06-09T17:40:00Z')), 'float') eq(u.date_from_rfc3339('2025-06-10T00:40:00.5+07:00'), 1749490800.5) eq(u.date_from_rfc1123('Mon, 9 Jun 2025 17:40:0 GMT'), 1749490800.0) eq(u.date_from_rfc1123('Mon, 9 Jun 2025 13:40:00 EDT'), nil) eq(u.date_from_rfc1123('09 Jun 2025 17:40 +0000'), nil)\n"
       "eq(u.date_to_rfc3339(-0.5), '1969-12-31T23:59:59.500Z') eq(u.date_to_rfc1123(951782400), 'Tue, 29 Feb 2000 00:00:00 GMT') eq(u.date_from_rfc3339('2023-02-29T00:00:00Z'), nil) eq(u.date_from_rfc3339('xx'), nil) eq(u.date_from_rfc1123(''), nil) assert(not pcall(u.date_to_rfc3339, 'x')) eq(u.date_to_rfc3339(1e300), '')\n"
       "math.randomseed(7) for _ = 1, 3000 do local t = math.random(-12219292800, 253402300799) eq(u.date_from_rfc3339(u.date_to_rfc3339(t)), t + 0.0) eq(u.date_from_rfc1123(u.date_to_rfc1123(t)), t + 0.0) eq(u.date_to_rfc3339(t):sub(1, 19), os.date('!%Y-%m-%dT%H:%M:%S', t):gsub('^%s*(%d+)', function(y) return ('%04d'):format(y) end)) end\n"
       "local a, e = u.date_to_format('yyyy', 0) assert(a == nil and type(e) == 'string')");
    /* mã một lần: vectơ của RFC 4226 phụ lục D và RFC 6238 phụ lục B */
    OK("local function b32(s) local A, acc, n, o = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567', 0, 0, {} for i = 1, #s do acc = (acc << 8 | s:byte(i)) & 0xFFFFFFFF n = n + 8 while n >= 5 do n = n - 5 local v = acc >> n & 31 o[#o + 1] = A:sub(v + 1, v + 1) end end if n > 0 then local v = acc << (5 - n) & 31 o[#o + 1] = A:sub(v + 1, v + 1) end return table.concat(o) end\n"
       "local k = '12345678901234567890' local h = 'otpauth://hotp/D:a?issuer=D&secret=' .. b32(k) for i, c in ipairs{'755224', '287082', '359152', '969429', '338314', '254676', '287922', '162583', '399871', '520489'} do assert(utils.hotp_counter(i - 1, h) == c, i) assert(i == 1 or utils.hotp_next(h) == c, 'next ' .. i) end\n"
       "local K = {SHA1 = k, SHA256 = k .. k:sub(1, 12), SHA512 = k .. k .. k .. k:sub(1, 4)} for _, r in ipairs{{59, '94287082', '46119246', '90693936'}, {1111111109, '07081804', '68084774', '25091201'}, {1111111111, '14050471', '67062674', '99943326'}, {1234567890, '89005924', '91819424', '93441116'}, {2000000000, '69279037', '90698825', '38618901'}, {20000000000, '65353130', '77737706', '47863826'}} do\n"
       " for i, a in ipairs{'SHA1', 'SHA256', 'SHA512'} do assert(utils.totp_next(r[1], 'otpauth://totp/x?digits=8&period=30&algorithm=' .. a .. '&secret=' .. b32(K[a])) == r[i + 1], a .. r[1]) end end\n"
       "local url = 'otpauth://totp/Demo:alice?secret=JBSWY3DPEHPK3PXP&issuer=Demo&digits=6&period=30&algorithm=SHA1' assert(utils.totp_next(-1, url) == utils.totp_next(os.time(), url) or utils.totp_next(-1, url)) assert(utils.totp_next(59, 'otpauth://totp/x', b32(k)) == '287082')\n"
       "for _, bad in ipairs{{'otpauth://hotp/x?secret=' .. b32(k)}, {'otpauth://totp/x'}, {'otpauth://totp/x?secret=1'}, {5}} do local c, e = utils.totp_next(1, bad[1]) assert(c == nil and type(e) == 'string', bad[1]) end assert(utils.totp_next(59, url .. '&digits=99&algorithm=MD5&period=0') == utils.totp_next(59, url)) assert(utils.hotp_counter(-1, h) == '755224' and utils.hotp_next('otpauth://hotp/x?counter=9&secret=' .. b32(k)) == '287082')");
    /* plist */
    OK("local j = plist.load([[\n{\n    arr = (\n        46,\n        99,\n        7,\n    );\n    dict = {\n        a = 55;\n        b = 65;\n        c = 9;\n    };\n}\n]]) assert(j.arr[1] == '46' and j.dict.c == '9')\n"
       "local tab = {arr = {46, 99, 7}, dict = {a = 55, b = 65, c = 9}, s = 'xin \"chào\"\\n', t = true, e = {}} for _, f in ipairs{'XML', 'binary', 'openstep', 'xml'} do local s = assert(plist.dump(tab, f), f) local b = assert(plist.load(s), f .. s) assert(tonumber(b.arr[2]) == 99 and tonumber(b.dict.b) == 65 and b.s == tab.s, f) end\n"
       "assert(plist.dump(tab):find('<?xml', 1, true) and plist.dump(tab, 'binary'):sub(1, 8) == 'bplist00') assert(plist.load('rác {{{') == nil and plist.load('') == nil and not pcall(plist.load, nil) and not pcall(plist.dump, 5) and not pcall(plist.dump, {}, 'json'))\n"
       "local x = [[<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>d</key><date>2025-06-09T17:40:00Z</date><key>b</key><data>AAEC</data><key>i</key><integer>7</integer><key>r</key><real>0.5</real><key>t</key><true/><key>rong</key><array/></dict></plist>]]\n"
       "local bin = assert(plist.data_convert(x, 'binary')) local back = assert(plist.data_convert(bin, 'XML')) for _, w in ipairs{'<date>2025%-06%-09T17:40:00Z</date>', '<data>%s*AAEC%s*</data>', '<integer>7</integer>', '<real>0%.5</real>', '<true/>', '<array/>'} do assert(back:find(w), w .. back) end assert(plist.data_convert('rác') == nil)\n"
       "local o = plist.load('/* chú thích */ { \"khoá \\\\U1ec7 \\\\\"x\\\\\"\" = <0a 0B>; // hết\\n l = (); m = \"\\\\Ud83d\\\\Ude00\"; }') assert(o['khoá ệ \"x\"'] == '\\10\\11' and #o.l == 0 and o.m == '😀')\n"
       "file.writes(file.currentdir() .. '/p.bin', bin) file.writes(file.currentdir() .. '/p.xml', back)");
    /* biểu mẫu, đường dẫn jailbreak, xoay toạ độ, thời gian chạy, tên chưa hỗ trợ */
    OK("assert(http.table_to_form_urlencoded{num = 1, str = '你好', arr = {12, 34, '好'}} == 'arr%5B0%5D=12&arr%5B1%5D=34&arr%5B2%5D=%E5%A5%BD&num=1&str=%E4%BD%A0%E5%A5%BD') assert(http.table_to_form_urlencoded{a = {b = {c = 1}}} == 'a%5Bb%5D%5Bc%5D=1') assert(jbroot('/x') == '/x' and rootfs('/x') == '/x')\n"
       "for o = 0, 3 do for _, p in ipairs{{100, 200}, {0, 0}, {749, 1333}} do local x, y = screen.rotate_xy(p[1], p[2], o) x, y = screen.unrotate_xy(x, y, o) assert(x == p[1] and y == p[2] and math.type(x) == 'integer', o) end end assert(screen.unrotate_xy(1, 2, 4) == screen.unrotate_xy(1, 2, 3) and not pcall(screen.unrotate_xy, 1, 2))\n"
       "local t = get_elapsed_ms() sys.msleep(30) t = get_elapsed_ms() - t assert(t >= 29.97 and t < 5000, t)\n"      /* msleep leaves out a last sleep of under 0.02 ms: 29.992 was seen */
        "");
    /* bộ nhớ tạm */
    OK("local c = pasteboard.clear() assert(#c == 1 and c[1].type == 'public.utf8-plain-text' and c[1].data == 'xin\\0chào') assert(pasteboard.write_items({['public.png'] = '\\0\\255'}, {local_only = true, expiration_date = 5})) assert(not pasteboard.write_items({{}}) and not pasteboard.write_items({{a = 5}}))");
    if(!strstr(pb_last,"\"AP8=\"") || !strstr(pb_last,"\"local_only\":true") || !strstr(pb_last,"\"items\":[{")){ fails++; printf("FAIL pasteboard: %s\n", pb_last); }
    OK(
        "assert(require('image.cv')~=cv and require('image.cv')==require('image.cv') and require('image')==image and require('screen')==screen)\n"
        "local a=image.new(201,201) assert(select('#',a:qr_decode())==1 and a:qr_decode()==nil)\n"
        "assert(a:crop():width()==201 and a:crop(100,100,200,200):height()==101 and a:crop(200,200):width()==1)\n"
        "assert(#a:find_color({find_all=true,{0,0,0}})==100)\n"
        "assert(#a:find_color({find_all=true,max_results=1000,{0,0,0}})==1000)\n"
        "local b=image.new(3,1):set_color(0,0,0x090909):set_color(2,0,0)\n"
        "local p=image.new(1,1):set_color(0,0,0)\n"
        "assert(b:find_image(p)==2 and b:find_image(p,95,0,0,0,0)==2 and b:crop(0,0,0,0):find_image(p)==0)\n"      /* alpha is a fourth channel: a transparent pixel is not black */
        "local hits=b:find_image(p,{find_all=true,confidence_threshold=99,downscale=0.5})\n"
        "assert(#hits==2 and hits[1].x==2 and hits[2].x==0 and hits[1].y==0 and hits[1].confidence==100)\n"
        "local m=image.new(2,1):set_color(0,0,0xffffff)\n"
        "local t=b:crop(0,0,1,0):set_color(1,0,0xffffff)\n"
        "assert(#b:find_image(t,{find_all=true})==0 and b:find_image(t,{mask=m,confidence_threshold=100})==0)\n"
        "assert(not pcall(b.find_image,b,t,{mask=p}))\n"
        "assert(b:copy():binaryzation({csim_mode=true,csim_algorithm=1,{0x300000,90}}):get_color(1,0)==0xffffff)\n"
        "assert(b:copy():binaryzation({csim_mode=true,csim_algorithm=2,{0x300000,90}}):get_color(1,0)==0)\n"
        "assert(b:copy():binaryzation({white_background=true,{0,0}}):get_color(1,0)==0)\n"
        "local c=image.new(1,1)\n"
        "p:set_color(0,0,0xff0000)\n"
        "c:draw_image(p,{background={{0xfe0000,0x010000}}})\n"
        "assert(select(2,c:get_color(0,0))==0)\n"
        "c:draw_image(p,{alpha=128})\n"
        "local rgb,alpha=c:get_color(0,0) assert(rgb==0x800000 and alpha==128) local r,_,_,o=c:pixel(1,1) assert(r==255 and o==128)\n"
        "local s=image.new(60,60) s:replace_color(0,0xffffffff) for y=10,25 do for x=10,25 do s:set_color(x,y,0) end end\n"
        "local shape={{x=0,y=0},{x=8,y=0},{x=8,y=8},{x=0,y=8}}\n"
        "for mode=1,3 do\n"
        "  local rect={{x=0,y=0},{x=16,y=0},{x=16,y=8},{x=0,y=8}}\n"
        "  local o={closed=true,approx_epsilon=5,shape_match_mode=mode,diff_threshold=10} local scores=s:cv_find_shapes({rect},o)[1]\n"
        "  local x,y=math.log(5/24,10),math.log(1/6,10) local want=({math.abs(1/x-1/y),math.abs(x-y),math.abs((x-y)/y)})[mode]\n"
        "  assert(#scores>0 and scores[1][1].x==10 and scores[1][1].y==10 and #scores[1]==4 and math.abs(scores[1].diff_score-want)<1e-9)\n"
        "  o.diff_threshold=nil local result=s:cv_find_shapes({shape,shape,{}},o)\n"
        "  assert(#result==2 and result[1][1].diff_score<1e-12 and #result[2][1]==4)\n"
        "end\n");
    OK("XXT_RES_PATH='/res' local path=file.currentdir()..'/4.jpg' local files={'1.png','/2.png'}\n"
       "assert(image.oper_merge(files,path,0,0.5)==0 and file.reads(path)=='JPEG 4x1 0.50 255')\n"
       "assert(image.oper_merge(files,path,1,0.7)==0 and file.reads(path)=='JPEG 2x2 0.70 255')\n"
       "assert(image.oper_merge(files,path,1,2)==0 and file.reads(path)=='JPEG 2x2 1.00 255' and image.oper_merge(files,path,2,1)==3)\n"
       "image.new=function() return nil end assert(image.oper_merge(files,path,1,1)==2)");
    /* ảnh */
    OK("local im = image.new(40, 30) for x = 0, 39 do for y = 0, 29 do im:set_color(x, y, (x >= 10 and x < 30 and y >= 8 and y < 20) and 0xE0E0E0 or 0x202020) end end\n"
       "local s = assert(im:crop(28, 18, 33, 22)) assert(im:jpeg_data(0.5) == 'JPEG 40x30 0.50 32' and im:jpeg_data():find('1.00') and im:jpeg_data(2):find('1.00') and not pcall(im.jpeg_data, im, 'x')) assert(select('#', im:save_to_jpeg_file(file.currentdir() .. '/a.jpg', 0.4)) == 0 and file.reads(file.currentdir() .. '/a.jpg') == 'JPEG 40x30 0.40 32')\n"
       "local x, y = im:find_image(s) assert(x == 28 and y == 18, tostring(x) .. ',' .. tostring(y)) x, y = im:find_image(s, 100, 0, 0, 20, 20) assert(x == -1 and y == -1) assert(im:find_image(im) == 0)\n"
       "local a, b, p = im:cv_find_image(s) assert(a == 28 and b == 18 and p > 99, tostring(a) .. ' ' .. tostring(b) .. ' ' .. tostring(p))\n"
       "local b1 = im:copy() assert(b1:cv_binaryzation() == b1) assert(b1:get_color(15, 10) == 0xFFFFFF and b1:get_color(0, 0) == 0) local b2 = im:copy() b2:cv_binaryzation(240) assert(b2:get_color(15, 10) == 0) assert(not pcall(b2.cv_binaryzation, b2, 'x') and b2:cv_binaryzation(-1):get_color(0, 0) == 0xFFFFFF)\n"
       "local r = im:copy() assert(r:cv_resize(20, 15) == r) local w, h = r:size() assert(w == 20 and h == 15 and im:find_image(s) == 28)\n"
       "local n, e = im:save_to_album() assert(n == nil and type(e) == 'string') assert(not pcall(im.cv_detect_templates, im))");
    /* hộp thoại */
    OK("local d = dialog() assert(d:set_title('T') == d and d:set_config('cfg') == d and d:set_timeout(3, true) == d and d:set_frame(0, 0, 600, 800) == d and d:set_size(600, 800) == d and d:set_corner_radius(50) == d) assert(d._submits == true and d._timeout == 3 and d._title == 'T' and d:set_frame(1, 2, 3) == d)");
    /* register_atexit: xong bình thường, lỗi, os.exit, đổi tên trùng, bỏ đăng ký, Dừng, callback lặp mãi */
    logn = 0; OK("assert(register_atexit('a', function() sys.log('cu') end) == nil) local old = register_atexit('a', function() sys.log('moi') end) assert(type(old) == 'function') register_atexit('b', function() sys.log('b') end) register_atexit('b', nil) setmetatable({}, {__gc = function() sys.log('gc') end}) sys.log('het')");
    if(!strstr(logs,"het\nmoi\n") || strstr(logs,"cu\n") || strstr(logs,"b\n") || (strstr(logs,"gc") && strstr(logs,"gc") < strstr(logs,"moi"))){ fails++; printf("FAIL atexit: %s\n", logs); }
    logn = 0; run(__LINE__, "register_atexit('x', function() sys.log('don') end) register_atexit('y', function() error('hong') end) error('chet')", 1, "chet"); if(!strstr(logs,"don") || !strstr(logs,"hong")){ fails++; printf("FAIL atexit khi lỗi: %s\n", logs); }
    logn = 0; OK("register_atexit('x', function() sys.msleep(50) sys.log('thoat') end) os.exit()"); if(!strstr(logs,"thoat")){ fails++; printf("FAIL atexit khi os.exit\n"); }
    logn = 0; run(__LINE__, "register_atexit('x', function() sys.log('lai') end) os.restart()", 3, NULL); if(!strstr(logs,"lai")){ fails++; printf("FAIL atexit khi os.restart\n"); }
    int ms = 200; pthread_t th; logn = 0; g_stop = 0; pthread_create(&th,NULL,stopper,&ms);
    run(__LINE__, "register_atexit('x', function() sys.msleep(200) for i = 1, 10 do sys.log('sau dung ' .. i) end end) while true do sys.msleep(10) end", 1, NULL); pthread_join(th,NULL); g_stop = 0;
    if(!strstr(logs,"sau dung 10")){ fails++; printf("FAIL atexit khi Dừng: %s\n", logs); }
    /* backtracking match, find and LPeg run inside one C call: Stop must still cut them (R61A-03) */
    static const char *const LONG[] = {
        "local s = ('<div class=\"x\"><a>'):rep(8000) return s:match('<div.-class=\"item\".-<a.-href=\"(.-)\".-<span>(.-)</span>')",
        "return (' '):rep(400000):match('^%s*(.-)%s*x$')",
        "return ('a'):rep(3000000):find(('a'):rep(1500000) .. 'b', 1, true)",
        "return (('('):rep(400000)):gsub('%b()', '')",
        "local l = require('lpeg') local V, P = l.V, l.P return l.match(P{ 'a' * V(1) * 'b' + 'a' * V(1) * 'c' + 'a' } * 'x', ('a'):rep(60) .. 'd')",
        "local l = require('lpeglabel') local V, P = l.V, l.P return l.match(P{ 'a' * V(1) * 'b' + 'a' * V(1) * 'c' + 'a' } * 'x', ('a'):rep(60) .. 'd')" };
    for(size_t k=0;k<sizeof LONG/sizeof *LONG;k++){
        g_stop = 0; pthread_create(&th,NULL,stopper,&ms); time_t t0 = time(NULL); run(__LINE__, LONG[k], 1, NULL); pthread_join(th,NULL); g_stop = 0;
        if(time(NULL) - t0 > 4){ fails++; printf("FAIL Dừng khi khớp mẫu %zu: %ld s\n", k, (long)(time(NULL) - t0)); }
    }
    /* terminate-callback page: __gc may toast then sys.msleep(500), also after Stop; an endless loop in __gc is cut after the grace period */
    for(int k=0;k<2;k++){
        logn = 0; logs[0] = 0; g_stop = 0; pthread_create(&th,NULL,stopper,&ms); time_t t0 = time(NULL);
        run(__LINE__, k ? "g = setmetatable({}, {__gc = function() sys.log('gc dau') while true do sys.msleep(5) end end}) while true do sys.msleep(10) end"
                        : "g = setmetatable({}, {__gc = function() sys.log('gc dau') sys.msleep(500) sys.log('gc xong') end}) while true do sys.msleep(10) end", 1, NULL); pthread_join(th,NULL); g_stop = 0;
        if(!strstr(logs,"gc dau") || !k != !!strstr(logs,"gc xong") || time(NULL) - t0 > 6){ fails++; printf("FAIL __gc khi Dung (%d, %ld s): %s\n", k, (long)(time(NULL) - t0), logs); }
    }
    logn = 0; struct timespec a, b; clock_gettime(CLOCK_MONOTONIC,&a); OK("register_atexit('lap', function() while true do pcall(function() while true do end end) end end)"); clock_gettime(CLOCK_MONOTONIC,&b);
    if(b.tv_sec - a.tv_sec > 6 || b.tv_sec - a.tv_sec < 2){ fails++; printf("FAIL: callback lặp mãi không bị cắt đúng hạn (%ld s)\n", (long)(b.tv_sec - a.tv_sec)); }
    /* thời gian tạm dừng không tính */
    pthread_create(&th,NULL,pauser,NULL); OK("local w0, e0 = sys.tick and sys.tick() or 0, get_elapsed_ms() for i = 1, 60 do sys.msleep(10) end local e = get_elapsed_ms() - e0 assert(e >= 590 and e < 1100, e)"); pthread_join(th,NULL);
    /* ngoài iOS: hàm cần DateFormatter/PhotoKit/FTP trả nil, lý do — không ném lỗi */
    OK("local a, e = utils.date_from_format('yyyy', '2024') assert(a == nil and type(e) == 'string') a, e = sys.ctlbyname('hw.machine') assert(a == nil and type(e) == 'string') for _, u in ipairs{'http://x', 'ftp://', 'ftp://h/\\r\\n'} do a, e = ftp.cmd(u, 'NOOP') assert(a == nil and type(e) == 'string') end assert(ftp.cmd('ftp://h/', 'A\\r\\nB') == nil)");
    OK("local q = utils.qr_encode('https://www.xxtouch.app') local w, h = q:size() assert(w == 320 and h == 320) local c, a = q:get_color(5, 5) assert(c == 0 and a == 255) c, a = q:get_color(1, 5) assert(a == 0) c, a = q:get_color(160, 160) assert(a == 0) c, a = q:get_color(106, 5) assert(a == 255) c, a = q:get_color(107, 5) assert(a == 0)\n"
       "q = utils.qr_encode('x', {size = 210, fill_color = 0xff409bff, shadow_color = 0x80308bef}) c, a = q:get_color(0, 0) assert(c == 0x409bff and a == 255) assert(select(3, q:pixel(72, 31)) == 0xef) c, a = q:get_color(100, 100) assert(a == 0)\n"
       "assert(utils.qr_encode('hỏng') == nil and not pcall(utils.qr_encode, 'x', {}) and not pcall(utils.qr_encode, 'x', {size = 60.0}) and not pcall(utils.qr_encode, 'x', 'y')) c, a = utils.qr_encode('x', {size = 20}) assert(c == nil and a == 'image.gen_qrcode: failed to render qr image.')\n"
       /* opacity of the original's picture of "abc", 60 pixels, with a shadow: rows as recorded on the phone */
       "q = utils.qr_encode('abc', {size = 60, fill_color = 0xffff0000, shadow_color = 0xff00ff00}) for y, l in pairs {[6] = '000000000000000102030405060707070707070707060504030202020303040405050505040405060607070707070707070605040302010000000000', [9] = '000000000000030a15ffffffffffffffffffffffffffff3a2d2626ffff3536ffffffff3a36ffffffffffffffffffffffffffff3826150a0300000000', [12] = '00000000000006162effff7d817e7d7d7e7e7d7d7effff7970ffffffff867affff736f6865ffff80817e7d7d7e7e7d7d7effff6b4d2e160600000000', [14] = '000000000000071831ffff7a7dffffffffffff8a80ffff7d79ffffffff907c6e69ffff6666ffff7d7dffffffffffff8a80ffff6b4f31180700000000', [15] = '000000000000071830ffff787dffffffffffff9685ffff79757a85ffff8573ffff61616364ffff7b7dffffffffffff9685ffff694e30180700000000'} do for x = 0, 59 do local want, _, have = tonumber(l:sub(2 * x + 1, 2 * x + 2), 16), q:get_color(x, y) assert(math.abs(have - want) <= 1, ('%d,%d: %d %d'):format(x, y, have, want)) end end\n"
       "q = utils.qr_encode('abc', {size = 60, fill_color = 0xff0000}) for y = 0, 59 do for x = 0, 59 do assert(q:get_color(x, y) == 0) end end\n"
       "assert(utils.add_contacts{{firstName = '小', lastName = '明', phoneNumbers = {'13800001111', 13800002222}, emails = {'a@b.c'}}, {firstName = '小', lastName = '红'}} == true)");
    if(!strstr(contacts,"\"family\":\"小\"") || !strstr(contacts,"\"given\":\"明\"") || !strstr(contacts,"[\"13800001111\",\"13800002222\"]") || !strstr(contacts,"\"emails\":[]")){ fails++; printf("FAIL contacts: %s\n", contacts); }
    OK("assert(device.join_wifi('Tenda_9B3F', '12345678') == true) local ok, e = device.join_wifi('sai', '') assert(ok == false and e == 'từ chối') assert(device.forget_wifi('x') == true and device.wifi_info().SSID == 'home' and device.wifi_info().ok == nil and select('#', device.set_volume(0.5)) == 0 and not pcall(device.set_volume)) assert(device.join_wifi('a', 'b', 0) == false)\n"
       "assert(vpnconf.create{dispName = 'DemoVPN', VPNType = 'IKEv2', server = 'vpn.example.com', authorization = 'u', password = 'p', VPNCertificate = '\\0\\1'} == true) assert(vpnconf.create('x') == false) assert(#vpnconf.list() == 9 and vpnconf.select('sai') == false and vpnconf.select('DemoVPN') == true and vpnconf.connect() == true)\n"
       "local s = vpnconf.status() assert(s.state == 'connecting' and s.disconnected == true and s.connected == false and type(s.text) == 'string') assert(vpnconf.delete('DemoVPN') == true and vpnconf.select('Shadowrocket') == true and vpnconf.disconnect() == true)");
    if(strcmp(net_last,"vpn_disconnect {}")){ fails++; printf("FAIL network: %s\n", net_last); }
    {   /* Stop while iOS does not start the VPN (it is given two seconds) */
        pthread_t th; int ms = 300; struct timespec a, b; g_stop = 0; OK("assert(vpnconf.select('Broken') == true)");
        clock_gettime(CLOCK_MONOTONIC, &a); pthread_create(&th,NULL,stopper,&ms); run(__LINE__, "vpnconf.connect() while true do sys.msleep(10) end", 1, NULL); pthread_join(th,NULL); g_stop = 0; clock_gettime(CLOCK_MONOTONIC, &b);
        double took = (double)(b.tv_sec - a.tv_sec) + (double)(b.tv_nsec - a.tv_nsec) / 1e9; if(took < 0.2 || took > 1.2){ fails++; printf("FAIL Stop in vpnconf.connect: %.2f s\n", took); }
        OK("assert(vpnconf.select('Shadowrocket') == true)");
        setenv("VPN_REFUSED","1",1); OK("local on, what = device.is_vpn_on() assert(type(on) == 'boolean' and type(what) == 'string') local t, e = vpnconf.list() assert(t == nil and e:find 'refused') assert(vpnconf.status() == nil and vpnconf.connect() == false and device.turn_off_vpn() == false)"); unsetenv("VPN_REFUSED");
    }
    OK("local ok, e = utils.add_contacts{{firstName = 'lỗi'}} assert(ok == false and e == 'đầy') ok, e = utils.remove_all_contacts() assert(ok == false and e == 'từ chối') assert(not pcall(utils.add_contacts, 'Tên', '0900') and utils.add_contacts{} == false and not pcall(utils.add_contacts, {5}))");
#endif
    for(int i=0;i<files;i++){ int before = fails; system_natives = strstr(argv[i+2],"compat/system") != NULL; logn = 0; logs[0] = 0; run(0, lua[i], 0, NULL); if(strstr(argv[i+2],"thread.lua") && !strstr(logs,"NOT-THREAD xong")){ fails++; printf("FAIL: tác vụ cuối của thread.lua không chạy hết\n"); } if(strstr(argv[i+2],"regress56.lua") && !strstr(logs,"HẸN GIỜ xong")){ fails++; printf("FAIL: hẹn giờ một lần bị bỏ khi script kết thúc\n"); } if(fails != before) printf("  ^ %s\n", argv[i+2]); }
#ifdef HB_ORT
    for(int i=0;i<24;i++){                                                   /* Dừng giữa lúc luồng làm việc đang MỞ phiên: môi trường ORT không được trả dưới chân nó */
        pthread_t st; int wait_ms = 2 + i; g_stop = 0; pthread_create(&st,NULL,stopper,&wait_ms);
        run(__LINE__, "local o = require('onnxruntime') assert(o.configure({ log_severity_level = 4 })) while true do local s = o.session(file.currentdir() .. '/onnx/add.onnx') if s then s:close() end end", 1, NULL); pthread_join(st,NULL); g_stop = 0;
        OK("assert(require('onnxruntime').configure({ log_severity_level = 3 })) assert(#require('onnxruntime').providers() > 0)");
    }
    {   /* Dừng giữa lúc mô hình đang chạy vòng lặp gần như vô hạn: phải thoát ngay, luồng làm việc tự kết thúc */
        pthread_t st; int wait_ms = 150; struct timespec a, b; clock_gettime(CLOCK_MONOTONIC,&a); g_stop = 0; pthread_create(&st,NULL,stopper,&wait_ms);
        run(__LINE__, "local o = require('onnxruntime') local s = assert(o.session(file.currentdir() .. '/onnx/slow.onnx')) s:run({ o.tensor('float32', { 64 }, 1) }) sys.log('sót')", 1, NULL); pthread_join(st,NULL); g_stop = 0; clock_gettime(CLOCK_MONOTONIC,&b);
        if(b.tv_sec - a.tv_sec > 3){ fails++; printf("FAIL: Dừng mất %ld giây\n", (long)(b.tv_sec - a.tv_sec)); }
        for(int i=0;i<3;i++) OK("local o = require('onnxruntime') assert(o.configure({ use_global_thread_pools = true, global_intra_op_num_threads = 2 })) local s = assert(o.session(file.currentdir() .. '/onnx/add.onnx')) assert(s:run({ o.tensor('float32', { 1, 2 }, 1), o.tensor('float32', { 1, 2 }, 2) }).y:get(1, 1) == 3)");
    }
#endif
#if !defined HB_ORT && !defined HB_FILES
    {   /* mọi thứ script bật đều tắt khi xong, kể cả khi bật trong __gc lúc đóng máy ảo hoặc khi lần tắt đầu bị từ chối */
        OK("assert(device.flash(true))"); quiet(__LINE__); OK("assert(device.flash_on()) device.play_sound('/a.mp3', -1) assert(thread.unregister_event('x', 1) == nil)"); quiet(__LINE__);
        torch_stuck = 1; OK("assert(device.flash_on()) assert(device.flash_off() == false)"); quiet(__LINE__);
        OK("x = setmetatable({}, { __gc = function() device.play_sound('/a.mp3', -1) end }) y = setmetatable({}, { __gc = function() device.flash_on() end }) z = setmetatable({}, { __gc = function() thread.register_event('xxtouch.call_callback', function() end) end })"); quiet(__LINE__);
        logn = 0; logs[0] = 0; g_stop = 1; run(__LINE__, "sys.log('da chay')", 1, "Đã dừng"); g_stop = 0; if(strstr(logs,"da chay")){ fails++; printf("FAIL: Dừng trước khi chạy mà script vẫn chạy\n"); }
    }
    {   /* ảnh bán trong suốt lên bộ nhớ tạm: host nhận màu đã nhân alpha; ngân sách ảnh kiểm trước khi host cấp phát */
        extern int moc_host_clip_get_image(int *, int *, unsigned char **, size_t); int w = 0, h = 0; unsigned char *px = NULL;
        OK("assert(clipboard.set_image(image.new(2, 1, string.char(255, 0, 0, 128, 10, 20, 30, 255))))");
        if(moc_host_clip_get_image(&w,&h,&px,64) || w != 2 || memcmp(px,(unsigned char[]){128,0,0,128,10,20,30,255},8)){ fails++; printf("FAIL: màu gửi lên bộ nhớ tạm\n"); } free(px); px = NULL;
        OK("assert(clipboard.set_image(image.new(4096, 4000))) collectgarbage() local a, c = image.new(4096, 4000), image.new(4096, 4000) assert(a and c) local b, e = clipboard.get_image() assert(b == nil and e:find('ngân sách'))");
    }
    {   /* phép ảnh nặng: Dừng phải có tác dụng ngay giữa hàm C, không đợi xong ảnh */
        static const char *const HEAVY[]={"cv.morphology_ex(im, 'gradient', 99, 'ellipse', 50)","cv.morphology_ex(im, 'open', 99, 'rect', 50)","cv.canny(im, 10, 20)","cv.find_contours(im)","im:cv_find_image(im:crop(0, 0, 300, 300))"};
        for(size_t i=0;i<sizeof HEAVY/sizeof *HEAVY;i++){
            pthread_t st; int wait_ms = 400; struct timespec a, b; char src[600]; snprintf(src,sizeof src,"local im = image.new(1600, 1200) local n = 0 while true do for i = 1, 40 do im:set_color((n * 7919) %% 1600, (n * 104729) %% 1200, n * 2654435761 & 0xFFFFFF) n = n + 1 end %s end",HEAVY[i]);
            g_stop = 0; clock_gettime(CLOCK_MONOTONIC,&a); pthread_create(&st,NULL,stopper,&wait_ms); run(__LINE__, src, 1, "dừng"); pthread_join(st,NULL); g_stop = 0; clock_gettime(CLOCK_MONOTONIC,&b);
            double sec = (double)(b.tv_sec-a.tv_sec)+(double)(b.tv_nsec-a.tv_nsec)/1e9; if(sec > 2.4){ fails++; printf("FAIL: %s — Dừng sau %.1f giây\n", HEAVY[i], sec); }
        }
    }
    /* kết thúc script: chạy nốt tác vụ + sự kiện; lỗi trong tác vụ cuối làm script lỗi; os.exit trong tác vụ; sự kiện còn đăng ký thì chờ tới khi bấm Dừng */
    logn = 0; OK("thread.dispatch(function() sys.msleep(20) thread.dispatch(function() sys.msleep(5) sys.log('NOT 2') end) sys.log('NOT 1') end) sys.log('CHINH')"); if(!strstr(logs,"CHINH\nNOT 1\nNOT 2\n")){ fails++; printf("FAIL chạy nốt tác vụ: %s\n", logs); }
    run(__LINE__, "thread.dispatch(function() sys.msleep(5) error('loi cuoi') end)", 1, "loi cuoi");
    logn = 0; OK("thread.dispatch(function() os.exit() end) thread.dispatch(function() while true do sys.msleep(1) end end)");
    g_stop = 0; pthread_create(&th,NULL,stopper,&ms); run(__LINE__, "thread.register_event('mai', function() end)", 1, NULL); pthread_join(th,NULL); g_stop = 0;
#endif
    for(int i=0;i<400 && atomic_load(&ml_running);i++) usleep(5000);
    if(atomic_load(&ml_opened)!=atomic_load(&ml_closed)){ fails++; printf("FAIL mô hình: mở %d, đóng %d\n", atomic_load(&ml_opened), atomic_load(&ml_closed)); }
    { FILE *f = fopen("r61/gc","rb"); char g[32] = ""; if(f){ size_t n = fread(g,1,sizeof g - 1,f); g[n] = 0; fclose(f); if(strcmp(g,"1false")){ fails++; printf("FAIL __gc cuối regress61: %s\n", g); } } }      /* files readable, new images refused */
    if(fails){ printf("HANDBOOK: %d lỗi\n", fails); return 1; }
    if(moc_test_cg_live){ printf("%d Core Graphics objects were not released\n",moc_test_cg_live); return 1; }
    printf("HANDBOOK OK\n"); return 0;
}

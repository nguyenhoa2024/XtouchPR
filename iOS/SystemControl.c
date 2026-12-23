/* SystemControl.c: other applications, the whole screen, SpringBoard and device restart, system dialogs. System services are looked up at run time and answer only when the entitlements signed into
   the app allow it (Entitlements.plist: no-sandbox, com.apple.frontboard.shutdown, com.apple.springboard.launchapplications, com.apple.QuartzCore.global-capture…). Nothing is patched.
   Core Foundation objects are used as Objective-C objects, so this file needs no framework header and can be type-checked with plain Darwin headers. */
#include "SystemControl.h"
#if defined(__APPLE__)
#include <objc/message.h>
#include <objc/runtime.h>
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <unistd.h>
#include "mocroot.h"

#define SBS "/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices"
extern int proc_pidpath(int pid, void *buffer, uint32_t size);                       /* libSystem; libproc.h is not in the iOS SDK */
static void *sym(const char *library, const char *name){ void *h = library ? dlopen(library, RTLD_LAZY) : RTLD_DEFAULT; return h ? dlsym(h, name) : NULL; }

typedef struct { char *s; size_t n, cap; int failed; } Text;
static void put(Text *t, const char *s, size_t n){
    if(t->failed) return;
    if(t->n + n + 1 > t->cap){
        size_t cap = t->cap ? t->cap * 2 : 16384; while(cap < t->n + n + 1) cap *= 2;
        char *p = realloc(t->s, cap); if(!p){ t->failed = 1; return; }
        t->s = p; t->cap = cap;
    }
    memcpy(t->s + t->n, s, n); t->n += n; t->s[t->n] = 0;
}
static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o,name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static id shared(const char *cls, const char *name){ Class c = objc_getClass(cls); return c ? ask((id)c, name) : NULL; }
/* One field: tabs and line breaks separate fields and records. */
static void field(Text *t, id string){
    const char *s = answers(string,"UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(string, sel_registerName("UTF8String")) : NULL;
    for(; s && *s; s++) put(t, *s == '\t' || *s == '\n' || *s == '\r' ? " " : s, 1);
}

static const char *utf8(id string){ return answers(string,"UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(string, sel_registerName("UTF8String")) : NULL; }
static id text(const char *s){ return s ? ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s) : NULL; }
static id number(long long v){ return ((id(*)(id,SEL,long long))objc_msgSend)((id)objc_getClass("NSNumber"), sel_registerName("numberWithLongLong:"), v); }
static id dictionary(void){ return ask((id)objc_getClass("NSMutableDictionary"), "dictionary"); }
static void set(id d, const char *key, id value){ id k = text(key); if(d && k && value) ((void(*)(id,SEL,id,id))objc_msgSend)(d, sel_registerName("setObject:forKey:"), value, k); }
static id value_for(id d, id key){ return answers(d,"objectForKey:") && key ? ((id(*)(id,SEL,id))objc_msgSend)(d, sel_registerName("objectForKey:"), key) : NULL; }
static unsigned long count_of(id o){ return answers(o,"count") ? ((unsigned long(*)(id,SEL))objc_msgSend)(o, sel_registerName("count")) : 0; }
static id at(id list, unsigned long i){ return ((id(*)(id,SEL,unsigned long))objc_msgSend)(list, sel_registerName("objectAtIndex:"), i); }
static void drop(id o){ if(o) ((void(*)(id,SEL))objc_msgSend)(o, sel_registerName("release")); }

char *moc_sys_apps(void){
    static const char *const fields[] = {"applicationIdentifier","localizedName","shortVersionString","applicationType"};
    dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices", RTLD_LAZY);
    id list = ask(shared("LSApplicationWorkspace","defaultWorkspace"), "allInstalledApplications");
    if(!answers(list,"count") || !answers(list,"objectAtIndex:")) return NULL;
    Text t = {0}; put(&t,"",0);
    unsigned long n = ((unsigned long(*)(id,SEL))objc_msgSend)(list, sel_registerName("count"));
    for(unsigned long i = 0; i < n; i++){
        id app = ((id(*)(id,SEL,unsigned long))objc_msgSend)(list, sel_registerName("objectAtIndex:"), i);
        for(size_t k = 0; k < sizeof fields / sizeof *fields; k++){ field(&t, ask(app, fields[k])); put(&t,"\t",1); }
        field(&t, ask(ask(app,"bundleURL"),"path")); put(&t,"\t",1);
        field(&t, ask(ask(app,"dataContainerURL"),"path")); put(&t,"\t",1);
        id groups = ask(app,"groupContainerURLs"), keys = ask(groups,"allKeys");
        for(unsigned long k = 0; k < count_of(keys); k++){ field(&t, at(keys,k)); put(&t,"=",1); field(&t, ask(value_for(groups, at(keys,k)),"path")); put(&t,";",1); }
        put(&t,"\n",1);
    }
    if(t.failed){ free(t.s); return NULL; }
    return t.s;
}

int moc_sys_open_app(const char *bundle){
    int (*launch)(id, signed char) = (int(*)(id,signed char))sym(SBS,"SBSLaunchApplicationWithIdentifier");
    if(launch && launch(text(bundle), 0) == 0) return 0;                          /* works while this app is in the background too */
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!answers(space,"openApplicationWithBundleID:")) return 1;
    return ((signed char(*)(id,SEL,id))objc_msgSend)(space, sel_registerName("openApplicationWithBundleID:"), text(bundle)) ? 0 : 2;
}

int moc_sys_open_url(const char *address){
    id url = text(address) ? ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSURL"), sel_registerName("URLWithString:"), text(address)) : NULL;
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!url) return 2;
    static const char *const ways[] = {"openSensitiveURL:withOptions:","openURL:withOptions:"};
    for(int i = 0; i < 2; i++) if(answers(space,ways[i]) && ((signed char(*)(id,SEL,id,id))objc_msgSend)(space, sel_registerName(ways[i]), url, NULL)) return 0;
    return answers(space,ways[1]) ? 2 : 1;
}

int moc_sys_uninstall(const char *bundle){
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!answers(space,"uninstallApplication:withOptions:")) return 1;
    return ((signed char(*)(id,SEL,id,id))objc_msgSend)(space, sel_registerName("uninstallApplication:withOptions:"), text(bundle), NULL) ? 0 : 2;
}

char *moc_sys_front(void){
    id (*front)(void) = (id(*)(void))sym(SBS,"SBSCopyFrontmostApplicationDisplayIdentifier");
    unsigned (*port)(void) = (unsigned(*)(void))sym(SBS,"SBSSpringBoardServerPort");
    if(!front || !port || !port()) return NULL;
    id name = front(); const char *s = utf8(name);
    char *out = strdup(s && *s ? s : "com.apple.springboard");
    drop(name);
    return out;
}

int moc_sys_pid(const char *bundle, const char *path){
    signed char (*find)(id, int *) = (signed char(*)(id,int*))sym(SBS,"SBSProcessIDForDisplayIdentifier");
    int pid = 0;
    if(find && find(text(bundle), &pid) && pid > 0) return pid;
    size_t n = path ? strlen(path) : 0;
    if(!n) return 0;
    int *all = NULL, count = moc_sys_pids(&all), found = 0;
    char exe[4096];
    for(int i = 0; i < count && !found; i++){
        if(proc_pidpath(all[i], exe, sizeof exe) <= 0) continue;
        const char *p = strncmp(exe,"/private/",9) == 0 && strncmp(path,"/private/",9) ? exe + 8 : exe;
        if(!strncmp(p,path,n) && p[n] == '/' && !strchr(p + n + 1,'/')) found = all[i];           /* the executable itself, not an extension inside */
    }
    free(all);
    return found;
}

int moc_sys_pids(int **out){
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0}; size_t size = 0;
    *out = NULL;
    if(sysctl(mib, 4, NULL, &size, NULL, 0) || !size) return 0;
    size += size / 4;
    struct kinfo_proc *list = malloc(size);
    if(!list || sysctl(mib, 4, list, &size, NULL, 0)){ free(list); return 0; }
    int n = (int)(size / sizeof *list), *pids = malloc((size_t)(n ? n : 1) * sizeof *pids);
    if(pids) for(int i = 0; i < n; i++) pids[i] = list[i].kp_proc.p_pid;
    free(list); *out = pids;
    return pids ? n : 0;
}

char *moc_sys_procs(void){
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0}; size_t size = 0;
    if(sysctl(mib, 4, NULL, &size, NULL, 0) || !size) return NULL;
    size += size / 4;
    struct kinfo_proc *list = malloc(size);
    if(!list || sysctl(mib, 4, list, &size, NULL, 0)){ free(list); return NULL; }
    Text t = {0}; put(&t,"",0);
    char exe[4096], id_[16];
    for(size_t i = 0; i < size / sizeof *list; i++){
        int pid = list[i].kp_proc.p_pid; if(pid <= 0) continue;
        const char *name = list[i].kp_proc.p_comm, *slash;                       /* p_comm holds 16 characters: the path has the full name */
        if(proc_pidpath(pid, exe, sizeof exe) > 0 && (slash = strrchr(exe,'/'))) name = slash + 1;
        put(&t, id_, (size_t)snprintf(id_, sizeof id_, "%d\t", pid)); put(&t, name, strlen(name)); put(&t,"\n",1);
    }
    free(list);
    if(t.failed){ free(t.s); return NULL; }
    return t.s;
}

int moc_sys_kill(int pid, int sig){ return !pid ? EINVAL : moc_root_kill(pid, sig) == 0 ? 0 : errno; }         /* 0 would be this application's own group */

double moc_sys_memory(int pid){
    struct rusage_info_v0 r;
    return pid > 0 && moc_root_proc(2, pid, RUSAGE_INFO_V0, 0, &r, (int)sizeof r) > 0 ? (double)r.ri_phys_footprint : -1;
}

static int lock_state(int *has_passcode){
    unsigned (*port)(void) = (unsigned(*)(void))sym(SBS,"SBSSpringBoardServerPort");
    void *(*status)(unsigned, signed char *, signed char *) = (void*(*)(unsigned,signed char*,signed char*))sym(SBS,"SBGetScreenLockStatus");
    signed char locked = 0, passcode = 0; unsigned p = port ? port() : 0;
    if(!p || !status) return -1;
    status(p, &locked, &passcode);
    if(has_passcode) *has_passcode = passcode != 0;
    return locked != 0;
}
int moc_sys_locked(void){ return lock_state(NULL); }
int moc_sys_passcode(void){ int has = 1; return lock_state(&has) >= 0 ? has : 1; }
int moc_sys_wake(void){ void (*wake)(void) = (void(*)(void))sym(SBS,"SBSUndimScreen"); if(!wake) return 1; wake(); return 0; }

char *moc_sys_answer(const char *question){
    id (*copy)(id) = (id(*)(id))sym("/usr/lib/libMobileGestalt.dylib","MGCopyAnswer");
    id a = copy ? copy(text(question)) : NULL;
    if(!a) return NULL;
    const char *s = utf8(answers(a,"UTF8String") ? a : ask(a, answers(a,"stringValue") ? "stringValue" : "description"));
    char *out = s ? strdup(s) : NULL;
    drop(a);
    return out;
}

/* One row BGRA -> RGBA, opaque; whole words, so that the compiler makes it a vector loop. */
static void bgra_row(const uint32_t *restrict a, uint32_t *restrict b, int w){ for(int x = 0; x < w; x++){ uint32_t p = a[x]; b[x] = 0xFF000000u | (p & 0xFF00u) | (p >> 16 & 0xFFu) | (p & 0xFFu) << 16; } }
/* The composited display, in portrait pixels, RGBA. One surface is reused: a script may take ten pictures a second. Only the rows top..bottom are converted, the rest of the buffer stays untouched:
   for the colour of one point the conversion and the first touch of 4 MB of new memory took about as long as the picture itself. */
int moc_sys_screen_rows(int w, int h, int top, int bottom, unsigned char **out){
    static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
    static void *surface; static int sw, sh, allowed;
    static struct { int found; int (*render)(unsigned, id, void *, int, int); void *(*create)(id); int (*lock)(void*,uint32_t,uint32_t*), (*unlock)(void*,uint32_t,uint32_t*); void *(*base)(void*); size_t (*stride)(void*); } fn;
    *out = NULL;
    if(w <= 0 || h <= 0 || w > 8192 || h > 8192 || top < 0 || bottom >= h || top > bottom) return 1;
    pthread_mutex_lock(&mu);
    if(!fn.found){
        static const char IOS_[] = "/System/Library/Frameworks/IOSurface.framework/IOSurface";
        *(void**)&fn.render = sym("/System/Library/Frameworks/QuartzCore.framework/QuartzCore","CARenderServerRenderDisplay"); *(void**)&fn.create = sym(IOS_,"IOSurfaceCreate");
        *(void**)&fn.lock = sym(IOS_,"IOSurfaceLock"); *(void**)&fn.unlock = sym(IOS_,"IOSurfaceUnlock"); *(void**)&fn.base = sym(IOS_,"IOSurfaceGetBaseAddress"); *(void**)&fn.stride = sym(IOS_,"IOSurfaceGetBytesPerRow"); fn.found = 1;
    }
    unsigned char *px = fn.render && fn.create && fn.lock && fn.unlock && fn.base && fn.stride ? malloc((size_t)w * (size_t)h * 4) : NULL;
    if(!px){ pthread_mutex_unlock(&mu); return fn.render ? 3 : 1; }
    int rc = 2;
    if(surface && (sw != w || sh != h)){ drop((id)surface); surface = NULL; }
    if(!surface){
        id d = dictionary();
        set(d,"IOSurfaceWidth",number(w)); set(d,"IOSurfaceHeight",number(h)); set(d,"IOSurfaceBytesPerElement",number(4)); set(d,"IOSurfacePixelFormat",number(0x42475241));      /* 'BGRA' */
        surface = fn.create(d); sw = w; sh = h;
    }
    if(surface){
        fn.render(0, text("LCD"), surface, 0, 0);
        if(fn.lock(surface, 1, NULL) == 0){
            const unsigned char *src = fn.base(surface); size_t row = fn.stride(surface);
            for(int y = 0; src && !allowed && y < h; y++){ const uint32_t *p = (const uint32_t *)(const void *)(src + (size_t)y * row); uint32_t seen = 0; for(int x = 0; x < w; x++) seen |= p[x]; allowed = seen != 0; }      /* never anything drawn: capture is not allowed. Once it was, black is black */
            for(int y = top; src && allowed && y <= bottom; y++) bgra_row((const uint32_t *)(const void *)(src + (size_t)y * row), (uint32_t *)(void *)(px + (size_t)y * (size_t)w * 4), w);
            fn.unlock(surface, 1, NULL);
            rc = src && allowed ? 0 : 2;
        }
    }
    pthread_mutex_unlock(&mu);
    if(rc){ free(px); return rc; }
    *out = px;
    return 0;
}
int moc_sys_screen(int w, int h, unsigned char **out){ return moc_sys_screen_rows(w, h, 0, h - 1, out); }

/* System dialog above any application. `spec`: title, message, up to three button titles and two field titles, '\n' never inside. Returns the button (0…2), -1 closed or timed out, -2 not available. */
int moc_sys_alert(const char *title, const char *message, const char *const *buttons, int nbuttons, const char *const *fields, int nfields, double timeout, int (*stop)(void *), void *ctx, char *answers_[2]){
    void *(*create)(void*, double, unsigned long, int*, id) = (void*(*)(void*,double,unsigned long,int*,id))sym(NULL,"CFUserNotificationCreate");
    int (*receive)(void*, double, unsigned long*) = (int(*)(void*,double,unsigned long*))sym(NULL,"CFUserNotificationReceiveResponse");
    int (*cancel)(void*) = (int(*)(void*))sym(NULL,"CFUserNotificationCancel");
    id (*typed)(void*, id, long) = (id(*)(void*,id,long))sym(NULL,"CFUserNotificationGetResponseValue");
    static const char *const keys[] = {"DefaultButtonTitle","AlternateButtonTitle","OtherButtonTitle"};
    if(!create || !receive || !cancel) return -2;
    id d = dictionary(); set(d,"AlertHeader",text(title)); set(d,"AlertMessage",text(message));
    for(int i = 0; i < nbuttons && i < 3; i++) set(d, keys[i], text(buttons[i]));
    if(nfields > 0){
        id list = ask((id)objc_getClass("NSMutableArray"),"array");
        for(int i = 0; i < nfields && i < 2; i++) ((void(*)(id,SEL,id))objc_msgSend)(list, sel_registerName("addObject:"), text(fields[i]));
        set(d,"TextFieldTitles",list);
    }
    int error = 0; void *n = create(NULL, 0, 3, &error, d);                         /* 3: plain level, no icon */
    if(!n || error){ drop((id)n); return -2; }
    unsigned long flags = 3; double waited = 0; int got = -1;
    for(;;){
        if(receive(n, 0.1, &flags) == 0){ got = (int)(flags & 3); if(got == 3) got = -1; break; }
        waited += 0.1;
        if((timeout > 0 && waited >= timeout) || (stop && stop(ctx))){ cancel(n); break; }
    }
    for(int i = 0; i < 2 && answers_; i++){ const char *s = got >= 0 && typed && i < nfields ? utf8(typed(n, text("TextFieldValues"), i)) : NULL; answers_[i] = s ? strdup(s) : NULL; }
    drop((id)n);
    return got;
}

static int terminate(const char *bundle, const char *why){
    id service = NULL;
    dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY);
    service = shared("FBSSystemService","sharedService");
    if(!answers(service,"terminateApplication:forReason:andReport:withDescription:")) return 1;
    ((void(*)(id,SEL,id,long long,signed char,id))objc_msgSend)(service, sel_registerName("terminateApplication:forReason:andReport:withDescription:"), text(bundle), 1LL, 0, text(why));
    return 0;
}
int moc_sys_quit(const char *bundle){ return terminate(bundle, "quit by script"); }

static id system_service(void){
    dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY);
    return shared("FBSSystemService","sharedService");
}

/* ---- switches of the Settings application. value -1 asks. Returns 0 / 1 (the state, after setting: what the system says now), -1 not available, -2 refused. ---- */
#define PRIVATE(name) "/System/Library/PrivateFrameworks/" name ".framework/" name
static id truth(int on){ return ((id(*)(id,SEL,signed char))objc_msgSend)((id)objc_getClass("NSNumber"), sel_registerName("numberWithBool:"), (signed char)on); }
static int flag(id o, const char *name){ return answers(o,name) ? ((signed char(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) != 0 : -1; }
static void put_flag(id o, const char *name, int on){ if(answers(o,name)) ((void(*)(id,SEL,signed char))objc_msgSend)(o, sel_registerName(name), (signed char)on); }

static id wifi_device(id *manager){
    id (*make)(void*, int) = (id(*)(void*,int))sym(PRIVATE("MobileWiFi"),"WiFiManagerClientCreate"), (*list)(id) = (id(*)(id))sym(NULL,"WiFiManagerClientCopyDevices");
    static id kept; if(!kept && make) kept = make(NULL, 0);
    if(manager) *manager = kept;
    id all = kept && list ? list(kept) : NULL;
    return count_of(all) ? at(all, 0) : NULL;                                     /* the array stays alive with the device in it: one small object per call */
}
static int wifi(int value){
    id manager = NULL, device = wifi_device(&manager);
    int (*power)(id) = (int(*)(id))sym(NULL,"WiFiDeviceClientGetPower"); void (*set_power)(id, int) = (void(*)(id,int))sym(NULL,"WiFiDeviceClientSetPower");
    void (*property)(id, id, id) = (void(*)(id,id,id))sym(NULL,"WiFiManagerClientSetProperty");
    if(!manager || (value >= 0 && !property && !set_power)) return -1;
    if(value >= 0){
        if(property) property(manager, text("AllowEnable"), truth(value));
        if(device && set_power) set_power(device, value);
        usleep(400000);
    }
    return device && power ? power(device) != 0 : value;
}
char *moc_sys_wifi_info(void){
    id device = wifi_device(NULL), (*current)(id) = (id(*)(id))sym(NULL,"WiFiDeviceClientCopyCurrentNetwork"), (*ssid)(id) = (id(*)(id))sym(NULL,"WiFiNetworkGetSSID");
    id (*property)(id, id) = (id(*)(id,id))sym(NULL,"WiFiNetworkGetProperty"), (*password)(id) = (id(*)(id))sym(NULL,"WiFiNetworkCopyPassword");
    int (*hidden)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsHidden"), (*wpa)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsWPA"), (*wep)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsWEP");
    id n = device && current ? current(device) : NULL;
    if(!n || !ssid) return NULL;
    Text t = {0}; put(&t,"",0);
    put(&t,"SSID\t",5); field(&t, ssid(n)); put(&t,"\n",1);
    if(property){ put(&t,"BSSID\t",6); field(&t, property(n, text("BSSID"))); put(&t,"\nchannel\t",9); field(&t, ask(property(n, text("CHANNEL")),"stringValue")); put(&t,"\n",1); }
    if(hidden) put(&t, hidden(n) ? "hidden\t1\n" : "hidden\t0\n", 9);
    const char *kind = wpa && wpa(n) ? "encryption\tWPA\n" : wep && wep(n) ? "encryption\tWEP\n" : "encryption\tNone\n"; put(&t, kind, strlen(kind));
    id secret = password ? password(n) : NULL; if(secret){ put(&t,"password\t",9); field(&t, secret); put(&t,"\n",1); drop(secret); }
    drop(n);
    if(t.failed){ free(t.s); return NULL; }
    return t.s;
}
static int bluetooth(int value){                                                   /* main thread: the manager attaches to its daemon through the run loop */
    dlopen(PRIVATE("BluetoothManager"), RTLD_LAZY);
    id m = shared("BluetoothManager","sharedInstance");
    if(!m) return -1;
    if(value >= 0){ put_flag(m,"setPowered:",value); put_flag(m,"setEnabled:",value); return value; }
    return flag(m,"enabled");
}
static int airplane(int value){
    dlopen(PRIVATE("AppSupport"), RTLD_LAZY);
    Class c = objc_getClass("RadiosPreferences"); id p = c ? ask(ask((id)c,"alloc"),"init") : NULL;
    if(!p) return -1;
    if(value >= 0){ put_flag(p,"setAirplaneMode:",value); if(answers(p,"synchronize")) ((void(*)(id,SEL))objc_msgSend)(p, sel_registerName("synchronize")); usleep(300000); }
    int now = flag(p,"airplaneMode"); drop(p);
    return now;
}
static int pair(const char *library, const char *get, const char *set_, int value){
    int (*g)(void) = (int(*)(void))sym(library,get); void (*s)(int) = (void(*)(int))sym(library,set_);
    if(!s || (value < 0 && !g)) return -1;
    if(value >= 0){ s(value); usleep(200000); }
    return g ? (g() & 0xff) != 0 : value;
}
int moc_sys_switch(const char *name, int value){
    static const char AX[] = "/usr/lib/libAccessibility.dylib", TELEPHONY[] = "/System/Library/Frameworks/CoreTelephony.framework/CoreTelephony";
    if(!strcmp(name,"wifi")) return wifi(value);
    if(!strcmp(name,"bluetooth")) return bluetooth(value);
    if(!strcmp(name,"airplane")) return airplane(value);
    if(!strcmp(name,"data")) return pair(TELEPHONY,"CTCellularDataPlanGetIsEnabled","CTCellularDataPlanSetIsEnabled",value);
    if(!strcmp(name,"assistive")) return pair(AX,"_AXSAssistiveTouchEnabled","_AXSAssistiveTouchSetEnabled",value);
    if(!strcmp(name,"motion")) return pair(AX,"_AXSReduceMotionEnabled","_AXSSetReduceMotionEnabled",value);
    return -1;
}
/* seconds; 0 = never */
int moc_sys_autolock(int seconds){
    dlopen(PRIVATE("ManagedConfiguration"), RTLD_LAZY);
    id c = shared("MCProfileConnection","sharedConnection");
    if(!answers(c,"setValue:forSetting:")) return 1;
    ((void(*)(id,SEL,id,id))objc_msgSend)(c, sel_registerName("setValue:forSetting:"), number(seconds > 0 ? seconds : 2147483647), text("maxInactivity"));
    return 0;
}
/* backboardd, entitlement com.apple.backboard.displaybrightness */
double moc_sys_brightness(void){ float (*get)(void) = (float(*)(void))sym(PRIVATE("BackBoardServices"),"BKSDisplayBrightnessGetCurrent"); double v = get ? get() : -1; return v >= 0 && v <= 1 ? v : -1; }
int moc_sys_set_brightness(double level){
    id (*begin)(const void*) = (id(*)(const void*))sym(PRIVATE("BackBoardServices"),"BKSDisplayBrightnessTransactionCreate"); void (*set_)(float, long) = (void(*)(float,long))sym(NULL,"BKSDisplayBrightnessSet");
    if(!begin || !set_) return 1;
    id change = begin(NULL); set_((float)level, 1); drop(change);                  /* given over when the transaction goes */
    for(int i = 0; i < 10; i++){ double now = moc_sys_brightness(); if(now < 0 || (now > level - 0.03 && now < level + 0.03)) return 0; usleep(20000); }
    return 2;
}
int moc_sys_set_name(const char *name){
    static const char LD[] = "/usr/lib/liblockdown.dylib";
    void *(*open_)(void) = (void*(*)(void))sym(LD,"lockdown_connect"); int (*set_)(void*,id,id,id) = (int(*)(void*,id,id,id))sym(LD,"lockdown_set_value"); void (*close_)(void*) = (void(*)(void*))sym(LD,"lockdown_disconnect");
    void *c = open_ ? open_() : NULL;
    if(!c || !set_) return 1;
    int rc = set_(c, NULL, text("DeviceName"), text(name));
    if(close_) close_(c);
    return rc ? 2 : 0;
}

/* A layer of this process drawn by SpringBoard above every application (com.apple.springboard.accessibility-window-hosting). It has its own render context: the windows of an
   application in the background are not drawn. */
int moc_sys_host_layer(void *layer, double level){
    static id controller, context;
    dlopen(SBS, RTLD_LAZY);
    if(!controller){ Class c = objc_getClass("SBSAccessibilityWindowHostingController"); controller = c ? ask(ask((id)c,"alloc"),"init") : NULL; }
    if(!answers(controller,"registerWindowWithContextID:atLevel:")) return 1;
    if(!context){
        Class c = objc_getClass("CAContext");
        if(!c || !answers((id)c,"remoteContextWithOptions:")) return 2;
        context = ((id(*)(id,SEL,id))objc_msgSend)((id)c, sel_registerName("remoteContextWithOptions:"), dictionary());
        if(!answers(context,"setLayer:") || !answers(context,"contextId")){ context = NULL; return 3; }
        context = ask(context,"retain");
    }
    ((void(*)(id,SEL,id))objc_msgSend)(context, sel_registerName("setLayer:"), (id)layer);
    unsigned number_ = ((unsigned(*)(id,SEL))objc_msgSend)(context, sel_registerName("contextId"));
    if(!number_) return 4;
    ((void(*)(id,SEL,unsigned,double))objc_msgSend)(controller, sel_registerName("registerWindowWithContextID:atLevel:"), number_, level);
    return 0;
}

int moc_sys_respring(void){
    dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY);
    id service = system_service(), maker = (id)objc_getClass("SBSRelaunchAction");
    if(!answers(service,"sendActions:withResult:") || !answers(maker,"actionWithReason:options:targetURL:")) return 1;
    id why = ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), "RestartRenderServer");
    id action = ((id(*)(id,SEL,id,unsigned long,id))objc_msgSend)(maker, sel_registerName("actionWithReason:options:targetURL:"), why, 4UL, NULL);      /* 4: fade to black */
    id set = action ? ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSSet"), sel_registerName("setWithObject:"), action) : NULL;
    if(!set) return 2;
    ((void(*)(id,SEL,id,id))objc_msgSend)(service, sel_registerName("sendActions:withResult:"), set, NULL);
    return 0;
}

unsigned char *moc_sys_icon(const char *bundle, size_t *size){
    id (*icon)(id) = (id(*)(id))sym(SBS,"SBSCopyIconImagePNGDataForDisplayIdentifier");
    id data = icon ? icon(text(bundle)) : NULL; unsigned char *out = NULL;
    *size = answers(data,"length") ? ((unsigned long(*)(id,SEL))objc_msgSend)(data, sel_registerName("length")) : 0;
    const void *bytes = *size && answers(data,"bytes") ? ((const void*(*)(id,SEL))objc_msgSend)(data, sel_registerName("bytes")) : NULL;
    if(bytes && (out = malloc(*size))) memcpy(out, bytes, *size);
    drop(data);
    return out;
}

int moc_sys_halt(void){
    id service = system_service();
    if(answers(service,"shutdown")){ ((void(*)(id,SEL))objc_msgSend)(service, sel_registerName("shutdown")); return 0; }
    if(answers(service,"shutdownAndReboot:")){ ((void(*)(id,SEL,signed char))objc_msgSend)(service, sel_registerName("shutdownAndReboot:"), 0); return 0; }
    return 1;
}

int moc_sys_reboot(void){
    id service = system_service();
    if(answers(service,"reboot")){ ((void(*)(id,SEL))objc_msgSend)(service, sel_registerName("reboot")); return 0; }
    if(answers(service,"shutdownAndReboot:")){ ((void(*)(id,SEL,signed char))objc_msgSend)(service, sel_registerName("shutdownAndReboot:"), 1); return 0; }
    return 1;
}
#else
typedef int moc_system_control_placeholder;
#endif

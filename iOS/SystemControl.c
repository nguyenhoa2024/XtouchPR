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
/* dlopen of a library that is loaded already takes 0.35 ms on an iPhone 7, a search in all images 0.1 ms: both are asked once. What was not found is asked again. */
static pthread_mutex_t names_mu = PTHREAD_MUTEX_INITIALIZER;
void *moc_library(const char *path){
    static struct { const char *path; void *handle; } known[48]; static int n; void *h = NULL;
    pthread_mutex_lock(&names_mu); for(int i = 0; i < n && !h; i++) if(!strcmp(known[i].path, path)) h = known[i].handle; pthread_mutex_unlock(&names_mu);
    if(h || !(h = dlopen(path, RTLD_LAZY))) return h;
    pthread_mutex_lock(&names_mu); int i = 0; while(i < n && strcmp(known[i].path, path)) i++;
    if(i == n && n < 48){ char *copy = strdup(path); if(copy){ known[n].path = copy; known[n++].handle = h; } }
    pthread_mutex_unlock(&names_mu); return h;
}
void *moc_symbol(const char *library, const char *name){
    static struct { const char *name; void *handle, *address; } known[512]; void *h = library ? moc_library(library) : RTLD_DEFAULT, *a = NULL; if(!h) return NULL;
    unsigned k = 5381; for(const char *c = name; *c; c++) k = k * 33 + (unsigned char)*c;
    pthread_mutex_lock(&names_mu); unsigned at = k % 512, tries = 0;
    for(; tries < 512 && known[at].name; tries++, at = (at + 1) % 512) if(known[at].handle == h && !strcmp(known[at].name, name)){ a = known[at].address; break; }
    pthread_mutex_unlock(&names_mu); if(a || !(a = dlsym(h, name))) return a;
    char *copy = strdup(name); pthread_mutex_lock(&names_mu); for(at = k % 512, tries = 0; tries < 400 && known[at].name; tries++) at = (at + 1) % 512;
    if(copy && !known[at].name){ known[at].handle = h; known[at].address = a; known[at].name = copy; copy = NULL; }
    pthread_mutex_unlock(&names_mu); free(copy); return a;
}
#define sym moc_symbol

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
/* Some properties of LSApplicationProxy (tags, version) are looked up when they are called: the class does not know the method, the object says that it answers. */
static int answers(id o, const char *name){
    if(!o) return 0;
    Class c = object_getClass(o); SEL s = sel_registerName(name), ask_it = sel_registerName("respondsToSelector:");
    return class_respondsToSelector(c, s) || (class_respondsToSelector(c, ask_it) && ((signed char(*)(id,SEL,SEL))objc_msgSend)(o, ask_it, s));
}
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

extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
/* The thread of a script has no pool that empties while it runs: what these functions ask for goes when they return, not when a script of days ends. */
#define POOLED(type, name, params, args) static type name##_ params; type moc_sys_##name params { void *pool = objc_autoreleasePoolPush(); type r = name##_ args; objc_autoreleasePoolPop(pool); return r; } static type name##_ params
int moc_sys_has_app(const char *bundle){
    moc_library("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices");
    void *pool = objc_autoreleasePoolPush();
    id kind = (id)objc_getClass("LSApplicationProxy"), app = answers(kind,"applicationProxyForIdentifier:") ? ((id(*)(id,SEL,id))objc_msgSend)(kind, sel_registerName("applicationProxyForIdentifier:"), text(bundle)) : NULL;
    const char *path = utf8(ask(ask(app,"bundleURL"),"path"));                  /* unknown identifiers get a proxy too, without a folder */
    int there = path && !access(path, F_OK);
    objc_autoreleasePoolPop(pool); return there;
}
char *moc_sys_apps(void){
    static const char *const fields[] = {"applicationIdentifier","localizedName","shortVersionString","applicationType"};
    moc_library("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices");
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

POOLED(int, open_app, (const char *bundle), (bundle)){
    int (*launch)(id, signed char) = (int(*)(id,signed char))sym(SBS,"SBSLaunchApplicationWithIdentifier");
    if(launch && launch(text(bundle), 0) == 0) return 0;                          /* works while this app is in the background too */
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!answers(space,"openApplicationWithBundleID:")) return 1;
    return ((signed char(*)(id,SEL,id))objc_msgSend)(space, sel_registerName("openApplicationWithBundleID:"), text(bundle)) ? 0 : 2;
}

POOLED(int, wake_app, (const char *bundle), (bundle)){
    int (*launch)(id, signed char) = (int(*)(id,signed char))sym(SBS,"SBSLaunchApplicationWithIdentifier");
    return !launch ? 1 : launch(text(bundle), 1) ? 2 : 0;
}

POOLED(int, open_url, (const char *address), (address)){
    id url = text(address) ? ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSURL"), sel_registerName("URLWithString:"), text(address)) : NULL;
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!url) return 2;
    static const char *const ways[] = {"openSensitiveURL:withOptions:","openURL:withOptions:"};
    for(int i = 0; i < 2; i++) if(answers(space,ways[i]) && ((signed char(*)(id,SEL,id,id))objc_msgSend)(space, sel_registerName(ways[i]), url, NULL)) return 0;
    return answers(space,ways[1]) ? 2 : 1;
}

POOLED(int, can_open_url, (const char *address), (address)){
    id url = text(address) ? ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSURL"), sel_registerName("URLWithString:"), text(address)) : NULL;
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!url || !answers(space,"applicationsAvailableForOpeningURL:")) return -1;
    id list = ((id(*)(id,SEL,id))objc_msgSend)(space, sel_registerName("applicationsAvailableForOpeningURL:"), url);
    return list && ((unsigned long(*)(id,SEL))objc_msgSend)(list, sel_registerName("count")) > 0;
}
int moc_sys_uninstall(const char *bundle){
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!answers(space,"uninstallApplication:withOptions:")) return 1;
    return ((signed char(*)(id,SEL,id,id))objc_msgSend)(space, sel_registerName("uninstallApplication:withOptions:"), text(bundle), NULL) ? 0 : 2;
}

/* SpringBoard names the application in front only to applications. The service, and scripts in processes of their own, read the layout of the display instead: one element for each application on
   it, none on the home screen. The monitor follows the changes by itself; its first answer takes a moment. NULL: cannot tell. */
static id g_layout;
static void layout_begin(void){
    moc_library("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices");
    id monitor = (id)objc_getClass("FBSDisplayLayoutMonitor"), how = ask((id)objc_getClass("FBSDisplayLayoutMonitorConfiguration"), "configurationForDefaultMainDisplayMonitor");
    if(how && answers(monitor,"monitorWithConfiguration:")) g_layout = ask(((id(*)(id,SEL,id))objc_msgSend)(monitor, sel_registerName("monitorWithConfiguration:"), how), "retain");
}
static char *front_of_layout(void){
    static pthread_once_t once = PTHREAD_ONCE_INIT; void *pool = objc_autoreleasePoolPush(); char *out = NULL;
    pthread_once(&once, layout_begin);
    id list = NULL; if(answers(g_layout,"currentLayout")) for(int i = 0; i < 25 && !count_of(list = ask(ask(g_layout,"currentLayout"),"elements")); i++) usleep(20000);
    long best = -1;
    for(unsigned long i = 0; i < count_of(list); i++){
        id e = at(list, i); const char *name = utf8(ask(e,"bundleIdentifier"));
        long level = answers(e,"level") ? ((long(*)(id,SEL))objc_msgSend)(e, sel_registerName("level")) : 0;
        if(!name || !*name || !answers(e,"isUIApplicationElement") || !((signed char(*)(id,SEL))objc_msgSend)(e, sel_registerName("isUIApplicationElement")) || level <= best) continue;
        best = level; free(out); out = strdup(name);
    }
    objc_autoreleasePoolPop(pool);
    return out;
}
POOLED(char *, front, (void), ()){
    id (*front)(void) = (id(*)(void))sym(SBS,"SBSCopyFrontmostApplicationDisplayIdentifier");
    unsigned (*port)(void) = (unsigned(*)(void))sym(SBS,"SBSSpringBoardServerPort");
    if(!front || !port || !port()) return NULL;
    id name = front(); const char *s = utf8(name);
    char *out = s && *s ? strdup(s) : front_of_layout();
    if(!out) out = strdup("com.apple.springboard");
    drop(name);
    return out;
}

/* This program again as one of its helpers ("--service", "--script-ui", …), not the application. */
static int helper(int pid, const char *exe){
    char mine[4096]; int mib[] = {CTL_KERN, KERN_PROCARGS2, pid}, words = 0; size_t n = 1 << 20;      /* less room gives the end of the block instead of its beginning */
    if(proc_pidpath(getpid(), mine, sizeof mine) <= 0 || strcmp(mine, exe)) return 0;
    char *args = malloc(n); if(!args || sysctl(mib, 3, args, &n, NULL, 0) || n < 8){ free(args); return 1; }        /* one of root */
    size_t i = sizeof(int);                                                       /* argc, path, zeros, argv[0], argv[1] */
    while(i < n && args[i]) i++;
    while(i < n && !args[i]) i++;
    for(; i < n && !words; i++) words += !args[i];
    int yes = i + 1 < n && args[i] == '-' && args[i + 1] == '-';
    free(args);
    return yes;
}
POOLED(int, pid, (const char *bundle, const char *path), (bundle, path)){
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
        if(!strncmp(p,path,n) && p[n] == '/' && !strchr(p + n + 1,'/') && !helper(all[i], exe)) found = all[i];           /* the executable itself, not an extension inside */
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

POOLED(char *, answer, (const char *question), (question)){
    id (*copy)(id) = (id(*)(id))sym("/usr/lib/libMobileGestalt.dylib","MGCopyAnswer");
    id a = copy ? copy(text(question)) : NULL;
    if(!a) return NULL;
    const char *s = utf8(answers(a,"UTF8String") ? a : ask(a, answers(a,"stringValue") ? "stringValue" : "description"));
    char *out = s ? strdup(s) : NULL;
    drop(a);
    return out;
}

/* What a task of the script typed into the alert that is open: the loop of that alert takes it over. */
static struct { pthread_mutex_t lock; unsigned long newest; int waiting; char *text[2]; } g_fill = {.lock = PTHREAD_MUTEX_INITIALIZER};
void moc_sys_alert_fill(const char *first, const char *second){
    const char *t[2] = {first, second};
    pthread_mutex_lock(&g_fill.lock);
    for(int i = 0; i < 2; i++){ free(g_fill.text[i]); g_fill.text[i] = t[i] ? strdup(t[i]) : NULL; }
    g_fill.waiting = 1;
    pthread_mutex_unlock(&g_fill.lock);
}
static id list_of(const char *const *texts, int n){
    id list = ask((id)objc_getClass("NSMutableArray"),"array");
    for(int i = 0; i < n && i < 2; i++) ((void(*)(id,SEL,id))objc_msgSend)(list, sel_registerName("addObject:"), text(texts[i] ? texts[i] : ""));
    return list;
}

/* System dialog above any application. Title, message, up to three button titles, up to two fields: their grey titles and the texts they begin with (`values`, NULL = empty). Returns the button (0…2), -1 closed or timed out, -2 not available. */
int moc_sys_alert(const char *title, const char *message, const char *const *buttons, int nbuttons, const char *const *fields, const char *const *values, int nfields, double timeout, int (*stop)(void *), void *ctx, char *answers_[2]){
    void *(*create)(void*, double, unsigned long, int*, id) = (void*(*)(void*,double,unsigned long,int*,id))sym(NULL,"CFUserNotificationCreate");
    int (*receive)(void*, double, unsigned long*) = (int(*)(void*,double,unsigned long*))sym(NULL,"CFUserNotificationReceiveResponse");
    int (*cancel)(void*) = (int(*)(void*))sym(NULL,"CFUserNotificationCancel");
    id (*typed)(void*, id, long) = (id(*)(void*,id,long))sym(NULL,"CFUserNotificationGetResponseValue");
    static const char *const keys[] = {"DefaultButtonTitle","AlternateButtonTitle","OtherButtonTitle"};
    if(!create || !receive || !cancel) return -2;
    id d = dictionary(); set(d,"AlertHeader",text(title)); set(d,"AlertMessage",text(message));
    for(int i = 0; i < nbuttons && i < 3; i++) set(d, keys[i], text(buttons[i]));
    int (*update)(void*, double, unsigned long, id) = (int(*)(void*,double,unsigned long,id))sym(NULL,"CFUserNotificationUpdate");
    unsigned long mine = 0;
    if(nfields > 0){
        set(d,"TextFieldTitles",list_of(fields, nfields)); if(values) set(d,"TextFieldValues",list_of(values, nfields));
        pthread_mutex_lock(&g_fill.lock); mine = ++g_fill.newest; g_fill.waiting = 0; pthread_mutex_unlock(&g_fill.lock);
    }
    int error = 0; void *n = create(NULL, 0, 3, &error, d);                         /* 3: plain level, no icon */
    if(!n || error){ drop((id)n); return -2; }
    unsigned long flags = 3; double waited = 0; int got = -1;
    for(;;){
        if(receive(n, 0.1, &flags) == 0){ got = (int)(flags & 3); if(got == 3) got = -1; break; }
        waited += 0.1;
        if(mine){
            id now = NULL;
            pthread_mutex_lock(&g_fill.lock);
            if(g_fill.waiting && g_fill.newest == mine){
                const char *t[2]; for(int i = 0; i < 2; i++) t[i] = g_fill.text[i] ? g_fill.text[i] : values && i < nfields ? values[i] : "";
                now = list_of(t, nfields); g_fill.waiting = 0;
            }
            pthread_mutex_unlock(&g_fill.lock);
            if(now && update){ set(d,"TextFieldValues",now); update(n, 0, 3, d); }
        }
        if((timeout > 0 && waited >= timeout) || (stop && stop(ctx))){ cancel(n); break; }
    }
    for(int i = 0; i < 2 && answers_; i++){ const char *s = got >= 0 && typed && i < nfields ? utf8(typed(n, text("TextFieldValues"), i)) : NULL; answers_[i] = s ? strdup(s) : NULL; }
    drop((id)n);
    return got;
}

static int terminate(const char *bundle, const char *why){
    id service = NULL;
    moc_library("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices");
    service = shared("FBSSystemService","sharedService");
    if(!answers(service,"terminateApplication:forReason:andReport:withDescription:")) return 1;
    ((void(*)(id,SEL,id,long long,signed char,id))objc_msgSend)(service, sel_registerName("terminateApplication:forReason:andReport:withDescription:"), text(bundle), 1LL, 0, text(why));
    return 0;
}
POOLED(int, quit, (const char *bundle), (bundle)){ return terminate(bundle, "quit by script"); }

static id system_service(void){
    moc_library("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices");
    return shared("FBSSystemService","sharedService");
}

/* ---- switches of the Settings application. value -1 asks. Returns 0 / 1 (the state, after setting: what the system says now), -1 not available, -2 refused. ---- */
#define PRIVATE(name) "/System/Library/PrivateFrameworks/" name ".framework/" name
static id truth(int on){ return ((id(*)(id,SEL,signed char))objc_msgSend)((id)objc_getClass("NSNumber"), sel_registerName("numberWithBool:"), (signed char)on); }
static int flag(id o, const char *name){ return answers(o,name) ? ((signed char(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) != 0 : -1; }
static void put_flag(id o, const char *name, int on){ if(answers(o,name)) ((void(*)(id,SEL,signed char))objc_msgSend)(o, sel_registerName(name), (signed char)on); }

/* Volume of what plays or would play, whatever application is in front. The number of the audio session stands still in a process without a session that is open. */
POOLED(double, volume, (double value), (value)){
    moc_library(PRIVATE("MediaExperience")); moc_library(PRIVATE("Celestial"));
    id c = shared("AVSystemController","sharedAVSystemController"); float now = -1; id name = NULL;
    if(value >= 0){
        if(!answers(c,"setActiveCategoryVolumeTo:")) return -1;
        ((signed char(*)(id,SEL,float))objc_msgSend)(c, sel_registerName("setActiveCategoryVolumeTo:"), value > 1 ? 1.f : (float)value); usleep(50000);
    }
    if(!answers(c,"getActiveCategoryVolume:andName:") || !((signed char(*)(id,SEL,float*,id*))objc_msgSend)(c, sel_registerName("getActiveCategoryVolume:andName:"), &now, &name)) return -1;
    return now;
}

static id wifi_device(id *manager){                                               /* the caller drops it */
    id (*make)(void*, int) = (id(*)(void*,int))sym(PRIVATE("MobileWiFi"),"WiFiManagerClientCreate"), (*list)(id) = (id(*)(id))sym(NULL,"WiFiManagerClientCopyDevices");
    static id kept; if(!kept && make) kept = make(NULL, 0);
    if(manager) *manager = kept;
    id all = kept && list ? list(kept) : NULL;
    id one = count_of(all) ? ask(at(all, 0), "retain") : NULL; drop(all);
    return one;
}
static int wifi(int value){
    id manager = NULL, device = wifi_device(&manager);
    int (*power)(id) = (int(*)(id))sym(NULL,"WiFiDeviceClientGetPower"); void (*set_power)(id, int) = (void(*)(id,int))sym(NULL,"WiFiDeviceClientSetPower");
    void (*property)(id, id, id) = (void(*)(id,id,id))sym(NULL,"WiFiManagerClientSetProperty");
    if(!manager || (value >= 0 && !property && !set_power)){ drop(device); return -1; }
    if(value >= 0){
        if(property) property(manager, text("AllowEnable"), truth(value));
        if(device && set_power) set_power(device, value);
        usleep(400000);
    }
    int now = device && power ? power(device) != 0 : value; drop(device);
    return now;
}
POOLED(char *, wifi_info, (void), ()){
    id device = wifi_device(NULL), (*current)(id) = (id(*)(id))sym(NULL,"WiFiDeviceClientCopyCurrentNetwork"), (*ssid)(id) = (id(*)(id))sym(NULL,"WiFiNetworkGetSSID");
    id (*property)(id, id) = (id(*)(id,id))sym(NULL,"WiFiNetworkGetProperty"), (*password)(id) = (id(*)(id))sym(NULL,"WiFiNetworkCopyPassword");
    int (*hidden)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsHidden"), (*wpa)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsWPA"), (*wep)(id) = (int(*)(id))sym(NULL,"WiFiNetworkIsWEP");
    id n = device && current ? current(device) : NULL;
    drop(device);
    if(!n || !ssid){ drop(n); return NULL; }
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
    moc_library(PRIVATE("BluetoothManager"));
    id m = shared("BluetoothManager","sharedInstance");
    if(!m) return -1;
    if(value >= 0){ put_flag(m,"setPowered:",value); put_flag(m,"setEnabled:",value); return value; }
    return flag(m,"enabled");
}
static int airplane(int value){
    moc_library(PRIVATE("AppSupport"));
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
POOLED(int, switch, (const char *name, int value), (name, value)){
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
    moc_library(PRIVATE("ManagedConfiguration"));
    id c = shared("MCProfileConnection","sharedConnection");
    if(!answers(c,"setValue:forSetting:")) return 1;
    int want = seconds > 0 && seconds < 2147483647 ? seconds : 0, before = moc_sys_autolock_now();
    ((void(*)(id,SEL,id,id))objc_msgSend)(c, sel_registerName("setValue:forSetting:"), number(want ? want : 2147483647), text("maxInactivity"));
    for(int i = 0; i < 100; i++){                                                 /* it gives no answer: refused is when the value stays what it was. Seen on phones: there after 140 to 205 ms */
        int now = moc_sys_autolock_now(); if(now < 0 || now == want || now != before) return 0;
        usleep(20000);
    }
    return 2;
}
/* seconds until the display locks by itself; 0 = never, -1 = not known (seen on iOS 15.8: "never" is kept as INT_MAX) */
POOLED(int, autolock_now, (void), ()){
    moc_library(PRIVATE("ManagedConfiguration"));
    id c = shared("MCProfileConnection","sharedConnection");
    if(!answers(c,"effectiveValueForSetting:")) return -1;
    id v = ((id(*)(id,SEL,id))objc_msgSend)(c, sel_registerName("effectiveValueForSetting:"), text("maxInactivity"));
    if(!v || !answers(v,"longLongValue")) return -1;
    long long s = ((long long(*)(id,SEL))objc_msgSend)(v, sel_registerName("longLongValue"));
    return s <= 0 || s >= 2147483647 ? 0 : (int)s;
}
/* backboardd, entitlement com.apple.backboard.displaybrightness */
double moc_sys_brightness(void){ static float (*_Atomic known)(void); float (*get)(void) = known; if(!get) known = get = (float(*)(void))sym(PRIVATE("BackBoardServices"),"BKSDisplayBrightnessGetCurrent"); double v = get ? get() : -1; return v >= 0 && v <= 1 ? v : -1; }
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
    moc_library(SBS);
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
    moc_library("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices");
    id service = system_service(), maker = (id)objc_getClass("SBSRelaunchAction");
    if(!answers(service,"sendActions:withResult:") || !answers(maker,"actionWithReason:options:targetURL:")) return 1;
    id why = ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), "RestartRenderServer");
    id action = ((id(*)(id,SEL,id,unsigned long,id))objc_msgSend)(maker, sel_registerName("actionWithReason:options:targetURL:"), why, 4UL, NULL);      /* 4: fade to black */
    id set = action ? ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSSet"), sel_registerName("setWithObject:"), action) : NULL;
    if(!set) return 2;
    ((void(*)(id,SEL,id,id))objc_msgSend)(service, sel_registerName("sendActions:withResult:"), set, NULL);
    return 0;
}

POOLED(unsigned char *, icon, (const char *bundle, size_t *size), (bundle, size)){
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

/* SystemControl.c: installed applications, SpringBoard restart, device restart. System services are looked up at run time and answer only when the entitlements signed into
   the app allow it (Entitlements.plist: no-sandbox, com.apple.frontboard.shutdown, com.apple.springboard.launchapplications). Nothing is patched and no other process is touched. */
#include "SystemControl.h"
#if defined(__APPLE__)
#include <objc/message.h>
#include <objc/runtime.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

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
        field(&t, ask(ask(app,"dataContainerURL"),"path")); put(&t,"\n",1);
    }
    if(t.failed){ free(t.s); return NULL; }
    return t.s;
}

int moc_sys_open_app(const char *bundle){
    id space = shared("LSApplicationWorkspace","defaultWorkspace");
    if(!answers(space,"openApplicationWithBundleID:")) return 1;
    id name = ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), bundle);
    return name && ((signed char(*)(id,SEL,id))objc_msgSend)(space, sel_registerName("openApplicationWithBundleID:"), name) ? 0 : 2;
}

static id system_service(void){
    dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY);
    return shared("FBSSystemService","sharedService");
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

int moc_sys_reboot(void){
    id service = system_service();
    if(answers(service,"reboot")){ ((void(*)(id,SEL))objc_msgSend)(service, sel_registerName("reboot")); return 0; }
    if(answers(service,"shutdownAndReboot:")){ ((void(*)(id,SEL,signed char))objc_msgSend)(service, sel_registerName("shutdownAndReboot:"), 1); return 0; }
    return 1;
}
#else
typedef int moc_system_control_placeholder;
#endif

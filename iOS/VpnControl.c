/* device.is_vpn_on, turn_on_vpn, turn_off_vpn and vpnconf.* for all VPN configurations of the device. Two parts: what the commands do (plain C, also run by tests/handbook.c with an imitation of
   the system, tests/vpnfake.h), and below the few calls to iOS.
   iOS side: NEConfigurationManager of NetworkExtension.framework holds the configurations, ne_session_* of libSystem (used by Apple's published configd sources, SCNetworkConnection.c) tells the state
   and starts and stops. Needs the entitlement com.apple.private.networkextension.configuration. Seen on iOS 15.8.8 as the user mobile: listing about 5 ms, the state about 1 ms. */
#include "VpnControl.h"
#if defined(__APPLE__) || defined(MOC_VPN_FAKE)
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>

enum { VPN_INVALID, VPN_DISCONNECTED, VPN_CONNECTING, VPN_CONNECTED, VPN_REASSERTING, VPN_DISCONNECTING, VPN_STATES };       /* ne_session_status_t, the same numbers as NEVPNStatus */
static const char *const STATE_NAMES[VPN_STATES] = {"invalid","disconnected","connecting","connected","reasserting","disconnecting"};
/* One configuration. `vpn`: Settings can switch it on; the others only stand in the list. grade: 1 made in Settings or by a tunnel application, 2 "personal VPN" of an application. One of each grade
   can be enabled at the same time. */
typedef struct { char id[37]; char *name; int vpn, enabled, grade; void *object; } Conf;
typedef struct { void *ctx; int (*stop)(void *); char why[400]; } Job;
static int fail(Job *j, const char *format, ...) __attribute__((format(printf, 2, 3)));
static int fail(Job *j, const char *format, ...){ va_list a; va_start(a, format); vsnprintf(j->why, sizeof j->why, format, a); va_end(a); return 1; }
static int by_id(const void *a, const void *b){ return strcmp(((const Conf*)a)->id, ((const Conf*)b)->id); }                 /* for qsort */
static int stopped(Job *j){ return j->stop && j->stop(j->ctx); }

/* The system. Each returns 0, or 1 with j->why; sys_state a state or -1. */
static int sys_load(Job *j, Conf **list, int *count);                  /* sorted by VPNID; give back with release_list */
static void sys_release(void *object);
static int sys_state(Job *j, const Conf *c);
static int sys_start(Job *j, const Conf *c);
static int sys_stop(Job *j, const Conf *c);
static int sys_enable(Job *j, const Conf *c, int on);                  /* saved when it returns 0 */
static int sys_remove(Job *j, const Conf *c);
static int sys_add(Job *j, const char *name, void *protocol, char id[37]);
#ifdef MOC_VPN_FAKE
#include "../tests/vpnfake.h"
#endif

static void release_list(Conf *list, int n){ for(int i = 0; i < n; i++){ free(list[i].name); sys_release(list[i].object); } free(list); }
static int active(int state){ return state == VPN_CONNECTING || state == VPN_CONNECTED || state == VPN_REASSERTING; }
/* The VPNID decides; a name counts only when no VPNID is equal, also when the name looks like one. */
static const Conf *find(const Conf *list, int n, const char *key){
    for(int i = 0; i < n; i++) if(!strcasecmp(list[i].id, key)) return list + i;
    for(int i = 0; i < n; i++) if(list[i].vpn && !strcmp(list[i].name, key)) return list + i;
    for(int i = 0; i < n; i++) if(!strcmp(list[i].name, key)) return list + i;
    return NULL;
}
/* The configuration with the tick in Settings: the regular one before a personal VPN. */
static const Conf *chosen(const Conf *list, int n){
    const Conf *personal = NULL;
    for(int i = 0; i < n; i++) if(list[i].vpn && list[i].enabled){ if(list[i].grade != 2) return list + i; if(!personal) personal = list + i; }
    return personal;
}
/* Waits up to ms until the state is one of the bits in `wanted`. Returns the last state. */
static int wait_state(Job *j, const Conf *c, unsigned wanted, int ms){
    for(int t = 0;; t += 50){ int s = sys_state(j, c); if(s < 0 || (wanted >> s & 1) || t >= ms || stopped(j)) return s; usleep(50000); }
}
#define BIT(s) (1u << (s))
enum { RUNNING = BIT(VPN_CONNECTING) | BIT(VPN_CONNECTED) | BIT(VPN_REASSERTING), RESTING = BIT(VPN_INVALID) | BIT(VPN_DISCONNECTED) };

/* "Connected" may take long or never happen: the answer says only that iOS began. */
static int start(Job *j, const Conf *c){
    int s = wait_state(j, c, ~BIT(VPN_DISCONNECTING), 5000);          /* on right after off: iOS ignores a start while the old session is still closing */
    if(s < 0) return 1;
    if(active(s)) return 0;
    if(stopped(j)) return fail(j, "script đã dừng");
    if(sys_start(j, c)) return 1;
    s = wait_state(j, c, RUNNING, 2000);
    return s < 0 ? 1 : active(s) ? 0 : fail(j, "iOS không bắt đầu kết nối VPN %s (trạng thái %s)", c->name, STATE_NAMES[s]);
}
static int stop(Job *j, const Conf *c){
    int s = sys_state(j, c);
    if(s < 0) return 1;
    if(!active(s)) return 0;
    if(sys_stop(j, c)) return 1;
    s = wait_state(j, c, RESTING | BIT(VPN_DISCONNECTING), 2000);
    return s < 0 ? 1 : active(s) ? fail(j, "iOS không ngắt VPN %s (trạng thái %s)", c->name, STATE_NAMES[s]) : 0;
}
static int select_conf(Job *j, const char *key, const Conf *list, int n){
    const Conf *c = find(list, n, key);
    if(!c) return fail(j, "không có cấu hình VPN %s", key);
    if(!c->vpn) return fail(j, "%s không phải cấu hình VPN bật được", c->name);
    if(!c->enabled && sys_enable(j, c, 1)) return 1;
    /* Saving an enabled configuration takes the tick away from the one that had it. Look, instead of believing. */
    Conf *now = NULL; int m = 0, rc = sys_load(j, &now, &m), seen = 0;
    for(int i = 0; !rc && i < m; i++) if(!strcmp(now[i].id, c->id)) seen = now[i].enabled;
    if(!rc && !seen) rc = fail(j, "iOS không lưu lựa chọn VPN %s", c->name);
    for(int i = 0; !rc && i < m; i++) if(now[i].vpn && now[i].enabled && now[i].grade == c->grade && strcmp(now[i].id, c->id)) rc = sys_enable(j, now + i, 0);
    release_list(now, m);
    return rc;
}

typedef struct { char *s; size_t n, cap; int failed; } Out;
static void put(Out *o, const char *s, size_t n){
    if(o->failed) return;
    if(o->n + n + 1 > o->cap){ size_t cap = (o->n + n + 1) * 2; char *p = realloc(o->s, cap); if(!p){ o->failed = 1; return; } o->s = p; o->cap = cap; }
    memcpy(o->s + o->n, s, n); o->n += n; o->s[o->n] = 0;
}
static void raw(Out *o, const char *s){ put(o, s, strlen(s)); }
static void quoted(Out *o, const char *s){
    if(!s) s = "";
    raw(o, "\"");
    for(; *s; s++){ char b[8]; if(*s == '"' || *s == '\\'){ b[0] = '\\'; b[1] = *s; put(o, b, 2); } else if((unsigned char)*s < 32){ snprintf(b, sizeof b, "\\u%04x", *s); raw(o, b); } else put(o, s, 1); }
    raw(o, "\"");
}

char *moc_vpn_run(const char *kind, const char *key, void *protocol, void *ctx, int (*stop_asked)(void *)){
    Job j = {ctx, stop_asked, ""}; Out o = {0}; Conf *list = NULL; int n = 0;
    int rc = sys_load(&j, &list, &n);
    const Conf *c = rc ? NULL : chosen(list, n);
    if(rc) ;
    else if(!strcmp(kind, "vpn_list")){
        raw(&o, "{\"list\":[");
        for(int i = 0; i < n; i++){ raw(&o, i ? ",{\"dispName\":" : "{\"dispName\":"); quoted(&o, list[i].name); raw(&o, ",\"VPNID\":"); quoted(&o, list[i].id); raw(&o, "}"); }
        raw(&o, "]}");
    } else if(!strcmp(kind, "vpn_selected")){
        if(c){ raw(&o, "{\"id\":"); quoted(&o, c->id); raw(&o, "}"); }
    } else if(!strcmp(kind, "vpn_status")){
        int s = c ? sys_state(&j, c) : 0;
        if(s < 0) rc = 1; else if(c){ raw(&o, "{\"state\":"); quoted(&o, STATE_NAMES[s]); raw(&o, "}"); }
    } else if(!strcmp(kind, "vpn_on")){                                    /* any VPN that runs, not only the chosen one; only an enabled one can */
        int on = 0;
        for(int i = 0; i < n && !on && !rc; i++) if(list[i].vpn && list[i].enabled){ int s = sys_state(&j, list + i); if(s < 0) rc = 1; else if(active(s)) on = s; }
        if(on){ raw(&o, "{\"on\":true,\"state\":"); quoted(&o, STATE_NAMES[on]); raw(&o, "}"); } else raw(&o, "{\"on\":false}");
    } else if(!strcmp(kind, "vpn_off")){
        for(int i = 0; i < n && !rc; i++) if(list[i].vpn && list[i].enabled) rc = stop(&j, list + i);
    } else if(!strcmp(kind, "vpn_connect") || !strcmp(kind, "vpn_disconnect")){
        rc = !c ? fail(&j, "chưa chọn cấu hình VPN") : kind[4] == 'c' ? start(&j, c) : stop(&j, c);
    } else if(!strcmp(kind, "vpn_select")) rc = select_conf(&j, key, list, n);
    else if(!strcmp(kind, "vpn_delete")){
        const Conf *d = find(list, n, key);
        /* The list of the original also shows configurations that are no VPN (com.apple.preferences.networkprivacy: what applications may do in the local network). Those stay. */
        rc = !d ? fail(&j, "không có cấu hình VPN %s", key) : !d->vpn ? fail(&j, "%s không phải cấu hình VPN, không xoá", d->name) : sys_remove(&j, d);
        if(!rc){ raw(&o, "{\"id\":"); quoted(&o, d->id); raw(&o, "}"); }
    } else if(!strcmp(kind, "vpn_create")){
        char id[37] = "";
        rc = sys_add(&j, key, protocol, id);
        if(!rc){ raw(&o, "{\"id\":"); quoted(&o, id); raw(&o, "}"); }
    } else rc = fail(&j, "%s: không có lệnh này", kind);
    release_list(list, n);
    if(rc){ o.n = 0; raw(&o, "{\"error\":"); quoted(&o, *j.why ? j.why : "iOS không trả lời"); raw(&o, "}"); }
    else if(!o.n) raw(&o, "{}");
    if(o.failed){ free(o.s); return NULL; }
    return o.s;
}
#endif

#if defined(__APPLE__)
#include <dispatch/dispatch.h>
#include <dlfcn.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdatomic.h>
#include <uuid/uuid.h>

static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o, name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static const char *utf8(id s){ return answers(s, "UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(s, sel_registerName("UTF8String")) : NULL; }
static id text(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static void give(id o, const char *name, id v){ ((void(*)(id,SEL,id))objc_msgSend)(o, sel_registerName(name), v); }
static id keep(id o){ return o ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName("retain")) : NULL; }
static void drop(id o){ if(o) ((void(*)(id,SEL))objc_msgSend)(o, sel_registerName("release")); }
static void sys_release(void *object){ drop((id)object); }

/* An answer that iOS gives on another thread, for a script that may be stopped before it comes: whoever lets go last clears up. */
typedef struct { dispatch_semaphore_t done; atomic_int users; id value, error; int number; } Answer;
static Answer *answer_new(void){ Answer *a = calloc(1, sizeof *a); if(a){ a->done = dispatch_semaphore_create(0); atomic_init(&a->users, 2); } return a; }
static void answer_leave(Answer *a){ if(atomic_fetch_sub(&a->users, 1) == 1){ drop(a->value); drop(a->error); dispatch_release(a->done); free(a); } }
static void answer_give(Answer *a, id value, id error, int number){ a->value = keep(value); a->error = keep(error); a->number = number; dispatch_semaphore_signal(a->done); answer_leave(a); }
static int answer_wait(Job *j, Answer *a, int ms){                      /* 0 = there */
    for(int t = 0; dispatch_semaphore_wait(a->done, dispatch_time(DISPATCH_TIME_NOW, 50 * (int64_t)NSEC_PER_MSEC)); ){
        if(stopped(j)) return fail(j, "script đã dừng");
        if((t += 50) >= ms) return fail(j, "iOS không trả lời");
    }
    return 0;
}
static dispatch_queue_t queue(void){ return dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0); }

static id manager(Job *j, const char *method){
    id m = ask((id)objc_getClass("NEConfigurationManager"), "sharedManagerForAllUsers");
    if(answers(m, method)) return m;
    fail(j, "iOS này không cho đọc hay đổi cấu hình VPN"); return NULL;
}
static int refused(Job *j, id error){                                  /* 0 = no error */
    if(!error) return 0;
    const char *s = utf8(ask(error, "localizedDescription")); return fail(j, "iOS từ chối: %s", s ? s : "không rõ lý do");
}
/* What the original shows in its list: the configurations of all users and of root, which it runs as, thus no VPN is missing. Not those of another service (com.apple.commcenter.ne.cellularusage,
   uid 25 = AAAA00000019). */
static int listed(id m, id c){
    id owners = answers(m, "getConfigurationUserUUID:") ? ((id(*)(id,SEL,id))objc_msgSend)(m, sel_registerName("getConfigurationUserUUID:"), c) : NULL;
    const char *s = utf8(ask(owners, "description"));
    return !s || strstr(s, "00000000-0000-0000-0000-000000000000") || strstr(s, "FFFFEEEE-DDDD-CCCC-BBBB-AAAA00000000");
}
static int sys_load(Job *j, Conf **list, int *count){
    id m = manager(j, "loadConfigurationsWithCompletionQueue:handler:"); if(!m) return 1;
    Answer *a = answer_new(); if(!a) return fail(j, "hết bộ nhớ");
    ((void(*)(id,SEL,dispatch_queue_t,void(^)(id,id)))objc_msgSend)(m, sel_registerName("loadConfigurationsWithCompletionQueue:handler:"), queue(), ^(id all, id error){ answer_give(a, all, error, 0); });
    int rc = answer_wait(j, a, 5000) || refused(j, a->error), n = 0;
    unsigned long total = !rc && answers(a->value, "count") ? ((unsigned long(*)(id,SEL))objc_msgSend)(a->value, sel_registerName("count")) : 0;      /* no list and no error: there is none */
    Conf *out = calloc(total + 1, sizeof *out); if(!out && !rc) rc = fail(j, "hết bộ nhớ");
    for(unsigned long i = 0; !rc && i < total; i++){
        id c = ((id(*)(id,SEL,unsigned long))objc_msgSend)(a->value, sel_registerName("objectAtIndex:"), i), vpn = ask(c, "VPN");
        const char *uuid = utf8(ask(ask(c, "identifier"), "UUIDString")), *name = utf8(ask(c, "name"));
        if(!uuid || strlen(uuid) != 36 || !(vpn || ask(c, "appVPN") || ask(c, "alwaysOnVPN") || listed(m, c))) continue;
        Conf *o = out + n; if(!(o->name = strdup(name ? name : ""))){ rc = fail(j, "hết bộ nhớ"); break; }
        n++; memcpy(o->id, uuid, 37); o->object = keep(c); o->vpn = vpn != NULL; o->grade = answers(c, "grade") ? (int)((long long(*)(id,SEL))objc_msgSend)(c, sel_registerName("grade")) : 1;
        o->enabled = answers(vpn, "isEnabled") && ((_Bool(*)(id,SEL))objc_msgSend)(vpn, sel_registerName("isEnabled"));
    }
    answer_leave(a);
    if(rc){ release_list(out, n); return rc; }
    qsort(out, (size_t)n, sizeof *out, by_id); *list = out; *count = n; return 0;
}

static struct { void *(*create)(const unsigned char *, int); void (*release)(void *); void (*status)(void *, dispatch_queue_t, void (^)(int)); void (*start)(void *), (*stop)(void *); int ready; } ne;
static void ne_find(void *unused){
    (void)unused;
    ne.create = (void*(*)(const unsigned char*,int))dlsym(RTLD_DEFAULT, "ne_session_create"); ne.release = (void(*)(void*))dlsym(RTLD_DEFAULT, "ne_session_release");
    ne.status = (void(*)(void*,dispatch_queue_t,void(^)(int)))dlsym(RTLD_DEFAULT, "ne_session_get_status");
    ne.start = (void(*)(void*))dlsym(RTLD_DEFAULT, "ne_session_start"); ne.stop = (void(*)(void*))dlsym(RTLD_DEFAULT, "ne_session_stop");
    ne.ready = ne.create && ne.release && ne.status && ne.start && ne.stop;
}
/* The state of the configuration, after a command when there is one: 0 only look, 1 start, 2 stop. The question goes the same way as the command, so with the answer the command has arrived. */
static int talk(Job *j, const Conf *c, int command){
    static dispatch_once_t once; dispatch_once_f(&once, NULL, ne_find);
    uuid_t id; void *s = ne.ready && !uuid_parse(c->id, id) ? ne.create(id, 1) : NULL;                                     /* 1 = NESessionTypeVPN */
    if(!s){ fail(j, "iOS này không cho hỏi trạng thái VPN"); return -1; }
    if(command) (command == 1 ? ne.start : ne.stop)(s);
    Answer *a = answer_new(); if(!a){ ne.release(s); fail(j, "hết bộ nhớ"); return -1; }
    ne.status(s, queue(), ^(int v){ answer_give(a, NULL, NULL, v); });
    int v = answer_wait(j, a, 3000) ? -1 : a->number < 0 || a->number >= VPN_STATES ? VPN_INVALID : a->number;
    if(v >= 0) ne.release(s);                                           /* otherwise iOS may still use it */
    answer_leave(a);
    return v;
}
static int sys_state(Job *j, const Conf *c){ return talk(j, c, 0); }
static int sys_start(Job *j, const Conf *c){ return talk(j, c, 1) < 0; }
static int sys_stop(Job *j, const Conf *c){ return talk(j, c, 2) < 0; }

static int change(Job *j, const char *method, id config){               /* saveConfiguration… or removeConfiguration… */
    id m = manager(j, method); if(!m) return 1;
    Answer *a = answer_new(); if(!a) return fail(j, "hết bộ nhớ");
    ((void(*)(id,SEL,id,dispatch_queue_t,void(^)(id)))objc_msgSend)(m, sel_registerName(method), config, queue(), ^(id error){ answer_give(a, NULL, error, 0); });
    int rc = answer_wait(j, a, 15000) || refused(j, a->error);
    answer_leave(a);
    return rc;
}
static void set_enabled(id config, int on){ id vpn = ask(config, "VPN"); if(answers(vpn, "setEnabled:")) ((void(*)(id,SEL,_Bool))objc_msgSend)(vpn, sel_registerName("setEnabled:"), on != 0); }
static int sys_enable(Job *j, const Conf *c, int on){
    set_enabled((id)c->object, on);
    if(!change(j, "saveConfiguration:withCompletionQueue:handler:", (id)c->object)) return 0;
    set_enabled((id)c->object, !on);                                    /* the manager keeps this object: it must not say what was not saved */
    return 1;
}
static int sys_remove(Job *j, const Conf *c){ return change(j, "removeConfiguration:withCompletionQueue:handler:", (id)c->object); }
static int sys_add(Job *j, const char *name, void *protocol, char id_out[37]){
    Class kind = objc_getClass("NEConfiguration"), part = objc_getClass("NEVPN");
    if(!protocol || !kind || !part || !class_getInstanceMethod(kind, sel_registerName("initWithName:grade:"))) return fail(j, "iOS này không cho tạo cấu hình VPN");
    id config = ((id(*)(id,SEL,id,long long))objc_msgSend)(ask((id)kind, "alloc"), sel_registerName("initWithName:grade:"), text(name), 1), vpn = ask((id)part, "new"), wrong = ask((id)objc_getClass("NSMutableArray"), "array");
    int rc = 0; const char *s;
    if(!answers(config, "setVPN:") || !answers(vpn, "setProtocol:")) rc = fail(j, "iOS này không cho tạo cấu hình VPN");
    else {
        give(vpn, "setProtocol:", (id)protocol); give(config, "setVPN:", vpn); set_enabled(config, 0);
        if(answers(config, "checkValidityAndCollectErrors:") && !((_Bool(*)(id,SEL,id))objc_msgSend)(config, sel_registerName("checkValidityAndCollectErrors:"), wrong)){
            s = utf8(((id(*)(id,SEL,id))objc_msgSend)(wrong, sel_registerName("componentsJoinedByString:"), text(", "))); rc = fail(j, "cấu hình VPN không hợp lệ: %s", s ? s : "");
        }
        if(!rc) rc = change(j, "saveConfiguration:withCompletionQueue:handler:", config);
        s = rc ? NULL : utf8(ask(ask(config, "identifier"), "UUIDString"));
        if(!rc) snprintf(id_out, 37, "%s", s ? s : "");
    }
    drop(vpn); drop(config);
    return rc;
}
void *moc_vpn_l2tp(void *secret, const char *group, int send_all){
    id p = ask((id)objc_getClass("NEVPNProtocolL2TP"), "new"), v4 = ask(p, "IPv4Settings");
    if(!answers(p, "setSharedSecretReference:") || !answers(p, "setMachineAuthenticationMethod:") || !answers(v4, "setOverridePrimary:")){ drop(p); return NULL; }
    if(secret) give(p, "setSharedSecretReference:", (id)secret);
    ((void(*)(id,SEL,long long))objc_msgSend)(p, sel_registerName("setMachineAuthenticationMethod:"), secret ? 1 : 0);          /* 1 shared secret, 2 certificate (2 without one: "Missing machine identity") */
    if(group && *group && answers(p, "setLocalIdentifier:")) give(p, "setLocalIdentifier:", text(group));
    ((void(*)(id,SEL,_Bool))objc_msgSend)(v4, sel_registerName("setOverridePrimary:"), send_all != 0);
    return p;
}
#endif

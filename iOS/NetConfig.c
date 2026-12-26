/* NetConfig.c: the network settings of iOS for wificonf, ethconf and app.local_network_permissions. Everything reads, except moc_netconfig_write (set_config).
   SCPreferences and SCDynamicStore of SystemConfiguration.framework give the services and the sets, MobileWiFi.framework the remembered Wi-Fi networks (entitlement com.apple.wifi.manager-access),
   NEConfigurationManager of NetworkExtension.framework the local network choices (entitlement com.apple.private.networkextension.configuration).
   Everything is looked up at run time; Core Foundation objects are used as Objective-C objects, so this file needs no framework header. */
#include "NetConfig.h"
#if defined(__APPLE__)
#include <dispatch/dispatch.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "SystemControl.h"

extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
#define SYSTEM_CONFIGURATION "/System/Library/Frameworks/SystemConfiguration.framework/SystemConfiguration"
#define MOBILE_WIFI "/System/Library/PrivateFrameworks/MobileWiFi.framework/MobileWiFi"
#define NETWORK_EXTENSION "/System/Library/Frameworks/NetworkExtension.framework/NetworkExtension"

static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o, name) ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName(name)) : NULL; }
static const char *utf8(id s){ return answers(s, "UTF8String") ? ((const char*(*)(id,SEL))objc_msgSend)(s, sel_registerName("UTF8String")) : NULL; }
static id text(const char *s){ return ((id(*)(id,SEL,const char*))objc_msgSend)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s); }
static id keep(id o){ return o ? ((id(*)(id,SEL))objc_msgSend)(o, sel_registerName("retain")) : NULL; }
static void drop(id o){ if(o) ((void(*)(id,SEL))objc_msgSend)(o, sel_registerName("release")); }
static unsigned long count_of(id list){ return answers(list, "count") ? ((unsigned long(*)(id,SEL))objc_msgSend)(list, sel_registerName("count")) : 0; }
static id at(id list, unsigned long i){ return ((id(*)(id,SEL,unsigned long))objc_msgSend)(list, sel_registerName("objectAtIndex:"), i); }
static id of(id dict, const char *key){ return answers(dict, "objectForKey:") ? ((id(*)(id,SEL,id))objc_msgSend)(dict, sel_registerName("objectForKey:"), text(key)) : NULL; }
static void put(id dict, const char *key, id value){ if(value) ((void(*)(id,SEL,id,id))objc_msgSend)(dict, sel_registerName("setObject:forKey:"), value, text(key)); }
static int is_kind(id o, const char *class_name){ Class c = objc_getClass(class_name); return o && c && ((_Bool(*)(id,SEL,Class))objc_msgSend)(o, sel_registerName("isKindOfClass:"), c); }

/* The stored settings: through SCPreferences, else the file itself. 1 = there. */
static int stored(id into){
    id (*create)(void*, id, id) = (id(*)(void*,id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesCreate");
    id (*value)(id, id) = (id(*)(id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesGetValue");
    id prefs = create && value ? create(NULL, text("XtouchPR"), NULL) : NULL, services = NULL, sets = NULL, current = NULL;
    if(prefs){ services = value(prefs, text("NetworkServices")); sets = value(prefs, text("Sets")); current = value(prefs, text("CurrentSet")); }
    if(!is_kind(services, "NSDictionary")){
        id file = ((id(*)(id,SEL,id))objc_msgSend)((id)objc_getClass("NSDictionary"), sel_registerName("dictionaryWithContentsOfFile:"), text("/private/var/preferences/SystemConfiguration/preferences.plist"));
        services = of(file, "NetworkServices"); sets = of(file, "Sets"); current = of(file, "CurrentSet");
    }
    int found = is_kind(services, "NSDictionary");
    if(found){ put(into, "NetworkServices", services); if(is_kind(sets, "NSDictionary")) put(into, "Sets", sets); if(is_kind(current, "NSString")) put(into, "CurrentSet", current); }
    drop(prefs);                                                          /* after the values went into the dictionary, which keeps them */
    return found;
}
/* The service and the interface the device reaches the network through. */
static void primary(id into){
    id (*create)(void*, id, void*, void*) = (id(*)(void*,id,void*,void*))moc_symbol(SYSTEM_CONFIGURATION, "SCDynamicStoreCreate");
    id (*copy)(id, id) = (id(*)(id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCDynamicStoreCopyValue");
    id store = create && copy ? create(NULL, text("XtouchPR"), NULL, NULL) : NULL;
    id state = store ? copy(store, text("State:/Network/Global/IPv4")) : NULL;
    if(is_kind(state, "NSDictionary")){
        id service = of(state, "PrimaryService"), interface = of(state, "PrimaryInterface");
        if(is_kind(service, "NSString")) put(into, "PrimaryService", service);
        if(is_kind(interface, "NSString")) put(into, "PrimaryInterface", interface);
    }
    drop(state); drop(store);
}
/* The Wi-Fi networks the device remembers and the one it is on. Nothing is added when iOS does not answer. */
static void wifi(id into){
    id (*make)(void*, int) = (id(*)(void*,int))moc_symbol(MOBILE_WIFI, "WiFiManagerClientCreate");
    id (*networks)(id) = (id(*)(id))moc_symbol(MOBILE_WIFI, "WiFiManagerClientCopyNetworks"), (*devices)(id) = (id(*)(id))moc_symbol(MOBILE_WIFI, "WiFiManagerClientCopyDevices");
    id (*now)(id) = (id(*)(id))moc_symbol(MOBILE_WIFI, "WiFiDeviceClientCopyCurrentNetwork"), (*ssid)(id) = (id(*)(id))moc_symbol(MOBILE_WIFI, "WiFiNetworkGetSSID");
    static _Atomic(id) kept;                                               /* one client for the process: iOS takes a moment to make one */
    id manager = atomic_load(&kept);
    if(!manager && make){ id fresh = make(NULL, 0), none = NULL; if(fresh && !atomic_compare_exchange_strong(&kept, &none, fresh)) drop(fresh); manager = atomic_load(&kept); }
    if(!manager || !ssid) return;
    id all = networks ? networks(manager) : NULL;
    if(all){
        id names = ask((id)objc_getClass("NSMutableArray"), "array");
        for(unsigned long i = 0, n = count_of(all); i < n; i++){ id name = ssid(at(all, i)); if(is_kind(name, "NSString")) ((void(*)(id,SEL,id))objc_msgSend)(names, sel_registerName("addObject:"), name); }
        put(into, "SavedWiFi", names); drop(all);
    }
    id list = devices ? devices(manager) : NULL;
    if(count_of(list) && now){
        id network = now(at(list, 0)), name = network ? ssid(network) : NULL;
        if(is_kind(name, "NSString")) put(into, "CurrentWiFi", name);
        drop(network);
    }
    drop(list);
}
char *moc_netconfig_copy(size_t *size, char **why){
    void *pool = objc_autoreleasePoolPush(); char *out = NULL;
    moc_library(SYSTEM_CONFIGURATION);
    id all = ask((id)objc_getClass("NSMutableDictionary"), "dictionary");
    if(!all || !stored(all)){ if(why) *why = strdup("network configuration: iOS does not let this application read the network settings"); }
    else{
        primary(all); wifi(all);
        id data = ((id(*)(id,SEL,id,unsigned long,unsigned long,id*))objc_msgSend)((id)objc_getClass("NSPropertyListSerialization"), sel_registerName("dataWithPropertyList:format:options:error:"), all, 100UL, 0UL, NULL);     /* 100: XML */
        unsigned long n = answers(data, "length") ? ((unsigned long(*)(id,SEL))objc_msgSend)(data, sel_registerName("length")) : 0;
        const void *bytes = n ? ((const void*(*)(id,SEL))objc_msgSend)(data, sel_registerName("bytes")) : NULL;
        if(bytes && (out = malloc(n + 1))){ memcpy(out, bytes, n); out[n] = 0; if(size) *size = n; }
        else if(why) *why = strdup("network configuration: the settings of iOS cannot be written as a property list");
    }
    objc_autoreleasePoolPop(pool);
    return out;
}

/* ---------- the one write: parts of a stored service ---------- */
static void refuse(char **why, const char *step){
    int (*code)(void) = (int(*)(void))moc_symbol(SYSTEM_CONFIGURATION, "SCError"); const char *(*told)(int) = (const char*(*)(int))moc_symbol(SYSTEM_CONFIGURATION, "SCErrorString");
    const char *reason = code && told ? told(code()) : NULL; char line[300];
    snprintf(line, sizeof line, "network configuration: iOS refused to %s (%s)", step, reason && *reason ? reason : "no reason given");
    if(why && !*why) *why = strdup(line);
}
int moc_netconfig_write(const char *service, const char *plist, size_t size, char **why){
    typedef unsigned char Flag;
    void *pool = objc_autoreleasePoolPush(); int done = 0;
    moc_library(SYSTEM_CONFIGURATION);
    id (*create)(void*, id, id) = (id(*)(void*,id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesCreate");
    id (*create_as)(void*, id, id, const void*) = (id(*)(void*,id,id,const void*))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesCreateWithAuthorization");
    const void **by_entitlement = (const void**)moc_symbol(SYSTEM_CONFIGURATION, "kSCPreferencesUseEntitlementAuthorization");      /* a process that is not root writes through the helper of configd */
    Flag (*lock)(id, Flag) = (Flag(*)(id,Flag))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesLock"), (*unlock)(id) = (Flag(*)(id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesUnlock");
    id (*get)(id, id) = (id(*)(id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesPathGetValue");
    Flag (*set)(id, id, id) = (Flag(*)(id,id,id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesPathSetValue");
    Flag (*commit)(id) = (Flag(*)(id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesCommitChanges"), (*apply)(id) = (Flag(*)(id))moc_symbol(SYSTEM_CONFIGURATION, "SCPreferencesApplyChanges");
    id data = plist && size ? ((id(*)(id,SEL,const void*,unsigned long))objc_msgSend)((id)objc_getClass("NSData"), sel_registerName("dataWithBytes:length:"), plist, (unsigned long)size) : NULL;
    id parts = data ? ((id(*)(id,SEL,id,unsigned long,void*,id*))objc_msgSend)((id)objc_getClass("NSPropertyListSerialization"), sel_registerName("propertyListWithData:options:format:error:"), data, 0UL, NULL, NULL) : NULL;
    id names = ask(parts, "allKeys"); unsigned long n = count_of(names); int fit = service && *service && !strchr(service, '/') && is_kind(parts, "NSDictionary") && n > 0;
    for(unsigned long i = 0; fit && i < n; i++) if(!is_kind(at(names, i), "NSString") || !is_kind(((id(*)(id,SEL,id))objc_msgSend)(parts, sel_registerName("objectForKey:"), at(names, i)), "NSDictionary") || strchr(utf8(at(names, i)), '/')) fit = 0;
    if(!fit){ if(why) *why = strdup("network configuration: nothing that can be written was given"); }
    else if(!create || !lock || !unlock || !get || !set || !commit || !apply){ if(why) *why = strdup("network configuration: this iOS has no SCPreferences to write with"); }
    else{
        id prefs = geteuid() != 0 && create_as && by_entitlement && *by_entitlement ? create_as(NULL, text("XtouchPR"), NULL, *by_entitlement) : create(NULL, text("XtouchPR"), NULL);
        char path[400]; snprintf(path, sizeof path, "/NetworkServices/%s", service);
        if(!prefs) refuse(why, "open the network settings");
        else if(!lock(prefs, 1)) refuse(why, "lock the network settings");
        else{
            if(!is_kind(get(prefs, text(path)), "NSDictionary")){ if(why) *why = strdup("network configuration: iOS has no such network service"); }
            else{
                int all = 1;
                for(unsigned long i = 0; all && i < n; i++){
                    char part[600]; snprintf(part, sizeof part, "%s/%s", path, utf8(at(names, i)));
                    if(!set(prefs, text(part), ((id(*)(id,SEL,id))objc_msgSend)(parts, sel_registerName("objectForKey:"), at(names, i)))){ refuse(why, "store the settings"); all = 0; }
                }
                if(all && !commit(prefs)) refuse(why, "save the network settings"); else if(all && !apply(prefs)) refuse(why, "apply the network settings"); else if(all) done = 1;
            }
            unlock(prefs);
        }
        drop(prefs);
    }
    objc_autoreleasePoolPop(pool);
    return done;
}

/* An answer that iOS gives on another thread: whoever lets go last clears up. */
typedef struct { dispatch_semaphore_t done; atomic_int users; id value, error; } Answer;
static void answer_leave(Answer *a){ if(atomic_fetch_sub(&a->users, 1) == 1){ drop(a->value); drop(a->error); dispatch_release(a->done); free(a); } }
char *moc_netconfig_local_network(const char *bundle, char **why){
    void *pool = objc_autoreleasePoolPush(); char *out = NULL; const char *refusal = NULL;
    moc_library(NETWORK_EXTENSION);
    id m = ask((id)objc_getClass("NEConfigurationManager"), "sharedManagerForAllUsers");
    Answer *a = NULL;
    if(!bundle || !answers(m, "loadConfigurationsWithCompletionQueue:handler:")) refusal = "app.local_network_permissions: this iOS has no NEConfigurationManager";
    else if(!(a = calloc(1, sizeof *a))) refusal = "app.local_network_permissions: no memory";
    else{
        a->done = dispatch_semaphore_create(0); atomic_init(&a->users, 2);
        ((void(*)(id,SEL,dispatch_queue_t,void(^)(id,id)))objc_msgSend)(m, sel_registerName("loadConfigurationsWithCompletionQueue:handler:"), dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0),
            ^(id all, id error){ a->value = keep(all); a->error = keep(error); dispatch_semaphore_signal(a->done); answer_leave(a); });
        if(dispatch_semaphore_wait(a->done, dispatch_time(DISPATCH_TIME_NOW, 5 * (int64_t)NSEC_PER_SEC))) refusal = "app.local_network_permissions: iOS does not answer";
        else if(a->error){
            static _Thread_local char told[400]; const char *s = utf8(ask(a->error, "localizedDescription"));
            snprintf(told, sizeof told, "app.local_network_permissions: iOS refused: %s", s ? s : "no reason given"); refusal = told;
        }
        else for(unsigned long i = 0, n = count_of(a->value); i < n && !out; i++){
            id rules = ask(ask(at(a->value, i), "pathController"), "pathRules");
            for(unsigned long k = 0, r = count_of(rules); k < r && !out; k++){
                id rule = at(rules, k); const char *who = utf8(ask(rule, "matchSigningIdentifier"));
                if(!who || strcmp(who, bundle)) continue;
                int deny = answers(rule, "denyMulticast") && ((_Bool(*)(id,SEL))objc_msgSend)(rule, sel_registerName("denyMulticast"));
                int chosen = answers(rule, "multicastPreferenceSet") && ((_Bool(*)(id,SEL))objc_msgSend)(rule, sel_registerName("multicastPreferenceSet"));
                long long cellular = answers(rule, "cellularBehavior") ? ((long long(*)(id,SEL))objc_msgSend)(rule, sel_registerName("cellularBehavior")) : 0;
                long long wifi_ = answers(rule, "wifiBehavior") ? ((long long(*)(id,SEL))objc_msgSend)(rule, sel_registerName("wifiBehavior")) : 0;
                char line[96]; snprintf(line, sizeof line, "%d\t%d\t%lld\t%lld", deny, chosen, cellular, wifi_); out = strdup(line);
            }
        }
    }
    if(!out && refusal && why) *why = strdup(refusal);
    if(a) answer_leave(a);
    objc_autoreleasePoolPop(pool);
    return out;
}
#endif

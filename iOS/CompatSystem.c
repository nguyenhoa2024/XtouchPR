/* CompatSystem.c: applications, processes, device switches, Wi-Fi scan, configuration profiles and calls for Lua/compat/system.lua, called directly on the script's thread (no JSON, no
   second thread). System services are looked up at run time and answer only when the entitlements signed into the app allow it; whatever is missing gives nil or false, never an invented value.
   Core Foundation objects are used as Objective-C objects, as in SystemControl.c. */
#include "CompatSystem.h"
#include "SystemControl.h"
#include "lua.h"
#include "lauxlib.h"
#if defined(__APPLE__)
#include <objc/message.h>
#include <objc/runtime.h>
#include <arpa/inet.h>
#include <dlfcn.h>
#include <ifaddrs.h>
#include <mach/mach.h>
#include <net/if_dl.h>
#include <netinet/in.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/sysctl.h>
#include <time.h>
#include "mocroot.h"
#include <unistd.h>

#define PRIVATE(name) "/System/Library/PrivateFrameworks/" name ".framework/" name
#define PUBLIC(name) "/System/Library/Frameworks/" name ".framework/" name
#define SEND(type, ...) ((type(*)(id, SEL, ##__VA_ARGS__))objc_msgSend)
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *);
extern int proc_pidpath(int pid, void *buffer, uint32_t size);
extern int moc_host_should_stop(void);
extern int moc_host_silence(int on);                                               /* SystemHost.swift. 1: silence begins to play now */

#define sym moc_symbol
/* Some properties of LSApplicationProxy (tags, version) are looked up when they are called: the class does not know the method, the object says that it answers. */
static int answers(id o, const char *name){
    if(!o) return 0;
    Class c = object_getClass(o); SEL s = sel_registerName(name), ask_it = sel_registerName("respondsToSelector:");
    return class_respondsToSelector(c, s) || (class_respondsToSelector(c, ask_it) && ((signed char(*)(id,SEL,SEL))objc_msgSend)(o, ask_it, s));
}
static id ask(id o, const char *name){ return answers(o, name) ? SEND(id)(o, sel_registerName(name)) : NULL; }
static id ask1(id o, const char *name, id a){ return answers(o, name) ? SEND(id, id)(o, sel_registerName(name), a) : NULL; }
static id shared(const char *cls, const char *name){ Class c = objc_getClass(cls); return c ? ask((id)c, name) : NULL; }
static id text(const char *s){ return s ? SEND(id, const char *)((id)objc_getClass("NSString"), sel_registerName("stringWithUTF8String:"), s) : NULL; }
static const char *utf8(id s){ return answers(s, "UTF8String") ? SEND(const char *)(s, sel_registerName("UTF8String")) : NULL; }
static int flag(id o, const char *name){ return answers(o, name) ? SEND(signed char)(o, sel_registerName(name)) != 0 : -1; }
static long long whole(id o, const char *name){ return answers(o, name) ? SEND(long long)(o, sel_registerName(name)) : 0; }
static unsigned long count_of(id o){ return answers(o, "count") ? SEND(unsigned long)(o, sel_registerName("count")) : 0; }
static id at(id list, unsigned long i){ return SEND(id, unsigned long)(list, sel_registerName("objectAtIndex:"), i); }
/* Text in an encoding nobody told, as Foundation guesses it: free(), NULL = no idea. For names in archives (iOS/AutoBridge.c). */
char *moc_guess_text(const char *bytes, size_t n);
char *moc_guess_text(const char *bytes, size_t n){
    void *pool = objc_autoreleasePoolPush(); id cls = (id)objc_getClass("NSString"), found = NULL; SEL s = sel_registerName("stringEncodingForData:encodingOptions:convertedString:usedLossyConversion:");
    id data = SEND(id, const void *, unsigned long)((id)objc_getClass("NSData"), sel_registerName("dataWithBytes:length:"), bytes, (unsigned long)n);
    if(data && cls && class_respondsToSelector(object_getClass(cls), s)) (void)SEND(unsigned long, id, id, id *, signed char *)(cls, s, data, NULL, &found, NULL);
    const char *u = utf8(found); char *out = u && *u ? strdup(u) : NULL;
    objc_autoreleasePoolPop(pool); return out;
}
static id value_for(id d, id key){ return key ? ask1(d, "objectForKey:", key) : NULL; }
static void drop(id o){ if(o) SEND(void)(o, sel_registerName("release")); }
static int is(id o, const char *cls){ Class c = objc_getClass(cls); return o && c && SEND(signed char, Class)(o, sel_registerName("isKindOfClass:"), c); }

/* ---- Objective-C values as Lua values ---- */
static const char k_array = 0;
static void push(lua_State *L, id o, int depth){
    if(!o || depth > 24 || is(o, "NSNull")){ lua_pushnil(L); return; }
    luaL_checkstack(L, 6, NULL);
    if(is(o, "NSString")){ const char *s = utf8(o); lua_pushstring(L, s ? s : ""); return; }
    if(is(o, "NSNumber")){
        const char *kind = SEND(const char *)(o, sel_registerName("objCType"));
        if(!strcmp(object_getClassName(o), "__NSCFBoolean")) lua_pushboolean(L, SEND(signed char)(o, sel_registerName("boolValue")));
        else if(kind && (*kind == 'd' || *kind == 'f')) lua_pushnumber(L, SEND(double)(o, sel_registerName("doubleValue")));
        else lua_pushinteger(L, SEND(long long)(o, sel_registerName("longLongValue")));
        return;
    }
    if(is(o, "NSData")){ size_t n = (size_t)whole(o, "length"); const char *b = SEND(const char *)(o, sel_registerName("bytes")); lua_pushlstring(L, b ? b : "", b ? n : 0); return; }
    if(is(o, "NSDate")){ lua_pushnumber(L, SEND(double)(o, sel_registerName("timeIntervalSince1970"))); return; }
    if(is(o, "NSDictionary")){
        id keys = ask(o, "allKeys"); unsigned long n = count_of(keys); lua_createtable(L, 0, (int)n);
        for(unsigned long i = 0; i < n; i++){ push(L, at(keys, i), depth + 1); if(lua_isnil(L, -1)){ lua_pop(L, 1); continue; } push(L, value_for(o, at(keys, i)), depth + 1); lua_rawset(L, -3); }
        return;
    }
    if(is(o, "NSSet") || is(o, "NSOrderedSet")) o = ask(o, answers(o, "allObjects") ? "allObjects" : "array");
    if(is(o, "NSArray")){
        unsigned long n = count_of(o); lua_createtable(L, (int)n, 0);
        for(unsigned long i = 0; i < n; i++){ push(L, at(o, i), depth + 1); lua_rawseti(L, -2, (lua_Integer)i + 1); }
        if(lua_rawgetp(L, LUA_REGISTRYINDEX, &k_array) == LUA_TTABLE) lua_setmetatable(L, -2); else lua_pop(L, 1);
        return;
    }
    const char *s = utf8(ask(o, answers(o, "UUIDString") ? "UUIDString" : answers(o, "path") ? "path" : "description"));
    lua_pushstring(L, s ? s : "");
}
static void set(lua_State *L, const char *key, id value){ push(L, value, 0); lua_setfield(L, -2, key); }
static int failure(lua_State *L, const char *why){ lua_pushnil(L); lua_pushstring(L, why); return 2; }
/* The pool is popped after the results were copied into Lua values. */
#define POOLED(name, body) static int name(lua_State *L){ void *pool = objc_autoreleasePoolPush(); int results = body(L); objc_autoreleasePoolPop(pool); return results; }
static int array_metatable(lua_State *L){ luaL_checktype(L, 1, LUA_TTABLE); lua_settop(L, 1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_array); return 0; }

/* ---- applications ---- */
#define SBS PRIVATE("SpringBoardServices")
static id proxy(const char *bid){
    moc_library(PUBLIC("MobileCoreServices"));
    id app = ask1((id)objc_getClass("LSApplicationProxy"), "applicationProxyForIdentifier:", text(bid));
    id home = ask(app, "bundleURL");                                              /* a proxy also exists for unknown identifiers: it has no bundle */
    return home && flag(ask(app, "appState"), "isInstalled") != 0 ? app : NULL;
}
static int front_(lua_State *L){ char *s = moc_sys_front(); if(!s) return 0; lua_pushstring(L, s); free(s); return 1; }
static int pid_(lua_State *L){
    const char *bid = luaL_checkstring(L, 1); int pid = moc_sys_pid(bid, NULL);
    if(!pid) pid = moc_sys_pid(bid, utf8(ask(ask(proxy(bid), "bundleURL"), "path")));
    lua_pushinteger(L, pid); return 1;
}
/* Some jailbreaks keep their own applications (TrollStore, Filza, Sileo) out of what LaunchServices tells a program. The home screen knows them: name and place. */
static int outside(lua_State *L, const char *bid, const char *what){
    int type = !strcmp(what, "type"), name = !strcmp(what, "name") || !strcmp(what, "name_in"); if(!type && !name && strcmp(what, "bundle")) return 0;
    id (*copy)(id) = (id(*)(id))sym(SBS, name ? "SBSCopyLocalizedApplicationNameForDisplayIdentifier" : "SBSCopyBundlePathForDisplayIdentifier"), s = copy ? copy(text(bid)) : NULL;
    const char *v = utf8(s); int found = v && *v; if(found) lua_pushstring(L, type ? "System" : v);
    drop(s); return found;
}
/* shown(): the identifiers of the applications on the home screen */
static int shown_(lua_State *L){
    id (*copy)(signed char, signed char) = (id(*)(signed char, signed char))sym(SBS, "SBSCopyApplicationDisplayIdentifiers"); id list = copy ? copy(0, 0) : NULL;
    int ok = is(list, "NSArray") || is(list, "NSSet"); if(ok) push(L, list, 0);
    drop(list); return ok;
}
static id name_in(id app, const char *language){
    const char *how = "localizedNameForContext:preferredLocalizations:";
    return answers(app, how) ? SEND(id, id, id)(app, sel_registerName(how), NULL, ask1((id)objc_getClass("NSArray"), "arrayWithObject:", text(language))) : ask(app, "localizedName");
}
/* app(bid, field): "entitlements", "idfv", "team", "type", "name", "bundle", "data", "home", "groups", "plugins", "version"; nil = no such application */
static int app_(lua_State *L){
    static const char *const names[] = {"entitlements","team","type","name","version",NULL};
    static const char *const keys[] = {"entitlements","teamID","applicationType","localizedName","shortVersionString"};
    const char *what = luaL_checkstring(L, 2); id app = proxy(luaL_checkstring(L, 1));
    if(!app) return outside(L, luaL_checkstring(L, 1), what);
    for(int i = 0; names[i]; i++) if(!strcmp(what, names[i])){ push(L, ask(app, keys[i]), 0); return 1; }
    if(!strcmp(what, "bundle")){ push(L, ask(ask(app, "bundleURL"), "path"), 0); return 1; }
    if(!strcmp(what, "name_in")){ push(L, name_in(app, luaL_checkstring(L, 3)), 0); return 1; }                      /* app(bid, "name_in", language) */
    if(!strcmp(what, "idfv")){                                                     /* moved from the proxy to the record in iOS 15 */
        id owner = ask(app, "correspondingApplicationRecord"); if(!answers(owner, "deviceIdentifierForVendor")) owner = app;
        push(L, ask(owner, "deviceIdentifierForVendor"), 0); return 1;
    }
    if(!strcmp(what, "home")){ push(L, ask(ask(app, "containerURL"), "path"), 0); return 1; }        /* applications without a container share the user's folder: never delete it */
    if(!strcmp(what, "data")){ push(L, ask(ask(app, "dataContainerURL"), "path"), 0); return 1; }
    if(!strcmp(what, "groups")){
        id groups = ask(app, "groupContainerURLs"), all = ask(groups, "allKeys"); lua_newtable(L);
        for(unsigned long i = 0; i < count_of(all); i++){ push(L, at(all, i), 0); push(L, ask(value_for(groups, at(all, i)), "path"), 0); lua_rawset(L, -3); }
        return 1;
    }
    if(!strcmp(what, "plugins")){
        id list = ask(app, "plugInKitPlugins"); unsigned long n = count_of(list); lua_createtable(L, (int)n, 0);
        for(unsigned long i = 0; i < n; i++){
            id one = at(list, i); lua_createtable(L, 0, 3);
            set(L, "bid", ask(one, answers(one, "pluginIdentifier") ? "pluginIdentifier" : "bundleIdentifier")); set(L, "bundle_path", ask(ask(one, "bundleURL"), "path")); set(L, "data_path", ask(ask(one, "dataContainerURL"), "path"));
            lua_rawseti(L, -2, (lua_Integer)i + 1);
        }
        return 1;
    }
    return 0;
}
/* apps(): {{id, hidden}, …}, everything installed. hidden: services and the like, which the home screen does not show (SBAppTags of Info.plist). */
static int hidden(id app){
    id tags = ask(app, "appTags"); int yes = 0;
    if(is(tags, "NSArray")) for(unsigned long k = 0; k < count_of(tags) && !yes; k++){ const char *s = utf8(at(tags, k)); yes = s && (!strcmp(s, "hidden") || !strcmp(s, "SBInternalAppTag")); }
    return yes;
}
static id installed(void){ moc_library(PUBLIC("MobileCoreServices")); return ask(shared("LSApplicationWorkspace", "defaultWorkspace"), "allInstalledApplications"); }
static int apps_(lua_State *L){
    id list = installed(); unsigned long n = count_of(list); if(!n) return 0;
    lua_createtable(L, (int)n, 0);
    for(unsigned long i = 0; i < n; i++){
        id app = at(list, i);
        lua_createtable(L, 0, 2); set(L, "id", ask(app, "applicationIdentifier")); lua_pushboolean(L, hidden(app)); lua_setfield(L, -2, "hidden"); lua_rawseti(L, -2, (lua_Integer)i + 1);
    }
    return 1;
}
/* The same list as app.bundles() of the scripts, for POST /applist. */
static void cell(FILE *f, const char *s){ for(; s && *s; s++) fputc(*s == '\t' || *s == '\n' || *s == '\r' ? ' ' : *s, f); fputc('\t', f); }
char *moc_cs_home_apps(const char *language){
    id list = installed(); unsigned long n = count_of(list); if(!n) return NULL;
    char *out = NULL; size_t size = 0; FILE *f = open_memstream(&out, &size); if(!f) return NULL;
    for(unsigned long i = 0; i < n; i++){
        id app = at(list, i); const char *bid = utf8(ask(app, "applicationIdentifier")); if(!bid || hidden(app) || !strcmp(bid, "com.apple.webapp")) continue;
        cell(f, bid); cell(f, utf8(name_in(app, language))); cell(f, utf8(ask(app, "shortVersionString"))); cell(f, utf8(ask(app, "applicationType")));
        cell(f, utf8(ask(ask(app, "bundleURL"), "path"))); cell(f, utf8(ask(ask(app, "containerURL"), "path"))); fputc('\n', f);
    }
    id (*copy)(signed char, signed char) = (id(*)(signed char, signed char))sym(SBS, "SBSCopyApplicationDisplayIdentifiers"), (*name)(id) = (id(*)(id))sym(SBS, "SBSCopyLocalizedApplicationNameForDisplayIdentifier"), (*path)(id) = (id(*)(id))sym(SBS, "SBSCopyBundlePathForDisplayIdentifier");
    id shown = copy ? copy(0, 0) : NULL, all = is(shown, "NSSet") ? ask(shown, "allObjects") : is(shown, "NSArray") ? shown : NULL;
    for(unsigned long i = 0; i < count_of(all); i++){                                          /* those a jailbreak keeps out of the list */
        const char *bid = utf8(at(all, i)); int known = !bid; for(unsigned long k = 0; k < n && !known; k++){ const char *s = utf8(ask(at(list, k), "applicationIdentifier")); known = s && !strcmp(s, bid); }
        if(known) continue;
        id called = name ? name(at(all, i)) : NULL, place = path ? path(at(all, i)) : NULL;
        cell(f, bid); cell(f, utf8(called)); cell(f, ""); cell(f, "System"); cell(f, utf8(place)); cell(f, "/var/mobile"); fputc('\n', f); drop(called); drop(place);
    }
    drop(shown); fclose(f); return out;
}
/* icon(bid, scale): the picture of the home screen as PNG, 60 points wide. For an unknown application the system draws an empty one. */
static int icon_(lua_State *L){
    id image = (id)objc_getClass("UIImage"); id (*png)(id) = (id(*)(id))sym(NULL, "UIImagePNGRepresentation");
    const char *how = "_applicationIconImageForBundleIdentifier:format:scale:"; if(!png || !answers(image, how)) return 0;
    id pic = SEND(id, id, int, double)(image, sel_registerName(how), text(luaL_checkstring(L, 1)), 2, luaL_checknumber(L, 2));
    push(L, pic ? png(pic) : NULL, 0); return 1;
}
/* volume(category): 0..1. "Audio/Video" is what plays, "Ringtone" what rings; the system says 0.5 for a name it does not know. */
static int volume_(lua_State *L){
    moc_library(PRIVATE("MediaExperience")); moc_library(PRIVATE("Celestial"));
    id c = shared("AVSystemController", "sharedAVSystemController"); float v = 0; if(!answers(c, "getVolume:forCategory:")) return 0;
    if(!SEND(signed char, float *, id)(c, sel_registerName("getVolume:forCategory:"), &v, text(luaL_checkstring(L, 1)))) return 0;
    lua_pushnumber(L, v); return 1;
}
/* process(pid): what SpringBoard says about it, {} when it is no application */
static int process_(lua_State *L){
    id (*info)(int) = (id(*)(int))sym(SBS, "SBSCopyInfoForApplicationWithProcessID"); int pid = (int)luaL_checkinteger(L, 1);
    id d = info ? info(pid) : NULL;
    if(is(d, "NSDictionary")) push(L, d, 0); else lua_newtable(L);
    drop(d); return 1;
}
static int state_(lua_State *L){
    unsigned (*state)(int) = (unsigned(*)(int))sym(SBS, "SBSGetMostElevatedApplicationStateForProcessID");
    lua_pushinteger(L, state ? (lua_Integer)state((int)luaL_checkinteger(L, 1)) : 0); return 1;
}
static int bids_(lua_State *L){
    id (*copy)(int) = (id(*)(int))sym(SBS, "SBSCopyDisplayIdentifiersForProcessID"); id list = copy ? copy((int)luaL_checkinteger(L, 1)) : NULL;
    if(is(list, "NSArray") || is(list, "NSSet")) push(L, list, 0); else lua_newtable(L);
    drop(list); return 1;
}
static int playing_(lua_State *L){
    id (*copy)(void) = (id(*)(void))sym(SBS, "SBSCopyNowPlayingAppBundleIdentifier"); id s = copy ? copy() : NULL;
    const char *name = utf8(s); lua_pushstring(L, name ? name : ""); drop(s); return 1;
}
static int badge_(lua_State *L){
    void (*put)(id, id) = (void(*)(id, id))sym(SBS, "SBSSetApplicationBadgeString");
    const char *bid = luaL_checkstring(L, 1), *value = luaL_checkstring(L, 2);
    if(!put || !proxy(bid)) return 0;
    put(text(bid), text(value)); lua_pushboolean(L, 1); return 1;
}
static int notifications_(lua_State *L){
    moc_library(PRIVATE("BulletinBoard"));
    Class c = objc_getClass("BBSettingsGateway"); id gate = c ? ask(ask((id)c, "alloc"), "init") : NULL, s = ask1(gate, "sectionInfoForSectionID:", text(luaL_checkstring(L, 1)));
    if(!s){ drop(gate); return 0; }
    lua_newtable(L);
    set(L, "appName", ask(s, "appName")); set(L, "displayName", ask(s, "displayName"));
    lua_pushinteger(L, whole(s, "alertType")); lua_setfield(L, -2, "alertType"); lua_pushinteger(L, whole(s, "authorizationStatus")); lua_setfield(L, -2, "authorizationStatus"); lua_pushinteger(L, whole(s, "pushSettings")); lua_setfield(L, -2, "pushSettings");
    static const char *const flags[] = {"allowsNotifications","showsInLockScreen","showsInNotificationCenter","showsMessagePreview","showsOnExternalDevices",NULL};
    for(int i = 0; flags[i]; i++){ int v = flag(s, flags[i]); if(v >= 0){ lua_pushboolean(L, v); lua_setfield(L, -2, flags[i]); } }
    drop(gate); return 1;
}
/* Notifications of an application are allowed without the question of iOS: the entry Settings keeps for it is written, or made when the application has never asked
   (com.apple.bulletinboard.settings). 0 = allowed now. Tried on iOS 15.8 without jailbreak: a refused entry and an identifier without one. */
int moc_cs_allow_notifications(const char *bid){
    moc_library(PRIVATE("BulletinBoard"));
    void *pool = objc_autoreleasePoolPush(); int done = 1;
    Class c = objc_getClass("BBSettingsGateway"); id gate = c ? ask(ask((id)c, "alloc"), "init") : NULL, name = text(bid), s = ask1(gate, "sectionInfoForSectionID:", name);
    if(gate && name && answers(gate, "setSectionInfo:forSectionID:")){
        if(!s && answers((id)objc_getClass("BBSectionInfo"), "defaultSectionInfoForType:")){
            s = SEND(id, long)((id)objc_getClass("BBSectionInfo"), sel_registerName("defaultSectionInfoForType:"), 0L);
            if(answers(s, "setSectionID:")) SEND(void, id)(s, sel_registerName("setSectionID:"), name);
        }
        if(answers(s, "setAuthorizationStatus:") && answers(s, "setAllowsNotifications:")){
            if(whole(s, "authorizationStatus") == 2 && flag(s, "allowsNotifications") == 1) done = 0;
            else {
                SEND(void, long)(s, sel_registerName("setAuthorizationStatus:"), 2L); SEND(void, signed char)(s, sel_registerName("setAllowsNotifications:"), (signed char)1);
                SEND(void, id, id)(gate, sel_registerName("setSectionInfo:forSectionID:"), s, name);
                for(int i = 0; i < 15 && done; i++){ usleep(100000); id now = ask1(gate, "sectionInfoForSectionID:", name); done = !(whole(now, "authorizationStatus") == 2 && flag(now, "allowsNotifications") == 1); }
            }
        }
    }
    drop(gate); objc_autoreleasePoolPop(pool); return done;
}
/* An unsigned package is refused by installd. */
int moc_cs_install(const char *path, char **why){
    moc_library(PUBLIC("MobileCoreServices"));
    void *pool = objc_autoreleasePoolPush(); int done = 0; const char *text_ = "app.install: not available on this iOS"; *why = NULL;
    id space = shared("LSApplicationWorkspace", "defaultWorkspace"), url = SEND(id, id)((id)objc_getClass("NSURL"), sel_registerName("fileURLWithPath:"), text(path)), error = NULL;
    if(answers(space, "installApplication:withOptions:error:")){
        done = SEND(signed char, id, id, id *)(space, sel_registerName("installApplication:withOptions:error:"), url, NULL, &error) != 0;
        text_ = utf8(ask(error, "localizedDescription")); if(!text_) text_ = "app.install: refused";
    }
    if(!done) *why = strdup(text_);
    objc_autoreleasePoolPop(pool); return done;
}

/* ---- processes ---- */
static void field(lua_State *L, const char *key, lua_Integer v){ lua_pushinteger(L, v); lua_setfield(L, -2, key); }
/* Arguments joined by spaces; "(name)" for a process whose arguments the system keeps to itself. */
static void command(lua_State *L, int pid, const char *name, char *buffer, size_t room){
    int mib[] = {CTL_KERN, KERN_PROCARGS2, pid}, argc = 0, got; size_t n = room;
    if(pid > 0 && sysctl(mib, 3, buffer, &n, NULL, 0)) n = (got = moc_root_proc(4, pid, 0, 0, buffer, 60000)) > 0 ? (size_t)got : 0;           /* of another user: root asks */
    if(pid <= 0 || n <= sizeof argc){ lua_pushfstring(L, "(%s)", name); return; }
    memcpy(&argc, buffer, sizeof argc);
    char *p = buffer + sizeof argc, *end = buffer + n;
    while(p < end && *p) p++;                                                     /* path of the executable, then padding */
    while(p < end && !*p) p++;
    char *from = p; int left = argc;
    while(p < end && left > 0){ if(!*p){ if(--left > 0) *p = ' '; else break; } p++; }
    if(p == from) lua_pushfstring(L, "(%s)", name); else lua_pushlstring(L, from, (size_t)(p - from));
}
/* no_limit(pid) -> done: iOS ends a process above a limit (this application above 1450 MB on an iPhone with 2 GB, in front and behind). Afterwards the limit is all the memory there is, and only a mark.
   Tried on iOS 15.8 (24 Dec 2026): -1 means the 1450 again, a number is taken as it is. Needs com.apple.private.memorystatus. */
static int no_limit_(lua_State *L){
    int (*control)(uint32_t, int32_t, uint32_t, void *, size_t); *(void **)&control = dlsym(RTLD_DEFAULT, "memorystatus_control");
    uint64_t all = 0; size_t n = sizeof all; sysctlbyname("hw.memsize", &all, &n, NULL, 0); int32_t mb = all ? (int32_t)(all >> 20) : 4096;
    struct { int32_t active; uint32_t active_fatal; int32_t inactive; uint32_t inactive_fatal; } limit = {mb, 0, mb, 0};      /* command 7: MEMORYSTATUS_CMD_SET_MEMLIMIT_PROPERTIES */
    lua_pushboolean(L, control && control(7, (int32_t)luaL_checkinteger(L, 1), 0, &limit, sizeof limit) == 0); return 1;
}
static int procs_(lua_State *L){
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0}; size_t size = 0;
    if(sysctl(mib, 4, NULL, &size, NULL, 0) || !size) return 0;
    size += size / 4;
    struct kinfo_proc *list = lua_newuserdatauv(L, size, 0); size_t room = 262144; char *buffer = lua_newuserdatauv(L, room, 0), exe[4096];
    if(sysctl(mib, 4, list, &size, NULL, 0)) return 0;
    lua_newtable(L); lua_Integer n = 0;
    for(size_t i = size / sizeof *list; i-- > 0;){                                 /* the kernel lists the newest first */
        const struct extern_proc *p = &list[i].kp_proc; const struct eproc *e = &list[i].kp_eproc; int pid = p->p_pid;
        const char *name = p->p_comm, *slash; int known = pid > 0 && proc_pidpath(pid, exe, sizeof exe) > 0;
        if(known && (slash = strrchr(exe, '/'))) name = slash + 1;
        lua_createtable(L, 0, 13);
        lua_pushstring(L, name); lua_setfield(L, -2, "name"); lua_pushstring(L, known ? exe : ""); lua_setfield(L, -2, "path");       /* text for every process: scripts search in it */
        command(L, pid, name, buffer, room); lua_setfield(L, -2, "cmd"); lua_pushliteral(L, ""); lua_setfield(L, -2, "label");
        field(L, "pid", pid); field(L, "ppid", e->e_ppid); field(L, "pgid", e->e_pgid); field(L, "uid", e->e_ucred.cr_uid); field(L, "ruid", e->e_pcred.p_ruid); field(L, "rgid", e->e_pcred.p_rgid); field(L, "p_flag", p->p_flag);
        field(L, "p_starttime", (lua_Integer)p->p_starttime.tv_sec * 1000000 + p->p_starttime.tv_usec); lua_pushnumber(L, p->p_stat); lua_setfield(L, -2, "p_stat");
        lua_rawseti(L, -2, ++n);
    }
    return 1;
}
/* Offsets of <sys/proc_info.h>, which the iOS SDK does not contain. */
enum { FD_VNODE = 1, FD_SOCKET = 2, VNODE_SIZE = 1200, VNODE_PATH = 176, SOCKET_SIZE = 792, SOCKET_KIND = 256, SOCKET_IN = 264, IN_FOREIGN_PORT = 0, IN_LOCAL_PORT = 4, IN_VERSION = 24, IN_FOREIGN = 32, IN_LOCAL = 48 };
static void endpoint(lua_State *L, const char *key, const unsigned char *in, int address, int port){
    char s[INET6_ADDRSTRLEN] = ""; int p; memcpy(&p, in + port, sizeof p);
    if(in[IN_VERSION] & 1) inet_ntop(AF_INET, in + address + 12, s, sizeof s); else inet_ntop(AF_INET6, in + address, s, sizeof s);
    lua_createtable(L, 0, 2); lua_pushstring(L, s); lua_setfield(L, -2, "address"); field(L, "port", ntohs((uint16_t)p)); lua_setfield(L, -2, key);
}
static int lsof_(lua_State *L){
    int pid = (int)luaL_checkinteger(L, 1); union { unsigned char bytes[VNODE_SIZE]; uint64_t align; } u;
    int room = moc_root_proc(0, pid, 1, 0, NULL, 0), nfiles = 0, nsockets = 0;
    lua_createtable(L, 0, 2); lua_newtable(L); lua_newtable(L);                    /* result, files, sockets */
    if(room > 0){
        room += 64 * 8; int32_t *fds = lua_newuserdatauv(L, (size_t)room, 0); lua_insert(L, -4);
        int got = moc_root_proc(0, pid, 1, 0, fds, room);
        for(int i = 0; i + 8 <= got; i += 8){
            int32_t fd = fds[i / 4], kind = fds[i / 4 + 1];
            if(kind == FD_VNODE && moc_root_proc(1, pid, 2, (uint64_t)fd, u.bytes, VNODE_SIZE) >= VNODE_SIZE){
                u.bytes[VNODE_SIZE - 1] = 0; lua_createtable(L, 0, 2); field(L, "fd", fd); lua_pushstring(L, (char *)u.bytes + VNODE_PATH); lua_setfield(L, -2, "path"); lua_rawseti(L, -3, ++nfiles);
            } else if(kind == FD_SOCKET && moc_root_proc(1, pid, 3, (uint64_t)fd, u.bytes, SOCKET_SIZE) >= SOCKET_SIZE){
                int32_t family; memcpy(&family, u.bytes + SOCKET_KIND, sizeof family); if(family != 1 && family != 2) continue;
                lua_createtable(L, 0, 4); field(L, "fd", fd); lua_pushstring(L, family == 2 ? "TCP" : "IN"); lua_setfield(L, -2, "kind");
                endpoint(L, "local", u.bytes + SOCKET_IN, IN_LOCAL, IN_LOCAL_PORT); endpoint(L, "remote", u.bytes + SOCKET_IN, IN_FOREIGN, IN_FOREIGN_PORT); lua_rawseti(L, -2, ++nsockets);
            }
        }
    }
    lua_setfield(L, -3, "opensockets"); lua_setfield(L, -2, "openfiles");
    return 1;
}

/* ---- device ---- */
static int gestalt_(lua_State *L){
    id (*copy)(id) = (id(*)(id))sym("/usr/lib/libMobileGestalt.dylib", "MGCopyAnswer"); id a = copy ? copy(text(luaL_checkstring(L, 1))) : NULL;
    push(L, a, 0); drop(a); return 1;
}
static double seconds(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
/* SpringBoard's accessibility server. After a slow or missing answer it is left alone for five seconds, so that a loop does not wait at every turn; then it is asked again. (It used to be given up for
   the rest of the process: one slow answer in the days a service lives, seen on a phone after an hour of a busy script, and these commands were refused from then on.) */
static _Atomic double ax_rest;                                                    /* not before this time */
static id ax_server(void){ if(seconds() < ax_rest) return NULL; moc_library(PRIVATE("AccessibilityUtilities")); id s = shared("AXSpringBoardServer", "server"); if(!s) ax_rest = seconds() + 5; return s; }
static void ax_done(double from){ double now = seconds(); if(now - from > 1) ax_rest = now + 5; }
int moc_cs_front_orien(void){
    double t = seconds(); id s = ax_server(); long long v = whole(s, "activeInterfaceOrientation"); ax_done(t);
    static const int map[] = {-1, 0, 3, 1, 2};                                    /* UIInterfaceOrientation: portrait, upside down, landscape right (home at the right), landscape left */
    return v < 1 || v > 4 ? -1 : map[v];
}
int moc_cs_springboard(int *alert, int *frontmost, int *focused, int *top){
    double t = seconds(); id s = ax_server(); *alert = *frontmost = *focused = *top = -1; if(!s) return 1;
    void *pool = objc_autoreleasePoolPush();
    *alert = flag(s, "isSystemAppShowingAnAlert"); if(seconds() - t < 1) *frontmost = flag(s, "isSystemAppFrontmost");
    if(seconds() - t < 1 && answers(s, "focusedAppPID")){ id n = ask(s, "focusedAppPID"); *focused = answers(n, "intValue") ? SEND(int)(n, sel_registerName("intValue")) : 0; }
    if(seconds() - t < 1 && answers(s, "topEventPidOverride")) *top = SEND(int)(s, sel_registerName("topEventPidOverride"));
    objc_autoreleasePoolPop(pool); ax_done(t); return *alert < 0 && *frontmost < 0 && *focused < 0;
}
/* The time until the display goes dark starts anew, whatever application is in front (tried with 30 seconds on iOS 15.8). 0 = done */
int moc_cs_stay_lit(void){
    double t = seconds(); id s = ax_server(); if(!answers(s, "resetDimTimer")) return 1;
    SEND(void)(s, sel_registerName("resetDimTimer")); ax_done(t); return 0;
}
/* front_orien(): nil = unknown */
static int front_orien_(lua_State *L){ int v = moc_cs_front_orien(); if(v < 0) return 0; lua_pushinteger(L, v); return 1; }
/* switch(name[, on]): true / false = the state now, nil = not available. "bluetooth" needs the main thread and goes through SystemHost.swift. */
static int switch_(lua_State *L){
    const char *name = luaL_checkstring(L, 1); int want = lua_isnoneornil(L, 2) ? -1 : lua_toboolean(L, 2), now = -1;
    if(!strcmp(name, "slide")){
        static const char AX[] = "/usr/lib/libAccessibility.dylib";
        int (*get)(void) = (int(*)(void))sym(AX, "_AXSReduceMotionReduceSlideTransitionsEnabled"); void (*put)(int) = (void(*)(int))sym(AX, "_AXSSetReduceMotionReduceSlideTransitionsEnabled");
        if(!get || (want >= 0 && !put)) return 0;
        if(want >= 0){ put(want); usleep(100000); }
        now = (get() & 0xff) != 0;
    } else if(!strcmp(name, "rotation")){
        double t = seconds(); id s = ax_server();
        if(!answers(s, "isOrientationLocked") || (want >= 0 && !answers(s, "setOrientationLocked:"))) return 0;
        if(want >= 0){ SEND(void, signed char)(s, sel_registerName("setOrientationLocked:"), (signed char)want); usleep(300000); }
        now = flag(s, "isOrientationLocked"); ax_done(t + (want >= 0 ? 0.3 : 0));
    } else if(!strcmp(name, "mute")){
        moc_library(PRIVATE("MediaExperience")); moc_library(PRIVATE("Celestial"));
        id c = shared("AVSystemController", "sharedAVSystemController"); signed char muted = 0; SEL get = sel_registerName("getActiveCategoryMuted:");
        if(!answers(c, "getActiveCategoryMuted:")) return 0;
        /* The state belongs to a session that plays: silence goes on as long as the sound is off (moc_host_silence). */
        if(want == 1 && moc_host_silence(1)) usleep(400000);
        if(!SEND(signed char, signed char *)(c, get, &muted)) return 0;
        if(want >= 0 && want != (muted != 0)){
            if(!answers(c, "toggleActiveCategoryMuted")) return 0;
            /* The first silence after the process began takes its time to play (seen: more than 0.4 s): asked again until the state is as wanted, 2 s at most. */
            for(int turn = 0; turn < 20 && want != (muted != 0); turn++){
                if(turn % 10 == 0) SEND(signed char)(c, sel_registerName("toggleActiveCategoryMuted"));
                usleep(100000); SEND(signed char, signed char *)(c, get, &muted);
            }
        }
        now = muted != 0;
        if(want >= 0 && !now) moc_host_silence(0);
    } else if(!strcmp(name, "auto_brightness")){
        void (*put)(signed char) = (void(*)(signed char))sym(PRIVATE("BackBoardServices"), "BKSDisplayBrightnessSetAutoBrightnessEnabled");
        signed char (*sync)(id) = (signed char(*)(id))sym(NULL, "CFPreferencesAppSynchronize"); id (*copy)(id, id) = (id(*)(id, id))sym(NULL, "CFPreferencesCopyAppValue");
        if(!copy || (want >= 0 && !put)) return 0;
        if(want >= 0){ put((signed char)want); usleep(300000); }
        if(sync) sync(text("com.apple.backboardd"));
        id v = copy(text("BKEnableALS"), text("com.apple.backboardd")); now = v ? flag(v, "boolValue") : 1; drop(v);
    } else if(!strcmp(name, "location")){
        moc_library(PUBLIC("CoreLocation"));
        id c = (id)objc_getClass("CLLocationManager");
        if(want >= 0){ if(!answers(c, "setLocationServicesEnabled:")) return 0; SEND(void, signed char)(c, sel_registerName("setLocationServicesEnabled:"), (signed char)want); usleep(300000); }
        now = flag(c, "locationServicesEnabled");
    } else now = moc_sys_switch(name, want);
    if(now < 0) return 0;
    lua_pushboolean(L, now); return 1;
}
/* macs(): {interface = "xx:xx:…"} */
static int macs_(lua_State *L){
    struct ifaddrs *all = NULL; lua_newtable(L);
    if(getifaddrs(&all)) return 1;
    for(struct ifaddrs *p = all; p; p = p->ifa_next){
        if(!p->ifa_addr || p->ifa_addr->sa_family != AF_LINK) continue;
        const struct sockaddr_dl *d = (const struct sockaddr_dl *)(const void *)p->ifa_addr; const unsigned char *m = (const unsigned char *)LLADDR(d); char s[18];
        if(d->sdl_alen != 6) continue;
        snprintf(s, sizeof s, "%02x:%02x:%02x:%02x:%02x:%02x", m[0], m[1], m[2], m[3], m[4], m[5]); lua_pushstring(L, s); lua_setfield(L, -2, p->ifa_name);
    }
    freeifaddrs(all); return 1;
}
static int memory_(lua_State *L){
    vm_statistics64_data_t v; mach_msg_type_number_t n = HOST_VM_INFO64_COUNT; mach_port_t host = mach_host_self(); vm_size_t page = 0; static uint64_t bytes; size_t size = sizeof bytes;
    kern_return_t rc = host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&v, &n); host_page_size(host, &page); mach_port_deallocate(mach_task_self(), host);
    if(rc != KERN_SUCCESS) return 0;
    if(!bytes) sysctlbyname("hw.memsize", &bytes, &size, NULL, 0);
    lua_createtable(L, 0, 20);
    const struct { const char *name; uint64_t value; } f[] = {{"active_count", v.active_count}, {"cow_faults", v.cow_faults}, {"faults", v.faults}, {"free_count", v.free_count}, {"hits", v.hits}, {"inactive_count", v.inactive_count}, {"lookups", v.lookups},
        {"pageins", v.pageins}, {"pageouts", v.pageouts}, {"physical_memory", bytes}, {"reactivations", v.reactivations}, {"vm_page_size", page}, {"wire_count", v.wire_count}, {"zero_fill_count", v.zero_fill_count}};
    for(size_t i = 0; i < sizeof f / sizeof *f; i++) field(L, f[i].name, (lua_Integer)f[i].value);
    return 1;
}
static int relief_(lua_State *L){ size_t (*give)(void *, size_t) = (size_t(*)(void *, size_t))sym(NULL, "malloc_zone_pressure_relief"); lua_gc(L, LUA_GCCOLLECT); lua_pushinteger(L, give ? (lua_Integer)give(NULL, 0) : 0); return 1; }
/* global_setting("AppleLanguages" | "AppleLocale", value): the first language or the locale of the whole device, used by the system after its next restart. */
static int global_setting_(lua_State *L){
    const char *key = luaL_checkstring(L, 1), *value = luaL_checkstring(L, 2); int list = !strcmp(key, "AppleLanguages");
    /* The settings of the user, also when a script runs as root in a process of its own. */
    id *any = (id *)sym(NULL, "kCFPreferencesAnyApplication"), *me = (id *)sym(NULL, "kCFPreferencesCurrentUser"), *host = (id *)sym(NULL, "kCFPreferencesAnyHost"); void (*put)(id, id, id, id, id) = (void(*)(id, id, id, id, id))sym(NULL, "CFPreferencesSetValue");
    id (*copy)(id, id, id, id) = (id(*)(id, id, id, id))sym(NULL, "CFPreferencesCopyValue"); signed char (*sync)(id, id, id) = (signed char(*)(id, id, id))sym(NULL, "CFPreferencesSynchronize");
    if(!any || !*any || !me || !*me || !host || !*host || !put || !copy || !sync) return 0;
    id user = geteuid() ? *me : text("mobile");
    id v = text(value);
    if(list){
        id old = copy(text(key), *any, user, *host), all = ask1((id)objc_getClass("NSMutableArray"), "arrayWithObject:", v);
        if(is(old, "NSArray")) for(unsigned long i = 0; i < count_of(old); i++){ const char *s = utf8(at(old, i)); if(s && strcmp(s, value)) SEND(void, id)(all, sel_registerName("addObject:"), at(old, i)); }
        drop(old); v = all;
    }
    put(text(key), v, *any, user, *host); signed char saved = sync(*any, user, *host);
    id now = copy(text(key), *any, user, *host); const char *s = utf8(list && is(now, "NSArray") && count_of(now) ? at(now, 0) : now);
    lua_pushboolean(L, saved && s && !strcmp(s, value)); drop(now); return 1;
}
static int halt_(lua_State *L){ lua_pushboolean(L, moc_sys_halt() == 0); return 1; }
static int reboot_(lua_State *L){ lua_pushboolean(L, moc_sys_reboot() == 0); return 1; }
static int respring_(lua_State *L){ lua_pushboolean(L, moc_sys_respring() == 0); return 1; }
static int alert_shown_(lua_State *L){
    double t = seconds(); int v = flag(ax_server(), "isSystemAppShowingAnAlert"); ax_done(t);
    if(v < 0) return 0;
    lua_pushboolean(L, v); return 1;
}
/* idfa([clear]): the advertising identifier; cleared, the system makes a new one */
static int idfa_(lua_State *L){
    moc_library(PUBLIC("MobileCoreServices")); id space = shared("LSApplicationWorkspace", "defaultWorkspace");
    push(L, ask(space, "deviceIdentifierForAdvertising"), 0);
    if(lua_toboolean(L, 1)){ int can = answers(space, "clearAdvertisingIdentifier"); if(can) ask(space, "clearAdvertisingIdentifier"); lua_pushboolean(L, can); return 2; }
    return 1;
}
/* ---- calls ---- */
int moc_cs_call(int op, char **who){
    moc_library(PRIVATE("TelephonyUtilities")); void *pool = objc_autoreleasePoolPush();
    id center = shared("TUCallCenter", "sharedInstance"), calls = ask(center, "currentCalls"), ringing = ask(center, "incomingCall"), one = ringing ? ringing : count_of(calls) ? at(calls, 0) : NULL;
    int n = center ? (int)count_of(calls) : -1; const char *name = utf8(ask(ask(one, "handle"), "value"));
    if(n == 0 && one) n = 1;
    if(who) *who = name ? strdup(name) : NULL;
    if(op == 1 && ringing && answers(center, "answerCall:")) SEND(void, id)(center, sel_registerName("answerCall:"), ringing);
    else if(op == 2 && one && answers(center, "disconnectCall:")) SEND(void, id)(center, sel_registerName("disconnectCall:"), one);
    else if(op) n = n > 0 ? 0 : n;                                                 /* nothing to act on */
    objc_autoreleasePoolPop(pool); return n;
}
/* ---- Wi-Fi: one operation at a time on its own thread; the script asks for its state ---- */
#define WIFI PRIVATE("MobileWiFi")
static struct { pthread_mutex_t mu; int busy, joining; char error[160]; id networks; } wifi = {PTHREAD_MUTEX_INITIALIZER, 0, 0, "", NULL};
typedef struct { char ssid[128], password[128]; double limit; int join, scanned, joined, error; id found; } WifiTask;
static __thread WifiTask *wifi_task;                                              /* the callbacks arrive on the thread that runs the loop */
static void scanned(void *device, id results, int error, const void *context){ (void)device; (void)context; WifiTask *t = wifi_task; if(t && !t->scanned){ t->error = error; t->found = ask(results, "copy"); t->scanned = 1; } }
static void associated(void *device, void *network, void *info, int error, const void *context){ (void)device; (void)network; (void)info; (void)context; WifiTask *t = wifi_task; if(t && !t->joined){ t->error = error; t->joined = 1; } }
static id wifi_first(id manager){ id (*list)(id) = (id(*)(id))sym(WIFI, "WiFiManagerClientCopyDevices"); id all = manager && list ? list(manager) : NULL, one = count_of(all) ? ask(at(all, 0), "retain") : NULL; drop(all); return one; }
static const char *wifi_do(WifiTask *t){
    id (*make)(void *, int) = (id(*)(void *, int))sym(WIFI, "WiFiManagerClientCreate"); void *(*loop)(void) = (void*(*)(void))sym(NULL, "CFRunLoopGetCurrent"); int (*run)(id, double, signed char) = (int(*)(id, double, signed char))sym(NULL, "CFRunLoopRunInMode");
    void (*attach)(id, void *, id) = (void(*)(id, void *, id))sym(WIFI, "WiFiManagerClientScheduleWithRunLoop"), (*detach)(id, void *, id) = (void(*)(id, void *, id))sym(WIFI, "WiFiManagerClientUnscheduleFromRunLoop");
    int (*scan)(id, id, void *, const void *) = (int(*)(id, id, void *, const void *))sym(WIFI, "WiFiDeviceClientScanAsync"), (*join)(id, id, void *, const void *) = (int(*)(id, id, void *, const void *))sym(WIFI, "WiFiDeviceClientAssociateAsync");
    id (*ssid)(id) = (id(*)(id))sym(WIFI, "WiFiNetworkGetSSID"); void (*secret)(id, id) = (void(*)(id, id))sym(WIFI, "WiFiNetworkSetPassword"); id *mode = (id *)sym(NULL, "kCFRunLoopDefaultMode");
    if(!make || !loop || !run || !attach || !scan || !mode || (t->join && (!join || !ssid || !secret))) return "Wi-Fi: not available on this iOS";
    id manager = make(NULL, 0), device = wifi_first(manager); const char *why = NULL; double end = seconds() + t->limit;
    if(!device){ drop(manager); return "Wi-Fi: no access to the Wi-Fi device"; }
    attach(manager, loop(), *mode);
    if(scan(device, ask((id)objc_getClass("NSDictionary"), "dictionary"), (void *)scanned, NULL)) why = "Wi-Fi: scan refused";
    while(!why && !t->scanned) if(moc_host_should_stop()) why = "stopped"; else if(seconds() > end) why = "Wi-Fi: scan timed out"; else run(*mode, 0.1, 1);
    if(!why && t->error) why = "Wi-Fi: scan failed";
    if(!why && t->join){
        id target = NULL; for(unsigned long i = 0; i < count_of(t->found) && !target; i++){ const char *s = utf8(ssid(at(t->found, i))); if(s && !strcmp(s, t->ssid)) target = at(t->found, i); }
        if(!target) why = "Wi-Fi: network not found";
        else { if(*t->password) secret(target, text(t->password)); if(join(device, target, (void *)associated, NULL)) why = "Wi-Fi: join refused"; }
        while(!why && !t->joined) if(moc_host_should_stop()) why = "stopped"; else if(seconds() > end) why = "Wi-Fi: join timed out"; else run(*mode, 0.1, 1);
        if(!why && t->error) why = "Wi-Fi: wrong password or join failed";
    }
    if(detach) detach(manager, loop(), *mode);
    drop(device); drop(manager); return why;
}
static void *wifi_thread(void *p){
    WifiTask *t = p; void *pool = objc_autoreleasePoolPush(); wifi_task = t;
    const char *why = wifi_do(t); wifi_task = NULL;
    pthread_mutex_lock(&wifi.mu);
    snprintf(wifi.error, sizeof wifi.error, "%s", why ? why : "");
    if(t->found){ drop(wifi.networks); wifi.networks = t->found; }
    wifi.busy = wifi.joining = 0;
    pthread_mutex_unlock(&wifi.mu);
    objc_autoreleasePoolPop(pool); free(t); return NULL;
}
/* wifi_start(seconds[, ssid, password]): false when another operation runs */
static int wifi_start_(lua_State *L){
    double limit = luaL_checknumber(L, 1); const char *ssid = luaL_optstring(L, 2, NULL), *password = luaL_optstring(L, 3, "");
    WifiTask *t = calloc(1, sizeof *t); int started = 0;
    if(t && (!ssid || strlen(ssid) < sizeof t->ssid) && strlen(password) < sizeof t->password){
        t->limit = limit; t->join = ssid != NULL; snprintf(t->ssid, sizeof t->ssid, "%s", ssid ? ssid : ""); snprintf(t->password, sizeof t->password, "%s", password);
        pthread_mutex_lock(&wifi.mu);
        if(!wifi.busy){
            pthread_t thread; pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
            wifi.busy = 1; wifi.joining = t->join; wifi.error[0] = 0;
            started = pthread_create(&thread, &a, wifi_thread, t) == 0; if(!started) wifi.busy = wifi.joining = 0;
            pthread_attr_destroy(&a);
        }
        pthread_mutex_unlock(&wifi.mu);
    }
    if(!started) free(t);
    lua_pushboolean(L, started); return 1;
}
static int wifi_state_(lua_State *L){
    pthread_mutex_lock(&wifi.mu); int busy = wifi.busy, joining = wifi.joining; char error[sizeof wifi.error]; memcpy(error, wifi.error, sizeof error); pthread_mutex_unlock(&wifi.mu);
    lua_pushboolean(L, busy); lua_pushboolean(L, joining); lua_pushstring(L, error); return 3;
}
/* The system's record of a network and the documented fields. */
static void network(lua_State *L, id n){
    id (*record)(id) = (id(*)(id))sym(WIFI, "WiFiNetworkCopyRecord"), (*ssid)(id) = (id(*)(id))sym(WIFI, "WiFiNetworkGetSSID"), (*property)(id, id) = (id(*)(id, id))sym(WIFI, "WiFiNetworkGetProperty"), (*password)(id) = (id(*)(id))sym(WIFI, "WiFiNetworkCopyPassword");
    int (*hidden)(id) = (int(*)(id))sym(WIFI, "WiFiNetworkIsHidden"), (*wpa)(id) = (int(*)(id))sym(WIFI, "WiFiNetworkIsWPA"), (*wep)(id) = (int(*)(id))sym(WIFI, "WiFiNetworkIsWEP");
    id r = record ? record(n) : NULL; if(is(r, "NSDictionary")) push(L, r, 0); else lua_newtable(L);
    drop(r);
    if(ssid) set(L, "SSID", ssid(n));
    if(property){ set(L, "BSSID", property(n, text("BSSID"))); set(L, "channel", property(n, text("CHANNEL"))); }
    if(hidden){ lua_pushboolean(L, hidden(n)); lua_setfield(L, -2, "hidden"); }
    lua_pushstring(L, wpa && wpa(n) ? "WPA" : wep && wep(n) ? "WEP" : "None"); lua_setfield(L, -2, "encryption");
    id secret = password ? password(n) : NULL; if(secret) set(L, "password", secret);
    drop(secret);
}
static int wifi_list_(lua_State *L){
    pthread_mutex_lock(&wifi.mu); id list = ask(wifi.networks, "retain"); pthread_mutex_unlock(&wifi.mu);
    unsigned long n = count_of(list); lua_createtable(L, (int)n, 0);
    for(unsigned long i = 0; i < n; i++){ network(L, at(list, i)); lua_rawseti(L, -2, (lua_Integer)i + 1); }
    drop(list); return 1;
}
static id wifi_device(void){ static id manager, device; id (*make)(void *, int) = (id(*)(void *, int))sym(WIFI, "WiFiManagerClientCreate"); if(!manager && make) manager = make(NULL, 0); if(!device) device = wifi_first(manager); return device; }
static int wifi_now_(lua_State *L){
    id (*current)(id) = (id(*)(id))sym(WIFI, "WiFiDeviceClientCopyCurrentNetwork"), d = wifi_device(), n = d && current ? current(d) : NULL;
    if(!n) return 0;
    network(L, n); drop(n); return 1;
}
static int wifi_leave_(lua_State *L){ int (*leave)(id) = (int(*)(id))sym(WIFI, "WiFiDeviceClientDisassociate"); id d = wifi_device(); if(!leave || !d) return 0; lua_pushboolean(L, leave(d) == 0); return 1; }
/* wifi_forget(ssid): true = the saved networks of that name are removed, false = none is saved, nothing = the list cannot be read. Any saved network, not only those this application added. */
static int wifi_forget_(lua_State *L){
    const char *want = luaL_checkstring(L, 1); int gone = 0;
    id (*make)(void *, int) = (id(*)(void *, int))sym(WIFI, "WiFiManagerClientCreate"), (*saved)(id) = (id(*)(id))sym(WIFI, "WiFiManagerClientCopyNetworks"), (*ssid)(id) = (id(*)(id))sym(WIFI, "WiFiNetworkGetSSID");
    void (*remove_)(id, id) = (void(*)(id, id))sym(WIFI, "WiFiManagerClientRemoveNetwork");
    if(!make || !saved || !ssid || !remove_) return 0;
    id manager = make(NULL, 0), all = manager ? saved(manager) : NULL;
    if(!all){ drop(manager); return 0; }
    for(unsigned long i = 0; i < count_of(all); i++){ const char *s = utf8(ssid(at(all, i))); if(s && !strcmp(s, want)){ remove_(manager, at(all, i)); gone = 1; } }
    drop(all); drop(manager); lua_pushboolean(L, gone); return 1;
}

/* ---- configuration profiles ---- */
static id profiles(void){ moc_library(PRIVATE("ManagedConfiguration")); return shared("MCProfileConnection", "sharedConnection"); }
/* profiles([flags]): identifiers */
static int profiles_(lua_State *L){
    id c = profiles(), list; if(!c) return 0;
    if(!lua_isnoneornil(L, 1) && answers(c, "installedProfileIdentifiersWithFilterFlags:")) list = SEND(id, int)(c, sel_registerName("installedProfileIdentifiersWithFilterFlags:"), (int)luaL_checkinteger(L, 1));
    else list = ask(c, "installedProfileIdentifiers");
    if(is(list, "NSArray") || is(list, "NSSet")) push(L, list, 0); else lua_newtable(L);
    return 1;
}
/* profile(identifier): what the system tells about it, as in the original: PayloadIdentifier, PayloadContent, InstallDate ...; then its data | nothing */
static int profile_(lua_State *L){
    id c = profiles(), key = text(luaL_checkstring(L, 1)), p = ask1(c, "installedProfileWithIdentifier:", key), stub = answers(p, "stubDictionary") ? ask(p, "stubDictionary") : NULL;
    if(!p) return 0;
    if(is(stub, "NSDictionary")){ push(L, stub, 0); push(L, ask1(c, "installedProfileDataWithIdentifier:", key), 0); return 2; }
    static const char *const names[] = {"identifier","UUID","displayName","organization","profileDescription","installDate","expiryDate",NULL};
    lua_newtable(L); for(int i = 0; names[i]; i++) set(L, names[i], ask(p, names[i]));
    set(L, "data", ask1(c, "installedProfileDataWithIdentifier:", key)); return 1;
}
/* profile_add(data, queued): installs, or leaves it in Settings for the user to accept */
static int profile_add_(lua_State *L){
    size_t n; const char *b = luaL_checklstring(L, 1, &n), *name = lua_toboolean(L, 2) ? "queueProfileDataForAcceptance:outError:" : "installProfileData:outError:"; id c = profiles(), error = NULL;
    if(lua_toboolean(L, 2) && !answers(c, name)) name = "queueProfileDataForInstallation:outError:";
    if(!answers(c, name)) return failure(L, "profile: not available on this iOS");
    id data = SEND(id, const void *, unsigned long)((id)objc_getClass("NSData"), sel_registerName("dataWithBytes:length:"), b, n), done = SEND(id, id, id *)(c, sel_registerName(name), data, &error);
    if(error || !done){ const char *why = utf8(ask(error, "localizedDescription")); return failure(L, why ? why : "profile: refused"); }
    push(L, done, 0); return 1;
}
static int profile_remove_(lua_State *L){
    id c = profiles(); if(!answers(c, "removeProfileWithIdentifier:")) return 0;
    SEND(void, id)(c, sel_registerName("removeProfileWithIdentifier:"), text(luaL_checkstring(L, 1))); lua_pushboolean(L, 1); return 1;
}
/* restriction(key [, on]): a switch that Settings keeps in ManagedConfiguration ("forceLimitAdTracking", "allowApplePersonalizedAdvertising"), set first when `on` is given.
   true or false as it is afterwards; nothing when this iOS has no value for the key, so a wrong key is never taken for an answer. Writing needs com.apple.managedconfiguration.profiled-access. */
static int restriction_(lua_State *L){
    id c = profiles(), key = text(luaL_checkstring(L, 1)); if(!key || !answers(c, "effectiveBoolValueForSetting:")) return 0;
    if(!lua_isnoneornil(L, 2)){ if(!answers(c, "setBoolValue:forSetting:")) return 0; SEND(void, signed char, id)(c, sel_registerName("setBoolValue:forSetting:"), (signed char)lua_toboolean(L, 2), key); usleep(200000); }
    int v = SEND(int, id)(c, sel_registerName("effectiveBoolValueForSetting:"), key); if(v != 1 && v != 2) return 0;      /* 1 = yes, 2 = no, 0 = not set */
    lua_pushboolean(L, v == 1); return 1;
}
POOLED(restriction_pooled, restriction_) POOLED(front_pooled, front_) POOLED(pid_pooled, pid_) POOLED(app_pooled, app_) POOLED(apps_pooled, apps_) POOLED(icon_pooled, icon_) POOLED(shown_pooled, shown_) POOLED(volume_pooled, volume_) POOLED(process_pooled, process_) POOLED(state_pooled, state_) POOLED(bids_pooled, bids_) POOLED(playing_pooled, playing_) POOLED(badge_pooled, badge_) POOLED(notifications_pooled, notifications_) POOLED(procs_pooled, procs_) POOLED(lsof_pooled, lsof_) POOLED(gestalt_pooled, gestalt_) POOLED(switch_pooled, switch_) POOLED(front_orien_pooled, front_orien_) POOLED(macs_pooled, macs_) POOLED(memory_pooled, memory_) POOLED(relief_pooled, relief_) POOLED(global_setting_pooled, global_setting_) POOLED(halt_pooled, halt_) POOLED(reboot_pooled, reboot_) POOLED(respring_pooled, respring_) POOLED(alert_shown_pooled, alert_shown_) POOLED(idfa_pooled, idfa_) POOLED(wifi_start_pooled, wifi_start_) POOLED(wifi_state_pooled, wifi_state_) POOLED(wifi_list_pooled, wifi_list_) POOLED(wifi_now_pooled, wifi_now_) POOLED(wifi_leave_pooled, wifi_leave_) POOLED(wifi_forget_pooled, wifi_forget_) POOLED(profiles_pooled, profiles_) POOLED(profile_pooled, profile_) POOLED(profile_add_pooled, profile_add_) POOLED(profile_remove_pooled, profile_remove_)
#endif

void moc_compat_system_host(struct lua_State *L){
#if defined(__APPLE__)
#define F(name) {#name, name##_pooled}
    static const luaL_Reg fns[] = {{"array_metatable", array_metatable}, {"no_limit", no_limit_}, F(front), F(pid), F(app), F(apps), F(icon), F(shown), F(volume), F(process), F(state), F(bids), F(playing), F(badge), F(notifications), F(procs), F(lsof), F(gestalt), F(switch), F(front_orien), F(macs), F(memory), F(relief),
        F(global_setting), F(halt), F(reboot), F(respring), F(alert_shown), F(idfa), F(wifi_start), F(wifi_state), F(wifi_list), F(wifi_now), F(wifi_leave), F(wifi_forget), F(profiles), F(profile), F(profile_add), F(profile_remove), F(restriction), {NULL, NULL}};
    luaL_setfuncs(L, fns, 0);
#else
    (void)L;
#endif
}

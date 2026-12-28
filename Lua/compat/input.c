/* Natives of input.lua. See compat.h. The host side is iOS/CompatInput.c; without it every call says so. */
#define _DEFAULT_SOURCE 1
#include "compat.h"
#include "CompatInput.h"
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/time.h>
#include <time.h>
#pragma weak moc_input_watch
#pragma weak moc_input_device_open
#pragma weak moc_input_device_report
#pragma weak moc_input_device_close
#pragma weak moc_input_elements_end
#pragma weak moc_input_observe_close
#pragma weak moc_hid_hand
#pragma weak moc_hid_touch_accuracy
#pragma weak moc_hid_touch_mode
#pragma weak moc_hid_release_touches
#pragma weak moc_hid_unicode
extern int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage) __attribute__((weak));
extern int moc_hid_key_known(const char *name) __attribute__((weak));
extern int moc_hid_ascii_usage(unsigned char c, unsigned *usage, int *shift) __attribute__((weak));
extern size_t moc_proc_queue_push(const char *key, const char *value) __attribute__((weak));
extern void moc_input_pose_flash(double x, double y) __attribute__((weak));       /* iOS/TouchPose.swift */
extern void moc_input_ui_end(void) __attribute__((weak));                         /* iOS/CompatInput.swift: closes every dialog and overlay of the script */

static int unavailable(lua_State *L, const char *what){ lua_pushnil(L); lua_pushfstring(L, "%s: chỉ có trên iOS, khi hệ thống cho phép", what); return 2; }

/* ---------- touches and keys of the device: recording, and the event "xxtouch.hid_event" ---------- */
static const char *const KEY_NAMES[] = {"A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z","1","2","3","4","5","6","7","8","9","0",
    "F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12","RETURN","ESCAPE","BACKSPACE","TAB","SPACE","HYPHEN","EQUAL","BRACKETOPEN","BRACKETCLOSE","BACKSLASH","SEMICOLON","QUOTATION","ACCENT","COMMA","DOT","SLASH",
    "CAPSLOCK","PRINTSCREEN","PAUSE","INSERT","HOME","PAGEUP","DELETE","END","PAGEDOWN","RIGHTARROW","LEFTARROW","DOWNARROW","UPARROW","NUMLOCK","LEFTCONTROL","LEFTSHIFT","LEFTALT","LEFTCOMMAND","RIGHTCONTROL","RIGHTSHIFT",
    "RIGHTALT","RIGHTCOMMAND","LOCK","HOMEBUTTON","FORWARD","REWIND","FORWARD2","REWIND2","EJECT","PLAYPAUSE","MUTE","VOLUMEUP","VOLUMEDOWN","SPOTLIGHT","BRIGHTUP","BRIGHTDOWN","SHOW_HIDE_KEYBOARD"};
static const char *key_label(unsigned page, unsigned usage){                                    /* the original names the buttons of the device, not the keys of a keyboard */
    if(page != 0x0C) return "";
    for(size_t i = 0; moc_hid_key_resolve && i < sizeof KEY_NAMES / sizeof *KEY_NAMES; i++){ unsigned p = 0, u = 0; if(moc_hid_key_resolve(KEY_NAMES[i], &p, &u) && p == page && u == usage) return KEY_NAMES[i]; }
    return "";
}
enum { RECORD_LIMIT = 16 * 1024 * 1024 };
static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;                                      /* everything below: written by the watching thread, read by the script */
static struct { char *s; size_t n, cap; } g_record;
static int g_recording, g_table, g_feeding, g_host;                                             /* host: the application records, not the script */
static double g_first, g_last;
static double clock_ms(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec * 1000 + (double)t.tv_nsec / 1e6; }
static void write_line(const char *s){
    size_t n = strlen(s);
    if(g_record.n + n + 1 > g_record.cap){
        size_t cap = g_record.cap ? g_record.cap * 2 : 4096; if(cap > RECORD_LIMIT) return;
        char *p = realloc(g_record.s, cap); if(!p) return;
        g_record.s = p; g_record.cap = cap;
    }
    memcpy(g_record.s + g_record.n, s, n + 1); g_record.n += n;
}
static void short_number(char *b, size_t cap, double v){ if(v >= 10 || v == floor(v)) snprintf(b, cap, "%.0f", v); else snprintf(b, cap, "%.2f", v); }
static void event_seen(const MocInputEvent *e){
    static const char *const FINGER[] = {"touch.on","touch.move","touch.off"}, *const KEY[] = {"key.down","key.down","key.up"};
    char line[512], call[256]; double now = clock_ms();
    long x = (long)floor(e->x), y = (long)floor(e->y);                                          /* cut, not rounded, as in the original: the event itself keeps a little less than was asked for, so 200 reads 199 */
    pthread_mutex_lock(&g_lock);
    if(g_recording){
        if(e->touch) snprintf(call, sizeof call, "%s%c%d,%ld,%ld,%g,%g)", FINGER[e->phase], g_table ? ',' : '(', e->finger, x, y, e->phase == 1 ? e->pressure : 0.0, e->twist);
        else {
            const char *name = key_label(e->page, e->usage);
            if(*name) snprintf(call, sizeof call, "%s%c\"%s\")", KEY[e->phase], g_table ? ',' : '(', name);
            else snprintf(call, sizeof call, "%s%c%u,%u)", KEY[e->phase], g_table ? ',' : '(', e->page, e->usage);
        }
        double pause = now - g_last; int hand = e->touch && e->parts > 1;
        if(g_table){                                                                            /* milliseconds since the recording began; the fingers of one event stand between hand_begin and hand_end */
            double ms = now - g_first;
            if(hand && !e->part){ snprintf(line, sizeof line, "RA(%.0f,touch.hand_begin)\n", ms); write_line(line); }
            snprintf(line, sizeof line, "RA(%.0f,%s\n", ms, call);
            if(hand && e->part == e->parts - 1){ size_t n = strlen(line); snprintf(line + n, sizeof line - n, "RA(%.0f,touch.hand_end)\n", ms); }
        } else if(pause >= 0.1){ char b[32]; short_number(b, sizeof b, pause); snprintf(line, sizeof line, "sys.msleep(%s)\n%s\n", b, call); }
        else snprintf(line, sizeof line, "%s\n", call);
        write_line(line); g_last = now;
    }
    int feed = g_feeding; pthread_mutex_unlock(&g_lock);
    if(!feed || !moc_proc_queue_push) return;
    struct timeval t; gettimeofday(&t, NULL); double when = (double)t.tv_sec + (double)t.tv_usec / 1e6;
    if(e->touch) snprintf(line, sizeof line, "{\"event_type\":\"touch\",\"event_name\":\"%s\",\"finger_id\":%d,\"x\":%ld,\"y\":%ld,\"pressure\":%g,\"twist\":%g,\"accuracy\":%g,\"simulated\":%s,\"time\":%.6f,\"sender_id\":%llu}",
        FINGER[e->phase], e->finger, x, y, e->pressure, e->twist, e->accuracy, e->simulated ? "true" : "false", when, (unsigned long long)e->sender);
    else snprintf(line, sizeof line, "{\"event_type\":\"key\",\"event_name\":\"%s\",\"page\":%u,\"code\":%u,\"key_name\":\"%s\",\"simulated\":%s,\"time\":%.6f,\"sender_id\":%llu}",
        KEY[e->phase], e->page, e->usage, key_label(e->page, e->usage), e->simulated ? "true" : "false", when, (unsigned long long)e->sender);
    moc_proc_queue_push("xxtouch.hid_event", line);
}
static int watch(int *what, int on){                                                            /* 0 = done */
    pthread_mutex_lock(&g_lock); int before = g_recording || g_feeding; *what = on; int after = g_recording || g_feeding; pthread_mutex_unlock(&g_lock);
    if(!moc_input_watch) { if(on){ *what = 0; return 1; } return 0; }
    if(before == after) return 0;
    if(!moc_input_watch(MOC_WATCH_SCRIPT, after ? event_seen : NULL)) return 0;
    pthread_mutex_lock(&g_lock); *what = 0; pthread_mutex_unlock(&g_lock); return 1;
}
static int n_feed(lua_State *L){ if(watch(&g_feeding, lua_toboolean(L,1))) return unavailable(L, "xxtouch.hid_event"); lua_pushboolean(L,1); return 1; }
int moc_record_on(void){ return g_recording; }
static int begin(int lines, int host){
    if(g_recording) return 1;
    pthread_mutex_lock(&g_lock); g_record.n = 0; if(g_record.s) *g_record.s = 0; g_table = lines; g_host = host; g_first = g_last = clock_ms(); pthread_mutex_unlock(&g_lock);
    return watch(&g_recording, 1) ? 2 : 0;
}
int moc_record_begin(int lines){ return begin(lines, 1); }
char *moc_record_end(void){
    (void)watch(&g_recording, 0);
    pthread_mutex_lock(&g_lock); char *s = g_record.s; g_record.s = NULL; g_record.n = g_record.cap = 0; pthread_mutex_unlock(&g_lock);
    return s ? s : strdup("");
}
static int n_record(lua_State *L){                                                              /* (one RA(...) line per event with its time?) */
    if(begin(lua_toboolean(L,1), 0) == 2) return unavailable(L, "hid_start_record");
    lua_pushboolean(L,1); return 1;
}
static int n_recording(lua_State *L){ lua_pushboolean(L, g_recording); return 1; }
static int n_recorded(lua_State *L){
    pthread_mutex_lock(&g_lock); int theirs = g_recording && g_host; pthread_mutex_unlock(&g_lock);
    if(theirs){ lua_pushliteral(L, ""); return 1; }                                             /* hid_stop_record of a script must not end and take away what the application records */
    char *s = moc_record_end(); if(!s) lua_pushliteral(L, ""); else if(moc_push_own(L, s, strlen(s))) return lua_error(L); return 1;
}

/* ---------- touch and key details ---------- */
static int n_hand(lua_State *L){ if(moc_hid_hand) moc_hid_hand(lua_toboolean(L,1)); return 0; }
static int n_mode(lua_State *L){ if(moc_hid_touch_mode) moc_hid_touch_mode((int)luaL_checkinteger(L,1)); return 0; }
static int n_accuracy(lua_State *L){ if(moc_hid_touch_accuracy) moc_hid_touch_accuracy(luaL_checknumber(L,1)); return 0; }
static int n_key(lua_State *L){                                                                 /* name -> page, usage | false = unknown | nothing = this host cannot tell */
    const char *s = luaL_checkstring(L,1); unsigned page = 0, usage = 0;
    if(!moc_hid_key_resolve){ if(moc_hid_key_known && !moc_hid_key_known(s) ){ lua_pushboolean(L,0); return 1; } return 0; }
    if(!moc_hid_key_resolve(s, &page, &usage)){ lua_pushboolean(L,0); return 1; }
    lua_pushinteger(L,page); lua_pushinteger(L,usage); return 2;
}
static int n_ascii(lua_State *L){                                                               /* byte -> usage, needs shift */
    unsigned usage = 0; int shift = 0;
    if(!moc_hid_ascii_usage || !moc_hid_ascii_usage((unsigned char)luaL_checkinteger(L,1), &usage, &shift)) return 0;
    lua_pushinteger(L,usage); lua_pushboolean(L,shift); return 2;
}
static int n_unicode(lua_State *L){
    int code = moc_hid_unicode ? moc_hid_unicode(luaL_checkstring(L,1)) : 1;
    if(code == 1) return unavailable(L, "key.input_text");
    if(code){ lua_pushnil(L); lua_pushliteral(L, "key.input_text: không phải UTF-8 hợp lệ"); return 2; }
    lua_pushboolean(L,1); return 1;
}
extern void *moc_input_secure_view(int op, void *view, void *arg, int on) __attribute__((weak));
static int n_secure(lua_State *L){ void *r = moc_input_secure_view((int)luaL_checkinteger(L,1), lua_islightuserdata(L,2) ? lua_touserdata(L,2) : NULL, lua_islightuserdata(L,3) ? lua_touserdata(L,3) : NULL, lua_toboolean(L,4)); if(r) lua_pushlightuserdata(L,r); else lua_pushnil(L); return 1; }
static int n_flash(lua_State *L){ double x = luaL_checknumber(L,1), y = luaL_checknumber(L,2); if(moc_input_pose_flash) moc_input_pose_flash(x, y); return 0; }

/* ---------- virtual HID devices ---------- */
#define DEVICE "moc.hid_device"
typedef struct Device { void *handle; struct Device *next; } Device;
static Device *g_devices;                                                                       /* open ones: closed when the script ends */
static void device_close(Device *d){
    if(!d->handle) return;
    for(Device **p = &g_devices; *p; p = &(*p)->next) if(*p == d){ *p = d->next; break; }
    if(moc_input_device_close) moc_input_device_close(d->handle);
    d->handle = NULL;
}
static int n_device_open(lua_State *L){                                                         /* (properties, report descriptor) -> device | nil, reason */
    luaL_checktype(L,1,LUA_TTABLE); size_t length; const char *descriptor = luaL_checklstring(L,2,&length);
    if(!moc_input_device_open) return unavailable(L, "thiết bị nhập ảo");
    MocInputProperty p[64]; int n = 0;
    lua_settop(L,2); luaL_checkstack(L, 70, NULL);
    lua_newtable(L);                                                                            /* 3: keeps the converted strings alive */
    for(lua_pushnil(L); lua_next(L,1); lua_pop(L,1)){
        if(n == 64) break;
        if(lua_type(L,-2) != LUA_TSTRING) continue;
        p[n].key = lua_tostring(L,-2); p[n].text = NULL; p[n].number = p[n].truth = 0;
        if(lua_type(L,-1) == LUA_TSTRING){ p[n].text = lua_tostring(L,-1); lua_pushvalue(L,-1); lua_rawseti(L,3,n+1); }
        else if(lua_isinteger(L,-1)) p[n].number = lua_tointeger(L,-1); else if(lua_isboolean(L,-1)) { p[n].number = lua_toboolean(L,-1); p[n].truth = 1; } else continue;
        n++;
    }
    Device *d = lua_newuserdatauv(L, sizeof *d, 0); d->handle = NULL; d->next = NULL; luaL_setmetatable(L, DEVICE);
    char err[256] = "";
    d->handle = moc_input_device_open(p, n, (const unsigned char*)descriptor, length, err, sizeof err);
    if(!d->handle){ lua_pushnil(L); lua_pushstring(L, *err ? err : "iOS từ chối thiết bị nhập ảo"); return 2; }
    d->next = g_devices; g_devices = d; return 1;
}
static int n_device_report(lua_State *L){ Device *d = luaL_checkudata(L,1,DEVICE); size_t n; const char *s = luaL_checklstring(L,2,&n); lua_pushboolean(L, d->handle && !moc_input_device_report(d->handle, (const unsigned char*)s, n)); return 1; }
static int n_device_close(lua_State *L){ device_close(luaL_checkudata(L,1,DEVICE)); return 0; }

/* Userdata with the given metatable, for objects whose type() is "userdata" in the original. */
static int n_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_newuserdatauv(L,0,1); lua_pushvalue(L,1); lua_setmetatable(L,-2); lua_pushvalue(L,2); lua_setiuservalue(L,-2,1); return 1; }
static int n_inside(lua_State *L){ luaL_checktype(L,1,LUA_TUSERDATA); lua_getiuservalue(L,1,1); return 1; }

/* Parts compiled on first use: called with (P, N, S). */
extern int moc_load_compat_input_devices(lua_State *L), moc_load_compat_input_dialog(lua_State *L), moc_load_compat_input_elements(lua_State *L), moc_load_compat_input_elert(lua_State *L);
static int run_part(lua_State *L, int (*load)(lua_State *)){ if(load(L)) return lua_error(L); lua_insert(L,1); lua_call(L, lua_gettop(L) - 1, 0); return 0; }
static int n_devices(lua_State *L){ return run_part(L, moc_load_compat_input_devices); }
static int n_dialog(lua_State *L){ return run_part(L, moc_load_compat_input_dialog); }
static int n_elements(lua_State *L){ return run_part(L, moc_load_compat_input_elements); }
static int n_elert(lua_State *L){ return run_part(L, moc_load_compat_input_elert); }

static const luaL_Reg FNS[] = {{"devices",n_devices},{"dialog",n_dialog},{"elements",n_elements},{"elert",n_elert},{"feed",n_feed},{"record",n_record},{"recording",n_recording},{"recorded",n_recorded},{"hand",n_hand},{"accuracy",n_accuracy},{"mode",n_mode},{"key",n_key},{"ascii",n_ascii},{"unicode",n_unicode},
    {"flash",n_flash},{"device_open",n_device_open},{"device_report",n_device_report},{"device_close",n_device_close},{"object",n_object},{"inside",n_inside},{NULL,NULL}};
void moc_compat_input(lua_State *L){
    if(luaL_newmetatable(L, DEVICE)){ lua_pushcfunction(L, n_device_close); lua_setfield(L,-2,"__gc"); }
    lua_pop(L,1);
    luaL_setfuncs(L, FNS, 0);
    if(moc_input_secure_view){ lua_pushcfunction(L, n_secure); lua_setfield(L,-2,"secure"); }
}
/* End of the script, before anything else is torn down. */
void moc_compat_input_leave(void){
    pthread_mutex_lock(&g_lock); int keep = g_recording && g_host, on = (g_recording || g_feeding) && !keep; g_recording = keep; g_feeding = 0;
    if(!keep){ free(g_record.s); memset(&g_record, 0, sizeof g_record); }                       /* under the lock: the application may begin to record at this moment */
    pthread_mutex_unlock(&g_lock);
    if(on && moc_input_watch) moc_input_watch(MOC_WATCH_SCRIPT, NULL);
    while(g_devices) device_close(g_devices);
    if(moc_hid_release_touches) moc_hid_release_touches();
    if(moc_input_observe_close) moc_input_observe_close(0);                                    /* observers of ui_element.observe, before the accessibility switch is given back */
    if(moc_input_elements_end) moc_input_elements_end();
    if(moc_input_ui_end) moc_input_ui_end();
}

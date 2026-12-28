/* System entries of the "More" screen (iOS/SystemControl.c). Call moc_sys_apps off the main thread, inside an autorelease pool. */
#ifndef MOC_SYSTEM_CONTROL_H
#define MOC_SYSTEM_CONTROL_H
#include <stddef.h>
#include <stdint.h>
/* dlopen(path, RTLD_LAZY) and dlsym (library NULL: any image), remembered. */
void *moc_library(const char *path);
void *moc_symbol(const char *library, const char *name);
/* One line per application: identifier, name, version, type ("User", "System"…), bundle path, data path, groups as "id=path;", separated by tabs. NULL: the system does not answer. Caller frees. */
char *moc_sys_apps(void);
int moc_sys_has_app(const char *bundle);            /* 1 = installed: known to the system and its folder is there */
/* 1 = this program is signed with this entitlement, as boolean true; 0 = it is not; -1 = nobody can tell. iOS/LocationSim.c. */
int moc_signed_with(const char *entitlement);
/* 0 = asked, 1 = not available on this iOS, 2 = refused. */
int moc_sys_open_app(const char *bundle);
int moc_sys_wake_app(const char *bundle);           /* started, or woken, behind the application in front */
int moc_sys_open_url(const char *address);
int moc_sys_can_open_url(const char *address);      /* 1 an application takes it, 0 none, -1 cannot tell */
int moc_sys_uninstall(const char *bundle);
int moc_sys_quit(const char *bundle);
int moc_sys_respring(void);
int moc_sys_reboot(void);
int moc_sys_halt(void);
/* PNG of the home screen icon; NULL = unknown. Caller frees. */
unsigned char *moc_sys_icon(const char *bundle, size_t *size);
/* Frontmost application, "com.apple.springboard" on the home screen; NULL = unknown. Caller frees. */
char *moc_sys_front(void);
/* 0 = not running. `path`: bundle folder, used when SpringBoard does not know the identifier. */
int moc_sys_pid(const char *bundle, const char *path);
int moc_sys_pids(int **out);
/* "pid<tab>name" lines. */
char *moc_sys_procs(void);
/* 0 or errno. */
int moc_sys_kill(int pid, int sig);
/* Bytes, -1 = unknown. */
double moc_sys_memory(int pid);
double moc_sys_volume(double value);                 /* below 0 asks. 0…1, -1 not available */
/* 1 locked, 0 not, -1 unknown. */
int moc_sys_locked(void);
/* 1 = the lock screen asks for a passcode, or it is not known. */
int moc_sys_passcode(void);
int moc_sys_wake(void);
char *moc_sys_answer(const char *question);
/* iOS/ScreenGrab.c. Whole display in portrait pixels, RGBA, opaque, whatever application is in front. *out: NULL, or a picture of the same size to fill again; from malloc. 0 = OK, 1 = not
   available on this iOS, 2 = refused, 3 = no memory; after a failure *out is as before. */
int moc_sys_screen(int w, int h, unsigned char **out);
int moc_sys_screen_rows(int w, int h, int top, int bottom, unsigned char **out);   /* only these rows of the buffer are filled in; always opaque */
/* The same made smaller for the web console: ow × oh pixels BGRX in `out`. *mark: 0, or the mark of the picture the caller has; MOC_SCREEN_SAME = the display still shows that one, `out` was not
   touched. */
enum { MOC_SCREEN_SAME = -1 };
int moc_sys_screen_small(int w, int h, int ow, int oh, unsigned char *out, uint64_t *mark);
/* Gives the surface back (4 MB on an iPhone 6s) when no picture was taken for that long. 1 = there is none (any more). */
int moc_sys_screen_rest(double seconds);
int moc_sys_alert(const char *title, const char *message, const char *const *buttons, int nbuttons, const char *const *fields, const char *const *values, int nfields, double timeout, int (*stop)(void *), void *ctx, char *answers[2]);
void moc_sys_alert_fill(const char *first, const char *second);           /* texts for the fields of the alert that opened last; NULL leaves a field as it began */
/* "wifi", "bluetooth" (main thread), "airplane", "data", "assistive", "motion"; value 1 on, 0 off, -1 ask. Returns the state, or -1 not available. */
int moc_sys_switch(const char *name, int value);
/* "key<tab>value" lines: SSID, BSSID, channel, hidden, encryption, password. NULL = not connected or not available. Caller frees. */
char *moc_sys_wifi_info(void);
int moc_sys_autolock(int seconds);
int moc_sys_autolock_now(void);
/* Brightness of the display, 0…1, also while another application is in front (UIScreen only counts for the application in front). -1 = not available. */
double moc_sys_brightness(void);
int moc_sys_set_brightness(double level);       /* 0 = the system has it, 1 = not available, 2 = it kept another one */
int moc_sys_set_name(const char *name);
/* `layer`: CALayer in screen points. 0 = shown above every application, otherwise the step that failed. */
int moc_sys_host_layer(void *layer, double level);
/* iOS/HID.c. Calls `changed` on a thread of its own for every press (1) and release (0) of volume up (0xE9) and down (0xEA); NULL stops. 0 = watching, 1 = not available. Any thread. */
int moc_hid_watch_volume(void (*changed)(int usage, int down));
/* iOS/HID.c: touches in pixels (phase 0 down, 1 move, 2 up), named keys. */
int moc_hid_available(void);
int moc_hid_may_listen(void);                       /* 0 = signed without the rights to hear touches and keys: iOS would never call */
/* Returns when everything sent so far has left. For a process that ends right after its script: the release of a finger would end with it. */
void moc_hid_drain(void);
void moc_hid_touch(int phase, int finger, double x, double y);
int moc_hid_key_known(const char *name);
int moc_hid_key2(const char *name, int down);
#endif

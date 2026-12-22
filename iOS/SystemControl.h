/* System entries of the "More" screen (iOS/SystemControl.c). Call moc_sys_apps off the main thread, inside an autorelease pool. */
#ifndef MOC_SYSTEM_CONTROL_H
#define MOC_SYSTEM_CONTROL_H
/* One line per application: identifier, name, version, type ("User", "System"…), bundle path, data path, groups as "id=path;", separated by tabs. NULL: the system does not answer. Caller frees. */
char *moc_sys_apps(void);
/* 0 = asked, 1 = not available on this iOS, 2 = refused. */
int moc_sys_open_app(const char *bundle);
int moc_sys_open_url(const char *address);
int moc_sys_uninstall(const char *bundle);
int moc_sys_quit(const char *bundle);
int moc_sys_respring(void);
int moc_sys_reboot(void);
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
/* 1 locked, 0 not, -1 unknown. */
int moc_sys_locked(void);
int moc_sys_wake(void);
char *moc_sys_answer(const char *question);
/* Whole display in portrait pixels, RGBA, whatever application is in front. 0 = OK, *out from malloc. */
int moc_sys_screen(int w, int h, unsigned char **out);
int moc_sys_alert(const char *title, const char *message, const char *const *buttons, int nbuttons, const char *const *fields, int nfields, double timeout, int (*stop)(void *), void *ctx, char *answers[2]);
/* "wifi", "bluetooth" (main thread), "airplane", "data", "assistive", "motion"; value 1 on, 0 off, -1 ask. Returns the state, or -1 not available. */
int moc_sys_switch(const char *name, int value);
/* "key<tab>value" lines: SSID, BSSID, channel, hidden, encryption, password. NULL = not connected or not available. Caller frees. */
char *moc_sys_wifi_info(void);
int moc_sys_autolock(int seconds);
int moc_sys_set_name(const char *name);
/* `window`: UIWindow. 0 = shown above every application. */
int moc_sys_host_window(void *window, double level);
/* iOS/HID.c. Calls `changed` on the main thread for every press (1) and release (0) of volume up (0xE9) and down (0xEA) while the app runs; NULL stops. 0 = watching, 1 = not available. */
int moc_hid_watch_volume(void (*changed)(int usage, int down));
#endif

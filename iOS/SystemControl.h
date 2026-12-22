/* System entries of the "More" screen (iOS/SystemControl.c). Call moc_sys_apps off the main thread, inside an autorelease pool. */
#ifndef MOC_SYSTEM_CONTROL_H
#define MOC_SYSTEM_CONTROL_H
/* One line per application: identifier, name, version, type ("User", "System"…), bundle path, data path, separated by tabs. NULL: the system does not answer. Caller frees. */
char *moc_sys_apps(void);
/* 0 = asked, 1 = not available on this iOS, 2 = refused. */
int moc_sys_open_app(const char *bundle);
int moc_sys_respring(void);
int moc_sys_reboot(void);
/* iOS/HID.c. Calls `changed` on the main thread for every press (1) and release (0) of volume up (0xE9) and down (0xEA) while the app runs; NULL stops. 0 = watching, 1 = not available. */
int moc_hid_watch_volume(void (*changed)(int usage, int down));
#endif

#ifndef MOC_RESPRING_WATCH_H
#define MOC_RESPRING_WATCH_H
#define MOC_WATCH_ARGUMENT "--after-respring"
/* `lock`: file the helper holds while it runs. All return 0 on success, otherwise an errno value. */
int moc_watch_start(const char *lock);
int moc_watch_stop(const char *lock);
int moc_watch_running(const char *lock);        /* 1 = running */
/* The helper itself. Returns only when it has nothing to do. */
int moc_watch_main(const char *lock);
void moc_springboard_exit(void);                /* returns when SpringBoard has ended and another one runs */
#endif

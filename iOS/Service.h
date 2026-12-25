/* The service: this binary once more, without a screen, for as long as it is wanted. Scripts, the web server and the schedule live there, so that closing the application ends none of them; the
   application is a window onto it (iOS/ServiceClient.swift, iOS/ServiceProcess.swift). Two processes: a keeper that only waits and starts the other one again when it broke, and the service itself.
   Files in `dir`: service.lock "pid\nidentity" of the keeper, locked while it lives; service.sock, where the service listens. */
#ifndef MOC_SERVICE_H
#define MOC_SERVICE_H
#include <stddef.h>
#define MOC_SERVICE_ARGUMENT "--service"            /* the keeper: --service <dir> */
#define MOC_SERVICE_RUN_ARGUMENT "--service-run"    /* the service: --service-run <dir> */
enum { MOC_SERVICE_DONE = 0,                        /* exit codes of the service: not wanted any more, the keeper ends too */
       MOC_SERVICE_AGAIN = 75 };                    /* a new version was installed: the keeper starts over as that one */
/* 0 or errno. start: does nothing when one of this very version runs; one of another version is ended first. stop: ends the keeper and the service. */
int moc_service_start(const char *dir);
int moc_service_stop(const char *dir);
int moc_service_running(const char *dir);           /* 1: a keeper runs. *of this version*: moc_service_current */
int moc_service_current(const char *dir);
int moc_service_main(const char *dir);              /* the whole life of the keeper; returns its exit code */
/* ---- inside the service ---- */
void moc_service_follow(void);                      /* ends this process when its keeper is gone */
long long moc_service_born(void);                   /* a number for this keeper, another one after every start of it */
/* "<this start of the device>|<this installed program>": the same in every keeper and service until the device is switched off or another version is installed. 0, or 1 and "" when the system
   does not tell. */
int moc_service_era(char *out, size_t cap);
int moc_service_replaced(void);                     /* the file this process was started from: 0 the same, 1 another one, 2 gone */
void moc_service_stay(void);                        /* asks the system not to pick this process first when memory runs short */
void moc_service_awake(int on);                     /* the device may turn its display off, but it goes on working */
#endif

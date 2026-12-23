/* Time since this process was started, for the launch times in /api/status (iOS/Startup.swift). */
#include "LaunchClock.h"
#include <sys/types.h>
#include <sys/time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <sys/sysctl.h>
double moc_process_age(void) {
    int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc me; size_t size = sizeof me; struct timeval now;
    if (sysctl(mib, 4, &me, &size, NULL, 0) || size < sizeof me || gettimeofday(&now, NULL)) return -1;
    struct timeval at = me.kp_proc.p_starttime;
    return (double)(now.tv_sec - at.tv_sec) + (double)(now.tv_usec - at.tv_usec) / 1e6;
}
#else
double moc_process_age(void) { return -1; }
#endif

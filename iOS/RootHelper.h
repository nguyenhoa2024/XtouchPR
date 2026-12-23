/* Scripts of the original run as root, this application runs as "mobile". What the system refuses the application is done by a second process of the same binary that runs as root: one per
   application process, started in the background, joined to it by a socket pair nobody else can reach, gone when the application is gone. See RootHelper.c.
   Files, folders and signals get there by themselves: Lua/mocpath.h asks the helper when a call fails with EACCES or EPERM (Lua/mocroot.h). */
#ifndef MOC_ROOT_HELPER_H
#define MOC_ROOT_HELPER_H
#include <stddef.h>
#define MOC_ROOT_ARGUMENT "--root-helper"
enum { MOC_ROOT_FD = 3 };                           /* the helper finds the line here */

/* ---- application side, any thread ----
   A process that is root itself (an engine started without the application) has no helper and needs none: moc_root_begin does nothing, moc_root_call works in the process. */
void moc_root_begin(void);                          /* starts the helper in the background when none runs; returns at once. Called when the application opens and when a script starts */
/* One request of another kind than files: kind "system" is answered by moc_root_system in the helper. json_in must have "op". Starts the helper when none runs, waits for the answer; Stop ends
   the wait. Returns -1: there is no helper (reason: moc_root_state), otherwise what moc_root_system returned: 0 = done, or an errno value. *json_out: NULL or a text, free(). */
int moc_root_call(const char *kind, const char *json_in, char **json_out);
typedef struct {
    int pid;                                        /* of the helper, 0 = none runs */
    int uid;                                        /* the user it runs as, by its own account; -1 = unknown */
    int error; char step[24], why[300];             /* the last start that failed, or how the last helper ended: errno (0 = none), where, in words */
    int starts; long calls;                         /* how often it was started, how many requests it has answered */
} MocRootState;
void moc_root_state(MocRootState *out);             /* does not start it */

/* ---- helper side ---- */
int moc_root_main(void);                            /* the whole life of the helper; returns its exit code */
/* Implemented by iOS/RootSystem.c; without that file RootHelper.c has one that answers ENOSYS. `op` is the "op" of json_in. Runs on the only thread that answers: nothing else is served meanwhile. Work that takes
   longer than 100 ms asks moc_root_stopping() and gives up with ECANCELED. *json_out: malloc or NULL. */
int moc_root_system(const char *op, const char *json_in, char **json_out);
int moc_root_stopping(void);                        /* 1: the script was stopped, or the application is gone */
#endif

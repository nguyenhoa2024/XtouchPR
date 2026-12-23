/* System functions that only root may use, for scripts: jobs that outlive the application, the data folder of another application, the keychain, the advertising and vendor identifiers, the size of
   the screen, restart, installation through TrollStore. RootSystem.c runs in a root process: the helper of RootHelper.h when it runs, otherwise a process per call (`--root-system <op>`: the request
   as JSON on standard input, the answer as JSON on standard output, the errno value as exit code).
   Requests and answers: docs/ROOT-SYSTEM.md. */
#ifndef MOC_ROOT_SYSTEM_H
#define MOC_ROOT_SYSTEM_H
#include <sys/types.h>
#define MOC_RS_ARGUMENT "--root-system"
#define MOC_JOB_ARGUMENT "--root-job"
#define MOC_ENGINE_ARGUMENT "--engine"
enum { MOC_ENGINE_NO_LICENCE = 77 };                                              /* exit code of an engine that may not run: its job ends */

/* Any thread but the main one. `json`: an object, or NULL. Returns 0 = done, an errno value, or -1: no root process. *out: JSON, from malloc, or NULL; when it is not 0 it says why ("error"). `stop`: ends the wait when it
   returns 1; NULL for a call that belongs to no script: it waits, and does not use the helper, whose line belongs to scripts. */
int moc_rs_call(const char *op, const char *json, char **out, int (*stop)(void));
/* `--root-system`: the whole life of that process. */
int moc_rs_main(const char *op);

/* ---- jobs (RootJobs.c) ---- */
int moc_job_main(const char *label);                                              /* `--root-job`: keeps one job running until it is removed */
int moc_job_submit(const char *json, char **out);
int moc_job_remove(const char *json, char **out);
int moc_job_list(const char *json, char **out);

/* ---- shared by the two files ---- */
int moc_rs_fail(char **out, int code, const char *step, const char *why);         /* returns `code` (EIO for 0); why NULL: strerror */
int moc_rs_self(char *path, size_t cap);                                          /* 0 = the path of this program */
int moc_rs_stopping(void);
/* Starts argv[0] (a path) in a session of its own. fds: standard input, output, error; -1 = /dev/null. persona: ask the system to run it as root. 0 or errno. */
int moc_rs_spawn(char *const argv[], char *const env[], const char *cwd, const int fds[3], int persona, pid_t *pid);
/* Collects a child whenever it ends. */
void moc_rs_reap(pid_t pid);
#endif

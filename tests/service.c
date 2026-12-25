/* The keeper of the service (iOS/Service.c), with real processes: started once, outlives who started it, starts the service again when it broke, ends with it when it is not wanted any more,
   goes over to a new version, leaves nothing behind when it is stopped or killed. */
#include "../iOS/Service.h"
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
static char dir[200], exe[300], line[600];
static void nap(int ms) { struct timespec t = {ms / 1000, ms % 1000 * 1000000L}; nanosleep(&t, NULL); }
static void note(const char *dir_, const char *what) { char p[300]; snprintf(p, sizeof p, "%s/notes", dir_); int fd = open(p, O_WRONLY | O_CREAT | O_APPEND, 0600); dprintf(fd, "%s %d\n", what, (int)getpid()); close(fd); }
static int count(const char *what, int *last) {
    char p[300], b[100]; snprintf(p, sizeof p, "%s/notes", dir); FILE *f = fopen(p, "r"); int n = 0; if (!f) return 0;
    while (fgets(b, sizeof b, f)) if (!strncmp(b, what, strlen(what)) && b[strlen(what)] == ' ') { n++; if (last) *last = atoi(b + strlen(what)); }
    fclose(f); return n;
}
static int until(const char *what, int n) { for (int i = 0; i < 400; i++) { if (count(what, NULL) >= n) return 1; nap(20); } return 0; }
static int alive(int pid) { snprintf(line, sizeof line, "/proc/%d/stat", pid); FILE *f = fopen(line, "r"); if (!f) return 0; char s = 0; int ok = fscanf(f, "%*d %*[^)]) %c", &s) == 1; fclose(f); return ok && s != 'Z'; }
static int gone(int pid) { for (int i = 0; i < 300; i++) { if (!alive(pid)) return 1; nap(20); } return 0; }
static volatile sig_atomic_t ended; static void term(int s) { (void)s; ended = 1; }
static int service(const char *d) {                                          /* what the notes ask for: a file named after the pid of nobody in particular */
    char p[300]; signal(SIGTERM, term); moc_service_follow(); note(d, "up");
    for (;;) {
        if (ended) { note(d, "term"); return 0; }
        snprintf(p, sizeof p, "%s/break", d); if (!unlink(p)) abort();
        snprintf(p, sizeof p, "%s/done", d); if (!unlink(p)) return MOC_SERVICE_DONE;
        snprintf(p, sizeof p, "%s/again", d); if (!unlink(p)) { assert(moc_service_replaced() == 1); return MOC_SERVICE_AGAIN; }
        nap(10);
    }
}
static void ask(const char *what) { char p[300]; snprintf(p, sizeof p, "%s/%s", dir, what); close(open(p, O_CREAT | O_WRONLY, 0600)); }
static void copy(const char *from, const char *to) { snprintf(line, sizeof line, "cp '%s' '%s.new' && mv '%s.new' '%s'", from, to, to, to); assert(!system(line)); }
int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], MOC_SERVICE_ARGUMENT)) return moc_service_main(argv[2]);
    if (argc == 3 && !strcmp(argv[1], MOC_SERVICE_RUN_ARGUMENT)) return service(argv[2]);
    snprintf(dir, sizeof dir, "/tmp/moc-service.XXXXXX"); assert(mkdtemp(dir)); snprintf(exe, sizeof exe, "%s/app", dir); copy(argv[0], exe); setenv("MOC_SERVICE_EXE", exe, 1);
    int a = 0, b = 0, boss = 0; char p[300];
    {   /* the start-up script counts by this: one text for a start of the device and an installed program, whichever keeper asks */
        char e1[2600], e2[2600], small[8] = "x";
        assert(!moc_service_era(e1, sizeof e1) && strchr(e1, '|') && e1[0] != '|' && !moc_service_era(e2, sizeof e2) && !strcmp(e1, e2));
        setenv("MOC_SERVICE_BOOT", "another-start", 1); assert(!moc_service_era(e2, sizeof e2) && !strncmp(e2, "another-start|", 14) && !strcmp(strchr(e1, '|'), strchr(e2, '|')));
        setenv("MOC_SERVICE_BOOT", "", 1); assert(moc_service_era(e2, sizeof e2) == 1 && !*e2); unsetenv("MOC_SERVICE_BOOT");
        assert(moc_service_era(small, sizeof small) == 1 && !*small && moc_service_era(small, 0) == 1); puts("PASS a text for this start of the device and this program");
    }
    assert(!moc_service_running(dir) && !moc_service_stop(dir));
    /* started by a process that ends at once, as the application that is swiped away */
    pid_t app = fork(); if (!app) { setsid(); int rc = moc_service_start(dir); if (rc) _exit(rc); rc = moc_service_start(dir); _exit(rc); }
    int s; waitpid(app, &s, 0); assert(WIFEXITED(s) && !WEXITSTATUS(s)); assert(until("up", 1)); nap(200);
    assert(count("up", &a) == 1 && alive(a) && moc_service_running(dir) && moc_service_current(dir)); puts("PASS outlives the application, one of it");
    kill(-app, SIGKILL); nap(100); assert(alive(a));
    double t = (double)time(NULL); ask("break"); assert(until("up", 2)); assert(count("up", &b) == 2 && b != a && gone(a) && (double)time(NULL) - t < 5); puts("PASS started again when it broke");
    snprintf(p, sizeof p, "%s/service.lock", dir); FILE *f = fopen(p, "r"); assert(f && fscanf(f, "%d", &boss) == 1); fclose(f);
    kill(boss, SIGKILL); assert(gone(b) && !moc_service_running(dir)); puts("PASS the service follows its keeper");
    assert(!moc_service_start(dir) && until("up", 3)); count("up", &a); ask("done"); assert(gone(a)); for (int i = 0; i < 100 && moc_service_running(dir); i++) nap(20); assert(!moc_service_running(dir)); nap(1500); assert(count("up", NULL) == 3); puts("PASS both end when it is not wanted any more");
    assert(!moc_service_start(dir) && until("up", 4)); count("up", &a); int terms = count("term", NULL); assert(!moc_service_stop(dir) && !moc_service_running(dir) && gone(a) && count("term", NULL) == terms + 1); puts("PASS stopped, the service was asked first");
    /* a new version: the running one goes over by itself; the application would end it */
    assert(!moc_service_start(dir) && until("up", 5)); count("up", &a); nap(1100); copy(argv[0], exe); assert(moc_service_running(dir) && !moc_service_current(dir));
    ask("again"); assert(until("up", 6)); count("up", &b); assert(b != a && gone(a) && moc_service_current(dir)); puts("PASS goes over to a new version");
    nap(1100); copy(argv[0], exe); assert(!moc_service_current(dir) && !moc_service_start(dir) && until("up", 7) && moc_service_current(dir) && gone(b)); count("up", &a); puts("PASS the application replaces an old one");
    /* an installer: the program is away for a moment, then the new one is written */
    unlink(exe); ask("break"); assert(gone(a)); nap(700); assert(moc_service_running(dir)); copy(argv[0], exe); assert(until("up", 8) && moc_service_current(dir)); count("up", &a); puts("PASS waits for a program that is being replaced");
    unlink(exe); ask("break"); assert(gone(a)); for (int i = 0; i < 400 && moc_service_running(dir); i++) nap(20); assert(!moc_service_running(dir)); puts("PASS ends when the program was removed");
    snprintf(line, sizeof line, "rm -r '%s'", dir); assert(!system(line)); puts("SERVICE OK"); return 0;
}

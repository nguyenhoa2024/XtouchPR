/* The line to the window process and the life of that process (iOS/ScriptUI.c), with this program in both roles: started again with --script-ui it plays the helper without a screen.
   cc -std=c11 -D_GNU_SOURCE -DMOC_UI_HELLO=1 -I iOS tests/scriptui.c iOS/ScriptUI.c -lpthread */
#include "ScriptUI.h"
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static void nap(int ms){ struct timespec t = {ms / 1000, (long)(ms % 1000) * 1000000}; nanosleep(&t, NULL); }
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }

/* ---------- the helper ---------- */
static void answer(uint32_t serial, const char *s){ moc_ui_answer(serial, 0, s, strlen(s)); }
static void *spin(void *unused){ (void)unused; for(volatile unsigned long n = 0;; n++) {} return NULL; }
typedef struct { uint32_t serial; int ms; } Later;
static void *later(void *p){ Later l = *(Later *)p; free(p); nap(l.ms); answer(l.serial, "late"); return NULL; }
static void helper_message(uint32_t serial, char *t, size_t n){
    const char *fake = getenv("FAKE");
    if(!strcmp(t, "hello")){
        moc_ui_step(1, "first"); moc_ui_step(2, "second");
        if(fake && !strcmp(fake, "refuse")){ moc_ui_answer(serial, 1, "step 7: no", 10); goto done; }
        if(fake && !strcmp(fake, "crash")){ moc_ui_note("NSException: bad"); signal(SIGSEGV, SIG_DFL); raise(SIGSEGV); }
        if(fake && !strcmp(fake, "silent")) goto done;
        answer(serial, "up");
    } else if(!strncmp(t, "echo:", 5)) moc_ui_answer(serial, 0, t + 5, n - 5);
    else if(!strcmp(t, "no")) moc_ui_answer(serial, 1, "because", 7);
    else if(!strcmp(t, "die")){ moc_ui_step(33, "death"); signal(SIGSEGV, SIG_DFL); raise(SIGSEGV); }
    else if(!strcmp(t, "exit")) _exit(7);
    else if(!strcmp(t, "freeze")) raise(SIGSTOP);
    else if(!strcmp(t, "busy")){ pthread_t p; for(int i = 0; i < 2; i++) pthread_create(&p, NULL, spin, NULL); answer(serial, "busy"); }
    else if(!strcmp(t, "junk")){ char b[64]; memset(b, 0xFF, sizeof b); if(write(MOC_UI_FD, b, sizeof b) < 0) _exit(9); }
    else if(!strcmp(t, "drip")){                                                    /* a frame in single bytes */
        uint32_t h[3] = {4, serial, 0}; char b[16]; memcpy(b, h, 12); memcpy(b + 12, "drip", 4);
        for(int i = 0; i < 16; i++){ if(write(MOC_UI_FD, b + i, 1) != 1) _exit(9); nap(3); }
    } else if(!strncmp(t, "later:", 6)){ Later *l = malloc(sizeof *l); l->serial = serial; l->ms = atoi(t + 6); pthread_t p; pthread_create(&p, NULL, later, l); pthread_detach(p); }
    else if(!strncmp(t, "events:", 7)){ char b[32]; for(int i = 0, k = atoi(t + 7); i < k; i++){ snprintf(b, sizeof b, "%d", i); moc_ui_answer(0, 0, b, strlen(b)); } answer(serial, "sent"); }
    else if(!strcmp(t, "pid")){ char b[32]; snprintf(b, sizeof b, "%d", (int)getpid()); answer(serial, b); }
    else if(!strcmp(t, "files")){ int open_ = 0; for(int fd = 4; fd < 200; fd++) if(fcntl(fd, F_GETFD) >= 0) open_++; char b[32]; snprintf(b, sizeof b, "%d", open_); answer(serial, b); }
    else if(serial) moc_ui_answer(serial, 1, "?", 1);
done:
    free(t);
}

/* ---------- the application ---------- */
static int bad; static atomic_int events, disorder;
#define CHECK(c) do { if(!(c)){ bad++; printf("FAIL line %d: %s\n", __LINE__, #c); } } while(0)
static void seen(const char *t, size_t n){ if(atoi(t) != atomic_load(&events) || strlen(t) != n) atomic_fetch_add(&disorder, 1); atomic_fetch_add(&events, 1); }
static char *hello(void){ return strdup("hello"); }
static int ask(const char *t, double seconds, char **a){ return moc_ui_ask(t, strlen(t), seconds, 0, NULL, NULL, a, NULL); }
static int alive(int pid){                                                          /* a process nobody has collected yet is gone too */
    char p[64], b[256] = ""; snprintf(p, sizeof p, "/proc/%d/stat", pid); FILE *f = fopen(p, "r"); if(!f) return 0;
    size_t n = fread(b, 1, sizeof b - 1, f); fclose(f); b[n] = 0; char *s = strrchr(b, ')'); return s && s[2] != 'Z';
}
static int gone_within(int pid, int ms){ for(int i = 0; i < ms / 10; i++){ if(!alive(pid)) return 1; nap(10); } return !alive(pid); }
static double stop_at; static int stop_now(void *ctx){ (void)ctx; return stop_at > 0 && now() >= stop_at; }
static void *many(void *argument){
    int id = (int)(intptr_t)argument;
    for(int i = 0; i < 400; i++){
        char t[64], *a = NULL; snprintf(t, sizeof t, "echo:%d-%d", id, i);
        if(ask(t, 10, &a) || !a || strcmp(a, t + 5)){ bad++; printf("FAIL thread %d message %d\n", id, i); }
        free(a);
    }
    return NULL;
}
static void *first(void *pid){ char *a = NULL; ask("pid", 10, &a); *(int *)pid = a ? atoi(a) : 0; free(a); return NULL; }
/* A second application process: starts a helper, tells its number, waits to be killed. "leak": a program it started has inherited its files. */
static int middle(int leak){
    int pid = 0; moc_ui_setup(seen, hello); first(&pid);
    if(leak){
        for(int fd = 3; fd < 100; fd++) (void)fcntl(fd, F_SETFD, 0);
        if(!fork()){ close(1); execlp("sleep", "sleep", "5", (char *)NULL); _exit(1); }
    }
    printf("%d\n", pid); fflush(stdout);
    char *a = NULL; if(leak < 0) ask("busy", 5, &a);
    for(;;) pause();
}
static void orphan(const char *self, const char *how){
    int p[2], pid = 0; if(pipe(p)) return;
    pid_t m = fork();
    if(!m){ dup2(p[1], 1); close(p[0]); execl(self, self, "--middle", how, (char *)NULL); _exit(1); }
    close(p[1]); FILE *f = fdopen(p[0], "r"); if(fscanf(f, "%d", &pid) != 1) pid = 0;
    CHECK(pid > 0 && alive(pid));
    nap(100); kill(m, SIGKILL); waitpid(m, NULL, 0); fclose(f);
    int gone = pid > 0 && gone_within(pid, 2000); if(!gone){ bad++; printf("FAIL the helper survived its application (%s)\n", how); if(pid > 0) kill(pid, SIGKILL); }
}

int main(int argc, char **argv){
    if(argc == 2 && !strcmp(argv[1], MOC_UI_ARGUMENT)){ if(moc_ui_serve(MOC_UI_FD, helper_message)) return 5; for(;;) pause(); }
    if(argc == 3 && !strcmp(argv[1], "--middle")) return middle(!strcmp(argv[2], "leak") ? 1 : !strcmp(argv[2], "busy") ? -1 : 0);
    setvbuf(stdout, NULL, _IOLBF, 0);
    moc_ui_setup(seen, hello); char *a = NULL, why[700]; size_t n = 0;

    /* nothing runs until the first question */
    CHECK(moc_ui_pid() == 0); CHECK(moc_ui_tell("x", 1) != 0); CHECK(moc_ui_ask("pid", 3, 5, MOC_UI_IF_UP, NULL, NULL, &a, NULL) == MOC_UI_GONE); CHECK(moc_ui_pid() == 0);
    /* several at once: one helper */
    pthread_t t[8]; int pids[8] = {0};
    for(int i = 0; i < 8; i++) pthread_create(&t[i], NULL, first, &pids[i]);
    for(int i = 0; i < 8; i++) pthread_join(t[i], NULL);
    for(int i = 0; i < 8; i++) CHECK(pids[i] > 0 && pids[i] == pids[0]);
    CHECK(moc_ui_pid() == pids[0]);
    CHECK(moc_ui_ask("pid", 3, 5, MOC_UI_IF_UP, NULL, NULL, &a, NULL) == MOC_UI_OK); free(a); CHECK(ask("files", 5, &a) == MOC_UI_OK && !strcmp(a, "0")); free(a);
    CHECK(ask("no", 5, &a) == MOC_UI_REFUSED && !strcmp(a, "because")); free(a);
    CHECK(ask("echo:", 5, &a) == MOC_UI_OK && *a == 0); free(a);
    CHECK(ask("drip", 5, &a) == MOC_UI_OK && !strcmp(a, "drip")); free(a);
    /* a picture of 24 MB there and back, zero bytes included */
    size_t big = 24u << 20; char *b = malloc(big + 5); memcpy(b, "echo:", 5); for(size_t i = 0; i < big; i++) b[i + 5] = (char)(i * 31 >> 3);
    CHECK(moc_ui_ask(b, big + 5, 30, 0, NULL, NULL, &a, &n) == MOC_UI_OK && n == big && !memcmp(a, b + 5, big)); free(a); free(b);
    for(int i = 0; i < 8; i++) pthread_create(&t[i], NULL, many, (void *)(intptr_t)i);
    for(int i = 0; i < 8; i++) pthread_join(t[i], NULL);
    /* its own messages arrive in order and before the answer */
    CHECK(ask("events:5000", 10, &a) == MOC_UI_OK && atomic_load(&events) == 5000 && atomic_load(&disorder) == 0); free(a);
    CHECK(moc_ui_tell("nothing", 7) == 0);
    /* limits: time, Stop; the late answer disturbs nobody */
    double s = now(); CHECK(ask("later:400", 0.15, &a) == MOC_UI_LATE && a == NULL); CHECK(now() - s < 0.35);
    CHECK(ask("echo:after", 5, &a) == MOC_UI_OK && !strcmp(a, "after")); free(a); nap(350);
    CHECK(ask("echo:again", 5, &a) == MOC_UI_OK && !strcmp(a, "again")); free(a);
    s = now(); stop_at = s + 0.2; CHECK(moc_ui_ask("later:3000", 10, 0, 0, stop_now, NULL, &a, NULL) == MOC_UI_STOPPED); CHECK(now() - s < 0.45);
    CHECK(moc_ui_ask("pid", 3, 0, 0, stop_now, NULL, &a, NULL) == MOC_UI_STOPPED); stop_at = 0;
    CHECK(moc_ui_pid() == pids[0]);
    /* it crashes, leaves, talks nonsense: the caller hears it, the next question gets a new one */
    CHECK(ask("die", 5, &a) == MOC_UI_GONE); moc_ui_why(why, sizeof why); CHECK(strstr(why, "signal 11") && strstr(why, "33 (death)"));
    CHECK(moc_ui_pid() == 0 && !alive(pids[0])); CHECK(waitpid(pids[0], NULL, WNOHANG) < 0 && errno == ECHILD);
    CHECK(ask("echo:new", 5, &a) == MOC_UI_OK && !strcmp(a, "new")); free(a); CHECK(moc_ui_pid() > 0 && moc_ui_pid() != pids[0]);
    CHECK(ask("exit", 5, &a) == MOC_UI_GONE); moc_ui_why(why, sizeof why); CHECK(strstr(why, "exit 7") != NULL);
    CHECK(ask("junk", 5, &a) == MOC_UI_GONE);
    /* `again`: a new helper is asked once, not for ever */
    CHECK(moc_ui_ask("exit", 4, 5, 1, NULL, NULL, &a, NULL) == MOC_UI_GONE);
    int pid; CHECK(ask("pid", 5, &a) == MOC_UI_OK); pid = atoi(a); free(a); kill(pid, SIGKILL);
    CHECK(moc_ui_ask("echo:x", 6, 5, 1, NULL, NULL, &a, NULL) == MOC_UI_OK && !strcmp(a, "x")); free(a);
    /* a frozen one and a busy one end too */
    pid = moc_ui_pid(); CHECK(ask("freeze", 0.2, &a) == MOC_UI_LATE); moc_ui_end(); CHECK(gone_within(pid, 1000));
    CHECK(ask("busy", 5, &a) == MOC_UI_OK); free(a); pid = moc_ui_pid(); moc_ui_end(); CHECK(gone_within(pid, 1000)); moc_ui_end(); moc_ui_end();
    CHECK(ask("echo:y", 5, &a) == MOC_UI_OK); free(a); moc_ui_end();
    for(int i = 0; i < 100 && moc_ui_pid(); i++) nap(10);
    /* it cannot start */
    setenv("FAKE", "refuse", 1); CHECK(ask("echo:z", 5, &a) == MOC_UI_NO_START && a == NULL); moc_ui_why(why, sizeof why); CHECK(!strcmp(why, "step 7: no")); CHECK(moc_ui_pid() == 0);
    setenv("FAKE", "crash", 1); CHECK(ask("echo:z", 5, &a) == MOC_UI_NO_START); moc_ui_why(why, sizeof why); CHECK(strstr(why, "signal 11, last step 2 (second), NSException: bad"));
    setenv("FAKE", "silent", 1); s = now(); CHECK(ask("echo:z", 5, &a) == MOC_UI_NO_START); CHECK(now() - s < MOC_UI_HELLO + 0.8); moc_ui_why(why, sizeof why); CHECK(strstr(why, "last step 2 (second)"));
    s = now(); stop_at = s + 0.2; CHECK(moc_ui_ask("echo:z", 6, 5, 1, stop_now, NULL, &a, NULL) == MOC_UI_STOPPED); CHECK(now() - s < 0.8); stop_at = 0;
    unsetenv("FAKE"); CHECK(ask("echo:back", 5, &a) == MOC_UI_OK && !strcmp(a, "back")); free(a);
    /* started by hand: nothing on the line */
    char cmd[2300]; snprintf(cmd, sizeof cmd, "'%s' %s 3</dev/null", argv[0], MOC_UI_ARGUMENT); int rc = system(cmd); CHECK(WIFEXITED(rc) && WEXITSTATUS(rc) == 5);
    /* no orphans */
    orphan(argv[0], "plain"); orphan(argv[0], "busy"); orphan(argv[0], "leak");
    puts(bad ? "SCRIPT UI FAILED" : "SCRIPT UI OK");
    return bad != 0;
}

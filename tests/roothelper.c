/* The root helper (iOS/RootHelper.c) and what the engine sends to it (Lua/mocroot.c, Lua/moctree.c), with this program in both roles: started again with --root-helper it is the helper.
   roothelper <own folder> [bench | script.lua …]. In a user namespace as uid 0 with every capability (tests/run-automation.sh) the engine gives its capabilities away while a helper gets them back
   at exec: then the system really refuses the engine what the helper may do. Deletes only what it has made (tests/hoststub.c ends the program otherwise). */
#define _GNU_SOURCE 1
#include "RootHelper.h"
#include "Bridge.h"
#include "mocroot.h"
#include <errno.h>
#include <dirent.h>
#include <fcntl.h>
#include <linux/capability.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include <utime.h>
extern int mp_open(const char *, int, mode_t), mp_stat(const char *, struct stat *), mp_mkdir(const char *, mode_t), mp_unlink(const char *), mp_chmod(const char *, mode_t);
static atomic_int g_stop; static char rec[65536]; static pthread_mutex_t rec_mu = PTHREAD_MUTEX_INITIALIZER;
int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
static int stop_question(void){ return atomic_load(&g_stop); }
void moc_host_log(const char *m){ pthread_mutex_lock(&rec_mu); strncat(rec, m, sizeof rec - strlen(rec) - 1); strncat(rec, "\n", sizeof rec - strlen(rec) - 1); pthread_mutex_unlock(&rec_mu); }
void moc_host_toast(const char *m){ (void)m; }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char *n,int d){ (void)n;(void)d; }
int  moc_host_screen_size(double *w,double *h){ *w=1; *h=1; return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){ (void)mb; FILE *f = fopen(p,"rb"); if(!f) return 1; fclose(f); *w = *h = 1; *r = calloc(1,4); return !*r; }      /* any file it can open is a picture of one pixel */
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;if(e)*e=NULL;*o=malloc(3);memcpy(*o,"PNG",3);*ol=3;return 0;}
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}

int moc_host_network(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *)){       /* sys.kill, as iOS/SystemHost.swift does it */
    (void)ctx; (void)cancelled; const char *p = strstr(spec, "\"pid\":"), *g = strstr(spec, "\"signal\":"); int pid = p ? atoi(p + 6) : 0, sig = g ? atoi(g + 9) : 0;
    if(strcmp(kind, "sys_kill") || pid < 2){ *out = strdup("{\"ok\":false,\"error\":\"not in this test\"}"); return 0; }
    *out = malloc(300); if(moc_root_kill(pid, sig)) snprintf(*out, 300, "{\"ok\":false,\"error\":\"%s\"}", strerror(errno)); else strcpy(*out, "{\"ok\":true}");
    return 0;
}

static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static void nap(int ms){ struct timespec t = {ms / 1000, (long)(ms % 1000) * 1000000}; nanosleep(&t, NULL); }
static int bad, apart;
#define CHECK(c) do { if(!(c)){ bad++; printf("FAIL line %d: %s (errno %d)\n", __LINE__, #c, errno); } } while(0)

/* ---------- "system" requests (iOS/RootSystem.c in the app) ---------- */
int moc_root_system(const char *op, const char *json, char **out){
    if(!strcmp(op, "echo")){ *out = strdup(json); return 0; }
    if(!strcmp(op, "die")) raise(SIGKILL);
    if(!strcmp(op, "long")){ for(int i = 0; i < 1000; i++){ if(moc_root_stopping()) return ECANCELED; nap(5); } return 0; }
    if(!strcmp(op, "count")){ static int n; *out = malloc(16); sprintf(*out, "%d", ++n); return 0; }
    return ENOTSUP;
}

static int up(void){ MocRootState s; moc_root_state(&s); return s.pid; }
static int wait_up(int ms){ for(int i = 0; i < ms && !up(); i++) nap(1); return up(); }
static int alive(int pid){ char p[64], b[256] = ""; snprintf(p, sizeof p, "/proc/%d/stat", pid); FILE *f = fopen(p, "r"); if(!f) return 0; size_t n = fread(b, 1, sizeof b - 1, f); fclose(f); b[n] = 0; char *s = strrchr(b, ')'); return s && s[2] != 'Z'; }
static int gone_within(int pid, int ms){ for(int i = 0; i < ms / 5; i++){ if(!alive(pid)) return 1; nap(5); } return !alive(pid); }
static int64_t id(void){ char t[200]; MocRootRequest q = {.op = MR_ID, .out = t, .room = sizeof t - 1}; return moc_root_do(&q) ? -9 : q.r; }
static void put_file(const char *p, const char *s){ FILE *f = fopen(p, "wb"); if(!f){ printf("cannot make %s: %s\n", p, strerror(errno)); exit(2); } fputs(s, f); fclose(f); }
static void drop_rights(void){                                                     /* from here on this process has no more rights than the owner of its files; a program it starts has them all again */
    struct __user_cap_header_struct h = {_LINUX_CAPABILITY_VERSION_3, 0}; struct __user_cap_data_struct d[2]; memset(d, 0, sizeof d);
    if(geteuid() || syscall(SYS_capget, &h, d) || !(d[0].permitted & 1u << CAP_DAC_OVERRIDE)) return;
    d[0].effective = d[1].effective = 0; apart = syscall(SYS_capset, &h, d) == 0;
}
static void *many(void *a){
    int k = (int)(intptr_t)a; struct stat s; char p[100]; snprintf(p, sizeof p, "many%d", k);
    for(int i = 0; i < 300; i++){ MocRootRequest q = {.op = MR_STAT, .p = i % 2 ? "/" : "/usr", .out = &s, .room = sizeof s, .exact = 1}; if(moc_root_do(&q) || q.r || !S_ISDIR(s.st_mode)){ bad++; printf("FAIL thread %d\n", k); break; } }
    return NULL;
}
typedef struct { int op; const char *p, *q; int rc; int64_t r; int e; double took; } Job;
static void *job(void *a){ Job *j = a; MocRootRequest q = {.op = j->op, .p = j->p, .q = j->q, .a = j->op == MR_MKDIR ? 0755 : -1, .b = -1}; double t = now(); j->rc = moc_root_do(&q); j->took = now() - t; j->r = q.r; j->e = q.e; return NULL; }
static int middle(int leak){                                                       /* an application that is killed: tells the number of its helper first */
    moc_root_begin(); int pid = wait_up(3000);
    if(leak){ for(int fd = 3; fd < 100; fd++) (void)fcntl(fd, F_SETFD, 0); if(!fork()){ close(1); execlp("sleep", "sleep", "3", (char *)NULL); _exit(1); } }
    printf("%d\n", pid); fflush(stdout); for(;;) pause();
}
static void orphan(const char *self, const char *how){
    int p[2], pid = 0; if(pipe(p)) return;
    pid_t m = fork(); if(!m){ dup2(p[1], 1); close(p[0]); execl(self, self, "--middle", how, (char *)NULL); _exit(1); }
    close(p[1]); FILE *f = fdopen(p[0], "r"); if(fscanf(f, "%d", &pid) != 1) pid = 0;
    CHECK(pid > 0 && alive(pid)); kill(m, SIGKILL); waitpid(m, NULL, 0); fclose(f);
    if(pid > 0 && !gone_within(pid, 1500)){ bad++; printf("FAIL the helper outlives its application (%s)\n", how); }
}

/* ---------- life ---------- */
static void life(const char *self){
    MocRootState s; moc_root_state(&s); CHECK(s.pid == 0 && s.starts == 0 && s.uid == -1);
    double t = now(); moc_root_begin(); CHECK(now() - t < 0.02);                    /* nobody waits for the start */
    CHECK(wait_up(3000)); moc_root_state(&s); int first = s.pid; CHECK(s.uid == (int)geteuid() && s.starts == 1 && s.error == 0);
    printf("start: %.1f ms\n", (now() - t) * 1000);
    CHECK(id() == geteuid()); moc_root_begin(); nap(20); CHECK(up() == first);      /* one per application */
    pthread_t th[8]; for(int i = 0; i < 8; i++) pthread_create(&th[i], NULL, many, (void *)(intptr_t)i);
    for(int i = 0; i < 8; i++) pthread_join(th[i], NULL);
    char p[64]; snprintf(p, sizeof p, "/proc/%d/fd", first); DIR *d = opendir(p); int fds = 0; if(d){ while(readdir(d)) fds++; closedir(d); CHECK(fds == 6); }      /* ".", "..", 0, 1, 2 and the line */
    /* started by hand it does nothing */
    pid_t hand = fork(); if(!hand){ close(MOC_ROOT_FD); execl(self, self, MOC_ROOT_ARGUMENT, (char *)NULL); _exit(9); }
    int st = 0; waitpid(hand, &st, 0); CHECK(WIFEXITED(st) && WEXITSTATUS(st) == 3);
    /* dies while nothing is asked: the next one is there before anybody needs it */
    kill(first, SIGKILL); t = now(); while(up() == first || !up()){ if(now() - t > 3) break; nap(1); }
    moc_root_state(&s); CHECK(s.pid && s.pid != first && s.starts == 2); printf("again after a crash: %.1f ms\n", (now() - t) * 1000);
    /* dies before it has begun with a request: that is repeated, once */
    int pid = up(); kill(pid, SIGSTOP); pthread_t j; Job a = {.op = MR_MKDIR, .p = "/never", .rc = 9}; char cwd[2048], made[2100]; CHECK(getcwd(cwd, sizeof cwd) != NULL); snprintf(made, sizeof made, "%s/once", cwd); a.p = made;
    pthread_create(&j, NULL, job, &a); nap(80); kill(pid, SIGKILL); pthread_join(j, NULL); CHECK(a.rc == 0 && a.r == 0); struct stat st_; CHECK(stat(made, &st_) == 0 && rmdir(made) == 0); CHECK(id() == geteuid());
    /* dies in the middle: an error, not a second run */
    char *out = NULL; nap(20); int starts; moc_root_state(&s); starts = s.starts; CHECK(moc_root_call("system", "{\"op\": \"die\"}", &out) == EIO && !out);
    nap(200); moc_root_state(&s); CHECK(s.starts == starts + 1 && s.pid > 0);
    MocRootRequest self_ = {.op = MR_KILL, .a = s.pid, .b = SIGKILL}; pid = s.pid; CHECK(moc_root_do(&self_) == 0 && self_.r == 0); CHECK(gone_within(pid, 1000)); nap(100); CHECK(up() && up() != pid);      /* it ends itself: that worked */
    MocRootRequest nobody = {.op = MR_KILL, .a = 999999, .b = 0}; CHECK(moc_root_do(&nobody) == 0 && nobody.r == -1 && nobody.e == ESRCH);
    CHECK(moc_root_call("system", "{\"op\":\"echo\",\"x\":\"é\"}", &out) == 0 && out && !strcmp(out, "{\"op\":\"echo\",\"x\":\"é\"}")); free(out);
    CHECK(moc_root_call("system", "{\"op\":\"what\"}", &out) == ENOTSUP && !out); CHECK(moc_root_call("other", "{}", &out) == ENOSYS);
    size_t big = 3 << 20; char *j_ = malloc(big + 40); int k = sprintf(j_, "{\"op\":\"echo\",\"x\":\""); memset(j_ + k, 'y', big); strcpy(j_ + k + big, "\"}");
    CHECK(moc_root_call("system", j_, &out) == 0 && out && !strcmp(out, j_)); free(out); free(j_);
    char toolong[9000]; memset(toolong, 'a', sizeof toolong); *toolong = '/'; toolong[8999] = 0; MocRootRequest q = {.op = MR_STAT, .p = toolong}; CHECK(moc_root_do(&q) == 0 && q.r == -1 && q.e == ENAMETOOLONG); CHECK(id() == geteuid());
    MocRootRequest rel = {.op = MR_UNLINK, .p = "relative"}; CHECK(moc_root_do(&rel) == 0 && rel.r == -1 && rel.e == EINVAL); MocRootRequest none = {.op = MR_RENAME, .p = "/tmp/x"}; CHECK(moc_root_do(&none) == 0 && none.r == -1 && none.e == EINVAL);
    MocRootRequest unknown = {.op = 777, .p = "/tmp"}; CHECK(moc_root_do(&unknown) == 0 && unknown.r == -1 && unknown.e == ENOSYS);
    /* a forked child of the application does not talk on its line */
    pid_t c = fork(); if(!c) _exit(id() == -9 ? 0 : 1);
    waitpid(c, &st, 0); CHECK(WIFEXITED(st) && WEXITSTATUS(st) == 0); CHECK(id() == geteuid());
    orphan(self, "plain"); orphan(self, "leak");
}
/* ---------- Stop ---------- */
static void *press(void *ms){ nap((int)(intptr_t)ms); atomic_store(&g_stop, 1); return NULL; }
static void stops(void){
    char cwd[2048], from[2100], to[2100]; CHECK(getcwd(cwd, sizeof cwd) != NULL); snprintf(from, sizeof from, "%s/big", cwd); snprintf(to, sizeof to, "%s/copy", cwd);
    int fd = open(from, O_WRONLY | O_CREAT | O_TRUNC, 0600); CHECK(fd >= 0 && ftruncate(fd, (off_t)6 << 30) == 0); close(fd);
    pthread_t t; struct { const char *name; int op; const char *p, *q; } what[] = {{"copy", MR_COPY_FILE, from, to}, {"copy tree", MR_TREE_COPY, from, to}, {"list", MR_TREE_LIST, "/usr/share", NULL}, {"call", MR_CALL, "system", "{\"op\":\"long\"}"}};
    for(size_t i = 0; i < sizeof what / sizeof *what; i++){
        MocRootRequest q = {.op = what[i].op, .p = what[i].p, .q = what[i].q, .a = what[i].op == MR_TREE_LIST ? 0 : -1, .b = -1}; double b = now(); pthread_create(&t, NULL, press, (void *)(intptr_t)(what[i].op == MR_TREE_LIST ? 5 : 100));
        int rc = moc_root_do(&q); double took = now() - b; pthread_join(t, NULL); atomic_store(&g_stop, 0); struct stat s;
        int e = q.op == MR_CALL ? (int)q.r : q.r == -1 ? q.e : 0;
        printf("Stop %-10s %4.0f ms after the press\n", what[i].name, (took - (what[i].op == MR_TREE_LIST ? 0.005 : 0.1)) * 1000); CHECK(rc == 0 && (e == ECANCELED || (q.op == MR_TREE_LIST && !e)) && took < 0.5);                                 /* 0.1 s before the press; a loaded machine is slow, the printed numbers count */ if(q.q == to) CHECK(stat(to, &s) != 0);
    }
    unlink(from); CHECK(id() == geteuid());
}

/* ---------- whole folders ---------- */
static char seen[4096]; static int names(void *ctx, const void *data, size_t n){ (void)ctx; for(size_t i = 0; i < n; ){ MocEntry e; memcpy(&e, (const char *)data + i, sizeof e); strcat(seen, (const char *)data + i + sizeof e); strcat(seen, S_ISDIR(e.mode) ? "/ " : " "); i += MOC_ENTRY_STEP(e.length); } return 0; }
static void trees(void){
    MocTree t = {0}; struct stat s; char deep[8000] = "t/deep", b[64];
    CHECK(mkdir("t", 0755) == 0 && mkdir("t/a", 0755) == 0 && mkdir("t/a/b", 0555) == 0 && mkdir("outside", 0755) == 0); put_file("outside/keep", "keep"); put_file("t/f", "hello"); put_file("t/a/g", "g");
    CHECK(symlink("../outside", "t/link") == 0 && symlink("nowhere", "t/a/dangling") == 0); chmod("t/f", 0640);
    CHECK(moc_tree_list("t", 0, names, NULL, &t) == 0 && strstr(seen, "a/ ") && strstr(seen, "a/b/ ") && strstr(seen, "a/g ") && strstr(seen, "link ") && !strstr(seen, "keep") && strstr(seen, "a/ ") < strstr(seen, "a/g ")); *seen = 0;
    CHECK(moc_tree_list("t", 1, names, NULL, &t) == 0 && !strstr(seen, "a/g") && strstr(seen, "f ")); *seen = 0;
    CHECK(moc_tree_copy("t", "c", (uid_t)-1, (gid_t)-1, &t) == 0); CHECK(lstat("c/link", &s) == 0 && S_ISLNK(s.st_mode)); CHECK(stat("c/f", &s) == 0 && (s.st_mode & 0777) == 0640 && s.st_size == 5); CHECK(stat("c/a/b", &s) == 0 && (s.st_mode & 0777) == 0555); { struct stat o; CHECK(stat("t/f", &o) == 0 && stat("c/f", &s) == 0 && o.st_mtime == s.st_mtime); CHECK(stat("t/a", &o) == 0 && stat("c/a", &s) == 0 && o.st_mtime == s.st_mtime && o.st_atime == s.st_atime); }
    CHECK(moc_tree_copy("t", "c", (uid_t)-1, (gid_t)-1, &t) == EEXIST); CHECK(stat("c/f", &s) == 0); CHECK(moc_tree_copy("none", "d", (uid_t)-1, (gid_t)-1, &t) == ENOENT);
    /* into itself: refused before anything is made; a neighbour whose name begins alike is another folder */
    CHECK(moc_tree_copy("t", "t/in", (uid_t)-1, (gid_t)-1, &t) == EINVAL && lstat("t/in", &s) != 0); CHECK(moc_tree_copy("t", "t/a/in", (uid_t)-1, (gid_t)-1, &t) == EINVAL && lstat("t/a/in", &s) != 0);
    CHECK(moc_tree_copy("t/a", "t/a2", (uid_t)-1, (gid_t)-1, &t) == 0 && stat("t/a2/g", &s) == 0 && moc_tree_remove("t/a2", 0, &t) == 0);
    CHECK(moc_tree_attr("c", MOC_TREE_MODE, 0600, 0, 0, &t) == 0 && stat("c", &s) == 0 && (s.st_mode & 0777) == 0600); CHECK(moc_tree_attr("c", MOC_TREE_MODE, 0700, 0, 0, &t) == 0 && stat("c/a/g", &s) == 0 && (s.st_mode & 0777) == 0700); CHECK(stat("outside/keep", &s) == 0 && (s.st_mode & 0777) != 0700);
    CHECK(moc_copy_file("t/f", "outside/keep2", (uid_t)-1, (gid_t)-1, &t) == 0 && moc_copy_file("t/a/g", "outside/keep2", (uid_t)-1, (gid_t)-1, &t) == 0 && stat("outside/keep2", &s) == 0 && s.st_size == 1); CHECK(moc_copy_file("t/a", "outside/x", (uid_t)-1, (gid_t)-1, &t) == EISDIR);
    /* removing: links are removed, not followed; "." and ".." are no names; what is inside only */
    CHECK(moc_tree_remove("c/.", 0, &t) == EINVAL && moc_tree_remove("c/a/..", 0, &t) == EINVAL && stat("c/f", &s) == 0); CHECK(moc_tree_remove("none", 0, &t) == ENOENT);
    CHECK(moc_tree_remove("c/link", 0, &t) == 0 && stat("outside/keep", &s) == 0); CHECK(moc_tree_remove("c", 1, &t) == 0 && stat("c", &s) == 0 && rmdir("c") == 0); CHECK(moc_tree_remove("t/f", 1, &t) == ENOTDIR);
    /* deep, with few descriptors */
    int top = open(".", O_RDONLY), depth = 0; CHECK(mkdir("t/deep", 0755) == 0 && chdir("t/deep") == 0);
    for(; depth < 600; depth++){ snprintf(b, sizeof b, "d%d", depth); if(mkdir(b, 0755) || chdir(b)) break; }
    CHECK(depth == 600); CHECK(fchdir(top) == 0); close(top); (void)deep;
    struct rlimit r, few; getrlimit(RLIMIT_NOFILE, &r); few = r; few.rlim_cur = 24; setrlimit(RLIMIT_NOFILE, &few); CHECK(moc_tree_copy("t", "t2", (uid_t)-1, (gid_t)-1, &t) == 0 && moc_tree_remove("t2", 0, &t) == 0); setrlimit(RLIMIT_NOFILE, &r);
    CHECK(moc_tree_remove("t", 0, &t) == 0 && lstat("t", &s) != 0 && stat("outside/keep", &s) == 0); CHECK(moc_tree_remove("outside", 0, &t) == 0);
    /* an error names the entry */
    if(apart){ mkdir("e", 0755); mkdir("e/in", 0755); put_file("e/in/f", ""); chmod("e/in", 0500); CHECK(moc_tree_remove("e", 0, &t) == EACCES && !strcmp(t.at, "in/f")); chmod("e/in", 0700); CHECK(moc_tree_remove("e", 0, &t) == 0); }
}

/* What the app's own file list gets back: inside its home folder only, never through a link. */
static void take(void){
    char h[2048], p[2200]; CHECK(getcwd(h, sizeof h) != NULL); strcat(h, "/home"); mkdir("home", 0755); mkdir("home/a", 0755); put_file("home/a/f", ""); mkdir("else", 0755); put_file("else/f", ""); CHECK(symlink("../else", "home/out") == 0);
    snprintf(p, sizeof p, "%s/a/f", h); CHECK(moc_fs_take(p, h) == 1); snprintf(p, sizeof p, "%s//a/", h); CHECK(moc_fs_take(p, h) == 1); snprintf(p, sizeof p, "%s/a/none", h); CHECK(moc_fs_take(p, h) == 0);
    CHECK(moc_fs_take(h, h) == 0 && moc_fs_take("/etc/hostname", h) == 0 && moc_fs_take("a/f", h) == 0); snprintf(p, sizeof p, "%s/out/f", h); CHECK(moc_fs_take(p, h) == 0); snprintf(p, sizeof p, "%s/../else/f", h); CHECK(moc_fs_take(p, h) == 0); snprintf(p, sizeof p, "%s-2/f", h); CHECK(moc_fs_take(p, h) == 0);
    unlink("home/out"); unlink("home/a/f"); rmdir("home/a"); rmdir("home"); unlink("else/f"); CHECK(rmdir("else") == 0);
}

/* ---------- scripts ---------- */
static int script(const char *file){
    static char code[262145], out[4096]; char full[4096 + 300]; FILE *f = fopen(file, "rb"); if(!f){ printf("no %s\n", file); return 1; }
    size_t n = fread(code, 1, sizeof code - 1, f); fclose(f); code[n] = 0; rec[0] = 0; char cwd[2048]; if(!getcwd(cwd, sizeof cwd)) return 1;
    snprintf(full, sizeof full, "%s", cwd); setenv("ROOT_TEST", full, 1); setenv("ROOT_APART", apart ? "1" : "", 1);
    double t = now(); int rc = moc_auto_run(code, out, sizeof out); const char *name = strrchr(file, '/'); name = name ? name + 1 : file;
    if(rc || !strstr(rec, "ROOT SCRIPT OK")){ printf("FAIL %s: rc %d %s\n%s", name, rc, out, rec); return 1; }
    printf("ok %s (%.0f ms)\n", name, (now() - t) * 1000); return 0;
}

/* ---------- numbers ---------- */
static void per(const char *name, int n, double t){ printf("%-44s %8.2f us each\n", name, (now() - t) / n * 1e6); }
static void bench(void){
    struct stat s; int n = 20000, fd; double t; MocTree tr = {0}; char p[200]; mkdir("open", 0755); put_file("open/f", "x"); mkdir("shut", 0755); put_file("shut/f", "x"); mkdir("w", 0755); CHECK(chdir("w") == 0);
    for(int i = 0; i < 2000; i++){ snprintf(p, sizeof p, "../shut/n%04d", i); put_file(p, "0123456789"); snprintf(p, sizeof p, "../open/n%04d", i); put_file(p, "0123456789"); } CHECK(chdir("..") == 0);
    if(!apart){ printf("no user namespace: nothing to measure\n"); return; }
    chmod("shut", 0); moc_root_begin(); wait_up(3000);
    t = now(); for(int i = 0; i < n; i++) stat("open/f", &s); per("stat, system call", n, t);
    t = now(); for(int i = 0; i < n; i++) mp_stat("open/f", &s); per("stat, allowed, through the wrapper", n, t);
    t = now(); for(int i = 0; i < n; i++) CHECK(stat("shut/f", &s) == -1); per("stat, refused, system call", n, t);
    t = now(); for(int i = 0; i < n; i++) CHECK(mp_stat("shut/f", &s) == 0); per("stat, refused, by the helper", n, t);
    t = now(); for(int i = 0; i < n; i++){ fd = mp_open("open/f", O_RDONLY, 0); close(fd); } per("open + close, allowed", n, t);
    t = now(); for(int i = 0; i < n; i++){ fd = mp_open("shut/f", O_RDONLY, 0); CHECK(fd >= 0); close(fd); } per("open + close, refused, by the helper", n, t);
    char *r; size_t k; t = now(); CHECK(moc_fs_list("shut", 0, 100000, &r, &k) == 0); per("list with sizes, 2001 entries, one request", 2001, t); free(r);
    t = now(); for(int i = 0; i < 2000; i++){ snprintf(p, sizeof p, "shut/n%04d", i); mp_stat(p, &s); } per("the same entries, one request each", 2000, t);
    t = now(); CHECK(moc_fs_copy("open", "shut/copy", 0) == 0); per("copy 2001 files into it, one request", 2001, t);
    t = now(); CHECK(moc_fs_copy("open", "copy", 0) == 0); per("copy 2001 files, allowed", 2001, t);
    t = now(); CHECK(moc_fs_remove("shut/copy", 0, NULL) == 0); per("remove 2001 files, one request", 2001, t); t = now(); CHECK(moc_fs_remove("copy", 0, NULL) == 0); per("remove 2001 files, allowed", 2001, t);
    int out = open("big", O_WRONLY | O_CREAT, 0600); char *m = malloc(1 << 20); memset(m, 7, 1 << 20); for(int i = 0; i < 256; i++) if(write(out, m, 1 << 20) < 0) break;
    close(out); free(m); t = now(); CHECK(moc_fs_copy("big", "shut/big", 1) == 0); printf("%-44s %8.0f MB/s\n", "copy of 256 MB by the helper", 256 / (now() - t)); t = now(); CHECK(moc_fs_copy("big", "big2", 1) == 0); printf("%-44s %8.0f MB/s\n", "copy of 256 MB, allowed", 256 / (now() - t));
    mp_chmod("shut", 0700); CHECK(moc_tree_remove("shut", 0, &tr) == 0 && moc_tree_remove("open", 0, &tr) == 0); unlink("big"); unlink("big2"); rmdir("w");
}

int main(int argc, char **argv){
    if(argc == 2 && !strcmp(argv[1], MOC_ROOT_ARGUMENT)) return moc_root_main();
    if(argc == 3 && !strcmp(argv[1], "--middle")) return middle(!strcmp(argv[2], "leak"));
    if(argc < 2){ printf("usage: roothelper <folder> [bench | script.lua …]\n"); return 2; }
    char self[2048], *files[32]; int nf = 0; ssize_t n = readlink("/proc/self/exe", self, sizeof self - 1); if(n <= 0) return 2;
    self[n] = 0; for(int i = 2; i < argc && nf < 32; i++) { static char full[32][4097]; files[nf] = !strcmp(argv[i], "bench") ? argv[i] : realpath(argv[i], full[nf]); nf++; }
    setvbuf(stdout, NULL, _IOLBF, 0); if(chdir(argv[1])) return 2;
    drop_rights(); moc_fs_stop = stop_question;
    if(nf && files[0] && !strcmp(files[0], "bench")){ bench(); return bad != 0; }
    life(self); trees(); take(); stops();
    int before = up(); for(int i = 0; i < nf; i++){ bad += files[i] ? script(files[i]) : 1; if(!i) CHECK(up() == before); }        /* it stays between scripts */
    CHECK(wait_up(500) > 0);
    printf(bad ? "ROOT HELPER FAIL (%d)\n" : "ROOT HELPER OK\n", bad); return bad != 0;
}

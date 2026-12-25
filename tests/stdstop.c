/* stdstop.c: Stop reaches every waiting call of Lua/compat/std*, and a script leaves the process as it found it. Every run has a time limit: a hang fails instead of blocking the build. */
#define _GNU_SOURCE 1
#include <errno.h>
#include <fcntl.h>
#include <locale.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include "Bridge.h"
static atomic_int g_stop, g_done, g_armed; static char rec[8192]; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
int  moc_host_should_stop(void){ return atomic_load(&g_stop); }
void moc_host_log(const char *m){ pthread_mutex_lock(&mu); strncat(rec, m, sizeof rec - strlen(rec) - 1); strncat(rec, "\n", sizeof rec - strlen(rec) - 1); pthread_mutex_unlock(&mu); if(!strcmp(m, "ARM")) atomic_store(&g_armed, 1); }
void moc_host_toast(const char *m){ (void)m; }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char *n,int d){ (void)n;(void)d; }
int  moc_host_screen_size(double *w,double *h){ *w=1; *h=1; return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}
static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static const char *g_code; static char g_out[1024]; static int g_rc, bad = 0;
static void *worker(void *a){ (void)a; g_rc = moc_auto_run(g_code, g_out, sizeof g_out); atomic_store(&g_done, 1); return NULL; }
/* Returns the time from Stop to the end of the script, or of the whole run when `stop` is 0. */
static double run(const char *name, const char *code, int stop){
    pthread_t t; rec[0] = g_out[0] = 0; g_code = code; atomic_store(&g_stop, 0); atomic_store(&g_done, 0); atomic_store(&g_armed, 0);
    pthread_create(&t, NULL, worker, NULL); double t0 = now(), from = t0;
    if(stop){ while(!atomic_load(&g_armed) && !atomic_load(&g_done) && now() - t0 < 10) usleep(1000); usleep(60000); from = now(); atomic_store(&g_stop, 1); }
    while(!atomic_load(&g_done)){ if(now() - from > 15){ printf("HANGS %s\nSTDSTOP FAIL\n", name); fflush(stdout); _exit(1); } usleep(500); }
    double d = now() - from; pthread_join(t, NULL); atomic_store(&g_stop, 0); return d;
}
static void stops(const char *name, const char *code){
    double d = run(name, code, 1); int ok = d < 0.4 && atomic_load(&g_armed) && g_rc != 0 && !strstr(rec, "AFTER");
    printf("%s %-28s %4.0f ms%s%s\n", ok ? "ok  " : "FAIL", name, d * 1000, ok ? "" : " rc/out: ", ok ? "" : g_out); if(!ok) bad++;
}
static void check(const char *name, int ok){ printf("%s %s\n", ok ? "ok  " : "FAIL", name); if(!ok) bad++; }
int main(int argc, char **argv){
    if(argc < 2 || chdir(argv[1])){ fprintf(stderr, "usage: stdstop <folder>\n"); return 2; }
    stops("os.execute", "sys.log('ARM') os.execute('sleep 20') sys.log('AFTER')");
    stops("os.run", "sys.log('ARM') os.run('sleep 20') sys.log('AFTER')");
    stops("io.popen read", "local f = io.popen('sleep 20') sys.log('ARM') f:read('a') sys.log('AFTER')");
    stops("io.popen close", "local f = io.popen('sleep 20', 'w') sys.log('ARM') f:close() for i = 1, 1e7 do end sys.log('AFTER')");
    stops("dpopen read", "local p = dpopen.open('sleep 20') sys.log('ARM') p:read('l') sys.log('AFTER')");
    stops("sys.task wait", "local t = sys.task('/bin/sleep', '20') t:launch() sys.log('ARM') t:wait_until_exit() sys.log('AFTER')");
    stops("built-in shell sleep", "os.setenv('MOC_NO_SHELL', '1') sys.log('ARM') os.execute('sleep 20') sys.log('AFTER')");
    stops("built-in shell loop", "os.setenv('MOC_NO_SHELL', '1') sys.log('ARM') os.execute('while true; do true; done') sys.log('AFTER')");
    stops("posix.sleep", "local p = require 'posix' sys.log('ARM') p.sleep(20) sys.log('AFTER')");
    stops("posix.nanosleep", "local p = require 'posix.time' sys.log('ARM') p.nanosleep { tv_sec = 20, tv_nsec = 0 } sys.log('AFTER')");
    stops("posix.poll", "local p = require 'posix' local r = p.pipe() sys.log('ARM') p.rpoll(r, -1) sys.log('AFTER')");
    stops("posix.read", "local p = require 'posix' local r = p.pipe() sys.log('ARM') p.read(r, 1) sys.log('AFTER')");
    stops("posix.write (full pipe)", "local p = require 'posix' local r, w = p.pipe() local s = ('x'):rep(65536) sys.log('ARM') while true do p.write(w, s) end");
    stops("posix.recv", "local p = require 'posix' local a, b = p.socketpair(p.AF_UNIX, p.SOCK_STREAM, 0) sys.log('ARM') p.recv(a, 1) sys.log('AFTER')");
    stops("posix.accept", "local p = require 'posix' local s = p.socket(p.AF_UNIX, p.SOCK_STREAM, 0) assert(p.bind(s, { family = p.AF_UNIX, path = 'sock' })) p.listen(s, 1) sys.log('ARM') p.accept(s) sys.log('AFTER')");
    stops("posix.wait", "local p = require 'posix' local k = p.fork() if k == 0 then p.sleep(20) p._exit(0) end sys.log('ARM') p.wait(k) sys.log('AFTER')");
    stops("posix.spawn", "local p = require 'posix' sys.log('ARM') p.spawn { 'sleep', '20' } sys.log('AFTER')");
    stops("spin_lock", "local p = require('posix') local b = io.tmpfile() local l = debug.upvalueid(function() return p end, 1) sys.log('ARM') while true do thread.sleep(1) end");
    stops("signal handler loop", "sys.signal(10, function() sys.log('ARM') while true do end end) require('posix').raise(10) sys.log('AFTER')");
    stops("debug.sethook loop", "debug.sethook(function() end, 'l') sys.log('ARM') while true do local x = 1 end");
    stops("maxline_pcall", "sys.log('ARM') maxline_pcall(1 << 60, function() while true do end end) sys.log('AFTER')");
    check("no child is left after Stop", waitpid(-1, NULL, WNOHANG) == -1 && errno == ECHILD);
    /* What a script changes in the process is put back. */
    struct sigaction before, after; struct rlimit r0, r1; mode_t m0 = umask(022); umask(m0); sigaction(SIGUSR1, NULL, &before); getrlimit(RLIMIT_NOFILE, &r0); char cwd0[4096], cwd1[4096]; if(!getcwd(cwd0, sizeof cwd0)) return 2;
    setenv("STD_KEEP", "old", 1);
    int left_open = 0; for(int fd = 3; fd < 256; fd++) left_open += fcntl(fd, F_GETFD) != -1;
    run("changes", "local p = require 'posix' os.setenv('STD_KEEP', 'new') os.setenv('STD_NEW', '1') sys.signal(10, function() end) require('posix.sys.stat').umask(63) p.chdir('/') lfs.chdir('/usr') require('posix.sys.resource').setrlimit(p.RLIMIT_NOFILE, { rlim_cur = 64, rlim_max = select(2, p.getrlimit('nofile')) }) p.alarm(100) os.setlocale('C.UTF-8') io.popen('sleep 20')", 0);
    check("the script itself ran", g_rc == 0); if(g_rc) printf("     %s\n", g_out);
    sigaction(SIGUSR1, NULL, &after); getrlimit(RLIMIT_NOFILE, &r1); mode_t m1 = umask(022); umask(m1); if(!getcwd(cwd1, sizeof cwd1)) return 2;
    check("environment", !strcmp(getenv("STD_KEEP"), "old") && !getenv("STD_NEW")); check("signal handler", before.sa_handler == after.sa_handler); check("umask", m0 == m1); check("limits", r0.rlim_cur == r1.rlim_cur); check("folder", !strcmp(cwd0, cwd1)); check("alarm", alarm(0) == 0); check("locale", !strcmp(setlocale(LC_ALL, NULL), "C"));
    check("no child is left after the end", waitpid(-1, NULL, WNOHANG) == -1 && errno == ECHILD);
    /* Raw descriptors go with the script; a number that is another file by now is left alone. */
    run("descriptors", "local p = require 'posix' for i = 1, 5 do p.open('/dev/null', p.O_RDONLY) p.pipe() p.socketpair(p.AF_UNIX, p.SOCK_STREAM, 0) p.dup(1) p.mkstemp('fdXXXXXX') end "
        "s = p.socket(p.AF_INET, p.SOCK_STREAM, 0) assert(p.bind(s, { family = p.AF_INET, addr = '127.0.0.1', port = 0 })) local f = p.fdopen(p.open('kept', p.O_CREAT + p.O_RDWR, 'rw-r--r--'), 'w') f:write('x') "
        "setmetatable({}, { __gc = function() assert(p.write(s, '') ~= nil or true) p.close(s) end })", 0);
    { int n = 0, a = open("/dev/null", O_RDONLY); check("the script with descriptors ran", g_rc == 0); if(g_rc) printf("     %s\n", g_out); for(int fd = 3; fd < 256; fd++) if(fd != a && fcntl(fd, F_GETFD) != -1) n++; check("no descriptor is left", n == left_open); close(a); }
    /* Ending the "process" ends the script only. */
    static const char *const ends[] = {"require('posix')._exit(3)", "require('posix').abort()", "local p = require 'posix' p.raise(p.SIGTERM)", "local p = require 'posix' p.kill(require('posix.unistd').getpid(), 9)", "sys.kill(sys.getpid(), 9)", "sys.kill(tostring(sys.getpid()), '9')", "sys.kill(sys.getpid() + 0.0, 15)", "os.setenv('MOC_NO_SHELL', '1') os.execute('kill -9 ' .. sys.getpid())", "require('posix').execp('true', {})", "require('posix').alarm(1) while true do sys.msleep(5) end", "lua_exit()", "thread.exit()", "pcall(require('posix')._exit, 1)"};
    for(size_t i = 0; i < sizeof ends / sizeof *ends; i++){ char c[300]; snprintf(c, sizeof c, "%s sys.log('AFTER')", ends[i]); run(ends[i], c, 0); check(ends[i], g_rc == 0 && !strstr(rec, "AFTER")); }
    /* The shell that names itself ends alone, as a program of its own would: the script goes on with the signal as the result. */
    run("kill $$", "os.setenv('MOC_NO_SHELL', '1') local ok, how, n = os.execute('kill -9 $$') sys.log(tostring(ok) .. how .. n) ok, how, n = os.execute('echo $$ > /dev/null; kill -15 ' .. sys.getpid()) sys.log(tostring(ok) .. how .. n)", 0);
    check("kill $$ ends the shell only", g_rc == 0 && !strcmp(rec, "falsesignal9\nfalsesignal15\n"));
    /* A child that runs to the end of the script must not come back into this program. */
    run("fork without _exit", "local k = require('posix').fork() if k ~= 0 then require('posix').wait(k) sys.log('PARENT') end", 0); check("fork without _exit", g_rc == 0 && !strcmp(rec, "PARENT\n"));
    puts(bad ? "STDSTOP FAIL" : "STDSTOP OK"); return bad != 0;
}

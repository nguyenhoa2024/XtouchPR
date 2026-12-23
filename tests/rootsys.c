/* iOS/RootSystem.c and RootJobs.c on a folder of its own: message format, argument handling, the process per call, jobs that end and come back, the data folder of an application, a keychain
   database made here, the identifiers file, the canvas file. Nothing outside the given folder is changed. Run it in tests/box.sh. This program is also the root process and the job's program. */
#define _GNU_SOURCE 1
#include "../iOS/RootSystem.h"
#include "../iOS/RootHelper.h"
#include "../iOS/MiniJson.h"
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static int bad, count; static char *answer; static volatile int stop_flag;
int moc_host_should_stop(void) { return stop_flag; }
#define CHECK(x) do { count++; if (!(x)) { bad++; printf("FAIL line %d: %s\n  %s\n", __LINE__, #x, answer ? answer : "-"); } } while (0)
static void nap(int ms) { struct timespec t = {ms / 1000, ms % 1000 * 1000000L}; nanosleep(&t, NULL); }
static char base[4200];
static int call(const char *op, const char *json) { free(answer); return moc_rs_call(op, json, &answer, moc_host_should_stop); }
static int direct(const char *op, const char *json) { free(answer); return moc_root_system(op, json, &answer); }
static long num(const char *key) { return (long)mj_number(answer, key, -999); }
static int says(const char *s) { return answer && strstr(answer, s) != NULL; }
static char *in(const char *rel) { static char b[8][5000]; static int i; i = (i + 1) % 8; snprintf(b[i], sizeof b[i], "%s%s", base, rel); return b[i]; }
static void put(const char *path, const char *text) { char d[900]; snprintf(d, sizeof d, "%s", path); for (char *s = d + strlen(base) + 1; *s; s++) if (*s == '/') { *s = 0; mkdir(d, 0755); *s = '/'; } FILE *f = fopen(path, "w"); if (f) { fputs(text, f); fclose(f); } }
static char *get(const char *path) { static char b[8192]; FILE *f = fopen(path, "r"); size_t n = f ? fread(b, 1, sizeof b - 1, f) : 0; b[n] = 0; if (f) fclose(f); return b; }
static int there(const char *path) { struct stat st; return !lstat(path, &st); }
static int alive(pid_t p) { return p > 1 && !kill(p, 0); }

static void json(void) {
    const char *j = " { \"a\" : \"x\\n\\u00e9\\ud83d\\ude00\\\"\", \"list\":[\"p\",\"q r\"], \"env\":{\"K\":\"v=1\"}, \"n\":-12.5, \"t\":true, \"deep\":{\"a\":[1,{\"b\":\"}\"}]}, \"empty\":[], \"mixed\":[\"a\",1] } ";
    char *s = mj_text(j, "a"); CHECK(s && !strcmp(s, "x\n\xc3\xa9\xf0\x9f\x98\x80\"")); free(s);
    char **l = mj_list(j, "list", 0); CHECK(l && !strcmp(l[0], "p") && !strcmp(l[1], "q r") && !l[2]); mj_free(l);
    l = mj_list(j, "env", 1); CHECK(l && !strcmp(l[0], "K=v=1") && !l[1]); mj_free(l); l = mj_list(j, "empty", 0); CHECK(l && !l[0]); mj_free(l);
    CHECK(!mj_list(j, "mixed", 0)); CHECK(!mj_list(j, "a", 0)); CHECK(mj_number(j, "n", 0) == -12.5); CHECK(mj_number(j, "a", 7) == 7); CHECK(mj_true(j, "t") && !mj_true(j, "n")); CHECK(!mj_find(j, "b") && mj_find(j, "deep"));
    CHECK(!mj_find("{\"a\":\"open", "a")); CHECK(!mj_find("[1]", "a")); CHECK(!mj_find("{\"a\" 1}", "a")); CHECK(!mj_find("", "a")); CHECK(!mj_find(NULL, "a")); CHECK(!mj_text("{\"a\":\"\\u0000\"}", "a"));
    char deep[400] = "{\"a\":"; for (int i = 0; i < 100; i++) strcat(deep, "["); CHECK(!mj_find(deep, "a"));
    MjText t = {0}; mj_set(&t, "k", "a\"\\\n\x01z"); mj_int(&t, "n", -3); mj_flag(&t, "f", 1); s = mj_end(&t); CHECK(!strcmp(s, "{\"k\":\"a\\\"\\\\\\u000a\\u0001z\",\"n\":-3,\"f\":true}")); free(s);
    MjText e = {0}; s = mj_end(&e); CHECK(!strcmp(s, "{}")); free(s);
}
static void requests(void) {
    CHECK(call("identity", NULL) == 0 && num("pid") > 1 && num("pid") != getpid()); CHECK(num("uid") == getuid());
    CHECK(call("identity", "{\"x\":1}") == 0); CHECK(call("identity", "x") == EINVAL && says("not a JSON object")); CHECK(call("nothing", "{}") == ENOSYS && says("unknown request"));
    CHECK(direct("identity", "{} ") == 0 && num("pid") == getpid()); CHECK(direct(NULL, NULL) == ENOSYS); CHECK(direct("identity", NULL) == EINVAL);
    CHECK(call("power", "{}") == EINVAL && says("\\\"userspace\\\"")); CHECK(call("power", "{\"how\":\"off\"}") == EINVAL); CHECK(call("package", "{\"do\":\"install\"}") == EINVAL); CHECK(call("package", "{\"do\":\"install\",\"path\":\"a.ipa\"}") == EINVAL);
    CHECK(call("package", "{\"do\":\"uninstall\",\"bid\":\"-x\"}") == EINVAL); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\"}") == ENOENT && says("TrollStore is not installed"));
    CHECK(call("keychain", "{}") == EINVAL); CHECK(call("keychain", "{\"match\":\"\"}") == EINVAL); CHECK(call("keychain", "{\"match\":\"a\",\"all\":true}") == EINVAL); CHECK(call("keychain", "{\"all\":true}") == ENOENT);
    CHECK(call("idfav", "{}") == EINVAL); CHECK(call("idfav", "{\"do\":\"write\",\"text\":\"return {}\"}") == EINVAL && says("clear.idfav")); CHECK(call("idfav", "{\"do\":\"read\"}") == ENOENT); CHECK(call("canvas", "{\"do\":\"set\",\"width\":0,\"height\":5}") == EINVAL); CHECK(call("canvas", "{}") == EINVAL);
}
static void jobs(void) {
    char j[2000], self[600]; moc_rs_self(self, sizeof self);
    CHECK(call("job_list", NULL) == 0 && says("\"jobs\":[]")); CHECK(call("job_submit", "{\"label\":\"a/b\",\"argv\":[\"@self\"]}") == EINVAL && says("label")); CHECK(call("job_submit", "{\"label\":\".x\",\"argv\":[\"@self\"]}") == EINVAL);
    CHECK(call("job_submit", "{\"label\":\"a\"}") == EINVAL && says("argv")); CHECK(call("job_submit", "{\"label\":\"a\",\"argv\":[\"sh\"]}") == EINVAL && says("complete path")); CHECK(call("job_submit", "{\"label\":\"a\",\"argv\":[\"/no/such\"]}") == ENOENT);
    CHECK(call("job_submit", "{\"label\":\"a\",\"argv\":[\"@self\"],\"keep\":\"maybe\"}") == EINVAL); CHECK(call("job_remove", "{\"label\":\"a\"}") == ESRCH); CHECK(call("job_remove", "{}") == EINVAL);
    /* ends by itself, once */
    snprintf(j, sizeof j, "{\"label\":\"once\",\"argv\":[\"@self\",\"--test-write\",\"%s\",\"7\"],\"env\":{\"MOC_WORD\":\"héllo\"},\"keep\":\"never\",\"stdout\":\"%s\"}", in("/once.txt"), in("/once.log")); CHECK(call("job_submit", j) == 0); CHECK(num("pid") > 1 && num("supervisor") > 1);
    for (int i = 0; i < 100 && (call("job_list", "{\"label\":\"once\"}"), !says("\"status\":7")); i++) nap(20);
    CHECK(says("\"status\":7") && says("\"supervisor\":0") && says("\"starts\":1") && says("\"keep\":\"never\"")); CHECK(!strcmp(get(in("/once.txt")), "héllo\n")); CHECK(!strcmp(get(in("/once.log")), "printed\n"));
    CHECK(call("job_remove", "{\"label\":\"once\"}") == 0); CHECK(call("job_list", NULL) == 0 && says("\"jobs\":[]"));
    /* comes back when it ends */
    snprintf(j, sizeof j, "{\"label\":\"again\",\"argv\":[\"@self\",\"--test-write\",\"%s\",\"0\"]}", in("/again.txt")); CHECK(call("job_submit", j) == 0);
    for (int i = 0; i < 200 && strlen(get(in("/again.txt"))) < 12; i++) nap(20);
    CHECK(strlen(get(in("/again.txt"))) >= 12); CHECK(call("job_remove", "{\"label\":\"again\"}") == 0); nap(50); { size_t n = strlen(get(in("/again.txt"))); nap(400); CHECK(strlen(get(in("/again.txt"))) == n); }
    /* only after a failure */
    snprintf(j, sizeof j, "{\"label\":\"good\",\"argv\":[\"@self\",\"--test-write\",\"%s\",\"0\"],\"keep\":\"failure\"}", in("/good.txt")); CHECK(call("job_submit", j) == 0); nap(500); CHECK(call("job_list", NULL) == 0 && says("\"starts\":1") && says("\"supervisor\":0")); CHECK(call("job_remove", "{\"label\":\"good\"}") == 0);
    snprintf(j, sizeof j, "{\"label\":\"poor\",\"argv\":[\"@self\",\"--test-write\",\"%s\",\"3\"],\"keep\":\"failure\"}", in("/poor.txt")); CHECK(call("job_submit", j) == 0); nap(600); CHECK(call("job_list", NULL) == 0 && says("\"status\":3") && !says("\"supervisor\":0") && !says("\"starts\":1,")); CHECK(call("job_remove", "{\"label\":\"poor\"}") == 0);
    /* one that runs on: its own session, a second one with the name is refused or replaces it, removing ends it and its children, also when it ignores SIGTERM */
    CHECK(call("job_submit", "{\"label\":\"long\",\"argv\":[\"@self\",\"--test-wait\"]}") == 0); pid_t child = (pid_t)num("pid"), boss = (pid_t)num("supervisor"); CHECK(alive(child) && alive(boss) && getsid(child) == child && getsid(boss) == boss);
    CHECK(call("job_submit", "{\"label\":\"long\",\"argv\":[\"@self\",\"--test-wait\"]}") == EEXIST && says("is running")); CHECK(call("job_submit", "{\"label\":\"long\",\"argv\":[\"@self\",\"--test-wait\"],\"replace\":true}") == 0); CHECK(!alive(child) && alive((pid_t)num("pid"))); child = (pid_t)num("pid");
    kill(child, SIGKILL); for (int i = 0; i < 100 && (call("job_list", NULL), !says("\"starts\":2")); i++) nap(20);
    CHECK(says("\"starts\":2") && says("\"status\":-9")); child = (pid_t)mj_number(strstr(answer, "{\"label\""), "pid", 0); CHECK(alive(child)); CHECK(call("job_remove", "{\"label\":\"long\"}") == 0); CHECK(!alive(child)); CHECK(call("job_list", NULL) == 0 && says("\"jobs\":[]"));
    /* files of an earlier start of the device */
    put(in("/jobs/old.json"), "{\"label\":\"old\",\"argv\":[\"/x\"]}"); put(in("/jobs/old.lock"), "77\nanother-boot"); CHECK(call("job_remove", "{\"label\":\"old\"}") == ESRCH); put(in("/jobs/old.json"), "{}"); put(in("/jobs/old.lock"), "77\nanother-boot"); CHECK(call("job_list", NULL) == 0 && says("\"jobs\":[]")); CHECK(!there(in("/jobs/old.json")));
}
static void clearing(void) {
    static const char ID[] = "/private/var/mobile/Containers/Data/Application/01234567-89AB-CDEF-0123-456789ABCDEF"; char j[1400], p[900], b[900];
    snprintf(p, sizeof p, "%s", in(ID)); snprintf(b, sizeof b, "%s/Documents/a/b/c.txt", p); put(b, "x"); snprintf(b, sizeof b, "%s/Library/Preferences/x.plist", p); put(b, "x"); snprintf(b, sizeof b, "%s/tmp/t", p); put(b, "x"); snprintf(b, sizeof b, "%s/.com.apple.mobile_container_manager.metadata.plist", p); put(b, "keep");
    put(in("/outside/keep.txt"), "keep"); snprintf(b, sizeof b, "%s/Documents/link", p); CHECK(!symlink(in("/outside"), b));
    snprintf(j, sizeof j, "{\"path\":\"%s\"}", p); CHECK(call("app_clear", j) == 0 && num("gone") == 7);                 /* c.txt b a link x.plist Preferences t */
    CHECK(there(in("/outside/keep.txt"))); snprintf(b, sizeof b, "%s/Documents/a", p); CHECK(!there(b)); snprintf(b, sizeof b, "%s/Library/Caches", p); CHECK(there(b)); snprintf(b, sizeof b, "%s/.com.apple.mobile_container_manager.metadata.plist", p); CHECK(there(b));
    snprintf(j, sizeof j, "{\"path\":\"%s/Documents\"}", p); CHECK(call("app_clear", j) == EINVAL); snprintf(j, sizeof j, "{\"path\":\"%s/..\"}", p); CHECK(call("app_clear", j) == EINVAL && says("not the data folder")); snprintf(j, sizeof j, "{\"path\":\"%s\"}", in("/outside")); CHECK(call("app_clear", j) == EINVAL && there(in("/outside/keep.txt")));
    CHECK(call("app_clear", "{}") == EINVAL); CHECK(call("app_clear", "{\"path\":\"/no/such\"}") == ENOENT);
    /* a folder that cannot be emptied: said, with the first item */
    snprintf(b, sizeof b, "%s/tmp/locked/f", p); put(b, "x"); snprintf(b, sizeof b, "%s/tmp/locked", p); chmod(b, 0500); snprintf(j, sizeof j, "{\"path\":\"%s\"}", p); if (geteuid()) CHECK(call("app_clear", j) == EACCES && says("tmp/locked/f")); chmod(b, 0700); CHECK(call("app_clear", j) == 0);
}
static int seen; static int row(void *c, int n, char **v, char **names) { (void)c; (void)n; (void)names; seen = atoi(v[0]); return 0; }
static void keychain(void) {
    void *lib = dlopen("libsqlite3.so.0", RTLD_LAZY), *db = NULL; if (!lib) { printf("keychain skipped: no libsqlite3\n"); return; }
    int (*open_)(const char *, void **), (*exec)(void *, const char *, void *, void *, char **), (*close_)(void *); *(void **)&open_ = dlsym(lib, "sqlite3_open"); *(void **)&exec = dlsym(lib, "sqlite3_exec"); *(void **)&close_ = dlsym(lib, "sqlite3_close");
    put(in("/private/var/Keychains/x"), ""); CHECK(!open_(in("/private/var/Keychains/keychain-2.db"), &db));
    CHECK(!exec(db, "PRAGMA journal_mode=WAL; CREATE TABLE genp(agrp TEXT); CREATE TABLE inet(agrp TEXT); CREATE TABLE cert(agrp TEXT); CREATE TABLE keys(agrp TEXT);"
        "INSERT INTO genp VALUES('apple'),('com.apple.cfnetwork'),('ABCDE12345.com.game'),('ABCDE12345.com.game'),('group.com.game'),('group.com.apple.x'),('com.xtouchpr.XXTExplorer'),('ZZZZZ00000.com.apple.y'),('GN26HFBMX6.com.doglobal.a');"
        "INSERT INTO inet VALUES('apple'),('GN26HFBMX6.com.doglobal.b'); INSERT INTO keys VALUES('ABCDE12345.com.game'),('lockdown-identities');", NULL, NULL, NULL));
    CHECK(call("keychain", "{\"match\":\"com.doglobal\"}") == 0 && num("gone") == 2 && num("genp") == 1 && num("inet") == 1); CHECK(call("keychain", "{\"match\":\"%\"}") == 0 && num("gone") == 0); CHECK(call("keychain", "{\"match\":\"com.xtouchpr\"}") == 0 && num("gone") == 0);
    CHECK(call("keychain", "{\"all\":true}") == 0 && num("gone") == 4 && num("genp") == 3 && num("keys") == 1); exec(db, "SELECT count(*) FROM genp", row, NULL, NULL); CHECK(seen == 5);
    exec(db, "DROP TABLE cert", NULL, NULL, NULL); exec(db, "INSERT INTO genp VALUES('ABCDE12345.z')", NULL, NULL, NULL); CHECK(call("keychain", "{\"all\":true}") == EIO && says("cert")); exec(db, "SELECT count(*) FROM genp", row, NULL, NULL); CHECK(seen == 6);      /* nothing half done */
    close_(db);
}
static void device(void) {
    static const char *const f[] = {"/private/var/mobile/Library/Caches/a/b", "/private/var/root/Library/Caches/c", "/private/var/mobile/Containers/Data/Application/U1/Library/Caches/d", "/private/var/mobile/Containers/Data/Application/U1/Documents/keep"}; char j[5000];
    for (int i = 0; i < 4; i++) put(in(f[i]), "x");
    CHECK(call("caches", "{}") == 0 && num("gone") == 4 && num("left") == 0); CHECK(there(in(f[3])) && there(in("/private/var/mobile/Library/Caches")) && !there(in("/private/var/mobile/Library/Caches/a"))); CHECK(call("caches", "{}") == 0 && num("gone") == 0);
    put(in("/private/var/mobile/Library/Cookies/Cookies.binarycookies"), "x"); put(in("/safari/Library/Cookies/Cookies.binarycookies"), "x"); put(in("/safari/Library/Cookies/other"), "x"); snprintf(j, sizeof j, "{\"home\":\"%s\"}", in("/safari")); CHECK(call("cookies", j) == 0 && num("gone") == 2); CHECK(there(in("/safari/Library/Cookies/other")) && !there(in("/safari/Library/Cookies/Cookies.binarycookies")));
    CHECK(call("setting", "{}") == EINVAL); CHECK(call("setting", "{\"name\":\"wifi\",\"value\":2}") == EINVAL); CHECK(call("setting", "{\"name\":\"name\"}") == EINVAL); CHECK(call("setting", "{\"name\":\"mute\",\"value\":1}") == EINVAL); CHECK(call("setting", "{\"name\":\"wifi\",\"value\":1}") == ENOTSUP); CHECK(call("power", "{\"how\":\"respring\"}") == ESRCH);
}
static void files(void) {
    static const char ONE[] = "<plist version=\"1.0\"><dict><key>LSAdvertiserIdentifier</key><string>AAAA</string></dict></plist>", TWO[] = "<plist version=\"1.0\"><dict><key>LSAdvertiserIdentifier</key><string>BBBB</string></dict></plist>";
    const char *f = in("/private/var/containers/Shared/SystemGroup/G/Library/Caches/com.apple.lsdidentifiers.plist"); put(f, ONE);
    CHECK(call("idfav", "{\"do\":\"read\"}") == 0); char *t = mj_text(answer, "text"); CHECK(t && !strcmp(t, ONE)); free(t); CHECK(says("SystemGroup/G"));
    MjText j = {0}; mj_set(&j, "do", "write"); mj_set(&j, "text", TWO); char *s = mj_end(&j); CHECK(call("idfav", s) == 0); free(s); t = mj_text(answer, "text"); CHECK(t && !strcmp(t, ONE)); free(t); CHECK(!strcmp(get(in("/private/var/containers/Shared/SystemGroup/G/Library/Caches/com.apple.lsdidentifiers.plist")), TWO));
    CHECK(call("idfav", "{\"do\":\"renew\"}") == 0 && says("BBBB")); CHECK(!there(in("/private/var/containers/Shared/SystemGroup/G/Library/Caches/com.apple.lsdidentifiers.plist"))); CHECK(call("idfav", "{\"do\":\"renew\"}") == ENOENT);

    static const char NAME[] = "/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist"; char b[900]; put(in("/private/var/mobile/Library/Preferences/x"), ""); put(in("/private/var/tmp/x"), "");
    CHECK(call("canvas", "{\"do\":\"read\"}") == 0 && num("width") == 0 && says("\"ours\":false")); CHECK(call("canvas", "{\"do\":\"set\",\"width\":640,\"height\":1136}") == 0 && num("width") == 640 && num("height") == 1136 && says("\"ours\":true"));
    ssize_t n = readlink(in(NAME), b, sizeof b); CHECK(n > 0 && memmem(b, (size_t)n, "/private/var/tmp/", 17)); CHECK(call("canvas", "{\"do\":\"set\",\"width\":320,\"height\":568}") == 0 && num("width") == 320); CHECK(call("canvas", "{\"do\":\"read\"}") == 0 && num("height") == 568 && says("\"ours\":true"));
    CHECK(call("canvas", "{\"do\":\"reset\"}") == 0 && num("width") == 0 && !there(in(NAME)) && !there(in("/private/var/tmp/com.xtouchpr.canvas"))); CHECK(call("canvas", "{\"do\":\"reset\"}") == 0);
    put(in(NAME), "<plist><dict><key>canvas_width</key>\n <integer>1242</integer><key>canvas_height</key><integer>2208</integer></dict></plist>"); CHECK(call("canvas", "{\"do\":\"read\"}") == 0 && num("width") == 1242 && says("\"ours\":false"));      /* the system's own file */
    CHECK(call("canvas", "{\"do\":\"set\",\"width\":640,\"height\":1136}") == 0 && num("width") == 640); CHECK(call("canvas", "{\"do\":\"reset\"}") == 0 && num("width") == 1242);
}
static void package(void) {
    char p[900], j[1200]; snprintf(p, sizeof p, "%s", in("/private/var/containers/Bundle/Application/T/TrollStore.app/trollstorehelper")); char body[1400]; snprintf(body, sizeof body, "#!/bin/sh\necho \"$@\" > %s\nexit $(cat %s)\n", in("/args.txt"), in("/code.txt")); put(p, body); chmod(p, 0755);
    put(in("/code.txt"), "0"); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a b.ipa\"}") == 0 && num("code") == 0); CHECK(!strcmp(get(in("/args.txt")), "install /a b.ipa\n")); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\",\"force\":true}") == 0); CHECK(!strcmp(get(in("/args.txt")), "install force /a.ipa\n"));
    put(in("/code.txt"), "171"); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\"}") == EIO && says("use force") && says("171")); put(in("/code.txt"), "180"); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\"}") == ENOEXEC); put(in("/code.txt"), "184"); CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\"}") == 0 && num("code") == 184);
    put(in("/code.txt"), "0"); CHECK(call("package", "{\"do\":\"refresh\"}") == 0); CHECK(!strcmp(get(in("/args.txt")), "refresh-all\n")); put(in("/code.txt"), "1"); CHECK(call("package", "{\"do\":\"uninstall\",\"bid\":\"com.x\"}") == EIO && says("not removed")); CHECK(!strcmp(get(in("/args.txt")), "uninstall com.x\n"));
    /* Stop: the call ends, the installation does not */
    snprintf(body, sizeof body, "#!/bin/sh\nsleep 1\necho done > %s\n", in("/late.txt")); put(p, body); stop_flag = 1; (void)j; CHECK(call("package", "{\"do\":\"install\",\"path\":\"/a.ipa\"}") == ECANCELED); stop_flag = 0; CHECK(!there(in("/late.txt"))); nap(1500); CHECK(!strcmp(get(in("/late.txt")), "done\n"));
}
int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], MOC_RS_ARGUMENT)) return moc_rs_main(argv[2]);
    if (argc == 3 && !strcmp(argv[1], MOC_JOB_ARGUMENT)) return moc_job_main(argv[2]);
    if (argc == 4 && !strcmp(argv[1], "--test-write")) { FILE *f = fopen(argv[2], "a"); const char *w = getenv("MOC_WORD"); fprintf(f, "%s\n", w ? w : "word"); fclose(f); puts("printed"); return atoi(argv[3]); }
    if (argc == 2 && !strcmp(argv[1], "--test-wait")) { signal(SIGTERM, SIG_IGN); for (;;) pause(); }
    if (argc != 2 || !realpath(argv[1], base)) return 9;
    setenv("MOC_ROOT_BASE", base, 1); setenv("MOC_JOBS_FAST", "1", 1); setenv("ASAN_OPTIONS", "detect_leaks=0", 1);      /* of the processes started here */
    /* The first place cannot be made, the second is there but takes no files (as /private/var/db on some phones): the third is used, the second removed. */
    char places[3 * 900]; mkdir(in("/shut"), 0500); mkdir(in("/nofiles"), 0755); mkdir(in("/nofiles/x"), 0755); mkdir(in("/nofiles/x/jobs"), 0500);
    snprintf(places, sizeof places, "%s:%s:%s", in("/shut/x/jobs"), in("/nofiles/x/jobs"), in("/jobs")); setenv("MOC_JOBS_DIR", places, 1);
    json(); requests(); jobs(); CHECK(there(in("/jobs")) && !there(in("/nofiles/x")) && !there(in("/shut/x"))); chmod(in("/shut"), 0700); clearing(); keychain(); device(); files(); package(); free(answer);
    if (bad) { printf("ROOT SYSTEM FAILED: %d of %d\n", bad, count); return 1; }
    printf("ROOT SYSTEM OK (%d checks)\n", count); return 0;
}

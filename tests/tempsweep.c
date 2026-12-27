/* tempsweep.c: moc_temp_name, moc_temp_sweep and moc_copy_file (Lua/moctree.c): what a killed process left goes, everything else stays. argv[1]: an empty folder. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include "moctree.h"
static int bad; static char top[1000];
#define CHECK(x) do { if (!(x)) { printf("FAIL line %d: %s\n", __LINE__, #x); bad = 1; } } while (0)
static char *in(const char *d, const char *n) { static char b[4][2400]; static int i; char *p = b[i++ & 3]; snprintf(p, sizeof b[0], "%s/%s/%s", top, d, n); return p; }
static void put(const char *p) { FILE *f = fopen(p, "w"); if (!f) { perror(p); exit(2); } fputs("part", f); fclose(f); }
static int there(const char *p) { struct stat s; return !lstat(p, &s); }
static void folder(const char *d) { char p[2000]; snprintf(p, sizeof p, "%s/%s", top, d); if (mkdir(p, 0755)) { perror(p); exit(2); } }
int main(int argc, char **argv) {
    if (argc < 2) return 2;
    snprintf(top, sizeof top, "%s", argv[1]); char dead[8][80], mine[2][80], name[3000]; pid_t gone = fork(); if (!gone) _exit(0); waitpid(gone, NULL, 0);
    snprintf(dead[0], 80, ".moctmp-%d-Ab3dEf", (int)gone); snprintf(dead[1], 80, ".moctmp-%d-0123456789ab", (int)gone); snprintf(dead[2], 80, "a b.json.moc-%d-0.tmp", (int)gone); strcpy(dead[3], ".moctmpAb3dEf"); strcpy(dead[4], ".moctmp0123456789ab");
    snprintf(mine[0], 80, ".moctmp-%d-Ab3dEf", (int)getpid()); snprintf(mine[1], 80, "x.moc-%d-12.tmp", (int)getpid());
    const char *keep[] = {"data", ".moctmp", ".moctmpABCDE", "x.moctmpABCDEF", ".moctmpABC.EF", ".moctmp--abcdef", ".moctmp-0-abcdef", ".moctmp-99999999999-abcdef", ".moctmp-7", ".moctmp-7-", "x.moc-1.tmp", ".moc-1-2.tmp", "x.moc--2.tmp", "x.moc-1-.tmp",
        "x.moc-0-1.tmp", "x.moc-99999999999-1.tmp", ".moc-0F8FAD5B-D9CB-469F-A165-70867728950E.tmp", "z.zip.moc-tmp", "b.moc-0a1b2c3d", ".tmp", "-1.tmp"}; enum { KEEP = sizeof keep / sizeof *keep };
    folder("s"); folder("s/.moctmpFolder"); folder("new"); folder("far");
    for (int i = 0; i < 5; i++) { put(in("s", dead[i])); put(in("new", dead[i])); put(in("far", dead[i])); } for (int i = 0; i < 2; i++) put(in("s", mine[i])); for (int i = 0; i < KEEP; i++) put(in("s", keep[i]));
    char link_[80]; snprintf(link_, sizeof link_, ".moctmp-%d-Link00", (int)gone); CHECK(!symlink("data", in("s", link_)));
    CHECK(moc_temp_sweep(in("new", "file")) == 0); for (int i = 0; i < 5; i++) CHECK(there(in("new", dead[i])));      /* a day has not passed */
    moc_temp_age = 0; sleep(2);
    CHECK(moc_temp_sweep(in("new", "file")) == 0);                                                                  /* looked at a moment ago */
    CHECK(moc_copy_file(in("s", "data"), in("s", "copy"), (uid_t)-1, (gid_t)-1, NULL) == 0 && there(in("s", "copy")) && there(in("s", dead[0]))); CHECK(moc_temp_sweep(in("s", "file")) == 6);
    for (int i = 0; i < 5; i++) { CHECK(!there(in("s", dead[i]))); CHECK(there(in("far", dead[i]))); }
    CHECK(!there(in("s", link_)) && there(in("s", ".moctmpFolder"))); for (int i = 0; i < 2; i++) CHECK(there(in("s", mine[i]))); for (int i = 0; i < KEEP; i++) if (!there(in("s", keep[i]))) { printf("FAIL: %s is gone\n", keep[i]); bad = 1; }
    CHECK(moc_temp_sweep(in("none", "file")) == 0);
    CHECK(moc_temp_name(name, sizeof name, "/a/b") == 0); char want[80]; snprintf(want, sizeof want, "/a/.moctmp-%d-XXXXXX", (int)getpid()); CHECK(!strcmp(name, want));
    CHECK(moc_temp_name(name, sizeof name, "b") == 0 && !strcmp(name, want + 3)); CHECK(moc_temp_name(name, 10, "/a/b") == ENAMETOOLONG);
    if (!bad) puts("TEMP SWEEP OK");
    return bad;
}

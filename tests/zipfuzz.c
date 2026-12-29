/* zipfuzz.c: damaged and inconsistent archives in the reader the application uses (iOS/ZipBackend.c on minizip-ng), built with ASan/UBSan. An archive that contradicts itself is an error or is read
   within its own bounds; never a crash, memory of something else, or an answer that takes gigabytes. Usage: zipfuzz <first seed> <last seed> <archives for each seed> */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <time.h>
#include <unistd.h>
#include <zlib.h>
#include "ZipStream.h"
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out), moc_host_zip_count(void *h, int *out), moc_host_zip_locked(void *h), moc_host_zip_entry_name(void *h, int i, char *out, size_t cap),
    moc_host_zip_entry_size(void *h, int i, long *out), moc_host_zip_read(void *h, int i, unsigned char **out, size_t *n), moc_host_zip_add(void *h, const char *name, const unsigned char *d, size_t n), moc_host_zip_close(void *h, int discard);

typedef struct { unsigned char *p; size_t n, cap; } B;
static void put(B *b, const void *s, size_t n){ if(b->n + n > b->cap){ b->cap = (b->n + n) * 2; b->p = realloc(b->p, b->cap); if(!b->p) abort(); } if(n) memcpy(b->p + b->n, s, n); b->n += n; }
static void num(B *b, uint64_t v, int w){ for(int i = 0; i < w; i++, v >>= 8){ unsigned char c = (unsigned char)v; put(b, &c, 1); } }
typedef struct { const char *name; const unsigned char *data; size_t have; uint32_t crc, says_packed, says_size; int method, flag; const B *extra; } Item;
static size_t local(B *z, const Item *e){
    size_t at = z->n; num(z, 0x04034b50, 4); num(z, 20, 2); num(z, (unsigned)e->flag, 2); num(z, (unsigned)e->method, 2); num(z, 0x5a210000, 4); num(z, e->crc, 4); num(z, e->says_packed, 4); num(z, e->says_size, 4); num(z, strlen(e->name), 2); num(z, 0, 2);
    put(z, e->name, strlen(e->name)); put(z, e->data, e->have); return at;
}
static void central(B *z, const Item *e, size_t at){
    num(z, 0x02014b50, 4); num(z, 0x031e, 2); num(z, 20, 2); num(z, (unsigned)e->flag, 2); num(z, (unsigned)e->method, 2); num(z, 0x5a210000, 4); num(z, e->crc, 4); num(z, e->says_packed, 4); num(z, e->says_size, 4); num(z, strlen(e->name), 2);
    num(z, e->extra ? e->extra->n : 0, 2); num(z, 0, 2); num(z, 0, 2); num(z, 0, 2); num(z, 0x81a40000u, 4); num(z, at, 4); put(z, e->name, strlen(e->name)); if(e->extra) put(z, e->extra->p, e->extra->n);
}
static void finish(B *z, size_t cd, size_t len, int count){ num(z, 0x06054b50, 4); num(z, 0, 4); num(z, (unsigned)count, 2); num(z, (unsigned)count, 2); num(z, len, 4); num(z, cd, 4); num(z, 0, 2); }
static void one(B *z, const Item *e){ z->n = 0; size_t at = local(z, e), cd = z->n; central(z, e, at); finish(z, cd, z->n - cd, 1); }
static int file_of(const B *z){ int fd = memfd_create("zip", 0); if(fd < 0 || write(fd, z->p, z->n) != (ssize_t)z->n) abort(); return fd; }
static void *open_it(const B *z, const char *password){ void *h = NULL; return moc_host_zip_open_fd(file_of(z), 0, password, 0, &h) ? NULL : h; }
static uint32_t sum(const void *p, size_t n){ return (uint32_t)crc32(0, p, (uInt)n); }

static int bad;
static void check(int ok, const char *what){ if(!ok){ printf("FAIL %s\n", what); bad = 1; } }

static void known(void){
    B z = {0}, extra = {0}; void *h; unsigned char *out; size_t n; MocZipItem it; char buf[70000];
    /* fewer bytes than the entry says: an error, not a result filled up with whatever was in memory */
    Item e = {"short", (const unsigned char*)"abc", 3, sum("abc", 3), 3, 4096, 0, 0, NULL}; one(&z, &e); h = open_it(&z, NULL); check(h != NULL, "short: open"); out = NULL; n = 0;
    check(h && moc_host_zip_read(h, 0, &out, &n) != 0, "short: an entry with fewer bytes than it says is read as complete"); free(out); if(h) moc_host_zip_close(h, 1);
    e.says_size = 3; one(&z, &e); h = open_it(&z, NULL); out = NULL; check(h && !moc_host_zip_read(h, 0, &out, &n) && n == 3 && !memcmp(out, "abc", 3), "an ordinary entry"); free(out); if(h) moc_host_zip_close(h, 1);
    e.says_size = 2; one(&z, &e); h = open_it(&z, NULL); out = NULL; check(h && moc_host_zip_read(h, 0, &out, &n) != 0, "more bytes than the entry says"); free(out); if(h) moc_host_zip_close(h, 1);
    /* checksum records of any length: two for one algorithm, the first one longer than a checksum can be */
    e.says_size = 3; e.extra = &extra; num(&extra, 0x1a51, 2); num(&extra, 4 + 2000, 2); num(&extra, 23, 2); num(&extra, 2000, 2); for(int i = 0; i < 2000; i++) num(&extra, 0x41, 1); num(&extra, 0x1a51, 2); num(&extra, 4 + 2000, 2); num(&extra, 23, 2); num(&extra, 32, 2); for(int i = 0; i < 2000; i++) num(&extra, 0x42, 1);
    one(&z, &e); h = open_it(&z, NULL); check(h != NULL, "checksum record: open"); if(h){ out = NULL; if(!moc_host_zip_read(h, 0, &out, &n)) check(n == 3, "checksum record: size"); free(out); if(!moc_host_zip_item(h, 0, &it) && !moc_host_zip_item_open(h)){ while(moc_host_zip_item_read(h, buf, sizeof buf) > 0){} moc_host_zip_item_close(h); } moc_host_zip_close(h, 1); }
    /* a right one is still compared: the SHA-256 of "abc", then with one byte changed */
    static const unsigned char SHA[32] = {0xba,0x78,0x16,0xbf,0x8f,0x01,0xcf,0xea,0x41,0x41,0x40,0xde,0x5d,0xae,0x22,0x23,0xb0,0x03,0x61,0xa3,0x96,0x17,0x7a,0x9c,0xb4,0x10,0xff,0x61,0xf2,0x00,0x15,0xad};
    for(int wrong = 0; wrong < 2; wrong++){ extra.n = 0; num(&extra, 0x1a51, 2); num(&extra, 36, 2); num(&extra, 23, 2); num(&extra, 32, 2); put(&extra, SHA, 32); if(wrong) extra.p[extra.n - 1] ^= 1; one(&z, &e); h = open_it(&z, NULL); out = NULL; int rc = h ? moc_host_zip_read(h, 0, &out, &n) : -1; check(wrong ? rc > 0 : rc == 0, wrong ? "a wrong checksum record" : "a right checksum record"); free(out); if(h) moc_host_zip_close(h, 1); }
    e.extra = NULL;
    /* a file that grows while it is read (a download): directory first, the data of the entry ends with the file, then more arrives */
    z.n = 0; static unsigned char data[200000]; memset(data, 7, sizeof data); Item g = {"grows", data, 100, 0, 150000, 150000, 0, 0, NULL}; central(&z, &g, 0); { size_t len = z.n, at = len + 22; z.n = 0; central(&z, &g, at); finish(&z, 0, len, 1); local(&z, &g); }
    int fd = file_of(&z), own = dup(fd); h = NULL; if(!moc_host_zip_open_fd(fd, 0, NULL, 0, &h) && !moc_host_zip_item(h, 0, &it) && !moc_host_zip_item_open(h)){
        int got = 0, r; while((r = moc_host_zip_item_read(h, buf, 60)) > 0) got += r;
        check(got == 100, "a growing file: the first part"); if(pwrite(own, data, sizeof data, (off_t)z.n) != (ssize_t)sizeof data) abort(); while((r = moc_host_zip_item_read(h, buf, sizeof buf)) > 0) got += r; check(got <= 150000, "a growing file: not more than the entry has"); moc_host_zip_item_close(h);
    } else check(0, "a growing file: open"); if(h) moc_host_zip_close(h, 1); close(own);
    /* a packed directory (an extension of the library) that unpacks to 300 MB: not taken into memory */
    static unsigned char zeros[1 << 20]; B c = {0}; unsigned char piece[65536]; uint32_t crc = 0; z_stream s; memset(&s, 0, sizeof s); deflateInit2(&s, 9, Z_DEFLATED, -15, 9, 0);
    for(int i = 0; i < 300; i++){ s.next_in = zeros; s.avail_in = sizeof zeros; crc = (uint32_t)crc32(crc, zeros, sizeof zeros); do { s.next_out = piece; s.avail_out = sizeof piece; deflate(&s, i == 299 ? Z_FINISH : Z_NO_FLUSH); put(&c, piece, sizeof piece - s.avail_out); } while(!s.avail_out); } deflateEnd(&s);
    extra.n = 0; num(&extra, 0xcdcd, 2); num(&extra, 8, 2); num(&extra, 5, 8); Item d = {"__cdcd__", c.p, c.n, crc, (uint32_t)c.n, 300u << 20, 8, 0, &extra}; one(&z, &d); struct rusage was, now; getrusage(RUSAGE_SELF, &was);
    h = open_it(&z, NULL); if(h) moc_host_zip_close(h, 1); getrusage(RUSAGE_SELF, &now); check(now.ru_maxrss - was.ru_maxrss < 100 * 1024, "a packed directory is not unpacked without a limit");
    free(c.p); free(z.p); free(extra.p);
}

/* ---------- random damage ---------- */
static uint64_t rs; static uint32_t R(uint32_t n){ rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return n ? (uint32_t)(rs >> 20) % n : 0; }
static B seeds[8]; static int nseeds;
static void slurp(int fd, B *b){ char t[65536]; ssize_t k; off_t at = 0; while((k = pread(fd, t, sizeof t, at)) > 0){ put(b, t, (size_t)k); at += k; } close(fd); }
static void make_seeds(void){
    static unsigned char d[9000]; for(size_t i = 0; i < sizeof d; i++) d[i] = (unsigned char)(i * i >> 5);
    for(int k = 0; k < 3; k++){ void *h; int fd = memfd_create("seed", 0), own = dup(fd); if(moc_host_zip_open_fd(fd, 1, k ? "pw" : NULL, k == 2, &h)) abort();      /* plain, classic encryption, AES */
        moc_host_zip_add(h, "a.txt", d, 300); moc_host_zip_add(h, "dir/b.bin", d, sizeof d); moc_host_zip_put(h, "dir2/", 1700000000, 0755, 1); moc_host_zip_put_end(h); moc_host_zip_put(h, "c", 1700000000, 0644, 0); moc_host_zip_put_data(h, d, 1000); moc_host_zip_put_end(h); if(moc_host_zip_close(h, 0)) abort(); slurp(own, &seeds[nseeds++]); }
    B extra = {0}; num(&extra, 0x1a51, 2); num(&extra, 40, 2); num(&extra, 23, 2); num(&extra, 32, 2); for(int i = 0; i < 36; i++) num(&extra, (unsigned)i, 1); num(&extra, 0x000a, 2); num(&extra, 32, 2); num(&extra, 0, 4); num(&extra, 1, 2); num(&extra, 24, 2); num(&extra, 132000000000000000ull, 8); num(&extra, 1, 8); num(&extra, 2, 8);
    num(&extra, 0x000d, 2); num(&extra, 16, 2); num(&extra, 5, 4); num(&extra, 6, 4); num(&extra, 0, 4); put(&extra, "link", 4); num(&extra, 1, 2); num(&extra, 28, 2); num(&extra, 300, 8); num(&extra, 300, 8); num(&extra, 0, 8); num(&extra, 0, 4);
    Item e = {"extra", d, 300, sum(d, 300), 300, 300, 0, 0, &extra}; one(&seeds[nseeds++], &e); e.says_size = e.says_packed = 0xffffffffu; one(&seeds[nseeds++], &e); e.flag = 1; one(&seeds[nseeds++], &e); free(extra.p);
}
static void damage(B *z){                                                    /* mostly in the fields of the headers: lengths and offsets at their edges */
    static const uint32_t edge[] = {0, 1, 2, 7, 11, 12, 20, 255, 256, 257, 2000, 0x7fff, 0x8000, 0xffff, 0x10000, 0x7fffffff, 0x80000000u, 0xfffffffeu, 0xffffffffu};
    for(int k = 1 + (int)R(4); k--;){
        size_t at = R((uint32_t)z->n);
        if(R(4)){ size_t heads[64]; int n = 0; for(size_t i = 0; i + 4 < z->n && n < 64; i++) if(z->p[i] == 'P' && z->p[i + 1] == 'K') heads[n++] = i; if(n) at = heads[R((uint32_t)n)] + 4 + R(110); }
        if(at >= z->n) continue;
        switch(R(6)){
            case 0: z->p[at] = (unsigned char)R(256); break; case 1: z->p[at] ^= (unsigned char)(1u << R(8)); break;
            case 2: case 3: { uint32_t v = edge[R(sizeof edge / sizeof *edge)]; int w = R(2) ? 2 : 4; for(int i = 0; i < w && at + (size_t)i < z->n; i++, v >>= 8) z->p[at + (size_t)i] = (unsigned char)v; break; }
            case 4: { size_t from = R((uint32_t)z->n), n = R(60); for(size_t i = 0; i < n && at + i < z->n && from + i < z->n; i++) z->p[at + i] = z->p[from + i]; break; }
            default: if(R(8) == 0) z->n = at + 1; else { size_t n = 1 + R(12); if(at + n < z->n){ memmove(z->p + at, z->p + at + n, z->n - at - n); z->n -= n; } }
        }
    }
}
static void use(const B *z){
    void *h = open_it(z, R(3) ? "pw" : NULL); if(!h) return; int n = 0; static char name[70000]; static unsigned char buf[70000]; long size; moc_host_zip_count(h, &n); if(R(2)) moc_host_zip_locked(h);
    for(int k = 0; k < 12 && n > 0; k++){ int i = (int)R((uint32_t)n < 50 ? (uint32_t)n + 1 : 50); MocZipItem it; moc_host_zip_entry_name(h, i, name, sizeof name);
        if(R(2)){ unsigned char *out = NULL; size_t got = 0; if(!moc_host_zip_entry_size(h, i, &size) && size < 1 << 22 && !moc_host_zip_read(h, i, &out, &got)){ check((long)got == size, "size of the result"); unsigned x = 0; for(size_t q = 0; q < got; q++) x += out[q]; if(x == 0xdeadbeef) puts(""); } free(out); }
        else if(!moc_host_zip_item(h, i, &it) && strlen(it.name) < 70000 && !moc_host_zip_item_open(h)){ int r, total = 0; while((r = moc_host_zip_item_read(h, buf, 1 + (int)R(sizeof buf))) > 0 && (total += r) < 1 << 22){} if(R(4)) moc_host_zip_item_close(h); } }
    moc_host_zip_close(h, 1);
}
int main(int argc, char **argv){
    if(argc < 4) return 2;
    known(); make_seeds();
    for(int s = atoi(argv[1]); s <= atoi(argv[2]) && !bad; s++){ rs = 0x9e3779b97f4a7c15ull * (uint64_t)(s + 1); for(int i = 0; i < atoi(argv[3]); i++){ B z = {0}; const B *from = &seeds[R((uint32_t)nseeds)]; put(&z, from->p, from->n); damage(&z); if(getenv("ZIPFUZZ_KEEP")){ FILE *f = fopen(getenv("ZIPFUZZ_KEEP"), "wb"); if(f){ fwrite(z.p, 1, z.n, f); fclose(f); } }
        time_t t = time(NULL); use(&z); if(time(NULL) - t > 10){ printf("FAIL seed %d archive %d is slow\n", s, i); bad = 1; } free(z.p); } }
    for(int i = 0; i < nseeds; i++) free(seeds[i].p);
    puts(bad ? "ZIPFUZZ FAILED" : "ZIPFUZZ OK"); return bad;
}

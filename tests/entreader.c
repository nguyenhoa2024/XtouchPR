/* entreader.c — test iOS/EntitlementReader.c bằng Mach-O tổng hợp (không cần Xcode).
 * Ca: thin ký có entitlements · fat (x86_64 trước, arm64 sau → chọn arm64) · không ký ·
 * ký nhưng không có slot entitlements · cắt cụt · offset SuperBlob sai · bộ đệm thiếu · tệp rác/không tồn tại. */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

long moc_read_signed_entitlements(const char *path, char *out, size_t cap);

static int fails = 0;
#define CHECK(c, m) do { if(!(c)){ fprintf(stderr, "FAIL: %s (line %d)\n", m, __LINE__); fails++; } } while(0)

static void le32(unsigned char *p, uint32_t v){ p[0]=v; p[1]=v>>8; p[2]=v>>16; p[3]=v>>24; }
static void be32(unsigned char *p, uint32_t v){ p[0]=v>>24; p[1]=v>>16; p[2]=v>>8; p[3]=v; }

/* Dựng slice Mach-O 64 vào buf; trả kích thước. with_sig: 0 không ký, 1 ký + entitlements, 2 ký không entitlements. */
static size_t build_slice(unsigned char *buf, uint32_t cpu, const char *xml, int with_sig){
    memset(buf, 0, 4096);
    le32(buf, 0xfeedfacfu); le32(buf+4, cpu); le32(buf+12, 2);
    size_t lc = 32, sigoff = 512;
    uint32_t ncmds = 0, sizeofcmds = 0;
    /* một load command vô hại (LC_UUID 0x1b, 24 byte) trước chữ ký */
    le32(buf+lc, 0x1b); le32(buf+lc+4, 24); lc += 24; ncmds++; sizeofcmds += 24;
    size_t total = sigoff;
    if(with_sig){
        size_t xl = xml ? strlen(xml) : 0;
        unsigned char *sb = buf + sigoff;
        uint32_t count = with_sig == 1 ? 2 : 1;
        size_t hdr = 12 + 8*count;
        /* slot 0: CodeDirectory giả (chỉ cần magic+len hợp lệ để bỏ qua) */
        unsigned char *cd = sb + hdr; be32(cd, 0xfade0c02u); be32(cd+4, 16);
        be32(sb+12, 0); be32(sb+16, (uint32_t)hdr);
        size_t len = hdr + 16;
        if(with_sig == 1){
            unsigned char *eb = sb + len;
            be32(eb, 0xfade7171u); be32(eb+4, (uint32_t)(8 + xl)); memcpy(eb+8, xml, xl);
            be32(sb+20, 5); be32(sb+24, (uint32_t)len);
            len += 8 + xl;
        }
        be32(sb, 0xfade0cc0u); be32(sb+4, (uint32_t)len); be32(sb+8, count);
        le32(buf+lc, 0x1d); le32(buf+lc+4, 16); le32(buf+lc+8, (uint32_t)sigoff); le32(buf+lc+12, (uint32_t)len);
        lc += 16; ncmds++; sizeofcmds += 16;
        total = sigoff + len;
    }
    le32(buf+16, ncmds); le32(buf+20, sizeofcmds);
    return total;
}

static void put(const char *path, const unsigned char *b, size_t n){
    FILE *f = fopen(path, "wb"); if(!f){ perror(path); exit(2); }
    fwrite(b, 1, n, f); fclose(f);
}

int main(void){
    char dir[] = "/tmp/entreaderXXXXXX";
    if(!mkdtemp(dir)){ perror("mkdtemp"); return 2; }
    char p[256], out[4096];
    const char *xml = "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>application-identifier</key><string>X.vn.moc</string></dict></plist>";
    static unsigned char s[4096], s2[4096], fat[16384];

    /* 1) thin ký có entitlements */
    size_t n = build_slice(s, 0x0100000cu, xml, 1);
    snprintf(p, sizeof p, "%s/thin", dir); put(p, s, n);
    long r = moc_read_signed_entitlements(p, out, sizeof out);
    CHECK(r == (long)strlen(xml) && strcmp(out, xml) == 0, "thin: đọc đúng XML");
    CHECK(moc_read_signed_entitlements(p, NULL, 0) == (long)strlen(xml), "thin: chỉ hỏi độ dài");

    /* 2) bộ đệm thiếu -> -1, không trả XML cắt cụt */
    char small[16];
    CHECK(moc_read_signed_entitlements(p, small, sizeof small) == -1, "bộ đệm thiếu -> -1");

    /* 3) không ký -> 0 */
    n = build_slice(s, 0x0100000cu, NULL, 0);
    snprintf(p, sizeof p, "%s/unsigned", dir); put(p, s, n);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == 0 && out[0] == 0, "không ký -> 0");

    /* 4) ký nhưng không có slot entitlements -> 0 */
    n = build_slice(s, 0x0100000cu, NULL, 2);
    snprintf(p, sizeof p, "%s/noents", dir); put(p, s, n);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == 0, "không slot entitlements -> 0");

    /* 5) fat: x86_64 (entitlements khác) trước, arm64 sau -> phải chọn arm64 */
    const char *xml86 = "<plist><dict><key>x86</key><true/></dict></plist>";
    size_t n86 = build_slice(s2, 0x01000007u, xml86, 1);
    size_t na = build_slice(s, 0x0100000cu, xml, 1);
    memset(fat, 0, sizeof fat);
    be32(fat, 0xcafebabeu); be32(fat+4, 2);
    be32(fat+8, 0x01000007u);  be32(fat+16, 4096); be32(fat+20, (uint32_t)n86); be32(fat+24, 12);
    be32(fat+28, 0x0100000cu); be32(fat+36, 8192); be32(fat+40, (uint32_t)na);  be32(fat+44, 12);
    memcpy(fat+4096, s2, n86); memcpy(fat+8192, s, na);
    snprintf(p, sizeof p, "%s/fat", dir); put(p, fat, 8192 + na);
    r = moc_read_signed_entitlements(p, out, sizeof out);
    CHECK(r == (long)strlen(xml) && strcmp(out, xml) == 0, "fat: chọn slice arm64");

    /* 6) cắt cụt giữa SuperBlob -> -1 */
    n = build_slice(s, 0x0100000cu, xml, 1);
    snprintf(p, sizeof p, "%s/trunc", dir); put(p, s, n - 20);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == -1, "cắt cụt -> -1");

    /* 7) blob entitlements vượt ngoài SuperBlob -> -1 */
    n = build_slice(s, 0x0100000cu, xml, 1);
    be32(s + 512 + 4, 40);  /* sblen quá nhỏ so với offset blob */
    snprintf(p, sizeof p, "%s/badoff", dir); put(p, s, n);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == -1, "offset blob sai -> -1");

    /* 8) cmdsize = 0 (vòng lặp vô hạn nếu không kiểm) -> -1 */
    n = build_slice(s, 0x0100000cu, xml, 1);
    le32(s + 32 + 4, 0);
    snprintf(p, sizeof p, "%s/cmd0", dir); put(p, s, n);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == -1, "cmdsize 0 -> -1");

    /* 9) rác + tệp không tồn tại + NULL path */
    unsigned char junk[64]; for(int i=0;i<64;i++) junk[i]=(unsigned char)(i*37+11);
    snprintf(p, sizeof p, "%s/junk", dir); put(p, junk, sizeof junk);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == -1, "rác -> -1");
    snprintf(p, sizeof p, "%s/khong-ton-tai", dir);
    CHECK(moc_read_signed_entitlements(p, out, sizeof out) == -1, "không tồn tại -> -1");
    CHECK(moc_read_signed_entitlements(NULL, out, sizeof out) == -1, "NULL path -> -1");

    /* 10) damaged files, thin and fat: an answer inside the buffer or an error (ASan/UBSan) */
    srand(7); static unsigned char d[16384]; snprintf(p, sizeof p, "%s/junk", dir);
    for(int k = 0; k < 20000; k++){
        size_t whole; if(k & 1){ whole = 8192 + na; memcpy(d, fat, whole); } else whole = build_slice(d, 0x0100000cu, xml, 1);
        for(int e = 1 + rand() % 4; e; e--){ static const unsigned char odd[] = {0, 1, 0x7f, 0x80, 0xff}; size_t at = (size_t)rand() % (rand() % 3 ? 80 : whole); if((k & 1) && rand() % 2) at += 8192; if(rand() % 4 == 0) at = ((k & 1) ? 8192 : 0) + 512 + (size_t)rand() % 60;
            if(at < whole) d[at] = rand() % 2 ? odd[rand() % 5] : (unsigned char)rand(); }
        put(p, d, rand() % 5 ? whole : (size_t)rand() % whole);
        size_t room = rand() % 3 ? sizeof out : (size_t)rand() % 200; long got = moc_read_signed_entitlements(p, out, room);
        if(got >= 0 && room && (size_t)got >= room){ CHECK(0, "longer than its buffer"); break; }
    }

    const char *names[] = {"thin","unsigned","noents","fat","trunc","badoff","cmd0","junk"};
    for(size_t i=0;i<sizeof names/sizeof *names;i++){ snprintf(p, sizeof p, "%s/%s", dir, names[i]); unlink(p); }
    rmdir(dir);
    if(fails){ fprintf(stderr, "ENTREADER FAIL (%d)\n", fails); return 1; }
    puts("ENTREADER OK");
    return 0;
}

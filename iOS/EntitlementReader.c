/* EntitlementReader.c — đọc entitlements ĐÃ KÝ từ chữ ký code của một Mach-O (thin hoặc fat).
 *
 * Vì sao: SecTaskCopyValueForEntitlement không thuộc SDK iOS công khai (chỉ macOS/Mac Catalyst).
 * Cách hợp lệ thay thế: đọc chính tệp thực thi của app (Bundle.main.executablePath) →
 * LC_CODE_SIGNATURE → SuperBlob (0xfade0cc0) → blob slot 5 (0xfade7171) = XML plist entitlements.
 * Đây là entitlement THẬT đã ký vào binary (codesign/ldid), KHÔNG phải Entitlements.plist nguồn.
 * Chỉ đọc tệp, không private API, không vượt sandbox. Mọi offset đều kiểm biên.
 */
#define _POSIX_C_SOURCE 200809L
#include <sys/types.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>

#define MR_FAT_MAGIC      0xcafebabeu
#define MR_FAT_MAGIC_64   0xcafebabfu
#define MR_MH_MAGIC       0xfeedfaceu
#define MR_MH_MAGIC_64    0xfeedfacfu
#define MR_LC_CODE_SIG    0x1du
#define MR_CS_SUPERBLOB   0xfade0cc0u
#define MR_CS_ENTS        0xfade7171u
#define MR_CS_SLOT_ENTS   5u
#define MR_CPU_ARM64      0x0100000cu
#define MR_MAX_NCMDS      4096u
#define MR_MAX_SIG        (64u * 1024u * 1024u)

static uint32_t rd_be32(const unsigned char *p){ return ((uint32_t)p[0]<<24)|((uint32_t)p[1]<<16)|((uint32_t)p[2]<<8)|p[3]; }
static uint32_t rd_le32(const unsigned char *p){ return ((uint32_t)p[3]<<24)|((uint32_t)p[2]<<16)|((uint32_t)p[1]<<8)|p[0]; }
static uint64_t rd_be64(const unsigned char *p){ return ((uint64_t)rd_be32(p)<<32)|rd_be32(p+4); }

static int rd_at(FILE *f, uint64_t off, void *buf, size_t n){
    if(off > (uint64_t)0x7fffffffffffffffULL) return -1;
    if(fseeko(f, (off_t)off, SEEK_SET) != 0) return -1;
    return fread(buf, 1, n, f) == n ? 0 : -1;
}

/* Tìm XML entitlements trong slice Mach-O bắt đầu tại `base`. Trả độ dài XML (>0), 0 nếu không có, -1 lỗi. */
static long slice_ents(FILE *f, uint64_t base, char *out, size_t cap){
    unsigned char h[32];
    if(rd_at(f, base, h, 28)) return -1;
    uint32_t magic = rd_le32(h);
    size_t hsz;
    if(magic == MR_MH_MAGIC_64) hsz = 32;
    else if(magic == MR_MH_MAGIC) hsz = 28;
    else return -1;
    uint32_t ncmds = rd_le32(h+16), sizeofcmds = rd_le32(h+20);
    if(ncmds > MR_MAX_NCMDS || sizeofcmds > 16u*1024u*1024u) return -1;
    uint64_t lc = base + hsz, end = lc + sizeofcmds;
    for(uint32_t i=0; i<ncmds; i++){
        unsigned char c[16];
        if(lc + 8 > end || rd_at(f, lc, c, 8)) return -1;
        uint32_t cmd = rd_le32(c), cmdsize = rd_le32(c+4);
        if(cmdsize < 8 || lc + cmdsize > end) return -1;
        if(cmd == MR_LC_CODE_SIG){
            if(cmdsize < 16 || rd_at(f, lc, c, 16)) return -1;
            uint32_t dataoff = rd_le32(c+8), datasize = rd_le32(c+12);
            if(datasize < 12 || datasize > MR_MAX_SIG) return -1;
            uint64_t sb = base + dataoff;
            unsigned char s[12];
            if(rd_at(f, sb, s, 12) || rd_be32(s) != MR_CS_SUPERBLOB) return -1;
            uint32_t sblen = rd_be32(s+4), count = rd_be32(s+8);
            if(sblen > datasize || sblen < 12 || count > (sblen - 12) / 8) return -1;
            for(uint32_t k=0; k<count; k++){
                unsigned char ix[8];
                if(rd_at(f, sb + 12 + (uint64_t)k*8, ix, 8)) return -1;
                if(rd_be32(ix) != MR_CS_SLOT_ENTS) continue;
                uint32_t boff = rd_be32(ix+4);
                unsigned char bh[8];
                if((uint64_t)boff + 8 > sblen || rd_at(f, sb + boff, bh, 8)) return -1;
                uint32_t bmagic = rd_be32(bh), blen = rd_be32(bh+4);
                if(bmagic != MR_CS_ENTS || blen < 8 || (uint64_t)boff + blen > sblen) return -1;
                size_t n = blen - 8;
                if(out && cap){
                    size_t m = n < cap - 1 ? n : cap - 1;
                    if(rd_at(f, sb + boff + 8, out, m)) return -1;
                    out[m] = 0;
                    if(m < n) return -1;            /* bộ đệm thiếu: không trả XML cắt cụt */
                }
                return (long)n;
            }
            return 0;                               /* có chữ ký nhưng không có entitlements */
        }
        lc += cmdsize;
    }
    return 0;                                       /* binary không ký */
}

/* API: XML entitlements đã ký của tệp `path` vào `out` (NUL-terminated).
 * Trả độ dài (>0) · 0 nếu không có entitlements/không ký · -1 nếu lỗi đọc/định dạng/bộ đệm thiếu.
 * Fat binary: ưu tiên slice arm64, không có thì slice đầu tiên. */
long moc_read_signed_entitlements(const char *path, char *out, size_t cap){
    if(!path) return -1;
    if(out && cap) out[0] = 0;
    FILE *f = fopen(path, "rb");
    if(!f) return -1;
    unsigned char h[8];
    long r = -1;
    if(rd_at(f, 0, h, 8) == 0){
        uint32_t m = rd_be32(h);
        if(m == MR_FAT_MAGIC || m == MR_FAT_MAGIC_64){
            uint32_t n = rd_be32(h+4);
            size_t asz = (m == MR_FAT_MAGIC) ? 20 : 32;
            uint64_t pick = 0; int have = 0;
            if(n > 0 && n <= 64){
                for(uint32_t i=0; i<n; i++){
                    unsigned char a[32];
                    if(rd_at(f, 8 + (uint64_t)i*asz, a, asz)) { have = 0; break; }
                    uint64_t off = (m == MR_FAT_MAGIC) ? rd_be32(a+8) : rd_be64(a+8);
                    if(!have){ pick = off; have = 1; }
                    if(rd_be32(a) == MR_CPU_ARM64){ pick = off; break; }
                }
            }
            if(have) r = slice_ents(f, pick, out, cap);
        } else {
            r = slice_ents(f, 0, out, cap);
        }
    }
    fclose(f);
    return r;
}

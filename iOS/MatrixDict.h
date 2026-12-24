/* MatrixDict — từ điển chữ dạng ma trận điểm (bitmap font) + tìm chữ / OCR theo từ điển trên ảnh đã nhị phân hoá.
   Tương thích ĐỊNH DẠNG DÒNG của trang matrix_dict / module dm.lua của bản gốc (suy từ client matrix_dict.js — phân tích tĩnh):
     chuẩn:     BITS$chữ$trái.phải.số_điểm$cao[.rộng]
     giản lược: BITS$chữ$số_điểm$cao$rộng
   BITS = hex, mã hoá THEO CỘT (cột 0 trên->dưới, rồi cột 1…), 4 bit/ký tự hex (bit cao trước), bù 0 tới bội 4;
   có thể có đuôi "@" + tối đa 3 bit thô "0/1". Thiếu "rộng" -> rộng = số_bit / cao (làm tròn xuống).
   Similarity 0..100, measured on the original: min(1 - missing / points, 1 - (missing + surplus) / cells) * 100, cut; 100 = the same picture.
   Thuần C (không Lua) — kiểm được trên Linux với ASan/UBSan. Không có trạng thái toàn cục ngoài bộ đếm bộ nhớ (atomic):
   nhiều luồng dùng các từ điển KHÁC nhau cùng lúc được; một từ điển chỉ đọc (tìm/OCR) song song được, thêm dòng thì không. */
#ifndef MOC_MATRIX_DICT_H
#define MOC_MATRIX_DICT_H
#include <stddef.h>

#define MD_MAX_SIDE   512        /* rộng/cao tối đa của 1 mẫu */
#define MD_MAX_GLYPHS 65536      /* số mẫu tối đa / từ điển */
#define MD_MAX_WORD   1024       /* byte tối đa của "chữ" (cũng là trần chữ cần tìm của md_find_word) */
/* độ dài tối đa 1 dòng: đủ cho dòng CHUẨN HOÁ lớn nhất (65536 hex của mẫu 512×512 + đuôi "@" + chữ 1024 byte + phần số),
   để mọi dòng md_dict_line xuất ra đều nạp lại được. */
#define MD_MAX_LINE   (64*1024 + 2048)
/* Trần bộ nhớ điểm ĐÃ GIẢI MÃ (1 byte/ô): mẫu khai báo rộng×cao lớn mà BITS ngắn vẫn tốn rộng×cao byte. */
#define MD_MAX_DICT_CELLS ((size_t)64 * 1024 * 1024)    /* mỗi từ điển */
#define MD_MAX_ALL_CELLS  ((size_t)256 * 1024 * 1024)   /* tổng mọi từ điển đang sống trong tiến trình */
/* Trần số phép thử khi GHÉP ký tự có quay lui (mỗi lần md_find_word) — vượt -> MD_TOOMANY. */
#ifndef MD_MAX_CHAIN_WORK
#define MD_MAX_CHAIN_WORK 20000000L   /* test có thể hạ (-DMD_MAX_CHAIN_WORK=…) để kiểm nhánh vượt trần */
#endif

typedef struct md_dict md_dict;
typedef struct { int x, y, w, h, glyph, sim, line; } md_box;   /* toạ độ trong ảnh, sim 0..100, line: dòng (md_ocr) */
typedef int (*md_cancel_fn)(void *ctx);                   /* != 0 -> dừng (vd. người dùng bấm Dừng) */

enum { MD_FOUND = 1, MD_NOTFOUND = 0, MD_CANCELLED = -1, MD_NOMEM = -2, MD_TOOMANY = -3 };

md_dict *md_dict_new(void);
void     md_dict_free(md_dict *d);
int      md_dict_count(const md_dict *d);
/* Thêm 1 dòng. 1 = đã thêm, 0 = sai định dạng (err nhận lý do), -2 = hết bộ nhớ / quá MD_MAX_GLYPHS /
   vượt trần điểm giải mã (MD_MAX_DICT_CELLS, MD_MAX_ALL_CELLS) — err nhận lý do. */
int      md_dict_add_line(md_dict *d, const char *line, size_t len, char *err, size_t errcap);
/* After md_dict_add_line: takes the last glyph out again when the same one (word, size, points) is there already. 1 = taken out. */
int      md_dict_drop_repeated(md_dict *d);
/* Number (as md_dict_line and md_dict_glyph count) of the k-th glyph in the order of the original, see MatrixDict.c. -1 = none. */
int      md_dict_nth(md_dict *d, int k);
/* An empty dictionary gets as many buckets as another one: a copy in the original lists its lines in the order this gives. */
void     md_dict_like(md_dict *d, const md_dict *from);
/* Takes out the glyph with exactly this line. 1 = done, 0 = not there. */
int      md_dict_remove(md_dict *d, const char *line, size_t len);
/* Nạp nhiều dòng (\n, \r\n); dòng trống bỏ qua. Trả số mẫu đã thêm, hoặc -1 (dòng sai: err có số dòng, KHÔNG thêm gì)
   / -2 (hết bộ nhớ / vượt trần: err có số dòng + lý do, KHÔNG thêm gì). */
int      md_dict_load(md_dict *d, const char *text, size_t len, char *err, size_t errcap);
/* Thông tin mẫu thứ i (0-based): chữ (không kết thúc NUL — dùng *wlen), rộng, cao. NULL nếu i sai. */
const char *md_dict_glyph(const md_dict *d, int i, size_t *wlen, int *w, int *h);
/* Dòng chuẩn hoá của mẫu i ("BITS$chữ$trái.phải.điểm$cao.rộng") vào buf; trả độ dài cần (không tính NUL). */
size_t   md_dict_line(const md_dict *d, int i, char *buf, size_t cap);

/* fg: W*H byte, khác 0 = điểm chữ. Tìm "word" (UTF-8, <= MD_MAX_WORD byte — dài hơn: MD_TOOMANY):
   ưu tiên mẫu có đúng chữ đó; không có -> ghép từng ký tự (mỗi ký tự là 1 mẫu). Ký tự kế nằm HẲN bên phải ký tự trước
   (x >= x_trước + rộng_trước, không dùng lại cột/điểm), khoảng trống x - (x_trước + rộng_trước) <= max(2, cao_trước),
   lệch dọc |y - y_trước| <= max(1, cao_trước / 2). Thứ tự thử: x tăng, lệch dọc nhỏ trước (0, -1, +1, …), thứ tự mẫu;
   có QUAY LUI (ứng viên giữa đi vào ngõ cụt thì thử ứng viên kế) + nhớ trạng thái thất bại; vượt MD_MAX_CHAIN_WORK
   phép thử -> MD_TOOMANY. Quét điểm đầu theo hàng (trên->dưới, trái->phải), trả vị trí ĐẦU TIÊN.
   boxes: tối đa boxcap ô (mỗi ký tự 1 ô), *nbox = số ô. */
int md_find_word(const md_dict *d, const unsigned char *fg, int W, int H, int sim, const char *word, size_t wlen,
                 md_box *boxes, int boxcap, int *nbox, md_cancel_fn cancel, void *ctx);
/* Nhận dạng cả ảnh: mọi vị trí khớp, chọn tham lam không chồng lấn (độ giống cao trước, mẫu lớn trước),
   sắp theo dòng (trên->dưới) rồi x. *out cấp phát bằng malloc (người gọi free). */
int md_ocr(const md_dict *d, const unsigned char *fg, int W, int H, int sim, md_box **out, int *nout,
           md_cancel_fn cancel, void *ctx);
int md_ocr_over(const md_dict *d, const unsigned char *fg, int W, int H, int sim, double over, md_box **out, int *nout,
                md_cancel_fn cancel, void *ctx);

#endif

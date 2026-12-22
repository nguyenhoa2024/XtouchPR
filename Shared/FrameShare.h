/* Khung hình dùng chung giữa phần mở rộng ghi màn hình (ReplayKit Broadcast Upload Extension) và ứng dụng, qua một tệp ánh xạ bộ nhớ trong App Group.
   Chỉ dùng API công khai của Apple; người dùng tự bấm bắt đầu ghi. Chưa bật mặc định: cần App Group (docs/APPLE-PERMISSION-MATRIX.md). Test: tests/frameshare.c. */
#ifndef MOC_FRAME_SHARE_H
#define MOC_FRAME_SHARE_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct MocFrameShare MocFrameShare;
enum { MOC_FRAME_420F = 0, MOC_FRAME_420V = 1, MOC_FRAME_BGRA = 2 };       /* Y + CbCr xen kẽ (đủ dải / dải video) hoặc BGRA */
enum { MOC_FRAME_BT601 = 0, MOC_FRAME_BT709 = 1 };
/* writer 1: tạo tệp khi chưa có. NULL = không mở được. */
MocFrameShare *moc_frame_open(const char *path, int writer);
void moc_frame_close(MocFrameShare *s);
/* Bên ghi: có ai đọc trong `seconds` giây gần đây không (không có -> nên bỏ bớt khung để tiết kiệm pin). */
int moc_frame_wanted(MocFrameShare *s, double seconds);
/* Ghi một khung. p1/s1 chỉ dùng cho 420. 0 = xong. */
int moc_frame_write(MocFrameShare *s, int format, int matrix, int w, int h, const void *p0, size_t s0, const void *p1, size_t s1, int orientation);
/* Màn hình không đổi (ReplayKit ngừng gửi khung): báo khung hiện có vẫn đúng. */
void moc_frame_touch(MocFrameShare *s);
/* Báo phiên ghi đã dừng (khung cũ hết giá trị). */
void moc_frame_stop(MocFrameShare *s);
/* Tuổi khung mới nhất (giây); < 0 = chưa có / đã dừng. */
double moc_frame_age(MocFrameShare *s);
/* Đọc khung mới nhất thành RGBA (free()), co giãn về want_w × want_h khi > 0. Trả 0 xong · 1 không có khung đủ mới · 2 bên ghi đang ghi liên tục · 3 thiếu bộ nhớ/tệp hỏng · 4 khung nằm ngang trong khi cần dọc (hoặc ngược lại). */
int moc_frame_read(MocFrameShare *s, double max_age, int want_w, int want_h, int *w, int *h, int *orientation, unsigned char **rgba);
#ifdef __cplusplus
}
#endif
#endif

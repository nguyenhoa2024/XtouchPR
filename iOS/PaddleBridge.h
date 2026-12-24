/* PaddleBridge.h: Paddle Lite 2.14 for image:paddle_ocr, ocr_text{engine = "paddle"} and the detectors of image.cv (Lua side: Lua/compat/image_paddle.lua). One call runs one model once; pictures and
   answers are prepared there. The library ends the process on a model it cannot read, so moc_paddle_open looks at the whole file first. */
#ifndef MOC_PADDLE_BRIDGE_H
#define MOC_PADDLE_BRIDGE_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { const void *data; int whole; int64_t shape[4]; int rank; } MocPaddleInput;      /* whole: int32_t instead of float */
typedef struct { const float *data; int64_t shape[8]; int rank; } MocPaddleOutput;               /* belongs to the model, until its next run */
void *moc_paddle_open(const char *path, char *why, size_t room);             /* a model in the format of Paddle Lite (*.nb); NULL = why */
int moc_paddle_run(void *model, const MocPaddleInput *in, int count, MocPaddleOutput *out, char *why, size_t room);      /* 0 = done; the first output */
void moc_paddle_close(void *model);
const char *moc_paddle_version(void);
#ifdef __cplusplus
}
#endif
#endif

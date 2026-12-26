/* NcnnBridge.h: ncnn 20260526 (third_party/ncnn) for require('ncnn'), yolo_ncnn and paddleocr_ncnn. Implemented by third_party/ncnn/moc/NcnnBridge.cpp in the static library MocNcnn;
   the Lua side is Lua/compat/image_ncnn.c and image_ncnn.lua. Numbers are float32. A shape is written as scripts see it: {w}, {h, w}, {c, h, w} or {c, d, h, w}. */
#ifndef MOC_NCNN_BRIDGE_H
#define MOC_NCNN_BRIDGE_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { int threads; int light; int winograd; int sgemm; int packing; int int8; } MocNcnnOptions;      /* threads 0 = the library's choice; the others -1 = the library's default, 0 off, 1 on */
enum { MOC_NCNN_PARAM = 1, MOC_NCNN_MODEL = 2, MOC_NCNN_MEMORY = 3 };
const char *moc_ncnn_version(void);                                          /* "1.0.20260526" */
void *moc_ncnn_open(const char *param, const char *model, const MocNcnnOptions *o, int *why);      /* a .param file (text) and its .bin; NULL: *why is MOC_NCNN_PARAM, _MODEL or _MEMORY */
void moc_ncnn_close(void *net);                                              /* every extractor of it must be closed before */
int moc_ncnn_names(void *net, int outputs, int at, const char **name);       /* the at-th input (outputs = 0) or output blob, from 0; returns how many there are */
void *moc_ncnn_extractor(void *net, const MocNcnnOptions *o);                /* one forward pass: blobs that were computed stay */
void moc_ncnn_extractor_close(void *ex);
/* name NULL: the blob with that index. shape and data are copied. 0 done, 1 no such blob or the library refused, 2 bad shape, 3 out of memory. */
int moc_ncnn_input(void *ex, const char *name, int index, const float *data, const int *shape, int rank);
/* 0 done: *data belongs to the caller (free), shape[0..*rank-1] as above. 1 no such blob or the pass failed, 3 out of memory. */
int moc_ncnn_extract(void *ex, const char *name, int index, float **data, int *shape, int *rank);
#ifdef __cplusplus
}
#endif
#endif

/* The system's video files (H.264 or Motion JPEG in MP4 / MOV) for image.cv.videoio: iOS/VideoHost.swift over AVFoundation; tests/videohost.h for the PC test build (a raw container).
   All functions are weak: a build without the host keeps the Motion JPEG path only. Handles are > 0; 0 = failed, with *err (malloc) when the system gave a reason. */
#ifndef MOC_VIDEO_HOST_H
#define MOC_VIDEO_HOST_H
#include <stdint.h>
extern int moc_host_video_usable(void) __attribute__((weak));                                                     /* 1 when files can be read and written */
/* Reader. fourcc: 5 bytes, the codec of the track as text ("avc1"). frames: the length of the track times its rate, rounded. Pictures come as they are stored (see VideoHost.swift). */
extern int64_t moc_host_video_open(const char *path, int *width, int *height, double *fps, int64_t *frames, char *fourcc, char **err) __attribute__((weak));
extern int moc_host_video_read(int64_t reader, unsigned char *bgr, int width, int height) __attribute__((weak));    /* 0: the next picture, width x height x 3 (blue, green, red); 1: no more */
extern int moc_host_video_seek(int64_t reader, int64_t frame) __attribute__((weak));                              /* 0: the next read gives this picture (counted from 0) */
extern void moc_host_video_close(int64_t reader) __attribute__((weak));
/* Writer: H.264, or Motion JPEG when jpeg is not 0; the container follows the extension (.mov, .m4v, else MP4). A file of that name is replaced. */
extern int64_t moc_host_video_create(const char *path, double fps, int width, int height, int jpeg, char **err) __attribute__((weak));
extern int moc_host_video_append(int64_t writer, const unsigned char *bgr, int width, int height, char **err) __attribute__((weak));      /* 0 written */
extern int moc_host_video_finish(int64_t writer, char **err) __attribute__((weak));                               /* ends the file and forgets the handle; 0 when the file is complete */
#endif

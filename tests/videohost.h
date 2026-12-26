/* The video host of iOS/VideoHost.h for the PC test build (included by tests/hoststub.c): the same interface over a raw container, so that the Lua side of image.cv.videoio (routing,
   arguments, conversion of the pictures, lifetime of the handles) is exercised without AVFoundation. NOT a video codec and never part of the application.
   File: "MOCRAWV1", width, height (int32), frames per second (double), then the pictures, width x height x 3 bytes each. A file that was not finished has no trailer "MOCRAWEND" and does not open.
   The process value "stub.video" = "absent" makes the host answer as a build without it; "stub.video.open" counts the handles that are open. */
#include <stdint.h>
#include <stdio.h>
typedef struct { FILE *f; int w, h, writer; int64_t frames, at; char path[4096]; } StubVideo;
static StubVideo *stub_videos[64];
static void stub_video_count(void){ int n = 0; for(int i = 0; i < 64; i++) if(stub_videos[i]) n++; char b[16]; snprintf(b, sizeof b, "%d", n); moc_proc_set("stub.video.open", b); }
static int64_t stub_video_add(StubVideo *v){ for(int i = 0; i < 64; i++) if(!stub_videos[i]){ stub_videos[i] = v; stub_video_count(); return i + 1; } fclose(v->f); free(v); return 0; }
static StubVideo *stub_video(int64_t id, int writer){ if(id < 1 || id > 64) return NULL; StubVideo *v = stub_videos[id - 1]; return v && v->writer == writer ? v : NULL; }
static void stub_video_drop(int64_t id){ StubVideo *v = stub_videos[id - 1]; stub_videos[id - 1] = NULL; if(v->f) fclose(v->f); free(v); stub_video_count(); }
int moc_host_video_usable(void){ return !stub_is("stub.video", "absent"); }
int64_t moc_host_video_open(const char *path, int *width, int *height, double *fps, int64_t *frames, char *fourcc, char **err){
    FILE *f = fopen(path, "rb"); char magic[8], end[9]; int32_t wh[2]; double rate;
    if(!f || fread(magic, 1, 8, f) != 8 || memcmp(magic, "MOCRAWV1", 8) || fread(wh, 4, 2, f) != 2 || fread(&rate, 8, 1, f) != 1 || wh[0] <= 0 || wh[1] <= 0
       || fseek(f, -9, SEEK_END) || fread(end, 1, 9, f) != 9 || memcmp(end, "MOCRAWEND", 9)){ if(f) fclose(f); if(err) *err = strdup("not a video file"); return 0; }
    long size = ftell(f); StubVideo *v = calloc(1, sizeof *v); if(!v){ fclose(f); return 0; }
    v->f = f; v->w = wh[0]; v->h = wh[1]; v->frames = (size - 24 - 9) / ((long)v->w * v->h * 3);
    *width = v->w; *height = v->h; *fps = rate; *frames = v->frames; memcpy(fourcc, "avc1", 5); return stub_video_add(v);
}
int moc_host_video_read(int64_t id, unsigned char *bgr, int width, int height){
    StubVideo *v = stub_video(id, 0); if(!v || width != v->w || height != v->h || v->at >= v->frames) return 1;
    size_t n = (size_t)v->w * (size_t)v->h * 3; if(fseek(v->f, 24 + (long)(v->at * (int64_t)n), SEEK_SET) || fread(bgr, 1, n, v->f) != n) return 1;
    v->at++; return 0;
}
int moc_host_video_seek(int64_t id, int64_t frame){ StubVideo *v = stub_video(id, 0); if(!v || frame < 0) return 1; v->at = frame; return 0; }
void moc_host_video_close(int64_t id){ if(stub_video(id, 0)) stub_video_drop(id); }
int64_t moc_host_video_create(const char *path, double fps, int width, int height, int jpeg, char **err){
    (void)jpeg;
    if(strstr(path, "refused")){ if(err) *err = strdup("the encoder refused"); return 0; }
    remove(path); FILE *f = fopen(path, "wb"); if(!f){ if(err) *err = strdup("cannot create the file"); return 0; }
    StubVideo *v = calloc(1, sizeof *v); if(!v){ fclose(f); return 0; }
    int32_t wh[2] = { width, height }; fwrite("MOCRAWV1", 1, 8, f); fwrite(wh, 4, 2, f); fwrite(&fps, 8, 1, f);
    v->f = f; v->w = width; v->h = height; v->writer = 1; snprintf(v->path, sizeof v->path, "%s", path); return stub_video_add(v);
}
int moc_host_video_append(int64_t id, const unsigned char *bgr, int width, int height, char **err){
    StubVideo *v = stub_video(id, 1); if(!v || width != v->w || height != v->h){ if(err) *err = strdup("frame size differs from writer"); return 1; }
    size_t n = (size_t)width * (size_t)height * 3; if(fwrite(bgr, 1, n, v->f) != n) return 1;
    v->frames++; return 0;
}
int moc_host_video_finish(int64_t id, char **err){                         /* as the phone: no picture, no file */
    StubVideo *v = stub_video(id, 1); if(!v) return 1;
    int empty = v->frames == 0; char path[4096]; snprintf(path, sizeof path, "%s", v->path);
    if(!empty) fwrite("MOCRAWEND", 1, 9, v->f);
    stub_video_drop(id); if(empty){ remove(path); if(err) *err = strdup("no frames were written"); return 1; }
    return 0;
}

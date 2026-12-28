/* Natives of image.cv.videoio for the files the system reads and writes (H.264 in MP4 / MOV): a thin layer over iOS/VideoHost.h. The Lua side (image_cv_video.lua) checks the arguments,
   keeps the position and owns the handles; the Motion JPEG path in AVI does not come here. */
#include "compat.h"
#include "Bridge.h"
#include "VideoHost.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
extern const char *moc_path_map(const char *path, char *buf);              /* Lua/mocpath.h */

typedef struct { int rows, cols, ch, type; unsigned char *data; } Mat;      /* the matrix of image_cv.c, as it lays it out; type 0 = uint8 */
static Mat *frame(lua_State *L, int i){ Mat *m=(Mat*)luaL_checkudata(L,i,"cv.mat"); if(!m->data) luaL_argerror(L,i,"the cv.mat has been destroyed"); if(m->type!=0 || m->ch!=3) luaL_argerror(L,i,"expected uint8 matrix with three channels"); return m; }
static int failed(lua_State *L, char *err, const char *otherwise){ luaL_pushfail(L); lua_pushstring(L,err?err:otherwise); free(err); return 2; }
static int usable(void){ return moc_host_video_usable && moc_host_video_open && moc_host_video_read && moc_host_video_seek && moc_host_video_close && moc_host_video_create && moc_host_video_append && moc_host_video_finish && moc_host_video_usable(); }

/* () -> boolean */
static int h_usable(lua_State *L){ lua_pushboolean(L,usable()); return 1; }
/* (path) -> handle, width, height, frames per second, frames, codec | nil */
static int h_open(lua_State *L){
    const char *path=luaL_checkstring(L,1); if(!usable()) return 0;
    char pm[4096], four[5]={0}, *err=NULL; int w=0, h=0; double fps=0; int64_t frames=0;
    int64_t id=moc_host_video_open(moc_fs_readable(path,pm),&w,&h,&fps,&frames,four,&err); free(err);
    if(id<=0) return 0;
    if(w<=0 || h<=0 || w>16384 || h>16384){ moc_host_video_close(id); return 0; }
    four[4]=0; if(!(fps>0) || fps>1e9) fps=0; if(frames<0) frames=0;
    lua_pushinteger(L,(lua_Integer)id); lua_pushinteger(L,w); lua_pushinteger(L,h); lua_pushnumber(L,fps); lua_pushinteger(L,(lua_Integer)frames); lua_pushstring(L,four); return 6;
}
/* (handle, matrix uint8 x 3, filled) -> true | false at the end */
static int h_read(lua_State *L){ int64_t id=(int64_t)luaL_checkinteger(L,1); Mat *m=frame(L,2); lua_pushboolean(L,usable() && id>0 && moc_host_video_read(id,m->data,m->cols,m->rows)==0); return 1; }
/* (handle, frame from 0) -> boolean */
static int h_seek(lua_State *L){ int64_t id=(int64_t)luaL_checkinteger(L,1); lua_Integer at=luaL_checkinteger(L,2); lua_pushboolean(L,usable() && id>0 && at>=0 && moc_host_video_seek(id,(int64_t)at)==0); return 1; }
static int h_close(lua_State *L){ int64_t id=(int64_t)luaL_checkinteger(L,1); if(id>0 && moc_host_video_close) moc_host_video_close(id); return 0; }
/* (path, frames per second, width, height, Motion JPEG?) -> handle | nil, reason */
static int h_create(lua_State *L){
    const char *path=luaL_checkstring(L,1); double fps=luaL_checknumber(L,2); int w=(int)luaL_checkinteger(L,3), h=(int)luaL_checkinteger(L,4); char *err=NULL;
    if(!usable()) return failed(L,NULL,"the system's video encoder is not available");
    char pm[4096]; int64_t id=moc_host_video_create(moc_path_map(path,pm),fps,w,h,lua_toboolean(L,5),&err); if(id<=0) return failed(L,err,"could not open video writer");
    free(err); lua_pushinteger(L,(lua_Integer)id); return 1;
}
/* (handle, matrix uint8 x 3) -> true | false, reason */
static int h_append(lua_State *L){
    int64_t id=(int64_t)luaL_checkinteger(L,1); Mat *m=frame(L,2); char *err=NULL;
    if(!usable() || id<=0 || moc_host_video_append(id,m->data,m->cols,m->rows,&err)){ lua_pushboolean(L,0); lua_pushstring(L,err?err:"could not write video frame"); free(err); return 2; }
    free(err); lua_pushboolean(L,1); return 1;
}
/* (handle) -> true | false, reason. The handle is gone either way. */
static int h_finish(lua_State *L){
    int64_t id=(int64_t)luaL_checkinteger(L,1); char *err=NULL;
    if(id<=0 || !moc_host_video_finish || moc_host_video_finish(id,&err)){ lua_pushboolean(L,0); lua_pushstring(L,err?err:"could not finish video file"); free(err); return 2; }
    free(err); lua_pushboolean(L,1); return 1;
}
static const luaL_Reg H[]={ {"h264_usable",h_usable}, {"h264_open",h_open}, {"h264_read",h_read}, {"h264_seek",h_seek}, {"h264_close",h_close}, {"h264_create",h_create}, {"h264_append",h_append}, {"h264_finish",h_finish}, {NULL,NULL} };
/* Adds the natives to the table on top of the stack (the natives of image_cv_video.c). */
void moc_image_cv_h264(lua_State *L){ luaL_setfuncs(L,H,0); }

// The image object shared by iOS/AutoBridge.c (owner) and Lua/compat/image*.c.
#ifndef MOC_IMAGE_OBJECT_H
#define MOC_IMAGE_OBJECT_H
#include <stddef.h>
#include "lua.h"
#define IMG_MT  "image_object"                                              /* the name argument errors show, as in the original */
typedef struct { int w, h; unsigned char *rgba; size_t accounted; int dark_fg, opaque, turned; } Img;      /* straight RGBA; opaque: every pixel is known to have alpha 255. turned: quarter turns to the right (1..3) that the
   pixels still have to make, w and h are those after them; only img:turn_* leaves that behind, and check_img (so every function here) does it before anybody sees the pixels */
Img *moc_img_live(lua_State *L, int idx);                                    /* image that is not destroyed, or an argument error */
unsigned char *moc_img_create(lua_State *L, int w, int h);                   /* pushes a new image; NULL = no memory (the pushed value is then empty). Checks size and budget, raises on a bad size */
unsigned char *moc_img_blank(lua_State *L, int w, int h);                    /* the same, but a side may be 0 */
void moc_img_unmultiply(unsigned char *rgba, int w, int h);
const unsigned char *moc_img_multiplied(lua_State *L, Img *im);              /* premultiplied pixels; a copy is owned by a new value on the stack */
void moc_native_grew(lua_State *L, size_t n);                                 /* n more bytes outside Lua belong to an object on the stack: may start the collector */
int moc_img_stop(void);                                                      /* the user pressed Stop */
int moc_img_stop_error(lua_State *L);
#endif

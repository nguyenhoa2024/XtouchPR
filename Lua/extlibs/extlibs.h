#ifndef MOC_EXTLIBS_H
#define MOC_EXTLIBS_H
/* Thư viện nguồn mở mà handbook gốc liệt kê: sqlite3, iconv, socket/mime/ltn12, openssl, lcurl/cURL, unix.
   Đăng ký vào package.preload; chỉ nạp khi script require. */
#include <stddef.h>
#include <stdint.h>
#include "lua.h"
#include "lauxlib.h"

typedef struct { const char *name, *chunk; const unsigned char *data; size_t size; } MocLuaModule;
extern const MocLuaModule MOC_EXTLIBS_LUA[], MOC_LUASOCKET_LUA[];      /* *_embed.c */

/* Phần engine (iOS/AutoBridge.c) cho mượn. */
typedef struct {
    int (*stopping)(void);                  /* !=0: đang có yêu cầu Dừng/exit/restart */
    int (*check)(lua_State *L);             /* ném yêu cầu đó (không trả về) hoặc trả 0 */
    int (*sockets_on)(void);                /* công tắc "socket thô" trong Cài đặt */
    lua_CFunction open_socket;              /* socket.core đã bọc: lời gọi bị Dừng ném lỗi ngay */
    int (*chdir)(const char *path);         /* 0 hoặc errno; engine trả thư mục cũ khi script kết thúc */
    const luaL_Reg *natives;                /* http, http_result, ftp_start, ftp_result, random, b64enc, b64dec, hexenc, hexdec, urlenc, urldec */
    void (*md5)(uint32_t *, const unsigned char *), (*sha1)(uint32_t *, const unsigned char *), (*sha256)(uint32_t *, const unsigned char *);
    void (*sha512)(uint64_t *, const unsigned char *);
} MocExtHost;
void moc_extlibs_register(lua_State *L, const MocExtHost *host);        /* bảng package.preload ở đỉnh stack */
void moc_extlibs_end(void);                                             /* sau lua_close: gỡ mọi móc, trả umask */
#endif

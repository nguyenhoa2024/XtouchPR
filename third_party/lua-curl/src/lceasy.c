/******************************************************************************
* Author: Alexey Melnichuk <alexeymelnichuck@gmail.com>
*
* Copyright (C) 2014-2021 Alexey Melnichuk <alexeymelnichuck@gmail.com>
*
* Licensed according to the included 'LICENSE' document
*
* This file is part of Lua-cURL library.
******************************************************************************/

#include "lcurl.h"
#include "lceasy.h"
#include "lcerror.h"
#include "lcutils.h"
#include "lchttppost.h"
#include "lcshare.h"
#include "lcmulti.h"
#include "lcmime.h"
#include "lcurlapi.h"
#include "lcmoc.h"
#include <memory.h>
#include <limits.h>

static const char *LCURL_ERROR_TAG = "LCURL_ERROR_TAG";

#define LCURL_EASY_NAME LCURL_PREFIX" Easy"
static const char *LCURL_EASY = LCURL_EASY_NAME;

#if LCURL_CURL_VER_GE(7,21,5)
#  define LCURL_E_UNKNOWN_OPTION CURLE_UNKNOWN_OPTION
#else
#  define LCURL_E_UNKNOWN_OPTION CURLE_UNKNOWN_TELNET_OPTION
#endif

/* Before call curl_XXX function which can call any callback
 * need set Current Lua thread pointer in easy/multi contexts.
 * But it also possible that we already in callback call.
 * E.g. `curl_easy_pause` function may be called from write callback.
 * and it even may be called in different thread.
 * ```Lua
 * multi:add_handle(easy)
 * easy:setopt_writefunction(function(...)
 *   coroutine.wrap(function() multi:add_handle(easy2) end)()
 * end)
 * ```
 * So we have to restore previews Lua state in callback contexts.
 * But if previews Lua state is NULL then we can just do not set it back.
 * But set it to NULL make easier to debug code.
 */
void lcurl__easy_assign_lua(lua_State *L, lcurl_easy_t *p, lua_State *value, int assign_multi){
  if(p->multi && assign_multi){
    lcurl__multi_assign_lua(L, p->multi, value, 1);
  }
  else{
    p->L = value;
    if(p->post){
      p->post->L = value;
    }
#if LCURL_CURL_VER_GE(7,56,0)
    if(p->mime){
      lcurl_mime_set_lua(L, p->mime, value);
    }
#endif
  }
}

//{

static size_t lcurl_write_default(char *ptr, size_t size, size_t nmemb, void *arg);

/* XtouchPR: what every handle has. A transfer without a writer prints with io.write, as the original does with stdout. */
static void lcurl_easy_defaults(lcurl_easy_t *p){
  curl_easy_setopt(p->curl, CURLOPT_NOSIGNAL, 1L);
  curl_easy_setopt(p->curl, CURLOPT_QUICK_EXIT, 1L);      /* closing does not wait for the thread that resolves a name */
  curl_easy_setopt(p->curl, CURLOPT_WRITEFUNCTION, lcurl_write_default);
  curl_easy_setopt(p->curl, CURLOPT_WRITEDATA, p);
}

/* In use: one of its callbacks is running. */
static int lcurl_easy_busy(const lcurl_easy_t *p){ return p->busy || (p->multi && p->multi->busy); }

int lcurl_easy_create(lua_State *L, int error_mode){
  lcurl_easy_t *p;
  int i;

  lua_settop(L, 1); /* options */

  p = lutil_newudatap(L, lcurl_easy_t, LCURL_EASY);

  p->curl = curl_easy_init();

  p->err_mode    = error_mode;
  if(!p->curl) return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, CURLE_FAILED_INIT);

  p->magic            = LCURL_EASY_MAGIC;
  p->L                = NULL;
  p->post             = NULL;
  p->multi            = NULL;
#if LCURL_CURL_VER_GE(7,56,0)
  p->mime             = NULL;
#endif
  p->storage          = lcurl_storage_init(L);
  p->wr.cb_ref        = p->wr.ud_ref    = LUA_NOREF;
  p->rd.cb_ref        = p->rd.ud_ref    = LUA_NOREF;
  p->hd.cb_ref        = p->hd.ud_ref    = LUA_NOREF;
  p->pr.cb_ref        = p->pr.ud_ref    = LUA_NOREF;
  p->seek.cb_ref      = p->seek.ud_ref  = LUA_NOREF;
  p->debug.cb_ref     = p->debug.ud_ref = LUA_NOREF;
  p->match.cb_ref     = p->match.ud_ref = LUA_NOREF;
  p->chunk_bgn.cb_ref = p->chunk_bgn.ud_ref = LUA_NOREF;
  p->chunk_end.cb_ref = p->chunk_end.ud_ref = LUA_NOREF;
#if LCURL_CURL_VER_GE(7,19,6)
  p->ssh_key.cb_ref   = p->ssh_key.ud_ref   = LUA_NOREF;
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  p->trailer.cb_ref   = p->trailer.ud_ref   = LUA_NOREF;
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  p->hstsread.cb_ref  = p->hstsread.ud_ref  = LUA_NOREF;
  p->hstswrite.cb_ref = p->hstswrite.ud_ref = LUA_NOREF;
#endif
  p->rbuffer.ref      = LUA_NOREF;
  p->busy             = 0;
  p->curlu            = NULL;
  for(i = 0; i < LCURL_LIST_COUNT; ++i){
    p->lists[i] = LUA_NOREF;
  }
  lcurl_easy_defaults(p);

  if(lua_type(L, 1) == LUA_TTABLE){
    int ret = lcurl_utils_apply_options(L, 1, 2, 1, p->err_mode, LCURL_ERROR_EASY, LCURL_E_UNKNOWN_OPTION);
    if(ret) return ret;
    assert(lua_gettop(L) == 2);
  }

  return 1;
}

lcurl_easy_t *lcurl_geteasy_at(lua_State *L, int i){
  lcurl_easy_t *p = (lcurl_easy_t *)lutil_checkudatap (L, i, LCURL_EASY);
  luaL_argcheck (L, p != NULL, 1, LCURL_EASY_NAME" object expected");
  return p;
}

static int lcurl_easy_to_s(lua_State *L){
  lcurl_easy_t *p = (lcurl_easy_t *)lutil_checkudatap (L, 1, LCURL_EASY);
  lua_pushfstring(L, LCURL_EASY_NAME" (%p)", (void*)p);
  return 1;
}

static int lcurl_easy_cleanup_storage(lua_State *L, lcurl_easy_t *p){
  int i;

  if(p->storage != LUA_NOREF){
    p->storage = lcurl_storage_free(L, p->storage);
  }

  p->post = NULL;
  p->curlu = NULL;
#if LCURL_CURL_VER_GE(7,56,0)
  p->mime = NULL;
#endif

  luaL_unref(L, LCURL_LUA_REGISTRY, p->wr.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->wr.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->rd.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->rd.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->pr.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->pr.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->seek.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->seek.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->debug.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->debug.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->match.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->match.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_bgn.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_bgn.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_end.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_end.ud_ref);
#if LCURL_CURL_VER_GE(7,19,6)
  luaL_unref(L, LCURL_LUA_REGISTRY, p->ssh_key.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->ssh_key.ud_ref);
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  luaL_unref(L, LCURL_LUA_REGISTRY, p->trailer.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->trailer.ud_ref);
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstsread.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstsread.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstswrite.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstswrite.ud_ref);
#endif
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hd.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hd.ud_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->rbuffer.ref);

  p->wr.cb_ref        = p->wr.ud_ref        = LUA_NOREF;
  p->rd.cb_ref        = p->rd.ud_ref        = LUA_NOREF;
  p->hd.cb_ref        = p->hd.ud_ref        = LUA_NOREF;
  p->pr.cb_ref        = p->pr.ud_ref        = LUA_NOREF;
  p->seek.cb_ref      = p->seek.ud_ref      = LUA_NOREF;
  p->debug.cb_ref     = p->debug.ud_ref     = LUA_NOREF;
  p->match.cb_ref     = p->match.ud_ref     = LUA_NOREF;
  p->chunk_bgn.cb_ref = p->chunk_bgn.ud_ref = LUA_NOREF;
  p->chunk_end.cb_ref = p->chunk_end.ud_ref = LUA_NOREF;
#if LCURL_CURL_VER_GE(7,19,6)
  p->ssh_key.cb_ref   = p->ssh_key.ud_ref   = LUA_NOREF;
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  p->trailer.cb_ref   = p->trailer.ud_ref   = LUA_NOREF;
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  p->hstsread.cb_ref  = p->hstsread.ud_ref  = LUA_NOREF;
  p->hstswrite.cb_ref = p->hstswrite.ud_ref = LUA_NOREF;
#endif
  p->rbuffer.ref  = LUA_NOREF;

  for(i = 0; i < LCURL_LIST_COUNT; ++i){
    p->lists[i] = LUA_NOREF;
  }
  return 0;
}

static int lcurl_easy_cleanup(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lua_settop(L, 1);

  if(p->curl && lcurl_easy_busy(p)){            /* XtouchPR: closed (or collected) inside a callback */
    lcurl_moc_bury(L, 1, p);
    return 0;
  }

  if(p->multi){
    LCURL_UNUSED_VAR CURLMcode code = lcurl__multi_remove_handle(L, p->multi, p);

    //! @todo what I can do if I can not remove it???
  }

  if(p->curl){
    lua_State *curL;

    // In my tests when I cleanup some easy handle. 
    // timerfunction called only for single multi handle.
    // Also may be this function may call `close` callback
    // for `curl_mimepart` structure.
    curL = p->L; lcurl__easy_assign_lua(L, p, L, 1);
    curl_easy_cleanup(p->curl);
#ifndef LCURL_RESET_NULL_LUA
    if(curL != NULL)
#endif
    lcurl__easy_assign_lua(L, p, curL, 1);

    p->curl = NULL;
  }

  lcurl_easy_cleanup_storage(L, p);

  lua_pushnil(L);
  lua_rawset(L, LCURL_USERVALUES);

  return 0;
}

static int lcurl_easy_perform(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;
  lua_State *curL;
  int top = 1;
  lua_settop(L, top);

  if(p->busy) return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, CURLE_FAILED_INIT);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->rbuffer.ref);      /* left by a transfer that was cut off */
  p->rbuffer.ref = LUA_NOREF;
  if(p->post && !p->post->post){                /* the form was freed by the script */
    curl_easy_setopt(p->curl, CURLOPT_HTTPPOST, NULL);
    p->post = NULL;
  }
  if(p->curlu && !p->curlu->url){
    curl_easy_setopt(p->curl, CURLOPT_CURLU, NULL);
    p->curlu = NULL;
  }

  // store reference to current coroutine to callbacks
  // User should not call `perform` if handle assign to multi
  curL = p->L; lcurl__easy_assign_lua(L, p, L, 0);
  p->busy = 1;
  code = curl_easy_perform(p->curl);
  p->busy = 0;
#ifndef LCURL_RESET_NULL_LUA
  if(curL != NULL)
#endif
  lcurl__easy_assign_lua(L, p, curL, 0);

  if(p->rbuffer.ref != LUA_NOREF){
    luaL_unref(L, LCURL_LUA_REGISTRY, p->rbuffer.ref);
    p->rbuffer.ref = LUA_NOREF;
  }

  lcurl_moc_reap(L);
  lcurl_moc_check(L);                           /* XtouchPR: the user pressed Stop */

  if(code == CURLE_OK){
    lua_settop(L, 1);
    return 1;
  }

  if((lua_gettop(L) > top)&&(lua_touserdata(L, top + 1) == LCURL_ERROR_TAG)){
    return lua_error(L);
  }

  if(code == CURLE_WRITE_ERROR){
    if(lua_gettop(L) > top){
      return lua_gettop(L) - top;
    }
  }

  if(code == CURLE_ABORTED_BY_CALLBACK){
    if(lua_gettop(L) > top){
      return lua_gettop(L) - top;
    }
  }

  return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
}

static int lcurl_easy_escape(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  size_t data_size; const char *data = luaL_checklstring(L, 2, &data_size);
  const char *ret = curl_easy_escape(p->curl, data, (int)data_size);
  if(!ret){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, CURLE_OUT_OF_MEMORY);
  }
  lua_pushstring(L, ret);
  curl_free((char*)ret);
  return 1;
}

static int lcurl_easy_unescape(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  size_t data_size; const char *data = luaL_checklstring(L, 2, &data_size);
  int ret_size; const char *ret = curl_easy_unescape(p->curl, data, (int)data_size, &ret_size);
  if(!ret){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, CURLE_OUT_OF_MEMORY);
  }
  lua_pushlstring(L, ret, ret_size);
  curl_free((char*)ret);
  return 1;
}

static int lcurl_easy_reset(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  if(lcurl_easy_busy(p)) return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, CURLE_RECURSIVE_API_CALL);
  if(p->multi) lcurl__multi_remove_handle(L, p->multi, p);      /* XtouchPR: libcurl does not reset a handle of a multi */
  curl_easy_reset(p->curl);
  lcurl_easy_defaults(p);
  lua_settop(L, 1);

  lcurl_easy_cleanup_storage(L, p);
  p->storage = lcurl_storage_init(L);

  return 1;
}

#if LCURL_CURL_VER_GE(7,56,0)

static int lcurl_easy_mime(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_mime_create(L, p->err_mode);
}

#endif

#if LCURL_CURL_VER_GE(7,62,0)

static int lcurl_easy_upkeep(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code = curl_easy_upkeep(p->curl);
  if(code == CURLE_OK){
    lua_settop(L, 1);
    return 1;
  }
  return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
}

#endif

//{ OPTIONS

//{ set

/* XtouchPR: what curl 7.85.0 with OpenSSL took and the present libcurl refuses. Returns 1 when nothing is left to set. */
static int lcurl_easy_old_long(int opt, long *val){
  switch(opt){
    case CURLOPT_TIMEOUT_MS: case CURLOPT_CONNECTTIMEOUT_MS: case CURLOPT_ACCEPTTIMEOUT_MS: case CURLOPT_HAPPY_EYEBALLS_TIMEOUT_MS:
      if(*val < 0) *val = INT_MAX;                      /* was read as unsigned: practically no limit */
      return 0;
    case CURLOPT_BUFFERSIZE: case CURLOPT_UPLOAD_BUFFERSIZE:
      if(*val < 0) *val = 0;
      return 0;
    case CURLOPT_FOLLOWLOCATION: case CURLOPT_CONNECT_ONLY:      /* other numbers have got a meaning of their own */
      *val = *val != 0;
      return 0;
    case CURLOPT_HTTPAUTH: case CURLOPT_PROXYAUTH:
      *val &= ~(long)(CURLAUTH_AWS_SIGV4 | CURLAUTH_HTTPSIG);      /* AUTH_ANY; not in this build */
      return 0;
    case CURLOPT_GSSAPI_DELEGATION: case CURLOPT_NEW_DIRECTORY_PERMS: case CURLOPT_SSLENGINE_DEFAULT:
      return 1;                                         /* had no effect there without GSSAPI, SSH and engines */
    case CURLOPT_SSL_VERIFYSTATUS:
      return !*val;                                     /* off is what it is; on: "not built in" */
  }
  return 0;
}

static int lcurl_opt_set_long_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  long val; CURLcode code;

  if(lua_isboolean(L, 2)){
    val = lua_toboolean(L, 2);
    if( val
      && (
        (opt == CURLOPT_SSL_VERIFYHOST)
#if LCURL_CURL_VER_GE(7,52,0)
        || (opt == CURLOPT_PROXY_SSL_VERIFYHOST)
#endif
      )
    ){
      val = 2;
    }
  }
  else{
    luaL_argcheck(L, lua_type(L, 2) == LUA_TNUMBER, 2, "number or boolean expected");
    val = luaL_checklong(L, 2);
  }

  code = lcurl_easy_old_long(opt, &val) ? CURLE_OK : curl_easy_setopt(p->curl, opt, val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,59,0)

static int lcurl_opt_set_off_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  curl_off_t val; CURLcode code;

  luaL_argcheck(L, lua_type(L, 2) == LUA_TNUMBER, 2, "number expected");
  val = lutil_checkint64(L, 2);

  code = curl_easy_setopt(p->curl, opt, val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

#endif

static int lcurl_opt_set_string_(lua_State *L, int opt, int store){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code; const char *value;

  luaL_argcheck(L, lua_type(L, 2) == LUA_TSTRING || lutil_is_null(L, 2), 2, "string expected");

  value = lua_tostring(L, 2);
  code = curl_easy_setopt(p->curl, opt, value);
  if(code == CURLE_NOT_BUILT_IN && (!value || opt == CURLOPT_KRBLEVEL || opt == CURLOPT_SSL_EC_CURVES)) code = CURLE_OK;      /* XtouchPR: nothing asked, or only a wish */
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  if(store){
    if(value)
      lcurl_storage_preserve_iv(L, p->storage, opt, 2);
    else
      lcurl_storage_remove_i(L, p->storage, opt);
  }

  lua_settop(L, 1);
  return 1;
}

static int lcurl_opt_set_slist_(lua_State *L, int opt, int list_no){
  lcurl_easy_t *p = lcurl_geteasy(L);
  struct curl_slist *list = lcurl_util_to_slist(L, 2);
  CURLcode code;
  int ref = p->lists[list_no];

  luaL_argcheck(L, list || lua_istable(L, 2) || lutil_is_null(L, 2), 2, "array expected");

  code = curl_easy_setopt(p->curl, opt, list);

  if(code != CURLE_OK){
    curl_slist_free_all(list);
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  if(ref != LUA_NOREF){                         /* XtouchPR: after libcurl has let it go */
    struct curl_slist *tmp = lcurl_storage_remove_slist(L, p->storage, ref);
    curl_slist_free_all(tmp);
    p->lists[list_no] = LUA_NOREF;
  }

  if (list) {
    p->lists[list_no] = lcurl_storage_preserve_slist(L, p->storage, list);
  }

  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,73,0)

static int lcurl_opt_set_blob_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code; const char *value; size_t len;
  struct curl_blob blob;

  luaL_argcheck(L, lua_type(L, 2) == LUA_TSTRING || lutil_is_null(L, 2), 2, "string expected");

  value = lua_tolstring(L, 2, &len);

  blob.data = (void*)value;
  blob.len = value ? len : 0;
  blob.flags = CURL_BLOB_COPY;

  code = curl_easy_setopt(p->curl, opt, value ? &blob : NULL);      /* XtouchPR: was the text itself */

  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lua_settop(L, 1);
  return 1;
}

#endif

#define LCURL_STR_OPT(N, S) static int lcurl_easy_set_##N(lua_State *L){\
  return lcurl_opt_set_string_(L, CURLOPT_##N, (S)); \
}

#define LCURL_LST_OPT(N, S) static int lcurl_easy_set_##N(lua_State *L){\
  return lcurl_opt_set_slist_(L, CURLOPT_##N, LCURL_##N##_LIST);\
}

#define LCURL_LNG_OPT(N, S) static int lcurl_easy_set_##N(lua_State *L){\
  return lcurl_opt_set_long_(L, CURLOPT_##N);\
}

#define LCURL_OFF_OPT(N, S) static int lcurl_easy_set_##N(lua_State *L){\
  return lcurl_opt_set_off_(L, CURLOPT_##N);\
}

#define LCURL_BLB_OPT(N, S) static int lcurl_easy_set_##N(lua_State *L){\
  return lcurl_opt_set_blob_(L, CURLOPT_##N); \
}

#define OPT_ENTRY(L, N, T, S, D) LCURL_##T##_OPT(N, S)

#include "lcopteasy.h"

#undef OPT_ENTRY

static int lcurl_easy_set_POSTFIELDS(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  size_t len; const char *val = luaL_checklstring(L, 2, &len);
  CURLcode code;
  if(lua_isnumber(L, 3)){
    size_t n = (size_t)lua_tonumber(L, 3);
    luaL_argcheck(L, n <= len, 3, "data length too big");      /* XtouchPR: was the other way round, which sent what lies behind the text */
    len = n;
  }
  code = curl_easy_setopt(p->curl, CURLOPT_POSTFIELDS, val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lcurl_storage_preserve_iv(L, p->storage, CURLOPT_POSTFIELDS, 2);
  code = curl_easy_setopt(p->curl, CURLOPT_POSTFIELDSIZE, (long)len);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

#undef LCURL_STR_OPT
#undef LCURL_LST_OPT
#undef LCURL_LNG_OPT
#undef LCURL_OFF_OPT
#undef LCURL_BLB_OPT

static size_t lcurl_hpost_read_callback(char *buffer, size_t size, size_t nitems, void *arg);

static int lcurl_easy_set_HTTPPOST(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lcurl_hpost_t *post = lcurl_gethpost_at(L, 2);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_HTTPPOST, post->post);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_preserve_iv(L, p->storage, CURLOPT_HTTPPOST, 2);

  if(post->stream){
    curl_easy_setopt(p->curl, CURLOPT_READFUNCTION, lcurl_hpost_read_callback);
  }

  p->post = post;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_set_SHARE(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lcurl_share_t *sh = lcurl_getshare_at(L, 2);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_SHARE, sh->curl);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_preserve_iv(L, p->storage, CURLOPT_SHARE, 2);

  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,46,0)

static int lcurl_easy_set_STREAM_DEPENDS_impl(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lcurl_easy_t *e = lcurl_geteasy_at(L, 2);
  CURLcode code = curl_easy_setopt(p->curl, opt, e->curl);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_preserve_iv(L, p->storage, opt, 2);

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_set_STREAM_DEPENDS(lua_State *L){
  return lcurl_easy_set_STREAM_DEPENDS_impl(L, CURLOPT_STREAM_DEPENDS);
}

static int lcurl_easy_set_STREAM_DEPENDS_E(lua_State *L){
  return lcurl_easy_set_STREAM_DEPENDS_impl(L, CURLOPT_STREAM_DEPENDS_E);
}

#endif

#if LCURL_CURL_VER_GE(7,56,0)

static int lcurl_easy_set_MIMEPOST(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lcurl_mime_t *mime = lcurl_getmime_at(L, 2);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_MIMEPOST, mime->mime);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_preserve_iv(L, p->storage, CURLOPT_MIMEPOST, 2);

  p->mime = mime;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,63,0)

static int lcurl_easy_set_CURLU(lua_State *L) {
  lcurl_easy_t *p = lcurl_geteasy(L);
  lcurl_url_t *url = lcurl_geturl_at(L, 2);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_CURLU, url->url);
  if (code != CURLE_OK) {
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_preserve_iv(L, p->storage, CURLOPT_CURLU, 2);
  p->curlu = url;

  lua_settop(L, 1);
  return 1;
}

#endif

//}

//{ unset

static int lcurl_opt_unset_long_(lua_State *L, int opt, long val){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;

  code = lcurl_easy_old_long(opt, &val) ? CURLE_OK : curl_easy_setopt(p->curl, opt, val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,59,0)

static int lcurl_opt_unset_off_(lua_State *L, int opt, curl_off_t val){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;

  code = curl_easy_setopt(p->curl, opt, val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

#endif

static int lcurl_opt_unset_string_(lua_State *L, int opt, const char *val){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;

  code = curl_easy_setopt(p->curl, opt, val);
  if(code != CURLE_OK && code != CURLE_NOT_BUILT_IN){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, opt);

  lua_settop(L, 1);
  return 1;
}

static int lcurl_opt_unset_slist_(lua_State *L, int opt, int list_no){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;
  int ref = p->lists[list_no];

  code = curl_easy_setopt(p->curl, opt, NULL);

  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  if(ref != LUA_NOREF){
    struct curl_slist *list = lcurl_storage_remove_slist(L, p->storage, ref);
    curl_slist_free_all(list);
    p->lists[list_no] = LUA_NOREF;
  }

  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,73,0)

static int lcurl_opt_unset_blob_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code;

  code = curl_easy_setopt(p->curl, opt, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lua_settop(L, 1);
  return 1;
}

#endif

#define LCURL_STR_OPT(N, S, D) static int lcurl_easy_unset_##N(lua_State *L){\
  return lcurl_opt_unset_string_(L, CURLOPT_##N, (D)); \
}

#define LCURL_LST_OPT(N, S, D) static int lcurl_easy_unset_##N(lua_State *L){\
  return lcurl_opt_unset_slist_(L, CURLOPT_##N, LCURL_##N##_LIST);\
}

#define LCURL_LNG_OPT(N, S, D) static int lcurl_easy_unset_##N(lua_State *L){\
  return lcurl_opt_unset_long_(L, CURLOPT_##N, (D));\
}

#define LCURL_OFF_OPT(N, S, D) static int lcurl_easy_unset_##N(lua_State *L){\
  return lcurl_opt_unset_off_(L, CURLOPT_##N, (D));\
}

#define LCURL_BLB_OPT(N, S, D) static int lcurl_easy_unset_##N(lua_State *L){\
  return lcurl_opt_unset_blob_(L, CURLOPT_##N);\
}

#define OPT_ENTRY(L, N, T, S, D) LCURL_##T##_OPT(N, S, D)

#include "lcopteasy.h"

#undef OPT_ENTRY

#undef LCURL_STR_OPT
#undef LCURL_LST_OPT
#undef LCURL_LNG_OPT
#undef LCURL_OFF_OPT
#undef LCURL_BLB_OPT

static int lcurl_easy_unset_HTTPPOST(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_HTTPPOST, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_get_i(L, p->storage, CURLOPT_HTTPPOST);
  if(!lua_isnil(L, -1)){
    lcurl_hpost_t *form = lcurl_gethpost_at(L, -1);
    if(form->stream){
      /* with stream we do not set CURLOPT_READDATA but 
          we also unset it to be sure that there no way to
          call default curl reader with our READDATA
       */
      curl_easy_setopt(p->curl, CURLOPT_READFUNCTION, NULL);
      curl_easy_setopt(p->curl, CURLOPT_READDATA, NULL);
    }
    lcurl_storage_remove_i(L, p->storage, CURLOPT_HTTPPOST);
  }

  p->post = NULL;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_SHARE(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_SHARE, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, CURLOPT_SHARE);

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_WRITEFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_WRITEFUNCTION, lcurl_write_default);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_WRITEDATA, p);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->wr.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->wr.ud_ref);
  p->wr.cb_ref = p->wr.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_READFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_READFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_READDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->rd.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->rd.ud_ref);
  p->rd.cb_ref = p->rd.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_HEADERFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_HEADERFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_HEADERDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->hd.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hd.ud_ref);
  p->hd.cb_ref = p->hd.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_PROGRESSFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_PROGRESSFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_PROGRESSDATA, NULL);

#if LCURL_CURL_VER_GE(7,32,0)
  curl_easy_setopt(p->curl, CURLOPT_XFERINFOFUNCTION, NULL);
  curl_easy_setopt(p->curl, CURLOPT_XFERINFODATA, NULL);
#endif

  luaL_unref(L, LCURL_LUA_REGISTRY, p->pr.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->pr.ud_ref);
  p->pr.cb_ref = p->pr.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_POSTFIELDS(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_POSTFIELDS, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  curl_easy_setopt(p->curl, CURLOPT_POSTFIELDSIZE, -1L);
  lcurl_storage_remove_i(L, p->storage, CURLOPT_POSTFIELDS);

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_SEEKFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_SEEKFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_SEEKDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->seek.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->seek.ud_ref);
  p->seek.cb_ref = p->seek.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_DEBUGFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_DEBUGFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_DEBUGDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->debug.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->debug.ud_ref);
  p->debug.cb_ref = p->debug.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

#if LCURL_CURL_VER_GE(7,19,6)

static int lcurl_easy_unset_SSH_KEYFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_SSH_KEYFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_SSH_KEYDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->ssh_key.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->ssh_key.ud_ref);
  p->ssh_key.cb_ref = p->ssh_key.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,21,0)

static int lcurl_easy_unset_FNMATCH_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_FNMATCH_FUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_FNMATCH_DATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->match.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->match.ud_ref);
  p->match.cb_ref = p->match.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_CHUNK_BGN_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_CHUNK_BGN_FUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  if(p->chunk_end.cb_ref == LUA_NOREF){
    // if other callback not set
    curl_easy_setopt(p->curl, CURLOPT_CHUNK_DATA, NULL);
  }

  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_bgn.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_bgn.ud_ref);
  p->chunk_bgn.cb_ref = p->chunk_bgn.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_CHUNK_END_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_CHUNK_END_FUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  if(p->chunk_bgn.cb_ref == LUA_NOREF){
    // if other callback not set
    curl_easy_setopt(p->curl, CURLOPT_CHUNK_DATA, NULL);
  }

  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_end.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->chunk_end.ud_ref);
  p->chunk_end.cb_ref = p->chunk_end.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,46,0)

static int lcurl_easy_unset_STREAM_DEPENDS(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_STREAM_DEPENDS, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, CURLOPT_STREAM_DEPENDS);

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_STREAM_DEPENDS_E(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_STREAM_DEPENDS_E, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, CURLOPT_STREAM_DEPENDS_E);

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,56,0)

static int lcurl_easy_unset_MIMEPOST(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_MIMEPOST, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, CURLOPT_MIMEPOST);

  p->mime = NULL;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,63,0)

static int lcurl_easy_unset_CURLU(lua_State *L) {
  lcurl_easy_t *p = lcurl_geteasy(L);
  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_CURLU, NULL);
  if (code != CURLE_OK) {
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_storage_remove_i(L, p->storage, CURLOPT_CURLU);
  p->curlu = NULL;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,64,0)

static int lcurl_easy_unset_TRAILERFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_TRAILERFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_TRAILERDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->trailer.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->trailer.ud_ref);
  p->trailer.cb_ref = p->trailer.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

#endif

#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS

static int lcurl_easy_unset_HSTSREADFUNCTION (lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_HSTSREADFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_HSTSREADDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstsread.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstsread.ud_ref);
  p->hstsread.cb_ref = p->hstsread.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_unset_HSTSWRITEFUNCTION (lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);

  CURLcode code = curl_easy_setopt(p->curl, CURLOPT_HSTSWRITEFUNCTION, NULL);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  curl_easy_setopt(p->curl, CURLOPT_HSTSWRITEDATA, NULL);

  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstswrite.cb_ref);
  luaL_unref(L, LCURL_LUA_REGISTRY, p->hstswrite.ud_ref);
  p->hstswrite.cb_ref = p->hstswrite.ud_ref = LUA_NOREF;

  lua_settop(L, 1);
  return 1;
}

#endif

//}

//}

//{ info

static int lcurl_info_get_long_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  long val; CURLcode code;

  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

#if LUA_VERSION_NUM >= 503 /* Lua 5.3 */
  if(sizeof(lua_Integer) >= sizeof(val))
    lua_pushinteger(L, (lua_Integer)val);
  else
#endif
    lua_pushnumber(L, val);

  return 1;
}

static int lcurl_info_get_double_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  double val; CURLcode code;

  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lua_pushnumber(L, val);
  return 1;
}

#if LCURL_CURL_VER_GE(7,55,0)

static int lcurl_info_get_offset_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  curl_off_t val; CURLcode code;

  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lutil_pushint64(L, val);
  return 1;
}

#endif

static int lcurl_info_get_string_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  char *val; CURLcode code;
  
  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lua_pushstring(L, val);
  return 1;
}

static int lcurl_info_get_slist_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  struct curl_slist *val; CURLcode code;
  
  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lcurl_util_slist_to_table(L, val);
  curl_slist_free_all(val);

  return 1;
}

static int lcurl_info_get_certinfo_(lua_State *L, int opt){
  lcurl_easy_t *p = lcurl_geteasy(L);
  int decode = lua_toboolean(L, 2);
  struct curl_certinfo * val; CURLcode code;
  
  code = curl_easy_getinfo(p->curl, opt, &val);
  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }

  lua_newtable(L);
  { int i = 0; for(;i<val->num_of_certs; ++i){
    struct curl_slist *slist = val->certinfo[i];
    if (decode) {
      lua_newtable(L);
      for(;slist; slist = slist->next){
        const char *ptr = strchr(slist->data, ':');
        if(ptr){
          lua_pushlstring(L, slist->data, ptr - slist->data);
          lua_pushstring(L, ptr + 1);
          lua_rawset(L, -3);
        }
      }
    }
    else{
      lcurl_util_slist_to_table(L, slist);
    }
    lua_rawseti(L, -2, i + 1);
  }}

  return 1;
}

#define LCURL_STR_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_string_(L, CURLINFO_##N); \
}

#define LCURL_LST_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_slist_(L, CURLINFO_##N);\
}

#define LCURL_LNG_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_long_(L, CURLINFO_##N);\
}

#define LCURL_DBL_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_double_(L, CURLINFO_##N);\
}

#define LCURL_OFF_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_offset_(L, CURLINFO_##N);\
}

#define LCURL_CERTINFO_INFO(N, S) static int lcurl_easy_get_##N(lua_State *L){\
  return lcurl_info_get_certinfo_(L, CURLINFO_##N);\
}

#define OPT_ENTRY(L, N, T, S) LCURL_##T##_INFO(N, S)

#include "lcinfoeasy.h"

#undef OPT_ENTRY

#undef LCURL_STR_INFO
#undef LCURL_LST_INFO
#undef LCURL_LNG_INFO
#undef LCURL_DBL_INFO

//}

//{ CallBack

static int lcurl_easy_set_callback(lua_State *L, 
  lcurl_easy_t *p, lcurl_callback_t *c,
  int OPT_CB, int OPT_UD,
  const char *method, void *func
)
{
  CURLcode code;
  lcurl_set_callback(L, c, 2, method);

  code = curl_easy_setopt(p->curl, OPT_CB, (c->cb_ref == LUA_NOREF)?0:func);
  if((code != CURLE_OK)&&(c->cb_ref != LUA_NOREF)){
    luaL_unref(L, LCURL_LUA_REGISTRY, c->cb_ref);
    luaL_unref(L, LCURL_LUA_REGISTRY, c->ud_ref);
    c->cb_ref = c->ud_ref = LUA_NOREF;
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code); 
  }
  curl_easy_setopt(p->curl, OPT_UD, (c->cb_ref == LUA_NOREF)?0:p);

  return 1;
}

static size_t lcurl_write_callback_(lua_State*L, 
  lcurl_easy_t *p, lcurl_callback_t *c,
  char *ptr, size_t size, size_t nmemb
){
  size_t ret = size * nmemb;
  int    top;
  const char *data = ptr;

  if(!L || c->cb_ref == LUA_NOREF || lcurl_moc_is_buried(L, p)) return 0;
  top = lua_gettop(L);
  if(lcurl_moc_call(L, c, 1, &data, &ret, -1)){
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top+1);
    return 0;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1)){
      if(lua_gettop(L) == (top+1)) lua_settop(L, top);
      return 0;
    }
    if(lua_isnumber(L, top + 1)){
      ret = (size_t)lua_tonumber(L, top + 1);
    }
    else{
      if(!lua_toboolean(L, top + 1)) ret = 0;
    }
  }

  lua_settop(L, top);
  return ret;
}

//{ Writer

static size_t lcurl_write_default(char *ptr, size_t size, size_t nmemb, void *arg){
  lcurl_easy_t *p = arg;
  const char *data = ptr;
  size_t len = size * nmemb;
  int top;
  if(!p->L) return len;
  top = lua_gettop(p->L);
  if(lcurl_moc_call(p->L, NULL, 1, &data, &len, -1)){
    lua_pushlightuserdata(p->L, (void*)LCURL_ERROR_TAG);
    lua_insert(p->L, top + 1);
    return 0;
  }
  lua_settop(p->L, top);
  return len;
}

static size_t lcurl_write_callback(char *ptr, size_t size, size_t nmemb, void *arg){
  lcurl_easy_t *p = arg;
  return lcurl_write_callback_(p->L, p, &p->wr, ptr, size, nmemb);
}

static int lcurl_easy_set_WRITEFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->wr,
    CURLOPT_WRITEFUNCTION, CURLOPT_WRITEDATA,
    "write", lcurl_write_callback
  );
}

//}

//{ Reader

size_t lcurl_read_callback(lua_State *L,
  lcurl_callback_t *rd, lcurl_read_buffer_t *rbuffer,
  char *buffer, size_t size, size_t nitems
){
  const char *data; size_t data_size;

  size_t ret = size * nitems;
  int n, top = lua_gettop(L);

  lua_checkstack(L, LUA_MINSTACK);
  if(rbuffer->ref != LUA_NOREF){
    lua_rawgeti(L, LCURL_LUA_REGISTRY, rbuffer->ref);
    data = luaL_checklstring(L, -1, &data_size);
    lua_pop(L, 1);

    data = data + rbuffer->off;
    data_size -= rbuffer->off;

    if(data_size > ret){
      data_size = ret;
      memcpy(buffer, data, data_size);
      rbuffer->off += data_size;
    }
    else{
      memcpy(buffer, data, data_size);
      luaL_unref(L, LCURL_LUA_REGISTRY, rbuffer->ref);
      rbuffer->ref = LUA_NOREF;
    }

    lua_settop(L, top);
    return data_size;
  }

  // buffer is clean
  assert(rbuffer->ref == LUA_NOREF);

  if(rd->cb_ref == LUA_NOREF) return CURL_READFUNC_ABORT;
  n = lcurl_util_push_cb(L, rd);
  lua_pushinteger(L, ret);
  if(lua_pcall(L, n, LUA_MULTRET, 0)){
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top+1);
    return CURL_READFUNC_ABORT;
  }

  if(lua_gettop(L) == top){
    return 0;
  }

  assert(lua_gettop(L) >= top);

  if(lua_type(L, top + 1) != LUA_TSTRING){
    if(lua_isnil(L, top + 1)){
      if(lua_gettop(L) == (top+1)){// only nil -> EOF
        lua_settop(L, top);
        return 0;
      }
    }
    else{
      if(lua_type(L, top + 1) == LUA_TNUMBER){
        size_t ret = lua_tointeger(L, top + 1);
        if(ret == (size_t)CURL_READFUNC_PAUSE){
          lua_settop(L, top);
          return CURL_READFUNC_PAUSE;
        }
      }
      lua_settop(L, top);
    }
    return CURL_READFUNC_ABORT;
  }

  lua_settop(L, top + 1);                       /* XtouchPR: luaL_ref below takes the last value */
  data = lua_tolstring(L, top + 1, &data_size);
  assert(data);
  if(data_size > ret){
    data_size = ret;
    memcpy(buffer, data, data_size);
    rbuffer->ref = luaL_ref(L, LCURL_LUA_REGISTRY);
    rbuffer->off = data_size;
  }
  else memcpy(buffer, data, data_size);

  lua_settop(L, top);
  return data_size;
}

static size_t lcurl_easy_read_callback(char *buffer, size_t size, size_t nitems, void *arg){
  lcurl_easy_t *p = arg;
  if(p->magic == LCURL_HPOST_STREAM_MAGIC){
    return lcurl_hpost_read_callback(buffer, size, nitems, arg);
  }
  if(!p->L || lcurl_moc_is_buried(p->L, p)) return CURL_READFUNC_ABORT;
  return lcurl_read_callback(p->L, &p->rd, &p->rbuffer, buffer, size, nitems);
}

static size_t lcurl_hpost_read_callback(char *buffer, size_t size, size_t nitems, void *arg){
  lcurl_hpost_stream_t *p = arg;
  if(!*p->L) return CURL_READFUNC_ABORT;
  return lcurl_read_callback(*p->L, &p->rd, &p->rbuffer, buffer, size, nitems);
}

static int lcurl_easy_set_READFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->rd, 
    CURLOPT_READFUNCTION, CURLOPT_READDATA,
    "read", lcurl_easy_read_callback
  );
}

//}

//{ Header

static size_t lcurl_header_callback(char *ptr, size_t size, size_t nmemb, void *arg){
  lcurl_easy_t *p = arg;
  return lcurl_write_callback_(p->L, p, &p->hd, ptr, size, nmemb);
}

static int lcurl_easy_set_HEADERFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->hd,
    CURLOPT_HEADERFUNCTION, CURLOPT_HEADERDATA,
    "header", lcurl_header_callback
  );
}

//}

//{ Progress

static int lcurl_xferinfo_callback(void *arg, curl_off_t dltotal, curl_off_t dlnow,
                                   curl_off_t ultotal, curl_off_t ulnow)
{
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int n, top, ret = 0;

  if(!L) return 0;
  if(p->pr.cb_ref == LUA_NOREF || lcurl_moc_is_buried(L, p)) return 1;

  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->pr);

  lua_pushnumber( L, (lua_Number)dltotal );
  lua_pushnumber( L, (lua_Number)dlnow   );
  lua_pushnumber( L, (lua_Number)ultotal );
  lua_pushnumber( L, (lua_Number)ulnow   );

  if(lua_pcall(L, n+3, LUA_MULTRET, 0)){
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top+1);
    return 1;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1)){
      if(lua_gettop(L) == (top+1)) lua_settop(L, top);
      return 1;
    }
    if(lua_isboolean(L, top + 1))
      ret = lua_toboolean(L, top + 1)?0:1;
    else{
      ret = lua_tonumber(L, top + 1);
      #if LCURL_CURL_VER_GE(7,68,0)
        if(ret != (size_t)CURL_PROGRESSFUNC_CONTINUE)
      #endif
        { if(ret == 0) ret = 1; else ret = 0; }
    }
  }

  lua_settop(L, top);
  return ret;
}

static int lcurl_progress_callback(void *arg, double dltotal, double dlnow,
                                   double ultotal, double ulnow)
{
  return lcurl_xferinfo_callback(arg,
    (curl_off_t)dltotal,
    (curl_off_t)dlnow,
    (curl_off_t)ultotal,
    (curl_off_t)ulnow
  );
}

static int lcurl_easy_set_PROGRESSFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  int n = lcurl_easy_set_callback(L, p, &p->pr,
    CURLOPT_PROGRESSFUNCTION, CURLOPT_PROGRESSDATA,
    "progress", lcurl_progress_callback
  );

#if LCURL_CURL_VER_GE(7,32,0)
  if(p->pr.cb_ref != LUA_NOREF){
    curl_easy_setopt(p->curl, CURLOPT_XFERINFOFUNCTION, lcurl_xferinfo_callback);
    curl_easy_setopt(p->curl, CURLOPT_XFERINFODATA, p);
  }
#endif

  return n;
}

//}

//{ Seek

static int lcurl_seek_callback(void *arg, curl_off_t offset, int origin){
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int ret = CURL_SEEKFUNC_OK;
  int top, n;

  if(!L || p->seek.cb_ref == LUA_NOREF) return CURL_SEEKFUNC_FAIL;
  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->seek);

       if (SEEK_SET == origin) lua_pushliteral(L, "set");
  else if (SEEK_CUR == origin) lua_pushliteral(L, "cur");
  else if (SEEK_END == origin) lua_pushliteral(L, "end");
  else lua_pushinteger(L, origin);
  lutil_pushint64(L, offset);

  if (lua_pcall(L, n+1, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURL_SEEKFUNC_FAIL;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1) && (!lua_isnoneornil(L, top + 2))){
      lua_settop(L, top + 2);
      lua_remove(L, top + 1);
      lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
      lua_insert(L, top + 1);
      return CURL_SEEKFUNC_FAIL;
    }
    ret = lua_toboolean(L, top + 1) ? CURL_SEEKFUNC_OK : CURL_SEEKFUNC_CANTSEEK;
  }

  lua_settop(L, top);
  return ret;
}

static int lcurl_easy_set_SEEKFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->seek,
    CURLOPT_SEEKFUNCTION, CURLOPT_SEEKDATA,
    "seek", lcurl_seek_callback
  );
}

//}

//{ Debug

static int lcurl_debug_callback(CURL *handle, curl_infotype type, char *data, size_t size, void *arg){
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int top;
  const char *text = data;

  if(!L || p->debug.cb_ref == LUA_NOREF) return 0;      /* XtouchPR: libcurl also talks outside of transfers */
  top = lua_gettop(L);

  // just ignore all errors from Lua callback
  lcurl_moc_call(L, &p->debug, 1, &text, &size, type);
  lua_settop(L, top);

  return 0;
}

static int lcurl_easy_set_DEBUGFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->debug,
    CURLOPT_DEBUGFUNCTION, CURLOPT_DEBUGDATA,
    "debug", lcurl_debug_callback
  );
}

//}

//{ Match

#if LCURL_CURL_VER_GE(7,21,0)

static int lcurl_match_callback(void *arg, const char *pattern, const char *string) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int ret = CURL_FNMATCHFUNC_NOMATCH;
  int top;
  const char *words[2];

  if(!L || p->match.cb_ref == LUA_NOREF) return CURL_FNMATCHFUNC_FAIL;
  top = lua_gettop(L);
  words[0] = pattern; words[1] = string;

  if (lcurl_moc_call(L, &p->match, 2, words, NULL, -1)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURL_FNMATCHFUNC_FAIL;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1) && (!lua_isnoneornil(L, top + 2))){
      lua_settop(L, top + 2);
      lua_remove(L, top + 1);
      lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
      lua_insert(L, top + 1);
      return CURL_FNMATCHFUNC_FAIL;
    }
    ret = lua_toboolean(L, top + 1) ? CURL_FNMATCHFUNC_MATCH : CURL_FNMATCHFUNC_NOMATCH;
  }

  lua_settop(L, top);
  return ret;
}

static int lcurl_easy_set_FNMATCH_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->match,
    CURLOPT_FNMATCH_FUNCTION, CURLOPT_FNMATCH_DATA,
    "match", lcurl_match_callback
  );
}

#endif

//}

//{ Chunk begin/end

#if LCURL_CURL_VER_GE(7,21,0)

static int lcurl_chunk_bgn_callback(struct curl_fileinfo *info, void *arg, int remains) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int ret = CURL_CHUNK_BGN_FUNC_OK;
  int top, n;

  if(!L || p->chunk_bgn.cb_ref == LUA_NOREF) return CURL_CHUNK_BGN_FUNC_OK;
  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->chunk_bgn);

  lua_newtable(L);
  lua_pushstring (L, info->filename  ); lua_setfield(L, -2, "filename"   );
  lua_pushinteger(L, info->filetype  ); lua_setfield(L, -2, "filetype"   );
  lutil_pushint64(L, info->time      ); lua_setfield(L, -2, "time"       );
  lutil_pushint64(L, info->perm      ); lua_setfield(L, -2, "perm"       );
  lua_pushinteger(L, info->uid       ); lua_setfield(L, -2, "uid"        );
  lua_pushinteger(L, info->gid       ); lua_setfield(L, -2, "gid"        );
  lutil_pushint64(L, info->size      ); lua_setfield(L, -2, "size"       );
  lutil_pushint64(L, info->hardlinks ); lua_setfield(L, -2, "hardlinks"  );
  lutil_pushint64(L, info->flags     ); lua_setfield(L, -2, "flags"      );

  lua_newtable(L);
  if(info->strings.time)  { lua_pushstring (L, info->strings.time  ); lua_setfield(L, -2, "time"  ); }
  if(info->strings.perm)  { lua_pushstring (L, info->strings.perm  ); lua_setfield(L, -2, "perm"  ); }
  if(info->strings.user)  { lua_pushstring (L, info->strings.user  ); lua_setfield(L, -2, "user"  ); }
  if(info->strings.group) { lua_pushstring (L, info->strings.group ); lua_setfield(L, -2, "group" ); }
  if(info->strings.target){ lua_pushstring (L, info->strings.target); lua_setfield(L, -2, "target"); }
  lua_setfield(L, -2, "strings");

  lua_pushinteger(L, remains);

  if (lua_pcall(L, n+1, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURL_CHUNK_BGN_FUNC_FAIL;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1) && (!lua_isnoneornil(L, top + 2))){
      lua_settop(L, top + 2);
      lua_remove(L, top + 1);
      lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
      lua_insert(L, top + 1);
      return CURL_CHUNK_BGN_FUNC_FAIL;
    }
    ret = lua_toboolean(L, top + 1) ? CURL_CHUNK_BGN_FUNC_OK : CURL_CHUNK_BGN_FUNC_SKIP;
  }

  lua_settop(L, top);
  return ret;
}

static int lcurl_chunk_end_callback(void *arg) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int ret = CURL_CHUNK_END_FUNC_OK;
  int top, n;

  if(!L || p->chunk_end.cb_ref == LUA_NOREF) return CURL_CHUNK_END_FUNC_OK;
  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->chunk_end);

  if (lua_pcall(L, n-1, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURL_CHUNK_END_FUNC_FAIL;
  }

  if(lua_gettop(L) > top){
    if(lua_isnil(L, top + 1) && (!lua_isnoneornil(L, top + 2))){
      lua_settop(L, top + 2);
      lua_remove(L, top + 1);
      lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
      lua_insert(L, top + 1);
      return CURL_CHUNK_END_FUNC_FAIL;
    }
    ret = lua_toboolean(L, top + 1) ? CURL_CHUNK_END_FUNC_OK : CURL_CHUNK_END_FUNC_FAIL;
  }

  lua_settop(L, top);
  return ret;
}

static int lcurl_easy_set_CHUNK_BGN_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->chunk_bgn,
    CURLOPT_CHUNK_BGN_FUNCTION, CURLOPT_CHUNK_DATA,
    "chunk_bgn", lcurl_chunk_bgn_callback
  );
}

static int lcurl_easy_set_CHUNK_END_FUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->chunk_end,
    CURLOPT_CHUNK_END_FUNCTION, CURLOPT_CHUNK_DATA,
    "chunk_end", lcurl_chunk_end_callback
  );
}

#endif

//}

//{ Trailer

#if LCURL_CURL_VER_GE(7,64,0)

static int lcurl_trailer_callback(struct curl_slist **list, void *arg) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int top, n;

  if(!L || p->trailer.cb_ref == LUA_NOREF) return CURL_TRAILERFUNC_ABORT;
  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->trailer);

  if (lua_pcall(L, n - 1, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURL_TRAILERFUNC_ABORT;
  }

  n = lua_gettop(L);

  if (n == top) {
    return CURL_TRAILERFUNC_OK;
  }

  /* libcurl will free the list */
  *list = lcurl_util_to_slist(L, top + 1);
  if (*list) {
    lua_settop(L, top);
    return CURL_TRAILERFUNC_OK;
  }

  // empty array or NULL
  if (lua_istable(L, top + 1) || lutil_is_null(L, top + 1)) {
    lua_settop(L, top);
    return CURL_TRAILERFUNC_OK;
  }

  // true
  if((lua_type(L, top + 1) == LUA_TBOOLEAN) && (lua_toboolean(L, top + 1))){
    lua_settop(L, top);
    return CURL_TRAILERFUNC_OK;
  }

  // single nil
  if((n == (top + 1)) && lua_isnil(L, top + 1)){
    lua_settop(L, top);
    return CURL_TRAILERFUNC_OK;
  }
  
  lua_settop(L, top);
  return CURL_TRAILERFUNC_ABORT;
}

static int lcurl_easy_set_TRAILERFUNCTION (lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->trailer,
    CURLOPT_TRAILERFUNCTION, CURLOPT_TRAILERDATA,
    "trailer", lcurl_trailer_callback
  );
}

#endif

//}

//{ HSTS Reader

#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS

#define LCURL_HSTS_EXPIRE_LEN 18

static int lcurl_hstsread_callback(CURL *easy, struct curl_hstsentry *sts, void *arg) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int top = lua_gettop(L);
  int n   = lcurl_util_push_cb(L, &p->hstsread);
  const char *name; size_t namelen;
  const char *expire; size_t expirelen;
  int type;

  assert(NULL != p->L);

  lua_pushinteger(L, sts->namelen);
  if (lua_pcall(L, n, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURLSTS_FAIL;
  }

  if (lua_gettop(L) == top) {
    return CURLSTS_DONE;
  }

  assert(lua_gettop(L) >= top);

  type = lua_type(L, top + 1);
  if (type == LUA_TNIL) {
    lua_settop(L, top);
    return CURLSTS_DONE;
  }

  if (type != LUA_TSTRING) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  name = lua_tolstring(L, top + 1, &namelen);

  if(namelen > sts->namelen) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  memcpy(sts->name, name, namelen + 1);

  type = lua_type(L, top + 2);
  if (type == LUA_TNONE) {
    lua_settop(L, top);
    return CURLSTS_OK;
  }

  if ((type != LUA_TBOOLEAN) && (type != LUA_TNIL)) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  if (type == LUA_TBOOLEAN) {
    sts->includeSubDomains = lua_toboolean(L, top + 2) ? 0 : 1;
  }
  else if (type != LUA_TNIL) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  type = lua_type(L, top + 3);
  if ((type == LUA_TNONE) || (type == LUA_TNIL)) {
    lua_settop(L, top);
    return CURLSTS_OK;
  }

  if(type != LUA_TSTRING) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  expire = lua_tolstring(L, top + 3, &expirelen);

  if (expirelen != LCURL_HSTS_EXPIRE_LEN - 1) {
    lua_settop(L, top);
    return CURLSTS_FAIL;
  }

  memcpy(sts->expire, expire, expirelen + 1);

  lua_settop(L, top);
  return CURLSTS_OK;
}

static int lcurl_easy_set_HSTSREADFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->hstsread,
    CURLOPT_HSTSREADFUNCTION, CURLOPT_HSTSREADDATA,
    "hstsread", lcurl_hstsread_callback
  );
}

#endif

//}

//{ HSTS Writer

#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS

static int lcurl_hstswrite_callback(CURL *easy, struct curl_hstsentry *sts, struct curl_index *count, void *arg) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int top = lua_gettop(L);
  int n   = lcurl_util_push_cb(L, &p->hstswrite);
  int type;

  assert(NULL != p->L);

  lua_pushstring(L, sts->name);
  lua_pushboolean(L, sts->includeSubDomains ? 1 : 0);
  if (sts->expire[0]) {
    lua_pushstring(L, sts->expire);
  } else {
    lua_pushnil(L);
  }
  lua_pushinteger(L, count->index);
  lua_pushinteger(L, count->total);
  
  if (lua_pcall(L, n + 4, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURLSTS_FAIL;
  }

  if (lua_gettop(L) == top) {
    return CURLSTS_OK;
  }

  assert(lua_gettop(L) >= top);

  type = lua_type(L, top + 1);
  if (type == LUA_TNIL) {
    type = lua_type(L, top + 2);
    lua_settop(L, top);
    if(type == LUA_TNONE){
      return CURLSTS_OK;
    }
    return CURLSTS_FAIL;
  }

  if (type == LUA_TNUMBER) {
    int ret = lua_tointeger(L, top + 1);
    lua_settop(L, top);
    return ret;
  }

  if (type == LUA_TBOOLEAN) {
    int ret = lua_toboolean(L, top + 1);
    lua_settop(L, top);
    return ret ? CURLSTS_OK : CURLSTS_DONE;
  }

  lua_settop(L, top);
  return CURLSTS_FAIL;
}

static int lcurl_easy_set_HSTSWRITEFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->hstswrite,
    CURLOPT_HSTSWRITEFUNCTION, CURLOPT_HSTSWRITEDATA,
    "hstswrite", lcurl_hstswrite_callback
  );
}

#endif

//}

//{ SSH key

#if LCURL_CURL_VER_GE(7,19,6)

static void lcurl_ssh_key_push(lua_State *L, const struct curl_khkey *key){
  if (!key) {
    lua_pushnil(L);
    return;
  }

  lua_newtable(L);

  if(key->len){
    lua_pushliteral(L, "raw");
    lua_pushlstring(L, key->key, key->len);
  } else {
    lua_pushliteral(L, "base64");
    lua_pushstring(L, key->key);
  }
  lua_rawset(L, -3);

  lua_pushliteral(L, "type");
  lutil_pushuint(L, key->keytype);
  lua_rawset(L, -3);
}

static int lcurl_ssh_key_callback(
  CURL *easy,
  const struct curl_khkey *knownkey,
  const struct curl_khkey *foundkey,
  enum curl_khmatch khmatch,
  void *arg
) {
  lcurl_easy_t *p = arg;
  lua_State *L = p->L;
  int top, n;

  if(!L || p->ssh_key.cb_ref == LUA_NOREF) return CURLKHSTAT_REJECT;
  top = lua_gettop(L);
  n   = lcurl_util_push_cb(L, &p->ssh_key);

  lcurl_ssh_key_push(L, knownkey);
  lcurl_ssh_key_push(L, foundkey);
  lutil_pushuint(L, khmatch);

  if (lua_pcall(L, n + 2, LUA_MULTRET, 0)) {
    assert(lua_gettop(L) >= top);
    lua_pushlightuserdata(L, (void*)LCURL_ERROR_TAG);
    lua_insert(L, top + 1);
    return CURLKHSTAT_REJECT;
  }

  if (lua_gettop(L) > top) {
    int ret = lua_tointeger(L, top + 1);
    lua_settop(L, top);

    switch (ret) 
#if LCURL_CURL_VER_GE(7,73,0)
      case CURLKHSTAT_FINE_REPLACE:
#endif
      case CURLKHSTAT_FINE_ADD_TO_FILE:
      case CURLKHSTAT_FINE:
      case CURLKHSTAT_REJECT:
      case CURLKHSTAT_DEFER:
        return ret;
  }

  return CURLKHSTAT_REJECT;
}

static int lcurl_easy_set_SSH_KEYFUNCTION(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  return lcurl_easy_set_callback(L, p, &p->ssh_key,
    CURLOPT_SSH_KEYFUNCTION, CURLOPT_SSH_KEYDATA,
    "ssh_key", lcurl_ssh_key_callback
  );
}

#endif

//}

static int lcurl_easy_setopt(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  long opt;

  luaL_checkany(L, 2);
  if(lua_type(L, 2) == LUA_TTABLE){
    int ret = lcurl_utils_apply_options(L, 2, 1, 0, p->err_mode, LCURL_ERROR_EASY, LCURL_E_UNKNOWN_OPTION);
    if(ret) return ret;
    lua_settop(L, 1);
    return 1;
  }

  opt = luaL_checklong(L, 2);
  lua_remove(L, 2);

#define OPT_ENTRY(l, N, T, S, D) case CURLOPT_##N: return lcurl_easy_set_##N(L);
  switch(opt){
    #include "lcopteasy.h"
    OPT_ENTRY(postfields,        POSTFIELDS,       TTT, 0, 0)
    OPT_ENTRY(httppost,          HTTPPOST,         TTT, 0, 0)
    OPT_ENTRY(share,             SHARE,            TTT, 0, 0)
    OPT_ENTRY(writefunction,     WRITEFUNCTION,    TTT, 0, 0)
    OPT_ENTRY(readfunction,      READFUNCTION,     TTT, 0, 0)
    OPT_ENTRY(headerfunction,    HEADERFUNCTION,   TTT, 0, 0)
    OPT_ENTRY(progressfunction,  PROGRESSFUNCTION, TTT, 0, 0)
    OPT_ENTRY(seekfunction,      SEEKFUNCTION,     TTT, 0, 0)
    OPT_ENTRY(debugfunction,     DEBUGFUNCTION,    TTT, 0, 0)
#if LCURL_CURL_VER_GE(7,19,6)
  OPT_ENTRY(ssh_keyfunction,     SSH_KEYFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,21,0)
    OPT_ENTRY(fnmatch_function,   FNMATCH_FUNCTION,   TTT, 0, 0)
    OPT_ENTRY(chunk_bgn_function, CHUNK_BGN_FUNCTION, TTT, 0, 0)
    OPT_ENTRY(chunk_end_function, CHUNK_END_FUNCTION, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,46,0)
    OPT_ENTRY(stream_depends,    STREAM_DEPENDS,   TTT, 0, 0)
    OPT_ENTRY(stream_depends_e,  STREAM_DEPENDS_E, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,56,0)
    OPT_ENTRY(mimepost,          MIMEPOST,         TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,63,0)
  OPT_ENTRY(curlu,               CURLU,            TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  OPT_ENTRY(trailerfunction,     TRAILERFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  OPT_ENTRY(hstsreadfunction,    HSTSREADFUNCTION, TTT, 0, 0)
  OPT_ENTRY(hstswritefunction,   HSTSWRITEFUNCTION,TTT, 0, 0)
#endif
  }
#undef OPT_ENTRY

  return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, LCURL_E_UNKNOWN_OPTION);
}

static int lcurl_easy_unsetopt(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  long opt;

  opt = luaL_checklong(L, 2);
  lua_remove(L, 2);

#define OPT_ENTRY(l, N, T, S, D) case CURLOPT_##N: return lcurl_easy_unset_##N(L);
  switch(opt){
    #include "lcopteasy.h"
    OPT_ENTRY(postfields,        POSTFIELDS,       TTT, 0, 0)
    OPT_ENTRY(httppost,          HTTPPOST,         TTT, 0, 0)
    OPT_ENTRY(share,             SHARE,            TTT, 0, 0)
    OPT_ENTRY(writefunction,     WRITEFUNCTION,    TTT, 0, 0)
    OPT_ENTRY(readfunction,      READFUNCTION,     TTT, 0, 0)
    OPT_ENTRY(headerfunction,    HEADERFUNCTION,   TTT, 0, 0)
    OPT_ENTRY(progressfunction,  PROGRESSFUNCTION, TTT, 0, 0)
    OPT_ENTRY(seekfunction,      SEEKFUNCTION,     TTT, 0, 0)
    OPT_ENTRY(debugfunction,     DEBUGFUNCTION,    TTT, 0, 0)
#if LCURL_CURL_VER_GE(7,19,6)
  OPT_ENTRY(ssh_keyfunction,     SSH_KEYFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,21,0)
    OPT_ENTRY(fnmatch_function,   FNMATCH_FUNCTION,   TTT, 0, 0)
    OPT_ENTRY(chunk_bgn_function, CHUNK_BGN_FUNCTION, TTT, 0, 0)
    OPT_ENTRY(chunk_end_function, CHUNK_END_FUNCTION, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,46,0)
    OPT_ENTRY(stream_depends,    STREAM_DEPENDS,   TTT, 0, 0)
    OPT_ENTRY(stream_depends_e,  STREAM_DEPENDS_E, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,56,0)
    OPT_ENTRY(mimepost,          MIMEPOST,         TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,63,0)
  OPT_ENTRY(curlu,               CURLU,            TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  OPT_ENTRY(trailerfunction,     TRAILERFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  OPT_ENTRY(hstsreadfunction,    HSTSREADFUNCTION, TTT, 0, 0)
  OPT_ENTRY(hstswritefunction,   HSTSWRITEFUNCTION,TTT, 0, 0)
#endif
  }
#undef OPT_ENTRY

  return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, LCURL_E_UNKNOWN_OPTION);
}

static int lcurl_easy_getinfo(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  long opt = luaL_checklong(L, 2);
  lua_remove(L, 2);

#define OPT_ENTRY(l, N, T, S) case CURLINFO_##N: return lcurl_easy_get_##N(L);
  switch(opt){
    #include "lcinfoeasy.h"
  }
#undef OPT_ENTRY

  return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, LCURL_E_UNKNOWN_OPTION);
}

static int lcurl_easy_pause(lua_State *L){
  lcurl_easy_t *p = lcurl_geteasy(L);
  lua_State *curL;
  int mask = luaL_checkint(L, 2);
  CURLcode code;

  curL = p->L; lcurl__easy_assign_lua(L, p, L, 1);
  code = curl_easy_pause(p->curl, mask);
#ifndef LCURL_RESET_NULL_LUA
  if(curL != NULL)
#endif
  lcurl__easy_assign_lua(L, p, curL, 1);

  if(code != CURLE_OK){
    return lcurl_fail_ex(L, p->err_mode, LCURL_ERROR_EASY, code);
  }
  lua_settop(L, 1);
  return 1;
}

static int lcurl_easy_setdata(lua_State *L){
  lua_settop(L, 2);
  lua_pushvalue(L, 1);
  lua_insert(L, 2);
  lua_rawset(L, LCURL_USERVALUES);
  return 1;
}

static int lcurl_easy_getdata(lua_State *L){
  lua_settop(L, 1);
  lua_rawget(L, LCURL_USERVALUES);
  return 1;
}

//}

static const struct luaL_Reg lcurl_easy_methods[] = {

#define OPT_ENTRY(L, N, T, S, D) { "setopt_"#L, lcurl_easy_set_##N },
  #include "lcopteasy.h"
  OPT_ENTRY(postfields,        POSTFIELDS,       TTT, 0, 0)
  OPT_ENTRY(httppost,          HTTPPOST,         TTT, 0, 0)
  OPT_ENTRY(share,             SHARE,            TTT, 0, 0)
  OPT_ENTRY(writefunction,     WRITEFUNCTION,    TTT, 0, 0)
  OPT_ENTRY(readfunction,      READFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(headerfunction,    HEADERFUNCTION,   TTT, 0, 0)
  OPT_ENTRY(progressfunction,  PROGRESSFUNCTION, TTT, 0, 0)
  OPT_ENTRY(seekfunction,      SEEKFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(debugfunction,     DEBUGFUNCTION,    TTT, 0, 0)
#if LCURL_CURL_VER_GE(7,19,6)
  OPT_ENTRY(ssh_keyfunction,   SSH_KEYFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,21,0)
  OPT_ENTRY(fnmatch_function,   FNMATCH_FUNCTION,   TTT, 0, 0)
  OPT_ENTRY(chunk_bgn_function, CHUNK_BGN_FUNCTION, TTT, 0, 0)
  OPT_ENTRY(chunk_end_function, CHUNK_END_FUNCTION, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,46,0)
  OPT_ENTRY(stream_depends,    STREAM_DEPENDS,   TTT, 0, 0)
  OPT_ENTRY(stream_depends_e,  STREAM_DEPENDS_E, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,56,0)
  OPT_ENTRY(mimepost,          MIMEPOST,         TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,63,0)
  OPT_ENTRY(curlu,             CURLU,            TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  OPT_ENTRY(trailerfunction,   TRAILERFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  OPT_ENTRY(hstsreadfunction,  HSTSREADFUNCTION, TTT, 0, 0)
  OPT_ENTRY(hstswritefunction, HSTSWRITEFUNCTION,TTT, 0, 0)
#endif
#undef OPT_ENTRY

#define OPT_ENTRY(L, N, T, S, D) { "unsetopt_"#L, lcurl_easy_unset_##N },
  #include "lcopteasy.h"
  OPT_ENTRY(postfields,        POSTFIELDS,       TTT, 0, 0)
  OPT_ENTRY(httppost,          HTTPPOST,         TTT, 0, 0)
  OPT_ENTRY(share,             SHARE,            TTT, 0, 0)
  OPT_ENTRY(writefunction,     WRITEFUNCTION,    TTT, 0, 0)
  OPT_ENTRY(readfunction,      READFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(headerfunction,    HEADERFUNCTION,   TTT, 0, 0)
  OPT_ENTRY(progressfunction,  PROGRESSFUNCTION, TTT, 0, 0)
  OPT_ENTRY(seekfunction,      SEEKFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(debugfunction,     DEBUGFUNCTION,    TTT, 0, 0)
#if LCURL_CURL_VER_GE(7,19,6)
  OPT_ENTRY(ssh_keyfunction,   SSH_KEYFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,21,0)
  OPT_ENTRY(fnmatch_function,   FNMATCH_FUNCTION,   TTT, 0, 0)
  OPT_ENTRY(chunk_bgn_function, CHUNK_BGN_FUNCTION, TTT, 0, 0)
  OPT_ENTRY(chunk_end_function, CHUNK_END_FUNCTION, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,46,0)
  OPT_ENTRY(stream_depends,    STREAM_DEPENDS,   TTT, 0, 0)
  OPT_ENTRY(stream_depends_e,  STREAM_DEPENDS_E, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,56,0)
  OPT_ENTRY(mimepost,          MIMEPOST,         TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,63,0)
  OPT_ENTRY(curlu,             CURLU,            TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  OPT_ENTRY(trailerfunction,   TRAILERFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  OPT_ENTRY(hstsreadfunction,  HSTSREADFUNCTION, TTT, 0, 0)
  OPT_ENTRY(hstswritefunction, HSTSWRITEFUNCTION,TTT, 0, 0)
#endif
#undef OPT_ENTRY

#define OPT_ENTRY(L, N, T, S) { "getinfo_"#L, lcurl_easy_get_##N },
  #include "lcinfoeasy.h"
#undef OPT_ENTRY

#if LCURL_CURL_VER_GE(7,56,0)
  { "mime",       lcurl_easy_mime           },
#endif

  { "pause",      lcurl_easy_pause          },
  { "reset",      lcurl_easy_reset          },
  { "setopt",     lcurl_easy_setopt         },
  { "getinfo",    lcurl_easy_getinfo        },
  { "unsetopt",   lcurl_easy_unsetopt       },
  { "escape",     lcurl_easy_escape         },
  { "unescape",   lcurl_easy_unescape       },
  { "perform",    lcurl_easy_perform        },
#if LCURL_CURL_VER_GE(7,62,0)
  { "upkeep",     lcurl_easy_upkeep         },
#endif
  { "close",      lcurl_easy_cleanup        },
  { "__gc",       lcurl_easy_cleanup        },
  { "__tostring", lcurl_easy_to_s           },

  { "setdata",    lcurl_easy_setdata        },
  { "getdata",    lcurl_easy_getdata        },

  {NULL,NULL}
};

static const lcurl_const_t lcurl_easy_opt[] = {

#define OPT_ENTRY(L, N, T, S, D) { "OPT_"#N, CURLOPT_##N },
#define FLG_ENTRY(N) { #N, CURL_##N },
#include "lcopteasy.h"
  OPT_ENTRY(postfields,        POSTFIELDS,       TTT, 0, 0)
  OPT_ENTRY(httppost,          HTTPPOST,         TTT, 0, 0)
  OPT_ENTRY(share,             SHARE,            TTT, 0, 0)
  OPT_ENTRY(writefunction,     WRITEFUNCTION,    TTT, 0, 0)
  OPT_ENTRY(readfunction,      READFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(headerfunction,    HEADERFUNCTION,   TTT, 0, 0)
  OPT_ENTRY(progressfunction,  PROGRESSFUNCTION, TTT, 0, 0)
  OPT_ENTRY(seekfunction,      SEEKFUNCTION,     TTT, 0, 0)
  OPT_ENTRY(debugfunction,     DEBUGFUNCTION,    TTT, 0, 0)
#if LCURL_CURL_VER_GE(7,19,6)
  OPT_ENTRY(ssh_keyfunction,   SSH_KEYFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,21,0)
  OPT_ENTRY(fnmatch_function,   FNMATCH_FUNCTION,   TTT, 0, 0)
  OPT_ENTRY(chunk_bgn_function, CHUNK_BGN_FUNCTION, TTT, 0, 0)
  OPT_ENTRY(chunk_end_function, CHUNK_END_FUNCTION, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,46,0)
  OPT_ENTRY(stream_depends,    STREAM_DEPENDS,   TTT, 0, 0)
  OPT_ENTRY(stream_depends_e,  STREAM_DEPENDS_E, TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,56,0)
  OPT_ENTRY(mimepost,          MIMEPOST,         TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,63,0)
  OPT_ENTRY(curlu,             CURLU,            TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,64,0)
  OPT_ENTRY(trailerfunction,   TRAILERFUNCTION,  TTT, 0, 0)
#endif
#if LCURL_CURL_VER_GE(7,74,0) && LCURL_USE_HSTS
  OPT_ENTRY(hstsreadfunction,  HSTSREADFUNCTION, TTT, 0, 0)
  OPT_ENTRY(hstswritefunction, HSTSWRITEFUNCTION,TTT, 0, 0)
#endif
#undef OPT_ENTRY
#undef FLG_ENTRY

#define OPT_ENTRY(L, N, T, S) { "INFO_"#N, CURLINFO_##N },
#include "lcinfoeasy.h"
#undef OPT_ENTRY

#define OPT_ENTRY(N) { #N, CURL##N },
  // Debug message types not easy info
  OPT_ENTRY(INFO_TEXT         )
  OPT_ENTRY(INFO_HEADER_IN    )
  OPT_ENTRY(INFO_HEADER_OUT   )
  OPT_ENTRY(INFO_DATA_IN      )
  OPT_ENTRY(INFO_DATA_OUT     )
  OPT_ENTRY(INFO_SSL_DATA_OUT )
  OPT_ENTRY(INFO_SSL_DATA_IN  )

  // File types for CURL_CHUNK_BGN_FUNCTION
#if LCURL_CURL_VER_GE(7,21,0)
  OPT_ENTRY(FILETYPE_DEVICE_BLOCK )
  OPT_ENTRY(FILETYPE_DEVICE_CHAR  )
  OPT_ENTRY(FILETYPE_DIRECTORY    )
  OPT_ENTRY(FILETYPE_DOOR         )
  OPT_ENTRY(FILETYPE_FILE         )
  OPT_ENTRY(FILETYPE_NAMEDPIPE    )
  OPT_ENTRY(FILETYPE_SOCKET       )
  OPT_ENTRY(FILETYPE_SYMLINK      )
  OPT_ENTRY(FILETYPE_UNKNOWN      )
#endif

#undef OPT_ENTRY

  {NULL, 0}
};

void lcurl_easy_initlib(lua_State *L, int nup){

  /* Hack. We ensure that lcurl_easy_t and lcurl_hpost_stream_t
     compatiable for readfunction
  */
  LCURL_ASSERT_SAME_OFFSET(lcurl_easy_t, magic,   lcurl_hpost_stream_t, magic);
  LCURL_ASSERT_SAME_OFFSET(lcurl_easy_t, L,       lcurl_hpost_stream_t, L);
  LCURL_ASSERT_SAME_OFFSET(lcurl_easy_t, rd,      lcurl_hpost_stream_t, rd);
  LCURL_ASSERT_SAME_OFFSET(lcurl_easy_t, rbuffer, lcurl_hpost_stream_t, rbuffer);
  LCURL_ASSERT_SAME_FIELD_SIZE(lcurl_easy_t, rbuffer, lcurl_hpost_stream_t, rbuffer);

  if(!lutil_createmetap(L, LCURL_EASY, lcurl_easy_methods, nup))
    lua_pop(L, nup);
  lua_pop(L, 1);

  lcurl_util_set_const(L, lcurl_easy_opt);
}

//}

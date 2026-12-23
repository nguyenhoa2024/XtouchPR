// Included once by AutoBridge.c after JSON decoding.
#ifdef __APPLE__
#include <TargetConditionals.h>
#endif
#if defined(TARGET_OS_IOS) && TARGET_OS_IOS
extern int moc_host_gcm(int,const void*,size_t,const void*,size_t,const void*,void*,size_t);
extern int moc_host_cbc(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t,size_t*);
extern int moc_host_p256(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t);
extern int (moc_host_ocr_detail)(const void*,int,int,int,char*,size_t,const char*);
#else
#define moc_host_gcm(...) 1
#define moc_host_cbc(...) 1
#define moc_host_p256(...) 1
#undef moc_host_ocr_detail
#define moc_host_ocr_detail(...) 1
#endif

static int host_gcm(lua_State *L,int op){
    size_t k=0,n=0,v=0,len;
    const char *key=NULL,*data=NULL,*iv=NULL;
    if(!op){
        lua_Integer bits=luaL_optinteger(L,1,256);
        luaL_argcheck(L,bits==128 || bits==192 || bits==256,1,"expected 128/192/256 bits");
        len=k=(size_t)bits/8;
    }else{
        size_t a;
        const char *algo=luaL_checklstring(L,1,&a);
        luaL_argcheck(L,a==7 && !memcmp(algo,"aes-gcm",7),1,"expected aes-gcm");
        key=luaL_checklstring(L,2,&k);
        luaL_argcheck(L,k==16 || k==24 || k==32,2,"invalid AES key size");
        data=luaL_checklstring(L,3,&n);
        if(!lua_isnoneornil(L,4)){
            iv=luaL_checklstring(L,4,&v);
            luaL_argcheck(L,v==12,4,"expected 12-byte nonce");
        }
        size_t overhead=iv?16:28;
        luaL_argcheck(L,op==1 || n>=overhead,3,"short GCM envelope");
        len=op==1?n+overhead:n-overhead;
    }
    luaL_Buffer b;
    char *out=luaL_buffinitsize(L,&b,len);
    (void)key; (void)data; (void)out;
    if(moc_host_gcm(op,key,k,data,n,iv,out,len)) return luaL_error(L,"CryptoKit unavailable or GCM operation failed");
    luaL_pushresultsize(&b,len);
    return 1;
}
static int host_keygen(lua_State *L){return host_gcm(L,0);}
static int host_encrypt(lua_State *L){return host_gcm(L,1);}
static int host_decrypt(lua_State *L){return host_gcm(L,2);}

/* AES-CBC (PKCS7) qua CommonCrypto. Envelope = IV(16) || ciphertext.
   crypto.aes_cbc_encrypt(key, plaintext[, iv16]) → envelope; iv tự sinh ngẫu nhiên nếu bỏ trống.
   crypto.aes_cbc_decrypt(key, envelope) → plaintext. Không xác thực — ưu tiên GCM khi cần toàn vẹn. */
static int host_cbc(lua_State *L,int op){
    size_t k=0,n=0,v=0; unsigned char ivbuf[16]; const char *iv=NULL; size_t cap;
    const char *key=luaL_checklstring(L,1,&k);
    luaL_argcheck(L,k==16 || k==24 || k==32,1,"invalid AES key size");
    const char *data=luaL_checklstring(L,2,&n);
    if(op==1){
        if(!lua_isnoneornil(L,3)){ iv=luaL_checklstring(L,3,&v); luaL_argcheck(L,v==16,3,"expected 16-byte IV"); }
        else { moc_host_random(ivbuf,16); iv=(const char*)ivbuf; v=16; }
        luaL_argcheck(L,n<=(size_t)64*1024*1024,2,"plaintext too large");
        cap=((n/16)+2)*16;
    }else{
        luaL_argcheck(L,n>=32 && (n%16)==0,2,"invalid CBC envelope");
        iv=NULL; v=0; cap=n-16;
    }
    luaL_Buffer b; char *out=luaL_buffinitsize(L,&b,cap); size_t written=0;
    (void)key;(void)data;(void)iv;(void)out;
    if(moc_host_cbc(op,key,k,data,n,iv,v,out,cap,&written)) return luaL_error(L,"AES-CBC unavailable or operation failed");
    luaL_pushresultsize(&b,written);
    return 1;
}
static int host_cbc_encrypt(lua_State *L){return host_cbc(L,1);}
static int host_cbc_decrypt(lua_State *L){return host_cbc(L,2);}

/* ECDSA P-256 qua CryptoKit. crypto.ecc_sign(priv32, msg) → sig64 (r||s).
   crypto.ecc_verify(pub65_x963, msg, sig64) → bool. */
static int host_p256(lua_State *L,int op){
    size_t k=0,n=0,s=0;
    const char *key=luaL_checklstring(L,1,&k);
    const char *msg=luaL_checklstring(L,2,&n);
    luaL_argcheck(L,n<=(size_t)64*1024*1024,2,"message too large");
    if(op==1){
        luaL_argcheck(L,k==32,1,"expected 32-byte P256 private key");
        luaL_Buffer b; char *out=luaL_buffinitsize(L,&b,64);
        (void)key;(void)msg;(void)out;
        if(moc_host_p256(1,key,k,msg,n,NULL,0,out,64)) return luaL_error(L,"P256 sign unavailable or failed");
        luaL_pushresultsize(&b,64);
        return 1;
    }else{
        const char *sig=luaL_checklstring(L,3,&s);
        luaL_argcheck(L,k==65,1,"expected 65-byte X9.63 public key");
        luaL_argcheck(L,s==64,3,"expected 64-byte signature");
        unsigned char res=0;
        (void)key;(void)msg;(void)sig;
        if(moc_host_p256(2,key,k,msg,n,sig,s,&res,1)) return luaL_error(L,"P256 verify unavailable or failed");
        lua_pushboolean(L,res==1);
        return 1;
    }
}
static int host_p256_sign(lua_State *L){return host_p256(L,1);}
static int host_p256_verify(lua_State *L){return host_p256(L,2);}

static int host_detail(lua_State *L){
    lua_Integer o=luaL_optinteger(L,1,1);
    luaL_argcheck(L,o>=1 && o<=8,1,"expected EXIF orientation 1..8");
    size_t cap=1024*1024;
    char *buf=lua_newuserdatauv(L,cap,0);
    if(!ensure_frame()) return luaL_error(L,"screen.ocr_detail: capture unavailable");
    if(moc_host_ocr_detail(gFrame,gFW,gFH,(int)o,buf,cap,NULL))
        return luaL_error(L,"screen.ocr_detail: Vision failed or result exceeds 1 MiB");
    lua_pushstring(L,buf);
    lua_replace(L,1);
    lua_settop(L,1);
    return l_json_decode(L);
}

/* vocr.* — tên namespace OCR của bản gốc XXTouch, nhưng chạy OCR trên MỘT OBJECT ẢNH
   bất kỳ (không chỉ khung màn hình). Dùng chung host Vision (moc_host_ocr / _detail).
   Đây là CHỨC NĂNG THẬT (OCR ảnh do script tạo/giải mã), không phải stub/alias rỗng.
   vocr.ocr_screen (toàn màn hình) = alias screen.ocr, gắn trong PRELUDE. */
static int host_vocr_image(lua_State *L){
    Img *im = check_img(L,1);
    if(!im->rgba || im->w<=0 || im->h<=0) return luaL_error(L,"vocr.ocr_image: ảnh rỗng");
    char out[16384]; out[0]=0;
    unsigned char *tmp; const unsigned char *px=img_multiplied(L,im,&tmp); int rc=moc_host_ocr(px, im->w, im->h, out, sizeof out); free(tmp);
    if(rc) return luaL_error(L,"vocr.ocr_image: nhận dạng thất bại");
    lua_pushstring(L,out);
    return 1;
}
static int host_vocr_obj(lua_State *L){
    Img *im = check_img(L,1);
    lua_Integer o=luaL_optinteger(L,2,1);
    luaL_argcheck(L,o>=1 && o<=8,2,"expected EXIF orientation 1..8");
    if(!im->rgba || im->w<=0 || im->h<=0) return luaL_error(L,"vocr.ocr_obj: ảnh rỗng");
    size_t cap=1024*1024;
    char *buf=lua_newuserdatauv(L,cap,0);
    const char *lang=lua_type(L,3)==LUA_TSTRING?lua_tostring(L,3):NULL;
    if(lua_istable(L,4)){ o|=1024; lua_getfield(L,4,"fast"); if(lua_toboolean(L,-1)) o|=256; lua_getfield(L,4,"correction"); if(lua_toboolean(L,-1)) o|=512; lua_settop(L,5); }
    (void)lang; (void)o;
    if(!im->rgba) return luaL_error(L,"vocr.ocr_obj: ảnh rỗng");
    unsigned char *tmp; const unsigned char *px=img_multiplied(L,im,&tmp); int rc=moc_host_ocr_detail(px,im->w,im->h,(int)o,buf,cap,lang); (void)px; free(tmp);
    if(rc) return luaL_error(L,"vocr.ocr_obj: Vision failed or result exceeds 1 MiB");
    lua_pushstring(L,buf);
    /* đẩy chuỗi JSON lên đáy stack rồi decode -> bảng (giống screen.ocr_detail) */
    lua_replace(L,1);
    lua_settop(L,1);
    return l_json_decode(L);
}

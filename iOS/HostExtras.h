// Included once by AutoBridge.c after JSON decoding.
#ifdef __APPLE__
#include <TargetConditionals.h>
#endif
#if defined(TARGET_OS_IOS) && TARGET_OS_IOS
extern int moc_host_gcm(int,const void*,size_t,const void*,size_t,const void*,void*,size_t);
extern int moc_host_cbc(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t,size_t*);
extern int moc_host_p256(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t);
extern int moc_host_ocr_detail(const void*,int,int,int,char*,size_t);
#else
#define moc_host_gcm(...) 1
#define moc_host_cbc(...) 1
#define moc_host_p256(...) 1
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

static int host_detail(lua_State *L){
    lua_Integer o=luaL_optinteger(L,1,1);
    luaL_argcheck(L,o>=1 && o<=8,1,"expected EXIF orientation 1..8");
    if(!ensure_frame()) return luaL_error(L,"screen.ocr_detail: capture unavailable");
    size_t cap=1024*1024;
    char *buf=lua_newuserdatauv(L,cap,0);
    if(moc_host_ocr_detail(gFrame,gFW,gFH,(int)o,buf,cap))
        return luaL_error(L,"screen.ocr_detail: Vision failed or result exceeds 1 MiB");
    lua_pushstring(L,buf);
    lua_replace(L,1);
    lua_settop(L,1);
    return l_json_decode(L);
}

// Included once by AutoBridge.c (dùng Img, stop_now/stop_error, img_create). Mảng nhiều chiều cho coreml.* và onnxruntime.*: C thuần, chạy được trên Linux.
// Lua/handbook/coreml.lua dựng API công khai trên bảng hàm này; mọi hàm ở đây ném lỗi, lớp Lua đổi thành nil + lý do như tài liệu.
// Chỉ số và trục nhận từ script đếm từ 1 (âm = đếm từ cuối), bên trong đếm từ 0.
#include "ShapeCore.h"

#define TSR_DIMS 8
#define TSR_BUDGET (256u*1024u*1024u)                                       /* tổng vùng nhớ tensor của một lần chạy, ngoài trần 256 MiB của Lua */
enum { TS_I32, TS_F32, TS_F16, TS_F64, TS_I64, TS_U8, TS_I8, TS_BOOL, TS_U16, TS_U32, TS_I16, TS_U64, TS_BF16, TS_NTYPES };
static const char *const TSR_NAME[] = {"int32","float32","float16","double","int64","uint8","int8","bool","uint16","uint32","int16","uint64","bfloat16"};
static const int TSR_SIZE[] = {4,4,2,8,8,1,1,1,2,4,2,8,2};
static const char *const TSR_MT[] = {"coreml_multi_array_object","onnxruntime_tensor"};
typedef struct { size_t bytes; int64_t refs; } TsrBuf;                      /* dữ liệu nằm ngay sau; nhiều tensor có thể cùng trỏ vào (view) */
typedef struct { TsrBuf *b; int type, rank, ort; int64_t off, n[TSR_DIMS], st[TSR_DIMS]; } Tsr;    /* off, st tính theo phần tử */
static size_t g_tsr_bytes = 0;

static double tsr_half(uint16_t h){
    int e=(h>>10)&31; double m=h&1023, v = e==0 ? ldexp(m,-24) : e==31 ? (m ? NAN : INFINITY) : ldexp(m+1024,e-25);
    return h&0x8000 ? -v : v;
}
static uint16_t tsr_to_half(double v){
    uint16_t s = signbit(v)?0x8000:0; v=fabs(v);
    if(isnan(v)) return (uint16_t)(s|0x7e00);
    if(v>=65520) return (uint16_t)(s|0x7c00);
    if(v<ldexp(1,-14)) return (uint16_t)(s|(uint16_t)lrint(ldexp(v,24)));   /* số dưới chuẩn; làm tròn lên 1024 thành số chuẩn nhỏ nhất, vẫn đúng mã */
    int e; double m=frexp(v,&e); return (uint16_t)(s|(uint16_t)(((e+14)<<10)+(int)lrint(ldexp(m,11))-1024));
}
static double tsr_load(const unsigned char *p, int type){
    switch(type){
    case TS_I32: { int32_t v; memcpy(&v,p,4); return v; }
    case TS_F32: { float v; memcpy(&v,p,4); return (double)v; }
    case TS_F16: { uint16_t v; memcpy(&v,p,2); return tsr_half(v); }
    case TS_F64: { double v; memcpy(&v,p,8); return v; }
    case TS_I64: { int64_t v; memcpy(&v,p,8); return (double)v; }
    case TS_U8: return *p;
    case TS_I8: return (signed char)*p;
    case TS_BOOL: return *p?1:0;
    case TS_U16: { uint16_t v; memcpy(&v,p,2); return v; }
    case TS_I16: { int16_t v; memcpy(&v,p,2); return v; }
    case TS_U64: { uint64_t v; memcpy(&v,p,8); return (double)v; }
    case TS_BF16: { uint16_t v; memcpy(&v,p,2); uint32_t w=(uint32_t)v<<16; float f; memcpy(&f,&w,4); return (double)f; }     /* 16 bit cao của float32 */
    default: { uint32_t v; memcpy(&v,p,4); return v; }
    }
}
/* Amounts to whole types as in the original: rounded half away from zero; 8 and 16 bits and int64 stop at their limits, 32 bits keep the low half of the int64. */
static double tsr_clip(double v, double lo, double hi){ return isnan(v)?0:round(v<lo?lo:v>hi?hi:v); }
static int64_t tsr_i64(double v){ v=round(v); return isnan(v)?0:v>=9223372036854775807.0?INT64_MAX:v<=-9223372036854775808.0?INT64_MIN:(int64_t)v; }
static void tsr_save(unsigned char *p, int type, double v){
    switch(type){
    case TS_I32: { uint32_t x=(uint32_t)(uint64_t)tsr_i64(v); memcpy(p,&x,4); break; }
    case TS_F32: { float x=(float)v; memcpy(p,&x,4); break; }
    case TS_F16: { uint16_t x=tsr_to_half(v); memcpy(p,&x,2); break; }
    case TS_F64: memcpy(p,&v,8); break;
    case TS_I64: { int64_t x=tsr_i64(v); memcpy(p,&x,8); break; }
    case TS_U8: *p=(unsigned char)tsr_clip(v,0,255); break;
    case TS_I8: *p=(unsigned char)(signed char)tsr_clip(v,-128,127); break;
    case TS_BOOL: *p = v!=0; break;
    case TS_U16: { uint16_t x=(uint16_t)tsr_clip(v,0,65535); memcpy(p,&x,2); break; }
    case TS_I16: { int16_t x=(int16_t)tsr_clip(v,-32768,32767); memcpy(p,&x,2); break; }
    case TS_U64: { double r=round(v); uint64_t x = !(r>=1)?0 : r>=18446744073709551615.0 ? UINT64_MAX : (uint64_t)r; memcpy(p,&x,8); break; }
    case TS_BF16: { float f=(float)v; uint32_t w; memcpy(&w,&f,4); uint16_t x=isnan(v)?0x7fc0:(uint16_t)((w+0x7fff+((w>>16)&1))>>16); memcpy(p,&x,2); break; }                                   /* làm tròn về số chẵn gần nhất */
    default: { uint32_t x=v>0?(uint32_t)(uint64_t)tsr_i64(v):0; memcpy(p,&x,4); break; }
    }
}
static int tsr_long(int type){ return type==TS_I64 || type==TS_U64; }       /* double không giữ đủ 64 bit: các phép so sánh, cộng trừ nhân đi đường số nguyên */
static int64_t tsr_loadi(const unsigned char *p, int type){ if(tsr_long(type)){ int64_t v; memcpy(&v,p,8); return v; } return (int64_t)tsr_load(p,type); }       /* kiểu nguyên; uint64 giữ nguyên bit */
/* Chép một phần tử, đổi kiểu khi cần. int64 <-> uint64 kẹp trong khoảng mà không qua double. */
static void tsr_move(unsigned char *d, int to, const unsigned char *s, int from){
    if(to==from){ memcpy(d,s,(size_t)TSR_SIZE[to]); return; }
    if(tsr_long(to) && tsr_long(from)){ int64_t v; memcpy(&v,s,8); if(v<0) v=to==TS_U64?0:INT64_MAX; memcpy(d,&v,8); return; }
    tsr_save(d,to,tsr_load(s,from));
}
static int tsr_float(int type){ return type==TS_F32 || type==TS_F16 || type==TS_F64 || type==TS_BF16; }
static int tsr_type(lua_State *L, int idx, int def, int ort){
    if(def>=0 && lua_isnoneornil(L,idx)) return def;
    const char *s=luaL_checkstring(L,idx); if(!strcmp(s,"float64")) return TS_F64;
    if(!strcmp(s,"float")) return TS_F32;
    for(int i=0;i<(ort?TS_NTYPES:TS_F64+1);i++) if(!strcmp(s,TSR_NAME[i])) return i;                                /* a multi array holds int32, float32, float16 or double */
    lua_pushfstring(L,ort?"unsupported tensor element type `%s`":"unsupported multi array data type `%s`",s); return lua_error(L);
}

/* Wrong arguments. coreml raises them, onnxruntime mostly gives nil and the words: "\1<argument>:<words>" is raised by tl_report, everything else is returned by the Lua part. */
static int tsr_raise(lua_State *L, int i, const char *fmt, ...){ va_list a; va_start(a,fmt); lua_pushfstring(L,"\1%d:",i); lua_pushvfstring(L,fmt,a); va_end(a); lua_concat(L,2); return lua_error(L); }
static int tsr_say(lua_State *L, const char *text){ lua_pushstring(L,text); return lua_error(L); }
static int tsr_no(lua_State *L, int ort, int i, const char *text, const char *said){ return ort ? tsr_say(L,said?said:text) : tsr_raise(L,i,"%s",text); }
static lua_Integer tsr_whole_arg(lua_State *L, int idx, int i){              /* luaL_checkinteger with the number of the argument as the script sees it */
    int ok; lua_Integer v=lua_tointegerx(L,idx,&ok); if(ok) return v;
    if(lua_isnumber(L,idx)) tsr_raise(L,i,"number has no integer representation");
    tsr_raise(L,i,"number expected, got %s",luaL_typename(L,idx)); return 0;
}
static double tsr_num_arg(lua_State *L, int idx, int i){ int ok; double v=lua_tonumberx(L,idx,&ok); if(!ok) tsr_raise(L,i,"number expected, got %s",luaL_typename(L,idx)); return v; }

static unsigned char *tsr_data(const Tsr *t){ return (unsigned char*)(t->b+1) + (size_t)t->off*(size_t)TSR_SIZE[t->type]; }
static int64_t tsr_count(const Tsr *t){ int64_t c=1; for(int i=0;i<t->rank;i++) c*=t->n[i]; return c; }
static int tsr_contig(const Tsr *t){ int64_t s=1; for(int i=t->rank-1;i>=0;i--){ if(t->n[i]!=1 && t->st[i]!=s) return 0; s*=t->n[i]; } return 1; }
static void tsr_drop(Tsr *t){ TsrBuf *b=t->b; t->b=NULL; if(b && --b->refs==0){ g_tsr_bytes-=b->bytes; free(b); } }
static Tsr *tsr_test(lua_State *L, int idx){ Tsr *t=(Tsr*)luaL_testudata(L,idx,TSR_MT[0]); return t?t:(Tsr*)luaL_testudata(L,idx,TSR_MT[1]); }
static int tsr_gc(lua_State *L){ Tsr *t=tsr_test(L,1); if(t) tsr_drop(t); return 0; }
static Tsr *tsr_arg_at(lua_State *L, int idx, int i){
    Tsr *t=tsr_test(L,idx), *o; if(t && t->b) return t;
    if(!t && (o=tsr_test(L,1))!=NULL && o->ort) tsr_raise(L,i,"onnxruntime.tensor expected, got %s",luaL_typename(L,idx));
    tsr_raise(L,i,"\2%s",luaL_typename(L,idx)); return t;
}
static Tsr *tsr_check(lua_State *L, int idx){ return tsr_arg_at(L,idx,idx); }
static Tsr *tsr_blank(lua_State *L, int type, int rank, const int64_t *n, int ort){
    if(rank<0 || rank>TSR_DIMS) luaL_error(L,"tensors have at most %d dimensions",TSR_DIMS);
    Tsr *t=(Tsr*)lua_newuserdatauv(L,sizeof *t,0); memset(t,0,sizeof *t);
    luaL_setmetatable(L,TSR_MT[ort?1:0]); t->type=type; t->rank=rank; t->ort=ort?1:0;
    int64_t s=1; for(int i=rank-1;i>=0;i--){ t->n[i]=n[i]; t->st[i]=s; s*=n[i]; }
    return t;
}
/* Số phần tử. Chiều 0 tính như 1 khi kiểm trần: bước nhảy của các chiều còn lại vẫn phải nhân được mà không tràn. */
static int64_t tsr_total(lua_State *L, int rank, const int64_t *n){
    int64_t c=1; int empty=0; if(rank<0 || rank>TSR_DIMS) luaL_error(L,"tensors have at most %d dimensions",TSR_DIMS);
    for(int i=0;i<rank;i++){ if(n[i]<0) tsr_say(L,"shape entries must be >= 0"); if(!n[i]){ empty=1; continue; } if(c>(int64_t)TSR_BUDGET/n[i]) tsr_say(L,"tensor is too large"); c*=n[i]; }
    return empty?0:c;
}
static Tsr *tsr_push(lua_State *L, int type, int rank, const int64_t *n, int ort){                  /* tensor mới, toàn 0, ở đỉnh stack */
    int64_t c=tsr_total(L,rank,n);
    size_t bytes=(size_t)c*(size_t)TSR_SIZE[type];
    if(bytes>TSR_BUDGET) luaL_error(L,"tensor is too large (%d MiB, at most %d MiB)",(int)(bytes>>20),(int)(TSR_BUDGET>>20));
    if(engine_closing(L)) luaL_error(L,"script đang kết thúc");
    Tsr *t=tsr_blank(L,type,rank,n,ort);
    if(g_tsr_bytes+bytes>TSR_BUDGET) lua_gc(L,LUA_GCCOLLECT,0);              /* vùng nhớ ngoài Lua không tự gây áp lực GC */
    if(g_tsr_bytes+bytes>TSR_BUDGET) luaL_error(L,"tensors use more than %d MiB",(int)(TSR_BUDGET>>20));
    TsrBuf *b=(TsrBuf*)calloc(1,sizeof *b+(bytes?bytes:1)); if(!b) luaL_error(L,"hết bộ nhớ");
    b->bytes=bytes; b->refs=1; g_tsr_bytes+=bytes; t->b=b; moc_native_grew(L,bytes); return t;
}
static Tsr *tsr_view(lua_State *L, const Tsr *t, int rank, const int64_t *n, const int64_t *st, int64_t off){
    Tsr *v=tsr_blank(L,t->type,rank,n,t->ort); if(st) memcpy(v->st,st,sizeof(int64_t)*(size_t)rank);
    v->off=off; v->b=t->b; v->b->refs++; return v;
}

/* Duyệt từng hàng (chiều cuối) theo thứ tự hàng trước. */
typedef struct { const Tsr *t; int64_t i[TSR_DIMS], left, n, step; const unsigned char *p; } TsrIt;
static TsrIt tsr_it(const Tsr *t){
    TsrIt it; memset(&it,0,sizeof it); it.t=t; it.p=tsr_data(t); int64_t c=tsr_count(t);
    it.n=t->rank?t->n[t->rank-1]:1; it.step=t->rank?t->st[t->rank-1]*TSR_SIZE[t->type]:0; it.left=c?c/it.n:0; return it;
}
static void tsr_next(TsrIt *it){
    const Tsr *t=it->t; it->left--;
    for(int d=t->rank-2;d>=0;d--){ it->p+=t->st[d]*TSR_SIZE[t->type]; if(++it->i[d]<t->n[d]) return; it->p-=t->st[d]*t->n[d]*TSR_SIZE[t->type]; it->i[d]=0; }
}
#define TSR_TICK(L,k,mask) do { if(!((k)&(mask)) && stop_now()) return stop_error(L); } while(0)
static double *tsr_tmp(lua_State *L, int64_t n){ return (double*)lua_newuserdatauv(L,sizeof(double)*(size_t)(n>0?n:1),0); }            /* bộ đệm do GC giữ, nằm trong trần bộ nhớ Lua */
static double *tsr_read(lua_State *L, const Tsr *t){                        /* mọi phần tử theo thứ tự hàng trước; đẩy bộ đệm lên stack */
    double *v=tsr_tmp(L,tsr_count(t)), *o=v; int s=t->type;
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){
        if(!(it.left&1023) && stop_now()) stop_error(L);
        if(s==TS_F32 && it.step==4){ const float *f=(const float*)(const void*)it.p; for(int64_t k=0;k<it.n;k++) *o++=(double)f[k]; }
        else for(int64_t k=0;k<it.n;k++) *o++=tsr_load(it.p+k*it.step,s);
    }
    return v;
}
static uint64_t tsr_key(int64_t v, int type){ return type==TS_I64?(uint64_t)v^(1ull<<63):type==TS_U64?(uint64_t)v:0; }                                        /* khoá phụ khi hai double bằng nhau */
static int64_t *tsr_readi(lua_State *L, const Tsr *t){
    int64_t *v=(int64_t*)lua_newuserdatauv(L,sizeof *v*(size_t)(tsr_count(t)+1),0), *o=v;
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(!(it.left&1023) && stop_now()) stop_error(L); for(int64_t k=0;k<it.n;k++) *o++=tsr_loadi(it.p+k*it.step,t->type); }
    return v;
}
static void tsr_write(Tsr *t, const double *v){ unsigned char *p=tsr_data(t); int64_t n=tsr_count(t); int z=TSR_SIZE[t->type]; if(t->type==TS_F32){ float *f=(float*)(void*)p; for(int64_t i=0;i<n;i++) f[i]=(float)v[i]; } else for(int64_t i=0;i<n;i++) tsr_save(p+i*z,t->type,v[i]); }   /* t liền mạch */
static void tsr_pack(const Tsr *t, unsigned char *o){                       /* chép nguyên phần tử, ra vùng liền mạch */
    size_t z=(size_t)TSR_SIZE[t->type];
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(it.step==(int64_t)z){ memcpy(o,it.p,z*(size_t)it.n); o+=z*(size_t)it.n; } else for(int64_t k=0;k<it.n;k++,o+=z) memcpy(o,it.p+k*it.step,z); }
}
/* An axis 1..rank (from the end when negative) -> from 0. i: argument as the script sees it; words for a wrong axis (said: onnxruntime's); whole: coreml's words for no whole number. */
static int tsr_dim(lua_State *L, int idx, int rank, int def, int ort, int i, const char *text, const char *said, const char *whole){
    if(lua_isnoneornil(L,idx) && def>=0) return def;
    if(whole && !ort && (lua_type(L,idx)!=LUA_TNUMBER || !lua_isinteger(L,idx))){ int ok=0; if(lua_type(L,idx)==LUA_TNUMBER) lua_tointegerx(L,idx,&ok); if(!ok) tsr_raise(L,i,"%s",whole); }
    lua_Integer d=tsr_whole_arg(L,idx,i); if(d<0) d+=rank+1;
    if(d<1 || d>rank) tsr_no(L,ort,i,text,said);
    return (int)d-1;
}
#define TSR_AXIS "axis out of range", NULL, "axis must be an integer"
static int tsr_shape(lua_State *L, int idx, int64_t *n, int ort){            /* table of sizes -> n, returns the rank */
    if(!lua_istable(L,idx)) tsr_say(L,"shape must be a table");
    lua_Integer r=luaL_len(L,idx); if(r>TSR_DIMS) luaL_error(L,"tensors have at most %d dimensions",TSR_DIMS);
    for(lua_Integer i=1;i<=r;i++){ lua_geti(L,idx,i); int ok; n[i-1]=lua_tointegerx(L,-1,&ok); if(!ok) tsr_say(L,ort?"shape entries must be integers":"shape entries must be positive integers"); lua_pop(L,1); }
    return (int)r;
}
static int64_t tsr_pos(lua_State *L, lua_Integer v, int64_t n, int ort, int i, const char *text){ int64_t p=v<0?v+n:v-1; if(v==0 || p<0 || p>=n) tsr_no(L,ort,i,text,NULL); return p; }

/* ---------- tạo, đọc ---------- */
static int tl_new(lua_State *L){ int64_t n[TSR_DIMS]; int ort=lua_toboolean(L,3), ty=tsr_type(L,1,-1,ort), r=tsr_shape(L,2,n,ort); tsr_push(L,ty,r,n,ort); return 1; }
static void tsr_put(lua_State *L, unsigned char *p, int type, int ort){              /* giá trị Lua ở đỉnh -> phần tử (int64 giữ đủ 64 bit) */
    if(lua_type(L,-1)==LUA_TBOOLEAN){ tsr_save(p,type,lua_toboolean(L,-1)); return; }
    if((type==TS_I64 || (type==TS_U64 && lua_tointeger(L,-1)>=0)) && lua_isinteger(L,-1)){ int64_t v=lua_tointeger(L,-1); memcpy(p,&v,8); return; }
    int ok; double v=lua_tonumberx(L,-1,&ok); if(!ok || lua_type(L,-1)!=LUA_TNUMBER) tsr_say(L,ort?"tensor data must contain only numbers or booleans":"multi array data must contain only numbers or booleans");
    tsr_save(p,type,v);
}
#define TSR_COUNT(ort) ((ort)?"tensor data count does not match shape":"multi array data count does not match shape")
static int64_t tsr_fill(lua_State *L, Tsr *t, int64_t at, int64_t n, int depth){                     /* bảng ở đỉnh, phẳng hoặc lồng */
    if(depth>TSR_DIMS) tsr_say(L,"data is nested too deeply");
    luaL_checkstack(L,4,NULL); lua_Integer len=luaL_len(L,-1); int z=TSR_SIZE[t->type];
    for(lua_Integer i=1;i<=len;i++){
        if(!(i&0xFFFF) && stop_now()) stop_error(L);
        lua_geti(L,-1,i);
        if(lua_istable(L,-1)) at=tsr_fill(L,t,at,n,depth+1);
        else { if(at>=n) tsr_say(L,TSR_COUNT(t->ort)); tsr_put(L,tsr_data(t)+at*z,t->type,t->ort); at++; }
        lua_pop(L,1);
    }
    return at;
}
static int tl_from(lua_State *L){ lua_settop(L,4);                                           /* (dữ liệu, shape, kiểu, ort): bảng hoặc một số điền khắp tensor */
    int64_t n[TSR_DIMS]; int ort=lua_toboolean(L,4), r=tsr_shape(L,2,n,ort), ty=tsr_type(L,3,TS_F32,ort); Tsr *t=tsr_push(L,ty,r,n,ort); int64_t c=tsr_count(t);
    lua_pushvalue(L,1);
    if(lua_istable(L,-1)){ int64_t got=tsr_fill(L,t,0,c,1); if(got!=c) return tsr_say(L,TSR_COUNT(ort)); }
    else { unsigned char one[8]; int z=TSR_SIZE[ty]; tsr_put(L,one,ty,ort); for(int64_t i=0;i<c;i++) memcpy(tsr_data(t)+i*z,one,(size_t)z); }
    lua_pop(L,1); return 1;
}
static int tl_from_bytes(lua_State *L){
    int64_t n[TSR_DIMS]; int ort=lua_toboolean(L,4), ty=tsr_type(L,1,-1,ort), r=tsr_shape(L,2,n,ort); size_t len; const char *s=luaL_checklstring(L,3,&len); Tsr *t=tsr_push(L,ty,r,n,ort);
    if((size_t)tsr_count(t)*(size_t)TSR_SIZE[ty]!=len) return luaL_error(L,"%d bytes given, the shape needs %d",(int)len,(int)(tsr_count(t)*TSR_SIZE[ty]));
    memcpy(tsr_data(t),s,len); return 1;
}
static int tl_bytes(lua_State *L){ Tsr *t=tsr_check(L,1); luaL_Buffer b; size_t n=(size_t)tsr_count(t)*(size_t)TSR_SIZE[t->type]; char *o=luaL_buffinitsize(L,&b,n); tsr_pack(t,(unsigned char*)o); luaL_pushresultsize(&b,n); return 1; }
static int tl_info(lua_State *L){                                           /* -> kiểu, số phần tử, shape, strides, liền mạch */
    Tsr *t=tsr_check(L,1); lua_pushstring(L,TSR_NAME[t->type]); lua_pushinteger(L,tsr_count(t));
    for(int k=0;k<2;k++){ lua_createtable(L,t->rank,0); for(int i=0;i<t->rank;i++){ lua_pushinteger(L,k?t->st[i]:t->n[i]); lua_rawseti(L,-2,i+1); } }
    lua_pushboolean(L,tsr_contig(t)); return 5;
}
static int tl_kind(lua_State *L){ Tsr *t=tsr_test(L,1); if(!t) lua_pushnil(L); else lua_pushinteger(L,t->ort); return 1; }
static void tsr_value(lua_State *L, const unsigned char *p, int type){
    if(tsr_float(type)) lua_pushnumber(L,tsr_load(p,type));
    else if(type==TS_BOOL) lua_pushboolean(L,*p);
    else if(type==TS_I64){ int64_t v; memcpy(&v,p,8); lua_pushinteger(L,v); }
    else if(type==TS_U64) lua_pushnumber(L,tsr_load(p,type));                  /* a float, as in the original */
    else lua_pushinteger(L,(lua_Integer)tsr_load(p,type));
}
static int tl_table(lua_State *L){                                          /* bảng PHẲNG, như ví dụ của tài liệu */
    Tsr *t=tsr_check(L,1); int64_t c=tsr_count(t), k=0; lua_createtable(L,c<0x7fffffff?(int)c:0,0);
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(!(it.left&255) && stop_now()) return stop_error(L); for(int64_t i=0;i<it.n;i++){ tsr_value(L,it.p+i*it.step,t->type); lua_rawseti(L,-2,++k); } }
    return 1;
}
static unsigned char *tsr_cell(lua_State *L, Tsr *t){ int64_t o=0; for(int i=0;i<t->rank;i++) o+=tsr_pos(L,tsr_whole_arg(L,2+i,2+i),t->n[i],1,2+i,"index out of range")*t->st[i]; return tsr_data(t)+o*TSR_SIZE[t->type]; }
static int tl_get(lua_State *L){ Tsr *t=tsr_check(L,1); if(lua_gettop(L)!=t->rank+1) return tsr_say(L,"index count does not match tensor rank"); tsr_value(L,tsr_cell(L,t),t->type); return 1; }
static int tl_set(lua_State *L){ Tsr *t=tsr_check(L,1); if(lua_gettop(L)!=t->rank+2) return tsr_raise(L,0,"tensor:set expects %d arguments",t->rank+1); unsigned char *p=tsr_cell(L,t); tsr_put(L,p,t->type,1); return 0; }
static int tl_cast(lua_State *L){ lua_settop(L,3);                                           /* bản sao liền mạch, đổi kiểu và loại nếu cần */
    Tsr *t=tsr_check(L,1); int ort=lua_isnoneornil(L,3)?t->ort:lua_toboolean(L,3), ty=tsr_type(L,2,t->type,ort); Tsr *o=tsr_push(L,ty,t->rank,t->n,ort);
    if(ty==t->type) tsr_pack(t,tsr_data(o));
    else { unsigned char *d=tsr_data(o); int z=TSR_SIZE[ty]; for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(!(it.left&1023) && stop_now()) return stop_error(L); for(int64_t k=0;k<it.n;k++,d+=z) tsr_move(d,ty,it.p+k*it.step,t->type); } }
    return 1;
}
static int tl_copy_into(lua_State *L){                                      /* (đích, nguồn): chép đè, hai bên cùng số phần tử; đích có thể là view */
    Tsr *d=tsr_check(L,1), *s=tsr_check(L,2); if(tsr_count(d)!=tsr_count(s)) return tsr_say(L,TSR_COUNT(d->ort));
    size_t w=(size_t)TSR_SIZE[s->type]; unsigned char *b=(unsigned char*)lua_newuserdatauv(L,w*(size_t)tsr_count(s)+1,0); tsr_pack(s,b);         /* qua bộ đệm vì hai bên có thể chung vùng nhớ */
    for(TsrIt it=tsr_it(d);it.left;tsr_next(&it)) for(int64_t k=0;k<it.n;k++,b+=w) tsr_move((unsigned char*)(uintptr_t)(it.p+k*it.step),d->type,b,s->type);
    return 0;
}

/* ---------- hình dạng ---------- */
static int tl_reshape(lua_State *L){
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], c=tsr_count(t); if(!lua_istable(L,2)) return tsr_no(L,t->ort,2,"shape must be a table",NULL);
    int r=tsr_shape(L,2,n,t->ort), free_at=-1; if(!r && !t->ort) return tsr_say(L,"shape must not be empty");
    for(int i=0;i<r;i++) if(n[i]==-1 && free_at<0){ free_at=i; n[i]=1; }
    for(int i=0;i<r;i++) if(n[i]<0) return tsr_say(L,t->ort?"shape entries must be >= 0":"shape entries must be positive integers");
    int64_t k=tsr_total(L,r,n); if(free_at>=0 && k && c%k==0){ n[free_at]=c/k; k=c; }
    if(k!=c) return tsr_say(L,"reshape element count mismatch");
    if(!tsr_contig(t)){ if(!t->ort) return tsr_raise(L,1,"reshape requires contiguous layout"); Tsr *o=tsr_push(L,t->type,r,n,1); tsr_pack(t,tsr_data(o)); return 1; }
    tsr_view(L,t,r,n,NULL,t->off); return 1;
}
static int tl_transpose(lua_State *L){ lua_settop(L,2);                       /* no axes: turned round (inside the engine) */
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], s[TSR_DIMS]; int seen=0, given=!lua_isnil(L,2);
    if(given){ if(!lua_istable(L,2)) return tsr_no(L,t->ort,2,"axes must be a table",NULL); if(luaL_len(L,2)!=t->rank) return tsr_no(L,t->ort,2,"axes count must match rank","axes count must match tensor rank"); }
    for(int i=0;i<t->rank;i++){
        int a=t->rank-1-i; if(given){ lua_geti(L,2,i+1); int ok; lua_Integer v=lua_tointegerx(L,-1,&ok); lua_pop(L,1); if(!ok) return tsr_no(L,t->ort,2,"axes entries must be integers",NULL); if(v<0) v+=t->rank+1; if(v<1 || v>t->rank) return tsr_no(L,t->ort,2,"axes entries out of range",NULL); a=(int)v-1; }
        if(seen&(1<<a)) return tsr_no(L,t->ort,2,"axes entries must be unique",NULL);
        seen|=1<<a; n[i]=t->n[a]; s[i]=t->st[a];
    }
    tsr_view(L,t,t->rank,n,s,t->off); return 1;
}
static int tl_squeeze(lua_State *L){ lua_settop(L,2);                         /* nothing left: onnxruntime has shape {}, coreml {1} */
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], s[TSR_DIMS]; int r=0, only=lua_isnil(L,2)?-1:tsr_dim(L,2,t->rank,-1,t->ort,2,"squeeze dim out of range","axis out of range",NULL);
    if(only>=0 && t->n[only]!=1) return tsr_no(L,t->ort,2,"squeeze dim size must be 1","squeeze dimension size must be 1");
    for(int i=0;i<t->rank;i++) if(only>=0 ? i!=only : t->n[i]!=1){ n[r]=t->n[i]; s[r++]=t->st[i]; }
    if(!r && !t->ort){ n[0]=1; s[0]=1; r=1; }
    tsr_view(L,t,r,n,s,t->off); return 1;
}
static int tl_unsqueeze(lua_State *L){
    Tsr *t=tsr_check(L,1); if(t->rank==TSR_DIMS) return luaL_error(L,"tensors have at most %d dimensions",TSR_DIMS);
    int d=tsr_dim(L,2,t->rank+1,-1,t->ort,2,"unsqueeze dim out of range","unsqueeze dimension out of range",NULL); int64_t n[TSR_DIMS], s[TSR_DIMS];
    for(int i=0,k=0;i<=t->rank;i++){ if(i==d){ n[i]=1; s[i]=k<t->rank?t->n[k]*t->st[k]:1; } else { n[i]=t->n[k]; s[i]=t->st[k++]; } }
    tsr_view(L,t,t->rank+1,n,s,t->off); return 1;
}
static int tl_slice(lua_State *L){                                          /* start and stop from 1, stop included; both have to be given */
    Tsr *t=tsr_check(L,1); lua_Integer dim=tsr_whole_arg(L,2,2), a=tsr_whole_arg(L,3,3), b=tsr_whole_arg(L,4,4), step=lua_isnoneornil(L,5)?1:tsr_whole_arg(L,5,5); (void)dim;
    int d=tsr_dim(L,2,t->rank,-1,t->ort,2,"slice dim out of range","slice dimension out of range",NULL); lua_Integer len=t->n[d];
    if(step==0) return tsr_no(L,t->ort,5,"slice step must not be zero",NULL);
    if(step<0) return tsr_no(L,t->ort,5,"slice currently only supports positive step",NULL);
    if(a<0) a+=len+1;
    if(b<0) b+=len+1;
    if(a<1 || a>len) return tsr_no(L,t->ort,3,"slice start out of range","slice range out of bounds");
    if(b<a || b>len) return tsr_no(L,t->ort,4,"slice range out of bounds",NULL);
    int64_t n[TSR_DIMS], s[TSR_DIMS]; memcpy(n,t->n,sizeof n); memcpy(s,t->st,sizeof s); n[d]=(b-a)/step+1; s[d]*=n[d]>1?step:1;
    Tsr *v=tsr_view(L,t,t->rank,n,s,t->off+(a-1)*t->st[d]), *o=tsr_push(L,t->type,t->rank,n,t->ort); if(tsr_count(o)) tsr_pack(v,tsr_data(o)); return 1;
}
static int tl_select(lua_State *L){
    Tsr *t=tsr_check(L,1); lua_Integer dim=tsr_whole_arg(L,2,2), at=tsr_whole_arg(L,3,3); (void)dim;
    int d=tsr_dim(L,2,t->rank,-1,t->ort,2,"select dim out of range","slice dimension out of range",NULL); if(!t->ort && at==0) return tsr_raise(L,3,"select index must be >= 1");
    int64_t p=tsr_pos(L,at,t->n[d],t->ort,3,"select index out of range"), n[TSR_DIMS], s[TSR_DIMS]; int r=0;
    for(int i=0;i<t->rank;i++) if(i!=d){ n[r]=t->n[i]; s[r++]=t->st[i]; }
    if(!r && !t->ort){ n[0]=1; s[0]=1; r=1; }
    Tsr *v=tsr_view(L,t,r,n,s,t->off+p*t->st[d]), *o=tsr_push(L,t->type,r,n,t->ort); tsr_pack(v,tsr_data(o)); return 1;
}
static int tl_index(lua_State *L){ int none=lua_toboolean(L,4); lua_settop(L,3);                /* (tensor, axis, table or tensor of indices[, none is fine]): the layers in that order */
    Tsr *t=tsr_check(L,1), *ix=tsr_test(L,3); int ort=t->ort, d=tsr_dim(L,2,t->rank,-1,ort,2,"gather dimension out of range",NULL,NULL); int64_t m; const int64_t *iv=NULL;
    if(ix){
        ix=tsr_check(L,3); m=tsr_count(ix); if(ort && ix->rank!=1) return tsr_say(L,"gather indices tensor must have shape [N]");
        if(tsr_float(ix->type)){ const double *f=tsr_read(L,ix); for(int64_t k=0;k<m;k++) if(!(fabs(f[k])<9007199254740992.0) || f[k]!=trunc(f[k])) return tsr_no(L,ort,3,"gather indices entries must be finite integers",NULL); }
        iv=tsr_readi(L,ix); if(ix->type==TS_U64) for(int64_t k=0;k<m;k++) if(iv[k]<0) return tsr_no(L,ort,3,"gather index out of range",NULL);
    } else { if(!lua_istable(L,3)) return tsr_no(L,ort,3,"gather indices must be a table or MLMultiArray","gather indices must be a table or onnxruntime.tensor"); m=luaL_len(L,3); }
    if(!m && !ort && !none) return tsr_raise(L,3,"gather indices must not be empty");
    int64_t n[TSR_DIMS], outer=1, inner=1; memcpy(n,t->n,sizeof n); n[d]=m; for(int i=0;i<d;i++) outer*=n[i];
    for(int i=d+1;i<t->rank;i++) inner*=n[i];
    Tsr *o=tsr_push(L,t->type,t->rank,n,t->ort), *src=t; int z=TSR_SIZE[t->type];
    if(!tsr_contig(t)){ src=tsr_push(L,t->type,t->rank,t->n,t->ort); tsr_pack(t,tsr_data(src)); }
    for(int64_t k=0;k<m;k++){
        TSR_TICK(L,k,1023); lua_Integer v; if(iv) v=(lua_Integer)iv[k]; else { lua_geti(L,3,k+1); int ok, num=lua_type(L,-1)==LUA_TNUMBER; v=lua_tointegerx(L,-1,&ok); lua_pop(L,1); if(!ok || !num) return tsr_no(L,ort,3,num?"gather indices entries must be finite integers":"gather indices must contain only numbers","gather indices entries must be finite integers"); }
        int64_t p=tsr_pos(L,v,t->n[d],ort,3,"gather index out of range"); for(int64_t a=0;a<outer;a++) memcpy(tsr_data(o)+(a*m+k)*inner*z,tsr_data(src)+(a*t->n[d]+p)*inner*z,(size_t)(inner*z));
    }
    lua_pushvalue(L,src==t?-1:-2); return 1;
}
static int tl_concat(lua_State *L){                                         /* (list, axis, stack?, onnxruntime?) */
    int stack=lua_toboolean(L,3), want=lua_toboolean(L,4);
    if(!lua_istable(L,1)) return want || stack ? tsr_raise(L,1,"table expected, got %s",luaL_typename(L,1)) : tsr_raise(L,1,"arrays must be a table");
    lua_Integer m=luaL_len(L,1); if(want && m<1) return tsr_say(L,stack?"stack expects at least one tensor":"concat expects at least one tensor");
    if(lua_isnoneornil(L,2)) return tsr_raise(L,2,"number expected, got no value");
    lua_Integer axis=tsr_whole_arg(L,2,2); (void)axis; if(m<1 || m>65536) return tsr_raise(L,1,stack?"stack requires at least one array":"arrays must not be empty");
    lua_settop(L,3); int64_t n[TSR_DIMS], total=0, outer=1, inner=1; int type=0, rank=0, d=0, ort=0; lua_createtable(L,(int)m,0);
    for(lua_Integer i=1;i<=m;i++){ lua_geti(L,1,i); lua_rawseti(L,-2,i); }   /* the caller's list is read once (a metamethod could give something else the next time) */
    lua_replace(L,1);
    for(lua_Integer i=1;i<=m;i++){
        lua_rawgeti(L,1,i); Tsr *t=tsr_test(L,-1); if(!t || !t->b) return tsr_no(L,want,1,stack?"stack values must be MLMultiArray":"arrays must contain only coreml_multi_array_object",stack?"stack expects a tensor array":"concat expects a tensor array");
        if(i==1){ type=t->type; rank=t->rank; ort=t->ort; memcpy(n,t->n,sizeof n); if(stack && rank==TSR_DIMS) return luaL_error(L,"tensors have at most %d dimensions",TSR_DIMS); d=tsr_dim(L,2,rank+stack,-1,want,2,stack?"stack axis out of range":"axis out of range",stack?"stack axis is out of range":NULL,NULL); }
        else if(t->rank!=rank) return tsr_no(L,want,1,stack?"all arrays must have the same rank":"concat arrays must have the same rank",stack?"stack expects tensors with the same shape and element type":"concat expects tensors with the same rank and element type");
        else if(t->type!=type) return tsr_no(L,want,1,stack?"all arrays must have the same data type":"concat arrays must have the same data type",stack?"stack expects tensors with the same shape and element type":"concat expects tensors with the same rank and element type");
        for(int k=0;k<rank;k++) if((stack || k!=d) && t->n[k]!=n[k]) return tsr_no(L,want,1,stack?"all arrays must have the same shape":"concat shape mismatch",stack?"stack expects tensors with the same shape and element type":"concat expects tensors to match on non-concatenated dimensions");
        total+=stack?1:t->n[d]; lua_pop(L,1);
    }
    if(stack){ for(int k=rank;k>d;k--) n[k]=n[k-1]; rank++; }
    n[d]=total; for(int k=0;k<d;k++) outer*=n[k];
    for(int k=d+1;k<rank;k++) inner*=n[k];
    Tsr *o=tsr_push(L,type,rank,n,ort); int z=TSR_SIZE[type]; int64_t at=0; int base=lua_gettop(L);
    for(lua_Integer i=1;i<=m;i++){
        TSR_TICK(L,i,63); lua_pushcfunction(L,tl_cast); lua_rawgeti(L,1,i); lua_pushstring(L,TSR_NAME[type]); lua_call(L,2,1); Tsr *t=tsr_check(L,lua_gettop(L));
        int64_t w=stack?1:t->n[d]; if(w>0 && inner>0) for(int64_t a=0;a<outer;a++){ TSR_TICK(L,a,65535); memcpy(tsr_data(o)+(a*total+at)*inner*z,tsr_data(t)+a*w*inner*z,(size_t)(w*inner*z)); }
        at+=w; tsr_drop(t); lua_settop(L,base);
    }
    return 1;
}

/* ---------- số học ---------- */
/* Đối số số học: tensor hoặc số/boolean. Đẩy bộ đệm double lên stack. */
typedef struct { const double *v; const Tsr *t; int scalar, truth; int64_t st[TSR_DIMS]; } TsrArg;
static TsrArg tsr_arg(lua_State *L, int idx, int ort, int i, const char *text, const char *said){                       /* tensor, number, text of a number, boolean */
    TsrArg a; memset(&a,0,sizeof a);
    if(tsr_test(L,idx)){ a.t=tsr_check(L,idx); a.v=tsr_read(L,a.t); return a; }
    if(lua_type(L,idx)==LUA_TBOOLEAN){ a.truth=1; lua_pushinteger(L,lua_toboolean(L,idx)); lua_replace(L,idx); }
    if(!lua_isnumber(L,idx)){ if(ort && said) tsr_say(L,said); else if(ort) tsr_raise(L,i,"number expected, got %s",luaL_typename(L,idx)); else tsr_raise(L,i,"%s",text); }
    double *v=tsr_tmp(L,1); v[0]=lua_tonumber(L,idx); a.v=v; a.scalar=1; return a;
}
static void tsr_list(luaL_Buffer *b, const Tsr *t){ luaL_addstring(b,"(\n"); for(int i=0;i<t->rank;i++){ char d[40]; snprintf(d,sizeof d,"    %lld%s\n",(long long)t->n[i],i+1<t->rank?",":""); luaL_addstring(b,d); } luaL_addstring(b,")"); }
static int tsr_apart(lua_State *L, const TsrArg *a, int k, int ort){          /* two shapes that do not go together */
    if(ort) return tsr_say(L,"tensor shapes are not broadcast compatible");
    const Tsr *p=NULL, *q=NULL; for(int i=0;i<k;i++) if(a[i].t){ if(!p) p=a[i].t; else q=a[i].t; }
    luaL_Buffer b; luaL_buffinit(L,&b); luaL_addstring(&b,"\1""2:cannot broadcast shapes "); if(p) tsr_list(&b,p); luaL_addstring(&b," and "); if(q) tsr_list(&b,q); luaL_pushresult(&b); return lua_error(L);
}
static int tsr_spread(lua_State *L, TsrArg *a, int k, int64_t *n, int ort){          /* quy tắc broadcast; điền bước nhảy cho từng đối số */
    int r=0; for(int i=0;i<k;i++) if(a[i].t && a[i].t->rank>r) r=a[i].t->rank;
    if(!r) r=1;
    for(int d=0;d<r;d++) n[d]=1;
    for(int i=0;i<k;i++) if(a[i].t) for(int d=0;d<a[i].t->rank;d++){ int o=r-a[i].t->rank+d; int64_t s=a[i].t->n[d]; if(s==1 || s==n[o]) continue; if(n[o]!=1) tsr_apart(L,a,k,ort); n[o]=s; }
    for(int i=0;i<k;i++){ int64_t s=1; for(int d=r-1;d>=0;d--){ int e=a[i].t?d-(r-a[i].t->rank):-1; int64_t w=e>=0?a[i].t->n[e]:1; a[i].st[d]=w==1?0:s; s*=w; } }
    return r;
}
/* Type of a result, measured on the original. coreml: float32. onnxruntime: two of one type keep it (a quotient of whole numbers is float32), otherwise double when one is double, else float32; a number counts as double, a boolean as the type of the other. */
static int tsr_real(int type, int ort){ return ort && type==TS_F64 ? TS_F64 : TS_F32; }
static int tsr_result(const TsrArg *a, const TsrArg *b, int divide, int ort){
    if(!ort) return TS_F32;
    int x=a->t?a->t->type:a->truth?-1:TS_F64, y=b->t?b->t->type:b->truth?-1:TS_F64; if(x<0) x=y;
    if(y<0) y=x;
    if(x<0) return TS_F32;
    if(x!=y) return x==TS_F64 || y==TS_F64 ? TS_F64 : TS_F32;
    return x==TS_BOOL || (divide && x!=TS_F64) ? TS_F32 : x;
}
static const int64_t *tsr_whole(lua_State *L, const TsrArg *a, int idx, int64_t *one){ if(a->t) return tsr_readi(L,a->t); *one=lua_tointeger(L,idx); return one; }                         /* giá trị nguyên của một đối số */
static int tl_binary(lua_State *L){ lua_settop(L,3);                                         /* (phép, a, b) */
    static const char *const OPS[]={"add","sub","mul","div",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); TsrArg a[2]; const char *text="expected number or coreml_multi_array_object"; const Tsr *own=tsr_test(L,2); if(!own) own=tsr_test(L,3); int ort=own?own->ort:0; a[0]=tsr_arg(L,2,ort,1,text,NULL); a[1]=tsr_arg(L,3,ort,2,text,NULL);
    int64_t n[TSR_DIMS], p[2]={0,0}, i[TSR_DIMS]={0}; int r=tsr_spread(L,a,2,n,ort); Tsr *o=tsr_push(L,tsr_result(a,a+1,op==3,ort),r,n,ort);
    const int64_t *e[2]={NULL,NULL}; int64_t whole[2]={0,0}; int at=lua_gettop(L); if(tsr_long(o->type)) for(int k=0;k<2;k++) e[k]=tsr_whole(L,a+k,2+k,whole+k);
    int64_t c=tsr_count(o), w=n[r-1], s0=a[0].st[r-1], s1=a[1].st[r-1]; unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    for(int64_t left=c?c/w:0;left>0;left--){
        TSR_TICK(L,left,1023); const double *x=a[0].v+p[0], *y=a[1].v+p[1];
        if(e[0]) for(int64_t k=0;k<w;k++,d+=z){ uint64_t u=(uint64_t)e[0][p[0]+k*s0], v=(uint64_t)e[1][p[1]+k*s1], q=op==0?u+v:op==1?u-v:u*v; memcpy(d,&q,8); }                  /* tràn thì quấn vòng như int64 của ONNX */
        else
        for(int64_t k=0;k<w;k++,d+=z){ double u=x[k*s0], v=y[k*s1]; tsr_save(d,o->type,op==0?u+v:op==1?u-v:op==2?u*v:u/v); }
        for(int q=r-2;q>=0;q--){ p[0]+=a[0].st[q]; p[1]+=a[1].st[q]; if(++i[q]<n[q]) break; p[0]-=a[0].st[q]*n[q]; p[1]-=a[1].st[q]*n[q]; i[q]=0; }
    }
    lua_settop(L,at); return 1;
}
static int tl_where(lua_State *L){ lua_settop(L,4);                           /* (condition, x, y, onnxruntime?): always real numbers; numbers alone give onnxruntime a number */
    static const char *const TEXT[]={"condition must be a number or MLMultiArray","x must be a number or MLMultiArray","y must be a number or MLMultiArray"}, *const SAID[]={"condition must be a number or onnxruntime.tensor","x must be a number or onnxruntime.tensor","y must be a number or onnxruntime.tensor"};
    int ort=lua_toboolean(L,4); TsrArg a[3]; for(int k=0;k<3;k++) a[k]=tsr_arg(L,k+1,ort,k+1,TEXT[k],SAID[k]);
    if(ort && !a[0].t && !a[1].t && !a[2].t){ lua_pushnumber(L,*a[a[0].v[0]!=0?1:2].v); return 1; }
    int64_t n[TSR_DIMS], p[3]={0,0,0}, i[TSR_DIMS]={0}; int r=tsr_spread(L,a,3,n,ort), ty=ort && ((a[1].t && a[1].t->type==TS_F64) || (a[2].t && a[2].t->type==TS_F64)) ? TS_F64 : TS_F32;
    Tsr *o=tsr_push(L,ty,r,n,ort); int64_t c=tsr_count(o), w=n[r-1]; unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type], at=lua_gettop(L);
    for(int64_t left=c?c/w:0;left>0;left--){
        TSR_TICK(L,left,1023);
        for(int64_t k=0;k<w;k++,d+=z){ int s=a[0].v[p[0]+k*a[0].st[r-1]]!=0?1:2; tsr_save(d,o->type,a[s].v[p[s]+k*a[s].st[r-1]]); }
        for(int q=r-2;q>=0;q--){ for(int k=0;k<3;k++) p[k]+=a[k].st[q]; if(++i[q]<n[q]) break; for(int k=0;k<3;k++) p[k]-=a[k].st[q]*n[q]; i[q]=0; }
    }
    lua_settop(L,at); return 1;
}
static int tl_unary(lua_State *L){ lua_settop(L,4);                                          /* (phép, tensor[, lo, hi]) */
    static const char *const OPS[]={"clamp","sigmoid","exp",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_arg_at(L,2,1);
    if(op==0 && lua_isnil(L,3) && lua_isnil(L,4)) return tsr_raise(L,2,"number expected, got nil");
    double lo=op || lua_isnil(L,3)?-HUGE_VAL:tsr_num_arg(L,3,2), hi=op || lua_isnil(L,4)?HUGE_VAL:tsr_num_arg(L,4,3); if(op==0 && (isnan(lo) || isnan(hi) || (!lua_isnoneornil(L,3) && !lua_isnoneornil(L,4) && !lua_compare(L,3,4,LUA_OPLE)))) return tsr_raise(L,3,"clamp min must be <= max");
    Tsr *o=tsr_push(L,op==0?t->type:tsr_real(t->type,t->ort),t->rank,t->n,t->ort); unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    if(op==0 && tsr_long(t->type)){                                          /* compared in full 64 bits; the bounds are rounded like any amount */
        int u=t->type==TS_U64, has[2]; lua_Integer e[2]={0,0};
        for(int k=0;k<2;k++){ has[k]=!lua_isnoneornil(L,3+k); if(!has[k]) continue; if(lua_isinteger(L,3+k)){ e[k]=lua_tointeger(L,3+k); if(u && e[k]<0) e[k]=0; } else { unsigned char b[8]; tsr_save(b,t->type,k?hi:lo); memcpy(&e[k],b,8); } }
        for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ TSR_TICK(L,it.left,1023); for(int64_t k=0;k<it.n;k++,d+=z){
            int64_t v=tsr_loadi(it.p+k*it.step,t->type); if(has[0] && tsr_key(v,t->type)<tsr_key(e[0],t->type)) v=e[0];
            if(has[1] && tsr_key(v,t->type)>tsr_key(e[1],t->type)) v=e[1];
            memcpy(d,&v,8); } }
        return 1;
    }
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ TSR_TICK(L,it.left,1023); for(int64_t k=0;k<it.n;k++,d+=z){ double v=tsr_load(it.p+k*it.step,t->type); if(op==0 && v>=lo && v<=hi){ memcpy(d,it.p+k*it.step,(size_t)z); continue; }
        tsr_save(d,o->type,op==0?(v<lo?lo:v>hi?hi:v):op==1?1/(1+exp(-v)):exp(v)); } }
    return 1;
}
static int tl_matmul(lua_State *L){                                         /* hạng 1 hoặc 2 mỗi bên */
    Tsr *a=tsr_check(L,1), *b=tsr_check(L,2); if(a->rank<1 || b->rank<1 || a->rank>2 || b->rank>2) return tsr_raise(L,2,"matmul currently supports rank-1 or rank-2 tensors");
    int64_t m=a->rank==2?a->n[0]:1, k=a->n[a->rank-1], q=b->rank==2?b->n[1]:1, n[2]; int r=0; if(b->n[0]!=k) return tsr_raise(L,2,"matmul inner dimension mismatch");
    if(a->rank==2) n[r++]=m;
    if(b->rank==2) n[r++]=q;
    if(!r) n[r++]=1;
    const double *x=tsr_read(L,a), *y=tsr_read(L,b); Tsr *o=tsr_push(L,tsr_real(a->type==TS_F64?a->type:b->type,a->ort),r,n,a->ort); double *row=tsr_tmp(L,q); unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    for(int64_t i=0;i<m;i++){
        memset(row,0,sizeof(double)*(size_t)(q>0?q:1));
        for(int64_t j=0;j<k;j++){ if(!(j&63) && stop_now()) return stop_error(L); double v=x[i*k+j]; const double *s=y+j*q; for(int64_t c=0;c<q;c++) row[c]+=v*s[c]; }
        for(int64_t c=0;c<q;c++,d+=z) tsr_save(d,o->type,row[c]);
    }
    lua_pop(L,1); return 1;
}
static int tl_dot(lua_State *L){
    Tsr *a=tsr_check(L,1), *b=tsr_check(L,2); int64_t n=tsr_count(a); if(n!=tsr_count(b)) return tsr_no(L,a->ort,2,"multi array count mismatch","dot expects tensors with the same element count");
    const double *x=tsr_read(L,a), *y=tsr_read(L,b); double s=0; for(int64_t i=0;i<n;i++) s+=x[i]*y[i]; lua_pushnumber(L,s); return 1;
}
typedef struct { int64_t outer, len, inner; } TsrLane;                      /* tách shape quanh một trục */
static TsrLane tsr_lane(const Tsr *t, int d){ TsrLane l={1,t->n[d],1}; for(int i=0;i<d;i++) l.outer*=t->n[i]; for(int i=d+1;i<t->rank;i++) l.inner*=t->n[i]; return l; }
static int tl_reduce(lua_State *L){ lua_settop(L,3);                        /* (operation, tensor[, axis]): without an axis a number, always a real one; with it the tensor without that axis. argmax counts from 1 */
    static const char *const OPS[]={"sum","mean","max","min","argmax",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_arg_at(L,2,1); int all=lua_isnoneornil(L,3), d=all?0:tsr_dim(L,3,t->rank,-1,t->ort,2,"axis out of range",op==4?"argmax axis out of range":NULL,"axis must be an integer"), big=tsr_long(t->type); if(t->ort && t->rank==1) all=1;                    /* onnxruntime: nothing left is a number */
    const double *v=tsr_read(L,t); const int64_t *w=big?tsr_readi(L,t):NULL; TsrLane l=all?(TsrLane){1,tsr_count(t),1}:tsr_lane(t,d); if(l.len==0 && op>=2) return tsr_say(L,"tensor is empty");
    Tsr *o=NULL; int64_t n[TSR_DIMS]; int r=0;
    if(!all){ for(int i=0;i<t->rank;i++) if(i!=d) n[r++]=t->n[i]; if(!r) n[r++]=1; o=tsr_push(L,op==4?(t->ort?TS_I64:TS_I32):op<2 || !t->ort?tsr_real(t->type,t->ort):t->type,r,n,t->ort); }
    if(l.len==0){                                                            /* tổng của dãy rỗng = 0 (tensor mới đã toàn 0), trung bình = nan */
        if(all){ lua_pushnumber(L,op==0?0:NAN); return 1; }
        if(op==1) for(int64_t i=0,c=tsr_count(o);i<c;i++) tsr_save(tsr_data(o)+i*TSR_SIZE[o->type],o->type,NAN);
        return 1;
    }
    for(int64_t a=0;a<l.outer;a++) for(int64_t b=0;b<l.inner;b++){
        TSR_TICK(L,b,4095); int64_t base=a*l.len*l.inner+b, at=0; const double *p=v+base; const int64_t *q=big?w+base:NULL; double s=op<2?0:p[0]; uint64_t sum=0;
        for(int64_t k=0;k<l.len;k++){
            double x=p[k*l.inner]; if(op<2){ s+=x; if(big) sum+=(uint64_t)q[k*l.inner]; continue; }
            int more=x!=s?x>s:big?tsr_key(q[k*l.inner],t->type)>tsr_key(q[at*l.inner],t->type):0, less=x!=s?x<s:big?tsr_key(q[k*l.inner],t->type)<tsr_key(q[at*l.inner],t->type):0;
            if(op==3?less:more){ s=x; at=k; }
        }
        if(op==1) s/=(double)l.len;
        int64_t exact=op==0?(int64_t)sum:big && op<4?q[at*l.inner]:at+1;      /* giá trị nguyên đúng 64 bit */
        if(all){ if(op==4) lua_pushinteger(L,exact); else if(op>1 && t->ort && t->type==TS_BOOL) lua_pushboolean(L,s!=0); else lua_pushnumber(L,s); return 1; }
        unsigned char *out=tsr_data(o)+(a*l.inner+b)*TSR_SIZE[o->type]; if(op==4) tsr_save(out,o->type,(double)(at+1)); else if(big && op!=1 && o->type==t->type) memcpy(out,&exact,8); else tsr_save(out,o->type,s);
    }
    return 1;
}
static int tl_soft(lua_State *L){ lua_settop(L,4);                                           /* softmax hoặc chuẩn hoá L2 theo trục (mặc định trục cuối) */
    static const char *const OPS[]={"softmax","normalize",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_arg_at(L,2,1); if(!t->rank) return tsr_say(L,"axis out of range");
    int d=tsr_dim(L,3,t->rank,t->rank-1,t->ort,2,TSR_AXIS); double *v=tsr_read(L,t); TsrLane l=tsr_lane(t,d); if(!tsr_count(t)){ tsr_push(L,tsr_real(t->type,t->ort),t->rank,t->n,t->ort); return 1; }
    int wide=lua_toboolean(L,4), single=!wide && tsr_real(t->type,t->ort)==TS_F32;
    for(int64_t a=0;a<l.outer;a++) for(int64_t b=0;b<l.inner;b++){
        TSR_TICK(L,b,1023); double *p=v+a*l.len*l.inner+b, s=0, m=-HUGE_VAL;
        if(op==0) for(int64_t k=0;k<l.len;k++) if(p[k*l.inner]>m) m=p[k*l.inner];
        if(op==0 && single){ float q=0; for(int64_t k=0;k<l.len;k++){ float e=expf((float)(p[k*l.inner]-m)); p[k*l.inner]=e; q+=e; } if(q>0) for(int64_t k=0;k<l.len;k++) p[k*l.inner]=(float)p[k*l.inner]/q; continue; }      /* in single precision, to the last digit as in the original */
        if(op==0) for(int64_t k=0;k<l.len;k++) s+=p[k*l.inner]=exp(p[k*l.inner]-m);
        else { for(int64_t k=0;k<l.len;k++) s+=p[k*l.inner]*p[k*l.inner]; s=sqrt(s); }
        if(s>0) for(int64_t k=0;k<l.len;k++) p[k*l.inner]/=s;
    }
    tsr_write(tsr_push(L,wide?TS_F64:tsr_real(t->type,t->ort),t->rank,t->n,t->ort),v); return 1;
}
typedef struct { double v; int64_t i; uint64_t k; } TsrRank;              /* k: khoá đủ 64 bit khi hai double bằng nhau */
static int tsr_up(const void *a, const void *b){ const TsrRank *x=(const TsrRank*)a, *y=(const TsrRank*)b; int nx=isnan(x->v), ny=isnan(y->v); if(nx||ny) return nx!=ny?nx-ny:(x->i>y->i)-(x->i<y->i); return x->v!=y->v?(x->v<y->v?-1:1):x->k!=y->k?(x->k<y->k?-1:1):(x->i>y->i)-(x->i<y->i); }
static int tsr_down(const void *a, const void *b){ const TsrRank *x=(const TsrRank*)a, *y=(const TsrRank*)b; int nx=isnan(x->v), ny=isnan(y->v); if(nx||ny) return nx!=ny?nx-ny:(x->i>y->i)-(x->i<y->i); return x->v!=y->v?(x->v>y->v?-1:1):x->k!=y->k?(x->k>y->k?-1:1):(x->i>y->i)-(x->i<y->i); }
static int tl_sort(lua_State *L){ lua_settop(L,5);                                           /* (tensor, axis, falling?, k, topk?) -> values, places from 1; equal values keep their order. The first k; topk: k as given by the script */
    Tsr *t=tsr_check(L,1); int top=lua_toboolean(L,5); if(!t->rank) return tsr_say(L,"axis out of range");
    lua_Integer k=-1; if(top){ k=tsr_whole_arg(L,4,2); if(!t->ort && k<1) return tsr_raise(L,2,"k must be > 0"); }
    int d=tsr_dim(L,2,t->rank,t->rank-1,t->ort,top?3:2,"axis out of range",top?"topk axis out of range":NULL,"axis must be an integer"), down=lua_toboolean(L,3); const double *v=tsr_read(L,t); TsrLane l=tsr_lane(t,d);
    if(top && (k<1 || k>l.len)) return tsr_no(L,t->ort,2,"k exceeds axis size","topk k is out of range");
    if(!top) k=luaL_optinteger(L,4,l.len);
    if(k<0) return luaL_error(L,"k must be >= 0");
    if(k>l.len) k=l.len;
    int64_t n[TSR_DIMS]; memcpy(n,t->n,sizeof n); n[d]=k; Tsr *o=tsr_push(L,t->ort?t->type:TS_F32,t->rank,n,t->ort), *ix=tsr_push(L,t->ort?TS_I64:TS_I32,t->rank,n,t->ort);
    if(!tsr_count(o)) return 2;
    int z=TSR_SIZE[t->type], y=TSR_SIZE[ix->type], w=TSR_SIZE[o->type], big=tsr_long(t->type); unsigned char *raw=(unsigned char*)lua_newuserdatauv(L,(size_t)tsr_count(t)*(size_t)z,0); tsr_pack(t,raw);
    TsrRank *q=(TsrRank*)lua_newuserdatauv(L,sizeof *q*(size_t)l.len,0);
    for(int64_t a=0;a<l.outer;a++) for(int64_t b=0;b<l.inner;b++){
        TSR_TICK(L,b,255); int64_t base=a*l.len*l.inner+b; for(int64_t i=0;i<l.len;i++){ q[i].v=v[base+i*l.inner]; q[i].i=i; q[i].k=big?tsr_key(tsr_loadi(raw+(base+i*l.inner)*z,t->type),t->type):0; }
        qsort(q,(size_t)l.len,sizeof *q,down?tsr_down:tsr_up);
        for(int64_t i=0;i<k;i++){ int64_t at=(a*k+i)*l.inner+b; tsr_move(tsr_data(o)+at*w,o->type,raw+(base+q[i].i*l.inner)*z,t->type); tsr_save(tsr_data(ix)+at*y,ix->type,(double)(q[i].i+1)); }
    }
    lua_pop(L,2); return 2;
}

/* ---------- khung và NMS ---------- */
static double tsr_iou(const double *a, const double *b){
    double x=fmin(a[2],b[2])-fmax(a[0],b[0]), y=fmin(a[3],b[3])-fmax(a[1],b[1]), i=x>0 && y>0?x*y:0, u=(a[2]-a[0])*(a[3]-a[1])+(b[2]-b[0])*(b[3]-b[1])-i; return u>0?i/u:0;
}
static int tl_nms(lua_State *L){ lua_settop(L,6);                                            /* (boxes [N,4] x1y1x2y2 hoặc [N,5] cx,cy,w,h,góc; scores [N]; lớp|nil; iou; điểm tối thiểu|nil; top_k) -> chỉ số, điểm giảm dần */
    Tsr *b=tsr_check(L,1), *s=tsr_check(L,2); if(b->rank!=2 || (b->n[1]!=4 && b->n[1]!=5)) return tsr_say(L,"boxes must have shape [N, 4]");
    int64_t n=b->n[0], w=b->n[1], m=0; if(tsr_count(s)!=n) return tsr_say(L,w==5?"boxes and scores length mismatch":"scores must have shape [N] or [N, C]");
    const double *bv=tsr_read(L,b), *sv=tsr_read(L,s), *cv=NULL; if(!lua_isnoneornil(L,3)){ Tsr *c=tsr_check(L,3); if(tsr_count(c)!=n) return tsr_say(L,"class_ids length mismatch"); cv=tsr_read(L,c); }
    double iou=luaL_optnumber(L,4,0.45), low=luaL_optnumber(L,5,-HUGE_VAL); lua_Integer top=luaL_optinteger(L,6,0);
    TsrRank *q=(TsrRank*)lua_newuserdatauv(L,sizeof *q*(size_t)(n>0?n:1),0); for(int64_t i=0;i<n;i++) if(sv[i]>=low){ q[m].v=sv[i]; q[m].k=0; q[m++].i=i; }
    qsort(q,(size_t)m,sizeof *q,tsr_down); int64_t *keep=(int64_t*)lua_newuserdatauv(L,sizeof *keep*(size_t)(m>0?m:1),0), k=0;
    for(int64_t i=0;i<m && (top<=0 || k<top);i++){
        TSR_TICK(L,i,63); int64_t a=q[i].i; int ok=1;
        for(int64_t j=0;j<k && ok;j++){ int64_t c=keep[j]; if(cv && cv[a]!=cv[c]) continue; if((w==5?shp_rect_iou(bv+5*a,bv+5*c):tsr_iou(bv+4*a,bv+4*c))>iou) ok=0; }
        if(ok) keep[k++]=a;
    }
    Tsr *o=tsr_push(L,b->ort?TS_I64:TS_I32,1,&k,b->ort); for(int64_t i=0;i<k;i++) tsr_save(tsr_data(o)+i*TSR_SIZE[o->type],o->type,(double)(keep[i]+1));
    return 1;
}
static int tl_rect_iou(lua_State *L){ double r[2][5]; for(int k=0;k<2;k++) for(int i=0;i<5;i++) r[k][i]=luaL_checknumber(L,1+5*k+i); lua_pushnumber(L,shp_rect_iou(r[0],r[1])); return 1; }
static int tl_corners(lua_State *L){ double r[5], p[8]; for(int i=0;i<5;i++) r[i]=luaL_checknumber(L,1+i); shp_corners(r,p); for(int i=0;i<8;i++) lua_pushnumber(L,p[i]); return 8; }
static int tl_affine(lua_State *L){                                         /* (tensor, chiều cuối: [hệ số nhân, cộng, thấp nhất, cao nhất] của từng cột): dùng cho scale/clip khung và điểm */
    Tsr *t=tsr_check(L,1); luaL_checktype(L,2,LUA_TTABLE); if(!t->rank) return luaL_error(L,"tensor không có chiều");
    int64_t w=t->n[t->rank-1]; double *k=tsr_tmp(L,w*4); for(int64_t i=0;i<w*4;i++){ lua_geti(L,2,i+1); k[i]=luaL_checknumber(L,-1); lua_pop(L,1); }
    Tsr *o=tsr_push(L,tsr_float(t->type)?t->type:TS_F32,t->rank,t->n,t->ort); unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)) for(int64_t c=0;c<it.n;c++,d+=z){ double v=tsr_load(it.p+c*it.step,t->type)*k[4*c]+k[4*c+1]; tsr_save(d,o->type,v<k[4*c+2]?k[4*c+2]:v>k[4*c+3]?k[4*c+3]:v); }
    return 1;
}
static double tsr_opt(lua_State *L, int idx, const char *key, double def){ lua_getfield(L,idx,key); double v=lua_isnil(L,-1)?def:lua_type(L,-1)==LUA_TBOOLEAN?lua_toboolean(L,-1):luaL_checknumber(L,-1); lua_pop(L,1); return v; }
static int tl_candidates(lua_State *L){ lua_settop(L,2);
    /* (matrix [N, K], {c1..c4: columns of the box, objectness, angle: a column or -1, first, last: the classes are [first, last), mode: 0 class, 1 objectness, 2 both multiplied, threshold, only: ids wanted}),
       columns and ids from 0 -> boxes [M,4] as they stand, scores [M], ids [M], rows [M] (from 1), angles [M] or nil. Real amounts are double. */
    Tsr *t=tsr_check(L,1); luaL_checktype(L,2,LUA_TTABLE); if(t->rank!=2) return luaL_error(L,"a matrix [N, K] is needed");
    static const char *const C[4]={"c1","c2","c3","c4"}; int64_t n=t->n[0], w=t->n[1], box[4], obj=(int64_t)tsr_opt(L,2,"objectness",-1), ang=(int64_t)tsr_opt(L,2,"angle",-1), first=(int64_t)tsr_opt(L,2,"first",4), last=(int64_t)tsr_opt(L,2,"last",(double)w), m=0;
    double low=tsr_opt(L,2,"threshold",0); int mode=(int)tsr_opt(L,2,"mode",0), few=0; for(int k=0;k<4;k++){ box[k]=(int64_t)tsr_opt(L,2,C[k],k); if(box[k]<0 || box[k]>=w) return luaL_error(L,"box column out of range"); }
    if(obj>=w || ang>=w || first<0 || last>w || last<first) return luaL_error(L,"column out of range");
    lua_getfield(L,2,"only"); int only=lua_gettop(L); few=lua_istable(L,only);
    const double *v=tsr_read(L,t); double *best=tsr_tmp(L,n); int64_t *id=(int64_t*)lua_newuserdatauv(L,sizeof *id*(size_t)(n>0?n:1),0); unsigned char *in_=(unsigned char*)lua_newuserdatauv(L,(size_t)(n>0?n:1),0);
    for(int64_t i=0;i<n;i++){
        TSR_TICK(L,i,4095); const double *r=v+i*w; double s=-HUGE_VAL; id[i]=0; for(int64_t c=first;c<last;c++) if(r[c]>s){ s=r[c]; id[i]=c-first; }
        s=mode==0?s:mode==1?r[obj]:s*r[obj]; best[i]=s; in_[i]=s>=low;
        if(in_[i] && few){ lua_geti(L,only,id[i]); in_[i]=(unsigned char)lua_toboolean(L,-1); lua_pop(L,1); }
        m+=in_[i];
    }
    int64_t shape[2]={m,4}; int in=t->ort?TS_I64:TS_I32; Tsr *o[5]={0}; o[0]=tsr_push(L,TS_F64,2,shape,t->ort); for(int k=1;k<4;k++) o[k]=tsr_push(L,k==1?TS_F64:in,1,&m,t->ort);
    if(ang>=0) o[4]=tsr_push(L,TS_F64,1,&m,t->ort); else lua_pushnil(L);
    for(int64_t i=0,k=0;i<n;i++) if(in_[i]){
        for(int c=0;c<4;c++) tsr_save(tsr_data(o[0])+(4*k+c)*8,TS_F64,v[i*w+box[c]]);
        tsr_save(tsr_data(o[1])+k*8,TS_F64,best[i]); tsr_save(tsr_data(o[2])+k*TSR_SIZE[in],in,(double)id[i]); tsr_save(tsr_data(o[3])+k*TSR_SIZE[in],in,(double)(i+1));
        if(o[4]) tsr_save(tsr_data(o[4])+k*8,TS_F64,v[i*w+ang]);
        k++;
    }
    return 5;
}
static int tl_dense(lua_State *L){ lua_settop(L,4);                          /* (output [N, K], {{x, y, stride}, …}, lowest score, objectness?): x, y, log w, log h[, objectness], classes on a grid -> boxes x1y1x2y2, scores, class numbers from 1 */
    Tsr *t=tsr_check(L,1); luaL_checktype(L,2,LUA_TTABLE); double low=luaL_checknumber(L,3); int obj=lua_toboolean(L,4); int64_t n=t->n[0], w=t->n[1], g=luaL_len(L,2), first=obj?5:4, m=0; if(t->rank!=2 || w<first+(obj?0:1)) return luaL_error(L,"the output has too few columns");
    if(n>g) n=g;
    const double *v=tsr_read(L,t); double *b=tsr_tmp(L,n*6);
    for(int64_t i=0;i<n;i++){
        TSR_TICK(L,i,1023); const double *r=v+i*w; double s=w>first?-HUGE_VAL:1; int64_t id=0; for(int64_t c=first;c<w;c++) if(r[c]>s){ s=r[c]; id=c-first; }
        if(obj) s*=r[4];
        if(!(s>=low)) continue;
        double q[3]; lua_geti(L,2,i+1); for(int k=0;k<3;k++){ lua_rawgeti(L,-1,k+1); q[k]=lua_tonumber(L,-1); lua_pop(L,1); } lua_pop(L,1);
        double x=(r[0]+q[0])*q[2], y=(r[1]+q[1])*q[2], a=exp(r[2])*q[2]/2, c=exp(r[3])*q[2]/2, *d=b+6*m++; d[0]=x-a; d[1]=y-c; d[2]=x+a; d[3]=y+c; d[4]=s; d[5]=(double)(id+1);
    }
    int64_t shape[2]={m,4}; int in=t->ort?TS_I64:TS_I32; Tsr *o0=tsr_push(L,TS_F32,2,shape,t->ort), *o1=tsr_push(L,TS_F32,1,&m,t->ort), *o2=tsr_push(L,in,1,&m,t->ort);
    for(int64_t i=0;i<m;i++){ for(int c=0;c<4;c++) tsr_save(tsr_data(o0)+(4*i+c)*4,TS_F32,b[6*i+c]); tsr_save(tsr_data(o1)+i*4,TS_F32,b[6*i+4]); tsr_save(tsr_data(o2)+i*TSR_SIZE[in],in,b[6*i+5]); }
    return 3;
}

/* ---------- ảnh ---------- */
static void tsr_triple(lua_State *L, int idx, const char *key, double def, double *o){ lua_getfield(L,idx,key); for(int c=0;c<3;c++){ if(lua_istable(L,-1)){ lua_geti(L,-1,c+1); if(lua_isnil(L,-1)){ lua_pop(L,1); lua_geti(L,-1,1); } o[c]=luaL_optnumber(L,-1,def); lua_pop(L,1); } else o[c]=luaL_optnumber(L,-1,def); } lua_pop(L,1); }
static void tsr_rgba(const Img *im, int alpha, int64_t x, int64_t y, double *o){                    /* alpha: 0 bỏ qua, 1 nền trắng, 2 nền đen, 3 nhân sẵn */
    const unsigned char *p=im->rgba+4*((size_t)y*(size_t)im->w+(size_t)x); double a=p[3]/255.0;
    for(int c=0;c<3;c++){ double v=p[c]; if(alpha==1) v=v*a+255*(1-a); else if(alpha) v*=a; o[c]=v; }
}
static int tl_from_image(lua_State *L){ lua_settop(L,4);
    /* (ảnh, {cx,cy,cw,ch vùng cắt; rw,rh cỡ sau co giãn; ox,oy vị trí đặt; w,h đích; nearest, alpha, chw, bgr, gray; pad, scale, mean, std}, kiểu, ort) -> [C,H,W] hoặc [H,W,C] */
    Img *im=check_img(L,1); luaL_checktype(L,2,LUA_TTABLE); if(!im->rgba) return luaL_error(L,"ảnh đã giải phóng");
    double cx=tsr_opt(L,2,"cx",0), cy=tsr_opt(L,2,"cy",0), cw=tsr_opt(L,2,"cw",im->w), ch=tsr_opt(L,2,"ch",im->h), rw=tsr_opt(L,2,"rw",cw), rh=tsr_opt(L,2,"rh",ch), ox=tsr_opt(L,2,"ox",0), oy=tsr_opt(L,2,"oy",0), dw=tsr_opt(L,2,"w",rw), dh=tsr_opt(L,2,"h",rh);
    int near=tsr_opt(L,2,"nearest",0)!=0, alpha=(int)tsr_opt(L,2,"alpha",0), chw=tsr_opt(L,2,"chw",1)!=0, bgr=tsr_opt(L,2,"bgr",0)!=0, gray=tsr_opt(L,2,"gray",0)!=0, ort=lua_toboolean(L,4), ty=tsr_type(L,3,TS_F32,ort); double pad[3], scale=tsr_opt(L,2,"scale",1), mean[3], std[3];
    tsr_triple(L,2,"pad",0,pad); tsr_triple(L,2,"mean",0,mean); tsr_triple(L,2,"std",1,std);
    if(!(cw>=1 && ch>=1 && cx>=0 && cy>=0 && cx+cw<=im->w && cy+ch<=im->h)) return luaL_error(L,"vùng cắt ngoài ảnh");
    if(!(rw>=1 && rh>=1 && dw>=1 && dh>=1 && rw<=32768 && rh<=32768 && dw<=32768 && dh<=32768)) return luaL_error(L,"kích thước đích không hợp lệ");
    for(int c=0;c<3;c++) if(std[c]==0) return tsr_say(L,"std entries must not be zero");
    int64_t W=(int64_t)dw, H=(int64_t)dh, C=gray?1:3, n[3]={chw?C:H,chw?H:W,chw?W:C}; Tsr *o=tsr_push(L,ty,3,n,lua_toboolean(L,4)); int z=TSR_SIZE[ty];
    if(!im->rgba) return luaL_error(L,"ảnh đã giải phóng");                  /* tsr_push có thể chạy GC */
    for(int64_t y=0;y<H;y++){
        TSR_TICK(L,y,31);
        for(int64_t x=0;x<W;x++){
            double u=(double)x-ox, v=(double)y-oy, q[3];
            if(u<0 || v<0 || u>=rw || v>=rh) memcpy(q,pad,sizeof q);
            else if(near) tsr_rgba(im,alpha,(int64_t)(cx+fmin(cw-1,floor((u+.5)*cw/rw))),(int64_t)(cy+fmin(ch-1,floor((v+.5)*ch/rh))),q);
            else {                                                           /* song tuyến, tâm điểm ảnh ở 0,5 */
                double a=(u+.5)*cw/rw-.5, b=(v+.5)*ch/rh-.5, x0=floor(a), y0=floor(b), fx=a-x0, fy=b-y0, p[4][3];
                for(int k=0;k<4;k++) tsr_rgba(im,alpha,(int64_t)fmin(im->w-1,fmax(0,cx+x0+(k&1))),(int64_t)fmin(im->h-1,fmax(0,cy+y0+(k>>1))),p[k]);      /* at the edge of a region the pixels next to it count, as in the original */
                for(int c=0;c<3;c++) q[c]=(p[0][c]*(1-fx)+p[1][c]*fx)*(1-fy)+(p[2][c]*(1-fx)+p[3][c]*fx)*fy;
            }
            if(gray) q[0]=0.299*q[0]+0.587*q[1]+0.114*q[2]; else if(bgr){ double k=q[0]; q[0]=q[2]; q[2]=k; }
            for(int64_t c=0;c<C;c++){ double e=(q[c]*scale-mean[c])/std[c]; tsr_save(tsr_data(o)+(chw?(c*H+y)*W+x:(y*W+x)*C+c)*z,ty,e); }
        }
    }
    return 1;
}
static int tl_quad(lua_State *L){                                           /* (ảnh, w, h, lặp mép?, x1,y1 … x4,y4): kéo tứ giác thành ảnh w x h */
    Img *im=check_img(L,1); lua_Integer w=luaL_checkinteger(L,2), h=luaL_checkinteger(L,3); int rep=lua_toboolean(L,4); double p[8]; for(int i=0;i<8;i++) p[i]=luaL_checknumber(L,5+i);
    if(!im->rgba) return luaL_error(L,"ảnh đã giải phóng");
    if(w<1 || h<1 || w>32768 || h>32768 || (uint64_t)w*(uint64_t)h*4>IMG_MAX_BYTES) return luaL_error(L,"kích thước đích không hợp lệ");
    double d1=p[2]-p[4], d2=p[6]-p[4], e1=p[3]-p[5], e2=p[7]-p[5], s=p[0]-p[2]+p[4]-p[6], t=p[1]-p[3]+p[5]-p[7], det=d1*e2-d2*e1; if(!(fabs(det)>1e-9)) return luaL_error(L,"bốn điểm không tạo thành tứ giác");
    double g=(s*e2-d2*t)/det, k=(d1*t-s*e1)/det, a=p[2]-p[0]+g*p[2], b=p[6]-p[0]+k*p[6], c=p[3]-p[1]+g*p[3], d=p[7]-p[1]+k*p[7];        /* hình vuông đơn vị -> tứ giác */
    unsigned char *o=img_create(L,(int)w,(int)h); if(!o) return luaL_error(L,"hết ngân sách bộ nhớ ảnh");
    if(!im->rgba) return luaL_error(L,"ảnh đã giải phóng");
    for(lua_Integer y=0;y<h;y++){
        TSR_TICK(L,y,31);
        for(lua_Integer x=0;x<w;x++,o+=4){
            double u=((double)x+.5)/(double)w, v=((double)y+.5)/(double)h, q=g*u+k*v+1, X=(a*u+b*v+p[0])/q-.5, Y=(c*u+d*v+p[1])/q-.5, sum[3]={0,0,0}; o[3]=255;
            if(!isfinite(X) || !isfinite(Y) || fabs(X)>1e7 || fabs(Y)>1e7){ o[0]=o[1]=o[2]=0; continue; }
            double x0=floor(X), y0=floor(Y), fx=X-x0, fy=Y-y0;
            for(int i=0;i<4;i++){ double sx=x0+(i&1), sy=y0+(i>>1), z=((i&1)?fx:1-fx)*((i>>1)?fy:1-fy), rgb[3]; if(rep){ sx=fmin(im->w-1,fmax(0,sx)); sy=fmin(im->h-1,fmax(0,sy)); } else if(sx<0 || sy<0 || sx>=im->w || sy>=im->h) continue; tsr_rgba(im,0,(int64_t)sx,(int64_t)sy,rgb); for(int j=0;j<3;j++) sum[j]+=rgb[j]*z; }
            for(int j=0;j<3;j++) o[j]=(unsigned char)lrint(fmin(255,sum[j]));
        }
    }
    return 1;
}
static int tl_to_image(lua_State *L){                                       /* (tensor [C,H,W] hoặc [H,W,C], {chw,bgr,scale,mean,std,unit,clamp}) */
    Tsr *t=tsr_check(L,1); luaL_checktype(L,2,LUA_TTABLE); if(t->rank!=3) return luaL_error(L,"cần tensor 3 chiều");
    int chw=tsr_opt(L,2,"chw",1)!=0, bgr=tsr_opt(L,2,"bgr",0)!=0, unit=tsr_opt(L,2,"unit",0)!=0, clamp=tsr_opt(L,2,"clamp",1)!=0; double scale=tsr_opt(L,2,"scale",1), mean[3], std[3]; tsr_triple(L,2,"mean",0,mean); tsr_triple(L,2,"std",1,std);
    int64_t C=t->n[chw?0:2], H=t->n[chw?1:0], W=t->n[chw?2:1]; if(C!=1 && C!=3) return tsr_say(L,"image_from_tensor only supports 1 or 3 channels");
    if(W<1 || H<1 || W>32768 || H>32768 || (uint64_t)W*(uint64_t)H*4>IMG_MAX_BYTES) return luaL_error(L,"kích thước ảnh không hợp lệ");
    if(scale==0) return luaL_error(L,"scale không được bằng 0");
    const double *v=tsr_read(L,t); unsigned char *o=img_create(L,(int)W,(int)H); if(!o) return luaL_error(L,"hết ngân sách bộ nhớ ảnh");
    for(int64_t y=0;y<H;y++) for(int64_t x=0;x<W;x++){
        unsigned char *p=o+4*(y*W+x);
        for(int c=0;c<3;c++){ int64_t s=C==1?0:bgr?2-c:c; double e=v[chw?(s*H+y)*W+x:(y*W+x)*C+s]*std[s]+mean[s]; e=unit?e*255:e/scale; long r=isnan(e)?0:lround(fmax(-1e9,fmin(1e9,e))); p[c]=(unsigned char)(clamp?(r<0?0:r>255?255:r):r); }
        p[3]=255;
    }
    return 1;
}

/* ---------- mặt nạ: bảng {width, height, bits, pixel_count, bounds}; bits = chuỗi width*height byte 0/1 ---------- */
/* A mask: { width, height, pixel_count, bits = { [y * width + x + 1] = 1, … } (only pixels that are set), bounds = { x1, y1, x2, y2 } (the last two just outside; none when empty) }. */
static int tsr_mask(lua_State *L, const unsigned char *m, int64_t w, int64_t h){
    int64_t x0=w,y0=h,x1=0,y1=0,c=0; lua_createtable(L,0,5); lua_newtable(L);
    for(int64_t y=0;y<h;y++){ if(!(y&63) && stop_now()) return stop_error(L); for(int64_t x=0;x<w;x++) if(m[y*w+x]){ c++; if(x<x0) x0=x; if(x>=x1) x1=x+1; if(y<y0) y0=y; y1=y+1; lua_pushinteger(L,1); lua_rawseti(L,-2,(lua_Integer)(y*w+x+1)); } }
    lua_setfield(L,-2,"bits"); lua_pushinteger(L,(lua_Integer)w); lua_setfield(L,-2,"width"); lua_pushinteger(L,(lua_Integer)h); lua_setfield(L,-2,"height"); lua_pushinteger(L,(lua_Integer)c); lua_setfield(L,-2,"pixel_count");
    if(c){ int64_t v[4]={x0,y0,x1,y1}; lua_createtable(L,4,0); for(int i=0;i<4;i++){ lua_pushinteger(L,(lua_Integer)v[i]); lua_rawseti(L,-2,i+1); } lua_setfield(L,-2,"bounds"); }
    return 1;
}
static unsigned char *tsr_bits(lua_State *L, int idx, int64_t *w, int64_t *h){                         /* one byte a pixel, kept on the stack */
    luaL_checktype(L,idx,LUA_TTABLE); lua_getfield(L,idx,"width"); lua_getfield(L,idx,"height"); int a,b; *w=lua_tointegerx(L,-2,&a); *h=lua_tointegerx(L,-1,&b); if(!a || !b) tsr_raise(L,-1,"number expected, got %s",luaL_typename(L,a?-1:-2));
    lua_getfield(L,idx,"bits"); if(*w<1 || *h<1 || *w>32768 || *h>32768 || !lua_istable(L,-1)) tsr_say(L,"mask must have width, height and bits");
    int64_t n=*w * *h; unsigned char *o=(unsigned char*)lua_newuserdatauv(L,(size_t)n,0); memset(o,0,(size_t)n);
    for(lua_pushnil(L);lua_next(L,-3);lua_pop(L,1)) if(lua_isinteger(L,-2)){ lua_Integer k=lua_tointeger(L,-2); if(k>=1 && k<=n && lua_toboolean(L,-1)) o[k-1]=1; }
    lua_remove(L,-2); lua_remove(L,-2); lua_remove(L,-2); return o;
}
static int tl_masks(lua_State *L){                                          /* (tensor [H,W] or [N,H,W], threshold) -> list of masks, set above the threshold */
    Tsr *t=tsr_check(L,1); double th=luaL_checknumber(L,2); if(t->rank!=2 && t->rank!=3) return tsr_say(L,"threshold_masks expects tensor shape [H, W] or [N, H, W]");
    int64_t n=t->rank==3?t->n[0]:1, h=t->n[t->rank-2], w=t->n[t->rank-1]; const double *v=tsr_read(L,t); unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h>0?w*h:1),0); lua_newtable(L);
    for(int64_t k=0;k<n;k++){ TSR_TICK(L,k,0); for(int64_t i=0;i<w*h;i++) m[i]=v[k*w*h+i]>th; tsr_mask(L,m,w,h); lua_rawseti(L,-2,k+1); }
    return 1;
}
static void tsr_span(double lo, double hi, int64_t n, int64_t *a, int64_t *b){ *a=(int64_t)fmax(0,fmin((double)n,floor(lo))); *b=(int64_t)fmax(0,fmin((double)n,ceil(hi))); }        /* the pixels a box touches */
static int tl_mask_crop(lua_State *L){                                      /* (mask, x1, y1, x2, y2): nothing outside the box, the size stays */
    int64_t w,h,x0,x1,y0,y1; double b[4]; for(int i=0;i<4;i++) b[i]=luaL_checknumber(L,2+i);
    unsigned char *m=tsr_bits(L,1,&w,&h); tsr_span(b[0],b[2],w,&x0,&x1); tsr_span(b[1],b[3],h,&y0,&y1); for(int64_t y=0;y<h;y++) for(int64_t x=0;x<w;x++) if(x<x0 || x>=x1 || y<y0 || y>=y1) m[y*w+x]=0;
    return tsr_mask(L,m,w,h);
}
static int tl_mask_resize(lua_State *L){
    lua_Integer W=luaL_checkinteger(L,2), H=luaL_checkinteger(L,3); int64_t w,h; const unsigned char *s=tsr_bits(L,1,&w,&h); if(W>32768 || H>32768) return tsr_say(L,"mask is too large");
    unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(W*H),0); for(int64_t y=0;y<H;y++) for(int64_t x=0;x<W;x++) m[y*W+x]=s[(y*h/H)*w+x*w/W];
    return tsr_mask(L,m,W,H);
}
static int tl_mask_iou(lua_State *L){ int64_t w,h,W,H; const unsigned char *a=tsr_bits(L,1,&w,&h), *b=tsr_bits(L,2,&W,&H); if(w!=W || h!=H) return tsr_raise(L,3,"mask sizes must match when compare_size is not provided"); int64_t i=0,u=0; for(int64_t k=0;k<w*h;k++){ i+=a[k] && b[k]; u+=a[k] || b[k]; } lua_pushnumber(L,u?(double)i/(double)u:0); return 1; }
static void tsr_points(lua_State *L, const int *xy, int n){ lua_createtable(L,n,0); for(int i=0;i<n;i++){ lua_createtable(L,0,2); lua_pushnumber(L,xy[2*i]); lua_setfield(L,-2,"x"); lua_pushnumber(L,xy[2*i+1]); lua_setfield(L,-2,"y"); lua_rawseti(L,-2,i+1); } }
/* (mask, epsilon in pixels) -> outline of the largest part (neighbours left, right, above, below; the first of equals) along the edges of its pixels, clockwise from the first pixel; {} for an empty mask */
static int tl_mask_polygon(lua_State *L){ lua_settop(L,2);
    double eps=luaL_optnumber(L,2,0); int64_t w,h; const unsigned char *s=tsr_bits(L,1,&w,&h); int64_t n=w*h, most=0, part=0, start=0; int *q=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)n,0), *id=(int*)lua_newuserdatauv(L,sizeof(int)*(size_t)n,0); memset(id,0,sizeof(int)*(size_t)n); int parts=0;
    for(int64_t i=0;i<n;i++){
        TSR_TICK(L,i,0xFFFF); if(!s[i] || id[i]) continue;
        int64_t a=0,b=0; id[i]=++parts; q[b++]=(int)i;
        while(a<b){ TSR_TICK(L,a,0xFFFF); int k=q[a++], x=k%(int)w; if(x>0 && s[k-1] && !id[k-1]){ id[k-1]=parts; q[b++]=k-1; } if(x<w-1 && s[k+1] && !id[k+1]){ id[k+1]=parts; q[b++]=k+1; } if(k>=w && s[k-w] && !id[k-w]){ id[k-w]=parts; q[b++]=k-(int)w; } if(k+w<n && s[k+w] && !id[k+w]){ id[k+w]=parts; q[b++]=k+(int)w; } }
        if(b>most){ most=b; part=parts; start=i; }
    }
    if(!most){ lua_newtable(L); return 1; }
#define IN_(X,Y) ((X)>=0 && (Y)>=0 && (X)<w && (Y)<h && id[(Y)*w+(X)]==part)
    int64_t x=start%w, y=start/w, sx=x, sy=y; int d=0, m=0, cap=(int)(2*most+4); int *p=(int*)lua_newuserdatauv(L,sizeof(int)*2*(size_t)cap,0);         /* corners; d: 0 right, 1 down, 2 left, 3 up, the part on the right hand */
    static const int DX[4]={1,0,-1,0}, DY[4]={0,1,0,-1}, FX[4]={0,0,-1,-1}, FY[4]={-1,0,0,-1}, RX[4]={0,-1,-1,0}, RY[4]={0,0,-1,-1};                                    /* pixel ahead on the left hand, on the right hand */
    do {
        if(m<cap){ p[2*m]=(int)x; p[2*m+1]=(int)y; m++; }
        do { x+=DX[d]; y+=DY[d]; } while(!IN_(x+FX[d],y+FY[d]) && IN_(x+RX[d],y+RY[d]));
        d = IN_(x+RX[d],y+RY[d]) ? (d+3)&3 : (d+1)&3;                          /* a touch over a corner only does not join */
    } while((x!=sx || y!=sy || d!=0) && m<cap);
#undef IN_
    if(eps>0){ unsigned char *k=(unsigned char*)lua_newuserdatauv(L,(size_t)m,0); if(shp_simplify(p,m,eps,k)<0) return luaL_error(L,"not enough memory"); int c=0; for(int i=0;i<m;i++) if(k[i]){ p[2*c]=p[2*i]; p[2*c+1]=p[2*i+1]; c++; } m=c; }
    tsr_points(L,p,m); return 1;
}
static int tl_proto(lua_State *L){                                           /* (proto [C,h,w], coeffs [N,C], boxes [N,4] on the picture, its width and height, threshold) -> N masks as large as the proto, inside their boxes */
    Tsr *p=tsr_check(L,1), *c=tsr_check(L,2), *b=tsr_check(L,3); double W=luaL_checknumber(L,4), H=luaL_checknumber(L,5), th=luaL_checknumber(L,6);
    if(p->rank!=3) return tsr_say(L,"proto must have shape [C, H, W]");
    if(c->rank!=2 || c->n[1]!=p->n[0]) return tsr_no(L,p->ort,2,"coeffs must have shape [N, C]",NULL);
    if(b->rank!=2 || b->n[1]!=4 || b->n[0]!=c->n[0]) return tsr_no(L,p->ort,3,"boxes must have shape [N, 4]",NULL);
    int64_t C=p->n[0], h=p->n[1], w=p->n[2], n=c->n[0]; if(w<1 || h<1 || w>32768 || h>32768 || !(W>0) || !(H>0)) return tsr_say(L,"image size must be positive");
    const double *pv=tsr_read(L,p), *cv=tsr_read(L,c), *bv=tsr_read(L,b);
    unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h),0); lua_newtable(L);
    for(int64_t k=0;k<n;k++){
        TSR_TICK(L,k,0); memset(m,0,(size_t)(w*h)); int64_t x0,x1,y0,y1; tsr_span(bv[4*k]*(double)w/W,bv[4*k+2]*(double)w/W,w,&x0,&x1); tsr_span(bv[4*k+1]*(double)h/H,bv[4*k+3]*(double)h/H,h,&y0,&y1);
        for(int64_t y=y0;y<y1;y++) for(int64_t x=x0;x<x1;x++){ double q=0; for(int64_t j=0;j<C;j++) q+=cv[k*C+j]*pv[(j*h+y)*w+x]; m[y*w+x]=q>th; }                  /* the sum itself, no sigmoid, as in the original */
        tsr_mask(L,m,w,h); lua_rawseti(L,-2,k+1);
    }
    return 1;
}
static int tsr_upwards(const void *a, const void *b){ double x=*(const double*)a, y=*(const double*)b; return (x>y)-(x<y); }
/* Mean of the pixels whose centre lies in the polygon (even-odd rule). cross: room for n numbers. */
static double tsr_poly_mean(const float *f, int w, int h, const double *p, int n, double *cross){
    double lo=HUGE_VAL, hi=-HUGE_VAL, sum=0; long c=0; for(int i=0;i<n;i++){ lo=fmin(lo,p[2*i+1]); hi=fmax(hi,p[2*i+1]); }
    for(int y=(int)fmax(0,floor(lo)-1);y<h && y<=hi;y++){
        double v=y+.5; int k=0; for(int i=0,j=n-1;i<n;j=i++) if((p[2*i+1]>v)!=(p[2*j+1]>v)) cross[k++]=(p[2*j]-p[2*i])*(v-p[2*i+1])/(p[2*j+1]-p[2*i+1])+p[2*i];
        qsort(cross,(size_t)k,sizeof *cross,tsr_upwards);
        for(int i=0;i+1<k;i+=2) for(int x=(int)fmax(0,ceil(cross[i]-.5));x<w && x+.5<=cross[i+1];x++){ sum+=f[(size_t)y*(size_t)w+(size_t)x]; c++; }
    }
    return c?sum/(double)c:0;
}
static int tl_db(lua_State *L){ lua_settop(L,9);
    /* Boxes of text out of a map of probabilities [H,W], after the public DBNet recipe with the amounts measured on the original: (map, threshold, lowest score, growth, how many outlines at most, smallest side before
       and after growing, dilate?, polygon?) -> {{score, x1,y1,…,x4,y4}, …}. Outlines as cv::findContours lists them (holes too), the last found first; score: mean inside the smallest rectangle or, if larger, inside the outline. */
    Tsr *t=tsr_check(L,1); if(t->rank!=2) return luaL_error(L,"a map [H, W] is needed");
    double th=luaL_checknumber(L,2), bt=luaL_checknumber(L,3), grow=luaL_checknumber(L,4), least=luaL_checknumber(L,6), after=luaL_checknumber(L,7); lua_Integer most=luaL_checkinteger(L,5); int dilate=lua_toboolean(L,8), outline=lua_toboolean(L,9); int64_t h=t->n[0], w=t->n[1]; if(w<1 || h<1 || w>32768 || h>32768 || most<1){ lua_newtable(L); return 1; }
    const double *v=tsr_read(L,t); unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h),0); float *f=(float*)lua_newuserdatauv(L,sizeof(float)*(size_t)(w*h),0); for(int64_t i=0;i<w*h;i++){ m[i]=v[i]>th; f[i]=(float)v[i]; }
    if(dilate) for(int64_t y=h-1;y>=0;y--) for(int64_t x=w-1;x>=0;x--) m[y*w+x]|=(x?m[y*w+x-1]:0)|(y?m[(y-1)*w+x]:0)|(x && y?m[(y-1)*w+x-1]:0);                                       /* 2 x 2, to the right and down */
    OwnBox *own=ownbox_new(L); ShpList l; int rc=shp_borders(m,(int)w,(int)h,0,1,stop_now,&l), k=0, longest=4; if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"not enough memory");
    if(most>l.n) most=l.n;
    for(int i=0;i<l.n;i++) if(l.v[i].n>longest) longest=l.v[i].n;
    double *box=(double*)malloc(sizeof(double)*9*(size_t)(most+1)), *pt=(double*)malloc(sizeof(double)*3*(size_t)longest); if(!box || !pt){ free(box); free(pt); shp_free(&l); return luaL_error(L,"not enough memory"); }
    for(int i=l.n-1;i>=l.n-(int)most && !stop_now();i--){
        double r[5], q[8], cross[4]; if(shp_min_rect_of(l.v[i].xy,l.v[i].n,r,1) || fmin(r[2],r[3])<least) continue;
        shp_corners(r,q); double score=tsr_poly_mean(f,(int)w,(int)h,q,4,cross);
        if(outline){ int c=l.v[i].n; for(int j=0;j<2*c;j++) pt[j]=l.v[i].xy[j]; score=fmax(score,tsr_poly_mean(f,(int)w,(int)h,pt,c,pt+2*longest)); }
        if(score<bt) continue;
        double d=r[2]+r[3]>0?r[2]*r[3]*grow/(2*(r[2]+r[3])):0; r[2]+=2*d; r[3]+=2*d; if(fmin(r[2],r[3])<after-1e-6) continue;
        shp_corners(r,q); int a=0; for(int j=1;j<4;j++) if(q[2*j]+q[2*j+1]<q[2*a]+q[2*a+1]-1e-6) a=j;                                                                 /* from the corner at the top left, clockwise */
        int next=(a+1)%4, prev=(a+3)%4, step=q[2*next]-q[2*next+1]>=q[2*prev]-q[2*prev+1]?1:3; box[9*k]=score; for(int j=0;j<4;j++){ int c=(a+j*step)%4; box[9*k+1+2*j]=(double)(float)q[2*c]; box[9*k+2+2*j]=(double)(float)q[2*c+1]; } k++;
    }
    shp_free(&l); free(pt); own->p=box; if(stop_now()) return stop_error(L);
    lua_createtable(L,k,0); for(int i=0;i<k;i++){ lua_createtable(L,9,0); for(int j=0;j<9;j++){ lua_pushnumber(L,box[9*i+j]); lua_rawseti(L,-2,j+1); } lua_rawseti(L,-2,i+1); }
    return 1;
}
static int tsr_tostring(lua_State *L){                                       /* in the original's words; a multi array of coreml is written with its name and address */
    Tsr *t=tsr_test(L,1); if(!t || !t->ort){ lua_pushfstring(L,"%s: %p",t?TSR_MT[0]:luaL_typename(L,1),lua_topointer(L,1)); return 1; } luaL_Buffer b; luaL_buffinit(L,&b); luaL_addstring(&b,"onnxruntime.tensor("); luaL_addstring(&b,TSR_NAME[t->type]); luaL_addstring(&b,", shape=[");
    for(int k=0;k<t->rank;k++){ char d[32]; snprintf(d,sizeof d,k?", %lld":"%lld",(long long)t->n[k]); luaL_addstring(&b,d); }
    luaL_addstring(&b,"])"); luaL_pushresult(&b); return 1;
}
static int tl_methods(lua_State *L){ luaL_getmetatable(L,TSR_MT[lua_toboolean(L,1)]); lua_pushvalue(L,2); lua_setfield(L,-2,"__index"); return 0; }              /* (ort?, bảng phương thức) */

/* The module's functions as the script sees them: C, so that a call at the end of a function keeps that function's line in the message (as in the original).
   tl_report, the message handler, turns "\1<argument>:<words>" and the argument errors of a function called straight by tl_guarded into what luaL_argerror would say in the
   function that the script called; tl_guarded raises those and gives nil and the words for all others. */
static int tl_guarded(lua_State *L);
static int tl_report(lua_State *L){
    const char *m=lua_type(L,1)==LUA_TSTRING?lua_tostring(L,1):NULL, *text; char *e=NULL; if(!m) return 1;
    int own=m[0]=='\1', i=0; lua_settop(L,1);
    if(own){ i=(int)strtol(m+1,&e,10); text=e+1; } else if(!strncmp(m,"bad argument #",14)){ i=(int)strtol(m+14,&e,10); text=strstr(e," ("); if(!text) return 1; text+=2; } else return 1;
    lua_Debug ar; int k=1, found=0; for(;k<200 && lua_getstack(L,k,&ar);k++){ lua_getinfo(L,"f",&ar); found=lua_tocfunction(L,-1)==tl_guarded; if(found) break; lua_pop(L,1); }
    if(!found || (!own && k!=2)) return lua_settop(L,1), 1;
    int fn=lua_gettop(L); if(text[0]=='\2'){ lua_getupvalue(L,fn,2); text=lua_toboolean(L,-1)?lua_pushfstring(L,"onnxruntime.tensor expected, got %s",text+1):lua_pushliteral(L,"the coreml_multi_array_object has been destroyed"); }                    /* no tensor where one belongs */
    size_t n=strlen(text); if(!own && n && text[n-1]==')') n--;
    ar.name=NULL; ar.namewhat=""; lua_getinfo(L,"n",&ar); const char *name=ar.name;
    lua_pushliteral(L,"\1"); luaL_where(L,k+1); int at=lua_gettop(L);
    if(own && i==0){ lua_pushstring(L,text); lua_concat(L,3); return 1; }
    if(!name){                                                               /* called by pcall…: a name out of package.loaded, as luaL_argerror does */
        if(lua_getglobal(L,"package")==LUA_TTABLE) lua_getfield(L,-1,"loaded");                /* a table of the engine's own, not the one in the registry */
        if(lua_istable(L,-1)) for(lua_pushnil(L);!name && lua_next(L,-2);){ if(lua_type(L,-2)==LUA_TSTRING && lua_istable(L,-1) && strcmp(lua_tostring(L,-2),"_G")) for(lua_pushnil(L);lua_next(L,-2);lua_pop(L,1)) if(lua_type(L,-2)==LUA_TSTRING && lua_rawequal(L,-1,fn)){ name=lua_pushfstring(L,"%s.%s",lua_tostring(L,-4),lua_tostring(L,-2)); break; } if(!name) lua_pop(L,1); }
        if(!name) name="?";
    }
    lua_pushlstring(L,text,n); text=lua_tostring(L,-1);
    if(!strcmp(ar.namewhat?ar.namewhat:"","method") && --i==0) lua_pushfstring(L,"calling '%s' on bad self (%s)",name,text); else lua_pushfstring(L,"bad argument #%d to '%s' (%s)",i,name,text);
    lua_replace(L,at+1); lua_settop(L,at+1); lua_concat(L,3); return 1;
}
static int tl_guard_end(lua_State *L, int status, lua_KContext ctx){ (void)ctx;
    if(status==LUA_OK || status==LUA_YIELD) return lua_gettop(L)-1;
    size_t n; const char *m=luaL_tolstring(L,-1,&n); if(m[0]=='\1'){ lua_pushlstring(L,m+1,n-1); return lua_error(L); }
    if(!strncmp(m,"coreml.lua:",11)){ const char *q=m+11; while(*q>='0' && *q<='9') q++; if(q[0]==':' && q[1]==' ') m=q+2; }
    lua_pushnil(L); lua_pushstring(L,m); return 2;
}
static int tl_guarded(lua_State *L){ int n=lua_gettop(L); lua_pushcfunction(L,tl_report); lua_insert(L,1); lua_pushvalue(L,lua_upvalueindex(1)); lua_insert(L,2); return tl_guard_end(L,lua_pcallk(L,n,LUA_MULTRET,1,0,tl_guard_end),0); }
static int tl_safe(lua_State *L){ luaL_checktype(L,1,LUA_TFUNCTION); lua_settop(L,2); lua_pushcclosure(L,tl_guarded,2); return 1; }                  /* (function, of onnxruntime?) */
static int tl_object(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); lua_settop(L,1); lua_newuserdatauv(L,0,0); lua_pushvalue(L,1); lua_setmetatable(L,-2); return 1; }                  /* (metatable) -> an object without data */
static int tl_method_table(lua_State *L){ luaL_getmetatable(L,TSR_MT[lua_toboolean(L,1)]); lua_getfield(L,-1,"__index"); return 1; }

static void tsr_open(lua_State *L){                                         /* đẩy bảng hàm */
    static const luaL_Reg fns[]={{"new",tl_new},{"from",tl_from},{"from_bytes",tl_from_bytes},{"bytes",tl_bytes},{"info",tl_info},{"kind",tl_kind},{"table",tl_table},{"get",tl_get},{"set",tl_set},{"cast",tl_cast},{"copy_into",tl_copy_into},
        {"reshape",tl_reshape},{"transpose",tl_transpose},{"squeeze",tl_squeeze},{"unsqueeze",tl_unsqueeze},{"slice",tl_slice},{"select",tl_select},{"index",tl_index},{"concat",tl_concat},{"binary",tl_binary},{"where",tl_where},{"unary",tl_unary},{"matmul",tl_matmul},{"dot",tl_dot},
        {"reduce",tl_reduce},{"soft",tl_soft},{"sort",tl_sort},{"nms",tl_nms},{"rect_iou",tl_rect_iou},{"corners",tl_corners},{"affine",tl_affine},{"candidates",tl_candidates},{"dense",tl_dense},{"from_image",tl_from_image},{"to_image",tl_to_image},
        {"masks",tl_masks},{"mask_crop",tl_mask_crop},{"mask_resize",tl_mask_resize},{"mask_iou",tl_mask_iou},{"mask_polygon",tl_mask_polygon},{"proto",tl_proto},{"db",tl_db},{"methods",tl_methods},{"method_table",tl_method_table},{"quad",tl_quad},{"object",tl_object},{"safe",tl_safe},{NULL,NULL}};
    for(int k=0;k<2;k++){ if(luaL_newmetatable(L,TSR_MT[k])){ lua_pushcfunction(L,tsr_gc); lua_setfield(L,-2,"__gc"); lua_pushcfunction(L,tsr_tostring); lua_setfield(L,-2,"__tostring"); } lua_pop(L,1); }
    lua_newtable(L); luaL_setfuncs(L,fns,0);
}

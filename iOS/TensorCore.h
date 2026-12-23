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
static double tsr_clip(double v, double lo, double hi){ return isnan(v)?0:trunc(v<lo?lo:v>hi?hi:v); }                                    /* số thực -> số nguyên: bỏ phần lẻ, kẹp trong khoảng */
static void tsr_save(unsigned char *p, int type, double v){
    switch(type){
    case TS_I32: { int32_t x=(int32_t)tsr_clip(v,-2147483648.0,2147483647.0); memcpy(p,&x,4); break; }
    case TS_F32: { float x=(float)v; memcpy(p,&x,4); break; }
    case TS_F16: { uint16_t x=tsr_to_half(v); memcpy(p,&x,2); break; }
    case TS_F64: memcpy(p,&v,8); break;
    case TS_I64: { int64_t x = isnan(v)?0 : v>=9223372036854775807.0 ? INT64_MAX : v<=-9223372036854775808.0 ? INT64_MIN : (int64_t)v; memcpy(p,&x,8); break; }
    case TS_U8: *p=(unsigned char)tsr_clip(v,0,255); break;
    case TS_I8: *p=(unsigned char)(signed char)tsr_clip(v,-128,127); break;
    case TS_BOOL: *p = v!=0; break;
    case TS_U16: { uint16_t x=(uint16_t)tsr_clip(v,0,65535); memcpy(p,&x,2); break; }
    case TS_I16: { int16_t x=(int16_t)tsr_clip(v,-32768,32767); memcpy(p,&x,2); break; }
    case TS_U64: { uint64_t x = !(v>=1)?0 : v>=18446744073709551615.0 ? UINT64_MAX : (uint64_t)v; memcpy(p,&x,8); break; }
    case TS_BF16: { float f=(float)v; uint32_t w; memcpy(&w,&f,4); uint16_t x=isnan(v)?0x7fc0:(uint16_t)((w+0x7fff+((w>>16)&1))>>16); memcpy(p,&x,2); break; }                                   /* làm tròn về số chẵn gần nhất */
    default: { uint32_t x=(uint32_t)tsr_clip(v,0,4294967295.0); memcpy(p,&x,4); break; }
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
static int tsr_type(lua_State *L, int idx, int def){
    if(def>=0 && lua_isnoneornil(L,idx)) return def;
    const char *s=luaL_checkstring(L,idx); if(!strcmp(s,"float64")) return TS_F64;
    if(!strcmp(s,"float")) return TS_F32;
    for(int i=0;i<TS_NTYPES;i++) if(!strcmp(s,TSR_NAME[i])) return i;
    return luaL_error(L,"kiểu dữ liệu không hỗ trợ: %s",s);
}

static unsigned char *tsr_data(const Tsr *t){ return (unsigned char*)(t->b+1) + (size_t)t->off*(size_t)TSR_SIZE[t->type]; }
static int64_t tsr_count(const Tsr *t){ int64_t c=1; for(int i=0;i<t->rank;i++) c*=t->n[i]; return c; }
static int tsr_contig(const Tsr *t){ int64_t s=1; for(int i=t->rank-1;i>=0;i--){ if(t->n[i]!=1 && t->st[i]!=s) return 0; s*=t->n[i]; } return 1; }
static void tsr_drop(Tsr *t){ TsrBuf *b=t->b; t->b=NULL; if(b && --b->refs==0){ g_tsr_bytes-=b->bytes; free(b); } }
static int tsr_gc(lua_State *L){ tsr_drop((Tsr*)lua_touserdata(L,1)); return 0; }
static Tsr *tsr_test(lua_State *L, int idx){ Tsr *t=(Tsr*)luaL_testudata(L,idx,TSR_MT[0]); return t?t:(Tsr*)luaL_testudata(L,idx,TSR_MT[1]); }
static Tsr *tsr_check(lua_State *L, int idx){
    Tsr *t=tsr_test(L,idx); if(!t) luaL_error(L,"đối số %d phải là tensor, nhận %s",idx,luaL_typename(L,idx));
    if(!t->b) luaL_error(L,"tensor đã giải phóng");
    return t;
}
static Tsr *tsr_blank(lua_State *L, int type, int rank, const int64_t *n, int ort){
    if(rank<0 || rank>TSR_DIMS) luaL_error(L,"tensor tối đa %d chiều",TSR_DIMS);
    Tsr *t=(Tsr*)lua_newuserdatauv(L,sizeof *t,0); memset(t,0,sizeof *t);
    luaL_setmetatable(L,TSR_MT[ort?1:0]); t->type=type; t->rank=rank; t->ort=ort?1:0;
    int64_t s=1; for(int i=rank-1;i>=0;i--){ t->n[i]=n[i]; t->st[i]=s; s*=n[i]; }
    return t;
}
/* Số phần tử. Chiều 0 tính như 1 khi kiểm trần: bước nhảy của các chiều còn lại vẫn phải nhân được mà không tràn. */
static int64_t tsr_total(lua_State *L, int rank, const int64_t *n){
    int64_t c=1; int empty=0; if(rank<0 || rank>TSR_DIMS) luaL_error(L,"tensor tối đa %d chiều",TSR_DIMS);
    for(int i=0;i<rank;i++){ if(n[i]<0) luaL_error(L,"kích thước âm"); if(!n[i]){ empty=1; continue; } if(c>(int64_t)TSR_BUDGET/n[i]) luaL_error(L,"tensor quá lớn"); c*=n[i]; }
    return empty?0:c;
}
static Tsr *tsr_push(lua_State *L, int type, int rank, const int64_t *n, int ort){                  /* tensor mới, toàn 0, ở đỉnh stack */
    int64_t c=tsr_total(L,rank,n);
    size_t bytes=(size_t)c*(size_t)TSR_SIZE[type];
    if(bytes>TSR_BUDGET) luaL_error(L,"tensor quá lớn (%d MiB, tối đa %d MiB)",(int)(bytes>>20),(int)(TSR_BUDGET>>20));
    if(engine_closing(L)) luaL_error(L,"script đang kết thúc");
    Tsr *t=tsr_blank(L,type,rank,n,ort);
    if(g_tsr_bytes+bytes>TSR_BUDGET) lua_gc(L,LUA_GCCOLLECT,0);              /* vùng nhớ ngoài Lua không tự gây áp lực GC */
    if(g_tsr_bytes+bytes>TSR_BUDGET) luaL_error(L,"hết ngân sách bộ nhớ tensor (%d MiB)",(int)(TSR_BUDGET>>20));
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
static int tsr_dim(lua_State *L, int idx, int rank, int def){               /* trục 1..rank hoặc -1..-rank -> 0-based */
    if(lua_isnoneornil(L,idx) && def>=0) return def;
    lua_Integer d=luaL_checkinteger(L,idx); if(d<0) d+=rank+1;
    if(d<1 || d>rank) luaL_error(L,"trục %I ngoài 1..%d",(LUAI_UACINT)luaL_checkinteger(L,idx),rank);
    return (int)d-1;
}
static int tsr_shape(lua_State *L, int idx, int64_t *n){                    /* bảng kích thước -> n, trả số chiều */
    luaL_checktype(L,idx,LUA_TTABLE); lua_Integer r=luaL_len(L,idx); if(r>TSR_DIMS) luaL_error(L,"shape tối đa %d chiều",TSR_DIMS);
    for(lua_Integer i=1;i<=r;i++){ lua_geti(L,idx,i); int ok; n[i-1]=lua_tointegerx(L,-1,&ok); if(!ok) luaL_error(L,"shape[%I] phải là số nguyên",(LUAI_UACINT)i); lua_pop(L,1); }
    return (int)r;
}
static int64_t tsr_pos(lua_State *L, lua_Integer v, int64_t n){ int64_t p=v<0?v+n:v-1; if(v==0 || p<0 || p>=n) luaL_error(L,"chỉ số %I ngoài 1..%I",(LUAI_UACINT)v,(LUAI_UACINT)n); return p; }

/* ---------- tạo, đọc ---------- */
static int tl_new(lua_State *L){ int64_t n[TSR_DIMS]; int ty=tsr_type(L,1,-1), r=tsr_shape(L,2,n); tsr_push(L,ty,r,n,lua_toboolean(L,3)); return 1; }
static void tsr_put(lua_State *L, unsigned char *p, int type){              /* giá trị Lua ở đỉnh -> phần tử (int64 giữ đủ 64 bit) */
    if(lua_type(L,-1)==LUA_TBOOLEAN){ tsr_save(p,type,lua_toboolean(L,-1)); return; }
    if((type==TS_I64 || (type==TS_U64 && lua_tointeger(L,-1)>=0)) && lua_isinteger(L,-1)){ int64_t v=lua_tointeger(L,-1); memcpy(p,&v,8); return; }
    int ok; double v=lua_tonumberx(L,-1,&ok); if(!ok || lua_type(L,-1)!=LUA_TNUMBER) luaL_error(L,"dữ liệu phải là số, nhận %s",luaL_typename(L,-1));
    tsr_save(p,type,v);
}
static int64_t tsr_fill(lua_State *L, Tsr *t, int64_t at, int64_t n, int depth){                     /* bảng ở đỉnh, phẳng hoặc lồng */
    if(depth>TSR_DIMS) luaL_error(L,"dữ liệu lồng quá sâu");
    luaL_checkstack(L,4,NULL); lua_Integer len=luaL_len(L,-1); int z=TSR_SIZE[t->type];
    for(lua_Integer i=1;i<=len;i++){
        if(!(i&0xFFFF) && stop_now()) stop_error(L);
        lua_geti(L,-1,i);
        if(lua_istable(L,-1)) at=tsr_fill(L,t,at,n,depth+1);
        else { if(at>=n) luaL_error(L,"dữ liệu nhiều hơn shape (%I phần tử)",(LUAI_UACINT)n); tsr_put(L,tsr_data(t)+at*z,t->type); at++; }
        lua_pop(L,1);
    }
    return at;
}
static int tl_from(lua_State *L){ lua_settop(L,4);                                           /* (dữ liệu, shape, kiểu, ort): bảng hoặc một số điền khắp tensor */
    int64_t n[TSR_DIMS]; int r=tsr_shape(L,2,n), ty=tsr_type(L,3,TS_F32); Tsr *t=tsr_push(L,ty,r,n,lua_toboolean(L,4)); int64_t c=tsr_count(t);
    lua_pushvalue(L,1);
    if(lua_istable(L,-1)){ int64_t got=tsr_fill(L,t,0,c,1); if(got!=c) return luaL_error(L,"dữ liệu có %I phần tử, shape cần %I",(LUAI_UACINT)got,(LUAI_UACINT)c); }
    else { unsigned char one[8]; int z=TSR_SIZE[ty]; tsr_put(L,one,ty); for(int64_t i=0;i<c;i++) memcpy(tsr_data(t)+i*z,one,(size_t)z); }
    lua_pop(L,1); return 1;
}
static int tl_from_bytes(lua_State *L){
    int64_t n[TSR_DIMS]; int ty=tsr_type(L,1,-1), r=tsr_shape(L,2,n); size_t len; const char *s=luaL_checklstring(L,3,&len); Tsr *t=tsr_push(L,ty,r,n,lua_toboolean(L,4));
    if((size_t)tsr_count(t)*(size_t)TSR_SIZE[ty]!=len) return luaL_error(L,"chuỗi byte dài %d, shape cần %d",(int)len,(int)(tsr_count(t)*TSR_SIZE[ty]));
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
    else if(type==TS_I64 || type==TS_U64){ int64_t v; memcpy(&v,p,8); lua_pushinteger(L,v); }
    else lua_pushinteger(L,(lua_Integer)tsr_load(p,type));
}
static int tl_table(lua_State *L){                                          /* bảng PHẲNG, như ví dụ của tài liệu */
    Tsr *t=tsr_check(L,1); int64_t c=tsr_count(t), k=0; lua_createtable(L,c<0x7fffffff?(int)c:0,0);
    for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(!(it.left&255) && stop_now()) return stop_error(L); for(int64_t i=0;i<it.n;i++){ tsr_value(L,it.p+i*it.step,t->type); lua_rawseti(L,-2,++k); } }
    return 1;
}
static unsigned char *tsr_cell(lua_State *L, Tsr *t){ int64_t o=0; for(int i=0;i<t->rank;i++) o+=tsr_pos(L,luaL_checkinteger(L,2+i),t->n[i])*t->st[i]; return tsr_data(t)+o*TSR_SIZE[t->type]; }
static int tl_get(lua_State *L){ Tsr *t=tsr_check(L,1); tsr_value(L,tsr_cell(L,t),t->type); return 1; }
static int tl_set(lua_State *L){ Tsr *t=tsr_check(L,1); unsigned char *p=tsr_cell(L,t); lua_settop(L,t->rank+2); tsr_put(L,p,t->type); return 0; }
static int tl_cast(lua_State *L){ lua_settop(L,3);                                           /* bản sao liền mạch, đổi kiểu và loại nếu cần */
    Tsr *t=tsr_check(L,1); int ty=tsr_type(L,2,t->type), ort=lua_isnoneornil(L,3)?t->ort:lua_toboolean(L,3); Tsr *o=tsr_push(L,ty,t->rank,t->n,ort);
    if(ty==t->type) tsr_pack(t,tsr_data(o));
    else { unsigned char *d=tsr_data(o); int z=TSR_SIZE[ty]; for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)){ if(!(it.left&1023) && stop_now()) return stop_error(L); for(int64_t k=0;k<it.n;k++,d+=z) tsr_move(d,ty,it.p+k*it.step,t->type); } }
    return 1;
}
static int tl_copy_into(lua_State *L){                                      /* (đích, nguồn): chép đè, hai bên cùng số phần tử; đích có thể là view */
    Tsr *d=tsr_check(L,1), *s=tsr_check(L,2); if(tsr_count(d)!=tsr_count(s)) return luaL_error(L,"số phần tử khác nhau");
    size_t w=(size_t)TSR_SIZE[s->type]; unsigned char *b=(unsigned char*)lua_newuserdatauv(L,w*(size_t)tsr_count(s)+1,0); tsr_pack(s,b);         /* qua bộ đệm vì hai bên có thể chung vùng nhớ */
    for(TsrIt it=tsr_it(d);it.left;tsr_next(&it)) for(int64_t k=0;k<it.n;k++,b+=w) tsr_move((unsigned char*)(uintptr_t)(it.p+k*it.step),d->type,b,s->type);
    return 0;
}

/* ---------- hình dạng ---------- */
static int tl_reshape(lua_State *L){
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], c=tsr_count(t); int r=tsr_shape(L,2,n), free_at=-1;
    for(int i=0;i<r;i++) if(n[i]==-1 && free_at<0){ free_at=i; n[i]=1; }
    int64_t k=tsr_total(L,r,n);
    if(free_at>=0){ if(k==0 || c%k) return luaL_error(L,"không suy được chiều -1"); n[free_at]=c/k; k=c; }
    if(k!=c) return luaL_error(L,"reshape: %I phần tử không vừa shape %I",(LUAI_UACINT)c,(LUAI_UACINT)k);
    if(!tsr_contig(t)) return luaL_error(L,"tensor không liền mạch — gọi clone() trước");
    tsr_view(L,t,r,n,NULL,t->off); return 1;
}
static int tl_transpose(lua_State *L){ lua_settop(L,2);
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], s[TSR_DIMS]; int seen=0;
    if(!lua_isnoneornil(L,2)){ luaL_checktype(L,2,LUA_TTABLE); if(luaL_len(L,2)!=t->rank) return luaL_error(L,"axes phải có %d phần tử",t->rank); }
    for(int i=0;i<t->rank;i++){
        int a=t->rank-1-i; if(!lua_isnoneornil(L,2)){ lua_geti(L,2,i+1); a=tsr_dim(L,lua_gettop(L),t->rank,-1); lua_pop(L,1); }
        if(seen&(1<<a)) return luaL_error(L,"axes lặp trục");
        seen|=1<<a; n[i]=t->n[a]; s[i]=t->st[a];
    }
    tsr_view(L,t,t->rank,n,s,t->off); return 1;
}
static int tl_squeeze(lua_State *L){ lua_settop(L,2);
    Tsr *t=tsr_check(L,1); int64_t n[TSR_DIMS], s[TSR_DIMS]; int r=0, only=lua_isnoneornil(L,2)?-1:tsr_dim(L,2,t->rank,-1);
    if(only>=0 && t->n[only]!=1) return luaL_error(L,"squeeze: chiều %d có kích thước khác 1",only+1);
    for(int i=0;i<t->rank;i++) if(only>=0 ? i!=only : t->n[i]!=1){ n[r]=t->n[i]; s[r++]=t->st[i]; }
    if(!r){ n[0]=1; s[0]=1; r=1; }
    tsr_view(L,t,r,n,s,t->off); return 1;
}
static int tl_unsqueeze(lua_State *L){
    Tsr *t=tsr_check(L,1); if(t->rank==TSR_DIMS) return luaL_error(L,"tensor tối đa %d chiều",TSR_DIMS);
    int d=tsr_dim(L,2,t->rank+1,-1); int64_t n[TSR_DIMS], s[TSR_DIMS];
    for(int i=0,k=0;i<=t->rank;i++){ if(i==d){ n[i]=1; s[i]=k<t->rank?t->n[k]*t->st[k]:1; } else { n[i]=t->n[k]; s[i]=t->st[k++]; } }
    tsr_view(L,t,t->rank+1,n,s,t->off); return 1;
}
static int tl_slice(lua_State *L){ lua_settop(L,5);                                          /* start, stop đếm từ 1 và gồm cả stop */
    Tsr *t=tsr_check(L,1); int d=tsr_dim(L,2,t->rank,-1); lua_Integer len=t->n[d], a=luaL_optinteger(L,3,1), b=luaL_optinteger(L,4,len), step=luaL_optinteger(L,5,1);
    if(step<1) return luaL_error(L,"step phải là số nguyên dương");
    if(a<0) a+=len+1;
    if(b<0) b+=len+1;
    if(a<1) a=1;
    if(b>len) b=len;
    int64_t n[TSR_DIMS], s[TSR_DIMS]; memcpy(n,t->n,sizeof n); memcpy(s,t->st,sizeof s); n[d]=b>=a?(b-a)/step+1:0; s[d]*=n[d]>1?step:1;
    Tsr *v=tsr_view(L,t,t->rank,n,s,t->off+(n[d]?(a-1)*t->st[d]:0)), *o=tsr_push(L,t->type,t->rank,n,t->ort); if(tsr_count(o)) tsr_pack(v,tsr_data(o)); return 1;
}
static int tl_select(lua_State *L){
    Tsr *t=tsr_check(L,1); int d=tsr_dim(L,2,t->rank,-1); int64_t p=tsr_pos(L,luaL_checkinteger(L,3),t->n[d]), n[TSR_DIMS], s[TSR_DIMS]; int r=0;
    for(int i=0;i<t->rank;i++) if(i!=d){ n[r]=t->n[i]; s[r++]=t->st[i]; }
    if(!r){ n[0]=1; s[0]=1; r=1; }
    Tsr *v=tsr_view(L,t,r,n,s,t->off+p*t->st[d]), *o=tsr_push(L,t->type,r,n,t->ort); tsr_pack(v,tsr_data(o)); return 1;
}
static int tl_index(lua_State *L){ lua_settop(L,3);                                          /* (tensor, trục, bảng hoặc tensor chỉ số một chiều): chọn các lát theo thứ tự */
    Tsr *t=tsr_check(L,1), *ix=tsr_test(L,3); int d=tsr_dim(L,2,t->rank,0); int64_t m; const int64_t *iv=NULL;
    if(ix){
        ix=tsr_check(L,3); m=tsr_count(ix);
        if(tsr_float(ix->type)){ const double *f=tsr_read(L,ix); for(int64_t k=0;k<m;k++) if(!(fabs(f[k])<9007199254740992.0) || f[k]!=trunc(f[k])) return luaL_error(L,"chỉ số phải là số nguyên"); }
        iv=tsr_readi(L,ix); if(ix->type==TS_U64) for(int64_t k=0;k<m;k++) if(iv[k]<0) return luaL_error(L,"chỉ số ngoài phạm vi");
    } else { luaL_checktype(L,3,LUA_TTABLE); m=luaL_len(L,3); }
    int64_t n[TSR_DIMS], outer=1, inner=1; memcpy(n,t->n,sizeof n); n[d]=m; for(int i=0;i<d;i++) outer*=n[i];
    for(int i=d+1;i<t->rank;i++) inner*=n[i];
    Tsr *o=tsr_push(L,t->type,t->rank,n,t->ort), *src=t; int z=TSR_SIZE[t->type];
    if(!tsr_contig(t)){ src=tsr_push(L,t->type,t->rank,t->n,t->ort); tsr_pack(t,tsr_data(src)); }
    for(int64_t k=0;k<m;k++){
        TSR_TICK(L,k,1023); lua_Integer v; if(iv) v=(lua_Integer)iv[k]; else { lua_geti(L,3,k+1); int ok; v=lua_tointegerx(L,-1,&ok); lua_pop(L,1); if(!ok) return luaL_error(L,"chỉ số phải là số nguyên"); }
        int64_t p=tsr_pos(L,v,t->n[d]); for(int64_t a=0;a<outer;a++) memcpy(tsr_data(o)+(a*m+k)*inner*z,tsr_data(src)+(a*t->n[d]+p)*inner*z,(size_t)(inner*z));
    }
    lua_pushvalue(L,src==t?-1:-2); return 1;
}
static int tsr_wider(int a, int b){                                         /* kiểu chung của hai tensor */
    if(a==b) return a;
    if(a==TS_F64 || b==TS_F64) return TS_F64;
    if(tsr_float(a) || tsr_float(b)) return tsr_float(a) && tsr_float(b) ? TS_F32 : tsr_float(a) ? a : b;
    if(a==TS_BOOL) return b;
    if(b==TS_BOOL) return a;
    return TSR_SIZE[a]==8 || TSR_SIZE[b]==8 || a==TS_U32 || b==TS_U32 ? TS_I64 : TS_I32;
}
static int tl_concat(lua_State *L){ lua_settop(L,3);                                         /* (danh sách, trục, stack?) */
    luaL_checktype(L,1,LUA_TTABLE); int stack=lua_toboolean(L,3); lua_Integer m=luaL_len(L,1); if(m<1 || m>65536) return luaL_error(L,"cần 1..65536 tensor");
    int64_t n[TSR_DIMS], total=0, outer=1, inner=1; int type=0, rank=0, d=0, ort=0; lua_createtable(L,(int)m,0);
    for(lua_Integer i=1;i<=m;i++){ lua_geti(L,1,i); lua_rawseti(L,-2,i); }   /* danh sách của người gọi chỉ đọc MỘT lần (metamethod có thể trả thứ khác ở lần sau) */
    lua_replace(L,1);
    for(lua_Integer i=1;i<=m;i++){
        lua_rawgeti(L,1,i); Tsr *t=tsr_check(L,lua_gettop(L));
        if(i==1){ type=t->type; rank=t->rank; ort=t->ort; memcpy(n,t->n,sizeof n); if(stack && rank==TSR_DIMS) return luaL_error(L,"tensor tối đa %d chiều",TSR_DIMS); d=tsr_dim(L,2,rank+stack,0); }
        else { type=tsr_wider(type,t->type); if(t->rank!=rank) return luaL_error(L,"các tensor phải cùng số chiều"); }
        for(int k=0;k<rank;k++) if((stack || k!=d) && t->n[k]!=n[k]) return luaL_error(L,"kích thước chiều %d không khớp",k+1);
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
typedef struct { const double *v; const Tsr *t; int scalar, whole; int64_t st[TSR_DIMS]; } TsrArg;
static TsrArg tsr_arg(lua_State *L, int idx){
    TsrArg a; memset(&a,0,sizeof a);
    if(tsr_test(L,idx)){ a.t=tsr_check(L,idx); a.v=tsr_read(L,a.t); return a; }
    if(lua_type(L,idx)==LUA_TBOOLEAN) { lua_pushinteger(L,lua_toboolean(L,idx)); lua_replace(L,idx); }
    if(lua_type(L,idx)!=LUA_TNUMBER) luaL_error(L,"đối số %d phải là tensor hoặc số",idx);
    double *v=tsr_tmp(L,1); v[0]=lua_tonumber(L,idx); a.v=v; a.scalar=1; a.whole=lua_isinteger(L,idx); return a;
}
static int tsr_spread(lua_State *L, TsrArg *a, int k, int64_t *n){          /* quy tắc broadcast; điền bước nhảy cho từng đối số */
    int r=0; for(int i=0;i<k;i++) if(a[i].t && a[i].t->rank>r) r=a[i].t->rank;
    if(!r) r=1;
    for(int d=0;d<r;d++) n[d]=1;
    for(int i=0;i<k;i++) if(a[i].t) for(int d=0;d<a[i].t->rank;d++){ int o=r-a[i].t->rank+d; int64_t s=a[i].t->n[d]; if(s==1 || s==n[o]) continue; if(n[o]!=1) luaL_error(L,"hai shape không ghép được (%I và %I)",(LUAI_UACINT)n[o],(LUAI_UACINT)s); n[o]=s; }
    for(int i=0;i<k;i++){ int64_t s=1; for(int d=r-1;d>=0;d--){ int e=a[i].t?d-(r-a[i].t->rank):-1; int64_t w=e>=0?a[i].t->n[e]:1; a[i].st[d]=w==1?0:s; s*=w; } }
    return r;
}
static int tsr_result(const TsrArg *a, const TsrArg *b, int divide){
    if(!a->t && !b->t) return a->whole && b->whole && !divide ? TS_I32 : TS_F32;
    int t = a->t && b->t ? tsr_wider(a->t->type,b->t->type) : a->t ? a->t->type : b->t->type;
    if(tsr_float(t)) return t;
    if(divide || (a->scalar && !a->whole) || (b->scalar && !b->whole)) return TS_F32;
    return t==TS_BOOL ? TS_I32 : t;
}
static const int64_t *tsr_whole(lua_State *L, const TsrArg *a, int idx, int64_t *one){ if(a->t) return tsr_readi(L,a->t); *one=lua_tointeger(L,idx); return one; }                         /* giá trị nguyên của một đối số */
static int tl_binary(lua_State *L){ lua_settop(L,3);                                         /* (phép, a, b) */
    static const char *const OPS[]={"add","sub","mul","div",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); TsrArg a[2]; a[0]=tsr_arg(L,2); a[1]=tsr_arg(L,3);
    int64_t n[TSR_DIMS], p[2]={0,0}, i[TSR_DIMS]={0}; int r=tsr_spread(L,a,2,n); Tsr *o=tsr_push(L,tsr_result(a,a+1,op==3),r,n,a[0].t?a[0].t->ort:a[1].t?a[1].t->ort:0);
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
static int tl_where(lua_State *L){ lua_settop(L,3);
    TsrArg a[3]; for(int k=0;k<3;k++) a[k]=tsr_arg(L,k+1);
    int64_t n[TSR_DIMS], p[3]={0,0,0}, i[TSR_DIMS]={0}; int r=tsr_spread(L,a,3,n), ort=0; for(int k=0;k<3;k++) if(a[k].t) ort|=a[k].t->ort;
    Tsr *o=tsr_push(L,tsr_result(a+1,a+2,0),r,n,ort); int64_t c=tsr_count(o), w=n[r-1]; unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type], at=lua_gettop(L);
    const int64_t *e[3]={NULL,NULL,NULL}; int64_t whole[3]={0,0,0}; if(tsr_long(o->type)) for(int k=1;k<3;k++) e[k]=tsr_whole(L,a+k,k+1,whole+k);
    for(int64_t left=c?c/w:0;left>0;left--){
        TSR_TICK(L,left,1023);
        for(int64_t k=0;k<w;k++,d+=z){ int s=a[0].v[p[0]+k*a[0].st[r-1]]!=0?1:2; if(e[s]) memcpy(d,e[s]+p[s]+k*a[s].st[r-1],8); else tsr_save(d,o->type,a[s].v[p[s]+k*a[s].st[r-1]]); }
        for(int q=r-2;q>=0;q--){ for(int k=0;k<3;k++) p[k]+=a[k].st[q]; if(++i[q]<n[q]) break; for(int k=0;k<3;k++) p[k]-=a[k].st[q]*n[q]; i[q]=0; }
    }
    lua_settop(L,at); return 1;
}
static int tl_unary(lua_State *L){ lua_settop(L,4);                                          /* (phép, tensor[, lo, hi]) */
    static const char *const OPS[]={"clamp","sigmoid","exp",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_check(L,2);
    double lo=luaL_optnumber(L,3,-HUGE_VAL), hi=luaL_optnumber(L,4,HUGE_VAL); if(op==0 && (isnan(lo) || isnan(hi) || (!lua_isnoneornil(L,3) && !lua_isnoneornil(L,4) && !lua_compare(L,3,4,LUA_OPLE)))) return luaL_error(L,"clamp: min lớn hơn max");                /* so như Lua: số nguyên với số thực vẫn chính xác */
    Tsr *o=tsr_push(L,op==0 || tsr_float(t->type)?t->type:TS_F32,t->rank,t->n,t->ort); unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    if(op==0 && tsr_long(t->type)){                                          /* so đủ 64 bit. Biên thực làm tròn vào trong khoảng; biên âm với uint64 là 0 */
        int u=t->type==TS_U64, has[2]; lua_Integer e[2]={0,0};
        for(int k=0;k<2;k++){ has[k]=!lua_isnoneornil(L,3+k); if(!has[k]) continue; if(lua_isinteger(L,3+k)){ e[k]=lua_tointeger(L,3+k); if(u && e[k]<0) e[k]=0; } else { unsigned char b[8]; tsr_save(b,t->type,k?floor(hi):ceil(lo)); memcpy(&e[k],b,8); } }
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
    Tsr *a=tsr_check(L,1), *b=tsr_check(L,2); if(a->rank<1 || b->rank<1 || a->rank>2 || b->rank>2) return luaL_error(L,"matmul: chỉ nhận tensor 1 hoặc 2 chiều");
    int64_t m=a->rank==2?a->n[0]:1, k=a->n[a->rank-1], q=b->rank==2?b->n[1]:1, n[2]; int r=0; if(b->n[0]!=k) return luaL_error(L,"matmul: %I cột nhân %I hàng",(LUAI_UACINT)k,(LUAI_UACINT)b->n[0]);
    if(a->rank==2) n[r++]=m;
    if(b->rank==2) n[r++]=q;
    if(!r) n[r++]=1;
    const double *x=tsr_read(L,a), *y=tsr_read(L,b); int ty=tsr_wider(a->type,b->type); Tsr *o=tsr_push(L,tsr_float(ty)?ty:TS_F32,r,n,a->ort); double *row=tsr_tmp(L,q); unsigned char *d=tsr_data(o); int z=TSR_SIZE[o->type];
    for(int64_t i=0;i<m;i++){
        memset(row,0,sizeof(double)*(size_t)(q>0?q:1));
        for(int64_t j=0;j<k;j++){ if(!(j&63) && stop_now()) return stop_error(L); double v=x[i*k+j]; const double *s=y+j*q; for(int64_t c=0;c<q;c++) row[c]+=v*s[c]; }
        for(int64_t c=0;c<q;c++,d+=z) tsr_save(d,o->type,row[c]);
    }
    lua_pop(L,1); return 1;
}
static int tl_dot(lua_State *L){
    Tsr *a=tsr_check(L,1), *b=tsr_check(L,2); int64_t n=tsr_count(a); if(n!=tsr_count(b)) return luaL_error(L,"dot: số phần tử khác nhau");
    const double *x=tsr_read(L,a), *y=tsr_read(L,b); double s=0; for(int64_t i=0;i<n;i++) s+=x[i]*y[i]; lua_pushnumber(L,s); return 1;
}
typedef struct { int64_t outer, len, inner; } TsrLane;                      /* tách shape quanh một trục */
static TsrLane tsr_lane(const Tsr *t, int d){ TsrLane l={1,t->n[d],1}; for(int i=0;i<d;i++) l.outer*=t->n[i]; for(int i=d+1;i<t->rank;i++) l.inner*=t->n[i]; return l; }
static int tl_reduce(lua_State *L){ lua_settop(L,3);                        /* (phép, tensor[, trục]): không trục -> một số; có trục -> tensor bỏ trục đó. argmax đếm từ 1 */
    static const char *const OPS[]={"sum","mean","max","min","argmax",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_check(L,2); int all=lua_isnoneornil(L,3), d=all?0:tsr_dim(L,3,t->rank,-1), big=tsr_long(t->type);
    const double *v=tsr_read(L,t); const int64_t *w=big?tsr_readi(L,t):NULL; TsrLane l=all?(TsrLane){1,tsr_count(t),1}:tsr_lane(t,d); if(l.len==0 && op>=2) return luaL_error(L,"tensor rỗng");
    Tsr *o=NULL; int64_t n[TSR_DIMS]; int r=0;
    if(!all){ for(int i=0;i<t->rank;i++) if(i!=d) n[r++]=t->n[i]; if(!r) n[r++]=1; o=tsr_push(L,op==4?(t->ort?TS_I64:TS_I32):op==1 && !tsr_float(t->type)?TS_F32:t->type,r,n,t->ort); }
    if(l.len==0){                                                            /* tổng của dãy rỗng = 0 (tensor mới đã toàn 0), trung bình = nan */
        if(all){ if(op==0 && !tsr_float(t->type)) lua_pushinteger(L,0); else lua_pushnumber(L,op==0?0:NAN); return 1; }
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
        if(all){ if(op==4 || (big && op!=1)) lua_pushinteger(L,exact); else if(op!=1 && !tsr_float(t->type)) lua_pushinteger(L,(lua_Integer)s); else lua_pushnumber(L,s); return 1; }
        unsigned char *out=tsr_data(o)+(a*l.inner+b)*TSR_SIZE[o->type]; if(op==4) tsr_save(out,o->type,(double)(at+1)); else if(big && op!=1) memcpy(out,&exact,8); else tsr_save(out,o->type,s);
    }
    return 1;
}
static int tl_soft(lua_State *L){ lua_settop(L,3);                                           /* softmax hoặc chuẩn hoá L2 theo trục (mặc định trục cuối) */
    static const char *const OPS[]={"softmax","normalize",NULL}; int op=luaL_checkoption(L,1,NULL,OPS); Tsr *t=tsr_check(L,2); if(!t->rank) return luaL_error(L,"tensor không có chiều");
    int d=tsr_dim(L,3,t->rank,t->rank-1); double *v=tsr_read(L,t); TsrLane l=tsr_lane(t,d); if(!tsr_count(t)){ tsr_push(L,tsr_float(t->type)?t->type:TS_F32,t->rank,t->n,t->ort); return 1; }
    for(int64_t a=0;a<l.outer;a++) for(int64_t b=0;b<l.inner;b++){
        TSR_TICK(L,b,1023); double *p=v+a*l.len*l.inner+b, s=0, m=-HUGE_VAL;
        if(op==0){ for(int64_t k=0;k<l.len;k++) if(p[k*l.inner]>m) m=p[k*l.inner]; for(int64_t k=0;k<l.len;k++) s+=p[k*l.inner]=exp(p[k*l.inner]-m); }
        else { for(int64_t k=0;k<l.len;k++) s+=p[k*l.inner]*p[k*l.inner]; s=sqrt(s); }
        if(s>0) for(int64_t k=0;k<l.len;k++) p[k*l.inner]/=s;
    }
    tsr_write(tsr_push(L,tsr_float(t->type)?t->type:TS_F32,t->rank,t->n,t->ort),v); return 1;
}
typedef struct { double v; int64_t i; uint64_t k; } TsrRank;              /* k: khoá đủ 64 bit khi hai double bằng nhau */
static int tsr_up(const void *a, const void *b){ const TsrRank *x=(const TsrRank*)a, *y=(const TsrRank*)b; int nx=isnan(x->v), ny=isnan(y->v); if(nx||ny) return nx!=ny?nx-ny:(x->i>y->i)-(x->i<y->i); return x->v!=y->v?(x->v<y->v?-1:1):x->k!=y->k?(x->k<y->k?-1:1):(x->i>y->i)-(x->i<y->i); }
static int tsr_down(const void *a, const void *b){ const TsrRank *x=(const TsrRank*)a, *y=(const TsrRank*)b; int nx=isnan(x->v), ny=isnan(y->v); if(nx||ny) return nx!=ny?nx-ny:(x->i>y->i)-(x->i<y->i); return x->v!=y->v?(x->v>y->v?-1:1):x->k!=y->k?(x->k>y->k?-1:1):(x->i>y->i)-(x->i<y->i); }
static int tl_sort(lua_State *L){ lua_settop(L,4);                                           /* (tensor, trục, giảm dần?, k) -> giá trị, chỉ số (đếm từ 1); giá trị bằng nhau giữ thứ tự */
    Tsr *t=tsr_check(L,1); if(!t->rank) return luaL_error(L,"tensor không có chiều");
    int d=tsr_dim(L,2,t->rank,t->rank-1), down=lua_toboolean(L,3); const double *v=tsr_read(L,t); TsrLane l=tsr_lane(t,d); lua_Integer k=luaL_optinteger(L,4,l.len); if(k<0) return luaL_error(L,"k phải >= 0");
    if(k>l.len) k=l.len;
    int64_t n[TSR_DIMS]; memcpy(n,t->n,sizeof n); n[d]=k; Tsr *o=tsr_push(L,t->type,t->rank,n,t->ort), *ix=tsr_push(L,t->ort?TS_I64:TS_I32,t->rank,n,t->ort);
    if(!tsr_count(o)) return 2;
    int z=TSR_SIZE[o->type], y=TSR_SIZE[ix->type], big=tsr_long(t->type); unsigned char *raw=(unsigned char*)lua_newuserdatauv(L,(size_t)tsr_count(t)*(size_t)z,0); tsr_pack(t,raw);
    TsrRank *q=(TsrRank*)lua_newuserdatauv(L,sizeof *q*(size_t)l.len,0);
    for(int64_t a=0;a<l.outer;a++) for(int64_t b=0;b<l.inner;b++){
        TSR_TICK(L,b,255); int64_t base=a*l.len*l.inner+b; for(int64_t i=0;i<l.len;i++){ q[i].v=v[base+i*l.inner]; q[i].i=i; q[i].k=big?tsr_key(tsr_loadi(raw+(base+i*l.inner)*z,t->type),t->type):0; }
        qsort(q,(size_t)l.len,sizeof *q,down?tsr_down:tsr_up);
        for(int64_t i=0;i<k;i++){ int64_t at=(a*k+i)*l.inner+b; memcpy(tsr_data(o)+at*z,raw+(base+q[i].i*l.inner)*z,(size_t)z); tsr_save(tsr_data(ix)+at*y,ix->type,(double)(q[i].i+1)); }
    }
    lua_pop(L,2); return 2;
}

/* ---------- khung và NMS ---------- */
static double tsr_iou(const double *a, const double *b){
    double x=fmin(a[2],b[2])-fmax(a[0],b[0]), y=fmin(a[3],b[3])-fmax(a[1],b[1]), i=x>0 && y>0?x*y:0, u=(a[2]-a[0])*(a[3]-a[1])+(b[2]-b[0])*(b[3]-b[1])-i; return u>0?i/u:0;
}
static int tl_nms(lua_State *L){ lua_settop(L,6);                                            /* (boxes [N,4] x1y1x2y2 hoặc [N,5] cx,cy,w,h,góc; scores [N]; lớp|nil; iou; điểm tối thiểu|nil; top_k) -> chỉ số, điểm giảm dần */
    Tsr *b=tsr_check(L,1), *s=tsr_check(L,2); if(b->rank!=2 || (b->n[1]!=4 && b->n[1]!=5)) return luaL_error(L,"boxes phải là [N, 4] hoặc [N, 5]");
    int64_t n=b->n[0], w=b->n[1], m=0; if(tsr_count(s)!=n) return luaL_error(L,"scores phải có %I phần tử",(LUAI_UACINT)n);
    const double *bv=tsr_read(L,b), *sv=tsr_read(L,s), *cv=NULL; if(!lua_isnoneornil(L,3)){ Tsr *c=tsr_check(L,3); if(tsr_count(c)!=n) return luaL_error(L,"class_ids phải có %I phần tử",(LUAI_UACINT)n); cv=tsr_read(L,c); }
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
    /* (ma trận [N, K], {box, score, classes, count, angle, threshold, sigmoid}): mỗi hàng một ứng viên; vị trí cột đếm từ 0, -1 = không có.
       điểm = điểm vật thể (nếu có) * điểm lớp cao nhất. -> boxes [M,4], scores [M], class_ids [M] (từ 1), hàng [M] (từ 1), góc [M] hoặc nil */
    Tsr *t=tsr_check(L,1); luaL_checktype(L,2,LUA_TTABLE); if(t->rank!=2) return luaL_error(L,"cần ma trận [N, K]");
    int64_t n=t->n[0], w=t->n[1], box=(int64_t)tsr_opt(L,2,"box",0), obj=(int64_t)tsr_opt(L,2,"score",-1), cls=(int64_t)tsr_opt(L,2,"classes",4), nc=(int64_t)tsr_opt(L,2,"count",(double)(w-cls)), ang=(int64_t)tsr_opt(L,2,"angle",-1), m=0;
    double low=tsr_opt(L,2,"threshold",0); int sig=tsr_opt(L,2,"sigmoid",0)!=0;
    if(box<0 || box+4>w || obj>=w || ang>=w || nc<0 || (nc && (cls<0 || cls+nc>w)) || (!nc && obj<0)) return luaL_error(L,"schema không vừa %I cột",(LUAI_UACINT)w);
    const double *v=tsr_read(L,t); double *best=tsr_tmp(L,n); int64_t *id=(int64_t*)lua_newuserdatauv(L,sizeof *id*(size_t)(n>0?n:1),0);
#define TSR_P(x) (sig?1/(1+exp(-(x))):(x))
    for(int64_t i=0;i<n;i++){
        TSR_TICK(L,i,4095); const double *r=v+i*w; double s=nc?-HUGE_VAL:0; id[i]=0; for(int64_t c=0;c<nc;c++) if(r[cls+c]>s){ s=r[cls+c]; id[i]=c; }
        s=nc?TSR_P(s):1; if(obj>=0) s*=TSR_P(r[obj]);
        best[i]=s; if(s>=low) m++;
    }
#undef TSR_P
    int64_t shape[2]={m,4}; int fl=tsr_float(t->type)?t->type:TS_F32, in=t->ort?TS_I64:TS_I32; Tsr *o[5]={0}; o[0]=tsr_push(L,fl,2,shape,t->ort); for(int k=1;k<4;k++) o[k]=tsr_push(L,k==1?fl:in,1,&m,t->ort);
    if(ang>=0) o[4]=tsr_push(L,fl,1,&m,t->ort); else lua_pushnil(L);
    for(int64_t i=0,k=0;i<n;i++) if(best[i]>=low){
        for(int c=0;c<4;c++) tsr_save(tsr_data(o[0])+(4*k+c)*TSR_SIZE[fl],fl,v[i*w+box+c]);
        tsr_save(tsr_data(o[1])+k*TSR_SIZE[fl],fl,best[i]); tsr_save(tsr_data(o[2])+k*TSR_SIZE[in],in,(double)(id[i]+1)); tsr_save(tsr_data(o[3])+k*TSR_SIZE[in],in,(double)(i+1));
        if(o[4]) tsr_save(tsr_data(o[4])+k*TSR_SIZE[fl],fl,v[i*w+ang]);
        k++;
    }
    return 5;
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
    int near=tsr_opt(L,2,"nearest",0)!=0, alpha=(int)tsr_opt(L,2,"alpha",0), chw=tsr_opt(L,2,"chw",1)!=0, bgr=tsr_opt(L,2,"bgr",0)!=0, gray=tsr_opt(L,2,"gray",0)!=0, ty=tsr_type(L,3,TS_F32); double pad[3], scale=tsr_opt(L,2,"scale",1), mean[3], std[3];
    tsr_triple(L,2,"pad",0,pad); tsr_triple(L,2,"mean",0,mean); tsr_triple(L,2,"std",1,std);
    if(!(cw>=1 && ch>=1 && cx>=0 && cy>=0 && cx+cw<=im->w && cy+ch<=im->h)) return luaL_error(L,"vùng cắt ngoài ảnh");
    if(!(rw>=1 && rh>=1 && dw>=1 && dh>=1 && rw<=32768 && rh<=32768 && dw<=32768 && dh<=32768)) return luaL_error(L,"kích thước đích không hợp lệ");
    for(int c=0;c<3;c++) if(std[c]==0) return luaL_error(L,"std không được bằng 0");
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
            for(int64_t c=0;c<C;c++){ double e=(q[c]*scale-mean[c])/std[c]; if(!tsr_float(ty)) e=rint(e); tsr_save(tsr_data(o)+(chw?(c*H+y)*W+x:(y*W+x)*C+c)*z,ty,e); }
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
    int64_t C=t->n[chw?0:2], H=t->n[chw?1:0], W=t->n[chw?2:1]; if(C!=1 && C!=3) return luaL_error(L,"số kênh phải là 1 hoặc 3, đang là %I",(LUAI_UACINT)C);
    if(W<1 || H<1 || W>32768 || H>32768 || (uint64_t)W*(uint64_t)H*4>IMG_MAX_BYTES) return luaL_error(L,"kích thước ảnh không hợp lệ");
    if(scale==0) return luaL_error(L,"scale không được bằng 0");
    const double *v=tsr_read(L,t); unsigned char *o=img_create(L,(int)W,(int)H); if(!o) return luaL_error(L,"hết ngân sách bộ nhớ ảnh");
    for(int64_t y=0;y<H;y++) for(int64_t x=0;x<W;x++){
        unsigned char *p=o+4*(y*W+x);
        for(int c=0;c<3;c++){ int64_t s=C==1?0:bgr?2-c:c; double e=v[chw?(s*H+y)*W+x:(y*W+x)*C+s]*std[s]+mean[s]; e=unit?e*255:e/scale; long r=isnan(e)?0:lrint(fmax(-1e9,fmin(1e9,e))); p[c]=(unsigned char)(clamp?(r<0?0:r>255?255:r):r); }
        p[3]=255;
    }
    return 1;
}

/* ---------- mặt nạ: bảng {width, height, bits, pixel_count, bounds}; bits = chuỗi width*height byte 0/1 ---------- */
static int tsr_mask(lua_State *L, const unsigned char *m, int64_t w, int64_t h){                     /* đẩy bảng mặt nạ */
    int64_t c=0, x0=w, y0=h, x1=-1, y1=-1; for(int64_t y=0;y<h;y++) for(int64_t x=0;x<w;x++) if(m[y*w+x]){ c++; if(x<x0) x0=x; if(x>x1) x1=x; if(y<y0) y0=y; y1=y; }
    lua_createtable(L,0,5); lua_pushinteger(L,w); lua_setfield(L,-2,"width"); lua_pushinteger(L,h); lua_setfield(L,-2,"height"); lua_pushlstring(L,(const char*)m,(size_t)(w*h)); lua_setfield(L,-2,"bits"); lua_pushinteger(L,c); lua_setfield(L,-2,"pixel_count");
    if(c){ lua_createtable(L,0,4); const char *const k[4]={"x1","y1","x2","y2"}; int64_t v[4]={x0,y0,x1,y1}; for(int i=0;i<4;i++){ lua_pushinteger(L,v[i]); lua_setfield(L,-2,k[i]); } lua_setfield(L,-2,"bounds"); }
    return 1;
}
static const unsigned char *tsr_bits(lua_State *L, int idx, int64_t *w, int64_t *h){                 /* chuỗi bits còn được bảng giữ */
    luaL_checktype(L,idx,LUA_TTABLE); lua_getfield(L,idx,"width"); lua_getfield(L,idx,"height"); lua_getfield(L,idx,"bits"); int a,b; *w=lua_tointegerx(L,-3,&a); *h=lua_tointegerx(L,-2,&b); size_t n=0; const char *s=lua_type(L,-1)==LUA_TSTRING?lua_tolstring(L,-1,&n):NULL;
    if(!a || !b || !s || *w<1 || *h<1 || *w>32768 || *h>32768 || n!=(size_t)(*w * *h)) luaL_error(L,"mặt nạ không hợp lệ (cần width, height, bits)");
    lua_remove(L,-2); lua_remove(L,-2); return (const unsigned char*)s;                              /* chuỗi ở lại stack */
}
static int tl_masks(lua_State *L){                                          /* (tensor [H,W] hoặc [N,H,W], ngưỡng) -> danh sách mặt nạ (> ngưỡng) */
    Tsr *t=tsr_check(L,1); double th=luaL_checknumber(L,2); if(t->rank!=2 && t->rank!=3) return luaL_error(L,"masks phải là [H, W] hoặc [N, H, W]");
    int64_t n=t->rank==3?t->n[0]:1, h=t->n[t->rank-2], w=t->n[t->rank-1]; const double *v=tsr_read(L,t); unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h>0?w*h:1),0); lua_newtable(L);
    for(int64_t k=0;k<n;k++){ TSR_TICK(L,k,0); for(int64_t i=0;i<w*h;i++) m[i]=v[k*w*h+i]>th; tsr_mask(L,m,w,h); lua_rawseti(L,-2,k+1); }
    return 1;
}
static int tl_mask_crop(lua_State *L){                                      /* (mặt nạ, x1, y1, x2, y2): ngoài khung thành 0, giữ kích thước */
    int64_t w,h; const unsigned char *s=tsr_bits(L,1,&w,&h); double b[4]; for(int i=0;i<4;i++) b[i]=luaL_checknumber(L,2+i);
    unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h),0); for(int64_t y=0;y<h;y++) for(int64_t x=0;x<w;x++) m[y*w+x]=s[y*w+x] && x>=b[0] && x<b[2] && y>=b[1] && y<b[3];
    return tsr_mask(L,m,w,h);
}
static int tl_mask_resize(lua_State *L){
    int64_t w,h; const unsigned char *s=tsr_bits(L,1,&w,&h); lua_Integer W=luaL_checkinteger(L,2), H=luaL_checkinteger(L,3); if(W<1 || H<1 || W>32768 || H>32768) return luaL_error(L,"kích thước không hợp lệ");
    unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(W*H),0); for(int64_t y=0;y<H;y++) for(int64_t x=0;x<W;x++) m[y*W+x]=s[(y*h/H)*w+x*w/W]!=0;
    return tsr_mask(L,m,W,H);
}
static int tl_mask_iou(lua_State *L){ int64_t w,h,W,H; const unsigned char *a=tsr_bits(L,1,&w,&h), *b=tsr_bits(L,2,&W,&H); if(w!=W || h!=H) return luaL_error(L,"hai mặt nạ khác kích thước"); int64_t i=0,u=0; for(int64_t k=0;k<w*h;k++){ i+=a[k] && b[k]; u+=a[k] || b[k]; } lua_pushnumber(L,u?(double)i/(double)u:0); return 1; }
static void tsr_points(lua_State *L, const int *xy, int n){ lua_createtable(L,n,0); for(int i=0;i<n;i++){ lua_createtable(L,0,2); lua_pushinteger(L,xy[2*i]); lua_setfield(L,-2,"x"); lua_pushinteger(L,xy[2*i+1]); lua_setfield(L,-2,"y"); lua_rawseti(L,-2,i+1); } }
static int tl_mask_polygon(lua_State *L){ lua_settop(L,2);                                   /* (mặt nạ, epsilon điểm ảnh) -> đỉnh của vùng lớn nhất, hoặc bảng rỗng */
    int64_t w,h; const unsigned char *s=tsr_bits(L,1,&w,&h); double eps=luaL_optnumber(L,2,0); OwnBox *own=ownbox_new(L); ShpList l; int rc=shp_regions(s,(int)w,(int)h,NULL,1,0,stop_now,&l);
    if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"hết bộ nhớ");
    int at=-1; for(int i=0;i<l.n;i++) if(at<0 || l.v[i].count>l.v[at].count) at=i;
    int *p=NULL, n=0; if(at>=0){ p=l.v[at].xy; n=l.v[at].n; l.v[at].xy=NULL; }
    shp_free(&l); own->p=p; if(!p){ lua_newtable(L); return 1; }
    if(eps>0){ unsigned char *k=(unsigned char*)lua_newuserdatauv(L,(size_t)n,0); if(shp_simplify(p,n,eps,k)<0) return luaL_error(L,"hết bộ nhớ"); int m=0; for(int i=0;i<n;i++) if(k[i]){ p[2*m]=p[2*i]; p[2*m+1]=p[2*i+1]; m++; } n=m; }
    tsr_points(L,p,n); return 1;
}
static int tl_proto(lua_State *L){
    /* (proto [C,h,w], coeffs [N,C], boxes [N,4] x1y1x2y2 theo toạ độ ảnh, W, H, ngưỡng, sx, sy, px, py): mặt nạ N ảnh W x H.
       Điểm ảnh (x+0,5) -> (x+0,5)*sx+px trên lưới proto, nội suy song tuyến, so với ngưỡng xác suất. */
    Tsr *p=tsr_check(L,1), *c=tsr_check(L,2), *b=tsr_check(L,3); lua_Integer W=luaL_checkinteger(L,4), H=luaL_checkinteger(L,5); double th=luaL_checknumber(L,6), sx=luaL_checknumber(L,7), sy=luaL_checknumber(L,8), px=luaL_checknumber(L,9), py=luaL_checknumber(L,10);
    if(p->rank!=3 || c->rank!=2 || b->rank!=2 || b->n[1]!=4 || c->n[1]!=p->n[0] || c->n[0]!=b->n[0]) return luaL_error(L,"cần proto [C, h, w], coeffs [N, C], boxes [N, 4]");
    if(W<1 || H<1 || W>32768 || H>32768 || W*H>64*1024*1024) return luaL_error(L,"kích thước ảnh không hợp lệ");
    int64_t C=p->n[0], h=p->n[1], w=p->n[2], n=c->n[0]; if(w<1 || h<1) return luaL_error(L,"proto rỗng");
    const double *pv=tsr_read(L,p), *cv=tsr_read(L,c), *bv=tsr_read(L,b); double *q=tsr_tmp(L,w*h), cut=th<=0?-HUGE_VAL:th>=1?HUGE_VAL:log(th/(1-th));           /* so trước khi qua sigmoid */
    unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(W*H),0); lua_newtable(L);
    for(int64_t k=0;k<n;k++){
        TSR_TICK(L,k,0); memset(m,0,(size_t)(W*H)); for(int64_t i=0;i<w*h;i++){ double s=0; for(int64_t j=0;j<C;j++) s+=cv[k*C+j]*pv[j*w*h+i]; q[i]=s; }
        int64_t x0=(int64_t)fmax(0,fmin((double)W,floor(bv[4*k]))), y0=(int64_t)fmax(0,fmin((double)H,floor(bv[4*k+1]))), x1=(int64_t)fmax(0,fmin((double)W,ceil(bv[4*k+2]))), y1=(int64_t)fmax(0,fmin((double)H,ceil(bv[4*k+3])));
        for(int64_t y=y0;y<y1;y++) for(int64_t x=x0;x<x1;x++){
            double u=fmax(0,fmin((double)(w-1),((double)x+.5)*sx+px-.5)), v=fmax(0,fmin((double)(h-1),((double)y+.5)*sy+py-.5)); int64_t a=(int64_t)u, d=(int64_t)v, a1=a+1<w?a+1:a, d1=d+1<h?d+1:d; double fx=u-(double)a, fy=v-(double)d;
            m[y*W+x]=(q[d*w+a]*(1-fx)+q[d*w+a1]*fx)*(1-fy)+(q[d1*w+a]*(1-fx)+q[d1*w+a1]*fx)*fy>cut;
        }
        tsr_mask(L,m,W,H); lua_rawseti(L,-2,k+1);
    }
    return 1;
}
static int tl_db(lua_State *L){                                             /* (bản đồ xác suất [H,W], ngưỡng, ngưỡng khung, tỉ lệ nới, tối đa, cạnh nhỏ nhất) -> {{score, x1,y1,…,x4,y4}, …} theo toạ độ bản đồ */
    Tsr *t=tsr_check(L,1); if(t->rank!=2) return luaL_error(L,"cần bản đồ [H, W]");
    double th=luaL_checknumber(L,2), bt=luaL_checknumber(L,3), grow=luaL_checknumber(L,4), least=luaL_checknumber(L,6); int most=(int)luaL_checkinteger(L,5); int64_t h=t->n[0], w=t->n[1]; if(w<1 || h<1 || w>32768 || h>32768){ lua_newtable(L); return 1; }
    const double *v=tsr_read(L,t); unsigned char *m=(unsigned char*)lua_newuserdatauv(L,(size_t)(w*h),0); float *f=(float*)lua_newuserdatauv(L,sizeof(float)*(size_t)(w*h),0); for(int64_t i=0;i<w*h;i++){ m[i]=v[i]>th; f[i]=(float)v[i]; }
    lua_newtable(L); luaL_checkstack(L,4,NULL); double *box=(double*)lua_newuserdatauv(L,sizeof(double)*9*1000,0); lua_insert(L,-2);
    if(most<1 || most>1000) most=1000;
    ShpList l; int rc=shp_regions(m,(int)w,(int)h,f,1,most,stop_now,&l), k=0; if(rc==2) return stop_error(L);
    if(rc) return luaL_error(L,"hết bộ nhớ");
    for(int i=0;i<l.n;i++){                                                  /* xong phần dùng malloc rồi mới gọi Lua */
        double r[5], s=l.v[i].sum/(double)l.v[i].count; if(s<bt || shp_min_rect(l.v[i].xy,l.v[i].n,r) || fmin(r[2],r[3])<least) continue;
        double d=r[2]+r[3]>0?r[2]*r[3]*grow/(2*(r[2]+r[3])):0; r[2]+=2*d; r[3]+=2*d; if(r[4]>0.78539816339744831) { r[4]-=1.5707963267948966; double q=r[2]; r[2]=r[3]; r[3]=q; } else if(r[4]<=-0.78539816339744831){ r[4]+=1.5707963267948966; double q=r[2]; r[2]=r[3]; r[3]=q; }
        if(r[4]>0.78539816339744831){ r[4]-=1.5707963267948966; double q=r[2]; r[2]=r[3]; r[3]=q; } else if(r[4]<=-0.78539816339744831){ r[4]+=1.5707963267948966; double q=r[2]; r[2]=r[3]; r[3]=q; }    /* góc trong ±45°: đỉnh đầu ở trên trái */
        box[9*k]=s; shp_corners(r,box+9*k+1); k++;
    }
    shp_free(&l);
    for(int i=0;i<k;i++){ lua_createtable(L,9,0); for(int j=0;j<9;j++){ lua_pushnumber(L,box[9*i+j]); lua_rawseti(L,-2,j+1); } lua_rawseti(L,-2,i+1); }
    return 1;
}
static int tsr_tostring(lua_State *L){                                       /* of onnxruntime, in the original's words */
    Tsr *t=tsr_check(L,1); luaL_Buffer b; luaL_buffinit(L,&b); luaL_addstring(&b,"onnxruntime.tensor("); luaL_addstring(&b,TSR_NAME[t->type]); luaL_addstring(&b,", shape=[");
    for(int k=0;k<t->rank;k++){ char d[32]; snprintf(d,sizeof d,k?", %lld":"%lld",(long long)t->n[k]); luaL_addstring(&b,d); }
    luaL_addstring(&b,"])"); luaL_pushresult(&b); return 1;
}
static int tl_methods(lua_State *L){ luaL_getmetatable(L,TSR_MT[lua_toboolean(L,1)]); lua_pushvalue(L,2); lua_setfield(L,-2,"__index"); return 0; }              /* (ort?, bảng phương thức) */

static int tl_method_table(lua_State *L){ luaL_getmetatable(L,TSR_MT[lua_toboolean(L,1)]); lua_getfield(L,-1,"__index"); return 1; }

static void tsr_open(lua_State *L){                                         /* đẩy bảng hàm */
    static const luaL_Reg fns[]={{"new",tl_new},{"from",tl_from},{"from_bytes",tl_from_bytes},{"bytes",tl_bytes},{"info",tl_info},{"kind",tl_kind},{"table",tl_table},{"get",tl_get},{"set",tl_set},{"cast",tl_cast},{"copy_into",tl_copy_into},
        {"reshape",tl_reshape},{"transpose",tl_transpose},{"squeeze",tl_squeeze},{"unsqueeze",tl_unsqueeze},{"slice",tl_slice},{"select",tl_select},{"index",tl_index},{"concat",tl_concat},{"binary",tl_binary},{"where",tl_where},{"unary",tl_unary},{"matmul",tl_matmul},{"dot",tl_dot},
        {"reduce",tl_reduce},{"soft",tl_soft},{"sort",tl_sort},{"nms",tl_nms},{"rect_iou",tl_rect_iou},{"corners",tl_corners},{"affine",tl_affine},{"candidates",tl_candidates},{"from_image",tl_from_image},{"to_image",tl_to_image},
        {"masks",tl_masks},{"mask_crop",tl_mask_crop},{"mask_resize",tl_mask_resize},{"mask_iou",tl_mask_iou},{"mask_polygon",tl_mask_polygon},{"proto",tl_proto},{"db",tl_db},{"methods",tl_methods},{"method_table",tl_method_table},{"quad",tl_quad},{NULL,NULL}};
    for(int k=0;k<2;k++){ if(luaL_newmetatable(L,TSR_MT[k])){ lua_pushcfunction(L,tsr_gc); lua_setfield(L,-2,"__gc"); if(k){ lua_pushcfunction(L,tsr_tostring); lua_setfield(L,-2,"__tostring"); } lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable"); } lua_pop(L,1); }
    lua_newtable(L); luaL_setfuncs(L,fns,0);
}

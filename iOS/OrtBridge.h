// Included once by AutoBridge.c, sau ModelBridge.h. Phiên suy luận ONNX Runtime cho onnxruntime.* (lớp Lua ở Lua/handbook/coreml.lua), chỉ dùng API C công khai.
// Chỉ biên dịch khi bản dựng có header của ONNX Runtime (pod/xcframework onnxruntime-c trên iOS, gói chính thức trên Linux cho test); không có thì module trả nil + lý do.
// Mở phiên và suy luận chạy trên luồng riêng (NetJob); Dừng -> RunOptionsSetTerminate. Đối tượng ORT đếm tham chiếu nên luồng đang chạy không bao giờ dùng vùng nhớ đã trả.
#if __has_include(<onnxruntime/onnxruntime_c_api.h>)
#include <onnxruntime/onnxruntime_c_api.h>
#define MOC_HAVE_ORT 1
#elif __has_include("onnxruntime_c_api.h")
#include "onnxruntime_c_api.h"
#define MOC_HAVE_ORT 1
#endif
#ifdef MOC_HAVE_ORT
static const OrtApi *g_ort;
static OrtEnv *g_ort_env;
static int g_ort_pools;                                                     /* môi trường có hồ luồng dùng chung */
static atomic_int g_ort_live;                                               /* số OrtSess còn sống, tính từ lúc tạo việc mở phiên trên luồng Lua: luồng làm việc không bao giờ thấy g_ort_env bị trả */
static int g_ort_mine;                                                      /* sessions this script has asked for (Lua thread only) */
static const int ORT_TYPE[TS_NTYPES] = {ONNX_TENSOR_ELEMENT_DATA_TYPE_INT32,ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT,ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT16,ONNX_TENSOR_ELEMENT_DATA_TYPE_DOUBLE,ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64,
    ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT8,ONNX_TENSOR_ELEMENT_DATA_TYPE_INT8,ONNX_TENSOR_ELEMENT_DATA_TYPE_BOOL,ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT16,ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT32,ONNX_TENSOR_ELEMENT_DATA_TYPE_INT16,ONNX_TENSOR_ELEMENT_DATA_TYPE_UINT64,ONNX_TENSOR_ELEMENT_DATA_TYPE_BFLOAT16};
static int ort_type(int onnx){ for(int i=0;i<TS_NTYPES;i++) if(ORT_TYPE[i]==onnx) return i; return -1; }

/* Đối tượng ORT tạm: GC giải phóng nếu lỗi Lua ném giữa chừng. */
typedef struct { void *p; void (*drop)(void *); } OrtBox;
static int ort_box_gc(lua_State *L){ OrtBox *b=(OrtBox*)lua_touserdata(L,1); if(b->p) b->drop(b->p); b->p=NULL; return 0; }
static OrtBox *ort_box(lua_State *L, void (*drop)(void *)){
    OrtBox *b=(OrtBox*)lua_newuserdatauv(L,sizeof *b,0); b->p=NULL; b->drop=drop;
    if(luaL_newmetatable(L,"moc.ort.box")){ lua_pushcfunction(L,ort_box_gc); lua_setfield(L,-2,"__gc"); }
    lua_setmetatable(L,-2); return b;
}
static void ort_drop_value(void *p){ g_ort->ReleaseValue((OrtValue*)p); }
static void ort_drop_info(void *p){ g_ort->ReleaseTypeInfo((OrtTypeInfo*)p); }
static void ort_drop_shape(void *p){ g_ort->ReleaseTensorTypeAndShapeInfo((OrtTensorTypeAndShapeInfo*)p); }
static void ort_drop_options(void *p){ g_ort->ReleaseSessionOptions((OrtSessionOptions*)p); }
static void ort_drop_meta(void *p){ g_ort->ReleaseModelMetadata((OrtModelMetadata*)p); }
typedef struct { char **p; int n; } OrtList;
static void ort_drop_list(void *p){ OrtList *l=(OrtList*)p; if(l->p){ OrtStatus *s=g_ort->ReleaseAvailableProviders(l->p,l->n); if(s) g_ort->ReleaseStatus(s); } free(l); }
static void ort_ok(lua_State *L, OrtStatus *s){ if(!s) return; lua_pushstring(L,g_ort->GetErrorMessage(s)); g_ort->ReleaseStatus(s); lua_error(L); }
static char *ort_text(OrtStatus *s){ if(!s) return NULL; char *t=strdup(g_ort->GetErrorMessage(s)); g_ort->ReleaseStatus(s); return t?t:strdup("lỗi"); }
static OrtAllocator *ort_alloc(lua_State *L){ OrtAllocator *a=NULL; ort_ok(L,g_ort->GetAllocatorWithDefaultOptions(&a)); return a; }
static void ort_push_string(lua_State *L, OrtAllocator *a, char *s){ OwnBox *b=ownbox_new(L); char *c=s?strdup(s):NULL; if(s) a->Free(a,s); b->p=c; if(c) lua_pushstring(L,c); else lua_pushliteral(L,""); lua_remove(L,-2); }

static void ort_open_env(lua_State *L, int level, const char *id, int pools, int intra, int inter){
    if(pools){
        OrtThreadingOptions *t=NULL; ort_ok(L,g_ort->CreateThreadingOptions(&t));
        OrtStatus *s=g_ort->SetGlobalIntraOpNumThreads(t,intra); if(!s) s=g_ort->SetGlobalInterOpNumThreads(t,inter);
        if(!s) s=g_ort->CreateEnvWithGlobalThreadPools((OrtLoggingLevel)level,id,t,&g_ort_env);
        g_ort->ReleaseThreadingOptions(t); ort_ok(L,s);
    } else ort_ok(L,g_ort->CreateEnv((OrtLoggingLevel)level,id,&g_ort_env));
    g_ort_pools=pools; OrtStatus *s=g_ort->DisableTelemetryEvents(g_ort_env); if(s) g_ort->ReleaseStatus(s);                      /* không gửi dữ liệu sử dụng */
}
static void ort_ready(lua_State *L){
    if(!g_ort) g_ort=OrtGetApiBase()->GetApi(ORT_API_VERSION);
    if(!g_ort) luaL_error(L,"onnxruntime: thư viện %s cũ hơn header (API %d)",OrtGetApiBase()->GetVersionString(),ORT_API_VERSION);
    if(!g_ort_env) ort_open_env(L,ORT_LOGGING_LEVEL_WARNING,"XtouchPR",0,0,0);
}
static void ort_teardown(void){ g_ort_mine=0; if(g_ort && g_ort_env && !atomic_load(&g_ort_live)){ g_ort->ReleaseEnv(g_ort_env); g_ort_env=NULL; g_ort_pools=0; } }                                /* configure() của script này không ảnh hưởng script sau */
static int l_ort_configure(lua_State *L){                                   /* (mức log, id, hồ luồng chung?, intra, inter) */
    int level=(int)luaL_checkinteger(L,1); const char *id=luaL_checkstring(L,2); int pools=lua_toboolean(L,3), a=(int)luaL_checkinteger(L,4), b=(int)luaL_checkinteger(L,5); ort_ready(L);
    /* What is left of the script before (an inference that was told to stop) ends on its own thread a moment later. */
    for(int i=0; !g_ort_mine && atomic_load(&g_ort_live) && i<1000 && !stop_now(); i++){ struct timespec t={0,5000000}; nanosleep(&t,NULL); }
    if(atomic_load(&g_ort_live)) return luaL_error(L,"onnxruntime.configure must be called before creating any session");
    if(level<0 || level>4) return luaL_error(L,"log_severity_level phải trong 0..4");
    g_ort->ReleaseEnv(g_ort_env); g_ort_env=NULL; ort_open_env(L,level,id,pools,a,b); lua_pushboolean(L,1); return 1;
}
static int l_ort_version(lua_State *L){ lua_pushstring(L,OrtGetApiBase()->GetVersionString()); return 1; }
static int l_ort_providers(lua_State *L){ ort_ready(L); OrtBox *b=ort_box(L,ort_drop_list); OrtList *l=(OrtList*)calloc(1,sizeof *l); if(!l) return luaL_error(L,"hết bộ nhớ"); b->p=l; ort_ok(L,g_ort->GetAvailableProviders(&l->p,&l->n)); lua_createtable(L,l->n,0); for(int i=0;i<l->n;i++){ lua_pushstring(L,l->p[i]); lua_rawseti(L,-2,i+1); } return 1; }

/* ---------- giá trị ---------- */
/* Lua -> OrtValue (hộp ở đỉnh stack). Nhận tensor, hoặc bảng {kind="string",shape,data} · {kind="sequence",…} · {kind="map",keys,values} · {kind="sparse",type,shape,values,indices}. */
static OrtValue *ort_in(lua_State *L, int idx, int depth){
    idx=lua_absindex(L,idx); luaL_checkstack(L,16,NULL); if(depth>8) luaL_error(L,"giá trị lồng quá sâu");
    OrtBox *b=ort_box(L,ort_drop_value); int top=lua_gettop(L); OrtValue *v=NULL; OrtAllocator *al=ort_alloc(L);
    if(tsr_test(L,idx)){
        Tsr *t=tsr_check(L,idx); void *d=NULL; ort_ok(L,g_ort->CreateTensorAsOrtValue(al,t->n,(size_t)t->rank,(ONNXTensorElementDataType)ORT_TYPE[t->type],&v)); b->p=v;
        ort_ok(L,g_ort->GetTensorMutableData(v,&d)); if(tsr_count(t)) tsr_pack(t,(unsigned char*)d); return v;
    }
    luaL_checktype(L,idx,LUA_TTABLE); lua_getfield(L,idx,"kind"); const char *k=luaL_checkstring(L,-1);
    if(!strcmp(k,"string")){
        int64_t n[TSR_DIMS], c=1; lua_getfield(L,idx,"shape"); int r=tsr_shape(L,lua_gettop(L),n,1); for(int i=0;i<r;i++) c*=n[i];
        lua_getfield(L,idx,"data"); luaL_checktype(L,-1,LUA_TTABLE); if((int64_t)lua_rawlen(L,-1)!=c) luaL_error(L,"tensor chuỗi thiếu dữ liệu");
        const char **s=(const char**)lua_newuserdatauv(L,sizeof *s*(size_t)(c+1),0); for(int64_t i=0;i<c;i++){ lua_rawgeti(L,-2,i+1); size_t len; const char *q=luaL_checklstring(L,-1,&len); if(strlen(q)!=len) luaL_error(L,"tensor chuỗi không nhận byte NUL"); s[i]=q; lua_pop(L,1); }
        ort_ok(L,g_ort->CreateTensorAsOrtValue(al,n,(size_t)r,ONNX_TENSOR_ELEMENT_DATA_TYPE_STRING,&v)); b->p=v; if(c) ort_ok(L,g_ort->FillStringTensor(v,s,(size_t)c));
    } else if(!strcmp(k,"sequence") || !strcmp(k,"map")){
        int map=*k=='m', n=map?2:(int)lua_rawlen(L,idx); if(!n) luaL_error(L,"sequence rỗng không truyền được: ORT không biết kiểu phần tử");
        if(n>65536) luaL_error(L,"sequence quá dài");
        const OrtValue **in=(const OrtValue**)lua_newuserdatauv(L,sizeof *in*(size_t)n,0); lua_newtable(L); int keep=lua_gettop(L);                    /* giữ các hộp con tới khi CreateValue chép xong */
        for(int i=0;i<n;i++){ if(map) lua_getfield(L,idx,i?"values":"keys"); else lua_rawgeti(L,idx,i+1); in[i]=ort_in(L,-1,depth+1); lua_rawseti(L,keep,i+1); lua_settop(L,keep); }
        ort_ok(L,g_ort->CreateValue(in,(size_t)n,map?ONNX_TYPE_MAP:ONNX_TYPE_SEQUENCE,&v)); b->p=v;
    } else if(!strcmp(k,"sparse")){
        int64_t n[TSR_DIMS]; lua_getfield(L,idx,"shape"); int r=tsr_shape(L,lua_gettop(L),n,1); lua_getfield(L,idx,"values"); Tsr *x=tsr_check(L,lua_gettop(L)); lua_getfield(L,idx,"indices"); Tsr *y=tsr_check(L,lua_gettop(L));
        if(y->type!=TS_I64 || !tsr_contig(x) || !tsr_contig(y)) luaL_error(L,"sparse tensor không hợp lệ");
        const OrtMemoryInfo *mi=NULL; int64_t nnz=tsr_count(x); ort_ok(L,g_ort->AllocatorGetInfo(al,&mi)); ort_ok(L,g_ort->CreateSparseTensorAsOrtValue(al,n,(size_t)r,(ONNXTensorElementDataType)ORT_TYPE[x->type],&v)); b->p=v;
        ort_ok(L,g_ort->FillSparseTensorCoo(v,mi,&nnz,1,tsr_data(x),(const int64_t*)(const void*)tsr_data(y),(size_t)tsr_count(y)));
    } else luaL_error(L,"giá trị '%s' không truyền vào mô hình được",k);
    lua_settop(L,top); return v;
}
static void ort_dims(lua_State *L, const OrtTensorTypeAndShapeInfo *i, int64_t *n, int *r, int *type){
    size_t c=0; ONNXTensorElementDataType t; ort_ok(L,g_ort->GetDimensionsCount(i,&c)); if(c>TSR_DIMS) luaL_error(L,"tensor %d chiều, tối đa %d",(int)c,TSR_DIMS);
    ort_ok(L,g_ort->GetDimensions(i,n,c)); ort_ok(L,g_ort->GetTensorElementType(i,&t)); *r=(int)c; *type=(int)t;
}
static void ort_out(lua_State *L, const OrtValue *v, int depth){             /* OrtValue -> tensor hoặc bảng có kind, ở đỉnh stack */
    enum ONNXType k; luaL_checkstack(L,16,NULL); if(depth>8) luaL_error(L,"giá trị lồng quá sâu");
    int base=lua_gettop(L), has=1; ort_ok(L,g_ort->HasValue(v,&has)); if(!has){ lua_createtable(L,0,1); lua_pushliteral(L,"optional"); lua_setfield(L,-2,"kind"); return; }
    ort_ok(L,g_ort->GetValueType(v,&k)); int64_t n[TSR_DIMS]; int r,type; OrtBox *b;
    if(k==ONNX_TYPE_OPTIONAL) k=ONNX_TYPE_TENSOR;
    if(k==ONNX_TYPE_TENSOR){
        b=ort_box(L,ort_drop_shape); OrtTensorTypeAndShapeInfo *i=NULL; ort_ok(L,g_ort->GetTensorTypeAndShape(v,&i)); b->p=i; ort_dims(L,i,n,&r,&type); int64_t c=1; for(int q=0;q<r;q++) c*=n[q];
        if(type==ONNX_TENSOR_ELEMENT_DATA_TYPE_STRING){
            size_t len=0; ort_ok(L,g_ort->GetStringTensorDataLength(v,&len)); char *s=(char*)lua_newuserdatauv(L,len+1,0); size_t *at=(size_t*)lua_newuserdatauv(L,sizeof *at*(size_t)(c+1),0); if(c) ort_ok(L,g_ort->GetStringTensorContent(v,s,len,at,(size_t)c)); at[c]=len;
            lua_createtable(L,0,3); lua_pushliteral(L,"string"); lua_setfield(L,-2,"kind"); lua_createtable(L,r,0); for(int q=0;q<r;q++){ lua_pushinteger(L,n[q]); lua_rawseti(L,-2,q+1); } lua_setfield(L,-2,"shape");
            lua_createtable(L,(int)c,0); for(int64_t q=0;q<c;q++){ lua_pushlstring(L,s+at[q],at[q+1]-at[q]); lua_rawseti(L,-2,q+1); } lua_setfield(L,-2,"data");
        } else {
            int t=ort_type(type); if(t<0) luaL_error(L,"kiểu phần tử ONNX %d không hỗ trợ",type);
            Tsr *o=tsr_push(L,t,r,n,1); void *d=NULL; ort_ok(L,g_ort->GetTensorMutableData((OrtValue*)(uintptr_t)v,&d)); if(c) memcpy(tsr_data(o),d,(size_t)c*(size_t)TSR_SIZE[t]);
        }
    } else if(k==ONNX_TYPE_SEQUENCE || k==ONNX_TYPE_MAP){
        size_t c=0; ort_ok(L,g_ort->GetValueCount(v,&c)); lua_createtable(L,(int)c,1); int at=lua_gettop(L); lua_pushstring(L,k==ONNX_TYPE_MAP?"map":"sequence"); lua_setfield(L,-2,"kind"); OrtAllocator *al=ort_alloc(L);
        for(size_t i=0;i<c;i++){ OrtBox *e=ort_box(L,ort_drop_value); OrtValue *x=NULL; ort_ok(L,g_ort->GetValue(v,(int)i,al,&x)); e->p=x; ort_out(L,x,depth+1); if(k==ONNX_TYPE_MAP) lua_setfield(L,at,i?"values":"keys"); else lua_rawseti(L,at,(lua_Integer)i+1); lua_settop(L,at); }
        return;
    } else if(k==ONNX_TYPE_SPARSETENSOR){
        enum OrtSparseFormat f; ort_ok(L,g_ort->GetSparseTensorFormat(v,&f)); if(f!=ORT_SPARSE_COO) luaL_error(L,"sparse tensor: chỉ hỗ trợ dạng COO");
        b=ort_box(L,ort_drop_shape); OrtTensorTypeAndShapeInfo *i=NULL; ort_ok(L,g_ort->GetTensorTypeAndShape(v,&i)); b->p=i; ort_dims(L,i,n,&r,&type); int t=ort_type(type); if(t<0) luaL_error(L,"kiểu phần tử ONNX %d không hỗ trợ",type);
        lua_createtable(L,0,4); int at=lua_gettop(L); lua_pushliteral(L,"sparse"); lua_setfield(L,-2,"kind"); lua_createtable(L,r,0); for(int q=0;q<r;q++){ lua_pushinteger(L,n[q]); lua_rawseti(L,-2,q+1); } lua_setfield(L,-2,"shape");
        OrtBox *e=ort_box(L,ort_drop_shape); OrtTensorTypeAndShapeInfo *j=NULL; ort_ok(L,g_ort->GetSparseTensorValuesTypeAndShape(v,&j)); e->p=j; size_t nnz=0, ni=0; ort_ok(L,g_ort->GetTensorShapeElementCount(j,&nnz)); const void *d=NULL; if(nnz) ort_ok(L,g_ort->GetSparseTensorValues(v,&d));
        int64_t c=(int64_t)nnz; Tsr *o=tsr_push(L,t,1,&c,1); if(nnz) memcpy(tsr_data(o),d,nnz*(size_t)TSR_SIZE[t]); lua_setfield(L,at,"values");
        d=NULL; if(nnz) ort_ok(L,g_ort->GetSparseTensorIndices(v,ORT_SPARSE_COO_INDICES,&ni,&d)); c=(int64_t)ni; o=tsr_push(L,TS_I64,1,&c,1); if(ni) memcpy(tsr_data(o),d,ni*8); lua_setfield(L,at,"indices"); lua_settop(L,at);
    } else luaL_error(L,"loại giá trị ONNX %d không hỗ trợ",(int)k);
    if(lua_gettop(L)>base+1){ lua_replace(L,base+1); lua_settop(L,base+1); }                         /* chỉ để lại kết quả; hộp tạm cho GC */
}

/* ---------- mô tả ---------- */
static void ort_info(lua_State *L, const OrtTypeInfo *t, int depth){
    static const char *const K[]={"unknown","tensor","sequence","map","opaque","sparse_tensor","optional"}; enum ONNXType k; if(depth>8) luaL_error(L,"kiểu lồng quá sâu");
    luaL_checkstack(L,12,NULL); ort_ok(L,g_ort->GetOnnxTypeFromTypeInfo(t,&k)); lua_createtable(L,0,8); int at=lua_gettop(L); lua_pushstring(L,K[k<=ONNX_TYPE_OPTIONAL?k:0]); lua_setfield(L,at,"onnx_type"); lua_pushboolean(L,k==ONNX_TYPE_SPARSETENSOR); lua_setfield(L,at,"is_sparse");
    if(k==ONNX_TYPE_TENSOR || k==ONNX_TYPE_SPARSETENSOR){
        const OrtTensorTypeAndShapeInfo *i=NULL; ort_ok(L,g_ort->CastTypeInfoToTensorInfo(t,&i)); if(!i) return;
        ONNXTensorElementDataType e; size_t r=0; ort_ok(L,g_ort->GetTensorElementType(i,&e)); ort_ok(L,g_ort->GetDimensionsCount(i,&r)); int ty=ort_type(e); lua_pushstring(L,e==ONNX_TENSOR_ELEMENT_DATA_TYPE_STRING?"string":ty>=0?TSR_NAME[ty]:"unknown"); lua_pushvalue(L,-1); lua_setfield(L,at,"data_type"); lua_setfield(L,at,"type");
        int64_t *n=(int64_t*)lua_newuserdatauv(L,sizeof *n*(r+1),0); const char **s=(const char**)lua_newuserdatauv(L,sizeof *s*(r+1),0); ort_ok(L,g_ort->GetDimensions(i,n,r)); ort_ok(L,g_ort->GetSymbolicDimensions(i,s,r));
        lua_createtable(L,(int)r,0); lua_createtable(L,(int)r,0); for(size_t q=0;q<r;q++){ lua_pushinteger(L,n[q]); lua_rawseti(L,-3,(lua_Integer)q+1); if(s[q] && *s[q]){ lua_pushstring(L,s[q]); lua_rawseti(L,-2,(lua_Integer)q+1); } }                      /* only dimensions that have a name */
        lua_setfield(L,at,"symbolic_shape"); lua_setfield(L,at,"shape");
#if ORT_API_VERSION >= 24
        lua_pushboolean(L,g_ort->TensorTypeAndShape_HasShape(i));
#else
        lua_pushboolean(L,r>0);                                              /* bản cũ không phân biệt được vô hướng với "không khai shape" */
#endif
        lua_setfield(L,at,"has_shape");
    } else if(k==ONNX_TYPE_MAP){
        const OrtMapTypeInfo *m=NULL; ort_ok(L,g_ort->CastTypeInfoToMapTypeInfo(t,&m)); ONNXTensorElementDataType e; if(!m) return; ort_ok(L,g_ort->GetMapKeyType(m,&e)); int ty=ort_type(e); lua_pushstring(L,e==ONNX_TENSOR_ELEMENT_DATA_TYPE_STRING?"string":ty>=0?TSR_NAME[ty]:"unknown"); lua_setfield(L,at,"key_type");
        OrtBox *b=ort_box(L,ort_drop_info); OrtTypeInfo *x=NULL; ort_ok(L,g_ort->GetMapValueType(m,&x)); b->p=x; ort_info(L,x,depth+1); lua_setfield(L,at,"value");
    } else if(k==ONNX_TYPE_SEQUENCE){
        const OrtSequenceTypeInfo *q=NULL; ort_ok(L,g_ort->CastTypeInfoToSequenceTypeInfo(t,&q)); if(!q) return; OrtBox *b=ort_box(L,ort_drop_info); OrtTypeInfo *x=NULL; ort_ok(L,g_ort->GetSequenceElementType(q,&x)); b->p=x; ort_info(L,x,depth+1); lua_setfield(L,at,"element");
    } else if(k==ONNX_TYPE_OPTIONAL){
        const OrtOptionalTypeInfo *q=NULL; ort_ok(L,g_ort->CastTypeInfoToOptionalTypeInfo(t,&q)); if(!q) return; OrtBox *b=ort_box(L,ort_drop_info); OrtTypeInfo *x=NULL; ort_ok(L,g_ort->GetOptionalContainedTypeInfo(q,&x)); b->p=x; ort_info(L,x,depth+1); lua_setfield(L,at,"element");
    }
    lua_settop(L,at);
}
typedef struct { atomic_int refs; OrtSession *s; } OrtSess;
typedef struct { atomic_int refs; OrtRunOptions *o; } OrtRun;
static void ort_sess_drop(OrtSess *p){ if(p && atomic_fetch_sub(&p->refs,1)==1){ if(p->s) g_ort->ReleaseSession(p->s); free(p); atomic_fetch_sub(&g_ort_live,1); } }
static void ort_run_drop(OrtRun *p){ if(p && atomic_fetch_sub(&p->refs,1)==1){ if(p->o) g_ort->ReleaseRunOptions(p->o); free(p); } }
static int ort_sess_gc(lua_State *L){ OrtSess **p=(OrtSess**)luaL_checkudata(L,1,"moc.ort.session"); OrtSess *s=*p; *p=NULL; ort_sess_drop(s); return 0; }
static int ort_run_gc(lua_State *L){ OrtRun **p=(OrtRun**)luaL_checkudata(L,1,"moc.ort.run"); OrtRun *s=*p; *p=NULL; ort_run_drop(s); return 0; }
static OrtSess *ort_sess(lua_State *L, int idx){ OrtSess *p=*(OrtSess**)luaL_checkudata(L,idx,"moc.ort.session"); if(!p) luaL_error(L,"session đã đóng"); return p; }
static OrtRun *ort_runopt(lua_State *L, int idx){ OrtRun *p=*(OrtRun**)luaL_checkudata(L,idx,"moc.ort.run"); if(!p) luaL_error(L,"run_options đã đóng"); return p; }
static void *ort_ud(lua_State *L, const char *mt, lua_CFunction gc){ void **p=(void**)lua_newuserdatauv(L,sizeof *p,0); *p=NULL; if(luaL_newmetatable(L,mt)){ lua_pushcfunction(L,gc); lua_setfield(L,-2,"__gc"); lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable"); } lua_setmetatable(L,-2); return p; }
static int l_ort_features(lua_State *L){                                    /* (phiên, 0 vào · 1 ra · 2 initializer ghi đè được) -> {{name=…, …}, …} */
    OrtSession *s=ort_sess(L,1)->s; int side=(int)luaL_checkinteger(L,2); size_t n=0; OrtAllocator *al=ort_alloc(L);
    ort_ok(L,side==0?g_ort->SessionGetInputCount(s,&n):side==1?g_ort->SessionGetOutputCount(s,&n):g_ort->SessionGetOverridableInitializerCount(s,&n)); lua_createtable(L,(int)n,0); int at=lua_gettop(L);
    for(size_t i=0;i<n;i++){
        OrtBox *b=ort_box(L,ort_drop_info); OrtTypeInfo *t=NULL; ort_ok(L,side==0?g_ort->SessionGetInputTypeInfo(s,i,&t):side==1?g_ort->SessionGetOutputTypeInfo(s,i,&t):g_ort->SessionGetOverridableInitializerTypeInfo(s,i,&t)); b->p=t; ort_info(L,t,0);
        char *name=NULL; ort_ok(L,side==0?g_ort->SessionGetInputName(s,i,al,&name):side==1?g_ort->SessionGetOutputName(s,i,al,&name):g_ort->SessionGetOverridableInitializerName(s,i,al,&name)); ort_push_string(L,al,name); lua_setfield(L,-2,"name"); lua_rawseti(L,at,(lua_Integer)i+1); lua_settop(L,at);
    }
    return 1;
}
typedef struct { OrtAllocator *al; char **k; int64_t n; } OrtKeys;
static void ort_drop_keys(void *p){ OrtKeys *q=(OrtKeys*)p; if(q->k){ for(int64_t i=0;i<q->n;i++) q->al->Free(q->al,q->k[i]); q->al->Free(q->al,q->k); } free(q); }
static int l_ort_metadata(lua_State *L){
    OrtSession *s=ort_sess(L,1)->s; OrtAllocator *al=ort_alloc(L); OrtBox *b=ort_box(L,ort_drop_meta); OrtModelMetadata *m=NULL; ort_ok(L,g_ort->SessionGetModelMetadata(s,&m)); b->p=m; lua_newtable(L); int at=lua_gettop(L); char *c;
#define ORT_META(f,k) c=NULL; ort_ok(L,g_ort->f(m,al,&c)); ort_push_string(L,al,c); lua_setfield(L,at,k);
    ORT_META(ModelMetadataGetProducerName,"producer_name") ORT_META(ModelMetadataGetGraphName,"graph_name") ORT_META(ModelMetadataGetDomain,"domain") ORT_META(ModelMetadataGetDescription,"description") ORT_META(ModelMetadataGetGraphDescription,"graph_description")
#undef ORT_META
    int64_t v=0, n=0; ort_ok(L,g_ort->ModelMetadataGetVersion(m,&v)); lua_pushinteger(L,v); lua_setfield(L,at,"version"); lua_newtable(L); int c0=lua_gettop(L); OrtBox *kb=ort_box(L,ort_drop_keys); OrtKeys *q=(OrtKeys*)calloc(1,sizeof *q); if(!q) return luaL_error(L,"hết bộ nhớ"); q->al=al; kb->p=q; ort_ok(L,g_ort->ModelMetadataGetCustomMetadataMapKeys(m,al,&q->k,&n)); q->n=n;
    for(int64_t i=0;i<n;i++){ char *x=NULL; OrtStatus *e=g_ort->ModelMetadataLookupCustomMetadataMap(m,al,q->k[i],&x); if(e) g_ort->ReleaseStatus(e); ort_push_string(L,al,x); lua_setfield(L,c0,q->k[i]); }
    lua_settop(L,c0); lua_setfield(L,at,"custom_metadata"); return 1;
}
static int l_ort_memory(lua_State *L){                                      /* (phiên, 0 vào · 1 ra) -> mảng mô tả vùng nhớ, theo thứ tự đầu vào/ra */
#if ORT_API_VERSION >= 23
    OrtSession *s=ort_sess(L,1)->s; int out=(int)luaL_checkinteger(L,2); size_t n=0; ort_ok(L,out?g_ort->SessionGetOutputCount(s,&n):g_ort->SessionGetInputCount(s,&n)); const OrtMemoryInfo **m=(const OrtMemoryInfo**)lua_newuserdatauv(L,sizeof *m*(n+1),0);
    ort_ok(L,out?g_ort->SessionGetMemoryInfoForOutputs(s,m,n):g_ort->SessionGetMemoryInfoForInputs(s,m,n)); lua_createtable(L,(int)n,0);
    for(size_t i=0;i<n;i++){
        const char *name=""; int id=0; OrtMemType mt=OrtMemTypeDefault; OrtAllocatorType at=OrtInvalidAllocator; OrtMemoryInfoDeviceType d; if(!m[i]){ lua_newtable(L); lua_rawseti(L,-2,(lua_Integer)i+1); continue; }
        ort_ok(L,g_ort->MemoryInfoGetName(m[i],&name)); ort_ok(L,g_ort->MemoryInfoGetId(m[i],&id)); ort_ok(L,g_ort->MemoryInfoGetMemType(m[i],&mt)); ort_ok(L,g_ort->MemoryInfoGetType(m[i],&at)); g_ort->MemoryInfoGetDeviceType(m[i],&d); lua_createtable(L,0,7);
        lua_pushstring(L,name); lua_setfield(L,-2,"name"); lua_pushinteger(L,id); lua_setfield(L,-2,"id"); lua_pushstring(L,mt==OrtMemTypeCPUInput?"cpu_input":mt==OrtMemTypeCPUOutput?"cpu_output":"default"); lua_setfield(L,-2,"mem_type"); lua_pushstring(L,at==OrtArenaAllocator?"arena":at==OrtDeviceAllocator?"device":"invalid"); lua_setfield(L,-2,"allocator_type"); lua_pushstring(L,d==OrtMemoryInfoDeviceType_CPU?"cpu":d==OrtMemoryInfoDeviceType_GPU?"gpu":d==OrtMemoryInfoDeviceType_NPU?"npu":"unknown"); lua_setfield(L,-2,"device_type");
        lua_pushinteger(L,g_ort->MemoryInfoGetDeviceMemType(m[i])); lua_setfield(L,-2,"device_mem_type"); lua_pushinteger(L,g_ort->MemoryInfoGetVendorId(m[i])); lua_setfield(L,-2,"vendor_id"); lua_rawseti(L,-2,(lua_Integer)i+1);
    }
    return 1;
#else
    return luaL_error(L,"cần ONNX Runtime 1.23 trở lên");
#endif
}
static int l_ort_profiling(lua_State *L){                                   /* (phiên, chỉ lấy mốc bắt đầu?) */
    OrtSession *s=ort_sess(L,1)->s; if(lua_toboolean(L,2)){ uint64_t t=0; ort_ok(L,g_ort->SessionGetProfilingStartTimeNs(s,&t)); lua_pushinteger(L,(lua_Integer)t); return 1; }
    OrtAllocator *al=ort_alloc(L); char *p=NULL; ort_ok(L,g_ort->SessionEndProfiling(s,al,&p)); ort_push_string(L,al,p); return 1;
}
static int l_ort_dynamic(lua_State *L){                                     /* (phiên, {{khoá, giá trị}, …}) */
#if ORT_API_VERSION >= 20
    OrtSession *s=ort_sess(L,1)->s; luaL_checktype(L,2,LUA_TTABLE); size_t n=lua_rawlen(L,2); const char **k=(const char**)lua_newuserdatauv(L,sizeof *k*2*(n+1),0), **v=k+n+1; luaL_checkstack(L,(int)(3*n+4),"quá nhiều tuỳ chọn");
    for(size_t i=0;i<n;i++){ lua_rawgeti(L,2,(lua_Integer)i+1); lua_rawgeti(L,-1,1); k[i]=luaL_checkstring(L,-1); lua_rawgeti(L,-2,2); v[i]=luaL_checkstring(L,-1); }                  /* chuỗi còn trên stack */
    ort_ok(L,g_ort->SetEpDynamicOptions(s,k,v,n)); lua_pushboolean(L,1); return 1;
#else
    return luaL_error(L,"cần ONNX Runtime 1.20 trở lên");
#endif
}

/* ---------- mở phiên, suy luận ---------- */
typedef struct { NetJob base; int op, nin, nout, wanted; char *path, *err; void *bytes; size_t nbytes; OrtSessionOptions *opt; OrtSess *sess; OrtRun *run; char **names; OrtValue **in, **out; } OrtJob;   /* names: nin tên vào rồi nout tên ra */
static void ort_job_destroy(NetJob *base){
    OrtJob *j=(OrtJob*)base; free(j->path); free(j->err); free(j->bytes); if(j->opt) g_ort->ReleaseSessionOptions(j->opt);
    if(j->names) for(int i=0;i<j->wanted;i++) free(j->names[i]);
    free(j->names); if(j->in) for(int i=0;i<j->nin;i++) if(j->in[i]) g_ort->ReleaseValue(j->in[i]);
    if(j->out) for(int i=0;i<j->nout;i++) if(j->out[i]) g_ort->ReleaseValue(j->out[i]);
    free(j->in); free(j->out); ort_run_drop(j->run); ort_sess_drop(j->sess);
}
static void ort_job_abort(NetJob *base){ OrtJob *j=(OrtJob*)base; if(j->op==2 && j->run){ OrtStatus *s=g_ort->RunOptionsSetTerminate(j->run->o); if(s) g_ort->ReleaseStatus(s); } }
static void ort_job_work(NetJob *base){
    OrtJob *j=(OrtJob*)base; if(net_cancelled(base)) return;
    if(j->op==1){
        char pm[MOC_PATH_MAX];
        j->err=ort_text(j->bytes?g_ort->CreateSessionFromArray(g_ort_env,j->bytes,j->nbytes,j->opt,&j->sess->s):g_ort->CreateSession(g_ort_env,moc_fs_readable(j->path,pm),j->opt,&j->sess->s));
    } else j->err=ort_text(g_ort->Run(j->sess->s,j->run->o,(const char*const*)j->names,(const OrtValue*const*)j->in,(size_t)j->nin,(const char*const*)(j->names+j->nin),(size_t)j->nout,j->out));
}
static OrtJob *ort_job(lua_State *L, int op){ OrtJob *j=(OrtJob*)net_new(L,sizeof *j); j->base.destroy=ort_job_destroy; j->base.abort=ort_job_abort; j->op=op; return j; }
static lua_Integer ort_int(lua_State *L, int idx, const char *k, lua_Integer def){ lua_getfield(L,idx,k); lua_Integer v=lua_isnil(L,-1)?def:lua_type(L,-1)==LUA_TBOOLEAN?lua_toboolean(L,-1):luaL_checkinteger(L,-1); lua_pop(L,1); return v; }
static const char *ort_str(lua_State *L, int idx, const char *k){ lua_getfield(L,idx,k); const char *s=lua_isnil(L,-1)?NULL:luaL_checkstring(L,-1); lua_pop(L,1); return s; }          /* chuỗi còn trong bảng */
static int l_ort_open(lua_State *L){                                        /* (đường dẫn | nil, byte | nil, tuỳ chọn đã chuẩn hoá) */
    ort_ready(L); luaL_checktype(L,3,LUA_TTABLE); lua_settop(L,3); OrtBox *b=ort_box(L,ort_drop_options); OrtSessionOptions *o=NULL; ort_ok(L,g_ort->CreateSessionOptions(&o)); b->p=o; const char *s; lua_Integer v;
    if((v=ort_int(L,3,"intra",-1))>=0) ort_ok(L,g_ort->SetIntraOpNumThreads(o,(int)v));
    if((v=ort_int(L,3,"inter",-1))>=0) ort_ok(L,g_ort->SetInterOpNumThreads(o,(int)v));
    if((s=ort_str(L,3,"log_id"))) ort_ok(L,g_ort->SetSessionLogId(o,s));
    if((v=ort_int(L,3,"severity",-1))>=0) ort_ok(L,g_ort->SetSessionLogSeverityLevel(o,(int)v));
    if((v=ort_int(L,3,"verbosity",-1))>=0) ort_ok(L,g_ort->SetSessionLogVerbosityLevel(o,(int)v));
    if((s=ort_str(L,3,"optimized"))) ort_ok(L,g_ort->SetOptimizedModelFilePath(o,s));
    if((s=ort_str(L,3,"profile"))) ort_ok(L,g_ort->EnableProfiling(o,s));
    if((v=ort_int(L,3,"level",-1))>=0) ort_ok(L,g_ort->SetSessionGraphOptimizationLevel(o,(GraphOptimizationLevel)v));
    if((v=ort_int(L,3,"parallel",-1))>=0) ort_ok(L,g_ort->SetSessionExecutionMode(o,v?ORT_PARALLEL:ORT_SEQUENTIAL));
    if((v=ort_int(L,3,"deterministic",-1))>=0) ort_ok(L,g_ort->SetDeterministicCompute(o,v!=0));
    if((v=ort_int(L,3,"arena",-1))>=0) ort_ok(L,v?g_ort->EnableCpuMemArena(o):g_ort->DisableCpuMemArena(o));
    if((v=ort_int(L,3,"pattern",-1))>=0) ort_ok(L,v?g_ort->EnableMemPattern(o):g_ort->DisableMemPattern(o));
    if(g_ort_pools || ort_int(L,3,"shared",0)) ort_ok(L,g_ort->DisablePerSessionThreads(o));
    lua_getfield(L,3,"dims"); if(lua_istable(L,-1)) for(lua_Integer i=1,n=(lua_Integer)lua_rawlen(L,-1);i<=n;i++){ lua_rawgeti(L,-1,i); int t=lua_gettop(L); lua_rawgeti(L,t,1); int name=lua_toboolean(L,-1); lua_rawgeti(L,t,2); const char *k=luaL_checkstring(L,-1); lua_rawgeti(L,t,3); int64_t d=luaL_checkinteger(L,-1); ort_ok(L,name?g_ort->AddFreeDimensionOverrideByName(o,k,d):g_ort->AddFreeDimensionOverride(o,k,d)); lua_settop(L,t-1); }
    lua_pop(L,1);
    lua_getfield(L,3,"config"); if(lua_istable(L,-1)){ lua_pushnil(L); while(lua_next(L,-2)){ if(lua_type(L,-2)!=LUA_TSTRING || lua_type(L,-1)!=LUA_TSTRING) return luaL_error(L,"config_entries phải là chuỗi -> chuỗi"); ort_ok(L,g_ort->AddSessionConfigEntry(o,lua_tostring(L,-2),lua_tostring(L,-1))); lua_pop(L,1); } } lua_pop(L,1);
    lua_getfield(L,3,"providers"); if(lua_istable(L,-1)) for(lua_Integer i=1,n=(lua_Integer)lua_rawlen(L,-1);i<=n;i++){
        lua_rawgeti(L,-1,i); if(!strcmp(luaL_checkstring(L,-1),"coreml")){
            lua_getfield(L,3,"coreml"); const char *k[8], *w[8]; size_t c=0; int t=lua_gettop(L); lua_pushnil(L); while(c<8 && lua_next(L,t)){ k[c]=luaL_checkstring(L,-2); w[c++]=luaL_checkstring(L,-1); lua_pop(L,1); }
            OrtStatus *e=g_ort->SessionOptionsAppendExecutionProvider(o,"CoreML",k,w,c); if(e){ if(ort_int(L,3,"fallback",1)) g_ort->ReleaseStatus(e); else ort_ok(L,e); } lua_settop(L,t-1); }
        lua_pop(L,1); }
    lua_pop(L,1);                                                            /* CPU luôn có sẵn ở cuối danh sách */
    OrtJob *j=ort_job(L,1); j->opt=o; b->p=NULL; if(!(j->sess=(OrtSess*)calloc(1,sizeof *j->sess))) return luaL_error(L,"hết bộ nhớ");
    atomic_init(&j->sess->refs,1); atomic_fetch_add(&g_ort_live,1); g_ort_mine++;
    if(lua_isstring(L,2)){ size_t n; const char *d=lua_tolstring(L,2,&n); if(!(j->bytes=malloc(n?n:1))) return luaL_error(L,"hết bộ nhớ"); memcpy(j->bytes,d,n); j->nbytes=n; } else j->path=ml_dup(L,luaL_checkstring(L,1));
    return net_start(L,&j->base,ort_job_work);
}
static int l_ort_run(lua_State *L){                                         /* (phiên, {{tên, giá trị}, …}, {tên ra…}, run_options | nil) */
    OrtSess *s=ort_sess(L,1); luaL_checktype(L,2,LUA_TTABLE); luaL_checktype(L,3,LUA_TTABLE); lua_settop(L,4); int ni=(int)lua_rawlen(L,2), no=(int)lua_rawlen(L,3); if(ni>4096 || no>4096 || no<1) return luaL_error(L,"số đầu vào/ra không hợp lệ");
    OrtRun *r=lua_isnil(L,4)?NULL:ort_runopt(L,4); OrtJob *j=ort_job(L,2); int job=lua_gettop(L); atomic_fetch_add(&s->refs,1); j->sess=s; j->nin=ni; j->nout=no;
    if(r){ atomic_fetch_add(&r->refs,1); j->run=r; } else { if(!(j->run=(OrtRun*)calloc(1,sizeof *j->run))) return luaL_error(L,"hết bộ nhớ"); atomic_init(&j->run->refs,1); ort_ok(L,g_ort->CreateRunOptions(&j->run->o)); }
    j->names=(char**)calloc((size_t)(ni+no)+1,sizeof *j->names); j->in=(OrtValue**)calloc((size_t)ni+1,sizeof *j->in); j->out=(OrtValue**)calloc((size_t)no,sizeof *j->out); if(!j->names || !j->in || !j->out) return luaL_error(L,"hết bộ nhớ");
    for(int i=0;i<ni;i++){ lua_rawgeti(L,2,i+1); lua_rawgeti(L,-1,1); j->names[i]=ml_dup(L,luaL_checkstring(L,-1)); j->wanted++; lua_rawgeti(L,-2,2); ort_in(L,-1,0); OrtBox *b=(OrtBox*)lua_touserdata(L,-1); j->in[i]=(OrtValue*)b->p; b->p=NULL; lua_settop(L,job); }
    for(int i=0;i<no;i++){ lua_rawgeti(L,3,i+1); j->names[ni+i]=ml_dup(L,luaL_checkstring(L,-1)); j->wanted++; lua_pop(L,1); }
    return net_start(L,&j->base,ort_job_work);
}
static int l_ort_result(lua_State *L){                                      /* job xong -> phiên | {giá trị, …} | nil, lý do */
    NetJob *base=net_check(L,1); luaL_argcheck(L,base->destroy==ort_job_destroy && net_finished(base),1,"chưa xong"); OrtJob *j=(OrtJob*)base;
    if(j->err || (j->op==1 && !j->sess->s)){ lua_pushnil(L); lua_pushstring(L,j->err?j->err:"đã huỷ"); return 2; }
    if(j->op==1){ OrtSess **p=(OrtSess**)ort_ud(L,"moc.ort.session",ort_sess_gc); *p=j->sess; j->sess=NULL; return 1; }
    lua_createtable(L,j->nout,0); for(int i=0;i<j->nout;i++){ if(j->out[i]) ort_out(L,j->out[i],0); else lua_pushboolean(L,0); lua_rawseti(L,-2,i+1); if(j->out[i]){ g_ort->ReleaseValue(j->out[i]); j->out[i]=NULL; } }
    return 1;
}
static int l_ort_run_options(lua_State *L){ ort_ready(L); OrtRun **p=(OrtRun**)ort_ud(L,"moc.ort.run",ort_run_gc); OrtRun *r=(OrtRun*)calloc(1,sizeof *r); if(!r) return luaL_error(L,"hết bộ nhớ"); atomic_init(&r->refs,1); *p=r; ort_ok(L,g_ort->CreateRunOptions(&r->o)); return 1; }
static int l_ort_run_set(lua_State *L){                                     /* (run_options, "tag" | "severity" | "verbosity" | "terminate", giá trị) */
    static const char *const K[]={"tag","severity","verbosity","terminate",NULL}; OrtRunOptions *o=ort_runopt(L,1)->o;
    switch(luaL_checkoption(L,2,NULL,K)){ case 0: ort_ok(L,g_ort->RunOptionsSetRunTag(o,luaL_checkstring(L,3))); break; case 1: ort_ok(L,g_ort->RunOptionsSetRunLogSeverityLevel(o,(int)luaL_checkinteger(L,3))); break; case 2: ort_ok(L,g_ort->RunOptionsSetRunLogVerbosityLevel(o,(int)luaL_checkinteger(L,3))); break; default: ort_ok(L,lua_toboolean(L,3)?g_ort->RunOptionsSetTerminate(o):g_ort->RunOptionsUnsetTerminate(o)); }
    lua_pushboolean(L,1); return 1;
}
static int l_ort_close(lua_State *L){ return ort_sess_gc(L); }
static const luaL_Reg ORT_FNS[]={{"configure",l_ort_configure},{"version",l_ort_version},{"providers",l_ort_providers},{"open",l_ort_open},{"run",l_ort_run},{"result",l_ort_result},{"features",l_ort_features},{"metadata",l_ort_metadata},{"memory",l_ort_memory},{"profiling",l_ort_profiling},{"dynamic",l_ort_dynamic},{"run_options",l_ort_run_options},{"run_set",l_ort_run_set},{"close",l_ort_close},{NULL,NULL}};
const char *moc_ort_version(void){ return OrtGetApiBase()->GetVersionString(); }
#else
static void ort_teardown(void){}
const char *moc_ort_version(void){ return NULL; }
#endif

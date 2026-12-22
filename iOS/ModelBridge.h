// Included once by AutoBridge.c, sau NetJob và TensorCore.h. Nối coreml.* với iOS/CoreMLHost.swift: mỗi lời gọi chạy trên luồng riêng,
// script chờ bằng sys.msleep nên Dừng và tác vụ khác vẫn hoạt động. Dữ liệu vào được chép trước khi rời luồng Lua; dữ liệu ra do luồng làm việc giữ tới khi Lua nhận.
extern int moc_host_ml_compile(const char *path, char **out, char **err) __attribute__((weak));
extern int64_t moc_host_ml_open(const char *path, const char *units, int vision, int crop, char **err) __attribute__((weak));      /* tay cầm > 0, 0 = lỗi */
extern int moc_host_ml_info(int64_t model, char **json) __attribute__((weak));
extern int moc_host_ml_predict(int64_t model, int cpu_only, int items, const int *counts, const MocFeature *const *features, void *sink, char **err) __attribute__((weak));
extern void moc_host_ml_close(int64_t model) __attribute__((weak));

#define ML_MT "moc.model"
typedef struct { int64_t id; } MlModel;
typedef struct { MocFeature f; int item; } MlOut;
typedef struct {
    NetJob base; int op, vision, crop, cpu, items, nin, nout, cout, oom; int64_t model; size_t bytes;                              /* op: 1 biên dịch, 2 mở, 3 suy luận */
    char *path, *units, *text, *err; int *counts; MocFeature *in; const MocFeature **lists; MlOut *out;
} MlJob;
static void ml_feature_free(MocFeature *f){ free((void*)(uintptr_t)f->name); free((void*)(uintptr_t)f->text); free((void*)(uintptr_t)f->data); free((void*)(uintptr_t)f->shape); }
static void ml_destroy(NetJob *base){
    MlJob *j=(MlJob*)base; free(j->path); free(j->units); free(j->text); free(j->err); free(j->counts); free(j->lists);
    for(int i=0;i<j->nin;i++) ml_feature_free(&j->in[i]);
    for(int i=0;i<j->nout;i++) ml_feature_free(&j->out[i].f);
    free(j->in); free(j->out); if(j->op==2 && j->model>0 && moc_host_ml_close) moc_host_ml_close(j->model);                        /* mở xong mà script đã dừng: không để sót mô hình */
}
static void ml_worker(NetJob *base){
    MlJob *j=(MlJob*)base; if(net_cancelled(base)) return;
    if(j->op==1){ if(moc_host_ml_compile(j->path,&j->text,&j->err) && !j->err) j->err=strdup("không biên dịch được mô hình"); }
    else if(j->op==2) j->model=moc_host_ml_open(j->path,j->units,j->vision,j->crop,&j->err);
    else if(moc_host_ml_predict(j->model,j->cpu,j->items,j->counts,j->lists,j,&j->err) && !j->err) j->err=strdup("suy luận thất bại");
    if(j->oom && !j->err) j->err=strdup("hết bộ nhớ cho kết quả");
}
/* Host gọi trên luồng làm việc, mỗi kết quả một lần. strides (theo phần tử) chỉ cho tensor; NULL = liền mạch. */
void moc_ml_emit(void *sink, int item, const MocFeature *f, const int64_t *strides){
    MlJob *j=(MlJob*)sink; if(!j || j->oom || item<0 || item>=j->items) return;
    if(j->nout==j->cout){ int c=j->cout?2*j->cout:8; MlOut *o=(MlOut*)realloc(j->out,sizeof *o*(size_t)c); if(!o){ j->oom=1; return; } j->out=o; j->cout=c; }
    MlOut *o=&j->out[j->nout]; memset(o,0,sizeof *o); o->item=item; o->f=*f; o->f.name=o->f.text=NULL; o->f.data=NULL; o->f.shape=NULL; j->nout++;
    if(!(o->f.name=strdup(f->name?f->name:"")) || (f->text && !(o->f.text=strdup(f->text)))){ j->oom=1; return; }
    if(f->kind==MOC_ML_TENSOR){
        int64_t c=1; if(f->rank<1 || f->rank>TSR_DIMS || f->type<0 || f->type>=TS_NTYPES){ j->oom=1; return; }
        for(int i=0;i<f->rank;i++){ if(f->shape[i]<0 || (f->shape[i] && c>(int64_t)TSR_BUDGET/f->shape[i])){ j->oom=1; return; } c*=f->shape[i]; }
        size_t z=(size_t)TSR_SIZE[f->type], n=(size_t)c*z; if(n>TSR_BUDGET || j->bytes+n>TSR_BUDGET){ j->oom=1; return; }
        int64_t *s=(int64_t*)malloc(sizeof(int64_t)*TSR_DIMS); unsigned char *d=(unsigned char*)malloc(n?n:1); o->f.shape=s; o->f.data=d; if(!s || !d){ j->oom=1; return; }
        memcpy(s,f->shape,sizeof(int64_t)*(size_t)f->rank); j->bytes+=n; o->f.count=c;
        Tsr t; memset(&t,0,sizeof t); t.type=f->type; t.rank=f->rank; int64_t k=1; for(int i=f->rank-1;i>=0;i--){ t.n[i]=f->shape[i]; t.st[i]=strides?strides[i]:k; k*=t.n[i]; }
        if(!c) return;
        TsrIt it; memset(&it,0,sizeof it); it.t=&t; it.p=(const unsigned char*)f->data; it.n=t.n[t.rank-1]; it.step=t.st[t.rank-1]*(int64_t)z;                /* CoreML có thể trả mảng có khoảng đệm giữa các hàng */
        for(it.left=c/it.n;it.left;tsr_next(&it)) for(int64_t q=0;q<it.n;q++,d+=z) memcpy(d,it.p+q*it.step,z);
    } else if(f->kind==MOC_ML_IMAGE){
        if(f->width<1 || f->height<1 || (uint64_t)f->width*(uint64_t)f->height*4>IMG_MAX_BYTES){ j->oom=1; return; }
        size_t n=(size_t)f->width*(size_t)f->height*4; if(j->bytes+n>TSR_BUDGET){ j->oom=1; return; }                                            /* ngân sách chung với tensor: cả batch nằm trong bộ nhớ tới khi Lua nhận */
        j->bytes+=n; unsigned char *d=(unsigned char*)malloc(n); o->f.data=d; if(!d){ j->oom=1; return; } memcpy(d,f->data,n);
    }
}
static MlJob *ml_job(lua_State *L, int op){ MlJob *j=(MlJob*)net_new(L,sizeof *j); j->base.destroy=ml_destroy; j->op=op; return j; }
static char *ml_dup(lua_State *L, const char *s){ char *d=strdup(s); if(!d) luaL_error(L,"hết bộ nhớ"); return d; }
static char *ml_text(lua_State *L, int idx){ size_t n; const char *s=luaL_checklstring(L,idx,&n); if(memchr(s,0,n)) luaL_error(L,"chuỗi có byte NUL không truyền cho CoreML được"); return ml_dup(L,s); }
static int ml_missing(lua_State *L){ lua_pushnil(L); lua_pushliteral(L,"CoreML chỉ có trên iOS"); return 2; }
static int l_ml_compile(lua_State *L){ if(!moc_host_ml_compile) return ml_missing(L); MlJob *j=ml_job(L,1); j->path=ml_text(L,1); return net_start(L,&j->base,ml_worker); }
static int l_ml_open(lua_State *L){                                         /* (đường dẫn, đơn vị tính, vision?, kiểu cắt ảnh) */
    if(!moc_host_ml_open) return ml_missing(L);
    int v=lua_toboolean(L,3), c=(int)luaL_optinteger(L,4,-1); MlJob *j=ml_job(L,2); j->path=ml_text(L,1); j->units=ml_text(L,2); j->vision=v; j->crop=c; return net_start(L,&j->base,ml_worker);
}
static MlModel *ml_model(lua_State *L, int idx){ MlModel *m=(MlModel*)luaL_checkudata(L,idx,ML_MT); if(!m->id) luaL_error(L,"mô hình đã đóng"); return m; }
static int ml_gc(lua_State *L){ MlModel *m=(MlModel*)luaL_checkudata(L,1,ML_MT); if(m->id && moc_host_ml_close) moc_host_ml_close(m->id); m->id=0; return 0; }
static void ml_input(lua_State *L, MlJob *j, int at){                       /* {tên, giá trị[, "dictionary"]} ở đỉnh */
    MocFeature *f=&j->in[at]; lua_rawgeti(L,-1,1); f->name=ml_text(L,-1); lua_rawgeti(L,-2,2); int v=lua_gettop(L);
    if(tsr_test(L,v)){
        Tsr *t=tsr_check(L,v); static const int OK[]={TS_I32,TS_F32,TS_F16,TS_F64}; int ty=TS_F32; for(int i=0;i<4;i++) if(t->type==OK[i]) ty=t->type;
        if(!tsr_float(t->type)) ty=TS_I32;                          /* MLMultiArray chỉ có 4 kiểu */
        int64_t c=tsr_count(t); size_t n=(size_t)c*(size_t)TSR_SIZE[ty]; if(j->bytes+n>TSR_BUDGET) luaL_error(L,"dữ liệu vào quá lớn"); j->bytes+=n;
        int64_t *s=(int64_t*)malloc(sizeof(int64_t)*TSR_DIMS); f->shape=s; unsigned char *d=(unsigned char*)malloc(n?n:1); f->data=d; if(!s || !d) luaL_error(L,"hết bộ nhớ");
        memcpy(s,t->n,sizeof t->n); f->kind=MOC_ML_TENSOR; f->type=ty; f->rank=t->rank; f->count=c;
        if(ty==t->type) tsr_pack(t,d); else for(TsrIt it=tsr_it(t);it.left;tsr_next(&it)) for(int64_t k=0;k<it.n;k++,d+=4) tsr_save(d,ty,tsr_load(it.p+k*it.step,t->type));
    } else if(luaL_testudata(L,v,IMG_MT)){
        Img *im=check_img(L,v); if(!im->rgba) luaL_error(L,"ảnh đã giải phóng"); size_t n=(size_t)im->w*(size_t)im->h*4; if(j->bytes+n>TSR_BUDGET) luaL_error(L,"dữ liệu vào quá lớn"); j->bytes+=n;
        unsigned char *d=(unsigned char*)malloc(n); f->data=d; if(!d) luaL_error(L,"hết bộ nhớ"); memcpy(d,im->rgba,n);
        if(im->premul) for(size_t i=0;i<n;i+=4){ unsigned a=d[i+3]; if(a && a<255) for(int c=0;c<3;c++){ unsigned q=(d[i+c]*255u+a/2)/a; d[i+c]=(unsigned char)(q>255?255:q); } }
        f->kind=MOC_ML_IMAGE; f->width=im->w; f->height=im->h;
    } else if(lua_type(L,v)==LUA_TBOOLEAN){ f->kind=MOC_ML_INT; f->integer=lua_toboolean(L,v); f->number=(double)f->integer; }
    else if(lua_isinteger(L,v)){ f->kind=MOC_ML_INT; f->integer=lua_tointeger(L,v); f->number=(double)f->integer; }
    else if(lua_type(L,v)==LUA_TNUMBER){ f->kind=MOC_ML_DOUBLE; f->number=lua_tonumber(L,v); }
    else if(lua_type(L,v)==LUA_TSTRING){ lua_rawgeti(L,v-2,3); f->kind=lua_toboolean(L,-1)?MOC_ML_DICT:MOC_ML_STRING; f->text=ml_text(L,v); lua_pop(L,1); }
    else luaL_error(L,"đầu vào '%s': kiểu %s không hỗ trợ",f->name,luaL_typename(L,v));
    lua_pop(L,2);
}
static int l_ml_predict(lua_State *L){                                      /* (mô hình, {{ {tên, giá trị}, … }, …}, chỉ CPU?) */
    if(!moc_host_ml_predict) return ml_missing(L);
    int64_t id=ml_model(L,1)->id; luaL_checktype(L,2,LUA_TTABLE); int cpu=lua_toboolean(L,3); lua_Integer items=(lua_Integer)lua_rawlen(L,2), total=0; if(items<1 || items>4096) return luaL_error(L,"batch phải có 1..4096 phần tử");
    for(lua_Integer i=1;i<=items;i++){ lua_rawgeti(L,2,i); luaL_checktype(L,-1,LUA_TTABLE); total+=(lua_Integer)lua_rawlen(L,-1); lua_pop(L,1); }
    if(total>65536) return luaL_error(L,"quá nhiều đầu vào");
    MlJob *j=ml_job(L,3); j->model=id; j->cpu=cpu; j->items=(int)items; j->counts=(int*)calloc((size_t)items,sizeof(int)); j->lists=(const MocFeature**)calloc((size_t)items,sizeof *j->lists); j->in=(MocFeature*)calloc((size_t)total+1,sizeof *j->in);
    if(!j->counts || !j->lists || !j->in) return luaL_error(L,"hết bộ nhớ");
    j->nin=(int)total; int at=0;
    for(int i=0;i<(int)items;i++){ lua_rawgeti(L,2,i+1); int n=(int)lua_rawlen(L,-1); j->counts[i]=n; j->lists[i]=j->in+at; for(int k=1;k<=n;k++){ lua_rawgeti(L,-1,k); ml_input(L,j,at++); lua_pop(L,1); } lua_pop(L,1); }
    return net_start(L,&j->base,ml_worker);
}
static int l_ml_result(lua_State *L){                                       /* job đã xong -> đường dẫn | mô hình | {{ {tên, kiểu, giá trị}, … }, …}, hoặc nil + lý do */
    NetJob *base=net_check(L,1); luaL_argcheck(L,base->destroy==ml_destroy && net_finished(base),1,"chưa xong"); MlJob *j=(MlJob*)base;
    if(j->err || (j->op==1 && !j->text) || (j->op==2 && j->model<=0)){ lua_pushnil(L); lua_pushstring(L,j->err?j->err:"CoreML: thất bại"); return 2; }
    if(j->op==1){ lua_pushstring(L,j->text); return 1; }
    if(j->op==2){
        MlModel *m=(MlModel*)lua_newuserdatauv(L,sizeof *m,0); m->id=0;
        if(luaL_newmetatable(L,ML_MT)){ lua_pushcfunction(L,ml_gc); lua_setfield(L,-2,"__gc"); lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable"); }
        lua_setmetatable(L,-2); m->id=j->model; j->model=0; return 1;
    }
    static const char *const KIND[]={"?","int64","double","string","multi_array","image","dictionary","records"};
    lua_createtable(L,j->items,0); for(int i=0;i<j->items;i++){ lua_newtable(L); lua_rawseti(L,-2,i+1); }
    for(int i=0;i<j->nout;i++){
        MocFeature *f=&j->out[i].f; lua_rawgeti(L,-1,j->out[i].item+1); lua_createtable(L,3,0); lua_pushstring(L,f->name); lua_rawseti(L,-2,1); lua_pushstring(L,KIND[f->kind>0 && f->kind<=MOC_ML_RECORDS?f->kind:0]); lua_rawseti(L,-2,2);
        if(f->kind==MOC_ML_TENSOR){ Tsr *t=tsr_push(L,f->type,f->rank,f->shape,0); memcpy(tsr_data(t),f->data,(size_t)f->count*(size_t)TSR_SIZE[f->type]); free((void*)(uintptr_t)f->data); f->data=NULL; f->kind=0; }
        else if(f->kind==MOC_ML_IMAGE){ unsigned char *d=img_create(L,f->width,f->height); if(!d) return luaL_error(L,"hết ngân sách bộ nhớ ảnh"); memcpy(d,f->data,(size_t)f->width*(size_t)f->height*4); }
        else if(f->kind==MOC_ML_INT) lua_pushinteger(L,f->integer);
        else if(f->kind==MOC_ML_DOUBLE) lua_pushnumber(L,f->number);
        else if(f->text) lua_pushstring(L,f->text); else lua_pushnil(L);
        lua_rawseti(L,-2,3); lua_rawseti(L,-2,(lua_Integer)lua_rawlen(L,-2)+1); lua_pop(L,1);
    }
    return 1;
}
static int l_ml_info(lua_State *L){ char *s=NULL; OwnBox *own=ownbox_new(L); if(!moc_host_ml_info || moc_host_ml_info(ml_model(L,1)->id,&s) || !s){ free(s); lua_pushnil(L); lua_pushliteral(L,"không đọc được thông tin mô hình"); return 2; } own->p=s; lua_pushstring(L,s); return 1; }
static int l_ml_close(lua_State *L){ return ml_gc(L); }

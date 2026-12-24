/* Host CoreML giả cho tests/handbook.c: đủ hợp đồng của iOS/ModelBridge.h (đọc đầu vào, trả đủ các loại đầu ra, mảng có khoảng đệm, chậm, lỗi), không phải mô hình thật. */
#include <math.h>
#include <stdatomic.h>
#include <unistd.h>
static atomic_int ml_opened, ml_closed, ml_running;
int moc_host_ml_compile(const char *path, char **out, char **err){ if(strstr(path,".mlpackage")){ *out=strdup("/tmp/x.mlmodelc"); return 0; } *err=strdup("không phải mô hình"); return 1; }
int64_t moc_host_ml_open(const char *path, const char *units, int vision, int crop, char **err){
    (void)units; (void)crop; if(!strstr(path,"echo") && !strstr(path,"slow") && !strstr(path,"vision")){ *err=strdup("không mở được"); return 0; }
    usleep(20000); atomic_fetch_add(&ml_opened,1); return strstr(path,"slow")?3:vision?2:1;
}
void moc_host_ml_close(int64_t m){ if(m>0) atomic_fetch_add(&ml_closed,1); }
int moc_host_ml_info(int64_t m, char **json){
    *json=strdup(m==2 ? "{\"inputs\":{\"image\":{\"type\":\"image\",\"optional\":false}},\"outputs\":{},\"metadata\":{\"MLModelAuthorKey\":\"thử\"},\"labels\":[\"mèo\",\"chó\"]}"
      : "{\"inputs\":{\"x\":{\"type\":\"multi_array\",\"optional\":false,\"shape\":[2,3],\"data_type\":\"float32\"},\"s\":{\"type\":\"string\",\"optional\":true},\"n\":{\"type\":\"int64\",\"optional\":true},\"f\":{\"type\":\"double\",\"optional\":true},\"d\":{\"type\":\"dictionary\",\"optional\":true},\"pic\":{\"type\":\"image\",\"optional\":true}},"
        "\"outputs\":{\"twice\":{\"type\":\"multi_array\",\"shape\":[2,3],\"data_type\":\"float32\"},\"sum\":{\"type\":\"double\"},\"echo\":{\"type\":\"string\"},\"prob\":{\"type\":\"dictionary\"}},\"metadata\":{\"MLModelVersionStringKey\":\"1\"},\"labels\":[]}"); return 0;
}
int moc_host_ml_predict(int64_t m, int cpu, int items, const int *counts, const MocFeature *const *lists, void *sink, char **err){
    atomic_fetch_add(&ml_running,1); if(m==3) usleep(150000);
    for(int i=0;i<items;i++) for(int k=0;k<counts[i];k++){
        const MocFeature *f=&lists[i][k]; MocFeature o; memset(&o,0,sizeof o);
        if(f->kind==MOC_ML_TENSOR){
            if(f->type!=1 || f->rank!=2 || f->shape[0]!=2 || f->shape[1]!=3){ *err=strdup("sai kiểu hoặc shape"); atomic_fetch_sub(&ml_running,1); return 1; }
            const float *v=f->data; float wide[8]; double s=0; for(int q=0;q<6;q++){ s+=v[q]; wide[q/3*4+q%3]=2*v[q]; } wide[3]=wide[7]=NAN;    /* mỗi hàng đệm thêm 1 phần tử, như CoreML */
            int64_t shape[2]={2,3}, st[2]={4,1}; o.name="twice"; o.kind=MOC_ML_TENSOR; o.type=1; o.rank=2; o.shape=shape; o.data=wide; moc_ml_emit(sink,i,&o,st);
            memset(&o,0,sizeof o); o.name="sum"; o.kind=MOC_ML_DOUBLE; o.number=s+(cpu?1000:0); moc_ml_emit(sink,i,&o,NULL);
        } else if(f->kind==MOC_ML_IMAGE){
            if(m==2){ char b[200]; snprintf(b,sizeof b,"[{\"x\":1,\"y\":2,\"w\":%d,\"h\":%d,\"confidence\":87.5,\"name\":\"mèo\"}]",f->width,f->height); o.name=""; o.kind=MOC_ML_RECORDS; o.text=b; moc_ml_emit(sink,i,&o,NULL); }
            else { o.name="same"; o.kind=MOC_ML_IMAGE; o.width=f->width; o.height=f->height; o.data=f->data; moc_ml_emit(sink,i,&o,NULL); }
        } else if(f->kind==MOC_ML_DICT){ o.name="prob"; o.kind=MOC_ML_DICT; o.text=f->text; moc_ml_emit(sink,i,&o,NULL); }
        else if(f->kind==MOC_ML_STRING && !strcmp(f->text,"nan")){ o.name="prob"; o.kind=MOC_ML_DICT; o.text="{\"key\":\"string\",\"items\":[[\"a\",null],[\"b\",1]]}"; moc_ml_emit(sink,i,&o,NULL); }
        else if(f->kind==MOC_ML_STRING){ o.name="echo"; o.kind=MOC_ML_STRING; o.text=f->text; moc_ml_emit(sink,i,&o,NULL); }
        else { o.name=f->kind==MOC_ML_INT?"int":"real"; o.kind=f->kind; o.integer=f->integer; o.number=f->number; moc_ml_emit(sink,i,&o,NULL); }
    }
    atomic_fetch_sub(&ml_running,1); return 0;
}

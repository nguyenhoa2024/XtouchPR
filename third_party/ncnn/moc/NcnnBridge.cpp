// NcnnBridge.cpp: the functions of iOS/NcnnBridge.h on ncnn's C++ classes. Ours, not part of ncnn. No exceptions and no RTTI, as the library is built.
#include "NcnnBridge.h"
#include "net.h"
#include "mat.h"
#include "option.h"
#include "platform.h"
#include <stdlib.h>
#include <string.h>
#include <new>
#include <vector>

namespace {
struct Model { ncnn::Net net; };
struct Pass { ncnn::Extractor ex; explicit Pass(const ncnn::Extractor &e) : ex(e) {} };
void apply(ncnn::Option &opt, const MocNcnnOptions *o) {
    if (!o) return;
    if (o->threads > 0) opt.num_threads = o->threads;
    if (o->light >= 0) opt.lightmode = o->light != 0;
    if (o->winograd >= 0) opt.use_winograd_convolution = o->winograd != 0;
    if (o->sgemm >= 0) opt.use_sgemm_convolution = o->sgemm != 0;
    if (o->packing >= 0) opt.use_packing_layout = o->packing != 0;
    if (o->int8 >= 0) opt.use_int8_inference = o->int8 != 0;
}
}

extern "C" const char *moc_ncnn_version(void) { return NCNN_VERSION_STRING; }

extern "C" void *moc_ncnn_open(const char *param, const char *model, const MocNcnnOptions *o, int *why) {
    Model *m = new (std::nothrow) Model;
    if (!m) { *why = MOC_NCNN_MEMORY; return NULL; }
    m->net.opt.use_vulkan_compute = false;
    m->net.opt.num_threads = 1;                      // built without OpenMP
    apply(m->net.opt, o);
    if (m->net.load_param(param) != 0) { delete m; *why = MOC_NCNN_PARAM; return NULL; }
    if (m->net.load_model(model) != 0) { delete m; *why = MOC_NCNN_MODEL; return NULL; }
    *why = 0;
    return m;
}

extern "C" void moc_ncnn_close(void *net) { delete (Model *)net; }

extern "C" int moc_ncnn_names(void *net, int outputs, int at, const char **name) {
    Model *m = (Model *)net;
    const std::vector<const char *> &list = outputs ? m->net.output_names() : m->net.input_names();
    if (name) *name = at >= 0 && at < (int)list.size() ? list[at] : NULL;
    return (int)list.size();
}

extern "C" void *moc_ncnn_extractor(void *net, const MocNcnnOptions *o) {
    Model *m = (Model *)net;
    Pass *p = new (std::nothrow) Pass(m->net.create_extractor());
    if (!p) return NULL;
    if (o) {
        if (o->light >= 0) p->ex.set_light_mode(o->light != 0);
    }
    return p;
}

extern "C" void moc_ncnn_extractor_close(void *ex) { delete (Pass *)ex; }

extern "C" int moc_ncnn_input(void *ex, const char *name, int index, const float *data, const int *shape, int rank) {
    Pass *p = (Pass *)ex;
    for (int i = 0; i < rank; i++) if (shape[i] < 1) return 2;
    ncnn::Mat m;
    if (rank == 1) m.create(shape[0]);
    else if (rank == 2) m.create(shape[1], shape[0]);
    else if (rank == 3) m.create(shape[2], shape[1], shape[0]);
    else if (rank == 4) m.create(shape[3], shape[2], shape[1], shape[0]);
    else return 2;
    if (m.empty()) return 3;
    if (rank < 3) memcpy(m.data, data, (size_t)m.w * (size_t)m.h * sizeof(float));
    else {
        size_t plane = (size_t)m.w * (size_t)m.h * (size_t)m.d;       // a channel starts on an aligned address: copied one by one
        for (int c = 0; c < m.c; c++) memcpy(m.channel(c).data, data + (size_t)c * plane, plane * sizeof(float));
    }
    int rc = name ? p->ex.input(name, m) : p->ex.input(index, m);
    return rc == 0 ? 0 : 1;
}

extern "C" int moc_ncnn_extract(void *ex, const char *name, int index, float **data, int *shape, int *rank) {
    Pass *p = (Pass *)ex;
    ncnn::Mat m;
    int rc = name ? p->ex.extract(name, m) : p->ex.extract(index, m);
    if (rc != 0 || m.empty() || m.elemsize != sizeof(float) || m.elempack != 1 || m.dims < 1 || m.dims > 4) return 1;
    size_t plane = (size_t)m.w * (size_t)m.h * (size_t)m.d, total = plane * (size_t)m.c;
    float *out = (float *)malloc(total * sizeof(float));
    if (!out) return 3;
    if (m.dims < 3) memcpy(out, m.data, total * sizeof(float));
    else for (int c = 0; c < m.c; c++) memcpy(out + (size_t)c * plane, m.channel(c).data, plane * sizeof(float));
    *rank = m.dims;
    if (m.dims == 1) shape[0] = m.w;
    else if (m.dims == 2) { shape[0] = m.h; shape[1] = m.w; }
    else if (m.dims == 3) { shape[0] = m.c; shape[1] = m.h; shape[2] = m.w; }
    else { shape[0] = m.c; shape[1] = m.d; shape[2] = m.h; shape[3] = m.w; }
    *data = out;
    return 0;
}

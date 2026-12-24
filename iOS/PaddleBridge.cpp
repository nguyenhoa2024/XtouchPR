// See PaddleBridge.h. Paddle Lite: Frameworks/README.provenance.md. Also built for ARM Linux by tests/paddle/run.sh, where the library registers its operators itself.
#include "PaddleBridge.h"
#include <cstdio>
#include <cstring>
#include <exception>
#include <memory>
#include <new>
#include <string>
#include <vector>
#if __has_include("paddle_api.h")
#include "paddle_api.h"
#ifdef __APPLE__
#include "paddle_use_kernels.h"
#include "paddle_use_ops.h"
#endif
namespace api = paddle::lite_api;
namespace {
struct Model { std::shared_ptr<api::PaddlePredictor> net; std::unique_ptr<const api::Tensor> out; std::vector<std::string> inputs; };

template <typename T> bool number(FILE *f, T *v) { return fread(v, sizeof *v, 1, f) == 1; }
// The parts of the file, by their own sizes: version 2, name of the converter, the program, then the weights. Everything has to be there and end with the file.
bool whole(const char *path, char *why, size_t room) {
  FILE *f = fopen(path, "rb"); if (!f) { snprintf(why, room, "cannot open %s", path); return false; }
  std::unique_ptr<FILE, int (*)(FILE *)> close(f, fclose); fseeko(f, 0, SEEK_END); const int64_t end = ftello(f); fseeko(f, 0, SEEK_SET);
  uint16_t format = 0, zero = 1, more = 0, head = 0, count = 0; uint32_t largest = 0, offset = 0; char tool[16]; uint64_t program = 0;
  bool good = number(f, &format) && format == 2 && number(f, &tool) && number(f, &program) && program > 0 && program < static_cast<uint64_t>(end) && fseeko(f, static_cast<off_t>(program), SEEK_CUR) == 0 &&
              number(f, &zero) && number(f, &more) && zero == 0 && number(f, &head) && head == sizeof count + sizeof largest && number(f, &count) && number(f, &largest);
  for (int i = 0; good && i < count; i++) {
    uint32_t size = 0; good = number(f, &size) && size >= sizeof offset && number(f, &offset) && offset >= sizeof offset && offset <= size && fseeko(f, static_cast<off_t>(size - sizeof offset), SEEK_CUR) == 0 && ftello(f) <= end;
  }
  if (good && ftello(f) == end) return true;
  snprintf(why, room, "%s is not a whole model of Paddle Lite", path); return false;
}
}  // namespace

extern "C" void *moc_paddle_open(const char *path, char *why, size_t room) {
  if (!whole(path, why, room)) return nullptr;
  try {
    api::MobileConfig c; c.set_model_from_file(path); c.set_threads(1); c.set_power_mode(api::LITE_POWER_NO_BIND);      // the library for iOS has no OpenMP: one thread in any case
    std::unique_ptr<Model> m(new Model); m->net = api::CreatePaddlePredictor<api::MobileConfig>(c); if (!m->net) { snprintf(why, room, "%s: no predictor", path); return nullptr; }
    m->inputs = m->net->GetInputNames(); return m.release();
  } catch (const std::exception &e) { snprintf(why, room, "%s", e.what()); } catch (...) { snprintf(why, room, "%s could not be opened", path); }
  return nullptr;
}
extern "C" int moc_paddle_run(void *model, const MocPaddleInput *in, int count, MocPaddleOutput *out, char *why, size_t room) {
  Model *m = static_cast<Model *>(model);
  try {
    if (static_cast<size_t>(count) != m->inputs.size()) { snprintf(why, room, "the model has %zu inputs, not %d", m->inputs.size(), count); return 1; }
    for (int i = 0; i < count; i++) {
      size_t n = 1; for (int k = 0; k < in[i].rank; k++) n *= static_cast<size_t>(in[i].shape[k]);
      auto t = m->net->GetInput(i); t->Resize(api::shape_t(in[i].shape, in[i].shape + in[i].rank));
      if (in[i].whole) memcpy(t->mutable_data<int32_t>(), in[i].data, n * sizeof(int32_t)); else memcpy(t->mutable_data<float>(), in[i].data, n * sizeof(float));
    }
    m->net->Run(); m->out = m->net->GetOutput(0); const auto s = m->out->shape(); if (m->out->precision() != api::PrecisionType::kFloat || s.size() > 8) { snprintf(why, room, "the answer of the model is no list of numbers"); return 1; }
    out->rank = static_cast<int>(s.size()); for (size_t k = 0; k < s.size(); k++) out->shape[k] = s[k]; out->data = m->out->data<float>(); return 0;
  } catch (const std::exception &e) { snprintf(why, room, "%s", e.what()); } catch (...) { snprintf(why, room, "the model could not run"); }
  return 1;
}
extern "C" void moc_paddle_close(void *model) { delete static_cast<Model *>(model); }
extern "C" const char *moc_paddle_version(void) { return "2.14-rc"; }
#else
extern "C" void *moc_paddle_open(const char *, char *why, size_t room) { snprintf(why, room, "this build has no Paddle Lite"); return nullptr; }
extern "C" int moc_paddle_run(void *, const MocPaddleInput *, int, MocPaddleOutput *, char *why, size_t room) { snprintf(why, room, "this build has no Paddle Lite"); return 1; }
extern "C" void moc_paddle_close(void *) {}
extern "C" const char *moc_paddle_version(void) { return nullptr; }
#endif

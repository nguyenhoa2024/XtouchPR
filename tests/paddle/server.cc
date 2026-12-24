// Runs models of Paddle Lite for tests/paddle/host.c. Built for ARM Linux with the official library and iOS/PaddleBridge.cpp, started under qemu-aarch64: the models hold kernels for ARM only.
// Requests on standard input: 'o' text(path) -> int32 number or -1, text(why); 'r' int32 number, int32 inputs, each int32 whole, rank, int64 shape[4], data -> int32 state, then int32 rank, int64 shape[8], data or text(why); 'c' int32 number.
#include <cstdint>
#include <cstdio>
#include <string>
#include <vector>
#include "PaddleBridge.h"
static void get(void *p, size_t n) { if (fread(p, 1, n, stdin) != n) _Exit(0); }
template <typename T> static T one() { T v; get(&v, sizeof v); return v; }
static void put(const void *p, size_t n) { fwrite(p, 1, n, stdout); }
static void say(const char *s) { std::string t(s); int32_t n = static_cast<int32_t>(t.size()); put(&n, 4); put(t.data(), t.size()); }
int main() {
  std::vector<void *> models; char why[512];
  for (;;) {
    char op = one<char>(); why[0] = 0;
    if (op == 'o') { std::string p(static_cast<size_t>(one<int32_t>()), 0); get(&p[0], p.size()); void *m = moc_paddle_open(p.c_str(), why, sizeof why); int32_t id = m ? static_cast<int32_t>(models.size()) : -1; if (m) models.push_back(m); put(&id, 4); if (!m) say(why); }
    else if (op == 'c') { auto &m = models[static_cast<size_t>(one<int32_t>())]; moc_paddle_close(m); m = nullptr; }
    else {
      void *m = models[static_cast<size_t>(one<int32_t>())]; int32_t n = one<int32_t>(); MocPaddleInput in[4]; std::vector<std::vector<char>> data(4);
      for (int i = 0; i < n; i++) { in[i].whole = one<int32_t>(); in[i].rank = one<int32_t>(); get(in[i].shape, 32); size_t c = 4; for (int k = 0; k < in[i].rank; k++) c *= static_cast<size_t>(in[i].shape[k]); data[i].resize(c); get(data[i].data(), c); in[i].data = data[i].data(); }
      MocPaddleOutput out; int32_t rc = moc_paddle_run(m, in, n, &out, why, sizeof why); put(&rc, 4);
      if (rc) say(why); else { int32_t r = out.rank; put(&r, 4); put(out.shape, 64); size_t c = 4; for (int k = 0; k < r; k++) c *= static_cast<size_t>(out.shape[k]); put(out.data, c); }
    }
    fflush(stdout);
  }
}

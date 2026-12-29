/* third_party/quirc on its own: a picture without a sensible perspective must not keep the search going, sizes beyond an int, the table of versions.  cc -fsanitize=address,undefined -I third_party/quirc/lib tests/quirc.c -lm */
#include "../third_party/quirc/lib/quirc.c"
#include "../third_party/quirc/lib/identify.c"
#include "../third_party/quirc/lib/version_db.c"
#include <stdio.h>
#include <time.h>
#define OK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); return 1; } } while (0)
int main(void) {
  struct quirc *q = quirc_new(); OK(q && quirc_resize(q, 64, 48) == 0);
  memset(quirc_begin(q, NULL, NULL), 255, 64 * 48); quirc_end(q); OK(quirc_count(q) == 0);
  struct quirc_grid *g = &q->grids[0]; clock_t t = clock();
  for (int e = 4000; e <= 4600; e += 300) {      /* one module of e x e pixels: 16 to 21 million, 100 times that fits in an int no more than just */
    for (int i = 0; i < 3; i++) { g->caps[i] = i; double *c = q->capstones[i].c; memset(c, 0, 8 * sizeof *c); c[0] = c[4] = e; }
    g->align.x = 30; g->align.y = 20; g->align_region = -1; find_alignment_pattern(q, 0); OK(g->align_region == -1);
  }
  OK((double)(clock() - t) / CLOCKS_PER_SEC < 0.5);
  OK(quirc_image_size(50000, 50000) == (size_t)2500000000u);
  for (int v = 2; v <= 40; v++) { const int *a = quirc_version_db[v].apat; int n = 0; while (n < QUIRC_MAX_ALIGNMENT && a[n]) n++; OK(n >= 2 && a[0] == 6 && a[n - 1] == 4 * v + 10); for (int i = 2; i < n - 1; i++) OK(a[i + 1] - a[i] == a[2] - a[1]); }
  quirc_destroy(q); puts("QUIRC OK"); return 0;
}

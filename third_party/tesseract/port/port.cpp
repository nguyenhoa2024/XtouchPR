// port.cpp: see port.h.
#include <stdlib.h>
#include <string.h>
#include "port.h"
int (*tess_cancel)(void) = 0;
const char *tess_spare_dir = 0;
static void raise(const char *what, bool sound) {
  TessFatal f; f.sound = sound; strncpy(f.what, what ? what : "", sizeof f.what - 1); f.what[sizeof f.what - 1] = 0;
  size_t n = strlen(f.what); while (n && f.what[n - 1] == '\n') f.what[--n] = 0; throw f;
}
void tess_fatal(const char *what) { raise(what, false); abort(); }
void tess_refuse(const char *what) { raise(what, true); abort(); }
bool tess_stopped(void) { return tess_cancel && tess_cancel() != 0; }
#include "scrollview.h"
ScrollView::~ScrollView() {}                                             // no windows: scrollview.cpp (sockets, fork) is not part of the library

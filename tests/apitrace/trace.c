/* Which functions did a test really call, and how did each call end? Compiled only into the instrumented copy made by tests/apitrace/apply.py, never into the app.
   One line per (function, name used at the call, caller, line): called, returned, returned nil/false with a reason, first reason seen. Files: $MOC_TRACE_DIR/<pid>-<start>.tsv */
#define _GNU_SOURCE 1
#include <elf.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include "lua.h"
#include "lauxlib.h"
#include "lobject.h"
#include "lstate.h"
#include "ldebug.h"
#include "lfunc.h"
int __lsan_is_turned_off(void); int __lsan_is_turned_off(void) { return 1; }      /* the records live until the process ends: no leaks for AddressSanitizer in this copy */
#include "lstring.h"
#include "ltable.h"
#ifndef svalue
#define svalue(o) getstr(tsvalue(o))
#endif

typedef struct Rec { struct Rec *next; char *fn, *site, *from, *why; atomic_ulong in, out, refused; } Rec;
typedef struct TraceNode { struct TraceNode *next; Rec *rec; } TraceNode;
typedef struct { const void *f, *up, *caller, *pc, *via; unsigned epoch; const char *tag; Rec *rec; } Slot;
#define BUCKETS 262144
#define SLOTS 16384
static Rec *table[BUCKETS]; static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; static atomic_uint epoch = 1; static __thread Slot *slots; static __thread const char *tag; static const char *newest; static const char *dir; static int off = -1;
void moc_trace_forget(void) { atomic_fetch_add_explicit(&epoch, 1, memory_order_relaxed); }

/* names of static functions: the symbol table of the program itself */
typedef struct { unsigned long at, size; const char *name, *file; } Sym;
static Sym *syms; static size_t nsyms; static unsigned long base; static pthread_once_t once = PTHREAD_ONCE_INIT;
static int by_at(const void *a, const void *b) { const Sym *x = a, *y = b; return x->at < y->at ? -1 : x->at > y->at; }
extern const char __ehdr_start[] __attribute__((visibility("hidden")));
static void read_syms(void) {
  int fd = open("/proc/self/exe", O_RDONLY); struct stat st; if (fd < 0 || fstat(fd, &st)) return;
  const char *m = mmap(NULL, (size_t)st.st_size, PROT_READ, MAP_PRIVATE, fd, 0); close(fd); if (m == MAP_FAILED) return;
  const Elf64_Ehdr *e = (const void *)m; const Elf64_Shdr *s = (const void *)(m + e->e_shoff); base = e->e_type == ET_DYN ? (unsigned long)__ehdr_start : 0;
  for (int i = 0; i < e->e_shnum; i++) if (s[i].sh_type == SHT_SYMTAB) {
    const Elf64_Sym *y = (const void *)(m + s[i].sh_offset); size_t n = s[i].sh_size / sizeof *y; const char *str = m + s[s[i].sh_link].sh_offset, *file = ""; syms = malloc(n * sizeof *syms);
    for (size_t k = 0; k < n; k++) {
      if (ELF64_ST_TYPE(y[k].st_info) == STT_FILE) file = str + y[k].st_name;
      else if (ELF64_ST_TYPE(y[k].st_info) == STT_FUNC && y[k].st_value) syms[nsyms++] = (Sym){y[k].st_value, y[k].st_size, str + y[k].st_name, ELF64_ST_BIND(y[k].st_info) == STB_LOCAL ? file : ""};
    }
    qsort(syms, nsyms, sizeof *syms, by_at); break;
  }
}
static void c_name(char *b, size_t n, const void *f) {
  pthread_once(&once, read_syms); unsigned long at = (unsigned long)f - base; size_t lo = 0, hi = nsyms;
  while (lo < hi) { size_t mid = (lo + hi) / 2; if (syms[mid].at <= at) lo = mid + 1; else hi = mid; }
  if (lo && at < syms[lo - 1].at + (syms[lo - 1].size ? syms[lo - 1].size : 1)) snprintf(b, n, "C:%s:%s", syms[lo - 1].file, syms[lo - 1].name); else snprintf(b, n, "C::?");
}
static void clean(char *s) { for (; *s; s++) if ((unsigned char)*s < 32) *s = ' '; }
static void lua_name(char *b, size_t n, const Proto *p) { char s[90]; snprintf(s, sizeof s, "%s", p->source ? getstr(p->source) : "?"); clean(s); snprintf(b, n, "L:%s:%d", s, p->linedefined); }
/* Many functions are made by one wrapper: its string upvalues that look like names, and the functions it holds, tell them apart. */
static void fn_name(char *b, size_t n, const TValue *o, int depth) {
  if (ttislcf(o)) { c_name(b, n, (const void *)fvalue(o)); return; }
  int ups; if (ttisCclosure(o)) { c_name(b, n, (const void *)clCvalue(o)->f); ups = clCvalue(o)->nupvalues; } else if (ttisLclosure(o)) { lua_name(b, n, clLvalue(o)->p); ups = clLvalue(o)->nupvalues; } else { snprintf(b, n, "?"); return; }
  for (int i = 0, had = 0; i < ups && i < 24 && had < 5; i++) {
    const TValue *u = ttisCclosure(o) ? &clCvalue(o)->upvalue[i] : clLvalue(o)->upvals[i] ? clLvalue(o)->upvals[i]->v.p : NULL; size_t k = strlen(b); if (!u || k + 8 > n) continue;
    if (ttisstring(u)) { const char *s = svalue(u); size_t l = strlen(s); if (l && l < 60 && strspn(s, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.:") == l) { snprintf(b + k, n - k, "|%s", s); had++; } }
    else if (ttisinteger(u) && ttisCclosure(o)) { snprintf(b + k, n - k, "|%lld", (long long)ivalue(u)); had++; }
    else if (ttisfunction(u) && depth < 2) { char q[240]; fn_name(q, sizeof q, u, depth + 1); if (!strncmp(q, "C:l", 3) && strstr(q, "lib.c:")) continue; snprintf(b + k, n - k, "|(%s)", q); had++; }
  }
}
/* a method call: the __name of the object it is called on */
static const char *object_kind(const TValue *o, lua_State *L) {
  const TValue *self = s2v((StkId)o + 1); if ((StkId)o + 1 >= L->top.p && !isLua(L->ci)) return "";
  Table *mt = ttistable(self) ? hvalue(self)->metatable : ttisfulluserdata(self) ? uvalue(self)->metatable : NULL; if (!mt) return "";
  const TValue *n = luaH_getstr(mt, luaS_new(L, "__name")); return ttisstring(n) ? svalue(n) : "";
}

static void dump(void) {
  if (!dir) return;
  static char path[600]; static pid_t pid; pthread_mutex_lock(&mu);
  if (pid != getpid()) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t); pid = getpid(); snprintf(path, sizeof path, "%s/%d-%lld%09ld.tsv", dir, (int)pid, (long long)t.tv_sec, t.tv_nsec); }
  char tmp[620]; snprintf(tmp, sizeof tmp, "%s.part", path); FILE *f = fopen(tmp, "wb");
  if (f) {
    char exe[300] = ""; ssize_t k = readlink("/proc/self/exe", exe, sizeof exe - 1); (void)k; const char *b = strrchr(exe, '/'); fprintf(f, "#\t%s\n", b ? b + 1 : exe);
    for (size_t i = 0; i < BUCKETS; i++) for (Rec *r = table[i]; r; r = r->next) fprintf(f, "%s\t%s\t%s\t%lu\t%lu\t%lu\t%s\n", r->fn, r->site, r->from, atomic_load(&r->in), atomic_load(&r->out), atomic_load(&r->refused), r->why ? r->why : "");
    fclose(f); rename(tmp, path);
  }
  pthread_mutex_unlock(&mu);
}
void moc_trace_closed(void) { static atomic_long last; struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); long was = atomic_load(&last); if (off == 0 && t.tv_sec > was + 1 && atomic_compare_exchange_strong(&last, &was, t.tv_sec)) dump(); }
static void start(void) { dir = getenv("MOC_TRACE_DIR"); if (dir) { dir = strdup(dir); atexit(dump); } off = dir == NULL; }

/* The text of the script tells which test file is running: FNV-1a of the last 400 bytes (some runners put a line in front) of what the engine loads under an empty chunk name. */
void moc_trace_script(const char *s, size_t n, const char *name) {
  if (off == -1) start();
  if (off || (name && *name && *name != '@')) return;
  unsigned long long h = 1469598103934665603ull; for (size_t i = n > 400 ? n - 400 : 0; i < n; i++) h = (h ^ (unsigned char)s[i]) * 1099511628211ull;
  char b[60]; snprintf(b, sizeof b, "h%016llx", h); newest = tag = strdup(b);
}
const char *moc_trace_tag(void) { return tag ? tag : newest; }      /* JavaScript may run on a thread that loaded no script */
static Rec *find(const char *fn, const char *site, const char *from) {
  unsigned h = 5381; for (const char *p = fn; *p; p++) h = h * 33 ^ (unsigned char)*p; for (const char *p = site; *p; p++) h = h * 33 ^ (unsigned char)*p; for (const char *p = from; *p; p++) h = h * 33 ^ (unsigned char)*p;
  pthread_mutex_lock(&mu); Rec *r = table[h % BUCKETS]; while (r && (strcmp(r->fn, fn) || strcmp(r->site, site) || strcmp(r->from, from))) r = r->next;
  if (!r) { r = calloc(1, sizeof *r); r->fn = strdup(fn); r->site = strdup(site); r->from = strdup(from); r->next = table[h % BUCKETS]; table[h % BUCKETS] = r; }
  pthread_mutex_unlock(&mu); return r;
}
/* o: the function; from: the frame that calls; into: the frame it gets; tail: 'into' was used by the function that ends with this call and shares its result */
void moc_trace_enter(lua_State *L, const TValue *o, CallInfo *from, CallInfo *into, int tail) {
  if (off == -1) start();
  if (off) return;
  if (!tail) { for (TraceNode *n = into->cov, *x; n; n = x) { x = n->next; free(n); } into->cov = NULL; }
  const void *via = NULL; CallInfo *c = from;
  while (c && !isLua(c)) { const TValue *fo = s2v(c->func.p); if (c->previous == NULL) { via = via ? via : (void *)1; c = NULL; break; } if (!via) via = ttislcf(fo) ? (const void *)fvalue(fo) : ttisCclosure(fo) ? (const void *)clCvalue(fo)->f : (void *)1; c = c->previous; }
  const void *f = ttislcf(o) ? (const void *)fvalue(o) : ttisCclosure(o) ? (const void *)clCvalue(o)->f : (const void *)clLvalue(o)->p, *up = ttislcf(o) ? NULL : (const void *)gcvalue(o);
  const Proto *cp = c ? ci_func(c)->p : NULL; const void *pc = c ? (const void *)c->u.l.savedpc : NULL; if (!slots) slots = calloc(SLOTS, sizeof *slots);
  unsigned e = atomic_load_explicit(&epoch, memory_order_relaxed); Slot *s = &slots[(((size_t)f >> 4) ^ ((size_t)pc >> 2) * 31 ^ ((size_t)cp >> 5) ^ ((size_t)up >> 4) * 7) % SLOTS]; Rec *r;
  if (s->f == f && s->up == up && s->caller == cp && s->pc == pc && s->via == via && s->epoch == e && s->tag == tag) r = s->rec;
  else {
    char fn[600], site[150] = "", who[300], v[120] = ""; const char *name = NULL; fn_name(fn, sizeof fn, o, 0);
    if (via == (void *)1) strcpy(v, "base"); else if (via) c_name(v, sizeof v, via);
    if (c && !via) { const char *kind = moc_trace_called(L, c, &name); if (kind && name) { snprintf(site, sizeof site, "%s %.60s%s%.40s", kind, name, *kind == 'm' ? "@" : "", *kind == 'm' ? object_kind(o, L) : ""); clean(site); } }
    if (!cp) snprintf(who, sizeof who, "%s\t-\t%s", tag ? tag : "", v);
    else if (cp->source && *getstr(cp->source) == '=') { char q[120]; lua_name(q, sizeof q, cp); snprintf(who, sizeof who, "\t%s\t%s", q, v); }
    else { char q[60]; snprintf(q, sizeof q, "%s", cp->source ? getstr(cp->source) : "?"); clean(q); snprintf(who, sizeof who, "%s\t%s:%d\t%s", tag ? tag : "", *q ? "S" : "", luaG_getfuncline(cp, pcRel(c->u.l.savedpc, cp)), v); }
    r = find(fn, site, who); *s = (Slot){f, up, cp, pc, via, e, tag, r};
  }
  atomic_fetch_add_explicit(&r->in, 1, memory_order_relaxed); TraceNode *n = malloc(sizeof *n); n->rec = r; n->next = into->cov; into->cov = n;
}
void moc_trace_leave(lua_State *L, CallInfo *ci, int nres) {
  if (!ci->cov) return;
  int bad = 0; const char *why = NULL; if (nres >= 2) { const TValue *a = s2v(L->top.p - nres), *b = a; b = s2v(L->top.p - nres + 1); bad = (ttisnil(a) || ttisfalse(a)) && ttisstring(b); if (bad) why = svalue(b); }
  for (TraceNode *n = ci->cov, *x; n; n = x) {
    x = n->next; atomic_fetch_add_explicit(&n->rec->out, 1, memory_order_relaxed);
    if (bad) { atomic_fetch_add_explicit(&n->rec->refused, 1, memory_order_relaxed); if (!n->rec->why) { char w[120]; snprintf(w, sizeof w, "%s", why); clean(w); n->rec->why = strdup(w); } }
    free(n);
  }
  ci->cov = NULL;
}
/* __moc_key(f): the key used above, for tests/apitrace/names.lua; only with MOC_TRACE_NAMES set */
static int key(lua_State *L) { char b[600]; fn_name(b, sizeof b, s2v(L->ci->func.p + 1), 0); lua_pushstring(L, b); return 1; }
void moc_trace_open(lua_State *L) { if (getenv("MOC_TRACE_NAMES")) { lua_pushcfunction(L, key); lua_setglobal(L, "__moc_key"); } }

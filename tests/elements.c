/* iOS/CompatElements.c against a small imitation of the Objective-C runtime, AXRuntime and the main queue (Linux x86-64). The imitation stops the program when AXRuntime gets
   any question about our own process, and counts references. Real answers are checked on a phone by tests/device/ax_check.lua.
   cc -D__APPLE__=1 -D_GNU_SOURCE -I tests/elements -I iOS tests/elements.c -lpthread -ldl -rdynamic -o t && ./t <folder> */
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <unistd.h>
#include <time.h>
static void *pretend_dlopen(const char *path, int mode){ (void)path; (void)mode; return (void*)1; }
#define dlopen pretend_dlopen
#include "../iOS/CompatElements.c"

/* ---- objects ---- */
typedef struct Node { const char *label, *value, *identifier; Rect r; unsigned long long traits; int pid, map; struct Node *children; int n; struct Ref *ref; } Node;
typedef struct Method { SEL sel; void *f; } Method;
struct objc_class { Class isa; const char *name; Method m[40]; int n; };
typedef struct Obj { Class isa; const char *text; long long number; struct Obj **list; int n; Node *node; int type; double d[4]; } Obj;
typedef struct Ref { Class isa; int refs; Node *node; int all; } Ref;                           /* AXUIElementRef: counted */
static struct objc_class ALL[12]; static int classes; static const char *names[256]; static int nnames;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
SEL sel_registerName(const char *s){ pthread_mutex_lock(&lock); int i = 0; while(i < nnames && strcmp(names[i], s)) i++; if(i == nnames) names[nnames++] = strdup(s); pthread_mutex_unlock(&lock); return names[i]; }
Class objc_getClass(const char *n){ for(int i = 0; i < classes; i++) if(!strcmp(ALL[i].name, n)) return &ALL[i]; return NULL; }
static int is_class(const void *p){ return (const char*)p >= (const char*)ALL && (const char*)p < (const char*)(ALL + 12); }
static struct objc_class META;                                                                  /* class methods: "+name" in the class */
Class object_getClass(id o){ return !o ? NULL : is_class(o) ? &META : o->isa; }
const char *object_getClassName(id o){ return is_class(o) ? "class" : o->isa->name; }
static void *method(Class c, SEL s){ for(int i = 0; i < c->n; i++) if(!strcmp(c->m[i].sel, s)) return c->m[i].f; return NULL; }
signed char class_respondsToSelector(Class c, SEL s){ return c && method(c, s) != NULL; }
void *lookup(void *a, void *b, void *c){                                                        /* a structure is returned through a hidden first argument */
    int direct = 0; for(int i = 0; i < nnames; i++) if(names[i] == (const char*)b) direct = 1;
    id o = direct ? a : b; SEL s = direct ? b : c; void *f = method(object_getClass(o), s);
    if(!f){ printf("no method %s of %s\n", s, object_getClassName(o)); abort(); } return f;
}
__asm__(".globl objc_msgSend\nobjc_msgSend:\n push %rdi\n push %rsi\n push %rdx\n push %rcx\n push %r8\n sub $32,%rsp\n movsd %xmm0,(%rsp)\n movsd %xmm1,8(%rsp)\n call lookup@PLT\n mov %rax,%r11\n movsd (%rsp),%xmm0\n movsd 8(%rsp),%xmm1\n add $32,%rsp\n pop %r8\n pop %rcx\n pop %rdx\n pop %rsi\n pop %rdi\n jmp *%r11\n");
static Class class_(const char *n){ Class c = &ALL[classes++]; c->isa = &META; c->name = n; return c; }
static void can(Class c, const char *s, void *f){ c->m[c->n].sel = sel_registerName(s); c->m[c->n++].f = f; }
static Obj *obj(const char *cls){ Obj *o = calloc(1, sizeof *o); o->isa = objc_getClass(cls); return o; }
static Obj *str(const char *s){ if(!s) return NULL; Obj *o = obj("NSString"); o->text = s; return o; }
static Obj *num(long long v){ Obj *o = obj("NSNumber"); o->number = v; return o; }
static Obj *box(int type, double a, double b, double c, double d){ Obj *o = obj("__NSCFType"); o->type = type; o->d[0] = a; o->d[1] = b; o->d[2] = c; o->d[3] = d; return o; }
static Obj *array(int n){ Obj *o = obj("NSArray"); o->list = calloc((size_t)n + 40, sizeof *o->list); o->n = n; return o; }
void *objc_autoreleasePoolPush(void){ return NULL; } void objc_autoreleasePoolPop(void *p){ (void)p; }
const void *CFRetain(const void *o){ __atomic_add_fetch(&((Ref*)(uintptr_t)o)->refs, 1, __ATOMIC_SEQ_CST); return o; }
void CFRelease(const void *o){ if(__atomic_sub_fetch(&((Ref*)(uintptr_t)o)->refs, 1, __ATOMIC_SEQ_CST) < 0){ printf("released once too often\n"); abort(); } }
unsigned char CFEqual(const void *a, const void *b){ const Node *m = ((const Ref*)a)->node, *n = ((const Ref*)b)->node; return m == n || (m->pid == n->pid && m->label && n->label && !strcmp(m->label, n->label)); }
unsigned long CFGetTypeID(const void *o){ return ((const Obj*)o)->isa == objc_getClass("__NSCFType") ? 77 : 1; }

/* ---- the main queue ---- */
struct Sem { pthread_mutex_t m; pthread_cond_t c; long n; };
static pthread_t main_thread; static struct { void (*f)(void *); void *c; } queue[64]; static int qhead, qtail; static pthread_mutex_t qm = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t qc = PTHREAD_COND_INITIALIZER; static volatile int main_busy;
int pthread_main_np(void){ return pthread_equal(pthread_self(), main_thread); }
static void *main_loop(void *u){ (void)u; for(;;){ pthread_mutex_lock(&qm); while(qhead == qtail || main_busy) pthread_cond_wait(&qc, &qm); void (*f)(void *) = queue[qhead % 64].f; void *c = queue[qhead % 64].c; qhead++; pthread_mutex_unlock(&qm); f(c); } return NULL; }
dispatch_queue_t dispatch_get_main_queue(void){ return NULL; }
void dispatch_async_f(dispatch_queue_t q, void *c, void (*f)(void *)){ (void)q; pthread_mutex_lock(&qm); queue[qtail % 64].f = f; queue[qtail++ % 64].c = c; pthread_cond_signal(&qc); pthread_mutex_unlock(&qm); }
dispatch_semaphore_t dispatch_semaphore_create(long n){ struct Sem *s = calloc(1, sizeof *s); pthread_mutex_init(&s->m, NULL); pthread_cond_init(&s->c, NULL); s->n = n; return s; }
dispatch_time_t dispatch_time(dispatch_time_t from, int64_t ns){ (void)from; struct timespec t; clock_gettime(CLOCK_REALTIME, &t); return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec + (uint64_t)ns; }
long dispatch_semaphore_wait(dispatch_semaphore_t s, dispatch_time_t at){ struct timespec t = {(time_t)(at / 1000000000ull), (long)(at % 1000000000ull)}; int e = 0; pthread_mutex_lock(&s->m); while(!s->n && !e) e = pthread_cond_timedwait(&s->c, &s->m, &t); if(!e) s->n--; pthread_mutex_unlock(&s->m); return e; }
long dispatch_semaphore_signal(dispatch_semaphore_t s){ pthread_mutex_lock(&s->m); s->n++; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m); return 0; }
void dispatch_release(void *o){ struct Sem *s = o; pthread_mutex_lock(&s->m); pthread_mutex_unlock(&s->m); free(s); }

/* ---- applications: 100 has a page, 60 is SpringBoard with twins, 70 hangs, 80 has only children, 90 is empty, ours ---- */
static Node PAGE[] = {{"Title \"a\"\n", NULL, "0", {16,68,112,52.5}, 0x200010000, 100, 0, NULL, 0, NULL}, {"Airplane", "0", "x", {16,238,343,49}, 0x20002200000040, 100, 0, NULL, 0, NULL}, {"Map", NULL, NULL, {0,300,375,100}, 1, 100, 1, NULL, 0, NULL}, {"Below", NULL, NULL, {0,700,100,40}, 1, 100, 0, NULL, 0, NULL}, {"Last", NULL, NULL, {0,740,100,40}, 1, 100, 0, NULL, 0, NULL}};
static Node HOME[] = {{"Clock", NULL, NULL, {43,46,116,116}, 0x40, 61, 0, NULL, 0, NULL}, {"Mail", NULL, NULL, {20,204,74,88}, 0x200400200, 60, 0, NULL, 0, NULL}, {"Clock", NULL, NULL, {43,46,116,116}, 0x40, 61, 0, NULL, 0, NULL}};
static Node LEAF[] = {{"Leaf", NULL, NULL, {5,5,10,10}, 1, 80, 0, NULL, 0, NULL}}, WINDOW[] = {{NULL, NULL, NULL, {0,0,375,667}, 0, 80, 0, LEAF, 1, NULL}}, OURS[] = {{"Run", NULL, NULL, {10,10,50,50}, 1, 0, 0, NULL, 0, NULL}};
/* 120: two groups of elements that take turns, one with other kinds of areas; the last element belongs to a process that answers nothing; 130 has such an element of its own */
static Node MIXED[] = {{"a", NULL, NULL, {0,10,10,10}, 1, 120, 0, NULL, 0, NULL}, {"b", NULL, NULL, {0,30,10,10}, 1, 120, 1, NULL, 0, NULL}, {"c", NULL, NULL, {0,50,10,10}, 1, 120, 0, NULL, 0, NULL}, {"d", NULL, NULL, {0,700,10,10}, 1, 120, 1, NULL, 0, NULL}, {"other", NULL, NULL, {0,70,10,10}, 1, 120, 0, NULL, 0, NULL}, {NULL, NULL, NULL, {0,0,0,0}, 0, 121, 0, NULL, 0, NULL}};
static Node PLAIN[] = {{NULL, "7", "id", {1,2,3,4}, 0, 130, 0, NULL, 0, NULL}};
/* 110: two cells in the first list; the focusable elements are a cell again and a container around it; three windows: one shows the cells, one a status item, one is ours */
static Node CELLS[] = {{"One", "", NULL, {0,100,375,50}, 0x200000001, 110, 0, NULL, 0, NULL}, {"Two", "", NULL, {0,150,375,50}, 0x200000001, 110, 0, NULL, 0, NULL}};
static Node INNER[] = {{"Two", "", NULL, {0,150,375,50}, 0x200000001, 110, 0, NULL, 0, NULL}}, FOCUS_[] = {{"One", "", NULL, {0,100,375,50}, 0x200000001, 110, 0, NULL, 0, NULL}, {"Row", NULL, NULL, {0,150,375,50}, 0x200000001, 110, 0, INNER, 1, NULL}};
static Node STATUS[] = {{"Clock 9", NULL, NULL, {170,3,31,14}, 0x400000000800240, 110, 0, NULL, 0, NULL}}, FRONT[] = {{"W1", NULL, NULL, {0,0,375,667}, 0, 110, 0, CELLS, 2, NULL}, {"W2", NULL, NULL, {0,0,375,667}, 0, 110, 0, STATUS, 1, NULL}, {"W3", NULL, NULL, {0,0,375,667}, 0, 0, 0, OURS, 1, NULL}};
/* 140: a home screen: two icons and the dots in the list; behind them the page, found by points only, which has the icons and itself as children */
static Node ICONS[] = {{"Icon 1", NULL, NULL, {25,28,68,87}, 0x200400200, 140, 0, NULL, 0, NULL}, {"Icon 2", NULL, NULL, {112,28,64,87}, 0x200400200, 140, 0, NULL, 0, NULL}, {"Dots", NULL, NULL, {148,551,80,24}, 0x200001000, 140, 0, NULL, 0, NULL}};
static Node DEEP[] = {{"Icon 1", NULL, NULL, {25,28,68,87}, 0x200400200, 140, 0, NULL, 0, NULL}, {"Icon 2", NULL, NULL, {112,28,64,87}, 0x200400200, 140, 0, NULL, 0, NULL}}, AGAIN[] = {{"Page", NULL, NULL, {0,0,375,667}, 0x200000000, 140, 0, DEEP, 2, NULL}}, BACK[] = {{"Page", NULL, NULL, {0,0,375,667}, 0x200000000, 140, 0, AGAIN, 1, NULL}};
static Node APPS[] = {{"T",0,0,{0,0,0,0},0,110,0,CELLS,2,NULL}, {"A",0,0,{0,0,0,0},0,100,0,PAGE,5,NULL}, {"S",0,0,{0,0,0,0},0,60,0,HOME,3,NULL}, {"H",0,0,{0,0,0,0},0,70,0,NULL,0,NULL}, {"C",0,0,{0,0,0,0},0,80,0,WINDOW,1,NULL}, {"E",0,0,{0,0,0,0},0,90,0,NULL,0,NULL}, {"O",0,0,{0,0,0,0},0,0,0,OURS,1,NULL}, {"M",0,0,{0,0,0,0},0,120,0,MIXED,6,NULL}, {"P",0,0,{0,0,0,0},0,130,0,PLAIN,1,NULL}, {"I",0,0,{0,0,0,0},0,140,0,ICONS,3,NULL}};
static Ref *refs[400]; static int nrefs; static int questions, maps, slow, slow_focus, no_app, hang_ms = 500, switched = 1, kept_on, on_top; static int stop_now, silent, longest;      /* silent: questions to the process that answers nothing; longest: attributes in one question */
static Node *to(Node *n){ if(n->pid == 121) silent++; return n; }
static void not_ours(int pid){ if(pid == getpid()){ printf("AXRuntime was asked about our own process\n"); abort(); } }
static Ref *ref(Node *n, int all){ Ref *r = calloc(1, sizeof *r); r->isa = objc_getClass("AXUIElementRef"); r->refs = 1; r->node = n; r->all = all; pthread_mutex_lock(&lock); refs[nrefs++] = r; pthread_mutex_unlock(&lock); return r; }
static Ref *borrowed(Node *n){ if(!n->ref){ n->ref = ref(n, 0); } return n->ref; }
static Obj *wrap(Node *n){ not_ours(n->pid); Obj *o = obj("AXElement"); o->node = n; return o; }
void *_AXUIElementCreateAppElementWithPid(int pid){ for(size_t i = 0; i < sizeof APPS / sizeof *APPS; i++) if(APPS[i].pid == pid) return ref(&APPS[i], 0); return NULL; }
void *AXUIElementCreateSystemWide(void){ static Node any; return ref(&any, 1); }
int AXUIElementSetMessagingTimeout(void *e, float s){ (void)e; return s > 0 ? 0 : -1; } int AXUIElementGetPid(void *e, int *pid){ *pid = ((Ref*)e)->node->pid; return 0; } int AXUIElementLastGlobalError(void){ return -25204; }
unsigned long AXValueGetTypeID(void){ return 77; } int AXValueGetType(const void *v){ return ((const Obj*)v)->type; }
unsigned char AXValueGetValue(const void *v, int type, void *out){ const Obj *o = v; if(o->type != type) return 0; long r[2] = {(long)o->d[0], (long)o->d[1]}; memcpy(out, type == 4 ? (void*)r : (void*)o->d, 16); return 1; }
int AXUIElementCopyElementAtPosition(void *e, float x, float y, void **found){
    Ref *r = e; Node *apps[] = {&APPS[on_top + 1], NULL}; Node *a = r->all ? apps[0] : r->node; if(a->pid == 70){ usleep((unsigned)hang_ms * 1000); return -25204; }
    not_ours(a->pid); for(int i = 0; i < a->n; i++){ Rect q = a->children[i].r; if(x >= q.x && y >= q.y && x < q.x + q.w && y < q.y + q.h){ *found = ref(&a->children[i], 0); return 0; } } if(a->pid == 140){ *found = ref(BACK, 0); return 0; } return E_GONE;
}
int _AXSApplicationAccessibilityEnabled(void){ return switched | 0x100; } void _AXSApplicationAccessibilitySetEnabled(int on){ switched = on; } int _AXSAssistiveTouchEnabled(void){ return kept_on; }
int moc_host_screen_size(double *w, double *h){ *w = 750; *h = 1334; return 0; } static int contexts, state = 2; static long m_state(id o){ (void)o; if(!pthread_main_np()) abort(); return state; } int moc_input_contexts_shown(void){ return contexts; }
static Obj *m_element(id c, SEL s, void *r){ (void)c; (void)s; return wrap(((Ref*)r)->node); }
static Obj *m_self(Obj *o){ return o; } static Obj *m_ui(Obj *o){ Obj *u = obj("AXUIElement"); u->node = o->node; return u; } static void *m_ref(Obj *o){ return borrowed(o->node); }
static Obj *m_label(Obj *o){ return str(to(o->node)->label); } static Obj *m_value(Obj *o){ return str(to(o->node)->value); } static Obj *m_identifier(Obj *o){ return str(to(o->node)->identifier); } static unsigned long long m_traits(Obj *o){ return to(o->node)->traits; }
static Rect m_frame(Obj *o){ return to(o->node)->r; } static Point m_center(Obj *o){ Rect r = to(o->node)->r; Point p = {r.x + r.w / 2, r.y + r.h / 2}; return p; } static _Bool m_no(Obj *o){ to(o->node); return 0; } static _Bool m_yes(Obj *o){ return to(o->node)->pid != 121; } static _Bool m_map(Obj *o){ maps++; return to(o->node)->map; } static unsigned m_context(Obj *o){ return to(o->node)->pid == 121 ? 0 : 1800658500u; }
static Obj *m_children(Obj *o){ not_ours(o->node->pid); Obj *a = array(0); for(int i = 0; i < o->node->n; i++) a->list[a->n++] = wrap(&o->node->children[i]); return a; }
static Obj *m_explorer(Obj *o){ not_ours(o->node->pid); if(o->node->pid == 70){ usleep((unsigned)hang_ms * 1000); return NULL; } return o->node->pid == 80 ? NULL : m_children(o); }
static Obj *listed(Node *l, int n){ Obj *a = array(0); for(int i = 0; i < n; i++){ Obj *o = obj("AXElement"); o->node = &l[i]; a->list[a->n++] = o; } return a; }
static Obj *m_visible(Obj *o){ not_ours(o->node->pid); return o->node->label[0] == 'W' ? listed(o->node->children, o->node->n) : NULL; } static Obj *m_focus(Obj *o){ if(slow_focus) usleep(1100000); return o->node->pid == 110 ? listed(FOCUS_, 2) : NULL; }
static Obj *m_windows(Obj *o){ return o->node == &APPS[0] ? listed(FRONT, 3) : m_children(o); } static Obj *m_shared(id c){ (void)c; if(no_app) return NULL; return obj("UIApplication"); }
static Obj *m_question(Obj *u, SEL s, Obj *ids){                                                /* a map is a container of its own; container, areas and names as iOS gives them; an error code where there is nothing */
    (void)s; questions++; if(slow){ usleep((unsigned)hang_ms * 1000); return NULL; } static Obj *table[2]; Node *n = u->node; for(int i = 0; i < 2; i++) if(!table[i]){ table[i] = obj("AXUIElement"); table[i]->node = &PAGE[i]; } not_ours(n->pid); if(ids->n > longest) longest = ids->n; if(to(n)->pid == 121 || n->pid == 130) return array(0);
    Obj *kinds = array(1); kinds->list[0] = num(n->label && !strcmp(n->label, "other") ? 8 : 7); Obj *a = array(ids->n);
    for(int i = 0; i < ids->n; i++) switch(ids->list[i]->number){ case 2005: a->list[i] = box(4, 2147483647, 0, 0, 0); break; case 2012: a->list[i] = table[n->map]; break; case 2025: a->list[i] = num(n->r.y < 667); break; case 2085: a->list[i] = str(n->label ? n->label : ""); break;
        case 2123: a->list[i] = num(1); break; case 2145: a->list[i] = n->pid == 120 ? kinds : array(0); break; case 2186: a->list[i] = array(n->label != NULL); if(n->label) a->list[i]->list[0] = str(n->label); break; case 3003: a->list[i] = str(n->pid == 100 ? "com.apple.Preferences" : "x"); break; default: a->list[i] = box(5, 0, 0, 0, 0); }
    return a;
}
static signed char m_equal(Obj *a, SEL s, Obj *b){ (void)s; return b && a->node == b->node; } static signed char m_alike(Obj *a, SEL s, Obj *b){ (void)s; return b && a->n == b->n && (!a->n || a->list[0]->number == b->list[0]->number); } static unsigned long m_count(Obj *o){ return (unsigned long)o->n; } static Obj *m_at(Obj *o, SEL s, unsigned long i){ (void)s; if(i >= (unsigned long)o->n) abort(); return o->list[i]; } static void m_add(Obj *o, SEL s, Obj *v){ (void)s; o->list[o->n++] = v; }
static const char *m_utf8(Obj *o){ return o->text; } static _Bool m_bool(Obj *o){ return o->number != 0; } static unsigned m_unsigned(Obj *o){ return (unsigned)o->number; } static Obj *m_string(Obj *o){ char b[32]; snprintf(b, sizeof b, "%lld", o->number); return str(strdup(b)); } static void m_nothing(Obj *o){ (void)o; }
static Obj *m_alloc(id c){ Obj *o = array(0); o->isa = (Class)c; return o; } static Obj *m_number(id c, SEL s, int v){ (void)c; (void)s; return num(v); }
static void setup(void){
    Class c = class_("NSString"); can(c,"UTF8String",m_utf8); c = class_("NSNumber"); can(c,"boolValue",m_bool); can(c,"unsignedIntValue",m_unsigned); can(c,"stringValue",m_string);
    c = class_("NSArray"); can(c,"isEqual:",m_alike); can(c,"retain",m_self); can(c,"release",m_nothing); can(c,"count",m_count); can(c,"objectAtIndex:",m_at); c = class_("NSMutableArray"); can(c,"init",m_self); can(c,"addObject:",m_add); can(c,"count",m_count); can(c,"objectAtIndex:",m_at); class_("__NSCFType"); class_("AXUIElementRef");
    c = class_("AXUIElement"); can(c,"valueArrayWithAXAttributes:",m_question); can(c,"isEqual:",m_equal); can(c,"retain",m_self); can(c,"release",m_nothing);
    c = class_("AXElement"); can(c,"uiElement",m_ui); can(c,"elementRef",m_ref); can(c,"label",m_label); can(c,"value",m_value); can(c,"identifier",m_identifier); can(c,"traits",m_traits); can(c,"frame",m_frame); can(c,"centerPoint",m_center); can(c,"hasTextEntry",m_no); can(c,"isAccessibleElement",m_yes);
    can(c,"isMap",m_map); can(c,"windowContextId",m_context); can(c,"children",m_windows); can(c,"nativeFocusableElements",m_focus); can(c,"explorerElements",m_explorer); can(c,"visibleElements",m_visible);
    can(&META,"elementWithAXUIElement:",m_element); can(&META,"sharedApplication",m_shared); can(class_("UIApplication"),"applicationState",m_state); can(&META,"alloc",m_alloc); can(&META,"numberWithInt:",m_number);
    APPS[6].pid = OURS[0].pid = FRONT[2].pid = getpid(); pthread_create(&main_thread, NULL, main_loop, NULL);
}

/* ---- checks ---- */
static int fails; static char why_[200];
#define CHECK(c) do { if(!(c)){ fails++; printf("FAIL %d: %s (%s)\n", __LINE__, #c, why_); } } while(0)
static int stop_(void *c){ return c ? __atomic_load_n((int*)c, __ATOMIC_ACQUIRE) : 0; }
static char *run(MocElementQuery q){ if(!q.scale) q.scale = 2; if(!q.max) q.max = 1000; if(q.x == 0) q.x = -1; q.stop = stop_; q.ctx = (void*)&stop_now; *why_ = 0; return moc_input_elements(&q, why_, sizeof why_); }
static int times(const char *s, const char *what){ int n = 0; for(; s && (s = strstr(s, what)); s++) n++; return n; }
static double now(void){ struct timeval t; gettimeofday(&t, NULL); return (double)t.tv_sec * 1000 + (double)t.tv_usec / 1000; }
static void *later(void *ms){ usleep((unsigned)(uintptr_t)ms * 1000); __atomic_store_n(&stop_now, 1, __ATOMIC_RELEASE); return NULL; }
static void stop_after(unsigned ms){ pthread_t t; pthread_create(&t, NULL, later, (void*)(uintptr_t)ms); pthread_detach(t); }
static void balanced(int line){ usleep(20000); for(int i = 0; i < nrefs; i++) if(refs[i]->refs != (refs[i]->all || refs[i] == refs[i]->node->ref)){ fails++; printf("FAIL %d: reference %d of %s: %d\n", line, i, refs[i]->node->label ? refs[i]->node->label : "?", refs[i]->refs); refs[i]->refs = refs[i]->all || refs[i] == refs[i]->node->ref; } }
int main(int argc, char **argv){
    for(int p; (p = getpid()) <= 130 && (p % 10 == 0 || p == 61 || p == 121);){ int s; pid_t c = fork(); if(c){ waitpid(c, &s, 0); return WIFEXITED(s) ? WEXITSTATUS(s) : 134; } }      /* in a box of its own the numbers are small: never that of an imitated application */
    if(argc < 2) return 2;
    setup(); char *s;
    s = run((MocElementQuery){.pid = 100});
    CHECK(s && !strncmp(s, "[{\"text\":\"Title \\\"a\\\"\\u000a\",\"identifier\":\"0\",\"bundleId\":\"com.apple.Preferences\",\"speakThisString\":\"Title \\\"a\\\"\\u000a\",\"speechInputLabel\":\"Title \\\"a\\\"\\u000a\",\"userInputLabels\":[\"Title \\\"a\\\"\\u000a\"],\"x\":32,\"y\":136,\"width\":224,\"height\":105,"
        "\"centerPoint\":{\"x\":144,\"y\":188.500},\"traits\":8590000128,\"traitsDescription\":[\"Header\",\"Scrollable\"],\"hasTextEntry\":false,\"isAccessibleElement\":true,\"isVisible\":true,\"isMap\":false,\"windowContextId\":1800658500,\"windowDisplayId\":1,\"selectedTextRange\":{\"location\":2147483647,\"length\":0}},{", 200));
    CHECK(times(s,"\"text\"") == 5 && times(s,"\"isMap\":true") == 1 && times(s,"\"Toggle\"") == 1 && times(s,"canHit") == 0 && s[strlen(s)-1] == ']' && questions == 5); if(argc > 2) printf("%s\n", s); free(s);
    CHECK(maps == 4);                                                    /* the last one is a neighbour of the one before */
    maps = 0; s = run((MocElementQuery){.pid = 100, .no_map = 1, .no_visible = 1}); CHECK(s && !strstr(s,"isMap") && !strstr(s,"isVisible") && !maps); free(s);
    s = run((MocElementQuery){.pid = 100, .max = 2}); CHECK(times(s,"\"text\"") == 2); free(s);
    s = run((MocElementQuery){.pid = 60}); CHECK(times(s,"Clock\",\"bundle") == 1 && times(s,"\"text\"") == 2); free(s);                             /* twins once */
    s = run((MocElementQuery){.pid = 100, .hits = 1}); CHECK(times(s,"\"canHit\":true") == 3 && times(s,"\"hitVerified\":true") == 5 && times(s,"\"hitTestPoint\":{\"x\":144,") == 1 && times(s,"\"hitTestPointLogical\":{\"x\":72,") == 1); free(s);
    on_top = 1; s = run((MocElementQuery){.pid = 100, .hits = 1}); CHECK(times(s,"\"canHit\":true") == 0); free(s); on_top = 0;                        /* something else is above */
    s = run((MocElementQuery){.x = 100, .y = 500}); CHECK(times(s,"\"text\"") == 1 && strstr(s,"Airplane")); free(s);
    s = run((MocElementQuery){.pid = 60, .x = 60, .y = 420}); CHECK(s && strstr(s,"Mail")); free(s); s = run((MocElementQuery){.pid = 60, .x = 700, .y = 1300}); CHECK(!s && strstr(why_,"-25202")); free(s);
    /* one question about the map for each container and kind of areas; the silent element is asked three things and reported with zeros; without isVisible the slow attribute is not asked */
    maps = silent = longest = 0; s = run((MocElementQuery){.pid = 120}); CHECK(times(s,"\"text\"") == 5 && times(s,"\"isMap\":true") == 2 && times(s,"\"isMap\":false") == 4 && longest == 8); CHECK(maps == 3); CHECK(silent == 3);
    CHECK(s && strstr(s,"\"x\":0,\"y\":0,\"width\":0,\"height\":0,\"centerPoint\":{\"x\":0,\"y\":0},\"traits\":0,\"traitsDescription\":[],\"hasTextEntry\":false,\"isAccessibleElement\":false,\"isMap\":false,\"windowContextId\":0}]")); if(argc > 2) printf("%s\n", s); free(s);
    longest = 0; s = run((MocElementQuery){.pid = 120, .no_visible = 1}); CHECK(times(s,"\"windowDisplayId\":1") == 5 && times(s,"\"bundleId\":\"x\"") == 5 && times(s,"\"userInputLabels\":[\"b\"]") == 1 && times(s,"\"location\":2147483647") == 5 && !strstr(s,"isVisible")); CHECK(longest == 7); if(argc > 2) printf("%s\n", s); free(s);
    longest = 0; s = run((MocElementQuery){.pid = 120, .no_visible = 1, .hits = 1}); CHECK(times(s,"\"hitVerified\"") == 6 && longest == 8); if(argc > 2) printf("%s\n", s); free(s);
    s = run((MocElementQuery){.pid = 130}); CHECK(s && strstr(s,"\"value\":\"7\"") && strstr(s,"\"identifier\":\"id\"") && strstr(s,"\"width\":6")); free(s);      /* the application's own element is asked everything */
    balanced(__LINE__);
    double t = now(); s = run((MocElementQuery){.pid = 80}); CHECK(!s && now() - t < 400); s = run((MocElementQuery){.pid = 80, .children = 1, .depth = 1}); CHECK(s && strstr(s,"\"children\":[{\"text\":\"Leaf\"")); free(s); s = run((MocElementQuery){.pid = 80, .children = 1}); CHECK(s && !strstr(s,"children")); free(s);
    s = run((MocElementQuery){.pid = 100, .sample = 2, .spacing = 40}); CHECK(times(s,"\"text\"") == 5 && strstr(s,"{\"sources\":{\"app.explorerElements\":5,\"hitTest.grid.duplicate\":3},\"partial\":false,\"removed\":[]}]")); free(s);
    /* the grid after the lists: a page behind the icons that has them below itself and leads back to itself; its frame ends the questions */
    s = run((MocElementQuery){.pid = 140, .sample = 2, .merge = 1, .depth = 2, .hits = 1}); if(argc > 2) printf("%s\n", s);
    CHECK(s && strstr(s,"\"app.explorerElements\":3,\"app.numeric.privateChildren\":3,\"hitTest.center\":4,\"hitTest.grid\":1,\"hitTest.grid.coveredRect\":1,\"hitTest.grid.coveredRectSkipped\":152},\"partial\":false,\"removed\":[0,1,3]}]") && times(s,"\"source\":\"hitTest.grid\"") == 1); free(s);
    s = run((MocElementQuery){.pid = 140, .sample = 2, .merge = 1, .hits = 1}); CHECK(s && strstr(s,"\"hitTest.grid\":1,\"hitTest.grid.duplicate\":2},\"partial\":false,\"removed\":[]}]")); free(s);      /* one level: nothing is covered */
    s = run((MocElementQuery){.pid = 140, .sample = 2, .merge = 1, .spacing = 75}); CHECK(s && !strstr(s,"\"removed\":[0") && strstr(s,"duplicate")); free(s); s = run((MocElementQuery){.pid = 90, .sample = 1}); CHECK(!s && strstr(why_,"AX -25204")); s = run((MocElementQuery){.pid = 12345}); CHECK(!s && strstr(why_,"12345"));
    /* our own process is never asked: not by its number, not by a point it covers, not by the hit test of another application's elements */
    s = run((MocElementQuery){.pid = getpid()}); CHECK(!s && strstr(why_,"UIKit")); on_top = 5; state = 0; s = run((MocElementQuery){.x = 30, .y = 30}); CHECK(!s && strstr(why_,"XtouchPR"));
    s = run((MocElementQuery){.pid = 100, .hits = 1}); CHECK(times(s,"\"hitVerified\":true") == 2 && times(s,"\"canHit\":true") == 3); free(s); state = 2; contexts = 1; s = run((MocElementQuery){.x = 30, .y = 30}); CHECK(!s);
    s = run((MocElementQuery){.pid = 60}); CHECK(times(s,"\"text\"") == 2); free(s); contexts = on_top = 0;
    /* a snapshot: the further lists, each element once, its list with it, and the numbers of the lists */
    s = run((MocElementQuery){.pid = 110}); CHECK(s && !strstr(s,"source")); free(s);
    s = run((MocElementQuery){.pid = 110, .merge = 1, .depth = 1, .hits = 1}); if(argc > 2) printf("%s\n", s);
    CHECK(s && times(s,"\"source\":\"app.explorerElements\"") == 2 && times(s,"\"source\":\"app.numeric.nativeFocusableElements\"") == 1 && times(s,"\"source\":\"window.numeric.visibleElements\"") == 1 && times(s,"\"children\":[{\"text\":\"Two\"") == 1);
    CHECK(s && strstr(s,"},{\"sources\":{\"app.explorerElements\":2,\"app.numeric.nativeFocusableElements\":2,\"app.numeric.privateChildren\":3,\"window.numeric.visibleElements\":1,\"hitTest.center\":4},\"partial\":false}]")); free(s);
    s = run((MocElementQuery){.pid = 110, .merge = 1, .max = 1}); CHECK(s && times(s,"\"text\"") == 1 && strstr(s,"\"partial\":false}]")); free(s);
    slow_focus = 1; t = now(); s = run((MocElementQuery){.pid = 110, .merge = 1}); CHECK(s && now() - t < 1500 && times(s,"app.explorerElements\"}") == 2 && !strstr(s,"window.numeric") && strstr(s,"\"partial\":true}]")); free(s); slow_focus = 0;
    balanced(__LINE__);
    /* the background engine has no application object: nothing of ours is on the screen */
    state = 0; s = run((MocElementQuery){.pid = 110, .hits = 1}); CHECK(times(s,"\"hitVerified\":false") == 2); free(s); no_app = 1; on_top = -1; s = run((MocElementQuery){.pid = 110, .hits = 1}); CHECK(times(s,"\"hitVerified\":true") == 2 && times(s,"\"canHit\":true") == 2); free(s); no_app = on_top = 0; state = 2;
    /* a main thread that does not come: one wait of three seconds, not one for every element */
    main_busy = 1; t = now(); s = run((MocElementQuery){.pid = 110, .hits = 1}); CHECK(times(s,"\"hitVerified\":false") == 2 && now() - t < 3500); free(s); pthread_mutex_lock(&qm); main_busy = 0; pthread_cond_signal(&qc); pthread_mutex_unlock(&qm); usleep(100000);
    unsigned long long bit; int names_ = 0; while(moc_input_trait(names_, &bit)) names_++; CHECK(names_ == 58 && !strcmp(moc_input_trait(0,&bit),"Link") && bit == 2 && !strcmp(moc_input_trait(24,&bit),"TabButton") && bit == (1ULL << 28) && !moc_input_trait(-1,&bit));
    balanced(__LINE__);
    /* stop: at once when the main thread is the one that waits, after the running question otherwise */
    on_top = 2; hang_ms = 600; stop_after(60); t = now(); s = run((MocElementQuery){.x = 30, .y = 30}); CHECK(!s && now() - t < 200); on_top = 0; stop_now = 0; usleep(700000);
    main_busy = 1; stop_after(80); t = now(); s = run((MocElementQuery){.x = 30, .y = 30}); CHECK(!s && now() - t < 250); stop_now = 0; pthread_mutex_lock(&qm); main_busy = 0; pthread_cond_signal(&qc); pthread_mutex_unlock(&qm); usleep(100000);
    hang_ms = 1100; t = now(); s = run((MocElementQuery){.pid = 70}); CHECK(!s && now() - t < 1500 && strstr(why_,"-25204")); slow = 1; t = now(); s = run((MocElementQuery){.pid = 100}); CHECK(!s && now() - t < 1500 && strstr(why_,"giữa chừng")); slow = 0;
    hang_ms = 50; stop_after(120); s = run((MocElementQuery){.pid = 70}); CHECK(!s && !strcmp(why_,"đã dừng")); usleep(100000); stop_now = 0;
    balanced(__LINE__);
    /* the switch and its file */
    char marker[1100]; snprintf(marker, sizeof marker, "%s/accessibility-on", argv[1]); struct stat st; unlink(marker);
    moc_input_elements_recover(marker); CHECK(switched == 1); switched = 0; s = run((MocElementQuery){.pid = 100}); CHECK(s && switched == 1 && !stat(marker,&st)); free(s); moc_input_elements_end(); CHECK(switched == 0 && stat(marker,&st)); moc_input_elements_end();
    s = run((MocElementQuery){.pid = 100}); free(s); kept_on = 1; moc_input_elements_end(); CHECK(switched == 1 && stat(marker,&st));                  /* a feature of the user needs it now */
    switched = 0; s = run((MocElementQuery){.pid = 100}); free(s); moc_input_elements_end(); CHECK(switched == 0); kept_on = 0;                       /* that feature was on before: not a reason */
    s = run((MocElementQuery){.pid = 100}); free(s); g_ours = 0; CHECK(!stat(marker,&st)); moc_input_elements_recover(marker); CHECK(switched == 0 && stat(marker,&st));      /* after a crash */
    switched = 0; stop_now = 1; s = run((MocElementQuery){.pid = 100}); CHECK(!s && !switched && stat(marker,&st)); stop_now = 0;                     /* stopped before it began */
    switched = 0; stop_after(300); s = run((MocElementQuery){.pid = 100}); CHECK(!s && !switched && stat(marker,&st)); stop_now = 0;                  /* stopped while the switch settles */
    switched = 1; moc_input_elements_end(); CHECK(switched == 1);                                                                                    /* never turned off when it was on */
    printf(fails ? "ELEMENTS FAILED (%d)\n" : "ELEMENTS OK\n", fails); return fails != 0;
}

#!/usr/bin/env python3
"""apply.py <copy of the repository>: puts the call recorder (trace.c) into the Lua core of that copy. Refuses the repository itself: the instrumented engine is for measuring only."""
import os, re, shutil, sys
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.realpath(sys.argv[1])
if root == os.path.realpath(os.path.join(here, "..", "..")): sys.exit("give a copy, not the repository")
def edit(name, *pairs):
    p = os.path.join(root, name); s = open(p, encoding="utf-8").read()
    for old, new, times in pairs:
        if s.count(old) != times: sys.exit(f"{name}: {s.count(old)} places instead of {times}: {old[:60]!r}")
        s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
shutil.copy(os.path.join(here, "trace.c"), os.path.join(root, "Lua", "ltrace.c"))
edit("Lua/lstate.h", ("  unsigned short callstatus;\n};", "  unsigned short callstatus;\n  struct TraceNode *cov;\n};\nvoid moc_trace_enter(lua_State *, const TValue *, struct CallInfo *, struct CallInfo *, int); void moc_trace_leave(lua_State *, struct CallInfo *, int); void moc_trace_forget(void); void moc_trace_closed(void);\nconst char *moc_trace_called(lua_State *, struct CallInfo *, const char **);", 1))
edit("Lua/lstate.c", ("  ci->u.l.trap = 0;\n  L->nci++;", "  ci->u.l.trap = 0; ci->cov = NULL;\n  L->nci++;", 1), ("  ci->next = ci->previous = NULL;\n", "  ci->next = ci->previous = NULL; ci->cov = NULL;\n", 1),
     ("  close_state(L);\n}\n\n\nvoid luaE_warning", "  close_state(L); moc_trace_closed();\n}\n\n\nvoid luaE_warning", 1))
edit("Lua/lfunc.c", ("void luaF_freeproto (lua_State *L, Proto *f) {\n", "void luaF_freeproto (lua_State *L, Proto *f) {\n  moc_trace_forget();\n", 1))
edit("Lua/ldebug.c", ("static int currentpc (CallInfo *ci) {", "const char *moc_trace_called(lua_State *L, CallInfo *ci, const char **name) { return funcnamefromcall(L, ci, name); }\nstatic int currentpc (CallInfo *ci) {", 1))
edit("Lua/lvm.c", ("if (l_unlikely(L->hookmask)) {\n          StkId ra = RA(i);", "if (1) {\n          StkId ra = RA(i);", 2))
edit("Lua/ldo.c", ("  lua_assert(ci->top.p <= L->stack_last.p);\n  if (l_unlikely(L->hookmask & LUA_MASKCALL)) {", "  moc_trace_enter(L, s2v(func), ci->previous, ci, 0);\n  if (l_unlikely(L->hookmask & LUA_MASKCALL)) {", 1),
     ("      lua_assert(ci->top.p <= L->stack_last.p);\n      return ci;", "      moc_trace_enter(L, s2v(func), ci->previous, ci, 0);\n      return ci;", 1),
     ("      checkstackGCp(L, fsize - delta, func);\n", "      checkstackGCp(L, fsize - delta, func);\n      moc_trace_enter(L, s2v(func), ci, ci, 1);\n", 1),
     ("  /* move results to proper place */\n  moveresults(L, ci->func.p, nres, wanted);\n  /* function", "  moc_trace_leave(L, ci, nres);\n  moveresults(L, ci->func.p, nres, wanted);\n  /* function", 1))
edit("Lua/lauxlib.c", ("                                 const char *name, const char *mode) {\n  LoadS ls;", "                                 const char *name, const char *mode) {\n  extern void moc_trace_script(const char *, size_t, const char *); moc_trace_script(buff, size, name);\n  LoadS ls;", 1))
edit("Lua/lbaselib.c", ("  luaL_setfuncs(L, base_funcs, 0);\n", "  luaL_setfuncs(L, base_funcs, 0); { extern void moc_trace_open(lua_State *); moc_trace_open(L); }\n", 1))
# JavaScript names (js.js), with MOC_TRACE_JS set
shutil.copy(os.path.join(here, "js.inc"), os.path.join(root, "Lua", "compat", "trace_js.inc"))
edit("Lua/compat/ffi_jscore.c", ("static void create(lua_State *L) {", '#include "trace_js.inc"\nstatic void create(lua_State *L) {', 1), ("  int top = lua_gettop(L);\n  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload)", "  trace_js(s->ctx);\n  int top = lua_gettop(L);\n  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_preload)", 1))
# the boxes of the tests let the recorder write
edit("tests/box.sh", ('--bind "$D" "$D"', '--bind "$D" "$D" ${MOC_TRACE_DIR:+--bind "$MOC_TRACE_DIR" "$MOC_TRACE_DIR"}', 1))
edit("tests/parallel.py", ('"--bind", tree, tree,', '"--bind", tree, tree, "--bind", os.environ["MOC_TRACE_DIR"], os.environ["MOC_TRACE_DIR"],', 1))
s = open(os.path.join(root, "tests/run-automation.sh"), encoding="utf-8").read(); s, n = re.subn(r'--bind "\$dir/(\w+)" "\$dir/\1"', r'\g<0> ${MOC_TRACE_DIR:+--bind "$MOC_TRACE_DIR" "$MOC_TRACE_DIR"}', s)
open(os.path.join(root, "tests/run-automation.sh"), "w", encoding="utf-8").write(s); print("instrumented", root, n, "boxes")

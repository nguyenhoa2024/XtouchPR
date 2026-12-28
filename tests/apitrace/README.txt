Which commands do the tests really call? (measuring only: nothing here goes into the app)

  trace.c     the recorder: function, name at the call, caller, line, called, returned, nil/false with its first reason. Compiled only into a copy of the repository.
  apply.py    puts it into the Lua core of a copy (never of the repository itself) and lets tests/box.sh, tests/parallel.py and tests/run-automation.sh keep $MOC_TRACE_DIR writable.
  names.lua   run by the instrumented engine: which function stands behind each name of docs/api/original-*.tsv and of our own list -> <names file>.<host>

A round, from the repository (T = a folder outside it):
  1. copy the working tree to T/tr, then   python3 -I tests/apitrace/apply.py T/tr
  2. in T/tr, with MOC_TRACE_NAMES=T/u and MOC_TRACE_HOST=handbook | net | ext | ffi, run names.lua in the engine of that host: tests/handbook.c, tests/compat-net.sh, tests/extlibs.c, tests/ffi.sh
     T/u: one name a line, "group <tab> module or object <tab> name", groups global, module, object
  3. in T/tr, with MOC_TRACE_DIR=T/calls, run the tests as always: python3 -I tests/parallel.py, tests/handbook.c with tests/handbook/*.lua tests/compat/*.lua, tests/compat-net.sh, tests/ffi.sh, tests/extlibs.c
  4. in the repository:   python3 -I scripts/api_matrix.py collect T/calls T/u.handbook T/u.net T/u.ext T/u.ffi   and   python3 -I scripts/api_matrix.py

The key of a function contains its file and line: steps 2 and 3 need the same copy.
JavaScript: js.js puts a recorder in front of every function of the jscore runtime (MOC_TRACE_JS = a folder with js.js and names.txt, one name a line); the calls go to T/calls/js-<pid>.txt. Two cases that compare classes by identity fail under it (jsnet_stream.lua) and one that prints a function (String(loadCanvas)).
Web: MOC_TRACE_WEB=T/calls/web.txt python3 -I tests/webserver/client.py <server>.

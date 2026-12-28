/* The recorder for JavaScript (js.js), put into the instrumented copy of Lua/compat/ffi_jscore.c by apply.py. $MOC_TRACE_JS: a folder with js.js and names.txt. Lines go to $MOC_TRACE_DIR/js-<pid>.txt */
#include <fcntl.h>
#include <unistd.h>
extern const char *moc_trace_tag(void);
static Val trace_tell(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception) {
  (void)function; (void)self; (void)exception; static char line[70000]; size_t n = 0; const char *dir = getenv("MOC_TRACE_DIR"), *tag = moc_trace_tag(); if (!dir) return JSValueMakeUndefined(ctx);
  n = (size_t)snprintf(line, 100, "%s", tag ? tag : "");
  for (size_t i = 0; i < count; i++) { Str s = JSValueToStringCopy(ctx, args[i], NULL); line[n++] = '\t'; if (s && n < 60000) { size_t w = JSStringGetUTF8CString(s, line + n, 60000 - n > 9000 ? 60000 - n : 9000); for (size_t k = 0; k + 1 < w; k++) if ((unsigned char)line[n + k] < 32) line[n + k] = ' '; n += w ? w - 1 : 0; } if (s) JSStringRelease(s); }
  line[n++] = '\n'; char p[600]; snprintf(p, sizeof p, "%s/js-%d.txt", dir, (int)getpid()); int fd = open(p, O_WRONLY | O_APPEND | O_CREAT, 0644); if (fd >= 0) { ssize_t w = write(fd, line, n); (void)w; close(fd); }
  return JSValueMakeUndefined(ctx);
}
static char *trace_file(const char *dir, const char *name) { char p[600]; snprintf(p, sizeof p, "%s/%s", dir, name); FILE *f = fopen(p, "rb"); if (!f) return NULL; char *b = calloc(1, 400000); size_t n = fread(b, 1, 399999, f); (void)n; fclose(f); return b; }
static void trace_js(Ctx ctx) {
  const char *dir = getenv("MOC_TRACE_JS"); if (!dir) return;
  char *code = trace_file(dir, "js.js"), *list = trace_file(dir, "names.txt"); if (!code || !list) return;
  Val error = NULL; Str c = JSStringCreateWithUTF8CString(code), u = JSStringCreateWithUTF8CString("moc:trace"), l = JSStringCreateWithUTF8CString(list);
  Val f = JSEvaluateScript(ctx, c, NULL, u, 1, &error); if (f && !error) { Val a[2] = {JSObjectMakeFunctionWithCallback(ctx, NULL, trace_tell), JSValueMakeString(ctx, l)}; JSObjectCallAsFunction(ctx, (Obj)(uintptr_t)f, NULL, 2, a, &error); }
  if (error) { Str s = JSValueToStringCopy(ctx, error, NULL); char b[300] = ""; if (s) JSStringGetUTF8CString(s, b, sizeof b); fprintf(stderr, "moc:trace %s\n", b); }
  JSStringRelease(c); JSStringRelease(u); JSStringRelease(l); free(code); free(list);
}

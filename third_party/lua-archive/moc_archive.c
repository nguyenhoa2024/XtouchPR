/* XtouchPR: finds the system's libarchive. */
#define MOC_ARCHIVE_LOADER
#include "moc_archive.h"
#include <dlfcn.h>
#include <string.h>
static void *lib;
void *moc_archive_sym(const char *name) { return dlsym(lib, name); }
int moc_archive_load(lua_State *L) {
    static const char *const where[] = {"/usr/lib/libarchive.2.dylib", "libarchive.so.13", NULL};
    for (int i = 0; where[i] && !lib; i++) lib = dlopen(where[i], RTLD_LAZY | RTLD_LOCAL);
    if (!lib) return luaL_error(L, "module 'archive': this system has no libarchive");
#define X(ret, name, args) if (!dlsym(lib, #name)) return luaL_error(L, "module 'archive': %s is missing", #name);
    MOC_ARCHIVE_FUNCTIONS(X)
    return 0;
}

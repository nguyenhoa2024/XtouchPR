/* What the programs of std_more.lua ask the system: extended attributes, BSD flags, limits, memory, load, logged in users, groups, priorities, host names, kernel messages. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <arpa/inet.h>
#include <dlfcn.h>
#include <errno.h>
#include <grp.h>
#include <limits.h>
#include <netdb.h>
#include <netinet/in.h>
#include <pwd.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#if __has_include(<utmpx.h>)
#include <utmpx.h>
#define MORE_UTMPX 1
#endif
#ifdef __APPLE__
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <mach/processor_info.h>
#include <sys/sysctl.h>
#else
#include <sys/klog.h>
#include <sys/sysinfo.h>
#endif
#include "mocpath.h"                                         /* after every system header */
#include "mocroot.h"
#include "compat/std.h"

static int fail(lua_State *L, int e) { lua_pushnil(L); lua_pushstring(L, strerror(e)); lua_pushinteger(L, e); return 3; }

/* more_attr(op, path, key, link, value): "l" names, "p" value, "w" set, "d" remove an attribute, "r" read, "f" set BSD flags. link: of a symbolic link itself. */
static int l_attr(lua_State *L) {
    const char *op = luaL_checkstring(L, 1), *path = luaL_checkstring(L, 2), *key = luaL_optstring(L, 3, ""), *v = NULL;
    int link = lua_toboolean(L, 4); size_t n = 0; int64_t flags = 0;
    if (*op == 'r') { uint32_t is = 0; if (moc_fs_mark('r', path, "", &is, sizeof is, 0, link) < 0) return fail(L, errno); lua_pushinteger(L, is); return 1; }
    if (*op == 'w') v = luaL_checklstring(L, 5, &n);
    if (*op == 'f') flags = luaL_checkinteger(L, 5);
    if (*op == 'l' || *op == 'p') {
        for (size_t cap = 4096;; cap *= 4) {
            char *b = lua_newuserdatauv(L, cap, 0); ssize_t r = moc_fs_mark(*op, path, key, b, cap, 0, link);
            if (r >= 0) { lua_pushlstring(L, b, (size_t)r); return 1; }
            if (errno != ERANGE || cap >= (size_t)16 << 20) return fail(L, errno);
            lua_pop(L, 1);
        }
    }
    if (moc_fs_mark(*op, path, key, (void *)(uintptr_t)v, n, flags, link) < 0) return fail(L, errno);
    lua_pushboolean(L, 1); return 1;
}

enum { SYS, PATHS_, CONFSTR, CONST };
static const struct { const char *name; int kind; long id; } CONF[] = {
#define S(n) {#n, SYS, _SC_##n}
#define F(n) {#n, PATHS_, _PC_##n}
#define K(n) {#n, CONST, (long)n}
    F(LINK_MAX), F(MAX_CANON), F(MAX_INPUT), F(NAME_MAX), F(PATH_MAX), F(PIPE_BUF), {"_POSIX_CHOWN_RESTRICTED", PATHS_, _PC_CHOWN_RESTRICTED}, {"_POSIX_NO_TRUNC", PATHS_, _PC_NO_TRUNC}, {"_POSIX_VDISABLE", PATHS_, _PC_VDISABLE},
#ifdef _PC_FILESIZEBITS
    F(FILESIZEBITS),
#endif
#ifdef _PC_SYMLINK_MAX
    F(SYMLINK_MAX),
#endif
    S(ARG_MAX), S(BC_BASE_MAX), S(BC_DIM_MAX), S(BC_SCALE_MAX), S(BC_STRING_MAX), S(CHILD_MAX), S(CLK_TCK), S(COLL_WEIGHTS_MAX), S(EXPR_NEST_MAX), S(LINE_MAX), S(NGROUPS_MAX), S(OPEN_MAX), S(PAGESIZE), {"PAGE_SIZE", SYS, _SC_PAGESIZE},
    S(RE_DUP_MAX), S(STREAM_MAX), S(TZNAME_MAX), {"_POSIX_VERSION", SYS, _SC_VERSION}, {"_POSIX_JOB_CONTROL", SYS, _SC_JOB_CONTROL}, {"_POSIX_SAVED_IDS", SYS, _SC_SAVED_IDS}, {"POSIX2_VERSION", SYS, _SC_2_VERSION},
    {"_NPROCESSORS_CONF", SYS, _SC_NPROCESSORS_CONF}, {"_NPROCESSORS_ONLN", SYS, _SC_NPROCESSORS_ONLN}, {"NPROCESSORS_CONF", SYS, _SC_NPROCESSORS_CONF}, {"NPROCESSORS_ONLN", SYS, _SC_NPROCESSORS_ONLN},
#ifdef _SC_PHYS_PAGES
    {"_PHYS_PAGES", SYS, _SC_PHYS_PAGES},
#endif
#ifdef _SC_AVPHYS_PAGES
    {"_AVPHYS_PAGES", SYS, _SC_AVPHYS_PAGES},
#endif
#ifdef _SC_HOST_NAME_MAX
    S(HOST_NAME_MAX),
#endif
#ifdef _SC_LOGIN_NAME_MAX
    S(LOGIN_NAME_MAX),
#endif
#ifdef _SC_IOV_MAX
    S(IOV_MAX),
#endif
#ifdef _SC_ATEXIT_MAX
    S(ATEXIT_MAX),
#endif
    K(CHAR_BIT), K(CHAR_MAX), K(CHAR_MIN), K(INT_MAX), K(INT_MIN), K(SCHAR_MAX), K(SCHAR_MIN), K(SHRT_MAX), K(SHRT_MIN), {"SSIZE_MAX", CONST, LONG_MAX}, K(UCHAR_MAX), K(UINT_MAX), K(USHRT_MAX), {"ULONG_MAX", CONST, -1},
    {"LONG_BIT", CONST, (long)sizeof(long) * CHAR_BIT}, {"WORD_BIT", CONST, (long)sizeof(int) * CHAR_BIT}, {"PATH", CONFSTR, _CS_PATH}, {"CS_PATH", CONFSTR, _CS_PATH},
#ifdef _CS_GNU_LIBC_VERSION
    {"GNU_LIBC_VERSION", CONFSTR, _CS_GNU_LIBC_VERSION},
#endif
};
/* more_conf() -> names; more_conf(name [, path]) -> value or nil for "no limit", kind; message, errno; nothing for an unknown name */
static int l_conf(lua_State *L) {
    size_t count = sizeof CONF / sizeof *CONF; const char *name = luaL_optstring(L, 1, NULL), *path = luaL_optstring(L, 2, NULL);
    if (!name) { lua_createtable(L, (int)count, 0); for (size_t i = 0; i < count; i++) { lua_pushstring(L, CONF[i].name); lua_rawseti(L, -2, (int)i + 1); } return 1; }
#ifdef __linux__
    cpu_set_t set; if (!strcmp(name, "NPROC") && !sched_getaffinity(0, sizeof set, &set)) { lua_pushinteger(L, CPU_COUNT(&set)); return 1; }
#endif
    if (!strcmp(name, "NPROC")) { lua_pushinteger(L, sysconf(_SC_NPROCESSORS_ONLN)); return 1; }
    if (!strcmp(name, "HOSTID")) { lua_pushinteger(L, (uint32_t)gethostid()); return 1; }
    for (size_t i = 0; i < count; i++) if (!strcmp(CONF[i].name, name)) {
        long v = CONF[i].id; char b[1024];
        if (CONF[i].kind == CONFSTR) { size_t n = confstr((int)v, b, sizeof b); lua_pushstring(L, n && n <= sizeof b ? b : ""); lua_pushliteral(L, "string"); return 2; }
        if (CONF[i].kind == PATHS_ && !path) { lua_pushnil(L); lua_pushliteral(L, "path"); return 2; }
        if (CONF[i].kind == PATHS_) { MOC_P1(path); errno = 0; v = pathconf(path, (int)v); } else if (CONF[i].kind == SYS) { errno = 0; v = sysconf((int)v); }
        if (CONF[i].kind != CONST && v == -1) { if (errno) { lua_pushstring(L, strerror(errno)); lua_pushinteger(L, errno); return 2; } lua_pushnil(L); }
        else if (!strcmp(name, "ULONG_MAX")) lua_pushfstring(L, "%s", (snprintf(b, sizeof b, "%lu", ULONG_MAX), b));
        else lua_pushinteger(L, v);
        lua_pushstring(L, CONF[i].kind == PATHS_ ? "path" : CONF[i].kind == SYS ? "sys" : "const"); return 2;
    }
    return 0;
}

static void put(lua_State *L, const char *k, uint64_t v) { lua_pushinteger(L, (lua_Integer)v); lua_setfield(L, -2, k); }
static int l_memory(lua_State *L) {                          /* total bytes, page size, level = free percentage, counts of pages */
    lua_newtable(L); put(L, "page", (uint64_t)sysconf(_SC_PAGESIZE));
#ifdef __APPLE__
    uint64_t total = 0; size_t n = sizeof total; sysctlbyname("hw.memsize", &total, &n, NULL, 0); put(L, "total", total);
    vm_statistics64_data_t v; memset(&v, 0, sizeof v); mach_msg_type_number_t c = HOST_VM_INFO64_COUNT; mach_port_t host = mach_host_self();
    if (host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&v, &c) == KERN_SUCCESS) {
        put(L, "free", v.free_count - v.speculative_count); put(L, "active", v.active_count); put(L, "inactive", v.inactive_count); put(L, "speculative", v.speculative_count); put(L, "throttled", v.throttled_count);
        put(L, "wired down", v.wire_count); put(L, "purgeable", v.purgeable_count); put(L, "purged", v.purges); put(L, "swapins", v.swapins); put(L, "swapouts", v.swapouts);
        put(L, "compressor", v.compressor_page_count); put(L, "compressed", v.compressions); put(L, "decompressed", v.decompressions); put(L, "pageins", v.pageins); put(L, "pageouts", v.pageouts);
    }
    mach_port_deallocate(mach_task_self(), host);
    int level = -1; n = sizeof level; if (sysctlbyname("kern.memorystatus_level", &level, &n, NULL, 0) || level < 0) level = total ? (int)((uint64_t)(v.free_count + v.inactive_count) * (uint64_t)sysconf(_SC_PAGESIZE) * 100 / total) : 0;
    put(L, "level", (uint64_t)level);
#else
    struct sysinfo s; if (sysinfo(&s)) return fail(L, errno);
    uint64_t unit = s.mem_unit, page = (uint64_t)sysconf(_SC_PAGESIZE); put(L, "total", s.totalram * unit); put(L, "free", s.freeram * unit / page); put(L, "level", s.totalram ? s.freeram * 100 / s.totalram : 0);
#endif
    return 1;
}
static int l_load(lua_State *L) { double v[3] = {0, 0, 0}; if (getloadavg(v, 3) < 0) return fail(L, ENOTSUP); for (int i = 0; i < 3; i++) lua_pushnumber(L, v[i]); return 3; }
static int l_pset(lua_State *L) {                            /* tasks, threads, load, Mach factor of the default processor set; nothing where there is none */
#ifdef __APPLE__
    kern_return_t (*def)(host_t, processor_set_name_t *), (*stat_)(processor_set_name_t, processor_set_flavor_t, processor_set_info_t, mach_msg_type_number_t *);
    *(void **)&def = dlsym(RTLD_DEFAULT, "processor_set_default"); *(void **)&stat_ = dlsym(RTLD_DEFAULT, "processor_set_statistics");
    processor_set_name_t set = MACH_PORT_NULL; struct processor_set_load_info v; mach_msg_type_number_t n = PROCESSOR_SET_LOAD_INFO_COUNT; mach_port_t host = mach_host_self(); kern_return_t r = KERN_FAILURE;
    memset(&v, 0, sizeof v); if (def && stat_ && def(host, &set) == KERN_SUCCESS) { r = stat_(set, PROCESSOR_SET_LOAD_INFO, (processor_set_info_t)&v, &n); mach_port_deallocate(mach_task_self(), set); }
    mach_port_deallocate(mach_task_self(), host); if (r != KERN_SUCCESS) return 0;
    lua_pushinteger(L, v.task_count); lua_pushinteger(L, v.thread_count); lua_pushnumber(L, v.load_average / (double)LOAD_SCALE); lua_pushnumber(L, v.mach_factor / (double)LOAD_SCALE); return 4;
#else
    (void)L; return 0;
#endif
}
static int l_users(lua_State *L) {
    lua_newtable(L);
#ifdef MORE_UTMPX
    int n = 0; void (*first)(void), (*last)(void); struct utmpx *(*next)(void);              /* looked up at run time: an SDK may hide them */
    *(void **)&first = dlsym(RTLD_DEFAULT, "setutxent"); *(void **)&next = dlsym(RTLD_DEFAULT, "getutxent"); *(void **)&last = dlsym(RTLD_DEFAULT, "endutxent");
    if (!first || !next || !last) return 1;
    first();
    for (struct utmpx *u; (u = next());) if (u->ut_type == USER_PROCESS && u->ut_user[0]) {
        lua_newtable(L);
        lua_pushlstring(L, u->ut_user, strnlen(u->ut_user, sizeof u->ut_user)); lua_setfield(L, -2, "user"); lua_pushlstring(L, u->ut_line, strnlen(u->ut_line, sizeof u->ut_line)); lua_setfield(L, -2, "line");
        lua_pushlstring(L, u->ut_host, strnlen(u->ut_host, sizeof u->ut_host)); lua_setfield(L, -2, "host"); put(L, "time", (uint64_t)u->ut_tv.tv_sec); put(L, "pid", (uint64_t)u->ut_pid);
        lua_rawseti(L, -2, ++n);
    }
    last();
#endif
    return 1;
}
static int l_login(lua_State *L) { char b[256]; if (getlogin_r(b, sizeof b) || !*b) return 0; lua_pushstring(L, b); return 1; }
static int l_groups(lua_State *L) {                          /* ids of a user's groups, his own first; without a name those of this process */
    const char *name = luaL_optstring(L, 1, NULL); gid_t ids[256]; int n = 256; gid_t own;
    if (name) {
        struct passwd *p = getpwnam(name); if (!p) return 0;
        own = p->pw_gid;
#ifdef __APPLE__
        int list[256]; if (getgrouplist(name, (int)own, list, &n) < 0) n = 256;
        for (int i = 0; i < n; i++) ids[i] = (gid_t)list[i];
#else
        if (getgrouplist(name, own, ids, &n) < 0) n = 256;
#endif
    } else { own = getegid(); if ((n = getgroups(256, ids)) < 0) n = 0; }
    lua_newtable(L); lua_pushinteger(L, own); lua_rawseti(L, -2, 1);
    for (int i = 0, k = 1; i < n; i++) { int seen = ids[i] == own; for (int j = 0; j < i && !seen; j++) seen = ids[j] == ids[i]; if (!seen) { lua_pushinteger(L, ids[i]); lua_rawseti(L, -2, ++k); } }
    return 1;
}
static void account(lua_State *L, const struct passwd *p) {
    lua_pushfstring(L, "%s:%s:%I:%I:%s:%s:%s", p->pw_name, p->pw_passwd ? p->pw_passwd : "*", (LUAI_UACINT)p->pw_uid, (LUAI_UACINT)p->pw_gid, p->pw_gecos ? p->pw_gecos : "", p->pw_dir ? p->pw_dir : "", p->pw_shell ? p->pw_shell : "");
}
static void group(lua_State *L, const struct group *g) {
    luaL_Buffer b; luaL_buffinit(L, &b); lua_pushfstring(L, "%s:%s:%I:", g->gr_name, g->gr_passwd ? g->gr_passwd : "*", (LUAI_UACINT)g->gr_gid); luaL_addvalue(&b);
    for (int i = 0; g->gr_mem && g->gr_mem[i]; i++) { if (i) luaL_addchar(&b, ','); luaL_addstring(&b, g->gr_mem[i]); }
    luaL_pushresult(&b);
}
static int l_account(lua_State *L) {                         /* more_account("passwd" | "group" [, name or id]) -> its line, nothing when there is none; alone: all lines */
    int users = *luaL_checkstring(L, 1) == 'p', n = 0, id = lua_isinteger(L, 2); const char *name = id ? NULL : luaL_optstring(L, 2, NULL);
    if (id || name) {
        if (users) { struct passwd *p = id ? getpwuid((uid_t)lua_tointeger(L, 2)) : getpwnam(name); if (!p) return 0; account(L, p); }
        else { struct group *g = id ? getgrgid((gid_t)lua_tointeger(L, 2)) : getgrnam(name); if (!g) return 0; group(L, g); }
        return 1;
    }
    lua_newtable(L);
    if (users) { setpwent(); for (struct passwd *p; (p = getpwent());) { account(L, p); lua_rawseti(L, -2, ++n); } endpwent(); }
    else { setgrent(); for (struct group *g; (g = getgrent());) { group(L, g); lua_rawseti(L, -2, ++n); } endgrent(); }
    return 1;
}
static int l_prio(lua_State *L) {                            /* more_prio("p"|"g"|"u", id [, value]) -> the priority now in force */
    const char *w = luaL_checkstring(L, 1); int which = *w == 'g' ? PRIO_PGRP : *w == 'u' ? PRIO_USER : PRIO_PROCESS; id_t id = (id_t)luaL_checkinteger(L, 2);
    if (!lua_isnoneornil(L, 3) && moc_root_priority(which, id, (int)luaL_checkinteger(L, 3))) return fail(L, errno);
    errno = 0; int v = getpriority(which, id); if (v == -1 && errno) return fail(L, errno);
    lua_pushinteger(L, v); return 1;
}
static int l_host(lua_State *L) {                            /* more_host(name [, "ahosts" | "ahostsv4" | "ahostsv6"]) -> {{address, names}…}; alone: one family, IPv6 before IPv4 */
    const char *name = luaL_checkstring(L, 1), *kind = luaL_optstring(L, 2, NULL); char b[INET6_ADDRSTRLEN]; int n = 0;
    lua_newtable(L);
    if (!kind) {
        unsigned char raw[16]; int family = inet_pton(AF_INET, name, raw) == 1 ? AF_INET : inet_pton(AF_INET6, name, raw) == 1 ? AF_INET6 : 0;
        struct hostent *h = family ? gethostbyaddr(raw, family == AF_INET ? 4 : 16, family) : gethostbyname2(name, AF_INET6); if (!h && !family) h = gethostbyname2(name, AF_INET);
        for (int i = 0; h && h->h_addr_list[i]; i++) {
            if (!inet_ntop(h->h_addrtype, h->h_addr_list[i], b, sizeof b)) continue;
            lua_newtable(L); lua_pushstring(L, b); lua_rawseti(L, -2, 1);
            luaL_Buffer t; luaL_buffinit(L, &t); luaL_addstring(&t, h->h_name); for (int k = 0; h->h_aliases && h->h_aliases[k]; k++) { luaL_addchar(&t, ' '); luaL_addstring(&t, h->h_aliases[k]); }
            luaL_pushresult(&t); lua_rawseti(L, -2, 2); lua_rawseti(L, -2, ++n);
        }
        return 1;
    }
    struct addrinfo want, *all = NULL; memset(&want, 0, sizeof want); want.ai_socktype = SOCK_STREAM; want.ai_flags = AI_CANONNAME;
    want.ai_family = !strcmp(kind, "ahostsv4") ? AF_INET : !strcmp(kind, "ahostsv6") ? AF_INET6 : AF_UNSPEC;
    if (getaddrinfo(name, NULL, &want, &all)) return 1;
    for (struct addrinfo *i = all; i; i = i->ai_next) {
        const void *a = i->ai_family == AF_INET ? (const void *)&((struct sockaddr_in *)(void *)i->ai_addr)->sin_addr : (const void *)&((struct sockaddr_in6 *)(void *)i->ai_addr)->sin6_addr;
        if (!inet_ntop(i->ai_family, a, b, sizeof b)) continue;
        lua_newtable(L); lua_pushstring(L, b); lua_rawseti(L, -2, 1); lua_pushstring(L, all->ai_canonname ? all->ai_canonname : name); lua_rawseti(L, -2, 2); lua_rawseti(L, -2, ++n);
    }
    freeaddrinfo(all); return 1;
}
static int l_dmesg(lua_State *L) {
    size_t cap = 60000; char *b = lua_newuserdatauv(L, cap, 0);
#ifdef __APPLE__
    int n = moc_root_proc(3, 0, 0, 0, b, (int)cap);
#else
    int n = klogctl(3, b, (int)cap);
#endif
    if (n < 0 || (n == 0 && errno)) return fail(L, errno ? errno : EPERM);
    lua_pushlstring(L, b, (size_t)n); return 1;
}
/* more_task(pid) -> seconds of processor time, resident bytes, virtual bytes, running threads, priority; nothing when the process has gone */
static int l_task(lua_State *L) {
#ifdef __APPLE__
    struct { uint64_t virtual_size, resident_size, user, system, threads_user, threads_system; int32_t policy, faults, pageins, cow, sent, received, mach, unix_, csw, threads, running, priority; } t;
    static mach_timebase_info_data_t base; if (!base.denom) mach_timebase_info(&base);
    if (moc_root_proc(0, (int)luaL_checkinteger(L, 1), 4 /* PROC_PIDTASKINFO */, 0, &t, (int)sizeof t) < (int)sizeof t) return 0;
    lua_pushnumber(L, (double)(t.user + t.system) * base.numer / base.denom / 1e9); lua_pushinteger(L, (lua_Integer)t.resident_size); lua_pushinteger(L, (lua_Integer)t.virtual_size); lua_pushinteger(L, t.running); lua_pushinteger(L, t.priority); return 5;
#else
    (void)L; return 0;
#endif
}
/* more_sysctl(name) -> its value as sysctl(8) prints it | nil, message, errno; more_sysctl() -> array of all names. The kernel tells the kind and the format of each value. */
static int l_sysctl(lua_State *L) {
#ifdef __APPLE__
    int mib[CTL_MAXNAME], q[CTL_MAXNAME + 2]; size_t n = CTL_MAXNAME;
    if (lua_isnoneornil(L, 1)) {
        size_t len = 1; int k = 0; q[0] = 0; q[1] = 2; q[2] = 1; lua_newtable(L);
        while (k < 8000) {
            int next[CTL_MAXNAME]; size_t size = sizeof next; char name[512]; size_t nl = sizeof name;
            if (sysctl(q, (u_int)len + 2, next, &size, NULL, 0)) break;
            len = size / sizeof(int); memcpy(q + 2, next, size); q[1] = 1;
            int bad = sysctl(q, (u_int)len + 2, name, &nl, NULL, 0); q[1] = 2; if (bad) break;
            lua_pushstring(L, name); lua_rawseti(L, -2, ++k);
        }
        return 1;
    }
    if (sysctlnametomib(luaL_checkstring(L, 1), mib, &n)) return fail(L, errno);
    struct { unsigned kind; char fmt[1020]; } how; size_t size = sizeof how; memset(&how, 0, sizeof how); q[0] = 0; q[1] = 4; memcpy(q + 2, mib, n * sizeof(int));
    if (sysctl(q, (u_int)n + 2, &how, &size, NULL, 0)) return fail(L, errno);
    if ((how.kind & 15) == CTLTYPE_NODE) return fail(L, EISDIR);
    size = 0; if (sysctl(mib, (u_int)n, NULL, &size, NULL, 0)) return fail(L, errno);
    size += size / 4 + 64; char *b = lua_newuserdatauv(L, size + 1, 0); if (sysctl(mib, (u_int)n, b, &size, NULL, 0)) return fail(L, errno); b[size] = 0;
    const char *f = how.fmt; char t[400]; int u = f[0] && f[1] == 'U';
    if ((how.kind & 15) == CTLTYPE_STRING || *f == 'A') { lua_pushlstring(L, b, strnlen(b, size)); return 1; }
    if (*f == 'I' || *f == 'L' || *f == 'Q') {
        size_t w = *f == 'I' ? 4 : 8; luaL_Buffer o; luaL_buffinit(L, &o); if (size && size < w) w = size;
        for (size_t i = 0; w >= 4 && i + w <= size; i += w) {
            int32_t v4 = 0; int64_t v8 = 0; memcpy(w == 4 ? (void *)&v4 : (void *)&v8, b + i, w);
            if (w == 4) snprintf(t, sizeof t, u ? "%s%u" : "%s%d", i ? " " : "", v4); else snprintf(t, sizeof t, u ? "%s%llu" : "%s%lld", i ? " " : "", (long long)v8);
            luaL_addstring(&o, t);
        }
        luaL_pushresult(&o); return 1;
    }
    if (!strcmp(f, "S,timeval") && size >= sizeof(struct timeval)) {
        struct timeval v; memcpy(&v, b, sizeof v); time_t s = v.tv_sec; char d[40] = ""; ctime_r(&s, d); d[strcspn(d, "\n")] = 0;
        snprintf(t, sizeof t, "{ sec = %lld, usec = %d } %s", (long long)v.tv_sec, (int)v.tv_usec, d);
    } else if (!strcmp(f, "S,loadavg") && size >= sizeof(struct loadavg)) {
        struct loadavg v; memcpy(&v, b, sizeof v); double k = v.fscale ? (double)v.fscale : 1; snprintf(t, sizeof t, "{ %.2f %.2f %.2f }", v.ldavg[0] / k, v.ldavg[1] / k, v.ldavg[2] / k);
    } else if (!strcmp(f, "S,clockinfo") && size >= sizeof(struct clockinfo)) {
        struct clockinfo v; memcpy(&v, b, sizeof v); snprintf(t, sizeof t, "{ hz = %d, tick = %d, tickadj = %d, profhz = %d, stathz = %d }", v.hz, v.tick, v.tickadj, v.profhz, v.stathz);
    } else if (!strcmp(f, "S,xsw_usage") && size >= sizeof(struct xsw_usage)) {
        struct xsw_usage v; memcpy(&v, b, sizeof v); double m = 1048576; snprintf(t, sizeof t, "total = %.2fM  used = %.2fM  free = %.2fM %s", (double)v.xsu_total / m, (double)v.xsu_used / m, (double)v.xsu_avail / m, v.xsu_encrypted ? " (encrypted)" : "");
    } else { lua_pushnil(L); lua_pushliteral(L, "opaque"); lua_pushinteger(L, 0); return 3; }
    lua_pushstring(L, t); return 1;
#else
    return fail(L, ENOSYS);
#endif
}
void moc_std_more(lua_State *L) {
    static const luaL_Reg fns[] = {{"more_attr", l_attr}, {"more_conf", l_conf}, {"more_memory", l_memory}, {"more_load", l_load}, {"more_pset", l_pset}, {"more_users", l_users}, {"more_login", l_login},
        {"more_groups", l_groups}, {"more_account", l_account}, {"more_prio", l_prio}, {"more_host", l_host}, {"more_dmesg", l_dmesg}, {"more_sysctl", l_sysctl}, {"more_task", l_task}, {NULL, NULL}};
    luaL_setfuncs(L, fns, 0);
}

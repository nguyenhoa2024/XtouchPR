/* iOS/CompatSystem.c: the system natives of Lua/compat/system.lua (weak in Lua/compat/system.c: absent on other systems) and two calls that CompatSystem.swift makes. */
#ifndef MOC_COMPAT_SYSTEM_H
#define MOC_COMPAT_SYSTEM_H
struct lua_State;
/* Adds the functions to the table on the top of the stack. */
void moc_compat_system_host(struct lua_State *L);
/* Main thread. op 0: only look, 1: answer, 2: reject or hang up. Number of calls, -1 = not available; *who: number or address of the first one, from malloc. */
int moc_cs_call(int op, char **who);
/* 1 = installed; otherwise *why, from malloc. Takes as long as installd needs. */
int moc_cs_install(const char *path, char **why);
#endif

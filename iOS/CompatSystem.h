/* iOS/CompatSystem.c: the system natives of Lua/compat/system.lua (weak in Lua/compat/system.c: absent on other systems) and two calls that CompatSystem.swift makes. */
#ifndef MOC_COMPAT_SYSTEM_H
#define MOC_COMPAT_SYSTEM_H
struct lua_State;
/* Adds the functions to the table on the top of the stack. */
void moc_compat_system_host(struct lua_State *L);
/* Main thread. op 0: only look, 1: answer, 2: reject or hang up. Number of calls, -1 = not available; *who: number or address of the first one, from malloc. */
int moc_cs_call(int op, char **who);
/* Orientation of the application in front: 0 home at the bottom, 1 right, 2 left, 3 top, -1 = not known. Inside an autorelease pool. */
int moc_cs_front_orien(void);
/* ui_element.springboard_state(): what the accessibility server of SpringBoard says. Each -1 when it does not tell. 0 = asked, 1 = no answer now (asked again after a few seconds) */
int moc_cs_springboard(int *alert, int *frontmost, int *focused, int *top);
int moc_cs_stay_lit(void);                  /* the display does not go dark for another turn of the auto-lock time. 0 = done */
int moc_cs_allow_notifications(const char *bid);    /* without the question of iOS. 0 = allowed now */
/* Applications of the home screen, one per line: identifier, name in `language` ("en"), version, type, bundle path, data path, each with a tab behind it. NULL = the system does not answer.
   Caller frees. Inside an autorelease pool. */
char *moc_cs_home_apps(const char *language);
/* 1 = installed; otherwise *why, from malloc. Takes as long as installd needs. */
int moc_cs_install(const char *path, char **why);
#endif

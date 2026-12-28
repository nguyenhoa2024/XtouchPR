/* Plays iOS/CompatSystem.c for tests/compat/system*.lua: QQ (com.tencent.mqq, pid 501) is in front, com.idle is installed only. For other scripts the table stays empty, as outside iOS. */
#include "lauxlib.h"
static int system_natives;
static int sn_switch[8], sn_wifi_left; static char sn_wifi_error[64], sn_badge[64], sn_setting[64], sn_profile[64];
static int sn_is(lua_State *L, const char *b){ return !strcmp(luaL_checkstring(L,1), b); }
static int sn_mt(lua_State *L){ luaL_checktype(L,1,LUA_TTABLE); return 0; }
static int sn_front(lua_State *L){ lua_pushliteral(L,"com.tencent.mqq"); return 1; }
static int sn_pid(lua_State *L){ lua_pushinteger(L, sn_is(L,"com.tencent.mqq") ? 501 : sn_is(L,"com.apple.springboard") ? 60 : 0); return 1; }
static int sn_app(lua_State *L){
    const char *w = luaL_checkstring(L,2); if(sn_is(L,"com.jailbreak.files") && (!strcmp(w,"bundle") || !strcmp(w,"name_in"))){ lua_pushstring(L, *w == 'b' ? "/j/Files.app" : "Files"); return 1; } if(!sn_is(L,"com.tencent.mqq") && !sn_is(L,"com.idle")) return 0;
    if(!strcmp(w,"plugins")){ if(luaL_dostring(L,"return {{bid='com.tencent.mqq.share', bundle_path='/b/QQ.app/PlugIns/s.appex', data_path='/d/s'}}")) return lua_error(L); return 1; }
    if(!strcmp(w,"entitlements")){ if(luaL_dostring(L,"return {['application-identifier']='T.com.tencent.mqq'}")) return lua_error(L); return 1; }
    if(!strcmp(w,"name_in")){ lua_pushfstring(L, "QQ-%s", luaL_checkstring(L,3)); return 1; }
    if(!strcmp(w,"data") && sn_is(L,"com.idle")) return 0;
    lua_pushstring(L, !strcmp(w,"idfv") ? "308AD529-0000-0000-0000-000000000000" : !strcmp(w,"team") ? "TEAM123456" : !strcmp(w,"type") ? "User" : !strcmp(w,"version") ? "2.10" : "/b/QQ.app"); return 1;
}
static int sn_apps(lua_State *L){ if(luaL_dostring(L,"return {{id='com.tencent.mqq',hidden=false},{id='com.apple.siri',hidden=true},{id='com.idle',hidden=false},{id='com.apple.webapp',hidden=false}}")) return lua_error(L); return 1; }
static int sn_shown(lua_State *L){ if(luaL_dostring(L,"return {'com.idle','com.jailbreak.files','com.tencent.mqq'}")) return lua_error(L); return 1; }
static int sn_icon(lua_State *L){ lua_pushfstring(L, "PNG %s %d", luaL_checkstring(L,1), (int)luaL_checknumber(L,2)); return 1; }
static int sn_process(lua_State *L){ lua_newtable(L); if(luaL_checkinteger(L,1) == 501){ lua_pushliteral(L,"com.tencent.mqq"); lua_setfield(L,-2,"SBApplicationStateDisplayIDKey"); lua_pushinteger(L,8); lua_setfield(L,-2,"SBApplicationStateKey"); } return 1; }
static int sn_state(lua_State *L){ lua_pushinteger(L, luaL_checkinteger(L,1) == 501 ? 8 : 0); return 1; }
static int sn_playing(lua_State *L){ lua_pushliteral(L,""); return 1; }
static int sn_badge_(lua_State *L){ if(!sn_is(L,"com.tencent.mqq")) return 0; snprintf(sn_badge,sizeof sn_badge,"%s",luaL_checkstring(L,2)); lua_pushboolean(L,1); return 1; }
static int sn_badge_seen(lua_State *L){ lua_pushstring(L,sn_badge); return 1; }
static int sn_switch_(lua_State *L){
    static const char *const names[] = {"wifi","airplane","data","assistive","motion","slide","mute","rotation"}; const char *n = luaL_checkstring(L,1);
    for(int i=0;i<8;i++) if(!strcmp(n,names[i])){ if(!lua_isnoneornil(L,2)) sn_switch[i] = lua_toboolean(L,2); lua_pushboolean(L,sn_switch[i]); return 1; }
    return 0;                                                                     /* auto_brightness, location: not available */
}
static int sn_gestalt(lua_State *L){
    if(sn_is(L,"ProductType")) lua_pushliteral(L,"iPhone8,1"); else if(sn_is(L,"UniqueChipID")) lua_pushinteger(L,(lua_Integer)1 << 50); else if(sn_is(L,"main-screen-scale")) lua_pushnumber(L,2); else if(sn_is(L,"SerialNumber")) lua_pushliteral(L,"F17"); else return 0;
    return 1;
}
static int sn_restriction(lua_State *L){                                          /* 0 = "forceLimitAdTracking", 1 = "allowApplePersonalizedAdvertising"; other names have no value */
    static int now[2] = {0, 1}; int i = sn_is(L,"forceLimitAdTracking") ? 0 : sn_is(L,"allowApplePersonalizedAdvertising") ? 1 : -1; if(i < 0) return 0;
    if(!lua_isnoneornil(L,2)) now[i] = lua_toboolean(L,2); lua_pushboolean(L,now[i]); return 1;
}
static int sn_setting_(lua_State *L){ snprintf(sn_setting,sizeof sn_setting,"%s=%s",luaL_checkstring(L,1),luaL_checkstring(L,2)); lua_pushboolean(L,1); return 1; }
static int sn_wifi_start(lua_State *L){ if(sn_wifi_left > 0){ lua_pushboolean(L,0); return 1; } const char *s = luaL_optstring(L,2,NULL); sn_wifi_left = 3; snprintf(sn_wifi_error,sizeof sn_wifi_error,"%s", s && strcmp(s,"home") ? "Wi-Fi: network not found" : ""); lua_pushboolean(L,1); return 1; }
static int sn_wifi_state(lua_State *L){ int busy = sn_wifi_left > 0 && --sn_wifi_left > 0; lua_pushboolean(L,busy); lua_pushboolean(L,0); lua_pushstring(L, busy ? "" : sn_wifi_error); return 3; }
static int sn_wifi_list(lua_State *L){ if(luaL_dostring(L,"return {{SSID='home', channel=36}}")) return lua_error(L); return 1; }
static int sn_lsof(lua_State *L){ if(luaL_dostring(L,"return {openfiles={{fd=3,path='/f'}}, opensockets={}}")) return lua_error(L); (void)luaL_checkinteger; return 1; }
static int sn_profiles(lua_State *L){ lua_newtable(L); if(*sn_profile){ lua_pushstring(L,sn_profile); lua_rawseti(L,-2,1); } return 1; }
static int sn_profile_(lua_State *L){ if(!*sn_profile || !sn_is(L,sn_profile)) return 0; if(sn_is(L,"legacy")) return luaL_dostring(L,"return {identifier='legacy', displayName='Old', installDate=1766900000.25, data='raw'}") ? lua_error(L) : 1; if(luaL_dostring(L,"return {PayloadIdentifier='test.profile', PayloadDisplayName='Test', PayloadVersion=1, InstallDate=1766900000.25, ProfileWasEncrypted=false, PayloadContent={{PayloadType='com.apple.wifi.managed', PayloadExpirationDate=1766900000.5}}}")) return lua_error(L); lua_pushliteral(L,"data"); return 2; }
static int sn_profile_add(lua_State *L){ (void)luaL_checkstring(L,1); snprintf(sn_profile,sizeof sn_profile,"%s",sn_is(L,"legacy")?"legacy":"test.profile"); lua_pushstring(L,sn_profile); return 1; }
static int sn_profile_remove(lua_State *L){ if(*sn_profile && sn_is(L,sn_profile)) *sn_profile = 0; lua_pushboolean(L,1); return 1; }
static int sn_macs(lua_State *L){ lua_newtable(L); lua_pushliteral(L,"00:00:00:00:00:01"); lua_setfield(L,-2,"lo"); return 1; }
/* The root process (iOS/RootSystem.c): remembers the request, answers what the script set with _test_root(code, answer). */
static char rs_op[64], rs_json[8192], rs_answer[2048]; static int rs_code = -1;
int moc_rs_call(const char *op, const char *json, char **out, int (*stop)(void)){
    (void)stop;
    if(!system_natives){ *out = strdup("{\"error\":\"posix_spawn as root: Operation not permitted\"}"); return -1; }
    snprintf(rs_op,sizeof rs_op,"%s",op); snprintf(rs_json,sizeof rs_json,"%s",json); *out = *rs_answer ? strdup(rs_answer) : NULL; return rs_code;
}
static int sn_root(lua_State *L){
    if(lua_gettop(L)){ rs_code = (int)luaL_checkinteger(L,1); snprintf(rs_answer,sizeof rs_answer,"%s",luaL_optstring(L,2,"")); *rs_op = *rs_json = 0; return 0; }
    lua_pushstring(L,rs_op); lua_pushstring(L,rs_json); return 2;
}
static int rs_respring; static int sn_respring(lua_State *L){ if(lua_isboolean(L,1)){ rs_respring = 0; return 0; } rs_respring++; lua_pushboolean(L,1); return 1; }
static int sn_respring_seen(lua_State *L){ lua_pushinteger(L,rs_respring); return 1; }
static int sn_no(lua_State *L){ lua_pushboolean(L,0); return 1; }
void moc_compat_system_host(lua_State *L){
    static const luaL_Reg fns[] = {{"array_metatable",sn_mt},{"front",sn_front},{"pid",sn_pid},{"app",sn_app},{"apps",sn_apps},{"icon",sn_icon},{"shown",sn_shown},{"process",sn_process},{"state",sn_state},{"playing",sn_playing},{"badge",sn_badge_},{"switch",sn_switch_},{"gestalt",sn_gestalt},{"global_setting",sn_setting_},{"restriction",sn_restriction},
        {"wifi_start",sn_wifi_start},{"wifi_state",sn_wifi_state},{"wifi_list",sn_wifi_list},{"lsof",sn_lsof},{"profiles",sn_profiles},{"profile",sn_profile_},{"profile_add",sn_profile_add},{"profile_remove",sn_profile_remove},{"macs",sn_macs},{"respring",sn_respring},{"halt",sn_no},{"reboot",sn_no},{NULL,NULL}};
    if(!system_natives) return;
    luaL_setfuncs(L,fns,0); lua_pushcfunction(L,sn_badge_seen); lua_setglobal(L,"_test_badge"); lua_pushcfunction(L,sn_root); lua_setglobal(L,"_test_root"); lua_pushcfunction(L,sn_respring_seen); lua_setglobal(L,"_test_respring");
}

/* require('simulated_location'): simulated locations for the whole device. Arguments, results and messages as the original gives them (observed 2026-12-25, version 1.3.8-20261225).
   The system side is iOS/LocationSim.c. When iOS will not obey (no entitlement com.apple.locationd.simulation, or not on iOS) every action answers nil and the reason after its arguments were checked. */
#define _POSIX_C_SOURCE 200809L
#include <math.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include "compat.h"
#define MOC_LOCSIM_API __attribute__((weak))
#include "../../iOS/LocationSim.h"

#define SESSION "simulated_location.session"
typedef struct { void *manager; int closed, started; } Session;

static double now(void){ struct timespec t; clock_gettime(CLOCK_REALTIME, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
/* The manager of the session, or NULL with nil and the reason pushed. */
static void *manager(lua_State *L, Session *s){
    if(s->manager) return s->manager;
    const char *why = !moc_locsim_open || !moc_locsim_refusal ? "simulated_location: only on iOS" : moc_locsim_refusal();
    if(!why && !(s->manager = moc_locsim_open())) why = "simulated_location: this iOS has no CLSimulationManager";
    if(why){ lua_pushnil(L); lua_pushstring(L, why); return NULL; }
    return s->manager;
}
static Session *session(lua_State *L){
    Session *s = luaL_checkudata(L, 1, SESSION);
    if(s->closed) luaL_error(L, "simulated location session is closed");
    return s;
}
/* The session behind simulated_location.set, append and reset: one per script. */
static Session *shared(lua_State *L){
    if(lua_getfield(L, LUA_REGISTRYINDEX, "moc.simulated_location") != LUA_TUSERDATA){
        lua_pop(L, 1);
        Session *s = lua_newuserdatauv(L, sizeof *s, 0); memset(s, 0, sizeof *s); luaL_setmetatable(L, SESSION);
        lua_pushvalue(L, -1); lua_setfield(L, LUA_REGISTRYINDEX, "moc.simulated_location");
    }
    Session *s = lua_touserdata(L, -1); lua_pop(L, 1); s->closed = 0; return s;
}
/* t[a] or t[b] as a number into *out. 1 = there. A value that is no number is an error of the argument, worded as the original does (argument #-1). */
static int field(lua_State *L, int t, const char *a, const char *b, double *out){
    if(lua_getfield(L, t, a) == LUA_TNIL && b){ lua_pop(L, 1); lua_getfield(L, t, b); }
    if(lua_isnil(L, -1)){ lua_pop(L, 1); return 0; }
    *out = luaL_checknumber(L, -1); lua_pop(L, 1); return 1;
}
static void coordinates(lua_State *L, int t, MocSimLocation *o){
    if(!field(L, t, "latitude", "lat", &o->latitude)) luaL_error(L, "location field 'latitude' is required");
    if(!field(L, t, "longitude", "lon", &o->longitude)) luaL_error(L, "location field 'longitude' is required");
}
static void options(lua_State *L, int t, MocSimLocation *o){
    field(L, t, "altitude", NULL, &o->altitude); field(L, t, "horizontal_accuracy", "horizontalAccuracy", &o->horizontal_accuracy); field(L, t, "vertical_accuracy", "verticalAccuracy", &o->vertical_accuracy);
    field(L, t, "course", NULL, &o->course); field(L, t, "speed", NULL, &o->speed); field(L, t, "timestamp", NULL, &o->timestamp);
}
static const char *place_wrong(const MocSimLocation *o){
    if(!(fabs(o->latitude) <= 90)) return "latitude out of range";
    if(!(fabs(o->longitude) <= 180)) return "longitude out of range";
    return NULL;
}
/* A location at argument a: a table {latitude|lat, longitude|lon, options…}, or latitude, longitude and an optional table of options. NULL = fine, else the message for nil, message. */
static const char *location(lua_State *L, int a, MocSimLocation *o){
    int given_course = 0;
    o->altitude = 0; o->horizontal_accuracy = 5; o->vertical_accuracy = 5; o->course = -1; o->speed = 0; o->timestamp = now();       /* defaults: ours */
    if(lua_istable(L, a)){ coordinates(L, a, o); options(L, a, o); lua_getfield(L, a, "course"); given_course = !lua_isnil(L, -1); lua_pop(L, 1); }
    else{
        o->latitude = luaL_checknumber(L, a); o->longitude = luaL_checknumber(L, a + 1);
        if(lua_istable(L, a + 2)){ options(L, a + 2, o); lua_getfield(L, a + 2, "course"); given_course = !lua_isnil(L, -1); lua_pop(L, 1); }
    }
    const char *wrong = place_wrong(o); if(wrong) return wrong;
    if(!isfinite(o->altitude)) return "altitude out of range";
    if(!(o->horizontal_accuracy >= 0) || isinf(o->horizontal_accuracy)) return "horizontal_accuracy out of range";
    if(!(o->vertical_accuracy >= 0) || isinf(o->vertical_accuracy)) return "vertical_accuracy out of range";
    if(given_course && !(o->course >= 0 && o->course <= 360)) return "course out of range";
    if(!(o->speed >= 0) || isinf(o->speed)) return "speed out of range";
    if(!isfinite(o->timestamp)) return "timestamp out of range";
    return NULL;
}
static int fails(lua_State *L, const char *why){ lua_pushnil(L); lua_pushstring(L, why); return 2; }
static int yes(lua_State *L){ lua_pushboolean(L, 1); return 1; }

/* Only this location from now on. */
static int set_at(lua_State *L, Session *s, int a){
    MocSimLocation o; const char *wrong = location(L, a, &o); if(wrong) return fails(L, wrong);
    void *m = manager(L, s); if(!m) return 2;
    moc_locsim_stop(m); moc_locsim_clear(m); moc_locsim_append(m, &o); moc_locsim_flush(m); moc_locsim_start(m); s->started = 1;
    return yes(L);
}
/* One more location after those already given. */
static int append_at(lua_State *L, Session *s, int a){
    MocSimLocation o; const char *wrong = location(L, a, &o); if(wrong) return fails(L, wrong);
    void *m = manager(L, s); if(!m) return 2;
    moc_locsim_append(m, &o); moc_locsim_flush(m); if(!s->started){ moc_locsim_start(m); s->started = 1; }
    return yes(L);
}
static int reset_of(lua_State *L, Session *s){
    void *m = manager(L, s); if(!m) return 2;
    moc_locsim_stop(m); moc_locsim_clear(m); moc_locsim_flush(m); s->started = 0;
    return yes(L);
}
static int s_set(lua_State *L){ return set_at(L, session(L), 2); }
static int s_append(lua_State *L){ return append_at(L, session(L), 2); }
static int s_reset(lua_State *L){ return reset_of(L, session(L)); }
static int s_start(lua_State *L){ Session *s = session(L); void *m = manager(L, s); if(!m) return 2; moc_locsim_start(m); s->started = 1; return yes(L); }
static int s_stop(lua_State *L){ Session *s = session(L); void *m = manager(L, s); if(!m) return 2; moc_locsim_stop(m); s->started = 0; return yes(L); }
/* Lets go of the manager; what iOS simulates stays as it is. */
static int s_close(lua_State *L){
    Session *s = luaL_checkudata(L, 1, SESSION);
    if(s->manager && moc_locsim_close) moc_locsim_close(s->manager);
    s->manager = NULL; s->closed = 1; return yes(L);
}
static int s_gc(lua_State *L){ Session *s = luaL_checkudata(L, 1, SESSION); if(s->manager && moc_locsim_close) moc_locsim_close(s->manager); s->manager = NULL; s->closed = 1; return 0; }
/* The byte iOS keeps for a behaviour: 256 → 0, -1 → 255, 1.5 → 1. */
static int byte_of(double v){ if(!isfinite(v)) return 0; double r = fmod(trunc(v), 256); return (int)(uint8_t)(long long)r; }
/* playback(): how iOS plays the locations. playback{delivery_behavior, repeat_behavior, distance, interval, speed}: changes those given. */
static int s_playback(lua_State *L){
    Session *s = session(L);
    if(lua_isnone(L, 2)){
        void *m = manager(L, s); if(!m) return 2;
        MocSimPlayback p; memset(&p, 0, sizeof p); moc_locsim_playback(m, &p, 0);
        lua_createtable(L, 0, 5);
        lua_pushinteger(L, p.delivery_behavior); lua_setfield(L, -2, "delivery_behavior"); lua_pushinteger(L, p.repeat_behavior); lua_setfield(L, -2, "repeat_behavior");
        lua_pushnumber(L, p.distance); lua_setfield(L, -2, "distance"); lua_pushnumber(L, p.interval); lua_setfield(L, -2, "interval"); lua_pushnumber(L, p.speed); lua_setfield(L, -2, "speed");
        return 1;
    }
    luaL_checktype(L, 2, LUA_TTABLE);
    MocSimPlayback p; memset(&p, 0, sizeof p); int fields = 0; double v;
    if(field(L, 2, "delivery_behavior", NULL, &v)){ p.delivery_behavior = byte_of(v); fields |= MOC_LOCSIM_DELIVERY; }
    if(field(L, 2, "repeat_behavior", NULL, &v)){ p.repeat_behavior = byte_of(v); fields |= MOC_LOCSIM_REPEAT; }
    if(field(L, 2, "distance", NULL, &v)){ p.distance = v; fields |= MOC_LOCSIM_DISTANCE; }
    if(field(L, 2, "interval", NULL, &v)){ p.interval = v; fields |= MOC_LOCSIM_INTERVAL; }
    if(field(L, 2, "speed", NULL, &v)){ p.speed = v; fields |= MOC_LOCSIM_SPEED; }
    if((fields & MOC_LOCSIM_SPEED) && !(p.speed >= 0)) return fails(L, "playback speed out of range");
    if((fields & MOC_LOCSIM_DISTANCE) && !(p.distance >= 0)) return fails(L, "distance out of range");
    if((fields & MOC_LOCSIM_INTERVAL) && !(p.interval >= 0)) return fails(L, "interval out of range");
    void *m = manager(L, s); if(!m) return 2;
    if((fields & MOC_LOCSIM_SPEED) && !(fields & MOC_LOCSIM_INTERVAL)){                      /* a speed needs an interval: 1 second when none was set */
        MocSimPlayback q; memset(&q, 0, sizeof q); moc_locsim_playback(m, &q, 0);
        if(q.interval < 0){ p.interval = 1; fields |= MOC_LOCSIM_INTERVAL; }
    }
    if(fields) moc_locsim_playback(m, &p, fields);
    return yes(L);
}

#define EARTH 6371008.8                                                   /* metres, the mean radius */
#define RAD (3.14159265358979323846 / 180)
static double metres(double la1, double lo1, double la2, double lo2){
    double a = sin((la2 - la1) * RAD / 2), b = sin((lo2 - lo1) * RAD / 2), h = a * a + cos(la1 * RAD) * cos(la2 * RAD) * b * b;
    return 2 * EARTH * asin(fmin(1, sqrt(h)));
}
static double bearing(double la1, double lo1, double la2, double lo2){
    double y = sin((lo2 - lo1) * RAD) * cos(la2 * RAD), x = cos(la1 * RAD) * sin(la2 * RAD) - sin(la1 * RAD) * cos(la2 * RAD) * cos((lo2 - lo1) * RAD);
    double d = atan2(y, x) / RAD; return d < 0 ? d + 360 : d;
}
/* The point at fraction f of the great circle from 1 to 2. */
static void between(double la1, double lo1, double la2, double lo2, double f, double *la, double *lo){
    double d = metres(la1, lo1, la2, lo2) / EARTH;
    if(d < 1e-12){ *la = la1; *lo = lo1; return; }
    double a = sin((1 - f) * d) / sin(d), b = sin(f * d) / sin(d);
    double x = a * cos(la1 * RAD) * cos(lo1 * RAD) + b * cos(la2 * RAD) * cos(lo2 * RAD), y = a * cos(la1 * RAD) * sin(lo1 * RAD) + b * cos(la2 * RAD) * sin(lo2 * RAD), z = a * sin(la1 * RAD) + b * sin(la2 * RAD);
    *la = atan2(z, sqrt(x * x + y * y)) / RAD; *lo = atan2(y, x) / RAD;
}
/* o:append_route(points, {duration = seconds (60…120, 90), step = seconds between two locations (1)}): moves along the points at one speed.
   → {distance, duration, samples, speed, step}. */
static int s_append_route(lua_State *L){
    Session *s = session(L);
    luaL_checktype(L, 2, LUA_TTABLE); lua_settop(L, 3);
    lua_Integer count = (lua_Integer)lua_rawlen(L, 2);
    if(count < 2) return luaL_error(L, "route needs at least two points");
    if(count > 100000) return luaL_error(L, "route has too many points");                   /* ours */
    MocSimLocation *points = lua_newuserdatauv(L, (size_t)count * sizeof *points, 0);       /* index 4 */
    for(lua_Integer i = 0; i < count; i++){ lua_rawgeti(L, 2, i + 1); luaL_checktype(L, -1, LUA_TTABLE); coordinates(L, lua_gettop(L), points + i); lua_pop(L, 1); }
    double duration = 90, step = 1;
    if(lua_istable(L, 3)){ field(L, 3, "duration", NULL, &duration); field(L, 3, "step", NULL, &step); }
    if(!(duration >= 60)) duration = 60;
    if(duration > 120) duration = 120;
    if(!(step > 0)) return luaL_error(L, "route step out of range");
    for(lua_Integer i = 0; i < count; i++){ const char *wrong = place_wrong(points + i); if(wrong) return fails(L, wrong); }
    double total = 0;
    for(lua_Integer i = 1; i < count; i++) total += metres(points[i-1].latitude, points[i-1].longitude, points[i].latitude, points[i].longitude);
    if(!(total > 0)) return luaL_error(L, "route distance must be greater than zero");
    double steps = floor(duration / step) + 1;
    if(steps > 1000000) return luaL_error(L, "route step out of range");                    /* ours: a limit */
    lua_Integer samples = steps < 2 ? 2 : (lua_Integer)steps;
    double speed = total / duration, start = now();
    void *m = manager(L, s); if(!m) return 2;
    MocSimPlayback p; memset(&p, 0, sizeof p); p.interval = step; p.speed = speed; moc_locsim_playback(m, &p, MOC_LOCSIM_INTERVAL | MOC_LOCSIM_SPEED);
    lua_Integer leg = 1; double before = 0, length = metres(points[0].latitude, points[0].longitude, points[1].latitude, points[1].longitude);
    for(lua_Integer i = 0; i < samples; i++){
        double f = (double)i / (double)(samples - 1), at = f * total;
        while(leg < count - 1 && at > before + length){ before += length; leg++; length = metres(points[leg-1].latitude, points[leg-1].longitude, points[leg].latitude, points[leg].longitude); }
        const MocSimLocation *a = points + leg - 1, *b = points + leg;
        MocSimLocation o; memset(&o, 0, sizeof o);
        between(a->latitude, a->longitude, b->latitude, b->longitude, length > 0 ? fmin(1, fmax(0, (at - before) / length)) : 0, &o.latitude, &o.longitude);
        o.horizontal_accuracy = 5; o.vertical_accuracy = 5; o.course = bearing(a->latitude, a->longitude, b->latitude, b->longitude); o.speed = speed; o.timestamp = start + f * duration;
        moc_locsim_append(m, &o);
    }
    moc_locsim_flush(m); if(!s->started){ moc_locsim_start(m); s->started = 1; }
    lua_createtable(L, 0, 5);
    lua_pushnumber(L, total); lua_setfield(L, -2, "distance"); lua_pushnumber(L, duration); lua_setfield(L, -2, "duration"); lua_pushinteger(L, samples); lua_setfield(L, -2, "samples");
    lua_pushnumber(L, speed); lua_setfield(L, -2, "speed"); lua_pushnumber(L, step); lua_setfield(L, -2, "step");
    return 1;
}

static int m_new(lua_State *L){ Session *s = lua_newuserdatauv(L, sizeof *s, 0); memset(s, 0, sizeof *s); luaL_setmetatable(L, SESSION); return 1; }
static int m_set(lua_State *L){ if(!lua_istable(L, 1)){ luaL_checknumber(L, 1); luaL_checknumber(L, 2); } return set_at(L, shared(L), 1); }
static int m_append(lua_State *L){ if(!lua_istable(L, 1)){ luaL_checknumber(L, 1); luaL_checknumber(L, 2); } return append_at(L, shared(L), 1); }
static int m_reset(lua_State *L){ return reset_of(L, shared(L)); }

int moc_open_simulated_location(lua_State *L){
    static const luaL_Reg METHODS[] = {{"set", s_set}, {"append", s_append}, {"append_route", s_append_route}, {"playback", s_playback}, {"start", s_start}, {"stop", s_stop}, {"reset", s_reset}, {"close", s_close},
        {"__gc", s_gc}, {NULL, NULL}};
    static const luaL_Reg MODULE[] = {{"new", m_new}, {"set", m_set}, {"append", m_append}, {"reset", m_reset}, {NULL, NULL}};
    if(luaL_newmetatable(L, SESSION)){ luaL_setfuncs(L, METHODS, 0); lua_pushvalue(L, -1); lua_setfield(L, -2, "__index"); }
    lua_pop(L, 1);
    luaL_newlib(L, MODULE);
    return 1;
}

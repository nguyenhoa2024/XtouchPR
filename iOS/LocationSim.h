/* Simulated locations for the whole device: CLSimulationManager of CoreLocation.framework, which talks to locationd (iOS/LocationSim.c). Used by Lua/compat/system_sim.c (simulated_location).
   iOS obeys only a program signed with the entitlement com.apple.locationd.simulation; without it moc_locsim_refusal() tells so and nothing else may be called. */
#ifndef MOC_LOCATION_SIM_H
#define MOC_LOCATION_SIM_H
#ifndef MOC_LOCSIM_API
#define MOC_LOCSIM_API
#endif
typedef struct { double latitude, longitude, altitude, horizontal_accuracy, vertical_accuracy, course, speed, timestamp; } MocSimLocation;      /* timestamp: seconds since 1970 */
typedef struct { int delivery_behavior, repeat_behavior; double distance, interval, speed; } MocSimPlayback;
enum { MOC_LOCSIM_DELIVERY = 1, MOC_LOCSIM_REPEAT = 2, MOC_LOCSIM_DISTANCE = 4, MOC_LOCSIM_INTERVAL = 8, MOC_LOCSIM_SPEED = 16 };
/* NULL = allowed; otherwise why iOS will not obey (a constant text). */
const char *moc_locsim_refusal(void) MOC_LOCSIM_API;
/* A new CLSimulationManager, or NULL when this iOS has none. Give back with moc_locsim_close, which does not stop the simulation. */
void *moc_locsim_open(void) MOC_LOCSIM_API;
void moc_locsim_close(void *manager) MOC_LOCSIM_API;
void moc_locsim_append(void *manager, const MocSimLocation *location) MOC_LOCSIM_API;
void moc_locsim_flush(void *manager) MOC_LOCSIM_API;
void moc_locsim_start(void *manager) MOC_LOCSIM_API;
void moc_locsim_stop(void *manager) MOC_LOCSIM_API;
void moc_locsim_clear(void *manager) MOC_LOCSIM_API;
/* fields 0: reads all five into *p. Otherwise sets the fields whose bits are given. */
void moc_locsim_playback(void *manager, MocSimPlayback *p, int fields) MOC_LOCSIM_API;
#endif

/* What iOS holds about networks (iOS/NetConfig.c): reading, and the one write of wificonf/ethconf.set_config. Used by Lua/compat/system_net.c for wificonf, ethconf and app.local_network_permissions. May be called on any thread but the main one. */
#ifndef MOC_NET_CONFIG_H
#define MOC_NET_CONFIG_H
#include <stddef.h>
/* One XML property list: NetworkServices, Sets and CurrentSet as the SystemConfiguration preferences hold them, and when iOS tells them PrimaryService and PrimaryInterface (the service the device
   reaches the network through), CurrentWiFi (the SSID the device is on) and SavedWiFi (the SSIDs it remembers). NULL: *why says what iOS refused. The caller frees both. */
char *moc_netconfig_copy(size_t *size, char **why);
/* The entry of Settings > Privacy > Local Network for one application: "deny\tchosen\tcellular\twifi" (denyMulticast and multicastPreferenceSet as 0 or 1, the two behaviours as numbers).
   NULL with *why NULL: iOS holds no entry. NULL with *why: iOS refused. Needs the entitlement com.apple.private.networkextension.configuration. The caller frees both. */
char *moc_netconfig_local_network(const char *bundle, char **why);
/* Replaces parts of one stored network service: `plist` is an XML property list, a dictionary { "IPv4": {…}, "DNS": {…}, … }; each member becomes /NetworkServices/<service>/<name> of the
   SystemConfiguration preferences, then the change is committed and applied (configd reconfigures the interface). 1 = done; 0: nothing or not everything was done and *why says what iOS refused.
   Needs the entitlement com.apple.SystemConfiguration.SCPreferences-write-access unless the process is root. The caller frees *why. */
int moc_netconfig_write(const char *service, const char *plist, size_t size, char **why);
#endif

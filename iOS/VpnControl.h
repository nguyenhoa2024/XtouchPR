/* Every VPN configuration of the device, as Settings shows them (iOS/VpnControl.c). Called by iOS/VpnHost.swift, never on the main thread, inside an autorelease pool. */
#ifndef MOC_VPN_CONTROL_H
#define MOC_VPN_CONTROL_H
/* kind: "vpn_list", "vpn_selected", "vpn_status", "vpn_on", "vpn_select", "vpn_connect", "vpn_disconnect", "vpn_off", "vpn_delete" (key: VPNID or name), "vpn_create" (key: name, protocol: NEVPNProtocol).
   Answers the JSON object for the script, or {"error": text}. Caller frees; NULL = no memory. `stop` is asked every 50 ms while iOS works. */
char *moc_vpn_run(const char *kind, const char *key, void *protocol, void *ctx, int (*stop)(void *));
/* A new NEVPNProtocolL2TP (the caller owns it), without server, account and password. secret: NSData, the keychain reference of the shared secret, or NULL. NULL = this iOS has none. */
void *moc_vpn_l2tp(void *secret, const char *group, int send_all);
#endif

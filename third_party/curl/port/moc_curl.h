/* What XtouchPR adds to libcurl: waits that end when the user presses Stop, files of scripts (Lua/mocpath.h), the trust store of iOS. The places in lib/ are marked "XtouchPR"; see xtouchpr.patch. */
#ifndef MOC_CURL_H
#define MOC_CURL_H
#include <stddef.h>
/* != 0: the script is being ended. Every wait of the library asks at least every MOC_CURL_SLICE_MS, every transfer in each round. NULL: never. */
extern int (*moc_curl_should_stop)(void);
#define MOC_CURL_STOPPING() (moc_curl_should_stop && moc_curl_should_stop())
#define MOC_CURL_SLICE_MS 50
struct pollfd;
int moc_curl_poll(struct pollfd *fds, unsigned int n, int ms);          /* poll(); 0 also when the script is being ended */
int moc_curl_wait(long long ms);                                        /* sleeps; 0, or -1 as select() */
const char *moc_curl_path(const char *p, char *buf);                    /* moc_path_map: buf has 4096 bytes */
/* Whole file through the path rules and the root helper, NUL-terminated; *n counts the NUL. NULL: errno. Freed by moc_curl_release, which also wipes it. */
unsigned char *moc_curl_slurp(const char *path, size_t *n);
void moc_curl_release(unsigned char *p, size_t n);
/* Is this certificate chain (DER, the server's own first) trusted by the system for a TLS server? host NULL: any name. ms: time left, 0 = no limit.
   On iOS SecTrust, on another thread, because it may ask the network; elsewhere the PEM file named by MOC_CURL_TRUST stands in for the store. */
enum { MOC_TRUST_YES, MOC_TRUST_NO, MOC_TRUST_STOP, MOC_TRUST_TIME, MOC_TRUST_MEMORY };
int moc_curl_trust(const unsigned char *const *der, const size_t *len, int n, const char *host, long long ms, char *why, size_t cap);
#endif

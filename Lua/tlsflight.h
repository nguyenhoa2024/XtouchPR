/* One flight of a TLS handshake in one send. mbedTLS hands every record of it to the send function alone (ClientKeyExchange, ChangeCipherSpec, Finished). On a socket without TCP_NODELAY the second one then waits for the
   acknowledgement of the first: 40 ms and more with a server that acknowledges late (TLS 1.2), one round trip before the first request (TLS 1.3). OpenSSL gathers a flight in the same way.
   While hold is set records are kept here; they leave before the handshake reads, and when its step is over. At most MOC_FLIGHT_ROOM bytes wait, more goes out at once.
   The send function: > 0 bytes taken, MBEDTLS_ERR_SSL_WANT_WRITE or another error of mbedTLS. */
#ifndef MOC_TLSFLIGHT_H
#define MOC_TLSFLIGHT_H
#include <stdlib.h>
#include <string.h>
#include <mbedtls/ssl.h>
enum { MOC_FLIGHT_ROOM = 8192 };
typedef struct { unsigned char *b; size_t at, n; int hold; } moc_flight;
typedef int (*moc_flight_out)(void *io, const unsigned char *b, size_t n);
static inline int moc_flight_flush(moc_flight *f, void *io, moc_flight_out out) {
    while (f->at < f->n) { int r = out(io, f->b + f->at, f->n - f->at); if (r <= 0) return r ? r : MBEDTLS_ERR_SSL_WANT_WRITE; f->at += (size_t)r; }
    f->at = f->n = 0; return 0;
}
static inline int moc_flight_send(moc_flight *f, void *io, moc_flight_out out, const unsigned char *b, size_t n) {
    if (f->hold && n <= MOC_FLIGHT_ROOM - f->n && (f->b || (f->b = malloc(MOC_FLIGHT_ROOM)))) { memcpy(f->b + f->n, b, n); f->n += n; return (int)n; }
    int e = moc_flight_flush(f, io, out); return e ? e : out(io, b, n);
}
static inline void moc_flight_drop(moc_flight *f) { free(f->b); f->b = NULL; f->at = f->n = 0; f->hold = 0; }
/* mbedtls_ssl_handshake with the rest of the flight sent: 0 only when everything is out. Asked again after WANT_WRITE it goes on where it was. */
static inline int moc_flight_handshake(moc_flight *f, mbedtls_ssl_context *ssl, void *io, moc_flight_out out) {
    f->hold = 1; int e = mbedtls_ssl_handshake(ssl); f->hold = 0; int s = moc_flight_flush(f, io, out);      /* after an error: the alert */
    if (!e && !s) moc_flight_drop(f);
    return e ? e : s;
}
#endif

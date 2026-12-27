/* Configuration of libssh2 for XtouchPR: arm64 iOS 15 and later, and the Linux tests. Written by hand; read by src/libssh2_setup.h.
   Cryptography: libcrypto of OpenSSL 1.1.1w, the one `require 'openssl'` uses (scripts/build-openssl.sh). */
#ifndef MOC_SSH2_CONFIG_H
#define MOC_SSH2_CONFIG_H
#define LIBSSH2_OPENSSL 1
#define LIBSSH2_HAVE_ZLIB 1
/* Older methods, last in the lists libssh2 offers: the original's 1.9.0 offers them, and old routers and NAS boxes know nothing else. Not RC4, Blowfish, CAST, RIPEMD. */
#define LIBSSH2_RSA_SHA1_ENABLE 1
#define LIBSSH2_KEX_SHA1_ENABLE 1
#define LIBSSH2_HMAC_SHA1_ENABLE 1
#define LIBSSH2_DSA_ENABLE 1
#define LIBSSH2_3DES_ENABLE 1
#define LIBSSH2_MD5_ENABLE 1             /* CURLOPT_SSH_HOST_PUBLIC_KEY_MD5 */
#define LIBSSH2_MD5_PEM_ENABLE 1         /* private keys with a password in the old PEM form */
#define HAVE_UNISTD_H 1
#define HAVE_INTTYPES_H 1
#define HAVE_SYS_SELECT_H 1
#define HAVE_SYS_UIO_H 1
#define HAVE_SYS_IOCTL_H 1
#define HAVE_SYS_TIME_H 1
#define HAVE_SYS_UN_H 1
#define HAVE_ARPA_INET_H 1
#define HAVE_NETINET_IN_H 1
#define HAVE_POLL 1
#define HAVE_O_NONBLOCK 1
#ifdef __APPLE__
#define HAVE_MEMSET_S 1
#else
#define HAVE_EXPLICIT_BZERO 1
#endif
#endif

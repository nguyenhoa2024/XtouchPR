# curl (libcurl)

- Upstream: https://curl.se/download/curl-8.24.0.tar.xz, SHA-256 fc2186817a3966cc99567da5d7284bcd5ed0538d654a634f666ebeeeebe4b174
- Licence: curl (COPYING, a form of MIT)
- Here: include/curl and those files of lib/ that produce code with port/curl_config.h, with the headers they read. Not here: the command line tool, other TLS libraries, HTTP/2, HTTP/3, LDAP, WebSocket, c-ares, tests.
- Built as the static library MocCurl (project.yml) with TLS by third_party/mbedtls and zlib of the system; for the tests by tests/curl/build.sh.

## Why this version
The original has 7.85.0 with OpenSSL 1.1.1q. That release has 76 published security holes by now, and TLS 1.3 with mbedTLS 3.6 came to libcurl later. 8.24.0 is the newest release, without a known hole on the day it was
taken in. What a script can notice of the seven years between was compared case by case with a build of 7.85.0 (tests/compat_net/lcurl.lua, lcurl.expected: 354 cases) and with the original on the phone, and put back where it
differed (below). Gone for good in 8.23 and 8.24: SMB and NTLM; the original has both. SFTP and SCP need libssh2, which is not here: 1.11.1 compiles and links with this tree (USE_LIBSSH2, lib/vssh), a download with an RSA key in PEM form
worked, but with mbedTLS it reads no Ed25519 keys and no keys in the form of OpenSSH.

## Changes: xtouchpr.patch, every place is marked "XtouchPR"
- **port/** is new: `curl_config.h` (one file for arm64 iOS and the Linux tests; no signal functions, so the library never touches a signal of the app), `moc_curl.h/.c`: waits in slices of 50 ms, files, trust store.
- Stop: select.c, curlx/wait.c, easy.c, progress.c ask `moc_curl_should_stop`.
- Files of scripts go through Lua/mocpath.h (paths of the original, root helper): altsvc.c, cookie.c, curl_fopen.c, file.c, hsts.c, mime.c, netrc.c, vtls/vtls.c, vtls/mbedtls.c; socket names in curl_addrinfo.c.
- vtls/mbedtls.c: without a CA of the script the trust store of the system decides (`CURL_CA_NATIVE`; SecTrust on iOS, on a thread of its own); certificates of 1024 bits and SHA-1 as OpenSSL 1.1.1 took them; the private key may
  be in the certificate file; an address is not sent as a server name; a connection that ends without close_notify is the end of the data; words such as DEFAULT@SECLEVEL=1 in a cipher list; CURLINFO_SSL_VERIFYRESULT in the
  numbers of OpenSSL.
- As 7.85.0: the texts of errors (strerror.c), `Expect: 100-continue` for every PUT with a body, resumed HTTP uploads, `Connection` headers where the script put them (http.c), 16 characters behind the dashes of a boundary (mime.c), code 56 when a proxy
  refuses CONNECT (cf-h1-proxy.c), `HTTP` in capitals, port 0, the effective URL with its user name (getinfo.c), fields of certificates (vtls/x509asn1.c).
- cf-socket.c: no SIGPIPE from accepted connections either.
- Between the two: CURLOPT_COOKIE follows a redirection to the same host and between a host and its subdomains. 7.85.0 sent it to every host, 8.24.0 only to the same scheme, host and port.

## A new version
Unpack it, take the same files, apply xtouchpr.patch, run tests/curl/build.sh, tests/compat-net.sh, tests/darwin-headers.sh, tests/darwin_link.py; files without code: `nm --defined-only` on the objects.

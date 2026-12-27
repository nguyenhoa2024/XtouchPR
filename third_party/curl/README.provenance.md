# curl (libcurl)

- Upstream: https://curl.se/download/curl-8.24.0.tar.xz, SHA-256 fc2186817a3966cc99567da5d7284bcd5ed0538d654a634f666ebeeeebe4b174
- NTLM and SMB, which 8.24.0 no longer has: from https://curl.se/download/curl-8.23.0.tar.xz, SHA-256 8dadd7d2536a314f982ad05a651b713f426bf7d02cc2c76cffb9796f2218e6c5 (lib/curl_endian, curl_md4.h, curl_ntlm_core, http_ntlm, md4.c, vauth/ntlm.c) and
  https://curl.se/download/curl-8.22.0.tar.xz, SHA-256 f7ef3ae8a22e521f289803fe93543eb64c329b58aa73a9e224dfd915a2a5f4f7 (lib/smb.c, smb.h)
- Licence: curl (COPYING, a form of MIT)
- Here: include/curl and those files of lib/ that produce code with port/curl_config.h, with the headers they read. Not here: the command line tool, other TLS libraries, HTTP/2, HTTP/3, LDAP, WebSocket, c-ares, tests.
- Built as the static library MocCurl (project.yml) with TLS by third_party/mbedtls zlib of the system and SSH by third_party/libssh2; for the tests by tests/curl/build.sh.

## Why this version
The original has 7.85.0 with OpenSSL 1.1.1q. That release has 76 published security holes by now, and TLS 1.3 with mbedTLS 3.6 came to libcurl later. 8.24.0 is the newest release, without a known hole on the day it was
taken in. What a script can notice of the seven years between was compared case by case with a build of 7.85.0 (tests/compat_net/lcurl.lua, lcurl.expected: 354 cases) and with the original on the phone, and put back where it
differed (below). The original also has SCP, SFTP, SMB, NTLM and TLS-SRP:
- scp, sftp: lib/vssh with third_party/libssh2.
- NTLM (HTTP, proxy, mail) and SMB: removed by upstream in 8.24.0 (commit d2f86ea6) and 8.23.0 (commit 7bbaf2ff), brought back by applying these two commits backwards, without the parts for Windows. Nobody upstream looks after this code any more: holes
  found in it later will not be announced for a version we could take. It runs only when a script asks for NTLM or smb://. SMB is version 1 of the protocol, as in the original: Windows and Samba of today have it turned off.
- TLS-SRP: not here. mbedTLS has no SRP, and libcurl on OpenSSL would need 3.0 or later. The options answer as in every libcurl without it.
- NTLM_WB (feature of the original): asks a program of Samba, which no iPhone has; libcurl dropped it in 8.8.0.

## Changes: xtouchpr.patch (against the version a file comes from), every place but those of NTLM and SMB is marked "XtouchPR"
- NTLM and SMB: curl_sasl, curl_setup.h, http.c, multi.c, protocol, setopt.c, url.c, urldata.h, vauth/vauth, version.c as before their removal; curl_ntlm_core.c takes DES from Lua/extlibs/ciphers.c (mbedTLS is built without it); smb.c has the calls of 8.24.0.
- **port/** is new: `curl_config.h` (one file for arm64 iOS and the Linux tests; no signal functions, so the library never touches a signal of the app), `moc_curl.h/.c`: waits in slices of 50 ms, files, trust store.
- Stop: select.c, curlx/wait.c, easy.c, progress.c ask `moc_curl_should_stop`.
- Files of scripts go through Lua/mocpath.h (paths of the original, root helper): altsvc.c, cookie.c, curl_fopen.c, file.c, hsts.c, mime.c, netrc.c, vtls/vtls.c, vtls/mbedtls.c; socket names in curl_addrinfo.c.
- vtls/mbedtls.c: without a CA of the script the trust store of the system decides (`CURL_CA_NATIVE`; SecTrust on iOS, on a thread of its own); certificates of 1024 bits and SHA-1 as OpenSSL 1.1.1 took them; the private key may
  be in the certificate file; an address is not sent as a server name; a connection that ends without close_notify is the end of the data; words such as DEFAULT@SECLEVEL=1 in a cipher list; CURLINFO_SSL_VERIFYRESULT in the
  numbers of OpenSSL.
- TLS 1.0 and 1.1: mbedTLS 3 has only 1.2 and 1.3. When a server answers that it has nothing newer, multi.c starts the transfer again on a new connection with OpenSSL 1.1.1w (Lua/oldtls.h, moc_old_* in vtls/mbedtls.c); nothing of
  the transfer has been read or sent by then. The certificate checks are the same functions. `sslversion` default is "1.0 or later" again, as in 7.85.0 (setopt.c); from TLSv1_2 on there is no second try. curl's own OpenSSL backend
  needs OpenSSL 3.
- As 7.85.0: the texts of errors (strerror.c), `Expect: 100-continue` for every PUT with a body, resumed HTTP uploads, `Connection` headers where the script put them (http.c), 16 characters behind the dashes of a boundary (mime.c), code 56 when a proxy
  refuses CONNECT (cf-h1-proxy.c), `HTTP` in capitals, port 0, the effective URL with its user name (getinfo.c), fields of certificates (vtls/x509asn1.c).
- cf-socket.c: no SIGPIPE from accepted connections either.
- Between the two: CURLOPT_COOKIE follows a redirection to the same host and between a host and its subdomains. 7.85.0 sent it to every host, 8.24.0 only to the same scheme, host and port.

## A new version
Unpack it, take the same files, apply xtouchpr.patch, run tests/curl/build.sh, tests/compat-net.sh, tests/darwin-headers.sh, tests/darwin_link.py; files without code: `nm --defined-only` on the objects.

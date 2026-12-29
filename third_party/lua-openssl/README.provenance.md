# lua-openssl

- Upstream: https://github.com/zhaozg/lua-openssl, tag 0.11.1-1 with its submodule auxiliar (32bf4073ebbd949ef76bbfdd0e973d735a70526d);
  https://github.com/zhaozg/lua-openssl/releases/download/0.11.1-1/openssl-0.11.1-1.tar.gz, SHA-256 b49a010d254a44669d4bb84292a5211d805fdd57e312ee78f799c261525abcaf, has the same files
- Licence: MIT (LICENSE)
- Version: the original has 0.11.1 with OpenSSL 1.1.1q, built for iOS without engines (its table has the same 191 functions, tests/ossl/names.txt, and no `engine`). 0.11.1-1 is the packaging release of 0.11.1: the same functions and
  version number, a start and an end that suit OpenSSL 1.1.
- Here: src/ and deps/auxiliar as deps/. Not here: tests, documents, oids.txt, the submodule lua-compat (only read for Lua before 5.3). mac.c, param.c, provider.c, th-lock.c and most of compat.c are empty with OpenSSL 1.1.1.
- Built as the static library MocOpenSSL (project.yml), for the tests by tests/ossl/build.sh. Registered in Lua/extlibs/extlibs.c, loaded by `require 'openssl'` only.

## OpenSSL itself: scripts/build-openssl.sh
1.1.1w with the patches of `third_party/openssl/` (README.provenance.md there), https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1w/openssl-1.1.1w.tar.gz, SHA-256 cf3098950cb4d853ad95c0841f1f9c6d3dc102dccfcacd521d93925208b76ac8, OpenSSL licence. The archive (10 MB) is
downloaded when the app is built. 1.1.1w is the last public release of the series of the original (11 Sep 2023); later corrections come from Debian LTS and SUSE. 3.x was not taken: old algorithms (md4, rc4, des, bf …) need the
"legacy" provider there, numbers and texts of errors and the table of the module differ from what scripts know. TLS of http, lcurl and ssl is mbedTLS or the system's;
only for servers with nothing newer than TLS 1.1 they use this one, through src/moc_tls.c (ours, interface Lua/oldtls.h; not a part of the module).
Off: engines, async, loading of modules at run time, openssl.cnf, questions for a password on a terminal. Every algorithm a default build has is there; zlib is on for cms.compress.

## Changes: xtouchpr.patch, src/moc.h, src/moc.c, deps/moc_names.h
moc.h stands between src/ and OpenSSL with macros, so that most places are unchanged.
- Start: no atexit(), no openssl.cnf (openssl.c). `openssl.version()` says "Lua 5.3", as _VERSION does.
- Stop ends connecting, resolving names, waiting for a connection, for data or room, handshakes (a callback on every BIO with a descriptor that waits in slices of 50 ms) and searches for primes. A key derivation with billions of
  rounds goes on to its end. No SIGPIPE.
- Files of scripts go through Lua/mocpath.h (paths of the original; bio.file and lhash_load also through the root helper).
- A mistake of a script is an error, not the end of the application: closed objects, contexts without key or digest, chains of BIOs (every link counts as an owner), objects freed twice, NULL. Found by random calls under ASan.
- As the original answers: ts_accuracy_new() without seconds is 0, req_read of wrong data gives nil.
- Mistakes of upstream: a short key or IV of the cipher filter was read past its end (now filled with zeros, as in cipher.c); numbers for asn1_integer, serial and pkey.new were always read from argument 3; cipher.decrypt('') failed for want of memory; a GCM IV of more than 16 bytes was read from behind a buffer; bio:close() left the
  socket of a TLS connection open; base64 of a BIO that is not memory.
- Names used elsewhere in the program (auxiliar.c is also in LuaSocket) have the prefix lossl_ (moc_names.h).

## A new version
Unpack it, take the same files, apply xtouchpr.patch, build with tests/ossl/build.sh, run upstream's test/test.lua, tests/run-automation.sh with MOC_OPENSSL_PREFIX, tests/darwin-headers.sh and tests/darwin_link.py with MOC_OPENSSL_IOS.

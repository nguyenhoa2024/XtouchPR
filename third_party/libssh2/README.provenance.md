# libssh2

- Upstream: https://github.com/libssh2/libssh2, commit 8e93749dc25ebf3db627500078f1c735ac991b56 of the main branch (25 Dec 2026, calls itself 1.11.2_DEV); https://github.com/libssh2/libssh2/archive/8e93749dc2.tar.gz, SHA-256 of the
  archive as downloaded 47afc2508d942ae091eb5f23a428cac322f587815561e32968859df2adce641b (GitHub makes such archives anew: compare the files when it differs)
- Licence: BSD 3-Clause (COPYING)
- Version: not the last release, 1.11.1 of October 2024: since then the main branch closed many holes in what a server can send (sizes, packets, SFTP answers, agent, keys). The original has 1.9.0. When 1.11.2 or later is released, take that.
- Here: include/ and those files of src/ that a build with OpenSSL uses, with their headers. Not here: other crypto libraries, tests, examples, documents. Renamed, because lua-openssl in the same target has files of these names: src/openssl.c, misc.c,
  mac.c are ssh2_openssl.c, ssh2_misc.c, ssh2_mac.c. blowfish.c is a part of bcrypt_pbkdf.c.
- Used by libcurl only (third_party/curl/lib/vssh): scp:// and sftp:// of `require 'lcurl'`. Built into the static library MocOpenSSL (project.yml), whose script makes the headers of OpenSSL first; for the tests by tests/ossl/build.sh.
- Cryptography: libcrypto of OpenSSL 1.1.1w (scripts/build-openssl.sh), which is in the app for `require 'openssl'`. With mbedTLS libssh2 reads no Ed25519 keys and no keys in the form of OpenSSH.

## Changes: xtouchpr.patch, port/libssh2_config.h
- port/libssh2_config.h is ours, read by libssh2_setup.h. It turns on methods upstream has off now but the original's 1.9.0 offers: SHA-1 (ssh-rsa, diffie-hellman-group14-sha1, hmac-sha1 …), DSA, 3DES, MD5. They stand behind the others in the lists.
- misc.h: files of scripts (private key, known_hosts) go through Lua/mocpath.h. ssh2_openssl.c: no atexit(), no openssl.cnf.
- Stop needs nothing here: libcurl uses the calls that do not wait, and does the waiting itself.

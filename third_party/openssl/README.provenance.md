# Fixes for OpenSSL 1.1.1w

OpenSSL 1.1.1w (11 Sep 2023) is the last public release of its series. Its source is not in this repository: `scripts/build-openssl.sh` downloads the release archive, checks its SHA-256 and applies
`patches/*.patch` in the order of their names, without offset or fuzz. `third_party/lua-openssl/README.provenance.md` has the options and the reason for this series.

| From | Archive or file | Licence it states |
|---|---|---|
| Debian LTS, openssl 1.1.1w-0+deb11u8 | `openssl_1.1.1w-0+deb11u8.debian.tar.xz`, SHA-256 `1b9aab73493a39ccab81f22092abce8d4857deeb5a084c2dcf89e60ec108c818`, http://archive.debian.org/debian-security/pool/updates/main/o/openssl/ | OpenSSL and SSLeay (`debian/copyright`) |
| SUSE Linux Enterprise 15 SP7, openssl-1_1 1.1.1w | `openssl-*.patch`, https://api.opensuse.org/public/source/SUSE:SLE-15-SP7:Update/openssl-1_1, state of 25 Sep 2026 | OpenSSL (`openssl-1_1.spec`) |

They are the distributions' versions for 1.1.1 of corrections made in later series of OpenSSL; every file names its author, its origin and, where known, the commit. Nothing comes from OpenSSL's paid support.
Only the parts for `crypto/`, `ssl/` and `include/` are here (no tests, manuals or programs), renewed so that each fits the tree with those before it. Not taken: what these distributions change for themselves
(system-wide settings, FIPS, library names) and SUSE's `openssl-CVE-2023-50782.patch`: with it an RSA decryption with wrong padding gives random bytes in place of an error, which scripts test for.

| Patch | From | Files |
|---|---|---|
| 01-CVE-2023-5678.patch | Debian | dh/dh_check.c, dh/dh_err.c, dh/dh_key.c, openssl/dh.h, openssl/dherr.h |
| 02-CVE-2024-0727.patch | Debian | pkcs12/p12_add.c, pkcs12/p12_mutl.c, pkcs12/p12_npas.c, pkcs7/pk7_mime.c, openssl/pkcs12err.h |
| 03-CVE-2024-2511.patch | Debian | ssl/ssl_lib.c, ssl/ssl_sess.c, ssl/statem/statem_srvr.c |
| 04-CVE-2024-4741.patch | Debian | ssl/record/rec_layer_s3.c, ssl/record/record.h, ssl/ssl_lib.c |
| 05-CVE-2024-5535.patch | Debian | ssl/ssl_lib.c |
| 06-CVE-2024-5535.patch | Debian | ssl/statem/extensions_clnt.c |
| 07-CVE-2024-5535.patch | Debian | ssl/statem/extensions_srvr.c |
| 08-CVE-2024-5535.patch | Debian | ssl/statem/extensions_clnt.c |
| 09-CVE-2024-9143.patch | Debian | bn/bn_gf2m.c |
| 10-CVE-2024-13176.patch | Debian | bn/bn_exp.c, ec/ec_lib.c, bn.h |
| 11-CVE-2025-9230.patch | Debian | cms/cms_pwri.c |
| 12-CVE-2025-68160.patch | Debian | bio/bf_lbuf.c |
| 13-CVE-2025-69418.patch | Debian | modes/ocb128.c |
| 14-Harden-ASN1-mbstring-ncopy.patch | Debian | asn1/a_mbstr.c |
| 15-CVE-2025-69419.patch | Debian | asn1/a_strex.c, pkcs12/p12_utl.c |
| 16-CVE-2025-69420.patch | Debian | ts/ts_rsp_verify.c |
| 17-CVE-2025-69421.patch | Debian | pkcs12/p12_decr.c |
| 18-CVE-2026-22795.patch | Debian | pkcs12/p12_kiss.c, pkcs7/pk7_doit.c |
| 19-CVE-2026-28387.patch | Debian | x509/x509_vfy.c |
| 20-CVE-2026-28388.patch | Debian | x509/x509_vfy.c |
| 21-CVE-2026-28389.patch | Debian | dh/dh_ameth.c, ec/ec_ameth.c |
| 22-CVE-2026-28390.patch | Debian | rsa/rsa_ameth.c |
| 23-CVE-2026-7383.patch | Debian | asn1/a_mbstr.c |
| 24-CVE-2026-9076.patch | Debian | cms/cms_pwri.c |
| 25-CVE-2026-34180.patch | Debian | asn1/tasn_dec.c |
| 26-CVE-2026-42766.patch | Debian | cms/cms_pwri.c |
| 27-CVE-2026-45447.patch | Debian | pkcs7/pk7_smime.c |
| 28-CVE-2026-31791.patch | SUSE | ocsp/ocsp_vfy.c |
| 29-Grow-the-init-buf-incrementally-as-we-receive-da.patch | SUSE | ssl/statem/statem.c, ssl/statem/statem_lib.c |
| 30-CVE-2026-31789.patch | SUSE | o_str.c |
| 31-CVE-2026-54874.patch | SUSE | ssl/record/rec_layer_d1.c, ssl/record/record.h, ssl/record/record_local.h, ssl/record/ssl3_record.c |
| 32-CVE-2026-63072.patch | SUSE | cms/cms_kari.c |
| 33-CVE-2026-35189.patch | SUSE | x509/x509_vfy.c, x509v3/v3_crld.c, x509v3/v3_purp.c, x509.h |
| 34-CVE-2026-54872.patch | SUSE | bn/bn_gcd.c, internal/constant_time.h |
| 35-CVE-2026-54872.patch | SUSE | bn/bn_intern.c, ec/ec_mult.c, sm2/sm2_sign.c, bn.h |
| 36-CVE-2026-75806.patch | SUSE | ssl/record/ssl3_record.c |
| 37-CVE-2026-84782.patch | SUSE | ssl/d1_lib.c, ssl/statem/statem_dtls.c |

Test: `tests/extlibs/openssl_full.lua` (incomplete messages); the test programs of OpenSSL with the tests of both distributions run on a tree made by hand: unpack, apply, `./config … && make test`.
A new patch: put it into `patches/` with the next number; the build notices (the stamp of `build/openssl` has the sum of all patches). Tests need a library built again: `bash scripts/build-openssl.sh host <folder>`.

# ZIP coverage · device-tested=0

I&T Linux only. tests/zipapi.c exercises STORE round trips with UTF-8 nested names,
binary data, traversal rejection, a changed payload with stale CRC, garbage and
truncated EOCD. tests/hoststub.c checks local CRC and sizes plus the simple writer's
EOCD. It is not a general ZIP validator. The ZIP test alone defines MOC_TEST_ZIP_LIMITS.
It reads 4 MiB minus one byte, rejects an over-limit add and stops extraction one byte
over 8 MiB before writing entry three. Earlier files remain. This exercises cumulative
budget logic without a compressed bomb.

I&U on iOS. AutoBridge.c production limits are 64 MiB per entry, 256 MiB total and
20,000 entries for extraction, enforced in the engine regardless of backend.

V7 backend (minizip-ng 4.0.7, iOS/ZipBackend.c). Password + AES-256 WinZip + classic
ZipCrypto + DEFLATE + CRC + UTF-8 now supported. tests/zipaes.c drives the REAL minizip-ng
backend on Linux (OpenSSL crypto): create and extract password archives, Unicode entry
name round trip, a ~2.3 MiB AES+deflate entry, wrong password -> CRC/auth error, missing
password -> error, standard (unencrypted) archive read/write, engine zip-slip rejection,
and extract to disk. PASS under ASan+UBSan and strict -Wall -Wextra -Werror. A reader
entry-close leak in minizip (reader_close leaves an open entry's SHA) is worked around in
ZipBackend.c. On iOS the same backend compiles against CommonCrypto (mz_crypt_apple.c);
native DEFLATE on-device and malformed-archive fuzzing still need XCTest + device run
(device-tested=0). ZipHost.swift (ZIPFoundation, no encryption) is retired, excluded from
the build; ZIPFoundation remains only for DocumentArchive.swift.

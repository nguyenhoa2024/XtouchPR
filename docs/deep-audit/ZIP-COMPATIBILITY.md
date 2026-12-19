# ZIP coverage · device-tested=0

I&T Linux only. tests/zipapi.c exercises STORE round trips with UTF-8 nested names,
binary data, traversal rejection, a changed payload with stale CRC, garbage and
truncated EOCD. tests/hoststub.c checks local CRC and sizes plus the simple writer's
EOCD. It is not a general ZIP validator. The ZIP test alone defines MOC_TEST_ZIP_LIMITS.
It reads 4 MiB minus one byte, rejects an over-limit add and stops extraction one byte
over 8 MiB before writing entry three. Earlier files remain. This exercises cumulative
budget logic without a compressed bomb.

I&U on iOS. AutoBridge.c production limits are 64 MiB per entry, 256 MiB total and
20,000 entries for extraction. ZipHost.swift uses ZIPFoundation, bounds chunks,
compares actual length and checksum, and rejects embedded NUL before C name conversion.
Native DEFLATE and malformed archives need XCTest. Password-protected archives M.
The pinned integration exposes no ZIP password or encryption support.

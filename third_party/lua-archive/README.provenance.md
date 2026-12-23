# lua-archive

- Upstream: https://github.com/brimworks/lua-archive, commit 042b4be
- Licence: MIT (LICENSE, from its README)
- Changes: moc_archive.h/.c (written here) port it to Lua 5.4 and open the system libarchive at run time; the format tables are not static; write:data() reports a failed write; formats are not registered twice (crash in libarchive); "pax-restricted" is accepted as its README says.

| file | sha256 (as stored here) |
| --- | --- |
| ar.c | ee633ac9403150178fea8edf3d8d66cc59bdcce1d1cfd98eeb84223d8913e1f4 |
| ar_entry.c | bb0bb3487a1c97618b09c3e7d1184bf695337f093d4e1d2aa8025e6952434ed3 |
| ar_entry.h | df59daeeaa9f8709278cfe9bb9976ca757e442d4c5742fcbf825ddbd1830d7d9 |
| ar_read.c | 3a9aece5d0dee599ca99114f3c56a22f74dda9cf90cdbadab7d34b7b65c97db3 |
| ar_read.h | 8c80ce1068b991ba77212a32ba560ca9ea2ae7601a7380c420b9f1b46687630a |
| ar_registry.c | 71a6f74e0dcab8bcfce0b6a8cb080c4babf0e4541c285b80cc9b4a051908bcb5 |
| ar_registry.h | 8199c8b405cf8bee66ed9b5b450b658a9209f71e1a105963f5c25abf28e284e8 |
| ar_write.c | 398bb431d8b77cfde83a6dd008e0006e6cec8005623d35ee28bcb0570eaa86b4 |
| ar_write.h | 2e1dfdc6f78855a2a0181aa5fe2c10d34062ee6d609da9060a9b32fd68ac4b43 |
| moc_archive.c | f496b93ec62c8a9289b44b0479c94e8c516fd04358afd2b79f6a3571442440ca |
| moc_archive.h | 4c2d664efd9d5c6fa64c1d892e3c10d0321748551bebaa72440187f8f047c80e |

Local change: `ar_entry.c` include `Lua/mocpath.h` after the system headers, so that files the app may not open are opened by its root helper; nothing else differs from upstream.

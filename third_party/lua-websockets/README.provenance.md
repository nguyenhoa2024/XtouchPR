# lua-websockets

- Upstream: https://github.com/lipp/lua-websockets
- Version: master, commit 1c6e94b27fe7cb157877987fba86299fb326be0c
- Licence: MIT (LICENSE)
- Embedded in Lua/compat/net_modules_embed.c; loaded by require() only. Unmodified except websocket/client_ev.lua: socket.tcp4() instead of socket.tcp(), which has no descriptor before connect since LuaSocket 3, and websocket/sync.lua: reads two bytes first, an empty frame (a ping) has no more; connect returns true alone.

| file | sha256 |
| --- | --- |
| websocket.lua | a96f417d4654f3397b17f613f82bf1d709419c5a879fc501188ea827051d5c40 |
| websocket/bit.lua | de49b1178250eadebe03002b9efa6276f5154a30da2629dafcf8bf4a9850c68e |
| websocket/client_copas.lua | 18fea9c36aa7cdffc3acca606ef31d1f333c43d34ac319cec23752bafb5797c8 |
| websocket/client_ev.lua | 4c79dc4aa35e54c499663d83612f03ba0b8611c68b5773a30b114381a1fad1c8 |
| websocket/client.lua | 56d81b390478fad582d8321357c994642dbb5a0f67778b39082e1af744f2d91b |
| websocket/client_sync.lua | 08cfa591f061579853d6cccd50ea9aa878edd0098da98fde8f0bf1bd11258ef6 |
| websocket/ev_common.lua | 4b916a4893018c37b3663d71df3d35ffa9aef52db170759a6e656c0957b7f98f |
| websocket/frame.lua | ac3ad4fb0327c4a675ad07c9e8d222035bbc2d8fc52eabf54476b73d231eaace |
| websocket/handshake.lua | beb3781fcbed899e5a5452420110cf688f32665b8a3e595f5e393db795e2a12a |
| websocket/server_copas.lua | 9db34032b844821ead1a0619138331422c8f91c245f0943b6f507c285bc354ef |
| websocket/server_ev.lua | 5720e5e2f703caf60eee7f9929dede702b9aca90a8fde2ff9e222432fe021091 |
| websocket/server.lua | 0c53e9f177b61d6d0ed347b0973a2341670e91ff9e9f757680e57dabada741db |
| websocket/sync.lua | abaa602d846fa2a6f79281624844076734eb24f2061cfb991e94bf2f8193138e |
| websocket/tools.lua | b2c7a356034933fba0586ede9a70ee137ce5d9dc145b599b6d93407c25299861 |

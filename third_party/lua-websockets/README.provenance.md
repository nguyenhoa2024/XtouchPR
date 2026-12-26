# lua-websockets

- Upstream: https://github.com/lipp/lua-websockets
- Version: master, commit 1c6e94b27fe7cb157877987fba86299fb326be0c
- Licence: MIT (LICENSE)
- Embedded in Lua/compat/net_modules_embed.c; loaded by require() only. Unmodified except websocket/client_ev.lua: socket.tcp4() instead of socket.tcp(), which has no descriptor before connect since LuaSocket 3, and websocket/sync.lua: reads two bytes first, an empty frame (a ping) has no more; connect returns true alone, a wss handshake that fails ends connect with nil and the reason, and the host name is sent in it (SNI); websocket/client_copas.lua: sock_handshake (TLS without stopping the other threads); websocket/tools.lua: parse_url gives an IPv6 address without brackets and the Host header as fifth result, which websocket/handshake.lua uses. Each place is marked `XtouchPR`.

| file | sha256 |
| --- | --- |
| websocket.lua | a96f417d4654f3397b17f613f82bf1d709419c5a879fc501188ea827051d5c40 |
| websocket/bit.lua | de49b1178250eadebe03002b9efa6276f5154a30da2629dafcf8bf4a9850c68e |
| websocket/client_copas.lua | b4c87ba5686dd7c67d4364ba44e87ab6c466c0ebd74557e3370847509f77486a |
| websocket/client_ev.lua | 34620a6311d7675a7bd87341a8a92e9e7d2c732830794650dd72377522254564 |
| websocket/client.lua | 56d81b390478fad582d8321357c994642dbb5a0f67778b39082e1af744f2d91b |
| websocket/client_sync.lua | 08cfa591f061579853d6cccd50ea9aa878edd0098da98fde8f0bf1bd11258ef6 |
| websocket/ev_common.lua | 4b916a4893018c37b3663d71df3d35ffa9aef52db170759a6e656c0957b7f98f |
| websocket/frame.lua | ac3ad4fb0327c4a675ad07c9e8d222035bbc2d8fc52eabf54476b73d231eaace |
| websocket/handshake.lua | 0419b1f9edae5be17536b06cbbf58203fc1ce9405e824cb6ef2bfa30c647768d |
| websocket/server_copas.lua | 9db34032b844821ead1a0619138331422c8f91c245f0943b6f507c285bc354ef |
| websocket/server_ev.lua | 5720e5e2f703caf60eee7f9929dede702b9aca90a8fde2ff9e222432fe021091 |
| websocket/server.lua | 0c53e9f177b61d6d0ed347b0973a2341670e91ff9e9f757680e57dabada741db |
| websocket/sync.lua | 47d4b11ce31763eb4b838a7fd7e5f8280a558156c2d71b89cf98d5b95d33b6b1 |
| websocket/tools.lua | 250bebc061eb1177787f9b938a7edb1c36e8351102455d5d3f46a2ce17c09164 |

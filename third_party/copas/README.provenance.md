# copas

- Upstream: https://github.com/lunarmodules/copas
- Version: 4.12.0, commit f4dd9fad5b6b65806c090fadc18488f6a7cc3145
- Licence: MIT (LICENSE)
- copas.lua: `copas.receive` and `receive` of a wrapped socket take a third argument, the size limit, and hand it to the socket; `copas.timeout` with a time and no function is an error (both marked "XtouchPR"; upstream SHA-256 c6fd3823a86b74e73f2b5258e1173ed82c6f8f0aac5908e8bdb8d356232c9696). The other files are unmodified. Embedded in Lua/compat/net_modules_embed.c; loaded by require() only.

| file | sha256 |
| --- | --- |
| copas.lua | 8d43b63fac289f2b8adb4ab60fed3eaf425971410ed43ceb26a9ed5342ce6329 |
| copas/ftp.lua | b49b3ea2e122402e9023a76625f370f9829200ddff4a202425e25db0dcb79024 |
| copas/future.lua | bb59e601fc75056a340d72b6f5c3e7f5a3e62f91e2680a61faed03a4f774dc79 |
| copas/http.lua | 72679a708e1ae9e6b729f97e1e8e8251183e5c275e8506ccf582831add54fe11 |
| copas/lock.lua | 1f51a056d0c38d5274cbd981c23ca60ee250ed918d24b3b6f6f9e34149d69ac2 |
| copas/queue.lua | bbd585b981ff8a8f9f348b8e569b9089a13752080e4bfabeef39a9d4fcda07f8 |
| copas/semaphore.lua | 329f06f72399e1eec9b7a0cbbbaa643c1fcd1b7dfed7bf24e33a2db323b21d2a |
| copas/smtp.lua | ee18e90feb2630f77f2688d1f9ec3272894c333bc6113ddd79adecf649a4b2a1 |
| copas/timer.lua | e4dc862465fc3d02f0a7183bbf2916fa7f9a6c8d4b82d6ee16104aa9c2cafc76 |

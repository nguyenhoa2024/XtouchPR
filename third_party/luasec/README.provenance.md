# luasec

- Upstream: https://github.com/brunoos/luasec
- Version: ssl.lua and https.lua from v1.3.2; https.lua is loaded twice, as `https` and as `ssl.https` (two tables, as in the original 1.3.8-20261225)
- Licence: MIT (LICENSE)
- The .lua files are unmodified. luasec_mbedtls.c is written for this app: the modules ssl.core, ssl.context, ssl.x509 and ssl.config on mbedTLS instead of OpenSSL; TLS 1.0, 1.1 and old curves by OpenSSL 1.1.1w (Lua/oldtls.h).

| file | sha256 (as stored here) |
| --- | --- |
| https.lua | 9cad3b296c18fb7bf08511470c3279de2cbd102a3d3eac59dcfa8479debfa4e0 |
| luasec_mbedtls.c | c29ec7bece8b3fbe98491268a8a8b2ee0031df048c9042f449a69b0607d076d8 |
| luasec_mbedtls.c | ca77e6cfd20667ed3ad1effe612603dd44419f58ef981092dcaf6ee6b59ac4e9 |
| ssl.lua | b132feb9f26ac38cb1eca19ef30ed1a58809c75aece03d844dbb8feb9604a45c |

# lua-cjson, OpenResty branch (vendored)

| | |
|---|---|
| Library | lua-cjson (`lua_cjson.c`, `strbuf.*`, `fpconv.*`) |
| Version | main branch, commit `5f53e878d0441e1555f53060178c61d161079e06` (2026-09-06). The releases up to 2.1.0.20 lack `encode_indent` and `decode_allow_comment`, which the original has. It reports 2.1.0.11, as the original does |
| Licence | **MIT** (`LICENSE`) |
| Source | https://github.com/openresty/lua-cjson/archive/5f53e878d0441e1555f53060178c61d161079e06.tar.gz |
| SHA-256 (tar.gz) | `bd4b63d7504a8984cf979095efcadd5d55dd5bd9a391ac889d5cce4dd65efa68` |
| Used for | `json.*`, `require('cjson')`, `require('cjson.safe')` |

Local change: `moc.patch` (the decode buffer is freed when Lua runs out of memory). Not in project.yml: included by `Lua/compat/std_cjson.c` and `std_cjson_buf.c`.

# lua-zip

- Upstream: https://github.com/brimworks/lua-zip, commit 291ca28
- Licence: MIT (LICENSE, from its README)
- Changes: includes ../libzip/zip.h; file paths go through moc_path_map (paths of the original lead to the data folder). An archive that cannot be written is discarded (its file and memory are given back), and `errno` is used only for errors of the system.

| file | sha256 (as stored here) |
| --- | --- |
| lua_zip.c | 3b682d80c5d5ca828e41f59bb2bc1d6b893d263789642c20d43b1c777568e3aa |

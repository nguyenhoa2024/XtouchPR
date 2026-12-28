<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Phương thức của đối tượng

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## :sqlite3

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:2226 | tests/extlibs/matrix_ready.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:busy_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1882 | tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:52 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:busy_timeout` | có | có | có | third_party/lsqlite3/lsqlite3.c:1913 | tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:51 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:979 | tests/extlibs/sqlite.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:close` | có | có | có | third_party/lsqlite3/lsqlite3.c:2237 | tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/extlibs/origpath.lua:3 | PC đạt (6 bài) | không | TEST-PASS |  |
| `:sqlite3:close_vm` | có | có | có | third_party/lsqlite3/lsqlite3.c:2244 | tests/extlibs/sqlite.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:commit_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1500 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:create_aggregate` | có | có | có | third_party/lsqlite3/lsqlite3.c:1255 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:create_collation` | có | có | có | third_party/lsqlite3/lsqlite3.c:1294 | tests/extlibs/sqlite.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:create_function` | có | có | có | third_party/lsqlite3/lsqlite3.c:1251 | tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `:sqlite3:db_filename` | có | có | có | third_party/lsqlite3/lsqlite3.c:1009 | tests/extlibs/sqlite.lua:48 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 | tests/extlibs/sqlite.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:14; tests/device/root_check.lua:49 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:error_code` = `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 | tests/extlibs/sqlite.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:error_message` = `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:14 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 | tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/device/root_check.lua:49 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:execute` = `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 | tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `:sqlite3:get_ptr` | có | có | có | third_party/lsqlite3/lsqlite3.c:2278 | tests/extlibs/sqlite.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:interrupt` | có | có | có | third_party/lsqlite3/lsqlite3.c:1003 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:isopen` | có | có | có | third_party/lsqlite3/lsqlite3.c:965 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:3 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:last_insert_rowid` | có | có | có | third_party/lsqlite3/lsqlite3.c:971 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:load_extension` | có | có | có | third_party/lsqlite3/lsqlite3.c:1325 | tests/extlibs/sqlite.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:nrows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2217 | tests/extlibs/sqlite.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:prepare` | có | có | có | third_party/lsqlite3/lsqlite3.c:2044 | tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:33; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `:sqlite3:progress_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1637 | tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:rollback_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1560 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:rows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2213 | tests/extlibs-ssl (C); tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:12 | PC đạt (3 bài) | không | TEST-PASS |  |
| `:sqlite3:total_changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:985 | tests/extlibs/sqlite.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:trace` | có | có | có | third_party/lsqlite3/lsqlite3.c:1367 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:update_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1435 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:urows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2222 | tests/extlibs/sqlite.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |

## :sqlite3:bu

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:bu:finish` | có | có | có | third_party/lsqlite3/lsqlite3.c:1803 | tests/extlibs/sqlite.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:bu:pagecount` | có | có | có | third_party/lsqlite3/lsqlite3.c:1797 | tests/extlibs/sqlite.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:bu:remaining` | có | có | có | third_party/lsqlite3/lsqlite3.c:1791 | tests/extlibs/sqlite.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:bu:step` | có | có | có | third_party/lsqlite3/lsqlite3.c:1770 | tests/extlibs/sqlite.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |

## :sqlite3:ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:ctx:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:836 | tests/extlibs/matrix_ready.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:aggregate_count` | có | có | có | third_party/lsqlite3/lsqlite3.c:877 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:get_aggregate_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:861 | tests/extlibs/sqlite.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result` | có | có | có | third_party/lsqlite3/lsqlite3.c:889 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/extlibs/sqlite.lua:18 | PC đạt (3 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_blob` | có | có | có | third_party/lsqlite3/lsqlite3.c:915 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_double` | có | có | có | third_party/lsqlite3/lsqlite3.c:923 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_error` | có | có | có | third_party/lsqlite3/lsqlite3.c:930 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_int` | có | có | có | third_party/lsqlite3/lsqlite3.c:938 | tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_null` | có | có | có | third_party/lsqlite3/lsqlite3.c:945 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_number` = `:sqlite3:ctx:result_double` | có | có | có | third_party/lsqlite3/lsqlite3.c:923 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:result_text` | có | có | có | third_party/lsqlite3/lsqlite3.c:951 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:set_aggregate_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:868 | tests/extlibs/sqlite.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:ctx:user_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:854 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## :sqlite3:vm

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:vm:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:322 | tests/extlibs/matrix_ready.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind` | có | có | có | third_party/lsqlite3/lsqlite3.c:587 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind_blob` | có | có | có | third_party/lsqlite3/lsqlite3.c:600 | tests/extlibs/sqlite.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind_names` | có | có | có | third_party/lsqlite3/lsqlite3.c:660 | tests/extlibs/sqlite.lua:7 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind_parameter_count` | có | có | có | third_party/lsqlite3/lsqlite3.c:573 | tests/extlibs/sqlite.lua:6 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind_parameter_name` | có | có | có | third_party/lsqlite3/lsqlite3.c:579 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:bind_values` | có | có | có | third_party/lsqlite3/lsqlite3.c:610 | tests/extlibs/sqlite.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:columns` | có | có | có | third_party/lsqlite3/lsqlite3.c:397 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:data` | có | có | có | third_party/lsqlite3/lsqlite3.c:514 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:finalize` | có | có | có | third_party/lsqlite3/lsqlite3.c:352 | tests/extlibs/matrix_ready.lua:33; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/extlibs/sqlite.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_name` | có | có | có | third_party/lsqlite3/lsqlite3.c:418 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_named_types` = `:sqlite3:vm:type` | có | có | có | third_party/lsqlite3/lsqlite3.c:530 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_named_values` = `:sqlite3:vm:data` | có | có | có | third_party/lsqlite3/lsqlite3.c:514 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_names` = `:sqlite3:vm:inames` | có | có | có | third_party/lsqlite3/lsqlite3.c:449 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_type` | có | có | có | third_party/lsqlite3/lsqlite3.c:426 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_types` = `:sqlite3:vm:itypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:463 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_unames` | có | có | có | third_party/lsqlite3/lsqlite3.c:490 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_utypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:502 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_uvalues` | có | có | có | third_party/lsqlite3/lsqlite3.c:477 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_value` | có | có | có | third_party/lsqlite3/lsqlite3.c:409 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:get_values` = `:sqlite3:vm:idata` | có | có | có | third_party/lsqlite3/lsqlite3.c:434 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:idata` | có | có | có | third_party/lsqlite3/lsqlite3.c:434 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:inames` | có | có | có | third_party/lsqlite3/lsqlite3.c:449 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:isopen` | có | có | có | third_party/lsqlite3/lsqlite3.c:316 | tests/extlibs/sqlite.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:itypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:463 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:last_insert_rowid` | có | có | có | third_party/lsqlite3/lsqlite3.c:384 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:nrows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2151 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:reset` | có | có | có | third_party/lsqlite3/lsqlite3.c:357 | tests/extlibs/sqlite.lua:7 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:rows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2147 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:step` | có | có | có | third_party/lsqlite3/lsqlite3.c:340 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:40 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:type` | có | có | có | third_party/lsqlite3/lsqlite3.c:530 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:vm:urows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2155 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## DIR*

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `DIR*:close` | có | có | có | third_party/lunix/src/unix.c:8452 | tests/compat/matrix_rest.lua; tests/extlibs/unix_lib.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `DIR*:files` | có | có | có | third_party/lunix/src/unix.c:8424 | tests/extlibs/unix_lib.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `DIR*:read` | có | có | có | third_party/lunix/src/unix.c:8371 | tests/compat/matrix_rest.lua; tests/extlibs/unix_lib.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `DIR*:rewind` | có | có | có | third_party/lunix/src/unix.c:8442 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## FILE*

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `FILE*:__close` | — | — | có | Lua/liolib.c:236 | tests/compat/observed_behav3.lua:4; tests/compat/observed_uielem.lua:21; tests/compat/csafe.lua:32; tests/compat/std_original.lua:9 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `FILE*:__tostring` | có | có | có | Lua/liolib.c:178 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `FILE*:close` | có | có | có | Lua/liolib.c:223 | tests/compat/observed_cbase.lua:101; tests/compat/observed_cv_h264.lua:10; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_more.lua:601 | PC đạt (52 bài) | không | TEST-PASS |  |
| `FILE*:flush` | có | có | có | Lua/liolib.c:783 | tests/extlibs/unix.lua:5; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `FILE*:getfd` = `dpopen.getfd` | có | có | có | Lua/compat/std_proc.c:329 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `FILE*:getpid` = `dpopen.getpid` | có | có | có | Lua/compat/std_proc.c:330 | tests/compat/observed_cbase.lua:66; tests/compat/popen_full.lua:26; tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `FILE*:lines` | có | có | có | Lua/liolib.c:388 | tests/compat/std_shell.lua:47; tests/compat_net/lcurl.lua:72; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `FILE*:read` | có | có | có | Lua/liolib.c:645 | tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_more.lua:601; tests/compat/observed_cv_video.lua:189; tests/compat/observed_files.lua:12 | PC đạt (29 bài) | không | TEST-PASS |  |
| `FILE*:seek` | có | có | có | Lua/liolib.c:732 | tests/compat/observed_files.lua:68; tests/extlibs/lcurl.lua:11; tests/extlibs/unix_lib.lua:14; tests/device/root_check.lua:29 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `FILE*:setnonblock` = `dpopen.setnonblock` | có | có | có | Lua/compat/std_proc.c:332 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `FILE*:setvbuf` | có | có | có | Lua/liolib.c:757 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `FILE*:wclose` = `dpopen.wclose` | có | có | có | Lua/compat/std_proc.c:335 | tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `FILE*:write` | có | có | có | Lua/liolib.c:725 | tests/compat/observed_cv_h264.lua:55; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_obj.lua:100; tests/compat/observed_cv_video.lua:191 | PC đạt (38 bài) | không | TEST-PASS |  |

## SSL:Certificate

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `SSL:Certificate:checkhost` | — | có NEW | có | third_party/luasec/luasec_mbedtls.c:700 | tests/compat_net/observed_certhost.lua:82; tests/compat_net/observed_sockext.lua:92 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:digest` | có | có | có | third_party/luasec/luasec_mbedtls.c:710 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:extensions` | có | có | có | third_party/luasec/luasec_mbedtls.c:722 | tests/compat_net/tls.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:getsignaturename` | có | có | có | third_party/luasec/luasec_mbedtls.c:718 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `SSL:Certificate:issued` | có | có | có | third_party/luasec/luasec_mbedtls.c:727 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:issuer` | có | có | có | third_party/luasec/luasec_mbedtls.c:676 | tests/compat_net/oldtls.lua:32; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notafter` | có | có | có | third_party/luasec/luasec_mbedtls.c:679 | tests/compat_net/observed_sockext.lua:89 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notafter_t` | có | có | có | third_party/luasec/luasec_mbedtls.c:687 | tests/compat_net/observed_sockext.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notbefore` | có | có | có | third_party/luasec/luasec_mbedtls.c:678 | tests/compat_net/observed_sockext.lua:89 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notbefore_t` | có | có | có | third_party/luasec/luasec_mbedtls.c:686 | tests/compat_net/observed_sockext.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:pem` | có | có | có | third_party/luasec/luasec_mbedtls.c:716 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:pubkey` | có | có | có | third_party/luasec/luasec_mbedtls.c:717 | tests/compat_net/oldtls.lua:15; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:serial` | có | có | có | third_party/luasec/luasec_mbedtls.c:709 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `SSL:Certificate:setencode` | có | có | có | third_party/luasec/luasec_mbedtls.c:720 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `SSL:Certificate:subject` | có | có | có | third_party/luasec/luasec_mbedtls.c:675 | tests/compat_net/oldtls.lua:52; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:validat` | có | có | có | third_party/luasec/luasec_mbedtls.c:708 | tests/compat_net/tls.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |

## SSL:Connection

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `SSL:Connection:close` | — | — | có | third_party/luasec/luasec_mbedtls.c:442 | tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_sockext.lua:101; tests/compat_net/observed_tlswords.lua:16; tests/compat_net/oldtls.lua:32 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:dohandshake` | — | — | có | third_party/luasec/luasec_mbedtls.c:534 | tests/compat_net/oldtls.lua:29; tests/compat_net/tls.lua:22 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:exportkeyingmaterial` | — | — | có | third_party/luasec/luasec_mbedtls.c:652 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getalpn` | — | — | có | third_party/luasec/luasec_mbedtls.c:573 | tests/compat_net/tls.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getfd` | — | — | có | third_party/luasec/luasec_mbedtls.c:557 | tests/compat_net/oldtls.lua:43 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getfinished` | — | — | có | third_party/luasec/luasec_mbedtls.c:650 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeercertificate` | — | — | có | third_party/luasec/luasec_mbedtls.c:615 | tests/compat_net/oldtls.lua:32; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerchain` | — | — | có | third_party/luasec/luasec_mbedtls.c:617 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerfinished` | — | — | có | third_party/luasec/luasec_mbedtls.c:651 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerverification` | — | — | có | third_party/luasec/luasec_mbedtls.c:629 | tests/compat_net/oldtls.lua:31; tests/compat_net/tls.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getsniname` | — | — | có | third_party/luasec/luasec_mbedtls.c:604 | tests/compat_net/oldtls.lua:51; tests/compat_net/tls.lua:22 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:info` | — | — | có | third_party/luasec/ssl.lua:266 → third_party/luasec/luasec_mbedtls.c:562 | tests/compat_net/oldtls.lua:31; tests/compat_net/tls.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:receive` | — | — | có | third_party/luasec/luasec_mbedtls.c:553 | tests/compat_net/oldtls.lua:30; tests/compat_net/tls.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:send` | — | — | có | third_party/luasec/luasec_mbedtls.c:552 | tests/compat_net/oldtls.lua:30; tests/compat_net/tls.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:sethost` | — | — | có | third_party/luasec/luasec_mbedtls.c:582 | tests/compat_net/observed_certhost.lua:88; tests/compat_net/observed_sockext.lua:98; tests/compat_net/oldtls.lua:38; tests/compat_net/tls.lua:21 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:sethostflags` | — | — | có | third_party/luasec/luasec_mbedtls.c:590 | tests/compat_net/observed_sockext.lua:99; tests/compat_net/tls.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:settimeout` | — | — | có | third_party/luasec/luasec_mbedtls.c:556 | tests/compat_net/observed_tlswords.lua:15; tests/compat_net/download.lua:26; tests/compat_net/oldtls.lua:29; tests/compat_net/tls.lua:21 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:sni` | — | — | có | third_party/luasec/luasec_mbedtls.c:597 | tests/compat_net/oldtls.lua:29; tests/compat_net/tls.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## XXTJSCContextPtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTJSCContextPtrMeta:check_syntax` | — | — | có | Lua/compat/ffi_jscore.c:399 | tests/compat/observed_jscore.lua:117 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:dofile` | — | — | có | Lua/compat/ffi_jscore.c:463 | tests/compat/observed_jscore.lua:123; tests/compat/js_origpath.lua:13 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:dofile_async` | — | — | có | Lua/compat/ffi_jscore.c:486 | tests/compat/observed_jscore.lua:125 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:eval` | — | — | có | Lua/compat/ffi_jscore.c:386 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:50; tests/compat/observed_jsnode.lua:121; tests/compat/observed_jsurl.lua:145; tests/device/ffi_check.lua:78 | PC đạt (24 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:eval_async` | — | — | có | Lua/compat/ffi_jscore.c:388 | tests/compat/observed_jscore.lua:136 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:get` | — | — | có | Lua/compat/ffi_jscore.c:529 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:190; tests/compat/csafe.lua:46; tests/ffi/jscore.lua:12 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:global` | — | — | có | Lua/compat/ffi_jscore.c:533 | tests/compat/observed_jscore.lua:115; tests/ffi/jscore.lua:14 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:534 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:preload` | — | — | có | Lua/compat/ffi_jscore.c:448 | tests/compat/observed_jscore.lua:129 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pump` | — | — | có | Lua/compat/ffi_jscore.c:488 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:109 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pump_async` | — | — | có | Lua/compat/ffi_jscore.c:488 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsnode.lua:113 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:536 | tests/compat/observed_jscore.lua:142; tests/compat/observed_jsnode.lua:167; tests/compat/jscanvas.lua:1172; tests/ffi/jscore.lua:14 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:remote_inspection_enabled` | — | — | có | Lua/compat/ffi_jscore.c:489 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:530 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:166; tests/compat/csafe.lua:42; tests/ffi/jscore.lua:11 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:set_json` | — | — | có | Lua/compat/ffi_jscore.c:531 | tests/compat/observed_jscore.lua:111 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:value` | — | — | có | Lua/compat/ffi_jscore.c:532 | tests/compat/observed_jscore.lua:113 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## XXTJSValuePtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTJSValuePtrMeta:call` | — | — | có | Lua/compat/ffi_jscore.c:663 | tests/compat/observed_jscore.lua:79; tests/ffi/jscore.lua:10 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:call_as` | — | — | có | Lua/compat/ffi_jscore.c:670 | tests/compat/observed_jscore.lua:80 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:get` | — | — | có | Lua/compat/ffi_jscore.c:550 | tests/compat/observed_jscore.lua:115 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:invoke` | — | — | có | Lua/compat/ffi_jscore.c:692 | tests/compat/observed_jscore.lua:86 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:is_array` | — | — | có | Lua/compat/ffi_jscore.c:584 | tests/compat/observed_jscore.lua:113 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:is_undefined` | — | — | có | Lua/compat/ffi_jscore.c:578 | tests/compat/jsmore_node.lua:15; tests/compat/jsnet_formdata.lua:13; tests/compat/jsnet_http.lua:14; tests/compat/jsnet_more_streams.lua:12 | PC đạt (11 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:new` | — | — | có | Lua/compat/ffi_jscore.c:685 | tests/compat/observed_jscore.lua:90 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:560 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:559 | tests/compat/observed_jscore.lua:140 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:551 | tests/compat/observed_jscore.lua:69 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:set_json` | — | — | có | Lua/compat/ffi_jscore.c:552 | tests/compat/observed_jscore.lua:75 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_bool` | — | — | có | Lua/compat/ffi_jscore.c:586 | tests/compat/observed_jscore.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_json` | — | — | có | Lua/compat/ffi_jscore.c:603 | tests/compat/observed_jscore.lua:113; tests/compat/observed_jsnode.lua:126; tests/compat/csafe.lua:43 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_number` | — | — | có | Lua/compat/ffi_jscore.c:587 | tests/compat/observed_jscore.lua:34; tests/compat/csafe.lua:43 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_object` | — | — | có | Lua/compat/ffi_jscore.c:656 | tests/compat/observed_jscore.lua:113; tests/compat/csafe.lua:43; tests/ffi/jscore.lua:10; tests/device/ffi_check.lua:78 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_string` | — | — | có | Lua/compat/ffi_jscore.c:595 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:6; tests/compat/observed_jsurl.lua:7 | PC đạt (23 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:type` | — | — | có | Lua/compat/ffi_jscore.c:570 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:126 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## XXTNSPipePtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSPipePtrMeta:close` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSPipePtrMeta:get_rfd` | có | có | có | Lua/compat/std_extra.lua:322 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:get_wfd` | có | có | có | Lua/compat/std_extra.lua:322 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:rclose` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:320 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:read` | có | có | có | Lua/compat/std_extra.lua:324 → Lua/compat/std_extra.lua:316 | tests/compat/codex_sys.lua:95; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSPipePtrMeta:wclose` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:320 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSPipePtrMeta:write` | có | có | có | Lua/compat/std_extra.lua:330 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## XXTNSTaskPtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSTaskPtrMeta:args` = `XXTTask2PtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:355 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:env` = `XXTTask2PtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:350 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:exe_path` = `XXTTask2PtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:356 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:getpid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:289 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:interrupt` = `XXTTask2PtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần một chương trình đang chạy hoặc đã chạy bằng sys.task0: lượt này chỉ hỏi đối tượng chưa chạy; sys.task đã đối chiếu (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `XXTNSTaskPtrMeta:is_running` = `XXTTask2PtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:394 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:kill` = `XXTTask2PtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:launch` = `XXTTask2PtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:339 | tests/compat/codex_sys.lua:93; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:pid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:201 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:qos` = `XXTTask2PtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:release` = `XXTTask2PtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:399 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:resume` = `XXTTask2PtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:set_args` = `XXTTask2PtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:set_env` = `XXTTask2PtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:349 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:set_exe_path` = `XXTTask2PtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:357 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:set_qos` = `XXTTask2PtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stderr` = `XXTTask2PtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stdin` = `XXTTask2PtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stdout` = `XXTTask2PtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_work_dir` = `XXTTask2PtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:347 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:stderr` = `XXTTask2PtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:stdin` = `XXTTask2PtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:stdout` = `XXTTask2PtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/codex_sys.lua:95; tests/compat/objs_census.lua:212; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:suspend` = `XXTTask2PtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:terminate` = `XXTTask2PtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:termination_reason` = `XXTTask2PtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:401 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:30; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần một chương trình đang chạy hoặc đã chạy bằng sys.task0: lượt này chỉ hỏi đối tượng chưa chạy; sys.task đã đối chiếu (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `XXTNSTaskPtrMeta:termination_status` = `XXTTask2PtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:400 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần một chương trình đang chạy hoặc đã chạy bằng sys.task0: lượt này chỉ hỏi đối tượng chưa chạy; sys.task đã đối chiếu (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `XXTNSTaskPtrMeta:wait_until_exit` = `XXTTask2PtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:382 → Lua/compat/std_extra.lua:316 | tests/compat/codex_sys.lua:94; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:work_dir` = `XXTTask2PtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:348 → Lua/compat/std_extra.lua:316 | tests/compat/matrix_pos.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## XXTTask2PtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTTask2PtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:355 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:350 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:356 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:getpid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:289 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:gid` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:394 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:339 | tests/compat/codex_sys.lua:93; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:pgid` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:201 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:399 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:349 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:357 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_gid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_pgid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_uid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:347 → Lua/compat/std_extra.lua:339 | tests/compat/matrix_pos.lua; tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/codex_sys.lua:95; tests/compat/objs_census.lua:212; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:401 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:30; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:400 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:uid` | có | có | có | Lua/compat/std_extra.lua:282 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:382 → Lua/compat/std_extra.lua:316 | tests/compat/codex_sys.lua:94; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:348 → Lua/compat/std_extra.lua:316 | tests/compat/matrix_pos.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## _LuaCFNotificationCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCFNotificationCenterCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c: l_note_release |  |  | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## _LuaCPDistributedMessagingCenterCallback

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCPDistributedMessagingCenterCallback:release` | — | — | có | tests/ffi/messages.c | tests/ffi/messages.lua:13 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## _LuaCPDistributedMessagingCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCPDistributedMessagingCenterCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c: l_msg_release |  |  | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## _LuaDispatchSourceCallback

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaDispatchSourceCallback:get_data` | có | có | có | Lua/compat/ffi_apple.c:417 | tests/ffi/dispatch.lua:72; tests/device/sysmisc_check.lua:29 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:get_handle` | có | có | có | Lua/compat/ffi_apple.c:418 | tests/ffi/dispatch.lua:74; tests/device/sysmisc_check.lua:32 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:get_mask` | có | có | có | Lua/compat/ffi_apple.c:419 | tests/ffi/dispatch.lua:74; tests/device/sysmisc_check.lua:32 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:merge_data` | có | có | có | Lua/compat/ffi_apple.c:420 | tests/ffi/dispatch.lua:72; tests/device/sysmisc_check.lua:30 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:release` | có | có | có | Lua/compat/ffi_apple.c:423 | tests/ffi/dispatch.lua:68 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:resume` | có | có | có | Lua/compat/ffi_apple.c:422 | tests/ffi/dispatch.lua:72 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `_LuaDispatchSourceCallback:suspend` | có | có | có | Lua/compat/ffi_apple.c:421 | tests/ffi/dispatch.lua:72 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## _LuaHIDEventCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaHIDEventCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c:444 | tests/ffi/hid.lua:44 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## alien buffer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `alien buffer:get` | — | — | có | third_party/alien/alien.c:1098 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:set` | — | — | có | third_party/alien/alien.c:1045 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:topointer` | — | — | có | third_party/alien/alien.c:1027 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:tostring` | — | — | có | third_party/alien/alien.c:1006 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## alien function

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `alien function:types` | — | — | có | third_party/alien/alien.c:641 | tests/ffi/blocks.lua:27; tests/ffi/matrix_alien.lua; tests/ffi/matrix_ready.lua:13 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## app.xxtouch.ui_element.observer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.observer:add` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:28 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.observer:close` | — | có NEW | có | Lua/compat/input_elements.lua:341 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:213; tests/compat/uielem_observe.lua:33 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.observer:is_running` | — | có NEW | có | Lua/compat/input_elements.lua:329 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.observer:last_error` | — | có NEW | có | Lua/compat/input_elements.lua:330 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14; tests/device/sysmisc_check.lua:11 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.observer:remove` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:29 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## app.xxtouch.ui_element.snapshot

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.snapshot:clear_text` | — | có NEW | có | Lua/compat/input_elements.lua:238 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:click` | — | có NEW | có | Lua/compat/input_elements.lua:212 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:149 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:decrease` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:find` | — | có NEW | có | Lua/compat/input_elements.lua:407 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147; tests/device/api_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:find_all` | — | có NEW | có | Lua/compat/input_elements.lua:408 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:increase` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:153 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:input_text` | — | có NEW | có | Lua/compat/input_elements.lua:233 → Lua/compat/input_elements.lua:409 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `app.xxtouch.ui_element.snapshot:scroll` | — | có NEW | có | Lua/compat/input_elements.lua:215 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:151 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:set_checked` | — | có NEW | có | Lua/compat/input_elements.lua:241 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:set_text` | — | có NEW | có | Lua/compat/input_elements.lua:237 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:152 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:set_value` | — | có NEW | có | Lua/compat/input_elements.lua:250 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:153 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:toggle` | — | có NEW | có | Lua/compat/input_elements.lua:239 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## apple_ocr_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `apple_ocr_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `apple_ocr_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `apple_ocr_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `apple_ocr_request_object:results` | có | có | có | Lua/compat/image.lua:101 → Lua/compat/image.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## archive{entry}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `archive{entry}:pathname` | — | — | có | third_party/lua-archive/ar_entry.c:419 | tests/compat_net/zip.lua:16; tests/device/net_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |

## archive{read}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `archive{read}:close` | — | — | có | third_party/lua-archive/ar_read.c:186 | tests/compat_net/zip.lua:16 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `archive{read}:data` | — | — | có | third_party/lua-archive/ar_read.c:289 | tests/compat_net/zip.lua:16 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `archive{read}:next_header` | — | — | có | third_party/lua-archive/ar_read.c:259 | tests/compat_net/zip.lua:16; tests/device/net_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |

## archive{write}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `archive{write}:close` | — | — | có | third_party/lua-archive/ar_write.c:207 | tests/compat_net/zip.lua:15 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `archive{write}:data` | — | — | có | third_party/lua-archive/ar_write.c:295 | tests/compat_net/zip.lua:15 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `archive{write}:header` | — | — | có | third_party/lua-archive/ar_write.c:271 | tests/compat_net/zip.lua:15; tests/device/net_check.lua:38 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |

## async_alert{object}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_alert{object}:dismiss` | có | có | có | Lua/compat/input_dialog.lua:204 → Lua/compat/input.c:180 | tests/compat/input.lua:128; tests/device/input_check.lua:96 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần một hộp thoại đang hiện: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `async_alert{object}:results` | có | có | có | Lua/compat/input_dialog.lua:211 → Lua/compat/input_dialog.lua:205 | tests/compat/input.lua:127 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## async_http_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_http_request_object:__close` | — | — | có |  |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:cancel` | có | có | có | Lua/compat/net_asyncreq.lua:44 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:14 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:close` | — | — | có | Lua/compat/net.c:103 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:is_completion` | có | có | có | Lua/compat/net_asyncreq.lua:29 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:is_response_ready` | có | có | có | Lua/compat/net_asyncreq.lua:28 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:poll` | — | — | có | Lua/compat/net.c:94 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:progress` | có | có | có | Lua/compat/net_asyncreq.lua:30 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:14 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:read_chunk` | có | có | có | Lua/compat/net_asyncreq.lua:36 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:response_head` | có | có | có | Lua/compat/net_asyncreq.lua:34 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `async_http_request_object:results` | có | có | có | Lua/compat/net_asyncreq.lua:43 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:13 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cffi_cdata_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_cdata_handle:__add` | có | có | có |  | tests/ffi/matrix_alien.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__band` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bnot` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bor` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bxor` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__call` | có | có | có |  | tests/ffi/blocks.lua:12; tests/ffi/dispatch.lua:4; tests/ffi/matrix_alien.lua; tests/ffi/objc.lua:19 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__concat` | có | có | có |  | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `cffi_cdata_handle:__div` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__eq` | có | có | có |  | tests/ffi/matrix_cffi.lua; tests/ffi/objc.lua:3 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__idiv` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__le` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__len` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__lt` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__mod` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__mul` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__newindex` | có | có | có |  | tests/ffi/enums.lua:6; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__pairs` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cffi_cdata_handle:__pow` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__shl` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__shr` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__sub` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cffi_cdata_handle:__unm` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:_hidden` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:6 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:add_text_selector` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:8 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:alloc` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:24; tests/device/ax_check.lua:50 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:area` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:24 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:attributes` | — | — | có | Lua/compat/ffi_objc.lua:143 → Lua/compat/ffi_objc.lua:30 | tests/ffi/objc.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:count` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:14 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:each` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:10 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:free` | — | — | có |  | tests/ffi/threads.lua:46 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:init` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:24 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:length` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:13 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:middle_half` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:7 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:more` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:name` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:none` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:7 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:nothing` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cffi_cdata_handle:offset` | — | — | có | Lua/compat/ffi_objc.lua:142 | tests/ffi/objc.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:same` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:8 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:setValue` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:setValue_` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:6 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:stringWithUTF8String` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:13; tests/device/ffi_check.lua:33 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:twice` | — | — | có | iOS/AutoBridge.c:5501 | tests/ffi/matrix_alien.lua; tests/ffi/objc.lua:24; tests/device/ffi_check.lua:40 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:types` | — | — | có | Lua/compat/ffi_objc.lua:141 → Lua/compat/ffi_objc.lua:30 | tests/ffi/objc.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:value` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:24 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:yes` | — | — | có | Lua/compat/ffi_objc.lua:137 → Lua/compat/ffi_objc.lua:29 | tests/ffi/objc.lua:9 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## cffi_lib_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_lib_handle:__newindex` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_lib_handle:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## colorcall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `colorcall{class}:__call` | có | có | có | Lua/compat/ts.c:137 | tests/compat/observed_cvn.lua:1062; tests/compat/matrix_ready.lua:63; tests/compat/matrix_rest.lua; tests/compat/objs_census.lua:224 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## color{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `color{method}:__add` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__band` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__bnot` | có | có | có | Lua/compat/ts.c:172 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__bor` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__bxor` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__call` = `color{method}:__len` | có | có | có | Lua/compat/ts.c:170 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__div` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__eq` | có | có | có | Lua/compat/ts.c:173 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__idiv` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__len` | có | có | có | Lua/compat/ts.c:170 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__mul` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__newindex` | có | có | có | Lua/compat/ts.c:157 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__pow` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__shl` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__shr` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__sub` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__tostring` | có | có | có | Lua/compat/ts.c:167 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `color{method}:__unm` | có | có | có | Lua/compat/ts.c:171 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## coreml.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.decoder:decode` | có | có | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml.decoder:schema` | có | có | có | Lua/handbook/coreml.lua:320 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml.decoder:task` | có | có | có | Lua/handbook/coreml.lua:320 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## coreml.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.tracker:close` | có | có | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml.tracker:reset` | có | có | có | Lua/handbook/coreml.lua:383 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml.tracker:state` | có | có | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml.tracker:update` | có | có | có | Lua/handbook/coreml.lua:373 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:96 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## coreml_model_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_model_request_object:class_labels` | có | có | có | Lua/handbook/coreml.lua:836 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:close` | có | có | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:26; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:compute_units` | có | có | có | Lua/handbook/coreml.lua:835 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_done` | có | có | có | Lua/handbook/coreml.lua:832 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_model_request` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:851 → Lua/handbook/coreml.lua:848 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_session` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:850 → Lua/handbook/coreml.lua:848 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:metadata` | có | có | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_model_request_object:output_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:predict` = `coreml_model_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:12; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:predict_batch` = `coreml_model_request_object:run_batch` | có | có | có | Lua/handbook/coreml.lua:825 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:results` | có | có | có | Lua/handbook/coreml.lua:828 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:12; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:run_batch` | có | có | có | Lua/handbook/coreml.lua:825 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:uses_cpu_only` | có | có | có | Lua/handbook/coreml.lua:834 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |

## coreml_multi_array_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_multi_array_object:add` | có | có | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:argmax` | có | có | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:astype` | có | có | có | Lua/handbook/coreml.lua:450 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:26; tests/handbook/coremlmodel.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:cb_probe` | — | — | có | iOS/AutoBridge.c:5532 | tests/compat/observed_names1226.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `coreml_multi_array_object:clamp` = `coreml.clamp` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:clip_boxes` | có | có | có | Lua/handbook/coreml.lua:196 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:clip_keypoints` | có | có | có | Lua/handbook/coreml.lua:214 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:clone` | có | có | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:30; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:count` | có | có | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/compat/observed_names1226.lua:20; tests/handbook/coreml.lua:20; tests/handbook/regress56.lua:17; tests/handbook/regress57.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:data_type` | có | có | có | Lua/handbook/coreml.lua:57 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_pix2.lua:23; tests/compat/matrix_tensors.lua:16 | PC đạt (7 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:div` | có | có | có | Lua/handbook/coreml.lua:423 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:dot` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:443 | tests/handbook/coreml.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:exp` = `coreml.exp` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:flatten` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:gather` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:303 | tests/handbook/coreml.lua:36; tests/handbook/regress56.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:is_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:483 | tests/compat/image.lua:39 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_multi_array_object:l2_norm` | có | có | có | Lua/handbook/coreml.lua:480 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:matmul` = `coreml.matmul` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/handbook/coreml.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:max` | có | có | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:mean` | có | có | có | Lua/handbook/coreml.lua:75 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:min` | có | có | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:mul` | có | có | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/coremlmodel.lua:20; tests/handbook/regress56.lua:23 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:normalize` | có | có | có | Lua/handbook/coreml.lua:467 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:47; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:reshape` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:176; tests/handbook/coreml.lua:30; tests/handbook/coremlmodel.lua:15; tests/handbook/tokenizer.lua:51 | PC đạt (4 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:reshape_keypoints` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:scale` | có | có | có | Lua/handbook/coreml.lua:79 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:scale_points` | có | có | có | Lua/handbook/coreml.lua:477 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:select` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:295 | tests/handbook/coreml.lua:109 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:shape` | có | có | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/matrix_masks.lua:11 | PC đạt (7 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sigmoid` = `coreml.sigmoid` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:slice` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:285 | tests/handbook/coreml.lua:34; tests/handbook/tokenizer.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:softmax` | có | có | có | Lua/handbook/coreml.lua:398 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sort` | có | có | có | Lua/handbook/coreml.lua:470 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:squeeze` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:strides` | có | có | có | Lua/handbook/coreml.lua:449 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sub` | có | có | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sum` | có | có | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:take` | có | có | có | Lua/handbook/coreml.lua:480 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:to_cv_mat` | có | có | có | Lua/handbook/coreml.lua:471 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:116 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:to_ort_tensor` | — | — | có | Lua/handbook/coreml.lua:914 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:53 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `coreml_multi_array_object:to_table` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_n4ml_sample.lua:46 | PC đạt (11 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:topk` | có | có | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:transpose` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:30; tests/handbook/coremlmodel.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:unsqueeze` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:xywh_to_xyxy` | có | có | có | Lua/handbook/coreml.lua:163 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:xyxy_to_xywh` | có | có | có | Lua/handbook/coreml.lua:164 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml_text_tokenizer_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_text_tokenizer_object:context_length` | có | có | có | Lua/handbook/coreml.lua:674 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:decode` | có | có | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:35; tests/handbook/tokenizer.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:decode_batch` | có | có | có | Lua/handbook/coreml.lua:751 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:encode` | có | có | có | Lua/handbook/coreml.lua:726 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:35; tests/handbook/tokenizer.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:encode_batch` | có | có | có | Lua/handbook/coreml.lua:731 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:vocab_size` | có | có | có | Lua/handbook/coreml.lua:752 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml_vision_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_vision_request_object:class_labels` = `coreml_model_request_object:class_labels` | có | có | có | Lua/handbook/coreml.lua:836 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:close` = `coreml_model_request_object:close` | có | có | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:26; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:compute_units` = `coreml_model_request_object:compute_units` | có | có | có | Lua/handbook/coreml.lua:835 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:image_crop_and_scale_option` | có | có | có | Lua/handbook/coreml.lua:852 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28; tests/handbook/regress58.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:input_count` = `coreml_model_request_object:input_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:input_features` = `coreml_model_request_object:input_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:input_info` = `coreml_model_request_object:input_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:input_names` = `coreml_model_request_object:input_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:is_done` = `coreml_model_request_object:is_done` | có | có | có | Lua/handbook/coreml.lua:832 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:is_vision_request` = `coreml.is_vision_request` | có | có | có | Lua/handbook/coreml.lua:849 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:metadata` = `coreml_model_request_object:metadata` | có | có | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:output_count` = `coreml_model_request_object:output_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:output_features` = `coreml_model_request_object:output_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_vision_request_object:output_info` = `coreml_model_request_object:output_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:output_names` = `coreml_model_request_object:output_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `coreml_vision_request_object:predict` = `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:results` = `coreml_model_request_object:results` | có | có | có | Lua/handbook/coreml.lua:828 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:uses_cpu_only` = `coreml_model_request_object:uses_cpu_only` | có | có | có | Lua/handbook/coreml.lua:834 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.mat

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.mat:__tostring` | có | có | có | Lua/compat/image_cv.c:684 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cv.mat:absdiff` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:adaptive_threshold` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:add` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:add_weighted` | có | có | có | Lua/compat/image_cv.lua:94 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:astype` | có | có | có | Lua/compat/image_cv.lua:542 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:104; tests/compat/observed_cv_more.lua:500 | PC đạt (7 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:at` | — | — | có | Lua/compat/image_cv.lua:82 → Lua/compat/image_cv.c:97 | tests/compat/observed_cv_hog.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:bilateral_filter` | có | có | có | Lua/compat/image_cv.lua:139 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:bitwise_and` | có | có | có | Lua/compat/image_cv.lua:433 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:bitwise_not` | có | có | có | Lua/compat/image_cv.lua:92 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:bitwise_or` | có | có | có | Lua/compat/image_cv.lua:433 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:6 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:bitwise_xor` | có | có | có | Lua/compat/image_cv.lua:433 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:blur` | có | có | có | Lua/compat/image_cv.lua:131 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:bytes` | — | có NEW | có | Lua/compat/image_cv_more.lua:79 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:12; tests/compat/observed_cv_more.lua:47; tests/compat/observed_cv_obj.lua:76; tests/compat/observed_cv_video.lua:148 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:calc_hist` | có | có | có | Lua/compat/image_cv.lua:233 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_more.lua:381; tests/compat/observed_cvn.lua:10 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:canny` | có | có | có | Lua/compat/image_cv.lua:175 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:cart_to_polar` | có | có | có | Lua/compat/image_cv.lua:101 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:channels` | có | có | có | Lua/compat/image_cv.lua:425 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cv_more.lua:11; tests/compat/observed_cv_video.lua:109; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:circle` | có | có | có | Lua/compat/image_cv.lua:324 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:843; tests/compat/observed_cvn.lua:1291; tests/compat/csafe.lua:58 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:clahe` | có | có | có | Lua/compat/image_cv.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:clone` | có | có | có | Lua/compat/image_cv.lua:81 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_known28.lua:15 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:cols` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:96 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:compare` | có | có | có | Lua/compat/image_cv.lua:96 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:74 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:compare_hist` | có | có | có | Lua/compat/image_cv.lua:235 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:490 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:connected_components_with_stats` | có | có | có | Lua/compat/image_cv.lua:239 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:10; tests/compat/image.lua:27 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:convert_scale_abs` | có | có | có | Lua/compat/image_cv.lua:97 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:copy_make_border` | có | có | có | Lua/compat/image_cv.lua:199 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:348; tests/compat/observed_new1225.lua:48; tests/compat/csafe.lua:17 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:copy_to` | có | có | có | Lua/compat/image_cv.lua:105 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:count_non_zero` | có | có | có | Lua/compat/image_cv.lua:229 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_video.lua:163; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4 | PC đạt (7 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:cvn_x` | — | — | có | iOS/AutoBridge.c:5536 | tests/compat/observed_cvn.lua:24 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:cvt_color` | có | có | có | Lua/compat/image_cv.lua:214 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:429; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:143 | PC đạt (16 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:depth` | có | có | có | Lua/compat/image_cv.lua:541 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:destroy` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:29 | tests/compat/csafe.lua:62; tests/compat/image.lua:26 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:dilate` | có | có | có | Lua/compat/image_cv.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:12; tests/compat/observed_cvn.lua:487 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:distance_transform` | có | có | có | Lua/compat/image_cv.lua:178 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:divide` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:draw_contours` | có | có | có | Lua/compat/image_cv.lua:330 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1350 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:equalize_hist` | có | có | có | Lua/compat/image_cv.lua:176 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:erode` | có | có | có | Lua/compat/image_cv.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:extract_channel` | có | có | có | Lua/compat/image_cv.lua:210 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:fill_poly` | có | có | có | Lua/compat/image_cv.lua:327 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:845; tests/compat/observed_cvn.lua:1350 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:find_contours` | có | có | có | Lua/compat/image_cv.lua:262 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:23 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:find_non_zero` | có | có | có | Lua/compat/image_cv.lua:230 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:flip` | có | có | có | Lua/compat/image_cv.lua:194 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:189; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:flood_fill` | có | có | có | Lua/compat/image_cv.lua:338 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:1291; tests/compat/image.lua:25 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:gaussian_blur` | có | có | có | Lua/compat/image_cv.lua:133 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:30 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:get` | — | có NEW | có | Lua/compat/image_cv_more.lua:69 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:106; tests/compat/observed_cv_feat2.lua:10 | PC đạt (15 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:get_rect_sub_pix` | có | có | có | Lua/compat/image_cv.lua:200 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:good_features_to_track` | có | có | có | Lua/compat/image_cv.lua:348 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:hough_circles` | có | có | có | Lua/compat/image_cv.lua:345 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/review_core.lua:5 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:hough_lines_p` | có | có | có | Lua/compat/image_cv.lua:343 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/csafe.lua:10 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:hu_moments` | có | có | có | Lua/compat/image_cv.lua:284 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:in_range` | có | có | có | Lua/compat/image_cv.lua:98 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:insert_channel` | có | có | có | Lua/compat/image_cv.lua:211 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:719 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:laplacian` | có | có | có | Lua/compat/image_cv.lua:155 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:line` | có | có | có | Lua/compat/image_cv.lua:321 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1195; tests/compat/csafe.lua:58 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:magnitude` | có | có | có | Lua/compat/image_cv.lua:99 → Lua/compat/image_cv.c:106 | tests/compat/observed_new1225.lua:72 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:match_template` | có | có | có | Lua/compat/image_cv.lua:342 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:206; tests/compat/image.lua:25 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:mean` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:mean_std_dev` | có | có | có | Lua/compat/image_cv.lua:227 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:median_blur` | có | có | có | Lua/compat/image_cv.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:min_max_loc` | có | có | có | Lua/compat/image_cv.lua:231 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:moments` | có | có | có | Lua/compat/image_cv.lua:283 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/csafe.lua:14 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:morphology_ex` | có | có | có | Lua/compat/image_cv.lua:166 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:multiply` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:norm` | có | có | có | Lua/compat/image_cv.lua:112 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:8; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:normalize` | có | có | có | Lua/compat/image_cv.lua:115 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:349 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:phase` | có | có | có | Lua/compat/image_cv.lua:100 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:phase_correlate` | có | có | có | Lua/compat/image_cv.lua:349 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/csafe.lua:21 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:polar_to_cart` | có | có | có | Lua/compat/image_cv.lua:102 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:polylines` | có | có | có | Lua/compat/image_cv.lua:326 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1291 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:put_text` | có | có | có | Lua/compat/image_cv.lua:335 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1290 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:pyr_down` | có | có | có | Lua/compat/image_cv.lua:203 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:pyr_up` | có | có | có | Lua/compat/image_cv.lua:204 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:rectangle` | có | có | có | Lua/compat/image_cv.lua:322 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cvn.lua:715; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:reduce` | có | có | có | Lua/compat/image_cv.lua:232 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:remap` | có | có | có | Lua/compat/image_cv.lua:192 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:repeat` | có | có | có | Lua/compat/image_cv.lua:198 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:reshape` | — | có NEW | có | Lua/compat/image_cv_more.lua:81 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:49; tests/compat/observed_known28.lua:12; tests/compat/csafe.lua:61; tests/compat/cv_view_limits.lua:6 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:resize` | có | có | có | Lua/compat/image_cv.lua:181 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:164; tests/compat/observed_cv_warp.lua:20; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:roi` | — | có NEW | có | Lua/compat/image_cv_more.lua:88 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:51; tests/compat/observed_known28.lua:10; tests/compat/csafe.lua:61 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:rotate` | có | có | có | Lua/compat/image_cv.lua:195 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:188; tests/compat/observed_cv_obj.lua:69; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:rows` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:96 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:scharr` | có | có | có | Lua/compat/image_cv.lua:152 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:set` | — | có NEW | có | Lua/compat/image_cv_more.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:28; tests/compat/observed_cv_brisk.lua:30; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:27 | PC đạt (13 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:set_to` | có | có | có | Lua/compat/image_cv.lua:103 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1195; tests/compat/observed_mask.lua:8; tests/compat/image.lua:24 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:shape` | có | có | có | Lua/compat/image_cv.lua:541 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/csafe.lua:23 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:size` | có | có | có | Lua/compat/image_cv.lua:160 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:174; tests/compat/observed_cv_feat2.lua:10 | PC đạt (11 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:sobel` | có | có | có | Lua/compat/image_cv.lua:147 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:split` | có | có | có | Lua/compat/image_cv.lua:208 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:26 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:subtract` | có | có | có | Lua/compat/image_cv.lua:430 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:sum` | có | có | có | Lua/compat/image_cv.lua:228 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:1195; tests/compat/observed_n4screen.lua:68; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:threshold` | có | có | có | Lua/compat/image_cv.lua:123 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10 | PC đạt (7 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:to_image` | có | có | có | Lua/compat/image_cv.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:5; tests/compat/observed_new1225.lua:46 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:to_table` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:29 | tests/compat/observed_tmpl2.lua:47 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:transpose` | có | có | có | Lua/compat/image_cv.lua:193 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:type` | có | có | có | Lua/compat/image_cv.lua:8 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:26; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:warp_affine` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cv_warp.lua:24; tests/compat/observed_cvn.lua:10 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.mat:warp_perspective` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.background

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.background:apply` | — | có NEW | có | Lua/compat/image_cv_video.lua:121 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:156 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.background:get_background_image` | — | có NEW | có | Lua/compat/image_cv_video.lua:126 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:151 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.background:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:166 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.capture

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.capture:get` | — | có NEW | có | Lua/compat/image_cv_video.lua:243 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:43; tests/compat/observed_cv_video.lua:193 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.capture:read` | — | có NEW | có | Lua/compat/image_cv_video.lua:236 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:46; tests/compat/observed_cv_video.lua:199 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.capture:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:52; tests/compat/observed_cv_video.lua:202 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.capture:set` | — | có NEW | có | Lua/compat/image_cv_video.lua:165 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:50; tests/compat/observed_cv_video.lua:196 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.cascade

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.cascade:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:80; tests/compat/observed_cv_obj.lua:103 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.cascade:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:81; tests/compat/observed_cv_obj.lua:116 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.detector:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:146 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.detector:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:165 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.feature

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.feature:compute` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:55 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:47; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.feature:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:100; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.feature:detect_and_compute` | — | có NEW | có | Lua/compat/image.lua:277 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:106; tests/compat/observed_cv_feat2.lua:113; tests/compat/observed_cv_sift.lua:45 | PC đạt (8 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.feature:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:95; tests/compat/observed_cv_brisk.lua:48; tests/compat/observed_cv_feat2.lua:47; tests/compat/observed_cv_sift.lua:46 | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.hog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.hog:compute` | — | có NEW | có | Lua/compat/image_cv_obj.lua:338 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.hog:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:33 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.hog:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:59 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.matcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.matcher:knn_match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:76 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:100; tests/compat/observed_tmpl2.lua:39 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.matcher:match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:75 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_brisk.lua:111; tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:114 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.matcher:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:128; tests/compat/observed_cv_feat2.lua:115 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.qr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.qr:decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:181 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.qr:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:178 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.qr:detect_and_decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:178 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.qr:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:198 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## cv.vision.writer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.writer:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:181 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cv.vision.writer:write` | — | có NEW | có | Lua/compat/image_cv_video.lua:168 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:185 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## detect_rectangles_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `detect_rectangles_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `detect_rectangles_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `detect_rectangles_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `detect_rectangles_request_object:results` | có | có | có | Lua/compat/image.lua:101 → Lua/compat/image.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## directory metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `directory metatable:close` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/csafe.lua:36; tests/compat_net/matrix_files.lua | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `directory metatable:next` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/csafe.lua:36; tests/compat_net/matrix_files.lua | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## ev{async}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{async}:send` | — | — | có | Lua/compat/net_ev.lua:58 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{async}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{async}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{child}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{child}:getpid` | — | — | có | Lua/compat/net_ev.lua:62 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{child}:getrpid` | — | — | có | Lua/compat/net_ev.lua:62 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{child}:getstatus` | — | — | có | Lua/compat/net_ev.lua:62 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{idle}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{idle}:callback` | — | — | có | Lua/compat/net_ev.lua:40 → Lua/compat/net_ev.lua:29 | tests/compat_net/ev.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{idle}:clear_pending` | — | — | có | Lua/compat/net_ev.lua:46 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{idle}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{idle}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{io}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{io}:getfd` | — | — | có | Lua/compat/net_ev.lua:62 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25; tests/compat_net/ev.lua:12 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{io}:is_active` | — | — | có | Lua/compat/net_ev.lua:38 → Lua/compat/net_ev.lua:29 | tests/compat_net/ev.lua:16 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{io}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:12 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{io}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:12 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{loop}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{loop}:backend` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:count` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:depth` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25; tests/compat_net/ev.lua:4 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:is_default` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25; tests/compat_net/ev.lua:4; tests/compat_net/matrix_ev.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:loop` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:28; tests/compat_net/ev.lua:13; tests/compat_net/matrix_ev.lua; tests/device/net_check.lua:41 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:now` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:unloop` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:26; tests/compat_net/ev.lua:15 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:update_now` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:26; tests/compat_net/ev.lua:8 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{signal}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{signal}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{signal}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{stat}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{stat}:getdata` | — | — | có | Lua/compat/net_ev.lua:62 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{stat}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{stat}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ev{timer}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ev{timer}:again` | — | — | có | Lua/compat/net_ev.lua:58 → Lua/compat/net_ev.lua:18 | tests/compat_net/ev.lua:9 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:callback` | — | — | có | Lua/compat/net_ev.lua:40 → Lua/compat/net_ev.lua:29 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `ev{timer}:clear_pending` | — | — | có | Lua/compat/net_ev.lua:46 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:is_active` | — | — | có | Lua/compat/net_ev.lua:38 → Lua/compat/net_ev.lua:29 | tests/compat_net/ev.lua:6; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:is_pending` | — | — | có | Lua/compat/net_ev.lua:39 → Lua/compat/net_ev.lua:29 | tests/compat_net/matrix_ev.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:priority` | — | — | có | Lua/compat/net_ev.lua:43 → Lua/compat/net_ev.lua:29 | tests/compat/observed_objs.lua:22; tests/compat_net/ev.lua:14; tests/compat_net/matrix_ev.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:22; tests/compat_net/ev.lua:14; tests/compat_net/matrix_ev.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:22; tests/compat_net/ev.lua:15; tests/compat_net/matrix_ev.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## iconv_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `iconv_t:iconv` | — | — | có | third_party/lua-iconv/luaiconv.c:118 | tests/extlibs/iconv.lua:11; tests/device/std_check.lua:19 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |

## image_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `image_object:__gc` | — | — | có | iOS/AutoBridge.c:4264 | tests/compat/image.lua:41 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:__tostring` | có | có | có | iOS/AutoBridge.c:4361 | tests/compat/observed_pix2.lua:38; tests/compat/image.lua:41 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:apple_ocr` | có | có | có | Lua/compat/image.lua:110 → Lua/compat/image.lua:108 | tests/compat/observed_n4ml_async.lua:4; tests/compat/objs_census.lua:220; tests/device/image_check.lua:24 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:apple_register_translation` | có | có | có | Lua/compat/image.lua:163 → iOS/AutoBridge.c:4078 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:42 | PC: từ chối: translation: ảnh rỗng; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:binarization` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:104; tests/compat/observed_pix2.lua:38 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:binarize` | có | có | có | Lua/compat/image.lua:35 → iOS/AutoBridge.c:4305 | tests/compat/image_observed.lua:104; tests/compat/observed_n4screen.lua:74; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:binaryzation` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:103; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/image.lua:15; tests/device/image_check.lua:55 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:color_of_point` = `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4194 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5 | PC đạt (23 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:compare` | — | — | có | iOS/AutoBridge.c:4123 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: image: kích thước khác nhau | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `image_object:copy` | có | có | có | iOS/AutoBridge.c:4135 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:1000; tests/compat/observed_cvn.lua:1058; tests/compat/observed_n4screen.lua:17 | PC đạt (14 bài) | không | TEST-PASS |  |
| `image_object:crop` | có | có | có | iOS/AutoBridge.c:4091 | tests/compat/image_observed.lua:22; tests/compat/observed_cs.lua:164; tests/compat/observed_cvn.lua:1058; tests/compat/observed_tmpl2.lua:7; tests/device/image_check.lua:51 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:cv_binarization` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_binarization_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_binaryzation` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:cv_binaryzation_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_compare_image` | có | có | có | Lua/compat/image.lua:311 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1046; tests/compat/observed_cvn.lua:10; tests/handbook/regress58.lua:24; tests/handbook/regress61.lua:55 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_detect_templates` | có | có | có | Lua/compat/image.lua:269 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:757; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_tmpl2.lua:23 | PC đạt (7 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image` | có | có | có | Lua/compat/image.lua:209 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/compat/observed_speed2.lua:28 | PC đạt (8 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image_old` | có | có | có | Lua/compat/image.lua:254 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_find_polygon` | có | có | có | Lua/compat/image.lua:329 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:712; tests/compat/observed_pix2.lua:38; tests/compat/image.lua:29 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_find_shapes` | có | có | có | Lua/compat/image.lua:316 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1044; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook/regress58.lua:26 | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:cv_resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_tmpl2.lua:67; tests/compat/csafe.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_to_mat` | có | có | có | Lua/compat/image.lua:250 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:1064; tests/compat/observed_mask.lua:3; tests/compat/observed_n4ml_options.lua:125; tests/compat/observed_n4screen.lua:68 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:cv_to_shapes` | có | có | có | Lua/compat/image.lua:310 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1043; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/handbook/shapes.lua:8; tests/device/image_check.lua:66 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:destroy` | có | có | có | iOS/AutoBridge.c:4264 | tests/compat/image_observed.lua:120; tests/compat/observed_cv_h264.lua:34; tests/compat/observed_cv_video.lua:140; tests/compat/observed_n4screen.lua:90 | PC đạt (10 bài) | không | TEST-PASS |  |
| `image_object:detect_rectangles` | có | có | có | Lua/compat/image.lua:161 → Lua/compat/image.lua:104 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/compat/objs_census.lua:220; tests/device/image_check.lua:41 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:dm_find_str` | có | có | có | Lua/compat/image.lua:186 → iOS/AutoBridge.c:4496 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:dm_ocr` | có | có | có | Lua/compat/image.lua:185 → iOS/AutoBridge.c:4544 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:58; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | MISMATCH | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:draw_image` | có | có | có | iOS/AutoBridge.c:4235 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:165; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:7; tests/device/image_check.lua:23 | PC đạt (11 bài); bộ kiểm iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:find_color` | có | có | có | iOS/AutoBridge.c:4615 | tests/compat/image_observed.lua:135; tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:22; tests/device/image_check.lua:20 | PC đạt (11 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:find_image` | có | có | có | Lua/compat/image.lua:217 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:15; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:30; tests/device/input_check.lua:45 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4194 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5; tests/device/api_check.lua:26 | PC đạt (23 bài); bộ kiểm iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:height` | có | có | có | iOS/AutoBridge.c:4077 | tests/compat/observed_pix2.lua:25; tests/compat/image.lua:28; tests/handbook (C); tests/hb (C); tests/device/image_check.lua:20 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4616 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:is_colors` = `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4616 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:is_destroyed` | có | có | có | Lua/compat/image.c:45 | tests/compat/image_observed.lua:120; tests/compat/observed_pix2.lua:25; tests/compat/image.lua:10; tests/handbook/regress59.lua:10 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:jpeg_data` | có | có | có | Lua/compat/image.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/hb (C); tests/device/image_check.lua:15 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:merge` | — | — | có | iOS/AutoBridge.c:4182 | tests/compat/observed_pix2.lua:38 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:315 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:44 | PC: từ chối: chỉ có trên iOS (Core Graphics); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:new_uiimage` = `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:315 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:45 | PC: từ chối: chỉ có trên iOS (Core Graphics); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:ocr_text` | có | có | có | Lua/compat/image.lua:109 → iOS/AutoBridge.c:4078 | tests/compat/observed_n4ml_async.lua:4; tests/paddle/real.lua:18; tests/device/image_check.lua:27 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:paddle_ocr` | có | có | có | Lua/compat/image.lua:234 → iOS/AutoBridge.c:4078 | tests/paddle/real.lua:16; tests/device/image_check.lua:27 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:pixel` | — | — | có | iOS/AutoBridge.c:4083 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook/regress59.lua:26; tests/handbook/regress60.lua:13 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:png` | — | — | có | iOS/AutoBridge.c:4043 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: image: mã hoá PNG thất bại | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `image_object:png_data` = `image_object:png` | có | có | có | iOS/AutoBridge.c:4043 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:13 | PC: từ chối: image: mã hoá PNG thất bại; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:qr_decode` | có | có | có | Lua/compat/image.lua:144 → iOS/AutoBridge.c:4078 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/device/image_check.lua:40 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:qr_scan` | có | có | có | Lua/compat/image.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/device/image_check.lua:40 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:replace_color` | có | có | có | iOS/AutoBridge.c:4218 | tests/compat/image_observed.lua:87; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:30; tests/compat/observed_pix2.lua:38; tests/device/image_check.lua:15 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (9 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (9 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7575 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_album_safe` = `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7575 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_jpeg_file` | có | có | có | Lua/compat/image.lua:50 → Lua/compat/image_cv.c:106 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/hb (C); tests/device/image_check.lua:15 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:save_to_png_file` | có | có | có | iOS/AutoBridge.c:4603 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:26 | PC: từ chối: image: mã hoá PNG thất bại; bộ kiểm iPhone đạt | không | MISMATCH | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:set_color` | có | có | có | iOS/AutoBridge.c:4208 | tests/compat/image_observed.lua:104; tests/compat/observed_cs.lua:10; tests/compat/observed_cv_akaze.lua:20; tests/compat/observed_cv_brisk.lua:22; tests/device/image_check.lua:12 | PC đạt (35 bài); bộ kiểm iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:set_pixel` | — | — | có | iOS/AutoBridge.c:4126 | tests/handbook/regress59.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:size` | có | có | có | iOS/AutoBridge.c:4072 | tests/compat/image_observed.lua:16; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:9; tests/compat/observed_mask.lua:5 | PC đạt (18 bài) | không | TEST-PASS |  |
| `image_object:tess_ocr` | có | có | có | Lua/compat/image.lua:110 → Lua/compat/image.lua:108 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:36 | PC: từ chối: vocr.ocr_image: ảnh rỗng; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:to_matrix` | có | có | có | Lua/compat/image.c:107 | tests/compat/observed_cs.lua:536; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:turn_left` | có | có | có | iOS/AutoBridge.c:4283 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:12 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:turn_right` | có | có | có | iOS/AutoBridge.c:4284 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13; tests/device/image_check.lua:55 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4285 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:turn_upsidedown` = `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4285 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `image_object:width` | có | có | có | iOS/AutoBridge.c:4076 | tests/compat/observed_pix2.lua:25; tests/compat/image.lua:16; tests/handbook (C); tests/hb (C); tests/device/image_check.lua:12 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |

## lock metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lock metatable:free` | có | có | có | Lua/compat/std_libs.c | tests/compat/std_original.lua:9; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## lpeg-pattern

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lpeg-pattern:match` | — | — | có | Lua/lpeg/lptree.c:1249 | tests/compat/matrix_modules.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## lpeglabel-pattern

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lpeglabel-pattern:match` | — | — | có | Lua/lpeglabel/lpltree.c:1247 | tests/compat/matrix_modules.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## matrix_dict_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `matrix_dict_object:add_with_dict` | có | có | có | Lua/compat/image.lua:179 → Lua/compat/image_cv.c:106 | tests/compat/matrix_more.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:add_with_file` | có | có | có | Lua/compat/image.lua:180 → iOS/AutoBridge.c:2878 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `matrix_dict_object:add_with_string` | có | có | có | iOS/AutoBridge.c:4413 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:copy` | có | có | có | Lua/compat/image.lua:44 → iOS/AutoBridge.c:4395 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:89 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:count` = `matrix_dict_object:size` | — | — | có | iOS/AutoBridge.c:4419 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `matrix_dict_object:dump` | có | có | có | Lua/compat/image.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:53 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:line` | — | — | có | iOS/AutoBridge.c:4421 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `matrix_dict_object:remove` | có | có | có | Lua/compat/image.lua:171 → iOS/AutoBridge.c:4418 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:size` | có | có | có | iOS/AutoBridge.c:4419 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `matrix_dict_object:word` | — | — | có | iOS/AutoBridge.c:4431 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## moc.zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `moc.zip:add` | — | — | có | iOS/AutoBridge.c:6618 | tests/compat/codex_zip.lua:27; tests/handbook/regress58.lua:38; tests/handbook/regress59.lua:31 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:close` | — | — | có | iOS/AutoBridge.c:6854 | tests/compat/codex_zip.lua:28; tests/handbook/regress58.lua:38; tests/handbook/regress59.lua:31 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:name` | — | — | có | iOS/AutoBridge.c:6596 | tests/compat/codex_zip.lua:30; tests/handbook/regress59.lua:31 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ncnn.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ncnn.decoder:decode` | — | — | có | Lua/compat/image_ncnn.lua:115 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## ncnn.mat

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ncnn.mat:add` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:23 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:argmax` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:22; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:bytes` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:clamp` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:28 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:clone` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:copy_from_bytes` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:dims` | — | — | có | Lua/compat/image_ncnn.lua:43 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19; tests/compat/observed_objs.lua:32 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:div` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:dot` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:fill` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:flatten` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30; tests/compat/observed_pix2.lua:21 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:gather` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:get` | — | — | có | Lua/compat/image_ncnn.lua:46 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:20; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:is_released` | — | — | có | Lua/compat/image_ncnn.lua:154 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:max` | — | — | có | Lua/compat/image_ncnn.lua:50 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:mean` | — | — | có | Lua/compat/image_ncnn.lua:50 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:min` | — | — | có | Lua/compat/image_ncnn.lua:50 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:mul` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:normalize` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:rank` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:release` | — | — | có | Lua/compat/image_ncnn.lua:154 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:reshape` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25; tests/compat/observed_objs.lua:31 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:select` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:set` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:85 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:shape` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19; tests/compat/matrix_masks.lua:11; tests/compat/matrix_tensors.lua:16 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:size` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:slice` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:softmax` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sort` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:squeeze` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sub` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sum` | — | — | có | Lua/compat/image_ncnn.lua:50 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:to` | — | — | có | Lua/compat/image_ncnn.lua:31 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:24; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:to_table` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:5; tests/compat/observed_pix2.lua:21; tests/compat/matrix_masks.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:topk` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:transpose` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:type` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:15; tests/compat/observed_pix2.lua:21; tests/compat/matrix_tensors.lua:16 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:unsqueeze` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.decoder:decode` | — | — | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.decoder:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.decoder:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.decoder:task` | — | — | có | Lua/handbook/coreml.lua:247 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## onnxruntime.map

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.map:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:keys` | — | — | có | Lua/handbook/coreml.lua:983 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:pairs` | — | — | có | Lua/handbook/coreml.lua:255 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.sequence

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sequence:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:items` | — | — | có | Lua/handbook/coreml.lua:795 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:length` | — | — | có | Lua/handbook/coreml.lua:674 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:58 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.sparse_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sparse_tensor:dense_shape` | — | — | có | Lua/handbook/coreml.lua:967 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:format` | — | — | có | Lua/handbook/coreml.lua:5 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61; tests/device/api_check.lua:52 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Input is not of type sequence or map. | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.sparse_tensor:indices` | — | — | có | Lua/handbook/coreml.lua:405 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:to_dense` | — | — | có | Lua/handbook/coreml.lua:969 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:values` | — | — | có | Lua/handbook/coreml.lua:469 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tensor:bytes` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: string tensor does not support bytes() | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tensor:clone` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:56 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:select` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:shape` | — | — | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:size` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:slice` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:to` | — | — | có | Lua/handbook/coreml.lua:447 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:to_table` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:transpose` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tracker:close` | — | — | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:is_closed` | — | — | có | Lua/handbook/coreml.lua:389 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:state` | — | — | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tracker:update` | — | — | có | Lua/handbook/coreml.lua:373 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:30; tests/compat/observed_yolo.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.value

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.value:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:has_value` | — | — | có | Lua/handbook/coreml.lua:933 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime_tensor:add` | — | — | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:argmax` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:bytes` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:216 | tests/handbook/tokenizer.lua:52 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clamp` | — | — | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13; tests/handbook/regress59.lua:22 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clone` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:copy_from_bytes` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/regress58.lua:13; tests/handbook/regress59.lua:22; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime_tensor:matmul` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime_tensor:max` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:min` | — | — | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:mul` | — | — | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:rank` | — | — | có | Lua/handbook/coreml.lua:440 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime_tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:176; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:shape` | — | — | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/matrix_masks.lua:11 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:size` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:17; tests/handbook/regress57.lua:13; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:slice` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:285 | tests/handbook/tokenizer.lua:50 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sort` | — | — | có | Lua/handbook/coreml.lua:470 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sum` | — | — | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:17 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to` | — | — | có | Lua/handbook/coreml.lua:447 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:25; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_cv_mat` | — | — | có | Lua/handbook/coreml.lua:471 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_table` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/matrix_masks.lua | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:topk` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:50 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:23; tests/handbook/regress56.lua:23; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_integer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_integer:bn` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:988 | tests/extlibs/openssl_full.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_integer:i2d` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:1137 | tests/extlibs/openssl_full.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_object:ln` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:800 | tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:30 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_string

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_string:data` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:1360 | tests/extlibs/openssl_full.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_time

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_time:get` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:1104 | tests/compat_net/keys.lua:37 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:toprint` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:1451 | tests/compat_net/keys.lua:35; tests/extlibs/openssl_full.lua:30 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:tostring` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:1416 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_type

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_type:i2d` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:653 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_type:type` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/asn1.c:567 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.bio

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.bio:accept` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:748 | tests/extlibs-ssl (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:close` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:533 | tests/compat_net/openssl.lua:10; tests/extlibs/openssl_full.lua:33 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:fd` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:854 | tests/compat_net/openssl.lua:9; tests/extlibs-ssl (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:flush` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:516 | tests/extlibs/openssl_full.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:get_mem` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:669 | tests/extlibs/openssl_full.lua:33 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:gets` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:426 | tests/extlibs/openssl_full.lua:33 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:handshake` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:833 | tests/compat_net/openssl.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:push` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:619 | tests/extlibs/openssl_full.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:read` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:389 | tests/compat_net/openssl.lua:6; tests/extlibs-ssl (C); tests/extlibs/matrix_openssl.lua; tests/extlibs/matrix_ready.lua:28 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:ssl` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:797 | tests/compat_net/openssl.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:write` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/bio.c:458 | tests/compat_net/openssl.lua:7; tests/extlibs-ssl (C); tests/extlibs/matrix_openssl.lua; tests/extlibs/matrix_ready.lua:28 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.bn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.bn:__tostring` | — | — | có | third_party/lua-openssl/src/lbn.c:96 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:bits` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:81 | tests/compat_net/keys.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:gcd` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:495 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:isneg` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:214 | tests/compat_net/keys.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:rmod` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:454 | tests/compat_net/keys.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:sub` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:374 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:tonumber` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:154 | tests/compat_net/keys.lua:30; tests/extlibs/openssl_full.lua:30 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:tostring` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lbn.c:96 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.cms

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.cms:content` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cms.c:692 | tests/extlibs/openssl_full.lua:50 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.cms:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cms.c:115 | tests/extlibs/openssl_full.lua:48 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.dh

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.dh:generate_key` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/dh.c:351 | tests/extlibs/openssl_full.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.dh:parse` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/dh.c:91 | tests/extlibs/openssl_full.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_cipher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_cipher:BytesToKey` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:593 | tests/extlibs/openssl.lua:104 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:decrypt_new` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:527 | tests/extlibs/openssl.lua:47 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:encrypt` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:207 | tests/extlibs/openssl.lua:81 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:encrypt_new` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:479 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:53 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:570 | tests/extlibs/openssl.lua:75; tests/extlibs/openssl_full.lua:13 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_cipher_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_cipher_ctx:close` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:985 | tests/extlibs/openssl.lua:75 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:ctrl` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:900 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:53; tests/extlibs/openssl_full.lua:68 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:final` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:821 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:40 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:855 | tests/extlibs/openssl.lua:75 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:init` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:715 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:46; tests/extlibs/openssl_full.lua:68 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:padding` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:882 | tests/extlibs/openssl.lua:46 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:update` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/cipher.c:773 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:40; tests/extlibs/openssl_full.lua:68 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_digest

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_digest:digest` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:343 | tests/extlibs/openssl.lua:92; tests/extlibs/openssl_full.lua:12 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest:info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:368 | tests/extlibs/openssl.lua:92 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest:new` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:390 | tests/extlibs/openssl.lua:93 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_digest_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_digest_ctx:close` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:521 | tests/extlibs/openssl_full.lua:66 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:final` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:482 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:93 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:436 | tests/extlibs/openssl.lua:95 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:reset` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:536 | tests/extlibs/openssl.lua:93 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:717 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:signFinal` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:653 | tests/extlibs/openssl_full.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:signUpdate` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:619 | tests/extlibs/openssl_full.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:update` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:462 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:93; tests/extlibs/openssl_full.lua:26 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:749 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verifyFinal` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:677 | tests/extlibs/openssl_full.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verifyUpdate` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/digest.c:636 | tests/extlibs/openssl_full.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_pkey

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_pkey:decrypt` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1240 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:derive` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1604 | tests/extlibs/openssl_full.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:encrypt` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1200 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:896 | tests/compat_net/keys.lua:10; tests/extlibs/openssl_full.lua:20 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:get_public` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1292 | tests/compat_net/keys.lua:13; tests/extlibs/openssl_full.lua:20 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:is_private` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1277 | tests/compat_net/keys.lua:8; tests/extlibs/openssl_full.lua:20 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:open` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:2053 | tests/extlibs/openssl_full.lua:24; tests/device/net_check.lua:37 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:parse` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1129 | tests/compat_net/keys.lua:19; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1738 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1851 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_pkey_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_pkey_ctx:keygen` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkey.c:1393 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.hmac_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.hmac_ctx:final` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/hmac.c:235 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:98 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.hmac_ctx:size` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/hmac.c:287 | tests/extlibs/openssl.lua:98 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.hmac_ctx:update` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/hmac.c:207 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:98 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.lhash

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.lhash:get_string` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/lhash.c:121 | tests/extlibs/matrix_ready.lua:29 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ocsp_basicresp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ocsp_basicresp:info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ocsp.c:665 | tests/extlibs/openssl_full.lua:54 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ocsp_request

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ocsp_request:add` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ocsp.c:262 | tests/extlibs/openssl_full.lua:54 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ocsp_request:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ocsp.c:324 | tests/extlibs/openssl_full.lua:54 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ocsp_request:parse` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ocsp.c:410 | tests/extlibs/openssl_full.lua:54 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.pkcs7

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.pkcs7:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/pkcs7.c:237 | tests/extlibs/openssl_full.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.rsa

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.rsa:decrypt` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:163 | tests/compat_net/keys.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:encrypt` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:135 | tests/compat_net/keys.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:355 | tests/compat_net/keys.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:isprivate` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:108 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:parse` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:237 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:190 | tests/compat_net/keys.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:size` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:120 | tests/compat_net/keys.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/rsa.c:216 | tests/compat_net/keys.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.srp_gn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.srp_gn:calc_a` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:169 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_b` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:107 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_client_key` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:231 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_server_key` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:146 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_u` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:253 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_x` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:207 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:create_verifier` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/srp.c:76 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl:connect` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2420 | tests/compat_net/openssl.lua:8 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:current_cipher` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2127 | tests/extlibs/openssl_full.lua:64 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:get` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2270 | tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:handshake` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2511 | tests/compat_net/openssl.lua:9; tests/extlibs/openssl_full.lua:61 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:peer` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2054 | tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:read` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2435 | tests/compat_net/openssl.lua:6; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:session` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2756 | tests/extlibs/openssl_full.lua:62 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:set` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2353 | tests/compat_net/openssl.lua:8; tests/extlibs/openssl_full.lua:61 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:shutdown` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2583 | tests/compat_net/openssl.lua:8 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:write` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:2490 | tests/compat_net/openssl.lua:8; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl_ctx:bio` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:788 | tests/compat_net/openssl.lua:10; tests/extlibs-ssl (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:cert_store` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:649 | tests/extlibs/openssl_full.lua:60 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:options` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:483 | tests/extlibs/openssl_full.lua:64 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:ssl` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:719 | tests/compat_net/openssl.lua:8; tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:61 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:use` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:300 | tests/extlibs/openssl_full.lua:60 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:verify_locations` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:622 | tests/compat_net/openssl.lua:5 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:verify_mode` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:887 | tests/compat_net/openssl.lua:10; tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:60 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl_session

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl_session:time` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:1806 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_session:timeout` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ssl.c:1841 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_accuracy

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_accuracy:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:346 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_accuracy:totable` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:385 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_msg_imprint

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_msg_imprint:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:78 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_msg_imprint:totable` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:129 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_req

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_req:cert_req` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:781 | tests/extlibs/openssl_full.lua:55 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:927 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:msg_imprint` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:890 | tests/extlibs/openssl_full.lua:55 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:to_verify_ctx` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:914 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_resp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_resp:status_info` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:1099 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_resp_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_resp_ctx:md` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:1358 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_resp_ctx:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:1177 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_verify_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_verify_ctx:store` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:1654 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_verify_ctx:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/ots.c:1757 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509:check` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:717 | tests/compat_net/keys.lua:38; tests/extlibs/openssl_full.lua:44 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:check_host` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:801 | tests/compat_net/keys.lua:39; tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:44 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:check_ip_asc` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:837 | tests/compat_net/keys.lua:39 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:digest` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:941 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:513 | tests/compat_net/keys.lua:36; tests/extlibs/openssl_full.lua:44 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:extensions` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:1216 | tests/extlibs/openssl_full.lua:41 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:issuer` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:919 | tests/compat_net/keys.lua:36; tests/extlibs/openssl_full.lua:45 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:notafter` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:1012 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:notbefore` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:965 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:parse` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:542 | tests/compat_net/keys.lua:34 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:pubkey` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:649 | tests/compat_net/keys.lua:38 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:serial` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:1127 | tests/compat_net/keys.lua:35; tests/extlibs/openssl_full.lua:44 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:1271 | tests/extlibs/openssl_full.lua:41 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:subject` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:890 | tests/compat_net/keys.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:validat` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/x509.c:1065 | tests/compat_net/keys.lua:37; tests/extlibs/openssl_full.lua:41 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509_crl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509_crl:add` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:368 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:count` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:861 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:export` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:824 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:issuer` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:430 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:lastUpdate` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:465 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:nextUpdate` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:495 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:sign` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:614 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:verify` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:583 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:version` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/crl.c:347 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509_name

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509_name:get_text` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/xname.c:360 | tests/compat_net/keys.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_name:oneline` | — | — | có | third_party/lua-openssl/src/moc.c:44 → third_party/lua-openssl/src/xname.c:160 | tests/compat_net/keys.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## paddle_ocr_context

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_ocr_context:destroy` | có | có | có | Lua/compat/image_paddle.lua:98 → Lua/compat/image_cv.c:106 | tests/paddle/real.lua:20 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `paddle_ocr_context:predict` | có | có | có | Lua/compat/image_paddle.lua:105 → Lua/compat/image_cv.c:106 | tests/paddle/real.lua:18 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## paddle_yolov3_object_detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_yolov3_object_detector:destroy` | có | có | có | Lua/compat/image_paddle.lua:136 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `paddle_yolov3_object_detector:predict` | có | có | có | Lua/compat/image_paddle.lua:136 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## poscall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `poscall{class}:__call` | có | có | có | Lua/compat/ts.c:56 | tests/compat/observed_cvn.lua:1061; tests/compat/observed_n4touch.lua:178; tests/compat/matrix_pos.lua; tests/compat/matrix_ready.lua:63 | PC đạt (9 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## posix_spawn_file_actions_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `posix_spawn_file_actions_t:addopen` | — | — | có | third_party/lua-spawn/spawn_posix.c:349 | tests/ffi/blocks.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## pos{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pos{method}:__add` | có | có | có | Lua/compat/ts.c:103 | tests/compat/ts_screen.lua:249; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__concat` | có | có | có | Lua/compat/ts.c:120 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__le` | — | — | có | Lua/compat/ts.c:122 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:__len` | có | có | có | Lua/compat/ts.c:123 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `pos{method}:__lt` | có | có | có | Lua/compat/ts.c:121 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `pos{method}:__mod` | có | có | có | Lua/compat/ts.c:114 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__newindex` | có | có | có | Lua/compat/ts.c:94 | tests/compat/observed_cvn.lua:1061; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `pos{method}:__pow` | có | có | có | Lua/compat/ts.c:119 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__tostring` | có | có | có | Lua/compat/ts.c:101 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `pos{method}:angle_between` | — | — | có | Lua/compat/ts.c:67 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:cmpColor` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:cmp_color` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:compare_color` | — | — | có | Lua/compat/ts.c:74 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `pos{method}:dbclick` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:distance_between` | — | — | có | Lua/compat/ts.c:68 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:double_click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:polar_projection` | — | — | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:touchMoveTo` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:touch_move_to` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:unpack` | — | — | có | Lua/compat/ts.c:62 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## proxy_session_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `proxy_session_object:cookies_for_url` = `http.cookies_for_url` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:6; tests/compat_net/http.lua:37; tests/compat_net/stream.lua:39 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:copy` = `http.copy` | có | có | có | Lua/handbook/handbook.lua:334 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:copy_stream` = `http.copy_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:delete` = `http.delete` | có | có | có | Lua/handbook/handbook.lua:1665 → Lua/handbook/handbook.lua:911 | tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:delete_cookies_for_url` | có | có | có | Lua/compat/net.lua:81 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/http.lua:38; tests/compat_net/stream.lua:39 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:delete_stream` = `http.delete_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:form_urlencoded_to_table` = `http.form_urlencoded_to_table` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `proxy_session_object:get` = `http.get` | có | có | có | Lua/handbook/handbook.lua:939 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:10; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:10; tests/compat_net/many.lua:10 | PC đạt (7 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:get_stream` = `http.get_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/observed_asyncreq.lua:20; tests/compat_net/observed_n4net.lua:10; tests/compat/objs_census.lua:222; tests/compat_net/many.lua:9 | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:head` = `http.head` | có | có | có | Lua/handbook/handbook.lua:15 → Lua/handbook/handbook.lua:911 | tests/compat/codex_http.lua:3; tests/compat_net/http.lua:16; tests/handbook (C); tests/hb (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:head_stream` = `http.head_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:lock` = `http.lock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:lock_stream` = `http.lock_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:mkcol` = `http.mkcol` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:mkcol_stream` = `http.mkcol_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:move` = `http.move` | có | có | có | Lua/handbook/handbook.lua:335 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:move_stream` = `http.move_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:options` = `http.options` | có | có | có | Lua/handbook/handbook.lua:114 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:options_stream` = `http.options_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:patch` = `http.patch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:patch_stream` = `http.patch_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:post` = `http.post` | có | có | có | Lua/handbook/handbook.lua:942 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:18; tests/compat_net/observed_netrest.lua:9; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:13 | PC đạt (8 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:post_stream` = `http.post_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10; tests/compat_net/stream.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `proxy_session_object:propfind` = `http.propfind` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:propfind_stream` = `http.propfind_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:proppatch` = `http.proppatch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:proppatch_stream` = `http.proppatch_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:put` = `http.put` | có | có | có | Lua/handbook/handbook.lua:120 → Lua/handbook/handbook.lua:911 | tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/compat_net/many.lua:16; tests/handbook (C) | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:put_stream` = `http.put_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:request` = `http.request` | có | có | có | Lua/compat/net.lua:80 → iOS/AutoBridge.c:3672 | tests/compat_net/http.lua:28; tests/compat_net/stream.lua:38 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:request_stream` = `http.request_stream` | có | có | có | Lua/compat/net.lua:87 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:table_to_form_urlencoded` = `http.table_to_form_urlencoded` | có | có | có | Lua/handbook/handbook.lua:1004 → Lua/handbook/handbook.lua:12 | tests/compat/codex_http.lua:3; tests/compat_net/http.lua:34; tests/handbook (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:trace` = `http.trace` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `proxy_session_object:trace_stream` = `http.trace_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:unlock` = `http.unlock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:unlock_stream` = `http.unlock_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

## regex_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `regex_t:__tostring` | có | có | có | third_party/lunix/src/unix.c:9238 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## simulated_location.session

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `simulated_location.session:append` | — | — | có | Lua/compat/system_sim.c:98 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: simulated_location: this build is not signed with the entitlement com.apple.locationd.simulation, iOS ignores simulated | không | DEVICE-TEST-PENDING (riêng XtouchPR) | cần bài kiểm trên máy |
| `simulated_location.session:append_route` | — | — | có | Lua/compat/system_sim.c:161 | tests/compat/observed_sysmods.lua:179 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:close` | — | — | có | Lua/compat/system_sim.c:103 | tests/compat/observed_sysmods.lua:169 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:playback` | — | — | có | Lua/compat/system_sim.c:112 | tests/compat/observed_sysmods.lua:159 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:reset` | — | — | có | Lua/compat/system_sim.c:99 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:set` | — | — | có | Lua/compat/system_sim.c:97 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:start` | — | — | có | Lua/compat/system_sim.c:100 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `simulated_location.session:stop` | — | — | có | Lua/compat/system_sim.c:101 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## struct sockaddr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `struct sockaddr:__tostring` | có | có | có | third_party/lunix/src/unix.c:9063 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## tcp{client}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `tcp{client}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_sockext.lua:101; tests/compat_net/observed_tlswords.lua:19; tests/compat_net/ev.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/ev.lua:12; tests/compat_net/oldtls.lua:43 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:getpeername` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:363 | tests/compat_net/matrix_ready.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:receive` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:162 | tests/compat_net/observed_sockext.lua:49; tests/compat_net/ev.lua:12; tests/compat_net/matrix_libs.lua; tests/compat_net/oldtls.lua:41 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:send` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:157 | tests/compat_net/observed_sockext.lua:49; tests/compat_net/observed_tlswords.lua:19; tests/compat_net/ev.lua:13; tests/compat_net/matrix_libs.lua | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/ev.lua:12; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:52 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## tcp{master}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `tcp{master}:bind` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:251 | tests/luadebug (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:60; tests/compat_net/observed_wsgcd.lua:9; tests/compat_net/ev.lua:16 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:connect` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:274 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_sockext.lua:96; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/download.lua:26 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/ev.lua:16 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:listen` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:330 | tests/luadebug (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_tlswords.lua:4; tests/compat_net/download.lua:26; tests/compat_net/ev.lua:13; tests/compat_net/oldtls.lua:29 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## tcp{server}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `tcp{server}:accept` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:221 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/ev.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_netrest.lua:55; tests/compat_net/observed_sockext.lua:101 | PC đạt (11 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/ev.lua:12 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:getsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:369 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_netrest.lua:23; tests/compat_net/observed_sockext.lua:47 | PC đạt (15 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_tlswords.lua:4; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:10; tests/luadebug (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## udp{unconnected}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `udp{unconnected}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:427 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:getsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:356 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs/socket.lua:12 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:receive` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:234 | tests/extlibs/socket.lua:13 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:receivefrom` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:263 | tests/compat_net/matrix_ready.lua:14 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:sendto` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:174 | tests/compat_net/matrix_ready.lua:14; tests/extlibs/socket.lua:13 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:setsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:437 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs-ssl (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:380 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## uimatcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `uimatcher:__len` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:destroy` | có | có | có | Lua/compat/image.c:51 | tests/compat/observed_n4screen.lua:47 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `uimatcher:is_destroyed` | có | có | có | Lua/compat/image.c:94 | tests/compat/observed_n4screen.lua:47 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `uimatcher:match` | có | có | có | Lua/compat/image.c:83 → iOS/AutoBridge.c:3892 | tests/compat/observed_n4screen.lua:41 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## unixstream{client}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `unixstream{client}:close` | — | — | có | third_party/luasocket/src/unixstream.c:278 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{client}:receive` | — | — | có | third_party/luasocket/src/unixstream.c:108 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{client}:send` | — | — | có | third_party/luasocket/src/unixstream.c:103 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{client}:settimeout` | — | — | có | third_party/luasocket/src/unixstream.c:322 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## unixstream{master}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `unixstream{master}:bind` | — | — | có | third_party/luasocket/src/unixstream.c:205 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{master}:connect` | — | — | có | third_party/luasocket/src/unixstream.c:259 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{master}:listen` | — | — | có | third_party/luasocket/src/unixstream.c:289 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{master}:settimeout` | — | — | có | third_party/luasocket/src/unixstream.c:322 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## unixstream{server}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `unixstream{server}:accept` | — | — | có | third_party/luasocket/src/unixstream.c:157 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{server}:close` | — | — | có | third_party/luasocket/src/unixstream.c:278 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{server}:settimeout` | — | — | có | third_party/luasocket/src/unixstream.c:322 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## xxtouch.hardware_gamepad

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_gamepad:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:166 → Lua/compat/input_devices.lua:165 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:down` | — | có NEW | có | Lua/compat/input_devices.lua:143 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24; tests/compat/input.lua:100 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:164 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:24 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:163 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:press` | — | — | có | Lua/compat/input_devices.lua:145 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:reset` | — | có NEW | có | Lua/compat/input_devices.lua:162 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:set_dpad` | — | có NEW | có | Lua/compat/input_devices.lua:160 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:set_stick` | — | có NEW | có | Lua/compat/input_devices.lua:152 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:up` | — | có NEW | có | Lua/compat/input_devices.lua:144 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## xxtouch.hardware_keyboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_keyboard:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:85 → Lua/compat/input_devices.lua:84 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:94 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:down` | — | có NEW | có | Lua/compat/input_devices.lua:62 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:83 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:82 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:press` | — | — | có | Lua/compat/input_devices.lua:64 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:send_text` | — | — | có | Lua/compat/input_devices.lua:73 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:92 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:up` | — | có NEW | có | Lua/compat/input_devices.lua:63 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## xxtouch.hardware_mouse

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_mouse:click` | — | — | có | Lua/compat/input_devices.lua:117 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:127 → Lua/compat/input_devices.lua:126 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22; tests/compat/input.lua:98 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:down` | — | có NEW | có | Lua/compat/input_devices.lua:115 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:125 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:20 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:124 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:move` | — | có NEW | có | Lua/compat/input_devices.lua:113 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:scroll` | — | có NEW | có | Lua/compat/input_devices.lua:114 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:up` | — | có NEW | có | Lua/compat/input_devices.lua:116 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## zip{archive.file}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `zip{archive.file}:close` | — | — | có | third_party/lua-zip/lua_zip.c:648 | tests/compat_net/zip.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `zip{archive.file}:read` | — | — | có | third_party/lua-zip/lua_zip.c:676 | tests/compat_net/zip.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

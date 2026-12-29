<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Phương thức của đối tượng

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## :sqlite3

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:2226 | tests/extlibs/matrix_ready.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:busy_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1882 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:52 | PC đạt (3 bài) | không | TEST-PASS |  |
| `:sqlite3:busy_timeout` | có | có | có | third_party/lsqlite3/lsqlite3.c:1913 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:51; tests/roothelper/sqlite.lua:20 | PC đạt (4 bài) | không | TEST-PASS |  |
| `:sqlite3:changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:979 | tests/extlibs/sqlite.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:close` | có | có | có | third_party/lsqlite3/lsqlite3.c:2237 | tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/extlibs/origpath.lua:3 | PC đạt (8 bài) | không | TEST-PASS |  |
| `:sqlite3:close_vm` | có | có | có | third_party/lsqlite3/lsqlite3.c:2244 | tests/extlibs/sqlite.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:commit_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1500 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:create_aggregate` | có | có | có | third_party/lsqlite3/lsqlite3.c:1255 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:create_collation` | có | có | có | third_party/lsqlite3/lsqlite3.c:1294 | tests/extlibs/sqlite.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:create_function` | có | có | có | third_party/lsqlite3/lsqlite3.c:1251 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `:sqlite3:db_filename` | có | có | có | third_party/lsqlite3/lsqlite3.c:1009 | tests/extlibs/sqlite.lua:48 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 | tests/extlibs/sqlite.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:14; tests/roothelper (C); tests/device/root_check.lua:49 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:error_code` = `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 | tests/extlibs/sqlite.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:error_message` = `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:14; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua; tests/device/root_check.lua:49 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:execute` = `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:34; tests/extlibs/matrix_sqlite.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `:sqlite3:get_ptr` | có | có | có | third_party/lsqlite3/lsqlite3.c:2278 | tests/extlibs/sqlite.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:interrupt` | có | có | có | third_party/lsqlite3/lsqlite3.c:1003 | tests/extlibs/matrix_sqlite.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:isopen` | có | có | có | third_party/lsqlite3/lsqlite3.c:965 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:3 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:last_insert_rowid` | có | có | có | third_party/lsqlite3/lsqlite3.c:971 | tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `:sqlite3:load_extension` | có | có | có | third_party/lsqlite3/lsqlite3.c:1325 | tests/extlibs/sqlite.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:nrows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2217 | tests/extlibs/sqlite.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:prepare` | có | có | có | third_party/lsqlite3/lsqlite3.c:2044 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:33; tests/extlibs/matrix_sqlite.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `:sqlite3:progress_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1637 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:28 | PC đạt (3 bài) | không | TEST-PASS |  |
| `:sqlite3:rollback_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1560 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:rows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2213 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_sqlite.lua; tests/extlibs/sqlite.lua:12 | PC đạt (4 bài) | không | TEST-PASS |  |
| `:sqlite3:total_changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:985 | tests/extlibs/sqlite.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:trace` | có | có | có | third_party/lsqlite3/lsqlite3.c:1367 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:update_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1435 | tests/extlibs/sqlite.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `:sqlite3:urows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2222 | tests/extlibs/sqlite.lua:11; tests/roothelper (C); tests/roothelper/sqlite.lua:4 | PC đạt (3 bài) | không | TEST-PASS |  |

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
| `:sqlite3:ctx:result` | có | có | có | third_party/lsqlite3/lsqlite3.c:889 | tests/extlibs-ssl (C); tests/extlibs/matrix_sqlite.lua; tests/extlibs/matrix_text.lua; tests/extlibs/sqlite.lua:18 | PC đạt (4 bài) | không | TEST-PASS |  |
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
| `FILE*:__close` | — | — | có | Lua/liolib.c:236 | tests/compat/observed_behav3.lua:22; tests/compat/observed_cv_h264.lua:30; tests/compat/observed_refcv.lua:40; tests/compat/observed_uielem.lua:149 | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `FILE*:__tostring` | có | có | có | Lua/liolib.c:178 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `FILE*:close` | có | có | có | Lua/liolib.c:223 | tests/compat/observed_cbase.lua:101; tests/compat/observed_cv_h264.lua:10; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_more.lua:601 | PC đạt (82 bài) | không | TEST-PASS |  |
| `FILE*:flush` | có | có | có | Lua/liolib.c:783 | tests/extlibs/unix.lua:5; tests/extlibs/upstream_posix.lua:17; tests/extlibs/upstream_unix.lua:20; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `FILE*:getfd` = `dpopen.getfd` | có | có | có | Lua/compat/std_proc.c:329 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `FILE*:getpid` = `dpopen.getpid` | có | có | có | Lua/compat/std_proc.c:330 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/compat/popen_full.lua:26; tests/compat/std_new.lua:19 | PC đạt (6 bài) | không | TEST-PASS |  |
| `FILE*:lines` | có | có | có | Lua/liolib.c:388 | tests/compat/std_shell.lua:47; tests/compat_net/lcurl.lua:73; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `FILE*:read` | có | có | có | Lua/liolib.c:645 | tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_more.lua:601; tests/compat/observed_cv_video.lua:189; tests/compat/observed_files.lua:12 | PC đạt (49 bài) | không | TEST-PASS |  |
| `FILE*:seek` | có | có | có | Lua/liolib.c:732 | tests/compat/observed_files.lua:68; tests/ctlflow (C); tests/extlibs/lcurl.lua:11; tests/extlibs/unix_lib.lua:14; tests/device/root_check.lua:29 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `FILE*:setnonblock` = `dpopen.setnonblock` | có | có | có | Lua/compat/std_proc.c:332 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `FILE*:setvbuf` | có | có | có | Lua/liolib.c:757 | tests/ctlflow (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `FILE*:wclose` = `dpopen.wclose` | có | có | có | Lua/compat/std_proc.c:335 | tests/compat/std_new.lua:19; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `FILE*:write` | có | có | có | Lua/liolib.c:725 | tests/compat/observed_cv_h264.lua:55; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_obj.lua:100; tests/compat/observed_cv_video.lua:191 | PC đạt (62 bài) | không | TEST-PASS |  |

## SSL:Certificate

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `SSL:Certificate:checkhost` | — | có NEW | có | third_party/luasec/luasec_mbedtls.c:700 | tests/compat_net/observed_certhost.lua:82; tests/compat_net/observed_sockext.lua:92 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:digest` | có | có | có | third_party/luasec/luasec_mbedtls.c:710 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:extensions` | có | có | có | third_party/luasec/luasec_mbedtls.c:722 | tests/compat_net/tls.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:getsignaturename` | có | có | có | third_party/luasec/luasec_mbedtls.c:718 | tests/compat_net/calls_net.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:issued` | có | có | có | third_party/luasec/luasec_mbedtls.c:727 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:issuer` | có | có | có | third_party/luasec/luasec_mbedtls.c:676 | tests/compat_net/oldtls.lua:32; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notafter` | có | có | có | third_party/luasec/luasec_mbedtls.c:679 | tests/compat_net/observed_sockext.lua:89 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notafter_t` | có | có | có | third_party/luasec/luasec_mbedtls.c:687 | tests/compat_net/observed_sockext.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notbefore` | có | có | có | third_party/luasec/luasec_mbedtls.c:678 | tests/compat_net/observed_sockext.lua:89 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:notbefore_t` | có | có | có | third_party/luasec/luasec_mbedtls.c:686 | tests/compat_net/observed_sockext.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:pem` | có | có | có | third_party/luasec/luasec_mbedtls.c:716 | tests/compat_net/tls.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:pubkey` | có | có | có | third_party/luasec/luasec_mbedtls.c:717 | tests/compat_net/oldtls.lua:15; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:serial` | có | có | có | third_party/luasec/luasec_mbedtls.c:709 | tests/compat_net/calls_net.lua:67 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:setencode` | có | có | có | third_party/luasec/luasec_mbedtls.c:720 | tests/compat_net/calls_net.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `SSL:Certificate:subject` | có | có | có | third_party/luasec/luasec_mbedtls.c:675 | tests/compat_net/oldtls.lua:52; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `SSL:Certificate:validat` | có | có | có | third_party/luasec/luasec_mbedtls.c:708 | tests/compat_net/tls.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |

## SSL:Connection

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `SSL:Connection:close` | — | — | có | third_party/luasec/luasec_mbedtls.c:442 | tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_sockext.lua:101; tests/compat_net/observed_tlswords.lua:16; tests/compat_net/calls_net.lua:45 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:dohandshake` | — | — | có | third_party/luasec/luasec_mbedtls.c:534 | tests/compat_net/calls_net.lua:66; tests/compat_net/oldtls.lua:29; tests/compat_net/tls.lua:22 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:exportkeyingmaterial` | — | — | có | third_party/luasec/luasec_mbedtls.c:652 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getalpn` | — | — | có | third_party/luasec/luasec_mbedtls.c:573 | tests/compat_net/tls.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getfd` | — | — | có | third_party/luasec/luasec_mbedtls.c:557 | tests/compat_net/oldtls.lua:43 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getfinished` | — | — | có | third_party/luasec/luasec_mbedtls.c:650 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeercertificate` | — | — | có | third_party/luasec/luasec_mbedtls.c:615 | tests/compat_net/oldtls.lua:32; tests/compat_net/tls.lua:33 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerchain` | — | — | có | third_party/luasec/luasec_mbedtls.c:617 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerfinished` | — | — | có | third_party/luasec/luasec_mbedtls.c:651 | tests/compat_net/oldtls.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getpeerverification` | — | — | có | third_party/luasec/luasec_mbedtls.c:629 | tests/compat_net/oldtls.lua:31; tests/compat_net/tls.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:getsniname` | — | — | có | third_party/luasec/luasec_mbedtls.c:604 | tests/compat_net/oldtls.lua:51; tests/compat_net/tls.lua:22 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:info` | — | — | có | third_party/luasec/ssl.lua:266 → third_party/luasec/luasec_mbedtls.c:562 | tests/compat_net/calls_net.lua:45; tests/compat_net/oldtls.lua:31; tests/compat_net/tls.lua:16 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `SSL:Connection:own_word` | — | — | có | iOS/AutoBridge.c:5578 | tests/compat_net/calls_net.lua:66 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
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
| `XXTJSCContextPtrMeta:eval` | — | — | có | Lua/compat/ffi_jscore.c:386 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:50; tests/compat/observed_jsnode.lua:121; tests/compat/observed_jsurl.lua:145; tests/device/ffi_check.lua:78 | PC đạt (28 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:eval_async` | — | — | có | Lua/compat/ffi_jscore.c:388 | tests/compat/observed_jscore.lua:136 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:get` | — | — | có | Lua/compat/ffi_jscore.c:529 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:190; tests/compat/csafe.lua:46; tests/ffi/jscore.lua:12 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:global` | — | — | có | Lua/compat/ffi_jscore.c:533 | tests/compat/observed_jscore.lua:115; tests/ffi/jscore.lua:14 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:534 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:preload` | — | — | có | Lua/compat/ffi_jscore.c:448 | tests/compat/observed_jscore.lua:129 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pump` | — | — | có | Lua/compat/ffi_jscore.c:488 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:109 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:pump_async` = `XXTJSCContextPtrMeta:pump` | — | — | có | Lua/compat/ffi_jscore.c:488 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:109 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:536 | tests/compat/observed_jscore.lua:142; tests/compat/observed_jsnode.lua:167; tests/ffi/jscore.lua:14 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:remote_inspection_enabled` | — | — | có | Lua/compat/ffi_jscore.c:489 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSCContextPtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:530 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:166; tests/compat/observed_refjs.lua:28; tests/compat/observed_refjs_sys.lua:28 | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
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
| `XXTJSValuePtrMeta:is_undefined` | — | — | có | Lua/compat/ffi_jscore.c:578 | tests/compat/observed_jscore.lua:33; tests/compat/observed_refjs.lua:45; tests/compat/observed_refjs_sys.lua:45; tests/compat/observed_refjs_web.lua:45 | PC đạt (16 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:new` | — | — | có | Lua/compat/ffi_jscore.c:685 | tests/compat/observed_jscore.lua:90 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:560 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:559 | tests/compat/observed_jscore.lua:140 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:551 | tests/compat/observed_jscore.lua:69 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:set_json` | — | — | có | Lua/compat/ffi_jscore.c:552 | tests/compat/observed_jscore.lua:75 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_bool` | — | — | có | Lua/compat/ffi_jscore.c:586 | tests/compat/observed_jscore.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_json` | — | — | có | Lua/compat/ffi_jscore.c:603 | tests/compat/observed_jscore.lua:113; tests/compat/observed_jsnode.lua:126; tests/compat/csafe.lua:43 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_number` | — | — | có | Lua/compat/ffi_jscore.c:587 | tests/compat/observed_jscore.lua:34; tests/compat/csafe.lua:43 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_object` | — | — | có | Lua/compat/ffi_jscore.c:656 | tests/compat/observed_jscore.lua:113; tests/compat/csafe.lua:43; tests/ffi/jscore.lua:10; tests/device/ffi_check.lua:78 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:to_string` | — | — | có | Lua/compat/ffi_jscore.c:595 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:6; tests/compat/observed_jsurl.lua:7 | PC đạt (27 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `XXTJSValuePtrMeta:type` | — | — | có | Lua/compat/ffi_jscore.c:570 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:126 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## XXTNSPipePtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSPipePtrMeta:close` | có | có | có | Lua/compat/std_extra.lua:323 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:get_rfd` | có | có | có | Lua/compat/std_extra.lua:324 → Lua/compat/std_extra.lua:318 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:get_wfd` | có | có | có | Lua/compat/std_extra.lua:324 → Lua/compat/std_extra.lua:318 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:rclose` | có | có | có | Lua/compat/std_extra.lua:323 → Lua/compat/std_extra.lua:322 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:read` | có | có | có | Lua/compat/std_extra.lua:326 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:95; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:wclose` | có | có | có | Lua/compat/std_extra.lua:323 → Lua/compat/std_extra.lua:322 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:write` | có | có | có | Lua/compat/std_extra.lua:340 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## XXTNSTaskPtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSTaskPtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:80; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:367 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:getpid` = `XXTNSTaskPtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:291 → Lua/compat/std_extra.lua:408 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:413 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:410 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:379 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:80 | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:203 → Lua/compat/std_extra.lua:408 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:362 → Lua/compat/std_extra.lua:363 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:415 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:80 | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:372 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua; tests/compat/std_new.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:360 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua; tests/compat/std_new.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:368 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:364 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:358 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:413 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:425 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:424 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTNSTaskPtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:80 | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:359 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## XXTTask2PtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTTask2PtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:77; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:367 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:77; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:getpid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:291 → Lua/compat/std_extra.lua:408 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:29; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:gid` | có | có | có | Lua/compat/std_extra.lua:362 → Lua/compat/std_extra.lua:363 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:413 → Lua/compat/std_extra.lua:318 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:410 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:26; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper/sqlite.lua:28 | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:379 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:93; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:pgid` | có | có | có | Lua/compat/std_extra.lua:362 → Lua/compat/std_extra.lua:363 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:203 → Lua/compat/std_extra.lua:408 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:29; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:362 → Lua/compat/std_extra.lua:363 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:415 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:372 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:360 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:31; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:368 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:77 | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_gid` | có | có | có | Lua/compat/std_extra.lua:364 → Lua/compat/std_extra.lua:350 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_pgid` | có | có | có | Lua/compat/std_extra.lua:364 → Lua/compat/std_extra.lua:350 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:364 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:350 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_uid` | có | có | có | Lua/compat/std_extra.lua:364 → Lua/compat/std_extra.lua:350 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:358 → Lua/compat/std_extra.lua:350 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:31; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:352 → Lua/compat/std_extra.lua:356 | tests/compat/observed_ask28.lua; tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:95; tests/compat/objs_census.lua:212 | PC đạt (10 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:414 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:413 → Lua/compat/std_extra.lua:318 | tests/compat/std_new.lua:32; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:425 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:30; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:424 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/std_new.lua:26; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:uid` | có | có | có | Lua/compat/std_extra.lua:284 → Lua/compat/std_extra.lua:363 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `XXTTask2PtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:94; tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:359 → Lua/compat/std_extra.lua:318 | tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## _LuaCFNotificationCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCFNotificationCenterCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c: l_note_release |  |  | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## _LuaCPDistributedMessagingCenterCallback

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCPDistributedMessagingCenterCallback:release` | — | — | có | tests/ffi/messages.c | tests/ffi/calls_ffi.lua:13; tests/ffi/messages.lua:13 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## _LuaCPDistributedMessagingCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCPDistributedMessagingCenterCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c: l_msg_release |  |  | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## _LuaDispatchSourceCallback

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaDispatchSourceCallback:get_data` | có | có | có | Lua/compat/ffi_apple.c:427 | tests/ffi/dispatch.lua:72; tests/device/sysmisc_check.lua:29 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:get_handle` | có | có | có | Lua/compat/ffi_apple.c:428 | tests/ffi/dispatch.lua:74; tests/device/sysmisc_check.lua:32 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:get_mask` | có | có | có | Lua/compat/ffi_apple.c:429 | tests/ffi/dispatch.lua:74; tests/device/sysmisc_check.lua:32 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:merge_data` | có | có | có | Lua/compat/ffi_apple.c:430 | tests/ffi/dispatch.lua:72; tests/device/sysmisc_check.lua:30 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:release` | có | có | có | Lua/compat/ffi_apple.c:433 | tests/ffi/dispatch.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:resume` | có | có | có | Lua/compat/ffi_apple.c:432 | tests/ffi/dispatch.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `_LuaDispatchSourceCallback:suspend` | có | có | có | Lua/compat/ffi_apple.c:431 | tests/ffi/dispatch.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |

## _LuaHIDEventCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaHIDEventCallbackHandle:release` | có | có | có | Lua/compat/ffi_system.c:459 | tests/ffi/hid.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |

## alien buffer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `alien buffer:get` | — | — | có | third_party/alien/alien.c:1098 | tests/ffi/calls_ffi.lua:10; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:set` | — | — | có | third_party/alien/alien.c:1045 | tests/ffi/calls_ffi.lua:10; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:topointer` | — | — | có | third_party/alien/alien.c:1027 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `alien buffer:tostring` | — | — | có | third_party/alien/alien.c:1006 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## alien function

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `alien function:types` | — | — | có | third_party/alien/alien.c:641 | tests/ffi/blocks.lua:27; tests/ffi/matrix_alien.lua; tests/ffi/matrix_ready.lua:13 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## app.xxtouch.ui_element.observer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.observer:add` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:close` | — | có NEW | có | Lua/compat/input_elements.lua:341 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:213; tests/compat/uielem_observe.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:is_running` | — | có NEW | có | Lua/compat/input_elements.lua:329 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:last_error` | — | có NEW | có | Lua/compat/input_elements.lua:330 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14; tests/device/sysmisc_check.lua:11 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:remove` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |

## app.xxtouch.ui_element.snapshot

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.snapshot:clear_text` | — | có NEW | có | Lua/compat/input_elements.lua:238 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:click` | — | có NEW | có | Lua/compat/input_elements.lua:212 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:149 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:decrease` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:find` | — | có NEW | có | Lua/compat/input_elements.lua:407 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147; tests/device/api_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:find_all` | — | có NEW | có | Lua/compat/input_elements.lua:408 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:increase` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12; tests/compat/input.lua:153 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:input_text` | — | có NEW | có | Lua/compat/input_elements.lua:233 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:scroll` | — | có NEW | có | Lua/compat/input_elements.lua:215 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12; tests/compat/input.lua:151 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:set_checked` | — | có NEW | có | Lua/compat/input_elements.lua:241 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:set_text` | — | có NEW | có | Lua/compat/input_elements.lua:237 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12; tests/compat/input.lua:152 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:set_value` | — | có NEW | có | Lua/compat/input_elements.lua:250 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12; tests/compat/input.lua:153 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `app.xxtouch.ui_element.snapshot:toggle` | — | có NEW | có | Lua/compat/input_elements.lua:239 → Lua/compat/input_elements.lua:409 | tests/compat/calls_elements.lua:12; tests/compat/input.lua:150 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## apple_ocr_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `apple_ocr_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `apple_ocr_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `apple_ocr_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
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
| `async_http_request_object:cancel` | có | có | có | Lua/compat/net_asyncreq.lua:44 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:close` | — | — | có | Lua/compat/net.c:103 | tests/compat_net/matrix_streams.lua:8 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `async_http_request_object:is_completion` | có | có | có | Lua/compat/net_asyncreq.lua:29 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:is_response_ready` | có | có | có | Lua/compat/net_asyncreq.lua:28 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:poll` | — | — | có | Lua/compat/net.c:94 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:progress` | có | có | có | Lua/compat/net_asyncreq.lua:30 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:read_chunk` | có | có | có | Lua/compat/net_asyncreq.lua:36 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:response_head` | có | có | có | Lua/compat/net_asyncreq.lua:34 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `async_http_request_object:results` | có | có | có | Lua/compat/net_asyncreq.lua:43 → Lua/compat/net.c:94 | tests/compat_net/observed_asyncreq.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |

## cffi_cdata_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_cdata_handle:__add` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/cdata_order.lua:6; tests/ffi/matrix_alien.lua; tests/ffi/matrix_cffi.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__band` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bnot` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bor` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__bxor` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__call` | có | có | có |  | tests/ffi/blocks.lua:12; tests/ffi/calls_ffi.lua:8; tests/ffi/dispatch.lua:4; tests/ffi/matrix_alien.lua | PC đạt (7 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__concat` | có | có | có |  | tests/ffi/calls_ffi.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__div` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__eq` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/observed_objc.lua:3; tests/ffi/cdata_order.lua:8; tests/ffi/matrix_cffi.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__idiv` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/cdata_order.lua:8; tests/ffi/matrix_cffi.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__le` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/cdata_order.lua:6; tests/ffi/matrix_cffi.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__len` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__lt` | có | có | có |  | tests/ffi/cdata_order.lua:6; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__mod` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/cdata_order.lua:8; tests/ffi/matrix_cffi.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__mul` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__newindex` | có | có | có |  | tests/ffi/observed_objc.lua:7; tests/ffi/enums.lua:6; tests/ffi/matrix_cffi.lua | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_cdata_handle:__pairs` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cffi_cdata_handle:__pow` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__shl` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__shr` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__sub` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cffi_cdata_handle:__unm` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cffi_cdata_handle:attributes` | — | — | có | Lua/compat/ffi_objc.lua:184 → Lua/compat/ffi_objc.lua:33 | tests/ffi/objc.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:free` | — | — | có |  | tests/ffi/threads.lua:46 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:name` | — | — | có | Lua/compat/ffi_objc.lua:182 → Lua/compat/ffi_objc.lua:33 | tests/ffi/objc.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:offset` | — | — | có | Lua/compat/ffi_objc.lua:183 | tests/ffi/objc.lua:20 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:twice` | — | — | có | iOS/AutoBridge.c:5501 | tests/ffi/matrix_alien.lua; tests/device/ffi_check.lua:40 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cffi_cdata_handle:types` | — | — | có | Lua/compat/ffi_objc.lua:182 → Lua/compat/ffi_objc.lua:33 | tests/ffi/objc.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## cffi_lib_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_lib_handle:__newindex` | có | có | có |  | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cffi_lib_handle:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## colorcall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `colorcall{class}:__call` | có | có | có | Lua/compat/ts.c:137 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/matrix_ready.lua:63; tests/compat/matrix_rest.lua | PC đạt (10 bài) | không | TEST-PASS |  |

## color{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `color{method}:__add` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__band` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__bnot` | có | có | có | Lua/compat/ts.c:172 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__bor` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__bxor` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__call` = `color{method}:__len` | có | có | có | Lua/compat/ts.c:170 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__div` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__eq` | có | có | có | Lua/compat/ts.c:173 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__idiv` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__len` | có | có | có | Lua/compat/ts.c:170 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__mul` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__newindex` | có | có | có | Lua/compat/ts.c:157 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua:57; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__pow` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__shl` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__shr` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__sub` | có | có | có | Lua/compat/ts.c:175 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color{method}:__tostring` | có | có | có | Lua/compat/ts.c:167 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `color{method}:__unm` | có | có | có | Lua/compat/ts.c:171 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## coreml.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.decoder:decode` | có | có | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decoder:schema` | có | có | có | Lua/handbook/coreml.lua:320 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decoder:task` | có | có | có | Lua/handbook/coreml.lua:320 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |

## coreml.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.tracker:close` | có | có | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:97 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tracker:reset` | có | có | có | Lua/handbook/coreml.lua:383 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:97 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tracker:state` | có | có | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:97 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tracker:update` | có | có | có | Lua/handbook/coreml.lua:373 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/handbook/coreml.lua:96 | PC đạt (2 bài) | không | TEST-PASS |  |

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
| `coreml_multi_array_object:data_type` | có | có | có | Lua/handbook/coreml.lua:57 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_pix2.lua:23; tests/compat/matrix_tensors.lua:16 | PC đạt (8 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:div` | có | có | có | Lua/handbook/coreml.lua:423 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:dot` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:443 | tests/handbook/coreml.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:exp` = `coreml.exp` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:flatten` | có | có | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:gather` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:303 | tests/handbook/coreml.lua:36; tests/handbook/regress56.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:is_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:483 | tests/compat/observed_refcv_more.lua; tests/compat/image.lua:39 | PC đạt (2 bài) | không | TEST-PASS |  |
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
| `coreml_multi_array_object:shape` | có | có | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/matrix_masks.lua:11 | PC đạt (8 bài) | không | TEST-PASS |  |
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
| `coreml_multi_array_object:to_table` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_n4ml_sample.lua:46 | PC đạt (14 bài) | không | TEST-PASS |  |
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
| `coreml_vision_request_object:class_labels` = `coreml_model_request_object:class_labels` | có | có | có | Lua/handbook/coreml.lua:836 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:close` = `coreml_model_request_object:close` | có | có | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:26; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:compute_units` = `coreml_model_request_object:compute_units` | có | có | có | Lua/handbook/coreml.lua:835 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:image_crop_and_scale_option` | có | có | có | Lua/handbook/coreml.lua:852 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28; tests/handbook/regress58.lua:32 | PC đạt (2 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:input_count` = `coreml_model_request_object:input_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:input_features` = `coreml_model_request_object:input_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:input_info` = `coreml_model_request_object:input_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:input_names` = `coreml_model_request_object:input_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:is_done` = `coreml_model_request_object:is_done` | có | có | có | Lua/handbook/coreml.lua:832 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:is_vision_request` = `coreml.is_vision_request` | có | có | có | Lua/handbook/coreml.lua:849 | tests/compat/observed_refcv_more.lua; tests/handbook/coremlmodel.lua:28 | PC đạt (2 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:metadata` = `coreml_model_request_object:metadata` | có | có | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:output_count` = `coreml_model_request_object:output_count` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:output_features` = `coreml_model_request_object:output_features` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:output_info` = `coreml_model_request_object:output_info` | có | có | có | Lua/handbook/coreml.lua:843 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:output_names` = `coreml_model_request_object:output_names` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:predict` = `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:results` = `coreml_model_request_object:results` | có | có | có | Lua/handbook/coreml.lua:828 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:13 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |
| `coreml_vision_request_object:uses_cpu_only` = `coreml_model_request_object:uses_cpu_only` | có | có | có | Lua/handbook/coreml.lua:834 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | UNVERIFIED | cần mô hình CoreML đã biên dịch trên máy thử; mới đối chiếu tên (tests/compat/observed_names1226.lua) |

## cv.mat

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.mat:__tostring` | có | có | có | Lua/compat/image_cv.c:678 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cv.mat:absdiff` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:adaptive_threshold` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:add` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:add_weighted` | có | có | có | Lua/compat/image_cv.lua:94 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:astype` | có | có | có | Lua/compat/image_cv.lua:530 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:104; tests/compat/observed_cv_more.lua:500 | PC đạt (8 bài) | không | TEST-PASS |  |
| `cv.mat:at` | — | — | có | Lua/compat/image_cv.lua:82 → Lua/compat/image_cv.c:97 | tests/compat/observed_cv_hog.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:bilateral_filter` | có | có | có | Lua/compat/image_cv.lua:139 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_and` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_not` | có | có | có | Lua/compat/image_cv.lua:92 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_or` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_xor` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:blur` | có | có | có | Lua/compat/image_cv.lua:131 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:bytes` | — | có NEW | có | Lua/compat/image_cv_more.lua:79 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:12; tests/compat/observed_cv_more.lua:47; tests/compat/observed_cv_obj.lua:76; tests/compat/observed_cv_video.lua:148 | PC đạt (11 bài) | không | TEST-PASS |  |
| `cv.mat:calc_hist` | có | có | có | Lua/compat/image_cv.lua:233 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_more.lua:381; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:canny` | có | có | có | Lua/compat/image_cv.lua:175 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:cart_to_polar` | có | có | có | Lua/compat/image_cv.lua:101 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:channels` | có | có | có | Lua/compat/image_cv.lua:413 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cv_more.lua:11; tests/compat/observed_cv_video.lua:109; tests/compat/observed_cvn.lua:10 | PC đạt (8 bài) | không | TEST-PASS |  |
| `cv.mat:circle` | có | có | có | Lua/compat/image_cv.lua:308 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:843; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:clahe` | có | có | có | Lua/compat/image_cv.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:clone` | có | có | có | Lua/compat/image_cv.lua:81 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_known28.lua:15; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:cols` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:96 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:compare` | có | có | có | Lua/compat/image_cv.lua:96 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:74; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:compare_hist` | có | có | có | Lua/compat/image_cv.lua:235 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:490; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:connected_components_with_stats` | có | có | có | Lua/compat/image_cv.lua:239 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:convert_scale_abs` | có | có | có | Lua/compat/image_cv.lua:97 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:convert_to` | — | — | có | Lua/compat/image_cv.lua:83 → Lua/compat/image_cv.lua:36 | tests/cvmat/ours.lua:35 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:copy_make_border` | có | có | có | Lua/compat/image_cv.lua:199 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:348; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:copy_to` | có | có | có | Lua/compat/image_cv.lua:105 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:count_non_zero` | có | có | có | Lua/compat/image_cv.lua:229 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_video.lua:163; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4 | PC đạt (8 bài) | không | TEST-PASS |  |
| `cv.mat:crop` | — | — | có | Lua/compat/image_cv.lua:83 → Lua/compat/image_cv.c:396 | tests/cvmat/ours.lua:27; tests/stopheavy (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:cvn_x` | — | — | có | iOS/AutoBridge.c:5536 | tests/compat/observed_cvn.lua:24 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:cvt_color` | có | có | có | Lua/compat/image_cv.lua:214 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:429; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:143 | PC đạt (17 bài) | không | TEST-PASS |  |
| `cv.mat:depth` | có | có | có | Lua/compat/image_cv.lua:529 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_refcv.lua; tests/compat/observed_refcv_more.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:destroy` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:29 | tests/compat/observed_tmpl2.lua:47; tests/compat/csafe.lua:62; tests/compat/image.lua:26; tests/cvmat/ours.lua:4 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:dilate` | có | có | có | Lua/compat/image_cv.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:12; tests/compat/observed_cvn.lua:487; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:distance_transform` | có | có | có | Lua/compat/image_cv.lua:178 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:divide` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:draw_contours` | có | có | có | Lua/compat/image_cv.lua:314 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:equalize_hist` | có | có | có | Lua/compat/image_cv.lua:176 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:erode` | có | có | có | Lua/compat/image_cv.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:extract_channel` | có | có | có | Lua/compat/image_cv.lua:210 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/stopheavy (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:fill_poly` | có | có | có | Lua/compat/image_cv.lua:311 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:845; tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:find_contours` | có | có | có | Lua/compat/image_cv.lua:262 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:find_non_zero` | có | có | có | Lua/compat/image_cv.lua:230 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:flip` | có | có | có | Lua/compat/image_cv.lua:194 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:189; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:flood_fill` | có | có | có | Lua/compat/image_cv.lua:322 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/image.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:gaussian_blur` | có | có | có | Lua/compat/image_cv.lua:133 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:get` | — | có NEW | có | Lua/compat/image_cv_more.lua:69 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:106; tests/compat/observed_cv_feat2.lua:10 | PC đạt (18 bài) | không | TEST-PASS |  |
| `cv.mat:get_rect_sub_pix` | có | có | có | Lua/compat/image_cv.lua:200 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:good_features_to_track` | có | có | có | Lua/compat/image_cv.lua:333 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:hough_circles` | có | có | có | Lua/compat/image_cv.lua:329 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/review_core.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:hough_lines_p` | có | có | có | Lua/compat/image_cv.lua:327 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:hu_moments` | có | có | có | Lua/compat/image_cv.lua:284 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:in_range` | có | có | có | Lua/compat/image_cv.lua:98 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:insert_channel` | có | có | có | Lua/compat/image_cv.lua:211 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:719; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:laplacian` | có | có | có | Lua/compat/image_cv.lua:155 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:line` | có | có | có | Lua/compat/image_cv.lua:305 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1195; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:magnitude` | có | có | có | Lua/compat/image_cv.lua:99 → Lua/compat/image_cv.c:106 | tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:match_template` | có | có | có | Lua/compat/image_cv.lua:326 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:206; tests/compat/observed_refcv.lua; tests/compat/image.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:mean` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:mean_std_dev` | có | có | có | Lua/compat/image_cv.lua:227 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:median_blur` | có | có | có | Lua/compat/image_cv.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:min_max_loc` | có | có | có | Lua/compat/image_cv.lua:231 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:moments` | có | có | có | Lua/compat/image_cv.lua:283 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:morphology_ex` | có | có | có | Lua/compat/image_cv.lua:166 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:multiply` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:norm` | có | có | có | Lua/compat/image_cv.lua:112 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:8; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:normalize` | có | có | có | Lua/compat/image_cv.lua:115 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:349; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:phase` | có | có | có | Lua/compat/image_cv.lua:100 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:phase_correlate` | có | có | có | Lua/compat/image_cv.lua:336 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:21 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:polar_to_cart` | có | có | có | Lua/compat/image_cv.lua:102 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:polylines` | có | có | có | Lua/compat/image_cv.lua:310 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:put_text` | có | có | có | Lua/compat/image_cv.lua:319 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1290; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:pyr_down` | có | có | có | Lua/compat/image_cv.lua:203 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:pyr_up` | có | có | có | Lua/compat/image_cv.lua:204 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:rectangle` | có | có | có | Lua/compat/image_cv.lua:306 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cvn.lua:715; tests/compat/observed_new1225.lua:48 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.mat:reduce` | có | có | có | Lua/compat/image_cv.lua:232 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:remap` | có | có | có | Lua/compat/image_cv.lua:192 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:repeat` | có | có | có | Lua/compat/image_cv.lua:198 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:reshape` | — | có NEW | có | Lua/compat/image_cv_more.lua:81 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:49; tests/compat/observed_known28.lua:12; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:61 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:resize` | có | có | có | Lua/compat/image_cv.lua:181 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:164; tests/compat/observed_cv_warp.lua:20; tests/compat/observed_cvn.lua:10 | PC đạt (8 bài) | không | TEST-PASS |  |
| `cv.mat:roi` | — | có NEW | có | Lua/compat/image_cv_more.lua:88 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:51; tests/compat/observed_known28.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:61 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:rotate` | có | có | có | Lua/compat/image_cv.lua:195 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:188; tests/compat/observed_cv_obj.lua:69; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:rows` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:96 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:scharr` | có | có | có | Lua/compat/image_cv.lua:152 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:set` | — | có NEW | có | Lua/compat/image_cv_more.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:28; tests/compat/observed_cv_brisk.lua:30; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:27 | PC đạt (17 bài) | không | TEST-PASS |  |
| `cv.mat:set_to` | có | có | có | Lua/compat/image_cv.lua:103 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1195; tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua; tests/compat/image.lua:24 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:shape` | có | có | có | Lua/compat/image_cv.lua:529 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:23 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:size` | có | có | có | Lua/compat/image_cv.lua:160 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:174; tests/compat/observed_cv_feat2.lua:10 | PC đạt (15 bài) | không | TEST-PASS |  |
| `cv.mat:sobel` | có | có | có | Lua/compat/image_cv.lua:147 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:split` | có | có | có | Lua/compat/image_cv.lua:208 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:subtract` | có | có | có | Lua/compat/image_cv.lua:418 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:sum` | có | có | có | Lua/compat/image_cv.lua:228 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:1195; tests/compat/observed_n4screen.lua:68; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:threshold` | có | có | có | Lua/compat/image_cv.lua:123 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10 | PC đạt (9 bài) | không | TEST-PASS |  |
| `cv.mat:to_image` | có | có | có | Lua/compat/image_cv.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:5; tests/compat/observed_new1225.lua:46 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.mat:to_table` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:29 | tests/compat/observed_tmpl2.lua:47; tests/compat/csafe.lua:62; tests/compat/image.lua:26; tests/cvmat/ours.lua:4 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.mat:transpose` | có | có | có | Lua/compat/image_cv.lua:193 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:type` | có | có | có | Lua/compat/image_cv.lua:8 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:26; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:warp_affine` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cv_warp.lua:24; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:warp_perspective` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |

## cv.vision.background

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.background:apply` | — | có NEW | có | Lua/compat/image_cv_video.lua:121 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:156; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:33 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.background:get_background_image` | — | có NEW | có | Lua/compat/image_cv_video.lua:126 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:151; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:35 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.background:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:166; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.capture

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.capture:get` | — | có NEW | có | Lua/compat/image_cv_video.lua:243 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:43; tests/compat/observed_cv_video.lua:193; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.capture:read` | — | có NEW | có | Lua/compat/image_cv_video.lua:236 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:46; tests/compat/observed_cv_video.lua:199; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.capture:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:52; tests/compat/observed_cv_video.lua:202; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.capture:set` | — | có NEW | có | Lua/compat/image_cv_video.lua:165 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:50; tests/compat/observed_cv_video.lua:196; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## cv.vision.cascade

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.cascade:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:80; tests/compat/observed_cv_obj.lua:103; tests/cvobj/cc.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.cascade:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:81; tests/compat/observed_cv_obj.lua:116; tests/cvobj/cc.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |

## cv.vision.detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.detector:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:146; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.detector:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:165; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.feature

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.feature:compute` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:55 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:47; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.vision.feature:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:100; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.vision.feature:detect_and_compute` | — | có NEW | có | Lua/compat/image.lua:278 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:106; tests/compat/observed_cv_feat2.lua:113; tests/compat/observed_cv_sift.lua:45 | PC đạt (10 bài) | không | TEST-PASS |  |
| `cv.vision.feature:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:95; tests/compat/observed_cv_brisk.lua:48; tests/compat/observed_cv_feat2.lua:47; tests/compat/observed_cv_sift.lua:46 | PC đạt (6 bài) | không | TEST-PASS |  |

## cv.vision.hog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.hog:compute` | — | có NEW | có | Lua/compat/image_cv_obj.lua:338 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:25; tests/compat/observed_refcv.lua; tests/cvobj/hog.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.hog:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:33; tests/compat/observed_refcv.lua; tests/cvobj/hog.lua:17 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.hog:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:59; tests/compat/observed_refcv.lua; tests/cvobj/hog.lua:24 | PC đạt (3 bài) | không | TEST-PASS |  |

## cv.vision.matcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.matcher:knn_match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:76 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:100; tests/compat/observed_refcv.lua; tests/compat/observed_tmpl2.lua:39 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.vision.matcher:match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:75 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_brisk.lua:111; tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:114; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.vision.matcher:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:128; tests/compat/observed_cv_feat2.lua:115; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## cv.vision.qr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.qr:decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:181; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.qr:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:178; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.qr:detect_and_decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:178; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.qr:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:198; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.writer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.writer:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:181; tests/compat/observed_refcv.lua; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.vision.writer:write` | — | có NEW | có | Lua/compat/image_cv_video.lua:168 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:185; tests/compat/observed_refcv.lua; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |

## detect_rectangles_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `detect_rectangles_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:results` | có | có | có | Lua/compat/image.lua:101 → Lua/compat/image.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## directory metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `directory metatable:close` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (10 bài) | không | TEST-PASS |  |
| `directory metatable:next` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (10 bài) | không | TEST-PASS |  |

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
| `ev{loop}:loop` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:28; tests/compat_net/calls_net.lua:76; tests/compat_net/ev.lua:13; tests/compat_net/matrix_ev.lua; tests/device/net_check.lua:41 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:now` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:25; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{loop}:unloop` | — | — | có | Lua/compat/net_ev.lua:102 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:26; tests/compat_net/calls_net.lua:75; tests/compat_net/ev.lua:15 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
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
| `ev{timer}:start` | — | — | có | Lua/compat/net_ev.lua:50 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:22; tests/compat_net/calls_net.lua:76; tests/compat_net/ev.lua:14; tests/compat_net/matrix_ev.lua | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ev{timer}:stop` | — | — | có | Lua/compat/net_ev.lua:54 → Lua/compat/net_ev.lua:18 | tests/compat/observed_objs.lua:22; tests/compat_net/ev.lua:15; tests/compat_net/matrix_ev.lua | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## iconv_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `iconv_t:iconv` = `require('iconv').iconv` | — | — | có | third_party/lua-iconv/luaiconv.c:118 | tests/extlibs/iconv.lua:11; tests/device/std_check.lua:19 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |

## image_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `image_object:__gc` | — | — | có | iOS/AutoBridge.c:4264 | tests/compat/image.lua:41 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:__tostring` | có | có | có | iOS/AutoBridge.c:4361 | tests/compat/observed_pix2.lua:38; tests/compat/image.lua:41 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image_object:apple_ocr` | có | có | có | Lua/compat/image.lua:110 → Lua/compat/image.lua:108 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_refcv_more.lua:59; tests/compat/objs_census.lua:220; tests/device/image_check.lua:24 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | chỉ so được kiểu kết quả và đối tượng async; chữ và khung do Vision của máy đọc, PC không có Vision (tests/compat/observed_refcv_more.lua) |
| `image_object:apple_register_translation` | có | có | có | Lua/compat/image.lua:164 → iOS/AutoBridge.c:4078 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:42 | PC: từ chối: translation: ảnh rỗng; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:binarization` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:104; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:binarize` | có | có | có | Lua/compat/image.lua:35 → iOS/AutoBridge.c:4305 | tests/compat/image_observed.lua:104; tests/compat/observed_n4screen.lua:74; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:binaryzation` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:103; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/image.lua:15; tests/device/image_check.lua:55 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:color_of_point` = `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4194 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5 | PC đạt (32 bài) | không | TEST-PASS |  |
| `image_object:compare` | — | — | có | iOS/AutoBridge.c:4123 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: image: kích thước khác nhau | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `image_object:copy` | có | có | có | iOS/AutoBridge.c:4135 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:1000; tests/compat/observed_cvn.lua:1058; tests/compat/observed_n4screen.lua:17 | PC đạt (24 bài) | không | TEST-PASS |  |
| `image_object:crop` | có | có | có | iOS/AutoBridge.c:4091 | tests/compat/image_observed.lua:22; tests/compat/observed_cs.lua:164; tests/compat/observed_cvn.lua:1058; tests/compat/observed_refcv.lua | PC đạt (20 bài) | không | TEST-PASS |  |
| `image_object:cv_binarization` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/compat/observed_refcv_more.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `image_object:cv_binarization_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/compat/observed_refcv_more.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:cv_binaryzation` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/compat/observed_refcv_more.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `image_object:cv_binaryzation_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7589 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:cv_compare_image` | có | có | có | Lua/compat/image.lua:312 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1046; tests/compat/observed_cvn.lua:10; tests/handbook/regress58.lua:24; tests/handbook/regress61.lua:55 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_detect_templates` | có | có | có | Lua/compat/image.lua:270 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:757; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_tmpl2.lua:23 | PC đạt (8 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image` | có | có | có | Lua/compat/image.lua:210 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/compat/observed_speed2.lua:28 | PC đạt (9 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image_old` | có | có | có | Lua/compat/image.lua:255 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:cv_find_polygon` | có | có | có | Lua/compat/image.lua:330 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:712; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:29 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:cv_find_shapes` | có | có | có | Lua/compat/image.lua:317 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1044; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `image_object:cv_resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_tmpl2.lua:67; tests/compat/csafe.lua:27; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:cv_resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `image_object:cv_to_mat` | có | có | có | Lua/compat/image.lua:251 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:1064; tests/compat/observed_mask.lua:3; tests/compat/observed_n4ml_options.lua:125; tests/compat/observed_n4screen.lua:68 | PC đạt (7 bài) | không | TEST-PASS |  |
| `image_object:cv_to_shapes` | có | có | có | Lua/compat/image.lua:311 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:1043; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/handbook/shapes.lua:8; tests/device/image_check.lua:66 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:destroy` | có | có | có | iOS/AutoBridge.c:4264 | tests/compat/image_observed.lua:120; tests/compat/observed_cv_h264.lua:34; tests/compat/observed_cv_video.lua:140; tests/compat/observed_n4screen.lua:90 | PC đạt (15 bài) | không | TEST-PASS |  |
| `image_object:detect_rectangles` | có | có | có | Lua/compat/image.lua:162 → Lua/compat/image.lua:104 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/compat/observed_refcv_more.lua:59; tests/compat/objs_census.lua:220; tests/device/calls_check.lua:29 | PC đạt (4 bài); iPhone: chưa chạy | không | UNVERIFIED | chỉ so được kiểu kết quả và đối tượng async; chữ và khung do Vision của máy đọc, PC không có Vision (tests/compat/observed_refcv_more.lua) |
| `image_object:dm_find_str` | có | có | có | Lua/compat/image.lua:187 → iOS/AutoBridge.c:4496 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063; tests/compat/observed_refcv_more.lua; tests/mdlua (C) | PC đạt (4 bài) | không | MISMATCH | cùng chỗ, cùng chữ; mỗi mục ở đây có thêm line và sim (mở rộng) (tests/compat/observed_refcv_more.lua) |
| `image_object:dm_ocr` | có | có | có | Lua/compat/image.lua:186 → iOS/AutoBridge.c:4544 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:58; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | MISMATCH | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:draw_image` | có | có | có | iOS/AutoBridge.c:4235 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:165; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:7; tests/device/image_check.lua:23 | PC đạt (14 bài); bộ kiểm iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:find_color` | có | có | có | iOS/AutoBridge.c:4615 | tests/compat/image_observed.lua:135; tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:22; tests/device/image_check.lua:20 | PC đạt (15 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:find_image` | có | có | có | Lua/compat/image.lua:218 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:15; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:30; tests/device/input_check.lua:45 | PC đạt (13 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4194 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5; tests/device/api_check.lua:26 | PC đạt (32 bài); bộ kiểm iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:height` | có | có | có | iOS/AutoBridge.c:4077 | tests/compat/observed_pix2.lua:25; tests/compat/observed_refcv_more.lua; tests/compat/observed_stitchlong.lua:5; tests/apicover (C); tests/device/image_check.lua:20 | PC đạt (15 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4616 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:is_colors` = `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4616 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:is_destroyed` | có | có | có | Lua/compat/image.c:45 | tests/compat/image_observed.lua:120; tests/compat/observed_pix2.lua:25; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:10 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:jpeg_data` | có | có | có | Lua/compat/image.lua:49 → Lua/compat/image_cv.c:106 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook-clang (C); tests/hb (C); tests/device/image_check.lua:15 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:merge` | — | — | có | iOS/AutoBridge.c:4182 | tests/compat/observed_pix2.lua:38; tests/apicover (C); tests/dataapi (C); tests/stopheavy (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:315 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:44 | PC: từ chối: chỉ có trên iOS (Core Graphics); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:new_uiimage` = `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:315 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:45 | PC: từ chối: chỉ có trên iOS (Core Graphics); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:ocr_text` | có | có | có | Lua/compat/image.lua:109 → iOS/AutoBridge.c:4078 | tests/compat/observed_n4ml_async.lua:4; tests/paddle/real.lua:18; tests/run (C); tests/tess/run.lua:29; tests/device/image_check.lua:27 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:paddle_ocr` | có | có | có | Lua/compat/image.lua:235 → iOS/AutoBridge.c:4078 | tests/paddle/real.lua:16; tests/device/image_check.lua:27 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:pixel` | — | — | có | iOS/AutoBridge.c:4083 | tests/compat/observed_pix2.lua:38; tests/apicover (C); tests/auto (C); tests/cvapi (C) | PC đạt (14 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:png` | — | — | có | iOS/AutoBridge.c:4043 | tests/dataapi (C); tests/engine (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:png_data` = `image_object:png` | có | có | có | iOS/AutoBridge.c:4043 | tests/dataapi (C); tests/engine (C); tests/device/image_check.lua:13 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:qr_decode` | có | có | có | Lua/compat/image.lua:145 → iOS/AutoBridge.c:4078 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/device/image_check.lua:40 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:qr_scan` | có | có | có | Lua/compat/image.lua:142 → Lua/compat/image_cv.c:106 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua; tests/device/image_check.lua:40 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:replace_color` | có | có | có | iOS/AutoBridge.c:4218 | tests/compat/image_observed.lua:87; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:30; tests/compat/observed_pix2.lua:38; tests/device/calls_check.lua:11 | PC đạt (15 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `image_object:resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (10 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (10 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7575 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_album_safe` = `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7575 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_jpeg_file` | có | có | có | Lua/compat/image.lua:50 → Lua/compat/image_cv.c:106 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook-clang (C); tests/hb (C); tests/device/image_check.lua:15 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:save_to_png_file` | có | có | có | iOS/AutoBridge.c:4603 | tests/roothelper (C); tests/device/api_check.lua:26 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | MISMATCH | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:set_color` | có | có | có | iOS/AutoBridge.c:4208 | tests/compat/image_observed.lua:104; tests/compat/observed_cs.lua:10; tests/compat/observed_cv_akaze.lua:20; tests/compat/observed_cv_brisk.lua:22; tests/device/calls_check.lua:29 | PC đạt (50 bài); iPhone: chưa chạy | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:set_pixel` | — | — | có | iOS/AutoBridge.c:4126 | tests/auto (C); tests/dataapi (C); tests/handbook/regress59.lua:26; tests/imgops (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image_object:size` | có | có | có | iOS/AutoBridge.c:4072 | tests/compat/image_observed.lua:16; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:9; tests/compat/observed_mask.lua:5 | PC đạt (25 bài) | không | TEST-PASS |  |
| `image_object:tess_ocr` | có | có | có | Lua/compat/image.lua:112 → iOS/AutoBridge.c:4078 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:36 | PC: từ chối: vocr.ocr_image: nhận dạng thất bại; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image_object:to_matrix` | có | có | có | Lua/compat/image.c:107 | tests/compat/observed_cs.lua:536; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:turn_left` | có | có | có | iOS/AutoBridge.c:4283 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:12 | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:turn_right` | có | có | có | iOS/AutoBridge.c:4284 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua; tests/device/image_check.lua:55 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4285 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:turn_upsidedown` = `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4285 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_refcv_more.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `image_object:width` | có | có | có | iOS/AutoBridge.c:4076 | tests/compat/observed_pix2.lua:25; tests/compat/observed_refcv_more.lua; tests/compat/observed_stitchlong.lua:5; tests/apicover (C); tests/device/image_check.lua:12 | PC đạt (15 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## lock metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lock metatable:free` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat/std_original.lua:11; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## lpeg-pattern

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lpeg-pattern:match` = `require('lpeg').match` | — | — | có | Lua/lpeg/lptree.c:1249 | tests/borrowed/memory.lua:24; tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## lpeglabel-pattern

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lpeglabel-pattern:match` = `require('lpeglabel').match` | — | — | có | Lua/lpeglabel/lpltree.c:1247 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## matrix_dict_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `matrix_dict_object:add_with_dict` | có | có | có | Lua/compat/image.lua:180 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `matrix_dict_object:add_with_file` | có | có | có | Lua/compat/image.lua:181 → iOS/AutoBridge.c:2878 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `matrix_dict_object:add_with_string` | có | có | có | iOS/AutoBridge.c:4413 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55; tests/compat/observed_refcv_more.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `matrix_dict_object:copy` | có | có | có | Lua/compat/image.lua:44 → iOS/AutoBridge.c:4395 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:89; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `matrix_dict_object:count` = `matrix_dict_object:size` | — | — | có | iOS/AutoBridge.c:4419 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55; tests/compat/observed_refcv_more.lua | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `matrix_dict_object:dump` | có | có | có | Lua/compat/image.lua:178 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:53; tests/compat/observed_refcv_more.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `matrix_dict_object:line` | — | — | có | iOS/AutoBridge.c:4421 | tests/mdlua (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `matrix_dict_object:remove` | có | có | có | Lua/compat/image.lua:172 → iOS/AutoBridge.c:4418 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55; tests/compat/observed_refcv_more.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `matrix_dict_object:size` | có | có | có | iOS/AutoBridge.c:4419 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55; tests/compat/observed_refcv_more.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `matrix_dict_object:word` | — | — | có | iOS/AutoBridge.c:4431 | tests/mdlua (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## moc.zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `moc.zip:add` | — | — | có | iOS/AutoBridge.c:6618 | tests/borrowed/finalizers.lua:12; tests/borrowed/memory.lua:7; tests/compat/codex_zip.lua:27; tests/compat/system_zcalls.lua:40 | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:add_file` | — | — | có | iOS/AutoBridge.c:6627 | tests/integchain (C); tests/zipapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:close` | — | — | có | iOS/AutoBridge.c:6854 | tests/borrowed/finalizers.lua:12; tests/borrowed/memory.lua:15; tests/compat/codex_zip.lua:28; tests/compat/system_zcalls.lua:40 | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:count` | — | — | có | iOS/AutoBridge.c:6585 | tests/integchain (C); tests/zipaes (C); tests/zipapi (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:extract` | — | — | có | iOS/AutoBridge.c:6814 | tests/integchain (C); tests/zipaes (C); tests/zipapi (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:name` | — | — | có | iOS/AutoBridge.c:6596 | tests/borrowed/finalizers.lua:16; tests/compat/codex_zip.lua:30; tests/handbook/regress59.lua:31; tests/integchain (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:num_entries` = `moc.zip:count` | — | — | có | iOS/AutoBridge.c:6585 | tests/integchain (C); tests/zipaes (C); tests/zipapi (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:read` | — | — | có | iOS/AutoBridge.c:6607 | tests/borrowed/finalizers.lua:16; tests/borrowed/memory.lua:15; tests/integchain (C); tests/stability (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `moc.zip:size` | — | — | có | iOS/AutoBridge.c:6602 | tests/zipaes (C); tests/zipapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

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
| `ncnn.mat:shape` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19; tests/compat/observed_refcv_more.lua; tests/compat/matrix_masks.lua:11; tests/compat/matrix_tensors.lua:16 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:size` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:slice` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:softmax` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sort` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:squeeze` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sub` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:sum` | — | — | có | Lua/compat/image_ncnn.lua:50 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:to` | — | — | có | Lua/compat/image_ncnn.lua:31 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:24; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:to_table` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:5; tests/compat/observed_pix2.lua:21; tests/compat/observed_refcv_more.lua; tests/compat/matrix_masks.lua | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:topk` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27; tests/compat/matrix_masks.lua | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:transpose` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:type` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:15; tests/compat/observed_pix2.lua:21; tests/compat/matrix_tensors.lua:16 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ncnn.mat:unsqueeze` | — | — | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.custom_op_library

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.custom_op_library:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:37 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.custom_op_library:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:41 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.decoder:decode` | — | — | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.decoder:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.decoder:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.decoder:task` | — | — | có | Lua/handbook/coreml.lua:247 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## onnxruntime.io_binding

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.io_binding:bind_input` | — | — | có | Lua/handbook/coreml.lua:1107 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:bind_output` | — | — | có | Lua/handbook/coreml.lua:1108 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:clear_inputs` | — | — | có | Lua/handbook/coreml.lua:1115 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:clear_outputs` | — | — | có | Lua/handbook/coreml.lua:1115 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:get_outputs` | — | — | có | Lua/handbook/coreml.lua:1117 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:synchronize_inputs` | — | — | có | Lua/handbook/coreml.lua:1116 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.io_binding:synchronize_outputs` | — | — | có | Lua/handbook/coreml.lua:1116 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.map

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.map:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59; tests/ort/session.lua:25 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:keys` | — | — | có | Lua/handbook/coreml.lua:983 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59; tests/ort/session.lua:25 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:pairs` | — | — | có | Lua/handbook/coreml.lua:255 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.map:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/ort/session.lua:25 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.run_options

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.run_options:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:log_severity_level` | — | — | có | Lua/handbook/coreml.lua:1014 → iOS/TensorCore.h:781 | tests/ort/observed.lua:14; tests/ort/session.lua:34 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:log_verbosity_level` | — | — | có | Lua/handbook/coreml.lua:1014 → iOS/TensorCore.h:781 | tests/ort/observed.lua:14 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:reset_terminate` | — | — | có | Lua/handbook/coreml.lua:1016 → iOS/TensorCore.h:781 | tests/ort/session.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:tag` | — | — | có | Lua/handbook/coreml.lua:1015 → iOS/TensorCore.h:781 | tests/ort/observed.lua:14; tests/ort/session.lua:34 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.run_options:terminate` | — | — | có | Lua/handbook/coreml.lua:1016 → iOS/TensorCore.h:781 | tests/ort/session.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.sequence

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sequence:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58; tests/ort/session.lua:24 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:items` | — | — | có | Lua/handbook/coreml.lua:795 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:length` | — | — | có | Lua/handbook/coreml.lua:674 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:58; tests/ort/session.lua:24 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sequence:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.session

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.session:close` | — | — | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/ort/observed.lua:15; tests/ort/observed_life.lua:19; tests/ort (C); tests/ort/session.lua:28 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:create_io_binding` | — | — | có | Lua/handbook/coreml.lua:1102 → iOS/TensorCore.h:781 | tests/ort/observed.lua:7; tests/ort/observed_life.lua:13; tests/ort/session.lua:17 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:end_profiling` | — | — | có | Lua/handbook/coreml.lua:1059 → iOS/TensorCore.h:781 | tests/ort/session.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:input_count` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.session:input_info` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/observed.lua:8; tests/ort/session.lua:12 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:input_names` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/session.lua:12 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:is_closed` | — | — | có | Lua/handbook/coreml.lua:389 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:memory_info_for_inputs` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/observed.lua:9; tests/ort/session.lua:18 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:memory_info_for_outputs` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/observed.lua:9; tests/ort/session.lua:18 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:metadata` | — | — | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/ort/session.lua:13 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:output_count` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/session.lua:12 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:overridable_initializer_count` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/session.lua:12 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:overridable_initializer_info` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/session.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:overridable_initializer_names` | — | — | có | Lua/handbook/coreml.lua:868 → iOS/TensorCore.h:781 | tests/ort/session.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:profiling_start_time_ns` | — | — | có | Lua/handbook/coreml.lua:1059 → iOS/TensorCore.h:781 | tests/ort/session.lua:32 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:register_custom_op_library` | — | — | có | Lua/handbook/coreml.lua:1061 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: custom op library not found: 5 | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.session:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/ort/observed_life.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:run` | — | — | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/ort/observed.lua:17; tests/ort/observed_life.lua:45; tests/ort (C); tests/ort/session.lua:10 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:run_into` | — | — | có | Lua/handbook/coreml.lua:1098 → iOS/TensorCore.h:781 | tests/ort/session.lua:15 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.session:run_with_iobinding` | — | — | có | Lua/handbook/coreml.lua:1103 → iOS/TensorCore.h:781 | tests/ort/session.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.sparse_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sparse_tensor:dense_shape` | — | — | có | Lua/handbook/coreml.lua:967 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:format` | — | — | có | Lua/handbook/coreml.lua:5 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61; tests/device/api_check.lua:52 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Input is not of type sequence or map. | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.sparse_tensor:indices` | — | — | có | Lua/handbook/coreml.lua:405 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:to_dense` | — | — | có | Lua/handbook/coreml.lua:969 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.sparse_tensor:values` | — | — | có | Lua/handbook/coreml.lua:469 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tensor:bytes` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: string tensor does not support bytes() | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tensor:clone` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:56 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:select` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:shape` | — | — | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:size` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:slice` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:to` | — | — | có | Lua/handbook/coreml.lua:447 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:to_table` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56; tests/ort/session.lua:23 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:transpose` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tensor:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tracker:close` | — | — | có | Lua/handbook/coreml.lua:385 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:is_closed` | — | — | có | Lua/handbook/coreml.lua:389 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.tracker:state` | — | — | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tracker:update` | — | — | có | Lua/handbook/coreml.lua:373 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:30; tests/compat/observed_yolo.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime.value

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.value:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:has_value` | — | — | có | Lua/handbook/coreml.lua:933 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime.value:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## onnxruntime_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime_tensor:add` | — | — | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:argmax` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:bytes` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:216 | tests/handbook/tokenizer.lua:52; tests/ort/session.lua:28 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clamp` | — | — | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clone` | — | — | có | Lua/handbook/coreml.lua:452 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:30; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:copy_from_bytes` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:get` | — | — | có | Lua/handbook/coreml.lua:443 → iOS/TensorCore.h:781 | tests/handbook/regress58.lua:13; tests/handbook/regress59.lua:22; tests/handbook/tokenizer.lua:51; tests/ort (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime_tensor:matmul` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/handbook/coreml.lua:42 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:max` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:min` | — | — | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:mul` | — | — | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/coremlmodel.lua:20; tests/handbook/regress56.lua:23 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:rank` | — | — | có | Lua/handbook/coreml.lua:440 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18; tests/ort/observed_life.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `onnxruntime_tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:900 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:176; tests/handbook/coreml.lua:30; tests/handbook/coremlmodel.lua:15; tests/handbook/tokenizer.lua:51 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:shape` | — | — | có | Lua/handbook/coreml.lua:879 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/matrix_masks.lua:11 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:size` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/compat/observed_names1226.lua:20; tests/handbook/coreml.lua:20; tests/handbook/regress56.lua:17; tests/handbook/regress57.lua:13 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:slice` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:285 | tests/handbook/coreml.lua:34; tests/handbook/tokenizer.lua:50 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sort` | — | — | có | Lua/handbook/coreml.lua:470 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sum` | — | — | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to` | — | — | có | Lua/handbook/coreml.lua:447 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:25; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_cv_mat` | — | — | có | Lua/handbook/coreml.lua:471 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:116 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_table` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_n4ml_sample.lua:46 | PC đạt (14 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:topk` | — | — | có | Lua/handbook/coreml.lua:904 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:type` | — | — | có | Lua/handbook/coreml.lua:438 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_pix2.lua:23; tests/compat/matrix_tensors.lua:16 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_integer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_integer:bn` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:988 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_integer:i2d` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1137 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_object:i2d` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:941 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_object:ln` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:800 | tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_object:name` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:784 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_object:nid` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:770 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_object:sn` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:818 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_object:txt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:838 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_string

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_string:data` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1360 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_string:i2d` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1137 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_string:length` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1337 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_string:tostring` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1416 | tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_string:type` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1309 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_time

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_time:data` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1360 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:get` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1104 | tests/compat_net/keys.lua:37; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:i2d` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1137 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:length` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1337 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:toprint` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1451 | tests/compat_net/keys.lua:35; tests/extlibs/openssl_full.lua:30 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_time:tostring` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:1416 | tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.asn1_type

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.asn1_type:i2d` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:653 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.asn1_type:type` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/asn1.c:567 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.bio

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.bio:accept` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:748 | tests/extlibs-ssl (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:cipher_status` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:731 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:close` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:533 | tests/compat_net/openssl.lua:10; tests/extlibs/openssl_full.lua:33 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:fd` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:854 | tests/compat_net/openssl.lua:9; tests/extlibs-ssl (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:flush` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:516 | tests/compat_net/calls_net.lua:71; tests/extlibs/openssl_full.lua:35; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:get_md` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:689 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:get_mem` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:669 | tests/extlibs/openssl_full.lua:33; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:gets` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:426 | tests/extlibs/openssl_full.lua:33; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:handshake` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:833 | tests/compat_net/openssl.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:pending` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:1035 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:push` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:619 | tests/extlibs/openssl_full.lua:35; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:read` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:389 | tests/compat_net/openssl.lua:6; tests/extlibs-ssl (C); tests/extlibs/matrix_openssl.lua; tests/extlibs/matrix_ready.lua:28 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:ssl` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:797 | tests/compat_net/openssl.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:type` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:546 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bio:write` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/bio.c:458 | tests/compat_net/calls_net.lua:71; tests/compat_net/openssl.lua:7; tests/extlibs-ssl (C); tests/extlibs/matrix_openssl.lua | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.bn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.bn:__tostring` | — | — | có | third_party/lua-openssl/src/lbn.c:96 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:bits` = `require('openssl').bn.bits` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:81 | tests/compat_net/keys.lua:31; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:gcd` = `require('openssl').bn.gcd` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:495 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:isneg` = `require('openssl').bn.isneg` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:214 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:rmod` = `require('openssl').bn.rmod` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:454 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:sub` = `require('openssl').bn.sub` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:374 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:tonumber` = `require('openssl').bn.tonumber` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:154 | tests/compat_net/keys.lua:30; tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.bn:tostring` = `require('openssl').bn.tostring` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lbn.c:96 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua:17 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.cms

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.cms:content` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cms.c:692 | tests/extlibs/openssl_full.lua:50 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.cms:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cms.c:115 | tests/extlibs/openssl_full.lua:48; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.cms:type` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cms.c:645 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.dh

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.dh:generate_key` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/dh.c:351 | tests/extlibs/openssl_full.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.dh:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/dh.c:91 | tests/extlibs/openssl_full.lua:58; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ec_key

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ec_key:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ec.c:772 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_cipher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_cipher:BytesToKey` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:593 | tests/extlibs/openssl.lua:104 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:decrypt_new` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:527 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:47; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:encrypt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:207 | tests/extlibs-ssl (C); tests/extlibs/openssl.lua:123; tests/extlibs/openssl_full.lua:13; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:encrypt_new` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:479 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:53; tests/extlibs/openssl_full.lua:69 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:570 | tests/extlibs/openssl.lua:75; tests/extlibs/openssl_full.lua:13; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_cipher_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_cipher_ctx:close` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:985 | tests/extlibs/openssl.lua:75 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:ctrl` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:900 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:53; tests/extlibs/openssl_full.lua:69 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:final` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:821 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:40; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:855 | tests/extlibs/openssl.lua:75 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:init` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:715 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:46; tests/extlibs/openssl_full.lua:69; tests/device/ax_check.lua:50 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:padding` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:882 | tests/extlibs/openssl.lua:46 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_cipher_ctx:update` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/cipher.c:773 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:40; tests/extlibs/openssl_full.lua:69 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_digest

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_digest:digest` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:343 | tests/extlibs/openssl.lua:92; tests/extlibs/openssl_full.lua:12 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:368 | tests/extlibs/openssl.lua:92; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest:new` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:390 | tests/compat_net/keys.lua:38; tests/extlibs/openssl.lua:93; tests/extlibs/openssl_full.lua:41; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_digest_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_digest_ctx:close` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:521 | tests/extlibs/openssl_full.lua:67 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:final` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:482 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:93; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:436 | tests/extlibs/openssl.lua:95 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:reset` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:536 | tests/extlibs/openssl.lua:93 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:717 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:signFinal` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:653 | tests/extlibs/openssl_full.lua:26; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:signUpdate` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:619 | tests/extlibs/openssl_full.lua:26; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:update` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:462 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:93; tests/extlibs/openssl_full.lua:26 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:749 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verifyFinal` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:677 | tests/extlibs/openssl_full.lua:26; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_digest_ctx:verifyUpdate` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/digest.c:636 | tests/extlibs/openssl_full.lua:26; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_pkey

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_pkey:bits` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:2310 | tests/compat_net/keys.lua:8; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:decrypt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1240 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:derive` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1604 | tests/extlibs/openssl_full.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:encrypt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1200 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:896 | tests/compat_net/keys.lua:10; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:get_public` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1292 | tests/compat_net/keys.lua:13; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:is_private` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1277 | tests/compat_net/keys.lua:8; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:open` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:2053 | tests/extlibs/openssl_full.lua:24; tests/extlibs/upstream_openssl.lua; tests/device/net_check.lua:37 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1129 | tests/compat_net/keys.lua:19; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1738 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.evp_pkey:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1851 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.evp_pkey_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.evp_pkey_ctx:keygen` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkey.c:1393 | tests/extlibs/openssl_full.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.hmac_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.hmac_ctx:final` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/hmac.c:235 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:98; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.hmac_ctx:size` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/hmac.c:287 | tests/extlibs/openssl.lua:98; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.hmac_ctx:update` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/hmac.c:207 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:98; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.lhash

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.lhash:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lhash.c:195 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.lhash:get_number` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lhash.c:105 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.lhash:get_string` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lhash.c:121 | tests/extlibs/matrix_ready.lua:29; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.lhash:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/lhash.c:174 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ocsp_basicresp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ocsp_basicresp:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:665 | tests/extlibs/openssl_full.lua:54 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ocsp_certid

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ocsp_certid:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:217 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ocsp_request

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ocsp_request:add` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:262 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ocsp_request:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:324 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ocsp_request:is_signed` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:360 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ocsp_request:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ocsp.c:410 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.pkcs7

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.pkcs7:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkcs7.c:348 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.pkcs7:type` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkcs7.c:433 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.pkcs7:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/pkcs7.c:237 | tests/extlibs/openssl_full.lua:51; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.rsa

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.rsa:decrypt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:163 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:encrypt` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:135 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:355 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:isprivate` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:108 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:237 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:190 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:size` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:120 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.rsa:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/rsa.c:216 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.srp_gn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.srp_gn:calc_a` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:169 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_b` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:107 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_client_key` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:231 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_server_key` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:146 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_u` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:253 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:calc_x` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:207 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.srp_gn:create_verifier` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/srp.c:76 | tests/extlibs/openssl_full.lua:57 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl:connect` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2420 | tests/compat_net/openssl.lua:8 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:current_cipher` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2127 | tests/extlibs/openssl_full.lua:64 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:get` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2270 | tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:handshake` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2511 | tests/compat_net/openssl.lua:9; tests/extlibs/openssl_full.lua:61 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:peer` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2054 | tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:read` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2435 | tests/compat_net/openssl.lua:6; tests/extlibs/openssl_full.lua:45 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:session` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2756 | tests/extlibs/openssl_full.lua:62 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:set` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2353 | tests/compat_net/openssl.lua:8; tests/extlibs/openssl_full.lua:61 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:shutdown` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2583 | tests/compat_net/openssl.lua:8 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl:write` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:2490 | tests/compat_net/openssl.lua:8; tests/extlibs/openssl_full.lua:62 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl_ctx:bio` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:788 | tests/compat_net/openssl.lua:10; tests/extlibs-ssl (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:cert_store` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:649 | tests/extlibs/openssl_full.lua:60 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:options` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:483 | tests/extlibs/openssl_full.lua:64 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:ssl` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:719 | tests/compat_net/openssl.lua:8; tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:61 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:use` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:300 | tests/extlibs/openssl_full.lua:60 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:verify_locations` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:622 | tests/compat_net/openssl.lua:5 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_ctx:verify_mode` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:887 | tests/compat_net/openssl.lua:10; tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:60 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ssl_session

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ssl_session:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:1926 | tests/extlibs/openssl_full.lua:65 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_session:id` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:1887 | tests/extlibs/openssl_full.lua:65 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_session:time` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:1806 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ssl_session:timeout` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ssl.c:1841 | tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:65 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_accuracy

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_accuracy:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:346 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_accuracy:totable` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:385 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_msg_imprint

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_msg_imprint:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:78 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_msg_imprint:totable` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:129 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_req

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_req:cert_req` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:781 | tests/extlibs/openssl_full.lua:55; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:927 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:963 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:msg_imprint` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:890 | tests/extlibs/openssl_full.lua:55 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:to_verify_ctx` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:914 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_req:version` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:863 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_resp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_resp:status_info` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:1099 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_resp_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_resp_ctx:md` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:1358 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_resp_ctx:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:1177 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.ts_verify_ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.ts_verify_ctx:store` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:1654 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.ts_verify_ctx:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/ots.c:1757 | tests/extlibs/openssl_full.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509:check` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:717 | tests/compat_net/keys.lua:38; tests/extlibs/openssl_full.lua:44 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:check_host` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:801 | tests/compat_net/keys.lua:39; tests/compat_net/openssl.lua:7; tests/extlibs/openssl_full.lua:44 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:check_ip_asc` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:837 | tests/compat_net/keys.lua:39 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:digest` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:941 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:513 | tests/compat_net/keys.lua:36; tests/extlibs/openssl_full.lua:44; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:extensions` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1216 | tests/extlibs/openssl_full.lua:41 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:issuer` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:919 | tests/compat_net/keys.lua:36; tests/extlibs/openssl_full.lua:45 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:notafter` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1012 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:notbefore` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:965 | tests/compat_net/keys.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:parse` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:542 | tests/compat_net/keys.lua:34 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:pubkey` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:649 | tests/compat_net/keys.lua:38 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:serial` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1127 | tests/compat_net/keys.lua:35; tests/extlibs/openssl_full.lua:44; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1271 | tests/extlibs/openssl_full.lua:41 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:subject` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:890 | tests/compat_net/keys.lua:36; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:validat` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1065 | tests/compat_net/keys.lua:37; tests/extlibs/openssl_full.lua:41 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509:version` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/x509.c:1184 | tests/extlibs/upstream_openssl.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509_crl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509_crl:add` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:368 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:count` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:861 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:export` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:824 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:issuer` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:430 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:lastUpdate` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:465 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:nextUpdate` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:495 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:sign` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:614 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:verify` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:583 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_crl:version` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/crl.c:347 | tests/extlibs/openssl_full.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## openssl.x509_name

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `openssl.x509_name:get_text` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/xname.c:360 | tests/compat_net/keys.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `openssl.x509_name:oneline` | — | — | có | Lua/compat/moc.c:44 → third_party/lua-openssl/src/xname.c:160 | tests/compat_net/keys.lua:36; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## paddle_ocr_context

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_ocr_context:destroy` | có | có | có | Lua/compat/image_paddle.lua:98 → Lua/compat/image_cv.c:106 | tests/paddle/real.lua:20 | PC đạt (1 bài) | không | UNVERIFIED | cần thư viện và mô hình Paddle; mới đối chiếu hàm tạo (tests/compat/observed_paddle.lua) |
| `paddle_ocr_context:predict` | có | có | có | Lua/compat/image_paddle.lua:105 → Lua/compat/image_cv.c:106 | tests/paddle/real.lua:18 | PC đạt (1 bài) | không | UNVERIFIED | cần thư viện và mô hình Paddle; mới đối chiếu hàm tạo (tests/compat/observed_paddle.lua) |

## paddle_yolov3_object_detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_yolov3_object_detector:destroy` | có | có | có | Lua/compat/image_paddle.lua:136 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `paddle_yolov3_object_detector:predict` | có | có | có | Lua/compat/image_paddle.lua:136 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## poscall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `poscall{class}:__call` | có | có | có | Lua/compat/ts.c:56 | tests/compat/observed_ask28.lua; tests/compat/observed_cvn.lua:1061; tests/compat/observed_n4touch.lua:178; tests/compat/observed_refcv_more.lua | PC đạt (15 bài) | không | TEST-PASS |  |

## posix_spawn_file_actions_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `posix_spawn_file_actions_t:addopen` | — | — | có | third_party/lua-spawn/spawn_posix.c:349 | tests/ffi/blocks.lua:35 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## pos{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pos{method}:__add` | có | có | có | Lua/compat/ts.c:103 | tests/compat/ts_screen.lua:249; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__concat` | có | có | có | Lua/compat/ts.c:120 | tests/compat/observed_ask28.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos{method}:__le` | — | — | có | Lua/compat/ts.c:122 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:__len` | có | có | có | Lua/compat/ts.c:123 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos{method}:__lt` | có | có | có | Lua/compat/ts.c:121 | tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__mod` | có | có | có | Lua/compat/ts.c:114 | tests/compat/observed_ask28.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos{method}:__newindex` | có | có | có | Lua/compat/ts.c:94 | tests/compat/observed_cvn.lua:1061; tests/compat/observed_refcv_more.lua:57; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `pos{method}:__pow` | có | có | có | Lua/compat/ts.c:119 | tests/compat/observed_ask28.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos{method}:__tostring` | có | có | có | Lua/compat/ts.c:101 | tests/compat/matrix_ready.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos{method}:angle_between` = `pos.angleBetween` | — | — | có | Lua/compat/ts.c:67 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:click` = `pos.click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:cmpColor` = `pos.cmpColor` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:cmp_color` = `pos.cmpColor` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:compare_color` = `pos.cmpColor` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:dbclick` = `pos.dbclick` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:distance_between` = `pos.distanceBetween` | — | — | có | Lua/compat/ts.c:68 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:double_click` = `pos.double_click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:polar_projection` = `pos.polarProjection` | — | — | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:touchMoveTo` = `pos.touchMoveTo` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:touch_move_to` = `pos.touch_move_to` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `pos{method}:unpack` = `pos.unpack` | — | — | có | Lua/compat/ts.c:62 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## proxy_session_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `proxy_session_object:cookies_for_url` = `http.cookies_for_url` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:6; tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:37; tests/compat_net/stream.lua:39 | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:copy` = `http.copy` | có | có | có | Lua/handbook/handbook.lua:334 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `proxy_session_object:copy_stream` = `http.copy_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:delete` = `http.delete` | có | có | có | Lua/handbook/handbook.lua:1665 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/dataapi (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `proxy_session_object:delete_cookies_for_url` | có | có | có | Lua/compat/net.lua:82 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:38; tests/compat_net/stream.lua:39 | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:delete_stream` = `http.delete_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:form_urlencoded_to_table` = `http.form_urlencoded_to_table` | có | có | có | Lua/compat/net.lua:80 → Lua/compat/std.c:105 | tests/compat_net/http.lua:32; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proxy_session_object:get` = `http.get` | có | có | có | Lua/handbook/handbook.lua:939 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/borrowed/memory.lua:20; tests/compat/codex_http.lua:3 | PC đạt (12 bài) | không | TEST-PASS |  |
| `proxy_session_object:get_stream` = `http.get_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/observed_asyncreq.lua:20; tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/compat/objs_census.lua:222 | PC đạt (7 bài) | không | TEST-PASS |  |
| `proxy_session_object:head` = `http.head` | có | có | có | Lua/handbook/handbook.lua:15 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:16; tests/dataapi (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `proxy_session_object:head_stream` = `http.head_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:lock` = `http.lock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:lock_stream` = `http.lock_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:mkcol` = `http.mkcol` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:mkcol_stream` = `http.mkcol_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:move` = `http.move` | có | có | có | Lua/handbook/handbook.lua:335 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `proxy_session_object:move_stream` = `http.move_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:options` = `http.options` | có | có | có | Lua/handbook/handbook.lua:114 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `proxy_session_object:options_stream` = `http.options_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:patch` = `http.patch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:patch_stream` = `http.patch_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:post` = `http.post` | có | có | có | Lua/handbook/handbook.lua:942 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:18; tests/compat_net/observed_netrest.lua:9; tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3 | PC đạt (12 bài) | không | TEST-PASS |  |
| `proxy_session_object:post_stream` = `http.post_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10; tests/compat_net/stream.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `proxy_session_object:propfind` = `http.propfind` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:propfind_stream` = `http.propfind_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:proppatch` = `http.proppatch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:proppatch_stream` = `http.proppatch_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:put` = `http.put` | có | có | có | Lua/handbook/handbook.lua:120 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/compat_net/many.lua:16 | PC đạt (8 bài) | không | TEST-PASS |  |
| `proxy_session_object:put_stream` = `http.put_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:request` = `http.request` | có | có | có | Lua/compat/net.lua:81 → iOS/AutoBridge.c:3672 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:28; tests/compat_net/stream.lua:38; tests/dataapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:request_stream` = `http.request_stream` | có | có | có | Lua/compat/net.lua:88 → Lua/compat/net.lua:78 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:table_to_form_urlencoded` = `http.table_to_form_urlencoded` | có | có | có | Lua/handbook/handbook.lua:1004 → Lua/handbook/handbook.lua:12 | tests/compat_net/observed_ask_http.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:34; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `proxy_session_object:trace` = `http.trace` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `proxy_session_object:trace_stream` = `http.trace_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:unlock` = `http.unlock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proxy_session_object:unlock_stream` = `http.unlock_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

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
| `tcp{client}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:55 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:connect` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:274 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_sockext.lua:96; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/download.lua:26 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/calls_net.lua:71; tests/compat_net/ev.lua:12; tests/compat_net/oldtls.lua:43 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:getpeername` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:363 | tests/compat_net/matrix_ready.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:receive` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:162 | tests/compat_net/observed_sockext.lua:49; tests/compat_net/calls_net.lua:36; tests/compat_net/debug_mob.lua:14; tests/compat_net/ev.lua:12 | PC đạt (9 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:send` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:157 | tests/compat_net/observed_sockext.lua:49; tests/compat_net/observed_tlswords.lua:19; tests/compat_net/calls_net.lua:37; tests/compat_net/debug_mob.lua:14 | PC đạt (12 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{client}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/calls_net.lua:42; tests/compat_net/debug_mob.lua:6 | PC đạt (15 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## tcp{master}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `tcp{master}:bind` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:251 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:55 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:connect` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:274 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_sockext.lua:96; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/download.lua:26 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/calls_net.lua:71; tests/compat_net/ev.lua:12; tests/compat_net/oldtls.lua:43 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:listen` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:330 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:setoption` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:186 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{master}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/calls_net.lua:42; tests/compat_net/debug_mob.lua:6 | PC đạt (15 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## tcp{server}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `tcp{server}:accept` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:221 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/calls_net.lua:7; tests/compat_net/ev.lua:12 | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:301 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:89; tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:55 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:getfd` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:195 | tests/compat_net/calls_net.lua:71; tests/compat_net/ev.lua:12; tests/compat_net/oldtls.lua:43 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:getsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:369 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_netrest.lua:23; tests/compat_net/observed_sockext.lua:47 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `tcp{server}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:378 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/observed_tlswords.lua:4; tests/compat_net/calls_net.lua:42; tests/compat_net/debug_mob.lua:6 | PC đạt (15 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## udp{unconnected}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `udp{unconnected}:close` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:427 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:getsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:356 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs/socket.lua:12 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:receive` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:234 | tests/extlibs/socket.lua:13 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:receivefrom` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:263 | tests/compat_net/matrix_ready.lua:14 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:sendto` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:174 | tests/compat_net/matrix_ready.lua:14; tests/extlibs/socket.lua:13 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:setsockname` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:437 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `udp{unconnected}:settimeout` | — | — | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:380 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## uimatcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `uimatcher:__len` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:destroy` | có | có | có | Lua/compat/image.c:51 | tests/compat/observed_n4screen.lua:47; tests/compat/observed_refcv_more.lua; tests/compat/calls_misc.lua:40 | PC đạt (3 bài) | không | TEST-PASS |  |
| `uimatcher:is_destroyed` | có | có | có | Lua/compat/image.c:94 | tests/compat/observed_n4screen.lua:47; tests/compat/observed_refcv_more.lua; tests/compat/observed_refstd_screen.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `uimatcher:match` | có | có | có | Lua/compat/image.c:83 → iOS/AutoBridge.c:3892 | tests/compat/observed_n4screen.lua:41; tests/compat/observed_refcv_more.lua; tests/compat/observed_refstd_screen.lua; tests/screenorig (C) | PC đạt (4 bài) | không | TEST-PASS |  |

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
| `unixstream{master}:settimeout` = `unixstream{client}:settimeout` | — | — | có | third_party/luasocket/src/unixstream.c:322 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## unixstream{server}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `unixstream{server}:accept` | — | — | có | third_party/luasocket/src/unixstream.c:157 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{server}:close` = `unixstream{client}:close` | — | — | có | third_party/luasocket/src/unixstream.c:278 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unixstream{server}:settimeout` = `unixstream{client}:settimeout` | — | — | có | third_party/luasocket/src/unixstream.c:322 | tests/compat_net/libs.lua:7 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## xxtouch.hardware_gamepad

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_gamepad:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:166 → Lua/compat/input_devices.lua:165 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:down` | — | có NEW | có | Lua/compat/input_devices.lua:143 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24; tests/compat/input.lua:100 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:164 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:163 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:press` | — | — | có | Lua/compat/input_devices.lua:145 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:reset` | — | có NEW | có | Lua/compat/input_devices.lua:162 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:set_dpad` | — | có NEW | có | Lua/compat/input_devices.lua:160 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:set_stick` | — | có NEW | có | Lua/compat/input_devices.lua:152 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_gamepad:up` | — | có NEW | có | Lua/compat/input_devices.lua:144 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## xxtouch.hardware_keyboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_keyboard:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:85 → Lua/compat/input_devices.lua:84 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:94 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:down` | — | có NEW | có | Lua/compat/input_devices.lua:62 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:83 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:82 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:press` | — | — | có | Lua/compat/input_devices.lua:64 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:send_text` | — | — | có | Lua/compat/input_devices.lua:73 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:92 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_keyboard:up` | — | có NEW | có | Lua/compat/input_devices.lua:63 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## xxtouch.hardware_mouse

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_mouse:click` | — | — | có | Lua/compat/input_devices.lua:117 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:127 → Lua/compat/input_devices.lua:126 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22; tests/compat/input.lua:98 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:down` | — | có NEW | có | Lua/compat/input_devices.lua:115 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:125 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:124 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:move` | — | có NEW | có | Lua/compat/input_devices.lua:113 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:scroll` | — | có NEW | có | Lua/compat/input_devices.lua:114 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |
| `xxtouch.hardware_mouse:up` | — | có NEW | có | Lua/compat/input_devices.lua:116 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED | cần mốc đối chiếu |

## zip{archive.file}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `zip{archive.file}:close` | — | — | có | third_party/lua-zip/lua_zip.c:648 | tests/compat_net/zip.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `zip{archive.file}:read` | — | — | có | third_party/lua-zip/lua_zip.c:676 | tests/compat_net/zip.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

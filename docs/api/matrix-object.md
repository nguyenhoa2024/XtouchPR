<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Phương thức của đối tượng

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## :sqlite3

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:2226 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:busy_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1882 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:busy_timeout` | có | có | có | third_party/lsqlite3/lsqlite3.c:1913 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:979 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:close` | có | có | có | third_party/lsqlite3/lsqlite3.c:2237 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:close_vm` | có | có | có | third_party/lsqlite3/lsqlite3.c:2244 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:commit_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1500 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:create_aggregate` | có | có | có | third_party/lsqlite3/lsqlite3.c:1255 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:create_collation` | có | có | có | third_party/lsqlite3/lsqlite3.c:1294 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:create_function` | có | có | có | third_party/lsqlite3/lsqlite3.c:1251 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:db_filename` | có | có | có | third_party/lsqlite3/lsqlite3.c:1009 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 | tests/device/root_check.lua:49 | iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:error_code` = `:sqlite3:errcode` | có | có | có | third_party/lsqlite3/lsqlite3.c:991 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:error_message` = `:sqlite3:errmsg` | có | có | có | third_party/lsqlite3/lsqlite3.c:997 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 | tests/device/root_check.lua:49 | iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:execute` = `:sqlite3:exec` | có | có | có | third_party/lsqlite3/lsqlite3.c:2008 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:get_ptr` | có | có | có | third_party/lsqlite3/lsqlite3.c:2278 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:interrupt` | có | có | có | third_party/lsqlite3/lsqlite3.c:1003 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:isopen` | có | có | có | third_party/lsqlite3/lsqlite3.c:965 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:last_insert_rowid` | có | có | có | third_party/lsqlite3/lsqlite3.c:971 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:load_extension` | có | có | có | third_party/lsqlite3/lsqlite3.c:1325 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:nrows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2217 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:prepare` | có | có | có | third_party/lsqlite3/lsqlite3.c:2044 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:progress_handler` | có | có | có | third_party/lsqlite3/lsqlite3.c:1637 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:rollback_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1560 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:rows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2213 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:total_changes` | có | có | có | third_party/lsqlite3/lsqlite3.c:985 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:trace` | có | có | có | third_party/lsqlite3/lsqlite3.c:1367 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:update_hook` | có | có | có | third_party/lsqlite3/lsqlite3.c:1435 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:urows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2222 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## :sqlite3:bu

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:bu:finish` | có | có | có | third_party/lsqlite3/lsqlite3.c:1803 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:bu:pagecount` | có | có | có | third_party/lsqlite3/lsqlite3.c:1797 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:bu:remaining` | có | có | có | third_party/lsqlite3/lsqlite3.c:1791 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:bu:step` | có | có | có | third_party/lsqlite3/lsqlite3.c:1770 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## :sqlite3:ctx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:ctx:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:836 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:aggregate_count` | có | có | có | third_party/lsqlite3/lsqlite3.c:877 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:get_aggregate_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:861 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result` | có | có | có | third_party/lsqlite3/lsqlite3.c:889 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_blob` | có | có | có | third_party/lsqlite3/lsqlite3.c:915 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_double` | có | có | có | third_party/lsqlite3/lsqlite3.c:923 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_error` | có | có | có | third_party/lsqlite3/lsqlite3.c:930 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_int` | có | có | có | third_party/lsqlite3/lsqlite3.c:938 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_null` | có | có | có | third_party/lsqlite3/lsqlite3.c:945 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_number` = `:sqlite3:ctx:result_double` | có | có | có | third_party/lsqlite3/lsqlite3.c:923 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:result_text` | có | có | có | third_party/lsqlite3/lsqlite3.c:951 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:set_aggregate_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:868 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:ctx:user_data` | có | có | có | third_party/lsqlite3/lsqlite3.c:854 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## :sqlite3:vm

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `:sqlite3:vm:__tostring` | có | có | có | third_party/lsqlite3/lsqlite3.c:322 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind` | có | có | có | third_party/lsqlite3/lsqlite3.c:587 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind_blob` | có | có | có | third_party/lsqlite3/lsqlite3.c:600 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind_names` | có | có | có | third_party/lsqlite3/lsqlite3.c:660 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind_parameter_count` | có | có | có | third_party/lsqlite3/lsqlite3.c:573 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind_parameter_name` | có | có | có | third_party/lsqlite3/lsqlite3.c:579 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:bind_values` | có | có | có | third_party/lsqlite3/lsqlite3.c:610 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:columns` | có | có | có | third_party/lsqlite3/lsqlite3.c:397 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:data` | có | có | có | third_party/lsqlite3/lsqlite3.c:514 | tests/device/net_check.lua:38 | iPhone đạt | không | TEST-PASS |  |
| `:sqlite3:vm:finalize` | có | có | có | third_party/lsqlite3/lsqlite3.c:352 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_name` | có | có | có | third_party/lsqlite3/lsqlite3.c:418 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_named_types` = `:sqlite3:vm:type` | có | có | có | third_party/lsqlite3/lsqlite3.c:530 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_named_values` = `:sqlite3:vm:data` | có | có | có | third_party/lsqlite3/lsqlite3.c:514 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_names` = `:sqlite3:vm:inames` | có | có | có | third_party/lsqlite3/lsqlite3.c:449 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_type` | có | có | có | third_party/lsqlite3/lsqlite3.c:426 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_types` = `:sqlite3:vm:itypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:463 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_unames` | có | có | có | third_party/lsqlite3/lsqlite3.c:490 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_utypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:502 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_uvalues` | có | có | có | third_party/lsqlite3/lsqlite3.c:477 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_value` | có | có | có | third_party/lsqlite3/lsqlite3.c:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:get_values` = `:sqlite3:vm:idata` | có | có | có | third_party/lsqlite3/lsqlite3.c:434 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:idata` | có | có | có | third_party/lsqlite3/lsqlite3.c:434 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:inames` | có | có | có | third_party/lsqlite3/lsqlite3.c:449 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:isopen` | có | có | có | third_party/lsqlite3/lsqlite3.c:316 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:itypes` | có | có | có | third_party/lsqlite3/lsqlite3.c:463 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:last_insert_rowid` | có | có | có | third_party/lsqlite3/lsqlite3.c:384 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:nrows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2151 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:reset` | có | có | có | third_party/lsqlite3/lsqlite3.c:357 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:rows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2147 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:step` | có | có | có | third_party/lsqlite3/lsqlite3.c:340 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:type` | có | có | có | third_party/lsqlite3/lsqlite3.c:530 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `:sqlite3:vm:urows` | có | có | có | third_party/lsqlite3/lsqlite3.c:2155 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## DIR*

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `DIR*:close` | có | có | có | third_party/lunix/src/unix.c:8452 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `DIR*:files` | có | có | có | third_party/lunix/src/unix.c:8424 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `DIR*:read` | có | có | có | third_party/lunix/src/unix.c:8371 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `DIR*:rewind` | có | có | có | third_party/lunix/src/unix.c:8442 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## FILE*

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `FILE*:__close` | — | — | có | Lua/liolib.c:236 | tests/compat/observed_behav3.lua:12; tests/compat/observed_uielem.lua:21; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `FILE*:__tostring` | có | có | có | Lua/liolib.c:178 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `FILE*:close` | có | có | có | Lua/liolib.c:223 | tests/compat/observed_cbase.lua:101; tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_more.lua:601 | PC đạt (24 bài) | không | TEST-PASS |  |
| `FILE*:flush` | có | có | có | Lua/liolib.c:783 | tests/handbook (C); tests/device/rootsys_check.lua:8 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `FILE*:getfd` = `dpopen.getfd` | có | có | có | Lua/compat/std_proc.c:307 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `FILE*:getpid` = `dpopen.getpid` | có | có | có | Lua/compat/std_proc.c:308 | tests/compat/observed_cbase.lua:66; tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `FILE*:lines` | có | có | có | Lua/liolib.c:388 | tests/compat/std_shell.lua:47; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `FILE*:read` | có | có | có | Lua/liolib.c:645 | tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_more.lua:601; tests/compat/observed_cv_video.lua:187; tests/compat/observed_files.lua:12 | PC đạt (13 bài) | không | TEST-PASS |  |
| `FILE*:seek` | có | có | có | Lua/liolib.c:732 | tests/compat/observed_files.lua:68; tests/device/root_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `FILE*:setnonblock` = `dpopen.setnonblock` | có | có | có | Lua/compat/std_proc.c:310 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `FILE*:setvbuf` | có | có | có | Lua/liolib.c:757 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `FILE*:wclose` = `dpopen.wclose` | có | có | có | Lua/compat/std_proc.c:313 | tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `FILE*:write` | có | có | có | Lua/liolib.c:725 | tests/compat/observed_cv_h264.lua:55; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_obj.lua:100; tests/compat/observed_cv_video.lua:189 | PC đạt (19 bài) | không | TEST-PASS |  |

## SSL:Certificate

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `SSL:Certificate:checkhost` | — | có NEW | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:digest` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:extensions` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:getsignaturename` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:issued` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:issuer` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:notafter` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:notafter_t` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:notbefore` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:notbefore_t` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:pem` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:pubkey` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:serial` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:setencode` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:subject` | có | có | — |  |  |  | không | MISSING | chưa có |
| `SSL:Certificate:validat` | có | có | — |  |  |  | không | MISSING | chưa có |

## XXTJSCContextPtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTJSCContextPtrMeta:check_syntax` | — | — | có | Lua/compat/ffi_jscore.c:353 | tests/compat/observed_jscore.lua:117 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:dofile` | — | — | có | Lua/compat/ffi_jscore.c:417 | tests/compat/observed_jscore.lua:123 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:dofile_async` | — | — | có | Lua/compat/ffi_jscore.c:438 | tests/compat/observed_jscore.lua:125 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:eval` | — | — | có | Lua/compat/ffi_jscore.c:340 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:50; tests/compat/observed_jsnode.lua:121; tests/compat/observed_jsurl.lua:145; tests/device/ffi_check.lua:67 | PC đạt (17 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:eval_async` | — | — | có | Lua/compat/ffi_jscore.c:342 | tests/compat/observed_jscore.lua:136 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:get` | — | — | có | Lua/compat/ffi_jscore.c:480 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:190 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:global` | — | — | có | Lua/compat/ffi_jscore.c:484 | tests/compat/observed_jscore.lua:115 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:485 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:preload` | — | — | có | Lua/compat/ffi_jscore.c:402 | tests/compat/observed_jscore.lua:129 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:pump` | — | — | có | Lua/compat/ffi_jscore.c:440 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:109 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:pump_async` | — | — | có | Lua/compat/ffi_jscore.c:440 | tests/compat/observed_jscore.lua:138; tests/compat/observed_jsnode.lua:113 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:487 | tests/compat/observed_jscore.lua:142; tests/compat/observed_jsnode.lua:167; tests/compat/jscanvas.lua:1171 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:remote_inspection_enabled` | — | — | có | Lua/compat/ffi_jscore.c:441 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:481 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:166 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:set_json` | — | — | có | Lua/compat/ffi_jscore.c:482 | tests/compat/observed_jscore.lua:111 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSCContextPtrMeta:value` | — | — | có | Lua/compat/ffi_jscore.c:483 | tests/compat/observed_jscore.lua:113 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## XXTJSValuePtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTJSValuePtrMeta:call` | — | — | có | Lua/compat/ffi_jscore.c:612 | tests/compat/observed_jscore.lua:79 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:call_as` | — | — | có | Lua/compat/ffi_jscore.c:619 | tests/compat/observed_jscore.lua:80 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:get` | — | — | có | Lua/compat/ffi_jscore.c:500 | tests/compat/observed_jscore.lua:115 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:invoke` | — | — | có | Lua/compat/ffi_jscore.c:641 | tests/compat/observed_jscore.lua:86 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:is_array` | — | — | có | Lua/compat/ffi_jscore.c:534 | tests/compat/observed_jscore.lua:113 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:is_undefined` | — | — | có | Lua/compat/ffi_jscore.c:528 | tests/compat/jsmore_node.lua:15; tests/compat/jsnet_formdata.lua:12; tests/compat/jsnet_http.lua:14; tests/compat/jsnet_more_streams.lua:12 | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:new` | — | — | có | Lua/compat/ffi_jscore.c:634 | tests/compat/observed_jscore.lua:90; tests/device/ffi_check.lua:46 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:pointer` | — | — | có | Lua/compat/ffi_jscore.c:510 | tests/compat/observed_jscore.lua:119 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:release` | — | — | có | Lua/compat/ffi_jscore.c:509 | tests/compat/observed_jscore.lua:140 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:set` | — | — | có | Lua/compat/ffi_jscore.c:501 | tests/compat/observed_jscore.lua:69 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:set_json` | — | — | có | Lua/compat/ffi_jscore.c:502 | tests/compat/observed_jscore.lua:75 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:to_bool` | — | — | có | Lua/compat/ffi_jscore.c:536 | tests/compat/observed_jscore.lua:34 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:to_json` | — | — | có | Lua/compat/ffi_jscore.c:553 | tests/compat/observed_jscore.lua:113; tests/compat/observed_jsnode.lua:126 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:to_number` | — | — | có | Lua/compat/ffi_jscore.c:537 | tests/compat/observed_jscore.lua:34 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:to_object` | — | — | có | Lua/compat/ffi_jscore.c:605 | tests/compat/observed_jscore.lua:113; tests/device/ffi_check.lua:67 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:to_string` | — | — | có | Lua/compat/ffi_jscore.c:545 | tests/compat/observed_jscore.lua:109; tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:6; tests/compat/observed_jsurl.lua:7 | PC đạt (17 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `XXTJSValuePtrMeta:type` | — | — | có | Lua/compat/ffi_jscore.c:520 | tests/compat/observed_jscore.lua:106; tests/compat/observed_jsnode.lua:126 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## XXTNSPipePtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSPipePtrMeta:close` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:get_rfd` | có | có | có | Lua/compat/std_extra.lua:322 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTNSPipePtrMeta:get_wfd` | có | có | có | Lua/compat/std_extra.lua:322 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTNSPipePtrMeta:rclose` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:320 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSPipePtrMeta:read` | có | có | có | Lua/compat/std_extra.lua:324 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:wclose` | có | có | có | Lua/compat/std_extra.lua:321 → Lua/compat/std_extra.lua:320 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSPipePtrMeta:write` | có | có | có | Lua/compat/std_extra.lua:330 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## XXTNSTaskPtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTNSTaskPtrMeta:args` = `XXTTask2PtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:355 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:env` = `XXTTask2PtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:350 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:exe_path` = `XXTTask2PtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:356 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:getpid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:289 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:interrupt` = `XXTTask2PtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:is_running` = `XXTTask2PtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:394 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:kill` = `XXTTask2PtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:launch` = `XXTTask2PtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:pid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:201 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:qos` = `XXTTask2PtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:release` = `XXTTask2PtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:399 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:resume` = `XXTTask2PtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:set_args` = `XXTTask2PtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:77 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_env` = `XXTTask2PtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:349 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_exe_path` = `XXTTask2PtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:357 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:77 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_qos` = `XXTTask2PtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_stderr` = `XXTTask2PtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_stdin` = `XXTTask2PtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_stdout` = `XXTTask2PtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:set_work_dir` = `XXTTask2PtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:347 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:stderr` = `XXTTask2PtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:stdin` = `XXTTask2PtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:stdout` = `XXTTask2PtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:suspend` = `XXTTask2PtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:terminate` = `XXTTask2PtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:termination_reason` = `XXTTask2PtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:401 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:30; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:termination_status` = `XXTTask2PtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:400 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTNSTaskPtrMeta:wait_until_exit` = `XXTTask2PtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:382 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTNSTaskPtrMeta:work_dir` = `XXTTask2PtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:348 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |

## XXTTask2PtrMeta

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `XXTTask2PtrMeta:args` | có | có | có | Lua/compat/std_extra.lua:355 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:env` | có | có | có | Lua/compat/std_extra.lua:350 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:exe_path` | có | có | có | Lua/compat/std_extra.lua:356 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:getpid` = `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:289 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:gid` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:interrupt` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:is_running` | có | có | có | Lua/compat/std_extra.lua:394 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:kill` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:launch` | có | có | có | Lua/compat/std_extra.lua:366 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:pgid` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:pid` | có | có | có | Lua/compat/std_extra.lua:201 → Lua/compat/std_extra.lua:392 | tests/compat/std_new.lua:29; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:qos` | có | có | có | Lua/compat/std_extra.lua:351 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:release` | có | có | có | Lua/compat/std_extra.lua:399 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:resume` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_args` | có | có | có | Lua/compat/std_extra.lua:361 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:77 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_env` | có | có | có | Lua/compat/std_extra.lua:349 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_exe_path` | có | có | có | Lua/compat/std_extra.lua:357 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:77 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_gid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_pgid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_qos` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_stderr` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_stdin` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_stdout` | có | có | có | Lua/compat/std_extra.lua:342 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:set_uid` | có | có | có | Lua/compat/std_extra.lua:353 → Lua/compat/std_extra.lua:339 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:set_work_dir` | có | có | có | Lua/compat/std_extra.lua:347 → Lua/compat/std_extra.lua:339 | tests/compat/std_new.lua:31; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:stderr` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:stdin` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:stdout` | có | có | có | Lua/compat/std_extra.lua:341 → Lua/compat/std_extra.lua:345 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:suspend` | có | có | có | Lua/compat/std_extra.lua:398 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:terminate` | có | có | có | Lua/compat/std_extra.lua:397 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:termination_reason` | có | có | có | Lua/compat/std_extra.lua:401 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:30; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:termination_status` | có | có | có | Lua/compat/std_extra.lua:400 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:26; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `XXTTask2PtrMeta:uid` | có | có | có | Lua/compat/std_extra.lua:282 → Lua/compat/std_extra.lua:352 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:wait_until_exit` | có | có | có | Lua/compat/std_extra.lua:382 → Lua/compat/std_extra.lua:316 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `XXTTask2PtrMeta:work_dir` | có | có | có | Lua/compat/std_extra.lua:348 → Lua/compat/std_extra.lua:316 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |

## _LuaCFNotificationCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCFNotificationCenterCallbackHandle:release` | có | có | — |  |  |  | không | MISSING | chưa có |

## _LuaCPDistributedMessagingCenterCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaCPDistributedMessagingCenterCallbackHandle:release` | có | có | — |  |  |  | không | MISSING | chưa có |

## _LuaDispatchSourceCallback

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaDispatchSourceCallback:get_data` | có | có | — |  | tests/device/sysmisc_check.lua:29 | iPhone đạt | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:get_handle` | có | có | — |  | tests/device/sysmisc_check.lua:32 | iPhone đạt | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:get_mask` | có | có | — |  | tests/device/sysmisc_check.lua:32 | iPhone đạt | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:merge_data` | có | có | — |  | tests/device/sysmisc_check.lua:30 | iPhone đạt | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:release` | có | có | — |  |  |  | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:resume` | có | có | — |  |  |  | không | MISSING | chưa có |
| `_LuaDispatchSourceCallback:suspend` | có | có | — |  |  |  | không | MISSING | chưa có |

## _LuaHIDEventCallbackHandle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `_LuaHIDEventCallbackHandle:release` | có | có | — |  |  |  | không | MISSING | chưa có |

## app.xxtouch.ui_element.observer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.observer:add` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:close` | — | có NEW | có | Lua/compat/input_elements.lua:341 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:213; tests/compat/uielem_observe.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:is_running` | — | có NEW | có | Lua/compat/input_elements.lua:329 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.observer:last_error` | — | có NEW | có | Lua/compat/input_elements.lua:330 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:214; tests/compat/uielem_observe.lua:14; tests/device/sysmisc_check.lua:11 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.xxtouch.ui_element.observer:remove` | — | có NEW | có | Lua/compat/input_elements.lua:331 → Lua/compat/input_elements.lua:294 | tests/compat/observed_uielem.lua:211; tests/compat/uielem_observe.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |

## app.xxtouch.ui_element.snapshot

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.xxtouch.ui_element.snapshot:clear_text` | — | có NEW | có | Lua/compat/input_elements.lua:238 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:click` | — | có NEW | có | Lua/compat/input_elements.lua:212 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:149 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:decrease` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:find` | — | có NEW | có | Lua/compat/input_elements.lua:407 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147; tests/device/api_check.lua:52 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.xxtouch.ui_element.snapshot:find_all` | — | có NEW | có | Lua/compat/input_elements.lua:408 → Lua/compat/input_elements.lua:406 | tests/compat/observed_uielem.lua:119; tests/compat/input.lua:147 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:increase` | — | có NEW | có | Lua/compat/input_elements.lua:260 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:153 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:input_text` | — | có NEW | có | Lua/compat/input_elements.lua:233 → Lua/compat/input_elements.lua:409 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `app.xxtouch.ui_element.snapshot:scroll` | — | có NEW | có | Lua/compat/input_elements.lua:215 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:151 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:set_checked` | — | có NEW | có | Lua/compat/input_elements.lua:241 → Lua/compat/input_elements.lua:409 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `app.xxtouch.ui_element.snapshot:set_text` | — | có NEW | có | Lua/compat/input_elements.lua:237 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:152 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:set_value` | — | có NEW | có | Lua/compat/input_elements.lua:250 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:153 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.xxtouch.ui_element.snapshot:toggle` | — | có NEW | có | Lua/compat/input_elements.lua:239 → Lua/compat/input_elements.lua:409 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | TEST-PASS |  |

## apple_ocr_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `apple_ocr_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | TEST-PASS |  |
| `apple_ocr_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `apple_ocr_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | TEST-PASS |  |
| `apple_ocr_request_object:results` | có | có | có | Lua/compat/image.lua:101 → Lua/compat/image.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## async_alert{object}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_alert{object}:dismiss` | có | có | có | Lua/compat/input_dialog.lua:204 → Lua/compat/input.c:180 | tests/compat/input.lua:128; tests/device/input_check.lua:96 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `async_alert{object}:results` | có | có | có | Lua/compat/input_dialog.lua:211 → Lua/compat/input_dialog.lua:205 | tests/compat/input.lua:127 | PC đạt (1 bài) | không | TEST-PASS |  |

## async_http_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_http_request_object:__close` | — | — | có |  |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:cancel` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:close` | — | — | có | Lua/compat/net.c:103 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:is_completion` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:is_response_ready` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:poll` | — | — | có | Lua/compat/net.c:94 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `async_http_request_object:progress` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:read_chunk` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:response_head` | có | có | — |  |  |  | không | MISSING | chưa có |
| `async_http_request_object:results` | có | có | — |  |  |  | không | MISSING | chưa có |

## cffi_cdata_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_cdata_handle:__add` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__band` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__bnot` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__bor` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__bxor` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__call` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__concat` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__div` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__eq` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__idiv` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__le` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__len` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__lt` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__mod` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__mul` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__newindex` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__pairs` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__pow` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__shl` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__shr` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__sub` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__tostring` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_cdata_handle:__unm` | có | có | — |  |  |  | không | MISSING | chưa có |

## cffi_lib_handle

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cffi_lib_handle:__newindex` | có | có | — |  |  |  | không | MISSING | chưa có |
| `cffi_lib_handle:__tostring` | có | có | — |  |  |  | không | MISSING | chưa có |

## colorcall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `colorcall{class}:__call` | có | có | có | Lua/compat/ts.c:136 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## color{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `color{method}:__add` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__band` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__bnot` | có | có | có | Lua/compat/ts.c:171 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__bor` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__bxor` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__call` = `color{method}:__len` | có | có | có | Lua/compat/ts.c:169 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__div` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__eq` | có | có | có | Lua/compat/ts.c:172 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__idiv` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__len` | có | có | có | Lua/compat/ts.c:169 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__mul` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__newindex` | có | có | có | Lua/compat/ts.c:156 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__pow` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__shl` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__shr` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__sub` | có | có | có | Lua/compat/ts.c:174 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color{method}:__tostring` | có | có | có | Lua/compat/ts.c:166 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `color{method}:__unm` | có | có | có | Lua/compat/ts.c:170 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## coreml.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.decoder:decode` | có | có | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.decoder:schema` | có | có | có | Lua/handbook/coreml.lua:320 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.decoder:task` | có | có | có | Lua/handbook/coreml.lua:320 | tests/handbook/coreml.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.tracker:close` | có | có | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tracker:reset` | có | có | có | Lua/handbook/coreml.lua:382 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tracker:state` | có | có | có | Lua/handbook/coreml.lua:383 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:97 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tracker:update` | có | có | có | Lua/handbook/coreml.lua:372 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml_model_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_model_request_object:class_labels` | có | có | có | Lua/handbook/coreml.lua:835 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:close` | có | có | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:26; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:compute_units` | có | có | có | Lua/handbook/coreml.lua:834 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_count` | có | có | có | Lua/handbook/coreml.lua:839 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_features` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_info` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:input_names` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_done` | có | có | có | Lua/handbook/coreml.lua:831 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_model_request` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:850 → Lua/handbook/coreml.lua:847 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:is_session` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:849 → Lua/handbook/coreml.lua:847 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:metadata` | có | có | có | Lua/handbook/coreml.lua:832 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_count` | có | có | có | Lua/handbook/coreml.lua:839 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_features` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_model_request_object:output_info` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:output_names` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:predict` = `coreml_model_request_object:run` | có | có | có | Lua/handbook/coreml.lua:823 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:12; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:predict_batch` = `coreml_model_request_object:run_batch` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:results` | có | có | có | Lua/handbook/coreml.lua:827 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:run` | có | có | có | Lua/handbook/coreml.lua:823 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:12; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:run_batch` | có | có | có | Lua/handbook/coreml.lua:824 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_model_request_object:uses_cpu_only` | có | có | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |

## coreml_multi_array_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_multi_array_object:add` | có | có | có | Lua/handbook/coreml.lua:462 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:argmax` | có | có | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:astype` | có | có | có | Lua/handbook/coreml.lua:449 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:26; tests/handbook/coremlmodel.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:cb_probe` | — | — | có | iOS/AutoBridge.c:5522 | tests/compat/observed_names1226.lua:20 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `coreml_multi_array_object:clamp` = `coreml.clamp` | có | có | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:clip_boxes` | có | có | có | Lua/handbook/coreml.lua:196 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_multi_array_object:clip_keypoints` | có | có | có | Lua/handbook/coreml.lua:214 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_multi_array_object:clone` | có | có | có | Lua/handbook/coreml.lua:451 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:30; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:count` | có | có | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/compat/observed_names1226.lua:20; tests/handbook/coreml.lua:20; tests/handbook/regress56.lua:17; tests/handbook/regress57.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:data_type` | có | có | có | Lua/handbook/coreml.lua:57 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_pix2.lua:23; tests/handbook/coreml.lua:20 | PC đạt (6 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:div` | có | có | có | Lua/handbook/coreml.lua:422 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:dot` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:443 | tests/handbook/coreml.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:exp` = `coreml.exp` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:flatten` | có | có | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:gather` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:303 | tests/handbook/coreml.lua:36; tests/handbook/regress56.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:is_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:482 | tests/compat/image.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:l2_norm` | có | có | có | Lua/handbook/coreml.lua:479 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:matmul` = `coreml.matmul` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/handbook/coreml.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:max` | có | có | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:mean` | có | có | có | Lua/handbook/coreml.lua:75 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:min` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:46; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:mul` | có | có | có | Lua/handbook/coreml.lua:462 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38; tests/handbook/coremlmodel.lua:20; tests/handbook/regress56.lua:23 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:normalize` | có | có | có | Lua/handbook/coreml.lua:466 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:47; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:reshape` | có | có | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:176; tests/handbook/coreml.lua:30; tests/handbook/coremlmodel.lua:15; tests/handbook/tokenizer.lua:51 | PC đạt (4 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:reshape_keypoints` | có | có | có | Lua/handbook/coreml.lua:500 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:scale` | có | có | có | Lua/handbook/coreml.lua:79 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:scale_points` | có | có | có | Lua/handbook/coreml.lua:476 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_multi_array_object:select` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:295 | tests/handbook/coreml.lua:109 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:shape` | có | có | có | Lua/handbook/coreml.lua:878 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/handbook/coreml.lua:106 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sigmoid` = `coreml.sigmoid` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:slice` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:285 | tests/handbook/coreml.lua:34; tests/handbook/tokenizer.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:softmax` | có | có | có | Lua/handbook/coreml.lua:397 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sort` | có | có | có | Lua/handbook/coreml.lua:469 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:squeeze` | có | có | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:strides` | có | có | có | Lua/handbook/coreml.lua:448 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sub` | có | có | có | Lua/handbook/coreml.lua:462 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:sum` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:take` | có | có | có | Lua/handbook/coreml.lua:479 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:to_cv_mat` | có | có | có | Lua/handbook/coreml.lua:470 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:116 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:to_ort_tensor` | — | — | có | Lua/handbook/coreml.lua:913 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:53 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `coreml_multi_array_object:to_table` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/compat/observed_n4ml_sample.lua:46 | PC đạt (9 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:topk` | có | có | có | Lua/handbook/coreml.lua:903 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:transpose` | có | có | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:30; tests/handbook/coremlmodel.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:unsqueeze` | có | có | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:xywh_to_xyxy` | có | có | có | Lua/handbook/coreml.lua:163 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_multi_array_object:xyxy_to_xywh` | có | có | có | Lua/handbook/coreml.lua:164 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml_text_tokenizer_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_text_tokenizer_object:context_length` | có | có | có | Lua/handbook/coreml.lua:673 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:decode` | có | có | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:35; tests/handbook/tokenizer.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:decode_batch` | có | có | có | Lua/handbook/coreml.lua:750 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:encode` | có | có | có | Lua/handbook/coreml.lua:725 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:35; tests/handbook/tokenizer.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:encode_batch` | có | có | có | Lua/handbook/coreml.lua:730 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_text_tokenizer_object:vocab_size` | có | có | có | Lua/handbook/coreml.lua:751 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |

## coreml_vision_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml_vision_request_object:class_labels` = `coreml_model_request_object:class_labels` | có | có | có | Lua/handbook/coreml.lua:835 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:close` = `coreml_model_request_object:close` | có | có | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:26; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:compute_units` = `coreml_model_request_object:compute_units` | có | có | có | Lua/handbook/coreml.lua:834 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:image_crop_and_scale_option` | có | có | có | Lua/handbook/coreml.lua:851 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28; tests/handbook/regress58.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:input_count` = `coreml_model_request_object:input_count` | có | có | có | Lua/handbook/coreml.lua:839 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:input_features` = `coreml_model_request_object:input_features` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:input_info` = `coreml_model_request_object:input_info` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:input_names` = `coreml_model_request_object:input_names` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:is_done` = `coreml_model_request_object:is_done` | có | có | có | Lua/handbook/coreml.lua:831 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:is_vision_request` = `coreml.is_vision_request` | có | có | có | Lua/handbook/coreml.lua:848 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:metadata` = `coreml_model_request_object:metadata` | có | có | có | Lua/handbook/coreml.lua:832 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:output_count` = `coreml_model_request_object:output_count` | có | có | có | Lua/handbook/coreml.lua:839 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:output_features` = `coreml_model_request_object:output_features` | có | có | có | Lua/handbook/coreml.lua:841 → iOS/TensorCore.h:781 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `coreml_vision_request_object:output_info` = `coreml_model_request_object:output_info` | có | có | có | Lua/handbook/coreml.lua:842 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:output_names` = `coreml_model_request_object:output_names` | có | có | có | Lua/handbook/coreml.lua:840 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:predict` = `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:823 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:results` = `coreml_model_request_object:results` | có | có | có | Lua/handbook/coreml.lua:827 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:run` | có | có | có | Lua/handbook/coreml.lua:823 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml_vision_request_object:uses_cpu_only` = `coreml_model_request_object:uses_cpu_only` | có | có | có | Lua/handbook/coreml.lua:833 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.mat

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.mat:__tostring` | có | có | có | Lua/compat/image_cv.c:655 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cv.mat:absdiff` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:83 | tests/compat/observed_mask.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:adaptive_threshold` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:add` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:add_weighted` | có | có | có | Lua/compat/image_cv.lua:94 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:astype` | có | có | có | Lua/compat/image_cv.lua:530 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:104; tests/compat/observed_cv_more.lua:500 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.mat:at` | — | — | có | Lua/compat/image_cv.lua:82 → Lua/compat/image_cv.c:74 | tests/compat/observed_cv_hog.lua:25 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:bilateral_filter` | có | có | có | Lua/compat/image_cv.lua:139 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_and` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_not` | có | có | có | Lua/compat/image_cv.lua:92 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_or` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:83 | tests/compat/observed_mask.lua:6 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:bitwise_xor` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:blur` | có | có | có | Lua/compat/image_cv.lua:131 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:bytes` | — | có NEW | có | Lua/compat/image_cv_more.lua:79 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:12; tests/compat/observed_cv_more.lua:47; tests/compat/observed_cv_obj.lua:76; tests/compat/observed_cv_video.lua:147 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:calc_hist` | có | có | có | Lua/compat/image_cv.lua:222 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_more.lua:381; tests/compat/observed_cvn.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:canny` | có | có | có | Lua/compat/image_cv.lua:170 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:cart_to_polar` | có | có | có | Lua/compat/image_cv.lua:101 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:channels` | có | có | có | Lua/compat/image_cv.lua:413 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:431; tests/compat/observed_cv_more.lua:11; tests/compat/observed_cv_video.lua:109; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:circle` | có | có | có | Lua/compat/image_cv.lua:313 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:843; tests/compat/observed_cvn.lua:1291 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:clahe` | có | có | có | Lua/compat/image_cv.lua:172 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:clone` | có | có | có | Lua/compat/image_cv.lua:81 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:cols` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:73 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:compare` | có | có | có | Lua/compat/image_cv.lua:96 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:74 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:compare_hist` | có | có | có | Lua/compat/image_cv.lua:224 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:490 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:connected_components_with_stats` | có | có | có | Lua/compat/image_cv.lua:228 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:10; tests/compat/image.lua:27 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:convert_scale_abs` | có | có | có | Lua/compat/image_cv.lua:97 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:copy_make_border` | có | có | có | Lua/compat/image_cv.lua:188 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:348; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:copy_to` | có | có | có | Lua/compat/image_cv.lua:105 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:count_non_zero` | có | có | có | Lua/compat/image_cv.lua:218 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_video.lua:161; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4 | PC đạt (6 bài) | không | TEST-PASS |  |
| `cv.mat:cvn_x` | — | — | có | iOS/AutoBridge.c:5526 | tests/compat/observed_cvn.lua:24 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:cvt_color` | có | có | có | Lua/compat/image_cv.lua:203 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:429; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:139 | PC đạt (16 bài) | không | TEST-PASS |  |
| `cv.mat:depth` | có | có | có | Lua/compat/image_cv.lua:529 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:destroy` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:22 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:dilate` | có | có | có | Lua/compat/image_cv.lua:163 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:487 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:distance_transform` | có | có | có | Lua/compat/image_cv.lua:173 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:divide` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:draw_contours` | có | có | có | Lua/compat/image_cv.lua:319 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:1350 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:equalize_hist` | có | có | có | Lua/compat/image_cv.lua:171 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:erode` | có | có | có | Lua/compat/image_cv.lua:162 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:extract_channel` | có | có | có | Lua/compat/image_cv.lua:199 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:fill_poly` | có | có | có | Lua/compat/image_cv.lua:316 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:845; tests/compat/observed_cvn.lua:1350 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:find_contours` | có | có | có | Lua/compat/image_cv.lua:251 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:23 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:find_non_zero` | có | có | có | Lua/compat/image_cv.lua:219 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:flip` | có | có | có | Lua/compat/image_cv.lua:183 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:flood_fill` | có | có | có | Lua/compat/image_cv.lua:327 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:1291; tests/compat/image.lua:25 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:gaussian_blur` | có | có | có | Lua/compat/image_cv.lua:133 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:30 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:get` | — | có NEW | có | Lua/compat/image_cv_more.lua:69 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:106; tests/compat/observed_cv_feat2.lua:10 | PC đạt (12 bài) | không | TEST-PASS |  |
| `cv.mat:get_rect_sub_pix` | có | có | có | Lua/compat/image_cv.lua:189 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:good_features_to_track` | có | có | có | Lua/compat/image_cv.lua:337 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:hough_circles` | có | có | có | Lua/compat/image_cv.lua:334 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/review_core.lua:5 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:hough_lines_p` | có | có | có | Lua/compat/image_cv.lua:332 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:hu_moments` | có | có | có | Lua/compat/image_cv.lua:273 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:in_range` | có | có | có | Lua/compat/image_cv.lua:98 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:insert_channel` | có | có | có | Lua/compat/image_cv.lua:200 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:719 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:laplacian` | có | có | có | Lua/compat/image_cv.lua:155 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:line` | có | có | có | Lua/compat/image_cv.lua:310 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1195 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:magnitude` | có | có | có | Lua/compat/image_cv.lua:99 → Lua/compat/image_cv.c:83 | tests/compat/observed_new1225.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:match_template` | có | có | có | Lua/compat/image_cv.lua:331 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:206; tests/compat/image.lua:25 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:mean` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:mean_std_dev` | có | có | có | Lua/compat/image_cv.lua:216 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:median_blur` | có | có | có | Lua/compat/image_cv.lua:138 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:min_max_loc` | có | có | có | Lua/compat/image_cv.lua:220 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:moments` | có | có | có | Lua/compat/image_cv.lua:272 → iOS/AutoBridge.c:4069 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:morphology_ex` | có | có | có | Lua/compat/image_cv.lua:166 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:multiply` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:norm` | có | có | có | Lua/compat/image_cv.lua:112 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:8; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:normalize` | có | có | có | Lua/compat/image_cv.lua:115 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:349 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:phase` | có | có | có | Lua/compat/image_cv.lua:100 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:phase_correlate` | có | có | có | Lua/compat/image_cv.lua:338 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:510 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:polar_to_cart` | có | có | có | Lua/compat/image_cv.lua:102 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:polylines` | có | có | có | Lua/compat/image_cv.lua:315 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1291 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:put_text` | có | có | có | Lua/compat/image_cv.lua:324 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:1290 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:pyr_down` | có | có | có | Lua/compat/image_cv.lua:192 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:pyr_up` | có | có | có | Lua/compat/image_cv.lua:193 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:rectangle` | có | có | có | Lua/compat/image_cv.lua:311 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:509; tests/compat/observed_cv_feat.lua:155; tests/compat/observed_cvn.lua:715; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:reduce` | có | có | có | Lua/compat/image_cv.lua:221 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:remap` | có | có | có | Lua/compat/image_cv.lua:181 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:repeat` | có | có | có | Lua/compat/image_cv.lua:187 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:reshape` | — | có NEW | có | Lua/compat/image_cv_more.lua:81 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_more.lua:49 | PC đạt (1 bài) | không | MISMATCH | bản gốc dùng chung bộ nhớ với ma trận mẹ, ở đây là bản sao (docs/ORIGINAL-20261225.md “Hàm tạo cv.mat”) |
| `cv.mat:resize` | có | có | có | Lua/compat/image_cv.lua:176 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:160; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:roi` | — | có NEW | có | Lua/compat/image_cv_more.lua:85 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_more.lua:51 | PC đạt (1 bài) | không | MISMATCH | bản gốc dùng chung bộ nhớ với ma trận mẹ, ở đây là bản sao (docs/ORIGINAL-20261225.md “Hàm tạo cv.mat”) |
| `cv.mat:rotate` | có | có | có | Lua/compat/image_cv.lua:184 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:182; tests/compat/observed_cv_obj.lua:69; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:rows` | — | — | có | Lua/compat/image_cv.lua:78 → Lua/compat/image_cv.c:73 | tests/compat/image.lua:26 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:scharr` | có | có | có | Lua/compat/image_cv.lua:152 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:set` | — | có NEW | có | Lua/compat/image_cv_more.lua:74 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:28; tests/compat/observed_cv_brisk.lua:30; tests/compat/observed_cv_feat.lua:103; tests/compat/observed_cv_feat2.lua:27 | PC đạt (11 bài) | không | TEST-PASS |  |
| `cv.mat:set_to` | có | có | có | Lua/compat/image_cv.lua:103 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:1195; tests/compat/observed_mask.lua:8; tests/compat/image.lua:24 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:shape` | có | có | có | Lua/compat/image_cv.lua:529 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.mat:size` | có | có | có | Lua/compat/image_cv.lua:160 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:11; tests/compat/observed_cv_brisk.lua:12; tests/compat/observed_cv_feat.lua:170; tests/compat/observed_cv_feat2.lua:10 | PC đạt (10 bài) | không | TEST-PASS |  |
| `cv.mat:sobel` | có | có | có | Lua/compat/image_cv.lua:147 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:split` | có | có | có | Lua/compat/image_cv.lua:197 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/image.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:subtract` | có | có | có | Lua/compat/image_cv.lua:418 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:sum` | có | có | có | Lua/compat/image_cv.lua:217 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:1195; tests/compat/observed_n4screen.lua:68; tests/compat/observed_new1225.lua:48 | PC đạt (4 bài) | không | TEST-PASS |  |
| `cv.mat:threshold` | có | có | có | Lua/compat/image_cv.lua:123 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:155; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:to_image` | có | có | có | Lua/compat/image_cv.lua:74 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:5; tests/compat/observed_new1225.lua:46 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.mat:to_table` | — | — | có | Lua/compat/image_cv.lua:84 → Lua/compat/image_cv.c:22 | tests/compat/observed_tmpl2.lua:47 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.mat:transpose` | có | có | có | Lua/compat/image_cv.lua:182 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:type` | có | có | có | Lua/compat/image_cv.lua:8 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_more.lua:26; tests/compat/observed_cvn.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.mat:warp_affine` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:185; tests/compat/observed_cvn.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.mat:warp_perspective` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:83 | tests/compat/observed_cvn.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

## cv.vision.background

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.background:apply` | — | có NEW | có | Lua/compat/image_cv_video.lua:121 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_video.lua:155 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.background:get_background_image` | — | có NEW | có | Lua/compat/image_cv_video.lua:126 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_video.lua:150 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.background:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_video.lua:164 | PC đạt (1 bài) | không | TEST-PASS |  |

## cv.vision.capture

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.capture:get` | — | có NEW | có | Lua/compat/image_cv_video.lua:243 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:43; tests/compat/observed_cv_video.lua:191 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.capture:read` | — | có NEW | có | Lua/compat/image_cv_video.lua:236 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:46; tests/compat/observed_cv_video.lua:197 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.capture:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:52; tests/compat/observed_cv_video.lua:200 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.capture:set` | — | có NEW | có | Lua/compat/image_cv_video.lua:165 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:50; tests/compat/observed_cv_video.lua:194 | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.cascade

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.cascade:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:80; tests/compat/observed_cv_obj.lua:103 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.cascade:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:81; tests/compat/observed_cv_obj.lua:116 | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.detector:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:142 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.detector:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:161 | PC đạt (1 bài) | không | TEST-PASS |  |

## cv.vision.feature

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.feature:compute` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:55 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:47; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.vision.feature:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:100; tests/compat/observed_cv_feat2.lua:46; tests/compat/observed_cv_sift.lua:45 | PC đạt (5 bài) | không | TEST-PASS |  |
| `cv.vision.feature:detect_and_compute` | — | có NEW | có | Lua/compat/image.lua:277 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:39; tests/compat/observed_cv_brisk.lua:106; tests/compat/observed_cv_feat2.lua:113; tests/compat/observed_cv_sift.lua:45 | PC đạt (7 bài) | không | TEST-PASS |  |
| `cv.vision.feature:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_akaze.lua:95; tests/compat/observed_cv_brisk.lua:48; tests/compat/observed_cv_feat2.lua:47; tests/compat/observed_cv_sift.lua:46 | PC đạt (5 bài) | không | TEST-PASS |  |

## cv.vision.hog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.hog:compute` | — | có NEW | có | Lua/compat/image_cv_obj.lua:338 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.hog:detect_multi_scale` | — | có NEW | có | Lua/compat/image_cv_obj.lua:261 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.hog:release` | — | có NEW | có | Lua/compat/image_cv_obj.lua:35 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_hog.lua:59 | PC đạt (1 bài) | không | TEST-PASS |  |

## cv.vision.matcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.matcher:knn_match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:76 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:100; tests/compat/observed_tmpl2.lua:39 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.matcher:match` | — | có NEW | có | Lua/compat/image_cv_feat.lua:75 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_brisk.lua:111; tests/compat/observed_cv_feat.lua:100; tests/compat/observed_cv_feat2.lua:114 | PC đạt (3 bài) | không | TEST-PASS |  |
| `cv.vision.matcher:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:128; tests/compat/observed_cv_feat2.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |

## cv.vision.qr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.qr:decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:162 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:177 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.qr:detect` | — | có NEW | có | Lua/compat/image_cv_feat.lua:137 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:174 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.qr:detect_and_decode` | — | có NEW | có | Lua/compat/image_cv_feat.lua:163 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:174 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cv.vision.qr:release` | — | có NEW | có | Lua/compat/image_cv_feat.lua:44 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_feat.lua:190 | PC đạt (1 bài) | không | TEST-PASS |  |

## cv.vision.writer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.vision.writer:release` | — | có NEW | có | Lua/compat/image_cv_video.lua:49 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:179 | PC đạt (2 bài) | không | TEST-PASS |  |
| `cv.vision.writer:write` | — | có NEW | có | Lua/compat/image_cv_video.lua:168 → Lua/compat/image_cv.c:83 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:183 | PC đạt (2 bài) | không | TEST-PASS |  |

## detect_rectangles_request_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `detect_rectangles_request_object:destroy` | có | có | có | Lua/compat/image.lua:102 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:is` | có | có | có | Lua/compat/image.lua:103 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:is_done` | có | có | có | Lua/compat/image.lua:100 → Lua/compat/image.lua:99 | tests/compat/observed_n4ml_async.lua:4 | PC đạt (1 bài) | không | TEST-PASS |  |
| `detect_rectangles_request_object:results` | có | có | có | Lua/compat/image.lua:101 → Lua/compat/image.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## directory metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `directory metatable:close` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/handbook/origpath.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |
| `directory metatable:next` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/handbook/origpath.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |

## image_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `image_object:__gc` | — | — | có | iOS/AutoBridge.c:4255 | tests/compat/image.lua:41 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `image_object:__tostring` | có | có | có | iOS/AutoBridge.c:4352 | tests/compat/observed_pix2.lua:38; tests/compat/image.lua:41 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image_object:apple_ocr` | có | có | có | Lua/compat/image.lua:110 → Lua/compat/image.lua:108 | tests/compat/observed_n4ml_async.lua:4; tests/device/image_check.lua:24 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:apple_register_translation` | có | có | có | Lua/compat/image.lua:163 → iOS/AutoBridge.c:4069 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:42 | PC: từ chối: translation: ảnh rỗng; iPhone đạt | không | UNVERIFIED |  |
| `image_object:binarization` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4069 | tests/compat/image_observed.lua:104; tests/compat/observed_pix2.lua:38 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image_object:binarize` | có | có | có | Lua/compat/image.lua:35 → iOS/AutoBridge.c:4296 | tests/compat/image_observed.lua:104; tests/compat/observed_n4screen.lua:74; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:binaryzation` | có | có | có | Lua/compat/image.lua:32 → iOS/AutoBridge.c:4069 | tests/compat/image_observed.lua:103; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38; tests/compat/image.lua:15; tests/device/image_check.lua:55 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:color_of_point` = `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4185 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5 | PC đạt (21 bài) | không | TEST-PASS |  |
| `image_object:compare` | — | — | có | iOS/AutoBridge.c:4114 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: image: kích thước khác nhau | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `image_object:copy` | có | có | có | iOS/AutoBridge.c:4126 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:1000; tests/compat/observed_cvn.lua:1058; tests/compat/observed_n4screen.lua:17 | PC đạt (13 bài) | không | TEST-PASS |  |
| `image_object:crop` | có | có | có | iOS/AutoBridge.c:4082 | tests/compat/image_observed.lua:22; tests/compat/observed_cs.lua:164; tests/compat/observed_cvn.lua:1058; tests/compat/observed_tmpl2.lua:7; tests/device/image_check.lua:51 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:cv_binarization` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_binarization_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_binaryzation` = `image_object:cv_binarize` | có | có | có | Lua/compat/image.lua:39 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:29; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_binaryzation_copy` = `image_object:cv_binarize_copy` | có | có | có | Lua/compat/image.lua:40 → iOS/AutoBridge.c:7573 | tests/compat/image_observed.lua:108; tests/compat/observed_cvn.lua:1059; tests/compat/observed_pix2.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_compare_image` | có | có | có | Lua/compat/image.lua:311 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:1046; tests/compat/observed_cvn.lua:10; tests/handbook/regress58.lua:24; tests/handbook/regress61.lua:55 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_detect_templates` | có | có | có | Lua/compat/image.lua:269 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:757; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_tmpl2.lua:23 | PC đạt (7 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image` | có | có | có | Lua/compat/image.lua:209 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/compat/observed_speed2.lua:28 | PC đạt (7 bài) | không | TEST-PASS |  |
| `image_object:cv_find_image_old` | có | có | có | Lua/compat/image.lua:254 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_find_polygon` | có | có | có | Lua/compat/image.lua:329 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:712; tests/compat/observed_pix2.lua:38; tests/compat/image.lua:29 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_find_shapes` | có | có | có | Lua/compat/image.lua:316 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:1044; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook/regress58.lua:26 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_tmpl2.lua:67; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `image_object:cv_resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111 | PC đạt (1 bài) | không | TEST-PASS |  |
| `image_object:cv_to_mat` | có | có | có | Lua/compat/image.lua:250 → iOS/AutoBridge.c:4069 | tests/compat/observed_cvn.lua:1064; tests/compat/observed_mask.lua:3; tests/compat/observed_n4ml_options.lua:125; tests/compat/observed_n4screen.lua:68 | PC đạt (5 bài) | không | TEST-PASS |  |
| `image_object:cv_to_shapes` | có | có | có | Lua/compat/image.lua:310 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:1043; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:39; tests/handbook/shapes.lua:8; tests/device/image_check.lua:66 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:destroy` | có | có | có | iOS/AutoBridge.c:4255 | tests/compat/image_observed.lua:120; tests/compat/observed_cv_h264.lua:34; tests/compat/observed_cv_video.lua:139; tests/compat/observed_n4screen.lua:90 | PC đạt (10 bài) | không | TEST-PASS |  |
| `image_object:detect_rectangles` | có | có | có | Lua/compat/image.lua:161 → Lua/compat/image.lua:104 | tests/compat/observed_n4ml_async.lua:4; tests/compat/observed_names1226.lua:9; tests/device/image_check.lua:41 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:dm_find_str` | có | có | có | Lua/compat/image.lua:186 → iOS/AutoBridge.c:4487 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image_object:dm_ocr` | có | có | có | Lua/compat/image.lua:185 → iOS/AutoBridge.c:4535 | tests/compat/observed_cs.lua:1001; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:58; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (4 bài); iPhone đạt | không | MISMATCH | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:draw_image` | có | có | có | iOS/AutoBridge.c:4226 | tests/compat/image_observed.lua:100; tests/compat/observed_cs.lua:165; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:7; tests/device/image_check.lua:23 | PC đạt (10 bài); iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:find_color` | có | có | có | iOS/AutoBridge.c:4606 | tests/compat/image_observed.lua:135; tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:22; tests/device/image_check.lua:20 | PC đạt (10 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:find_image` | có | có | có | Lua/compat/image.lua:217 → iOS/AutoBridge.c:4069 | tests/compat/observed_cs.lua:15; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:30; tests/device/input_check.lua:45 | PC đạt (8 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:get_color` | có | có | có | iOS/AutoBridge.c:4185 | tests/compat/image_observed.lua:110; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:1056; tests/compat/observed_mask.lua:5; tests/device/api_check.lua:26 | PC đạt (21 bài); iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:height` | có | có | có | iOS/AutoBridge.c:4068 | tests/compat/observed_pix2.lua:25; tests/compat/image.lua:28; tests/handbook (C); tests/device/image_check.lua:20 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4607 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:is_colors` = `image_object:is_color` | có | có | có | iOS/AutoBridge.c:4607 | tests/compat/image_observed.lua:125; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:35; tests/compat/observed_pix2.lua:38 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:is_destroyed` | có | có | có | Lua/compat/image.c:45 | tests/compat/image_observed.lua:120; tests/compat/observed_pix2.lua:25; tests/compat/image.lua:10; tests/handbook/regress59.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:jpeg_data` | có | có | có | Lua/compat/image.lua:49 → Lua/compat/image_cv.c:83 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/device/image_check.lua:15 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:merge` | — | — | có | iOS/AutoBridge.c:4173 | tests/compat/observed_pix2.lua:38 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:309 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:44 | PC: từ chối: chỉ có trên iOS (Core Graphics); iPhone đạt | không | UNVERIFIED |  |
| `image_object:new_uiimage` = `image_object:new_cgimage` | có | có | có | Lua/compat/image.c:309 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:45 | PC: từ chối: chỉ có trên iOS (Core Graphics); iPhone đạt | không | UNVERIFIED |  |
| `image_object:ocr_text` | có | có | có | Lua/compat/image.lua:109 → iOS/AutoBridge.c:4069 | tests/compat/observed_n4ml_async.lua:4; tests/device/image_check.lua:27 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:paddle_ocr` | có | có | có | Lua/compat/image.lua:234 → iOS/AutoBridge.c:4069 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:27 | PC: chỉ kiểm lỗi; iPhone đạt | không | UNVERIFIED |  |
| `image_object:pixel` | — | — | có | iOS/AutoBridge.c:4074 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/handbook/regress59.lua:26; tests/handbook/regress60.lua:13 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `image_object:png` | — | — | có | iOS/AutoBridge.c:4034 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: image: mã hoá PNG thất bại | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `image_object:png_data` = `image_object:png` | có | có | có | iOS/AutoBridge.c:4034 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:13 | PC: từ chối: image: mã hoá PNG thất bại; iPhone đạt | không | TEST-PASS |  |
| `image_object:qr_decode` | có | có | có | Lua/compat/image.lua:144 → iOS/AutoBridge.c:4069 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/device/image_check.lua:40 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:qr_scan` | có | có | có | Lua/compat/image.lua:141 → Lua/compat/image_cv.c:83 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_cvn.lua:10; tests/compat/observed_pix2.lua:38; tests/device/image_check.lua:40 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:replace_color` | có | có | có | iOS/AutoBridge.c:4209 | tests/compat/image_observed.lua:87; tests/compat/observed_cvn.lua:1060; tests/compat/observed_n4screen.lua:30; tests/compat/observed_pix2.lua:38; tests/device/image_check.lua:15 | PC đạt (8 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:resize` | có | có | có | Lua/compat/image.lua:44 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (9 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:resize_copy` | có | có | có | Lua/compat/image.lua:43 → Lua/compat/image.c:213 | tests/compat/image_observed.lua:111; tests/compat/observed_pix2.lua:25; tests/compat/observed_speed2.lua:12; tests/compat/observed_tmpl2.lua:67 | PC đạt (9 bài) | không | MISMATCH | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7559 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_album_safe` = `image_object:save_to_album` | có | có | có | iOS/AutoBridge.c:7559 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: save_to_album: chỉ có trên iOS (PhotoKit) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `image_object:save_to_jpeg_file` | có | có | có | Lua/compat/image.lua:50 → Lua/compat/image_cv.c:83 | tests/compat/observed_pix2.lua:38; tests/handbook (C); tests/device/image_check.lua:15 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:save_to_png_file` | có | có | có | iOS/AutoBridge.c:4594 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:26 | PC: từ chối: image: mã hoá PNG thất bại; iPhone đạt | không | MISMATCH | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `image_object:set_color` | có | có | có | iOS/AutoBridge.c:4199 | tests/compat/image_observed.lua:104; tests/compat/observed_cs.lua:10; tests/compat/observed_cv_akaze.lua:20; tests/compat/observed_cv_brisk.lua:22; tests/device/image_check.lua:12 | PC đạt (33 bài); iPhone đạt | không | MISMATCH | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) |
| `image_object:set_pixel` | — | — | có | iOS/AutoBridge.c:4117 | tests/handbook/regress59.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `image_object:size` | có | có | có | iOS/AutoBridge.c:4063 | tests/compat/image_observed.lua:16; tests/compat/observed_cs.lua:11; tests/compat/observed_cvn.lua:9; tests/compat/observed_mask.lua:5 | PC đạt (17 bài) | không | TEST-PASS |  |
| `image_object:tess_ocr` | có | có | có | Lua/compat/image.lua:110 → Lua/compat/image.lua:108 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:36 | PC: từ chối: vocr.ocr_image: ảnh rỗng; iPhone đạt | không | UNVERIFIED |  |
| `image_object:to_matrix` | có | có | có | Lua/compat/image.c:107 | tests/compat/observed_cs.lua:536; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:turn_left` | có | có | có | iOS/AutoBridge.c:4274 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:12 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:turn_right` | có | có | có | iOS/AutoBridge.c:4275 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13; tests/device/image_check.lua:55 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4276 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:turn_upsidedown` = `image_object:turn_upondown` | có | có | có | iOS/AutoBridge.c:4276 | tests/compat/image_observed.lua:84; tests/compat/observed_n4screen.lua:17; tests/compat/observed_pix2.lua:38; tests/compat/observed_speed2.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image_object:width` | có | có | có | iOS/AutoBridge.c:4067 | tests/compat/observed_pix2.lua:25; tests/compat/image.lua:16; tests/handbook (C); tests/device/image_check.lua:12 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |

## lock metatable

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lock metatable:free` | có | có | có | Lua/compat/std_libs.c | tests/device/ffi_check.lua:16 | iPhone đạt | không | TEST-PASS |  |

## matrix_dict_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `matrix_dict_object:add_with_dict` | có | có | có | Lua/compat/image.lua:179 → Lua/compat/image_cv.c:83 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `matrix_dict_object:add_with_file` | có | có | có | Lua/compat/image.lua:180 → iOS/AutoBridge.c:2869 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `matrix_dict_object:add_with_string` | có | có | có | iOS/AutoBridge.c:4404 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | TEST-PASS |  |
| `matrix_dict_object:copy` | có | có | có | Lua/compat/image.lua:44 → iOS/AutoBridge.c:4386 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:89 | PC đạt (3 bài) | không | TEST-PASS |  |
| `matrix_dict_object:count` = `matrix_dict_object:size` | — | — | có | iOS/AutoBridge.c:4410 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `matrix_dict_object:dump` | có | có | có | Lua/compat/image.lua:177 → Lua/compat/image_cv.c:83 | tests/compat/observed_cs.lua:8; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:53 | PC đạt (3 bài) | không | TEST-PASS |  |
| `matrix_dict_object:line` | — | — | có | iOS/AutoBridge.c:4412 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `matrix_dict_object:remove` | có | có | có | Lua/compat/image.lua:171 → iOS/AutoBridge.c:4409 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | TEST-PASS |  |
| `matrix_dict_object:size` | có | có | có | iOS/AutoBridge.c:4410 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/observed_n4screen.lua:55 | PC đạt (3 bài) | không | TEST-PASS |  |
| `matrix_dict_object:word` | — | — | có | iOS/AutoBridge.c:4422 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## moc.zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `moc.zip:add` | — | — | có | iOS/AutoBridge.c:6606 | tests/handbook/regress58.lua:38; tests/handbook/regress59.lua:31 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `moc.zip:close` | — | — | có | iOS/AutoBridge.c:6842 | tests/handbook/regress58.lua:38; tests/handbook/regress59.lua:31 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `moc.zip:name` | — | — | có | iOS/AutoBridge.c:6584 | tests/handbook/regress59.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## ncnn.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ncnn.decoder:decode` | — | — | có | Lua/compat/image_ncnn.lua:109 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## ncnn.mat

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ncnn.mat:add` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:argmax` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:22 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:bytes` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:clamp` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:28 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:clone` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:copy_from_bytes` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:dims` | — | — | có | Lua/compat/image_ncnn.lua:39 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:div` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:dot` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:fill` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:31 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:flatten` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30; tests/compat/observed_pix2.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:gather` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:get` | — | — | có | Lua/compat/image_ncnn.lua:42 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:20 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:is_released` | — | — | có | Lua/compat/image_ncnn.lua:148 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:max` | — | — | có | Lua/compat/image_ncnn.lua:45 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:mean` | — | — | có | Lua/compat/image_ncnn.lua:45 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:min` | — | — | có | Lua/compat/image_ncnn.lua:45 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:mul` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:normalize` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:rank` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:release` | — | — | có | Lua/compat/image_ncnn.lua:148 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:34 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:reshape` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:select` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:set` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:85 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:shape` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:size` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:slice` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:30 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:softmax` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:sort` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:squeeze` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:sub` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:32 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:sum` | — | — | có | Lua/compat/image_ncnn.lua:45 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:to` | — | — | có | Lua/compat/image_ncnn.lua:27 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:24 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:to_table` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:5; tests/compat/observed_pix2.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:topk` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:27 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:transpose` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:25 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:type` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:15; tests/compat/observed_pix2.lua:21 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ncnn.mat:unsqueeze` | — | — | có | Lua/compat/image_ncnn.lua:32 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:29 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.decoder

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.decoder:decode` | — | — | có | Lua/handbook/coreml.lua:319 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.decoder:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.decoder:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.decoder:task` | — | — | có | Lua/handbook/coreml.lua:247 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## onnxruntime.map

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.map:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.map:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.map:keys` | — | — | có | Lua/handbook/coreml.lua:982 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:59 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.map:pairs` | — | — | có | Lua/handbook/coreml.lua:255 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.map:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.map:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:59 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.sequence

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sequence:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sequence:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sequence:items` | — | — | có | Lua/handbook/coreml.lua:794 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sequence:length` | — | — | có | Lua/handbook/coreml.lua:673 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:58; tests/device/ffi_check.lua:33 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `onnxruntime.sequence:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sequence:type` | — | — | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:58 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.sparse_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.sparse_tensor:dense_shape` | — | — | có | Lua/handbook/coreml.lua:966 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:format` | — | — | có | Lua/handbook/coreml.lua:5 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61; tests/device/api_check.lua:52 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Input is not of type sequence or map. | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.sparse_tensor:indices` | — | — | có | Lua/handbook/coreml.lua:404 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:to_dense` | — | — | có | Lua/handbook/coreml.lua:968 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `onnxruntime.sparse_tensor:values` | — | — | có | Lua/handbook/coreml.lua:468 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tensor:bytes` | — | — | có | Lua/handbook/coreml.lua:903 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: string tensor does not support bytes() | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tensor:clone` | — | — | có | Lua/handbook/coreml.lua:451 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:29; tests/handbook/tokenizer.lua:56 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:select` | — | — | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:shape` | — | — | có | Lua/handbook/coreml.lua:878 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:size` | — | — | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:slice` | — | — | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:to` | — | — | có | Lua/handbook/coreml.lua:446 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:to_table` | — | — | có | Lua/handbook/coreml.lua:451 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:transpose` | — | — | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tensor:type` | — | — | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:56 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.tracker:close` | — | — | có | Lua/handbook/coreml.lua:384 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tracker:is_closed` | — | — | có | Lua/handbook/coreml.lua:388 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tracker:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tracker:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.tracker:state` | — | — | có | Lua/handbook/coreml.lua:383 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime.tracker:update` | — | — | có | Lua/handbook/coreml.lua:372 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:30; tests/compat/observed_yolo.lua:11 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime.value

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime.value:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.value:has_value` | — | — | có | Lua/handbook/coreml.lua:932 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:60 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `onnxruntime.value:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime.value:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## onnxruntime_tensor

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `onnxruntime_tensor:add` | — | — | có | Lua/handbook/coreml.lua:462 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:argmax` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:bytes` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:216 | tests/handbook/tokenizer.lua:52 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clamp` | — | — | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13; tests/handbook/regress59.lua:22 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:clone` | — | — | có | Lua/handbook/coreml.lua:451 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:copy_from_bytes` | — | — | có | Lua/handbook/coreml.lua:903 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:fill` | — | — | có | Lua/handbook/coreml.lua:112 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:24; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:get` | — | — | có | Lua/handbook/coreml.lua:442 → iOS/TensorCore.h:781 | tests/handbook/regress58.lua:13; tests/handbook/regress59.lua:22; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:is_released` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:matmul` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `onnxruntime_tensor:max` | — | — | có | Lua/handbook/coreml.lua:169 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:min` | — | — | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:mul` | — | — | có | Lua/handbook/coreml.lua:462 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:23 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:rank` | — | — | có | Lua/handbook/coreml.lua:439 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:release` | — | — | có | Lua/handbook/coreml.lua:324 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:18 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:reshape` | — | — | có | Lua/handbook/coreml.lua:899 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:176; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:set` | — | — | có | Lua/handbook/coreml.lua:45 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:51 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:shape` | — | — | có | Lua/handbook/coreml.lua:878 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/handbook/tokenizer.lua:54 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:size` | — | — | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:17; tests/handbook/regress57.lua:13; tests/handbook/tokenizer.lua:51 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:slice` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:285 | tests/handbook/tokenizer.lua:50 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sort` | — | — | có | Lua/handbook/coreml.lua:469 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:51 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:sum` | — | — | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:17 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to` | — | — | có | Lua/handbook/coreml.lua:446 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:25; tests/handbook/tokenizer.lua:52 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_cv_mat` | — | — | có | Lua/handbook/coreml.lua:470 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:to_table` | — | — | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:232 | tests/compat/observed_cs.lua:613; tests/compat/observed_n4ml.lua:168; tests/compat/observed_n4ml_options.lua:121; tests/handbook/regress56.lua:7 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:topk` | — | — | có | Lua/handbook/coreml.lua:903 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:22; tests/handbook/tokenizer.lua:50 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `onnxruntime_tensor:type` | — | — | có | Lua/handbook/coreml.lua:437 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:23; tests/handbook/regress56.lua:23; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## paddle_ocr_context

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_ocr_context:destroy` | có | có | — |  |  |  | không | MISSING | chưa có |
| `paddle_ocr_context:predict` | có | có | — |  |  |  | không | MISSING | chưa có |

## paddle_yolov3_object_detector

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `paddle_yolov3_object_detector:destroy` | có | có | — |  |  |  | không | MISSING | chưa có |
| `paddle_yolov3_object_detector:predict` | có | có | — |  |  |  | không | MISSING | chưa có |

## poscall{class}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `poscall{class}:__call` | có | có | có | Lua/compat/ts.c:56 | tests/compat/observed_cvn.lua:1061; tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40; tests/compat/ts_values.lua | PC đạt (4 bài) | không | TEST-PASS |  |

## pos{method}

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pos{method}:__add` | có | có | có | Lua/compat/ts.c:102 | tests/compat/ts_screen.lua:249; tests/compat/ts_values.lua | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos{method}:__concat` | có | có | có | Lua/compat/ts.c:119 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos{method}:__le` | — | — | có | Lua/compat/ts.c:121 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:__len` | có | có | có | Lua/compat/ts.c:122 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos{method}:__lt` | có | có | có | Lua/compat/ts.c:120 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos{method}:__mod` | có | có | có | Lua/compat/ts.c:113 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos{method}:__newindex` | có | có | có | Lua/compat/ts.c:93 | tests/compat/observed_cvn.lua:1061; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos{method}:__pow` | có | có | có | Lua/compat/ts.c:118 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos{method}:__tostring` | có | có | có | Lua/compat/ts.c:100 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `pos{method}:angle_between` | — | — | có | Lua/compat/ts.c:67 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS (riêng XtouchPR) |  |
| `pos{method}:cmpColor` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:cmp_color` | — | — | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:compare_color` | — | — | có | Lua/compat/ts.c:74 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `pos{method}:dbclick` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:distance_between` | — | — | có | Lua/compat/ts.c:68 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:double_click` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:polar_projection` | — | — | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:touchMoveTo` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `pos{method}:touch_move_to` | — | — | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `pos{method}:unpack` | — | — | có | Lua/compat/ts.c:62 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |

## proxy_session_object

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `proxy_session_object:cookies_for_url` = `http.cookies_for_url` | có | có | có | Lua/compat/net.lua:77 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:copy` = `http.copy` | có | có | có | Lua/handbook/handbook.lua:334 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:copy_stream` = `http.copy_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:delete` = `http.delete` | có | có | có | Lua/handbook/handbook.lua:1665 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:delete_cookies_for_url` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:delete_stream` = `http.delete_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:form_urlencoded_to_table` = `http.form_urlencoded_to_table` | có | có | có | Lua/compat/net.lua:77 → Lua/compat/net.lua:75 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:get` = `http.get` | có | có | có | Lua/handbook/handbook.lua:939 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:get_stream` = `http.get_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:head` = `http.head` | có | có | có | Lua/handbook/handbook.lua:15 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:head_stream` = `http.head_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:lock` = `http.lock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:lock_stream` = `http.lock_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:mkcol` = `http.mkcol` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:mkcol_stream` = `http.mkcol_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:move` = `http.move` | có | có | có | Lua/handbook/handbook.lua:335 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:move_stream` = `http.move_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:options` = `http.options` | có | có | có | Lua/handbook/handbook.lua:114 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:options_stream` = `http.options_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:patch` = `http.patch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:patch_stream` = `http.patch_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:post` = `http.post` | có | có | có | Lua/handbook/handbook.lua:942 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:post_stream` = `http.post_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:propfind` = `http.propfind` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:propfind_stream` = `http.propfind_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:proppatch` = `http.proppatch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:proppatch_stream` = `http.proppatch_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:put` = `http.put` | có | có | có | Lua/handbook/handbook.lua:120 → Lua/handbook/handbook.lua:911 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:put_stream` = `http.put_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:request` = `http.request` | có | có | có | Lua/compat/net.lua:78 → iOS/AutoBridge.c:3663 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:request_stream` = `http.request_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:table_to_form_urlencoded` = `http.table_to_form_urlencoded` | có | có | có | Lua/handbook/handbook.lua:1004 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:trace` = `http.trace` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `proxy_session_object:trace_stream` = `http.trace_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proxy_session_object:unlock` = `http.unlock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `proxy_session_object:unlock_stream` = `http.unlock_stream` | có | có | có | Lua/compat/net.lua:83 → Lua/compat/net.lua:75 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## regex_t

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `regex_t:__tostring` | có | có | có | third_party/lunix/src/unix.c:9238 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## simulated_location.session

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `simulated_location.session:append` | — | — | có | Lua/compat/system_sim.c:98 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: simulated_location: this build is not signed with the entitlement com.apple.locationd.simulation, iOS ignores simulated | không | DEVICE-TEST-PENDING (riêng XtouchPR) | cần bài kiểm trên máy |
| `simulated_location.session:append_route` | — | — | có | Lua/compat/system_sim.c:161 | tests/compat/observed_sysmods.lua:179 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `simulated_location.session:close` | — | — | có | Lua/compat/system_sim.c:103 | tests/compat/observed_sysmods.lua:169 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `simulated_location.session:playback` | — | — | có | Lua/compat/system_sim.c:112 | tests/compat/observed_sysmods.lua:159 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `simulated_location.session:reset` | — | — | có | Lua/compat/system_sim.c:99 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `simulated_location.session:set` | — | — | có | Lua/compat/system_sim.c:97 | tests/compat/observed_sysmods.lua:157 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `simulated_location.session:start` | — | — | có | Lua/compat/system_sim.c:100 | tests/compat/observed_sysmods.lua:157; tests/device/net_check.lua:41 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `simulated_location.session:stop` | — | — | có | Lua/compat/system_sim.c:101 | tests/compat/observed_sysmods.lua:157; tests/device/net_check.lua:41 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |

## struct sockaddr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `struct sockaddr:__tostring` | có | có | — |  |  |  | không | MISSING | chưa có |

## uimatcher

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `uimatcher:__len` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:__tostring` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `uimatcher:destroy` | có | có | có | Lua/compat/image.c:51 | tests/compat/observed_n4screen.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `uimatcher:is_destroyed` | có | có | có | Lua/compat/image.c:94 | tests/compat/observed_n4screen.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `uimatcher:match` | có | có | có | Lua/compat/image.c:83 → iOS/AutoBridge.c:3883 | tests/compat/observed_n4screen.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |

## xxtouch.hardware_gamepad

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_gamepad:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:166 → Lua/compat/input_devices.lua:165 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:down` | — | có NEW | có | Lua/compat/input_devices.lua:143 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24; tests/compat/input.lua:100 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_gamepad:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:164 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:163 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:press` | — | — | có | Lua/compat/input_devices.lua:145 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `xxtouch.hardware_gamepad:reset` | — | có NEW | có | Lua/compat/input_devices.lua:162 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_gamepad:set_dpad` | — | có NEW | có | Lua/compat/input_devices.lua:160 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_gamepad:set_stick` | — | có NEW | có | Lua/compat/input_devices.lua:152 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:25; tests/compat/input.lua:99 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_gamepad:up` | — | có NEW | có | Lua/compat/input_devices.lua:144 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:24 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |

## xxtouch.hardware_keyboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_keyboard:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:85 → Lua/compat/input_devices.lua:84 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:94 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:down` | — | có NEW | có | Lua/compat/input_devices.lua:62 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_keyboard:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:83 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:82 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_keyboard:press` | — | — | có | Lua/compat/input_devices.lua:64 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `xxtouch.hardware_keyboard:send_text` | — | — | có | Lua/compat/input_devices.lua:73 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:92 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `xxtouch.hardware_keyboard:up` | — | có NEW | có | Lua/compat/input_devices.lua:63 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:18; tests/compat/input.lua:91 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |

## xxtouch.hardware_mouse

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xxtouch.hardware_mouse:click` | — | — | có | Lua/compat/input_devices.lua:117 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS (riêng XtouchPR) |  |
| `xxtouch.hardware_mouse:disconnect` | — | có NEW | có | Lua/compat/input_devices.lua:127 → Lua/compat/input_devices.lua:126 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22; tests/compat/input.lua:98 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:down` | — | có NEW | có | Lua/compat/input_devices.lua:115 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_mouse:get_properties` | — | có NEW | có | Lua/compat/input_devices.lua:125 → Lua/compat/input_devices.lua:34 | tests/compat/observed_behav1225.lua:22; tests/compat/hb_input.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:is_connected` | — | có NEW | có | Lua/compat/input_devices.lua:124 → Lua/compat/input_devices.lua:15 | tests/compat/observed_behav1225.lua:21; tests/compat/hb_input.lua:22 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xxtouch.hardware_mouse:move` | — | có NEW | có | Lua/compat/input_devices.lua:113 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_mouse:scroll` | — | có NEW | có | Lua/compat/input_devices.lua:114 → Lua/compat/input_devices.lua:15 | tests/compat/input.lua:97 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |
| `xxtouch.hardware_mouse:up` | — | có NEW | có | Lua/compat/input_devices.lua:116 → Lua/compat/input_devices.lua:15 | tests/compat/hb_input.lua:21; tests/compat/input.lua:97 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch | TEST-PASS |  |

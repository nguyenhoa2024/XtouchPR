<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Biến toàn cục

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## (hàm toàn cục)

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `Block_release` | có | có | có | Lua/compat/ffi_system.c:185 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFAbsoluteTimeGetCurrent` | có | có | có | Lua/compat/ffi_apple.c:290 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:10; tests/device/ffi_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRelease` | có | có | có | Lua/compat/ffi_apple.c:291 | tests/ffi/runloop.lua:48; tests/device/ffi_check.lua:51 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopAddCommonMode` | có | có | có | Lua/compat/ffi_apple.c:217 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:8 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopAddObserver` | có | có | có | Lua/compat/ffi_apple.c:222 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopAddSource` | có | có | có | Lua/compat/ffi_apple.c:222 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `CFRunLoopAddTimer` | có | có | có | Lua/compat/ffi_apple.c:222 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:13; tests/device/ffi_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopContainsObserver` | có | có | có | Lua/compat/ffi_apple.c:224 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopContainsSource` | có | có | có | Lua/compat/ffi_apple.c:224 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `CFRunLoopContainsTimer` | có | có | có | Lua/compat/ffi_apple.c:224 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopGetCurrent` | có | có | có | Lua/compat/ffi_apple.c:212 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:4 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopGetMain` | có | có | có | Lua/compat/ffi_apple.c:213 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopGetNextTimerFireDate` | có | có | có | Lua/compat/ffi_apple.c:218 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopIsWaiting` | có | có | có | Lua/compat/ffi_apple.c:216 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverCreateWithHandler` | có | có | có | Lua/compat/ffi_apple.c:240 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverDoesRepeat` | có | có | có | Lua/compat/ffi_apple.c:285 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverGetActivities` | có | có | có | Lua/compat/ffi_apple.c:287 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverGetOrder` | có | có | có | Lua/compat/ffi_apple.c:288 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverInvalidate` | có | có | có | Lua/compat/ffi_apple.c:289 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopObserverIsValid` | có | có | có | Lua/compat/ffi_apple.c:286 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopPerformBlock` | có | có | có | Lua/compat/ffi_apple.c:269 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:25; tests/device/ffi_check.lua:30 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopRemoveObserver` | có | có | có | Lua/compat/ffi_apple.c:223 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopRemoveSource` | có | có | có | Lua/compat/ffi_apple.c:223 | tests/ffi/runloop.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `CFRunLoopRemoveTimer` | có | có | có | Lua/compat/ffi_apple.c:223 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopRun` | có | có | có | Lua/compat/ffi_apple.c:177 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopRunInMode` | có | có | có | Lua/compat/ffi_apple.c:178 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:16; tests/device/ffi_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopRunWithAutoreleasePool` | có | có | có | Lua/compat/ffi_apple.c:203 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopSourceCreate` | có | có | có | Lua/compat/ffi_apple.c:256 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `CFRunLoopStop` | có | có | có | Lua/compat/ffi_apple.c:214 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:25; tests/device/ffi_check.lua:30 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopTimerCreateWithHandler` | có | có | có | Lua/compat/ffi_apple.c:227 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:11; tests/device/ffi_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopTimerDoesRepeat` | có | có | có | Lua/compat/ffi_apple.c:278 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopTimerGetInterval` | có | có | có | Lua/compat/ffi_apple.c:280 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopTimerGetNextFireDate` | có | có | có | Lua/compat/ffi_apple.c:281 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopTimerGetOrder` | có | có | có | Lua/compat/ffi_apple.c:283 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopTimerInvalidate` | có | có | có | Lua/compat/ffi_apple.c:284 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:17; tests/device/ffi_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `CFRunLoopTimerIsValid` | có | có | có | Lua/compat/ffi_apple.c:279 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopTimerSetNextFireDate` | có | có | có | Lua/compat/ffi_apple.c:282 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `CFRunLoopWakeUp` | có | có | có | Lua/compat/ffi_apple.c:215 | tests/ffi/observed_ask_ffi.lua; tests/ffi/runloop.lua:33 | PC đạt (2 bài) | không | TEST-PASS |  |
| `DelAllPhoto` | có | có | có | Lua/compat/system.lua:452 → iOS/AutoBridge.c:3240 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `IOHIDEventAppendEvent` | có | có | có | Lua/compat/ffi_system.c:390 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:19; tests/device/ffi_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventCreateDigitizerEvent` | có | có | có | Lua/compat/ffi_system.c:362 | tests/ffi/observed_ask_ffi.lua:197; tests/ffi/hid.lua:13; tests/device/ffi_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventCreateDigitizerFingerEventWithQuality` | có | có | có | Lua/compat/ffi_system.c:372 | tests/ffi/observed_ask_ffi.lua:198; tests/ffi/hid.lua:15; tests/device/ffi_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventCreateKeyboardEvent` | có | có | có | Lua/compat/ffi_system.c:382 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:7; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetAttributeData` | có | có | có | Lua/compat/ffi_system.c:418 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetAttributeDataLength` | có | có | có | Lua/compat/ffi_system.c:416 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetAttributeDataPtr` | có | có | có | Lua/compat/ffi_system.c:417 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetChildren` | có | có | có | Lua/compat/ffi_system.c:408 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:19; tests/device/ffi_check.lua:54 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetEventFlags` | có | có | có | Lua/compat/ffi_system.c:394 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetFloatValue` | có | có | có | Lua/compat/ffi_system.c:402 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:14; tests/device/ffi_check.lua:54 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetFloatValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:403 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:25 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetIntegerValue` | có | có | có | Lua/compat/ffi_system.c:400 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:10; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetIntegerValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:401 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:27 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetParent` | có | có | có | Lua/compat/ffi_system.c:393 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventGetSenderID` | có | có | có | Lua/compat/ffi_system.c:396 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetTimeStamp` | có | có | có | Lua/compat/ffi_system.c:398 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29; tests/device/ffi_check.lua:54 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventGetType` | có | có | có | Lua/compat/ffi_system.c:392 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:8; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventRemoveEvent` | có | có | có | Lua/compat/ffi_system.c:391 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetAttributeData` | có | có | có | Lua/compat/ffi_system.c:426 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetEventFlags` | có | có | có | Lua/compat/ffi_system.c:395 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetFloatValue` | có | có | có | Lua/compat/ffi_system.c:406 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:25 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetFloatValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:407 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetIntegerValue` | có | có | có | Lua/compat/ffi_system.c:404 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:27; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventSetIntegerValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:405 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `IOHIDEventSetSenderID` | có | có | có | Lua/compat/ffi_system.c:397 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29; tests/device/ffi_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventSetTimeStamp` | có | có | có | Lua/compat/ffi_system.c:399 | tests/ffi/observed_ask_ffi.lua; tests/ffi/hid.lua:29; tests/device/ffi_check.lua:54 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `IOHIDEventSystemClientCreate` | có | có | có | Lua/compat/ffi_system.c:434 | tests/ffi/hid.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `IOHIDEventSystemClientDispatchEvent` | có | có | có | Lua/compat/ffi_system.c:435 | tests/ffi/hid.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `NSLog` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:90; tests/device/ffi_check.lua:75 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `XXTHomeDirectory` = `userPath` | có | có | có | Lua/compat/std.lua:460 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/compat/system.lua:39; tests/handbook (C); tests/device/ts_check.lua:8 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `XXT_RUNTIME_PREFERENCES_LOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_PREFERENCES_UNLOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_PREFERENCES_WRITE` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_SHARED_LOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_SHARED_UNLOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `addContactToAB` | có | có | có | Lua/compat/system.lua:453 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:86 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `addDmOcrDict` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/calls_misc.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `addDmOcrDictEx` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/calls_misc.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `addTSOcrDict` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/calls_misc.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `addTSOcrDictEx` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:117; tests/device/ts_check.lua:48 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `answer_call` | có | có | có | Lua/compat/system.lua:443 → Lua/compat/system.lua:441 | tests/compat/system.lua:40 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `appBundlePath` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:19 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `appDataPath` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `appIsRunning` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `appKill` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `appRun` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:76 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `appRunning` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92 | PC đạt (2 bài) | không | TEST-PASS |  |
| `assert` | có | có | có | Lua/lbaselib.c:438 | tests/compat/image_observed.lua:716; tests/compat/observed_1223.lua:12; tests/compat/observed_ask28.lua:18; tests/compat/observed_backends.lua:22; tests/device/ax_check.lua:20 | PC đạt (289 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `autoreleasepool` | có | có | có | Lua/compat/ffi_apple.c:473 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:23; tests/device/ffi_check.lua:47 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `autoreleasewrap` | có | có | có | Lua/compat/ffi_apple.c:481 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `batteryStatus` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:103; tests/device/ts_check.lua:15 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `bypass_jetsam` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: bypass_jetsam: the system keeps the limit of this process | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `catchTouchPoint` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ts_check.lua:58 | PC: từ chối: catchTouchPoint: touches of the user cannot be read; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `changeSpeed` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `checkScriptAuth` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `checkTable` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:130; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `clearAllPhotos` = `DelAllPhoto` | có | có | có | Lua/compat/system.lua:452 → iOS/AutoBridge.c:3240 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `clearCookies` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `clearIDFAV` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:34 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `clearKeyChain` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:35 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `clearPasteboard` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `clipText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `closeApp` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `closeLog` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | TEST-PASS |  |
| `cloudOcrInit` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `cloudOcrText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `cloudOcrTextEx` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `collectgarbage` | có | có | có | Lua/lbaselib.c:201 | tests/compat/observed_cv_h264.lua:61; tests/compat/observed_dc.lua:20; tests/compat/observed_jscore.lua:146; tests/compat/observed_known28.lua:14; tests/device/ffi_check.lua:72 | PC đạt (41 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `connectToWifi` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `copyText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `cpdistributed_messaging_center_register_callback` | có | có | có | tests/ffi/messages.c:47 | tests/ffi/calls_ffi.lua:13; tests/ffi/messages.lua:12; tests/device/ax_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `cpdistributed_messaging_center_run_server` | có | có | có | tests/ffi/messages.c:47 | tests/device/ax_check.lua:51 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `cpdistributed_messaging_center_run_server_on_current_thread` | có | có | có | tests/ffi/messages.c:47 | tests/ffi/calls_ffi.lua:13 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cpdistributed_messaging_center_send_message` | có | có | có | tests/ffi/messages.c:48 | tests/ffi/calls_ffi.lua:13 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `cpdistributed_messaging_center_send_message_and_receive_reply` | có | có | có | tests/ffi/messages.c:48 | tests/ffi/messages.lua:4; tests/device/ax_check.lua:52 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `cpdistributed_messaging_center_stop_server` | có | có | có | tests/ffi/messages.c:48 | tests/ffi/calls_ffi.lua:13; tests/device/ax_check.lua:52 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `crc32File` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `deepCopyTable` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `delFile` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:112; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `deviceIsAuth` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `deviceIsLock` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:102 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dialogInput` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:87 | PC đạt (1 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `dialogRet` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:87 | PC đạt (1 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `dispatch_after` | có | có | có | Lua/compat/ffi_apple.c:380 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:32; tests/ffi/runloop.lua:31; tests/device/ffi_check.lua:27 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dispatch_async` | có | có | có | Lua/compat/ffi_apple.c:378 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:21; tests/ffi/matrix_ready.lua:8; tests/device/ffi_check.lua:26 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dispatch_barrier_async` | có | có | có | Lua/compat/ffi_apple.c:379 | tests/ffi/observed_ask_ffi.lua; tests/ffi/matrix_ready.lua:8 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_barrier_sync` | có | có | có | Lua/compat/ffi_apple.c:406 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:56 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_get_current_queue` | có | có | có | Lua/compat/ffi_apple.c:315 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_get_global_queue` | có | có | có | Lua/compat/ffi_apple.c:314 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:7; tests/ffi/runloop.lua:31; tests/device/ffi_check.lua:19 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dispatch_get_main_queue` | có | có | có | Lua/compat/ffi_apple.c:313 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:7; tests/device/ffi_check.lua:19 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dispatch_get_work_queue` | có | có | có | Lua/compat/ffi_apple.c:317 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_queue_attr_make_initially_inactive` | có | có | có | Lua/compat/ffi_apple.c:340 | tests/ffi/observed_ask_ffi.lua; tests/ffi/matrix_ready.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_queue_attr_make_with_autorelease_frequency` | có | có | có | Lua/compat/ffi_apple.c:341 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:61 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_queue_attr_make_with_qos_class` | có | có | có | Lua/compat/ffi_apple.c:346 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:60 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_queue_create` | có | có | có | Lua/compat/ffi_apple.c:326 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:55; tests/ffi/matrix_ready.lua:7 | PC đạt (3 bài) | không | TEST-PASS |  |
| `dispatch_queue_create_with_target` | có | có | có | Lua/compat/ffi_apple.c:331 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:59 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dispatch_source_register_callback` | có | có | có | Lua/compat/ffi_apple.c:440 | tests/ffi/dispatch.lua:66; tests/device/sysmisc_check.lua:29 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dispatch_sync` | có | có | có | Lua/compat/ffi_apple.c:405 | tests/ffi/observed_ask_ffi.lua; tests/ffi/dispatch.lua:13; tests/device/ffi_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `dmFindText` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118 | PC đạt (1 bài) | không | TEST-PASS |  |
| `dmOcrText` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/calls_misc.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `dofile` | có | có | có | Lua/lbaselib.c:428 | tests/compat/observed_cy.lua:42; tests/apicover (C); tests/compat/lua53_chunks.lua:6; tests/ctlflow (C) | PC đạt (9 bài) | không | TEST-PASS |  |
| `doublePressHomeKey` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:183; tests/compat/ts_actions.lua:85 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `error` | có | có | có | Lua/lbaselib.c:114 | tests/run (C); tests/device/calls_check.lua:7 | PC đạt (1 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `f___check_script_bundle` | — | có NEW | có | Lua/compat/std.lua:446 → Lua/compat/std.lua:445 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `f___get_script_bundle_info` | — | có NEW | có | Lua/compat/std.lua:450 → Lua/compat/std.lua:445 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `f___is_can_run` | — | có NEW | có | Lua/compat/std.lua:456 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `fakeGPS` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `file_manager_copy` | có | có | có | Lua/compat/std.lua:235 → Lua/compat/std.c:105 | tests/compat/observed_files.lua:55; tests/compat/observed_refstd_file.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `file_manager_is_deletable` | có | có | có | Lua/compat/std.c:105 → Lua/compat/std_proc.c:512 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_executable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:105 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_readable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:105 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_writable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:105 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_mkdir_p` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:105 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_move` | có | có | có | Lua/compat/std.lua:235 → Lua/compat/std.c:105 | tests/compat/matrix_ready.lua:27 | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_remove` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:105 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_unzip` | có | có | có | Lua/compat/std.lua:236 → Lua/compat/std.c:105 | tests/compat/observed_files.lua:64; tests/compat/observed_refstd_file.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `file_manager_zip` | có | có | có | Lua/compat/std.lua:230 → Lua/compat/std.lua:51 | tests/compat/observed_files.lua:64; tests/compat/observed_refstd_file.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `findColor` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `findColorFuzzy` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `findColorInRegion` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `findColorInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:41 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `findImage` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageInRegion` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78; tests/device/ts_check.lua:47 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `findMultiColorInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:67; tests/compat/ts_screen.lua; tests/device/ts_check.lua:42 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `findMultiColorInRegionFuzzyByTable` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:63; tests/compat/ts_screen.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `findMultiColorInRegionFuzzyExt` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:69; tests/compat/ts_screen.lua; tests/device/ts_check.lua:43 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `fix_xxt_dirs_permissions` | có | có | có | Lua/compat/std.lua:375 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:74 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `fork_dostring` | có | có | có | Lua/compat/std.lua:384 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:51; tests/device/rootsys_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `frontAppBid` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ftpFileSize` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ftpGet` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ftpPut` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `getAppName` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ts_check.lua:19 | PC: từ chối: Failed to get App's localized name; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `getBacklightLevel` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:26 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getColor` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:133; tests/compat/ts_screen.lua; tests/device/ts_check.lua:37 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getColorRGB` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getDeviceID` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/observed_ask28.lua; tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:14 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getDeviceOrient` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua:19; tests/compat/matrix_global.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `getDeviceType` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:104; tests/device/ts_check.lua:13 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getInstalledApps` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:95; tests/device/ts_check.lua:19 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getMemoryInfo` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:16 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getNetIP` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/device/ts_check.lua:22 | bộ kiểm iPhone đạt | không | UNVERIFIED | hỏi một máy chủ bên ngoài: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `getNetTime` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/device/ts_check.lua:21 | bộ kiểm iPhone đạt | không | UNVERIFIED | hỏi một máy chủ bên ngoài: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `getOSType` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `getOSVer` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:13 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getProccess` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |
| `getProcess` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:96; tests/device/ts_check.lua:20 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getRndNum` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `getScreenColorBits` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106 | PC đạt (2 bài) | không | TEST-PASS |  |
| `getScreenResolution` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/observed_refstd_sys.lua; tests/compat/ts_actions.lua:106 | PC đạt (2 bài) | không | TEST-PASS |  |
| `getScreenSize` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:12 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getStrNum` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `getTSVer` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:13 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getUserApp` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:95; tests/device/ts_check.lua:19 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getVPNStatus` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:64; tests/device/ts_check.lua:17 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getVersion` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106 | PC đạt (2 bài) | không | TEST-PASS |  |
| `get_call_address` | có | có | có | Lua/compat/system.lua:444 → Lua/compat/system.lua:441 | tests/compat/observed_ask28.lua; tests/compat/system.lua:40; tests/handbook (C); tests/handbook-clang (C); tests/device/system_check.lua:52 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `get_elapsed_ms` | có | có | có | iOS/AutoBridge.c:7468 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/thread.lua:18; tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `get_environ` | có | có | có | Lua/compat/std_proc.c:486 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `get_exe_dir` | có | có | có | Lua/compat/std.lua:436 → Lua/compat/std_proc.c:568 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `get_exe_environ` = `get_environ` | có | có | có | Lua/compat/std_proc.c:486 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `get_exe_path` | có | có | có | Lua/compat/std_proc.c:568 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C); tests/device/root_check.lua:62 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `getmetatable` | có | có | có | Lua/lbaselib.c:126 | tests/compat/observed_backends.lua:17; tests/compat/observed_behav1225.lua:20; tests/compat/observed_behav2.lua; tests/compat/observed_behav3.lua; tests/device/ffi_check.lua:55 | PC đạt (108 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `hid_event_register_callback` | có | có | có | Lua/compat/ffi_system.c:474 | tests/ffi/hid.lua:42; tests/run (C); tests/device/ffi_check.lua:55 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `hid_recording` | có | có | có | Lua/compat/input.lua:312 → Lua/compat/input.c:113 | tests/compat/observed_ask28.lua; tests/compat/input.lua:76 | PC đạt (2 bài) | không | TEST-PASS |  |
| `hid_start_record` | có | có | có | Lua/compat/input.lua:311 → Lua/compat/input.c:113 | tests/compat/observed_n4touch.lua:170; tests/compat/calls_elements.lua:5; tests/compat/hb_input.lua:4; tests/compat/input.lua:5; tests/device/input_check.lua:94 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `hid_stop_record` | có | có | có | Lua/compat/input.lua:313 → Lua/compat/input.c:114 | tests/compat/observed_n4touch.lua:170; tests/compat/calls_elements.lua:5; tests/compat/hb_input.lua:4; tests/compat/input.lua:5; tests/device/input_check.lua:94 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `httpGet` | có | có | có | Lua/compat/net.lua:72 → Lua/compat/net.lua:69 | tests/compat_net/observed_n4net.lua:10; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:23; tests/extlibs/samples.lua:123; tests/device/net_check.lua:29 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `httpPost` | có | có | có | Lua/compat/net.lua:73 → Lua/compat/net.lua:69 | tests/compat_net/observed_n4net.lua:30; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:23; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `imageOperMerge` | có | có | có | Lua/compat/system.lua:445 → Lua/compat/system.lua:14 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/calls_check.lua:10 | PC: chỉ kiểm lỗi; iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `init` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:190; tests/compat/ts_actions.lua:57; tests/device/ts_check.lua:45 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `initLog` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | TEST-PASS |  |
| `inputStr` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:84 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `inputText` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:84 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `intToRgb` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `int_to_pointer` | có | có | có | Lua/compat/ffi.c:32 | tests/ffi/observed_ask_ffi.lua; tests/compat/ffi.lua:4; tests/compat/matrix_ts.lua; tests/ffi/blocks.lua:13; tests/device/ffi_check.lua:40 | PC đạt (11 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ipaInstall` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `ipaUninstall` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:76 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ipairs` | có | có | có | Lua/lbaselib.c:322 | tests/compat/image_observed.lua:108; tests/compat/observed_1223.lua:15; tests/compat/observed_audit1225.lua:10; tests/compat/observed_behav1225.lua:12; tests/device/api_check.lua:11 | PC đạt (233 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `isColor` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:62; tests/compat/ts_screen.lua; tests/device/ts_check.lua:37 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `isDay` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `isFileExist` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:112; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `isFrontApp` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/handbook (C); tests/handbook-clang (C); tests/device/ts_check.lua:65 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `jbroot` | có | có | có | Lua/handbook/handbook.lua:746 → Lua/handbook/handbook.lua:12 | tests/compat/std_new.lua:25; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `jsonDecode` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `jsonEncode` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:133; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `keepScreen` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:65; tests/compat/ts_screen.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `kill_all_children` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/calls_programs.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `launch_list` | — | — | có | Lua/compat/std.lua:394 → Lua/compat/std.lua:359 | tests/compat/system_root.lua:21; tests/device/rootsys_check.lua:13 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `launch_remove` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/system_root.lua:21; tests/device/rootsys_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `launch_start_lua_daemon` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/system_root.lua:25; tests/device/rootsys_check.lua:33 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `launch_stop_lua_daemon` | có | có | có | Lua/compat/std.lua:375 → Lua/compat/std.lua:381 | tests/compat/system_root.lua:26; tests/device/rootsys_check.lua:35 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `launch_submit` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/system_root.lua:10; tests/handbook (C); tests/handbook-clang (C); tests/device/rootsys_check.lua:23 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `load` | có | có | có | Lua/lbaselib.c:400 | tests/compat/observed_ask28.lua:18; tests/compat/observed_behav2.lua:12; tests/compat/observed_behav3.lua:12; tests/compat/observed_behav3_dict.lua:12 | PC đạt (86 bài) | không | TEST-PASS |  |
| `loadfile` | có | có | có | Lua/lbaselib.c:353 | tests/compat/observed_cy.lua:42; tests/apicover (C); tests/compat/lua53_chunks.lua:88; tests/ctlflow (C) | PC đạt (9 bài) | không | TEST-PASS |  |
| `localOcrText` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `local_pose` | có | có | có | Lua/compat/input.lua:434 → Lua/compat/input.lua:22 | tests/compat/input.lua:141; tests/device/input_check.lua:89 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `local_toast` | có | có | có | Lua/compat/input.lua:428 → Lua/compat/input.lua:17 | tests/compat/input.lua:141 | PC đạt (1 bài) | không | TEST-PASS |  |
| `lockDevice` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `log` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:110; tests/device/ffi_check.lua:28 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `logDebug` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `luaExit` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `luaExitIfCall` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `lua_closure_dump` | có | có | có | Lua/compat/std.lua:340 → Lua/compat/std.lua:30 | tests/compat/std_new.lua:60; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `lua_exit` | có | có | có | Lua/compat/std.lua:299 → iOS/AutoBridge.c:1917 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | UNVERIFIED | cần mốc đối chiếu |
| `lua_restart` = `os.restart` | có | có | có | iOS/AutoBridge.c:1895 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | UNVERIFIED | khởi động lại script: không ghi được câu trả lời trong một lượt hỏi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `mSleep` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua; tests/device/ts_check.lua:26 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `mTime` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `mach_absolute_ms` | có | có | có | Lua/compat/std_proc.c:564 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/device/root_check.lua:75 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `mach_absolute_nano` | có | có | có | Lua/compat/std_proc.c:565 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:32 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `mach_absolute_time` | có | có | có | Lua/compat/std_proc.c:563 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C); tests/device/ffi_check.lua:51 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `make_ptr_callable` | có | có | có | Lua/compat/ffi_system.c:188 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `make_ptr_readable` = `make_ptr_callable` | có | có | có | Lua/compat/ffi_system.c:188 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `maxline_pcall` | có | có | có | Lua/compat/std.lua:385 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:58; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `md5File` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `md5String` | có | có | có | Lua/compat/std.lua:77 → iOS/AutoBridge.c:2667 | tests/compat/observed_cvn.lua:9; tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:29; tests/apicover (C) | PC đạt (13 bài) | không | TEST-PASS |  |
| `memoryRead` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `memorySearch` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `memoryWrite` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `memory_read_str` | có | có | có | Lua/compat/ffi.c:35 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `memory_write_str` | có | có | có | Lua/compat/ffi.c:43 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `moveTo` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:31; tests/handbook (C); tests/handbook-clang (C); tests/device/ts_check.lua:53 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `moveTowards` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:167; tests/compat/ts_actions.lua:32; tests/device/ts_check.lua:54 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `moveZoomIn` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `moveZoomOut` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:37; tests/device/ts_check.lua:55 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `msgtest` | có | có | có | Lua/compat/ffi_system.c:716 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: need more arg | không | INCOMPLETE | lời gọi đúng trả nil và lý do; bản gốc trả true mà không có tài liệu nói nó làm gì (tests/compat/matrix_more.lua) |
| `multiColTap` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:186; tests/compat/ts_actions.lua:61 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `multiColor` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:62; tests/compat/ts_screen.lua; tests/device/ts_check.lua:40 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `nLog` | có | có | có | iOS/AutoBridge.c:5979 | tests/compat/observed_1223.lua:3; tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `new_block_to_wrap_funcptr` | có | có | có | Lua/compat/ffi_system.c:179 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:18 | PC đạt (2 bài) | không | TEST-PASS |  |
| `new_fixed_block_8` | có | có | có | Lua/compat/ffi_system.c:162 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:14; tests/device/ffi_check.lua:38 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `new_fixed_block_x` | có | có | có | Lua/compat/ffi_system.c:163 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `new_fixed_block_x_stret` | có | có | có | Lua/compat/ffi_system.c:171 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `new_owned_block` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `next` | có | có | có | Lua/lbaselib.c:275 | tests/compat/image_observed.lua:13; tests/compat/observed_audit1225.lua:14; tests/compat/observed_backends.lua:14; tests/compat/observed_behav1225.lua:13 | PC đạt (167 bài) | không | TEST-PASS |  |
| `notification_center_post` | có | có | có |  | tests/device/ffi_check.lua:59 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `notification_center_register_callback` | có | có | có |  | tests/device/ffi_check.lua:59 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `notifyMessage` | có | có | có | Lua/compat/system.lua:456 → Lua/compat/system.lua:18 | tests/compat/system_zcalls.lua:89 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `notifyVibrate` | có | có | có | Lua/compat/system.lua:457 → Lua/compat/system.lua:18 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `notifyVoice` | có | có | có | Lua/compat/system.lua:458 → Lua/compat/system.lua:18 | tests/compat/system_zcalls.lua:90 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `notify_post` | có | có | có |  | tests/device/ffi_check.lua:60 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_autorelease` | có | có | có |  | tests/device/ffi_check.lua:47 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_autoreleasePoolPop` | có | có | có |  | tests/device/ffi_check.lua:47 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_autoreleasePoolPush` | có | có | có |  | tests/device/ffi_check.lua:47 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_choose` | có | có | có |  | tests/device/ax_check.lua:50 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_description` | có | có | có |  | tests/device/ffi_check.lua:40 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_getAssociatedObject` | có | có | có |  | tests/device/ffi_check.lua:46 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_release` | có | có | có |  | tests/device/ffi_check.lua:47 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_removeAssociatedObjects` | có | có | có |  | tests/device/ffi_check.lua:46 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_retain` | có | có | có |  | tests/device/ffi_check.lua:47 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_setAssociatedObject` | có | có | có |  | tests/device/ffi_check.lua:46 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_throw` | có | có | có |  | tests/device/ffi_check.lua:45 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_try_catch` | có | có | có |  | tests/device/ffi_check.lua:44 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `objc_try_only` | có | có | có |  | tests/device/ffi_check.lua:45 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ocrText` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:123 | PC đạt (1 bài) | không | TEST-PASS |  |
| `openURL` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/system_cy.lua:4; tests/compat/ts_actions.lua:93 | PC đạt (2 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `pairs` | có | có | có | Lua/lbaselib.c:292 | tests/compat/image_observed.lua:141; tests/compat/observed_audit1225.lua:14; tests/compat/observed_backends.lua:14; tests/compat/observed_behav1225.lua:13; tests/device/api_check.lua:4 | PC đạt (160 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:49 | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_add_extension` | có | có | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `path_by_appending_path_component` = `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:49 | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_by_deleting_last_path_component` = `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_components` | có | có | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_extension` | có | có | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:69; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_last_component` | có | có | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `path_normalize` | có | có | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/compat/observed_refstd_file.lua; tests/compat/codex_file.lua:7 | PC đạt (7 bài) | không | TEST-PASS |  |
| `path_remove_extension` | có | có | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `path_resolve_symlinks` | có | có | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1971 | tests/compat/observed_cbase.lua:84; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `pcall` | có | có | có | Lua/lbaselib.c:485 | tests/compat/image_observed.lua:16; tests/compat/observed_ask28.lua:18; tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua; tests/device/api_check.lua:6 | PC đạt (188 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `playAudio` | có | có | có | Lua/compat/system.lua:459 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `plistRead` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `plistWrite` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pointer_to_int` | có | có | có | Lua/compat/ffi.c:33 | tests/ffi/observed_ask_ffi.lua; tests/compat/ffi.lua:4; tests/compat/matrix_ts.lua; tests/ffi/blocks.lua:5 | PC đạt (7 bài) | không | TEST-PASS |  |
| `post_distributed_notification` | có | có | có |  | tests/device/ffi_check.lua:61 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `pressHomeKey` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:183; tests/compat/ts_actions.lua:85; tests/device/ts_check.lua:65 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `print` | có | có | có |  | tests/compat/observed_behav2.lua:771; tests/compat/observed_cv_akaze.lua:98; tests/compat/observed_cv_brisk.lua:113; tests/compat/observed_cv_feat.lua:133; tests/device/api_check.lua:7 | PC đạt (46 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `proc_dict_run` | có | có | có | iOS/AutoBridge.c:5922 → iOS/AutoBridge.c:1733 | tests/apicover (C); tests/handbook/thread.lua:39; tests/procapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proc_get` | có | có | có | iOS/AutoBridge.c:1498 | tests/compat/observed_cv_h264.lua:8; tests/compat/observed_dc.lua:12; tests/compat/observed_n6page.lua:7; tests/compat/observed_sysmods.lua:130; tests/device/net_check.lua:50 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `proc_put` | có | có | có | iOS/AutoBridge.c:1489 | tests/compat/observed_cv_h264.lua:57; tests/compat/observed_cv_video.lua:182; tests/compat/observed_dc.lua:12; tests/compat/observed_n6page.lua:7 | PC đạt (11 bài) | không | TEST-PASS |  |
| `proc_queue_clear` | có | có | có | iOS/AutoBridge.c:1685 | tests/compat/observed_dc.lua:12; tests/apicover (C); tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:16; tests/device/net_check.lua:47 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `proc_queue_count_value` | có | có | có | iOS/AutoBridge.c:1708 | tests/apicover (C); tests/compat/matrix_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `proc_queue_pop` | có | có | có | iOS/AutoBridge.c:1632 | tests/compat/observed_dc.lua:10; tests/apicover (C); tests/borrowed/memory.lua:21; tests/compat/matrix_ready.lua:17; tests/device/net_check.lua:48 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `proc_queue_pop_back` | có | có | có | iOS/AutoBridge.c:1633 | tests/apicover (C); tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:17; tests/procapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `proc_queue_pop_front` = `proc_queue_pop` | có | có | có | iOS/AutoBridge.c:1632 | tests/compat/observed_dc.lua:10; tests/apicover (C); tests/borrowed/memory.lua:21; tests/compat/matrix_ready.lua:17 | PC đạt (9 bài) | không | TEST-PASS |  |
| `proc_queue_pop_value` | có | có | có | iOS/AutoBridge.c:1709 | tests/apicover (C); tests/compat/matrix_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `proc_queue_push` | có | có | có | iOS/AutoBridge.c:1622 | tests/compat/observed_dc.lua:10; tests/apicover (C); tests/borrowed/memory.lua:21; tests/compat/matrix_more.lua | PC đạt (11 bài) | không | TEST-PASS |  |
| `proc_queue_push_back` = `proc_queue_push` | có | có | có | iOS/AutoBridge.c:1622 | tests/compat/observed_dc.lua:10; tests/apicover (C); tests/borrowed/memory.lua:21; tests/compat/matrix_more.lua | PC đạt (11 bài) | không | TEST-PASS |  |
| `proc_queue_push_front` | có | có | có | iOS/AutoBridge.c:1623 | tests/compat/observed_dc.lua:6; tests/apicover (C); tests/procapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proc_queue_read` | có | có | có | iOS/AutoBridge.c:1684 | tests/compat/observed_dc.lua:12; tests/apicover (C); tests/procapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `proc_queue_size` | có | có | có | iOS/AutoBridge.c:1686 | tests/compat/observed_dc.lua:12; tests/apicover (C); tests/handbook/regress60.lua:25; tests/handbook/thread.lua:11 | PC đạt (5 bài) | không | TEST-PASS |  |
| `proc_take` | có | có | có | iOS/AutoBridge.c:1712 | tests/compat/observed_dc.lua:12; tests/apicover (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `randomTap` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:29 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `rawequal` | có | có | có | Lua/lbaselib.c:149 | tests/compat/image_observed.lua:103; tests/compat/observed_audit1225.lua:14; tests/compat/observed_behav3.lua:10; tests/compat/observed_cvn.lua:1291 | PC đạt (26 bài) | không | TEST-PASS |  |
| `rawget` | có | có | có | Lua/lbaselib.c:166 | tests/compat/observed_ask28.lua:10; tests/compat/observed_dc.lua:22; tests/compat/observed_elert.lua:12; tests/compat/observed_names1226.lua:11 | PC đạt (42 bài) | không | TEST-PASS |  |
| `rawlen` | có | có | có | Lua/lbaselib.c:157 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `rawset` | có | có | có | Lua/lbaselib.c:174 | tests/compat/observed_refcv.lua:33; tests/compat/observed_refcv_more.lua:32; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `readFile` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:110; tests/compat/ts_values.lua; tests/handbook (C); tests/device/ts_check.lua:25 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `readFileString` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:110; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `readPasteboard` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88; tests/device/ts_check.lua:23 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `register_atexit` | có | có | có | Lua/handbook/handbook.lua:756 → Lua/handbook/handbook.lua:755 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C); tests/procapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `register_record_notification` | có | có | có | Lua/compat/input.lua:395 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `reject_call` | có | có | có | Lua/compat/system.lua:443 → Lua/compat/system.lua:441 | tests/compat/system.lua:40 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `release_fixed_block` = `Block_release` | có | có | có | Lua/compat/ffi_system.c:185 | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:15; tests/device/ffi_check.lua:38 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `release_owned_block` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `removeAllContactsFromAB` | có | có | có | Lua/compat/system.lua:454 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require` | có | có | có | iOS/AutoBridge.c:6284 → iOS/AutoBridge.c:6272 | tests/compat/observed_audit1225.lua:11; tests/compat/observed_backends.lua:12; tests/compat/observed_behav3.lua:2654; tests/compat/observed_cbase.lua:103; tests/device/api_check.lua:45 | PC đạt (248 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `resetIDLETimer` | có | có | có | Lua/compat/std.lua:440 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `rgbToInt` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `root_start` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: no program given | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `root_state` | — | — | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/roothelper (C); tests/roothelper/life.lua:4; tests/device/root_check.lua:17 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `root_system` | — | — | có | Lua/compat/std.lua:394 → Lua/compat/std.lua:359 | tests/compat/system_root.lua:50; tests/device/rootsys_check.lua:15 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `rootfs` | có | có | có | Lua/handbook/handbook.lua:747 → Lua/handbook/handbook.lua:12 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `rotateScreen` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:191; tests/compat/ts_actions.lua:57 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `runApp` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `run_with_mobile_sync` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C); tests/device/root_check.lua:33 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `saveImageToAlbum` | có | có | có | Lua/compat/system.lua:447 → Lua/compat/system.lua:18 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `saveVideoToAlbum` | có | có | có | Lua/compat/system.lua:451 → Lua/compat/system.lua:18 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sb_ping` | có | có | có |  | tests/device/ffi_check.lua:74 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `sb_ping_json` | — | có NEW | có | Lua/compat/std.lua:458 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `select` | có | có | có | Lua/lbaselib.c:451 | tests/compat/observed_1223.lua:2; tests/compat/observed_ask28.lua; tests/compat/observed_behav2.lua; tests/compat/observed_cbase.lua:101; tests/device/calls_check.lua:16 | PC đạt (187 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `setAirplaneMode` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:101 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setAutoLockTime` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setBTEnable` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setBacklightLevel` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:105; tests/device/ts_check.lua:26 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setCellularDataEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setDeviceOrient` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `setRotationLockEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:101 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setScreenResolution` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/system_zcalls.lua:29 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `setScreenScale` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:60; tests/device/ts_check.lua:46 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `setVPNEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setVolumeLevel` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setWifiEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:100 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `setmetatable` | có | có | có | Lua/lbaselib.c:137 | tests/compat/observed_behav2.lua; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cv_akaze.lua:97; tests/device/ax_check.lua:51 | PC đạt (78 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sha1File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sha256File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sha512File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `shakeDevice` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `showFloatButton` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `sign_block_copy_helper` = `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:187 | tests/ffi/calls_ffi.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sign_block_dispose_helper` = `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:187 | tests/ffi/calls_ffi.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:187 | tests/ffi/calls_ffi.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `snapAndSave` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `snapshot` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74; tests/device/ts_check.lua:47 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `snapshotRegion` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `snapshotScreen` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | TEST-PASS |  |
| `spin_lock` | có | có | có | Lua/compat/std_proc.c:585 | tests/ffi/calls_ffi.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `spin_trylock` | có | có | có | Lua/compat/std_proc.c:586 | tests/ffi/calls_ffi.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `spin_unlock` | có | có | có | Lua/compat/std_proc.c:587 | tests/ffi/calls_ffi.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `start_cmd_daemon` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/calls_programs.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `start_daemon` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:20; tests/roothelper/life.lua:11; tests/device/root_check.lua:62 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `start_daemon_write` | có | có | có | Lua/compat/std.lua:374 → Lua/compat/std.lua:381 | tests/compat/std_new.lua:21; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `strSplit` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sysLog` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/auto (C); tests/compat/hb_input.lua:12; tests/device/ts_check.lua:50 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `toast` | có | có | có | Lua/compat/input.lua:427 | tests/compat/input.lua:141; tests/device/ts_check.lua:27 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `toast_service_start` | có | có | có | Lua/compat/input.lua:429 → Lua/compat/input.lua:17 | tests/compat/system_zcalls.lua:89 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `tonumber` | có | có | có | Lua/lbaselib.c:81 | tests/compat/observed_behav3.lua; tests/compat/observed_cs.lua:401; tests/compat/observed_cv_h264.lua:8; tests/compat/observed_cy.lua:13; tests/device/input_check.lua:54 | PC đạt (56 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `tostring` | có | có | có | Lua/lbaselib.c:512 | tests/compat/image_observed.lua:120; tests/compat/observed_1223.lua:14; tests/compat/observed_ask28.lua:5; tests/compat/observed_backends.lua:25; tests/device/api_check.lua:4 | PC đạt (253 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `touchDown` | có | có | có | Lua/compat/input.lua:166 → Lua/compat/input.lua:57 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (3 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touchMove` | có | có | có | Lua/compat/input.lua:166 → iOS/AutoBridge.c:583 | tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (2 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touchUp` | có | có | có | Lua/compat/input.lua:173 → iOS/AutoBridge.c:584 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (3 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `tsFindText` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118; tests/device/ts_check.lua:48 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `tsOcrText` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118; tests/device/ts_check.lua:48 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ts_refresh_if_needed` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `type` | có | có | có | Lua/lbaselib.c:267 | tests/compat/image_observed.lua:10; tests/compat/observed_1223.lua:8; tests/compat/observed_ask28.lua; tests/compat/observed_audit1225.lua:10; tests/device/api_check.lua:4 | PC đạt (236 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `unlockDevice` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua:18 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `unpack` | — | — | có | Lua/ltablib.c:194 | tests/compat/image_observed.lua:90; tests/compat/observed_cs.lua:254; tests/compat/observed_cvn.lua:1197; tests/compat/observed_cy.lua:33 | PC đạt (48 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unregister_record_notification` | có | có | có | Lua/compat/input.lua:396 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `userPath` | có | có | có | Lua/compat/std.lua:460 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/compat/system.lua:39; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `vibrator` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `wLog` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | UNVERIFIED | chưa hỏi bản gốc: không rõ có ghi hồ sơ hay tệp nhật ký của nó không (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `warn` | — | — | có | Lua/lbaselib.c:45 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `whoAmI` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/observed_ask28.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `writeFile` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `writeFileString` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `writePasteboard` | có | có | có | Lua/compat/ts.lua:29 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `x509_verify` | có | có | có | Lua/compat/net.lua:44 | tests/compat_net/libs.lua:9; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpcall` | có | có | có | iOS/AutoBridge.c:1855 | tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:26; tests/compat/matrix_pos.lua; tests/ctlflow (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `xui_dialog_dismiss` | có | có | có | Lua/compat/input.lua:400 → Lua/compat/input.lua:27 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `xui_dialog_show` | có | có | có | Lua/compat/input.lua:399 → Lua/compat/input.lua:17 | tests/compat/input.lua:123 | PC đạt (1 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `xxt_encript4` | — | có NEW | — |  |  |  | không | MISSING | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `xxt_inspect4` | — | có NEW | — |  |  |  | không | MISSING | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `xxtouch_ping` | có | có | có | Lua/compat/std.lua:375 → Lua/compat/std.lua:381 | tests/compat/observed_refstd_sys.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `xxtouch_restart` | có | có | có | Lua/compat/std.lua:375 → Lua/compat/std.lua:381 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: XtouchPR has no separate service to restart | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `xxtouch_start_watcher` | có | có | có | Lua/compat/std.lua:375 → Lua/compat/std.lua:381 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: XtouchPR has no watcher program | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## accelerometer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `accelerometer.rotate_home_on_bottom` | có | có | có | Lua/compat/system.lua:435 | tests/apicover (C); tests/compat/matrix_act.lua | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng lắc hoặc xoay máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_left` | có | có | có | Lua/compat/system.lua:435 | tests/apicover (C); tests/compat/matrix_act.lua | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng lắc hoặc xoay máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_right` | có | có | có | Lua/compat/system.lua:435 | tests/apicover (C); tests/compat/matrix_act.lua | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng lắc hoặc xoay máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_top` | có | có | có | Lua/compat/system.lua:435 | tests/apicover (C); tests/compat/matrix_act.lua | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng lắc hoặc xoay máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.shake` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/system.lua:435 | tests/apicover (C); tests/compat/matrix_act.lua | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng lắc hoặc xoay máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.simulate` | có | có | có | Lua/compat/system.lua:434 → Lua/compat/system.lua:22 | tests/apicover (C); tests/compat/calls_misc.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |

## app

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.all_procs` | có | có | có | Lua/handbook/handbook.lua:1705 → Lua/handbook/handbook.lua:1675 | tests/handbook/system.lua:8; tests/device/api_check.lua:12 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.bid` | — | — | có | iOS/AutoBridge.c:3807 | tests/compat/system.lua:34; tests/compat/system_root.lua:31; tests/dataapi (C); tests/handbook (C); tests/device/api_check.lua:15 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.bid_for_pid` | có | có | có | Lua/compat/net_appobj.lua:21 → Lua/compat/net_appobj.lua:7 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/compat/system_appobj.lua:17; tests/device/system_check.lua:18 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.bids_for_pid` | có | có | có | Lua/compat/system.lua:141 → Lua/compat/system.lua:26 | tests/compat/system.lua:28; tests/handbook (C); tests/handbook-clang (C); tests/device/system_check.lua:19 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.build` | — | — | có | iOS/AutoBridge.c:3803 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.bundle_id` | — | — | có | iOS/AutoBridge.c:3801 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.bundle_path` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system_appobj.lua:17; tests/compat/system_cy.lua:3; tests/dataapi (C); tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.bundles` | có | có | có | Lua/compat/system.lua:70 → Lua/compat/system.lua:9 | tests/compat/system_cy.lua:3; tests/handbook/system.lua:5; tests/device/api_check.lua:10 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.can_open` | — | — | có | iOS/AutoBridge.c:3835 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.close` = `app.kill` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/compat_net/observed_asyncreq.lua:17; tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/compat_net/observed_wsgcd.lua:23; tests/device/api_check.lua:37 | PC đạt (8 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.data_path` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/apicover (C); tests/compat/system_appobj.lua:17; tests/dataapi (C); tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.entitlements` | có | có | có | Lua/compat/system.lua:144 → Lua/compat/system.lua:146 | tests/compat/system.lua:29; tests/device/system_check.lua:20 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.eval` | có | có | có | Lua/compat/system.lua:169 → Lua/handbook/handbook.lua:12 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.front_bid` | có | có | có | Lua/handbook/handbook.lua:1680 → Lua/handbook/handbook.lua:1675 | tests/handbook/system.lua:4; tests/device/api_check.lua:15 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.front_pid` | có | có | có | Lua/handbook/handbook.lua:1686 | tests/handbook/system.lua:4; tests/device/ax_check.lua:20 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.group_info` | có | có | có | Lua/compat/system.lua:80 → Lua/compat/system.lua:18 | tests/compat/system_cy.lua:4; tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.idfv` | có | có | có | Lua/compat/system.lua:144 → Lua/compat/system.lua:146 | tests/compat/system.lua:29; tests/device/ax_check.lua:47 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.info_for_pid` | có | có | có | Lua/compat/system.lua:142 → Lua/compat/system.lua:26 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/handbook (C); tests/handbook-clang (C); tests/device/system_check.lua:18 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.inject` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.input_text` = `key.send_text` | có | có | có | Lua/compat/input.lua:273 → iOS/AutoBridge.c:770 | tests/compat/observed_n6page.lua:5; tests/compat/calls_elements.lua:36; tests/compat/hb_input.lua:32; tests/compat/input.lua:5 | PC đạt (5 bài) | không | TEST-PASS |  |
| `app.install` | có | có | có | Lua/compat/system.lua:129 → Lua/compat/system.lua:18 | tests/compat/system_zcalls.lua:58 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.is_front` | — | — | có | iOS/AutoBridge.c:3819 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.is_running` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system.lua:34; tests/compat/system_appobj.lua:17; tests/handbook (C); tests/handbook-clang (C); tests/device/api_check.lua:21 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.kill` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `app.launch` | có | có | có | Lua/compat/system.lua:98 → Lua/compat/system.lua:93 | tests/compat/system.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.local_network_permissions` | — | có NEW | có | Lua/compat/system_net.lua:197 → Lua/compat/system.lua:18 | tests/compat/observed_sysmods.lua:52 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.localized_name` | có | có | có | Lua/compat/system.lua:76 → Lua/compat/system.lua:18 | tests/compat/system_cy.lua:3; tests/dataapi (C); tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.lsof` | có | có | có | Lua/compat/system.lua:155 → Lua/compat/system.lua:26 | tests/compat/system.lua:33; tests/device/system_check.lua:26 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.mem_base_address` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.mem_find` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.mem_read` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.mem_write` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.name` | — | — | có | iOS/AutoBridge.c:3804 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.notification_permissions` | có | có | có | Lua/compat/system.lua:149 → Lua/compat/system.lua:18 | tests/compat/system.lua:30; tests/device/system_check.lua:23 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.now_playing_bid` | có | có | có | Lua/compat/system.lua:150 | tests/compat/observed_ask28.lua; tests/compat/plain_system.lua:4; tests/compat/system.lua:30; tests/device/system_check.lua:23 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.open_url` | có | có | có | Lua/compat/system.lua:92 → Lua/compat/system.lua:18 | tests/dataapi (C); tests/device/api_check.lua:40 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.pid_for_bid` | có | có | có | Lua/compat/net_appobj.lua:20 → Lua/compat/net_appobj.lua:7 | tests/compat/system.lua:34; tests/compat/system_appobj.lua:11; tests/handbook (C); tests/handbook-clang (C); tests/device/api_check.lua:21 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.plugin_info` | có | có | có | Lua/compat/system.lua:148 → Lua/compat/system.lua:9 | tests/compat/plain_system.lua:4; tests/compat/system.lua:30; tests/device/system_check.lua:22 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.png_data_for_bid` | có | có | có | Lua/compat/system.lua:84 → Lua/compat/system.lua:18 | tests/compat/system_cy.lua:4; tests/dataapi (C); tests/device/api_check.lua:14 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.pop_banner` | có | có | có | Lua/compat/system.lua:162 → Lua/compat/system.lua:18 | tests/compat/system.lua:60; tests/device/system_check.lua:55 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.quit` | có | có | có | Lua/compat/system.lua:90 → Lua/compat/system.lua:18 | tests/handbook/system.lua:9; tests/device/api_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.reinstall` | có | có | có | Lua/compat/system.lua:105 → Lua/compat/system.lua:99 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Invalid bundle identifier | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `app.run` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system.lua:31; tests/compat/system_appobj.lua:51; tests/handbook (C); tests/handbook-clang (C); tests/device/api_check.lua:20 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.set_badge` | có | có | có | Lua/compat/system.lua:151 → Lua/compat/system.lua:18 | tests/compat/system.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.set_orien` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.set_speed_add` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.set_tcc` | có | có | có | Lua/compat/system.lua:170 → Lua/compat/system.lua:18 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: app.set_tcc: XtouchPR không đổi quyền riêng tư của ứng dụng; hãy đổi trong Cài đặt | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `app.shake` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |
| `app.state_for_pid` | có | có | có | Lua/compat/system.lua:143 → Lua/compat/system.lua:26 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/handbook (C); tests/handbook-clang (C); tests/device/system_check.lua:18 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.team_id` | có | có | có | Lua/compat/system.lua:144 → Lua/compat/system.lua:146 | tests/compat/system.lua:29; tests/device/system_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.type` | có | có | có | Lua/compat/system.lua:144 → Lua/compat/system.lua:146 | tests/compat/system.lua:29; tests/device/system_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.uninstall` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/compat/system_root.lua:30; tests/handbook/system.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.used_memory` | có | có | có | Lua/compat/net_appobj.lua:23 → Lua/compat/net_appobj.lua:7 | tests/compat/system_appobj.lua:18; tests/compat/system_cy.lua:4; tests/dataapi (C); tests/handbook/device.lua:28; tests/device/api_check.lua:22 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `app.version` | — | — | có | iOS/AutoBridge.c:3802 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `app.views_info` | có | có | có | Lua/compat/system.lua:168 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | TEST-PASS |  |

## async_alert

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_alert.new` | có | có | có | Lua/compat/input.lua:401 → Lua/compat/input.lua:39 | tests/compat/input.lua:127; tests/compat/objs_census.lua:221; tests/extlibs-ssl (C); tests/handbook (C); tests/device/input_check.lua:96 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |

## base64

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `base64.decode` | — | — | có | iOS/AutoBridge.c:2151 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/codec (C) | PC đạt (14 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `base64.encode` | — | — | có | iOS/AutoBridge.c:2143 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/codec (C) | PC đạt (14 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## bit32

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `bit32.arshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.band` | có | có | có | Lua/compat/std_libs.c:2 | tests/compat/observed_refstd_text.lua; tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.bnot` | có | có | có | Lua/compat/std_libs.c:35 | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.bor` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.btest` | có | có | có | Lua/compat/std_libs.c:35 | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.bxor` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.extract` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.lrotate` = `bit32.rol` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.lshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.replace` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.rol` | có | — REMOVED | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `bit32.ror` | có | — REMOVED | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | UNVERIFIED (chỉ gốc cũ) | cần mốc đối chiếu |
| `bit32.rrotate` = `bit32.ror` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `bit32.rshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## clear

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `clear.all_keychain` | có | có | có | Lua/compat/system.lua:334 → Lua/compat/system.lua:333 | tests/compat/system_root.lua:47; tests/compat/system_zcalls.lua:36 | PC đạt (2 bài) | không | TEST-PASS |  |
| `clear.all_photos` | có | có | có | iOS/AutoBridge.c:3240 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `clear.app_data` | có | có | có | Lua/compat/system.lua:343 → Lua/compat/system.lua:18 | tests/compat/system_root.lua:33; tests/handbook/system.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `clear.caches` | có | có | có | Lua/compat/system.lua:339 → iOS/AutoBridge.c:3234 | tests/apicover (C); tests/compat/system_root.lua:46; tests/compat/system_zcalls.lua:36 | PC đạt (3 bài) | không | TEST-PASS |  |
| `clear.cookies` | có | có | có | Lua/compat/system.lua:340 → iOS/AutoBridge.c:3233 | tests/apicover (C); tests/compat/system_root.lua:46; tests/compat/system_zcalls.lua:36 | PC đạt (3 bài) | không | TEST-PASS |  |
| `clear.idfav` | có | có | có | Lua/compat/system.lua:349 → Lua/compat/system.lua:14 | tests/compat/system_root.lua:48; tests/device/rootsys_check.lua:44 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `clear.keychain` | có | có | có | Lua/compat/system.lua:335 → iOS/AutoBridge.c:3235 | tests/apicover (C); tests/compat/system_root.lua:47; tests/device/rootsys_check.lua:48 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `clear.memory` | có | có | có | Lua/compat/system.lua:330 → iOS/AutoBridge.c:3337 | tests/compat/plain_system.lua:7 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `clear.pasteboard` | có | có | có | Lua/compat/system.lua:494 → iOS/AutoBridge.c:3117 | tests/apicover (C); tests/compat/matrix_act.lua:18 | PC đạt (2 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |

## clipboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `clipboard.clear` | — | — | có | iOS/AutoBridge.c:3117 | tests/apicover (C); tests/dataapi (C); tests/device/ax_check.lua:40 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.get` | — | — | có | iOS/AutoBridge.c:3103 | tests/apicover (C); tests/dataapi (C); tests/keytrack (C); tests/device/ax_check.lua:38 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.get_image` | — | — | có | iOS/AutoBridge.c:4053 | tests/dataapi (C); tests/handbook/regress59.lua:26; tests/handbook/regress60.lua:12 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.get_url` | — | — | có | iOS/AutoBridge.c:3118 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.has_image` | — | — | có | iOS/AutoBridge.c:3129 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.has_text` | — | — | có | iOS/AutoBridge.c:3116 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.has_url` | — | — | có | iOS/AutoBridge.c:3128 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.set` | — | — | có | iOS/AutoBridge.c:3112 | tests/apicover (C); tests/dataapi (C); tests/keytrack (C); tests/device/ax_check.lua:40 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.set_image` | — | — | có | iOS/AutoBridge.c:4066 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/regress59.lua:26 | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `clipboard.set_url` | — | — | có | iOS/AutoBridge.c:3124 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## cloud_ocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cloud_ocr.configure` | — | — | có | iOS/AutoBridge.c:6197 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cloud_ocr.ocr` | — | — | có | iOS/AutoBridge.c:6198 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cloud_ocr.ocr: chưa cấu hình endpoint (kiểm soát dữ liệu: mặc định KHÔNG gửi ra ngoài) | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## color

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `color.blue` | — | — | có | iOS/AutoBridge.c:5230 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.distance` | — | — | có | iOS/AutoBridge.c:5210 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.explode` | — | — | có | iOS/AutoBridge.c:5203 | tests/auto (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.from_hex` | — | — | có | iOS/AutoBridge.c:5242 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.gray` | — | — | có | iOS/AutoBridge.c:5231 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.green` | — | — | có | iOS/AutoBridge.c:5229 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.hex` | — | — | có | iOS/AutoBridge.c:5237 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.is` | có | có | có | Lua/compat/ts.c:143 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color.new` | có | có | có | Lua/compat/ts.c:130 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv_more.lua; tests/compat/matrix_global.lua; tests/compat/ts_values.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `color.red` | — | — | có | iOS/AutoBridge.c:5228 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.rgb` | — | — | có | iOS/AutoBridge.c:5196 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `color.similar` | — | — | có | iOS/AutoBridge.c:5219 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## coreml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.box_points` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:63 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.clamp` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml.clip_boxes` | có | có | có | Lua/handbook/coreml.lua:196 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.clip_keypoints` | có | có | có | Lua/handbook/coreml.lua:214 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.compile_model` | có | có | có | Lua/handbook/coreml.lua:763 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:6 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.concat` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.create_decoder` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:179; tests/compat/observed_objs.lua:33; tests/compat/observed_ort.lua:11; tests/compat/observed_refcv_more.lua:55 | PC đạt (11 bài) | không | TEST-PASS |  |
| `coreml.crop_masks_by_boxes` | có | có | có | Lua/handbook/coreml.lua:332 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.ctc_greedy_decode` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:100 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.db_postprocess` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:90 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.decode_dense_detection` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.decode_matrix_candidates` | có | có | có | Lua/handbook/coreml.lua:496 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:77 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decode_yolo` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/handbook/coreml.lua:74 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decode_yolo_obb` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:76 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.exp` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.gather` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:303 | tests/handbook/coreml.lua:36; tests/handbook/regress56.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.gather_rows` | có | có | có | Lua/handbook/coreml.lua:517 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.image_from_tensor` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:114 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.image_to_multi_array` = `coreml.tensor_from_image` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/handbook/coreml.lua:106; tests/handbook/tokenizer.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_model_request` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:851 → Lua/handbook/coreml.lua:848 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.is_multi_array` = `coreml.is_tensor` | có | có | có | Lua/handbook/coreml.lua:516 → iOS/TensorCore.h:222 | tests/handbook/coreml.lua:17; tests/handbook/coremlmodel.lua:12; tests/handbook/tokenizer.lua:53 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:850 → Lua/handbook/coreml.lua:848 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.is_tensor` | có | có | có | Lua/handbook/coreml.lua:516 → iOS/TensorCore.h:222 | tests/handbook/coreml.lua:17; tests/handbook/coremlmodel.lua:12; tests/handbook/tokenizer.lua:53 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:757 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.is_vision_request` | có | có | có | Lua/handbook/coreml.lua:849 | tests/compat/observed_refcv_more.lua; tests/handbook/coremlmodel.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.mask_iou` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/handbook/coreml.lua:84 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.mask_to_polygon` | có | có | có | Lua/handbook/coreml.lua:500 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:85 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.matmul` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/handbook/coreml.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_cv_mat` = `coreml.tensor_from_cv_mat` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:614; tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:116 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_quad` = `coreml.tensor_from_quad` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_quads` = `coreml.tensor_from_quads` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:116 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_table` = `coreml.tensor_from_table` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/observed_n4ml_options.lua:124; tests/compat/observed_n4ml_sample.lua:46; tests/compat/observed_names1226.lua:18 | PC đạt (13 bài) | không | TEST-PASS |  |
| `coreml.new_bpe_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:43; tests/handbook/tokenizer.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_byte_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:34; tests/handbook/tokenizer.lua:45 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_character_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_model_request` = `coreml.session` | có | có | có | Lua/handbook/coreml.lua:853 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_multi_array` = `coreml.tensor` | có | có | có | Lua/handbook/coreml.lua:513 → iOS/TensorCore.h:781 | tests/compat/image.lua:3; tests/handbook/coreml.lua:10; tests/handbook/tokenizer.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.new_regex_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_sentencepiece_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:48; tests/handbook/tokenizer.lua:39 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:753 → iOS/TensorCore.h:781 | tests/extlibs-ssl (C); tests/handbook (C); tests/handbook/tokenizer.lua:14; tests/ort (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml.new_vision_request` | có | có | có | Lua/handbook/coreml.lua:854 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28; tests/handbook/regress58.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_whitespace_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/compat/objs_census.lua:226; tests/handbook/tokenizer.lua:44 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_wordpiece_tokenizer` | có | có | có | Lua/handbook/coreml.lua:755 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.nms` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.obb_records_from_rows` | có | có | có | Lua/handbook/coreml.lua:497 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:69 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.points_to_records` | có | có | có | Lua/handbook/coreml.lua:497 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:67 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.project_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.proto_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.records_from_boxes` | có | có | có | Lua/handbook/coreml.lua:221 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:68 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.reshape_keypoints` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.resize_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.rotated_iou` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:63 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.rotated_nms` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.sample_logits` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:182; tests/compat/observed_n4ml_sample.lua:46; tests/handbook/coreml.lua:101 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_boxes` | có | có | có | Lua/handbook/coreml.lua:194 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:111 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_keypoints` | có | có | có | Lua/handbook/coreml.lua:502 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_points` | có | có | có | Lua/handbook/coreml.lua:477 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.session` | có | có | có | Lua/handbook/coreml.lua:996 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.sigmoid` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.stack` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.take` | có | có | có | Lua/handbook/coreml.lua:480 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor` | có | có | có | Lua/handbook/coreml.lua:10 → iOS/TensorCore.h:781 | tests/compat/image.lua:3; tests/handbook/coreml.lua:10; tests/handbook/tokenizer.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_cv_mat` | có | có | có | Lua/handbook/coreml.lua:505 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:614; tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:116 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_image` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/handbook/coreml.lua:106; tests/handbook/tokenizer.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_images` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:113 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_quad` | có | có | có | Lua/handbook/coreml.lua:506 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_quads` | có | có | có | Lua/handbook/coreml.lua:506 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:116 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_table` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/observed_n4ml_options.lua:124; tests/compat/observed_n4ml_sample.lua:46; tests/compat/observed_names1226.lua:18 | PC đạt (13 bài) | không | TEST-PASS |  |
| `coreml.threshold_masks` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:83 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tracker` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/compat/observed_objs.lua:33; tests/compat/observed_ort.lua:11; tests/compat/observed_refcv_more.lua:55; tests/compat/observed_yolo.lua:10 | PC đạt (11 bài) | không | TEST-PASS |  |
| `coreml.where` | có | có | có | Lua/handbook/coreml.lua:491 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:44; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.xywh_to_xyxy` | có | có | có | Lua/handbook/coreml.lua:163 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.xyxy_to_xywh` | có | có | có | Lua/handbook/coreml.lua:164 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |

## coroutine

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coroutine.close` | — | — | có | Lua/lcorolib.c:200 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `coroutine.create` | có | có | có | Lua/lcorolib.c:120 | tests/compat/observed_ask28.lua; tests/compat/observed_jscore.lua:114; tests/apicover (C); tests/ctlflow (C) | PC đạt (11 bài) | không | TEST-PASS |  |
| `coroutine.isyieldable` | có | có | có | Lua/lcorolib.c:183 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `coroutine.resume` | có | có | có | Lua/lcorolib.c:78 | tests/compat/observed_ask28.lua; tests/apicover (C); tests/ctlflow (C); tests/dataapi (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `coroutine.running` | có | có | có | Lua/lcorolib.c:190 | tests/compat/observed_sysmods.lua:117; tests/ffi/observed_ask_ffi.lua; tests/compat_net/oss.lua:41; tests/ffi/dispatch.lua:11 | PC đạt (12 bài) | không | TEST-PASS |  |
| `coroutine.status` | có | có | có | Lua/lcorolib.c:176 | tests/dataapi (C); tests/ffi/dispatch.lua:22; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `coroutine.wrap` | có | có | có | Lua/lcorolib.c:131 | tests/compat/observed_pix2.lua:23; tests/apicover (C); tests/borrowed/finalizers.lua:26; tests/borrowed/memory.lua:22 | PC đạt (15 bài) | không | TEST-PASS |  |
| `coroutine.yield` | có | có | có | Lua/lcorolib.c:138 | tests/apicover (C); tests/borrowed/finalizers.lua:26; tests/ctlflow (C); tests/dataapi (C) | PC đạt (8 bài) | không | TEST-PASS |  |

## crypto

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `crypto.aes_cbc_decrypt` | — | — | có | iOS/HostExtras.h:75 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.aes_cbc_encrypt` | — | — | có | iOS/HostExtras.h:74 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.decrypt` | — | — | có | iOS/HostExtras.h:49 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.digest` | — | — | có | iOS/AutoBridge.c:6128 → iOS/AutoBridge.c:2124 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `crypto.ecc_sign` | — | — | có | iOS/HostExtras.h:102 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.ecc_verify` | — | — | có | iOS/HostExtras.h:103 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.encrypt` | — | — | có | iOS/HostExtras.h:48 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.hmac` | — | — | có | iOS/AutoBridge.c:6135 → iOS/AutoBridge.c:1426 | tests/imgops (C); tests/integchain (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `crypto.keygen` | — | — | có | iOS/HostExtras.h:47 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `crypto.pbkdf2` | — | — | có | iOS/AutoBridge.c:6148 | tests/dataapi (C); tests/imgops (C); tests/integchain (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `crypto.random` | — | — | có | iOS/AutoBridge.c:6146 → iOS/AutoBridge.c:5261 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## cv

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.absdiff` | — | — | có | iOS/AutoBridge.c:4822 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:40 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.bitwise_and` | — | — | có | iOS/AutoBridge.c:4695 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.bitwise_not` | — | — | có | iOS/AutoBridge.c:4698 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:40 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.bitwise_or` | — | — | có | iOS/AutoBridge.c:4696 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.bitwise_xor` | — | — | có | iOS/AutoBridge.c:4697 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:40 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.blur` | — | — | có | iOS/AutoBridge.c:4978 | tests/handbook/regress58.lua:36; tests/handbook/shapes.lua:16; tests/imgops (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.bounding_rect` | — | — | có | iOS/AutoBridge.c:4884 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.canny` | — | — | có | iOS/AutoBridge.c:4728 | tests/cvapi (C); tests/cvreal (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.contour_area` | — | — | có | iOS/AutoBridge.c:4881 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.crop` | — | — | có | iOS/AutoBridge.c:4935 | tests/handbook/regress60.lua:13; tests/handbook/shapes.lua:17; tests/imgops (C); tests/integchain (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.cvt_color` | — | — | có | iOS/AutoBridge.c:4654 | tests/cvapi (C); tests/cvreal (C); tests/integchain (C); tests/stability (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.dilate` | — | — | có | iOS/AutoBridge.c:5164 | tests/handbook/shapes.lua:16; tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.erode` | — | — | có | iOS/AutoBridge.c:5163 | tests/handbook/shapes.lua:16; tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.find_contours` | — | — | có | iOS/AutoBridge.c:4831 | tests/cvapi (C); tests/cvreal (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.flip` | — | — | có | iOS/AutoBridge.c:4945 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.from_image` | — | — | có | iOS/AutoBridge.c:4810 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.gaussian_blur` | — | — | có | iOS/AutoBridge.c:5002 | tests/handbook/regress60.lua:13; tests/handbook/regress61.lua:45; tests/imgops (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.get_structuring_element` | — | — | có | iOS/AutoBridge.c:4796 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.histogram` | — | — | có | iOS/AutoBridge.c:5038 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.hough_circles` | — | — | có | iOS/AutoBridge.c:5165 | tests/handbook/shapes.lua:17; tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.hough_lines` | — | — | có | iOS/AutoBridge.c:5063 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.in_range` | — | — | có | iOS/AutoBridge.c:4673 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:41 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.match_template` | — | — | có | iOS/AutoBridge.c:4738 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.match_template_map` | — | — | có | iOS/AutoBridge.c:5084 | tests/handbook/shapes.lua:17; tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.median_blur` | — | — | có | iOS/AutoBridge.c:5016 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.min_max_loc` | — | — | có | iOS/AutoBridge.c:4746 | tests/compat/observed_pix2.lua:40; tests/cvapi (C); tests/cvreal (C); tests/imgops (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.morphology_ex` | — | — | có | iOS/AutoBridge.c:4701 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:40 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.normalize` | — | — | có | iOS/AutoBridge.c:5028 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.put_text` | — | — | có | iOS/AutoBridge.c:6120 → iOS/AutoBridge.c:3994 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.rectangle` | — | — | có | iOS/AutoBridge.c:4757 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:50 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.resize` | — | — | có | iOS/AutoBridge.c:4922 | tests/handbook/regress58.lua:36; tests/handbook/regress59.lua:9; tests/handbook/regress60.lua:13; tests/handbook/regress61.lua:45 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.rotate` | — | — | có | iOS/AutoBridge.c:4955 | tests/handbook/regress61.lua:45; tests/imgops (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.set_to` | — | — | có | iOS/AutoBridge.c:4779 | tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:39 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.threshold` | — | — | có | iOS/AutoBridge.c:4662 | tests/borrowed/memory.lua:23; tests/cvapi (C); tests/cvreal (C); tests/handbook/regress61.lua:39 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.to_image` | — | — | có | iOS/AutoBridge.c:4819 | tests/cvapi (C); tests/cvreal (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.version` | — | — | có | iOS/AutoBridge.c:4805 | tests/cvreal (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.warp_affine` | — | — | có | iOS/AutoBridge.c:5047 | tests/handbook/regress61.lua:45; tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `cv.warp_perspective` | — | — | có | iOS/AutoBridge.c:5115 | tests/imgops (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## debug

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `debug.debug` | có | có | có | Lua/compat/std.lua:336 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `debug.gethook` | có | có | có | iOS/AutoBridge.c:7122 | tests/handbook (C); tests/handbook-clang (C); tests/run (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `debug.getinfo` | có | có | có | Lua/ldblib.c:149 | tests/compat/lua53_chunks.lua:38; tests/compat/matrix_yolocommon.lua; tests/compat/system_sysmisc.lua:61; tests/compat/ts_values.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `debug.getlocal` | có | có | có | iOS/AutoBridge.c:6922 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:56; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `debug.getmetatable` | có | có | có | Lua/compat/std.lua:330 | tests/compat/observed_jscore.lua:12; tests/compat/observed_objs.lua:27; tests/compat_net/observed_asyncreq.lua:7; tests/compat/image.lua:41 | PC đạt (13 bài) | không | TEST-PASS |  |
| `debug.getregistry` | có | có | có | Lua/compat/std.lua:335 | tests/compat/observed_names1226.lua:19; tests/compat/objs_census.lua:206; tests/compat/std_new.lua:57; tests/extlibs-ssl (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `debug.getupvalue` | có | có | có | iOS/AutoBridge.c:6960 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:56; tests/compat_net/calls_net.lua:81; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `debug.getuservalue` | có | có | có | Lua/ldblib.c:65 | tests/compat/observed_cbase.lua:101 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.sethook` | có | có | có | iOS/AutoBridge.c:7035 | tests/compat/std_new.lua:55; tests/handbook (C); tests/handbook-clang (C); tests/luadebug (C); tests/device/std_check.lua:34 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `debug.setlocal` | có | có | có | iOS/AutoBridge.c:6942 | tests/compat/matrix_global.lua; tests/compat/matrix_std.lua; tests/luadebug (C); tests/run (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `debug.setmetatable` | có | có | có | Lua/ldblib.c:56 | tests/compat/std_new.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.setupvalue` | có | có | có | iOS/AutoBridge.c:6969 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:56; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `debug.setuservalue` | có | có | có | Lua/ldblib.c:77 | tests/compat/observed_cbase.lua:101 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.traceback` | có | có | có | Lua/ldblib.c:432 | tests/dataapi (C); tests/handbook/shapes.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `debug.upvalueid` | có | có | có | Lua/ldblib.c:298 | tests/compat/std_new.lua:57; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `debug.upvaluejoin` | có | có | có | Lua/ldblib.c:305 | tests/compat/matrix_global.lua; tests/compat/matrix_std.lua; tests/compat_net/calls_net.lua:81 | PC đạt (3 bài) | không | TEST-PASS |  |

## device

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `device.airplane_mode_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.airplane_mode_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.assistive_touch_off` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:47 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.assistive_touch_on` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:47 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.auto_brightness_off` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/calls_check.lua:20 | PC: từ chối: device.auto_brightness_off: chỉ có trên iOS, hoặc hệ thống từ chối; iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.auto_brightness_on` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/calls_check.lua:20 | PC: từ chối: device.auto_brightness_on: chỉ có trên iOS, hoặc hệ thống từ chối; iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.battery_level` | có | có | có | Lua/handbook/handbook.lua:736 → iOS/AutoBridge.c:3166 | tests/dataapi (C); tests/device/api_check.lua:46 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.battery_state` | có | có | có | Lua/handbook/handbook.lua:735 → iOS/AutoBridge.c:3164 | tests/dataapi (C); tests/handbook/device.lua:27 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.bluetooth_off` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.bluetooth_on` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.brightness` | có | có | có | iOS/AutoBridge.c:3169 | tests/dataapi (C); tests/device/system_check.lua:37 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.change_resolution` | có | có | có | Lua/compat/system.lua:247 → Lua/compat/system.lua:14 | tests/compat/system_root.lua:36; tests/device/rootsys_check.lua:48 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.data_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.data_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.disconnect_wifi` | có | có | có | Lua/compat/system.lua:280 → Lua/compat/system.lua:45 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.disconnect_wifi: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.flash` | — | — | có | iOS/AutoBridge.c:3259 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.flash_off` | có | có | có | Lua/handbook/handbook.lua:740 → iOS/AutoBridge.c:3259 | tests/handbook/device.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.flash_on` | có | có | có | Lua/handbook/handbook.lua:739 → iOS/AutoBridge.c:3259 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/device.lua:28; tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `device.forget_wifi` | có | có | có | Lua/compat/system.lua:241 → Lua/compat/system.lua:18 | tests/compat/hb_device.lua:14; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.developer.networking.HotspotConfiguration | TEST-PASS |  |
| `device.front_orien` | có | có | có | Lua/compat/system.lua:191 | tests/apicover (C); tests/auto (C); tests/compat/hb_device.lua:7; tests/handbook/device.lua:27; tests/device/api_check.lua:46 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.home_double_tap` | có | có | có | Lua/compat/system.lua:199 → iOS/AutoBridge.c:1259 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.home_tap` | có | có | có | Lua/compat/system.lua:198 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.idiom` | — | — | có | iOS/AutoBridge.c:3165 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.ifaddrs` | có | có | có | Lua/compat/system.lua:192 → Lua/compat/system.lua:14 | tests/borrowed/memory.lua:22; tests/compat/hb_device.lua:16; tests/compat/system.lua:36; tests/dataapi (C); tests/device/system_check.lua:31 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.is_airplane_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/observed_ask28.lua; tests/compat/matrix_act.lua; tests/compat/system.lua:45 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_assistive_touch_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_auto_brightness_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/matrix_act.lua; tests/device/calls_check.lua:20 | PC đạt (1 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `device.is_bluetooth_on` | có | có | có | Lua/compat/system.lua:184 → Lua/compat/system.lua:37 | tests/compat/observed_ask28.lua; tests/compat/matrix_act.lua; tests/compat/system.lua:45 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_data_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_mute_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/observed_ask28.lua; tests/compat/matrix_act.lua; tests/compat/system.lua:43 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_orien_locked` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/hb_device.lua:8; tests/compat/plain_system.lua:7; tests/compat/system.lua:44 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_reduce_motion_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_reduce_motion_slide_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/observed_ask28.lua; tests/compat/matrix_act.lua; tests/compat/system.lua:43 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_screen_locked` | có | có | có | Lua/handbook/handbook.lua:1735 → Lua/handbook/handbook.lua:1675 | tests/compat/hb_device.lua:8; tests/handbook (C); tests/handbook-clang (C); tests/handbook/system.lua:10; tests/device/api_check.lua:17 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.is_vpn_on` | có | có | có | Lua/handbook/handbook.lua:1652 → iOS/AutoBridge.c:3192 | tests/compat/vpn.lua:14; tests/device/api_check.lua:46 | PC đạt (1 bài); bộ kiểm iPhone đạt | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `device.is_wifi_on` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:179 | tests/compat/observed_ask28.lua; tests/compat/plain_system.lua:7 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.join_wifi` | có | có | có | Lua/compat/system.lua:274 → Lua/compat/system.lua:257 | tests/compat/hb_device.lua:13; tests/compat/plain_system.lua:7; tests/compat/system.lua:46; tests/handbook (C) | PC đạt (6 bài) | com.apple.developer.networking.HotspotConfiguration | TEST-PASS |  |
| `device.join_wifi_safe` = `device.join_wifi` | có | có | có | Lua/compat/system.lua:274 → Lua/compat/system.lua:257 | tests/compat/hb_device.lua:13; tests/compat/plain_system.lua:7; tests/compat/system.lua:46; tests/handbook (C) | PC đạt (6 bài) | không | UNVERIFIED | quét hoặc nối Wi-Fi: đổi trạng thái mạng và trả tên mạng riêng, không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.join_wifi_unsafe` | có | có | có | Lua/compat/system.lua:274 → Lua/compat/system.lua:257 | tests/compat/system_zcalls.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `device.list_scanned_wifi` | có | có | có | Lua/compat/system.lua:263 → Lua/compat/system.lua:9 | tests/compat/observed_ask28.lua; tests/compat/plain_system.lua:7; tests/compat/system.lua:46 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.lock_orien` | có | có | có | Lua/compat/system.lua:190 → Lua/compat/system.lua:185 | tests/compat/system.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.lock_screen` | có | có | có | Lua/compat/system.lua:234 → iOS/AutoBridge.c:6117 | tests/auto (C); tests/device/api_check.lua:50 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.model` | — | — | có | iOS/AutoBridge.c:3162 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.mute_off` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.mute_on` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.name` | có | có | có | iOS/AutoBridge.c:3161 | tests/apicover (C); tests/dataapi (C); tests/device/api_check.lua:49 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.orientation` | — | — | có | iOS/AutoBridge.c:3170 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.play_sound` | có | có | có | Lua/compat/system.lua:232 → Lua/compat/system.lua:18 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `device.reduce_motion_off` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:48 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.reduce_motion_on` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:48 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.reduce_motion_slide_off` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.reduce_motion_slide_on` | có | có | có | Lua/compat/system.lua:185 → Lua/compat/system.lua:45 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.reset_idle` | có | có | có | Lua/compat/system.lua:234 → iOS/AutoBridge.c:3266 | tests/compat/matrix_act.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.reset_resolution` | có | có | có | Lua/compat/system.lua:251 → Lua/compat/system.lua:243 | tests/compat/system_root.lua:38 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `device.scan_wifi` | có | có | có | Lua/compat/system.lua:271 → Lua/compat/system.lua:264 | tests/compat/system.lua:46; tests/device/system_check.lua:50 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | quét hoặc nối Wi-Fi: đổi trạng thái mạng và trả tên mạng riêng, không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.scan_wifi_safe` = `device.scan_wifi` | có | có | có | Lua/compat/system.lua:271 → Lua/compat/system.lua:264 | tests/compat/system.lua:46 | PC đạt (1 bài) | không | UNVERIFIED | quét hoặc nối Wi-Fi: đổi trạng thái mạng và trả tên mạng riêng, không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.scan_wifi_unsafe` = `device.scan_wifi` | có | có | có | Lua/compat/system.lua:271 → Lua/compat/system.lua:264 | tests/compat/system.lua:46 | PC đạt (1 bài) | không | UNVERIFIED | quét hoặc nối Wi-Fi: đổi trạng thái mạng và trả tên mạng riêng, không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.screen_scale` | — | — | có | iOS/AutoBridge.c:3167 | tests/dataapi (C); tests/device/ts_check.lua:30 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.screen_size` | — | — | có | iOS/AutoBridge.c:3297 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.serial_number` | có | có | có | Lua/handbook/handbook.lua:1731 | tests/compat/hb_device.lua:11; tests/handbook/system.lua:10; tests/device/api_check.lua:16 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.set_autolock_time` | có | có | có | Lua/compat/system.lua:213 → Lua/compat/system.lua:22 | tests/compat/system.lua:17; tests/compat/system_root.lua:42; tests/handbook/system.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.set_brightness` | có | có | có | Lua/compat/system.lua:209 → Lua/compat/system.lua:22 | tests/dataapi (C); tests/device/system_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.set_name` | có | có | có | Lua/compat/system.lua:212 → Lua/compat/system.lua:18 | tests/compat/system_root.lua:42; tests/handbook/system.lua:14; tests/device/api_check.lua:49 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.set_volume` | có | có | có | Lua/compat/system.lua:210 → Lua/compat/system.lua:204 | tests/compat/matrix_act.lua:17; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `device.start_join_wifi` | có | có | có | Lua/compat/system.lua:270 → Lua/compat/system.lua:257 | tests/compat/system_zcalls.lua:22 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `device.start_scan_wifi` | có | có | có | Lua/compat/system.lua:269 → Lua/compat/system.lua:264 | tests/compat/system.lua:47 | PC đạt (1 bài) | không | UNVERIFIED | quét hoặc nối Wi-Fi: đổi trạng thái mạng và trả tên mạng riêng, không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.stop_sound` | có | có | có | Lua/compat/system.lua:234 → iOS/AutoBridge.c:3293 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lời gọi nào cũng bấm, lắc, rung, phát tiếng, khoá máy, nghe máy hoặc thêm ảnh: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.system_version` | — | — | có | iOS/AutoBridge.c:3163 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.turn_off_airplane` = `device.airplane_mode_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_off_bluetooth` = `device.bluetooth_off` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_off_data` = `device.data_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_off_vpn` = `device.vpn_off` | có | có | có | Lua/handbook/handbook.lua:1767 → Lua/handbook/handbook.lua:1675 | tests/compat/vpn.lua:16; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `device.turn_off_wifi` = `device.wifi_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_on_airplane` = `device.airplane_mode_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_on_bluetooth` = `device.bluetooth_on` | có | có | có | Lua/compat/system.lua:234 → Lua/compat/system.lua:235 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_on_data` = `device.data_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_on_vpn` = `device.vpn_on` | có | có | có | Lua/handbook/handbook.lua:1766 | tests/compat/vpn.lua:14; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `device.turn_on_wifi` = `device.wifi_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.type` | có | có | có | Lua/compat/std.lua:3 → iOS/AutoBridge.c:3270 | tests/compat/observed_spd.lua:37; tests/dataapi (C); tests/device/system_check.lua:29 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.udid` | có | có | có | Lua/handbook/handbook.lua:1731 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:16 | PC: từ chối: device.udid: hệ thống không trả lời; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `device.unlock_orien` | có | có | có | Lua/compat/system.lua:190 → Lua/compat/system.lua:185 | tests/compat/system.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.unlock_screen` | có | có | có | Lua/compat/system.lua:239 → Lua/handbook/handbook.lua:1747 | tests/compat/hb_device.lua:10; tests/handbook/system.lua:10; tests/device/api_check.lua:50 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `device.vendor_id` | — | — | có | iOS/AutoBridge.c:3171 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.vibrate` | — | — | có | Lua/compat/system.lua:234 → iOS/AutoBridge.c:3263 | tests/compat/matrix_act.lua; tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `device.vibrator` = `device.vibrate` | có | có | có | Lua/compat/system.lua:234 → iOS/AutoBridge.c:3263 | tests/compat/matrix_act.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.volume` | có | có | có | Lua/compat/system.lua:211 → Lua/compat/system.lua:18 | tests/compat/observed_ask28.lua; tests/compat/matrix_act.lua:17; tests/dataapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.vpn_off` | có | có | có | Lua/handbook/handbook.lua:1767 → Lua/handbook/handbook.lua:1675 | tests/compat/vpn.lua:16; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.vpn_on` | có | có | có | Lua/handbook/handbook.lua:1766 | tests/compat/vpn.lua:14; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.wifi_info` | có | có | có | Lua/handbook/handbook.lua:1746 → Lua/handbook/handbook.lua:1675 | tests/compat/hb_device.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/handbook/system.lua:14; tests/device/api_check.lua:46 | PC đạt (5 bài); bộ kiểm iPhone đạt | com.apple.developer.networking.wifi-info + quyền Vị trí | TEST-PASS |  |
| `device.wifi_mac` | có | có | có | Lua/handbook/handbook.lua:1731 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/matrix_check.lua:12 | PC: từ chối: device.wifi_mac: hệ thống không trả lời; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `device.wifi_off` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.wifi_on` | có | có | có | Lua/compat/system.lua:207 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED | lời gọi nào cũng đổi cài đặt của máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `device.wifi_operation_info` | có | có | có | Lua/compat/system.lua:262 | tests/compat/observed_ask28.lua; tests/compat/plain_system.lua:7; tests/compat/system.lua:47; tests/compat/system_zcalls.lua:21; tests/device/system_check.lua:50 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## dialog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `dialog.alert` | — | — | có | Lua/handbook/handbook.lua:1544 → Lua/handbook/handbook.lua:1536 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.choose` | — | — | có | Lua/handbook/handbook.lua:1558 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.confirm` = `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1554 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.input` | — | — | có | Lua/handbook/handbook.lua:1555 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.number` | — | — | có | Lua/handbook/handbook.lua:1562 → iOS/AutoBridge.c:4361 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.ok` | — | — | có | Lua/handbook/handbook.lua:1556 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.prompt` | — | — | có | Lua/handbook/handbook.lua:1549 → Lua/handbook/handbook.lua:1536 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `dialog.register_record_notification` = `register_record_notification` | có | có | có | Lua/compat/input.lua:395 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `dialog.unregister_record_notification` = `unregister_record_notification` | có | có | có | Lua/compat/input.lua:396 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1557 → Lua/handbook/handbook.lua:1554 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## dpopen

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `dpopen.async_run_write` | có | có | có | Lua/compat/std_extra.lua:307 → Lua/compat/std.lua:51 | tests/compat/calls_programs.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `dpopen.close` | có | có | có | Lua/compat/std_proc.c:340 | tests/compat/std_new.lua:19; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `dpopen.getfd` | có | có | có | Lua/compat/std_proc.c:329 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `dpopen.getpid` | có | có | có | Lua/compat/std_proc.c:330 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/compat/popen_full.lua:26; tests/compat/std_new.lua:19 | PC đạt (6 bài) | không | TEST-PASS |  |
| `dpopen.isdpopen` | có | có | có | Lua/compat/std_proc.c:331 | tests/compat/std_new.lua:19; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `dpopen.open` | có | có | có | Lua/compat/std_extra.lua:301 → Lua/compat/std.lua:51 | tests/compat/popen_full.lua:26; tests/compat/std_new.lua:19; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `dpopen.setnonblock` | có | có | có | Lua/compat/std_proc.c:332 | tests/compat/observed_cbase.lua:66; tests/compat/observed_refstd_tasks.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `dpopen.start` | có | có | có | Lua/compat/std_extra.lua:302 → Lua/compat/std.lua:51 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `dpopen.wclose` | có | có | có | Lua/compat/std_proc.c:335 | tests/compat/std_new.lua:19; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## ethconf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ethconf.get_config` | — | có NEW | có | Lua/compat/system_net.lua:167 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:26; tests/compat/system_sysmisc.lua:47 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ethconf.interfaces` | — | có NEW | có | Lua/compat/system_net.lua:160 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ethconf.set_config` | — | có NEW | có | Lua/compat/system_net.lua:179 → Lua/compat/system_net.lua:20 | tests/compat/system_sysmisc.lua:45; tests/device/sysmisc_check.lua:51 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | đường ghi mới chạy với bản giả trên PC (docs/ORIGINAL-20261225.md “set_config”) |

## ffi

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ffi.abi` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.addressof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.alignof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.cast` | có | có | có |  | tests/ffi/observed_ask_cdata.lua:19; tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:12; tests/ffi/calls_ffi.lua:11; tests/device/ffi_check.lua:16 | PC đạt (8 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ffi.cdef` | có | có | có |  | tests/ffi/blocks.lua:11; tests/ffi/calls_ffi.lua:7; tests/ffi/dispatch.lua:3; tests/ffi/enums.lua:2; tests/device/ax_check.lua:8 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | cần mốc đối chiếu |
| `ffi.copy` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.errno` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.eval` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.fill` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.gc` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.istype` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.load` | có | có | có |  | tests/ffi/calls_ffi.lua:8; tests/ffi/matrix_ready.lua:19; tests/ffi/threads.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `ffi.metatype` | có | có | có |  | tests/ffi/calls_ffi.lua:7; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `ffi.new` | có | có | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:8; tests/ffi/calls_ffi.lua:11; tests/device/ffi_check.lua:15 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ffi.offsetof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.sizeof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.string` | có | có | có |  | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:9; tests/ffi/dispatch.lua:9; tests/ffi/matrix_alien.lua; tests/device/ffi_check.lua:15 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ffi.tonumber` | có | có | có |  | tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:15; tests/ffi/calls_ffi.lua:11; tests/ffi/enums.lua:4; tests/device/ax_check.lua:9 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ffi.toretval` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.type` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.typeof` | có | có | có |  | tests/ffi/observed_objc.lua:40; tests/ffi/cdata_order.lua:3; tests/ffi/enums.lua:5; tests/ffi/matrix_alien.lua | PC đạt (4 bài) | không | TEST-PASS |  |

## file

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `file.appends` | có | có | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2907 | tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:7; tests/device/root_check.lua:28 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.attrs` | có | có | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/borrowed/memory.lua:13; tests/compat/js_origpath.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (11 bài) | không | TEST-PASS |  |
| `file.chdir` | có | có | có | Lua/compat/std.lua:138 → Lua/compat/std.c:105 | tests/compat/observed_n4sys.lua:24; tests/compat/codex_file.lua:5; tests/compat/codex_json.lua:34; tests/compat/codex_plist.lua:45 | PC đạt (11 bài) | không | TEST-PASS |  |
| `file.copy` | có | có | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:36; tests/compat/observed_n4sys.lua:12; tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:70; tests/device/root_check.lua:43 | PC đạt (13 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.crc32` | có | có | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `file.currentdir` | có | có | có | Lua/handbook/handbook.lua:229 → iOS/AutoBridge.c:7408 | tests/compat/observed_backends.lua:6; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:5; tests/compat/observed_jsnode.lua:169; tests/device/calls_check.lua:4 | PC đạt (64 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `file.exists` | có | có | có | Lua/compat/std.lua:154 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat_net/observed_refstd_net.lua; tests/device/calls_check.lua:23 | PC đạt (18 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `file.find` | có | có | có | Lua/handbook/handbook.lua:387 → iOS/AutoBridge.c:3031 | tests/compat/observed_cbase.lua:95; tests/compat/observed_n4sys.lua:21; tests/borrowed/memory.lua:10; tests/compat/codex_file.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |
| `file.get_line` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | TEST-PASS |  |
| `file.get_lines` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/borrowed/memory.lua:11 | PC đạt (9 bài) | không | TEST-PASS |  |
| `file.insert_line` | có | có | có | Lua/compat/std.lua:177 → Lua/handbook/handbook.lua:371 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/borrowed/memory.lua:12; tests/fileapi (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `file.insert_lines` | có | có | có | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 | tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | MISMATCH | đối số sai: bản gốc báo lỗi sau khi đã làm hỏng tệp, ở đây báo trước (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `file.is_deletable` | có | có | có | Lua/compat/std.lua:163 → Lua/compat/std_proc.c:512 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:33; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:21 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.is_dir` | có | có | có | Lua/compat/std.lua:159 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/compat/std_shell.lua:169; tests/fileapi (C); tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `file.is_executable` | có | có | có | Lua/compat/std.lua:163 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C); tests/device/std_check.lua:14 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.is_file` | có | có | có | Lua/compat/std.lua:160 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.is_readable` | có | có | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.is_symlink` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.is_writable` | có | có | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.lattrs` | có | có | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:39; tests/hb (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.line_count` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | TEST-PASS |  |
| `file.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/device.lua:34; tests/device/root_check.lua:45 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.list` | có | có | có | Lua/compat/std.lua:164 → iOS/AutoBridge.c:2977 | tests/compat/observed_n4sys.lua:15; tests/compat/observed_spd.lua:33; tests/apicover (C); tests/borrowed/memory.lua:10; tests/device/root_check.lua:37 | PC đạt (18 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.md5` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/borrowed/memory.lua:13; tests/compat/codex_file.lua:71; tests/fileapi (C) | PC đạt (9 bài) | không | TEST-PASS |  |
| `file.mkdir_p` | có | có | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:24; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:33; tests/compat/observed_jsnode.lua:169; tests/device/root_check.lua:42 | PC đạt (53 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.move` | có | có | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:37; tests/compat/observed_n4sys.lua:11; tests/compat/codex_file.lua:70; tests/fileapi (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `file.path.add_component` = `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:49 | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.path.add_extension` = `path_add_extension` | có | có | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.path.components` = `path_components` | có | có | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.path.extension` = `path_extension` | có | có | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:69; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.path.find` | có | có | có | Lua/compat/std.lua:223 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file.path.last_component` = `path_last_component` | có | có | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `file.path.normalize` = `path_normalize` | có | có | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/compat/observed_refstd_file.lua; tests/compat/codex_file.lua:7; tests/device/std_check.lua:21 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.path.remove_extension` = `path_remove_extension` | có | có | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.path.remove_last_component` = `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.path.resolve_symlinks` = `path_resolve_symlinks` | có | có | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1971 | tests/compat/observed_cbase.lua:84; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:21 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.reads` | có | có | có | Lua/compat/std.lua:155 → iOS/AutoBridge.c:2878 | tests/compat/observed_1223.lua:14; tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat_net/observed_refstd_net.lua; tests/device/net_check.lua:36 | PC đạt (34 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.remove` | có | có | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:37; tests/compat/observed_files.lua:33; tests/compat/observed_n4sys.lua:49; tests/apicover (C) | PC đạt (33 bài) | không | TEST-PASS |  |
| `file.remove_line` | có | có | có | Lua/compat/std.lua:174 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `file.set_line` | có | có | có | Lua/compat/std.lua:176 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `file.set_lines` | có | có | có | Lua/compat/std.lua:183 → Lua/handbook/handbook.lua:378 | tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:64; tests/fileapi (C); tests/handbook (C); tests/device/std_check.lua:22 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.sha1` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/codex_file.lua:72; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `file.sha256` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `file.sha512` | có | có | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.size` | có | có | có | Lua/compat/std.lua:72 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/std_new.lua:17; tests/compat_net/download.lua:23; tests/device/root_check.lua:28 | PC đạt (15 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_files.lua:69; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `file.unzip` | có | có | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/handbook (C); tests/device/root_check.lua:48 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | MISMATCH | tên có dấu giữ dạng trong tệp zip, bản gốc ghi dạng tách NFD (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `file.writes` | có | có | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2906 | tests/compat/observed_1223.lua:14; tests/compat/observed_cy.lua:42; tests/compat/observed_n4net.lua:33; tests/compat/observed_names2.lua:4; tests/device/api_check.lua:53 | PC đạt (39 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `file.zip` | có | có | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/compat/std_more.lua:48; tests/device/root_check.lua:48 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## file_manager

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `file_manager.append` | — | — | có | iOS/AutoBridge.c:2907 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.appends` = `file.appends` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2907 | tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:7 | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.attrs` = `file.attrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/borrowed/memory.lua:13; tests/compat/js_origpath.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (11 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.base` | — | — | có | iOS/AutoBridge.c:6091 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.chdir` = `file.chdir` | — | — | có | Lua/compat/std.lua:138 → Lua/compat/std.c:105 | tests/compat/observed_n4sys.lua:24; tests/compat/codex_file.lua:5; tests/compat/codex_json.lua:34; tests/compat/codex_plist.lua:45 | PC đạt (11 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.copy` = `file.copy` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:36; tests/compat/observed_n4sys.lua:12; tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:70 | PC đạt (13 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.crc` = `file.crc32` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.crc32` = `file.crc32` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.currentdir` = `file.currentdir` | — | — | có | Lua/handbook/handbook.lua:229 → iOS/AutoBridge.c:7408 | tests/compat/observed_backends.lua:6; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:5; tests/compat/observed_jsnode.lua:169 | PC đạt (64 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.dir` | — | — | có | iOS/AutoBridge.c:6089 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.exist` = `file.exists` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat_net/observed_refstd_net.lua | PC đạt (18 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.exists` = `file.exists` | — | — | có | Lua/compat/std.lua:154 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat_net/observed_refstd_net.lua | PC đạt (18 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.ext` | — | — | có | iOS/AutoBridge.c:6090 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.find` = `file.find` | — | — | có | Lua/handbook/handbook.lua:387 → iOS/AutoBridge.c:3031 | tests/compat/observed_cbase.lua:95; tests/compat/observed_n4sys.lua:21; tests/borrowed/memory.lua:10; tests/compat/codex_file.lua:7 | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.find_in_dir` | — | — | có | iOS/AutoBridge.c:6081 → iOS/AutoBridge.c:2913 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.get_line` = `file.get_line` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.get_lines` = `file.get_lines` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/borrowed/memory.lua:11 | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.insert_line` = `file.insert_line` | — | — | có | Lua/compat/std.lua:177 → Lua/handbook/handbook.lua:371 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/borrowed/memory.lua:12; tests/fileapi (C) | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.insert_lines` = `file.insert_lines` | — | — | có | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 | tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_deletable` = `file.is_deletable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std_proc.c:512 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:33; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_dir` = `file.is_dir` | — | — | có | Lua/compat/std.lua:159 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/compat/std_shell.lua:169; tests/fileapi (C); tests/handbook (C) | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_executable` = `file.is_executable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_file` = `file.is_file` | — | — | có | Lua/compat/std.lua:160 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_link` | — | — | có | iOS/AutoBridge.c:2913 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.is_readable` = `file.is_readable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_symlink` = `file.is_symlink` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.is_writable` = `file.is_writable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.lattrs` = `file.lattrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:39; tests/hb (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.line_count` = `file.line_count` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.link` = `file.link` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/device.lua:34 | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.list` = `file.list` | — | — | có | Lua/compat/std.lua:164 → iOS/AutoBridge.c:2977 | tests/compat/observed_n4sys.lua:15; tests/compat/observed_spd.lua:33; tests/apicover (C); tests/borrowed/memory.lua:10 | PC đạt (18 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.md` = `file.md5` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/borrowed/memory.lua:13; tests/compat/codex_file.lua:71; tests/fileapi (C) | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.md5` = `file.md5` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/borrowed/memory.lua:13; tests/compat/codex_file.lua:71; tests/fileapi (C) | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.mkdir` | — | — | có | iOS/AutoBridge.c:2938 | tests/apicover (C); tests/compat/ts_actions.lua:113; tests/fileapi (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.mkdir_p` = `file.mkdir_p` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:24; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:33; tests/compat/observed_jsnode.lua:169 | PC đạt (53 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.mode` | — | — | có | iOS/AutoBridge.c:2914 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.move` = `file.move` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:37; tests/compat/observed_n4sys.lua:11; tests/compat/codex_file.lua:70; tests/fileapi (C) | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.mtime` | — | — | có | iOS/AutoBridge.c:2917 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.name` | — | — | có | iOS/AutoBridge.c:6088 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.add_component` = `path_add_component` | — | — | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:49 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.add_extension` = `path_add_extension` | — | — | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.components` = `path_components` | — | — | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.extension` = `path_extension` | — | — | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:69; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.find` = `file.path.find` | — | — | có | Lua/compat/std.lua:223 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.last_component` = `path_last_component` | — | — | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.normalize` = `path_normalize` | — | — | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/compat/observed_refstd_file.lua; tests/compat/codex_file.lua:7 | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.remove_extension` = `path_remove_extension` | — | — | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.remove_last_component` = `path_remove_last_component` | — | — | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.path.resolve_symlinks` = `path_resolve_symlinks` | — | — | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1971 | tests/compat/observed_cbase.lua:84; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.read` | — | — | có | iOS/AutoBridge.c:2878 | tests/borrowed/memory.lua:11; tests/compat_net/http.lua:25; tests/dataapi (C); tests/fileapi (C) | PC đạt (16 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.read_lines` | — | — | có | iOS/AutoBridge.c:3070 | tests/borrowed/memory.lua:11; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.reads` = `file.reads` | — | — | có | Lua/compat/std.lua:155 → iOS/AutoBridge.c:2878 | tests/compat/observed_1223.lua:14; tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat_net/observed_refstd_net.lua | PC đạt (34 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.relative` | — | — | có | iOS/AutoBridge.c:6101 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.remove` = `file.remove` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:37; tests/compat/observed_files.lua:33; tests/compat/observed_n4sys.lua:49; tests/apicover (C) | PC đạt (33 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.remove_line` = `file.remove_line` | — | — | có | Lua/compat/std.lua:174 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.save` | — | — | có | iOS/AutoBridge.c:6100 → iOS/AutoBridge.c:2906 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.set_line` = `file.set_line` | — | — | có | Lua/compat/std.lua:176 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.set_lines` = `file.set_lines` | — | — | có | Lua/compat/std.lua:183 → Lua/handbook/handbook.lua:378 | tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:64; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.sha` = `file.sha1` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/codex_file.lua:72; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.sha1` = `file.sha1` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/codex_file.lua:72; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.sha256` = `file.sha256` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.sha512` = `file.sha512` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:29 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.size` = `file.size` | — | — | có | Lua/compat/std.lua:72 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/std_new.lua:17; tests/compat_net/download.lua:23 | PC đạt (15 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.touch` = `file.touch` | — | — | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_files.lua:69; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.type` | — | — | có | iOS/AutoBridge.c:6092 → iOS/AutoBridge.c:2913 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.unzip` = `file.unzip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/handbook (C) | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.write` | — | — | có | iOS/AutoBridge.c:2906 | tests/apicover (C); tests/borrowed/memory.lua:3; tests/compat/system.lua:49; tests/compat/system_root.lua:24 | PC đạt (22 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.writes` = `file.writes` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2906 | tests/compat/observed_1223.lua:14; tests/compat/observed_cy.lua:42; tests/compat/observed_n4net.lua:33; tests/compat/observed_names2.lua:4 | PC đạt (39 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `file_manager.zip` = `file.zip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/compat/std_more.lua:48 | PC đạt (12 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## ftp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ftp.cmd` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_refstd_net.lua:4; tests/compat_net/calls_net.lua:32; tests/ftplua (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `ftp.download` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:36; tests/compat_net/ftp.lua:14; tests/ftplua (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `ftp.list` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:38; tests/compat_net/observed_refstd_net.lua; tests/compat_net/ftp.lua:12 | PC đạt (3 bài) | không | TEST-PASS |  |
| `ftp.rmf` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:38; tests/compat_net/observed_refstd_net.lua; tests/compat_net/ftp.lua:11 | PC đạt (3 bài) | không | TEST-PASS |  |
| `ftp.size` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:34; tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:30; tests/compat_net/ftp.lua:9 | PC đạt (4 bài) | không | TEST-PASS |  |
| `ftp.upload` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:34; tests/compat_net/observed_refstd_net.lua:5; tests/ftplua (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## gamepad

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `gamepad.connect` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:25; tests/compat/hb_input.lua:19; tests/compat/input.lua:101; tests/compat/objs_census.lua:240; tests/device/input_check.lua:131 | PC đạt (6 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |

## gps

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `gps.clear` | có | có | có | Lua/compat/system.lua:171 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | com.apple.locationd.simulation | TEST-PASS |  |
| `gps.fake` | có | có | có | Lua/compat/system.lua:171 → Lua/compat/std.c:105 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | com.apple.locationd.simulation | TEST-PASS |  |

## http

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `http.cookies_for_url` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:6; tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:37; tests/compat_net/stream.lua:39; tests/device/net_check.lua:23 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.copy` | có | có | có | Lua/handbook/handbook.lua:334 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `http.copy_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.delete` | có | có | có | Lua/handbook/handbook.lua:1665 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/dataapi (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `http.delete_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.download` | có | có | có | Lua/handbook/handbook.lua:945 → Lua/handbook/handbook.lua:12 | tests/compat_net/download.lua:4; tests/compat_net/oldtls.lua:57; tests/dataapi (C); tests/handbook (C); tests/device/net_check.lua:36 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.escape` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.form_urlencoded_to_table` | có | có | có | Lua/compat/net.lua:80 → Lua/compat/std.c:105 | tests/compat_net/http.lua:32; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `http.get` | có | có | có | Lua/handbook/handbook.lua:939 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/borrowed/memory.lua:20; tests/compat/codex_http.lua:3; tests/device/api_check.lua:44 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.get_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/observed_asyncreq.lua:20; tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua; tests/compat/objs_census.lua:222; tests/device/net_check.lua:27 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.head` | có | có | có | Lua/handbook/handbook.lua:15 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:16; tests/dataapi (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `http.head_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.lock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.lock_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.mkcol` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.mkcol_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.move` | có | có | có | Lua/handbook/handbook.lua:335 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `http.move_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.new_proxy_session` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_ask_http.lua:19; tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_refstd_net.lua:50; tests/compat_net/http.lua:38; tests/device/net_check.lua:27 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.options` | có | có | có | Lua/handbook/handbook.lua:114 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `http.options_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.patch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.patch_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.post` | có | có | có | Lua/handbook/handbook.lua:942 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:18; tests/compat_net/observed_netrest.lua:9; tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/device/net_check.lua:50 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.post_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10; tests/compat_net/stream.lua:17 | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.propfind` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.propfind_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.proppatch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.proppatch_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.put` | có | có | có | Lua/handbook/handbook.lua:120 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_refstd_net.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:15; tests/compat_net/many.lua:16 | PC đạt (8 bài) | không | TEST-PASS |  |
| `http.put_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.request` | có | có | có | Lua/compat/net.lua:81 → iOS/AutoBridge.c:3672 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:28; tests/compat_net/stream.lua:38; tests/dataapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.request_stream` | có | có | có | Lua/compat/net.lua:88 → Lua/compat/net.lua:78 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.sse` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:27; tests/device/net_check.lua:35 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `http.table_to_form_urlencoded` | có | có | có | Lua/handbook/handbook.lua:1004 → Lua/handbook/handbook.lua:12 | tests/compat_net/observed_ask_http.lua; tests/compat/codex_http.lua:3; tests/compat_net/http.lua:34; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `http.trace` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `http.trace_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.unescape` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:31; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `http.unlock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `http.unlock_stream` | có | có | có | Lua/compat/net.lua:86 → Lua/compat/net.lua:78 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

## image

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `image.compare` | — | — | có | iOS/AutoBridge.c:4124 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image.is` | có | có | có | iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:120; tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:7 | PC đạt (11 bài) | không | TEST-PASS |  |
| `image.is_two_color_in_offset` | có | có | có | Lua/compat/image.c:25 | tests/compat/image_observed.lua:22; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image.load_cgimage` | có | có | có | Lua/compat/image.c:320 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:44 | PC: từ chối: image.load_cgimage: invalid CGImageRef.; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image.load_data` | có | có | có | iOS/AutoBridge.c:3967 | tests/dataapi (C); tests/engine (C); tests/device/image_check.lua:13 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image.load_file` | có | có | có | iOS/AutoBridge.c:3939 | tests/dataapi (C); tests/roothelper (C); tests/device/calls_check.lua:12 | PC đạt (2 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `image.load_matrix` | có | có | có | Lua/compat/image.c:121 | tests/compat/observed_refcv_more.lua; tests/compat/image.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image.load_pixels_data` | có | có | có | Lua/compat/image.c:31 | tests/compat/observed_cvn.lua:1348; tests/compat/observed_refcv_more.lua; tests/paddle/real.lua:11; tests/run (C) | PC đạt (6 bài) | không | MISMATCH | bản gốc đọc 4 byte là điểm ảnh 10 bit mở rộng của màn hình (mỗi kênh (v - 384) / 2, kẹp 0..255); ở đây là B, G, R, A đúng như screen.surfbytes của ta trả (cố ý) (tests/compat/observed_refcv_more.lua, docs/ORIGINAL-20261225.md) |
| `image.load_uiimage` | có | có | có | Lua/compat/image.c:321 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:45 | PC: từ chối: image.load_uiimage: invalid UIImage.; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `image.merge` | — | — | có | iOS/AutoBridge.c:4183 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `image.new` | có | có | có | iOS/AutoBridge.c:3918 | tests/compat/image_observed.lua:104; tests/compat/observed_ask28.lua:166; tests/compat/observed_backends.lua:28; tests/compat/observed_behav3.lua:2655; tests/device/calls_check.lua:11 | PC đạt (76 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `image.new_text_image` | có | có | có | iOS/AutoBridge.c:3994 | tests/compat/observed_pix2.lua:35; tests/dataapi (C); tests/device/image_check.lua:19 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image.oper_merge` | có | có | có | Lua/handbook/handbook.lua:1360 → Lua/handbook/handbook.lua:12 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `image.release_cgimage` | có | có | có | Lua/compat/image.c:322 | tests/compat/observed_ask28.lua; tests/device/image_check.lua:44 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image.release_uiimage` = `image.release_cgimage` | có | có | có | Lua/compat/image.c:322 | tests/compat/observed_ask28.lua; tests/device/image_check.lua:45 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `image.type` | có | có | có | Lua/compat/image.lua:12 → iOS/AutoBridge.c:4078 | tests/compat/image_observed.lua:120; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `image.vision_supported_recognition_languages` | có | có | có | Lua/handbook/handbook.lua:1405 → iOS/AutoBridge.c:7489 | tests/handbook/regress61.lua:31; tests/device/image_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## io

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `io.close` | có | có | có | Lua/liolib.c:229 | tests/compat_net/matrix_files.lua; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `io.flush` | có | có | có | Lua/liolib.c:776 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.input` | có | có | có | Lua/liolib.c:349 | tests/compat_net/matrix_files.lua; tests/ctlflow (C); tests/roothelper (C); tests/roothelper/files.lua:19 | PC đạt (4 bài) | không | TEST-PASS |  |
| `io.lines` | có | có | có | Lua/liolib.c:400 | tests/borrowed (C); tests/borrowed/memory.lua:14; tests/ctlflow (C); tests/cvfeat/cases.lua:26 | PC đạt (15 bài) | không | TEST-PASS |  |
| `io.open` | có | có | có | Lua/liolib.c:280 | tests/compat/observed_cv_h264.lua:10; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_more.lua:601; tests/compat/observed_cv_obj.lua:100; tests/device/calls_check.lua:4 | PC đạt (75 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `io.output` | có | có | có | Lua/liolib.c:354 | tests/compat_net/matrix_files.lua; tests/ctlflow (C); tests/roothelper (C); tests/roothelper/files.lua:19 | PC đạt (4 bài) | không | TEST-PASS |  |
| `io.popen` | có | có | có | Lua/compat/std.lua:281 → Lua/compat/std.lua:30 | tests/compat/observed_n4sys.lua:47; tests/compat/csafe.lua:37; tests/compat/popen_full.lua:17; tests/compat/std_new.lua:17; tests/device/std_check.lua:26 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `io.read` | có | có | có | Lua/liolib.c:638 | tests/compat_net/matrix_files.lua; tests/ctlflow (C); tests/roothelper (C); tests/roothelper/files.lua:19 | PC đạt (4 bài) | không | TEST-PASS |  |
| `io.tmpfile` | có | có | có | Lua/liolib.c:314 | tests/compat/observed_cbase.lua:101; tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_ready.lua:63; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `io.type` | có | có | có | Lua/liolib.c:164 | tests/compat/matrix_posixproc.lua:29; tests/compat/popen_full.lua:31; tests/compat/std_shell.lua:47; tests/extlibs/upstream_posix.lua:19 | PC đạt (6 bài) | không | TEST-PASS |  |
| `io.write` | có | có | có | Lua/liolib.c:720 | tests/compat_net/matrix_files.lua; tests/roothelper (C); tests/roothelper/files.lua:19 | PC đạt (3 bài) | không | TEST-PASS |  |

## json

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `json.decode` | có | có | có | Lua/compat/std.lua:123 → iOS/AutoBridge.c:2504 | tests/compat/observed_dc.lua:19; tests/compat/observed_refstd_sz_json.lua; tests/compat/observed_spd.lua:6; tests/compat_net/observed_asyncreq.lua:12; tests/device/input_check.lua:100 | PC đạt (31 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `json.decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `json.decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `json.decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `json.decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `json.dump` | — | — | có | iOS/AutoBridge.c:6111 → iOS/AutoBridge.c:2906 | tests/compat/codex_json.lua:33; tests/fileapi (C); tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `json.encode` | có | có | có | Lua/compat/std.lua:117 → third_party/lua-cjson/lua_cjson.c:2124 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_dc.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/observed_uielem.lua:8; tests/device/ax_check.lua:37 | PC đạt (36 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `json.encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `json.encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `json.encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `json.encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `json.encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `json.encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `json.encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `json.encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `json.encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `json.encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `json.load` | — | — | có | iOS/AutoBridge.c:6109 → iOS/AutoBridge.c:2878 | tests/compat/codex_json.lua:33; tests/fileapi (C); tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `json.new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |

## key

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `key.connect_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:60; tests/compat/input.lua:95 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.connect_keyboard` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:41; tests/compat/hb_input.lua:17; tests/compat/input.lua:91; tests/compat/objs_census.lua:240; tests/device/input_check.lua:129 | PC đạt (6 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.disconnect_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:298 | tests/compat/observed_behav1225.lua:16; tests/compat/input.lua:96 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.down` | có | có | có | Lua/compat/input.lua:238 → iOS/AutoBridge.c:618 | tests/compat/observed_n4touch.lua:188; tests/compat/observed_n6page.lua:11; tests/compat/input.lua:69; tests/handbook/device.lua:12 | PC đạt (6 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.get_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:297 | tests/compat/observed_behav1225.lua:16; tests/compat/input.lua:95 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.input_text` | — | có NEW | có | Lua/compat/input.lua:281 → iOS/AutoBridge.c:1259 | tests/compat/calls_elements.lua:10; tests/compat/hb_input.lua:31; tests/compat/input.lua:73; tests/device/ax_check.lua:36 | PC đạt (3 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.press` | có | có | có | Lua/compat/input.lua:240 → iOS/AutoBridge.c:5948 | tests/compat/observed_n4touch.lua:162; tests/compat/observed_n6page.lua:11; tests/auto (C); tests/compat/hb_input.lua:10; tests/device/api_check.lua:35 | PC đạt (10 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.send_text` | có | có | có | Lua/compat/input.lua:273 → iOS/AutoBridge.c:770 | tests/compat/observed_n6page.lua:5; tests/compat/hb_input.lua:32; tests/compat/input.lua:5; tests/keytrack (C); tests/device/input_check.lua:137 | PC đạt (4 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.up` | có | có | có | Lua/compat/input.lua:239 → iOS/AutoBridge.c:633 | tests/compat/observed_n4touch.lua:188; tests/compat/observed_n6page.lua:11; tests/compat/input.lua:69; tests/handbook/device.lua:12 | PC đạt (6 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |

## lfs

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lfs.attributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_elert.lua:40; tests/compat/observed_files.lua:59; tests/compat/observed_n4sys.lua:30; tests/compat/observed_refstd_file.lua; tests/device/std_check.lua:22 | PC đạt (18 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `lfs.chdir` | có | có | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7415 | tests/compat/observed_ask28.lua; tests/compat/shell_mv_volumes.lua:24; tests/compat/std_more.lua:5; tests/compat/std_shell.lua:165 | PC đạt (10 bài) | không | TEST-PASS |  |
| `lfs.currentdir` | có | có | có | Lua/compat/std.lua:224 → Lua/compat/std_libs.c | tests/compat/observed_ask28.lua; tests/compat/observed_cv_hog.lua:16; tests/compat/observed_cv_more.lua:4; tests/compat/observed_cv_obj.lua:100 | PC đạt (11 bài) | không | TEST-PASS |  |
| `lfs.dir` | có | có | có | Lua/compat/std.lua:236 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (16 bài) | không | TEST-PASS |  |
| `lfs.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/compat/observed_files.lua:58; tests/compat/observed_n4sys.lua:11; tests/compat/observed_noexec.lua:15; tests/compat/observed_refstd_lfs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `lfs.lock` | có | có | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `lfs.lock_dir` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat/objs_census.lua:210; tests/compat_net/matrix_files.lua; tests/extlibs-ssl (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `lfs.mkdir` | có | có | có | Lua/compat/std_extra.lua:559 → Lua/compat/std_libs.c | tests/compat/observed_n4net.lua:33; tests/compat/observed_n4sys.lua:7; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:5; tests/device/calls_check.lua:8 | PC đạt (19 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `lfs.rmdir` | có | có | có | Lua/compat/std_lang.lua:1842 → Lua/compat/std_libs.c | tests/compat/observed_1223.lua:18; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:41; tests/compat/matrix_posix.lua; tests/device/calls_check.lua:23 | PC đạt (14 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `lfs.setmode` | có | có | có | Lua/compat/std_shell.lua:17 → Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `lfs.symlinkattributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:34; tests/compat/observed_n4sys.lua:5; tests/compat/observed_noexec.lua:42; tests/compat/observed_refstd_lfs.lua; tests/device/std_check.lua:22 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `lfs.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_refstd_lfs.lua; tests/handbook/file.lua:16 | PC đạt (6 bài) | không | TEST-PASS |  |
| `lfs.unlock` | có | có | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## math

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `math.abs` | có | có | có | Lua/lmathlib.c:29 | tests/compat/observed_cv_feat.lua:194; tests/compat/observed_cv_more.lua:9; tests/compat/observed_cv_video.lua:8; tests/compat/observed_known28.lua:40; tests/device/ffi_check.lua:54 | PC đạt (33 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `math.acos` | có | có | có | Lua/lmathlib.c:60 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.asin` | có | có | có | Lua/lmathlib.c:55 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.atan` | có | có | có | Lua/lmathlib.c:65 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.atan2` = `math.atan` | có | có | có | Lua/lmathlib.c:65 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.ceil` | có | có | có | Lua/lmathlib.c:106 | tests/compat/matrix_std.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.cos` | có | có | có | Lua/lmathlib.c:45 | tests/compat/observed_cv_video.lua:44; tests/compat/observed_known28.lua:36; tests/compat/observed_refcv.lua:38; tests/compat/observed_tmpl2.lua:8 | PC đạt (12 bài) | không | TEST-PASS |  |
| `math.cosh` | có | có | có | iOS/AutoBridge.c:6871 | tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.deg` | có | có | có | Lua/lmathlib.c:195 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.exp` | có | có | có | Lua/lmathlib.c:190 | tests/handbook/coreml.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.floor` | có | có | có | Lua/lmathlib.c:95 | tests/compat/image_observed.lua:8; tests/compat/observed_cs.lua:1037; tests/compat/observed_cv_more.lua:9; tests/compat/observed_cv_video.lua:44; tests/device/input_check.lua:73 | PC đạt (27 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `math.fmod` | có | có | có | Lua/lmathlib.c:117 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.frexp` | có | có | có | iOS/AutoBridge.c:6875 | tests/apicover (C); tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `math.ldexp` | có | có | có | iOS/AutoBridge.c:6876 | tests/apicover (C); tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `math.log` | có | có | có | Lua/lmathlib.c:169 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/text.lua:37; tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `math.log10` | có | có | có | iOS/AutoBridge.c:6874 | tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.max` | có | có | có | Lua/lmathlib.c:220 | tests/compat/observed_behav3.lua; tests/compat/observed_cv_akaze.lua:26; tests/compat/observed_cv_brisk.lua:28; tests/compat/observed_cv_feat2.lua:25; tests/device/calls_check.lua:12 | PC đạt (34 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `math.min` | có | có | có | Lua/lmathlib.c:206 | tests/compat/image_observed.lua:716; tests/compat/observed_behav2.lua:770; tests/compat/observed_behav3.lua:2666; tests/compat/observed_behav3_dict.lua:71; tests/device/image_check.lua:7 | PC đạt (23 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `math.modf` | có | có | có | Lua/lmathlib.c:139 | tests/handbook/text.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.pow` | có | có | có | iOS/AutoBridge.c:6870 | tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.rad` | có | có | có | Lua/lmathlib.c:200 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/features.lua:6 | PC đạt (3 bài) | không | TEST-PASS |  |
| `math.random` | có | có | có | Lua/lmathlib.c:289 | tests/compat/observed_cbase.lua:10; tests/compat/observed_cy.lua:22; tests/apicover (C); tests/compat/lua53.lua:4 | PC đạt (12 bài) | không | TEST-PASS |  |
| `math.randomseed` | có | có | có | Lua/lmathlib.c:320 | tests/compat/observed_1223.lua:3; tests/compat/observed_cbase.lua:10; tests/compat/observed_cy.lua:22; tests/apicover (C) | PC đạt (11 bài) | không | TEST-PASS |  |
| `math.sin` | có | có | có | Lua/lmathlib.c:40 | tests/compat/observed_cv_video.lua:44; tests/compat/observed_known28.lua:36; tests/compat/observed_refcv.lua:38; tests/compat/observed_tmpl2.lua:8 | PC đạt (12 bài) | không | TEST-PASS |  |
| `math.sinh` | có | có | có | iOS/AutoBridge.c:6872 | tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.sqrt` | có | có | có | Lua/lmathlib.c:156 | tests/compat/observed_cs.lua:1037; tests/compat/observed_speed2.lua:24; tests/dataapi (C); tests/handbook/shapes.lua:3 | PC đạt (4 bài) | không | TEST-PASS |  |
| `math.tan` | có | có | có | Lua/lmathlib.c:50 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.tanh` | có | có | có | iOS/AutoBridge.c:6873 | tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.tointeger` | có | có | có | Lua/lmathlib.c:73 | tests/compat/observed_behav3.lua; tests/compat/observed_cvn.lua:1286; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/device/net_check.lua:32 | PC đạt (24 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `math.type` | có | có | có | Lua/lmathlib.c:234 | tests/compat/image_observed.lua:8; tests/compat/observed_ask28.lua; tests/compat/observed_behav2.lua:5; tests/compat/observed_behav3.lua; tests/device/ax_check.lua:17 | PC đạt (155 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `math.ult` | có | có | có | Lua/lmathlib.c:162 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## matrix_dict

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `matrix_dict.load_file` | có | có | có | Lua/compat/image.lua:182 → iOS/AutoBridge.c:2878 | tests/compat/calls_misc.lua:13; tests/mdlua (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `matrix_dict.load_string` | có | có | có | iOS/AutoBridge.c:4407 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:53; tests/compat/observed_refcv_more.lua; tests/device/image_check.lua:69 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `matrix_dict.new` | có | có | có | iOS/AutoBridge.c:4395 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/borrowed/memory.lua:25; tests/compat/matrix_more.lua | PC đạt (10 bài) | không | TEST-PASS |  |

## mouse

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `mouse.connect` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:25; tests/compat/hb_input.lua:19; tests/compat/input.lua:101; tests/compat/objs_census.lua:240; tests/device/input_check.lua:130 | PC đạt (6 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |

## os

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `os.clock` | có | có | có | Lua/loslib.c:189 | tests/compat/observed_jsnode.lua:190; tests/apicover (C); tests/compat/jsnet_formdata.lua:12; tests/compat/jsnet_http.lua:13; tests/device/image_check.lua:7 | PC đạt (17 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `os.date` | có | có | có | Lua/loslib.c:298 | tests/compat/observed_cbase.lua:102; tests/compat/observed_spd.lua; tests/apicover (C); tests/borrowed/memory.lua:26 | PC đạt (11 bài) | không | TEST-PASS |  |
| `os.difftime` | có | có | có | Lua/loslib.c:364 | tests/compat/matrix_std.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `os.execute` | có | có | có | Lua/compat/std.lua:273 → Lua/compat/std.lua:30 | tests/compat/observed_names2.lua:3; tests/compat/calls_misc.lua:45; tests/compat/calls_programs.lua:35; tests/compat/jscalls.lua:41; tests/device/std_check.lua:25 | PC đạt (11 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `os.exit` | có | có | có | iOS/AutoBridge.c:1917 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `os.getenv` | có | có | có | Lua/loslib.c:183 | tests/compat/observed_behav3.lua:2654; tests/compat/observed_cbase.lua:101; tests/compat/observed_cv_h264.lua:9; tests/compat/observed_cv_video.lua:173 | PC đạt (67 bài) | không | TEST-PASS |  |
| `os.remove` | có | có | có | Lua/loslib.c:157 | tests/compat/observed_1223.lua:18; tests/compat/observed_behav3.lua:2087; tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_hog.lua:57; tests/device/calls_check.lua:23 | PC đạt (54 bài); iPhone: chưa chạy | không | TEST-PASS |  |
| `os.rename` | có | có | có | Lua/loslib.c:164 | tests/dataapi (C); tests/handbook/origpath.lua:12; tests/roothelper (C); tests/roothelper/life.lua:13; tests/device/root_check.lua:32 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `os.restart` | có | có | có | iOS/AutoBridge.c:1895 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `os.run` | có | có | có | Lua/compat/std.lua:280 → Lua/compat/std.lua:30 | tests/compat/csafe.lua:30; tests/compat/shell_mv_volumes.lua:6; tests/compat/std_more.lua:20; tests/compat/std_new.lua:16; tests/device/root_check.lua:47 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `os.setenv` | có | có | có | Lua/compat/std.lua:298 → Lua/compat/std.lua:51 | tests/compat/observed_cbase.lua:101; tests/compat/observed_n4sys.lua:47; tests/compat/observed_refstd_sys.lua; tests/compat/csafe.lua:29 | PC đạt (11 bài) | không | TEST-PASS |  |
| `os.setlocale` | có | có | có | Lua/compat/std_proc.c:489 | tests/compat/observed_ask28.lua; tests/compat/matrix_pos.lua; tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `os.time` | có | có | có | Lua/loslib.c:340 | tests/compat/observed_cbase.lua:100; tests/compat/observed_cy.lua:23; tests/compat/observed_refstd_sys.lua; tests/compat_net/observed_sockext.lua:91; tests/device/ts_check.lua:21 | PC đạt (26 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `os.tmpname` | có | có | có | Lua/compat/std_proc.c:541 | tests/compat/observed_jscore.lua:121; tests/compat/observed_line_errors.lua:2; tests/compat/calls_misc.lua:6; tests/compat/calls_programs.lua:4; tests/device/std_check.lua:23 | PC đạt (17 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## package

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `package.loadlib` | có | có | có | Lua/compat/std.lua:344 → Lua/compat/std_proc.c:502 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: /khong/co.so: no such file | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `package.searchpath` | có | có | có | iOS/AutoBridge.c:6264 → Lua/lpeglabel/lpltree.c:1310 | tests/apicover (C); tests/compat/matrix_ready.lua:22; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## pasteboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pasteboard.clear` | có | có | có | Lua/handbook/handbook.lua:1329 → iOS/AutoBridge.c:2124 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `pasteboard.dump` | có | có | có | Lua/compat/system.lua:364 → Lua/compat/system.lua:362 | tests/device/system_check.lua:53 | bộ kiểm iPhone đạt | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `pasteboard.read` | có | có | có | Lua/handbook/handbook.lua:1594 → iOS/AutoBridge.c:3133 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:30; tests/device/api_check.lua:43 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `pasteboard.types` | có | có | có | Lua/compat/system.lua:363 → Lua/compat/system.lua:362 | tests/device/ax_check.lua:37 | bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `pasteboard.write` | có | có | có | Lua/handbook/handbook.lua:1593 → iOS/AutoBridge.c:3144 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:30; tests/device/api_check.lua:43 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `pasteboard.write_items` | — | có NEW | có | Lua/handbook/handbook.lua:1333 → Lua/handbook/handbook.lua:12 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## path

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `path.bundle` | — | — | có | iOS/AutoBridge.c:6469 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.config` | — | — | có | iOS/AutoBridge.c:6477 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.data` | — | — | có | iOS/AutoBridge.c:6468 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.images` | — | — | có | iOS/AutoBridge.c:6475 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.join` | — | — | có | iOS/AutoBridge.c:6450 → iOS/TensorCore.h:737 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.logs` | — | — | có | iOS/AutoBridge.c:6476 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.lua` | — | — | có | iOS/AutoBridge.c:6474 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.remap_legacy` | — | — | có | iOS/AutoBridge.c:6478 → iOS/AutoBridge.c:4361 | tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.scripts` | — | — | có | iOS/AutoBridge.c:6473 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `path.sub` | — | — | có | iOS/AutoBridge.c:6470 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## permission

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `permission.is_granted` | — | — | có | iOS/AutoBridge.c:720 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `permission.kind` | — | — | có | iOS/AutoBridge.c:706 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `permission.list` | — | — | có | iOS/AutoBridge.c:727 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `permission.request` | — | — | có | iOS/AutoBridge.c:712 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `permission.status` | — | — | có | iOS/AutoBridge.c:700 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## plist

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `plist.data` | — | — | có | iOS/AutoBridge.c:5515 → iOS/AutoBridge.c:5514 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C) | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.data_convert` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:22; tests/compat/codex_plist.lua:38; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `plist.date` | — | — | có | iOS/AutoBridge.c:5516 → iOS/AutoBridge.c:5514 | tests/compat/observed_spd.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.decode` | — | — | có | iOS/AutoBridge.c:5760 → iOS/AutoBridge.c:5549 | tests/apicover (C); tests/dataapi (C); tests/integchain (C); tests/plistenc (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.decode_binary` | — | — | có | iOS/AutoBridge.c:5703 | tests/compat/observed_spd.lua; tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.dump` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:70; tests/compat/observed_n4sys.lua:43; tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:10 | PC đạt (13 bài) | không | TEST-PASS |  |
| `plist.encode` | — | — | có | iOS/AutoBridge.c:5599 → iOS/AutoBridge.c:5558 | tests/apicover (C); tests/dataapi (C); tests/integchain (C); tests/plistenc (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.encode_binary` | — | — | có | iOS/AutoBridge.c:5611 → iOS/AutoBridge.c:5543 | tests/apicover (C); tests/integchain (C); tests/plistenc (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.is_wrapped` | — | — | có | iOS/AutoBridge.c:5521 | tests/plistenc (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.load` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:73; tests/compat/observed_n4sys.lua:43; tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:15 | PC đạt (14 bài) | không | TEST-PASS |  |
| `plist.read` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_1223.lua:7; tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:16; tests/compat/codex_plist.lua:37 | PC đạt (8 bài) | không | TEST-PASS |  |
| `plist.uid` | — | — | có | iOS/AutoBridge.c:5520 → iOS/AutoBridge.c:5514 | tests/plistenc (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.wrap_tag` | — | — | có | iOS/AutoBridge.c:5522 | tests/integchain (C); tests/plistenc (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `plist.write` | có | có | có | Lua/compat/std.lua:23 → iOS/AutoBridge.c:5873 | tests/compat/observed_files.lua:70; tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:16; tests/compat/codex_plist.lua:35 | PC đạt (12 bài) | không | TEST-PASS |  |

## pos

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos.angle_between` = `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos.click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.cmpMultiPosColor` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.cmp_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.compare_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.dbclick` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos.distance_between` = `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos.double_click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.gmatchUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.is` | có | có | có | Lua/compat/ts.c:61 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `pos.isNotUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.isUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:44 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `pos.new` | có | có | có | Lua/compat/ts.c:51 | tests/compat/observed_cvn.lua:1061; tests/compat/observed_refcv_more.lua; tests/compat/ts_screen.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:44 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `pos.polar_projection` = `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `pos.touchMoveTo` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `pos.touch_move_to` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `pos.unpack` | có | có | có | Lua/compat/ts.c:62 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## profile

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `profile.clear` | có | có | có | Lua/compat/system.lua:422 | tests/compat/system.lua:50 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `profile.fetch` | có | có | có | Lua/compat/system.lua:414 → Lua/compat/system.lua:394 | tests/compat/system.lua:37; tests/device/system_check.lua:51 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `profile.filter` = `profile.list` | có | có | có | Lua/compat/system.lua:409 → Lua/compat/system.lua:22 | tests/compat/plain_system.lua:7; tests/compat/system.lua:49; tests/compat/system_zcalls.lua:81 | PC đạt (3 bài) | không | UNVERIFIED | chưa hỏi bản gốc: không rõ có ghi hồ sơ hay tệp nhật ký của nó không (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `profile.import` | có | có | có | Lua/compat/system.lua:415 → Lua/compat/system.lua:18 | tests/compat/system_zcalls.lua:81 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `profile.install` | có | có | có | Lua/compat/system.lua:415 → Lua/compat/system.lua:18 | tests/compat/system.lua:49 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `profile.list` | có | có | có | Lua/compat/system.lua:409 → Lua/compat/system.lua:22 | tests/compat/plain_system.lua:7; tests/compat/system.lua:49; tests/compat/system_zcalls.lua:81; tests/device/system_check.lua:51 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `profile.remove` | có | có | có | Lua/compat/system.lua:421 → Lua/compat/system.lua:18 | tests/compat/system.lua:37 | PC đạt (1 bài) | không | UNVERIFIED | mở, đóng, cài hoặc gỡ thứ trên máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |

## screen

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `screen.capture2` = `screen.image` | có | có | có | iOS/AutoBridge.c:3892 | tests/auto (C); tests/borrowed/finalizers.lua:15; tests/borrowed/memory.lua:17; tests/engine (C); tests/device/image_check.lua:59 | PC đạt (7 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.capture3` | có | có | có | Lua/compat/image.lua:347 → Lua/compat/image.lua:346 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:59 | PC: chỉ kiểm lỗi; bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `screen.color` | — | — | có | iOS/AutoBridge.c:935 | tests/auto (C) | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.compile` | có | có | có | Lua/compat/image.lua:367 → Lua/handbook/handbook.lua:12 | tests/compat/observed_n4screen.lua:41; tests/compat/observed_refcv_more.lua:54; tests/compat/observed_refstd_screen.lua; tests/compat/calls_misc.lua:40; tests/device/screen_check.lua:23 | PC đạt (6 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.current_init_orien` = `screen.orientation` | có | có | có | iOS/AutoBridge.c:879 | tests/compat/matrix_act.lua:35; tests/compat/matrix_global.lua; tests/screenorig (C) | PC đạt (3 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.find_color` | có | có | có | iOS/AutoBridge.c:1225 | tests/auto (C); tests/borrowed/finalizers.lua:8; tests/borrowed/memory.lua:17; tests/engine (C); tests/device/image_check.lua:50 | PC đạt (7 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.find_image` | có | có | có | Lua/compat/image.lua:352 → iOS/AutoBridge.c:4078 | tests/auto (C); tests/screenorig (C); tests/device/image_check.lua:51 | PC đạt (2 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.get_color` | có | có | có | iOS/AutoBridge.c:952 | tests/auto (C); tests/engine (C); tests/pickerrun (C); tests/screenorig (C); tests/device/calls_check.lua:14 | PC đạt (5 bài); iPhone: chưa chạy | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.get_color_rgb` | có | có | có | iOS/AutoBridge.c:953 | tests/auto (C); tests/screenorig (C); tests/screenrows (C); tests/device/calls_check.lua:14 | PC đạt (3 bài); iPhone: chưa chạy | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.height` | có | có | có | iOS/AutoBridge.c:955 | tests/auto (C); tests/compat/matrix_global.lua; tests/screenorig (C) | PC đạt (3 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.image` | có | có | có | iOS/AutoBridge.c:3892 | tests/auto (C); tests/borrowed/finalizers.lua:15; tests/borrowed/memory.lua:17; tests/engine (C); tests/device/api_check.lua:19 | PC đạt (7 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init` | có | có | có | iOS/AutoBridge.c:866 | tests/compat/observed_n4touch.lua:167; tests/apicover (C); tests/compat/input.lua:62; tests/compat/matrix_global.lua; tests/device/image_check.lua:52 | PC đạt (9 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_bottom` | có | có | có | iOS/AutoBridge.c:867 | tests/apicover (C); tests/handbook/regress61.lua:20; tests/screenorig (C) | PC đạt (3 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_left` | có | có | có | iOS/AutoBridge.c:869 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_right` | có | có | có | iOS/AutoBridge.c:868 | tests/apicover (C); tests/handbook/regress61.lua:20 | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_top` | có | có | có | iOS/AutoBridge.c:870 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_color` | có | có | có | iOS/AutoBridge.c:1224 | tests/auto (C); tests/borrowed/memory.lua:18; tests/engine (C); tests/pickerrun (C); tests/device/calls_check.lua:14 | PC đạt (6 bài); iPhone: chưa chạy | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_colors` = `screen.is_color` | có | có | có | iOS/AutoBridge.c:1224 | tests/auto (C); tests/borrowed/memory.lua:18; tests/engine (C); tests/pickerrun (C); tests/device/image_check.lua:49 | PC đạt (6 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_keeped` = `screen.is_kept` | có | có | có | iOS/AutoBridge.c:894 | tests/compat/observed_ask28.lua; tests/apicover (C); tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (6 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_kept` | có | có | có | iOS/AutoBridge.c:894 | tests/compat/observed_ask28.lua; tests/apicover (C); tests/compat/matrix_global.lua; tests/handbook (C); tests/device/image_check.lua:49 | PC đạt (6 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_window_surface_fallback` | có | có | có | Lua/compat/image.lua:348 | tests/compat/matrix_global.lua; tests/screenorig (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.keep` | có | có | có | iOS/AutoBridge.c:872 | tests/borrowed/finalizers.lua:8; tests/engine (C); tests/screenorig (C); tests/screenrows (C); tests/device/image_check.lua:48 | PC đạt (4 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.logical` | — | — | có | iOS/AutoBridge.c:926 | tests/dataapi (C) | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.ocr` | — | — | có | iOS/AutoBridge.c:1226 | tests/auto (C); tests/pickerrun (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.ocr_detail` | — | — | có | iOS/HostExtras.h:105 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `screen.ocr_text` | có | có | có | Lua/handbook/handbook.lua:1441 → Lua/handbook/handbook.lua:12 | tests/pickerrun (C); tests/screenorig (C); tests/tess/run.lua:43; tests/device/api_check.lua:28 | PC đạt (3 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.orientation` | có | có | có | iOS/AutoBridge.c:879 | tests/compat/matrix_act.lua:35; tests/compat/matrix_global.lua; tests/screenorig (C) | PC đạt (3 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.rotate` | có | có | có | iOS/AutoBridge.c:880 | tests/compat/matrix_act.lua:35 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.rotate_xy` | có | có | có | iOS/AutoBridge.c:897 | tests/compat/matrix_screen.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C); tests/device/image_check.lua:52 | PC đạt (5 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.scale_factor` | có | có | có | Lua/compat/std.lua:412 → iOS/AutoBridge.c:922 | tests/compat/observed_spd.lua:37; tests/compat/system_cy.lua:4; tests/dataapi (C); tests/device/ax_check.lua:6 | PC đạt (3 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.set_dev_size` | có | có | có | iOS/AutoBridge.c:887 | tests/screenorig (C); tests/device/screen_check.lua:22 | PC đạt (1 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED | cần mốc đối chiếu |
| `screen.set_scale` | có | có | có | iOS/AutoBridge.c:881 | tests/compat/observed_n4screen.lua:84; tests/compat/observed_n4touch.lua:174; tests/screenorig (C); tests/screenrows (C); tests/device/screen_check.lua:19 | PC đạt (4 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED | cần mốc đối chiếu |
| `screen.size` | có | có | có | iOS/AutoBridge.c:916 | tests/apicover (C); tests/compat/matrix_global.lua; tests/handbook/regress61.lua:20; tests/screenorig (C); tests/device/api_check.lua:18 | PC đạt (5 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.snapshot` | — | — | có | iOS/AutoBridge.c:930 | tests/auto (C); tests/pickerrun (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.surfbytes` | có | có | có | Lua/compat/image.lua:349 → Lua/compat/image.lua:346 | tests/screenorig (C); tests/device/image_check.lua:53 | PC đạt (1 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.tap_color` | — | — | có | iOS/AutoBridge.c:5960 → iOS/AutoBridge.c:5955 | tests/auto (C); tests/screenorig (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.unkeep` | có | có | có | iOS/AutoBridge.c:871 | tests/apicover (C); tests/borrowed/finalizers.lua:7; tests/compat/matrix_global.lua; tests/screenorig (C); tests/device/api_check.lua:29 | PC đạt (5 bài); bộ kiểm iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.unrotate_xy` | có | có | có | Lua/compat/image.lua:360 → Lua/compat/image.lua:8 | tests/compat/matrix_screen.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.wait_color` | — | — | có | iOS/AutoBridge.c:5956 → iOS/AutoBridge.c:5955 | tests/auto (C) | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `screen.width` | có | có | có | iOS/AutoBridge.c:954 | tests/auto (C); tests/compat/matrix_global.lua; tests/screenorig (C) | PC đạt (3 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |

## simple_http

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `simple_http.get` | có | có | có | Lua/compat/net.lua:91 → Lua/compat/net.lua:77 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:90; tests/compat_net/http.lua:40 | PC đạt (3 bài) | không | TEST-PASS |  |
| `simple_http.post` | có | có | có | Lua/compat/net.lua:91 → Lua/compat/net.lua:77 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/http.lua:40 | PC đạt (2 bài) | không | TEST-PASS |  |

## string

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `string.aes128` | có | có | có | Lua/compat/std.lua:67 → Lua/compat/std.c:105 | tests/compat/observed_cbase.lua:53; tests/compat/observed_refstd_file.lua; tests/device/std_check.lua:16 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.aes128_decrypt` | có | có | có | iOS/AutoBridge.c:1795 | tests/compat/observed_cbase.lua:51; tests/device/std_check.lua:16 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.aes128_encrypt` | có | có | có | iOS/AutoBridge.c:1794 | tests/compat/observed_cbase.lua:51; tests/apicover (C); tests/borrowed/memory.lua:24; tests/stopheavy (C); tests/device/std_check.lua:16 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.atrim` | có | có | có | Lua/compat/std.c:21 | tests/compat/observed_cbase.lua:49; tests/apicover (C); tests/compat/codex_string.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.base64` | có | có | có | Lua/compat/std.lua:66 → iOS/AutoBridge.c:6010 | tests/compat/observed_cbase.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.base64_decode` | có | có | có | Lua/compat/std.lua:65 → iOS/AutoBridge.c:6010 | tests/apicover (C); tests/compat/codex_string.lua:3; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.base64_encode` | có | có | có | Lua/compat/std.lua:65 → iOS/AutoBridge.c:6009 | tests/apicover (C); tests/compat/codex_string.lua:3; tests/compat/matrix_std.lua; tests/run (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.byte` | có | có | có | Lua/lstrlib.c:177 | tests/compat/image_observed.lua:21; tests/compat/observed_behav3.lua:4; tests/compat/observed_cbase.lua:4; tests/compat/observed_cs.lua:430 | PC đạt (54 bài) | không | TEST-PASS |  |
| `string.capitalize` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6025 | tests/collections.lua:56; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.char` | có | có | có | Lua/lstrlib.c:195 | tests/compat/observed_cbase.lua:56; tests/compat/observed_cs.lua:401; tests/compat/observed_cv_hog.lua:7; tests/compat/observed_cv_obj.lua:108; tests/device/matrix_check.lua:19 | PC đạt (43 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.compare_version` | có | có | có | Lua/compat/std.lua:75 → iOS/AutoBridge.c:5881 | tests/apicover (C); tests/compat/codex_string.lua:48; tests/handbook/text.lua:12; tests/strtableapi (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `string.contains` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6013 | tests/collections.lua:53; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.count` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6029 | tests/collections.lua:57; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.crc32` | có | có | có | Lua/compat/std_libs.c:126 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:10; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.decode_uri` | có | có | có | Lua/compat/std.lua:96 → Lua/compat/std.lua:43 | tests/compat/codex_string.lua:3; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.decode_uri_component` | có | có | có | Lua/compat/std.lua:96 → Lua/compat/std.lua:43 | tests/compat/codex_string.lua:3; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.deflate` | có | có | có | Lua/compat/std_libs.c:87 | tests/compat/observed_cbase.lua:55; tests/compat/observed_refstd_file.lua; tests/compat/std_new.lua:9; tests/device/std_check.lua:18 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.dump` | có | có | có | Lua/lstrlib.c:235 | tests/compat/observed_cy.lua:42; tests/apicover (C); tests/compat/lua53_chunks.lua:26; tests/compat/std_new.lua:60 | PC đạt (8 bài) | không | TEST-PASS |  |
| `string.encode_uri` | có | có | có | Lua/compat/std.lua:95 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:36; tests/compat/codex_string.lua:3; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `string.encode_uri_component` | có | có | có | Lua/compat/std.lua:95 → iOS/AutoBridge.c:6059 | tests/compat/observed_spd.lua:36; tests/compat/codex_string.lua:3; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.ends` | — | — | có | Lua/compat/std.lua:93 → Lua/compat/std.lua:43 | tests/collections.lua:53; tests/compat/codex_string.lua:55; tests/fileapi (C); tests/handbook/text.lua:4 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.ends_with` = `string.ends` | có | có | có | Lua/compat/std.lua:92 → Lua/compat/std.lua:43 | tests/collections.lua:53; tests/compat/codex_string.lua:55; tests/fileapi (C); tests/handbook/text.lua:4 | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.explode` | — | — | có | Lua/compat/std.lua:58 → Lua/compat/std.c:29 | tests/collections.lua:54; tests/fileapi (C); tests/handbook/regress61.lua:34 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.find` | có | có | có | Lua/lstrlib.c:745 | tests/compat/observed_1223.lua:5; tests/compat/observed_backends.lua:35; tests/compat/observed_behav1225.lua:40; tests/compat/observed_behav3.lua | PC đạt (158 bài) | không | TEST-PASS |  |
| `string.format` | có | có | có | Lua/lstrlib.c:1137 | tests/compat/image_observed.lua:11; tests/compat/observed_ask28.lua:4; tests/compat/observed_behav1225.lua:12; tests/compat/observed_behav2.lua:4 | PC đạt (172 bài) | không | TEST-PASS |  |
| `string.from_gbk` = `string.fromgbk` | có | có | có | iOS/AutoBridge.c:1798 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/matrix_check.lua:8 | PC: từ chối: string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `string.from_hex` = `string.fromhex` | có | có | có | Lua/compat/std.c:40 | tests/compat/observed_cbase.lua:50; tests/compat/observed_refstd_file.lua; tests/apicover (C); tests/compat/codex_string.lua:3 | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.fromgbk` | có | có | có | iOS/AutoBridge.c:1798 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/std_check.lua:17 | PC: từ chối: string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030); bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `string.fromhex` | có | có | có | Lua/compat/std.c:40 | tests/compat/observed_cbase.lua:50; tests/compat/observed_refstd_file.lua; tests/apicover (C); tests/compat/codex_string.lua:3 | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.gmatch` | có | có | có | Lua/lstrlib.c:788 | tests/compat/image_observed.lua:712; tests/compat/observed_ask28.lua:18; tests/compat/observed_behav2.lua:19; tests/compat/observed_behav3.lua | PC đạt (104 bài) | không | TEST-PASS |  |
| `string.gsub` | có | có | có | Lua/lstrlib.c:876 | tests/compat/image_observed.lua:11; tests/compat/observed_1223.lua:11; tests/compat/observed_ask28.lua:11; tests/compat/observed_backends.lua:4 | PC đạt (171 bài) | không | TEST-PASS |  |
| `string.hmac_sha1` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:6135 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.hmac_sha1b` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:2569 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.hmac_sha256` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:6135 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.hmac_sha256b` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:2569 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.inflate` | có | có | có | Lua/compat/std_libs.c:104 | tests/compat/observed_cbase.lua:55; tests/compat/observed_refstd_file.lua; tests/compat/std_new.lua:9; tests/device/std_check.lua:18 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.join` | — | — | có | iOS/AutoBridge.c:6027 → Lua/compat/image_cv.c:678 | tests/collections.lua:54; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.len` | có | có | có | Lua/lstrlib.c:55 | tests/compat/matrix_std.lua; tests/luadebug (C); tests/run (C); tests/standard54.lua:16 | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.lines` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6045 | tests/collections.lua:60; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.lower` | có | có | có | Lua/lstrlib.c:124 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/compat/popen_full.lua:16; tests/compat/vpn.lua:19 | PC đạt (20 bài) | không | TEST-PASS |  |
| `string.lpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/compat/observed_ask28.lua; tests/compat/codex_string.lua:50; tests/compat/pad_length.lua:5; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.ltrim` | có | có | có | Lua/compat/std.c:19 | tests/compat/observed_cbase.lua:49; tests/collections.lua:50; tests/compat/codex_string.lua:3; tests/fileapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.lzma` | có | có | có | Lua/compat/std_libs.c:184 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:10; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:18 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.match` | có | có | có | Lua/lstrlib.c:750 | tests/compat/observed_1223.lua:8; tests/compat/observed_ask28.lua:18; tests/compat/observed_behav1225.lua:7; tests/compat/observed_behav2.lua:20 | PC đạt (147 bài) | không | TEST-PASS |  |
| `string.md5` = `md5String` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2667 | tests/compat/observed_cvn.lua:9; tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:29; tests/apicover (C) | PC đạt (13 bài) | không | TEST-PASS |  |
| `string.md5b` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:2569 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.pack` | có | có | có | Lua/lstrlib.c:1447 | tests/compat/observed_cv_brisk.lua:14; tests/compat/observed_cv_feat.lua:102; tests/compat/observed_cv_feat2.lua:98; tests/compat/observed_cv_more.lua:36 | PC đạt (28 bài) | không | TEST-PASS |  |
| `string.packsize` | có | có | có | Lua/lstrlib.c:1546 | tests/compat/matrix_std.lua; tests/standard54.lua:7 | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.pad_end` = `string.rpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/compat/observed_ask28.lua; tests/compat/codex_string.lua:50; tests/compat/pad_length.lua:5; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.pad_left` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6040 | tests/collections.lua:59; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.pad_right` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6043 | tests/collections.lua:59; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.pad_start` = `string.lpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/compat/observed_ask28.lua; tests/compat/codex_string.lua:50; tests/compat/pad_length.lua:5; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.qr_encode` = `utils.qr_encode` | có | có | có | Lua/compat/std.lua:69 → iOS/AutoBridge.c:5316 | tests/compat/observed_ask28.lua; tests/compat/codex_utils.lua:3; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:17 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.random` | có | có | có | Lua/compat/std.lua:98 → Lua/compat/std.lua:43 | tests/compat/observed_cbase.lua:10; tests/compat/codex_string.lua:3; tests/handbook/text.lua:8; tests/strtableapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.rep` | có | có | có | Lua/lstrlib.c:150 | tests/compat/image_observed.lua:118; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cs.lua:594 | PC đạt (84 bài) | không | TEST-PASS |  |
| `string.replace` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6032 | tests/collections.lua:58; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.reverse` | có | có | có | Lua/lstrlib.c:112 | tests/compat/matrix_std.lua; tests/run (C); tests/standard54.lua:17 | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.rpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/compat/observed_ask28.lua; tests/compat/codex_string.lua:50; tests/compat/pad_length.lua:5; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `string.rtrim` | có | có | có | Lua/compat/std.c:20 | tests/collections.lua:50; tests/compat/codex_string.lua:3; tests/handbook/regress61.lua:34 | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.sha1` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2722 | tests/apicover (C); tests/compat/codex_file.lua:72; tests/compat/codex_string.lua:3; tests/handbook/file.lua:10 | PC đạt (5 bài) | không | TEST-PASS |  |
| `string.sha1b` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:2569 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sha256` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2763 | tests/compat/observed_backends.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sha256b` | có | có | có | Lua/compat/std.c:105 → iOS/AutoBridge.c:2569 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.split` | có | có | có | Lua/compat/std.c:29 | tests/borrowed/memory.lua:20; tests/codec (C); tests/collections.lua:26; tests/fileapi (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `string.starts` | — | — | có | Lua/compat/std.lua:93 → Lua/compat/std.lua:43 | tests/collections.lua:53; tests/compat/codex_string.lua:55; tests/dataapi (C); tests/fileapi (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.starts_with` = `string.starts` | có | có | có | Lua/compat/std.lua:91 → Lua/compat/std.lua:43 | tests/collections.lua:53; tests/compat/codex_string.lua:55; tests/dataapi (C); tests/fileapi (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `string.strip_utf8_bom` | có | có | có | Lua/compat/std.lua:94 → Lua/compat/std.lua:43 | tests/compat/codex_string.lua:3; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.sub` | có | có | có | Lua/lstrlib.c:100 | tests/compat/image_observed.lua:21; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua:22; tests/compat/observed_cs.lua:534 | PC đạt (103 bài) | không | TEST-PASS |  |
| `string.title` | — | — | có | Lua/compat/AutoBridge.c:6054 → iOS/AutoBridge.c:6026 | tests/collections.lua:56; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `string.to_hex` = `string.tohex` | có | có | có | Lua/compat/std.c:46 | tests/compat/observed_cbase.lua:102; tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:13; tests/apicover (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `string.tohex` | có | có | có | Lua/compat/std.c:46 | tests/compat/observed_cbase.lua:102; tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:13; tests/apicover (C); tests/device/std_check.lua:16 | PC đạt (8 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.trim` | có | có | có | Lua/compat/std.c:18 | tests/compat/observed_cbase.lua:49; tests/collections.lua:50; tests/compat/codex_string.lua:3; tests/fileapi (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `string.unlzma` | có | có | có | Lua/compat/std_libs.c:185 | tests/compat/observed_ask28.lua; tests/compat/std_new.lua:9; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:18 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `string.unpack` | có | có | có | Lua/lstrlib.c:1600 | tests/compat/observed_cv_brisk.lua:14; tests/compat/observed_cv_feat.lua:102; tests/compat/observed_cv_feat2.lua:98; tests/compat/observed_cv_hog.lua:12 | PC đạt (21 bài) | không | TEST-PASS |  |
| `string.upper` | có | có | có | Lua/lstrlib.c:137 | tests/compat/observed_cbase.lua:81; tests/compat/observed_uielem.lua:121; tests/compat/matrix_modules.lua; tests/compat_net/http.lua:15 | PC đạt (12 bài) | không | TEST-PASS |  |

## sys

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:293 → Lua/compat/system.lua:18 | tests/compat/codex_sys.lua:7; tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16 | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.alert` | có | có | có | Lua/compat/system.lua:491 → Lua/handbook/handbook.lua:12 | tests/compat/observed_n6page.lua:4; tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook (C); tests/device/api_check.lua:41 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.assistive_touch` | — | có NEW | có | Lua/compat/system.lua:216 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.autolock_time` | — | có NEW | có | Lua/compat/system.lua:226 → Lua/compat/system.lua:37 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/matrix_check.lua:10 | PC: từ chối: sys.autolock_time: chỉ có trên iOS, hoặc hệ thống từ chối; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `sys.available_memory` | có | có | có | Lua/handbook/handbook.lua:677 → iOS/AutoBridge.c:1950 | tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook/device.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.cfversion` | có | có | có | iOS/AutoBridge.c:1299 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.chmod` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2035 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_rights.lua:25; tests/compat/codex_sys.lua:7 | PC đạt (6 bài) | không | TEST-PASS |  |
| `sys.chown` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2030 | tests/compat/observed_rights.lua:32; tests/compat/codex_sys.lua:7; tests/handbook/regress61.lua:31 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.clear_dir` | có | có | có | Lua/handbook/handbook.lua:341 → iOS/AutoBridge.c:6234 | tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:66 | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.clock` | — | — | có | iOS/AutoBridge.c:1315 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.ctlbyname` | có | có | có | iOS/AutoBridge.c:7500 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/matrix_check.lua:11 | PC: từ chối: sys.ctlbyname(hw.machine): chỉ có trên iOS; bộ kiểm iPhone đạt | không | MISMATCH | tên không có: bản gốc ném “not enough memory”, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md dòng 1385) |
| `sys.dismiss_alerts` | có | có | có | Lua/compat/system.lua:318 → iOS/AutoBridge.c:1259 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/input_check.lua:68 | PC: từ chối: sys.dismiss_alerts: chỉ có trên iOS, hoặc hệ thống từ chối; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `sys.dlopen` | có | có | có | Lua/compat/system.lua:509 → Lua/compat/std_proc.c:577 | tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:32 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.free_disk_space` | có | có | có | Lua/compat/system.lua:298 → Lua/compat/system.lua:14 | tests/compat/codex_sys.lua:7; tests/compat/system.lua:35; tests/fileapi (C); tests/handbook/device.lua:14 | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.getegid` | có | có | có | Lua/compat/std.lua:306 → Lua/compat/std_proc.c:471 | tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.geteuid` | có | có | có | Lua/compat/std_proc.c:468 | tests/compat/observed_1223.lua:8; tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `sys.getgid` | có | có | có | Lua/compat/std.lua:306 → Lua/compat/std_proc.c:470 | tests/compat/observed_refstd_noexec.lua:21; tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.getpgid` | có | có | có | Lua/compat/std_proc.c:472 | tests/compat/observed_n4sys.lua:39; tests/compat/observed_refstd_sys.lua; tests/compat/calls_programs.lua:27; tests/compat/std_new.lua:36 | PC đạt (6 bài) | không | TEST-PASS |  |
| `sys.getpid` | có | có | có | iOS/AutoBridge.c:1969 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_szsame.lua; tests/compat/shell_mv_volumes.lua:5; tests/compat/std_new.lua:74; tests/device/ax_check.lua:59 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.getppid` | có | có | có | iOS/AutoBridge.c:1970 | tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/fileapi (C); tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.getuid` | có | có | có | Lua/compat/std_proc.c:469 | tests/compat/observed_1223.lua:8; tests/compat/observed_cbase.lua:103; tests/compat/observed_refstd_noexec.lua:21; tests/compat/codex_sys.lua:7; tests/device/root_check.lua:17 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.halt` | có | có | có | Lua/compat/system.lua:304 → Lua/compat/system.lua:303 | tests/compat/system_zcalls.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.hide_keyboard` | có | có | có | Lua/compat/system.lua:325 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.input_box` | có | có | có | Lua/handbook/handbook.lua:1576 → Lua/handbook/handbook.lua:1536 | tests/compat/observed_n6page.lua:4; tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook (C); tests/device/input_check.lua:137 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.input_text` | có | có | có | Lua/compat/system.lua:489 → Lua/handbook/handbook.lua:12 | tests/keytrack (C); tests/device/ax_check.lua:39 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.interface_language` | — | có NEW | có | Lua/compat/system_net.lua:350 | tests/compat/observed_netobj.lua:10; tests/compat/observed_new1225.lua:21; tests/compat/observed_sysmods.lua:92; tests/compat/codex_sys.lua:7 | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.kill` | có | có | có | Lua/compat/system.lua:506 → Lua/compat/system.lua:503 | tests/handbook/system.lua:9; tests/device/root_check.lua:66 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.killall` | có | có | có | Lua/compat/system.lua:509 → Lua/compat/system.lua:503 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.killall_except_self` | có | có | có | Lua/compat/std.lua:398 → Lua/compat/std.lua:359 | tests/compat/calls_programs.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.language` | có | có | có | iOS/AutoBridge.c:3810 | tests/compat/matrix_global.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.lchmod` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2051 | tests/compat/observed_rights.lua:37; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C); tests/device/root_check.lua:22 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.lchmod_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_noexec.lua:98; tests/compat/observed_rights.lua:10; tests/compat/codex_sys.lua:7; tests/handbook (C); tests/device/root_check.lua:45 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.lchown` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2039 | tests/compat/observed_rights.lua:32; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C); tests/device/root_check.lua:22 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.lchown_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_rights.lua:29; tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C); tests/device/root_check.lua:45 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.lchownmod_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_rights.lua:40; tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `sys.local_ip` | — | — | có | iOS/AutoBridge.c:2087 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.location_services` | — | có NEW | có | Lua/handbook/handbook.lua:733 → iOS/AutoBridge.c:7479 | tests/compat/codex_sys.lua:7; tests/handbook/device.lua:16; tests/device/system_check.lua:30 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.log` | có | có | có | Lua/handbook/handbook.lua:134 → iOS/AutoBridge.c:1281 | tests/compat/observed_ask28.lua:260; tests/compat/observed_files.lua:76; tests/compat/observed_jsgap.lua:54; tests/compat/observed_line_errors.lua:7; tests/device/api_check.lua:7 | PC đạt (137 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.lstat` | — | — | có | iOS/AutoBridge.c:2010 | tests/compat/codex_sys.lua:7; tests/roothelper (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.memory_info` | có | có | có | Lua/compat/system.lua:297 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/handbook/device.lua:14; tests/device/system_check.lua:30 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.mgcopyanswer` = `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:294 → Lua/compat/system.lua:293 | tests/compat/codex_sys.lua:7; tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16; tests/device/api_check.lua:16 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.mkdir_p` | có | có | có | Lua/handbook/handbook.lua:244 → Lua/handbook/handbook.lua:12 | tests/compat/observed_spd.lua:24; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `sys.mode_to_permstr` | có | có | có | Lua/compat/std.c:55 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.msleep` | có | có | có | Lua/handbook/handbook.lua:516 → iOS/AutoBridge.c:1259 | tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:111; tests/compat/observed_jsurl.lua:146; tests/compat/observed_n4touch.lua:170; tests/device/api_check.lua:20 | PC đạt (60 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.mtime` | có | có | có | iOS/AutoBridge.c:1936 | tests/compat/observed_n4touch.lua:163; tests/compat/observed_n6page.lua:4; tests/ort/observed.lua:17; tests/apicover (C); tests/device/api_check.lua:35 | PC đạt (32 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.net_time` | có | có | có | Lua/handbook/handbook.lua:684 → Lua/handbook/handbook.lua:12 | tests/compat/codex_sys.lua:7; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.nohup` | có | có | có | Lua/compat/std.lua:311 → Lua/compat/std_proc.c:371 | tests/compat/std_new.lua:41; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.osversion` | — | — | có | iOS/AutoBridge.c:3812 | tests/dataapi (C); tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.parse_http_date` | — | — | có | iOS/AutoBridge.c:6190 → iOS/AutoBridge.c:6187 | tests/apicover (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.permstr_to_mode` | có | có | có | Lua/compat/std.c:63 | tests/compat/observed_n4sys.lua:48; tests/compat/observed_refstd_sys.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:309 → Lua/compat/system.lua:311 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.port` | có | có | có | Lua/compat/std.lua:321 | tests/compat/system.lua:35; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.realpath` | có | có | có | iOS/AutoBridge.c:1971 | tests/compat/observed_noexec.lua:29; tests/compat/observed_refstd_sys.lua; tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:31; tests/device/root_check.lua:42 | PC đạt (12 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.reboot` | có | có | có | Lua/compat/system.lua:305 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.reduce_motion` | — | có NEW | có | Lua/compat/system.lua:216 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:189 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.remove_all_xattrs` | có | có | có | Lua/compat/system.lua:508 → Lua/compat/std_proc.c:520 | tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:37; tests/handbook (C); tests/handbook-clang (C); tests/device/std_check.lua:23 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.respring` | — | có NEW | có | Lua/compat/system_net.lua:209 | tests/compat/system_sysmods.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.rm_rf` | có | có | có | Lua/compat/std.lua:314 → Lua/compat/std.lua:30 | tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:37; tests/roothelper (C); tests/roothelper/life.lua:14 | PC đạt (5 bài) | không | TEST-PASS |  |
| `sys.rnd` | có | có | có | Lua/handbook/handbook.lua:683 → iOS/AutoBridge.c:7469 | tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook/device.lua:15; tests/handbook/shapes.lua:20 | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.runtime_ports` | — | có NEW | có | Lua/compat/system.lua:465 → Lua/compat/system.lua:464 | tests/compat/observed_new1225.lua:18; tests/compat/codex_sys.lua:7 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.set_assistive_touch` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.set_autolock_time` | — | có NEW | có | Lua/compat/system.lua:227 → Lua/compat/system.lua:14 | tests/compat/codex_sys.lua:7 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.set_language` | có | có | có | Lua/compat/system.lua:316 → Lua/compat/system.lua:315 | tests/compat/system.lua:48 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.set_locale` | có | có | có | Lua/compat/system.lua:316 → Lua/compat/system.lua:315 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.set_locale: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `sys.set_location_services` | — | có NEW | có | Lua/compat/system.lua:306 → Lua/compat/system.lua:14 | tests/compat/system.lua:48; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.set_personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:312 → Lua/compat/system.lua:14 | tests/compat/system_hb.lua:7 | PC đạt (1 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.set_reduce_motion` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.set_reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.set_user_tracking` | — | có NEW | có | Lua/compat/system.lua:312 → Lua/compat/system.lua:14 | tests/compat/system_hb.lua:6 | PC đạt (1 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.setegid` | có | có | có | Lua/compat/std_proc.c:476 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.seteuid` | có | có | có | Lua/compat/std_proc.c:474 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.setgid` | có | có | có | Lua/compat/std_proc.c:475 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.setpgid` | có | có | có | Lua/compat/std_proc.c:477 | tests/compat/calls_programs.lua:28 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.setuid` | có | có | có | Lua/compat/std_proc.c:473 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `sys.signal` | có | có | có | Lua/compat/std.lua:310 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:40; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.sleep` | có | có | có | Lua/handbook/handbook.lua:643 → Lua/handbook/handbook.lua:468 | tests/compat/observed_szsame.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.stat` | — | — | có | iOS/AutoBridge.c:2009 | tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook/origpath.lua:10; tests/roothelper (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `sys.statvfs` | — | — | có | iOS/AutoBridge.c:2012 | tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/roothelper (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.task` | có | có | có | Lua/compat/std.lua:395 → Lua/compat/std.lua:51 | tests/compat/observed_ask28.lua:211; tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:7; tests/compat/objs_census.lua:212; tests/device/std_check.lua:29 | PC đạt (13 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.task0` | có | có | có | Lua/compat/std.lua:395 → Lua/compat/std.lua:51 | tests/compat/observed_ask28.lua:196; tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua; tests/compat/objs_census.lua:212 | PC đạt (10 bài) | không | TEST-PASS |  |
| `sys.tick` | — | — | có | iOS/AutoBridge.c:1303 | tests/ffi/observed_ask_ffi.lua; tests/apicover (C); tests/compat/std_new.lua:42; tests/compat_net/lcurl_own.lua:7; tests/device/ax_check.lua:50 | PC đạt (16 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.time` | có | có | có | Lua/compat/std.lua:309 → Lua/compat/std_proc.c:566 | tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua:13; tests/compat/observed_behav3_dict.lua:13; tests/compat/observed_dc.lua; tests/device/std_check.lua:34 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.time_of_day` | có | có | có | Lua/compat/std_proc.c:566 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.times` | — | — | có | iOS/AutoBridge.c:2069 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.toast` | có | có | có | Lua/compat/system.lua:490 → iOS/AutoBridge.c:1288 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/compat/system_hb.lua:12; tests/engine (C); tests/device/api_check.lua:42 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `sys.total_memory` | — | — | có | Lua/handbook/handbook.lua:678 → iOS/AutoBridge.c:1955 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.user_tracking` | — | có NEW | có | Lua/compat/system.lua:309 → Lua/compat/system.lua:311 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.utsname` | — | — | có | iOS/AutoBridge.c:1977 | tests/borrowed/memory.lua:22; tests/compat/std_more.lua:54; tests/compat/std_new.lua:50; tests/fileapi (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `sys.version` | có | có | có | Lua/compat/std.lua:369 → iOS/AutoBridge.c:3812 | tests/compat/observed_spd.lua:37; tests/compat/codex_sys.lua:7; tests/dataapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.xtversion` | có | có | có | Lua/compat/system.lua:493 | tests/compat/observed_1223.lua:8; tests/compat/observed_refstd_sys.lua; tests/compat/observed_sysmods.lua:10; tests/compat/codex_sys.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |
| `sys.zeversion` = `sys.xtversion` | có | có | có | Lua/compat/system.lua:493 | tests/compat/observed_1223.lua:8; tests/compat/observed_refstd_sys.lua; tests/compat/observed_sysmods.lua:10; tests/compat/codex_sys.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |

## table

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `table.clone` | — | — | có | iOS/AutoBridge.c:5992 | tests/collections.lua:68 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.concat` | có | có | có | Lua/ltablib.c:156 | tests/compat/image_observed.lua:110; tests/compat/observed_ask28.lua:15; tests/compat/observed_backends.lua:18; tests/compat/observed_behav1225.lua:8; tests/device/api_check.lua:7 | PC đạt (224 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `table.contains` | — | — | có | iOS/AutoBridge.c:5986 | tests/collections.lua:63 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.deep_copy` | có | có | có | Lua/handbook/handbook.lua:47 → Lua/handbook/handbook.lua:12 | tests/compat/observed_dc.lua:17; tests/compat/observed_refstd_text.lua; tests/compat/codex_table.lua:25; tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `table.deep_dump` | có | có | có | Lua/handbook/handbook.lua:113 → Lua/handbook/handbook.lua:109 | tests/compat/observed_1223.lua:11; tests/compat/observed_cbase.lua:62; tests/compat/observed_refstd_text.lua; tests/compat/codex_table.lua:27 | PC đạt (8 bài) | không | TEST-PASS |  |
| `table.deep_print` | có | có | có | Lua/handbook/handbook.lua:132 → Lua/handbook/handbook.lua:109 | tests/compat/observed_ask28.lua; tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `table.insert` | có | có | có | Lua/ltablib.c:61 | tests/compat/observed_n4screen.lua:20; tests/apicover (C); tests/compat/std_new.lua:63; tests/cvvideo/gen.lua:19 | PC đạt (11 bài) | không | TEST-PASS |  |
| `table.is_empty` | — | — | có | iOS/AutoBridge.c:5985 | tests/collections.lua:62 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.keys` | — | — | có | iOS/AutoBridge.c:5981 | tests/collections.lua:64 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.load_string` | có | có | có | Lua/handbook/handbook.lua:139 → Lua/handbook/handbook.lua:12 | tests/compat/observed_1223.lua:13; tests/compat/observed_cbase.lua:60; tests/compat/observed_refstd_text.lua; tests/compat/observed_uin.lua:38 | PC đạt (9 bài) | không | TEST-PASS |  |
| `table.merge` | — | — | có | iOS/AutoBridge.c:5987 | tests/collections.lua:65 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.move` | có | có | có | Lua/ltablib.c:115 | tests/compat/observed_yoloprof.lua:5; tests/standard54.lua:5 | PC đạt (2 bài) | không | TEST-PASS |  |
| `table.pack` | có | có | có | Lua/ltablib.c:181 | tests/compat/image_observed.lua:120; tests/compat/observed_ask28.lua; tests/compat/observed_behav1225.lua:8; tests/compat/observed_behav2.lua:13; tests/device/api_check.lua:6 | PC đạt (82 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `table.remove` | có | có | có | Lua/ltablib.c:91 | tests/compat/observed_cy.lua:27; tests/compat/observed_known28.lua:25; tests/apicover (C); tests/compat/std_new.lua:63 | PC đạt (8 bài) | không | TEST-PASS |  |
| `table.show` | — | — | có | iOS/AutoBridge.c:6075 → iOS/AutoBridge.c:4361 | tests/strtableapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.size` | — | — | có | iOS/AutoBridge.c:5984 | tests/collections.lua:62 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `table.sort` | có | có | có | Lua/ltablib.c:345 | tests/compat/image_observed.lua:13; tests/compat/observed_backends.lua:5; tests/compat/observed_behav1225.lua:9; tests/compat/observed_behav2.lua:8; tests/device/ax_check.lua:11 | PC đạt (113 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `table.unpack` = `unpack` | có | có | có | Lua/ltablib.c:194 | tests/compat/image_observed.lua:90; tests/compat/observed_cs.lua:254; tests/compat/observed_cvn.lua:1197; tests/compat/observed_cy.lua:33; tests/device/api_check.lua:6 | PC đạt (48 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `table.values` | — | — | có | iOS/AutoBridge.c:5983 | tests/collections.lua:64 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## thread

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `thread.center_loop_set` | có | có | có | Lua/handbook/handbook.lua:628 → Lua/handbook/handbook.lua:615 | tests/compat/matrix_ready.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `thread.close` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.create` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.current_id` | có | có | có | Lua/handbook/handbook.lua:535 | tests/compat/observed_1223.lua:3; tests/compat/observed_uin.lua:50; tests/apicover (C); tests/compat/codex_thread.lua:3 | PC đạt (8 bài) | không | TEST-PASS |  |
| `thread.disable` | có | có | có | Lua/handbook/handbook.lua:618 → Lua/handbook/handbook.lua:471 | tests/compat/observed_uin.lua:63; tests/compat/codex_thread.lua:51 | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.disabled` | có | có | có | Lua/handbook/handbook.lua:619 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:63; tests/compat/codex_thread.lua:3; tests/compat/std_new.lua:71 | PC đạt (4 bài) | không | TEST-PASS |  |
| `thread.dispatch` | có | có | có | Lua/handbook/handbook.lua:542 → Lua/handbook/handbook.lua:541 | tests/compat/observed_1223.lua:4; tests/compat/observed_n6page.lua:4; tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:56; tests/device/input_check.lua:73 | PC đạt (29 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `thread.emit` | — | — | có | Lua/handbook/handbook.lua:585 → Lua/handbook/handbook.lua:469 | tests/apicover (C); tests/handbook/regress60.lua:26 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.exit` | có | có | có | Lua/handbook/handbook.lua:554 → Lua/handbook/handbook.lua:541 | tests/compat/matrix_ready.lua:11 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `thread.isyieldable` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.kill` | có | có | có | Lua/handbook/handbook.lua:548 → Lua/handbook/handbook.lua:541 | tests/compat/observed_n6page.lua:4; tests/compat/observed_uin.lua:51; tests/apicover (C); tests/compat/codex_thread.lua:50 | PC đạt (8 bài) | không | TEST-PASS |  |
| `thread.msleep` | có | có | có | Lua/compat/std.lua:406 → iOS/AutoBridge.c:1259 | tests/compat/observed_behav1225.lua:76; tests/compat/codex_thread.lua:3 | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.notify` | có | có | có | Lua/handbook/handbook.lua:629 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:64; tests/compat/codex_thread.lua:3; tests/compat/std_new.lua:70 | PC đạt (6 bài) | không | TEST-PASS |  |
| `thread.pump` | — | — | có | Lua/handbook/handbook.lua:613 → Lua/handbook/handbook.lua:505 | tests/apicover (C); tests/handbook/regress56.lua:58 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.register_event` | có | có | có | Lua/handbook/handbook.lua:569 → Lua/handbook/handbook.lua:541 | tests/apicover (C); tests/compat/input.lua:83; tests/handbook (C); tests/handbook-clang (C); tests/device/input_check.lua:100 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `thread.resume` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.run` | — | — | có | Lua/handbook/handbook.lua:546 → Lua/handbook/handbook.lua:541 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.run_loop` | — | — | có | Lua/handbook/handbook.lua:630 → iOS/AutoBridge.c:7468 | tests/apicover (C); tests/handbook/regress56.lua:56; tests/handbook/thread.lua:33 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.running` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.set_block` | có | có | có | Lua/handbook/handbook.lua:621 → Lua/handbook/handbook.lua:541 | tests/compat/observed_refstd_sys.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `thread.set_daemon` | có | có | có | Lua/handbook/handbook.lua:624 → Lua/handbook/handbook.lua:541 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:51; tests/compat/std_new.lua:71; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `thread.set_no_block` | có | có | có | Lua/handbook/handbook.lua:622 → Lua/handbook/handbook.lua:541 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.set_strict_sleep` | có | có | có | Lua/handbook/handbook.lua:623 → Lua/handbook/handbook.lua:541 | tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.sleep` | có | có | có | Lua/compat/std.lua:406 → Lua/compat/std.lua:404 | tests/compat/observed_behav1225.lua:76; tests/compat/observed_refstd_sys.lua; tests/compat/codex_thread.lua:3; tests/compat/std_new.lua:70 | PC đạt (6 bài) | không | TEST-PASS |  |
| `thread.start` | — | — | có | iOS/AutoBridge.c:6097 | tests/apicover (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.status` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.timer_start` | có | có | có | Lua/handbook/handbook.lua:595 → iOS/AutoBridge.c:7468 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:50; tests/apicover (C); tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `thread.timer_stop` = `timer.cancel` | có | có | có | Lua/handbook/handbook.lua:603 → iOS/AutoBridge.c:7468 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:52; tests/apicover (C); tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `thread.unregister_event` | có | có | có | Lua/handbook/handbook.lua:578 → Lua/handbook/handbook.lua:541 | tests/compat/observed_uin.lua:61; tests/apicover (C); tests/compat/input.lua:83; tests/handbook (C); tests/device/input_check.lua:100 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `thread.wait` | có | có | có | Lua/handbook/handbook.lua:555 → iOS/AutoBridge.c:7468 | tests/compat/observed_1223.lua:4; tests/compat/observed_uin.lua:50; tests/apicover (C); tests/borrowed/memory.lua:21 | PC đạt (15 bài) | không | TEST-PASS |  |
| `thread.wrap` | — | — | có | Lua/compat/AutoBridge.c:6095 → iOS/AutoBridge.c:6095 | tests/apicover (C); tests/dataapi (C); tests/engine (C); tests/integchain (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `thread.yield` | có | có | có | Lua/handbook/handbook.lua:607 → iOS/AutoBridge.c:7518 | tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |

## timer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `timer.after` | — | — | có | Lua/handbook/handbook.lua:636 → iOS/AutoBridge.c:7468 | tests/apicover (C); tests/handbook/regress56.lua:60; tests/handbook/thread.lua:33; tests/screenorig (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `timer.cancel` | — | — | có | Lua/handbook/handbook.lua:603 → iOS/AutoBridge.c:7468 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_uin.lua:52; tests/apicover (C); tests/handbook (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `timer.elapsed` | — | — | có | Lua/handbook/handbook.lua:635 → Lua/handbook/handbook.lua:12 | tests/apicover (C); tests/dataapi (C); tests/integchain (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `timer.every` | — | — | có | Lua/handbook/handbook.lua:636 → iOS/AutoBridge.c:7468 | tests/apicover (C); tests/handbook/regress56.lua:60; tests/handbook/thread.lua:33; tests/screenorig (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `timer.sleep` = `sys.msleep` | — | — | có | Lua/handbook/handbook.lua:516 → iOS/AutoBridge.c:1259 | tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:111; tests/compat/observed_jsurl.lua:146; tests/compat/observed_n4touch.lua:170 | PC đạt (60 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `timer.tick` = `sys.tick` | — | — | có | iOS/AutoBridge.c:1303 | tests/ffi/observed_ask_ffi.lua; tests/apicover (C); tests/compat/std_new.lua:42; tests/compat_net/lcurl_own.lua:7 | PC đạt (16 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## touch

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `touch._down` | — | — | có | iOS/AutoBridge.c:585 |  |  | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `touch.click` = `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/auto (C); tests/compat/hb_input.lua:12 | PC đạt (9 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.down` = `touch.on` | có | có | có | Lua/compat/input.lua:65 → Lua/compat/input.lua:57 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:12; tests/compat/input.lua:21 | PC đạt (8 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.drag` | — | — | có | Lua/compat/input.lua:156 → iOS/AutoBridge.c:583 | tests/auto (C); tests/handbook/regress56.lua:58; tests/screenorig (C) | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `touch.hand_begin` | có | có | có | Lua/compat/input.lua:185 → Lua/compat/input.c:121 | tests/compat/observed_n4touch.lua:169; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.hand_end` | có | có | có | Lua/compat/input.lua:186 → Lua/compat/input.c:121 | tests/compat/observed_n4touch.lua:169; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.init` | có | có | có | Lua/compat/input.lua:178 → Lua/compat/input.lua:22 | tests/compat/input.lua:32 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.move` | có | có | có | Lua/compat/input.lua:74 → iOS/AutoBridge.c:583 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/auto (C); tests/compat/hb_input.lua:10; tests/device/input_check.lua:114 | PC đạt (9 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.move_to` = `touch.move` | có | có | có | Lua/compat/input.lua:74 → iOS/AutoBridge.c:583 | tests/compat/observed_n4touch.lua:156; tests/auto (C); tests/compat/hb_input.lua:12; tests/compat/input.lua:30 | PC đạt (6 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.off` = `touch.up` | có | có | có | Lua/compat/input.lua:80 → iOS/AutoBridge.c:584 | tests/compat/observed_n4touch.lua:153; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:10; tests/compat/input.lua:26; tests/device/input_check.lua:114 | PC đạt (8 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.old_down` = `touchDown` | có | có | có | Lua/compat/input.lua:171 → Lua/compat/input.lua:166 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.old_move` = `touchMove` | có | có | có | Lua/compat/input.lua:172 → iOS/AutoBridge.c:583 | tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.old_up` = `touchUp` | có | có | có | Lua/compat/input.lua:173 → iOS/AutoBridge.c:584 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.on` | có | có | có | Lua/compat/input.lua:65 → Lua/compat/input.lua:57 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:12; tests/compat/input.lua:21; tests/device/api_check.lua:32 | PC đạt (8 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.send_multi` | có | có | có | Lua/compat/input.lua:189 → iOS/AutoBridge.c:584 | tests/compat/observed_n4touch.lua:171; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.set_accuracy` | có | có | có | Lua/compat/input.lua:179 → Lua/compat/input.lua:22 | tests/compat/input.lua:32 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.set_mode` | có | có | có | Lua/compat/input.lua:181 → Lua/compat/input.lua:22 | tests/compat/input.lua:32; tests/device/input_check.lua:117 | PC đạt (1 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |
| `touch.set_show_pose` = `touch.show_pose` | có | có | có | Lua/compat/input.lua:183 → iOS/AutoBridge.c:823 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: touch.show_pose: cần quyền Apple/entitlement được hỗ trợ (chưa khả dụng — READY-PENDING-PERMISSION) | com.apple.private.hid.client.event-dispatch, …service-protected | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `touch.show_pose` | có | có | có | Lua/compat/input.lua:183 → iOS/AutoBridge.c:823 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: touch.show_pose: cần quyền Apple/entitlement được hỗ trợ (chưa khả dụng — READY-PENDING-PERMISSION) | com.apple.private.hid.client.event-dispatch, …service-protected | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `touch.swipe` = `touch.drag` | — | — | có | Lua/compat/input.lua:156 → iOS/AutoBridge.c:583 | tests/auto (C); tests/handbook/regress56.lua:58; tests/screenorig (C) | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `touch.tap` = `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/auto (C); tests/compat/hb_input.lua:12; tests/device/api_check.lua:31 | PC đạt (9 bài); bộ kiểm iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.up` | có | có | có | Lua/compat/input.lua:80 → iOS/AutoBridge.c:584 | tests/compat/observed_n4touch.lua:153; tests/compat/hb_input.lua:12; tests/compat/input.lua:26; tests/handbook/device.lua:12 | PC đạt (5 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED | cần mốc đối chiếu |

## ui_element

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ui_element.clear_text` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36; tests/device/ax_check.lua:35 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.click` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/hb_input.lua:41; tests/compat/input.lua:149; tests/device/input_check.lua:126 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.decrease` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.expand` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/uielem_observe.lua:23 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.find` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:38; tests/compat/input.lua:148; tests/device/input_check.lua:125 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.find_all` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:39; tests/compat/input.lua:147 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.get_auto_restart_call_count` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:16; tests/compat/input.lua:144 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.get_ui_snapshot_once` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:130 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.hit_test` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:170; tests/device/input_check.lua:64 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.increase` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.input_text` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36; tests/device/ax_check.lua:33 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.list_text_elements` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:140; tests/compat/input.lua:144 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.observe` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:208; tests/compat/objs_census.lua:217; tests/compat/uielem_observe.lua:13; tests/extlibs-ssl (C) | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.release` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:106; tests/compat/uielem_observe.lua:23 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.release_handle` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:108 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.scroll` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.set_auto_restart_call_count_threshold` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.set_checked` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.set_text` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36; tests/device/ax_check.lua:34 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.set_value` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.snapshot` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:116; tests/compat/calls_elements.lua:11; tests/compat/hb_input.lua:37; tests/compat/input.lua:147 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.springboard_state` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:182 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.stop_service` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:185; tests/compat/input.lua:145 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `ui_element.text_element_at_position` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:171; tests/compat/hb_input.lua:40; tests/compat/input.lua:145 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.toggle` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## ui_element_builtin

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ui_element_builtin.__list_text_elements_for_service` | — | có NEW | có | Lua/compat/input.lua:444 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:177 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.__retain` | — | có NEW | có | Lua/compat/input.lua:444 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:173 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.clear_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.click` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/hb_input.lua:41; tests/compat/input.lua:149 | PC đạt (2 bài) | không | UNVERIFIED | lỗi đối số đã đối chiếu; lượt chạy thật bấm hoặc đổi dịch vụ nên không gọi trên bản gốc (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.decrease` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.expand` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/uielem_observe.lua:23 | PC đạt (1 bài) | không | UNVERIFIED | lỗi đối số đã đối chiếu; lượt chạy thật bấm hoặc đổi dịch vụ nên không gọi trên bản gốc (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.find` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:38; tests/compat/input.lua:148 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.find_all` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:39; tests/compat/input.lua:147 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.get_auto_restart_call_count` | có | có | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:16; tests/compat/input.lua:144 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.get_ui_snapshot_once` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:130 | PC đạt (1 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.hit_test` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:170 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.increase` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.input_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.list_text_elements` | có | có | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:140; tests/compat/input.lua:144; tests/device/input_check.lua:22 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ui_element_builtin.observe` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:208; tests/compat/objs_census.lua:217; tests/compat/uielem_observe.lua:13; tests/extlibs-ssl (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `ui_element_builtin.release` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:106; tests/compat/uielem_observe.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ui_element_builtin.release_handle` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:108 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.scroll` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.set_auto_restart_call_count_threshold` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | lỗi đối số đã đối chiếu; lượt chạy thật bấm hoặc đổi dịch vụ nên không gọi trên bản gốc (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.set_checked` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | UNVERIFIED | lỗi đối số đã đối chiếu; lượt chạy thật bấm hoặc đổi dịch vụ nên không gọi trên bản gốc (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.set_text` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.set_value` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.snapshot` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:116; tests/compat/calls_elements.lua:11; tests/compat/hb_input.lua:37; tests/compat/input.lua:147 | PC đạt (7 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.springboard_state` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:182 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.stop_service` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:185; tests/compat/input.lua:145 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `ui_element_builtin.text_element_at_position` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:171; tests/compat/hb_input.lua:40; tests/compat/input.lua:145; tests/device/input_check.lua:123 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `ui_element_builtin.toggle` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## utf8

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `utf8.char` | có | có | có | Lua/lutf8lib.c:165 | tests/compat/observed_spd.lua; tests/apicover (C); tests/handbook/regress57.lua; tests/handbook/regress59.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `utf8.codepoint` | có | có | có | Lua/lutf8lib.c:126 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `utf8.codes` | có | có | có | Lua/lutf8lib.c:258 | tests/handbook/text.lua:8; tests/plistenc (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utf8.len` | có | có | có | Lua/lutf8lib.c:96 | tests/compat/observed_ask28.lua:16; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cy.lua:41 | PC đạt (64 bài) | không | TEST-PASS |  |
| `utf8.offset` | có | có | có | Lua/lutf8lib.c:187 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## utils

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `utils.add_contacts` | có | có | có | Lua/compat/system.lua:367 → Lua/handbook/handbook.lua:12 | tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `utils.add_contacts_start` | có | có | có | Lua/compat/system.lua:369 → Lua/compat/system.lua:18 | tests/compat/system_zcalls.lua:85 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `utils.base64_decode` = `base64.decode` | — | — | có | iOS/AutoBridge.c:2151 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/codec (C) | PC đạt (14 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.base64_encode` = `base64.encode` | — | — | có | iOS/AutoBridge.c:2143 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/codec (C) | PC đạt (13 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.clear_contacts` | có | có | có | Lua/handbook/handbook.lua:1634 → iOS/AutoBridge.c:5366 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `utils.clear_contacts_start` | có | có | có | Lua/compat/system.lua:375 | tests/compat/matrix_act.lua:18 | PC đạt (1 bài) | không | UNVERIFIED | xoá, ghi, hoặc đọc bảng nhớ tạm, danh bạ, tệp của chủ máy: không gọi trên bản gốc (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `utils.close_code_scanner` | có | có | có | iOS/AutoBridge.c:5381 | tests/apicover (C); tests/compat/matrix_act.lua:23 | PC đạt (2 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `utils.crc32` | — | — | có | iOS/AutoBridge.c:2822 | tests/borrowed/memory.lua:20; tests/compat/std_new.lua:10; tests/dataapi (C); tests/fileapi (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.date_from_format` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:100 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.date_from_rfc1123` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:96; tests/compat/codex_utils.lua:38; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `utils.date_from_rfc3339` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:77; tests/compat/codex_utils.lua:39; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `utils.date_to_format` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/matrix_check.lua:9 | PC: từ chối: utils.date_*_format: không có DateFormatter của hệ thống; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `utils.date_to_rfc1123` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:99; tests/compat/codex_utils.lua:41; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `utils.date_to_rfc3339` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:77; tests/compat/codex_utils.lua:40; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `utils.gen_uuid` | có | có | có | iOS/AutoBridge.c:5271 | tests/compat/observed_cbase.lua:81; tests/compat/codex_file.lua:3; tests/compat/codex_json.lua:3; tests/compat/codex_plist.lua:3 | PC đạt (9 bài) | không | TEST-PASS |  |
| `utils.hex_decode` | — | — | có | iOS/AutoBridge.c:2569 | tests/apicover (C); tests/compat/std_rsa.lua:14; tests/dataapi (C); tests/imgops (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.hex_encode` | — | — | có | iOS/AutoBridge.c:2561 | tests/apicover (C); tests/dataapi (C); tests/integchain (C); tests/plistenc (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.hotp_counter` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:79; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `utils.hotp_next` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:79; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `utils.is_launch_via_app` | có | có | có | iOS/AutoBridge.c:6216 | tests/apicover (C); tests/compat/codex_utils.lua:3; tests/compat/matrix_global.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `utils.launch_args` | có | có | có | Lua/compat/system.lua:377 → iOS/AutoBridge.c:6213 | tests/apicover (C); tests/compat/codex_utils.lua:3; tests/compat/system.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `utils.md5` | — | — | có | iOS/AutoBridge.c:2667 | tests/compat/observed_files.lua:20; tests/apicover (C); tests/borrowed/memory.lua:20; tests/compat/std_more.lua:20 | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.net_ip` | có | có | có | Lua/compat/system.lua:379 | tests/compat/matrix_act.lua:23 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `utils.open_code_scanner` | có | có | có | Lua/compat/system.lua:374 → iOS/AutoBridge.c:5373 | tests/compat/codex_utils.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.qr_encode` | có | có | có | Lua/compat/std.lua:69 → iOS/AutoBridge.c:5316 | tests/compat/observed_ask28.lua; tests/compat/codex_utils.lua:3; tests/handbook (C); tests/handbook-clang (C); tests/device/image_check.lua:40 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `utils.random_bytes` | — | — | có | iOS/AutoBridge.c:5261 | tests/dataapi (C); tests/imgops (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.remove_all_contacts` = `utils.clear_contacts` | có | có | có | Lua/handbook/handbook.lua:1634 → iOS/AutoBridge.c:5366 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `utils.sha1` | — | — | có | iOS/AutoBridge.c:2722 | tests/apicover (C); tests/borrowed/memory.lua:20; tests/compat/std_rsa.lua:14; tests/dataapi (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.sha256` | — | — | có | iOS/AutoBridge.c:2763 | tests/borrowed/memory.lua:20; tests/compat/std_rsa.lua:14; tests/compat/system_root.lua:21; tests/dataapi (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.sha512` | — | — | có | iOS/AutoBridge.c:2808 | tests/compat/observed_spd.lua:29; tests/compat/std_rsa.lua:14 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.totp_next` | có | có | có | Lua/compat/std.lua:430 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:100; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `utils.url_decode` | — | — | có | iOS/AutoBridge.c:2593 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.url_encode` | — | — | có | iOS/AutoBridge.c:2583 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `utils.video_to_album` | có | có | có | Lua/compat/system.lua:376 → iOS/AutoBridge.c:5387 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: utils.video_to_album: quyền 'photos_add' restricted — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## vocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `vocr.ocr_image` | — | — | có | iOS/HostExtras.h:123 | tests/auto (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `vocr.ocr_obj` | — | — | có | iOS/HostExtras.h:132 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `vocr.ocr_screen` = `screen.ocr` | — | — | có | iOS/AutoBridge.c:1226 | tests/auto (C); tests/pickerrun (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `vocr.report_error` | — | — | có | iOS/AutoBridge.c:6208 → iOS/AutoBridge.c:4361 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: vocr.report_error: không có dịch vụ VOCR — chỉ ghi log cục bộ | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## vpnconf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `vpnconf.connect` | có | có | có | Lua/handbook/handbook.lua:1666 → Lua/handbook/handbook.lua:1641 | tests/compat/vpn.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.create` | có | có | có | Lua/compat/system.lua:426 → Lua/handbook/handbook.lua:1657 | tests/compat/vpn.lua:27; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.delete` | có | có | có | Lua/compat/system.lua:428 → Lua/handbook/handbook.lua:1665 | tests/compat/vpn.lua:28; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.disconnect` | có | có | có | Lua/handbook/handbook.lua:1666 → Lua/handbook/handbook.lua:1641 | tests/compat/vpn.lua:15; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.list` | có | có | có | Lua/compat/system.lua:425 → Lua/compat/system.lua:9 | tests/compat/vpn.lua:10; tests/handbook (C); tests/handbook-clang (C); tests/hb (C); tests/device/system_check.lua:51 | PC đạt (4 bài); bộ kiểm iPhone đạt | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.select` | có | có | có | Lua/compat/system.lua:427 → Lua/handbook/handbook.lua:1663 | tests/compat/vpn.lua:19; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.selected` | — | có NEW | có | Lua/handbook/handbook.lua:1664 → Lua/handbook/handbook.lua:1640 | tests/compat/vpn.lua:11 | PC đạt (1 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.status` | có | có | có | Lua/handbook/handbook.lua:1667 → Lua/handbook/handbook.lua:1640 | tests/compat/matrix_act.lua:16; tests/compat/system.lua:38; tests/compat/vpn.lua:11; tests/handbook (C) | PC đạt (6 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |

## webview

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `webview.destroy` | có | có | có | Lua/compat/input.lua:362 → iOS/AutoBridge.c:5493 | tests/apicover (C); tests/screenorig (C); tests/device/input_check.lua:36 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `webview.eval` | có | có | có | Lua/compat/input.lua:366 → iOS/AutoBridge.c:5429 | tests/screenorig (C); tests/device/input_check.lua:11 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `webview.frame` | có | có | có | Lua/compat/input.lua:351 → iOS/AutoBridge.c:5491 | tests/apicover (C); tests/compat/input.lua:131; tests/screenorig (C); tests/device/input_check.lua:31 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `webview.hide` | có | có | có | Lua/compat/input.lua:361 → iOS/AutoBridge.c:5492 | tests/apicover (C); tests/screenorig (C); tests/device/ts_check.lua:61 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `webview.rect` | có | có | có | Lua/compat/input.lua:358 | tests/compat/input.lua:131 | PC đạt (1 bài) | không | TEST-PASS |  |
| `webview.service_state` | — | — | có | Lua/compat/input.lua:364 → Lua/compat/input.lua:27 | tests/device/input_check.lua:15 | bộ kiểm iPhone đạt | không | SOURCE-ONLY (riêng XtouchPR) | cần kết quả riêng cho lệnh |
| `webview.show` | có | có | có | Lua/compat/input.lua:334 → iOS/AutoBridge.c:5429 | tests/compat/input.lua:122; tests/dialogform (C); tests/screenorig (C); tests/device/input_check.lua:29 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |

## wificonf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `wificonf.get_config` | — | có NEW | có | Lua/compat/system_net.lua:119 → Lua/compat/system_net.lua:47 | tests/compat/observed_sysmods.lua:14; tests/compat/system_sysmisc.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `wificonf.networks` | — | có NEW | có | Lua/compat/system_net.lua:117 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `wificonf.set_config` | — | có NEW | có | Lua/compat/system_net.lua:136 → Lua/compat/system_net.lua:47 | tests/compat/system_sysmisc.lua:11; tests/device/sysmisc_check.lua:50 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | đường ghi mới chạy với bản giả trên PC (docs/ORIGINAL-20261225.md “set_config”) |

## xpp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xpp.bundle_path` | có | có | có | Lua/xui/xui.lua:117 | tests/compat/matrix_global.lua; tests/xuiapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.dismiss_ui` = `xui.dismiss` | có | có | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7333 | tests/compat/matrix_act.lua; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.info` | có | có | có | Lua/xui/xui.lua:110 → Lua/xui/xui.lua:81 | tests/compat/input.lua:136; tests/xuiapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.reload_ui` = `xui.reload` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:418 | tests/compat/calls_misc.lua:39; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.resource_path` | có | có | có | Lua/compat/input.lua:421 → Lua/xui/xui.lua:120 | tests/compat/input.lua:136; tests/xuiapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.setup_ui` = `xui.setup` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:416 | tests/xui (C); tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.show_ui` = `xui.show` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:417 | tests/compat/calls_misc.lua:39; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.ui_dismiss` = `xui.dismiss` | có | có | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7333 | tests/compat/matrix_act.lua; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.ui_reload` = `xui.reload` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:418 | tests/compat/calls_misc.lua:39; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.ui_setup` = `xui.setup` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:416 | tests/xui (C); tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.ui_show` = `xui.show` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:417 | tests/compat/calls_misc.lua:39; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.clear` = `xui.clear` | — | có NEW | có | Lua/compat/input.lua:415 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:42; tests/compat/input.lua:139; tests/xuiapi (C) | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.dismiss` = `xui.dismiss` | — | có NEW | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7333 | tests/compat/matrix_act.lua; tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.get` = `xui.get` | — | có NEW | có | Lua/compat/input.lua:408 → Lua/compat/input.lua:24 | tests/compat/observed_uigap.lua:5; tests/compat/observed_uin.lua:10; tests/compat/input.lua:139; tests/xui (C) | PC đạt (5 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.read` = `xui.read` | — | có NEW | có | Lua/compat/input.lua:413 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.reload` = `xui.reload` | — | có NEW | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:418 | tests/compat/calls_misc.lua:39; tests/compat/input.lua:111; tests/xuiapi (C) | PC đạt (3 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `xpp.xui.set` = `xui.set` | — | có NEW | có | Lua/compat/input.lua:409 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:12; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.setup` = `xui.setup` | — | có NEW | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:416 | tests/xui (C); tests/xuiapi (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `xpp.xui.show` = `xui.show` | — | có NEW | có | Lua/compat/input.lua:340 → Lua/compat/input.lua:417 | tests/compat/calls_misc.lua:39; tests/compat/input.lua:122; tests/dialogform (C); tests/xuiapi (C) | PC đạt (4 bài) | không | UNVERIFIED | hiện hoặc đóng cửa sổ trên máy; xui_dialog_dismiss() không đối số làm tiến trình script của bản gốc kết thúc: không gọi (docs/ORIGINAL-20261225.md “Lượt ask”) |
| `xpp.xui.write` = `xui.write` | — | có NEW | có | Lua/compat/input.lua:414 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## xui

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xui.clear` | có | — REMOVED | có | Lua/compat/input.lua:415 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:42; tests/compat/input.lua:139; tests/xuiapi (C) | PC đạt (3 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.dismiss` | có | — REMOVED | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7333 | tests/compat/matrix_act.lua; tests/xuiapi (C) | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.get` | có | — REMOVED | có | Lua/compat/input.lua:408 → Lua/compat/input.lua:24 | tests/compat/observed_uigap.lua:5; tests/compat/observed_uin.lua:10; tests/compat/input.lua:139; tests/xui (C) | PC đạt (5 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.read` | có | — REMOVED | có | Lua/compat/input.lua:413 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.reload` | có | — REMOVED | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:418 | tests/compat/calls_misc.lua:39; tests/compat/input.lua:111; tests/xuiapi (C) | PC đạt (3 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.set` | có | — REMOVED | có | Lua/compat/input.lua:409 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:12; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.setup` | có | — REMOVED | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:416 | tests/xui (C); tests/xuiapi (C) | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.show` | có | — REMOVED | có | Lua/compat/input.lua:340 → Lua/compat/input.lua:417 | tests/compat/calls_misc.lua:39; tests/compat/input.lua:122; tests/dialogform (C); tests/xuiapi (C) | PC đạt (4 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.write` | có | — REMOVED | có | Lua/compat/input.lua:414 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139; tests/xui (C); tests/xuiapi (C) | PC đạt (4 bài) | không | TEST-PASS (chỉ gốc cũ) |  |

## zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `zip.open` | — | — | có | iOS/AutoBridge.c:6565 | tests/borrowed/finalizers.lua:12; tests/borrowed/memory.lua:15; tests/compat/codex_zip.lua:26; tests/compat/system_zcalls.lua:40; tests/device/net_check.lua:37 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

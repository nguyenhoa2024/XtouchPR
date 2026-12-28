<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Biến toàn cục

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## (hàm toàn cục)

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `Block_release` | có | có | có | Lua/compat/ffi_system.c:167 | tests/ffi/blocks.lua:15 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFAbsoluteTimeGetCurrent` | có | có | có | Lua/compat/ffi_apple.c:277 | tests/ffi/runloop.lua:10; tests/ffi/stop_loop.lua:2; tests/device/ffi_check.lua:29 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRelease` | có | có | có | Lua/compat/ffi_apple.c:278 | tests/ffi/runloop.lua:48; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopAddCommonMode` | có | có | có | Lua/compat/ffi_apple.c:204 | tests/ffi/runloop.lua:8 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopAddObserver` | có | có | có | Lua/compat/ffi_apple.c:209 | tests/ffi/runloop.lua:21 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopAddSource` | có | có | có | Lua/compat/ffi_apple.c:209 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopAddTimer` | có | có | có | Lua/compat/ffi_apple.c:209 | tests/ffi/runloop.lua:13; tests/ffi/stop_loop.lua:2; tests/device/ffi_check.lua:29 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopContainsObserver` | có | có | có | Lua/compat/ffi_apple.c:211 | tests/ffi/runloop.lua:21 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopContainsSource` | có | có | có | Lua/compat/ffi_apple.c:211 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopContainsTimer` | có | có | có | Lua/compat/ffi_apple.c:211 | tests/ffi/runloop.lua:13 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopGetCurrent` | có | có | có | Lua/compat/ffi_apple.c:199 | tests/ffi/runloop.lua:4 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopGetMain` | có | có | có | Lua/compat/ffi_apple.c:200 | tests/ffi/runloop.lua:33 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopGetNextTimerFireDate` | có | có | có | Lua/compat/ffi_apple.c:205 | tests/ffi/runloop.lua:15 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopIsWaiting` | có | có | có | Lua/compat/ffi_apple.c:203 | tests/ffi/runloop.lua:6 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverCreateWithHandler` | có | có | có | Lua/compat/ffi_apple.c:227 | tests/ffi/runloop.lua:19 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverDoesRepeat` | có | có | có | Lua/compat/ffi_apple.c:272 | tests/ffi/runloop.lua:20 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverGetActivities` | có | có | có | Lua/compat/ffi_apple.c:274 | tests/ffi/runloop.lua:20 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverGetOrder` | có | có | có | Lua/compat/ffi_apple.c:275 | tests/ffi/runloop.lua:20 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverInvalidate` | có | có | có | Lua/compat/ffi_apple.c:276 | tests/ffi/runloop.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopObserverIsValid` | có | có | có | Lua/compat/ffi_apple.c:273 | tests/ffi/runloop.lua:20 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopPerformBlock` | có | có | có | Lua/compat/ffi_apple.c:256 | tests/ffi/runloop.lua:25; tests/device/ffi_check.lua:30 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopRemoveObserver` | có | có | có | Lua/compat/ffi_apple.c:210 | tests/ffi/runloop.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopRemoveSource` | có | có | có | Lua/compat/ffi_apple.c:210 | tests/ffi/runloop.lua:36 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopRemoveTimer` | có | có | có | Lua/compat/ffi_apple.c:210 | tests/ffi/runloop.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopRun` | có | có | có | Lua/compat/ffi_apple.c:174 | tests/ffi/runloop.lua:29 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopRunInMode` | có | có | có | Lua/compat/ffi_apple.c:175 | tests/ffi/runloop.lua:16; tests/device/ffi_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopRunWithAutoreleasePool` | có | có | có | Lua/compat/ffi_apple.c:191 | tests/ffi/runloop.lua:29 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopSourceCreate` | có | có | có | Lua/compat/ffi_apple.c:243 | tests/ffi/runloop.lua:35 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopStop` | có | có | có | Lua/compat/ffi_apple.c:201 | tests/ffi/runloop.lua:25; tests/device/ffi_check.lua:30 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopTimerCreateWithHandler` | có | có | có | Lua/compat/ffi_apple.c:214 | tests/ffi/runloop.lua:11; tests/ffi/stop_loop.lua:2; tests/device/ffi_check.lua:29 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopTimerDoesRepeat` | có | có | có | Lua/compat/ffi_apple.c:265 | tests/ffi/runloop.lua:12 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopTimerGetInterval` | có | có | có | Lua/compat/ffi_apple.c:267 | tests/ffi/runloop.lua:12 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopTimerGetNextFireDate` | có | có | có | Lua/compat/ffi_apple.c:268 | tests/ffi/runloop.lua:12 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopTimerGetOrder` | có | có | có | Lua/compat/ffi_apple.c:270 | tests/ffi/runloop.lua:12 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopTimerInvalidate` | có | có | có | Lua/compat/ffi_apple.c:271 | tests/ffi/runloop.lua:17; tests/device/ffi_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `CFRunLoopTimerIsValid` | có | có | có | Lua/compat/ffi_apple.c:266 | tests/ffi/runloop.lua:12 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopTimerSetNextFireDate` | có | có | có | Lua/compat/ffi_apple.c:269 | tests/ffi/runloop.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `CFRunLoopWakeUp` | có | có | có | Lua/compat/ffi_apple.c:202 | tests/ffi/runloop.lua:33 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `DelAllPhoto` | có | có | có | Lua/compat/system.lua:422 → iOS/AutoBridge.c:3231 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `IOHIDEventAppendEvent` | có | có | có | Lua/compat/ffi_system.c:360 | tests/ffi/hid.lua:18; tests/device/ffi_check.lua:52 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventCreateDigitizerEvent` | có | có | có | Lua/compat/ffi_system.c:339 | tests/ffi/hid.lua:12; tests/device/ffi_check.lua:52 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventCreateDigitizerFingerEventWithQuality` | có | có | có | Lua/compat/ffi_system.c:346 | tests/ffi/hid.lua:14; tests/device/ffi_check.lua:52 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventCreateKeyboardEvent` | có | có | có | Lua/compat/ffi_system.c:354 | tests/ffi/hid.lua:7; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetAttributeData` | có | có | có | Lua/compat/ffi_system.c:388 | tests/ffi/hid.lua:31 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetAttributeDataLength` | có | có | có | Lua/compat/ffi_system.c:386 | tests/ffi/hid.lua:31 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetAttributeDataPtr` | có | có | có | Lua/compat/ffi_system.c:387 | tests/ffi/hid.lua:31 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetChildren` | có | có | có | Lua/compat/ffi_system.c:378 | tests/ffi/hid.lua:18; tests/device/ffi_check.lua:53 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetEventFlags` | có | có | có | Lua/compat/ffi_system.c:364 | tests/ffi/hid.lua:28 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetFloatValue` | có | có | có | Lua/compat/ffi_system.c:372 | tests/ffi/hid.lua:13; tests/device/ffi_check.lua:53 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetFloatValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:373 | tests/ffi/hid.lua:24 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetIntegerValue` | có | có | có | Lua/compat/ffi_system.c:370 | tests/ffi/hid.lua:10; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetIntegerValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:371 | tests/ffi/hid.lua:26 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetParent` | có | có | có | Lua/compat/ffi_system.c:363 | tests/ffi/hid.lua:18 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventGetSenderID` | có | có | có | Lua/compat/ffi_system.c:366 | tests/ffi/hid.lua:28; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetTimeStamp` | có | có | có | Lua/compat/ffi_system.c:368 | tests/ffi/hid.lua:28; tests/device/ffi_check.lua:53 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventGetType` | có | có | có | Lua/compat/ffi_system.c:362 | tests/ffi/hid.lua:8; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventRemoveEvent` | có | có | có | Lua/compat/ffi_system.c:361 | tests/ffi/hid.lua:20 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetAttributeData` | có | có | có | Lua/compat/ffi_system.c:396 | tests/ffi/hid.lua:31 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetEventFlags` | có | có | có | Lua/compat/ffi_system.c:365 | tests/ffi/hid.lua:28 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetFloatValue` | có | có | có | Lua/compat/ffi_system.c:376 | tests/ffi/hid.lua:24 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetFloatValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:377 | tests/ffi/hid.lua:25 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetIntegerValue` | có | có | có | Lua/compat/ffi_system.c:374 | tests/ffi/hid.lua:26; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventSetIntegerValueWithOptions` | có | có | có | Lua/compat/ffi_system.c:375 | tests/ffi/hid.lua:27 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSetSenderID` | có | có | có | Lua/compat/ffi_system.c:367 | tests/ffi/hid.lua:28; tests/device/ffi_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventSetTimeStamp` | có | có | có | Lua/compat/ffi_system.c:369 | tests/ffi/hid.lua:28; tests/device/ffi_check.lua:53 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `IOHIDEventSystemClientCreate` | có | có | có | Lua/compat/ffi_system.c:404 | tests/ffi/hid.lua:35 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `IOHIDEventSystemClientDispatchEvent` | có | có | có | Lua/compat/ffi_system.c:405 | tests/ffi/hid.lua:35 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `NSLog` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/device/ffi_check.lua:64 | iPhone đạt | không | TEST-PASS |  |
| `XXTHomeDirectory` = `userPath` | có | có | có | Lua/compat/std.lua:456 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/compat/system.lua:39; tests/handbook (C); tests/device/ts_check.lua:8 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `XXT_RUNTIME_PREFERENCES_LOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_PREFERENCES_UNLOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_PREFERENCES_WRITE` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_SHARED_LOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `XXT_RUNTIME_SHARED_UNLOCK` | — | có NEW | — |  |  |  | không | MISSING | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `addContactToAB` | có | có | có | Lua/compat/system.lua:423 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `addDmOcrDict` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `addDmOcrDictEx` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `addTSOcrDict` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `addTSOcrDictEx` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:117; tests/device/ts_check.lua:48 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `answer_call` | có | có | có | Lua/compat/system.lua:413 → Lua/compat/system.lua:411 | tests/compat/system.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `appBundlePath` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:19 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `appDataPath` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `appIsRunning` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `appKill` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `appRun` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `appRunning` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92 | PC đạt (2 bài) | không | TEST-PASS |  |
| `assert` | có | có | có | Lua/lbaselib.c:438 | tests/compat/image_observed.lua:716; tests/compat/observed_1223.lua:12; tests/compat/observed_backends.lua:22; tests/compat/observed_behav1225.lua:37; tests/device/ax_check.lua:20 | PC đạt (162 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `autoreleasepool` | có | có | có | Lua/compat/ffi_apple.c:457 | tests/ffi/blocks.lua:23; tests/device/ffi_check.lua:47 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `autoreleasewrap` | có | có | có | Lua/compat/ffi_apple.c:465 | tests/ffi/blocks.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `batteryStatus` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:103; tests/device/ts_check.lua:15 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `bypass_jetsam` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: bypass_jetsam: the system keeps the limit of this process | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `catchTouchPoint` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ts_check.lua:58 | PC: từ chối: catchTouchPoint: touches of the user cannot be read; iPhone đạt | không | UNVERIFIED |  |
| `changeSpeed` | có | có | có | Lua/compat/ts.lua:18 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `checkScriptAuth` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `checkTable` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:130; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `clearAllPhotos` = `DelAllPhoto` | có | có | có | Lua/compat/system.lua:422 → iOS/AutoBridge.c:3231 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `clearCookies` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `clearIDFAV` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.idfav: không có tiến trình root: posix_spawn as root: Operation not permitted | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `clearKeyChain` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `clearPasteboard` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `clipText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `closeApp` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `closeLog` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `cloudOcrInit` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `cloudOcrText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `cloudOcrTextEx` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: the cloud recognition of TouchSprite is not available; use cloud_ocr or ocrText | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `collectgarbage` | có | có | có | Lua/lbaselib.c:201 | tests/compat/observed_cv_h264.lua:61; tests/compat/observed_dc.lua:20; tests/compat/observed_uielem.lua:113; tests/compat/input.lua:101 | PC đạt (24 bài) | không | TEST-PASS |  |
| `connectToWifi` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: SSID must be a non-empty string | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `copyText` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `cpdistributed_messaging_center_register_callback` | có | có | có |  | tests/device/ax_check.lua:51 | iPhone đạt | không | UNVERIFIED |  |
| `cpdistributed_messaging_center_run_server` | có | có | có |  | tests/device/ax_check.lua:51 | iPhone đạt | không | UNVERIFIED |  |
| `cpdistributed_messaging_center_run_server_on_current_thread` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cpdistributed_messaging_center_send_message` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `cpdistributed_messaging_center_send_message_and_receive_reply` | có | có | có |  | tests/device/ax_check.lua:52 | iPhone đạt | không | UNVERIFIED |  |
| `cpdistributed_messaging_center_stop_server` | có | có | có |  | tests/device/ax_check.lua:52 | iPhone đạt | không | UNVERIFIED |  |
| `crc32File` | có | có | có | Lua/compat/ts.lua:19 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `deepCopyTable` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `delFile` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:112; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `deviceIsAuth` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `deviceIsLock` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:102 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dialogInput` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:87 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dialogRet` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:87 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_after` | có | có | có | Lua/compat/ffi_apple.c:367 | tests/ffi/dispatch.lua:32; tests/ffi/runloop.lua:31; tests/device/ffi_check.lua:27 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `dispatch_async` | có | có | có | Lua/compat/ffi_apple.c:365 | tests/ffi/dispatch.lua:21; tests/ffi/stop_loop.lua:3; tests/device/ffi_check.lua:26 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `dispatch_barrier_async` | có | có | có | Lua/compat/ffi_apple.c:366 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `dispatch_barrier_sync` | có | có | có | Lua/compat/ffi_apple.c:393 | tests/ffi/dispatch.lua:56 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_get_current_queue` | có | có | có | Lua/compat/ffi_apple.c:302 | tests/ffi/dispatch.lua:13 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_get_global_queue` | có | có | có | Lua/compat/ffi_apple.c:301 | tests/ffi/dispatch.lua:7; tests/ffi/runloop.lua:31; tests/ffi/stop_loop.lua:3; tests/device/ffi_check.lua:19 | PC đạt (3 bài); iPhone đạt | không | UNVERIFIED |  |
| `dispatch_get_main_queue` | có | có | có | Lua/compat/ffi_apple.c:300 | tests/ffi/dispatch.lua:7; tests/ffi/stop_loop.lua:4; tests/run (C); tests/device/ffi_check.lua:19 | PC đạt (3 bài); iPhone đạt | không | UNVERIFIED |  |
| `dispatch_get_work_queue` | có | có | có | Lua/compat/ffi_apple.c:304 | tests/ffi/dispatch.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_queue_attr_make_initially_inactive` | có | có | có | Lua/compat/ffi_apple.c:327 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `dispatch_queue_attr_make_with_autorelease_frequency` | có | có | có | Lua/compat/ffi_apple.c:328 | tests/ffi/dispatch.lua:61 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_queue_attr_make_with_qos_class` | có | có | có | Lua/compat/ffi_apple.c:333 | tests/ffi/dispatch.lua:60 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_queue_create` | có | có | có | Lua/compat/ffi_apple.c:313 | tests/ffi/dispatch.lua:55 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_queue_create_with_target` | có | có | có | Lua/compat/ffi_apple.c:318 | tests/ffi/dispatch.lua:59 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `dispatch_source_register_callback` | có | có | có | Lua/compat/ffi_apple.c:427 | tests/ffi/dispatch.lua:66; tests/device/sysmisc_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `dispatch_sync` | có | có | có | Lua/compat/ffi_apple.c:392 | tests/ffi/dispatch.lua:13; tests/device/ffi_check.lua:25 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `dmFindText` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118 | PC đạt (1 bài) | không | TEST-PASS |  |
| `dmOcrText` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `dofile` | có | có | có | Lua/lbaselib.c:428 | tests/compat/observed_cy.lua:42; tests/compat/lua53_chunks.lua:6; tests/handbook (C); tests/handbook/origpath.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `doublePressHomeKey` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:183; tests/compat/ts_actions.lua:85 | PC đạt (2 bài) | không | TEST-PASS |  |
| `error` | có | có | có | Lua/lbaselib.c:114 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ffi_check.lua:8 | PC: chỉ kiểm lỗi; iPhone đạt | không | TEST-PASS |  |
| `f___check_script_bundle` | — | có NEW | có | Lua/compat/std.lua:442 → Lua/compat/std.lua:441 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `f___get_script_bundle_info` | — | có NEW | có | Lua/compat/std.lua:446 → Lua/compat/std.lua:441 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `f___is_can_run` | — | có NEW | có | Lua/compat/std.lua:452 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `fakeGPS` | có | có | có | Lua/compat/system.lua:162 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `file_manager_copy` | có | có | có | Lua/compat/std.lua:234 → Lua/compat/std.c:104 | tests/compat/observed_files.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_deletable` | có | có | có | Lua/compat/std.c:104 → Lua/compat/std_proc.c:489 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_executable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:104 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_readable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:104 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_is_writable` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:104 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_mkdir_p` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:104 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_move` | có | có | có | Lua/compat/std.lua:234 → Lua/compat/std.c:104 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Target exists | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `file_manager_remove` | có | có | có | Lua/compat/std.lua:43 → Lua/compat/std.c:104 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_unzip` | có | có | có | Lua/compat/std.lua:235 → Lua/compat/std.c:104 | tests/compat/observed_files.lua:64 | PC đạt (1 bài) | không | TEST-PASS |  |
| `file_manager_zip` | có | có | có | Lua/compat/std.lua:230 → Lua/compat/std.lua:51 | tests/compat/observed_files.lua:64 | PC đạt (1 bài) | không | TEST-PASS |  |
| `findColor` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `findColorFuzzy` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `findColorInRegion` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `findColorInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:20 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:41 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `findImage` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageInRegion` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78 | PC đạt (2 bài) | không | TEST-PASS |  |
| `findImageInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:194; tests/compat/ts_actions.lua:78; tests/device/ts_check.lua:47 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `findMultiColorInRegionFuzzy` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:67; tests/compat/ts_screen.lua; tests/device/ts_check.lua:42 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `findMultiColorInRegionFuzzyByTable` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:63; tests/compat/ts_screen.lua | PC đạt (2 bài) | không | UNVERIFIED |  |
| `findMultiColorInRegionFuzzyExt` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:69; tests/compat/ts_screen.lua; tests/device/ts_check.lua:43 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `fix_xxt_dirs_permissions` | có | có | có | Lua/compat/std.lua:371 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:74 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `fork_dostring` | có | có | có | Lua/compat/std.lua:380 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:51; tests/device/rootsys_check.lua:39 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `frontAppBid` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ftpFileSize` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ftpGet` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ftp: tham số sai hoặc thiếu backend | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ftpPut` | có | có | có | Lua/compat/ts.lua:21 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ftp: URL không hợp lệ | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `getAppName` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ts_check.lua:19 | PC: từ chối: Failed to get App's localized name; iPhone đạt | không | UNVERIFIED |  |
| `getBacklightLevel` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:26 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getColor` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:133; tests/compat/ts_screen.lua; tests/device/ts_check.lua:37 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `getColorRGB` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:39 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `getDeviceID` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:14 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `getDeviceOrient` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua:19; tests/compat/matrix_global.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `getDeviceType` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:104; tests/device/ts_check.lua:13 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getInstalledApps` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:95; tests/device/ts_check.lua:19 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getMemoryInfo` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:16 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getNetIP` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/device/ts_check.lua:22 | iPhone đạt | không | UNVERIFIED |  |
| `getNetTime` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/device/ts_check.lua:21 | iPhone đạt | không | UNVERIFIED |  |
| `getOSType` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `getOSVer` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/device/ts_check.lua:13 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getProccess` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |
| `getProcess` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:96; tests/device/ts_check.lua:20 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getRndNum` | có | có | có | Lua/compat/ts.lua:22 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `getScreenColorBits` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106 | PC đạt (2 bài) | không | TEST-PASS |  |
| `getScreenResolution` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:106 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `getScreenSize` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:12 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getStrNum` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `getTSVer` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106; tests/device/ts_check.lua:13 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getUserApp` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:95; tests/device/ts_check.lua:19 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getVPNStatus` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:64; tests/device/ts_check.lua:17 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `getVersion` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:106 | PC đạt (2 bài) | không | TEST-PASS |  |
| `get_call_address` | có | có | có | Lua/compat/system.lua:414 → Lua/compat/system.lua:411 | tests/compat/system.lua:40; tests/handbook (C); tests/device/system_check.lua:52 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `get_elapsed_ms` | có | có | có | iOS/AutoBridge.c:7455 | tests/handbook (C); tests/handbook/thread.lua:18 | PC đạt (2 bài) | không | TEST-PASS |  |
| `get_environ` | có | có | có | Lua/compat/std_proc.c:463 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `get_exe_dir` | có | có | có | Lua/compat/std.lua:432 → Lua/compat/std_proc.c:545 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `get_exe_environ` = `get_environ` | có | có | có | Lua/compat/std_proc.c:463 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `get_exe_path` | có | có | có | Lua/compat/std_proc.c:545 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/device/root_check.lua:62 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `getmetatable` | có | có | có | Lua/lbaselib.c:126 | tests/compat/observed_backends.lua:17; tests/compat/observed_behav1225.lua:20; tests/compat/observed_behav2.lua; tests/compat/observed_behav3.lua | PC đạt (66 bài) | không | TEST-PASS |  |
| `hid_event_register_callback` | có | có | có | Lua/compat/ffi_system.c:442 | tests/ffi/hid.lua:41; tests/device/ffi_check.lua:54 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `hid_recording` | có | có | có | Lua/compat/input.lua:312 → Lua/compat/input.c:113 | tests/compat/input.lua:76 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `hid_start_record` | có | có | có | Lua/compat/input.lua:311 → Lua/compat/input.c:113 | tests/compat/observed_n4touch.lua:170; tests/compat/hb_input.lua:4; tests/compat/input.lua:5; tests/compat/matrix_act.lua:6; tests/device/input_check.lua:94 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `hid_stop_record` | có | có | có | Lua/compat/input.lua:313 → Lua/compat/input.c:114 | tests/compat/observed_n4touch.lua:170; tests/compat/hb_input.lua:4; tests/compat/input.lua:5; tests/compat/matrix_act.lua:6; tests/device/input_check.lua:94 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `httpGet` | có | có | có | Lua/compat/net.lua:72 → Lua/compat/net.lua:69 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/http.lua:23; tests/extlibs/samples.lua:123; tests/handbook (C); tests/device/net_check.lua:29 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `httpPost` | có | có | có | Lua/compat/net.lua:73 → Lua/compat/net.lua:69 | tests/compat_net/observed_n4net.lua:30; tests/compat_net/http.lua:23; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `imageOperMerge` | có | có | có | Lua/compat/system.lua:415 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `init` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:190; tests/compat/ts_actions.lua:57; tests/device/ts_check.lua:45 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `initLog` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `inputStr` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:84 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `inputText` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:84 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `intToRgb` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `int_to_pointer` | có | có | có | Lua/compat/ffi.c:32 | tests/compat/ffi.lua:4; tests/compat/matrix_ts.lua; tests/ffi/blocks.lua:13; tests/ffi/dispatch.lua:54; tests/device/ffi_check.lua:40 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ipaInstall` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:93 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `ipaUninstall` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ipairs` | có | có | có | Lua/lbaselib.c:322 | tests/compat/image_observed.lua:108; tests/compat/observed_1223.lua:15; tests/compat/observed_audit1225.lua:10; tests/compat/observed_behav1225.lua:12; tests/device/api_check.lua:11 | PC đạt (143 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `isColor` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:62; tests/compat/ts_screen.lua; tests/device/ts_check.lua:37 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `isDay` | có | có | có | Lua/compat/ts.lua:23 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `isFileExist` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:112; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `isFrontApp` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:92; tests/handbook (C); tests/device/ts_check.lua:65 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `jbroot` | có | có | có | Lua/handbook/handbook.lua:746 → Lua/handbook/handbook.lua:12 | tests/compat/std_new.lua:25; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `jsonDecode` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `jsonEncode` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:133; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `keepScreen` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:65; tests/compat/ts_screen.lua | PC đạt (2 bài) | không | UNVERIFIED |  |
| `kill_all_children` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `launch_list` | — | — | có | Lua/compat/std.lua:390 → Lua/compat/std.lua:355 | tests/compat/system_root.lua:21; tests/device/rootsys_check.lua:13 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `launch_remove` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/system_root.lua:21; tests/device/rootsys_check.lua:21 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `launch_start_lua_daemon` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/system_root.lua:25; tests/device/rootsys_check.lua:33 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `launch_stop_lua_daemon` | có | có | có | Lua/compat/std.lua:371 → Lua/compat/std.lua:377 | tests/compat/system_root.lua:26; tests/device/rootsys_check.lua:35 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `launch_submit` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/system_root.lua:10; tests/handbook (C); tests/device/rootsys_check.lua:23 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `load` | có | có | có | Lua/lbaselib.c:400 | tests/compat/observed_behav2.lua:12; tests/compat/observed_behav3.lua:12; tests/compat/observed_behav3_dict.lua:12; tests/compat/observed_cs.lua:824 | PC đạt (45 bài) | không | TEST-PASS |  |
| `loadfile` | có | có | có | Lua/lbaselib.c:353 | tests/compat/observed_cy.lua:42; tests/compat/lua53_chunks.lua:88; tests/handbook (C); tests/handbook/origpath.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `localOcrText` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `local_pose` | có | có | có | Lua/compat/input.lua:434 → Lua/compat/input.lua:22 | tests/compat/input.lua:141; tests/device/input_check.lua:89 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `local_toast` | có | có | có | Lua/compat/input.lua:428 → Lua/compat/input.lua:17 | tests/compat/input.lua:141 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `lockDevice` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `log` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:110; tests/device/ffi_check.lua:28 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `logDebug` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `luaExit` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `luaExitIfCall` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `lua_closure_dump` | có | có | có | Lua/compat/std.lua:337 → Lua/compat/std.lua:30 | tests/compat/std_new.lua:60; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `lua_exit` | có | có | có | Lua/compat/std.lua:298 → iOS/AutoBridge.c:1909 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `lua_restart` = `os.restart` | có | có | có | iOS/AutoBridge.c:1887 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | UNVERIFIED |  |
| `mSleep` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua; tests/device/ts_check.lua:26 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `mTime` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `mach_absolute_ms` | có | có | có | Lua/compat/std_proc.c:541 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/device/root_check.lua:75 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `mach_absolute_nano` | có | có | có | Lua/compat/std_proc.c:542 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/device/std_check.lua:32 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `mach_absolute_time` | có | có | có | Lua/compat/std_proc.c:540 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/handbook (C); tests/device/ffi_check.lua:51 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `make_ptr_callable` | có | có | có | Lua/compat/ffi_system.c:170 | tests/ffi/blocks.lua:19 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `make_ptr_readable` = `make_ptr_callable` | có | có | có | Lua/compat/ffi_system.c:170 | tests/ffi/blocks.lua:19 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `maxline_pcall` | có | có | có | Lua/compat/std.lua:381 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:58; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `md5File` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `md5String` | có | có | có | Lua/compat/std.lua:77 → iOS/AutoBridge.c:2658 | tests/compat/observed_cvn.lua:9; tests/compat/observed_spd.lua:29; tests/compat/ts_values.lua; tests/compat_net/lcurl.lua:6 | PC đạt (8 bài) | không | TEST-PASS |  |
| `memoryRead` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `memorySearch` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `memoryWrite` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `memory_read_str` | có | có | có | Lua/compat/ffi.c:35 | tests/ffi/blocks.lua:9 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `memory_write_str` | có | có | có | Lua/compat/ffi.c:43 | tests/ffi/blocks.lua:9 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `moveTo` | có | có | có | Lua/compat/ts.lua:24 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:31; tests/handbook (C); tests/device/ts_check.lua:53 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `moveTowards` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:167; tests/compat/ts_actions.lua:32; tests/device/ts_check.lua:54 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `moveZoomIn` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:33 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `moveZoomOut` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:37; tests/device/ts_check.lua:55 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `msgtest` | có | có | có |  |  |  | không | INCOMPLETE | lời gọi đúng trả nil và lý do; bản gốc trả true mà không có tài liệu nói nó làm gì (tests/compat/matrix_more.lua) |
| `multiColTap` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:186; tests/compat/ts_actions.lua:61 | PC đạt (2 bài) | không | TEST-PASS |  |
| `multiColor` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:62; tests/compat/ts_screen.lua; tests/device/ts_check.lua:40 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `nLog` | có | có | có | iOS/AutoBridge.c:5969 | tests/compat/observed_1223.lua:3; tests/handbook (C); tests/handbook/regress61.lua:35 | PC đạt (3 bài) | không | TEST-PASS |  |
| `new_block_to_wrap_funcptr` | có | có | có | Lua/compat/ffi_system.c:161 | tests/ffi/blocks.lua:18 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `new_fixed_block_8` | có | có | có | Lua/compat/ffi_system.c:144 | tests/ffi/blocks.lua:14; tests/device/ffi_check.lua:38 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `new_fixed_block_x` | có | có | có | Lua/compat/ffi_system.c:145 | tests/ffi/blocks.lua:16 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `new_fixed_block_x_stret` | có | có | có | Lua/compat/ffi_system.c:153 | tests/ffi/blocks.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `new_owned_block` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `next` | có | có | có | Lua/lbaselib.c:275 | tests/compat/image_observed.lua:13; tests/compat/observed_audit1225.lua:14; tests/compat/observed_backends.lua:14; tests/compat/observed_behav1225.lua:13 | PC đạt (109 bài) | không | TEST-PASS |  |
| `notification_center_post` | có | có | có |  | tests/device/ffi_check.lua:58 | iPhone đạt | không | UNVERIFIED |  |
| `notification_center_register_callback` | có | có | có |  | tests/device/ffi_check.lua:58 | iPhone đạt | không | UNVERIFIED |  |
| `notifyMessage` | có | có | có | Lua/compat/system.lua:426 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `notifyVibrate` | có | có | có | Lua/compat/system.lua:427 → Lua/compat/system.lua:17 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `notifyVoice` | có | có | có | Lua/compat/system.lua:428 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `notify_post` | có | có | có |  | tests/device/ffi_check.lua:59 | iPhone đạt | không | UNVERIFIED |  |
| `objc_autorelease` | có | có | có |  | tests/device/ffi_check.lua:47 | iPhone đạt | không | UNVERIFIED |  |
| `objc_autoreleasePoolPop` | có | có | có |  | tests/device/ffi_check.lua:47 | iPhone đạt | không | UNVERIFIED |  |
| `objc_autoreleasePoolPush` | có | có | có |  | tests/device/ffi_check.lua:47 | iPhone đạt | không | UNVERIFIED |  |
| `objc_choose` | có | có | có |  | tests/device/ax_check.lua:50 | iPhone đạt | không | UNVERIFIED |  |
| `objc_description` | có | có | có |  | tests/device/ffi_check.lua:40 | iPhone đạt | không | UNVERIFIED |  |
| `objc_getAssociatedObject` | có | có | có |  | tests/device/ffi_check.lua:46 | iPhone đạt | không | UNVERIFIED |  |
| `objc_release` | có | có | có |  | tests/device/ffi_check.lua:47 | iPhone đạt | không | UNVERIFIED |  |
| `objc_removeAssociatedObjects` | có | có | có |  | tests/device/ffi_check.lua:46 | iPhone đạt | không | UNVERIFIED |  |
| `objc_retain` | có | có | có |  | tests/device/ffi_check.lua:47 | iPhone đạt | không | UNVERIFIED |  |
| `objc_setAssociatedObject` | có | có | có |  | tests/device/ffi_check.lua:46 | iPhone đạt | không | UNVERIFIED |  |
| `objc_throw` | có | có | có |  | tests/device/ffi_check.lua:45 | iPhone đạt | không | UNVERIFIED |  |
| `objc_try_catch` | có | có | có |  | tests/device/ffi_check.lua:44 | iPhone đạt | không | UNVERIFIED |  |
| `objc_try_only` | có | có | có |  | tests/device/ffi_check.lua:45 | iPhone đạt | không | UNVERIFIED |  |
| `ocrText` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:123 | PC đạt (1 bài) | không | TEST-PASS |  |
| `openURL` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/system_cy.lua:4; tests/compat/ts_actions.lua:93 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pairs` | có | có | có | Lua/lbaselib.c:292 | tests/compat/image_observed.lua:141; tests/compat/observed_audit1225.lua:14; tests/compat/observed_backends.lua:14; tests/compat/observed_behav1225.lua:13; tests/device/api_check.lua:4 | PC đạt (102 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `path_add_extension` | có | có | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_by_appending_path_component` = `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `path_by_deleting_last_path_component` = `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_components` | có | có | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_extension` | có | có | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_last_component` | có | có | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `path_normalize` | có | có | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `path_remove_extension` | có | có | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `path_resolve_symlinks` | có | có | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1962 | tests/compat/observed_cbase.lua:84; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `pcall` | có | có | có | Lua/lbaselib.c:485 | tests/compat/image_observed.lua:16; tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua; tests/compat/observed_behav3_dict.lua:13; tests/device/api_check.lua:6 | PC đạt (96 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `playAudio` | có | có | có | Lua/compat/system.lua:429 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `plistRead` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `plistWrite` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `pointer_to_int` | có | có | có | Lua/compat/ffi.c:33 | tests/compat/ffi.lua:4; tests/compat/matrix_ts.lua; tests/ffi/blocks.lua:5; tests/ffi/runloop.lua:19 | PC đạt (5 bài) | không | TEST-PASS |  |
| `post_distributed_notification` | có | có | có |  | tests/device/ffi_check.lua:60 | iPhone đạt | không | UNVERIFIED |  |
| `pressHomeKey` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:183; tests/compat/ts_actions.lua:85; tests/device/ts_check.lua:65 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `print` | có | có | có |  | tests/compat/observed_behav2.lua:771; tests/compat/observed_cv_akaze.lua:98; tests/compat/observed_cv_brisk.lua:113; tests/compat/observed_cv_feat.lua:129; tests/device/api_check.lua:7 | PC đạt (29 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `proc_dict_run` | có | có | có | iOS/AutoBridge.c:5912 → iOS/AutoBridge.c:1725 | tests/handbook/thread.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proc_get` | có | có | có | iOS/AutoBridge.c:1490 | tests/compat/observed_cv_h264.lua:8; tests/compat/observed_dc.lua:12; tests/compat/observed_n6page.lua:7; tests/compat/observed_sysmods.lua:130; tests/device/net_check.lua:50 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `proc_put` | có | có | có | iOS/AutoBridge.c:1481 | tests/compat/observed_cv_h264.lua:57; tests/compat/observed_cv_video.lua:180; tests/compat/observed_dc.lua:12; tests/compat/observed_n6page.lua:7 | PC đạt (7 bài) | không | TEST-PASS |  |
| `proc_queue_clear` | có | có | có | iOS/AutoBridge.c:1677 | tests/compat/observed_dc.lua:12; tests/handbook/regress60.lua:23; tests/handbook/thread.lua:13; tests/device/net_check.lua:47 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `proc_queue_count_value` | có | có | có | iOS/AutoBridge.c:1700 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proc_queue_pop` | có | có | có | iOS/AutoBridge.c:1624 | tests/compat/observed_dc.lua:10; tests/handbook (C); tests/device/net_check.lua:48 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `proc_queue_pop_back` | có | có | có | iOS/AutoBridge.c:1625 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `proc_queue_pop_front` = `proc_queue_pop` | có | có | có | iOS/AutoBridge.c:1624 | tests/compat/observed_dc.lua:10; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `proc_queue_pop_value` | có | có | có | iOS/AutoBridge.c:1701 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proc_queue_push` | có | có | có | iOS/AutoBridge.c:1614 | tests/compat/observed_dc.lua:10; tests/handbook (C); tests/handbook/regress60.lua:23; tests/handbook/thread.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `proc_queue_push_back` = `proc_queue_push` | có | có | có | iOS/AutoBridge.c:1614 | tests/compat/observed_dc.lua:10; tests/handbook (C); tests/handbook/regress60.lua:23; tests/handbook/thread.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `proc_queue_push_front` | có | có | có | iOS/AutoBridge.c:1615 | tests/compat/observed_dc.lua:6 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proc_queue_read` | có | có | có | iOS/AutoBridge.c:1676 | tests/compat/observed_dc.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `proc_queue_size` | có | có | có | iOS/AutoBridge.c:1678 | tests/compat/observed_dc.lua:12; tests/handbook/regress60.lua:25; tests/handbook/thread.lua:11 | PC đạt (3 bài) | không | TEST-PASS |  |
| `proc_take` | có | có | có | iOS/AutoBridge.c:1704 | tests/compat/observed_dc.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `randomTap` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:29 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `rawequal` | có | có | có | Lua/lbaselib.c:149 | tests/compat/image_observed.lua:103; tests/compat/observed_audit1225.lua:14; tests/compat/observed_behav3.lua:10; tests/compat/observed_cvn.lua:1291 | PC đạt (21 bài) | không | TEST-PASS |  |
| `rawget` | có | có | có | Lua/lbaselib.c:166 | tests/compat/observed_dc.lua:22; tests/compat/observed_elert.lua:12; tests/compat/observed_names1226.lua:11; tests/compat/ffi.lua:8 | PC đạt (12 bài) | không | TEST-PASS |  |
| `rawlen` | có | có | có | Lua/lbaselib.c:157 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `rawset` | có | có | có | Lua/lbaselib.c:174 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `readFile` | có | có | có | Lua/compat/ts.lua:25 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:110; tests/compat/ts_values.lua; tests/handbook (C); tests/device/ts_check.lua:25 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `readFileString` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_actions.lua:110; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `readPasteboard` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88; tests/device/ts_check.lua:23 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `register_atexit` | có | có | có | Lua/handbook/handbook.lua:756 → Lua/handbook/handbook.lua:755 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `register_record_notification` | có | có | có | Lua/compat/input.lua:395 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | TEST-PASS |  |
| `reject_call` | có | có | có | Lua/compat/system.lua:413 → Lua/compat/system.lua:411 | tests/compat/system.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `release_fixed_block` = `Block_release` | có | có | có | Lua/compat/ffi_system.c:167 | tests/ffi/blocks.lua:15; tests/device/ffi_check.lua:38 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `release_owned_block` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `removeAllContactsFromAB` | có | có | có | Lua/compat/system.lua:424 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require` | có | có | có | iOS/AutoBridge.c:6274 → iOS/AutoBridge.c:6262 | tests/compat/observed_audit1225.lua:11; tests/compat/observed_backends.lua:12; tests/compat/observed_behav3.lua:2654; tests/compat/observed_cbase.lua:103; tests/device/api_check.lua:45 | PC đạt (146 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `resetIDLETimer` | có | có | có | Lua/compat/std.lua:436 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `rgbToInt` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `root_start` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: no program given | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `root_state` | — | — | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/device/root_check.lua:17 | iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `root_system` | — | — | có | Lua/compat/std.lua:390 → Lua/compat/std.lua:355 | tests/compat/system_root.lua:50; tests/device/rootsys_check.lua:15 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `rootfs` | có | có | có | Lua/handbook/handbook.lua:747 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `rotateScreen` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:191; tests/compat/ts_actions.lua:57 | PC đạt (2 bài) | không | TEST-PASS |  |
| `runApp` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:92; tests/device/ts_check.lua:65 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `run_with_mobile_sync` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:74; tests/handbook (C); tests/device/root_check.lua:33 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `saveImageToAlbum` | có | có | có | Lua/compat/system.lua:417 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `saveVideoToAlbum` | có | có | có | Lua/compat/system.lua:421 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sb_ping` | có | có | có |  | tests/device/ffi_check.lua:63 | iPhone đạt | không | UNVERIFIED |  |
| `sb_ping_json` | — | có NEW | có | Lua/compat/std.lua:454 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `select` | có | có | có | Lua/lbaselib.c:451 | tests/compat/observed_1223.lua:2; tests/compat/observed_behav2.lua; tests/compat/observed_cbase.lua:101; tests/compat/observed_cs.lua:1045; tests/device/ffi_check.lua:44 | PC đạt (116 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `setAirplaneMode` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:101 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setAutoLockTime` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setBTEnable` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setBacklightLevel` | có | có | có | Lua/compat/ts.lua:26 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:105; tests/device/ts_check.lua:26 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `setCellularDataEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setDeviceOrient` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `setRotationLockEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:101 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setScreenResolution` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.change_resolution: không có tiến trình root: posix_spawn as root: Operation not permitted | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `setScreenScale` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:60; tests/device/ts_check.lua:46 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `setVPNEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setVolumeLevel` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setWifiEnable` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:100 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `setmetatable` | có | có | có | Lua/lbaselib.c:137 | tests/compat/observed_behav2.lua; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cv_akaze.lua:97 | PC đạt (32 bài) | không | TEST-PASS |  |
| `sha1File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sha256File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sha512File` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `shakeDevice` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `showFloatButton` | có | có | có | Lua/compat/ts.lua:27 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `sign_block_copy_helper` = `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:169 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `sign_block_dispose_helper` = `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:169 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `sign_block_invoke` | có | có | có | Lua/compat/ffi_system.c:169 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `snapAndSave` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `snapshot` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74; tests/device/ts_check.lua:47 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `snapshotRegion` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `snapshotScreen` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:74 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `spin_lock` | có | có | có | Lua/compat/std_proc.c:562 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `spin_trylock` | có | có | có | Lua/compat/std_proc.c:563 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `spin_unlock` | có | có | có | Lua/compat/std_proc.c:564 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `start_cmd_daemon` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: no program given | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `start_daemon` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:20; tests/device/root_check.lua:62 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `start_daemon_write` | có | có | có | Lua/compat/std.lua:370 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:21; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `strSplit` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `sysLog` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/compat/hb_input.lua:12; tests/compat/input.lua:45; tests/device/ts_check.lua:50 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `toast` | có | có | có | Lua/compat/input.lua:427 | tests/compat/input.lua:141; tests/device/ts_check.lua:27 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `toast_service_start` | có | có | có | Lua/compat/input.lua:429 → Lua/compat/input.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `tonumber` | có | có | có | Lua/lbaselib.c:81 | tests/compat/observed_behav3.lua; tests/compat/observed_cs.lua:401; tests/compat/observed_cv_h264.lua:8; tests/compat/observed_cy.lua:13; tests/device/input_check.lua:54 | PC đạt (32 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `tostring` | có | có | có | Lua/lbaselib.c:512 | tests/compat/image_observed.lua:120; tests/compat/observed_1223.lua:14; tests/compat/observed_backends.lua:25; tests/compat/observed_behav1225.lua:21; tests/device/api_check.lua:4 | PC đạt (145 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `touchDown` | có | có | có | Lua/compat/input.lua:166 → Lua/compat/input.lua:57 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touchMove` | có | có | có | Lua/compat/input.lua:166 → iOS/AutoBridge.c:575 | tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (2 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touchUp` | có | có | có | Lua/compat/input.lua:173 → iOS/AutoBridge.c:576 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31; tests/device/ts_check.lua:52 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `tsFindText` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118; tests/device/ts_check.lua:48 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `tsOcrText` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:118; tests/device/ts_check.lua:48 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ts_refresh_if_needed` | — | có NEW | — |  |  |  | không | MISSING | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |
| `type` | có | có | có | Lua/lbaselib.c:267 | tests/compat/image_observed.lua:10; tests/compat/observed_1223.lua:8; tests/compat/observed_audit1225.lua:10; tests/compat/observed_backends.lua:14; tests/device/api_check.lua:4 | PC đạt (137 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `unlockDevice` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua:18 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `unpack` | — | — | có | Lua/ltablib.c:194 | tests/compat/image_observed.lua:90; tests/compat/observed_cs.lua:254; tests/compat/observed_cvn.lua:1197; tests/compat/observed_cy.lua:33 | PC đạt (27 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `unregister_record_notification` | có | có | có | Lua/compat/input.lua:396 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | TEST-PASS |  |
| `userPath` | có | có | có | Lua/compat/std.lua:456 | tests/compat/matrix_ts.lua; tests/compat/std_new.lua:74; tests/compat/system.lua:39; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `vibrator` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `wLog` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:111 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `warn` | — | — | có | Lua/lbaselib.c:45 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `whoAmI` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/ts_values.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `writeFile` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `writeFileString` | có | có | có | Lua/compat/ts.lua:28 → Lua/compat/ts.lua:10 | tests/compat/matrix_ts.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:25 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `writePasteboard` | có | có | có | Lua/compat/ts.lua:29 → Lua/compat/ts.lua:10 | tests/compat/ts_actions.lua:88 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `x509_verify` | có | có | có | Lua/compat/net.lua:44 | tests/compat_net/libs.lua:9; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `xpcall` | có | có | có | iOS/AutoBridge.c:1847 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `xui_dialog_dismiss` | có | có | có | Lua/compat/input.lua:400 → Lua/compat/input.lua:27 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xui_dialog_show` | có | có | có | Lua/compat/input.lua:399 → Lua/compat/input.lua:17 | tests/compat/input.lua:123 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xxt_encript4` | — | có NEW | — |  |  |  | không | MISSING | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `xxt_inspect4` | — | có NEW | — |  |  |  | không | MISSING | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |
| `xxtouch_ping` | có | có | có | Lua/compat/std.lua:371 → Lua/compat/std.lua:377 | tests/compat/std_new.lua:74; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `xxtouch_restart` | có | có | có | Lua/compat/std.lua:371 → Lua/compat/std.lua:377 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: XtouchPR has no separate service to restart | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `xxtouch_start_watcher` | có | có | có | Lua/compat/std.lua:371 → Lua/compat/std.lua:377 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |

## accelerometer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `accelerometer.rotate_home_on_bottom` | có | có | có | Lua/compat/system.lua:405 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_left` | có | có | có | Lua/compat/system.lua:405 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_right` | có | có | có | Lua/compat/system.lua:405 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.rotate_home_on_top` | có | có | có | Lua/compat/system.lua:405 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.shake` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/system.lua:405 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc (docs/ORIGINAL-20261225.md dòng 398) |
| `accelerometer.simulate` | có | có | có | Lua/compat/system.lua:404 → Lua/compat/system.lua:21 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## app

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `app.all_procs` | có | có | có | Lua/handbook/handbook.lua:1705 → Lua/handbook/handbook.lua:1675 | tests/handbook/system.lua:8; tests/device/api_check.lua:12 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.bid` | — | — | có | iOS/AutoBridge.c:3798 | tests/compat/system.lua:34; tests/compat/system_root.lua:31; tests/handbook (C); tests/handbook/system.lua:11; tests/device/api_check.lua:15 | PC đạt (4 bài); iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `app.bid_for_pid` | có | có | có | Lua/compat/net_appobj.lua:21 → Lua/compat/net_appobj.lua:7 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/compat/system_appobj.lua:17; tests/device/system_check.lua:18 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.bids_for_pid` | có | có | có | Lua/compat/system.lua:131 → Lua/compat/system.lua:25 | tests/compat/system.lua:28; tests/handbook (C); tests/device/system_check.lua:19 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.build` | — | — | có | iOS/AutoBridge.c:3794 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.bundle_id` | — | — | có | iOS/AutoBridge.c:3792 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.bundle_path` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system_appobj.lua:17; tests/compat/system_cy.lua:3; tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.bundles` | có | có | có | Lua/compat/system.lua:69 → Lua/compat/system.lua:9 | tests/compat/system_cy.lua:3; tests/handbook/system.lua:5; tests/device/api_check.lua:10 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.can_open` | — | — | có | iOS/AutoBridge.c:3826 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.close` = `app.kill` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/compat_net/observed_asyncreq.lua:17; tests/compat_net/observed_n4net.lua:10; tests/compat_net/observed_wsgcd.lua:23; tests/compat_net/many.lua:9; tests/device/api_check.lua:37 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.data_path` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system_appobj.lua:17; tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.entitlements` | có | có | có | Lua/compat/system.lua:134 → Lua/compat/system.lua:136 | tests/compat/system.lua:29; tests/device/system_check.lua:20 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.eval` | có | có | có | Lua/compat/system.lua:159 → Lua/compat/system.lua:13 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.front_bid` | có | có | có | Lua/handbook/handbook.lua:1680 → Lua/handbook/handbook.lua:1675 | tests/handbook/system.lua:4; tests/device/api_check.lua:15 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.front_pid` | có | có | có | Lua/handbook/handbook.lua:1686 | tests/handbook/system.lua:4; tests/device/ax_check.lua:20 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.group_info` | có | có | có | Lua/compat/system.lua:79 → Lua/compat/system.lua:17 | tests/compat/system_cy.lua:4; tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.idfv` | có | có | có | Lua/compat/system.lua:134 → Lua/compat/system.lua:136 | tests/compat/system.lua:29; tests/device/ax_check.lua:47 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.info_for_pid` | có | có | có | Lua/compat/system.lua:132 → Lua/compat/system.lua:25 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/handbook (C); tests/device/system_check.lua:18 | PC đạt (3 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.inject` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.input_text` = `key.send_text` | có | có | có | Lua/compat/input.lua:273 → iOS/AutoBridge.c:762 | tests/compat/observed_n6page.lua:5; tests/compat/hb_input.lua:32; tests/compat/input.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `app.install` | có | có | có | Lua/compat/system.lua:119 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: //none.ipa: No such file or directory | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `app.is_front` | — | — | có | iOS/AutoBridge.c:3810 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.is_running` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system.lua:34; tests/compat/system_appobj.lua:17; tests/handbook (C); tests/handbook/system.lua:4; tests/device/api_check.lua:21 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.kill` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `app.launch` | có | có | có | Lua/compat/system.lua:97 → Lua/compat/system.lua:92 | tests/compat/system.lua:31 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `app.local_network_permissions` | — | có NEW | có | Lua/compat/system_net.lua:197 → Lua/compat/system.lua:17 | tests/compat/observed_sysmods.lua:52 | PC đạt (1 bài) | không | TEST-PASS |  |
| `app.localized_name` | có | có | có | Lua/compat/system.lua:75 → Lua/compat/system.lua:17 | tests/compat/system_cy.lua:3; tests/handbook/system.lua:6; tests/device/api_check.lua:13 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.lsof` | có | có | có | Lua/compat/system.lua:145 → Lua/compat/system.lua:25 | tests/compat/system.lua:33; tests/device/system_check.lua:26 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.mem_base_address` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.mem_find` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.mem_read` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.mem_write` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.name` | — | — | có | iOS/AutoBridge.c:3795 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.notification_permissions` | có | có | có | Lua/compat/system.lua:139 → Lua/compat/system.lua:17 | tests/compat/system.lua:30; tests/device/system_check.lua:23 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.now_playing_bid` | có | có | có | Lua/compat/system.lua:140 | tests/compat/plain_system.lua:4; tests/compat/system.lua:30; tests/device/system_check.lua:23 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.open_url` | có | có | có | Lua/compat/system.lua:91 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:40 | PC: chỉ kiểm lỗi; iPhone đạt | không | TEST-PASS |  |
| `app.pid_for_bid` | có | có | có | Lua/compat/net_appobj.lua:20 → Lua/compat/net_appobj.lua:7 | tests/compat/system.lua:34; tests/compat/system_appobj.lua:11; tests/handbook (C); tests/handbook/system.lua:4; tests/device/api_check.lua:21 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.plugin_info` | có | có | có | Lua/compat/system.lua:138 → Lua/compat/system.lua:9 | tests/compat/plain_system.lua:4; tests/compat/system.lua:30; tests/device/system_check.lua:22 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.png_data_for_bid` | có | có | có | Lua/compat/system.lua:83 → Lua/compat/system.lua:17 | tests/compat/system_cy.lua:4; tests/device/api_check.lua:14 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.pop_banner` | có | có | có | Lua/compat/system.lua:152 → Lua/compat/system.lua:17 | tests/compat/system.lua:50; tests/device/system_check.lua:55 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.quit` | có | có | có | Lua/compat/system.lua:89 → Lua/compat/system.lua:17 | tests/handbook/system.lua:9; tests/device/api_check.lua:39 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.reinstall` | có | có | có | Lua/compat/system.lua:104 → Lua/compat/system.lua:98 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Invalid bundle identifier | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `app.run` | có | có | có | Lua/compat/net_appobj.lua:16 → Lua/compat/net_appobj.lua:14 | tests/compat/system.lua:31; tests/compat/system_appobj.lua:51; tests/handbook (C); tests/handbook/system.lua:5; tests/device/api_check.lua:20 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.set_badge` | có | có | có | Lua/compat/system.lua:141 → Lua/compat/system.lua:17 | tests/compat/system.lua:42 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `app.set_orien` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.set_speed_add` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.set_tcc` | có | có | có | Lua/compat/system.lua:160 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: app.set_tcc: XtouchPR không đổi quyền riêng tư của ứng dụng; hãy đổi trong Cài đặt | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `app.shake` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |
| `app.state_for_pid` | có | có | có | Lua/compat/system.lua:133 → Lua/compat/system.lua:25 | tests/compat/plain_system.lua:4; tests/compat/system.lua:28; tests/handbook (C); tests/device/system_check.lua:18 | PC đạt (3 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.team_id` | có | có | có | Lua/compat/system.lua:134 → Lua/compat/system.lua:136 | tests/compat/system.lua:29; tests/device/system_check.lua:21 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.type` | có | có | có | Lua/compat/system.lua:134 → Lua/compat/system.lua:136 | tests/compat/system.lua:29; tests/device/system_check.lua:21 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `app.uninstall` | có | có | có | Lua/compat/net_appobj.lua:27 → Lua/compat/net_appobj.lua:14 | tests/compat/system_root.lua:30; tests/handbook/system.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `app.used_memory` | có | có | có | Lua/compat/net_appobj.lua:23 → Lua/compat/net_appobj.lua:7 | tests/compat/system_appobj.lua:18; tests/compat/system_cy.lua:4; tests/handbook/device.lua:28; tests/handbook/system.lua:6; tests/device/api_check.lua:22 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `app.version` | — | — | có | iOS/AutoBridge.c:3793 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `app.views_info` | có | có | có | Lua/compat/system.lua:158 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | không | UNVERIFIED |  |

## async_alert

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `async_alert.new` | có | có | có | Lua/compat/input.lua:401 → Lua/compat/input.lua:39 | tests/compat/input.lua:127; tests/device/input_check.lua:96 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |

## base64

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `base64.decode` | — | — | có | iOS/AutoBridge.c:2142 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `base64.encode` | — | — | có | iOS/AutoBridge.c:2134 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## bit32

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `bit32.arshift` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.band` | có | có | có | Lua/compat/std_libs.c:2 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `bit32.bnot` | có | có | có | Lua/compat/std_libs.c:35 | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.bor` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.btest` | có | có | có | Lua/compat/std_libs.c:35 | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.bxor` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.extract` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.lrotate` = `bit32.rol` | có | có | có | Lua/compat/std.lua:240 → Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.lshift` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.replace` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.rol` | có | — REMOVED | có | Lua/compat/std.lua:240 → Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `bit32.ror` | có | — REMOVED | có | Lua/compat/std.lua:240 → Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `bit32.rrotate` = `bit32.ror` | có | có | có | Lua/compat/std.lua:240 → Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `bit32.rshift` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## clear

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `clear.all_keychain` | có | có | có | Lua/compat/system.lua:325 → Lua/compat/system.lua:324 | tests/compat/system_root.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `clear.all_photos` | có | có | có | iOS/AutoBridge.c:3231 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: clear.all_photos: quyền 'photos' denied — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `clear.app_data` | có | có | có | Lua/compat/system.lua:334 → Lua/compat/system.lua:17 | tests/compat/system_root.lua:33; tests/handbook/system.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `clear.caches` | có | có | có | Lua/compat/system.lua:330 → iOS/AutoBridge.c:3225 | tests/compat/system_root.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `clear.cookies` | có | có | có | Lua/compat/system.lua:331 → iOS/AutoBridge.c:3224 | tests/compat/system_root.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `clear.idfav` | có | có | có | Lua/compat/system.lua:340 → Lua/compat/system.lua:13 | tests/compat/system_root.lua:48; tests/device/rootsys_check.lua:44 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `clear.keychain` | có | có | có | Lua/compat/system.lua:326 → iOS/AutoBridge.c:3226 | tests/compat/system_root.lua:47; tests/device/rootsys_check.lua:48 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `clear.memory` | có | có | có | Lua/compat/system.lua:321 → iOS/AutoBridge.c:1418 | tests/compat/plain_system.lua:7 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `clear.pasteboard` | có | có | có | Lua/compat/system.lua:464 → iOS/AutoBridge.c:3108 | tests/compat/matrix_act.lua:18 | PC đạt (1 bài) | không | UNVERIFIED |  |

## clipboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `clipboard.clear` | — | — | có | iOS/AutoBridge.c:3108 | tests/device/ax_check.lua:40 | iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `clipboard.get` | — | — | có | iOS/AutoBridge.c:3094 | tests/device/ax_check.lua:38 | iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `clipboard.get_image` | — | — | có | iOS/AutoBridge.c:4044 | tests/handbook/regress59.lua:26; tests/handbook/regress60.lua:12 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `clipboard.get_url` | — | — | có | iOS/AutoBridge.c:3109 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `clipboard.has_image` | — | — | có | iOS/AutoBridge.c:3120 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `clipboard.has_text` | — | — | có | iOS/AutoBridge.c:3107 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `clipboard.has_url` | — | — | có | iOS/AutoBridge.c:3119 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `clipboard.set` | — | — | có | iOS/AutoBridge.c:3103 | tests/device/ax_check.lua:40 | iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `clipboard.set_image` | — | — | có | iOS/AutoBridge.c:4057 | tests/handbook (C); tests/handbook/regress59.lua:26; tests/handbook/regress60.lua:12 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `clipboard.set_url` | — | — | có | iOS/AutoBridge.c:3115 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## cloud_ocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cloud_ocr.configure` | — | — | có | iOS/AutoBridge.c:6187 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cloud_ocr.ocr` | — | — | có | iOS/AutoBridge.c:6188 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## color

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `color.blue` | — | — | có | iOS/AutoBridge.c:5220 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.distance` | — | — | có | iOS/AutoBridge.c:5200 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.explode` | — | — | có | iOS/AutoBridge.c:5193 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.from_hex` | — | — | có | iOS/AutoBridge.c:5232 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.gray` | — | — | có | iOS/AutoBridge.c:5221 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.green` | — | — | có | iOS/AutoBridge.c:5219 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.hex` | — | — | có | iOS/AutoBridge.c:5227 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.is` | có | có | có | Lua/compat/ts.c:142 | tests/compat/observed_cvn.lua:1062; tests/compat/ts_values.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `color.new` | có | có | có | Lua/compat/ts.c:129 | tests/compat/observed_cvn.lua:10; tests/compat/matrix_global.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `color.red` | — | — | có | iOS/AutoBridge.c:5218 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.rgb` | — | — | có | iOS/AutoBridge.c:5186 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `color.similar` | — | — | có | iOS/AutoBridge.c:5209 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## coreml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coreml.box_points` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:63 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.clamp` | có | có | có | Lua/handbook/coreml.lua:463 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39; tests/handbook/regress56.lua:23; tests/handbook/regress57.lua:16; tests/handbook/regress58.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `coreml.clip_boxes` | có | có | có | Lua/handbook/coreml.lua:196 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.clip_keypoints` | có | có | có | Lua/handbook/coreml.lua:214 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.compile_model` | có | có | có | Lua/handbook/coreml.lua:762 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:6 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.concat` | có | có | có | Lua/handbook/coreml.lua:491 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.create_decoder` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:179; tests/compat/observed_ort.lua:11; tests/handbook/coreml.lua:78 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.crop_masks_by_boxes` | có | có | có | Lua/handbook/coreml.lua:332 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.ctc_greedy_decode` | có | có | có | Lua/handbook/coreml.lua:502 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:100 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.db_postprocess` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:90 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.decode_dense_detection` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.decode_matrix_candidates` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:77 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decode_yolo` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/handbook/coreml.lua:74 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.decode_yolo_obb` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:76 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.exp` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.gather` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:303 | tests/handbook/coreml.lua:36; tests/handbook/regress56.lua:29 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.gather_rows` | có | có | có | Lua/handbook/coreml.lua:516 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.image_from_tensor` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:114 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.image_to_multi_array` = `coreml.tensor_from_image` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/handbook/coreml.lua:106; tests/handbook/tokenizer.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_model_request` = `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:850 → Lua/handbook/coreml.lua:847 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.is_multi_array` = `coreml.is_tensor` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:222 | tests/handbook/coreml.lua:17; tests/handbook/coremlmodel.lua:12; tests/handbook/tokenizer.lua:53 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_session` | có | có | có | Lua/handbook/coreml.lua:849 → Lua/handbook/coreml.lua:847 | tests/compat/observed_names1226.lua:22; tests/handbook/coremlmodel.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.is_tensor` | có | có | có | Lua/handbook/coreml.lua:515 → iOS/TensorCore.h:222 | tests/handbook/coreml.lua:17; tests/handbook/coremlmodel.lua:12; tests/handbook/tokenizer.lua:53 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.is_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:756 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.is_vision_request` | có | có | có | Lua/handbook/coreml.lua:848 | tests/handbook/coremlmodel.lua:28 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `coreml.mask_iou` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:84 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.mask_to_polygon` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:85 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.matmul` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/handbook/coreml.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_cv_mat` = `coreml.tensor_from_cv_mat` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:614; tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:116 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_quad` = `coreml.tensor_from_quad` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_quads` = `coreml.tensor_from_quads` | có | có | có | Lua/handbook/coreml.lua:514 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:116 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.multi_array_from_table` = `coreml.tensor_from_table` | có | có | có | Lua/handbook/coreml.lua:513 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/observed_n4ml_options.lua:124; tests/compat/observed_n4ml_sample.lua:46; tests/compat/observed_names1226.lua:18 | PC đạt (10 bài) | không | TEST-PASS |  |
| `coreml.new_bpe_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:43; tests/handbook/tokenizer.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_byte_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:34; tests/handbook/tokenizer.lua:45 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_character_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_model_request` = `coreml.session` | có | có | có | Lua/handbook/coreml.lua:852 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_multi_array` = `coreml.tensor` | có | có | có | Lua/handbook/coreml.lua:512 → iOS/TensorCore.h:781 | tests/compat/image.lua:3; tests/handbook/coreml.lua:10; tests/handbook/tokenizer.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.new_regex_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_sentencepiece_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/regress56.lua:48; tests/handbook/tokenizer.lua:39 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_text_tokenizer` | có | có | có | Lua/handbook/coreml.lua:752 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_vision_request` | có | có | có | Lua/handbook/coreml.lua:853 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:28; tests/handbook/regress58.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.new_whitespace_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.new_wordpiece_tokenizer` | có | có | có | Lua/handbook/coreml.lua:754 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.nms` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.obb_records_from_rows` | có | có | có | Lua/handbook/coreml.lua:496 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:69 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.points_to_records` | có | có | có | Lua/handbook/coreml.lua:496 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:67 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.project_masks` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.proto_masks` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.records_from_boxes` | có | có | có | Lua/handbook/coreml.lua:221 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:68 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.reshape_keypoints` | có | có | có | Lua/handbook/coreml.lua:500 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.resize_masks` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.rotated_iou` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:63 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.rotated_nms` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.sample_logits` | có | có | có | Lua/handbook/coreml.lua:502 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:182; tests/compat/observed_n4ml_sample.lua:46; tests/handbook/coreml.lua:101 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_boxes` | có | có | có | Lua/handbook/coreml.lua:194 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:111 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_keypoints` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.scale_points` | có | có | có | Lua/handbook/coreml.lua:476 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.session` | có | có | có | Lua/handbook/coreml.lua:995 → iOS/TensorCore.h:781 | tests/handbook/coremlmodel.lua:22; tests/handbook/regress58.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.sigmoid` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.stack` | có | có | có | Lua/handbook/coreml.lua:491 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.take` | có | có | có | Lua/handbook/coreml.lua:479 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor` | có | có | có | Lua/handbook/coreml.lua:10 → iOS/TensorCore.h:781 | tests/compat/image.lua:3; tests/handbook/coreml.lua:10; tests/handbook/tokenizer.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_cv_mat` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:614; tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:116 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_image` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/handbook/coreml.lua:106; tests/handbook/tokenizer.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_images` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:113 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_quad` | có | có | có | Lua/handbook/coreml.lua:505 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_quads` | có | có | có | Lua/handbook/coreml.lua:505 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:116 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.tensor_from_table` | có | có | có | Lua/handbook/coreml.lua:513 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/observed_n4ml_options.lua:124; tests/compat/observed_n4ml_sample.lua:46; tests/compat/observed_names1226.lua:18 | PC đạt (10 bài) | không | TEST-PASS |  |
| `coreml.threshold_masks` | có | có | có | Lua/handbook/coreml.lua:497 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:83 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.tracker` | có | có | có | Lua/handbook/coreml.lua:500 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:11; tests/compat/observed_yolo.lua:10; tests/handbook/coreml.lua:96 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coreml.where` | có | có | có | Lua/handbook/coreml.lua:490 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:44; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coreml.xywh_to_xyxy` | có | có | có | Lua/handbook/coreml.lua:163 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `coreml.xyxy_to_xywh` | có | có | có | Lua/handbook/coreml.lua:164 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |

## coroutine

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `coroutine.close` | — | — | có | Lua/lcorolib.c:200 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `coroutine.create` | có | có | có | Lua/lcorolib.c:120 | tests/compat/observed_jscore.lua:114; tests/handbook (C); tests/handbook/regress59.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |
| `coroutine.isyieldable` | có | có | có | Lua/lcorolib.c:183 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `coroutine.resume` | có | có | có | Lua/lcorolib.c:78 | tests/handbook (C); tests/handbook/regress59.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `coroutine.running` | có | có | có | Lua/lcorolib.c:190 | tests/compat/observed_sysmods.lua:117; tests/compat_net/oss.lua:41; tests/ffi/dispatch.lua:11; tests/ffi/jscore.lua:13 | PC đạt (7 bài) | không | TEST-PASS |  |
| `coroutine.status` | có | có | có | Lua/lcorolib.c:176 | tests/ffi/dispatch.lua:22; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `coroutine.wrap` | có | có | có | Lua/lcorolib.c:131 | tests/compat/observed_pix2.lua:23; tests/compat_net/lcurl.lua:55; tests/extlibs/lcurl.lua:25; tests/extlibs/sqlite.lua:34 | PC đạt (7 bài) | không | TEST-PASS |  |
| `coroutine.yield` | có | có | có | Lua/lcorolib.c:138 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |

## crypto

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `crypto.aes_cbc_decrypt` | — | — | có | iOS/HostExtras.h:75 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.aes_cbc_encrypt` | — | — | có | iOS/HostExtras.h:74 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.decrypt` | — | — | có | iOS/HostExtras.h:49 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.digest` | — | — | có | iOS/AutoBridge.c:6118 → iOS/AutoBridge.c:2115 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `crypto.ecc_sign` | — | — | có | iOS/HostExtras.h:102 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.ecc_verify` | — | — | có | iOS/HostExtras.h:103 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.encrypt` | — | — | có | iOS/HostExtras.h:48 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.hmac` | — | — | có | iOS/AutoBridge.c:6125 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.keygen` | — | — | có | iOS/HostExtras.h:47 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.pbkdf2` | — | — | có | iOS/AutoBridge.c:6138 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `crypto.random` | — | — | có | iOS/AutoBridge.c:6136 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## cv

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `cv.absdiff` | — | — | có | iOS/AutoBridge.c:4813 | tests/handbook/regress61.lua:40 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.bitwise_and` | — | — | có | iOS/AutoBridge.c:4686 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.bitwise_not` | — | — | có | iOS/AutoBridge.c:4689 | tests/handbook/regress61.lua:40 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.bitwise_or` | — | — | có | iOS/AutoBridge.c:4687 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.bitwise_xor` | — | — | có | iOS/AutoBridge.c:4688 | tests/handbook/regress61.lua:40 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.blur` | — | — | có | iOS/AutoBridge.c:4969 | tests/handbook/regress58.lua:36; tests/handbook/shapes.lua:16 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.bounding_rect` | — | — | có | iOS/AutoBridge.c:4875 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.canny` | — | — | có | iOS/AutoBridge.c:4719 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.contour_area` | — | — | có | iOS/AutoBridge.c:4872 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.crop` | — | — | có | iOS/AutoBridge.c:4926 | tests/handbook/regress60.lua:13; tests/handbook/shapes.lua:17 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.cvt_color` | — | — | có | iOS/AutoBridge.c:4645 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cv: ảnh đã giải phóng | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.dilate` | — | — | có | iOS/AutoBridge.c:5154 | tests/handbook/shapes.lua:16 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.erode` | — | — | có | iOS/AutoBridge.c:5153 | tests/handbook/shapes.lua:16 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.find_contours` | — | — | có | iOS/AutoBridge.c:4822 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.flip` | — | — | có | iOS/AutoBridge.c:4936 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cv: ảnh đã giải phóng | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.from_image` | — | — | có | iOS/AutoBridge.c:4801 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.gaussian_blur` | — | — | có | iOS/AutoBridge.c:4993 | tests/handbook/regress60.lua:13; tests/handbook/regress61.lua:45 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.get_structuring_element` | — | — | có | iOS/AutoBridge.c:4787 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.histogram` | — | — | có | iOS/AutoBridge.c:5029 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cv: ảnh đã giải phóng | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.hough_circles` | — | — | có | iOS/AutoBridge.c:5155 | tests/handbook/shapes.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.hough_lines` | — | — | có | iOS/AutoBridge.c:5054 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cv.hough_lines: bước rho/theta quá nhỏ | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.in_range` | — | — | có | iOS/AutoBridge.c:4664 | tests/handbook/regress61.lua:41 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.match_template` | — | — | có | iOS/AutoBridge.c:4729 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cv: ảnh đã giải phóng | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `cv.match_template_map` | — | — | có | iOS/AutoBridge.c:5074 | tests/handbook/shapes.lua:17 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.median_blur` | — | — | có | iOS/AutoBridge.c:5007 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.min_max_loc` | — | — | có | iOS/AutoBridge.c:4737 | tests/compat/observed_pix2.lua:40 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.morphology_ex` | — | — | có | iOS/AutoBridge.c:4692 | tests/handbook/regress61.lua:40 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.normalize` | — | — | có | iOS/AutoBridge.c:5019 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.put_text` | — | — | có | iOS/AutoBridge.c:6110 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.rectangle` | — | — | có | iOS/AutoBridge.c:4748 | tests/handbook/regress61.lua:50 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.resize` | — | — | có | iOS/AutoBridge.c:4913 | tests/handbook/regress58.lua:36; tests/handbook/regress59.lua:9; tests/handbook/regress60.lua:13; tests/handbook/regress61.lua:45 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.rotate` | — | — | có | iOS/AutoBridge.c:4946 | tests/handbook/regress61.lua:45 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `cv.set_to` | — | — | có | iOS/AutoBridge.c:4770 | tests/handbook/regress61.lua:39 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.threshold` | — | — | có | iOS/AutoBridge.c:4653 | tests/handbook/regress61.lua:39 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.to_image` | — | — | có | iOS/AutoBridge.c:4810 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.version` | — | — | có | iOS/AutoBridge.c:4796 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `cv.warp_affine` | — | — | có | iOS/AutoBridge.c:5038 | tests/handbook/regress61.lua:45 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `cv.warp_perspective` | — | — | có | iOS/AutoBridge.c:5105 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## debug

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `debug.debug` | có | có | có | Lua/compat/std.lua:333 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `debug.gethook` | có | có | có | iOS/AutoBridge.c:7109 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `debug.getinfo` | có | có | có | Lua/ldblib.c:149 | tests/compat/lua53_chunks.lua:38; tests/compat/matrix_yolocommon.lua; tests/compat/system_sysmisc.lua:61; tests/compat/ts_values.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `debug.getlocal` | có | có | có | iOS/AutoBridge.c:6910 | tests/compat/std_new.lua:56; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `debug.getmetatable` | có | có | có | Lua/compat/std.lua:327 | tests/compat/observed_jscore.lua:12; tests/compat_net/observed_asyncreq.lua:7; tests/compat/image.lua:41; tests/compat/matrix_rest.lua:87 | PC đạt (7 bài) | không | TEST-PASS |  |
| `debug.getregistry` | có | có | có | Lua/compat/std.lua:332 | tests/compat/observed_names1226.lua:19; tests/compat/std_new.lua:57; tests/ffi/dispatch.lua:70 | PC đạt (3 bài) | không | TEST-PASS |  |
| `debug.getupvalue` | có | có | có | iOS/AutoBridge.c:6948 | tests/compat/std_new.lua:56; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `debug.getuservalue` | có | có | có | Lua/ldblib.c:65 | tests/compat/observed_cbase.lua:101 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.sethook` | có | có | có | iOS/AutoBridge.c:7023 | tests/compat/std_new.lua:55; tests/handbook (C); tests/device/std_check.lua:34 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `debug.setlocal` | có | có | có | iOS/AutoBridge.c:6930 | tests/compat/matrix_global.lua; tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `debug.setmetatable` | có | có | có | Lua/ldblib.c:56 | tests/compat/std_new.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.setupvalue` | có | có | có | iOS/AutoBridge.c:6957 | tests/compat/std_new.lua:56; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `debug.setuservalue` | có | có | có | Lua/ldblib.c:77 | tests/compat/observed_cbase.lua:101 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.traceback` | có | có | có | Lua/ldblib.c:432 | tests/handbook/shapes.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.upvalueid` | có | có | có | Lua/ldblib.c:298 | tests/compat/std_new.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `debug.upvaluejoin` | có | có | có | Lua/ldblib.c:305 | tests/compat/matrix_global.lua; tests/compat/matrix_std.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## device

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `device.airplane_mode_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED |  |
| `device.airplane_mode_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED |  |
| `device.assistive_touch_off` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:47 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.assistive_touch_on` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:47 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.auto_brightness_off` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.auto_brightness_off: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.auto_brightness_on` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.auto_brightness_on: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.battery_level` | có | có | có | Lua/handbook/handbook.lua:736 → iOS/AutoBridge.c:3157 | tests/device/api_check.lua:46 | iPhone đạt | không | TEST-PASS |  |
| `device.battery_state` | có | có | có | Lua/handbook/handbook.lua:735 → iOS/AutoBridge.c:3155 | tests/handbook/device.lua:27 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.bluetooth_off` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.bluetooth_on` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.brightness` | có | có | có | iOS/AutoBridge.c:3160 | tests/device/system_check.lua:37 | iPhone đạt | không | TEST-PASS |  |
| `device.change_resolution` | có | có | có | Lua/compat/system.lua:238 → Lua/compat/system.lua:13 | tests/compat/system_root.lua:36; tests/device/rootsys_check.lua:48 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `device.data_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.data_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.disconnect_wifi` | có | có | có | Lua/compat/system.lua:271 → Lua/compat/system.lua:44 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.disconnect_wifi: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.flash` | — | — | có | iOS/AutoBridge.c:3250 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `device.flash_off` | có | có | có | Lua/handbook/handbook.lua:740 → iOS/AutoBridge.c:3250 | tests/handbook/device.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.flash_on` | có | có | có | Lua/handbook/handbook.lua:739 → iOS/AutoBridge.c:3250 | tests/handbook (C); tests/handbook/device.lua:28 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.forget_wifi` | có | có | có | Lua/compat/system.lua:232 → Lua/compat/system.lua:17 | tests/compat/hb_device.lua:14; tests/handbook (C) | PC đạt (2 bài) | com.apple.developer.networking.HotspotConfiguration | TEST-PASS |  |
| `device.front_orien` | có | có | có | Lua/compat/system.lua:182 | tests/compat/hb_device.lua:7; tests/handbook/device.lua:27; tests/device/api_check.lua:46 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.home_double_tap` | có | có | có | Lua/compat/system.lua:190 → iOS/AutoBridge.c:1251 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.home_tap` | có | có | có | Lua/compat/system.lua:189 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.idiom` | — | — | có | iOS/AutoBridge.c:3156 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.ifaddrs` | có | có | có | Lua/compat/system.lua:183 → Lua/compat/system.lua:13 | tests/compat/hb_device.lua:16; tests/compat/system.lua:36; tests/handbook/device.lua:28; tests/device/system_check.lua:31 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.is_airplane_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_act.lua; tests/compat/system.lua:45 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.is_assistive_touch_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_auto_brightness_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_bluetooth_on` | có | có | có | Lua/compat/system.lua:175 → Lua/compat/system.lua:36 | tests/compat/matrix_act.lua; tests/compat/system.lua:45 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.is_data_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_mute_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_act.lua; tests/compat/system.lua:43 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.is_orien_locked` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/hb_device.lua:8; tests/compat/plain_system.lua:7; tests/compat/system.lua:44 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.is_reduce_motion_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.is_reduce_motion_slide_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/matrix_act.lua; tests/compat/system.lua:43 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.is_screen_locked` | có | có | có | Lua/handbook/handbook.lua:1735 → Lua/handbook/handbook.lua:1675 | tests/compat/hb_device.lua:8; tests/handbook (C); tests/handbook/system.lua:10; tests/device/api_check.lua:17 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.is_vpn_on` | có | có | có | Lua/handbook/handbook.lua:1652 → iOS/AutoBridge.c:3183 | tests/compat/vpn.lua:14; tests/device/api_check.lua:46 | PC đạt (1 bài); iPhone đạt | com.apple.private.networkextension.configuration (super) | FULL-VERIFIED |  |
| `device.is_wifi_on` | có | có | có | Lua/compat/system.lua:174 → Lua/compat/system.lua:170 | tests/compat/plain_system.lua:7 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.join_wifi` | có | có | có | Lua/compat/system.lua:265 → Lua/compat/system.lua:248 | tests/compat/hb_device.lua:13; tests/compat/plain_system.lua:7; tests/compat/system.lua:46; tests/handbook (C) | PC đạt (4 bài) | com.apple.developer.networking.HotspotConfiguration | TEST-PASS |  |
| `device.join_wifi_safe` = `device.join_wifi` | có | có | có | Lua/compat/system.lua:265 → Lua/compat/system.lua:248 | tests/compat/hb_device.lua:13; tests/compat/plain_system.lua:7; tests/compat/system.lua:46; tests/handbook (C) | PC đạt (4 bài) | không | UNVERIFIED |  |
| `device.join_wifi_unsafe` | có | có | có | Lua/compat/system.lua:265 → Lua/compat/system.lua:248 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Wi-Fi: network not found | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.list_scanned_wifi` | có | có | có | Lua/compat/system.lua:254 → Lua/compat/system.lua:9 | tests/compat/plain_system.lua:7; tests/compat/system.lua:46 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.lock_orien` | có | có | có | Lua/compat/system.lua:181 → Lua/compat/system.lua:176 | tests/compat/system.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.lock_screen` | có | có | có | Lua/compat/system.lua:225 → iOS/AutoBridge.c:6107 | tests/device/api_check.lua:50 | iPhone đạt | không | TEST-PASS |  |
| `device.model` | — | — | có | iOS/AutoBridge.c:3153 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.mute_off` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.mute_on` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.name` | có | có | có | iOS/AutoBridge.c:3152 | tests/device/api_check.lua:49 | iPhone đạt | không | TEST-PASS |  |
| `device.orientation` | — | — | có | iOS/AutoBridge.c:3161 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.play_sound` | có | có | có | Lua/compat/system.lua:223 → Lua/compat/system.lua:17 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.reduce_motion_off` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:48 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.reduce_motion_on` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13; tests/device/api_check.lua:48 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.reduce_motion_slide_off` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.reduce_motion_slide_on` | có | có | có | Lua/compat/system.lua:176 → Lua/compat/system.lua:44 | tests/compat/system.lua:43 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.reset_idle` | có | có | có | Lua/compat/system.lua:225 → iOS/AutoBridge.c:3257 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.reset_resolution` | có | có | có | Lua/compat/system.lua:242 → Lua/compat/system.lua:234 | tests/compat/system_root.lua:38 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.scan_wifi` | có | có | có | Lua/compat/system.lua:262 → Lua/compat/system.lua:255 | tests/compat/system.lua:46; tests/device/system_check.lua:50 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `device.scan_wifi_safe` = `device.scan_wifi` | có | có | có | Lua/compat/system.lua:262 → Lua/compat/system.lua:255 | tests/compat/system.lua:46 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.scan_wifi_unsafe` = `device.scan_wifi` | có | có | có | Lua/compat/system.lua:262 → Lua/compat/system.lua:255 | tests/compat/system.lua:46 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.screen_scale` | — | — | có | iOS/AutoBridge.c:3158 | tests/device/ts_check.lua:30 | iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `device.screen_size` | — | — | có | iOS/AutoBridge.c:3288 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.serial_number` | có | có | có | Lua/handbook/handbook.lua:1731 | tests/compat/hb_device.lua:11; tests/handbook/system.lua:10; tests/device/api_check.lua:16 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.set_autolock_time` | có | có | có | Lua/compat/system.lua:204 → Lua/compat/system.lua:21 | tests/compat/system.lua:17; tests/compat/system_root.lua:42; tests/handbook/system.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.set_brightness` | có | có | có | Lua/compat/system.lua:200 → Lua/compat/system.lua:21 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/system_check.lua:39 | PC: chỉ kiểm lỗi; iPhone đạt | không | TEST-PASS |  |
| `device.set_name` | có | có | có | Lua/compat/system.lua:203 → Lua/compat/system.lua:17 | tests/compat/system_root.lua:42; tests/handbook/system.lua:14; tests/device/api_check.lua:49 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.set_volume` | có | có | có | Lua/compat/system.lua:201 → Lua/compat/system.lua:195 | tests/compat/matrix_act.lua:17; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.start_join_wifi` | có | có | có | Lua/compat/system.lua:261 → Lua/compat/system.lua:248 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: SSID must be a non-empty string | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `device.start_scan_wifi` | có | có | có | Lua/compat/system.lua:260 → Lua/compat/system.lua:255 | tests/compat/system.lua:47 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.stop_sound` | có | có | có | Lua/compat/system.lua:225 → iOS/AutoBridge.c:3284 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.system_version` | — | — | có | iOS/AutoBridge.c:3154 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.turn_off_airplane` = `device.airplane_mode_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_off_bluetooth` = `device.bluetooth_off` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_off_data` = `device.data_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_off_vpn` = `device.vpn_off` | có | có | có | Lua/handbook/handbook.lua:1767 → Lua/handbook/handbook.lua:1675 | tests/compat/vpn.lua:16; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `device.turn_off_wifi` = `device.wifi_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_on_airplane` = `device.airplane_mode_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:42; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.turn_on_bluetooth` = `device.bluetooth_on` | có | có | có | Lua/compat/system.lua:225 → Lua/compat/system.lua:226 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_on_data` = `device.data_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/handbook/system.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `device.turn_on_vpn` = `device.vpn_on` | có | có | có | Lua/handbook/handbook.lua:1766 | tests/compat/vpn.lua:14; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `device.turn_on_wifi` = `device.wifi_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `device.type` | có | có | có | Lua/compat/std.lua:3 → iOS/AutoBridge.c:3261 | tests/compat/observed_spd.lua:37; tests/device/system_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.udid` | có | có | có | Lua/handbook/handbook.lua:1731 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:16 | PC: từ chối: device.udid: hệ thống không trả lời; iPhone đạt | không | TEST-PASS |  |
| `device.unlock_orien` | có | có | có | Lua/compat/system.lua:181 → Lua/compat/system.lua:176 | tests/compat/system.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.unlock_screen` | có | có | có | Lua/compat/system.lua:230 → Lua/handbook/handbook.lua:1747 | tests/compat/hb_device.lua:10; tests/handbook/system.lua:10; tests/device/api_check.lua:50 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `device.vendor_id` | — | — | có | iOS/AutoBridge.c:3162 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `device.vibrate` | — | — | có | Lua/compat/system.lua:225 → iOS/AutoBridge.c:3254 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `device.vibrator` = `device.vibrate` | có | có | có | Lua/compat/system.lua:225 → iOS/AutoBridge.c:3254 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `device.volume` | có | có | có | Lua/compat/system.lua:202 → Lua/compat/system.lua:17 | tests/compat/matrix_act.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `device.vpn_off` | có | có | có | Lua/handbook/handbook.lua:1767 → Lua/handbook/handbook.lua:1675 | tests/compat/vpn.lua:16; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.vpn_on` | có | có | có | Lua/handbook/handbook.lua:1766 | tests/compat/vpn.lua:14; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `device.wifi_info` | có | có | có | Lua/handbook/handbook.lua:1746 → Lua/handbook/handbook.lua:1675 | tests/compat/hb_device.lua:15; tests/handbook (C); tests/handbook/system.lua:14; tests/device/api_check.lua:46 | PC đạt (3 bài); iPhone đạt | com.apple.developer.networking.wifi-info + quyền Vị trí | FULL-VERIFIED |  |
| `device.wifi_mac` | có | có | có | Lua/handbook/handbook.lua:1731 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: device.wifi_mac: hệ thống không trả lời | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `device.wifi_off` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED |  |
| `device.wifi_on` | có | có | có | Lua/compat/system.lua:198 → Lua/handbook/handbook.lua:1739 | tests/compat/hb_device.lua:5; tests/compat/system_root.lua:41; tests/handbook/system.lua:13 | PC đạt (3 bài) | không | UNVERIFIED |  |
| `device.wifi_operation_info` | có | có | có | Lua/compat/system.lua:253 | tests/compat/plain_system.lua:7; tests/compat/system.lua:47; tests/device/system_check.lua:50 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |

## dialog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `dialog.alert` | — | — | có | Lua/handbook/handbook.lua:1544 → Lua/handbook/handbook.lua:1536 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `dialog.choose` | — | — | có | Lua/handbook/handbook.lua:1558 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `dialog.confirm` = `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1554 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `dialog.input` | — | — | có | Lua/handbook/handbook.lua:1555 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `dialog.number` | — | — | có | Lua/handbook/handbook.lua:1562 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `dialog.ok` | — | — | có | Lua/handbook/handbook.lua:1556 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `dialog.prompt` | — | — | có | Lua/handbook/handbook.lua:1549 → Lua/handbook/handbook.lua:1536 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `dialog.register_record_notification` = `register_record_notification` | có | có | có | Lua/compat/input.lua:395 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dialog.unregister_record_notification` = `unregister_record_notification` | có | có | có | Lua/compat/input.lua:396 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | TEST-PASS |  |
| `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1557 → Lua/handbook/handbook.lua:1554 | tests/handbook/device.lua:22 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |

## dpopen

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `dpopen.async_run_write` | có | có | có | Lua/compat/std_extra.lua:305 → Lua/compat/std.lua:51 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `dpopen.close` | có | có | có | Lua/compat/std_proc.c:318 | tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `dpopen.getfd` | có | có | có | Lua/compat/std_proc.c:307 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `dpopen.getpid` | có | có | có | Lua/compat/std_proc.c:308 | tests/compat/observed_cbase.lua:66; tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `dpopen.isdpopen` | có | có | có | Lua/compat/std_proc.c:309 | tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `dpopen.open` | có | có | có | Lua/compat/std_extra.lua:299 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `dpopen.setnonblock` | có | có | có | Lua/compat/std_proc.c:310 | tests/compat/observed_cbase.lua:66; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `dpopen.start` | có | có | có | Lua/compat/std_extra.lua:300 → Lua/compat/std.lua:51 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `dpopen.wclose` | có | có | có | Lua/compat/std_proc.c:313 | tests/compat/std_new.lua:19; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |

## ethconf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ethconf.get_config` | — | có NEW | có | Lua/compat/system_net.lua:167 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:26; tests/compat/system_sysmisc.lua:47 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ethconf.interfaces` | — | có NEW | có | Lua/compat/system_net.lua:160 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ethconf.set_config` | — | có NEW | có | Lua/compat/system_net.lua:179 → Lua/compat/system_net.lua:20 | tests/compat/system_sysmisc.lua:45; tests/device/sysmisc_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED | đường ghi mới chạy với bản giả trên PC (docs/ORIGINAL-20261225.md “set_config”) |

## ffi

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ffi.abi` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.addressof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.alignof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.cast` | có | có | có |  | tests/ffi/blocks.lua:12; tests/ffi/matrix_alien.lua; tests/ffi/threads.lua:12; tests/device/ffi_check.lua:16 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ffi.cdef` | có | có | có |  | tests/ffi/blocks.lua:11; tests/ffi/dispatch.lua:3; tests/ffi/enums.lua:2; tests/ffi/matrix_alien.lua; tests/device/ax_check.lua:8 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ffi.copy` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.errno` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.eval` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.fill` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.gc` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.istype` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.load` | có | có | có |  | tests/ffi/threads.lua:3 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `ffi.metatype` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.new` | có | có | có |  | tests/ffi/blocks.lua:8; tests/ffi/enums.lua:4; tests/ffi/matrix_alien.lua; tests/ffi/matrix_cffi.lua; tests/device/ffi_check.lua:15 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ffi.offsetof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.sizeof` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.string` | có | có | có |  | tests/ffi/blocks.lua:9; tests/ffi/dispatch.lua:9; tests/ffi/matrix_alien.lua; tests/ffi/objc.lua:27; tests/device/ffi_check.lua:15 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ffi.tonumber` | có | có | có |  | tests/ffi/blocks.lua:15; tests/ffi/enums.lua:4; tests/ffi/matrix_alien.lua; tests/ffi/objc.lua:10; tests/device/ax_check.lua:9 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ffi.toretval` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.type` | có | có | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `ffi.typeof` | có | có | có |  | tests/ffi/enums.lua:5; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## file

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `file.appends` | có | có | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2898 | tests/handbook (C); tests/handbook/file.lua:7; tests/device/root_check.lua:28 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.attrs` | có | có | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/device.lua:34; tests/handbook/file.lua:15; tests/handbook/origpath.lua:10 | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.chdir` | có | có | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7402 | tests/compat/observed_n4sys.lua:24; tests/handbook (C); tests/handbook/origpath.lua:17; tests/handbook/regress58.lua:9 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.copy` | có | có | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:36; tests/compat/observed_n4sys.lua:12; tests/handbook (C); tests/handbook/file.lua:33; tests/device/root_check.lua:43 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.crc32` | có | có | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `file.currentdir` | có | có | có | Lua/handbook/handbook.lua:229 → iOS/AutoBridge.c:7395 | tests/compat/observed_backends.lua:6; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:5; tests/compat/observed_jsnode.lua:169; tests/device/system_check.lua:3 | PC đạt (43 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.exists` | có | có | có | Lua/compat/std.lua:154 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat/std_new.lua:36; tests/device/root_check.lua:22 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.find` | có | có | có | Lua/handbook/handbook.lua:387 → iOS/AutoBridge.c:3022 | tests/compat/observed_cbase.lua:95; tests/compat/observed_n4sys.lua:21; tests/handbook/file.lua:53; tests/handbook/origpath.lua:9 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.get_line` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.get_lines` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.insert_line` | có | có | có | Lua/compat/std.lua:177 → Lua/handbook/handbook.lua:371 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:22 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.insert_lines` | có | có | có | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 | tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:24 | PC đạt (3 bài) | không | MISMATCH | đối số sai: bản gốc báo lỗi sau khi đã làm hỏng tệp, ở đây báo trước (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `file.is_deletable` | có | có | có | Lua/compat/std.lua:163 → Lua/compat/std_proc.c:489 | tests/compat/observed_spd.lua:33; tests/handbook (C); tests/device/std_check.lua:21 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.is_dir` | có | có | có | Lua/compat/std.lua:159 → Lua/compat/std.lua:43 | tests/compat/std_shell.lua:169; tests/handbook (C); tests/handbook/origpath.lua:6; tests/handbook/regress61.lua:30 | PC đạt (4 bài) | không | UNVERIFIED |  |
| `file.is_executable` | có | có | có | Lua/compat/std.lua:163 → Lua/compat/std.lua:43 | tests/handbook (C); tests/device/std_check.lua:14 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `file.is_file` | có | có | có | Lua/compat/std.lua:160 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `file.is_readable` | có | có | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `file.is_symlink` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `file.is_writable` | có | có | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `file.lattrs` | có | có | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:39 | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.line_count` | có | có | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `file.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/handbook (C); tests/handbook/device.lua:34; tests/handbook/file.lua:38; tests/handbook/origpath.lua:13; tests/device/root_check.lua:45 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.list` | có | có | có | Lua/compat/std.lua:164 → iOS/AutoBridge.c:2968 | tests/compat/observed_n4sys.lua:15; tests/compat/observed_spd.lua:33; tests/compat_net/zip.lua:11; tests/handbook (C); tests/device/root_check.lua:37 | PC đạt (10 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.md5` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/handbook (C); tests/handbook/file.lua:10; tests/handbook/origpath.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.mkdir_p` | có | có | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:24; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:33; tests/compat/observed_jsnode.lua:169; tests/device/root_check.lua:42 | PC đạt (33 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.move` | có | có | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:37; tests/compat/observed_n4sys.lua:11; tests/handbook (C); tests/handbook/file.lua:34 | PC đạt (6 bài) | không | TEST-PASS |  |
| `file.path.add_component` = `path_add_component` | có | có | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `file.path.add_extension` = `path_add_extension` | có | có | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.path.components` = `path_components` | có | có | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.path.extension` = `path_extension` | có | có | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.path.find` | có | có | có | Lua/compat/std.lua:223 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `file.path.last_component` = `path_last_component` | có | có | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `file.path.normalize` = `path_normalize` | có | có | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/handbook (C); tests/device/std_check.lua:21 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.path.remove_extension` = `path_remove_extension` | có | có | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.path.remove_last_component` = `path_remove_last_component` | có | có | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.path.resolve_symlinks` = `path_resolve_symlinks` | có | có | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1962 | tests/compat/observed_cbase.lua:84; tests/handbook (C); tests/device/std_check.lua:21 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.reads` | có | có | có | Lua/compat/std.lua:155 → iOS/AutoBridge.c:2869 | tests/compat/observed_1223.lua:14; tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/input.lua:122; tests/device/net_check.lua:36 | PC đạt (16 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.remove` | có | có | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:37; tests/compat/observed_files.lua:33; tests/compat/observed_n4sys.lua:49; tests/compat/input.lua:122 | PC đạt (18 bài) | không | TEST-PASS |  |
| `file.remove_line` | có | có | có | Lua/compat/std.lua:174 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.set_line` | có | có | có | Lua/compat/std.lua:176 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:21 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.set_lines` | có | có | có | Lua/compat/std.lua:183 → Lua/handbook/handbook.lua:378 | tests/handbook (C); tests/handbook/file.lua:19; tests/device/std_check.lua:22 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.sha1` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `file.sha256` | có | có | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `file.sha512` | có | có | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `file.size` | có | có | có | Lua/compat/std.lua:72 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/std_new.lua:17; tests/compat_net/download.lua:23; tests/device/root_check.lua:28 | PC đạt (8 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_files.lua:69; tests/handbook (C); tests/handbook/file.lua:15; tests/handbook/origpath.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `file.unzip` | có | có | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/handbook (C); tests/handbook/file.lua:62; tests/device/root_check.lua:48 | PC đạt (5 bài); iPhone đạt | không | MISMATCH | tên có dấu giữ dạng trong tệp zip, bản gốc ghi dạng tách NFD (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `file.writes` | có | có | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2897 | tests/compat/observed_1223.lua:14; tests/compat/observed_cy.lua:42; tests/compat/observed_n4net.lua:33; tests/compat/observed_names2.lua:4; tests/device/api_check.lua:53 | PC đạt (18 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `file.zip` | có | có | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/std_more.lua:48; tests/handbook (C); tests/device/root_check.lua:48 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |

## file_manager

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `file_manager.append` | — | — | có | iOS/AutoBridge.c:2898 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.appends` = `file.appends` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2898 | tests/handbook (C); tests/handbook/file.lua:7 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.attrs` = `file.attrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/device.lua:34; tests/handbook/file.lua:15; tests/handbook/origpath.lua:10 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.base` | — | — | có | iOS/AutoBridge.c:6081 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.chdir` = `file.chdir` | — | — | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7402 | tests/compat/observed_n4sys.lua:24; tests/handbook (C); tests/handbook/origpath.lua:17; tests/handbook/regress58.lua:9 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.copy` = `file.copy` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:36; tests/compat/observed_n4sys.lua:12; tests/handbook (C); tests/handbook/file.lua:33 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.crc` = `file.crc32` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.crc32` = `file.crc32` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.currentdir` = `file.currentdir` | — | — | có | Lua/handbook/handbook.lua:229 → iOS/AutoBridge.c:7395 | tests/compat/observed_backends.lua:6; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:5; tests/compat/observed_jsnode.lua:169 | PC đạt (43 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.dir` | — | — | có | iOS/AutoBridge.c:6079 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.exist` = `file.exists` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat/std_new.lua:36 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.exists` = `file.exists` | — | — | có | Lua/compat/std.lua:154 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat/std_new.lua:36 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.ext` | — | — | có | iOS/AutoBridge.c:6080 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.find` = `file.find` | — | — | có | Lua/handbook/handbook.lua:387 → iOS/AutoBridge.c:3022 | tests/compat/observed_cbase.lua:95; tests/compat/observed_n4sys.lua:21; tests/handbook/file.lua:53; tests/handbook/origpath.lua:9 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.find_in_dir` | — | — | có | iOS/AutoBridge.c:6071 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.get_line` = `file.get_line` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.get_lines` = `file.get_lines` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.insert_line` = `file.insert_line` | — | — | có | Lua/compat/std.lua:177 → Lua/handbook/handbook.lua:371 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:22 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.insert_lines` = `file.insert_lines` | — | — | có | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 | tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:24 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.is_deletable` = `file.is_deletable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std_proc.c:489 | tests/compat/observed_spd.lua:33; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.is_dir` = `file.is_dir` | — | — | có | Lua/compat/std.lua:159 → Lua/compat/std.lua:43 | tests/compat/std_shell.lua:169; tests/handbook (C); tests/handbook/origpath.lua:6; tests/handbook/regress61.lua:30 | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.is_executable` = `file.is_executable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.is_file` = `file.is_file` | — | — | có | Lua/compat/std.lua:160 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.is_link` | — | — | có | iOS/AutoBridge.c:2904 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.is_readable` = `file.is_readable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.is_symlink` = `file.is_symlink` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.is_writable` = `file.is_writable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.lattrs` = `file.lattrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:39 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.line_count` = `file.line_count` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.link` = `file.link` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/handbook (C); tests/handbook/device.lua:34; tests/handbook/file.lua:38; tests/handbook/origpath.lua:13 | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.list` = `file.list` | — | — | có | Lua/compat/std.lua:164 → iOS/AutoBridge.c:2968 | tests/compat/observed_n4sys.lua:15; tests/compat/observed_spd.lua:33; tests/compat_net/zip.lua:11; tests/handbook (C) | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.md` = `file.md5` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/handbook (C); tests/handbook/file.lua:10; tests/handbook/origpath.lua:8 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.md5` = `file.md5` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/handbook (C); tests/handbook/file.lua:10; tests/handbook/origpath.lua:8 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.mkdir` | — | — | có | iOS/AutoBridge.c:2929 | tests/compat/ts_actions.lua:113 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.mkdir_p` = `file.mkdir_p` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:24; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:33; tests/compat/observed_jsnode.lua:169 | PC đạt (33 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.mode` | — | — | có | iOS/AutoBridge.c:2905 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.move` = `file.move` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:37; tests/compat/observed_n4sys.lua:11; tests/handbook (C); tests/handbook/file.lua:34 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.mtime` | — | — | có | iOS/AutoBridge.c:2908 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.name` | — | — | có | iOS/AutoBridge.c:6078 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.path.add_component` = `path_add_component` | — | — | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.add_extension` = `path_add_extension` | — | — | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.components` = `path_components` | — | — | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.path.extension` = `path_extension` | — | — | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.find` = `file.path.find` | — | — | có | Lua/compat/std.lua:223 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.path.last_component` = `path_last_component` | — | — | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook/file.lua:49 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.normalize` = `path_normalize` | — | — | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.path.remove_extension` = `path_remove_extension` | — | — | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.remove_last_component` = `path_remove_last_component` | — | — | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.path.resolve_symlinks` = `path_resolve_symlinks` | — | — | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1962 | tests/compat/observed_cbase.lua:84; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.read` | — | — | có | iOS/AutoBridge.c:2869 | tests/compat_net/http.lua:25; tests/handbook (C); tests/handbook/regress57.lua:10; tests/handbook/regress58.lua:9 | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.read_lines` | — | — | có | iOS/AutoBridge.c:3061 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.reads` = `file.reads` | — | — | có | Lua/compat/std.lua:155 → iOS/AutoBridge.c:2869 | tests/compat/observed_1223.lua:14; tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/input.lua:122 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.relative` | — | — | có | iOS/AutoBridge.c:6091 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.remove` = `file.remove` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:37; tests/compat/observed_files.lua:33; tests/compat/observed_n4sys.lua:49; tests/compat/input.lua:122 | PC đạt (18 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.remove_line` = `file.remove_line` | — | — | có | Lua/compat/std.lua:174 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:25 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.save` | — | — | có | iOS/AutoBridge.c:6090 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.set_line` = `file.set_line` | — | — | có | Lua/compat/std.lua:176 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/handbook (C); tests/handbook/file.lua:21 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.set_lines` = `file.set_lines` | — | — | có | Lua/compat/std.lua:183 → Lua/handbook/handbook.lua:378 | tests/handbook (C); tests/handbook/file.lua:19 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.sha` = `file.sha1` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:10 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.sha1` = `file.sha1` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:10 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.sha256` = `file.sha256` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.sha512` = `file.sha512` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.size` = `file.size` | — | — | có | Lua/compat/std.lua:72 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/std_new.lua:17; tests/compat_net/download.lua:23 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.touch` = `file.touch` | — | — | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_files.lua:69; tests/handbook (C); tests/handbook/file.lua:15; tests/handbook/origpath.lua:10 | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.type` | — | — | có | iOS/AutoBridge.c:6082 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `file_manager.unzip` = `file.unzip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/handbook (C); tests/handbook/file.lua:62 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.write` | — | — | có | iOS/AutoBridge.c:2897 | tests/compat/system.lua:49; tests/compat/system_root.lua:24; tests/compat_net/http.lua:26; tests/compat_net/zip.lua:11 | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `file_manager.writes` = `file.writes` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2897 | tests/compat/observed_1223.lua:14; tests/compat/observed_cy.lua:42; tests/compat/observed_n4net.lua:33; tests/compat/observed_names2.lua:4 | PC đạt (18 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `file_manager.zip` = `file.zip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/std_more.lua:48; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## ftp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ftp.cmd` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Quote command returned error | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ftp.download` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:36; tests/compat_net/ftp.lua:14 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ftp.list` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:38; tests/compat_net/ftp.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ftp.rmf` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:38; tests/compat_net/ftp.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ftp.size` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:34; tests/compat_net/ftp.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ftp.upload` | có | có | có | Lua/compat/net.lua:74 → Lua/compat/net.lua:67 | tests/compat_net/observed_n4net.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |

## gamepad

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `gamepad.connect` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:25; tests/compat/hb_input.lua:19; tests/compat/input.lua:101; tests/device/input_check.lua:131 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |

## gps

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `gps.clear` | có | có | có | Lua/compat/system.lua:161 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | com.apple.locationd.simulation | UNVERIFIED |  |
| `gps.fake` = `fakeGPS` | có | có | có | Lua/compat/system.lua:161 → Lua/compat/std.c:104 | docs/ORIGINAL-20261225.md | PC đạt: luôn báo lỗi, bản gốc cũng vậy (đã bị bỏ vì chính sách) | com.apple.locationd.simulation | UNVERIFIED |  |

## http

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `http.cookies_for_url` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:6; tests/compat_net/http.lua:37; tests/compat_net/stream.lua:39; tests/device/net_check.lua:23 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.copy` | có | có | có | Lua/handbook/handbook.lua:334 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.copy_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.delete` | có | có | có | Lua/handbook/handbook.lua:1665 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.delete_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.download` | có | có | có | Lua/handbook/handbook.lua:945 → Lua/handbook/handbook.lua:12 | tests/compat_net/download.lua:4; tests/compat_net/oldtls.lua:57; tests/handbook (C); tests/handbook/origpath.lua:16; tests/device/net_check.lua:36 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.escape` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `http.form_urlencoded_to_table` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:32; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.get` | có | có | có | Lua/handbook/handbook.lua:939 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/http.lua:10; tests/compat_net/many.lua:10; tests/compat_net/stream.lua:38; tests/device/api_check.lua:44 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.get_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/observed_asyncreq.lua:20; tests/compat_net/observed_n4net.lua:10; tests/compat_net/many.lua:9; tests/compat_net/matrix_streams.lua:10; tests/device/net_check.lua:27 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.head` | có | có | có | Lua/handbook/handbook.lua:15 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:16; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.head_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.lock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.lock_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.mkcol` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.mkcol_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.move` | có | có | có | Lua/handbook/handbook.lua:335 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.move_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.new_proxy_session` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/observed_n4net.lua:10; tests/compat_net/http.lua:38; tests/compat_net/matrix_streams.lua:3; tests/compat_net/stream.lua:36; tests/device/net_check.lua:27 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.options` | có | có | có | Lua/handbook/handbook.lua:114 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.options_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.patch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.patch_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.post` | có | có | có | Lua/handbook/handbook.lua:942 → Lua/handbook/handbook.lua:911 | tests/compat_net/observed_n4net.lua:18; tests/compat_net/observed_netrest.lua:9; tests/compat_net/http.lua:13; tests/compat_net/many.lua:15; tests/device/net_check.lua:50 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `http.post_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10; tests/compat_net/stream.lua:17 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.propfind` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.propfind_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.proppatch` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.proppatch_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.put` | có | có | có | Lua/handbook/handbook.lua:120 → Lua/handbook/handbook.lua:911 | tests/compat_net/http.lua:15; tests/compat_net/many.lua:16; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `http.put_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.request` | có | có | có | Lua/compat/net.lua:80 → iOS/AutoBridge.c:3663 | tests/compat_net/http.lua:28; tests/compat_net/stream.lua:38 | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.request_stream` | có | có | có | Lua/compat/net.lua:87 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:17 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.sse` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/stream.lua:27; tests/device/net_check.lua:35 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `http.table_to_form_urlencoded` | có | có | có | Lua/handbook/handbook.lua:1004 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:34; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.trace` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.trace_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `http.unescape` | có | có | có | Lua/compat/net.lua:79 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:31; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `http.unlock` | có | có | có | Lua/handbook/handbook.lua:911 → Lua/handbook/handbook.lua:12 | tests/compat_net/http.lua:15; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `http.unlock_stream` | có | có | có | Lua/compat/net.lua:85 → Lua/compat/net.lua:77 | tests/compat_net/matrix_streams.lua:10 | PC đạt (1 bài) | không | UNVERIFIED |  |

## image

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `image.compare` | — | — | có | iOS/AutoBridge.c:4115 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `image.is` | có | có | có | iOS/AutoBridge.c:4069 | tests/compat/image_observed.lua:120; tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |
| `image.is_two_color_in_offset` | có | có | có | Lua/compat/image.c:25 | tests/compat/image_observed.lua:22; tests/compat/image.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `image.load_cgimage` | có | có | có | Lua/compat/image.c:314 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:44 | PC: từ chối: image.load_cgimage: invalid CGImageRef.; iPhone đạt | không | UNVERIFIED |  |
| `image.load_data` | có | có | có | iOS/AutoBridge.c:3958 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:13 | PC: từ chối: image.load_data: invalid image data.; iPhone đạt | không | TEST-PASS |  |
| `image.load_file` | có | có | có | iOS/AutoBridge.c:3930 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:12 | PC: từ chối: image.load_file: no such file or directory.; iPhone đạt | không | TEST-PASS |  |
| `image.load_matrix` | có | có | có | Lua/compat/image.c:121 | tests/compat/image.lua:16 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `image.load_pixels_data` | có | có | có | Lua/compat/image.c:31 | tests/compat/observed_cvn.lua:1348 | PC đạt (1 bài) | không | TEST-PASS |  |
| `image.load_uiimage` | có | có | có | Lua/compat/image.c:315 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:45 | PC: từ chối: image.load_uiimage: invalid UIImage.; iPhone đạt | không | UNVERIFIED |  |
| `image.merge` | — | — | có | iOS/AutoBridge.c:4174 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `image.new` | có | có | có | iOS/AutoBridge.c:3909 | tests/compat/image_observed.lua:104; tests/compat/observed_backends.lua:28; tests/compat/observed_behav3.lua:2655; tests/compat/observed_cs.lua:10; tests/device/image_check.lua:12 | PC đạt (46 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image.new_text_image` | có | có | có | iOS/AutoBridge.c:3985 | tests/compat/observed_pix2.lua:35; tests/device/image_check.lua:19 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `image.oper_merge` | có | có | có | Lua/handbook/handbook.lua:1360 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `image.release_cgimage` | có | có | có | Lua/compat/image.c:316 | tests/device/image_check.lua:44 | iPhone đạt | không | UNVERIFIED |  |
| `image.release_uiimage` = `image.release_cgimage` | có | có | có | Lua/compat/image.c:316 | tests/device/image_check.lua:45 | iPhone đạt | không | UNVERIFIED |  |
| `image.type` | có | có | có | Lua/compat/image.lua:12 → iOS/AutoBridge.c:4069 | tests/compat/image_observed.lua:120; tests/compat/observed_cvn.lua:10; tests/compat/image.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `image.vision_supported_recognition_languages` | có | có | có | Lua/handbook/handbook.lua:1405 → iOS/AutoBridge.c:7476 | tests/handbook/regress61.lua:31; tests/device/image_check.lua:39 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |

## io

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `io.close` | có | có | có | Lua/liolib.c:229 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.flush` | có | có | có | Lua/liolib.c:776 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.input` | có | có | có | Lua/liolib.c:349 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.lines` | có | có | có | Lua/liolib.c:400 | tests/extlibs/openssl_full.lua:8; tests/handbook (C); tests/handbook/origpath.lua:8 | PC đạt (3 bài) | không | TEST-PASS |  |
| `io.open` | có | có | có | Lua/liolib.c:280 | tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_hog.lua:41; tests/compat/observed_cv_more.lua:601; tests/compat/observed_cv_obj.lua:100; tests/device/root_check.lua:29 | PC đạt (40 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `io.output` | có | có | có | Lua/liolib.c:354 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.popen` | có | có | có | Lua/compat/std.lua:280 → Lua/compat/std.lua:30 | tests/compat/observed_n4sys.lua:47; tests/compat/std_new.lua:17; tests/compat/std_shell.lua:173; tests/handbook (C); tests/device/std_check.lua:26 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `io.read` | có | có | có | Lua/liolib.c:638 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.tmpfile` | có | có | có | Lua/liolib.c:314 | tests/compat/observed_cbase.lua:101 | PC đạt (1 bài) | không | TEST-PASS |  |
| `io.type` | có | có | có | Lua/liolib.c:164 | tests/compat/matrix_posixproc.lua:29; tests/compat/std_shell.lua:47 | PC đạt (2 bài) | không | TEST-PASS |  |
| `io.write` | có | có | có | Lua/liolib.c:720 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## json

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `json.decode` | có | có | có | Lua/compat/std.lua:123 → iOS/AutoBridge.c:2495 | tests/compat/observed_dc.lua:19; tests/compat/observed_spd.lua:6; tests/compat_net/observed_asyncreq.lua:12; tests/compat_net/observed_n4net.lua:10; tests/device/input_check.lua:100 | PC đạt (16 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `json.decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `json.decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67 | PC đạt (1 bài) | không | TEST-PASS |  |
| `json.decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:38 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `json.decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:36 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `json.dump` | — | — | có | iOS/AutoBridge.c:6101 → iOS/AutoBridge.c:2897 | tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `json.encode` | có | có | có | Lua/compat/std.lua:117 → third_party/lua-cjson/lua_cjson.c:2124 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_dc.lua; tests/compat/observed_uielem.lua:8; tests/compat/matrix_json.lua; tests/device/ax_check.lua:37 | PC đạt (14 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `json.encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `json.encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `json.encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/matrix_json.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `json.encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:37 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `json.encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `json.encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:36 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `json.encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:33; tests/handbook/regress61.lua:17 | PC đạt (3 bài) | không | UNVERIFIED |  |
| `json.encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `json.encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `json.encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/handbook (C); tests/handbook/json.lua:34 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `json.load` | — | — | có | iOS/AutoBridge.c:6099 → iOS/AutoBridge.c:2869 | tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `json.new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua; tests/compat/matrix_std.lua; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## key

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `key.connect_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:60; tests/compat/input.lua:95 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.connect_keyboard` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:41; tests/compat/hb_input.lua:17; tests/compat/input.lua:91; tests/device/input_check.lua:129 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `key.disconnect_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:298 | tests/compat/observed_behav1225.lua:16; tests/compat/input.lua:96 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.down` | có | có | có | Lua/compat/input.lua:238 → iOS/AutoBridge.c:610 | tests/compat/observed_n4touch.lua:188; tests/compat/observed_n6page.lua:11; tests/compat/input.lua:69; tests/handbook/device.lua:12 | PC đạt (4 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.get_global_keyboard` | — | có NEW | có | Lua/compat/input.lua:297 | tests/compat/observed_behav1225.lua:16; tests/compat/input.lua:95 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `key.input_text` | — | có NEW | có | Lua/compat/input.lua:281 → iOS/AutoBridge.c:1251 | tests/compat/hb_input.lua:31; tests/compat/input.lua:73; tests/device/ax_check.lua:36 | PC đạt (2 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `key.press` | có | có | có | Lua/compat/input.lua:240 → iOS/AutoBridge.c:5938 | tests/compat/observed_n4touch.lua:162; tests/compat/observed_n6page.lua:11; tests/compat/hb_input.lua:10; tests/compat/input.lua:57; tests/device/api_check.lua:35 | PC đạt (7 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `key.send_text` | có | có | có | Lua/compat/input.lua:273 → iOS/AutoBridge.c:762 | tests/compat/observed_n6page.lua:5; tests/compat/hb_input.lua:32; tests/compat/input.lua:5; tests/device/input_check.lua:137 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `key.up` | có | có | có | Lua/compat/input.lua:239 → iOS/AutoBridge.c:625 | tests/compat/observed_n4touch.lua:188; tests/compat/observed_n6page.lua:11; tests/compat/input.lua:69; tests/handbook/device.lua:12 | PC đạt (4 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |

## lfs

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `lfs.attributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_elert.lua:40; tests/compat/observed_files.lua:59; tests/compat/observed_n4sys.lua:30; tests/compat/observed_rights.lua:28; tests/device/std_check.lua:22 | PC đạt (9 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `lfs.chdir` | có | có | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7402 | tests/compat/shell_mv_volumes.lua:24; tests/compat/std_more.lua:5; tests/compat/std_shell.lua:165; tests/handbook (C) | PC đạt (5 bài) | không | UNVERIFIED |  |
| `lfs.currentdir` | có | có | có | Lua/compat/std.lua:224 → Lua/compat/std_libs.c | tests/compat/observed_cv_hog.lua:16; tests/compat/observed_cv_more.lua:4; tests/compat/observed_cv_obj.lua:100; tests/compat/observed_new1225.lua:33 | PC đạt (5 bài) | không | TEST-PASS |  |
| `lfs.dir` | có | có | có | Lua/compat/std.lua:235 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/matrix_ts.lua; tests/compat_net/matrix_files.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `lfs.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/compat/observed_files.lua:58; tests/compat/observed_n4sys.lua:11; tests/compat/observed_noexec.lua:15 | PC đạt (3 bài) | không | TEST-PASS |  |
| `lfs.lock` | có | có | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `lfs.lock_dir` | có | có | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `lfs.mkdir` | có | có | có | Lua/compat/std_extra.lua:526 → Lua/compat/std_libs.c | tests/compat/observed_n4net.lua:33; tests/compat/observed_n4sys.lua:7; tests/compat/observed_rights.lua:5; tests/compat/matrix_posix.lua:18 | PC đạt (11 bài) | không | TEST-PASS |  |
| `lfs.rmdir` | có | có | có | Lua/compat/std_lang.lua:1842 → Lua/compat/std_libs.c | tests/compat/observed_1223.lua:18; tests/compat/observed_rights.lua:41; tests/compat/matrix_posix.lua; tests/compat/matrix_recognizers.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `lfs.setmode` | có | có | có | Lua/compat/std_shell.lua:17 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `lfs.symlinkattributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:34; tests/compat/observed_n4sys.lua:5; tests/compat/observed_noexec.lua:42; tests/compat/observed_rights.lua:6; tests/device/std_check.lua:22 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `lfs.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/handbook/file.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `lfs.unlock` | có | có | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## math

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `math.abs` | có | có | có | Lua/lmathlib.c:29 | tests/compat/observed_cv_feat.lua:186; tests/compat/observed_cv_more.lua:9; tests/compat/observed_cv_video.lua:8; tests/compat/observed_n4touch.lua:180; tests/device/ffi_check.lua:53 | PC đạt (18 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `math.acos` | có | có | có | Lua/lmathlib.c:60 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.asin` | có | có | có | Lua/lmathlib.c:55 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.atan` | có | có | có | Lua/lmathlib.c:65 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.atan2` = `math.atan` | có | có | có | Lua/lmathlib.c:65 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.ceil` | có | có | có | Lua/lmathlib.c:106 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.cos` | có | có | có | Lua/lmathlib.c:45 | tests/compat/observed_cv_video.lua:44; tests/compat/observed_tmpl2.lua:8; tests/compat/review_core.lua:4; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `math.cosh` | có | có | có | iOS/AutoBridge.c:6859 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.deg` | có | có | có | Lua/lmathlib.c:195 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.exp` | có | có | có | Lua/lmathlib.c:190 | tests/handbook/coreml.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.floor` | có | có | có | Lua/lmathlib.c:95 | tests/compat/image_observed.lua:8; tests/compat/observed_cs.lua:1037; tests/compat/observed_cv_more.lua:9; tests/compat/observed_cv_video.lua:44; tests/device/input_check.lua:73 | PC đạt (13 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `math.fmod` | có | có | có | Lua/lmathlib.c:117 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.frexp` | có | có | có | iOS/AutoBridge.c:6863 | tests/handbook (C); tests/handbook/text.lua:37 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `math.ldexp` | có | có | có | iOS/AutoBridge.c:6864 | tests/handbook (C); tests/handbook/text.lua:37 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `math.log` | có | có | có | Lua/lmathlib.c:169 | tests/handbook (C); tests/handbook/text.lua:37 | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.log10` | có | có | có | iOS/AutoBridge.c:6862 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.max` | có | có | có | Lua/lmathlib.c:220 | tests/compat/observed_behav3.lua; tests/compat/observed_cv_akaze.lua:26; tests/compat/observed_cv_brisk.lua:28; tests/compat/observed_cv_feat2.lua:25 | PC đạt (17 bài) | không | TEST-PASS |  |
| `math.min` | có | có | có | Lua/lmathlib.c:206 | tests/compat/image_observed.lua:716; tests/compat/observed_behav2.lua:770; tests/compat/observed_behav3.lua:2666; tests/compat/observed_behav3_dict.lua:71; tests/device/image_check.lua:7 | PC đạt (17 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `math.modf` | có | có | có | Lua/lmathlib.c:139 | tests/handbook/text.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.pow` | có | có | có | iOS/AutoBridge.c:6858 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.rad` | có | có | có | Lua/lmathlib.c:200 | tests/handbook (C); tests/handbook/features.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `math.random` | có | có | có | Lua/lmathlib.c:289 | tests/compat/observed_cbase.lua:10; tests/compat/observed_cy.lua:22; tests/compat/lua53.lua:4; tests/compat/std_more.lua:32 | PC đạt (5 bài) | không | TEST-PASS |  |
| `math.randomseed` | có | có | có | Lua/lmathlib.c:320 | tests/compat/observed_1223.lua:3; tests/compat/observed_cbase.lua:10; tests/compat/observed_cy.lua:22; tests/compat/lua53.lua:4 | PC đạt (6 bài) | không | TEST-PASS |  |
| `math.sin` | có | có | có | Lua/lmathlib.c:40 | tests/compat/observed_cv_video.lua:44; tests/compat/observed_tmpl2.lua:8; tests/compat/review_core.lua:4; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `math.sinh` | có | có | có | iOS/AutoBridge.c:6860 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.sqrt` | có | có | có | Lua/lmathlib.c:156 | tests/compat/observed_cs.lua:1037; tests/compat/observed_speed2.lua:24; tests/handbook/shapes.lua:3 | PC đạt (3 bài) | không | TEST-PASS |  |
| `math.tan` | có | có | có | Lua/lmathlib.c:50 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.tanh` | có | có | có | iOS/AutoBridge.c:6861 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `math.tointeger` | có | có | có | Lua/lmathlib.c:73 | tests/compat/observed_behav3.lua; tests/compat/observed_cvn.lua:1286; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/device/net_check.lua:32 | PC đạt (15 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `math.type` | có | có | có | Lua/lmathlib.c:234 | tests/compat/image_observed.lua:8; tests/compat/observed_behav2.lua:5; tests/compat/observed_behav3.lua; tests/compat/observed_behav3_dict.lua:5; tests/device/ax_check.lua:17 | PC đạt (101 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `math.ult` | có | có | có | Lua/lmathlib.c:162 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## matrix_dict

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `matrix_dict.load_file` | có | có | có | Lua/compat/image.lua:181 → iOS/AutoBridge.c:2869 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: cannot open file '/none': No such file or directory | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `matrix_dict.load_string` | có | có | có | iOS/AutoBridge.c:4398 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:10; tests/compat/observed_n4screen.lua:53; tests/compat/image.lua:16; tests/device/image_check.lua:69 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `matrix_dict.new` | có | có | có | iOS/AutoBridge.c:4386 | tests/compat/observed_cs.lua:537; tests/compat/observed_cvn.lua:1063; tests/compat/matrix_rest.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## mouse

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `mouse.connect` | — | có NEW | có | Lua/compat/input.lua:296 → Lua/compat/input.lua:40 | tests/compat/observed_behav1225.lua:25; tests/compat/hb_input.lua:19; tests/compat/input.lua:101; tests/device/input_check.lua:130 | PC đạt (3 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |

## os

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `os.clock` | có | có | có | Lua/loslib.c:189 | tests/compat/observed_jsnode.lua:190; tests/compat/jsnet_formdata.lua:11; tests/compat/jsnet_http.lua:13; tests/compat/jsnet_more_streams.lua:11; tests/device/image_check.lua:7 | PC đạt (13 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.date` | có | có | có | Lua/loslib.c:298 | tests/compat/observed_cbase.lua:102; tests/compat/observed_spd.lua; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `os.difftime` | có | có | có | Lua/loslib.c:364 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `os.execute` | có | có | có | Lua/compat/std.lua:272 → Lua/compat/std.lua:30 | tests/compat/observed_names2.lua:3; tests/compat/names_taken.lua:3; tests/compat/std_shell.lua:173; tests/compat/system_hb.lua:10; tests/device/std_check.lua:25 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.exit` | có | có | có | iOS/AutoBridge.c:1909 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `os.getenv` | có | có | có | Lua/loslib.c:183 | tests/compat/observed_behav3.lua:2654; tests/compat/observed_cbase.lua:101; tests/compat/observed_cv_h264.lua:9; tests/compat/observed_cv_video.lua:171 | PC đạt (39 bài) | không | TEST-PASS |  |
| `os.remove` | có | có | có | Lua/loslib.c:157 | tests/compat/observed_1223.lua:18; tests/compat/observed_behav3.lua:2087; tests/compat/observed_cv_h264.lua:24; tests/compat/observed_cv_hog.lua:57; tests/device/image_check.lua:17 | PC đạt (33 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.rename` | có | có | có | Lua/loslib.c:164 | tests/handbook/origpath.lua:12; tests/device/root_check.lua:32 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.restart` | có | có | có | iOS/AutoBridge.c:1887 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `os.run` | có | có | có | Lua/compat/std.lua:279 → Lua/compat/std.lua:30 | tests/compat/shell_mv_volumes.lua:6; tests/compat/std_more.lua:20; tests/compat/std_new.lua:16; tests/compat/std_rsa.lua:2; tests/device/root_check.lua:47 | PC đạt (6 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.setenv` | có | có | có | Lua/compat/std.lua:297 → Lua/compat/std.lua:51 | tests/compat/observed_cbase.lua:101; tests/compat/observed_n4sys.lua:47; tests/compat/shell_mv_volumes.lua:3; tests/compat/std_more.lua:2 | PC đạt (6 bài) | không | TEST-PASS |  |
| `os.setlocale` | có | có | có | Lua/compat/std_proc.c:466 | tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `os.time` | có | có | có | Lua/loslib.c:340 | tests/compat/observed_cbase.lua:100; tests/compat/observed_cy.lua:23; tests/compat_net/observed_sockext.lua:91; tests/compat/input.lua:84; tests/device/ts_check.lua:21 | PC đạt (16 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `os.tmpname` | có | có | có | Lua/compat/std_proc.c:518 | tests/compat/observed_jscore.lua:121; tests/compat/observed_line_errors.lua:2; tests/compat/std_new.lua:36; tests/compat_net/matrix_files.lua:10; tests/device/std_check.lua:23 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |

## package

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `package.loadlib` | có | có | có | Lua/compat/std.lua:341 → Lua/compat/std_proc.c:479 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: /khong/co.so: no such file | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `package.searchpath` | có | có | có | iOS/AutoBridge.c:6254 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối:   no file '/x/a/b.lua' | không | SOURCE-READY | cần bài kiểm gọi đúng |

## pasteboard

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pasteboard.clear` | có | có | có | Lua/handbook/handbook.lua:1329 → iOS/AutoBridge.c:2115 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `pasteboard.dump` | có | có | có | Lua/compat/system.lua:355 → Lua/compat/system.lua:353 | tests/device/system_check.lua:53 | iPhone đạt | không | UNVERIFIED |  |
| `pasteboard.read` | có | có | có | Lua/handbook/handbook.lua:1594 → iOS/AutoBridge.c:3124 | tests/handbook/device.lua:30; tests/device/api_check.lua:43 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `pasteboard.types` | có | có | có | Lua/compat/system.lua:354 → Lua/compat/system.lua:353 | tests/device/ax_check.lua:37 | iPhone đạt | không | TEST-PASS |  |
| `pasteboard.write` | có | có | có | Lua/handbook/handbook.lua:1593 → iOS/AutoBridge.c:3135 | tests/handbook/device.lua:30; tests/device/api_check.lua:43 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `pasteboard.write_items` | — | có NEW | có | Lua/handbook/handbook.lua:1333 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |

## path

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `path.bundle` | — | — | có | iOS/AutoBridge.c:6459 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.config` | — | — | có | iOS/AutoBridge.c:6465 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.data` | — | — | có | iOS/AutoBridge.c:6458 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.images` | — | — | có | iOS/AutoBridge.c:6463 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.join` | — | — | có | iOS/AutoBridge.c:6440 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.logs` | — | — | có | iOS/AutoBridge.c:6464 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.lua` | — | — | có | iOS/AutoBridge.c:6462 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.remap_legacy` | — | — | có | iOS/AutoBridge.c:6466 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `path.scripts` | — | — | có | iOS/AutoBridge.c:6461 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `path.sub` | — | — | có | iOS/AutoBridge.c:6460 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## permission

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `permission.is_granted` | — | — | có | iOS/AutoBridge.c:712 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `permission.kind` | — | — | có | iOS/AutoBridge.c:698 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `permission.list` | — | — | có | iOS/AutoBridge.c:719 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `permission.request` | — | — | có | iOS/AutoBridge.c:704 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `permission.status` | — | — | có | iOS/AutoBridge.c:692 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## plist

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `plist.data` | — | — | có | iOS/AutoBridge.c:5505 → iOS/AutoBridge.c:5504 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `plist.data_convert` | có | có | có | Lua/compat/std.lua:427 → Lua/compat/std.lua:417 | tests/compat/observed_spd.lua:22; tests/handbook (C); tests/handbook/file.lua:64 | PC đạt (3 bài) | không | TEST-PASS |  |
| `plist.date` | — | — | có | iOS/AutoBridge.c:5506 → iOS/AutoBridge.c:5504 | tests/compat/observed_spd.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `plist.decode` | — | — | có | iOS/AutoBridge.c:5750 → iOS/AutoBridge.c:5539 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.decode_binary` | — | — | có | iOS/AutoBridge.c:5693 | tests/compat/observed_spd.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `plist.dump` | có | có | có | Lua/compat/std.lua:427 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:70; tests/compat/observed_n4sys.lua:43; tests/compat/observed_spd.lua:10; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `plist.encode` | — | — | có | iOS/AutoBridge.c:5589 → iOS/AutoBridge.c:5548 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.encode_binary` | — | — | có | iOS/AutoBridge.c:5601 → iOS/AutoBridge.c:5533 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.is_wrapped` | — | — | có | iOS/AutoBridge.c:5511 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.load` | có | có | có | Lua/compat/std.lua:427 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:73; tests/compat/observed_n4sys.lua:43; tests/compat/observed_spd.lua:15; tests/compat/system_sysmisc.lua:6 | PC đạt (10 bài) | không | TEST-PASS |  |
| `plist.read` | có | có | có | Lua/compat/std.lua:427 → Lua/compat/std.lua:417 | tests/compat/observed_1223.lua:7; tests/handbook/file.lua:64; tests/handbook/origpath.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `plist.uid` | — | — | có | iOS/AutoBridge.c:5510 → iOS/AutoBridge.c:5504 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.wrap_tag` | — | — | có | iOS/AutoBridge.c:5512 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `plist.write` | có | có | có | Lua/compat/std.lua:23 → iOS/AutoBridge.c:5863 | tests/compat/observed_files.lua:70; tests/compat/system_root.lua:17; tests/handbook (C); tests/handbook/file.lua:65 | PC đạt (5 bài) | không | TEST-PASS |  |

## pos

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.angle_between` = `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.cmpMultiPosColor` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.cmp_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.compare_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.dbclick` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.distance_between` = `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.double_click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.gmatchUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.is` | có | có | có | Lua/compat/ts.c:61 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.isNotUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.isUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua; tests/device/ts_check.lua:44 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `pos.new` | có | có | có | Lua/compat/ts.c:51 | tests/compat/observed_cvn.lua:1061; tests/compat/ts_screen.lua; tests/compat/ts_values.lua; tests/device/ts_check.lua:44 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.polar_projection` = `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `pos.touchMoveTo` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `pos.touch_move_to` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:246 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | TEST-PASS |  |
| `pos.unpack` | có | có | có | Lua/compat/ts.c:62 | tests/compat/ts_values.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |

## profile

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `profile.clear` | có | có | có | Lua/compat/system.lua:392 | tests/compat/system.lua:49 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `profile.fetch` | có | có | có | Lua/compat/system.lua:384 → Lua/compat/system.lua:17 | tests/compat/system.lua:37; tests/device/system_check.lua:51 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED |  |
| `profile.filter` = `profile.list` | có | có | có | Lua/compat/system.lua:382 → Lua/compat/system.lua:21 | tests/compat/plain_system.lua:7; tests/compat/system.lua:49 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `profile.import` | có | có | có | Lua/compat/system.lua:385 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: The file “none.mobileconfig” couldn’t be opened because there is no such file. | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `profile.install` | có | có | có | Lua/compat/system.lua:385 → Lua/compat/system.lua:17 | tests/compat/system.lua:49 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `profile.list` | có | có | có | Lua/compat/system.lua:382 → Lua/compat/system.lua:21 | tests/compat/plain_system.lua:7; tests/compat/system.lua:49; tests/device/system_check.lua:51 | PC đạt (2 bài); iPhone đạt | không | MISMATCH | bản gốc trả một bảng cho mỗi hồ sơ, ở đây là chữ (docs/ORIGINAL-20261225.md “Khác và để nguyên”) |
| `profile.remove` | có | có | có | Lua/compat/system.lua:391 → Lua/compat/system.lua:17 | tests/compat/system.lua:37 | PC đạt (1 bài) | không | UNVERIFIED |  |

## screen

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `screen.capture2` = `screen.image` | có | có | có | iOS/AutoBridge.c:3883 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:59 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.capture3` | có | có | có | Lua/compat/image.lua:346 → Lua/compat/image.lua:345 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:59 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED |  |
| `screen.color` | — | — | có | iOS/AutoBridge.c:927 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.compile` | có | có | có | Lua/compat/image.lua:366 → Lua/handbook/handbook.lua:12 | tests/compat/observed_n4screen.lua:41; tests/device/screen_check.lua:23 | PC đạt (1 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.current_init_orien` = `screen.orientation` | có | có | có | iOS/AutoBridge.c:871 | tests/compat/matrix_act.lua:35; tests/compat/matrix_global.lua | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.find_color` | có | có | có | iOS/AutoBridge.c:1217 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:50 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.find_image` | có | có | có | Lua/compat/image.lua:351 → iOS/AutoBridge.c:4069 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:51 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.get_color` | có | có | có | iOS/AutoBridge.c:944 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:49 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.get_color_rgb` | có | có | có | iOS/AutoBridge.c:945 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | SOURCE-READY | cần bài kiểm gọi đúng |
| `screen.height` | có | có | có | iOS/AutoBridge.c:947 | tests/compat/matrix_global.lua | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.image` | có | có | có | iOS/AutoBridge.c:3883 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:19 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init` | có | có | có | iOS/AutoBridge.c:858 | tests/compat/observed_n4touch.lua:167; tests/compat/input.lua:62; tests/compat/matrix_global.lua; tests/compat/matrix_screen.lua; tests/device/image_check.lua:52 | PC đạt (5 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.init_home_on_bottom` | có | có | có | iOS/AutoBridge.c:859 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_left` | có | có | có | iOS/AutoBridge.c:861 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_right` | có | có | có | iOS/AutoBridge.c:860 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.init_home_on_top` | có | có | có | iOS/AutoBridge.c:862 | tests/handbook/regress61.lua:20 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_color` | có | có | có | iOS/AutoBridge.c:1216 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | SOURCE-READY | cần bài kiểm gọi đúng |
| `screen.is_colors` = `screen.is_color` | có | có | có | iOS/AutoBridge.c:1216 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:49 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_keeped` = `screen.is_kept` | có | có | có | iOS/AutoBridge.c:886 | tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.is_kept` | có | có | có | iOS/AutoBridge.c:886 | tests/compat/matrix_global.lua; tests/handbook (C); tests/device/image_check.lua:49 | PC đạt (2 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED |  |
| `screen.is_window_surface_fallback` | có | có | có | Lua/compat/image.lua:347 | tests/compat/matrix_global.lua | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.keep` | có | có | có | iOS/AutoBridge.c:864 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:48 | PC: từ chối: screen.keep: chụp màn hình chưa khả dụng (cần quyền); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.logical` | — | — | có | iOS/AutoBridge.c:918 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.ocr` | — | — | có | iOS/AutoBridge.c:1218 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.ocr_detail` | — | — | có | iOS/HostExtras.h:105 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.ocr_text` | có | có | có | Lua/handbook/handbook.lua:1441 → Lua/handbook/handbook.lua:12 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/api_check.lua:28 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.orientation` | có | có | có | iOS/AutoBridge.c:871 | tests/compat/matrix_act.lua:35; tests/compat/matrix_global.lua | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.rotate` | có | có | có | iOS/AutoBridge.c:872 | tests/compat/matrix_act.lua:35 | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.rotate_xy` | có | có | có | iOS/AutoBridge.c:889 | tests/compat/matrix_screen.lua; tests/handbook (C); tests/device/image_check.lua:52 | PC đạt (2 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.scale_factor` | có | có | có | Lua/compat/std.lua:408 → iOS/AutoBridge.c:914 | tests/compat/observed_spd.lua:37; tests/compat/system_cy.lua:4; tests/device/ax_check.lua:6 | PC đạt (2 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.set_dev_size` | có | có | có | iOS/AutoBridge.c:879 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/screen_check.lua:22 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED |  |
| `screen.set_scale` | có | có | có | iOS/AutoBridge.c:873 | tests/compat/observed_n4screen.lua:84; tests/compat/observed_n4touch.lua:174; tests/device/screen_check.lua:19 | PC đạt (2 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.size` | có | có | có | iOS/AutoBridge.c:908 | tests/compat/matrix_global.lua; tests/handbook/regress61.lua:20; tests/device/api_check.lua:18 | PC đạt (2 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.snapshot` | — | — | có | iOS/AutoBridge.c:922 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.surfbytes` | có | có | có | Lua/compat/image.lua:348 → Lua/compat/image.lua:345 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/image_check.lua:53 | PC: chỉ kiểm lỗi; iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | UNVERIFIED |  |
| `screen.tap_color` | — | — | có | iOS/AutoBridge.c:5950 → iOS/AutoBridge.c:5945 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.unkeep` | có | có | có | iOS/AutoBridge.c:863 | tests/compat/matrix_global.lua; tests/device/api_check.lua:29 | PC đạt (1 bài); iPhone đạt | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | FULL-VERIFIED |  |
| `screen.unrotate_xy` | có | có | có | Lua/compat/image.lua:359 → Lua/compat/image.lua:8 | tests/compat/matrix_screen.lua; tests/handbook (C) | PC đạt (2 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |
| `screen.wait_color` | — | — | có | iOS/AutoBridge.c:5946 → iOS/AutoBridge.c:5945 |  |  | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `screen.width` | có | có | có | iOS/AutoBridge.c:946 | tests/compat/matrix_global.lua | PC đạt (1 bài) | ứng dụng khác ở trước: quyền chụp màn hình riêng của hệ thống hoặc ReplayKit | TEST-PASS |  |

## simple_http

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `simple_http.get` | có | có | có | Lua/compat/net.lua:90 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `simple_http.post` | có | có | có | Lua/compat/net.lua:90 → Lua/compat/net.lua:77 | tests/compat_net/http.lua:40 | PC đạt (1 bài) | không | UNVERIFIED |  |

## string

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `string.aes128` | có | có | có | Lua/compat/std.lua:67 → Lua/compat/std.c:104 | tests/compat/observed_cbase.lua:53; tests/device/std_check.lua:16 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.aes128_decrypt` | có | có | có | iOS/AutoBridge.c:1787 | tests/compat/observed_cbase.lua:51; tests/device/std_check.lua:16 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.aes128_encrypt` | có | có | có | iOS/AutoBridge.c:1786 | tests/compat/observed_cbase.lua:51; tests/device/std_check.lua:16 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.atrim` | có | có | có | Lua/compat/std.c:21 | tests/compat/observed_cbase.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.base64` | có | có | có | Lua/compat/std.lua:66 → iOS/AutoBridge.c:6000 | tests/compat/observed_cbase.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.base64_decode` | có | có | có | Lua/compat/std.lua:65 → iOS/AutoBridge.c:6000 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.base64_encode` | có | có | có | Lua/compat/std.lua:65 → iOS/AutoBridge.c:5999 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.byte` | có | có | có | Lua/lstrlib.c:177 | tests/compat/image_observed.lua:21; tests/compat/observed_behav3.lua:4; tests/compat/observed_cbase.lua:4; tests/compat/observed_cs.lua:430 | PC đạt (33 bài) | không | TEST-PASS |  |
| `string.capitalize` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6015 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.char` | có | có | có | Lua/lstrlib.c:195 | tests/compat/observed_cbase.lua:56; tests/compat/observed_cs.lua:401; tests/compat/observed_cv_hog.lua:7; tests/compat/observed_cv_obj.lua:108 | PC đạt (18 bài) | không | TEST-PASS |  |
| `string.compare_version` | có | có | có | Lua/compat/std.lua:75 → iOS/AutoBridge.c:5871 | tests/handbook/text.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.contains` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6003 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.count` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6019 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.crc32` | có | có | có | Lua/compat/std_libs.c:126 | tests/compat/std_new.lua:10; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `string.decode_uri` | có | có | có | Lua/compat/std.lua:96 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.decode_uri_component` | có | có | có | Lua/compat/std.lua:96 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.deflate` | có | có | có | Lua/compat/std_libs.c:87 | tests/compat/observed_cbase.lua:55; tests/compat/std_new.lua:9; tests/device/std_check.lua:18 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.dump` | có | có | có | Lua/lstrlib.c:235 | tests/compat/observed_cy.lua:42; tests/compat/lua53_chunks.lua:26; tests/compat/std_new.lua:60; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.encode_uri` | có | có | có | Lua/compat/std.lua:95 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:36; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.encode_uri_component` | có | có | có | Lua/compat/std.lua:95 → iOS/AutoBridge.c:6049 | tests/compat/observed_spd.lua:36; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.ends` | — | — | có | Lua/compat/std.lua:93 → Lua/compat/std.lua:43 | tests/handbook/text.lua:4 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `string.ends_with` = `string.ends` | có | có | có | Lua/compat/std.lua:92 → Lua/compat/std.lua:43 | tests/handbook/text.lua:4 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.explode` | — | — | có | Lua/compat/std.lua:58 → Lua/compat/std.c:28 | tests/handbook/regress61.lua:34 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `string.find` | có | có | có | Lua/lstrlib.c:745 | tests/compat/observed_1223.lua:5; tests/compat/observed_backends.lua:35; tests/compat/observed_behav1225.lua:40; tests/compat/observed_behav3.lua | PC đạt (90 bài) | không | TEST-PASS |  |
| `string.format` | có | có | có | Lua/lstrlib.c:1137 | tests/compat/image_observed.lua:11; tests/compat/observed_behav1225.lua:12; tests/compat/observed_behav2.lua:4; tests/compat/observed_behav3.lua:2667 | PC đạt (105 bài) | không | TEST-PASS |  |
| `string.from_gbk` = `string.fromgbk` | có | có | có | iOS/AutoBridge.c:1790 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `string.from_hex` = `string.fromhex` | có | có | có | Lua/compat/std.c:39 | tests/compat/observed_cbase.lua:50; tests/handbook/regress57.lua:45; tests/handbook/text.lua:7 | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.fromgbk` | có | có | có | iOS/AutoBridge.c:1790 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/std_check.lua:17 | PC: từ chối: string.from_gbk: chỉ có trên iOS (CoreFoundation GB18030); iPhone đạt | không | UNVERIFIED |  |
| `string.fromhex` | có | có | có | Lua/compat/std.c:39 | tests/compat/observed_cbase.lua:50; tests/handbook/regress57.lua:45; tests/handbook/text.lua:7 | PC đạt (3 bài) | không | TEST-PASS |  |
| `string.gmatch` | có | có | có | Lua/lstrlib.c:788 | tests/compat/image_observed.lua:712; tests/compat/observed_behav2.lua:19; tests/compat/observed_behav3.lua; tests/compat/observed_behav3_dict.lua:20 | PC đạt (55 bài) | không | TEST-PASS |  |
| `string.gsub` | có | có | có | Lua/lstrlib.c:876 | tests/compat/image_observed.lua:11; tests/compat/observed_1223.lua:11; tests/compat/observed_backends.lua:4; tests/compat/observed_behav1225.lua:21 | PC đạt (89 bài) | không | TEST-PASS |  |
| `string.hmac_sha1` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:6125 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.hmac_sha1b` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:2560 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.hmac_sha256` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:6125 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.hmac_sha256b` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:2560 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.inflate` | có | có | có | Lua/compat/std_libs.c:104 | tests/compat/observed_cbase.lua:55; tests/compat/std_new.lua:9; tests/device/std_check.lua:18 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.join` | — | — | có | iOS/AutoBridge.c:6017 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.len` | có | có | có | Lua/lstrlib.c:55 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.lines` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6035 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.lower` | có | có | có | Lua/lstrlib.c:124 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/compat/vpn.lua:19; tests/compat_net/matrix_libs.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `string.lpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.ltrim` | có | có | có | Lua/compat/std.c:19 | tests/compat/observed_cbase.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.lzma` | có | có | có | Lua/compat/std_libs.c:184 | tests/compat/std_new.lua:10; tests/handbook (C); tests/device/std_check.lua:18 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `string.match` | có | có | có | Lua/lstrlib.c:750 | tests/compat/observed_1223.lua:8; tests/compat/observed_behav1225.lua:7; tests/compat/observed_behav2.lua:20; tests/compat/observed_behav3.lua | PC đạt (80 bài) | không | TEST-PASS |  |
| `string.md5` = `md5String` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2658 | tests/compat/observed_cvn.lua:9; tests/compat/observed_spd.lua:29; tests/compat/ts_values.lua; tests/compat_net/lcurl.lua:6 | PC đạt (8 bài) | không | TEST-PASS |  |
| `string.md5b` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:2560 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.pack` | có | có | có | Lua/lstrlib.c:1447 | tests/compat/observed_cv_brisk.lua:14; tests/compat/observed_cv_feat.lua:102; tests/compat/observed_cv_feat2.lua:98; tests/compat/observed_cv_more.lua:36 | PC đạt (17 bài) | không | TEST-PASS |  |
| `string.packsize` | có | có | có | Lua/lstrlib.c:1546 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.pad_end` = `string.rpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `string.pad_left` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6030 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.pad_right` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6033 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.pad_start` = `string.lpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `string.qr_encode` = `utils.qr_encode` | có | có | có | Lua/compat/std.lua:69 → iOS/AutoBridge.c:5306 | tests/handbook (C); tests/handbook/regress60.lua:8; tests/device/std_check.lua:17 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `string.random` | có | có | có | Lua/compat/std.lua:98 → Lua/compat/std.lua:43 | tests/compat/observed_cbase.lua:10; tests/handbook/text.lua:8 | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.rep` | có | có | có | Lua/lstrlib.c:150 | tests/compat/image_observed.lua:118; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cs.lua:594 | PC đạt (49 bài) | không | TEST-PASS |  |
| `string.replace` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6022 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.reverse` | có | có | có | Lua/lstrlib.c:112 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.rpad` | có | có | có | Lua/compat/std.lua:90 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.rtrim` | có | có | có | Lua/compat/std.c:20 | tests/handbook/regress61.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sha1` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2713 | tests/handbook/file.lua:10; tests/handbook/text.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.sha1b` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:2560 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sha256` | có | có | có | Lua/compat/std.lua:76 → iOS/AutoBridge.c:2754 | tests/compat/observed_backends.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sha256b` | có | có | có | Lua/compat/std.c:104 → iOS/AutoBridge.c:2560 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.split` | có | có | có | Lua/compat/std.c:28 | tests/handbook (C); tests/handbook/regress61.lua:34 | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.starts` | — | — | có | Lua/compat/std.lua:93 → Lua/compat/std.lua:43 | tests/handbook/text.lua:3 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `string.starts_with` = `string.starts` | có | có | có | Lua/compat/std.lua:91 → Lua/compat/std.lua:43 | tests/handbook/text.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.strip_utf8_bom` | có | có | có | Lua/compat/std.lua:94 → Lua/compat/std.lua:43 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `string.sub` | có | có | có | Lua/lstrlib.c:100 | tests/compat/image_observed.lua:21; tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua:22; tests/compat/observed_cs.lua:534 | PC đạt (65 bài) | không | TEST-PASS |  |
| `string.title` | — | — | có | Lua/compat/AutoBridge.c:6044 → iOS/AutoBridge.c:6016 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `string.to_hex` = `string.tohex` | có | có | có | Lua/compat/std.c:45 | tests/compat/observed_cbase.lua:102; tests/compat/observed_spd.lua:13; tests/compat/std_rsa.lua:19; tests/handbook/text.lua:5 | PC đạt (4 bài) | không | TEST-PASS |  |
| `string.tohex` | có | có | có | Lua/compat/std.c:45 | tests/compat/observed_cbase.lua:102; tests/compat/observed_spd.lua:13; tests/compat/std_rsa.lua:19; tests/handbook/text.lua:5; tests/device/std_check.lua:16 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `string.trim` | có | có | có | Lua/compat/std.c:18 | tests/compat/observed_cbase.lua:49; tests/handbook/regress61.lua:34 | PC đạt (2 bài) | không | TEST-PASS |  |
| `string.unlzma` | có | có | có | Lua/compat/std_libs.c:185 | tests/compat/std_new.lua:9; tests/handbook (C); tests/device/std_check.lua:18 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `string.unpack` | có | có | có | Lua/lstrlib.c:1600 | tests/compat/observed_cv_brisk.lua:14; tests/compat/observed_cv_feat.lua:102; tests/compat/observed_cv_feat2.lua:98; tests/compat/observed_cv_hog.lua:12 | PC đạt (10 bài) | không | TEST-PASS |  |
| `string.upper` | có | có | có | Lua/lstrlib.c:137 | tests/compat/observed_cbase.lua:81; tests/compat/observed_uielem.lua:121; tests/compat/matrix_modules.lua; tests/compat_net/http.lua:15 | PC đạt (8 bài) | không | TEST-PASS |  |

## sys

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:284 → Lua/compat/system.lua:17 | tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16; tests/handbook/system.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.alert` | có | có | có | Lua/compat/system.lua:461 → Lua/handbook/handbook.lua:12 | tests/compat/observed_n6page.lua:4; tests/handbook (C); tests/handbook/device.lua:19; tests/device/api_check.lua:41 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.assistive_touch` | — | có NEW | có | Lua/compat/system.lua:207 → Lua/compat/system.lua:209 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.autolock_time` | — | có NEW | có | Lua/compat/system.lua:217 → Lua/compat/system.lua:36 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.autolock_time: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `sys.available_memory` | có | có | có | Lua/handbook/handbook.lua:677 → iOS/AutoBridge.c:1941 | tests/handbook/device.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.cfversion` | có | có | có | iOS/AutoBridge.c:1291 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.chmod` | có | có | có | Lua/compat/system.lua:476 → iOS/AutoBridge.c:2026 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_rights.lua:25; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.chown` | có | có | có | Lua/compat/system.lua:476 → iOS/AutoBridge.c:2021 | tests/compat/observed_rights.lua:32; tests/handbook/regress61.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.clear_dir` | có | có | có | Lua/handbook/handbook.lua:341 → iOS/AutoBridge.c:6224 | tests/handbook (C); tests/handbook/file.lua:66 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.clock` | — | — | có | iOS/AutoBridge.c:1307 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.ctlbyname` | có | có | có | iOS/AutoBridge.c:7487 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.ctlbyname(hw.nosuchname): chỉ có trên iOS | không | MISMATCH | tên không có: bản gốc ném “not enough memory”, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md dòng 1385) |
| `sys.dismiss_alerts` | có | có | có | Lua/compat/system.lua:309 → iOS/AutoBridge.c:1251 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/input_check.lua:68 | PC: từ chối: sys.dismiss_alerts: chỉ có trên iOS, hoặc hệ thống từ chối; iPhone đạt | không | UNVERIFIED |  |
| `sys.dlopen` | có | có | có | Lua/compat/system.lua:479 → Lua/compat/std_proc.c:554 | tests/handbook (C); tests/device/std_check.lua:32 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.free_disk_space` | có | có | có | Lua/compat/system.lua:289 → Lua/compat/system.lua:13 | tests/compat/system.lua:35; tests/handbook/device.lua:14 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.getegid` | có | có | có | Lua/compat/std.lua:305 → Lua/compat/std_proc.c:448 | tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `sys.geteuid` | có | có | có | Lua/compat/std_proc.c:445 | tests/compat/observed_1223.lua:8; tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.getgid` | có | có | có | Lua/compat/std.lua:305 → Lua/compat/std_proc.c:447 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `sys.getpgid` | có | có | có | Lua/compat/std_proc.c:449 | tests/compat/observed_n4sys.lua:39; tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.getpid` | có | có | có | iOS/AutoBridge.c:1960 | tests/compat/shell_mv_volumes.lua:5; tests/compat/std_new.lua:74; tests/compat/ts_actions.lua:128; tests/extlibs/unix.lua:32; tests/device/ax_check.lua:59 | PC đạt (6 bài); iPhone đạt | không | UNVERIFIED |  |
| `sys.getppid` | có | có | có | iOS/AutoBridge.c:1961 | tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `sys.getuid` | có | có | có | Lua/compat/std_proc.c:446 | tests/compat/observed_1223.lua:8; tests/compat/observed_cbase.lua:103; tests/compat/std_new.lua:36; tests/handbook (C); tests/device/root_check.lua:17 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.halt` | có | có | có | Lua/compat/system.lua:295 → Lua/compat/system.lua:294 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.halt: reboot3: no | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `sys.hide_keyboard` | có | có | có | Lua/compat/system.lua:316 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `sys.input_box` | có | có | có | Lua/handbook/handbook.lua:1576 → Lua/handbook/handbook.lua:1536 | tests/compat/observed_n6page.lua:4; tests/handbook (C); tests/handbook/device.lua:20; tests/device/input_check.lua:137 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.input_text` | có | có | có | Lua/compat/system.lua:459 → Lua/handbook/handbook.lua:12 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ax_check.lua:39 | PC: chỉ kiểm lỗi; iPhone đạt | không | TEST-PASS |  |
| `sys.interface_language` | — | có NEW | có | Lua/compat/system_net.lua:350 | tests/compat/observed_netobj.lua:10; tests/compat/observed_new1225.lua:21; tests/compat/observed_sysmods.lua:92; tests/compat/system.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.kill` | có | có | có | Lua/compat/system.lua:476 → Lua/compat/system.lua:473 | tests/handbook/system.lua:9; tests/device/root_check.lua:66 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.killall` | có | có | có | Lua/compat/system.lua:479 → Lua/compat/system.lua:473 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.killall_except_self` | có | có | có | Lua/compat/std.lua:394 → Lua/compat/std.lua:355 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.language` | có | có | có | iOS/AutoBridge.c:3801 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.lchmod` | có | có | có | Lua/compat/system.lua:476 → iOS/AutoBridge.c:2042 | tests/compat/observed_rights.lua:37; tests/handbook (C); tests/handbook/origpath.lua:10; tests/handbook/regress61.lua:11; tests/device/root_check.lua:22 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.lchmod_r` | có | có | có | Lua/compat/system.lua:477 → Lua/compat/system.lua:473 | tests/compat/observed_noexec.lua:98; tests/compat/observed_rights.lua:10; tests/handbook (C); tests/handbook/device.lua:34; tests/device/root_check.lua:45 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.lchown` | có | có | có | Lua/compat/system.lua:476 → iOS/AutoBridge.c:2030 | tests/compat/observed_rights.lua:32; tests/handbook (C); tests/device/root_check.lua:22 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.lchown_r` | có | có | có | Lua/compat/system.lua:477 → Lua/compat/system.lua:473 | tests/compat/observed_rights.lua:29; tests/handbook (C); tests/handbook/device.lua:35; tests/device/root_check.lua:45 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.lchownmod_r` | có | có | có | Lua/compat/system.lua:477 → Lua/compat/system.lua:473 | tests/compat/observed_rights.lua:40; tests/handbook (C); tests/handbook/device.lua:35 | PC đạt (3 bài) | không | TEST-PASS |  |
| `sys.local_ip` | — | — | có | iOS/AutoBridge.c:2078 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.location_services` | — | có NEW | có | Lua/handbook/handbook.lua:733 → iOS/AutoBridge.c:7466 | tests/handbook/device.lua:16; tests/device/system_check.lua:30 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.log` | có | có | có | Lua/handbook/handbook.lua:134 → iOS/AutoBridge.c:1273 | tests/compat/observed_files.lua:76; tests/compat/observed_jsgap.lua:54; tests/compat/observed_line_errors.lua:7; tests/compat/observed_n4sys.lua:49; tests/device/api_check.lua:7 | PC đạt (56 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.lstat` | — | — | có | iOS/AutoBridge.c:2001 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.memory_info` | có | có | có | Lua/compat/system.lua:288 | tests/handbook/device.lua:14; tests/device/system_check.lua:30 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.mgcopyanswer` = `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:285 → Lua/compat/system.lua:284 | tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16; tests/handbook/system.lua:10; tests/device/api_check.lua:16 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.mkdir_p` | có | có | có | Lua/handbook/handbook.lua:244 → Lua/handbook/handbook.lua:12 | tests/compat/observed_spd.lua:24; tests/handbook (C); tests/handbook/origpath.lua:6; tests/handbook/regress61.lua:29 | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.mode_to_permstr` | có | có | có | Lua/compat/std.c:54 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.msleep` | có | có | có | Lua/handbook/handbook.lua:516 → iOS/AutoBridge.c:1251 | tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:111; tests/compat/observed_jsurl.lua:146; tests/compat/observed_n4touch.lua:170; tests/device/api_check.lua:20 | PC đạt (38 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.mtime` | có | có | có | iOS/AutoBridge.c:1927 | tests/compat/observed_n4touch.lua:163; tests/compat/observed_n6page.lua:4; tests/compat/input.lua:6; tests/compat/jsnet_formdata.lua:11; tests/device/api_check.lua:35 | PC đạt (20 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.net_time` | có | có | có | Lua/handbook/handbook.lua:684 → Lua/handbook/handbook.lua:12 | tests/handbook/device.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.nohup` | có | có | có | Lua/compat/std.lua:310 → Lua/compat/std_proc.c:349 | tests/compat/std_new.lua:41; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.osversion` | — | — | có | iOS/AutoBridge.c:3803 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.parse_http_date` | — | — | có | iOS/AutoBridge.c:6180 → iOS/AutoBridge.c:6177 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.permstr_to_mode` | có | có | có | Lua/compat/std.c:62 | tests/compat/observed_n4sys.lua:48; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:300 → Lua/compat/system.lua:302 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.port` | có | có | có | Lua/compat/std.lua:318 | tests/compat/system.lua:35; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.realpath` | có | có | có | iOS/AutoBridge.c:1962 | tests/compat/observed_noexec.lua:29; tests/compat/std_new.lua:31; tests/compat/system_root.lua:25; tests/handbook (C); tests/device/root_check.lua:42 | PC đạt (5 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.reboot` | có | có | có | Lua/compat/system.lua:296 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.reboot: reboot3: no | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `sys.reduce_motion` | — | có NEW | có | Lua/compat/system.lua:207 → Lua/compat/system.lua:209 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:180 → Lua/compat/system.lua:209 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.remove_all_xattrs` | có | có | có | Lua/compat/system.lua:478 → Lua/compat/std_proc.c:497 | tests/compat/std_new.lua:37; tests/handbook (C); tests/device/std_check.lua:23 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED |  |
| `sys.respring` | — | có NEW | có | Lua/compat/system_net.lua:209 | tests/compat/system_sysmods.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.rm_rf` | có | có | có | Lua/compat/std.lua:313 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.rnd` | có | có | có | Lua/handbook/handbook.lua:683 → iOS/AutoBridge.c:7456 | tests/handbook/device.lua:15; tests/handbook/shapes.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `sys.runtime_ports` | — | có NEW | có | Lua/compat/system.lua:435 → Lua/compat/system.lua:434 | tests/compat/observed_new1225.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.set_assistive_touch` | — | có NEW | có | Lua/compat/system.lua:210 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.set_autolock_time` | — | có NEW | có | Lua/compat/system.lua:218 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.set_language` | có | có | có | Lua/compat/system.lua:307 → Lua/compat/system.lua:306 | tests/compat/system.lua:48 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `sys.set_locale` | có | có | có | Lua/compat/system.lua:307 → Lua/compat/system.lua:306 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.set_locale: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `sys.set_location_services` | — | có NEW | có | Lua/compat/system.lua:297 → Lua/compat/system.lua:13 | tests/compat/system.lua:48; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.set_personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:303 → Lua/compat/system.lua:13 | tests/compat/system_hb.lua:7 | PC đạt (1 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.set_reduce_motion` | — | có NEW | có | Lua/compat/system.lua:210 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.set_reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:210 → Lua/compat/system.lua:13 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.set_user_tracking` | — | có NEW | có | Lua/compat/system.lua:303 → Lua/compat/system.lua:13 | tests/compat/system_hb.lua:6 | PC đạt (1 bài) | không | UNVERIFIED | câu lỗi đối số chưa hỏi (docs/ORIGINAL-20261225.md dòng 398) |
| `sys.setegid` | có | có | có | Lua/compat/std_proc.c:453 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.seteuid` | có | có | có | Lua/compat/std_proc.c:451 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.setgid` | có | có | có | Lua/compat/std_proc.c:452 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.setpgid` | có | có | có | Lua/compat/std_proc.c:454 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.setuid` | có | có | có | Lua/compat/std_proc.c:450 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `sys.signal` | có | có | có | Lua/compat/std.lua:309 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.sleep` | có | có | có | Lua/handbook/handbook.lua:643 → Lua/handbook/handbook.lua:468 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `sys.stat` | — | — | có | iOS/AutoBridge.c:2000 | tests/handbook/origpath.lua:10 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `sys.statvfs` | — | — | có | iOS/AutoBridge.c:2003 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.task` | có | có | có | Lua/compat/std.lua:391 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:25; tests/handbook (C); tests/device/std_check.lua:29 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.task0` | có | có | có | Lua/compat/std.lua:391 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:80; tests/handbook (C) | PC đạt (2 bài) | không | UNVERIFIED |  |
| `sys.tick` | — | — | có | iOS/AutoBridge.c:1295 | tests/compat/std_new.lua:42; tests/compat_net/lcurl_own.lua:7; tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:51; tests/device/ax_check.lua:50 | PC đạt (8 bài); iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `sys.time` | có | có | có | Lua/compat/std.lua:308 → Lua/compat/std_proc.c:543 | tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua:13; tests/compat/observed_behav3_dict.lua:13; tests/compat/observed_dc.lua; tests/device/std_check.lua:34 | PC đạt (7 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.time_of_day` | có | có | có | Lua/compat/std_proc.c:543 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.times` | — | — | có | iOS/AutoBridge.c:2060 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.toast` | có | có | có | Lua/compat/system.lua:460 → iOS/AutoBridge.c:1280 | tests/compat/system_hb.lua:12; tests/handbook/device.lua:17; tests/device/api_check.lua:42 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `sys.total_memory` | — | — | có | Lua/handbook/handbook.lua:678 → iOS/AutoBridge.c:1946 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `sys.user_tracking` | — | có NEW | có | Lua/compat/system.lua:300 → Lua/compat/system.lua:302 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.utsname` | — | — | có | iOS/AutoBridge.c:1968 | tests/compat/std_more.lua:54; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `sys.version` | có | có | có | Lua/compat/std.lua:365 → iOS/AutoBridge.c:3803 | tests/compat/observed_spd.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `sys.xtversion` | có | có | có | Lua/compat/system.lua:463 | tests/compat/observed_1223.lua:8; tests/compat/observed_sysmods.lua:10; tests/compat/system_hb.lua:14; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `sys.zeversion` = `sys.xtversion` | có | có | có | Lua/compat/system.lua:463 | tests/compat/observed_1223.lua:8; tests/compat/observed_sysmods.lua:10; tests/compat/system_hb.lua:14; tests/handbook (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## table

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `table.clone` | — | — | có | iOS/AutoBridge.c:5982 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.concat` | có | có | có | Lua/ltablib.c:156 | tests/compat/image_observed.lua:110; tests/compat/observed_backends.lua:18; tests/compat/observed_behav1225.lua:8; tests/compat/observed_behav2.lua:10; tests/device/api_check.lua:7 | PC đạt (124 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `table.contains` | — | — | có | iOS/AutoBridge.c:5976 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.deep_copy` | có | có | có | Lua/handbook/handbook.lua:47 → Lua/handbook/handbook.lua:12 | tests/compat/observed_dc.lua:17; tests/handbook (C); tests/handbook/regress60.lua:33; tests/handbook/text.lua:36 | PC đạt (4 bài) | không | TEST-PASS |  |
| `table.deep_dump` | có | có | có | Lua/handbook/handbook.lua:113 → Lua/handbook/handbook.lua:109 | tests/compat/observed_1223.lua:11; tests/compat/observed_cbase.lua:62; tests/handbook (C); tests/handbook/text.lua:31 | PC đạt (4 bài) | không | TEST-PASS |  |
| `table.deep_print` | có | có | có | Lua/handbook/handbook.lua:132 → Lua/handbook/handbook.lua:109 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `table.insert` | có | có | có | Lua/ltablib.c:61 | tests/compat/observed_n4screen.lua:20; tests/compat/std_new.lua:63; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `table.is_empty` | — | — | có | iOS/AutoBridge.c:5975 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.keys` | — | — | có | iOS/AutoBridge.c:5971 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.load_string` | có | có | có | Lua/handbook/handbook.lua:139 → Lua/handbook/handbook.lua:12 | tests/compat/observed_1223.lua:13; tests/compat/observed_cbase.lua:60; tests/compat/observed_uin.lua:38; tests/compat/std_new.lua:67 | PC đạt (6 bài) | không | TEST-PASS |  |
| `table.merge` | — | — | có | iOS/AutoBridge.c:5977 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.move` | có | có | có | Lua/ltablib.c:115 | tests/compat/observed_yoloprof.lua:4 | PC đạt (1 bài) | không | TEST-PASS |  |
| `table.pack` | có | có | có | Lua/ltablib.c:181 | tests/compat/image_observed.lua:120; tests/compat/observed_behav1225.lua:8; tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua:13; tests/device/api_check.lua:6 | PC đạt (45 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `table.remove` | có | có | có | Lua/ltablib.c:91 | tests/compat/observed_cy.lua:27; tests/compat/std_new.lua:63; tests/compat_net/matrix_ssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `table.show` | — | — | có | iOS/AutoBridge.c:6065 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.size` | — | — | có | iOS/AutoBridge.c:5974 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `table.sort` | có | có | có | Lua/ltablib.c:345 | tests/compat/image_observed.lua:13; tests/compat/observed_backends.lua:5; tests/compat/observed_behav1225.lua:9; tests/compat/observed_behav2.lua:8; tests/device/ax_check.lua:11 | PC đạt (73 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `table.unpack` = `unpack` | có | có | có | Lua/ltablib.c:194 | tests/compat/image_observed.lua:90; tests/compat/observed_cs.lua:254; tests/compat/observed_cvn.lua:1197; tests/compat/observed_cy.lua:33; tests/device/api_check.lua:6 | PC đạt (27 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `table.values` | — | — | có | iOS/AutoBridge.c:5973 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## thread

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `thread.center_loop_set` | có | có | có | Lua/handbook/handbook.lua:628 → Lua/handbook/handbook.lua:615 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `thread.close` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.create` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.current_id` | có | có | có | Lua/handbook/handbook.lua:535 | tests/compat/observed_1223.lua:3; tests/compat/observed_uin.lua:50; tests/handbook (C); tests/handbook/thread.lua:16 | PC đạt (4 bài) | không | TEST-PASS |  |
| `thread.disable` | có | có | có | Lua/handbook/handbook.lua:618 → Lua/handbook/handbook.lua:471 | tests/compat/observed_uin.lua:63 | PC đạt (1 bài) | không | TEST-PASS |  |
| `thread.disabled` | có | có | có | Lua/handbook/handbook.lua:619 | tests/compat/observed_uin.lua:63; tests/compat/std_new.lua:71 | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.dispatch` | có | có | có | Lua/handbook/handbook.lua:542 → Lua/handbook/handbook.lua:541 | tests/compat/observed_1223.lua:4; tests/compat/observed_n6page.lua:4; tests/compat/observed_uin.lua:56; tests/compat/hb_input.lua:22; tests/device/input_check.lua:73 | PC đạt (17 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `thread.emit` | — | — | có | Lua/handbook/handbook.lua:585 → Lua/handbook/handbook.lua:469 | tests/handbook/regress60.lua:26 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `thread.exit` | có | có | có | Lua/handbook/handbook.lua:554 → Lua/handbook/handbook.lua:541 | tests/run-automation.sh | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | UNVERIFIED |  |
| `thread.isyieldable` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.kill` | có | có | có | Lua/handbook/handbook.lua:548 → Lua/handbook/handbook.lua:541 | tests/compat/observed_n6page.lua:4; tests/compat/observed_uin.lua:51; tests/handbook (C); tests/handbook/regress56.lua:58 | PC đạt (5 bài) | không | TEST-PASS |  |
| `thread.msleep` | có | có | có | Lua/compat/std.lua:402 → iOS/AutoBridge.c:1251 | tests/compat/observed_behav1225.lua:76 | PC đạt (1 bài) | không | TEST-PASS |  |
| `thread.notify` | có | có | có | Lua/handbook/handbook.lua:629 | tests/compat/observed_uin.lua:64; tests/compat/std_new.lua:70; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `thread.pump` | — | — | có | Lua/handbook/handbook.lua:613 → Lua/handbook/handbook.lua:505 | tests/handbook/regress56.lua:58 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `thread.register_event` | có | có | có | Lua/handbook/handbook.lua:569 → Lua/handbook/handbook.lua:541 | tests/compat/input.lua:83; tests/handbook (C); tests/handbook/regress60.lua:24; tests/handbook/thread.lua:23; tests/device/input_check.lua:100 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `thread.resume` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.run` | — | — | có | Lua/handbook/handbook.lua:546 → Lua/handbook/handbook.lua:541 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.run_loop` | — | — | có | Lua/handbook/handbook.lua:630 → iOS/AutoBridge.c:7455 | tests/handbook/regress56.lua:56; tests/handbook/thread.lua:33 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `thread.running` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.set_block` | có | có | có | Lua/handbook/handbook.lua:621 → Lua/handbook/handbook.lua:541 | tests/handbook (C) | PC đạt (1 bài) | không | UNVERIFIED |  |
| `thread.set_daemon` | có | có | có | Lua/handbook/handbook.lua:624 → Lua/handbook/handbook.lua:541 | tests/compat/observed_uin.lua:51; tests/compat/std_new.lua:71; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `thread.set_no_block` | có | có | có | Lua/handbook/handbook.lua:622 → Lua/handbook/handbook.lua:541 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `thread.set_strict_sleep` | có | có | có | Lua/handbook/handbook.lua:623 → Lua/handbook/handbook.lua:541 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `thread.sleep` | có | có | có | Lua/compat/std.lua:402 → Lua/compat/std.lua:400 | tests/compat/observed_behav1225.lua:76; tests/compat/std_new.lua:70; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `thread.start` | — | — | có | iOS/AutoBridge.c:6087 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.status` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.timer_start` | có | có | có | Lua/handbook/handbook.lua:595 → iOS/AutoBridge.c:7455 | tests/compat/observed_uin.lua:50; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `thread.timer_stop` = `timer.cancel` | có | có | có | Lua/handbook/handbook.lua:603 → iOS/AutoBridge.c:7455 | tests/compat/observed_uin.lua:52; tests/handbook (C); tests/handbook/thread.lua:33 | PC đạt (3 bài) | không | TEST-PASS |  |
| `thread.unregister_event` | có | có | có | Lua/handbook/handbook.lua:578 → Lua/handbook/handbook.lua:541 | tests/compat/observed_uin.lua:61; tests/compat/input.lua:83; tests/handbook (C); tests/handbook/thread.lua:13; tests/device/input_check.lua:100 | PC đạt (4 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `thread.wait` | có | có | có | Lua/handbook/handbook.lua:555 → iOS/AutoBridge.c:7455 | tests/compat/observed_1223.lua:4; tests/compat/observed_uin.lua:50; tests/compat/std_new.lua:70; tests/compat_net/many.lua:8 | PC đạt (10 bài) | không | TEST-PASS |  |
| `thread.wrap` | — | — | có | Lua/compat/AutoBridge.c:6085 → iOS/AutoBridge.c:6085 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `thread.yield` | có | có | có | Lua/handbook/handbook.lua:607 → iOS/AutoBridge.c:7505 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |

## timer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `timer.after` | — | — | có | Lua/handbook/handbook.lua:636 → iOS/AutoBridge.c:7455 | tests/handbook/regress56.lua:60; tests/handbook/thread.lua:33 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `timer.cancel` | — | — | có | Lua/handbook/handbook.lua:603 → iOS/AutoBridge.c:7455 | tests/compat/observed_uin.lua:52; tests/handbook (C); tests/handbook/thread.lua:33 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `timer.elapsed` | — | — | có | Lua/handbook/handbook.lua:635 → Lua/handbook/handbook.lua:12 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `timer.every` | — | — | có | Lua/handbook/handbook.lua:636 → iOS/AutoBridge.c:7455 | tests/handbook/regress56.lua:60; tests/handbook/thread.lua:33 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `timer.sleep` = `sys.msleep` | — | — | có | Lua/handbook/handbook.lua:516 → iOS/AutoBridge.c:1251 | tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:111; tests/compat/observed_jsurl.lua:146; tests/compat/observed_n4touch.lua:170 | PC đạt (38 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `timer.tick` = `sys.tick` | — | — | có | iOS/AutoBridge.c:1295 | tests/compat/std_new.lua:42; tests/compat_net/lcurl_own.lua:7; tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:51 | PC đạt (8 bài) | không | UNVERIFIED (riêng XtouchPR) |  |

## touch

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `touch._down` | — | — | có | iOS/AutoBridge.c:577 |  |  | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `touch.click` = `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/compat/hb_input.lua:12; tests/compat/input.lua:149 | PC đạt (6 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.down` = `touch.on` | có | có | có | Lua/compat/input.lua:65 → Lua/compat/input.lua:57 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:12; tests/compat/input.lua:21 | PC đạt (6 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.drag` | — | — | có | Lua/compat/input.lua:156 → iOS/AutoBridge.c:575 | tests/handbook/regress56.lua:58 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED (riêng XtouchPR) |  |
| `touch.hand_begin` | có | có | có | Lua/compat/input.lua:185 → Lua/compat/input.c:121 | tests/compat/observed_n4touch.lua:169; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.hand_end` | có | có | có | Lua/compat/input.lua:186 → Lua/compat/input.c:121 | tests/compat/observed_n4touch.lua:169; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.init` | có | có | có | Lua/compat/input.lua:178 → Lua/compat/input.lua:22 | tests/compat/input.lua:32 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED |  |
| `touch.move` | có | có | có | Lua/compat/input.lua:74 → iOS/AutoBridge.c:575 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:10; tests/compat/input.lua:30; tests/device/input_check.lua:114 | PC đạt (6 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touch.move_to` = `touch.move` | có | có | có | Lua/compat/input.lua:74 → iOS/AutoBridge.c:575 | tests/compat/observed_n4touch.lua:156; tests/compat/hb_input.lua:12; tests/compat/input.lua:30; tests/handbook/device.lua:6 | PC đạt (4 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.off` = `touch.up` | có | có | có | Lua/compat/input.lua:80 → iOS/AutoBridge.c:576 | tests/compat/observed_n4touch.lua:153; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:10; tests/compat/input.lua:26; tests/device/input_check.lua:114 | PC đạt (6 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touch.old_down` = `touchDown` | có | có | có | Lua/compat/input.lua:171 → Lua/compat/input.lua:166 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.old_move` = `touchMove` | có | có | có | Lua/compat/input.lua:172 → iOS/AutoBridge.c:575 | tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.old_up` = `touchUp` | có | có | có | Lua/compat/input.lua:173 → iOS/AutoBridge.c:576 | tests/compat/observed_cs.lua:653; tests/compat/observed_n4touch.lua:178; tests/compat/input.lua:31 | PC đạt (3 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.on` | có | có | có | Lua/compat/input.lua:65 → Lua/compat/input.lua:57 | tests/compat/observed_n4touch.lua:156; tests/compat/observed_uin.lua:32; tests/compat/hb_input.lua:12; tests/compat/input.lua:21; tests/device/api_check.lua:32 | PC đạt (6 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touch.send_multi` | có | có | có | Lua/compat/input.lua:189 → iOS/AutoBridge.c:576 | tests/compat/observed_n4touch.lua:171; tests/compat/input.lua:32 | PC đạt (2 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |
| `touch.set_accuracy` | có | có | có | Lua/compat/input.lua:179 → Lua/compat/input.lua:22 | tests/compat/input.lua:32 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED |  |
| `touch.set_mode` | có | có | có | Lua/compat/input.lua:181 → Lua/compat/input.lua:22 | tests/compat/input.lua:32; tests/device/input_check.lua:117 | PC đạt (1 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED |  |
| `touch.set_show_pose` = `touch.show_pose` | có | có | có | Lua/compat/input.lua:183 → iOS/AutoBridge.c:815 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | com.apple.private.hid.client.event-dispatch, …service-protected | SOURCE-READY | cần bài kiểm gọi đúng |
| `touch.show_pose` | có | có | có | Lua/compat/input.lua:183 → iOS/AutoBridge.c:815 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | com.apple.private.hid.client.event-dispatch, …service-protected | SOURCE-READY | cần bài kiểm gọi đúng |
| `touch.swipe` = `touch.drag` | — | — | có | Lua/compat/input.lua:156 → iOS/AutoBridge.c:575 | tests/handbook/regress56.lua:58 | PC đạt (1 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | UNVERIFIED (riêng XtouchPR) |  |
| `touch.tap` = `tap` | có | có | có | Lua/compat/input.lua:148 → Lua/compat/input.lua:52 | tests/compat/observed_n4touch.lua:170; tests/compat/observed_uin.lua:33; tests/compat/hb_input.lua:12; tests/compat/input.lua:45; tests/device/api_check.lua:31 | PC đạt (6 bài); iPhone đạt | com.apple.private.hid.client.event-dispatch, …service-protected | FULL-VERIFIED |  |
| `touch.up` | có | có | có | Lua/compat/input.lua:80 → iOS/AutoBridge.c:576 | tests/compat/observed_n4touch.lua:153; tests/compat/hb_input.lua:12; tests/compat/input.lua:26; tests/handbook/device.lua:12 | PC đạt (4 bài) | com.apple.private.hid.client.event-dispatch, …service-protected | TEST-PASS |  |

## ui_element

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ui_element.clear_text` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ax_check.lua:35 | PC: từ chối: ambiguous target; iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.click` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/hb_input.lua:41; tests/compat/input.lua:149; tests/device/input_check.lua:126 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `ui_element.decrease` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `ui_element.expand` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/uielem_observe.lua:23 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `ui_element.find` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:38; tests/compat/input.lua:148; tests/device/input_check.lua:125 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `ui_element.find_all` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:39; tests/compat/input.lua:147 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.get_auto_restart_call_count` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:16; tests/compat/input.lua:144 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.get_ui_snapshot_once` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:130 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.hit_test` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:170; tests/device/input_check.lua:64 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED (riêng XtouchPR) |  |
| `ui_element.increase` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `ui_element.input_text` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ax_check.lua:33 | PC: từ chối: ambiguous target; iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.list_text_elements` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:140; tests/compat/input.lua:144 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.observe` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:208; tests/compat/uielem_observe.lua:13 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.release` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:106; tests/compat/uielem_observe.lua:23 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.release_handle` | — | — | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:108 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.scroll` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: target not found | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `ui_element.set_auto_restart_call_count_threshold` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `ui_element.set_checked` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.set_text` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/ax_check.lua:34 | PC: từ chối: ambiguous target; iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.set_value` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: target not found | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |
| `ui_element.snapshot` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:116; tests/compat/hb_input.lua:37; tests/compat/input.lua:147 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.springboard_state` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:182 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.stop_service` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:185; tests/compat/input.lua:145 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.text_element_at_position` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:171; tests/compat/hb_input.lua:40; tests/compat/input.lua:145 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `ui_element.toggle` | — | — | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY (riêng XtouchPR) | cần bài kiểm gọi đúng |

## ui_element_builtin

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `ui_element_builtin.__list_text_elements_for_service` | — | có NEW | có | Lua/compat/input.lua:444 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:177 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.__retain` | — | có NEW | có | Lua/compat/input.lua:444 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:173 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.clear_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.click` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/hb_input.lua:41; tests/compat/input.lua:149 | PC đạt (2 bài) | không | UNVERIFIED |  |
| `ui_element_builtin.decrease` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.expand` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/uielem_observe.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `ui_element_builtin.find` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:38; tests/compat/input.lua:148 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.find_all` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:39; tests/compat/input.lua:147 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.get_auto_restart_call_count` | có | có | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:16; tests/compat/input.lua:144 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ui_element_builtin.get_ui_snapshot_once` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:130 | PC đạt (1 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.hit_test` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:170 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.increase` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.input_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.list_text_elements` | có | có | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:140; tests/compat/input.lua:144; tests/device/input_check.lua:22 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ui_element_builtin.observe` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:208; tests/compat/uielem_observe.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ui_element_builtin.release` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:106; tests/compat/uielem_observe.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ui_element_builtin.release_handle` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:108 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.scroll` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: target not found | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.set_auto_restart_call_count_threshold` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `ui_element_builtin.set_checked` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `ui_element_builtin.set_text` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.set_value` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: target not found | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `ui_element_builtin.snapshot` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:116; tests/compat/hb_input.lua:37; tests/compat/input.lua:147 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `ui_element_builtin.springboard_state` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:182 | PC đạt (1 bài) | không | TEST-PASS |  |
| `ui_element_builtin.stop_service` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:185; tests/compat/input.lua:145 | PC đạt (2 bài) | không | TEST-PASS |  |
| `ui_element_builtin.text_element_at_position` | có | có | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:171; tests/compat/hb_input.lua:40; tests/compat/input.lua:145; tests/device/input_check.lua:123 | PC đạt (3 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `ui_element_builtin.toggle` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ambiguous target | không | SOURCE-READY | cần bài kiểm gọi đúng |

## utf8

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `utf8.char` | có | có | có | Lua/lutf8lib.c:165 | tests/compat/observed_spd.lua; tests/handbook/regress57.lua; tests/handbook/regress59.lua; tests/handbook/text.lua:8 | PC đạt (4 bài) | không | TEST-PASS |  |
| `utf8.codepoint` | có | có | có | Lua/lutf8lib.c:126 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `utf8.codes` | có | có | có | Lua/lutf8lib.c:258 | tests/handbook/text.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utf8.len` | có | có | có | Lua/lutf8lib.c:96 | tests/compat/observed_behav3.lua; tests/compat/observed_cbase.lua; tests/compat/observed_cy.lua:41; tests/compat/observed_n4sys.lua | PC đạt (35 bài) | không | TEST-PASS |  |
| `utf8.offset` | có | có | có | Lua/lutf8lib.c:187 | tests/compat/matrix_std.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## utils

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `utils.add_contacts` | có | có | có | Lua/compat/system.lua:358 → Lua/handbook/handbook.lua:12 | tests/handbook (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.add_contacts_start` | có | có | có | Lua/compat/system.lua:360 → Lua/compat/system.lua:17 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `utils.base64_decode` = `base64.decode` | — | — | có | iOS/AutoBridge.c:2142 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `utils.base64_encode` = `base64.encode` | — | — | có | iOS/AutoBridge.c:2134 | tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C); tests/handbook/file.lua | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `utils.clear_contacts` | có | có | có | Lua/handbook/handbook.lua:1634 → iOS/AutoBridge.c:5356 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `utils.clear_contacts_start` | có | có | có | Lua/compat/system.lua:366 | tests/compat/matrix_act.lua:18 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `utils.close_code_scanner` | có | có | có | iOS/AutoBridge.c:5371 | tests/compat/matrix_act.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `utils.crc32` | — | — | có | iOS/AutoBridge.c:2813 | tests/compat/std_new.lua:10; tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `utils.date_from_format` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:100 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.date_from_rfc1123` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:96; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.date_from_rfc3339` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.date_to_format` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: utils.date_*_format: không có DateFormatter của hệ thống | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `utils.date_to_rfc1123` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:99; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.date_to_rfc3339` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:77; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.gen_uuid` | có | có | có | iOS/AutoBridge.c:5261 | tests/compat/observed_cbase.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.hex_decode` | — | — | có | iOS/AutoBridge.c:2560 | tests/compat/std_rsa.lua:14 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `utils.hex_encode` | — | — | có | iOS/AutoBridge.c:2552 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `utils.hotp_counter` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:79; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.hotp_next` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:79; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.is_launch_via_app` | có | có | có | iOS/AutoBridge.c:6206 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.launch_args` | có | có | có | Lua/compat/system.lua:368 → iOS/AutoBridge.c:6203 | tests/compat/system.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `utils.md5` | — | — | có | iOS/AutoBridge.c:2658 | tests/compat/observed_files.lua:20; tests/compat/std_more.lua:20; tests/compat/std_rsa.lua:14; tests/compat/std_shell.lua:26 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `utils.net_ip` | có | có | có | Lua/compat/system.lua:370 | tests/compat/matrix_act.lua:23 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `utils.open_code_scanner` | có | có | có | Lua/compat/system.lua:365 → iOS/AutoBridge.c:5363 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: utils.open_code_scanner: không khả dụng (chỉ iOS, cần quyền Camera) | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `utils.qr_encode` | có | có | có | Lua/compat/std.lua:69 → iOS/AutoBridge.c:5306 | tests/handbook (C); tests/handbook/regress60.lua:8; tests/device/image_check.lua:40 | PC đạt (2 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `utils.random_bytes` | — | — | có | iOS/AutoBridge.c:5251 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `utils.remove_all_contacts` = `utils.clear_contacts` | có | có | có | Lua/handbook/handbook.lua:1634 → iOS/AutoBridge.c:5356 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `utils.sha1` | — | — | có | iOS/AutoBridge.c:2713 | tests/compat/std_rsa.lua:14; tests/handbook/file.lua:11 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `utils.sha256` | — | — | có | iOS/AutoBridge.c:2754 | tests/compat/std_rsa.lua:14; tests/compat/system_root.lua:21; tests/handbook/file.lua:11 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) |  |
| `utils.sha512` | — | — | có | iOS/AutoBridge.c:2799 | tests/compat/observed_spd.lua:29; tests/compat/std_rsa.lua:14 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `utils.totp_next` | có | có | có | Lua/compat/std.lua:426 → Lua/compat/std.lua:417 | tests/compat/observed_cbase.lua:100; tests/handbook (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `utils.url_decode` | — | — | có | iOS/AutoBridge.c:2584 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `utils.url_encode` | — | — | có | iOS/AutoBridge.c:2574 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `utils.video_to_album` | có | có | có | Lua/compat/system.lua:367 → iOS/AutoBridge.c:5377 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: utils.video_to_album: quyền 'photos_add' restricted — chưa được cho phép (không tự nâng quyền) | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## vocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `vocr.ocr_image` | — | — | có | iOS/HostExtras.h:123 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `vocr.ocr_obj` | — | — | có | iOS/HostExtras.h:132 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `vocr.ocr_screen` = `screen.ocr` | — | — | có | iOS/AutoBridge.c:1218 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `vocr.report_error` | — | — | có | iOS/AutoBridge.c:6198 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |

## vpnconf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `vpnconf.connect` | có | có | có | Lua/handbook/handbook.lua:1666 → Lua/handbook/handbook.lua:1641 | tests/compat/vpn.lua:15; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.create` | có | có | có | Lua/compat/system.lua:396 → Lua/handbook/handbook.lua:1657 | tests/compat/vpn.lua:27; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.delete` | có | có | có | Lua/compat/system.lua:398 → Lua/handbook/handbook.lua:1665 | tests/compat/vpn.lua:28; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.disconnect` | có | có | có | Lua/handbook/handbook.lua:1666 → Lua/handbook/handbook.lua:1641 | tests/compat/vpn.lua:15; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.list` | có | có | có | Lua/compat/system.lua:395 → Lua/compat/system.lua:9 | tests/compat/vpn.lua:10; tests/handbook (C); tests/device/system_check.lua:51 | PC đạt (2 bài); iPhone đạt | com.apple.private.networkextension.configuration (super) | FULL-VERIFIED |  |
| `vpnconf.select` | có | có | có | Lua/compat/system.lua:397 → Lua/handbook/handbook.lua:1663 | tests/compat/vpn.lua:19; tests/handbook (C) | PC đạt (2 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.selected` | — | có NEW | có | Lua/handbook/handbook.lua:1664 → Lua/handbook/handbook.lua:1640 | tests/compat/vpn.lua:11 | PC đạt (1 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |
| `vpnconf.status` | có | có | có | Lua/handbook/handbook.lua:1667 → Lua/handbook/handbook.lua:1640 | tests/compat/matrix_act.lua:16; tests/compat/system.lua:38; tests/compat/vpn.lua:11; tests/handbook (C) | PC đạt (4 bài) | com.apple.private.networkextension.configuration (super) | TEST-PASS |  |

## webview

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `webview.destroy` | có | có | có | Lua/compat/input.lua:362 → iOS/AutoBridge.c:5483 | tests/device/input_check.lua:36 | iPhone đạt | không | TEST-PASS |  |
| `webview.eval` | có | có | có | Lua/compat/input.lua:366 → iOS/AutoBridge.c:5419 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/input_check.lua:11 | PC: chỉ kiểm lỗi; iPhone đạt | không | TEST-PASS |  |
| `webview.frame` | có | có | có | Lua/compat/input.lua:351 → iOS/AutoBridge.c:5481 | tests/compat/input.lua:131; tests/device/input_check.lua:31 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |
| `webview.hide` | có | có | có | Lua/compat/input.lua:361 → iOS/AutoBridge.c:5482 | tests/device/ts_check.lua:61 | iPhone đạt | không | TEST-PASS |  |
| `webview.rect` | có | có | có | Lua/compat/input.lua:358 | tests/compat/input.lua:131 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `webview.service_state` | — | — | có | Lua/compat/input.lua:364 → Lua/compat/input.lua:27 | tests/device/input_check.lua:15 | iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |
| `webview.show` | có | có | có | Lua/compat/input.lua:334 → iOS/AutoBridge.c:5419 | tests/compat/input.lua:122; tests/device/input_check.lua:29 | PC đạt (1 bài); iPhone đạt | không | FULL-VERIFIED |  |

## wificonf

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `wificonf.get_config` | — | có NEW | có | Lua/compat/system_net.lua:119 → Lua/compat/system_net.lua:47 | tests/compat/observed_sysmods.lua:14; tests/compat/system_sysmisc.lua:13 | PC đạt (2 bài) | không | TEST-PASS |  |
| `wificonf.networks` | — | có NEW | có | Lua/compat/system_net.lua:117 → Lua/compat/system_net.lua:13 | tests/compat/observed_sysmods.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `wificonf.set_config` | — | có NEW | có | Lua/compat/system_net.lua:136 → Lua/compat/system_net.lua:47 | tests/compat/system_sysmisc.lua:11; tests/device/sysmisc_check.lua:50 | PC đạt (1 bài); iPhone đạt | không | UNVERIFIED | đường ghi mới chạy với bản giả trên PC (docs/ORIGINAL-20261225.md “set_config”) |

## xpp

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xpp.bundle_path` | có | có | có | Lua/xui/xui.lua:117 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `xpp.dismiss_ui` = `xui.dismiss` | có | có | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7320 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xpp.info` | có | có | có | Lua/xui/xui.lua:110 → Lua/xui/xui.lua:81 | tests/compat/input.lua:136 | PC đạt (1 bài) | không | TEST-PASS |  |
| `xpp.reload_ui` = `xui.reload` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:418 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.resource_path` | có | có | có | Lua/compat/input.lua:421 → Lua/xui/xui.lua:120 | tests/compat/input.lua:136 | PC đạt (1 bài) | không | TEST-PASS |  |
| `xpp.setup_ui` = `xui.setup` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:416 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.show_ui` = `xui.show` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:417 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.ui_dismiss` = `xui.dismiss` | có | có | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7320 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xpp.ui_reload` = `xui.reload` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:418 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.ui_setup` = `xui.setup` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:416 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.ui_show` = `xui.show` | có | có | có | Lua/compat/input.lua:419 → Lua/compat/input.lua:417 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.xui.clear` = `xui.clear` | — | có NEW | có | Lua/compat/input.lua:415 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:42; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.xui.dismiss` = `xui.dismiss` | — | có NEW | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7320 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xpp.xui.get` = `xui.get` | — | có NEW | có | Lua/compat/input.lua:408 → Lua/compat/input.lua:24 | tests/compat/observed_uigap.lua:5; tests/compat/observed_uin.lua:10; tests/compat/input.lua:139 | PC đạt (3 bài) | không | TEST-PASS |  |
| `xpp.xui.read` = `xui.read` | — | có NEW | có | Lua/compat/input.lua:413 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.xui.reload` = `xui.reload` | — | có NEW | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:418 | tests/compat/input.lua:111 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xpp.xui.set` = `xui.set` | — | có NEW | có | Lua/compat/input.lua:409 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:12; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS |  |
| `xpp.xui.setup` = `xui.setup` | — | có NEW | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:416 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `xpp.xui.show` = `xui.show` | — | có NEW | có | Lua/compat/input.lua:340 → Lua/compat/input.lua:417 | tests/compat/input.lua:122 | PC đạt (1 bài) | không | UNVERIFIED |  |
| `xpp.xui.write` = `xui.write` | — | có NEW | có | Lua/compat/input.lua:414 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS |  |

## xui

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `xui.clear` | có | — REMOVED | có | Lua/compat/input.lua:415 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:42; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.dismiss` | có | — REMOVED | có | Lua/xui/xui.lua:529 → iOS/AutoBridge.c:7320 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.get` | có | — REMOVED | có | Lua/compat/input.lua:408 → Lua/compat/input.lua:24 | tests/compat/observed_uigap.lua:5; tests/compat/observed_uin.lua:10; tests/compat/input.lua:139 | PC đạt (3 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.read` | có | — REMOVED | có | Lua/compat/input.lua:413 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.reload` | có | — REMOVED | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:418 | tests/compat/input.lua:111 | PC đạt (1 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.set` | có | — REMOVED | có | Lua/compat/input.lua:409 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:12; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.setup` | có | — REMOVED | có | Lua/compat/input.lua:406 → Lua/compat/input.lua:416 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY (chỉ gốc cũ) | cần bài kiểm gọi đúng |
| `xui.show` | có | — REMOVED | có | Lua/compat/input.lua:340 → Lua/compat/input.lua:417 | tests/compat/input.lua:122 | PC đạt (1 bài) | không | TEST-PASS (chỉ gốc cũ) |  |
| `xui.write` | có | — REMOVED | có | Lua/compat/input.lua:414 → Lua/compat/input.lua:24 | tests/compat/observed_uin.lua:44; tests/compat/input.lua:139 | PC đạt (2 bài) | không | TEST-PASS (chỉ gốc cũ) |  |

## zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `zip.open` | — | — | có | iOS/AutoBridge.c:6553 | tests/handbook/regress58.lua:38; tests/handbook/regress59.lua:31; tests/device/net_check.lua:37 | PC đạt (2 bài); iPhone đạt | không | UNVERIFIED (riêng XtouchPR) |  |

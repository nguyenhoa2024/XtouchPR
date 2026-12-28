<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Mô-đun qua require

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## CPDMsgCenter

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('CPDMsgCenter')` | có | có | có | Lua/compat/system_net.lua:368 → Lua/compat/system_net.lua:366 | tests/compat/system_sysmisc.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |

## LuaPanda

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('LuaPanda').BP` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').IsMeetCondition` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').SendMsgWithStack` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').bindServer` | có | có | có | iOS/AutoBridge.c:5693 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').breakpointTestInfo` | có | có | có | iOS/AutoBridge.c:5932 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').changeCoroutineHookState` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').changeCoroutinesHookState` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').changeHookState` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').changePotToSep` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').changeRunState` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').checkCurrentLayerisLua` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').checkHasBreakpoint` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').checkRealHitBreakpoint` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').checkSameNameVar` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').checkfuncHasBreakpoint` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').clearData` | có | có | có | iOS/AutoBridge.c:5833 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').clearEnv` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').connectSuccess` | có | có | có | iOS/AutoBridge.c:5786 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').createSetValueRetTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').createWatchedVariableInfo` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').dataProcess` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').debug_hook` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').debugger_wait_msg` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').disconnect` | có | có | có | iOS/AutoBridge.c:5862 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').doctor` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').fakeBreakPointCache` | có | có | có | iOS/AutoBridge.c:5667 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').fileExists` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').findTableVar` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').formatOpath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').formatPathCache` | có | có | có | iOS/AutoBridge.c:5665 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').genUnifiedPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getBaseInfo` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getBreaks` | có | có | có | iOS/AutoBridge.c:5907 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getCacheFormatPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getCallbackId` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getCurrentFunctionStackLevel` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getFilenameFromPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getGlobalVariable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getInfo` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getMsgTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getSpecificFunctionStackLevel` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getStackTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getTableMemberNum` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getUpValueVariable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getVariable` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getVariableRef` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').getWatchedVariable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').isHitBreakpoint` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').isInMain` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').printToConsole` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').printToVSCode` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').processExp` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').processWatchedExp` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').reConnect` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').reGetSock` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').real_hook_process` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').receiveMessage` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').replaceCoroutineFuncs` | có | có | có | iOS/AutoBridge.c:5886 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').revFindString` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').revSubString` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').sendLuaMemory` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').sendMsg` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').serializeTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').setCacheFormatPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').setCallbackId` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').setGlobal` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').setLocal` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').setUpvalue` | có | có | có | iOS/AutoBridge.c:5936 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('LuaPanda').setVariableValue` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').showEnv` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').sockConnect` | có | có | có | iOS/AutoBridge.c:5773 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').start` | có | có | có | iOS/AutoBridge.c:5743 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').startServer` | có | có | có | iOS/AutoBridge.c:5707 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').stopAttach` | có | có | có | iOS/AutoBridge.c:5848 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').stringSplit` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').testBreakpoint` | có | có | có | iOS/AutoBridge.c:5912 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.base64decode` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.base64encode` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.createJson` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.getFileSource` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.printTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.serializeTable` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tools.show` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').trim` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').truncatedPath` | có | có | có | iOS/AutoBridge.c:5936 | tests/luadebug (C); tests/run (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('LuaPanda').tryRequireClib` | có | có | có | iOS/AutoBridge.c:5936 | tests/run (C) | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## alerthelper

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('alerthelper').clearRules` | có | có | có | Lua/compat/net_misc.lua:7 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('alerthelper').equalPattern` | có | có | có | Lua/compat/net_misc.lua:5 → Lua/compat/net_misc.lua:3 | tests/compat/observed_elert.lua:79; tests/compat_net/libs.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alerthelper').getRules` | có | có | có | Lua/compat/net_misc.lua:6 | tests/compat/observed_elert.lua:78; tests/compat_net/libs.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alerthelper').plainPattern` | có | có | có | Lua/compat/net_misc.lua:4 → Lua/compat/net_misc.lua:3 | tests/compat/observed_elert.lua:79; tests/compat_net/libs.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alerthelper').setRules` | có | có | có | Lua/compat/net_misc.lua:8 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: alerthelper: XtouchPR không tự bấm nút của hộp thoại hệ thống | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## alien

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('alien').align` | có | có | có | Lua/compat/alien.c:629 → third_party/alien/alien.c:629 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').alignof` = `require('alien').align` | có | có | có | Lua/compat/alien.c:629 → third_party/alien/alien.c:629 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').array` | có | có | có | Lua/compat/ffi_alien.lua:154 → Lua/compat/ffi_alien.lua:127 | tests/ffi/blocks.lua:28; tests/ffi/matrix_alien.lua; tests/device/ffi_check.lua:21 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('alien').buffer` | có | có | có | third_party/alien/alien.c:954 | tests/ffi/calls_ffi.lua:10; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien').byval` | có | có | có | Lua/compat/ffi_alien.lua:234 | tests/ffi/calls_ffi.lua:10 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('alien').callback` | có | có | có | Lua/compat/ffi_alien.lua:102 → third_party/alien/alien.c:589 | tests/ffi/blocks.lua:28; tests/device/ffi_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('alien').defstruct` | có | có | có | Lua/compat/ffi_alien.lua:219 → Lua/compat/ffi_alien.lua:184 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').errno` | có | có | có | third_party/alien/alien.c:1215 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').funcptr` | có | có | có | third_party/alien/alien.c:496 | tests/ffi/matrix_ready.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').isnull` | có | có | có | third_party/alien/alien.c:1199 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').load` | có | có | có | Lua/compat/ffi_alien.lua:98 | tests/ffi/matrix_ready.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').memmove` | có | có | có | third_party/alien/alien.c:1220 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').memset` | có | có | có | third_party/alien/alien.c:1238 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').offset` | có | có | có | third_party/alien/alien_struct.h:289 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').pack` | có | có | có | third_party/alien/alien_struct.h:170 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').rewrap` | có | có | có | third_party/alien/alien.c:928 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').size` | có | có | có | third_party/alien/alien_struct.h:258 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').sizeof` | có | có | có | third_party/alien/alien.c:618 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').table` | có | có | có | third_party/alien/alien.c:1208 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').tag` | có | có | có | third_party/alien/alien.c:894 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toCGFloat` = `require('alien').todouble` | có | có | có | Lua/compat/alien.c:1260 → third_party/alien/alien.c:1260 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toNSInteger` = `require('alien').tolong` | có | có | có | Lua/compat/alien.c:1258 → third_party/alien/alien.c:1258 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien').toNSUInteger` = `require('alien').toulong` | có | có | có | Lua/compat/alien.c:1259 → third_party/alien/alien.c:1259 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').tochar` | có | có | có | third_party/alien/alien.c:1268 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').todouble` | có | có | có | Lua/compat/alien.c:1260 → third_party/alien/alien.c:1260 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').tofloat` | có | có | có | third_party/alien/alien.c:1277 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toint` | có | có | có | third_party/alien/alien.c:1271 | tests/ffi/blocks.lua:28; tests/ffi/matrix_alien.lua; tests/device/ffi_check.lua:21 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('alien').tolong` | có | có | có | Lua/compat/alien.c:1258 → third_party/alien/alien.c:1258 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien').toptrdiff_t` | có | có | có | third_party/alien/alien.c:1275 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toshort` | có | có | có | third_party/alien/alien.c:1269 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').tosize_t` | có | có | có | third_party/alien/alien.c:1276 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').tostring` | có | có | có | third_party/alien/alien.c:1180 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').touint` | có | có | có | third_party/alien/alien.c:1272 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toulong` | có | có | có | Lua/compat/alien.c:1259 → third_party/alien/alien.c:1259 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').toushort` | có | có | có | third_party/alien/alien.c:1270 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').unpack` | có | có | có | third_party/alien/alien_struct.h:324 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').unwrap` | có | có | có | third_party/alien/alien.c:937 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien').wrap` | có | có | có | third_party/alien/alien.c:915 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## alien_c

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('alien_c').align` = `require('alien').align` | — | có NEW | có | Lua/compat/alien.c:629 → third_party/alien/alien.c:629 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').alignof` = `require('alien').align` | — | có NEW | có | Lua/compat/alien.c:629 → third_party/alien/alien.c:629 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').buffer` = `require('alien').buffer` | — | có NEW | có | third_party/alien/alien.c:954 | tests/ffi/calls_ffi.lua:10; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien_c').callback` = `require('alien').callback` | — | có NEW | có | Lua/compat/ffi_alien.lua:102 → third_party/alien/alien.c:589 | tests/ffi/blocks.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').errno` = `require('alien').errno` | — | có NEW | có | third_party/alien/alien.c:1215 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').funcptr` = `require('alien').funcptr` | — | có NEW | có | third_party/alien/alien.c:496 | tests/ffi/matrix_ready.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').isnull` = `require('alien').isnull` | — | có NEW | có | third_party/alien/alien.c:1199 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').load` = `require('alien').load` | — | có NEW | có | Lua/compat/ffi_alien.lua:98 | tests/ffi/matrix_ready.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').memmove` = `require('alien').memmove` | — | có NEW | có | third_party/alien/alien.c:1220 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').memset` = `require('alien').memset` | — | có NEW | có | third_party/alien/alien.c:1238 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').offset` = `require('alien').offset` | — | có NEW | có | third_party/alien/alien_struct.h:289 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').pack` = `require('alien').pack` | — | có NEW | có | third_party/alien/alien_struct.h:170 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').rewrap` = `require('alien').rewrap` | — | có NEW | có | third_party/alien/alien.c:928 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').size` = `require('alien').size` | — | có NEW | có | third_party/alien/alien_struct.h:258 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').sizeof` = `require('alien').sizeof` | — | có NEW | có | third_party/alien/alien.c:618 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').table` = `require('alien').table` | — | có NEW | có | third_party/alien/alien.c:1208 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').tag` = `require('alien').tag` | — | có NEW | có | third_party/alien/alien.c:894 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toCGFloat` = `require('alien').todouble` | — | có NEW | có | Lua/compat/alien.c:1260 → third_party/alien/alien.c:1260 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toNSInteger` = `require('alien').tolong` | — | có NEW | có | Lua/compat/alien.c:1258 → third_party/alien/alien.c:1258 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien_c').toNSUInteger` = `require('alien').toulong` | — | có NEW | có | Lua/compat/alien.c:1259 → third_party/alien/alien.c:1259 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').tochar` = `require('alien').tochar` | — | có NEW | có | third_party/alien/alien.c:1268 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').todouble` = `require('alien').todouble` | — | có NEW | có | Lua/compat/alien.c:1260 → third_party/alien/alien.c:1260 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').tofloat` = `require('alien').tofloat` | — | có NEW | có | third_party/alien/alien.c:1277 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toint` = `require('alien').toint` | — | có NEW | có | third_party/alien/alien.c:1271 | tests/ffi/blocks.lua:28; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien_c').tolong` = `require('alien').tolong` | — | có NEW | có | Lua/compat/alien.c:1258 → third_party/alien/alien.c:1258 | tests/ffi/blocks.lua:29; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('alien_c').toptrdiff_t` = `require('alien').toptrdiff_t` | — | có NEW | có | third_party/alien/alien.c:1275 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toshort` = `require('alien').toshort` | — | có NEW | có | third_party/alien/alien.c:1269 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').tosize_t` = `require('alien').tosize_t` | — | có NEW | có | third_party/alien/alien.c:1276 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').tostring` = `require('alien').tostring` | — | có NEW | có | third_party/alien/alien.c:1180 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').touint` = `require('alien').touint` | — | có NEW | có | third_party/alien/alien.c:1272 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toulong` = `require('alien').toulong` | — | có NEW | có | Lua/compat/alien.c:1259 → third_party/alien/alien.c:1259 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').toushort` = `require('alien').toushort` | — | có NEW | có | third_party/alien/alien.c:1270 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').unpack` = `require('alien').unpack` | — | có NEW | có | third_party/alien/alien_struct.h:324 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').unwrap` = `require('alien').unwrap` | — | có NEW | có | third_party/alien/alien.c:937 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('alien_c').wrap` = `require('alien').wrap` | — | có NEW | có | third_party/alien/alien.c:915 | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## archive

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('archive')._entry_ref_count` | có | có | có | third_party/lua-archive/ar_entry.c:19 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive')._read_ref_count` | có | có | có | third_party/lua-archive/ar_read.c:32 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive')._write_ref_count` | có | có | có | third_party/lua-archive/ar_write.c:27 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive').entry` | có | có | có | third_party/lua-archive/ar_entry.c:25 | tests/compat_net/zip.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive').read` | có | có | có | third_party/lua-archive/ar_read.c:69 | tests/compat_net/zip.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive').version` | có | có | có | third_party/lua-archive/ar.c:14 | tests/compat_net/zip.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('archive').write` | có | có | có | third_party/lua-archive/ar_write.c:34 | tests/compat_net/zip.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |

## argchecker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('argchecker').bad_arg` | có | có | có | Lua/compat/std_extra.lua:25 → Lua/compat/std_extra.lua:12 | tests/compat/matrix_modules.lua | PC đạt: việc của hàm là báo lỗi | không | TEST-PASS |  |
| `require('argchecker').check_value` | có | có | có | Lua/compat/std_extra.lua:26 → Lua/compat/std_extra.lua:16 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('argchecker').check_value_ex` | có | có | có | Lua/compat/std_extra.lua:30 → Lua/compat/std_extra.lua:16 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('argchecker').opt_value` | có | có | có | Lua/compat/std_extra.lua:34 → Lua/compat/std_extra.lua:16 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('argchecker').opt_value_ex` | có | có | có | Lua/compat/std_extra.lua:38 → Lua/compat/std_extra.lua:16 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## binaryheap

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('binaryheap').binaryHeap` | có | có | có | third_party/binaryheap/binaryheap.lua:61 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('binaryheap').maxHeap` | có | có | có | third_party/binaryheap/binaryheap.lua:230 → third_party/binaryheap/binaryheap.lua:206 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('binaryheap').maxUnique` | có | có | có | third_party/binaryheap/binaryheap.lua:399 → third_party/binaryheap/binaryheap.lua:363 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('binaryheap').minHeap` | có | có | có | third_party/binaryheap/binaryheap.lua:220 → third_party/binaryheap/binaryheap.lua:206 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('binaryheap').minUnique` | có | có | có | third_party/binaryheap/binaryheap.lua:385 → third_party/binaryheap/binaryheap.lua:363 | tests/compat/net_modules.lua:3; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## cURL

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('cURL').easy` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:724 | tests/compat_net/calls_net.lua:86; tests/compat_net/lcurl.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('cURL').easy_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:475 | tests/compat_net/lcurl.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL').form` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:722 | tests/compat_net/lcurl.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL').multi` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:726 | tests/compat_net/lcurl.lua:59 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL').multi_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:478 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL').share_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:481 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.impl.cURL')` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:730 → third_party/lua-curl/lua/cURL/impl/cURL.lua:23 | tests/compat_net/calls_net.lua:86 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.safe').easy` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:724 | tests/compat_net/calls_net.lua:86; tests/compat_net/lcurl.lua:32 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('cURL.safe').easy_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:475 | tests/compat_net/lcurl.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.safe').form` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:722 | tests/compat_net/lcurl.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.safe').multi` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:726 | tests/compat_net/lcurl.lua:59 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.safe').multi_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:478 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.safe').share_init` | có | có | có | third_party/lua-curl/lua/cURL/impl/cURL.lua:481 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('cURL.utils').find_ca_bundle` | có | có | có | third_party/lua-curl/lua/cURL/utils.lua:22 | tests/extlibs/lcurl.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |

## captcha_recognizer

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('captcha_recognizer').Slider` | có | có | có | Lua/compat/image_models.lua:203 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('captcha_recognizer').new` | có | có | có | Lua/compat/image_models.lua:198 → Lua/compat/image_models.lua:114 | tests/ort/recognizers.lua:12 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('captcha_recognizer').providers` | có | có | có | Lua/compat/image_models.lua:196 → Lua/compat/image_models.lua:111 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('captcha_recognizer').version` | có | có | có | Lua/compat/image_models.lua:195 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## cjson

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('cjson').decode` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('cjson').decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson').decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson').encode` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/borrowed/memory.lua:25 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('cjson').encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('cjson').encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson').encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson').encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('cjson').encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson').encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('cjson').encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson').new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/matrix_json.lua; tests/compat/matrix_std.lua | PC đạt (8 bài) | không | TEST-PASS |  |

## cjson.safe

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('cjson.safe').decode` | có | có | có | Lua/compat/std.lua:124 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('cjson.safe').decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('cjson.safe').decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson.safe').decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode` | có | có | có | Lua/compat/std.lua:114 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('cjson.safe').encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('cjson.safe').encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('cjson.safe').new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |

## copas

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('copas').addnamedthread` | có | có | có | third_party/copas/copas.lua:1445 → third_party/copas/copas.lua:1295 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').addserver` | có | có | có | third_party/copas/copas.lua:1414 → third_party/copas/copas.lua:539 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/calls_net.lua:41; tests/compat_net/libs.lua:12; tests/compat_net/matrix_ready.lua:30 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('copas').addthread` | có | có | có | third_party/copas/copas.lua:1467 | tests/compat_net/observed_netrest.lua:25; tests/compat_net/calls_net.lua:42; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('copas').cancelall` | — | có NEW | có | third_party/copas/copas.lua:1873 | tests/compat_net/oss.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').close` | có | có | có | third_party/copas/copas.lua:554 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua; tests/compat_net/oldtls.lua:51 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('copas').connect` | có | có | có | third_party/copas/copas.lua:841 → iOS/AutoBridge.c:7082 | tests/compat_net/calls_net.lua:42; tests/compat_net/libs.lua:12; tests/compat_net/matrix_ready.lua:42; tests/compat_net/oldtls.lua:52 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('copas').debug.socket` | có | có | có | third_party/copas/copas.lua:2264 | tests/compat_net/calls_net.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').debug.start` | có | có | có | third_party/copas/copas.lua:2115 → third_party/copas/copas.lua:50 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').debug.stop` | có | có | có | third_party/copas/copas.lua:2125 → third_party/copas/copas.lua:50 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').dohandshake` | có | có | có | third_party/copas/copas.lua:980 → third_party/copas/copas.lua:886 | tests/compat_net/calls_net.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').exit` | — | có NEW | có | third_party/copas/copas.lua:1848 | tests/compat_net/oss.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').exiting` | — | có NEW | có | third_party/copas/copas.lua:1856 | tests/compat_net/oss.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').finished` | có | có | có | third_party/copas/copas.lua:1832 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:42 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas').flush` | có | có | có | third_party/copas/copas.lua:1024 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').geterrorhandler` | có | có | có | third_party/copas/copas.lua:1278 → third_party/copas/copas.lua:1261 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').getsocketname` | có | có | có | third_party/copas/copas.lua:2033 → third_party/copas/copas.lua:2016 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').getthreadname` | có | có | có | third_party/copas/copas.lua:2048 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas').gettime` | — | có NEW | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/timeout.c:191 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:12; tests/compat_net/oss.lua:9; tests/luadebug (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('copas').gettimeouts` | có | có | có | third_party/copas/copas.lua:1555 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').gettraceback` | có | có | có | third_party/copas/copas.lua:1241 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').handler` | có | có | có | third_party/copas/copas.lua:1220 | tests/compat_net/calls_net.lua:41; tests/compat_net/libs.lua:12; tests/compat_net/matrix_ready.lua:30 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('copas').issleeping` | — | có NEW | có | third_party/copas/copas.lua:1526 | tests/compat_net/oss.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').loop` | có | có | có | third_party/copas/copas.lua:1990 → third_party/copas/copas.lua:1840 | tests/compat_net/observed_netrest.lua:25; tests/compat_net/calls_net.lua:43; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua:18 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('copas').pause` | có | có | có | third_party/copas/copas.lua:1495 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:22 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas').pauseforever` | có | có | có | third_party/copas/copas.lua:1507 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').receive` | có | có | có | third_party/copas/copas.lua:620 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:33 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('copas').receivePartial` | có | có | có | third_party/copas/copas.lua:720 → iOS/AutoBridge.c:7082 | tests/compat_net/calls_net.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').receivefrom` | có | có | có | third_party/copas/copas.lua:679 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').receivepartial` = `require('copas').receivePartial` | có | có | có | third_party/copas/copas.lua:720 → iOS/AutoBridge.c:7082 | tests/compat_net/calls_net.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').removeserver` | có | có | có | third_party/copas/copas.lua:1424 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/calls_net.lua:43; tests/compat_net/libs.lua:12; tests/compat_net/matrix_ready.lua:46 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('copas').removethread` | có | có | có | third_party/copas/copas.lua:1472 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').send` | có | có | có | third_party/copas/copas.lua:782 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/calls_net.lua:41; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('copas').sendto` | có | có | có | third_party/copas/copas.lua:835 → third_party/luasocket/src/udp.c:174 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').setErrorHandler` | có | có | có | third_party/copas/copas.lua:1266 → third_party/copas/copas.lua:1261 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').seterrorhandler` = `require('copas').setErrorHandler` | có | có | có | third_party/copas/copas.lua:1266 → third_party/copas/copas.lua:1261 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').setsocketname` | có | có | có | third_party/copas/copas.lua:2026 → third_party/copas/copas.lua:2016 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').setthreadname` | có | có | có | third_party/copas/copas.lua:2040 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').settimeout` | có | có | có | third_party/copas/copas.lua:561 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/matrix_libs.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas').settimeouts` | có | có | có | third_party/copas/copas.lua:572 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').sleep` | có | có | có | third_party/copas/copas.lua:1488 | tests/compat_net/calls_net.lua:41; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('copas').status` | có | có | có | third_party/copas/copas.lua:1974 → third_party/copas/copas.lua:1911 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').step` | có | có | có | third_party/copas/copas.lua:1796 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:59 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas').timeout` | có | có | có | third_party/copas/copas.lua:1563 | tests/compat_net/observed_netgap.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').useSocketTimeoutErrors` | có | có | có | third_party/copas/copas.lua:1287 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').waitforexit` | — | có NEW | có | third_party/copas/copas.lua:1862 | tests/compat_net/oss.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').wakeup` | có | có | có | third_party/copas/copas.lua:1517 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas').wrap` | có | có | có | third_party/copas/copas.lua:1204 → third_party/copas/copas.lua:539 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/calls_net.lua:44; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('copas.ftp').command` | có | có | có | third_party/copas/copas/ftp.lua:90 → third_party/copas/copas/ftp.lua:12 | tests/compat_net/matrix_ready.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.ftp').get` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 | tests/compat_net/matrix_ready.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.ftp').parseRequest` | có | có | có | third_party/copas/copas/ftp.lua:57 → third_party/copas/copas/ftp.lua:41 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.ftp').put` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('copas.future').addnamedthread` | — | có NEW | có | third_party/copas/copas/future.lua:97 → third_party/copas/copas/future.lua:42 | tests/compat_net/oss.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.future').addthread` | — | có NEW | có | third_party/copas/copas/future.lua:117 | tests/compat_net/oss.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.http').getcreatefunc` | có | có | có | third_party/copas/copas/http.lua:369 → third_party/copas/copas/http.lua:360 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.http').open` | có | có | có | Lua/compat/net_sockext.lua:66 → third_party/copas/copas/http.lua:120 | tests/compat_net/calls_net.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.http').parseRequest` | có | có | có | third_party/copas/copas/http.lua:448 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.http').request` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 | tests/compat_net/observed_netrest.lua:25; tests/compat_net/observed_sockext.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas.lock').destroy` | có | có | có | third_party/copas/copas/lock.lua:57 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.lock').get` | có | có | có | third_party/copas/copas/lock.lua:111 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.lock').new` | có | có | có | third_party/copas/copas/lock.lua:25 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.lock').release` | có | có | có | third_party/copas/copas/lock.lua:162 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').add_worker` | có | có | có | third_party/copas/copas/queue.lua:185 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').destroy` | có | có | có | third_party/copas/copas/queue.lua:161 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').finish` | có | có | có | third_party/copas/copas/queue.lua:108 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').get_size` | có | có | có | third_party/copas/copas/queue.lua:81 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').get_workers` | có | có | có | third_party/copas/copas/queue.lua:212 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').new` | có | có | có | third_party/copas/copas/queue.lua:22 → third_party/copas/copas/queue.lua:14 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').pop` | có | có | có | third_party/copas/copas/queue.lua:56 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').push` | có | có | có | third_party/copas/copas/queue.lua:41 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.queue').stop` | có | có | có | third_party/copas/copas/queue.lua:89 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').destroy` | có | có | có | third_party/copas/copas/semaphore.lua:58 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').get_count` | có | có | có | third_party/copas/copas/semaphore.lua:209 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:38 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').get_wait` | có | có | có | third_party/copas/copas/semaphore.lua:214 | tests/compat_net/oss.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').give` | có | có | có | third_party/copas/copas/semaphore.lua:72 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').new` | có | có | có | third_party/copas/copas/semaphore.lua:22 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:38 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').release_all` | — | có NEW | có | third_party/copas/copas/semaphore.lua:230 | tests/compat_net/oss.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.semaphore').take` | có | có | có | third_party/copas/copas/semaphore.lua:157 → third_party/copas/copas/semaphore.lua:128 | tests/compat_net/matrix_libs.lua; tests/compat_net/oss.lua:38 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('copas.smtp').send` | có | có | có | third_party/copas/copas/smtp.lua:29 → third_party/copas/copas/smtp.lua:9 | tests/compat_net/matrix_ready.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.timer').arm` | có | có | có | third_party/copas/copas/timer.lua:77 → third_party/copas/copas/timer.lua:27 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.timer').cancel` | có | có | có | third_party/copas/copas/timer.lua:97 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('copas.timer').new` | có | có | có | third_party/copas/copas/timer.lua:125 → iOS/AutoBridge.c:1855 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## coxpcall

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('coxpcall').pcall` = `pcall` | có | có | có | Lua/lbaselib.c:485 | tests/compat/image_observed.lua:16; tests/compat/observed_ask28.lua:18; tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua | PC đạt (188 bài) | không | TEST-PASS |  |
| `require('coxpcall').running` = `coroutine.running` | có | có | có | Lua/lcorolib.c:190 | tests/compat/observed_sysmods.lua:117; tests/ffi/observed_ask_ffi.lua; tests/compat_net/oss.lua:41; tests/ffi/dispatch.lua:11 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('coxpcall').xpcall` = `xpcall` | có | có | có | iOS/AutoBridge.c:1855 | tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:26; tests/compat/matrix_pos.lua; tests/ctlflow (C) | PC đạt (8 bài) | không | TEST-PASS |  |

## date

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('date').__call` | có | có | có | third_party/date/date.lua:694 → third_party/date/date.lua:397 | tests/compat/net_modules.lua:5; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('date').daynummax` | có | có | có | third_party/date/date.lua:724 → third_party/date/date.lua:215 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').daynummin` | có | có | có | third_party/date/date.lua:723 → third_party/date/date.lua:215 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').diff` | có | có | có | third_party/date/date.lua:635 → third_party/date/date.lua:392 | tests/compat/net_modules.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('date').epoch` | có | có | có | third_party/date/date.lua:712 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').fmt` | có | có | có | third_party/date/date.lua:722 | tests/compat/net_modules.lua:5; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('date').getcenturyflip` | có | có | có | third_party/date/date.lua:719 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').isleapyear` | có | có | có | third_party/date/date.lua:703 → third_party/date/date.lua:54 | tests/compat/net_modules.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('date').isodate` | có | có | có | third_party/date/date.lua:714 → third_party/date/date.lua:215 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').setcenturyflip` | có | có | có | third_party/date/date.lua:715 → third_party/date/date.lua:213 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').ticks` | có | có | có | third_party/date/date.lua:725 → third_party/date/date.lua:96 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('date').time` | có | có | có | third_party/date/date.lua:685 → third_party/date/date.lua:215 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## ddddocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ddddocr').available_colors` | có | có | có | Lua/compat/image_models.lua:106 | tests/compat/observed_cs.lua:652; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:36 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ddddocr').new` | có | có | có | Lua/compat/image_models.lua:125 → Lua/compat/image_models.lua:114 | tests/compat/observed_n4ml_async.lua:10; tests/compat/matrix_recognizers.lua; tests/ort/recognizers.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ddddocr').slide_comparison` | có | có | có | Lua/compat/image_models.lua:183 → Lua/compat/image_models.lua:174 | tests/compat/observed_cs.lua:8; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:36 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ddddocr').slide_match` | có | có | có | Lua/compat/image_models.lua:175 → Lua/compat/image_models.lua:174 | tests/compat/observed_cs.lua:8; tests/compat/observed_refcv_more.lua; tests/compat/image.lua:37; tests/ort/recognizers.lua:11 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ddddocr').version` | có | có | có | Lua/compat/image_models.lua:101 | tests/compat/image.lua:36; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## dm

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('dm').FindMatrix` | có | có | có | iOS/AutoBridge.c:6378 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:22; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').FindStr` | có | có | có | iOS/AutoBridge.c:6356 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').LoadDict` | có | có | có | iOS/AutoBridge.c:6349 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').Ocr` | có | có | có | iOS/AutoBridge.c:6369 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').SetDict` | có | có | có | iOS/AutoBridge.c:6341 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').SetPath` | có | có | có | iOS/AutoBridge.c:6335 → iOS/AutoBridge.c:6304 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').UseDict` | có | có | có | iOS/AutoBridge.c:6355 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').findMatrix` = `require('dm').FindMatrix` | có | có | có | iOS/AutoBridge.c:6378 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:22; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').findStr` = `require('dm').FindStr` | có | có | có | iOS/AutoBridge.c:6356 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').find_matrix` = `require('dm').FindMatrix` | có | có | có | iOS/AutoBridge.c:6378 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:22; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').find_str` = `require('dm').FindStr` | có | có | có | iOS/AutoBridge.c:6356 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').loadDict` = `require('dm').LoadDict` | có | có | có | iOS/AutoBridge.c:6349 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').load_dict` = `require('dm').LoadDict` | có | có | có | iOS/AutoBridge.c:6349 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').ocr` = `require('dm').Ocr` | có | có | có | iOS/AutoBridge.c:6369 → iOS/AutoBridge.c:6305 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').setDict` = `require('dm').SetDict` | có | có | có | iOS/AutoBridge.c:6341 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').setPath` = `require('dm').SetPath` | có | có | có | iOS/AutoBridge.c:6335 → iOS/AutoBridge.c:6304 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').set_dict` = `require('dm').SetDict` | có | có | có | iOS/AutoBridge.c:6341 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').set_path` = `require('dm').SetPath` | có | có | có | iOS/AutoBridge.c:6335 → iOS/AutoBridge.c:6304 | tests/compat/calls_misc.lua:20; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').useDict` = `require('dm').UseDict` | có | có | có | iOS/AutoBridge.c:6355 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('dm').use_dict` = `require('dm').UseDict` | có | có | có | iOS/AutoBridge.c:6355 → iOS/AutoBridge.c:6303 | tests/compat/calls_misc.lua:21; tests/mdlua (C) | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## ev

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ev').Async.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:82 | tests/compat/observed_objs.lua:14; tests/compat/objs_census.lua:234; tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ev').Child.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:83 | tests/compat/observed_objs.lua:14; tests/compat/objs_census.lua:234 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ev').IO.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:77 | tests/compat/observed_objs.lua:14; tests/compat/objs_census.lua:234; tests/compat_net/ev.lua:12 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ev').Idle.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:81 | tests/compat/observed_objs.lua:7; tests/compat/objs_census.lua:234; tests/compat_net/ev.lua:18; tests/compat_net/matrix_ev.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ev').Loop.new` | có | có | có | Lua/compat/net_ev.lua:145 → Lua/compat/net_ev.lua:26 | tests/compat/observed_objs.lua:17; tests/compat/objs_census.lua:234; tests/compat_net/ev.lua:4; tests/compat_net/matrix_ev.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ev').Signal.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:78 | tests/compat/objs_census.lua:235; tests/compat_net/ev.lua:22 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ev').Stat.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:90 | tests/compat/observed_objs.lua:14; tests/compat/objs_census.lua:235; tests/compat_net/ev.lua:20 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ev').Timer.new` | có | có | có | Lua/compat/net_ev.lua:65 → Lua/compat/net_ev.lua:70 | tests/compat/observed_objs.lua:17; tests/compat/objs_census.lua:235; tests/compat_net/calls_net.lua:76; tests/compat_net/ev.lua:14 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('ev').object_count` | có | có | có | Lua/compat/net_ev.lua:147 | tests/compat_net/ev.lua:25; tests/compat_net/matrix_ev.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ev').version` | có | có | có | Lua/compat/net_ev.lua:146 | tests/compat/observed_cbase.lua:103; tests/compat/observed_refstd_text.lua; tests/compat_net/ev.lua:25 | PC đạt (3 bài) | không | TEST-PASS |  |

## ffi

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ffi').abi` = `ffi.abi` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').addressof` = `ffi.addressof` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').alignof` = `ffi.alignof` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').cast` = `ffi.cast` | — | — | có |  | tests/ffi/observed_ask_cdata.lua:19; tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:12; tests/ffi/calls_ffi.lua:11 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').cdef` = `ffi.cdef` | — | — | có |  | tests/ffi/blocks.lua:11; tests/ffi/calls_ffi.lua:7; tests/ffi/dispatch.lua:3; tests/ffi/enums.lua:2 | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('ffi').copy` = `ffi.copy` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').errno` = `ffi.errno` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').eval` = `ffi.eval` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').fill` = `ffi.fill` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').gc` = `ffi.gc` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').istype` = `ffi.istype` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').load` = `ffi.load` | — | — | có |  | tests/ffi/calls_ffi.lua:8; tests/ffi/matrix_ready.lua:19; tests/ffi/threads.lua:3 | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').metatype` = `ffi.metatype` | — | — | có |  | tests/ffi/calls_ffi.lua:7; tests/ffi/matrix_alien.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').new` = `ffi.new` | — | — | có |  | tests/ffi/observed_ask_cdata.lua; tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:8; tests/ffi/calls_ffi.lua:11 | PC đạt (12 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').offsetof` = `ffi.offsetof` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').sizeof` = `ffi.sizeof` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').string` = `ffi.string` | — | — | có |  | tests/ffi/observed_ask_ffi.lua; tests/ffi/blocks.lua:9; tests/ffi/dispatch.lua:9; tests/ffi/matrix_alien.lua | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').tonumber` = `ffi.tonumber` | — | — | có |  | tests/ffi/observed_ask_ffi.lua:356; tests/ffi/blocks.lua:15; tests/ffi/calls_ffi.lua:11; tests/ffi/enums.lua:4 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').toretval` = `ffi.toretval` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').type` = `ffi.type` | — | — | có |  | tests/ffi/matrix_alien.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('ffi').typeof` = `ffi.typeof` | — | — | có |  | tests/ffi/observed_objc.lua:40; tests/ffi/cdata_order.lua:3; tests/ffi/enums.lua:5; tests/ffi/matrix_alien.lua | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## file

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('file').append` = `file_manager.append` | — | — | có | iOS/AutoBridge.c:2907 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').appends` = `file.appends` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2907 | tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:7 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').attrs` = `file.attrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/borrowed/memory.lua:13; tests/compat/js_origpath.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (11 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').base` = `file_manager.base` | — | — | có | iOS/AutoBridge.c:6091 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').chdir` = `file.chdir` | — | — | có | Lua/compat/std.lua:138 → Lua/compat/std.c:105 | tests/compat/observed_n4sys.lua:24; tests/compat/codex_file.lua:5; tests/compat/codex_json.lua:34; tests/compat/codex_plist.lua:45 | PC đạt (11 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').copy` = `file.copy` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:36; tests/compat/observed_n4sys.lua:12; tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:70 | PC đạt (13 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').crc` = `file.crc32` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').crc32` = `file.crc32` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').currentdir` = `file.currentdir` | — | — | có | Lua/handbook/handbook.lua:229 → iOS/AutoBridge.c:7408 | tests/compat/observed_backends.lua:6; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:5; tests/compat/observed_jsnode.lua:169 | PC đạt (64 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').dir` = `file_manager.dir` | — | — | có | iOS/AutoBridge.c:6089 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').exist` = `file.exists` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat_net/observed_refstd_net.lua | PC đạt (18 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').exists` = `file.exists` | — | — | có | Lua/compat/std.lua:154 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_n4sys.lua:35; tests/compat/observed_spd.lua:33; tests/compat_net/observed_refstd_net.lua | PC đạt (18 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').ext` = `file_manager.ext` | — | — | có | iOS/AutoBridge.c:6090 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').find` = `file.find` | — | — | có | Lua/handbook/handbook.lua:387 → iOS/AutoBridge.c:3031 | tests/compat/observed_cbase.lua:95; tests/compat/observed_n4sys.lua:21; tests/borrowed/memory.lua:10; tests/compat/codex_file.lua:7 | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').find_in_dir` = `file_manager.find_in_dir` | — | — | có | iOS/AutoBridge.c:6081 → iOS/AutoBridge.c:2913 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').get_line` = `file.get_line` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').get_lines` = `file.get_lines` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/borrowed/memory.lua:11 | PC đạt (9 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').insert_line` = `file.insert_line` | — | — | có | Lua/compat/std.lua:177 → Lua/handbook/handbook.lua:371 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/borrowed/memory.lua:12; tests/fileapi (C) | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').insert_lines` = `file.insert_lines` | — | — | có | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 | tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_deletable` = `file.is_deletable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std_proc.c:512 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:33; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_dir` = `file.is_dir` | — | — | có | Lua/compat/std.lua:159 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/compat/std_shell.lua:169; tests/fileapi (C); tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_executable` = `file.is_executable` | — | — | có | Lua/compat/std.lua:163 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_file` = `file.is_file` | — | — | có | Lua/compat/std.lua:160 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_link` = `file_manager.is_link` | — | — | có | iOS/AutoBridge.c:2913 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('file').is_readable` = `file.is_readable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_symlink` = `file.is_symlink` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').is_writable` = `file.is_writable` | — | — | có | Lua/compat/std.lua:162 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').lattrs` = `file.lattrs` | — | — | có | Lua/compat/std.lua:185 → Lua/compat/std.lua:43 | tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:39; tests/hb (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').line_count` = `file.line_count` | — | — | có | Lua/compat/std.lua:173 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:17; tests/compat/observed_files.lua:11; tests/compat/observed_spd.lua:27; tests/compat/codex_file.lua:68 | PC đạt (9 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').link` = `file.link` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/dataapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/device.lua:34 | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').list` = `file.list` | — | — | có | Lua/compat/std.lua:164 → iOS/AutoBridge.c:2977 | tests/compat/observed_n4sys.lua:15; tests/compat/observed_spd.lua:33; tests/apicover (C); tests/borrowed/memory.lua:10 | PC đạt (18 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').md` = `file.md5` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/borrowed/memory.lua:13; tests/compat/codex_file.lua:71; tests/fileapi (C) | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').md5` = `file.md5` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:29; tests/borrowed/memory.lua:13; tests/compat/codex_file.lua:71; tests/fileapi (C) | PC đạt (9 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').mkdir` = `file_manager.mkdir` | — | — | có | iOS/AutoBridge.c:2938 | tests/apicover (C); tests/compat/ts_actions.lua:113; tests/fileapi (C); tests/roothelper (C) | PC đạt (4 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').mkdir_p` = `file.mkdir_p` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:24; tests/compat/observed_cx.lua:3; tests/compat/observed_files.lua:33; tests/compat/observed_jsnode.lua:169 | PC đạt (53 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').mode` = `file_manager.mode` | — | — | có | iOS/AutoBridge.c:2914 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').move` = `file.move` | — | — | có | Lua/compat/std.lua:187 → Lua/compat/std.lua:43 | tests/compat/observed_files.lua:37; tests/compat/observed_n4sys.lua:11; tests/compat/codex_file.lua:70; tests/fileapi (C) | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').mtime` = `file_manager.mtime` | — | — | có | iOS/AutoBridge.c:2917 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').name` = `file_manager.name` | — | — | có | iOS/AutoBridge.c:6088 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').path.add_component` = `path_add_component` | — | — | có | Lua/compat/std.lua:207 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:49 | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.add_extension` = `path_add_extension` | — | — | có | Lua/compat/std.lua:209 → Lua/compat/std.lua:194 | tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.components` = `path_components` | — | — | có | Lua/compat/std.lua:200 → Lua/compat/std.lua:194 | tests/compat_net/observed_netrest.lua:68; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.extension` = `path_extension` | — | — | có | Lua/compat/std.lua:205 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:69; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.find` = `file.path.find` | — | — | có | Lua/compat/std.lua:223 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.last_component` = `path_last_component` | — | — | có | Lua/compat/std.lua:201 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.normalize` = `path_normalize` | — | — | có | Lua/compat/std.lua:217 → Lua/compat/std.lua:194 | tests/compat/observed_cbase.lua:84; tests/compat/observed_files.lua:69; tests/compat/observed_refstd_file.lua; tests/compat/codex_file.lua:7 | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.remove_extension` = `path_remove_extension` | — | — | có | Lua/compat/std.lua:206 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.remove_last_component` = `path_remove_last_component` | — | — | có | Lua/compat/std.lua:202 → Lua/compat/std.lua:194 | tests/compat/codex_file.lua:7; tests/compat/matrix_ts.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').path.resolve_symlinks` = `path_resolve_symlinks` | — | — | có | Lua/compat/std.lua:219 → iOS/AutoBridge.c:1971 | tests/compat/observed_cbase.lua:84; tests/compat/codex_file.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').read` = `file_manager.read` | — | — | có | iOS/AutoBridge.c:2878 | tests/borrowed/memory.lua:11; tests/compat_net/http.lua:25; tests/dataapi (C); tests/fileapi (C) | PC đạt (16 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').read_lines` = `file_manager.read_lines` | — | — | có | iOS/AutoBridge.c:3070 | tests/borrowed/memory.lua:11; tests/fileapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').reads` = `file.reads` | — | — | có | Lua/compat/std.lua:155 → iOS/AutoBridge.c:2878 | tests/compat/observed_1223.lua:14; tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat_net/observed_refstd_net.lua | PC đạt (34 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').relative` = `file_manager.relative` | — | — | có | iOS/AutoBridge.c:6101 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').remove` = `file.remove` | — | — | có | Lua/compat/std.lua:190 → Lua/compat/std.lua:43 | tests/compat/observed_backends.lua:37; tests/compat/observed_files.lua:33; tests/compat/observed_n4sys.lua:49; tests/apicover (C) | PC đạt (33 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').remove_line` = `file.remove_line` | — | — | có | Lua/compat/std.lua:174 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').save` = `file_manager.save` | — | — | có | iOS/AutoBridge.c:6100 → iOS/AutoBridge.c:2906 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').set_line` = `file.set_line` | — | — | có | Lua/compat/std.lua:176 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:14; tests/compat/observed_files.lua:11; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').set_lines` = `file.set_lines` | — | — | có | Lua/compat/std.lua:183 → Lua/handbook/handbook.lua:378 | tests/borrowed/memory.lua:12; tests/compat/codex_file.lua:64; tests/fileapi (C); tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').sha` = `file.sha1` | — | — | có | Lua/compat/std.lua:171 → Lua/compat/std.lua:43 | tests/compat/codex_file.lua:72; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').sha1` = `file.sha1` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/codex_file.lua:72; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').sha256` = `file.sha256` | — | — | có | Lua/compat/std.lua:76 → Lua/compat/std.lua:43 | tests/compat/matrix_pos.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').sha512` = `file.sha512` | — | — | có | Lua/compat/std.lua:169 → Lua/compat/std.lua:43 | tests/compat/observed_refstd_file.lua; tests/compat/observed_spd.lua:29 | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').size` = `file.size` | — | — | có | Lua/compat/std.lua:72 → Lua/compat/std.lua:43 | tests/compat/observed_spd.lua:28; tests/compat_net/observed_n4net.lua:36; tests/compat/std_new.lua:17; tests/compat_net/download.lua:23 | PC đạt (15 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').touch` = `file.touch` | — | — | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_files.lua:69; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').type` = `file_manager.type` | — | — | có | iOS/AutoBridge.c:6092 → iOS/AutoBridge.c:2913 | tests/fileapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').unzip` = `file.unzip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/handbook (C) | PC đạt (10 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').write` = `file_manager.write` | — | — | có | iOS/AutoBridge.c:2906 | tests/apicover (C); tests/borrowed/memory.lua:3; tests/compat/system.lua:49; tests/compat/system_root.lua:24 | PC đạt (22 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('file').writes` = `file.writes` | — | — | có | Lua/compat/std.lua:158 → iOS/AutoBridge.c:2906 | tests/compat/observed_1223.lua:14; tests/compat/observed_cy.lua:42; tests/compat/observed_n4net.lua:33; tests/compat/observed_names2.lua:4 | PC đạt (39 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('file').zip` = `file.zip` | — | — | có | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 | tests/compat/observed_1223.lua:18; tests/compat/observed_files.lua:60; tests/compat/codex_file.lua:73; tests/compat/std_more.lua:48 | PC đạt (12 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## iconv

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('iconv').iconv` | có | có | có | third_party/lua-iconv/luaiconv.c:118 | tests/extlibs/iconv.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('iconv').new` | có | có | có | third_party/lua-iconv/luaiconv.c:96 | tests/extlibs/iconv.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('iconv').open` = `require('iconv').new` | có | có | có | third_party/lua-iconv/luaiconv.c:96 | tests/extlibs/iconv.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

## image.cv

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('image.cv')._of` | — | — | có | Lua/compat/image_cv.lua:352 → Lua/compat/image_cv.c:98 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('image.cv').absdiff` = `cv.mat:absdiff` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').adaptive_threshold` = `cv.mat:adaptive_threshold` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').add` = `cv.mat:add` | có | có | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').add_weighted` = `cv.mat:add_weighted` | có | có | có | Lua/compat/image_cv.lua:94 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').approx_poly_dp` | có | có | có | Lua/compat/image_cv.lua:269 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').arc_length` | có | có | có | Lua/compat/image_cv.lua:267 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').aruco.detect_markers` | — | có NEW | có | Lua/compat/image_cv_obj.lua:130 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_obj.lua:64; tests/compat/observed_refcv.lua; tests/cvobj/ar.lua:8 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').bilateral_filter` = `cv.mat:bilateral_filter` | có | có | có | Lua/compat/image_cv.lua:139 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').binarization` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').binarization_copy` | có | có | có | Lua/compat/image_cv.lua:342 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').binarize` | có | có | có | Lua/compat/image_cv.lua:342 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').binarize_copy` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').binaryzation` | có | có | có | Lua/compat/image_cv.lua:342 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').binaryzation_copy` | có | có | có | Lua/compat/image_cv.lua:342 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').bitwise_and` = `cv.mat:bitwise_and` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').bitwise_not` = `cv.mat:bitwise_not` | có | có | có | Lua/compat/image_cv.lua:92 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').bitwise_or` = `cv.mat:bitwise_or` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').bitwise_xor` = `cv.mat:bitwise_xor` | có | có | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').blur` = `cv.mat:blur` | có | có | có | Lua/compat/image_cv.lua:131 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').bounding_rect` | có | có | có | Lua/compat/image_cv.lua:268 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/image.lua:23 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').box_points` | có | có | có | Lua/compat/image_cv.lua:61 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:881; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').calc_hist` = `cv.mat:calc_hist` | có | có | có | Lua/compat/image_cv.lua:233 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_more.lua:381; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').calib3d.estimate_affine_2d` | — | có NEW | có | Lua/compat/image_cv_feat.lua:67 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:17; tests/compat/observed_known28.lua:98; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').calib3d.estimate_affine_partial_2d` | — | có NEW | có | Lua/compat/image_cv_feat.lua:67 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:17; tests/compat/observed_known28.lua:98; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').calib3d.find_homography` | — | có NEW | có | Lua/compat/image_cv_feat.lua:67 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:17; tests/compat/observed_known28.lua:98; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').canny` = `cv.mat:canny` | có | có | có | Lua/compat/image_cv.lua:175 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').cart_to_polar` = `cv.mat:cart_to_polar` | có | có | có | Lua/compat/image_cv.lua:101 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').circle` = `cv.mat:circle` | có | có | có | Lua/compat/image_cv.lua:308 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:843; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').clahe` = `cv.mat:clahe` | có | có | có | Lua/compat/image_cv.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').compare` = `cv.mat:compare` | có | có | có | Lua/compat/image_cv.lua:96 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:74; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').compare_hist` = `cv.mat:compare_hist` | có | có | có | Lua/compat/image_cv.lua:235 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:490; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').compare_image` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').connected_components_with_stats` = `cv.mat:connected_components_with_stats` | có | có | có | Lua/compat/image_cv.lua:239 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').contour_area` | có | có | có | Lua/compat/image_cv.lua:266 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14; tests/compat/image.lua:23; tests/device/image_check.lua:61 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').convert_scale_abs` = `cv.mat:convert_scale_abs` | có | có | có | Lua/compat/image_cv.lua:97 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').convex_hull` | có | có | có | Lua/compat/image_cv.lua:282 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').copy_make_border` = `cv.mat:copy_make_border` | có | có | có | Lua/compat/image_cv.lua:199 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:348; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').copy_to` = `cv.mat:copy_to` | có | có | có | Lua/compat/image_cv.lua:105 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.absdiff` | — | có NEW | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.add` | — | có NEW | có | Lua/compat/image_cv.lua:89 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.add_weighted` | — | có NEW | có | Lua/compat/image_cv.lua:94 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.bitwise_and` | — | có NEW | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.bitwise_not` | — | có NEW | có | Lua/compat/image_cv.lua:92 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:6; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').core.bitwise_or` | — | có NEW | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_mask.lua:6; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.bitwise_xor` | — | có NEW | có | Lua/compat/image_cv.lua:421 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.cart_to_polar` | — | có NEW | có | Lua/compat/image_cv.lua:101 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.compare` | — | có NEW | có | Lua/compat/image_cv.lua:96 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:74; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.convert_scale_abs` | — | có NEW | có | Lua/compat/image_cv.lua:97 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.copy_make_border` | — | có NEW | có | Lua/compat/image_cv.lua:199 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:348; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.copy_to` | — | có NEW | có | Lua/compat/image_cv.lua:105 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.count_non_zero` | — | có NEW | có | Lua/compat/image_cv.lua:229 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_video.lua:163; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').core.divide` | — | có NEW | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.extract_channel` | — | có NEW | có | Lua/compat/image_cv.lua:210 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/stopheavy (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.find_non_zero` | — | có NEW | có | Lua/compat/image_cv.lua:230 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.flip` | — | có NEW | có | Lua/compat/image_cv.lua:194 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:189; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.hconcat` | — | có NEW | có | Lua/compat/image_cv.lua:197 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.in_range` | — | có NEW | có | Lua/compat/image_cv.lua:98 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.insert_channel` | — | có NEW | có | Lua/compat/image_cv.lua:211 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:719; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.magnitude` | — | có NEW | có | Lua/compat/image_cv.lua:99 → Lua/compat/image_cv.c:106 | tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.mean` | — | có NEW | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.mean_std_dev` | — | có NEW | có | Lua/compat/image_cv.lua:227 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.merge` | — | có NEW | có | Lua/compat/image_cv.lua:209 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.min_max_loc` | — | có NEW | có | Lua/compat/image_cv.lua:231 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').core.multiply` | — | có NEW | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.norm` | — | có NEW | có | Lua/compat/image_cv.lua:112 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:8; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.normalize` | — | có NEW | có | Lua/compat/image_cv.lua:115 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:349; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.perspective_transform` | — | có NEW | có | Lua/compat/image_cv.lua:257 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.phase` | — | có NEW | có | Lua/compat/image_cv.lua:100 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.polar_to_cart` | — | có NEW | có | Lua/compat/image_cv.lua:102 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').core.reduce` | — | có NEW | có | Lua/compat/image_cv.lua:232 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.repeat` | — | có NEW | có | Lua/compat/image_cv.lua:198 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.rotate` | — | có NEW | có | Lua/compat/image_cv.lua:195 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:188; tests/compat/observed_cv_obj.lua:69; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.set_to` | — | có NEW | có | Lua/compat/image_cv.lua:103 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1195; tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua; tests/compat/image.lua:24 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').core.split` | — | có NEW | có | Lua/compat/image_cv.lua:208 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').core.subtract` | — | có NEW | có | Lua/compat/image_cv.lua:418 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.sum` | — | có NEW | có | Lua/compat/image_cv.lua:228 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:1195; tests/compat/observed_n4screen.lua:68; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').core.transform` | — | có NEW | có | Lua/compat/image_cv.lua:256 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.transpose` | — | có NEW | có | Lua/compat/image_cv.lua:193 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').core.vconcat` | — | có NEW | có | Lua/compat/image_cv.lua:197 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').count_non_zero` = `cv.mat:count_non_zero` | có | có | có | Lua/compat/image_cv.lua:229 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_video.lua:163; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').create_hanning_window` | có | có | có | Lua/compat/image_cv.lua:221 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').cvt_color` = `cv.mat:cvt_color` | có | có | có | Lua/compat/image_cv.lua:214 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:429; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:143; tests/device/image_check.lua:61 | PC đạt (17 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').detect_templates` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').dilate` = `cv.mat:dilate` | có | có | có | Lua/compat/image_cv.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:12; tests/compat/observed_cvn.lua:487; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').distance_transform` = `cv.mat:distance_transform` | có | có | có | Lua/compat/image_cv.lua:178 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').divide` = `cv.mat:divide` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').draw_contours` = `cv.mat:draw_contours` | có | có | có | Lua/compat/image_cv.lua:314 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').equalize_hist` = `cv.mat:equalize_hist` | có | có | có | Lua/compat/image_cv.lua:176 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').erode` = `cv.mat:erode` | có | có | có | Lua/compat/image_cv.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').extract_channel` = `cv.mat:extract_channel` | có | có | có | Lua/compat/image_cv.lua:210 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/stopheavy (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.akaze` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:92 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:34; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:23; tests/cvfeat/cases.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.bf_matcher` | — | có NEW | có | Lua/compat/image_cv_feat.lua:78 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_brisk.lua:111; tests/compat/observed_cv_feat.lua:107; tests/compat/observed_cv_feat2.lua:114; tests/compat/observed_refcv.lua | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.brisk` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:85 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_brisk.lua:100; tests/compat/observed_refcv.lua; tests/compat/observed_tmpl2.lua:48; tests/cvfeat/cases.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.flann_matcher` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:61 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_brisk.lua:111; tests/compat/observed_cv_feat2.lua:109; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:33 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.orb` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:78 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:34; tests/compat/observed_cv_feat2.lua:113; tests/compat/observed_cv_sift.lua:35; tests/compat/observed_cv_surf.lua:32 | PC đạt (14 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.sift` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:71 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_sift.lua:35; tests/compat/observed_refcv.lua; tests/compat/observed_tmpl2.lua:48; tests/compat/csafe.lua:23 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').features2d.simple_blob_detector` | — | có NEW | có | Lua/compat/image_cv_feat.lua:144 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:144; tests/compat/observed_refcv.lua; tests/compat/objs_census.lua:230; tests/cvfeat/cases.lua:13 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').fill_poly` = `cv.mat:fill_poly` | có | có | có | Lua/compat/image_cv.lua:311 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:845; tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').find_contours` = `cv.mat:find_contours` | có | có | có | Lua/compat/image_cv.lua:262 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/device/image_check.lua:61 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').find_image` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:511; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').find_image_old` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').find_non_zero` = `cv.mat:find_non_zero` | có | có | có | Lua/compat/image_cv.lua:230 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').find_polygon` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').find_shapes` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('image.cv').fit_ellipse` | có | có | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').fit_ellipse_ams` | có | có | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').fit_ellipse_direct` | có | có | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').fit_line` | có | có | có | Lua/compat/image_cv.lua:293 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').flip` = `cv.mat:flip` | có | có | có | Lua/compat/image_cv.lua:194 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:189; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').flood_fill` = `cv.mat:flood_fill` | có | có | có | Lua/compat/image_cv.lua:322 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/image.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').from_image` | có | có | có | Lua/compat/image_cv.lua:73 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:120 | PC đạt (20 bài) | không | TEST-PASS |  |
| `require('image.cv').gaussian_blur` = `cv.mat:gaussian_blur` | có | có | có | Lua/compat/image_cv.lua:133 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/device/image_check.lua:62 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').get_affine_transform` | có | có | có | Lua/compat/image_cv.lua:254 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').get_perspective_transform` | có | có | có | Lua/compat/image_cv.lua:254 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:435; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').get_rect_sub_pix` = `cv.mat:get_rect_sub_pix` | có | có | có | Lua/compat/image_cv.lua:200 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').get_rotation_matrix_2d` | có | có | có | Lua/compat/image_cv.lua:255 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').get_structuring_element` | có | có | có | Lua/compat/image_cv.lua:160 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').get_text_size` | có | có | có | Lua/compat/image_cv.lua:317 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/device/image_check.lua:62 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').good_features_to_track` = `cv.mat:good_features_to_track` | có | có | có | Lua/compat/image_cv.lua:333 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').hconcat` | có | có | có | Lua/compat/image_cv.lua:197 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').hough_circles` = `cv.mat:hough_circles` | có | có | có | Lua/compat/image_cv.lua:329 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/review_core.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').hough_lines_p` = `cv.mat:hough_lines_p` | có | có | có | Lua/compat/image_cv.lua:327 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').hu_moments` = `cv.mat:hu_moments` | có | có | có | Lua/compat/image_cv.lua:284 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').img_hash.average_hash` | — | có NEW | có | Lua/compat/image_cv_more.lua:166 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').img_hash.block_mean_hash` | — | có NEW | có | Lua/compat/image_cv_more.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').img_hash.compare` | — | có NEW | có | Lua/compat/image_cv_more.lua:182 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').img_hash.p_hash` | — | có NEW | có | Lua/compat/image_cv_more.lua:169 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgcodecs.imdecode` | — | có NEW | có | Lua/compat/image_cv_more.lua:330 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_cv_video.lua:205; tests/compat/observed_known28.lua:66; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgcodecs.imencode` | — | có NEW | có | Lua/compat/image_cv_more.lua:250 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:588; tests/compat/observed_cv_video.lua:207; tests/compat/observed_known28.lua:65; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgcodecs.imread` | — | có NEW | có | Lua/compat/image_cv_more.lua:332 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgcodecs.imwrite` | — | có NEW | có | Lua/compat/image_cv_more.lua:255 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.adaptive_threshold` | — | có NEW | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.approx_poly_dp` | — | có NEW | có | Lua/compat/image_cv.lua:269 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.arc_length` | — | có NEW | có | Lua/compat/image_cv.lua:267 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.bilateral_filter` | — | có NEW | có | Lua/compat/image_cv.lua:139 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.blur` | — | có NEW | có | Lua/compat/image_cv.lua:131 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.bounding_rect` | — | có NEW | có | Lua/compat/image_cv.lua:268 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/image.lua:23 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.box_points` | — | có NEW | có | Lua/compat/image_cv.lua:61 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:881; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.calc_back_project` | — | có NEW | có | Lua/compat/image_cv_more.lua:136 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.calc_hist` | — | có NEW | có | Lua/compat/image_cv.lua:233 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cv_more.lua:381; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.canny` | — | có NEW | có | Lua/compat/image_cv.lua:175 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.circle` | — | có NEW | có | Lua/compat/image_cv.lua:308 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:843; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.clahe` | — | có NEW | có | Lua/compat/image_cv.lua:177 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.compare_hist` | — | có NEW | có | Lua/compat/image_cv.lua:235 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:490; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.connected_components_with_stats` | — | có NEW | có | Lua/compat/image_cv.lua:239 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:27 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.contour_area` | — | có NEW | có | Lua/compat/image_cv.lua:266 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14; tests/compat/image.lua:23 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.convex_hull` | — | có NEW | có | Lua/compat/image_cv.lua:282 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.corner_sub_pix` | — | có NEW | có | Lua/compat/image_cv_more.lua:147 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:493; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.create_hanning_window` | — | có NEW | có | Lua/compat/image_cv.lua:221 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.cvt_color` | — | có NEW | có | Lua/compat/image_cv.lua:214 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:429; tests/compat/observed_cv_akaze.lua:31; tests/compat/observed_cv_brisk.lua:33; tests/compat/observed_cv_feat.lua:143 | PC đạt (17 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.dilate` | — | có NEW | có | Lua/compat/image_cv.lua:163 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:12; tests/compat/observed_cvn.lua:487; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.distance_transform` | — | có NEW | có | Lua/compat/image_cv.lua:178 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.draw_contours` | — | có NEW | có | Lua/compat/image_cv.lua:314 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.equalize_hist` | — | có NEW | có | Lua/compat/image_cv.lua:176 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.erode` | — | có NEW | có | Lua/compat/image_cv.lua:162 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:14; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.fill_poly` | — | có NEW | có | Lua/compat/image_cv.lua:311 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:845; tests/compat/observed_cvn.lua:1350; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.filter_2d` | — | có NEW | có | Lua/compat/image_cv_more.lua:113 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.find_contours` | — | có NEW | có | Lua/compat/image_cv.lua:262 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.fit_ellipse` | — | có NEW | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.fit_ellipse_ams` | — | có NEW | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.fit_ellipse_direct` | — | có NEW | có | Lua/compat/image_cv.lua:493 → Lua/compat/image_cv.c:106 | tests/compat/observed_refcv.lua; tests/compat/matrix_rest.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.fit_line` | — | có NEW | có | Lua/compat/image_cv.lua:293 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.flood_fill` | — | có NEW | có | Lua/compat/image_cv.lua:322 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua; tests/compat/image.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.gaussian_blur` | — | có NEW | có | Lua/compat/image_cv.lua:133 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_affine_transform` | — | có NEW | có | Lua/compat/image_cv.lua:254 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_perspective_transform` | — | có NEW | có | Lua/compat/image_cv.lua:254 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:435; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_rect_sub_pix` | — | có NEW | có | Lua/compat/image_cv.lua:200 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_rotation_matrix_2d` | — | có NEW | có | Lua/compat/image_cv.lua:255 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_structuring_element` | — | có NEW | có | Lua/compat/image_cv.lua:160 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.get_text_size` | — | có NEW | có | Lua/compat/image_cv.lua:317 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.good_features_to_track` | — | có NEW | có | Lua/compat/image_cv.lua:333 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.grab_cut` | — | có NEW | có | Lua/compat/image_cv_obj.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_obj.lua:80; tests/compat/observed_refcv.lua; tests/cvobj/gc.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.hough_circles` | — | có NEW | có | Lua/compat/image_cv.lua:329 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/review_core.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.hough_lines` | — | có NEW | có | Lua/compat/image_cv_more.lua:130 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.hough_lines_p` | — | có NEW | có | Lua/compat/image_cv.lua:327 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:10 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.hu_moments` | — | có NEW | có | Lua/compat/image_cv.lua:284 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.intersect_convex_convex` | — | có NEW | có | Lua/compat/image_cv.lua:300 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.laplacian` | — | có NEW | có | Lua/compat/image_cv.lua:155 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.line` | — | có NEW | có | Lua/compat/image_cv.lua:305 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1195; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.line_segment_detector` | — | có NEW | có | Lua/compat/image_cv_obj.lua:44 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_obj.lua:47; tests/compat/observed_refcv.lua; tests/handbook (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.match_shapes` | — | có NEW | có | Lua/compat/image_cv.lua:285 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.match_template` | — | có NEW | có | Lua/compat/image_cv.lua:326 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:206; tests/compat/observed_refcv.lua; tests/compat/image.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.median_blur` | — | có NEW | có | Lua/compat/image_cv.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.min_area_rect` | — | có NEW | có | Lua/compat/image_cv.lua:287 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.min_enclosing_circle` | — | có NEW | có | Lua/compat/image_cv.lua:289 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.min_enclosing_triangle` | — | có NEW | có | Lua/compat/image_cv.lua:290 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.moments` | — | có NEW | có | Lua/compat/image_cv.lua:283 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.morphology_ex` | — | có NEW | có | Lua/compat/image_cv.lua:166 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.phase_correlate` | — | có NEW | có | Lua/compat/image_cv.lua:336 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:21 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.point_polygon_test` | — | có NEW | có | Lua/compat/image_cv.lua:297 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.polylines` | — | có NEW | có | Lua/compat/image_cv.lua:310 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.put_text` | — | có NEW | có | Lua/compat/image_cv.lua:319 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1290; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.pyr_down` | — | có NEW | có | Lua/compat/image_cv.lua:203 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.pyr_up` | — | có NEW | có | Lua/compat/image_cv.lua:204 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.rectangle` | — | có NEW | có | Lua/compat/image_cv.lua:306 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cvn.lua:715; tests/compat/observed_new1225.lua:48 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.remap` | — | có NEW | có | Lua/compat/image_cv.lua:192 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.resize` | — | có NEW | có | Lua/compat/image_cv.lua:181 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:164; tests/compat/observed_cv_warp.lua:20; tests/compat/observed_cvn.lua:10 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.rotated_rectangle_intersection` | — | có NEW | có | Lua/compat/image_cv.lua:301 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.scharr` | — | có NEW | có | Lua/compat/image_cv.lua:152 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.sep_filter_2d` | — | có NEW | có | Lua/compat/image_cv_more.lua:120 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.sobel` | — | có NEW | có | Lua/compat/image_cv.lua:147 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.threshold` | — | có NEW | có | Lua/compat/image_cv.lua:123 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10 | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.warp_affine` | — | có NEW | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cv_warp.lua:24; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.warp_perspective` | — | có NEW | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').imgproc.watershed` | — | có NEW | có | Lua/compat/image_cv_more.lua:156 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').in_range` = `cv.mat:in_range` | có | có | có | Lua/compat/image_cv.lua:98 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:4; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').insert_channel` = `cv.mat:insert_channel` | có | có | có | Lua/compat/image_cv.lua:211 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:719; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').intersect_convex_convex` | có | có | có | Lua/compat/image_cv.lua:300 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').is` | có | có | có | Lua/compat/image_cv.lua:548 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:46; tests/compat/observed_refcv.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').laplacian` = `cv.mat:laplacian` | có | có | có | Lua/compat/image_cv.lua:155 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').line` = `cv.mat:line` | có | có | có | Lua/compat/image_cv.lua:305 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1195; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:58 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').magnitude` = `cv.mat:magnitude` | có | có | có | Lua/compat/image_cv.lua:99 → Lua/compat/image_cv.c:106 | tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.eye` | — | có NEW | có | Lua/compat/image_cv_more.lua:56 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.from_bytes` | — | có NEW | có | Lua/compat/image_cv_more.lua:62 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:7; tests/compat/observed_cv_more.lua:16; tests/compat/observed_cv_obj.lua:108; tests/compat/observed_cv_video.lua:147 | PC đạt (14 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.from_table` | — | có NEW | có | Lua/compat/image_cv_more.lua:57 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:130; tests/compat/observed_cv_feat2.lua:100; tests/compat/observed_cv_more.lua:16; tests/compat/observed_cv_video.lua:104 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.is` | có | có | có | Lua/compat/image_cv.lua:12 → Lua/compat/image_cv.c:29 | tests/compat/observed_cv_more.lua:11; tests/compat/observed_refcv.lua; tests/compat/image.lua:19; tests/cvmat/ours.lua:4 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.ones` | — | có NEW | có | Lua/compat/image_cv_more.lua:55 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_more.lua:16; tests/compat/observed_cv_video.lua:92; tests/compat/observed_refcv.lua; tests/stopheavy (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').mat.zeros` | — | có NEW | có | Lua/compat/image_cv_more.lua:54 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_akaze.lua:23; tests/compat/observed_cv_brisk.lua:25; tests/compat/observed_cv_feat2.lua:22; tests/compat/observed_cv_h264.lua:23 | PC đạt (15 bài) | không | TEST-PASS |  |
| `require('image.cv').match_shapes` | có | có | có | Lua/compat/image_cv.lua:285 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').match_template` = `cv.mat:match_template` | có | có | có | Lua/compat/image_cv.lua:326 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:206; tests/compat/observed_refcv.lua; tests/compat/image.lua:25; tests/device/image_check.lua:62 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').mean` = `cv.mat:mean` | có | có | có | Lua/compat/image_cv.lua:141 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48; tests/device/image_check.lua:62 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').mean_std_dev` = `cv.mat:mean_std_dev` | có | có | có | Lua/compat/image_cv.lua:227 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').median_blur` = `cv.mat:median_blur` | có | có | có | Lua/compat/image_cv.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').merge` | có | có | có | Lua/compat/image_cv.lua:209 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').min_area_rect` | có | có | có | Lua/compat/image_cv.lua:287 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14; tests/device/image_check.lua:67 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').min_enclosing_circle` | có | có | có | Lua/compat/image_cv.lua:289 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:918; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14; tests/device/image_check.lua:67 | PC đạt (5 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').min_enclosing_triangle` | có | có | có | Lua/compat/image_cv.lua:290 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').min_max_loc` = `cv.mat:min_max_loc` | có | có | có | Lua/compat/image_cv.lua:231 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48; tests/device/image_check.lua:62 | PC đạt (6 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').moments` = `cv.mat:moments` | có | có | có | Lua/compat/image_cv.lua:283 → iOS/AutoBridge.c:4078 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:14 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').morphology_ex` = `cv.mat:morphology_ex` | có | có | có | Lua/compat/image_cv.lua:166 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').multiply` = `cv.mat:multiply` | có | có | có | Lua/compat/image_cv.lua:93 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').new_paddle_ocr` | có | có | có | Lua/compat/image_paddle.lua:115 → Lua/compat/image_cv.c:106 | tests/paddle/real.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('image.cv').new_paddle_yolov3` | có | có | có | Lua/compat/image_paddle.lua:148 → Lua/compat/image_cv.c:106 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('image.cv').new_paddle_yolov3_object_detector` = `require('image.cv').new_paddle_yolov3` | có | có | có | Lua/compat/image_paddle.lua:152 → Lua/compat/image_cv.c:106 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('image.cv').norm` = `cv.mat:norm` | có | có | có | Lua/compat/image_cv.lua:112 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:8; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').normalize` = `cv.mat:normalize` | có | có | có | Lua/compat/image_cv.lua:115 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:349; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').objdetect.cascade_classifier` | — | có NEW | có | Lua/compat/image_cv_obj.lua:269 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:77; tests/compat/observed_cv_obj.lua:101; tests/cvobj/cc.lua:9 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').objdetect.hog_descriptor` | — | có NEW | có | Lua/compat/image_cv_obj.lua:352 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_hog.lua:19; tests/compat/observed_refcv.lua; tests/compat/objs_census.lua:228; tests/cvobj/hog.lua:10 | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('image.cv').objdetect.qr_code_detector` | — | có NEW | có | Lua/compat/image_cv_feat.lua:165 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:176; tests/compat/observed_refcv.lua; tests/compat/objs_census.lua:229; tests/extlibs-ssl (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('image.cv').paddle_ocr` | có | có | có | Lua/compat/image_paddle.lua:124 → Lua/compat/image_cv.c:106 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('image.cv').paddle_ocr_init` | có | có | có | Lua/compat/image_paddle.lua:118 → Lua/compat/image_cv.c:106 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: paddle_ocr_init: an error occurred loading the model | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('image.cv').perspective_transform` | có | có | có | Lua/compat/image_cv.lua:257 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').phase` = `cv.mat:phase` | có | có | có | Lua/compat/image_cv.lua:100 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:72; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').phase_correlate` = `cv.mat:phase_correlate` | có | có | có | Lua/compat/image_cv.lua:336 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_refcv.lua; tests/compat/csafe.lua:21 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').point_polygon_test` | có | có | có | Lua/compat/image_cv.lua:297 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').polar_to_cart` = `cv.mat:polar_to_cart` | có | có | có | Lua/compat/image_cv.lua:102 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').polylines` = `cv.mat:polylines` | có | có | có | Lua/compat/image_cv.lua:310 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:844; tests/compat/observed_cvn.lua:1291; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').put_text` = `cv.mat:put_text` | có | có | có | Lua/compat/image_cv.lua:319 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1290; tests/compat/observed_refcv.lua; tests/device/image_check.lua:62 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').pyr_down` = `cv.mat:pyr_down` | có | có | có | Lua/compat/image_cv.lua:203 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').pyr_up` = `cv.mat:pyr_up` | có | có | có | Lua/compat/image_cv.lua:204 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').rectangle` = `cv.mat:rectangle` | có | có | có | Lua/compat/image_cv.lua:306 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:509; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cvn.lua:715; tests/compat/observed_new1225.lua:48; tests/device/image_check.lua:61 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').reduce` = `cv.mat:reduce` | có | có | có | Lua/compat/image_cv.lua:232 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:9; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').remap` = `cv.mat:remap` | có | có | có | Lua/compat/image_cv.lua:192 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:49 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').repeat` = `cv.mat:repeat` | có | có | có | Lua/compat/image_cv.lua:198 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/observed_refcv_more.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').resize` = `cv.mat:resize` | có | có | có | Lua/compat/image_cv.lua:181 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:164; tests/compat/observed_cv_warp.lua:20; tests/compat/observed_cvn.lua:10 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').resize_copy` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').rotate` = `cv.mat:rotate` | có | có | có | Lua/compat/image_cv.lua:195 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_feat.lua:188; tests/compat/observed_cv_obj.lua:69; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').rotated_rectangle_intersection` | có | có | có | Lua/compat/image_cv.lua:301 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:510; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').scharr` = `cv.mat:scharr` | có | có | có | Lua/compat/image_cv.lua:152 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').set_to` = `cv.mat:set_to` | có | có | có | Lua/compat/image_cv.lua:103 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1195; tests/compat/observed_mask.lua:8; tests/compat/observed_refcv.lua; tests/compat/image.lua:24 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').sobel` = `cv.mat:sobel` | có | có | có | Lua/compat/image_cv.lua:147 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').split` = `cv.mat:split` | có | có | có | Lua/compat/image_cv.lua:208 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').stitch_long` | có | có | có | Lua/compat/image_cv.lua:345 → Lua/compat/image_cv.c:106 | tests/compat/observed_stitchlong.lua:5; tests/compat/image.lua:28 | PC đạt (2 bài) | không | MISMATCH | ghép khác bản gốc: hai trang 110 và 130 dòng chung 40 dòng, bản gốc ra 190 dòng, ở đây đúng 200; hai trang y hệt: 214 và 200; khác bề rộng: bản gốc vẫn ghép, ở đây nil và lý do (tests/compat/observed_stitchlong.lua) |
| `require('image.cv').subtract` = `cv.mat:subtract` | có | có | có | Lua/compat/image_cv.lua:418 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:70; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').sum` = `cv.mat:sum` | có | có | có | Lua/compat/image_cv.lua:228 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:1195; tests/compat/observed_n4screen.lua:68; tests/compat/observed_new1225.lua:48 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').threshold` = `cv.mat:threshold` | có | có | có | Lua/compat/image_cv.lua:123 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:159; tests/compat/observed_cv_warp.lua:16; tests/compat/observed_cvn.lua:10; tests/device/image_check.lua:61 | PC đạt (9 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('image.cv').to_image` = `cv.mat:to_image` | có | có | có | Lua/compat/image_cv.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua; tests/compat/observed_cvn.lua:10; tests/compat/observed_mask.lua:5; tests/compat/observed_new1225.lua:46 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('image.cv').to_shapes` | có | có | có | Lua/compat/image_cv.lua:339 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:1353; tests/compat/observed_refcv.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('image.cv').transform` | có | có | có | Lua/compat/image_cv.lua:256 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').transpose` = `cv.mat:transpose` | có | có | có | Lua/compat/image_cv.lua:193 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:48; tests/compat/observed_refcv.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').type` | có | có | có | Lua/compat/image_cv.lua:548 → iOS/AutoBridge.c:4078 | tests/compat/observed_cs.lua:431; tests/compat/observed_cvn.lua:10; tests/compat/observed_new1225.lua:46; tests/compat/observed_refcv.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').vconcat` | có | có | có | Lua/compat/image_cv.lua:197 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:26 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').version` | có | có | có | Lua/compat/image_cv.lua:72 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/compat/image.lua:19 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').video.background_subtractor_knn` | — | có NEW | có | Lua/compat/image_cv_video.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:151; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:30 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').video.background_subtractor_mog2` | — | có NEW | có | Lua/compat/image_cv_video.lua:138 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:150; tests/compat/observed_refcv.lua; tests/compat/objs_census.lua:228; tests/cvvideo/gen.lua:30 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('image.cv').video.calc_optical_flow_farneback` | — | có NEW | có | Lua/compat/image_cv_video.lua:74 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:109; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:22 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').video.calc_optical_flow_pyr_lk` | — | có NEW | có | Lua/compat/image_cv_video.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:134; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:16; tests/stopheavy (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').video.find_transform_ecc` | — | có NEW | có | Lua/compat/image_cv_video.lua:94 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_video.lua:103; tests/compat/observed_known28.lua:40; tests/compat/observed_refcv.lua; tests/cvvideo/gen.lua:19 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('image.cv').videoio.open_file` | — | có NEW | có | Lua/compat/image_cv_video.lua:255 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:41; tests/compat/observed_cv_video.lua:192; tests/compat/observed_refcv.lua:50; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('image.cv').videoio.open_writer` | — | có NEW | có | Lua/compat/image_cv_video.lua:185 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_h264.lua:23; tests/compat/observed_cv_video.lua:181; tests/compat/observed_refcv.lua:50; tests/compat/objs_census.lua:227 | PC đạt (8 bài) | không | INCOMPLETE | trên PC chỉ có MJPG; MP4/MOV do AVFoundation, chỉ có trên iOS (docs/ORIGINAL-20261225.md “videoio”) |
| `require('image.cv').warp_affine` = `cv.mat:warp_affine` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cs.lua:432; tests/compat/observed_cv_feat.lua:193; tests/compat/observed_cv_warp.lua:24; tests/compat/observed_cvn.lua:10 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('image.cv').warp_perspective` = `cv.mat:warp_perspective` | có | có | có | Lua/compat/image_cv.lua:58 → Lua/compat/image_cv.c:106 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv.lua; tests/cvfeat/cases.lua:48 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('image.cv').xfeatures2d.surf` | — | có NEW | có | Lua/compat/image_cv_feat2.lua:101 → Lua/compat/image_cv.c:106 | tests/compat/observed_cv_surf.lua:32; tests/compat/observed_refcv.lua; tests/compat/observed_tmpl2.lua:48; tests/cvfeat/cases.lua:13 | PC đạt (4 bài) | không | TEST-PASS |  |

## image.tess_ocr

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('image.tess_ocr').tess_ocr` | có | có | có | Lua/compat/image_models.lua:95 → iOS/AutoBridge.c:4078 | tests/tess/run.lua:26 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## inspect

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('inspect').inspect` | — | — | có | third_party/inspect/inspect.lua:301 → third_party/inspect/inspect.lua:168 | tests/compat/observed_oss.lua:44 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## jscore

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('jscore').context` | — | có NEW | có | Lua/compat/ffi_jscore.c:753 | tests/compat/observed_jscore.lua:11; tests/compat/observed_jsgap.lua:4; tests/compat/observed_jsnode.lua:105; tests/compat/observed_jsurl.lua:4; tests/device/ffi_check.lua:78 | PC đạt (29 bài); bộ kiểm iPhone đạt | không | MISMATCH | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) |
| `require('jscore').is_context` | — | có NEW | có | Lua/compat/ffi_jscore.c:784 | tests/compat/observed_jscore.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('jscore').is_value` | — | có NEW | có | Lua/compat/ffi_jscore.c:785 | tests/compat/observed_jscore.lua:10; tests/ffi/jscore.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('jscore').preload` | — | có NEW | có | Lua/compat/ffi_jscore.c:775 | tests/compat/observed_jscore.lua:133 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('jscore').shared_context` | — | có NEW | có | Lua/compat/ffi_jscore.c:760 | tests/compat/observed_jscore.lua:11; tests/ffi/jscore.lua:12 | PC đạt (2 bài) | không | MISMATCH | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) |

## json2

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('json2').decode` | có | có | có | Lua/compat/std_extra.lua:147 → Lua/compat/std.lua:51 | tests/compat/observed_n4net.lua:17; tests/compat/observed_refstd_sys.lua; tests/compat/observed_refstd_text.lua; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('json2').encode` | có | có | có | Lua/compat/std_extra.lua:148 → Lua/compat/std_extra.lua:57 | tests/compat/observed_n4net.lua:19; tests/compat/observed_refstd_text.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |

## lcurl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lcurl').__getregistry` | có | có | có | third_party/lua-curl/src/lcurl.c:223 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').easy` | có | có | có | third_party/lua-curl/src/lcurl.c:106 | tests/compat_net/lcurl.lua:12; tests/compat_net/lcurl_auth.lua:19; tests/compat_net/lcurl_own.lua:4; tests/compat_net/oldtls.lua:19 | PC đạt (7 bài) | không | INCOMPLETE | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `require('lcurl').easy_option_by_id` | có | có | có | third_party/lua-curl/src/lcurl.c:180 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').easy_option_by_name` | có | có | có | third_party/lua-curl/src/lcurl.c:195 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').error` | có | có | có | third_party/lua-curl/src/lcerror.c:268 | tests/extlibs/lcurl.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').form` | có | có | có | third_party/lua-curl/src/lcurl.c:118 | tests/compat_net/lcurl.lua:30; tests/extlibs/lcurl.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lcurl').ieasy_options` | có | có | có | third_party/lua-curl/src/lcurl.c:210 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').init` | có | có | có | third_party/lua-curl/src/lcurl.c:74 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl').multi` | có | có | có | third_party/lua-curl/src/lcurl.c:110 | tests/compat_net/lcurl.lua:58; tests/compat_net/lcurl_auth.lua:55; tests/compat_net/lcurl_own.lua:7; tests/compat_net/oldtls.lua:20 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('lcurl').share` | có | có | có | third_party/lua-curl/src/lcurl.c:114 | tests/compat_net/lcurl.lua:59; tests/extlibs/lcurl.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lcurl').url` | có | có | có | third_party/lua-curl/src/lcurl.c:124 | tests/compat_net/lcurl.lua:61; tests/extlibs/lcurl.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lcurl').version` | có | có | có | third_party/lua-curl/src/lcurl.c:218 | tests/compat_net/lcurl_auth.lua:35; tests/extlibs/lcurl.lua:7 | PC đạt (2 bài) | không | MISMATCH | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `require('lcurl').version_info` | có | có | có | third_party/lua-curl/src/lcurl.c:242 | tests/compat_net/lcurl_auth.lua:8; tests/extlibs/lcurl.lua:7 | PC đạt (2 bài) | không | MISMATCH | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) |

## lcurl.safe

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lcurl.safe').__getregistry` | có | có | có | third_party/lua-curl/src/lcurl.c:223 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').easy` | có | có | có | third_party/lua-curl/src/lcurl.c:82 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/lcurl.lua:14 | PC đạt (3 bài) | không | INCOMPLETE | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `require('lcurl.safe').easy_option_by_id` | có | có | có | third_party/lua-curl/src/lcurl.c:180 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').easy_option_by_name` | có | có | có | third_party/lua-curl/src/lcurl.c:195 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').error` | có | có | có | third_party/lua-curl/src/lcerror.c:268 | tests/extlibs/lcurl.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').form` | có | có | có | third_party/lua-curl/src/lcurl.c:94 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').ieasy_options` | có | có | có | third_party/lua-curl/src/lcurl.c:210 | tests/compat_net/lcurl.lua:62 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').init` | có | có | có | third_party/lua-curl/src/lcurl.c:78 | tests/compat_net/calls_net.lua:86 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').multi` | có | có | có | third_party/lua-curl/src/lcurl.c:86 | tests/extlibs (C); tests/extlibs-ssl (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').share` | có | có | có | third_party/lua-curl/src/lcurl.c:90 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').url` | có | có | có | third_party/lua-curl/src/lcurl.c:100 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lcurl.safe').version` | có | có | có | third_party/lua-curl/src/lcurl.c:218 | tests/compat_net/lcurl_auth.lua:35; tests/extlibs/lcurl.lua:7 | PC đạt (2 bài) | không | MISMATCH | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `require('lcurl.safe').version_info` | có | có | có | third_party/lua-curl/src/lcurl.c:242 | tests/compat_net/lcurl_auth.lua:8; tests/extlibs/lcurl.lua:7 | PC đạt (2 bài) | không | MISMATCH | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) |

## lfs

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lfs').attributes` = `lfs.attributes` | — | — | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_elert.lua:40; tests/compat/observed_files.lua:59; tests/compat/observed_n4sys.lua:30; tests/compat/observed_refstd_file.lua | PC đạt (18 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').chdir` = `lfs.chdir` | — | — | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7415 | tests/compat/observed_ask28.lua; tests/compat/shell_mv_volumes.lua:24; tests/compat/std_more.lua:5; tests/compat/std_shell.lua:165; tests/device/root_check.lua:46 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').currentdir` = `lfs.currentdir` | — | — | có | Lua/compat/std.lua:224 → Lua/compat/std_libs.c | tests/compat/observed_ask28.lua; tests/compat/observed_cv_hog.lua:16; tests/compat/observed_cv_more.lua:4; tests/compat/observed_cv_obj.lua:100; tests/device/root_check.lua:46 | PC đạt (11 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').dir` = `lfs.dir` | — | — | có | Lua/compat/std.lua:236 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').link` = `lfs.link` | — | — | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/compat/observed_files.lua:58; tests/compat/observed_n4sys.lua:11; tests/compat/observed_noexec.lua:15; tests/compat/observed_refstd_lfs.lua | PC đạt (7 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').lock` = `lfs.lock` | — | — | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').lock_dir` = `lfs.lock_dir` | — | — | có | Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat/objs_census.lua:210; tests/compat_net/matrix_files.lua; tests/extlibs-ssl (C) | PC đạt (8 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').mkdir` = `lfs.mkdir` | — | — | có | Lua/compat/std_extra.lua:559 → Lua/compat/std_libs.c | tests/compat/observed_n4net.lua:33; tests/compat/observed_n4sys.lua:7; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:5; tests/device/root_check.lua:22 | PC đạt (19 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').rmdir` = `lfs.rmdir` | — | — | có | Lua/compat/std_lang.lua:1842 → Lua/compat/std_libs.c | tests/compat/observed_1223.lua:18; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:41; tests/compat/matrix_posix.lua | PC đạt (14 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').setmode` = `lfs.setmode` | — | — | có | Lua/compat/std_shell.lua:17 → Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').symlinkattributes` = `lfs.symlinkattributes` | — | — | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:34; tests/compat/observed_n4sys.lua:5; tests/compat/observed_noexec.lua:42; tests/compat/observed_refstd_lfs.lua; tests/device/root_check.lua:13 | PC đạt (10 bài); bộ kiểm iPhone đạt | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').touch` = `lfs.touch` | — | — | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_refstd_lfs.lua; tests/handbook/file.lua:16 | PC đạt (6 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('lfs').unlock` = `lfs.unlock` | — | — | có | Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |

## localization

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('localization').accept_language` | — | có NEW | có | Lua/compat/system_net.lua:282 → Lua/compat/system_net.lua:219 | tests/compat/observed_sysmods.lua:85 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').catalog` | — | có NEW | có | Lua/compat/system_net.lua:332 | tests/compat/observed_sysmods.lua:69 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').configured_language` | — | có NEW | có | Lua/compat/system_net.lua:302 → Lua/compat/system_net.c | tests/compat/observed_sysmods.lua:100 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').current` | — | có NEW | có | Lua/compat/system_net.lua:301 → Lua/compat/system_net.lua:299 | tests/compat/observed_sysmods.lua:112; tests/compat/codex_sys.lua:87 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('localization').directory` | — | có NEW | có | Lua/compat/system_net.lua:331 | tests/compat/observed_sysmods.lua:69 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').from_accept_language` = `require('localization').accept_language` | — | có NEW | có | Lua/compat/system_net.lua:282 → Lua/compat/system_net.lua:219 | tests/compat/observed_sysmods.lua:85 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').localizer` | — | có NEW | có | Lua/compat/system_net.lua:329 | tests/compat/observed_sysmods.lua:110 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').normalize` | — | có NEW | có | Lua/compat/system_net.lua:280 → Lua/compat/system_net.lua:219 | tests/compat/observed_sysmods.lua:113 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').pin_current` | — | có NEW | có | Lua/compat/system_net.lua:319 → Lua/compat/system_net.lua:313 | tests/compat/observed_sysmods.lua:104 | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc, hành vi là của XtouchPR (docs/ORIGINAL-20261225.md “Phần chưa làm của nhóm này”) |
| `require('localization').pin_script_current` | — | có NEW | có | Lua/compat/system_net.lua:320 → Lua/compat/system_net.lua:313 | tests/compat/observed_sysmods.lua:93 | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc, hành vi là của XtouchPR (docs/ORIGINAL-20261225.md “Phần chưa làm của nhóm này”) |
| `require('localization').request_scope` | — | có NEW | có | Lua/compat/system_net.lua:334 → Lua/compat/system_net.lua:321 | tests/compat/observed_sysmods.lua:112 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('localization').set_configured_language` | — | có NEW | có | Lua/compat/system_net.lua:304 → Lua/compat/system_net.lua:219 | tests/compat/observed_sysmods.lua:100 | PC đạt (1 bài) | không | UNVERIFIED | chưa gọi trên bản gốc, hành vi là của XtouchPR (docs/ORIGINAL-20261225.md “Phần chưa làm của nhóm này”) |
| `require('localization').text` | — | có NEW | có | Lua/compat/system_net.lua:323 → Lua/compat/system_net.lua:321 | tests/compat/observed_sysmods.lua:106 | PC đạt (1 bài) | không | TEST-PASS |  |

## lpeg

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lpeg').B` | có | có | có | Lua/lpeg/lptree.c:762 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeg').C` | có | có | có | Lua/lpeg/lptree.c:884 | tests/borrowed/memory.lua:24; tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C) | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('lpeg').Carg` | có | có | có | Lua/lpeg/lptree.c:895 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').Cb` | có | có | có | Lua/lpeg/lptree.c:903 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').Cc` | có | có | có | Lua/lpeg/lptree.c:913 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').Cf` | có | có | có | Lua/lpeg/lptree.c:878 | tests/compat/matrix_modules.lua; tests/integchain (C); tests/lpeg (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('lpeg').Cg` | có | có | có | Lua/lpeg/lptree.c:870 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').Cmt` | có | có | có | Lua/lpeg/lptree.c:941 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeg').Cp` | có | có | có | Lua/lpeg/lptree.c:889 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('lpeg').Cs` | có | có | có | Lua/lpeg/lptree.c:860 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').Ct` | có | có | có | Lua/lpeg/lptree.c:865 | tests/compat/matrix_modules.lua; tests/lpeg (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lpeg').P` | có | có | có | Lua/lpeg/lptree.c:545 | tests/compat/matrix_modules.lua; tests/compat/matrix_more.lua; tests/extlibs-ssl (C); tests/handbook (C) | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('lpeg').R` | có | có | có | Lua/lpeg/lptree.c:689 | tests/borrowed/memory.lua:24; tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C) | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('lpeg').S` | có | có | có | Lua/lpeg/lptree.c:675 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').V` | có | có | có | Lua/lpeg/lptree.c:778 | tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').locale` | có | có | có | Lua/lpeg/lptree.c:1321 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeg').match` | có | có | có | Lua/lpeg/lptree.c:1249 | tests/borrowed/memory.lua:24; tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('lpeg').pcode` | có | có | có | Lua/lpeg/lptree.c:1217 | tests/compat/matrix_more.lua | PC đạt: luôn báo lỗi, bản gốc cũng vậy (chỉ có ở bản dựng gỡ lỗi) | không | TEST-PASS |  |
| `require('lpeg').ptree` | có | có | có | Lua/lpeg/lptree.c:1203 | tests/compat/matrix_more.lua | PC đạt: luôn báo lỗi, bản gốc cũng vậy (chỉ có ở bản dựng gỡ lỗi) | không | TEST-PASS |  |
| `require('lpeg').setmaxstack` | có | có | có | Lua/lpeg/lptree.c:1281 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeg').type` | có | có | có | Lua/lpeg/lptree.c:1290 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C); tests/integchain (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeg').utfR` | có | có | có | Lua/lpeg/lptree.c:736 | tests/compat/matrix_modules.lua; tests/lpeg (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## lpeglabel

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lpeglabel').B` | có | có | có | Lua/lpeglabel/lpltree.c:752 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeglabel').C` | có | có | có | Lua/lpeglabel/lpltree.c:881 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Carg` | có | có | có | Lua/lpeglabel/lpltree.c:892 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cb` | có | có | có | Lua/lpeglabel/lpltree.c:900 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cc` | có | có | có | Lua/lpeglabel/lpltree.c:910 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cf` | có | có | có | Lua/lpeglabel/lpltree.c:875 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cg` | có | có | có | Lua/lpeglabel/lpltree.c:867 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cmt` | có | có | có | Lua/lpeglabel/lpltree.c:938 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cp` | có | có | có | Lua/lpeglabel/lpltree.c:886 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Cs` | có | có | có | Lua/lpeglabel/lpltree.c:857 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').Ct` | có | có | có | Lua/lpeglabel/lpltree.c:862 | tests/compat/matrix_modules.lua; tests/lpeglabel (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lpeglabel').P` | có | có | có | Lua/lpeglabel/lpltree.c:541 | tests/compat/matrix_modules.lua; tests/compat/matrix_more.lua; tests/extlibs-ssl (C); tests/handbook (C) | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('lpeglabel').R` | có | có | có | Lua/lpeglabel/lpltree.c:683 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').S` | có | có | có | Lua/lpeglabel/lpltree.c:671 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').T` | có | có | có | Lua/lpeglabel/lpltree.c:769 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').V` | có | có | có | Lua/lpeglabel/lpltree.c:782 | tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C); tests/hb (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('lpeglabel').locale` | có | có | có | Lua/lpeglabel/lpltree.c:1326 | tests/compat/matrix_modules.lua; tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lpeglabel').match` | có | có | có | Lua/lpeglabel/lpltree.c:1247 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('lpeglabel').pcode` | có | có | có | Lua/lpeglabel/lpltree.c:1215 | tests/compat/matrix_more.lua | PC đạt: luôn báo lỗi, bản gốc cũng vậy (chỉ có ở bản dựng gỡ lỗi) | không | TEST-PASS |  |
| `require('lpeglabel').ptree` | có | có | có | Lua/lpeglabel/lpltree.c:1201 | tests/compat/matrix_more.lua | PC đạt: luôn báo lỗi, bản gốc cũng vậy (chỉ có ở bản dựng gỡ lỗi) | không | TEST-PASS |  |
| `require('lpeglabel').setmaxstack` | có | có | có | Lua/lpeglabel/lpltree.c:1292 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lpeglabel').type` | có | có | có | Lua/lpeglabel/lpltree.c:1301 | tests/compat/matrix_modules.lua; tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('lpeglabel').utfR` | có | có | có | Lua/lpeglabel/lpltree.c:728 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## lsqlite3

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lsqlite3').__newindex` | có | có | có | third_party/lsqlite3/lsqlite3.c:2384 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('lsqlite3').backup_init` | có | có | có | third_party/lsqlite3/lsqlite3.c:1713 | tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:46 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lsqlite3').complete` | có | có | có | third_party/lsqlite3/lsqlite3.c:2302 | tests/extlibs/sqlite.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lsqlite3').last_detail` | — | — | có | third_party/lsqlite3/lsqlite3.c:82 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('lsqlite3').lversion` | có | có | có | third_party/lsqlite3/lsqlite3.c:2397 | tests/extlibs/sqlite.lua:2 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lsqlite3').open` | có | có | có | Lua/extlibs/extlibs.c:408 → third_party/lsqlite3/lsqlite3.c:2361 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/origpath.lua:3; tests/extlibs/samples.lua:172 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('lsqlite3').open_memory` | có | có | có | third_party/lsqlite3/lsqlite3.c:2367 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:33; tests/extlibs/matrix_sqlite.lua:11 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('lsqlite3').open_ptr` | có | có | có | third_party/lsqlite3/lsqlite3.c:2376 | tests/extlibs/sqlite.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lsqlite3').temp_directory` | có | có | có | third_party/lsqlite3/lsqlite3.c:2309 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('lsqlite3').version` | có | có | có | third_party/lsqlite3/lsqlite3.c:2297 | tests/extlibs/sqlite.lua:2 | PC đạt (1 bài) | không | TEST-PASS |  |

## ltn12

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ltn12').filter.chain` | có | có | có | third_party/luasocket/lua/ltn12.lua:46 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').filter.cycle` | có | có | có | third_party/luasocket/lua/ltn12.lua:35 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').pump.all` | có | có | có | third_party/luasocket/lua/ltn12.lua:306 | tests/compat/matrix_modules.lua; tests/extlibs/socket_off.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ltn12').pump.step` | có | có | có | third_party/luasocket/lua/ltn12.lua:298 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.chain` | có | có | có | third_party/luasocket/lua/ltn12.lua:273 | tests/extlibs/socket_off.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.error` | có | có | có | third_party/luasocket/lua/ltn12.lua:266 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.file` | có | có | có | third_party/luasocket/lua/ltn12.lua:245 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.null` | có | có | có | third_party/luasocket/lua/ltn12.lua:261 → third_party/luasocket/lua/ltn12.lua:257 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.simplify` | có | có | có | third_party/luasocket/lua/ltn12.lua:234 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').sink.table` | có | có | có | third_party/luasocket/lua/ltn12.lua:224 | tests/compat/matrix_modules.lua; tests/compat_net/matrix_ready.lua:19; tests/compat_net/tls.lua:12; tests/extlibs/socket.lua:27 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('ltn12').source.cat` | có | có | có | third_party/luasocket/lua/ltn12.lua:207 | tests/compat_net/tls.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.chain` | có | có | có | third_party/luasocket/lua/ltn12.lua:156 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.empty` | có | có | có | third_party/luasocket/lua/ltn12.lua:84 → third_party/luasocket/lua/ltn12.lua:80 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.error` | có | có | có | third_party/luasocket/lua/ltn12.lua:89 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.file` | có | có | có | third_party/luasocket/lua/ltn12.lua:96 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.rewind` | có | có | có | third_party/luasocket/lua/ltn12.lua:141 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.simplify` | có | có | có | third_party/luasocket/lua/ltn12.lua:107 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ltn12').source.string` | có | có | có | third_party/luasocket/lua/ltn12.lua:118 | tests/compat/matrix_modules.lua; tests/compat_net/tls.lua:12; tests/extlibs/socket.lua:27; tests/extlibs/socket_off.lua:9 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ltn12').source.table` | có | có | có | third_party/luasocket/lua/ltn12.lua:131 | tests/compat/matrix_modules.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## lyaml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('lyaml').dump` | có | có | có | third_party/lyaml/lyaml/init.lua:263 → third_party/lyaml/lyaml/init.lua:238 | tests/compat_net/libs.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lyaml').load` | có | có | có | third_party/lyaml/lyaml/init.lua:477 → third_party/lyaml/lyaml/init.lua:454 | tests/compat_net/libs.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('lyaml.explicit').bool` | có | có | có | third_party/lyaml/lyaml/functional.lua:60 → third_party/lyaml/lyaml/functional.lua:45 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.explicit').float` | có | có | có | third_party/lyaml/lyaml/functional.lua:60 → third_party/lyaml/lyaml/functional.lua:45 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.explicit').int` | có | có | có | third_party/lyaml/lyaml/functional.lua:60 → third_party/lyaml/lyaml/functional.lua:45 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.explicit').null` | có | có | có | third_party/lyaml/lyaml/explicit.lua:100 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.explicit').str` | có | có | có | third_party/lyaml/lyaml/functional.lua:76 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.functional').anyof` | có | có | có | third_party/lyaml/lyaml/functional.lua:59 → third_party/lyaml/lyaml/functional.lua:45 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.functional').id` = `require('lyaml.explicit').str` | có | có | có | third_party/lyaml/lyaml/functional.lua:76 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.functional').iscallable` | có | có | có | Lua/compat/net.lua:12 → Lua/compat/net.c:37 | tests/compat/matrix_pos.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('lyaml.functional').isnull` | có | có | có | third_party/lyaml/lyaml/functional.lua:36 | tests/compat_net/matrix_mime.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').binary` | có | có | có | third_party/lyaml/lyaml/implicit.lua:107 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').bool` | có | có | có | third_party/lyaml/lyaml/implicit.lua:97 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').decimal` | có | có | có | third_party/lyaml/lyaml/implicit.lua:147 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').float` | có | có | có | third_party/lyaml/lyaml/implicit.lua:238 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').hexadecimal` | có | có | có | third_party/lyaml/lyaml/implicit.lua:167 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').inf` | có | có | có | third_party/lyaml/lyaml/implicit.lua:228 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').nan` | có | có | có | third_party/lyaml/lyaml/implicit.lua:209 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').null` | có | có | có | third_party/lyaml/lyaml/implicit.lua:73 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').octal` | có | có | có | third_party/lyaml/lyaml/implicit.lua:127 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').sexagesimal` | có | có | có | third_party/lyaml/lyaml/implicit.lua:186 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('lyaml.implicit').sexfloat` | có | có | có | third_party/lyaml/lyaml/implicit.lua:252 → third_party/lyaml/lyaml/implicit.lua:57 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## make_print

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('make_print')` | có | có | có | Lua/compat/std.lua:361 → iOS/AutoBridge.c:5967 | tests/compat/observed_refstd_text.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |

## mbox

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('mbox').parse` | có | có | có | third_party/luasocket/lua/mbox.lua:78 | tests/compat/observed_oss.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mbox').parse_from` | có | có | có | third_party/luasocket/lua/mbox.lua:51 | tests/compat/observed_oss.lua:53 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mbox').parse_header` | có | có | có | third_party/luasocket/lua/mbox.lua:29 | tests/compat/observed_oss.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mbox').parse_headers` | có | có | có | third_party/luasocket/lua/mbox.lua:36 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mbox').parse_message` | có | có | có | third_party/luasocket/lua/mbox.lua:86 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mbox').split_headers` | có | có | có | third_party/luasocket/lua/mbox.lua:21 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mbox').split_mbox` | có | có | có | third_party/luasocket/lua/mbox.lua:63 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mbox').split_message` | có | có | có | third_party/luasocket/lua/mbox.lua:7 | tests/compat/observed_oss.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |

## mime

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('mime').b64` | có | có | có | third_party/luasocket/src/mime.c:350 | tests/compat_net/oldtls.lua:15; tests/extlibs/socket_off.lua:8 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mime').decode` | có | có | có | third_party/luasocket/lua/mime.lua:24 | tests/extlibs/socket_off.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').decodet.base64` | có | có | có | third_party/luasocket/lua/mime.lua:46 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').decodet.quoted-printable` | có | có | có | third_party/luasocket/lua/mime.lua:50 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').dot` | có | có | có | third_party/luasocket/src/mime.c:832 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').encode` | có | có | có | third_party/luasocket/lua/mime.lua:24 | tests/extlibs/socket_off.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').encodet.base64` | có | có | có | third_party/luasocket/lua/mime.lua:36 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').encodet.quoted-printable` | có | có | có | third_party/luasocket/lua/mime.lua:40 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').eol` | có | có | có | third_party/luasocket/src/mime.c:785 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').normalize` | có | có | có | third_party/luasocket/lua/mime.lua:72 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').qp` | có | có | có | third_party/luasocket/src/mime.c:579 | tests/extlibs/socket_off.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').qpwrp` | có | có | có | third_party/luasocket/src/mime.c:700 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').stuff` | có | có | có | third_party/luasocket/lua/mime.lua:77 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').unb64` | có | có | có | third_party/luasocket/src/mime.c:396 | tests/compat_net/lcurl_auth.lua:45; tests/compat_net/oldtls.lua:15; tests/extlibs/socket_off.lua:8 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('mime').unqp` | có | có | có | third_party/luasocket/src/mime.c:655 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrap` | có | có | có | third_party/luasocket/lua/mime.lua:24 | tests/extlibs/socket_off.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrapt.base64` = `require('mime').wrapt.text` | có | có | có | third_party/luasocket/lua/mime.lua:55 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrapt.default` = `require('mime').wrapt.text` | có | có | có | third_party/luasocket/lua/mime.lua:55 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrapt.quoted-printable` | có | có | có | third_party/luasocket/lua/mime.lua:62 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrapt.text` | có | có | có | third_party/luasocket/lua/mime.lua:55 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime').wrp` | có | có | có | third_party/luasocket/src/mime.c:194 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## mime.core

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('mime.core').b64` = `require('mime').b64` | có | có | có | third_party/luasocket/src/mime.c:350 | tests/compat_net/oldtls.lua:15; tests/extlibs/socket_off.lua:8 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mime.core').dot` = `require('mime').dot` | có | có | có | third_party/luasocket/src/mime.c:832 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime.core').eol` = `require('mime').eol` | có | có | có | third_party/luasocket/src/mime.c:785 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime.core').qp` = `require('mime').qp` | có | có | có | third_party/luasocket/src/mime.c:579 | tests/extlibs/socket_off.lua:8 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime.core').qpwrp` = `require('mime').qpwrp` | có | có | có | third_party/luasocket/src/mime.c:700 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime.core').unb64` = `require('mime').unb64` | có | có | có | third_party/luasocket/src/mime.c:396 | tests/compat_net/lcurl_auth.lua:45; tests/compat_net/oldtls.lua:15; tests/extlibs/socket_off.lua:8 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('mime.core').unqp` = `require('mime').unqp` | có | có | có | third_party/luasocket/src/mime.c:655 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mime.core').wrp` = `require('mime').wrp` | có | có | có | third_party/luasocket/src/mime.c:194 | tests/compat_net/matrix_mime.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## minirsa

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('minirsa').private_decrypt` | có | có | có | Lua/compat/std_extra.lua:469 → Lua/compat/std_extra.lua:471 | tests/compat/std_rsa.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('minirsa').private_encrypt` | có | có | có | Lua/compat/std_extra.lua:469 → Lua/compat/std_extra.lua:471 | tests/compat/std_rsa.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('minirsa').private_sign` | có | có | có | Lua/compat/std_extra.lua:480 → Lua/compat/std.lua:51 | tests/compat/std_rsa.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('minirsa').public_decrypt` | có | có | có | Lua/compat/std_extra.lua:469 → Lua/compat/std_extra.lua:471 | tests/compat/std_rsa.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('minirsa').public_encrypt` | có | có | có | Lua/compat/std_extra.lua:469 → Lua/compat/std_extra.lua:471 | tests/compat/std_rsa.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('minirsa').public_verify` | có | có | có | Lua/compat/std_extra.lua:485 → Lua/compat/std.lua:51 | tests/compat/std_rsa.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |

## mobdebug

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('mobdebug').basedir` | có | có | có | third_party/mobdebug/mobdebug.lua:1668 | tests/compat_net/debug_mob.lua:11; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').connect` | có | có | có | third_party/mobdebug/mobdebug.lua:1048 → iOS/AutoBridge.c:7082 | tests/compat_net/debug_mob.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').coro` | có | có | có | third_party/mobdebug/mobdebug.lua:1617 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').done` | có | có | có | third_party/mobdebug/mobdebug.lua:754 → third_party/mobdebug/mobdebug.lua:747 | tests/compat_net/debug_mob.lua:12; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').dump` | có | có | có | third_party/mobdebug/mobdebug.lua:276 → third_party/mobdebug/mobdebug.lua:153 | tests/compat_net/oss.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').handle` | có | có | có | third_party/mobdebug/mobdebug.lua:1218 → iOS/AutoBridge.c:6284 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').line` | có | có | có | third_party/mobdebug/mobdebug.lua:277 → third_party/mobdebug/mobdebug.lua:153 | tests/compat_net/oss.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').listen` | có | có | có | third_party/mobdebug/mobdebug.lua:1579 → iOS/AutoBridge.c:6284 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').loadstring` = `load` | có | có | có | Lua/lbaselib.c:400 | tests/compat/observed_ask28.lua:18; tests/compat/observed_behav2.lua:12; tests/compat/observed_behav3.lua:12; tests/compat/observed_behav3_dict.lua:12 | PC đạt (86 bài) | không | TEST-PASS |  |
| `require('mobdebug').loop` | có | có | có | third_party/mobdebug/mobdebug.lua:1169 → iOS/AutoBridge.c:5890 | tests/compat_net/debug_mob.lua:13; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').moai` | có | có | có | third_party/mobdebug/mobdebug.lua:1629 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').off` | có | có | có | third_party/mobdebug/mobdebug.lua:1189 → third_party/mobdebug/mobdebug.lua:747 | tests/compat_net/debug_mob.lua:12; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').on` | có | có | có | third_party/mobdebug/mobdebug.lua:1173 → third_party/mobdebug/mobdebug.lua:747 | tests/compat_net/debug_mob.lua:12; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').onexit` = `os.exit` | có | có | có | iOS/AutoBridge.c:1917 | tests/compat_net/debug_exit.lua | PC đạt: không quay về: bài kiểm xem kịch bản dừng ngay sau đó | không | UNVERIFIED | cần mốc đối chiếu |
| `require('mobdebug').output` | có | có | có | third_party/mobdebug/mobdebug.lua:1044 → iOS/AutoBridge.c:7082 | tests/compat_net/debug_mob.lua:12; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').pause` | có | có | có | third_party/mobdebug/mobdebug.lua:1663 | tests/run (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').removebreakpoint` | có | có | có | third_party/mobdebug/mobdebug.lua:360 | tests/compat_net/debug_mob.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').scratchpad` | có | có | có | third_party/mobdebug/mobdebug.lua:1165 → iOS/AutoBridge.c:5890 | tests/compat_net/debug_mob.lua:13; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mobdebug').setbreakpoint` | có | có | có | third_party/mobdebug/mobdebug.lua:353 | tests/compat_net/debug_mob.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mobdebug').start` | có | có | có | third_party/mobdebug/mobdebug.lua:1063 → iOS/AutoBridge.c:5890 | tests/compat_net/debug_mob.lua:13; tests/run (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## mqtt

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('mqtt').client` | có | có | có | third_party/luamqtt/mqtt/init.lua:43 → third_party/luamqtt/mqtt/client.lua:1197 | tests/compat_net/calls_net.lua:54; tests/compat_net/matrix_ready.lua:63; tests/compat_net/oss.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('mqtt').get_ioloop` | có | có | có | third_party/luamqtt/mqtt/ioloop.lua:163 → third_party/luamqtt/mqtt/ioloop.lua:149 | tests/compat_net/oss.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt').run_ioloop` | có | có | có | third_party/luamqtt/mqtt/init.lua:55 → third_party/luamqtt/mqtt/ioloop.lua:163 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt').run_sync` | có | có | có | third_party/luamqtt/mqtt/init.lua:71 | tests/compat_net/calls_net.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bit53').band` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:13 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bit53').bor` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:10 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bit53').lshift` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:4 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bit53').rshift` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:7 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bitwrap').band` = `require('mqtt.bit53').band` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:13 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bitwrap').bor` = `require('mqtt.bit53').bor` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:10 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bitwrap').lshift` = `require('mqtt.bit53').lshift` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:4 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.bitwrap').rshift` = `require('mqtt.bit53').rshift` | có | có | có | third_party/luamqtt/mqtt/bit53.lua:7 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.client').create` | có | có | có | third_party/luamqtt/mqtt/client.lua:1197 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.ioloop').create` | có | có | có | third_party/luamqtt/mqtt/ioloop.lua:149 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.ioloop').get` = `require('mqtt').get_ioloop` | có | có | có | third_party/luamqtt/mqtt/ioloop.lua:163 → third_party/luamqtt/mqtt/ioloop.lua:149 | tests/compat_net/oss.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket').connect` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:11 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket').receive` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:33 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket').send` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:26 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket').settimeout` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:44 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket').shutdown` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:21 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket-copas').connect` | có | có | có | third_party/luamqtt/mqtt/luasocket-copas.lua:13 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket-copas').receive` | có | có | có | third_party/luamqtt/mqtt/luasocket-copas.lua:34 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket-copas').send` | có | có | có | third_party/luamqtt/mqtt/luasocket-copas.lua:28 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket-copas').settimeout` | có | có | có | third_party/luamqtt/mqtt/luasocket-copas.lua:40 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket-copas').shutdown` | có | có | có | third_party/luamqtt/mqtt/luasocket-copas.lua:23 → third_party/luasocket/src/tcp.c:349 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket_ssl').connect` | có | có | có | third_party/luamqtt/mqtt/luasocket_ssl.lua:13 → third_party/luasec/luasec_mbedtls.c:534 | tests/compat_net/calls_net.lua:63 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket_ssl').receive` = `require('mqtt.luasocket').receive` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:33 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket_ssl').send` = `require('mqtt.luasocket').send` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:26 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket_ssl').settimeout` = `require('mqtt.luasocket').settimeout` | có | có | có | third_party/luamqtt/mqtt/luasocket.lua:44 → iOS/AutoBridge.c:7082 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.luasocket_ssl').shutdown` | có | có | có | third_party/luamqtt/mqtt/luasocket_ssl.lua:44 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').check_packet_id` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:328 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').check_qos` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:319 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').combine` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:484 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').connack_packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').connack_packet_mt.reason_string` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:532 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_header` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:311 → third_party/luamqtt/mqtt/bit53.lua:10 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_string` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:99 → third_party/luamqtt/mqtt/protocol.lua:75 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_uint16` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:75 → third_party/luamqtt/mqtt/bit53.lua:7 | tests/compat/observed_oss.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_uint16_nonzero` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:144 → third_party/luamqtt/mqtt/protocol.lua:75 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_uint32` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:86 → third_party/luamqtt/mqtt/bit53.lua:7 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_uint8` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:64 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_uint8_0_or_1` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:134 → third_party/luamqtt/mqtt/protocol.lua:64 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_var_length` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:112 → third_party/luamqtt/mqtt/tools.lua:33 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').make_var_length_nonzero` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:154 → third_party/luamqtt/mqtt/protocol.lua:112 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').next_packet_id` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:338 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').packet_id_required` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:440 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:522 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_packet_connect` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:600 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_packet_connect_input` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:617 → third_party/luamqtt/mqtt/protocol.lua:165 | tests/compat_net/calls_net.lua:59 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_string` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:165 → third_party/luamqtt/mqtt/bit53.lua:10 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_uint16` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:212 → third_party/luamqtt/mqtt/bit53.lua:4 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_uint16_nonzero` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:227 → third_party/luamqtt/mqtt/protocol.lua:212 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_uint32` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:242 → third_party/luamqtt/mqtt/bit53.lua:4 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_uint8` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:183 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_uint8_0_or_1` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:197 → third_party/luamqtt/mqtt/protocol.lua:183 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_var_length` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:265 → third_party/luamqtt/mqtt/bit53.lua:13 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').parse_var_length_nonzero` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:293 → third_party/luamqtt/mqtt/protocol.lua:265 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol').start_parse_packet` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:550 → third_party/luamqtt/mqtt/bit53.lua:7 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol4')._parse_packet_connect_continue` | có | có | có | third_party/luamqtt/mqtt/protocol4.lua:692 → third_party/luamqtt/mqtt/protocol.lua:165 | tests/compat_net/calls_net.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol4').make_packet` | có | có | có | third_party/luamqtt/mqtt/protocol4.lua:349 → third_party/luamqtt/mqtt/protocol4.lua:94 | tests/compat/observed_oss.lua:97; tests/compat_net/matrix_libs.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol4').parse_packet` | có | có | có | third_party/luamqtt/mqtt/protocol4.lua:650 → third_party/luamqtt/mqtt/protocol.lua:550 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol4').suback_packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol4').suback_packet_mt.reason_strings` | có | có | có | third_party/luamqtt/mqtt/protocol4.lua:538 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5')._parse_packet_connect_continue` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:1516 → third_party/luamqtt/mqtt/protocol5.lua:826 | tests/compat_net/calls_net.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').disconnect_packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').disconnect_packet_mt.reason_string` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:1398 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').make_packet` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:781 → third_party/luamqtt/mqtt/protocol5.lua:432 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').parse_packet` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:1466 → third_party/luamqtt/mqtt/protocol.lua:550 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').suback_packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').suback_packet_mt.reason_strings` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:1185 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').unsuback_packet_mt.__tostring` = `require('mqtt.protocol').packet_tostring` | có | có | có | third_party/luamqtt/mqtt/protocol.lua:453 → third_party/luamqtt/mqtt/protocol.lua:515 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('mqtt.protocol5').unsuback_packet_mt.reason_strings` | có | có | có | third_party/luamqtt/mqtt/protocol5.lua:1290 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.tools').div` | có | có | có | third_party/luamqtt/mqtt/tools.lua:33 | tests/compat/observed_oss.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.tools').extract_hex` | có | có | có | third_party/luamqtt/mqtt/tools.lua:74 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.tools').hex` | có | có | có | third_party/luamqtt/mqtt/tools.lua:24 | tests/compat/observed_oss.lua:96 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('mqtt.tools').sortedpairs` | có | có | có | third_party/luamqtt/mqtt/tools.lua:53 → third_party/luamqtt/mqtt/tools.lua:38 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## ncnn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ncnn').box_points` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').clamp` | — | có NEW | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:28; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').clip_boxes` | — | có NEW | có | Lua/compat/image_ncnn.lua:26 → iOS/TensorCore.h:781 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_tensors.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').clip_keypoints` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').concat` | — | có NEW | có | Lua/compat/image_ncnn.lua:99 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').create_decoder` | — | có NEW | có | Lua/compat/image_ncnn.lua:118 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:50; tests/compat/observed_objs.lua:33; tests/compat/observed_pix2.lua:19; tests/compat/objs_census.lua:237 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('ncnn').crop_masks_by_boxes` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').ctc_greedy_decode` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').db_postprocess` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').decode_dense_detection` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').decode_matrix_candidates` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').decode_yolo` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:88; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').decode_yolo_obb` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').exp` | — | có NEW | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:40; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').gpu_count` | — | có NEW | có | Lua/compat/image_ncnn.lua:56 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').has_vulkan` | — | có NEW | có | Lua/compat/image_ncnn.lua:55 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mask_iou` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').mask_to_polygon` | — | có NEW | có | Lua/compat/image_ncnn.lua:82 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mat` | — | có NEW | có | Lua/compat/image_ncnn.lua:16 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:11; tests/compat/observed_objs.lua:31; tests/compat/observed_pix2.lua:21; tests/compat/observed_refcv_more.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('ncnn').mat_from_bytes` | — | có NEW | có | Lua/compat/image_ncnn.lua:65 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:44; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mat_from_image` | — | có NEW | có | Lua/compat/image_ncnn.lua:73 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:47; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mat_from_images` | — | có NEW | có | Lua/compat/image_ncnn.lua:91 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:83; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mat_from_quad` | — | có NEW | có | Lua/compat/image_ncnn.lua:95 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:84; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').mat_from_quads` | — | có NEW | có | Lua/compat/image_ncnn.lua:94 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:84; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').matmul` | — | có NEW | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:28; tests/compat/observed_refcv_more.lua; tests/compat/matrix_masks.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ncnn').net` | — | có NEW | có | Lua/compat/image_ncnn.lua:126 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ncnn runtime is not built into this program | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('ncnn').nms` | — | có NEW | có | Lua/compat/image_ncnn.lua:103 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:39; tests/compat/observed_pix2.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').obb_records_from_rows` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').points_to_records` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').project_masks` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:89 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').proto_masks` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('ncnn').records_from_boxes` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').reshape_keypoints` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').resize_masks` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').rotated_nms` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').scale_boxes` | — | có NEW | có | Lua/compat/image_ncnn.lua:26 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:21; tests/compat/matrix_tensors.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').scale_keypoints` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').scale_points` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').session` = `require('ncnn').net` | — | có NEW | có | Lua/compat/image_ncnn.lua:165 → iOS/TensorCore.h:781 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ncnn runtime is not built into this program | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('ncnn').sigmoid` | — | có NEW | có | Lua/compat/image_ncnn.lua:36 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').stack` | — | có NEW | có | Lua/compat/image_ncnn.lua:100 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor` = `require('ncnn').mat` | — | có NEW | có | Lua/compat/image_ncnn.lua:9 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:11; tests/compat/observed_objs.lua:31; tests/compat/observed_pix2.lua:21; tests/compat/observed_refcv_more.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor_from_bytes` = `require('ncnn').mat_from_bytes` | — | có NEW | có | Lua/compat/image_ncnn.lua:106 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:44; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor_from_image` = `require('ncnn').mat_from_image` | — | có NEW | có | Lua/compat/image_ncnn.lua:106 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:47; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor_from_images` = `require('ncnn').mat_from_images` | — | có NEW | có | Lua/compat/image_ncnn.lua:91 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:83; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor_from_quad` = `require('ncnn').mat_from_quad` | — | có NEW | có | Lua/compat/image_ncnn.lua:91 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:84; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').tensor_from_quads` = `require('ncnn').mat_from_quads` | — | có NEW | có | Lua/compat/image_ncnn.lua:91 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:84; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').threshold_masks` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').version` | — | có NEW | có | Lua/compat/image_ncnn.lua:54 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').where` | — | có NEW | có | Lua/compat/image_ncnn.lua:101 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ncnn').xywh_to_xyxy` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:43; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ncnn').xyxy_to_xywh` | — | có NEW | có | Lua/compat/image_ncnn.lua:83 → iOS/TensorCore.h:781 | tests/compat/observed_ncnn.lua:43; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## no_os_execute

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('no_os_execute').clear_dirs` | có | có | có | Lua/compat/std_extra.lua:524 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:78; tests/compat/observed_refstd_noexec.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('no_os_execute').cp_r` | có | có | có | Lua/compat/std_extra.lua:563 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:21; tests/compat/observed_refstd_noexec.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('no_os_execute').killall` | có | có | có | Lua/compat/std_extra.lua:593 → Lua/compat/std_extra.lua:580 | tests/compat/observed_noexec.lua:113 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('no_os_execute').lchmod_r` | có | có | có | Lua/compat/std_extra.lua:590 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:91; tests/compat/observed_refstd_noexec.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('no_os_execute').lchown_r` | có | có | có | Lua/compat/std_extra.lua:591 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:100; tests/compat/observed_refstd_noexec.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('no_os_execute').lchownmod_r` | có | có | có | Lua/compat/std_extra.lua:592 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:102 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('no_os_execute').mkdir_p` | có | có | có | Lua/compat/std_extra.lua:518 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:13; tests/compat/observed_refstd_noexec.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('no_os_execute').respring` | có | có | có | Lua/compat/std_extra.lua:596 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('no_os_execute').rm_rf` | có | có | có | Lua/compat/std_extra.lua:519 → Lua/compat/std_extra.lua:505 | tests/compat/observed_noexec.lua:115; tests/compat/observed_refstd_noexec.lua; tests/compat/std_new.lua:83 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('no_os_execute').run_cmd` | có | có | có | Lua/compat/std_extra.lua:594 | tests/ffi/matrix_ready.lua:26 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('no_os_execute').system` | có | có | có | Lua/compat/std_extra.lua:595 | tests/ffi/blocks.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |

## objc

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('objc').SEL` | có | có | có | Lua/compat/ffi_objc.lua:35 | tests/ffi/observed_objc.lua:15; tests/ffi/objc.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').addmethodimp` | có | có | có | Lua/compat/ffi_objc.lua:215 → Lua/compat/ffi_objc.lua:38 | tests/ffi/observed_objc.lua:39; tests/ffi/objc.lua:25 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').block` | có | có | có | Lua/compat/ffi_objc.lua:248 → Lua/compat/ffi_objc.lua:37 | tests/ffi/observed_objc.lua:37; tests/ffi/objc.lua:10; tests/device/ffi_check.lua:37 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('objc').class_name` = `require('objc').classname` | có | có | có | Lua/compat/ffi_objc.lua:190 → Lua/compat/ffi_objc.lua:33 | tests/ffi/observed_objc.lua:16; tests/ffi/objc.lua:18 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').classes` | có | có | có | Lua/compat/ffi_objc.lua:189 | tests/ffi/objc.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('objc').classname` | có | có | có | Lua/compat/ffi_objc.lua:190 → Lua/compat/ffi_objc.lua:33 | tests/ffi/observed_objc.lua:16; tests/ffi/objc.lua:18; tests/device/ffi_check.lua:41 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('objc').dispatch.async` | có | có | có |  |  |  | không | TEST-SKIP | chỉ hỏi được là có bảng dispatch: gọi thẳng vào libdispatch, sai đối số là chết tiến trình bản gốc (tests/ffi/dispatch.lua) |
| `require('objc').dispatch.sync` | có | có | có |  |  |  | không | TEST-SKIP | chỉ hỏi được là có bảng dispatch: gọi thẳng vào libdispatch, sai đối số là chết tiến trình bản gốc (tests/ffi/dispatch.lua) |
| `require('objc').ipairs` | có | có | có | Lua/compat/ffi_objc.lua:238 → Lua/compat/ffi_objc.lua:237 | tests/ffi/observed_objc.lua:32; tests/ffi/objc.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').isa` | có | có | có | Lua/compat/ffi_objc.lua:193 → Lua/compat/ffi_objc.lua:30 | tests/ffi/observed_objc.lua:18; tests/ffi/objc.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').ivar` | có | có | có | Lua/compat/ffi_objc.lua:197 → Lua/compat/ffi_objc.lua:38 | tests/ffi/observed_objc.lua:20; tests/ffi/objc.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').ivars` | có | có | có | Lua/compat/ffi_objc.lua:195 → Lua/compat/ffi_objc.lua:44 | tests/ffi/observed_objc.lua:21; tests/ffi/objc.lua:19 | PC đạt (2 bài) | không | MISMATCH | tên lớp dạng chữ: ở đây nhận, bản gốc từ chối (mở rộng) (docs/ORIGINAL-20261225.md “objc”) |
| `require('objc').metaclass` | có | có | có | Lua/compat/ffi_objc.lua:192 → Lua/compat/ffi_objc.lua:32 | tests/ffi/observed_objc.lua:17; tests/ffi/objc.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').method` | có | có | có | Lua/compat/ffi_objc.lua:196 → Lua/compat/ffi_objc.lua:32 | tests/ffi/observed_objc.lua:20; tests/ffi/objc.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').methodimp` | có | có | có | Lua/compat/ffi_objc.lua:199 → Lua/compat/ffi_objc.lua:90 | tests/ffi/objc.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('objc').methods` | có | có | có | Lua/compat/ffi_objc.lua:195 → Lua/compat/ffi_objc.lua:44 | tests/ffi/observed_objc.lua:21; tests/ffi/objc.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').new_block` = `require('objc').block` | có | có | có | Lua/compat/ffi_objc.lua:248 → Lua/compat/ffi_objc.lua:37 | tests/ffi/observed_objc.lua:37; tests/ffi/objc.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').newblock` = `require('objc').block` | có | có | có | Lua/compat/ffi_objc.lua:248 → Lua/compat/ffi_objc.lua:37 | tests/ffi/observed_objc.lua:37; tests/ffi/objc.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').newclass` | có | có | có | Lua/compat/ffi_objc.lua:217 → Lua/compat/ffi_objc.lua:37 | tests/ffi/observed_objc.lua:39; tests/ffi/objc.lua:23; tests/device/ffi_check.lua:39 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('objc').pairs` | có | có | có | Lua/compat/ffi_objc.lua:242 → Lua/compat/ffi_objc.lua:237 | tests/ffi/observed_objc.lua:32; tests/ffi/objc.lua:15 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').properties` | có | có | có | Lua/compat/ffi_objc.lua:195 → Lua/compat/ffi_objc.lua:44 | tests/ffi/observed_objc.lua:21; tests/ffi/objc.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').property` | có | có | có | Lua/compat/ffi_objc.lua:198 → Lua/compat/ffi_objc.lua:38 | tests/ffi/observed_objc.lua:20; tests/ffi/objc.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').responds` | có | có | có | Lua/compat/ffi_objc.lua:194 → Lua/compat/ffi_objc.lua:34 | tests/ffi/observed_objc.lua:19; tests/ffi/objc.lua:18 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').setmethodimp` | có | có | có | Lua/compat/ffi_objc.lua:216 → Lua/compat/ffi_objc.lua:38 | tests/ffi/objc.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('objc').superclass` | có | có | có | Lua/compat/ffi_objc.lua:191 → Lua/compat/ffi_objc.lua:32 | tests/ffi/observed_objc.lua:17; tests/ffi/objc.lua:18 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('objc').throw` | có | có | có | Lua/compat/ffi_objc.lua:267 → Lua/compat/ffi.c:32 | tests/device/calls_check.lua:15 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('objc').tolua` | có | có | có | Lua/compat/ffi_objc.lua:233 → Lua/compat/ffi.c:32 | tests/ffi/observed_objc.lua:30; tests/ffi/objc.lua:13; tests/device/ffi_check.lua:33 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | MISMATCH | đổi được cả NSDate, NSData và giữ chữ có byte 0; bản gốc từ chối NSDate, cắt chữ ở byte 0 (cố ý) (docs/ORIGINAL-20261225.md “objc”) |
| `require('objc').toobj` | có | có | có | Lua/compat/ffi_objc.lua:227 → Lua/compat/ffi_objc.lua:34 | tests/ffi/observed_objc.lua:30; tests/ffi/objc.lua:14; tests/device/ffi_check.lua:34 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('objc').try` | có | có | có |  | tests/device/calls_check.lua:15 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('objc').try_catch` | có | có | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('objc').trycatch` | có | có | có |  | tests/device/calls_check.lua:15 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## onnxruntime

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('onnxruntime').box_points` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:63 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').clamp` | có | có | có | Lua/handbook/coreml.lua:464 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').clip_boxes` | có | có | có | Lua/handbook/coreml.lua:196 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').clip_keypoints` | có | có | có | Lua/handbook/coreml.lua:214 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').concat` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').configure` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort (C); tests/ort/session.lua:6; tests/device/matrix_check.lua:21 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').create_decoder` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:179; tests/compat/observed_objs.lua:33; tests/compat/observed_ort.lua:11; tests/compat/observed_refcv_more.lua:55 | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('onnxruntime').crop_masks_by_boxes` | có | có | có | Lua/handbook/coreml.lua:332 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').ctc_greedy_decode` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:100 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').db_postprocess` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:90 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').decode_dense_detection` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:131; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:80 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').decode_matrix_candidates` | có | có | có | Lua/handbook/coreml.lua:496 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:77 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').decode_yolo` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/handbook/coreml.lua:74 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').decode_yolo_obb` | có | có | có | Lua/handbook/coreml.lua:495 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:76 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').exp` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').image_from_tensor` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:615; tests/handbook/coreml.lua:114 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').load_custom_op_library` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort/observed_life.lua:37 | PC đạt (1 bài) | không | MISMATCH | iOS chỉ nạp mã ký cùng ứng dụng: từ chối với câu lỗi khác bản gốc (docs/ORIGINAL-20261225.md dòng 911) |
| `require('onnxruntime').map` | có | có | có | Lua/handbook/coreml.lua:875 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:13; tests/ort/observed_life.lua:14; tests/handbook/tokenizer.lua:59; tests/ort/session.lua:25 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('onnxruntime').mask_iou` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/handbook/coreml.lua:84 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').mask_to_polygon` | có | có | có | Lua/handbook/coreml.lua:500 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:85 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').matmul` | có | có | có | Lua/compat/TensorCore.h:781 → iOS/TensorCore.h:429 | tests/compat/matrix_masks.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').nms` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').obb_records_from_rows` | có | có | có | Lua/handbook/coreml.lua:497 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:69 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').optional` | có | có | có | Lua/handbook/coreml.lua:936 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:14; tests/ort/observed_life.lua:15; tests/handbook/tokenizer.lua:60; tests/ort/session.lua:26 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('onnxruntime').points_to_records` | có | có | có | Lua/handbook/coreml.lua:497 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:67 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').project_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').proto_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:87 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').providers` | có | có | có | Lua/handbook/coreml.lua:997 | tests/ort/observed.lua:14; tests/handbook/tokenizer.lua:54; tests/ort (C); tests/ort/session.lua:5 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('onnxruntime').records_from_boxes` | có | có | có | Lua/handbook/coreml.lua:221 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:68 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').reshape_keypoints` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').resize_masks` | có | có | có | Lua/handbook/coreml.lua:499 → iOS/TensorCore.h:781 | tests/compat/matrix_masks.lua; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:84 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').rotated_iou` | có | có | có | Lua/handbook/coreml.lua:494 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:63 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').rotated_nms` | có | có | có | Lua/handbook/coreml.lua:493 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:169; tests/handbook/coreml.lua:61; tests/handbook/tokenizer.lua:50 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').run_options` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort/observed.lua:14; tests/ort/observed_life.lua:12; tests/ort/session.lua:34; tests/device/matrix_check.lua:21 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').sample_logits` | có | có | có | Lua/handbook/coreml.lua:503 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml.lua:182; tests/compat/observed_n4ml_sample.lua:46; tests/handbook/coreml.lua:101 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').scale_boxes` | có | có | có | Lua/handbook/coreml.lua:194 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:111 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').scale_keypoints` | có | có | có | Lua/handbook/coreml.lua:502 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').scale_points` | có | có | có | Lua/handbook/coreml.lua:477 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:123; tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:65 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').sequence` | có | có | có | Lua/handbook/coreml.lua:875 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:13; tests/ort/observed_life.lua:14; tests/handbook/tokenizer.lua:58; tests/ort/session.lua:24 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('onnxruntime').session` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort/observed.lua:6; tests/ort/observed_life.lua:13; tests/ort (C); tests/ort/session.lua:21; tests/device/matrix_check.lua:24 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').session_from_bytes` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort/session.lua:20; tests/device/matrix_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').sigmoid` | có | có | có | Lua/handbook/coreml.lua:465 → iOS/TensorCore.h:781 | tests/compat/observed_pix2.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').sparse_tensor` | có | có | có | Lua/handbook/coreml.lua:875 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:61; tests/ort/session.lua:27 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').sparse_tensor_from_dense` | có | có | có | Lua/handbook/coreml.lua:966 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:13; tests/ort/observed_life.lua:14; tests/handbook/tokenizer.lua:61 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').stack` | có | có | có | Lua/handbook/coreml.lua:492 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:100; tests/handbook/regress56.lua:13; tests/handbook/regress57.lua:13 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor` | có | có | có | Lua/handbook/coreml.lua:10 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:640; tests/compat/observed_n4ml.lua:169; tests/compat/observed_n4ml_options.lua:124; tests/compat/observed_ncnn.lua:33; tests/device/image_check.lua:71 | PC đạt (19 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_bytes` | có | có | có | Lua/handbook/coreml.lua:910 → iOS/TensorCore.h:781 | tests/handbook/tokenizer.lua:52 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_cv_mat` | có | có | có | Lua/handbook/coreml.lua:505 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:614; tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:116 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_image` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/compat/observed_cs.lua:613; tests/handbook/coreml.lua:106; tests/handbook/tokenizer.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_images` | có | có | có | Lua/handbook/coreml.lua:504 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:113 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_quad` | có | có | có | Lua/handbook/coreml.lua:506 → iOS/TensorCore.h:781 | tests/compat/observed_n4ml_options.lua:128; tests/handbook/coreml.lua:115 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tensor_from_quads` | có | có | có | Lua/handbook/coreml.lua:506 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:116 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').threshold_masks` | có | có | có | Lua/handbook/coreml.lua:498 → iOS/TensorCore.h:781 | tests/compat/matrix_tensors.lua; tests/handbook/coreml.lua:83 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').tracker` | có | có | có | Lua/handbook/coreml.lua:501 → iOS/TensorCore.h:781 | tests/compat/observed_objs.lua:33; tests/compat/observed_ort.lua:11; tests/compat/observed_refcv_more.lua:55; tests/compat/observed_yolo.lua:10 | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('onnxruntime').value` | có | có | có | Lua/handbook/coreml.lua:875 → iOS/TensorCore.h:781 | tests/compat/observed_ort.lua:26; tests/ort/observed_life.lua:32; tests/handbook/tokenizer.lua:58 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('onnxruntime').version` | có | có | có | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 | tests/ort/observed.lua:6; tests/ort/session.lua:5; tests/device/image_check.lua:71 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('onnxruntime').where` | có | có | có | Lua/handbook/coreml.lua:491 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:44; tests/handbook/regress56.lua:23 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('onnxruntime').xywh_to_xyxy` | có | có | có | Lua/handbook/coreml.lua:163 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('onnxruntime').xyxy_to_xywh` | có | có | có | Lua/handbook/coreml.lua:164 → iOS/TensorCore.h:781 | tests/handbook/coreml.lua:51 | PC đạt (1 bài) | không | TEST-PASS |  |

## openssl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('openssl').FIPS_mode` | có | có | có | Lua/extlibs/openssl.lua:287 → Lua/extlibs/openssl.lua:20 | tests/extlibs/openssl.lua:109; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.d2i_asn1type` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.get_object` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_generalizedtime` = `require('openssl').pkcs7.NOVERIFY` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_integer` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:30 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_object` = `require('openssl').pkcs7.read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_string` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_type` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.new_utctime` = `require('openssl').pkcs7.STREAM` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.put_object` = `require('openssl').pkey.DHX` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.tostring` | có | có | có | Lua/extlibs/openssl.lua:326 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').asn1.txt2nid` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').base64` | có | có | có | Lua/extlibs/openssl.lua:255 → Lua/extlibs/openssl.lua:13 | tests/extlibs/openssl.lua:107; tests/extlibs/openssl_full.lua:38; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bio.accept` | có | có | có | Lua/extlibs/openssl.lua:367 → Lua/extlibs/openssl.lua:11 | tests/extlibs-ssl (C); tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.connect` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/compat_net/openssl.lua:8; tests/extlibs-ssl (C); tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bio.dgram` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs-ssl (C); tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.fd` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_ready.lua:28; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.file` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:37; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.filter` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:35; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.mem` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:33; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bio.null` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bio.pair` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:34; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bio.socket` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/compat_net/calls_net.lua:71 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__add` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__div` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__eq` | có | có | có | Lua/extlibs/openssl.lua:329 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:57; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__gc` | có | có | có | Lua/extlibs/openssl.lua:11 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('openssl').bn.__lt` | có | có | có | Lua/extlibs/openssl.lua:329 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__mod` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__mul` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__pow` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__sub` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__tostring` | có | có | có | Lua/extlibs/openssl.lua:135 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.__unm` | có | có | có | Lua/extlibs/openssl.lua:328 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.abs` | có | có | có | Lua/extlibs/openssl.lua:317 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.add` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.addmod` | có | có | có | Lua/extlibs/openssl.lua:318 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.aprime` | có | có | có | Lua/extlibs/openssl.lua:324 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.bits` | có | có | có | Lua/extlibs/openssl.lua:322 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.compare` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.div` | có | có | có | Lua/extlibs/openssl.lua:314 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.divmod` | có | có | có | Lua/extlibs/openssl.lua:315 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:32; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.gcd` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.invmod` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.isneg` | có | có | có | Lua/extlibs/openssl.lua:323 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.isodd` | có | có | có | Lua/extlibs/openssl.lua:323 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.isone` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.isprime` | có | có | có | Lua/extlibs/openssl.lua:324 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.iszero` | có | có | có | Lua/extlibs/openssl.lua:323 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.mod` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.mul` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.mulmod` | có | có | có | Lua/extlibs/openssl.lua:318 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.neg` | có | có | có | Lua/extlibs/openssl.lua:317 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.number` | có | có | có | Lua/extlibs/openssl.lua:15 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:68; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').bn.pow` | có | có | có | Lua/extlibs/openssl.lua:320 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.powmod` | có | có | có | Lua/extlibs/openssl.lua:319 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.random` | có | có | có | Lua/extlibs/openssl.lua:244 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.rmod` | có | có | có | Lua/extlibs/openssl.lua:316 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.sqr` | có | có | có | Lua/extlibs/openssl.lua:317 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.sqrmod` | có | có | có | Lua/extlibs/openssl.lua:318 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.sqrtmod` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.sub` | có | có | có | Lua/extlibs/openssl.lua:313 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.submod` | có | có | có | Lua/extlibs/openssl.lua:318 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').bn.text` | có | có | có | Lua/extlibs/openssl.lua:312 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:31; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').bn.tohex` | có | có | có | Lua/extlibs/openssl.lua:326 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.tonumber` | có | có | có | Lua/extlibs/openssl.lua:275 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:30; tests/extlibs/openssl_full.lua:30; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.tostring` = `require('openssl').pkey.parse` | có | có | có | Lua/extlibs/openssl.lua:326 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua:17 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').bn.totext` | có | có | có | Lua/extlibs/openssl.lua:326 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.cipher` | có | có | có | Lua/extlibs/openssl.lua:108 → Lua/extlibs/openssl.lua:19 | tests/extlibs/openssl.lua:81; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.decrypt` | có | có | có | Lua/extlibs/openssl.lua:104 → Lua/extlibs/openssl.lua:19 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:123; tests/extlibs/openssl_full.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.decrypt_new` | có | có | có | Lua/extlibs/openssl.lua:118 → Lua/extlibs/openssl.lua:19 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:47; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.encrypt` | có | có | có | Lua/extlibs/openssl.lua:100 → Lua/extlibs/openssl.lua:19 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:123; tests/extlibs/openssl_full.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.encrypt_new` | có | có | có | Lua/extlibs/openssl.lua:118 → Lua/extlibs/openssl.lua:19 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:53; tests/extlibs/openssl_full.lua:69 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.get` | có | có | có | Lua/extlibs/openssl.lua:99 → Lua/extlibs/openssl.lua:66 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:104; tests/extlibs/openssl_full.lua:13 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.list` | có | có | có | Lua/extlibs/openssl.lua:98 | tests/extlibs/openssl.lua:79; tests/extlibs/openssl_full.lua:13; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').cipher.new` | có | có | có | Lua/extlibs/openssl.lua:112 → Lua/extlibs/openssl.lua:19 | tests/compat_net/keys.lua:38; tests/extlibs/openssl.lua:45; tests/extlibs/openssl_full.lua:41; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').clear_error` | có | có | có | Lua/extlibs/openssl.lua:284 | tests/compat_net/openssl.lua:10; tests/extlibs/openssl.lua:67; tests/extlibs/openssl_full.lua:37; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').cms.EncryptedData_decrypt` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:50; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.EncryptedData_encrypt` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:50; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.compress` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:49; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.data` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').cms.decrypt` | có | có | có | Lua/extlibs/openssl.lua:105 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:48; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.digest_create` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:50; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.digest_verify` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:50; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.encrypt` | có | có | có | Lua/extlibs/openssl.lua:101 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:47; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.export` | có | có | có | Lua/extlibs/openssl.lua:367 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:48; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.new` | có | có | có | Lua/extlibs/openssl.lua:113 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:38; tests/extlibs/openssl_full.lua:41; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').cms.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:45; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.sign` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:49; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.uncompress` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:49; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').cms.verify` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:49; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').dh.generate_parameters` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:58; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').dh.problems` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').digest.digest` | có | có | có | Lua/extlibs/openssl.lua:186 → Lua/extlibs/openssl.lua:19 | tests/compat_net/keys.lua:22; tests/compat_net/oldtls.lua:15; tests/extlibs (C); tests/extlibs-ssl (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('openssl').digest.get` | có | có | có | Lua/extlibs/openssl.lua:184 → Lua/extlibs/openssl.lua:66 | tests/extlibs/openssl.lua:92; tests/extlibs/openssl_full.lua:12; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').digest.list` | có | có | có | Lua/extlibs/openssl.lua:183 | tests/extlibs/openssl.lua:96; tests/extlibs/openssl_full.lua:12; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').digest.new` | có | có | có | Lua/extlibs/openssl.lua:185 → Lua/extlibs/openssl.lua:19 | tests/compat_net/keys.lua:38; tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:93 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('openssl').digest.signInit` | có | có | có | Lua/extlibs/openssl.lua:187 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:23; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').digest.verifyInit` | có | có | có | Lua/extlibs/openssl.lua:187 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:23; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').dsa.generate_key` | có | có | có | Lua/extlibs/openssl.lua:394 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ec.do_sign` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ec.do_verify` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ec.list` | có | có | có | Lua/extlibs/openssl.lua:280 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ec.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:45; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ec.sign` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ec.verify` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').error` | có | có | có | Lua/extlibs/openssl.lua:282 | tests/extlibs/openssl.lua:67; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').errors` | có | có | có | Lua/extlibs/openssl.lua:283 | tests/compat_net/keys.lua:11; tests/extlibs/openssl.lua:67; tests/extlibs/openssl_full.lua:70; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').hex` | có | có | có | Lua/extlibs/openssl.lua:250 → Lua/extlibs/openssl.lua:13 | tests/compat_net/keys.lua:35; tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_openssl.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('openssl').hmac.hmac` | có | có | có | Lua/extlibs/openssl.lua:227 → Lua/extlibs/openssl.lua:19 | tests/extlibs/openssl.lua:102; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').hmac.new` | có | có | có | Lua/extlibs/openssl.lua:222 → Lua/extlibs/openssl.lua:19 | tests/compat_net/keys.lua:38; tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/openssl.lua:98 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('openssl').kdf.derive` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:28; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').lhash_load` | có | có | có | Lua/extlibs/openssl.lua:288 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').lhash_read` | có | có | có | Lua/extlibs/openssl.lua:288 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_ready.lua:29; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').list` | có | có | có | Lua/extlibs/openssl.lua:278 → Lua/extlibs/openssl.lua:12 | tests/extlibs/openssl.lua:109; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ocsp.basicresp_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ocsp.certid_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ocsp.request_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ocsp.request_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:54; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ocsp.response_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs12.export` | có | có | có | Lua/extlibs/openssl.lua:367 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:52; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs12.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:45; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.create` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.decrypt` | có | có | có | Lua/extlibs/openssl.lua:105 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:51; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.encrypt` = `require('openssl').bio.filter` | có | có | có | Lua/extlibs/openssl.lua:101 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:51; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.new` | có | có | có | Lua/extlibs/openssl.lua:113 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:38; tests/extlibs/openssl_full.lua:41; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.read` = `require('openssl').bn.__eq` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:45; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.sign` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:51; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkcs7.verify` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:51; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.as_sm2` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.bits` | có | có | có | Lua/extlibs/openssl.lua:322 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:8; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.ctx_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:23; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.decrypt` | có | có | có | Lua/extlibs/openssl.lua:105 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.derive` = `require('openssl').bn.mul` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.encrypt` | có | có | có | Lua/extlibs/openssl.lua:101 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:15; tests/extlibs/openssl_full.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.export` = `require('openssl').bn.rmod` | có | có | có | Lua/extlibs/openssl.lua:367 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:10; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.get_public` | có | có | có | Lua/extlibs/openssl.lua:365 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:13; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.is_private` | có | có | có | Lua/extlibs/openssl.lua:363 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:8; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.new` | có | có | có | Lua/extlibs/openssl.lua:113 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:24; tests/extlibs/matrix_openssl.lua:14; tests/extlibs/openssl_full.lua:19; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.open` = `require('openssl').bn.text` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:24; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.open_final` = `require('openssl').bn.tohex` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.open_init` = `require('openssl').bn.tonumber` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.open_update` = `require('openssl').bio.accept` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.parse` | có | có | có | Lua/extlibs/openssl.lua:381 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:19; tests/extlibs/matrix_openssl.lua; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:10; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.seal` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:24; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.seal_final` = `require('openssl').bio.null` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.seal_init` = `require('openssl').bio.pair` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.seal_update` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.sign` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').pkey.verify` = `require('openssl').bn.add` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:18; tests/extlibs/openssl_full.lua:20; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').rand_add` | có | có | có | Lua/extlibs/openssl.lua:286 → Lua/extlibs/openssl.lua:13 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rand_load` | có | có | có | Lua/extlibs/openssl.lua:288 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rand_status` | có | có | có | Lua/extlibs/openssl.lua:285 | tests/extlibs/openssl.lua:109; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rand_write` | có | có | có | Lua/extlibs/openssl.lua:288 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_ready.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').random` | có | có | có | Lua/extlibs/openssl.lua:243 → Lua/extlibs/openssl.lua:12 | tests/extlibs/openssl.lua:108; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.decrypt` | có | có | có | Lua/extlibs/openssl.lua:105 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.encrypt` | có | có | có | Lua/extlibs/openssl.lua:101 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.export` | có | có | có | Lua/extlibs/openssl.lua:367 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.generate_key` | có | có | có | Lua/extlibs/openssl.lua:394 → Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.isprivate` | có | có | có | Lua/extlibs/openssl.lua:395 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.padding_add` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.padding_check` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.parse` | có | có | có | Lua/extlibs/openssl.lua:381 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/openssl_full.lua:45; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.set_engine` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.sign` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.size` | có | có | có | Lua/extlibs/openssl.lua:395 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:21; tests/extlibs/matrix_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').rsa.verify` = `require('openssl').bn.__name` | có | có | có | Lua/extlibs/openssl.lua:199 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:22; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').srp.calc_x` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').srp.get_default_gN` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:57; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ssl.alert_desc` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ssl.alert_type` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ssl.ctx_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/compat_net/openssl.lua:10; tests/extlibs-ssl (C); tests/extlibs/openssl_full.lua:60; tests/extlibs/upstream_openssl.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('openssl').ssl.session_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ssl.session_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:65 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.req_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:55; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ts.req_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.resp_ctx_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/openssl_full.lua:56; tests/extlibs/upstream_openssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ts.resp_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.ts_accuracy_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.ts_accuracy_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.ts_msg_imprint_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua; tests/extlibs/openssl_full.lua:55 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('openssl').ts.ts_msg_imprint_read` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').ts.verify_ctx_new` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').version` | có | có | có | Lua/extlibs/openssl.lua:268 | tests/compat_net/keys.lua:5; tests/compat_net/openssl.lua:2; tests/extlibs/matrix_openssl.lua:10; tests/extlibs/matrix_ready.lua:27 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('openssl').x509.certtypes` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').x509.new` | có | có | có | Lua/extlibs/openssl.lua:113 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:38; tests/extlibs/openssl_full.lua:41; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').x509.purpose` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('openssl').x509.read` | có | có | có | Lua/extlibs/openssl.lua:348 → Lua/extlibs/openssl.lua:11 | tests/compat_net/keys.lua:34; tests/extlibs/openssl_full.lua:44; tests/extlibs/upstream_openssl.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('openssl').x509.verify_cert_error_string` | có | có | có | Lua/extlibs/openssl.lua:11 | tests/extlibs/matrix_openssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## paddleocr_ncnn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('paddleocr_ncnn').backend_version` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:85 → Lua/compat/image_yolo_backends.lua:8 | tests/compat/observed_ncnn.lua:65; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('paddleocr_ncnn').create` = `require('paddleocr_ncnn').new` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:95 → Lua/compat/image_yolo_backends.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('paddleocr_ncnn').has_vulkan` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:86 | tests/compat/observed_ncnn.lua:65; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('paddleocr_ncnn').new` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:95 → Lua/compat/image_yolo_backends.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('paddleocr_ncnn').open` = `require('paddleocr_ncnn').new` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:95 → Lua/compat/image_yolo_backends.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('paddleocr_ncnn').version` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:84 | tests/compat/observed_ncnn.lua:65; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## paddleocr_onnx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('paddleocr_onnx').create` = `require('paddleocr_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:222 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:58; tests/ort/observed_ppocr.lua:19; tests/ort/observed_prep.lua:8 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('paddleocr_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:222 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:58; tests/ort/observed_ppocr.lua:19; tests/ort/observed_prep.lua:8 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('paddleocr_onnx').open` = `require('paddleocr_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:222 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:58; tests/ort/observed_ppocr.lua:19; tests/ort/observed_prep.lua:8 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |

## path

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('path').abspath` | có | có | có | third_party/lua-path/path.lua:531 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').adate` | có | có | có | third_party/lua-path/path.lua:350 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').atime` | có | có | có | third_party/lua-path/path.lua:306 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').attrib` | có | có | có | third_party/lua-path/path.lua:271 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').basename` | có | có | có | third_party/lua-path/path.lua:181 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').cdate` | có | có | có | third_party/lua-path/path.lua:348 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').chdir` | có | có | có | third_party/lua-path/path.lua:321 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').copy` | có | có | có | third_party/lua-path/path.lua:440 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').ctime` | có | có | có | third_party/lua-path/path.lua:296 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').currentdir` | có | có | có | third_party/lua-path/path.lua:261 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').dirname` | có | có | có | third_party/lua-path/path.lua:186 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').each` | có | có | có | third_party/lua-path/path.lua:387 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').ensure_dir_end` | có | có | có | third_party/lua-path/path.lua:56 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').exists` | có | có | có | third_party/lua-path/path.lua:276 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('path').extension` | có | có | có | third_party/lua-path/path.lua:190 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').fullpath` | có | có | có | third_party/lua-path/path.lua:231 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').getatime` | có | có | có | third_party/lua-path/path.lua:533 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').getctime` | có | có | có | third_party/lua-path/path.lua:532 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').getmtime` | có | có | có | third_party/lua-path/path.lua:534 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').getsize` | có | có | có | third_party/lua-path/path.lua:535 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').has_dir_end` | có | có | có | third_party/lua-path/path.lua:388 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').isabs` | có | có | có | third_party/lua-path/path.lua:529 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').isdir` | có | có | có | third_party/lua-path/path.lua:281 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').isempty` | có | có | có | third_party/lua-path/path.lua:326 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').isfile` | có | có | có | third_party/lua-path/path.lua:286 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').isfullpath` | có | có | có | third_party/lua-path/path.lua:138 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').islink` | có | có | có | third_party/lua-path/path.lua:291 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').isunc` | có | có | có | third_party/lua-path/path.lua:60 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').join` | có | có | có | third_party/lua-path/path.lua:104 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').join_` | có | có | có | third_party/lua-path/path.lua:126 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').mdate` | có | có | có | third_party/lua-path/path.lua:349 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').mkdir` | có | có | có | third_party/lua-path/path.lua:353 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:42; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').mtime` | có | có | có | third_party/lua-path/path.lua:301 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').new` | có | có | có | third_party/lua-path/path.lua:566 → third_party/lua-path/path.lua:538 | tests/compat/observed_oss.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').normalize` | có | có | có | third_party/lua-path/path.lua:124 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').normalize_sep` | có | có | có | third_party/lua-path/path.lua:68 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').normolize` | có | có | có | third_party/lua-path/path.lua:70 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').normolize_sep` | có | có | có | third_party/lua-path/path.lua:64 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').normpath` | có | có | có | third_party/lua-path/path.lua:530 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').quote` | có | có | có | third_party/lua-path/path.lua:41 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').remove` | có | có | có | third_party/lua-path/path.lua:478 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').remove_dir_end` | có | có | có | third_party/lua-path/path.lua:52 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').remove_impl` | có | có | có | third_party/lua-path/path.lua:493 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').rename` | có | có | có | third_party/lua-path/path.lua:380 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').rmdir` | có | có | có | third_party/lua-path/path.lua:375 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').root` | có | có | có | third_party/lua-path/path.lua:88 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').size` | có | có | có | third_party/lua-path/path.lua:249 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').split` | có | có | có | third_party/lua-path/path.lua:528 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').splitdrive` | có | có | có | third_party/lua-path/path.lua:174 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').splitext` | có | có | có | third_party/lua-path/path.lua:147 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:79 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').splitpath` | có | có | có | third_party/lua-path/path.lua:153 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').splitroot` | có | có | có | third_party/lua-path/path.lua:90 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').tmpdir` | có | có | có | third_party/lua-path/path.lua:236 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').tmpname` | có | có | có | third_party/lua-path/path.lua:241 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').touch` | có | có | có | third_party/lua-path/path.lua:311 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path').unquote` | có | có | có | third_party/lua-path/path.lua:34 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path').user_home` | có | có | có | third_party/lua-path/path.lua:203 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.findfile').load` | có | có | có | third_party/lua-path/path/findfile.lua:21 | tests/compat_net/calls_net.lua:84 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').atime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:33 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').attributes` = `lfs.attributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_elert.lua:40; tests/compat/observed_files.lua:59; tests/compat/observed_n4sys.lua:30; tests/compat/observed_refstd_file.lua | PC đạt (18 bài) | không | TEST-PASS |  |
| `require('path.fs').chdir` = `lfs.chdir` | có | có | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7415 | tests/compat/observed_ask28.lua; tests/compat/shell_mv_volumes.lua:24; tests/compat/std_more.lua:5; tests/compat/std_shell.lua:165 | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('path.fs').copy` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:57 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').ctime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:31 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').currentdir` = `lfs.currentdir` | có | có | có | Lua/compat/std.lua:224 → Lua/compat/std_libs.c | tests/compat/observed_ask28.lua; tests/compat/observed_cv_hog.lua:16; tests/compat/observed_cv_more.lua:4; tests/compat/observed_cv_obj.lua:100 | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('path.fs').dir` = `lfs.dir` | có | có | có | Lua/compat/std.lua:236 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (16 bài) | không | TEST-PASS |  |
| `require('path.fs').each` | có | có | có | third_party/lua-path/path/findfile.lua:59 → third_party/lua-path/path/findfile.lua:25 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').each_impl` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:277 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').exists` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:39 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').foreach` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:236 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').isdir` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:41 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').isfile` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:43 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').islink` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:45 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').link` = `lfs.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/compat/observed_files.lua:58; tests/compat/observed_n4sys.lua:11; tests/compat/observed_noexec.lua:15; tests/compat/observed_refstd_lfs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('path.fs').mkdir` = `lfs.mkdir` | có | có | có | Lua/compat/std_extra.lua:559 → Lua/compat/std_libs.c | tests/compat/observed_n4net.lua:33; tests/compat/observed_n4sys.lua:7; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:5 | PC đạt (19 bài) | không | TEST-PASS |  |
| `require('path.fs').move` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:98 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').mtime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:35 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').remove` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:113 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').rmdir` = `lfs.rmdir` | có | có | có | Lua/compat/std_lang.lua:1842 → Lua/compat/std_libs.c | tests/compat/observed_1223.lua:18; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:41; tests/compat/matrix_posix.lua | PC đạt (14 bài) | không | TEST-PASS |  |
| `require('path.fs').setmode` = `lfs.setmode` | có | có | có | Lua/compat/std_shell.lua:17 → Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.fs').size` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:37 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').symlinkattributes` = `lfs.symlinkattributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:34; tests/compat/observed_n4sys.lua:5; tests/compat/observed_noexec.lua:42; tests/compat/observed_refstd_lfs.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('path.fs').tmpdir` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:123 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.fs').touch` = `lfs.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_refstd_lfs.lua; tests/handbook/file.lua:16 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').atime` = `require('path.fs').atime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:33 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').attributes` = `lfs.attributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_elert.lua:40; tests/compat/observed_files.lua:59; tests/compat/observed_n4sys.lua:30; tests/compat/observed_refstd_file.lua | PC đạt (18 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').chdir` = `lfs.chdir` | có | có | có | Lua/compat/std.lua:138 → iOS/AutoBridge.c:7415 | tests/compat/observed_ask28.lua; tests/compat/shell_mv_volumes.lua:24; tests/compat/std_more.lua:5; tests/compat/std_shell.lua:165 | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').copy` = `require('path.fs').copy` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:57 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').ctime` = `require('path.fs').ctime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:31 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').currentdir` = `lfs.currentdir` | có | có | có | Lua/compat/std.lua:224 → Lua/compat/std_libs.c | tests/compat/observed_ask28.lua; tests/compat/observed_cv_hog.lua:16; tests/compat/observed_cv_more.lua:4; tests/compat/observed_cv_obj.lua:100 | PC đạt (11 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').dir` = `lfs.dir` | có | có | có | Lua/compat/std.lua:236 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:59; tests/compat/observed_noexec.lua:7; tests/compat/observed_refstd_lfs.lua; tests/borrowed/memory.lua:14 | PC đạt (16 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').each` = `require('path.fs').each` | có | có | có | third_party/lua-path/path/findfile.lua:59 → third_party/lua-path/path/findfile.lua:25 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').each_impl` = `require('path.fs').each_impl` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:277 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').exists` = `require('path.fs').exists` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:39 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').foreach` = `require('path.fs').foreach` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:236 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').isdir` = `require('path.fs').isdir` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:41 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').isfile` = `require('path.fs').isfile` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:43 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').islink` = `require('path.fs').islink` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:45 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').link` = `lfs.link` | có | có | có | Lua/compat/std.lua:161 → Lua/compat/std_libs.c:35 | tests/compat/observed_files.lua:58; tests/compat/observed_n4sys.lua:11; tests/compat/observed_noexec.lua:15; tests/compat/observed_refstd_lfs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').mkdir` = `lfs.mkdir` | có | có | có | Lua/compat/std_extra.lua:559 → Lua/compat/std_libs.c | tests/compat/observed_n4net.lua:33; tests/compat/observed_n4sys.lua:7; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:5 | PC đạt (19 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').move` = `require('path.fs').move` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:98 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').mtime` = `require('path.fs').mtime` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:35 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').remove` = `require('path.fs').remove` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:113 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').rmdir` = `lfs.rmdir` | có | có | có | Lua/compat/std_lang.lua:1842 → Lua/compat/std_libs.c | tests/compat/observed_1223.lua:18; tests/compat/observed_refstd_lfs.lua; tests/compat/observed_rights.lua:41; tests/compat/matrix_posix.lua | PC đạt (14 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').setmode` = `lfs.setmode` | có | có | có | Lua/compat/std_shell.lua:17 → Lua/compat/std_libs.c | tests/compat/observed_refstd_lfs.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').size` = `require('path.fs').size` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:37 → Lua/compat/std_libs.c | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').symlinkattributes` = `lfs.symlinkattributes` | có | có | có | Lua/compat/std.lua:140 → Lua/compat/std_libs.c | tests/compat/observed_files.lua:34; tests/compat/observed_n4sys.lua:5; tests/compat/observed_noexec.lua:42; tests/compat/observed_refstd_lfs.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').tmpdir` = `require('path.fs').tmpdir` | có | có | có | third_party/lua-path/path/lfs/impl/fs.lua:123 → third_party/lua-path/path/lfs/impl/fs.lua:121 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.lfs.fs').touch` = `lfs.touch` | có | có | có | Lua/compat/std.lua:184 → Lua/compat/std_libs.c:23 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_refstd_lfs.lua; tests/handbook/file.lua:16 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('path.module').abspath` = `require('path').abspath` | có | có | có | third_party/lua-path/path.lua:531 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').adate` = `require('path').adate` | có | có | có | third_party/lua-path/path.lua:350 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').atime` = `require('path').atime` | có | có | có | third_party/lua-path/path.lua:306 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').attrib` = `require('path').attrib` | có | có | có | third_party/lua-path/path.lua:271 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').basename` = `require('path').basename` | có | có | có | third_party/lua-path/path.lua:181 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').cdate` = `require('path').cdate` | có | có | có | third_party/lua-path/path.lua:348 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').chdir` = `require('path').chdir` | có | có | có | third_party/lua-path/path.lua:321 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').copy` = `require('path').copy` | có | có | có | third_party/lua-path/path.lua:440 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').ctime` = `require('path').ctime` | có | có | có | third_party/lua-path/path.lua:296 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').currentdir` = `require('path').currentdir` | có | có | có | third_party/lua-path/path.lua:261 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').dirname` = `require('path').dirname` | có | có | có | third_party/lua-path/path.lua:186 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').each` = `require('path').each` | có | có | có | third_party/lua-path/path.lua:387 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').ensure_dir_end` = `require('path').ensure_dir_end` | có | có | có | third_party/lua-path/path.lua:56 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').exists` = `require('path').exists` | có | có | có | third_party/lua-path/path.lua:276 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('path.module').extension` = `require('path').extension` | có | có | có | third_party/lua-path/path.lua:190 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').fullpath` = `require('path').fullpath` | có | có | có | third_party/lua-path/path.lua:231 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').getatime` = `require('path').getatime` | có | có | có | third_party/lua-path/path.lua:533 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').getctime` = `require('path').getctime` | có | có | có | third_party/lua-path/path.lua:532 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').getmtime` = `require('path').getmtime` | có | có | có | third_party/lua-path/path.lua:534 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').getsize` = `require('path').getsize` | có | có | có | third_party/lua-path/path.lua:535 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').has_dir_end` = `require('path').has_dir_end` | có | có | có | third_party/lua-path/path.lua:388 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').isabs` = `require('path').isabs` | có | có | có | third_party/lua-path/path.lua:529 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').isdir` = `require('path').isdir` | có | có | có | third_party/lua-path/path.lua:281 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').isempty` = `require('path').isempty` | có | có | có | third_party/lua-path/path.lua:326 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').isfile` = `require('path').isfile` | có | có | có | third_party/lua-path/path.lua:286 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:82; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').isfullpath` = `require('path').isfullpath` | có | có | có | third_party/lua-path/path.lua:138 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').islink` = `require('path').islink` | có | có | có | third_party/lua-path/path.lua:291 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').isunc` = `require('path').isunc` | có | có | có | third_party/lua-path/path.lua:60 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').join` = `require('path').join` | có | có | có | third_party/lua-path/path.lua:104 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:78; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').join_` = `require('path').join_` | có | có | có | third_party/lua-path/path.lua:126 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').mdate` = `require('path').mdate` | có | có | có | third_party/lua-path/path.lua:349 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').mkdir` = `require('path').mkdir` | có | có | có | third_party/lua-path/path.lua:353 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:42; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').mtime` = `require('path').mtime` | có | có | có | third_party/lua-path/path.lua:301 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').new` = `require('path').new` | có | có | có | third_party/lua-path/path.lua:566 → third_party/lua-path/path.lua:538 | tests/compat/observed_oss.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').normalize` = `require('path').normalize` | có | có | có | third_party/lua-path/path.lua:124 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').normalize_sep` = `require('path').normalize_sep` | có | có | có | third_party/lua-path/path.lua:68 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').normolize` = `require('path').normolize` | có | có | có | third_party/lua-path/path.lua:70 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').normolize_sep` = `require('path').normolize_sep` | có | có | có | third_party/lua-path/path.lua:64 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').normpath` = `require('path').normpath` | có | có | có | third_party/lua-path/path.lua:530 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:80 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').quote` = `require('path').quote` | có | có | có | third_party/lua-path/path.lua:41 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').remove` = `require('path').remove` | có | có | có | third_party/lua-path/path.lua:478 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').remove_dir_end` = `require('path').remove_dir_end` | có | có | có | third_party/lua-path/path.lua:52 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').remove_impl` = `require('path').remove_impl` | có | có | có | third_party/lua-path/path.lua:493 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').rename` = `require('path').rename` | có | có | có | third_party/lua-path/path.lua:380 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').rmdir` = `require('path').rmdir` | có | có | có | third_party/lua-path/path.lua:375 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').root` = `require('path').root` | có | có | có | third_party/lua-path/path.lua:88 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').size` = `require('path').size` | có | có | có | third_party/lua-path/path.lua:249 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').split` = `require('path').split` | có | có | có | third_party/lua-path/path.lua:528 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').splitdrive` = `require('path').splitdrive` | có | có | có | third_party/lua-path/path.lua:174 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').splitext` = `require('path').splitext` | có | có | có | third_party/lua-path/path.lua:147 → third_party/lua-path/path.lua:542 | tests/compat/observed_oss.lua:79 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').splitpath` = `require('path').splitpath` | có | có | có | third_party/lua-path/path.lua:153 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').splitroot` = `require('path').splitroot` | có | có | có | third_party/lua-path/path.lua:90 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').tmpdir` = `require('path').tmpdir` | có | có | có | third_party/lua-path/path.lua:236 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').tmpname` = `require('path').tmpname` | có | có | có | third_party/lua-path/path.lua:241 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').touch` = `require('path').touch` | có | có | có | third_party/lua-path/path.lua:311 → third_party/lua-path/path.lua:542 | tests/compat/matrix_ready.lua:41 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('path.module').unquote` = `require('path').unquote` | có | có | có | third_party/lua-path/path.lua:34 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('path.module').user_home` = `require('path').user_home` | có | có | có | third_party/lua-path/path.lua:203 → third_party/lua-path/path.lua:542 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## posix

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('posix').LOG_MASK` | có | có | có | third_party/luaposix/ext/posix/syslog.c:115 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').S_ISBLK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:77 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').S_ISCHR` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:91 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').S_ISDIR` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:105 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua; tests/dataapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').S_ISFIFO` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:119 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').S_ISLNK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:133 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua; tests/fileapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').S_ISREG` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:147 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').S_ISSOCK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:161 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix')._exit` | có | có | có | Lua/compat/std_posix.lua:20 → iOS/AutoBridge.c:1917 | chỉ gọi sai đối số hoặc bị từ chối; tests/device/std_check.lua:39 | PC: chỉ kiểm lỗi; bộ kiểm iPhone đạt | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require('posix').abort` | có | có | có | Lua/compat/std_posix.lua:28 → iOS/AutoBridge.c:1917 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | UNVERIFIED | kết thúc tiến trình của script nên không hỏi được bản gốc; ở đây chỉ kết thúc script, trong tiến trình con thì mã 134 (Lua/compat/std_posix.lua) |
| `require('posix').accept` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:504 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').access` | có | có | có | third_party/luaposix/ext/posix/unistd.c:96 | tests/compat/std_new.lua:47; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').alarm` | có | có | có | Lua/compat/std_posix.lua:24 → Lua/compat/std_proc.c:451 | tests/compat/observed_posixargs.lua; tests/compat/std_new.lua:42; tests/extlibs/upstream_posix.lua; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').basename` | có | có | có | third_party/luaposix/ext/posix/libgen.c:36 | tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').bind` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:596 → third_party/luaposix/ext/posix/sys/socket.c:456 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').chdir` | có | có | có | Lua/compat/std_posix.lua:25 → Lua/compat/std_posix.lua:5 | tests/compat/observed_refstd_sys.lua; tests/compat/matrix_posixproc.lua:37; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').chmod` | có | có | có | third_party/luaposix/lib/posix/compat.lua:152 → third_party/luaposix/ext/posix/sys/stat.c:302 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').chown` | có | có | có | third_party/luaposix/ext/posix/unistd.c:172 | tests/compat/matrix_posix.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').close` | có | có | có | third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/calls_misc.lua:34; tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:18; tests/compat/matrix_ready.lua:32 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('posix').closelog` | có | có | có | third_party/luaposix/ext/posix/syslog.c:80 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').connect` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:637 → third_party/luaposix/ext/posix/sys/socket.c:431 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').creat` | có | có | có | third_party/luaposix/lib/posix/compat.lua:174 → third_party/luaposix/ext/posix/fcntl.c:139 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').ctermid` | có | có | có | third_party/luaposix/ext/posix/stdio.c:29 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').dir` | có | có | có | third_party/luaposix/ext/posix/dirent.c:31 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').dirname` | có | có | có | third_party/luaposix/ext/posix/libgen.c:66 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').dup` | có | có | có | third_party/luaposix/ext/posix/unistd.c:257 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').dup2` | có | có | có | third_party/luaposix/ext/posix/unistd.c:279 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').endgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:67 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').endpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:63 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').euidaccess` | có | có | có | third_party/luaposix/lib/posix/init.lua:75 → third_party/luaposix/ext/posix/unistd.c:96 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').exec` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:295 → third_party/luaposix/ext/posix/unistd.c:337 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix').execp` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:325 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix').execx` | có | có | có | third_party/luaposix/lib/posix/init.lua:117 → third_party/luaposix/ext/posix/unistd.c:354 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix').fdopen` | có | có | có | third_party/luaposix/ext/posix/stdio.c:110 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').fileno` | có | có | có | third_party/luaposix/ext/posix/stdio.c:52 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').files` | có | có | có | third_party/luaposix/ext/posix/dirent.c:96 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').fork` = `require('unix').fork` | có | có | có | Lua/compat/std_proc.c:456 | tests/compat/observed_speed2.lua:31; tests/compat/calls_misc.lua:32; tests/compat/calls_programs.lua:17; tests/compat/matrix_posixproc.lua:17; tests/device/std_check.lua:39 | PC đạt (14 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('posix').fstat` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:235 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').fsync` | có | có | có | third_party/luaposix/ext/posix/unistd.c:430 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').ftruncate` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1266 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').getaddrinfo` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:342 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getcwd` | có | có | có | third_party/luaposix/ext/posix/unistd.c:448 | tests/compat/matrix_posixproc.lua:37; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').getegid` = `require('unix').getegid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('posix').getenv` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:48 | tests/compat/std_new.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').geteuid` = `require('unix').geteuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:497 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').getgid` = `require('unix').getgid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:511 | tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:35; tests/extlibs/samples.lua:230; tests/extlibs/unix.lua:18 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').getgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:91 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getgrgid` | có | có | có | third_party/luaposix/ext/posix/grp.c:116 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getgrnam` | có | có | có | third_party/luaposix/ext/posix/grp.c:144 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getgroup` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:703 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getgroups` | có | có | có | third_party/luaposix/ext/posix/unistd.c:529 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').gethostid` = `require('posix').hostid` | có | có | có | Lua/compat/unistd.c:714 → third_party/luaposix/ext/posix/unistd.c:714 | tests/compat/matrix_posix.lua | PC đạt: trả nil “unsupported by this host”, bản gốc cũng vậy | không | TEST-PASS |  |
| `require('posix').getlogin` | có | có | có | third_party/luaposix/ext/posix/unistd.c:570 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getopt` | có | có | có | third_party/luaposix/ext/posix/unistd.c:617 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getpasswd` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:364 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getpeername` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:940 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:657 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:36 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').getpid` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:396 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').getppid` | có | có | có | third_party/luaposix/ext/posix/unistd.c:684 | tests/compat/matrix_posix.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').getpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:87 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getpwnam` | có | có | có | third_party/luaposix/ext/posix/pwd.c:112 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getpwuid` | có | có | có | third_party/luaposix/ext/posix/pwd.c:140 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getrlimit` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:748 → third_party/luaposix/ext/posix/sys/resource.c:67 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').getsockname` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:917 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getsockopt` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:820 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').gettimeofday` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:761 → third_party/luaposix/ext/posix/sys/time.c:56 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').getuid` = `require('unix').getuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:698 | tests/compat/observed_cbase.lua:103; tests/compat/matrix_more.lua; tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:35 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix').gmtime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:773 → third_party/luaposix/ext/posix/time.c:192 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').grantpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:94 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').hostid` | có | có | có | Lua/compat/unistd.c:714 → third_party/luaposix/ext/posix/unistd.c:714 | tests/compat/matrix_posix.lua | PC đạt: trả nil “unsupported by this host”, bản gốc cũng vậy | không | TEST-PASS |  |
| `require('posix').if_nametoindex` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:966 | tests/compat/matrix_ready.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').isatty` | có | có | có | third_party/luaposix/ext/posix/unistd.c:738 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posixproc.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').isgraph` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:787 → third_party/luaposix/ext/posix/ctype.c:42 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').isprint` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:796 → third_party/luaposix/ext/posix/ctype.c:56 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').kill` | có | có | có | Lua/compat/std_posix.lua:32 → Lua/compat/std_posix.c:164 | tests/compat/observed_refstd_sys.lua; tests/compat/calls_misc.lua:33; tests/compat/calls_programs.lua:10; tests/compat/matrix_posix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix').killpg` | có | có | có | Lua/compat/std_posix.lua:33 → Lua/compat/std_posix.c:164 | tests/compat/matrix_posixproc.lua:18; tests/extlibs/upstream_posix.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').lchown` | có | có | có | third_party/luaposix/ext/posix/unistd.c:766 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').link` | có | có | có | third_party/luaposix/ext/posix/unistd.c:791 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').linkat` | có | có | có | third_party/luaposix/ext/posix/unistd.c:816 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').listen` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:482 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').localtime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:807 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').lseek` | có | có | có | third_party/luaposix/ext/posix/unistd.c:841 | tests/compat/std_new.lua:46; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').lstat` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:207 | tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua; tests/fileapi (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').mkdir` | có | có | có | third_party/luaposix/lib/posix/compat.lua:189 → third_party/luaposix/ext/posix/sys/stat.c:258 | tests/compat/std_new.lua:48 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').mkdtemp` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:113 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').mkfifo` | có | có | có | third_party/luaposix/lib/posix/compat.lua:200 → third_party/luaposix/ext/posix/sys/stat.c:278 | tests/compat/observed_noexec.lua:74 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').mkstemp` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:154 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C); tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').mktime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:817 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').msgctl` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:122 | tests/compat/calls_misc.lua:36; tests/compat/matrix_posixproc.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').msgget` | có | có | có | third_party/luaposix/lib/posix/compat.lua:214 → third_party/luaposix/ext/posix/sys/msg.c:166 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').msgrcv` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:241 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').msgsnd` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:187 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').nanosleep` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:834 → third_party/luaposix/ext/posix/time.c:260 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').nice` | có | có | có | third_party/luaposix/ext/posix/unistd.c:862 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').open` | có | có | có | third_party/luaposix/lib/posix/compat.lua:236 → third_party/luaposix/ext/posix/fcntl.c:139 | tests/compat/matrix_posix.lua:20; tests/compat/matrix_posixproc.lua:20; tests/compat/std_new.lua:46; tests/compat_net/matrix_files.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('posix').openlog` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:853 → third_party/luaposix/lib/posix/deprecated.lua:191 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').openpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:195 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').openpty` | có | có | có | third_party/luaposix/lib/posix/init.lua:146 → third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/calls_misc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').pathconf` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:430 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').pclose` | có | có | có | Lua/compat/std_posix.lua:88 → third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/std_new.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').pipe` | có | có | có | third_party/luaposix/ext/posix/unistd.c:904 | tests/compat/matrix_posix.lua:19; tests/compat/matrix_posixproc.lua:18; tests/compat/std_new.lua:47; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').popen` | có | có | có | Lua/compat/std_posix.lua:64 → third_party/luaposix/ext/posix/unistd.c:904 | tests/compat/std_new.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').popen_pipeline` | có | có | có | Lua/compat/std_posix.lua:73 → third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/std_new.lua:49 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').ptsname` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:217 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').raise` | có | có | có | Lua/compat/std_posix.lua:34 → Lua/compat/std_posix.c:164 | tests/compat/observed_posixargs.lua; tests/compat/std_new.lua:40; tests/extlibs/upstream_posix.lua; tests/stdstop (C); tests/device/std_check.lua:32 | PC đạt (4 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('posix').read` | có | có | có | third_party/luaposix/ext/posix/unistd.c:930 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:18; tests/compat/std_new.lua:46 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('posix').readlink` | có | có | có | third_party/luaposix/ext/posix/unistd.c:965 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').realpath` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:240 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').recv` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:536 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').recvfrom` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:578 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').rename` | có | có | có | third_party/luaposix/ext/posix/stdio.c:135 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').rmdir` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1010 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix').rpoll` | có | có | có | third_party/luaposix/ext/posix/poll.c:272 | tests/compat/std_new.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').send` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:622 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').sendto` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:646 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').set_errno` | có | có | có | third_party/luaposix/ext/posix/errno.c:65 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').setenv` | có | có | có | Lua/compat/std_posix.lua:29 → Lua/compat/std_posix.lua:5 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_n4sys.lua:47; tests/compat/observed_refstd_sys.lua; tests/compat/system_root.lua:30 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('posix').setgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:165 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').setlogmask` | có | có | có | third_party/luaposix/lib/posix/compat.lua:256 → third_party/luaposix/ext/posix/syslog.c:115 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').setpid` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1036 | tests/compat/matrix_ready.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').setpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:161 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').setrlimit` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:891 → third_party/luaposix/ext/posix/sys/resource.c:67 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').setsockopt` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:705 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').shutdown` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:676 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').sleep` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1075 | tests/compat/matrix_posix.lua; tests/fileapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').socket` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:154 | tests/compat/calls_misc.lua:43; tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').socketpair` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:181 | tests/compat/std_new.lua:50; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').spawn` | có | có | có | Lua/compat/std_posix.lua:58 → Lua/compat/std_proc.c:456 | tests/compat/std_new.lua:49; tests/extlibs/upstream_posix.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').stat` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:477 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').statvfs` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:508 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').strftime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:939 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').strptime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:953 → third_party/luaposix/ext/posix/time.c:313 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').sync` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1090 | tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:35; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').sysconf` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:538 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcdrain` | có | có | có | third_party/luaposix/ext/posix/termio.c:132 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcflow` | có | có | có | third_party/luaposix/ext/posix/termio.c:152 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcflush` | có | có | có | third_party/luaposix/ext/posix/termio.c:173 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcgetattr` | có | có | có | third_party/luaposix/ext/posix/termio.c:196 | tests/compat/matrix_posixproc.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcgetpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1154 | tests/compat/calls_misc.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcgetwinsize` | có | có | có | third_party/luaposix/ext/posix/termio.c:315 | tests/compat/matrix_posixproc.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcsendbreak` | có | có | có | third_party/luaposix/ext/posix/termio.c:239 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcsetattr` | có | có | có | third_party/luaposix/ext/posix/termio.c:266 | tests/compat/matrix_posixproc.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').tcsetpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1173 | tests/compat/calls_misc.lua | PC đạt: lời gọi đúng chạy trong tiến trình con (đổi phiên và nhóm của chính nó), bộ ghi không thấy: bài kiểm đọc mã thoát của con | không | TEST-PASS |  |
| `require('posix').tcsetwinsize` | có | có | có | third_party/luaposix/ext/posix/termio.c:349 | tests/compat/matrix_posixproc.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').timeradd` | có | có | có | third_party/luaposix/lib/posix/init.lua:249 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').timercmp` | có | có | có | third_party/luaposix/lib/posix/init.lua:274 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').timersub` | có | có | có | third_party/luaposix/lib/posix/init.lua:285 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').times` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:564 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').truncate` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1286 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').ttyname` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1126 | tests/compat/matrix_posixproc.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').umask` | có | có | có | third_party/luaposix/lib/posix/compat.lua:271 → third_party/luaposix/ext/posix/sys/stat.c:322 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix').uname` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:997 → third_party/luaposix/ext/posix/sys/utsname.c:61 | tests/compat/std_new.lua:50 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').unlink` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1193 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix').unlockpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:298 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix').wait` | có | có | có | third_party/luaposix/ext/posix/sys/wait.c:40 | tests/compat/observed_speed2.lua:31; tests/compat/calls_misc.lua:34; tests/compat/calls_programs.lua:31; tests/compat/matrix_posixproc.lua:17; tests/device/std_check.lua:39 | PC đạt (8 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('posix').write` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1221 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posixproc.lua:27; tests/compat/matrix_ready.lua:32; tests/compat/std_new.lua:46 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix._base').argerror` | có | có | có | third_party/luaposix/lib/posix/_base.lua:56 | tests/compat/matrix_modules.lua | PC đạt: việc của hàm là báo lỗi | không | TEST-PASS |  |
| `require('posix._base').argscheck` | có | có | có | third_party/luaposix/lib/posix/_base.lua:65 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix._base').band` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:15 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._base').bnot` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:29 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._base').bor` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:22 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._base').pushmode` | có | có | có | third_party/luaposix/lib/posix/_base.lua:75 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix._bitwise').band` = `require('posix._base').band` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:15 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._bitwise').bnot` = `require('posix._base').bnot` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:29 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._bitwise').bor` = `require('posix._base').bor` | có | có | có | third_party/luaposix/lib/posix/_bitwise.lua:22 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix._strict')` | có | có | có | third_party/luaposix/lib/posix/_strict.lua:31 → third_party/luaposix/lib/posix/_strict.lua:24 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('posix.compat').chmod` = `require('posix').chmod` | có | có | có | third_party/luaposix/lib/posix/compat.lua:152 → third_party/luaposix/ext/posix/sys/stat.c:302 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.compat').creat` = `require('posix').creat` | có | có | có | third_party/luaposix/lib/posix/compat.lua:174 → third_party/luaposix/ext/posix/fcntl.c:139 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.compat').mkdir` = `require('posix').mkdir` | có | có | có | third_party/luaposix/lib/posix/compat.lua:189 → third_party/luaposix/ext/posix/sys/stat.c:258 | tests/compat/std_new.lua:48 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.compat').mkfifo` = `require('posix').mkfifo` | có | có | có | third_party/luaposix/lib/posix/compat.lua:200 → third_party/luaposix/ext/posix/sys/stat.c:278 | tests/compat/observed_noexec.lua:74 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.compat').msgget` = `require('posix').msgget` | có | có | có | third_party/luaposix/lib/posix/compat.lua:214 → third_party/luaposix/ext/posix/sys/msg.c:166 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.compat').open` = `require('posix').open` | có | có | có | third_party/luaposix/lib/posix/compat.lua:236 → third_party/luaposix/ext/posix/fcntl.c:139 | tests/compat/matrix_posix.lua:20; tests/compat/matrix_posixproc.lua:20; tests/compat/std_new.lua:46; tests/compat_net/matrix_files.lua | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('posix.compat').setlogmask` = `require('posix').setlogmask` | có | có | có | third_party/luaposix/lib/posix/compat.lua:256 → third_party/luaposix/ext/posix/syslog.c:115 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.compat').umask` = `require('posix').umask` | có | có | có | third_party/luaposix/lib/posix/compat.lua:271 → third_party/luaposix/ext/posix/sys/stat.c:322 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.ctype').isgraph` | có | có | có | third_party/luaposix/ext/posix/ctype.c:42 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.ctype').isprint` | có | có | có | third_party/luaposix/ext/posix/ctype.c:56 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').bind` = `require('posix').bind` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:596 → third_party/luaposix/ext/posix/sys/socket.c:456 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').connect` = `require('posix').connect` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:637 → third_party/luaposix/ext/posix/sys/socket.c:431 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').exec` = `require('posix').exec` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:295 → third_party/luaposix/ext/posix/unistd.c:337 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix.deprecated').execp` = `require('posix').execp` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:325 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix.deprecated').fnmatch` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:687 → third_party/luaposix/ext/posix/fnmatch.c:39 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').getgroup` = `require('posix').getgroup` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:703 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').getpasswd` = `require('posix').getpasswd` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:364 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').getpid` = `require('posix').getpid` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:396 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').getrlimit` = `require('posix').getrlimit` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:748 → third_party/luaposix/ext/posix/sys/resource.c:67 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').gettimeofday` = `require('posix').gettimeofday` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:761 → third_party/luaposix/ext/posix/sys/time.c:56 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').gmtime` = `require('posix').gmtime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:773 → third_party/luaposix/ext/posix/time.c:192 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').hostid` = `require('posix').hostid` | có | có | có | Lua/compat/unistd.c:714 → third_party/luaposix/ext/posix/unistd.c:714 | tests/compat/matrix_posix.lua | PC đạt: trả nil “unsupported by this host”, bản gốc cũng vậy | không | TEST-PASS |  |
| `require('posix.deprecated').isgraph` = `require('posix').isgraph` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:787 → third_party/luaposix/ext/posix/ctype.c:42 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').isprint` = `require('posix').isprint` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:796 → third_party/luaposix/ext/posix/ctype.c:56 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').localtime` = `require('posix').localtime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:807 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').mktime` = `require('posix').mktime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:817 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').nanosleep` = `require('posix').nanosleep` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:834 → third_party/luaposix/ext/posix/time.c:260 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').openlog` = `require('posix').openlog` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:853 → third_party/luaposix/lib/posix/deprecated.lua:191 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').pathconf` = `require('posix').pathconf` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:430 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').setrlimit` = `require('posix').setrlimit` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:891 → third_party/luaposix/ext/posix/sys/resource.c:67 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').stat` = `require('posix').stat` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:477 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').statvfs` = `require('posix').statvfs` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:508 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').strftime` = `require('posix').strftime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:939 → third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').strptime` = `require('posix').strptime` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:953 → third_party/luaposix/ext/posix/time.c:313 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').sysconf` = `require('posix').sysconf` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:538 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').times` = `require('posix').times` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:564 → third_party/luaposix/lib/posix/deprecated.lua:242 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.deprecated').uname` = `require('posix').uname` | có | có | có | third_party/luaposix/lib/posix/deprecated.lua:997 → third_party/luaposix/ext/posix/sys/utsname.c:61 | tests/compat/std_new.lua:50 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.dirent').dir` = `require('posix').dir` | có | có | có | third_party/luaposix/ext/posix/dirent.c:31 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.dirent').files` = `require('posix').files` | có | có | có | third_party/luaposix/ext/posix/dirent.c:96 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.errno').errno` | có | có | có | third_party/luaposix/ext/posix/errno.c:46 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.errno').set_errno` = `require('posix').set_errno` | có | có | có | third_party/luaposix/ext/posix/errno.c:65 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.fcntl').fcntl` | có | có | có | Lua/compat/std_posix.lua:39 → third_party/luaposix/ext/posix/fcntl.c:71 | tests/compat/matrix_ready.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.fcntl').open` | có | có | có | third_party/luaposix/ext/posix/fcntl.c:139 | tests/compat/matrix_ready.lua:32; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.fnmatch').fnmatch` | có | có | có | third_party/luaposix/ext/posix/fnmatch.c:39 | tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.glob').glob` | có | có | có | third_party/luaposix/ext/posix/glob.c:39 | tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.grp').endgrent` = `require('posix').endgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:67 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.grp').getgrent` = `require('posix').getgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:91 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.grp').getgrgid` = `require('posix').getgrgid` | có | có | có | third_party/luaposix/ext/posix/grp.c:116 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.grp').getgrnam` = `require('posix').getgrnam` | có | có | có | third_party/luaposix/ext/posix/grp.c:144 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.grp').setgrent` = `require('posix').setgrent` | có | có | có | third_party/luaposix/ext/posix/grp.c:165 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.libgen').basename` = `require('posix').basename` | có | có | có | third_party/luaposix/ext/posix/libgen.c:36 | tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.libgen').dirname` = `require('posix').dirname` | có | có | có | third_party/luaposix/ext/posix/libgen.c:66 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.poll').poll` | có | có | có | third_party/luaposix/ext/posix/poll.c:220 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.poll').rpoll` = `require('posix').rpoll` | có | có | có | third_party/luaposix/ext/posix/poll.c:272 | tests/compat/std_new.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.pwd').endpwent` = `require('posix').endpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:63 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.pwd').getpwent` = `require('posix').getpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:87 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.pwd').getpwnam` = `require('posix').getpwnam` | có | có | có | third_party/luaposix/ext/posix/pwd.c:112 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.pwd').getpwuid` = `require('posix').getpwuid` | có | có | có | third_party/luaposix/ext/posix/pwd.c:140 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.pwd').setpwent` = `require('posix').setpwent` | có | có | có | third_party/luaposix/ext/posix/pwd.c:161 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.signal').kill` = `require('posix').kill` | có | có | có | Lua/compat/std_posix.lua:32 → Lua/compat/std_posix.c:164 | tests/compat/observed_refstd_sys.lua; tests/compat/calls_misc.lua:33; tests/compat/calls_programs.lua:10; tests/compat/matrix_posix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix.signal').killpg` = `require('posix').killpg` | có | có | có | Lua/compat/std_posix.lua:33 → Lua/compat/std_posix.c:164 | tests/compat/matrix_posixproc.lua:18; tests/extlibs/upstream_posix.lua:19 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.signal').raise` = `require('posix').raise` | có | có | có | Lua/compat/std_posix.lua:34 → Lua/compat/std_posix.c:164 | tests/compat/observed_posixargs.lua; tests/compat/std_new.lua:40; tests/extlibs/upstream_posix.lua; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.signal').signal` | có | có | có | Lua/compat/std.lua:261 → Lua/compat/std_proc.c:371 | tests/compat/observed_posixargs.lua; tests/compat/popen_full.lua:5; tests/extlibs/unix_lib.lua:81; tests/extlibs/upstream_posix.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.stdio').ctermid` = `require('posix').ctermid` | có | có | có | third_party/luaposix/ext/posix/stdio.c:29 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.stdio').fdopen` = `require('posix').fdopen` | có | có | có | third_party/luaposix/ext/posix/stdio.c:110 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.stdio').fileno` = `require('posix').fileno` | có | có | có | third_party/luaposix/ext/posix/stdio.c:52 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.stdio').rename` = `require('posix').rename` | có | có | có | third_party/luaposix/ext/posix/stdio.c:135 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').abort` = `require('posix').abort` | có | có | có | Lua/compat/std_posix.lua:28 → iOS/AutoBridge.c:1917 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | UNVERIFIED | kết thúc tiến trình của script nên không hỏi được bản gốc; ở đây chỉ kết thúc script, trong tiến trình con thì mã 134 (Lua/compat/std_posix.lua) |
| `require('posix.stdlib').getenv` = `require('posix').getenv` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:48 | tests/compat/std_new.lua:45 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').grantpt` = `require('posix').grantpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:94 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').mkdtemp` = `require('posix').mkdtemp` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:113 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').mkstemp` = `require('posix').mkstemp` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:154 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C); tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').openpt` = `require('posix').openpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:195 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').ptsname` = `require('posix').ptsname` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:217 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').realpath` = `require('posix').realpath` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:240 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').setenv` = `require('posix').setenv` | có | có | có | Lua/compat/std_posix.lua:29 → Lua/compat/std_posix.lua:5 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_n4sys.lua:47; tests/compat/observed_refstd_sys.lua; tests/compat/system_root.lua:30 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('posix.stdlib').unlockpt` = `require('posix').unlockpt` | có | có | có | third_party/luaposix/ext/posix/stdlib.c:298 | tests/compat/matrix_posixproc.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys').euidaccess` = `require('posix').euidaccess` | có | có | có | third_party/luaposix/lib/posix/init.lua:75 → third_party/luaposix/ext/posix/unistd.c:96 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys').spawn` = `require('posix').spawn` | có | có | có | Lua/compat/std_posix.lua:58 → Lua/compat/std_proc.c:456 | tests/compat/std_new.lua:49; tests/extlibs/upstream_posix.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys').timeradd` = `require('posix').timeradd` | có | có | có | third_party/luaposix/lib/posix/init.lua:249 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys').timercmp` = `require('posix').timercmp` | có | có | có | third_party/luaposix/lib/posix/init.lua:274 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys').timersub` = `require('posix').timersub` | có | có | có | third_party/luaposix/lib/posix/init.lua:285 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.msg').msgctl` = `require('posix').msgctl` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:122 | tests/compat/calls_misc.lua:36; tests/compat/matrix_posixproc.lua:31 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.msg').msgget` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:166 | tests/compat/calls_misc.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.msg').msgrcv` = `require('posix').msgrcv` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:241 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.msg').msgsnd` = `require('posix').msgsnd` | có | có | có | third_party/luaposix/ext/posix/sys/msg.c:187 | tests/compat/matrix_posixproc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.resource').getrlimit` | có | có | có | third_party/luaposix/ext/posix/sys/resource.c:67 | tests/compat/matrix_rest.lua; tests/compat/popen_full.lua:6 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.resource').setrlimit` | có | có | có | Lua/compat/std_posix.lua:42 → third_party/luaposix/ext/posix/sys/resource.c:103 | tests/compat/matrix_rest.lua; tests/compat/popen_full.lua:14; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').accept` = `require('posix').accept` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:504 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').bind` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:456 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').connect` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:431 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').getaddrinfo` = `require('posix').getaddrinfo` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:342 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').getpeername` = `require('posix').getpeername` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:940 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').getsockname` = `require('posix').getsockname` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:917 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').getsockopt` = `require('posix').getsockopt` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:820 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').if_nametoindex` = `require('posix').if_nametoindex` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:966 | tests/compat/matrix_ready.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').listen` = `require('posix').listen` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:482 | tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').recv` = `require('posix').recv` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:536 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').recvfrom` = `require('posix').recvfrom` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:578 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').send` = `require('posix').send` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:622 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:50 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').sendto` = `require('posix').sendto` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:646 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').setsockopt` = `require('posix').setsockopt` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:705 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').shutdown` = `require('posix').shutdown` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:676 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').socket` = `require('posix').socket` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:154 | tests/compat/calls_misc.lua:43; tests/compat/matrix_posix.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.socket').socketpair` = `require('posix').socketpair` | có | có | có | third_party/luaposix/ext/posix/sys/socket.c:181 | tests/compat/std_new.lua:50; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISBLK` = `require('posix').S_ISBLK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:77 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISCHR` = `require('posix').S_ISCHR` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:91 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISDIR` = `require('posix').S_ISDIR` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:105 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua; tests/dataapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISFIFO` = `require('posix').S_ISFIFO` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:119 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISLNK` = `require('posix').S_ISLNK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:133 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua; tests/fileapi (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISREG` = `require('posix').S_ISREG` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:147 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').S_ISSOCK` = `require('posix').S_ISSOCK` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:161 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').chmod` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:183 | tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').fstat` = `require('posix').fstat` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:235 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').lstat` = `require('posix').lstat` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:207 | tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua; tests/fileapi (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').mkdir` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:258 | tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').mkfifo` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:278 | tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').stat` | có | có | có | third_party/luaposix/ext/posix/sys/stat.c:302 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/dataapi (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.sys.stat').umask` | có | có | có | Lua/compat/std_posix.lua:41 → third_party/luaposix/ext/posix/sys/stat.c:322 | tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.statvfs').statvfs` | có | có | có | third_party/luaposix/ext/posix/sys/statvfs.c:83 | tests/compat_net/matrix_files.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.time').gettimeofday` | có | có | có | third_party/luaposix/ext/posix/sys/time.c:56 | tests/compat/matrix_rest.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.sys.times').times` | có | có | có | third_party/luaposix/ext/posix/sys/times.c:72 | tests/compat/matrix_rest.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.sys.utsname').uname` | có | có | có | third_party/luaposix/ext/posix/sys/utsname.c:61 | tests/compat/matrix_rest.lua; tests/extlibs/upstream_posix.lua:4; tests/extlibs/upstream_unix.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.sys.wait').wait` = `require('posix').wait` | có | có | có | third_party/luaposix/ext/posix/sys/wait.c:40 | tests/compat/observed_speed2.lua:31; tests/compat/calls_misc.lua:34; tests/compat/calls_programs.lua:31; tests/compat/matrix_posixproc.lua:17; tests/device/root_check.lua:66 | PC đạt (8 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('posix.syslog').LOG_MASK` = `require('posix').LOG_MASK` | có | có | có | third_party/luaposix/ext/posix/syslog.c:115 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.syslog').closelog` = `require('posix').closelog` | có | có | có | third_party/luaposix/ext/posix/syslog.c:80 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.syslog').openlog` | có | có | có | third_party/luaposix/ext/posix/syslog.c:36 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.syslog').setlogmask` | có | có | có | third_party/luaposix/ext/posix/syslog.c:99 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.syslog').syslog` | có | có | có | third_party/luaposix/ext/posix/syslog.c:64 | tests/compat/matrix_posixproc.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcdrain` = `require('posix').tcdrain` | có | có | có | third_party/luaposix/ext/posix/termio.c:132 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcflow` = `require('posix').tcflow` | có | có | có | third_party/luaposix/ext/posix/termio.c:152 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcflush` = `require('posix').tcflush` | có | có | có | third_party/luaposix/ext/posix/termio.c:173 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcgetattr` = `require('posix').tcgetattr` | có | có | có | third_party/luaposix/ext/posix/termio.c:196 | tests/compat/matrix_posixproc.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcgetwinsize` = `require('posix').tcgetwinsize` | có | có | có | third_party/luaposix/ext/posix/termio.c:315 | tests/compat/matrix_posixproc.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcsendbreak` = `require('posix').tcsendbreak` | có | có | có | third_party/luaposix/ext/posix/termio.c:239 | tests/compat/matrix_posixproc.lua:24 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcsetattr` = `require('posix').tcsetattr` | có | có | có | third_party/luaposix/ext/posix/termio.c:266 | tests/compat/matrix_posixproc.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.termio').tcsetwinsize` = `require('posix').tcsetwinsize` | có | có | có | third_party/luaposix/ext/posix/termio.c:349 | tests/compat/matrix_posixproc.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.time').gmtime` | có | có | có | third_party/luaposix/ext/posix/time.c:192 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').localtime` | có | có | có | third_party/luaposix/ext/posix/time.c:215 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').mktime` | có | có | có | third_party/luaposix/ext/posix/time.c:235 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').nanosleep` | có | có | có | third_party/luaposix/ext/posix/time.c:260 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').strftime` | có | có | có | third_party/luaposix/ext/posix/time.c:287 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').strptime` | có | có | có | third_party/luaposix/ext/posix/time.c:313 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.time').time` | có | có | có | third_party/luaposix/ext/posix/time.c:343 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua; tests/dataapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd')._exit` = `require('posix')._exit` | có | có | có | Lua/compat/std_posix.lua:20 → iOS/AutoBridge.c:1917 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix.unistd').access` = `require('posix').access` | có | có | có | third_party/luaposix/ext/posix/unistd.c:96 | tests/compat/std_new.lua:47; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').alarm` = `require('posix').alarm` | có | có | có | Lua/compat/std_posix.lua:24 → Lua/compat/std_proc.c:451 | tests/compat/observed_posixargs.lua; tests/compat/std_new.lua:42; tests/extlibs/upstream_posix.lua; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.unistd').chdir` = `require('posix').chdir` | có | có | có | Lua/compat/std_posix.lua:25 → Lua/compat/std_posix.lua:5 | tests/compat/observed_refstd_sys.lua; tests/compat/matrix_posixproc.lua:37; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.unistd').chown` = `require('posix').chown` | có | có | có | third_party/luaposix/ext/posix/unistd.c:172 | tests/compat/matrix_posix.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').close` = `require('posix').close` | có | có | có | third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/calls_misc.lua:34; tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:18; tests/compat/matrix_ready.lua:32 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('posix.unistd').dup` = `require('posix').dup` | có | có | có | third_party/luaposix/ext/posix/unistd.c:257 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/stdstop (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').dup2` = `require('posix').dup2` | có | có | có | third_party/luaposix/ext/posix/unistd.c:279 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').exec` | có | có | có | Lua/compat/std_posix.lua:9 → third_party/luaposix/ext/posix/unistd.c:337 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix.unistd').execp` | có | có | có | Lua/compat/std_posix.lua:9 → third_party/luaposix/ext/posix/unistd.c:354 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('posix.unistd').fork` = `require('unix').fork` | có | có | có | Lua/compat/std_proc.c:456 | tests/compat/observed_speed2.lua:31; tests/compat/calls_misc.lua:32; tests/compat/calls_programs.lua:17; tests/compat/matrix_posixproc.lua:17 | PC đạt (14 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('posix.unistd').fsync` = `require('posix').fsync` | có | có | có | third_party/luaposix/ext/posix/unistd.c:430 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').ftruncate` = `require('posix').ftruncate` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1266 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getcwd` = `require('posix').getcwd` | có | có | có | third_party/luaposix/ext/posix/unistd.c:448 | tests/compat/matrix_posixproc.lua:37; tests/compat/std_new.lua:45; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getegid` = `require('unix').getegid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('posix.unistd').geteuid` = `require('unix').geteuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:497 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getgid` = `require('unix').getgid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:511 | tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:35; tests/extlibs/samples.lua:230; tests/extlibs/unix.lua:18 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getgroups` = `require('posix').getgroups` | có | có | có | third_party/luaposix/ext/posix/unistd.c:529 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').gethostid` = `require('posix').hostid` | có | có | có | Lua/compat/unistd.c:714 → third_party/luaposix/ext/posix/unistd.c:714 | tests/compat/matrix_posix.lua | PC đạt: trả nil “unsupported by this host”, bản gốc cũng vậy | không | TEST-PASS |  |
| `require('posix.unistd').getlogin` = `require('posix').getlogin` | có | có | có | third_party/luaposix/ext/posix/unistd.c:570 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getopt` = `require('posix').getopt` | có | có | có | third_party/luaposix/ext/posix/unistd.c:617 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getpgrp` = `require('posix').getpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:657 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:36 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getpid` | có | có | có | third_party/luaposix/ext/posix/unistd.c:670 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_net.lua; tests/dataapi (C); tests/extlibs/upstream_posix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getppid` = `require('posix').getppid` | có | có | có | third_party/luaposix/ext/posix/unistd.c:684 | tests/compat/matrix_posix.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').getuid` = `require('unix').getuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:698 | tests/compat/observed_cbase.lua:103; tests/compat/matrix_more.lua; tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:35 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix.unistd').isatty` = `require('posix').isatty` | có | có | có | third_party/luaposix/ext/posix/unistd.c:738 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posixproc.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').lchown` = `require('posix').lchown` | có | có | có | third_party/luaposix/ext/posix/unistd.c:766 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').link` = `require('posix').link` | có | có | có | third_party/luaposix/ext/posix/unistd.c:791 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').linkat` = `require('posix').linkat` | có | có | có | third_party/luaposix/ext/posix/unistd.c:816 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').lseek` = `require('posix').lseek` | có | có | có | third_party/luaposix/ext/posix/unistd.c:841 | tests/compat/std_new.lua:46; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').nice` = `require('posix').nice` | có | có | có | third_party/luaposix/ext/posix/unistd.c:862 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').pathconf` | có | có | có | third_party/luaposix/ext/posix/unistd.c:884 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').pipe` = `require('posix').pipe` | có | có | có | third_party/luaposix/ext/posix/unistd.c:904 | tests/compat/matrix_posix.lua:19; tests/compat/matrix_posixproc.lua:18; tests/compat/std_new.lua:47; tests/stdstop (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.unistd').read` = `require('posix').read` | có | có | có | third_party/luaposix/ext/posix/unistd.c:930 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:18; tests/compat/std_new.lua:46 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('posix.unistd').readlink` = `require('posix').readlink` | có | có | có | third_party/luaposix/ext/posix/unistd.c:965 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').rmdir` = `require('posix').rmdir` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1010 | tests/compat/matrix_posix.lua; tests/compat/std_new.lua:48; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('posix.unistd').setpid` = `require('posix').setpid` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1036 | tests/compat/matrix_ready.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').sleep` = `require('posix').sleep` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1075 | tests/compat/matrix_posix.lua; tests/fileapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('posix.unistd').sync` = `require('posix').sync` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1090 | tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:35; tests/compat_net/matrix_files.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').sysconf` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1108 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').tcgetpgrp` = `require('posix').tcgetpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1154 | tests/compat/calls_misc.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').tcsetpgrp` = `require('posix').tcsetpgrp` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1173 | tests/compat/calls_misc.lua | PC đạt: lời gọi đúng chạy trong tiến trình con (đổi phiên và nhóm của chính nó), bộ ghi không thấy: bài kiểm đọc mã thoát của con | không | TEST-PASS |  |
| `require('posix.unistd').truncate` = `require('posix').truncate` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1286 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').ttyname` = `require('posix').ttyname` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1126 | tests/compat/matrix_posixproc.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.unistd').unlink` = `require('posix').unlink` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1193 | tests/compat/matrix_posix.lua; tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('posix.unistd').write` = `require('posix').write` | có | có | có | third_party/luaposix/ext/posix/unistd.c:1221 | tests/compat/calls_misc.lua:31; tests/compat/matrix_posixproc.lua:27; tests/compat/matrix_ready.lua:32; tests/compat/std_new.lua:46 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('posix.util').openpty` = `require('posix').openpty` | có | có | có | third_party/luaposix/lib/posix/init.lua:146 → third_party/luaposix/ext/posix/unistd.c:197 | tests/compat/calls_misc.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('posix.utime').utime` | có | có | có | third_party/luaposix/ext/posix/utime.c:37 | tests/compat_net/matrix_files.lua; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |

## re

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('re').compile` | có | có | có | iOS/AutoBridge.c:5736 | tests/handbook (C); tests/handbook-clang (C); tests/integchain (C); tests/lpeg (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('re').find` | có | có | có | iOS/AutoBridge.c:5752 → iOS/AutoBridge.c:5736 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('re').gsub` | có | có | có | iOS/AutoBridge.c:5765 → iOS/AutoBridge.c:5736 | tests/handbook (C); tests/handbook-clang (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('re').match` | có | có | có | iOS/AutoBridge.c:5743 → iOS/AutoBridge.c:5736 | tests/handbook (C); tests/handbook-clang (C); tests/integchain (C); tests/lpeg (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('re').updatelocale` | có | có | có | iOS/AutoBridge.c:5550 | tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C); tests/integchain (C) | PC đạt (9 bài) | không | TEST-PASS |  |

## relabel

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('relabel').calcline` | có | có | có | iOS/AutoBridge.c:5802 | tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('relabel').compile` | có | có | có | iOS/AutoBridge.c:5816 → iOS/AutoBridge.c:5809 | tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('relabel').find` | có | có | có | iOS/AutoBridge.c:5847 → iOS/AutoBridge.c:5816 | tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('relabel').gsub` | có | có | có | iOS/AutoBridge.c:5860 → iOS/AutoBridge.c:5816 | tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('relabel').match` | có | có | có | iOS/AutoBridge.c:5838 → iOS/AutoBridge.c:5816 | tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('relabel').updatelocale` | có | có | có | iOS/AutoBridge.c:5600 | tests/extlibs-ssl (C); tests/handbook (C); tests/handbook-clang (C); tests/lpeglabel (C) | PC đạt (6 bài) | không | TEST-PASS |  |

## secureview

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('secureview').add_subview` | — | có NEW | có |  | tests/device/calls_check.lua:16 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('secureview').create` | — | có NEW | có |  |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('secureview').set_ignores_hit` | — | có NEW | có |  | tests/device/calls_check.lua:16 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('secureview').set_secure` | — | có NEW | có |  | tests/device/calls_check.lua:16 | iPhone: chưa chạy | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |

## serpent

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('serpent').block` | có | có | có | third_party/serpent/serpent.lua:152 → third_party/serpent/serpent.lua:15 | tests/compat/observed_oss.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('serpent').dump` | có | có | có | third_party/serpent/serpent.lua:150 → third_party/serpent/serpent.lua:15 | tests/compat/observed_oss.lua:34 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('serpent').line` | có | có | có | third_party/serpent/serpent.lua:151 → third_party/serpent/serpent.lua:15 | tests/compat/observed_oss.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('serpent').load` | có | có | có | third_party/serpent/serpent.lua:134 | tests/compat/observed_oss.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('serpent').serialize` | có | có | có | third_party/serpent/serpent.lua:15 → Lua/compat/std.lua:330 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## showUI

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('showUI')` | có | có | — |  |  |  | không | MISSING | chờ chủ dự án quyết định; mở giao diện nên không hỏi được bản gốc (docs/ORIGINAL-20261225.md dòng 1260) |

## simulated_location

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('simulated_location').append` | — | có NEW | có | Lua/compat/system_sim.c:203 | tests/compat/observed_sysmods.lua:137 | PC đạt (1 bài) | com.apple.locationd.simulation | UNVERIFIED | cần mốc đối chiếu |
| `require('simulated_location').new` | — | có NEW | có | Lua/compat/system_sim.c:201 | tests/compat/observed_sysmods.lua:152 | PC đạt (1 bài) | com.apple.locationd.simulation | UNVERIFIED | cần mốc đối chiếu |
| `require('simulated_location').reset` | — | có NEW | có | Lua/compat/system_sim.c:204 | tests/compat/observed_sysmods.lua:137 | PC đạt (1 bài) | com.apple.locationd.simulation | UNVERIFIED | cần mốc đối chiếu |
| `require('simulated_location').set` | — | có NEW | có | Lua/compat/system_sim.c:202 | tests/compat/observed_sysmods.lua:135 | PC đạt (1 bài) | com.apple.locationd.simulation | TEST-PASS |  |

## slaxdom

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('slaxdom')._call.attribute` = `require('slaxml')._call.attribute` | có | có | có | third_party/slaxml/slaxml.lua:21 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom')._call.closeElement` = `require('slaxml')._call.closeElement` | có | có | có | third_party/slaxml/slaxml.lua:31 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom')._call.comment` = `require('slaxml')._call.comment` | có | có | có | third_party/slaxml/slaxml.lua:11 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom')._call.pi` = `require('slaxml')._call.pi` | có | có | có | third_party/slaxml/slaxml.lua:8 → Lua/compat/image_cv.c:678 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom')._call.startElement` = `require('slaxml')._call.startElement` | có | có | có | third_party/slaxml/slaxml.lua:14 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom')._call.text` = `require('slaxml')._call.text` | có | có | có | third_party/slaxml/slaxml.lua:28 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom').dom` = `require('slaxml').dom` | có | có | có | third_party/slaxml/slaxdom.lua:3 | tests/compat/observed_oss.lua:65 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxdom').parse` = `require('slaxml').parse` | có | có | có | third_party/slaxml/slaxml.lua:43 | tests/compat/observed_oss.lua:62; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('slaxdom').parser` = `require('slaxml').parser` | có | có | có | third_party/slaxml/slaxml.lua:39 | tests/compat/observed_oss.lua:62; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('slaxdom').xml` = `require('slaxml').xml` | có | có | có | third_party/slaxml/slaxdom.lua:52 → third_party/slaxml/slaxdom.lua:49 | tests/compat/observed_oss.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |

## slaxml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('slaxml')._call.attribute` | có | có | có | third_party/slaxml/slaxml.lua:21 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml')._call.closeElement` | có | có | có | third_party/slaxml/slaxml.lua:31 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml')._call.comment` | có | có | có | third_party/slaxml/slaxml.lua:11 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml')._call.pi` | có | có | có | third_party/slaxml/slaxml.lua:8 → Lua/compat/image_cv.c:678 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml')._call.startElement` | có | có | có | third_party/slaxml/slaxml.lua:14 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml')._call.text` | có | có | có | third_party/slaxml/slaxml.lua:28 | tests/compat_net/calls_net.lua:81 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml').dom` | có | có | có | third_party/slaxml/slaxdom.lua:3 | tests/compat/observed_oss.lua:65 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('slaxml').parse` | có | có | có | third_party/slaxml/slaxml.lua:43 | tests/compat/observed_oss.lua:62; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('slaxml').parser` | có | có | có | third_party/slaxml/slaxml.lua:39 | tests/compat/observed_oss.lua:62; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('slaxml').xml` | có | có | có | third_party/slaxml/slaxdom.lua:52 → third_party/slaxml/slaxdom.lua:49 | tests/compat/observed_oss.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |

## socket

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('socket').__unload` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/luasocket.c:65 | tests/compat_net/calls_net.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').bind` | có | có | có | third_party/luasocket/lua/socket.lua:27 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_asyncreq.lua:19; tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_netrest.lua:23; tests/compat_net/observed_sockext.lua:47; tests/device/net_check.lua:6 | PC đạt (17 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('socket').choose` | có | có | có | third_party/luasocket/lua/socket.lua:58 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').connect` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/calls_net.lua:66; tests/compat_net/debug_mob.lua:6; tests/compat_net/matrix_libs.lua:19 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('socket').connect4` | có | có | có | third_party/luasocket/lua/socket.lua:19 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/matrix_ready.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').connect6` | có | có | có | third_party/luasocket/lua/socket.lua:23 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/matrix_ready.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').dns.getaddrinfo` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:165 | tests/extlibs/socket.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').dns.gethostname` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:228 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').dns.getnameinfo` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:80 | tests/compat_net/matrix_skip.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').dns.tohostname` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:66 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').dns.toip` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:134 | tests/extlibs/socket.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').gettime` = `require('copas').gettime` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/timeout.c:191 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:12; tests/compat_net/oss.lua:9; tests/luadebug (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('socket').newtry` | có | có | có | third_party/copas/copas.lua:98 → third_party/copas/copas.lua:50 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').protect` | có | có | có | third_party/copas/copas.lua:92 → third_party/copas/copas.lua:82 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').select` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/select.c:52 | tests/compat_net/oldtls.lua:43; tests/extlibs/socket.lua:13; tests/luadebug (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('socket').sink` | có | có | có | third_party/luasocket/lua/socket.lua:59 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket').sinkt.close-when-done` | có | có | có | third_party/luasocket/lua/socket.lua:79 | tests/compat_net/calls_net.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').sinkt.default` | có | có | có | third_party/luasocket/lua/socket.lua:93 | tests/compat_net/calls_net.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').sinkt.http-chunked` | — | có NEW | có | third_party/luasocket/lua/http.lua:104 | tests/compat_net/calls_net.lua:36; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket').sinkt.keep-open` = `require('socket').sinkt.default` | có | có | có | third_party/luasocket/lua/socket.lua:93 | tests/compat_net/calls_net.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').skip` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/luasocket.c:56 | tests/compat_net/matrix_ready.lua:13; tests/compat_net/matrix_skip.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket').sleep` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/timeout.c:201 | tests/compat_net/observed_tlswords.lua:15; tests/compat_net/matrix_ready.lua:12; tests/compat_net/matrix_skip.lua; tests/luadebug (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('socket').source` | có | có | có | third_party/luasocket/lua/socket.lua:59 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket').sourcet.by-length` | có | có | có | third_party/luasocket/lua/socket.lua:109 | tests/compat_net/calls_net.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').sourcet.default` | có | có | có | third_party/luasocket/lua/socket.lua:125 | tests/compat_net/calls_net.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').sourcet.http-chunked` | — | có NEW | có | third_party/luasocket/lua/http.lua:78 → third_party/luasocket/lua/http.lua:47 | tests/compat_net/calls_net.lua:38; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket').sourcet.until-closed` = `require('socket').sourcet.default` | có | có | có | third_party/luasocket/lua/socket.lua:125 | tests/compat_net/calls_net.lua:37 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').tcp` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:422 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:60; tests/compat_net/observed_sockext.lua:96; tests/device/net_check.lua:42 | PC đạt (15 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('socket').tcp4` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:426 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').tcp6` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:430 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').try` | có | có | có | third_party/copas/copas.lua:99 → third_party/copas/copas.lua:50 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').udp` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:485 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('socket').udp4` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:489 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket').udp6` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:493 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').__unload` = `require('socket').__unload` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/luasocket.c:65 | tests/compat_net/calls_net.lua:91 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').connect` = `require('socket').connect` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:434 | tests/compat_net/observed_sockext.lua:47; tests/compat_net/calls_net.lua:66; tests/compat_net/debug_mob.lua:6; tests/compat_net/matrix_libs.lua:19 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('socket.core').dns.getaddrinfo` = `require('socket').dns.getaddrinfo` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:165 | tests/extlibs/socket.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').dns.gethostname` = `require('socket').dns.gethostname` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:228 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').dns.getnameinfo` = `require('socket').dns.getnameinfo` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:80 | tests/compat_net/matrix_skip.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').dns.tohostname` = `require('socket').dns.tohostname` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:66 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').dns.toip` = `require('socket').dns.toip` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/inet.c:134 | tests/extlibs/socket.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').gettime` = `require('copas').gettime` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/timeout.c:191 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:12; tests/compat_net/oss.lua:9; tests/luadebug (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('socket.core').newtry` = `require('socket').newtry` | có | có | có | third_party/copas/copas.lua:98 → third_party/copas/copas.lua:50 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').protect` = `require('socket').protect` | có | có | có | third_party/copas/copas.lua:92 → third_party/copas/copas.lua:82 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').select` = `require('socket').select` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/select.c:52 | tests/compat_net/oldtls.lua:43; tests/extlibs/socket.lua:13; tests/luadebug (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('socket.core').skip` = `require('socket').skip` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/luasocket.c:56 | tests/compat_net/matrix_ready.lua:13; tests/compat_net/matrix_skip.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.core').sleep` = `require('socket').sleep` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/timeout.c:201 | tests/compat_net/observed_tlswords.lua:15; tests/compat_net/matrix_ready.lua:12; tests/compat_net/matrix_skip.lua; tests/luadebug (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('socket.core').tcp` = `require('socket').tcp` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:422 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_netgap.lua:15; tests/compat_net/observed_netrest.lua:60; tests/compat_net/observed_sockext.lua:96 | PC đạt (15 bài) | không | TEST-PASS |  |
| `require('socket.core').tcp4` = `require('socket').tcp4` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:426 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').tcp6` = `require('socket').tcp6` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/tcp.c:430 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').udp` = `require('socket').udp` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:485 | tests/compat_net/observed_netgap.lua:16; tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:14; tests/extlibs (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('socket.core').udp4` = `require('socket').udp4` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:489 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.core').udp6` = `require('socket').udp6` | có | có | có | Lua/compat/AutoBridge.c:7082 → third_party/luasocket/src/udp.c:493 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.ftp').command` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 | tests/compat_net/calls_net.lua:50 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.ftp').genericform` | có | có | có | third_party/luasocket/lua/ftp.lua:255 → third_party/luasocket/src/except.c:45 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.ftp').get` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 | tests/compat_net/calls_net.lua:50 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.ftp').open` | có | có | có | third_party/luasocket/lua/ftp.lua:37 → third_party/luasocket/src/except.c:45 | tests/compat_net/matrix_ready.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.ftp').put` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 | tests/compat_net/calls_net.lua:50 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.http').genericform` | có | có | có | third_party/luasocket/lua/http.lua:392 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.http').open` | có | có | có | Lua/compat/net_sockext.lua:66 → third_party/luasocket/lua/http.lua:122 | tests/compat_net/matrix_ready.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.http').request` | có | có | có | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 |  |  | không | MISMATCH | Content-Length không nguyên: bản gốc đọc mãi, ở đây đọc tới khi đóng kết nối (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) |
| `require('socket.serial')` | có | có | có | third_party/luasocket/src/serial.c:144 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: No such file or directory | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('socket.smtp').message` | có | có | có | third_party/luasocket/lua/smtp.lua:233 → third_party/luasocket/lua/smtp.lua:223 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_ready.lua:43 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.smtp').open` | có | có | có | third_party/luasocket/lua/smtp.lua:116 | tests/compat_net/matrix_ready.lua:52 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.smtp').send` | có | có | có | third_party/copas/copas.lua:590 → third_party/copas/copas.lua:93 | tests/compat_net/observed_netrest.lua:24; tests/compat_net/calls_net.lua:41; tests/compat_net/libs.lua:12; tests/compat_net/matrix_libs.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('socket.tp').connect` | có | có | có | third_party/luasocket/lua/tp.lua:129 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_sockext.lua:63 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.unix').__call` | có | có | có | third_party/luasocket/src/unix.c:25 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.unix').dgram` = `require('socket.unix').udp` | có | có | có | third_party/luasocket/src/unixdgram.c:382 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.unix').stream` = `require('socket.unix').tcp` | có | có | có | third_party/luasocket/src/unixstream.c:333 | tests/compat_net/libs.lua:7; tests/compat_net/matrix_libs.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.unix').tcp` | có | có | có | third_party/luasocket/src/unixstream.c:333 | tests/compat_net/libs.lua:7; tests/compat_net/matrix_libs.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.unix').udp` | có | có | có | third_party/luasocket/src/unixdgram.c:382 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.url').absolute` | có | có | có | third_party/luasocket/lua/url.lua:239 → third_party/luasocket/lua/url.lua:115 | tests/compat_net/observed_netgap.lua:10; tests/extlibs/socket_off.lua:11 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.url').build` | có | có | có | Lua/compat/net_sockext.lua:21 → third_party/luasocket/lua/url.lua:202 | tests/compat_net/observed_netgap.lua:10; tests/compat_net/observed_netrest.lua:35 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('socket.url').build_path` | có | có | có | third_party/luasocket/lua/url.lua:305 → third_party/luasocket/lua/url.lua:59 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.url').classify_host` | — | có NEW | có | Lua/compat/net_sockext.lua:7 | tests/compat_net/observed_sockext.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.url').escape` | có | có | có | third_party/luasocket/lua/url.lua:30 | tests/extlibs/socket_off.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.url').parse` | có | có | có | Lua/compat/net_sockext.lua:15 → third_party/luasocket/lua/url.lua:143 | tests/compat_net/observed_netgap.lua:10; tests/compat_net/observed_netrest.lua:34; tests/extlibs/socket_off.lua:10 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('socket.url').parse_path` | có | có | có | third_party/luasocket/lua/url.lua:284 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('socket.url').unescape` | có | có | có | third_party/luasocket/lua/url.lua:73 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## spawn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('spawn').run` | có | có | có | Lua/compat/ffi_spawn.lua:20 | tests/ffi/upstream_spawn.lua; tests/device/ffi_check.lua:79 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('spawn').start` | có | có | có | Lua/compat/ffi_spawn.lua:16 → Lua/compat/ffi.c:77 | tests/ffi/matrix_ready.lua:24; tests/ffi/upstream_spawn.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('spawn').system` | có | có | có | Lua/compat/ffi_spawn.lua:25 | tests/ffi/blocks.lua:33; tests/ffi/upstream_spawn.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## spawn.posix

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('spawn.posix').new_attr` | có | có | có | third_party/lua-spawn/spawn_posix.c:84 | tests/ffi/matrix_cffi.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('spawn.posix').new_file_actions` | có | có | có | third_party/lua-spawn/spawn_posix.c:323 | tests/ffi/blocks.lua:35; tests/ffi/matrix_cffi.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('spawn.posix').spawn` | có | có | có | third_party/lua-spawn/spawn_posix.c:43 | tests/ffi/matrix_ready.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('spawn.posix').spawnp` | có | có | có | third_party/lua-spawn/spawn_posix.c:64 | tests/ffi/blocks.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |

## spawn.wait

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('spawn.wait').waitpid` | có | có | có | Lua/compat/ffi_spawn.lua:5 → Lua/compat/ffi.c:55 | tests/ffi/blocks.lua:35; tests/ffi/matrix_ready.lua:24; tests/ffi/upstream_spawn.lua | PC đạt (3 bài) | không | TEST-PASS |  |

## ssl

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ssl').loadcertificate` = `require('ssl.x509').load` | có | có | có | third_party/luasec/luasec_mbedtls.c:661 | tests/compat_net/observed_certhost.lua:80; tests/compat_net/observed_sockext.lua:89; tests/compat_net/calls_net.lua:67; tests/compat_net/oldtls.lua:15 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('ssl').newcontext` | có | có | có | third_party/luasec/ssl.lua:69 → third_party/luasec/ssl.lua:22 | tests/compat_net/oldtls.lua:55; tests/compat_net/tls.lua:37 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ssl').wrap` | có | có | có | third_party/luasec/ssl.lua:245 → third_party/luasec/ssl.lua:69 | tests/compat_net/observed_certhost.lua:86; tests/compat_net/observed_sockext.lua:97; tests/compat_net/observed_tlswords.lua:15; tests/compat_net/calls_net.lua:66 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('ssl.clientparams')` | — | có NEW | có | Lua/compat/image_ncnn.lua:173 | tests/compat/observed_ncnn.lua:75 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').checkkey` | có | có | có | third_party/luasec/luasec_mbedtls.c:221 | tests/compat_net/matrix_ready.lua:68; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ssl.context').create` | có | có | có | third_party/luasec/luasec_mbedtls.c:188 | tests/compat_net/matrix_ready.lua:68; tests/compat_net/matrix_ssl.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ssl.context').loadcert` | có | có | có | third_party/luasec/luasec_mbedtls.c:208 | tests/compat_net/matrix_ready.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').loadkey` | có | có | có | third_party/luasec/luasec_mbedtls.c:212 | tests/compat_net/matrix_ready.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').locations` | có | có | có | third_party/luasec/luasec_mbedtls.c:225 | tests/compat_net/matrix_ready.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setalpn` | có | có | có | third_party/luasec/luasec_mbedtls.c:281 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setalpncb` | có | có | có | third_party/luasec/luasec_mbedtls.c:282 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setcipher` | có | có | có | third_party/luasec/luasec_mbedtls.c:243 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setciphersuites` | có | có | có | third_party/luasec/luasec_mbedtls.c:244 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setclientpskcb` | có | có | có | third_party/luasec/luasec_mbedtls.c:287 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setcurve` | có | có | có | third_party/luasec/luasec_mbedtls.c:269 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setcurveslist` = `require('ssl.context').setcurve` | có | có | có | third_party/luasec/luasec_mbedtls.c:269 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setdane` | có | có | có | third_party/luasec/luasec_mbedtls.c:291 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | INCOMPLETE | báo “DANE is not supported”: mbedTLS không có DANE, bản gốc (OpenSSL) nhận (tests/compat_net/matrix_ssl.lua) |
| `require('ssl.context').setdepth` | có | có | có | third_party/luasec/luasec_mbedtls.c:245 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setdhparam` | có | có | có | third_party/luasec/luasec_mbedtls.c:290 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setmode` | có | có | có | third_party/luasec/luasec_mbedtls.c:199 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setoptions` | có | có | có | third_party/luasec/luasec_mbedtls.c:260 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setpskhint` | có | có | có | third_party/luasec/luasec_mbedtls.c:289 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setserverpskcb` | có | có | có | third_party/luasec/luasec_mbedtls.c:288 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.context').setverify` | có | có | có | third_party/luasec/luasec_mbedtls.c:246 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').compression` | có | có | có | third_party/luasec/luasec_mbedtls.c:562 | tests/compat_net/calls_net.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').copyright` | có | có | có | third_party/luasec/luasec_mbedtls.c:572 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').create` | có | có | có | third_party/luasec/luasec_mbedtls.c:433 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').info` | có | có | có | third_party/luasec/luasec_mbedtls.c:563 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').setfd` | có | có | có | third_party/luasec/luasec_mbedtls.c:551 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.core').setmethod` | có | có | có | third_party/luasec/luasec_mbedtls.c:571 | tests/compat_net/calls_net.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.https').request` | có | có | có | third_party/luasec/https.lua:116 → third_party/luasec/https.lua:45 | tests/compat_net/download.lua:25; tests/compat_net/oldtls.lua:45; tests/compat_net/tls.lua:11 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ssl.https').tcp` | có | có | có | third_party/luasec/https.lua:74 → third_party/copas/copas.lua:99 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ssl.x509').load` | có | có | có | third_party/luasec/luasec_mbedtls.c:661 | tests/compat_net/observed_certhost.lua:80; tests/compat_net/observed_sockext.lua:89; tests/compat_net/calls_net.lua:67; tests/compat_net/oldtls.lua:15 | PC đạt (5 bài) | không | TEST-PASS |  |

## sz

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('sz').cjson.decode` = `require('cjson').decode` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.decode_allow_comment` = `require('cjson').decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.decode_array_with_array_mt` = `require('cjson').decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').cjson.decode_invalid_numbers` = `require('cjson').decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson.decode_max_depth` = `require('cjson').decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode` = `require('cjson').encode` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/borrowed/memory.lua:25 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_empty_table_as_object` = `require('cjson').encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_escape_forward_slash` = `require('cjson').encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_indent` = `require('cjson').encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_invalid_numbers` = `require('cjson').encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_keep_buffer` = `require('cjson').encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_max_depth` = `require('cjson').encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_number_precision` = `require('cjson').encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_skip_unsupported_value_types` = `require('cjson').encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson.encode_sort_keys` = `require('cjson').encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('sz').cjson.encode_sparse_array` = `require('cjson').encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson.new` = `require('cjson').new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/matrix_json.lua; tests/compat/matrix_std.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.decode` = `require('cjson.safe').decode` | có | có | có | Lua/compat/std.lua:124 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/matrix_json.lua; tests/compat/matrix_modules.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.decode_allow_comment` = `require('cjson.safe').decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.decode_array_with_array_mt` = `require('cjson.safe').decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.decode_invalid_numbers` = `require('cjson.safe').decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.decode_max_depth` = `require('cjson.safe').decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode` = `require('cjson.safe').encode` | có | có | có | Lua/compat/std.lua:114 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_empty_table_as_object` = `require('cjson.safe').encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_escape_forward_slash` = `require('cjson.safe').encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_indent` = `require('cjson.safe').encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_invalid_numbers` = `require('cjson.safe').encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_keep_buffer` = `require('cjson.safe').encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_max_depth` = `require('cjson.safe').encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_number_precision` = `require('cjson.safe').encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_skip_unsupported_value_types` = `require('cjson.safe').encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.encode_sort_keys` = `require('cjson.safe').encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('sz').cjson_safe.encode_sparse_array` = `require('cjson.safe').encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').cjson_safe.new` = `require('cjson.safe').new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').color.blue` = `color.blue` | — | — | có | iOS/AutoBridge.c:5230 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.distance` = `color.distance` | — | — | có | iOS/AutoBridge.c:5210 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.explode` = `color.explode` | — | — | có | iOS/AutoBridge.c:5203 | tests/auto (C); tests/dataapi (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.from_hex` = `color.from_hex` | — | — | có | iOS/AutoBridge.c:5242 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.gray` = `color.gray` | — | — | có | iOS/AutoBridge.c:5231 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.green` = `color.green` | — | — | có | iOS/AutoBridge.c:5229 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.hex` = `color.hex` | — | — | có | iOS/AutoBridge.c:5237 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.is` = `color.is` | có | có | có | Lua/compat/ts.c:143 | tests/compat/observed_cvn.lua:1062; tests/compat/observed_refcv_more.lua; tests/compat/ts_values.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').color.new` = `color.new` | có | có | có | Lua/compat/ts.c:130 | tests/compat/observed_cvn.lua:10; tests/compat/observed_refcv_more.lua; tests/compat/matrix_global.lua; tests/compat/ts_values.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').color.red` = `color.red` | — | — | có | iOS/AutoBridge.c:5228 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.rgb` = `color.rgb` | — | — | có | iOS/AutoBridge.c:5196 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').color.similar` = `color.similar` | — | — | có | iOS/AutoBridge.c:5219 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').ftp.cmd` | có | có | có | Lua/compat/net_sz.lua:68 | tests/compat_net/calls_net.lua:32 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('sz').ftp.download` | có | có | có | Lua/compat/net_sz.lua:33 → Lua/compat/net_sz.lua:25 | tests/compat_net/observed_refstd_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').ftp.try_connect` | có | có | có | Lua/compat/net_sz.lua:68 | tests/compat_net/calls_net.lua:32 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('sz').ftp.upload` | có | có | có | Lua/compat/net_sz.lua:45 → Lua/compat/net_sz.lua:25 | tests/compat_net/observed_refstd_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').http.get` | có | có | có | Lua/compat/net_sz.lua:22 → Lua/compat/net_sz.lua:21 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:90 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').http.post` | có | có | có | Lua/compat/net_sz.lua:22 → Lua/compat/net_sz.lua:21 | tests/compat_net/observed_refstd_net.lua; tests/compat_net/calls_net.lua:90 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').json.decode` = `json.decode` | có | có | có | Lua/compat/std.lua:123 → iOS/AutoBridge.c:2504 | tests/compat/observed_dc.lua:19; tests/compat/observed_refstd_sz_json.lua; tests/compat/observed_spd.lua:6; tests/compat_net/observed_asyncreq.lua:12 | PC đạt (31 bài) | không | TEST-PASS |  |
| `require('sz').json.decode_allow_comment` = `json.decode_allow_comment` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').json.decode_array_with_array_mt` = `json.decode_array_with_array_mt` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_cbase.lua:67; tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').json.decode_invalid_numbers` = `json.decode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').json.decode_max_depth` = `json.decode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').json.dump` = `json.dump` | — | — | có | iOS/AutoBridge.c:6111 → iOS/AutoBridge.c:2906 | tests/compat/codex_json.lua:33; tests/fileapi (C); tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').json.encode` = `json.encode` | có | có | có | Lua/compat/std.lua:117 → third_party/lua-cjson/lua_cjson.c:2124 | tests/compat/observed_behav3.lua:2655; tests/compat/observed_dc.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/observed_uielem.lua:8 | PC đạt (36 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_empty_table_as_object` = `json.encode_empty_table_as_object` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_escape_forward_slash` = `json.encode_escape_forward_slash` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_indent` = `json.encode_indent` | có | có | có | Lua/compat/std.lua:121 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_invalid_numbers` = `json.encode_invalid_numbers` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_keep_buffer` = `json.encode_keep_buffer` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_max_depth` = `json.encode_max_depth` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_number_precision` = `json.encode_number_precision` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_skip_unsupported_value_types` = `json.encode_skip_unsupported_value_types` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').json.encode_sort_keys` = `json.encode_sort_keys` | — | — | có | Lua/compat/std_cjson.c |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('sz').json.encode_sparse_array` = `json.encode_sparse_array` | có | có | có | Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson.lua; tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson.lua; tests/compat/observed_refstd_sz_cjson_safe.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').json.load` = `json.load` | — | — | có | iOS/AutoBridge.c:6109 → iOS/AutoBridge.c:2878 | tests/compat/codex_json.lua:33; tests/fileapi (C); tests/handbook/json.lua:39; tests/handbook/origpath.lua:16 | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').json.new` = `json.new` | có | có | có | Lua/compat/std.lua:111 → Lua/compat/std_cjson.c | tests/compat/observed_refstd_cjson_safe.lua; tests/compat/observed_refstd_sz_cjson_safe.lua; tests/compat/observed_refstd_sz_json.lua; tests/compat/matrix_json.lua | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').plist.data` = `plist.data` | — | — | có | iOS/AutoBridge.c:5515 → iOS/AutoBridge.c:5514 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua; tests/compat/observed_uin.lua; tests/handbook (C) | PC đạt (10 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.data_convert` = `plist.data_convert` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:22; tests/compat/codex_plist.lua:38; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('sz').plist.date` = `plist.date` | — | — | có | iOS/AutoBridge.c:5516 → iOS/AutoBridge.c:5514 | tests/compat/observed_spd.lua; tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua | PC đạt (7 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.decode` = `plist.decode` | — | — | có | iOS/AutoBridge.c:5760 → iOS/AutoBridge.c:5549 | tests/apicover (C); tests/dataapi (C); tests/integchain (C); tests/plistenc (C) | PC đạt (6 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.decode_binary` = `plist.decode_binary` | — | — | có | iOS/AutoBridge.c:5703 | tests/compat/observed_spd.lua; tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (9 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.dump` = `plist.dump` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:70; tests/compat/observed_n4sys.lua:43; tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:10 | PC đạt (13 bài) | không | TEST-PASS |  |
| `require('sz').plist.encode` = `plist.encode` | — | — | có | iOS/AutoBridge.c:5599 → iOS/AutoBridge.c:5558 | tests/apicover (C); tests/dataapi (C); tests/integchain (C); tests/plistenc (C) | PC đạt (5 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.encode_binary` = `plist.encode_binary` | — | — | có | iOS/AutoBridge.c:5611 → iOS/AutoBridge.c:5543 | tests/apicover (C); tests/integchain (C); tests/plistenc (C) | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.is_wrapped` = `plist.is_wrapped` | — | — | có | iOS/AutoBridge.c:5521 | tests/plistenc (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.load` = `plist.load` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_cbase.lua:73; tests/compat/observed_n4sys.lua:43; tests/compat/observed_refstd_text.lua; tests/compat/observed_spd.lua:15 | PC đạt (14 bài) | không | TEST-PASS |  |
| `require('sz').plist.read` = `plist.read` | có | có | có | Lua/compat/std.lua:431 → Lua/compat/std.lua:421 | tests/compat/observed_1223.lua:7; tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:16; tests/compat/codex_plist.lua:37 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').plist.uid` = `plist.uid` | — | — | có | iOS/AutoBridge.c:5520 → iOS/AutoBridge.c:5514 | tests/plistenc (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.wrap_tag` = `plist.wrap_tag` | — | — | có | iOS/AutoBridge.c:5522 | tests/integchain (C); tests/plistenc (C) | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('sz').plist.write` = `plist.write` | có | có | có | Lua/compat/std.lua:23 → iOS/AutoBridge.c:5873 | tests/compat/observed_files.lua:70; tests/compat/observed_refstd_text.lua; tests/borrowed/memory.lua:16; tests/compat/codex_plist.lua:35 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('sz').pos.angleBetween` = `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.angle_between` = `pos.angleBetween` | có | có | có | Lua/compat/ts.c:67 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.click` = `pos.click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:40 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').pos.cmpColor` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.cmpMultiPosColor` = `pos.cmpMultiPosColor` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.cmp_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.compare_color` = `pos.cmpColor` | có | có | có | Lua/compat/ts.c:74 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.dbclick` = `pos.dbclick` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với pos.*; chạm màn hình thật nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').pos.distanceBetween` = `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.distance_between` = `pos.distanceBetween` | có | có | có | Lua/compat/ts.c:68 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.double_click` = `pos.double_click` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:40 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với pos.*; chạm màn hình thật nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').pos.gmatchUI` = `pos.gmatchUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.is` = `pos.is` | có | có | có | Lua/compat/ts.c:61 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.isNotUI` = `pos.isNotUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.isUI` = `pos.isUI` | có | có | có | Lua/compat/ts.lua:14 → Lua/compat/ts.lua:10 | tests/compat/ts_screen.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').pos.new` = `pos.new` | có | có | có | Lua/compat/ts.c:51 | tests/compat/observed_cvn.lua:1061; tests/compat/observed_refcv_more.lua; tests/compat/ts_screen.lua; tests/compat/ts_values.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').pos.polarProjection` = `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').pos.polar_projection` = `pos.polarProjection` | có | có | có | Lua/compat/ts.c:70 | tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').pos.touchMoveTo` = `pos.touchMoveTo` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/ts_actions.lua:42 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với pos.*; chạm màn hình thật nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').pos.touch_move_to` = `pos.touch_move_to` | có | có | có | Lua/compat/ts.lua:13 → Lua/compat/ts.c:247 | tests/compat/observed_n4touch.lua:178; tests/compat/ts_actions.lua:41 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').pos.unpack` = `pos.unpack` | có | có | có | Lua/compat/ts.c:62 | tests/compat/matrix_pos.lua; tests/compat/ts_values.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.__newindex` = `require('lsqlite3').__newindex` | có | có | có | third_party/lsqlite3/lsqlite3.c:2384 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('sz').sqlite3.backup_init` = `require('lsqlite3').backup_init` | có | có | có | third_party/lsqlite3/lsqlite3.c:1713 | tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:46 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.complete` = `require('lsqlite3').complete` | có | có | có | third_party/lsqlite3/lsqlite3.c:2302 | tests/extlibs/sqlite.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.last_detail` = `require('lsqlite3').last_detail` | — | — | có | third_party/lsqlite3/lsqlite3.c:82 |  |  | không | TEST-SKIP (riêng XtouchPR) | chưa có bài kiểm gọi tới |
| `require('sz').sqlite3.lversion` = `require('lsqlite3').lversion` | có | có | có | third_party/lsqlite3/lsqlite3.c:2397 | tests/extlibs/sqlite.lua:2 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.open` = `require('lsqlite3').open` | có | có | có | Lua/extlibs/extlibs.c:408 → third_party/lsqlite3/lsqlite3.c:2361 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/origpath.lua:3; tests/extlibs/samples.lua:172 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.open_memory` = `require('lsqlite3').open_memory` | có | có | có | third_party/lsqlite3/lsqlite3.c:2367 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:33; tests/extlibs/matrix_sqlite.lua:11 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.open_ptr` = `require('lsqlite3').open_ptr` | có | có | có | third_party/lsqlite3/lsqlite3.c:2376 | tests/extlibs/sqlite.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.temp_directory` = `require('lsqlite3').temp_directory` | có | có | có | third_party/lsqlite3/lsqlite3.c:2309 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/sqlite.lua:54 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').sqlite3.version` = `require('lsqlite3').version` | có | có | có | third_party/lsqlite3/lsqlite3.c:2297 | tests/extlibs/sqlite.lua:2 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.MGCopyAnswer` = `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:293 → Lua/compat/system.lua:18 | tests/compat/codex_sys.lua:7; tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.alert` = `sys.alert` | có | có | có | Lua/compat/system.lua:491 → Lua/handbook/handbook.lua:12 | tests/compat/observed_n6page.lua:4; tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.assistive_touch` = `sys.assistive_touch` | — | có NEW | có | Lua/compat/system.lua:216 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.autolock_time` = `sys.autolock_time` | — | có NEW | có | Lua/compat/system.lua:226 → Lua/compat/system.lua:37 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.autolock_time: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('sz').system.available_memory` = `sys.available_memory` | có | có | có | Lua/handbook/handbook.lua:677 → iOS/AutoBridge.c:1950 | tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook/device.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.btmac` | có | có | có | Lua/compat/net_sz.lua:64 | tests/compat/calls_misc.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.cfversion` = `sys.cfversion` | có | có | có | iOS/AutoBridge.c:1299 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.chmod` = `sys.chmod` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2035 | tests/compat/observed_n4sys.lua:29; tests/compat/observed_noexec.lua:20; tests/compat/observed_rights.lua:25; tests/compat/codex_sys.lua:7 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.chown` = `sys.chown` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2030 | tests/compat/observed_rights.lua:32; tests/compat/codex_sys.lua:7; tests/handbook/regress61.lua:31 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.clear_dir` = `sys.clear_dir` | có | có | có | Lua/handbook/handbook.lua:341 → iOS/AutoBridge.c:6234 | tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C); tests/handbook/file.lua:66 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.clock` = `sys.clock` | — | — | có | iOS/AutoBridge.c:1315 | tests/dataapi (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.ctlbyname` = `sys.ctlbyname` | có | có | có | iOS/AutoBridge.c:7500 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.ctlbyname(hw.machine): chỉ có trên iOS | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('sz').system.dismiss_alerts` = `sys.dismiss_alerts` | có | có | có | Lua/compat/system.lua:318 → iOS/AutoBridge.c:1259 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.dismiss_alerts: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('sz').system.dlopen` = `sys.dlopen` | có | có | có | Lua/compat/system.lua:509 → Lua/compat/std_proc.c:577 | tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.free_disk_space` = `sys.free_disk_space` | có | có | có | Lua/compat/system.lua:298 → Lua/compat/system.lua:14 | tests/compat/codex_sys.lua:7; tests/compat/system.lua:35; tests/fileapi (C); tests/handbook/device.lua:14 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.getegid` = `sys.getegid` | có | có | có | Lua/compat/std.lua:306 → Lua/compat/std_proc.c:471 | tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').system.geteuid` = `sys.geteuid` | có | có | có | Lua/compat/std_proc.c:468 | tests/compat/observed_1223.lua:8; tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:36; tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.getgid` = `sys.getgid` | có | có | có | Lua/compat/std.lua:306 → Lua/compat/std_proc.c:470 | tests/compat/observed_refstd_noexec.lua:21; tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.getpgid` = `sys.getpgid` | có | có | có | Lua/compat/std_proc.c:472 | tests/compat/observed_n4sys.lua:39; tests/compat/observed_refstd_sys.lua; tests/compat/calls_programs.lua:27; tests/compat/std_new.lua:36 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.getpid` = `sys.getpid` | có | có | có | iOS/AutoBridge.c:1969 | tests/compat/observed_refstd_sys.lua; tests/compat/observed_szsame.lua; tests/compat/shell_mv_volumes.lua:5; tests/compat/std_new.lua:74 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('sz').system.getppid` = `sys.getppid` | có | có | có | iOS/AutoBridge.c:1970 | tests/compat/observed_szsame.lua; tests/compat/matrix_global.lua; tests/fileapi (C); tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.getuid` = `sys.getuid` | có | có | có | Lua/compat/std_proc.c:469 | tests/compat/observed_1223.lua:8; tests/compat/observed_cbase.lua:103; tests/compat/observed_refstd_noexec.lua:21; tests/compat/codex_sys.lua:7 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('sz').system.halt` = `sys.halt` | có | có | có | Lua/compat/system.lua:304 → Lua/compat/system.lua:303 | tests/compat/system_zcalls.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.hide_keyboard` = `sys.hide_keyboard` | có | có | có | Lua/compat/system.lua:325 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với sys.*; đổi cài đặt hoặc giao diện máy nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').system.input_box` = `sys.input_box` | có | có | có | Lua/handbook/handbook.lua:1576 → Lua/handbook/handbook.lua:1536 | tests/compat/observed_n6page.lua:4; tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.input_text` = `sys.input_text` | có | có | có | Lua/compat/system.lua:489 → Lua/handbook/handbook.lua:12 | tests/keytrack (C) | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.interface_language` = `sys.interface_language` | — | có NEW | có | Lua/compat/system_net.lua:350 | tests/compat/observed_netobj.lua:10; tests/compat/observed_new1225.lua:21; tests/compat/observed_sysmods.lua:92; tests/compat/codex_sys.lua:7 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.kill` = `sys.kill` | có | có | có | Lua/compat/system.lua:506 → Lua/compat/system.lua:503 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.killall` = `sys.killall` | có | có | có | Lua/compat/system.lua:509 → Lua/compat/system.lua:503 | tests/handbook/system.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.killall_except_self` = `sys.killall_except_self` | có | có | có | Lua/compat/std.lua:398 → Lua/compat/std.lua:359 | tests/compat/calls_programs.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.language` = `sys.language` | có | có | có | iOS/AutoBridge.c:3810 | tests/compat/matrix_global.lua; tests/dataapi (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').system.lchmod` = `sys.lchmod` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2051 | tests/compat/observed_rights.lua:37; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C) | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('sz').system.lchmod_r` = `sys.lchmod_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_noexec.lua:98; tests/compat/observed_rights.lua:10; tests/compat/codex_sys.lua:7; tests/handbook (C) | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('sz').system.lchown` = `sys.lchown` | có | có | có | Lua/compat/system.lua:506 → iOS/AutoBridge.c:2039 | tests/compat/observed_rights.lua:32; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.lchown_r` = `sys.lchown_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_rights.lua:29; tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.lchownmod_r` = `sys.lchownmod_r` | có | có | có | Lua/compat/system.lua:507 → Lua/compat/system.lua:503 | tests/compat/observed_rights.lua:40; tests/compat/codex_sys.lua:7; tests/handbook (C); tests/handbook-clang (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.local_ip` = `sys.local_ip` | — | — | có | iOS/AutoBridge.c:2087 | tests/dataapi (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.localwifiaddr` = `device.ifaddrs` | có | có | có | Lua/compat/system.lua:192 → Lua/compat/system.lua:14 | tests/borrowed/memory.lua:22; tests/compat/hb_device.lua:16; tests/compat/system.lua:36; tests/dataapi (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.location_services` = `sys.location_services` | — | có NEW | có | Lua/handbook/handbook.lua:733 → iOS/AutoBridge.c:7479 | tests/compat/codex_sys.lua:7; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').system.log` = `sys.log` | có | có | có | Lua/handbook/handbook.lua:134 → iOS/AutoBridge.c:1281 | tests/compat/observed_ask28.lua:260; tests/compat/observed_files.lua:76; tests/compat/observed_jsgap.lua:54; tests/compat/observed_line_errors.lua:7 | PC đạt (137 bài) | không | TEST-PASS |  |
| `require('sz').system.lstat` = `sys.lstat` | — | — | có | iOS/AutoBridge.c:2010 | tests/compat/codex_sys.lua:7; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.memory_info` = `sys.memory_info` | có | có | có | Lua/compat/system.lua:297 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/handbook/device.lua:14 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.mgcopyanswer` = `sys.MGCopyAnswer` | có | có | có | Lua/compat/system.lua:294 → Lua/compat/system.lua:293 | tests/compat/codex_sys.lua:7; tests/compat/input.lua:80; tests/compat/system.lua:35; tests/compat/system_hb.lua:16 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.mkdir_p` = `sys.mkdir_p` | có | có | có | Lua/handbook/handbook.lua:244 → Lua/handbook/handbook.lua:12 | tests/compat/observed_spd.lua:24; tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').system.mode_to_permstr` = `sys.mode_to_permstr` | có | có | có | Lua/compat/std.c:55 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.msleep` = `sys.msleep` | có | có | có | Lua/handbook/handbook.lua:516 → iOS/AutoBridge.c:1259 | tests/compat/observed_jsgap.lua:51; tests/compat/observed_jsnode.lua:111; tests/compat/observed_jsurl.lua:146; tests/compat/observed_n4touch.lua:170 | PC đạt (60 bài) | không | TEST-PASS |  |
| `require('sz').system.mtime` = `sys.mtime` | có | có | có | iOS/AutoBridge.c:1936 | tests/compat/observed_n4touch.lua:163; tests/compat/observed_n6page.lua:4; tests/ort/observed.lua:17; tests/apicover (C) | PC đạt (32 bài) | không | TEST-PASS |  |
| `require('sz').system.net_time` = `sys.net_time` | có | có | có | Lua/handbook/handbook.lua:684 → Lua/handbook/handbook.lua:12 | tests/compat/codex_sys.lua:7; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').system.nohup` = `sys.nohup` | có | có | có | Lua/compat/std.lua:311 → Lua/compat/std_proc.c:371 | tests/compat/std_new.lua:41; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.osversion` = `sys.version` | có | có | có | Lua/compat/std.lua:413 → iOS/AutoBridge.c:3812 | tests/compat/observed_spd.lua:37; tests/compat/codex_sys.lua:7; tests/dataapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.parse_http_date` = `sys.parse_http_date` | — | — | có | iOS/AutoBridge.c:6190 → iOS/AutoBridge.c:6187 | tests/apicover (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.permstr_to_mode` = `sys.permstr_to_mode` | có | có | có | Lua/compat/std.c:63 | tests/compat/observed_n4sys.lua:48; tests/compat/observed_refstd_sys.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').system.personalized_advertising` = `sys.personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:309 → Lua/compat/system.lua:311 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.port` = `sys.port` | có | có | có | Lua/compat/std.lua:321 | tests/compat/system.lua:35; tests/handbook (C); tests/handbook-clang (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.realpath` = `sys.realpath` | có | có | có | iOS/AutoBridge.c:1971 | tests/compat/observed_noexec.lua:29; tests/compat/observed_refstd_sys.lua; tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:31 | PC đạt (12 bài) | không | TEST-PASS |  |
| `require('sz').system.reboot` = `sys.reboot` | có | có | có | Lua/compat/system.lua:305 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.reduce_motion` = `sys.reduce_motion` | — | có NEW | có | Lua/compat/system.lua:216 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.reduce_motion_slide` = `sys.reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:189 → Lua/compat/system.lua:218 | tests/compat/codex_sys.lua:7; tests/compat/matrix_global.lua; tests/compat/system_zcalls.lua:16 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.remove_all_xattrs` = `sys.remove_all_xattrs` | có | có | có | Lua/compat/system.lua:508 → Lua/compat/std_proc.c:520 | tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:37; tests/handbook (C); tests/handbook-clang (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.respring` = `sys.respring` | — | có NEW | có | Lua/compat/system_net.lua:209 | tests/compat/system_sysmods.lua:3 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.rm_rf` = `sys.rm_rf` | có | có | có | Lua/compat/std.lua:314 → Lua/compat/std.lua:30 | tests/compat/codex_sys.lua:7; tests/compat/std_new.lua:37; tests/roothelper (C); tests/roothelper/life.lua:14 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('sz').system.rnd` = `sys.rnd` | có | có | có | Lua/handbook/handbook.lua:683 → iOS/AutoBridge.c:7469 | tests/compat/codex_sys.lua:7; tests/dataapi (C); tests/handbook/device.lua:15; tests/handbook/shapes.lua:20 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').system.runtime_ports` = `sys.runtime_ports` | — | có NEW | có | Lua/compat/system.lua:465 → Lua/compat/system.lua:464 | tests/compat/observed_new1225.lua:18; tests/compat/codex_sys.lua:7 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').system.set_assistive_touch` = `sys.set_assistive_touch` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.set_autolock_time` = `sys.set_autolock_time` | — | có NEW | có | Lua/compat/system.lua:227 → Lua/compat/system.lua:14 | tests/compat/codex_sys.lua:7 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.set_language` = `sys.set_language` | có | có | có | Lua/compat/system.lua:316 → Lua/compat/system.lua:315 | tests/compat/system.lua:48 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với sys.*; đổi cài đặt hoặc giao diện máy nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').system.set_locale` = `sys.set_locale` | có | có | có | Lua/compat/system.lua:316 → Lua/compat/system.lua:315 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: sys.set_locale: chỉ có trên iOS, hoặc hệ thống từ chối | không | DEVICE-TEST-PENDING | cần bài kiểm trên máy |
| `require('sz').system.set_location_services` = `sys.set_location_services` | — | có NEW | có | Lua/compat/system.lua:306 → Lua/compat/system.lua:14 | tests/compat/system.lua:48; tests/handbook/device.lua:16 | PC đạt (2 bài) | không | UNVERIFIED | cùng một hàm với sys.*; đổi cài đặt hoặc giao diện máy nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').system.set_personalized_advertising` = `sys.set_personalized_advertising` | — | có NEW | có | Lua/compat/system.lua:312 → Lua/compat/system.lua:14 | tests/compat/system_hb.lua:7 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với sys.*; đổi cài đặt hoặc giao diện máy nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').system.set_reduce_motion` = `sys.set_reduce_motion` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.set_reduce_motion_slide` = `sys.set_reduce_motion_slide` | — | có NEW | có | Lua/compat/system.lua:219 → Lua/compat/system.lua:14 | tests/compat/system_zcalls.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.set_user_tracking` = `sys.set_user_tracking` | — | có NEW | có | Lua/compat/system.lua:312 → Lua/compat/system.lua:14 | tests/compat/system_hb.lua:6 | PC đạt (1 bài) | không | UNVERIFIED | cùng một hàm với sys.*; đổi cài đặt hoặc giao diện máy nên không gọi trên bản gốc (tests/compat/observed_szsame.lua) |
| `require('sz').system.setegid` = `sys.setegid` | có | có | có | Lua/compat/std_proc.c:476 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.seteuid` = `sys.seteuid` | có | có | có | Lua/compat/std_proc.c:474 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.setgid` = `sys.setgid` | có | có | có | Lua/compat/std_proc.c:475 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.setpgid` = `sys.setpgid` | có | có | có | Lua/compat/std_proc.c:477 | tests/compat/calls_programs.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.setuid` = `sys.setuid` | có | có | có | Lua/compat/std_proc.c:473 | tests/compat/matrix_ready.lua:54 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.signal` = `sys.signal` | có | có | có | Lua/compat/std.lua:310 → Lua/compat/std.lua:51 | tests/compat/std_new.lua:40; tests/stdstop (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('sz').system.sleep` = `sys.sleep` | có | có | có | Lua/handbook/handbook.lua:643 → Lua/handbook/handbook.lua:468 | tests/compat/observed_szsame.lua; tests/fileapi (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('sz').system.stat` = `sys.stat` | — | — | có | iOS/AutoBridge.c:2009 | tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/handbook/origpath.lua:10; tests/roothelper (C) | PC đạt (5 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.statvfs` = `sys.statvfs` | — | — | có | iOS/AutoBridge.c:2012 | tests/compat/codex_sys.lua:7; tests/fileapi (C); tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.task` = `sys.task` | có | có | có | Lua/compat/std.lua:395 → Lua/compat/std.lua:51 | tests/compat/observed_ask28.lua:211; tests/compat/observed_refstd_tasks.lua; tests/compat/codex_sys.lua:7; tests/compat/objs_census.lua:212 | PC đạt (13 bài) | không | TEST-PASS |  |
| `require('sz').system.task0` = `sys.task0` | có | có | có | Lua/compat/std.lua:395 → Lua/compat/std.lua:51 | tests/compat/observed_ask28.lua:196; tests/compat/observed_refstd_tasks.lua; tests/compat/matrix_pos.lua; tests/compat/objs_census.lua:212 | PC đạt (10 bài) | không | TEST-PASS |  |
| `require('sz').system.tick` = `sys.tick` | — | — | có | iOS/AutoBridge.c:1303 | tests/ffi/observed_ask_ffi.lua; tests/apicover (C); tests/compat/std_new.lua:42; tests/compat_net/lcurl_own.lua:7 | PC đạt (16 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.time` = `sys.time` | có | có | có | Lua/compat/std.lua:309 → Lua/compat/std_proc.c:566 | tests/compat/observed_behav2.lua:13; tests/compat/observed_behav3.lua:13; tests/compat/observed_behav3_dict.lua:13; tests/compat/observed_dc.lua | PC đạt (9 bài) | không | TEST-PASS |  |
| `require('sz').system.time_of_day` = `sys.time_of_day` | có | có | có | Lua/compat/std_proc.c:566 | tests/compat/matrix_global.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.times` = `sys.times` | — | — | có | iOS/AutoBridge.c:2069 | tests/dataapi (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.toast` = `sys.toast` | có | có | có | Lua/compat/system.lua:490 → iOS/AutoBridge.c:1288 | tests/auto (C); tests/compat/codex_sys.lua:7; tests/compat/system_hb.lua:12; tests/engine (C) | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('sz').system.total_memory` = `sys.total_memory` | — | — | có | Lua/handbook/handbook.lua:678 → iOS/AutoBridge.c:1955 | tests/dataapi (C) | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.user_tracking` = `sys.user_tracking` | — | có NEW | có | Lua/compat/system.lua:309 → Lua/compat/system.lua:311 | tests/compat/system_hb.lua:5 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('sz').system.utsname` = `sys.utsname` | — | — | có | iOS/AutoBridge.c:1977 | tests/borrowed/memory.lua:22; tests/compat/std_more.lua:54; tests/compat/std_new.lua:50; tests/fileapi (C) | PC đạt (4 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('sz').system.version` = `sys.version` | có | có | có | Lua/compat/std.lua:369 → iOS/AutoBridge.c:3812 | tests/compat/observed_spd.lua:37; tests/compat/codex_sys.lua:7; tests/dataapi (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('sz').system.xtversion` = `sys.xtversion` | có | có | có | Lua/compat/system.lua:493 | tests/compat/observed_1223.lua:8; tests/compat/observed_refstd_sys.lua; tests/compat/observed_sysmods.lua:10; tests/compat/codex_sys.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('sz').system.zeversion` = `sys.xtversion` | có | có | có | Lua/compat/system.lua:493 | tests/compat/observed_1223.lua:8; tests/compat/observed_refstd_sys.lua; tests/compat/observed_sysmods.lua:10; tests/compat/codex_sys.lua:7 | PC đạt (8 bài) | không | TEST-PASS |  |

## table_deep

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('table_deep').deep_copy` = `table.deep_copy` | có | có | có | Lua/handbook/handbook.lua:47 → Lua/handbook/handbook.lua:12 | tests/compat/observed_dc.lua:17; tests/compat/observed_refstd_text.lua; tests/compat/codex_table.lua:25; tests/handbook (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('table_deep').deep_dump` = `table.deep_dump` | có | có | có | Lua/handbook/handbook.lua:113 → Lua/handbook/handbook.lua:109 | tests/compat/observed_1223.lua:11; tests/compat/observed_cbase.lua:62; tests/compat/observed_refstd_text.lua; tests/compat/codex_table.lua:27 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('table_deep').deep_print` = `table.deep_print` | có | có | có | Lua/handbook/handbook.lua:132 → Lua/handbook/handbook.lua:109 | tests/compat/observed_ask28.lua; tests/apicover (C); tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('table_deep').dump_t` | có | có | có | Lua/compat/std_extra.lua:157 | tests/compat/observed_tabledeep.lua:6; tests/compat/std_new.lua:67; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('table_deep').load_string` = `table.load_string` | có | có | có | Lua/handbook/handbook.lua:139 → Lua/handbook/handbook.lua:12 | tests/compat/observed_1223.lua:13; tests/compat/observed_cbase.lua:60; tests/compat/observed_refstd_text.lua; tests/compat/observed_uin.lua:38 | PC đạt (9 bài) | không | TEST-PASS |  |

## timerwheel

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('timerwheel').new` | có | có | có | Lua/compat/net.lua:20 → iOS/AutoBridge.c:1855 | tests/compat/observed_oss.lua:113; tests/compat/net_modules.lua:6; tests/compat_net/oss.lua:17 | PC đạt (3 bài) | không | TEST-PASS |  |

## ui_element

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ui_element').clear_text` = `ui_element.clear_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').click` = `ui_element.click` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/hb_input.lua:41; tests/compat/input.lua:149 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ui_element').decrease` = `ui_element.decrease` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').expand` = `ui_element.expand` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/uielem_observe.lua:23; tests/device/sysmisc_check.lua:21 | PC đạt (1 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('ui_element').find` = `ui_element.find` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:38; tests/compat/input.lua:148 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').find_all` = `ui_element.find_all` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:103; tests/compat/hb_input.lua:39; tests/compat/input.lua:147 | PC đạt (3 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').get_auto_restart_call_count` = `ui_element.get_auto_restart_call_count` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:16; tests/compat/input.lua:144 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_element').get_ui_snapshot_once` = `ui_element.get_ui_snapshot_once` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:130 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').hit_test` = `ui_element.hit_test` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:170 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').increase` = `ui_element.increase` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').input_text` = `ui_element.input_text` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').list_text_elements` = `ui_element.list_text_elements` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:140; tests/compat/input.lua:144; tests/device/sysmisc_check.lua:25 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('ui_element').observe` = `ui_element.observe` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:208; tests/compat/objs_census.lua:217; tests/compat/uielem_observe.lua:13; tests/extlibs-ssl (C); tests/device/sysmisc_check.lua:11 | PC đạt (7 bài); bộ kiểm iPhone đạt | không | UNVERIFIED | hàm gọi lại nhận gì ở bản gốc chưa biết (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').release` = `ui_element.release` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:106; tests/compat/uielem_observe.lua:23; tests/device/sysmisc_check.lua:21 | PC đạt (2 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('ui_element').release_handle` = `ui_element.release_handle` | — | có NEW | có | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:108 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').scroll` = `ui_element.scroll` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | MISMATCH | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').set_auto_restart_call_count_threshold` = `ui_element.set_auto_restart_call_count_threshold` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/matrix_act.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').set_checked` = `ui_element.set_checked` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/input.lua:150 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').set_text` = `ui_element.set_text` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').set_value` = `ui_element.set_value` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | MISMATCH | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').snapshot` = `ui_element.snapshot` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:116; tests/compat/calls_elements.lua:11; tests/compat/hb_input.lua:37; tests/compat/input.lua:147 | PC đạt (7 bài) | không | INCOMPLETE | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) |
| `require('ui_element').springboard_state` = `ui_element.springboard_state` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:182 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_element').stop_service` = `ui_element.stop_service` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:185; tests/compat/input.lua:145 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_element').text_element_at_position` = `ui_element.text_element_at_position` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/observed_uielem.lua:171; tests/compat/hb_input.lua:40; tests/compat/input.lua:145 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('ui_element').toggle` = `ui_element.toggle` | — | có NEW | có | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 | tests/compat/calls_elements.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |

## ui_elerthelper

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('ui_elerthelper').clearRules` | — | có NEW | có | Lua/compat/input_elert.lua:48 → Lua/compat/input_elert.lua:38 | tests/compat/observed_elert.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_elerthelper').disable` | — | có NEW | có | Lua/compat/input_elert.lua:164 → Lua/compat/input_elert.lua:40 | tests/compat/observed_elert.lua:32 | PC đạt (1 bài) | không | UNVERIFIED | lượt bật thành công và các khoá tuỳ chọn chưa quan sát (docs/ORIGINAL-20261225.md “ui_elerthelper”) |
| `require('ui_elerthelper').enable` | — | có NEW | có | Lua/compat/input_elert.lua:158 → Lua/compat/input_elert.lua:111 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: ui_elerthelper: the system does not tell whether an alert is shown | không | UNVERIFIED | lượt bật thành công và các khoá tuỳ chọn chưa quan sát (docs/ORIGINAL-20261225.md “ui_elerthelper”) |
| `require('ui_elerthelper').eq` | — | có NEW | có | Lua/compat/input_elert.lua:14 | tests/compat/observed_elert.lua:23 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_elerthelper').equalPattern` = `require('ui_elerthelper').eq` | — | có NEW | có | Lua/compat/input_elert.lua:14 | tests/compat/observed_elert.lua:23 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_elerthelper').getRules` | — | có NEW | có | Lua/compat/input_elert.lua:42 → Lua/compat/input_elert.lua:38 | tests/compat/observed_elert.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_elerthelper').isEnabled` | — | có NEW | có | Lua/compat/input_elert.lua:156 → Lua/compat/input_elert.lua:109 | tests/compat/observed_elert.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('ui_elerthelper').plain` | — | có NEW | có | Lua/compat/input_elert.lua:13 → iOS/AutoBridge.c:4361 | tests/compat/observed_elert.lua:17 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_elerthelper').plainPattern` = `require('ui_elerthelper').plain` | — | có NEW | có | Lua/compat/input_elert.lua:13 → iOS/AutoBridge.c:4361 | tests/compat/observed_elert.lua:17 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_elerthelper').reload` | — | có NEW | có | Lua/compat/input_elert.lua:166 → Lua/compat/input_elert.lua:109 | tests/compat/observed_elert.lua:32; tests/compat/input.lua:111 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('ui_elerthelper').setRules` | — | có NEW | có | Lua/compat/input_elert.lua:44 → Lua/compat/input_elert.lua:40 | tests/compat/observed_elert.lua:40 | PC đạt (1 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('ui_elerthelper').stop` | — | có NEW | có | Lua/compat/input_elert.lua:165 → Lua/compat/input_elert.lua:154 | tests/compat/observed_elert.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |

## unix

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('unix').LOG_MASK` | có | có | có | third_party/lunix/src/unix.c:7954 | tests/extlibs/unix_lib.lua:74 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').LOG_UPTO` | có | có | có | third_party/lunix/src/unix.c:7961 | tests/extlibs/unix_lib.lua:92 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').S_ISBLK` | có | có | có | third_party/lunix/src/unix.c:9440 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').S_ISCHR` | có | có | có | third_party/lunix/src/unix.c:9445 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').S_ISDIR` | có | có | có | third_party/lunix/src/unix.c:9450 | tests/extlibs/unix.lua:27; tests/extlibs/unix_lib.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').S_ISFIFO` | có | có | có | third_party/lunix/src/unix.c:9455 | tests/extlibs/unix_lib.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').S_ISLNK` | có | có | có | third_party/lunix/src/unix.c:9465 | tests/extlibs/unix.lua:21; tests/extlibs/unix_lib.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').S_ISREG` | có | có | có | third_party/lunix/src/unix.c:9460 | tests/extlibs/unix.lua:21; tests/extlibs/unix_lib.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').S_ISSOCK` | có | có | có | third_party/lunix/src/unix.c:9470 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix')._exit` | có | có | có | Lua/extlibs/unix.lua:26 → Lua/extlibs/lunix.c:302 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').accept` | có | có | có | third_party/lunix/src/unix.c:5297 | tests/extlibs/unix_lib.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').access` | có | có | có | third_party/lunix/src/unix.c:5338 | tests/extlibs/unix.lua:25; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').alarm` | có | có | có | Lua/extlibs/unix.lua:24 → Lua/extlibs/lunix.c:302 | tests/compat/observed_unixargs.lua; tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:84 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').arc4random` | có | có | có | third_party/lunix/src/unix.c:5360 | tests/extlibs/unix.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').arc4random_buf` | có | có | có | Lua/extlibs/unix.lua:16 → Lua/extlibs/lunix.c:302 | tests/compat/unix_buffer.lua:3; tests/extlibs/unix.lua:40; tests/extlibs/unix_lib.lua:74; tests/extlibs/upstream_unix.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').arc4random_stir` | có | có | có | third_party/lunix/src/unix.c:5395 | tests/extlibs/unix_lib.lua:74 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').arc4random_uniform` | có | có | có | Lua/extlibs/unix.lua:21 → third_party/lunix/src/unix.c:5418 | tests/extlibs/unix.lua:40; tests/extlibs/unix_lib.lua:74 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').bind` | có | có | có | third_party/lunix/src/unix.c:5443 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:42; tests/extlibs/upstream_unix.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').bitand` | có | có | có | third_party/lunix/src/unix.c:5457 | tests/extlibs/unix.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').bitor` | có | có | có | third_party/lunix/src/unix.c:5464 | tests/extlibs/unix.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').chdir` | có | có | có | third_party/lunix/src/unix.c:5484 | tests/extlibs/unix.lua:28; tests/extlibs/unix_lib.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').chmod` | có | có | có | third_party/lunix/src/unix.c:5503 | tests/extlibs/unix.lua:11; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').chown` | có | có | có | third_party/lunix/src/unix.c:5548 | tests/extlibs/unix.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').chroot` | có | có | có | third_party/lunix/src/unix.c:5569 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Operation not permitted | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('unix').clearerr` | có | có | có | third_party/lunix/src/unix.c:5581 | tests/extlibs/unix_lib.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').clock_gettime` | có | có | có | third_party/lunix/src/unix.c:5590 | tests/extlibs/unix.lua:34; tests/extlibs/unix_lib.lua:36 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').close` | có | có | có | third_party/lunix/src/unix.c:5706 | tests/compat/matrix_rest.lua:87; tests/extlibs/matrix_ready.lua:23; tests/extlibs/unix.lua:43; tests/extlibs/unix_lib.lua:11 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').closedir` | có | có | có | third_party/lunix/src/unix.c:5742 | tests/extlibs/unix_lib.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').closelog` | có | có | có | third_party/lunix/src/unix.c:5747 | tests/compat/matrix_posix.lua; tests/compat/matrix_posixproc.lua:35 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').compl` | có | có | có | third_party/lunix/src/unix.c:5685 | tests/extlibs/unix.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').connect` | có | có | có | third_party/lunix/src/unix.c:5692 | tests/extlibs/unix_lib.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').dup` | có | có | có | third_party/lunix/src/unix.c:5754 | tests/extlibs/unix_lib.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').dup2` | có | có | có | third_party/lunix/src/unix.c:5768 | tests/extlibs/unix_lib.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').execl` | có | có | có | Lua/compat/lunix.c:302 → Lua/extlibs/lunix.c:322 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').execlp` | có | có | có | Lua/compat/lunix.c:302 → Lua/extlibs/lunix.c:322 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').execve` | có | có | có | Lua/compat/lunix.c:302 → Lua/extlibs/lunix.c:322 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').execvp` | có | có | có | Lua/compat/lunix.c:302 → Lua/extlibs/lunix.c:322 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').exit` | có | có | có | Lua/extlibs/unix.lua:26 → Lua/extlibs/lunix.c:302 | tests/extlibs/matrix_ready.lua | PC đạt: không quay về: bài kiểm xem điều xảy ra sau đó | không | TEST-PASS |  |
| `require('unix').faccessat` | có | có | có | third_party/lunix/src/unix.c:5966 | tests/extlibs/unix_lib.lua:20 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fchmod` | có | có | có | third_party/lunix/src/unix.c:5503 | tests/extlibs/unix.lua:11; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').fchown` | có | có | có | third_party/lunix/src/unix.c:5548 | tests/extlibs/unix.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fcntl` | có | có | có | Lua/extlibs/lunix.c:265 | tests/extlibs/unix_lib.lua:10; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').fdopen` | có | có | có | third_party/lunix/src/unix.c:6236 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:17 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').fdopendir` | có | có | có | third_party/lunix/src/unix.c:6257 | tests/extlibs/unix_lib.lua:26 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fdup` | có | có | có | third_party/lunix/src/unix.c:6277 | tests/extlibs/unix_lib.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').feof` | có | có | có | third_party/lunix/src/unix.c:6303 | tests/extlibs/unix_lib.lua:14; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').ferror` | có | có | có | third_party/lunix/src/unix.c:6309 | tests/extlibs/unix_lib.lua:14 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fgetc` | có | có | có | Lua/extlibs/lunix.c:281 | tests/extlibs/unix_lib.lua:14; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').fileno` | có | có | có | third_party/lunix/src/unix.c:6332 | tests/extlibs/unix_lib.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').flockfile` | có | có | có | third_party/lunix/src/unix.c:6341 | tests/extlibs/unix_lib.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fnmatch` | có | có | có | third_party/lunix/src/unix.c:6366 | tests/extlibs/unix_lib.lua:67 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fopen` | có | có | có | Lua/extlibs/lunix.c:328 | tests/extlibs/unix_lib.lua:14; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').fopenat` | — | — | có | Lua/extlibs/lunix.c:328 | tests/extlibs/unix_lib.lua:21 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('unix').fork` | có | có | có | Lua/compat/std_proc.c:456 | tests/compat/observed_speed2.lua:31; tests/compat/calls_misc.lua:32; tests/compat/calls_programs.lua:17; tests/compat/matrix_posixproc.lua:17 | PC đạt (14 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('unix').fpathconf` | có | có | có | third_party/lunix/src/unix.c:8547 | tests/extlibs/unix_lib.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fpipe` | có | có | có | third_party/lunix/src/unix.c:6513 | tests/extlibs/unix_lib.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').fstat` | có | có | có | third_party/lunix/src/unix.c:10170 | tests/extlibs/samples.lua:231; tests/extlibs/unix.lua:11; tests/extlibs/unix_lib.lua:11; tests/extlibs/upstream_unix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('unix').fstatat` | — | — | có | third_party/lunix/src/unix.c:6395 | tests/extlibs/unix_lib.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').fsync` | có | có | có | third_party/lunix/src/unix.c:6409 | tests/extlibs/unix.lua:43; tests/extlibs/unix_lib.lua:9 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').ftrylockfile` | có | có | có | third_party/lunix/src/unix.c:6421 | tests/extlibs/unix_lib.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').funlockfile` | có | có | có | third_party/lunix/src/unix.c:6428 | tests/extlibs/unix_lib.lua:15 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').gai_strerror` | có | có | có | third_party/lunix/src/unix.c:6557 | tests/extlibs/unix_lib.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getaddrinfo` | có | có | có | third_party/lunix/src/unix.c:6701 | tests/compat/objs_census.lua:205; tests/extlibs/unix_lib.lua:58 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getc` | có | có | có | Lua/extlibs/lunix.c:281 | tests/extlibs/unix_lib.lua:14; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getcwd` | có | có | có | third_party/lunix/src/unix.c:6758 | tests/extlibs/unix.lua:28; tests/extlibs/unix_lib.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getegid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:483 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32; tests/handbook (C) | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').getenv` | có | có | có | Lua/extlibs/unix.lua:5 → Lua/extlibs/lunix.c:302 | tests/compat/observed_unixargs.lua; tests/extlibs/unix.lua:37; tests/extlibs/upstream_unix.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').geteuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:497 | tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:54; tests/extlibs/unix.lua:32 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').getgid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:511 | tests/compat/matrix_more.lua; tests/compat/matrix_ready.lua:35; tests/extlibs/samples.lua:230; tests/extlibs/unix.lua:18 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').getgrgid` | có | có | có | third_party/lunix/src/unix.c:6843 | tests/extlibs/unix_lib.lua:71 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getgrnam` | có | có | có | third_party/lunix/src/unix.c:6843 | tests/extlibs/unix_lib.lua:71 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getgroups` | có | có | có | third_party/lunix/src/unix.c:6924 | tests/extlibs/unix_lib.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').gethostname` | có | có | có | third_party/lunix/src/unix.c:6955 | tests/extlibs/unix.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getifaddrs` | có | có | có | third_party/lunix/src/unix.c:7118 | tests/extlibs/unix.lua:38 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getmode` | có | có | có | third_party/lunix/src/unix.c:6802 | tests/extlibs/unix.lua:16 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getnameinfo` | có | có | có | third_party/lunix/src/unix.c:7163 | tests/extlibs/unix_lib.lua:61 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getopt` | có | có | có | third_party/lunix/src/unix.c:7259 | tests/extlibs/unix_lib.lua:68 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getpeername` | có | có | có | third_party/lunix/src/unix.c:7287 | tests/extlibs/unix_lib.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getpgid` | có | có | có | third_party/lunix/src/unix.c:7298 | tests/extlibs/unix.lua:46 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getpgrp` | có | có | có | third_party/lunix/src/unix.c:7311 | tests/extlibs/matrix_ready.lua:23; tests/extlibs/unix.lua:46 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getpid` | có | có | có | third_party/lunix/src/unix.c:7318 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix.lua:32; tests/extlibs/unix_lib.lua:80 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').getppid` | có | có | có | third_party/lunix/src/unix.c:7325 | tests/extlibs/unix.lua:32 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getprogname` | có | có | có | Lua/extlibs/unix.lua:11 | tests/compat/matrix_posix.lua; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getpwnam` | có | có | có | third_party/lunix/src/unix.c:7380 | tests/extlibs/unix.lua:46; tests/extlibs/unix_lib.lua:71 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getpwuid` | có | có | có | third_party/lunix/src/unix.c:7380 | tests/extlibs/unix.lua:46; tests/extlibs/unix_lib.lua:71 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').getrlimit` | có | có | có | third_party/lunix/src/unix.c:7599 | tests/compat/matrix_more.lua; tests/extlibs/matrix_ready.lua:20; tests/extlibs/unix.lua:46; tests/extlibs/unix_lib.lua:92 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').getrusage` | có | có | có | third_party/lunix/src/unix.c:7628 | tests/extlibs/unix_lib.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getsockname` | có | có | có | third_party/lunix/src/unix.c:7663 | tests/compat/matrix_rest.lua:85; tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:42; tests/extlibs/upstream_unix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('unix').gettimeofday` | có | có | có | third_party/lunix/src/unix.c:7644 | tests/extlibs/unix.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').getuid` | có | có | có | Lua/compat/std_posix.lua:21 → third_party/luaposix/ext/posix/unistd.c:698 | tests/compat/observed_cbase.lua:103; tests/compat/matrix_more.lua; tests/compat/matrix_posix.lua; tests/compat/matrix_ready.lua:35 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('unix').grantpt` | có | có | có | third_party/lunix/src/unix.c:7710 | tests/extlibs/matrix_ready.lua:24; tests/extlibs/unix_lib.lua:75 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').ioctl` | có | có | có | third_party/lunix/src/unix.c:7722 | tests/compat/calls_misc.lua:43 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').isatty` | có | có | có | third_party/lunix/src/unix.c:7822 | tests/extlibs/unix_lib.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').issetugid` | có | có | có | third_party/lunix/src/unix.c:7872 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').kill` | có | có | có | Lua/extlibs/unix.lua:27 → Lua/extlibs/lunix.c:302 | tests/extlibs/unix_lib.lua:80; tests/extlibs/upstream_unix.lua:21 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').lchown` | có | có | có | third_party/lunix/src/unix.c:7895 | tests/extlibs/unix.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').link` | có | có | có | third_party/lunix/src/unix.c:7908 | tests/extlibs/unix.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').listen` | có | có | có | third_party/lunix/src/unix.c:7927 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:42 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').lockf` | có | có | có | third_party/lunix/src/unix.c:7940 | tests/extlibs/unix_lib.lua:30 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').lseek` | có | có | có | third_party/lunix/src/unix.c:7968 | tests/extlibs/unix.lua:43; tests/extlibs/unix_lib.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').lstat` | có | có | có | third_party/lunix/src/unix.c:7985 | tests/extlibs/unix.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').mkdir` | có | có | có | third_party/lunix/src/unix.c:8046 | tests/extlibs/matrix_ready.lua:4; tests/extlibs/unix.lua:30; tests/extlibs/unix_lib.lua:5; tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').mkdirat` | — | — | có | third_party/lunix/src/unix.c:8069 | tests/extlibs/unix_lib.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').mkfifo` | có | có | có | third_party/lunix/src/unix.c:8084 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:38 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').mkpath` | có | có | có | Lua/extlibs/lunix.c:272 | tests/extlibs/unix.lua:27; tests/extlibs/upstream_unix.lua; tests/handbook (C); tests/handbook-clang (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').open` | có | có | có | Lua/extlibs/lunix.c:328 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix.lua:43; tests/extlibs/unix_lib.lua:12 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').openat` | — | — | có | Lua/extlibs/lunix.c:328 | tests/extlibs/unix_lib.lua:19 | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('unix').opendir` | có | có | có | third_party/lunix/src/unix.c:8477 | tests/compat/matrix_rest.lua; tests/compat/objs_census.lua:203; tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:24 | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('unix').openlog` | có | có | có | third_party/lunix/src/unix.c:8517 | tests/compat/matrix_posixproc.lua:35; tests/extlibs/unix_lib.lua:92 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').pathconf` | có | có | có | third_party/lunix/src/unix.c:8547 | tests/extlibs/unix_lib.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').pipe` | có | có | có | third_party/lunix/src/unix.c:8571 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:23; tests/extlibs/unix.lua:44 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').poll` | có | có | có | third_party/lunix/src/unix.c:8615 | tests/extlibs/unix_lib.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').posix_fopenpt` | có | có | có | third_party/lunix/src/unix.c:8703 | tests/compat/matrix_posixproc.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').posix_openpt` | có | có | có | third_party/lunix/src/unix.c:8691 | tests/extlibs/matrix_ready.lua:24; tests/extlibs/unix_lib.lua:75 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').pread` | có | có | có | third_party/lunix/src/unix.c:8726 | tests/extlibs/unix_lib.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').ptsname` | có | có | có | third_party/lunix/src/unix.c:8746 | tests/compat/matrix_posixproc.lua:29; tests/extlibs/unix_lib.lua:75 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').pwrite` | có | có | có | third_party/lunix/src/unix.c:8762 | tests/extlibs/unix_lib.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').raise` | có | có | có | Lua/extlibs/unix.lua:29 → Lua/extlibs/lunix.c:302 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:80; tests/extlibs/upstream_unix.lua:21 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').raw_readlink` | — | có NEW | có | Lua/extlibs/unix.lua:49 → third_party/lunix/src/unix.c:8812 | tests/compat/observed_new1225.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').raw_symlink` | — | có NEW | có | Lua/extlibs/unix.lua:50 → third_party/lunix/src/unix.c:10214 | tests/compat/observed_new1225.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').read` | có | có | có | third_party/lunix/src/unix.c:8788 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/matrix_ready.lua:9; tests/extlibs/unix.lua:43 | PC đạt (6 bài) | không | TEST-PASS |  |
| `require('unix').readdir` | có | có | có | third_party/lunix/src/unix.c:8807 | tests/extlibs/unix_lib.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').readlink` | có | có | có | third_party/lunix/src/unix.c:8812 | tests/compat/observed_new1225.lua:36; tests/extlibs/unix.lua:21; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').readlinkat` | — | — | có | third_party/lunix/src/unix.c:8833 | tests/extlibs/unix_lib.lua:20 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').realpath` | có | có | có | third_party/lunix/src/unix.c:8885 | tests/extlibs/unix.lua:22; tests/extlibs/unix_lib.lua:26 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').recv` | có | có | có | third_party/lunix/src/unix.c:8905 | tests/extlibs/unix_lib.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').recvfrom` | có | có | có | third_party/lunix/src/unix.c:8925 | tests/extlibs/unix_lib.lua:53 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').recvfromto` | có | có | có | Lua/extlibs/lunix.c:275 | tests/extlibs/unix_lib.lua:54; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').regcomp` | có | có | có | third_party/lunix/src/unix.c:9276 | tests/compat/calls_misc.lua:42; tests/compat/matrix_rest.lua; tests/compat/objs_census.lua:203; tests/extlibs-ssl (C) | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('unix').regerror` | có | có | có | third_party/lunix/src/unix.c:9303 | tests/extlibs/unix_lib.lua:67 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').regexec` | có | có | có | third_party/lunix/src/unix.c:9312 | tests/extlibs/unix_lib.lua:65 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').regfree` | có | có | có | third_party/lunix/src/unix.c:9389 | tests/extlibs/unix_lib.lua:66 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').rename` | có | có | có | third_party/lunix/src/unix.c:9399 | tests/extlibs/unix.lua:23; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').renameat` | — | — | có | third_party/lunix/src/unix.c:9413 | tests/extlibs/unix_lib.lua:20 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').rewinddir` | có | có | có | third_party/lunix/src/unix.c:9429 | tests/extlibs/unix_lib.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').rmdir` | có | có | có | third_party/lunix/src/unix.c:9475 | tests/extlibs/matrix_ready.lua:4; tests/extlibs/upstream_unix.lua; tests/roothelper (C) | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').send` | có | có | có | third_party/lunix/src/unix.c:9500 | tests/extlibs/unix_lib.lua:44; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').sendto` | có | có | có | third_party/lunix/src/unix.c:9516 | tests/extlibs/unix_lib.lua:53; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').sendtofrom` | có | có | có | third_party/lunix/src/unix.c:9534 | tests/extlibs/unix_lib.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setegid` | có | có | có | third_party/lunix/src/unix.c:9555 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setenv` | có | có | có | third_party/lunix/src/unix.c:9567 | tests/extlibs/unix.lua:45; tests/extlibs/unix_lib.lua:92; tests/extlibs/upstream_unix.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').seteuid` | có | có | có | third_party/lunix/src/unix.c:9572 | tests/compat/matrix_posix.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setgid` | có | có | có | third_party/lunix/src/unix.c:9584 | tests/compat/matrix_more.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setgroups` | có | có | có | third_party/lunix/src/unix.c:9596 | chỉ gọi sai đối số hoặc bị từ chối | PC: từ chối: Operation not permitted | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('unix').setlocale` | có | có | có | third_party/lunix/src/unix.c:9623 | tests/extlibs/unix_lib.lua:92 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setlogmask` | có | có | có | third_party/lunix/src/unix.c:9635 | tests/extlibs/unix_lib.lua:92 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setpgid` | có | có | có | third_party/lunix/src/unix.c:9644 | tests/compat/calls_programs.lua:29 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').setrlimit` | có | có | có | third_party/lunix/src/unix.c:9657 | tests/compat/matrix_more.lua; tests/extlibs/matrix_ready.lua:20 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').setsid` | có | có | có | third_party/lunix/src/unix.c:9762 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require('unix').setsockopt` | có | có | có | third_party/lunix/src/unix.c:9678 | tests/extlibs/unix_lib.lua:54; tests/extlibs/upstream_unix.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').setuid` | có | có | có | third_party/lunix/src/unix.c:9774 | tests/compat/matrix_more.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').shutdown` | có | có | có | third_party/lunix/src/unix.c:9487 | tests/extlibs/unix_lib.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigaction` | có | có | có | third_party/lunix/src/unix.c:9786 | tests/extlibs/unix_lib.lua:79 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigaddset` | có | có | có | third_party/lunix/src/unix.c:9858 | tests/extlibs/unix_lib.lua:82 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigdelset` | có | có | có | third_party/lunix/src/unix.c:9871 | tests/extlibs/unix_lib.lua:82 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigemptyset` | có | có | có | third_party/lunix/src/unix.c:9849 | tests/compat/objs_census.lua:203; tests/extlibs/unix_lib.lua:82 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').sigfillset` | có | có | có | third_party/lunix/src/unix.c:9840 | tests/extlibs/unix_lib.lua:82 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigismember` | có | có | có | third_party/lunix/src/unix.c:9884 | tests/extlibs/unix_lib.lua:82 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigprocmask` | có | có | có | third_party/lunix/src/unix.c:9893 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:83 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').sigtimedwait` | có | có | có | Lua/extlibs/lunix.c:291 | tests/extlibs/unix_lib.lua:83 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sigwait` | có | có | có | Lua/extlibs/lunix.c:291 | tests/extlibs/unix_lib.lua:83 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').sleep` | có | có | có | Lua/extlibs/unix.lua:10 → Lua/extlibs/lunix.c:302 | tests/compat/observed_unixargs.lua; tests/extlibs/unix.lua:35; tests/extlibs/unix_lib.lua:86; tests/extlibs/upstream_unix.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').socket` | có | có | có | third_party/lunix/src/unix.c:9976 | tests/compat/matrix_rest.lua:85; tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:41 | PC đạt (8 bài) | không | TEST-PASS |  |
| `require('unix').socketpair` | có | có | có | third_party/lunix/src/unix.c:9991 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix_lib.lua:47; tests/extlibs/upstream_unix.lua | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').stat` | có | có | có | third_party/lunix/src/unix.c:10170 | tests/extlibs/samples.lua:231; tests/extlibs/unix.lua:11; tests/extlibs/unix_lib.lua:11; tests/extlibs/upstream_unix.lua | PC đạt (7 bài) | không | TEST-PASS |  |
| `require('unix').strerror` | có | có | có | third_party/lunix/src/unix.c:10188 | tests/extlibs/matrix_ready.lua:4; tests/extlibs/unix.lua:35 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').strsignal` | có | có | có | third_party/lunix/src/unix.c:10207 | tests/extlibs/unix_lib.lua:72 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').symlink` | có | có | có | third_party/lunix/src/unix.c:10214 | tests/extlibs/unix.lua:21; tests/roothelper (C) | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').symlinkat` | — | — | có | third_party/lunix/src/unix.c:10228 | tests/extlibs/unix_lib.lua:19 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').sysconf` | có | có | có | third_party/lunix/src/unix.c:10243 | tests/extlibs/unix_lib.lua:28 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').syslog` | có | có | có | third_party/lunix/src/unix.c:10257 | tests/compat/matrix_posixproc.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').tcgetpgrp` | có | có | có | third_party/lunix/src/unix.c:10276 | tests/compat/calls_misc.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').tcgetsid` | có | có | có | third_party/lunix/src/unix.c:10289 | tests/compat/calls_misc.lua:33 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').tcsetpgrp` | có | có | có | third_party/lunix/src/unix.c:10302 | tests/compat/calls_misc.lua | PC đạt: lời gọi đúng chạy trong tiến trình con (đổi phiên và nhóm của chính nó), bộ ghi không thấy: bài kiểm đọc mã thoát của con | không | TEST-PASS |  |
| `require('unix').timegm` | có | có | có | third_party/lunix/src/unix.c:10359 | tests/extlibs/unix_lib.lua:73 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').truncate` | có | có | có | third_party/lunix/src/unix.c:10370 | tests/extlibs/unix.lua:8; tests/handbook (C); tests/handbook-clang (C); tests/roothelper (C) | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').tzset` | có | có | có | third_party/lunix/src/unix.c:10394 | tests/extlibs/unix_lib.lua:73 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').umask` | có | có | có | third_party/lunix/src/unix.c:10403 | tests/extlibs/unix.lua:13; tests/extlibs/unix_lib.lua:8; tests/extlibs/upstream_unix.lua:18 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').uname` | có | có | có | third_party/lunix/src/unix.c:10416 | tests/extlibs/unix.lua:36; tests/extlibs/unix_lib.lua:72 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').unlink` | có | có | có | third_party/lunix/src/unix.c:10482 | tests/extlibs (C); tests/extlibs-ssl (C); tests/extlibs/unix.lua:23; tests/extlibs/unix_lib.lua:26 | PC đạt (5 bài) | không | TEST-PASS |  |
| `require('unix').unlinkat` | — | — | có | third_party/lunix/src/unix.c:10495 | tests/extlibs/unix_lib.lua:21 | PC đạt (1 bài) | không | TEST-PASS (riêng XtouchPR) |  |
| `require('unix').unlockpt` | có | có | có | third_party/lunix/src/unix.c:10510 | tests/extlibs/matrix_ready.lua:24; tests/extlibs/unix_lib.lua:75 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').unsetenv` | có | có | có | third_party/lunix/src/unix.c:10522 | tests/extlibs/unix.lua:45; tests/extlibs/unix_lib.lua:92; tests/extlibs/upstream_unix.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('unix').wait` | có | có | có | third_party/lunix/src/unix.c:10559 | tests/extlibs/unix_lib.lua:88 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('unix').waitpid` | có | có | có | third_party/lunix/src/unix.c:10564 | tests/extlibs/matrix_ready.lua:9; tests/extlibs/unix.lua:44; tests/extlibs/unix_lib.lua:49; tests/extlibs/upstream_unix.lua:20 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('unix').write` | có | có | có | third_party/lunix/src/unix.c:10569 | tests/extlibs/unix.lua:43; tests/extlibs/unix_lib.lua:12 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('unix').xor` | có | có | có | third_party/lunix/src/unix.c:10584 | tests/extlibs/unix.lua:40; tests/extlibs/unix_lib.lua:74 | PC đạt (2 bài) | không | TEST-PASS |  |

## websocket

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('websocket.bit').arshift` = `bit32.arshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').band` = `bit32.band` | có | có | có | Lua/compat/std_libs.c:2 | tests/compat/observed_refstd_text.lua; tests/apicover (C); tests/compat/matrix_std.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').bnot` = `bit32.bnot` | có | có | có | Lua/compat/std_libs.c:35 | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').bor` = `bit32.bor` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').btest` = `bit32.btest` | có | có | có | Lua/compat/std_libs.c:35 | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').bxor` = `bit32.bxor` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').extract` = `bit32.extract` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').lrotate` = `bit32.rol` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').lshift` = `bit32.lshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').replace` = `bit32.replace` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').rol` = `bit32.rol` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').ror` = `bit32.ror` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').rrotate` = `bit32.ror` | có | có | có | Lua/compat/std.lua:241 → Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.bit').rshift` = `bit32.rshift` | có | có | có | Lua/compat/std_libs.c | tests/apicover (C); tests/compat/matrix_std.lua; tests/compat_net/matrix_net.lua | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.client_copas')` | có | có | có | third_party/lua-websockets/websocket/client_copas.lua:5 | tests/compat_net/observed_netrest.lua:45; tests/compat_net/matrix_ready.lua:58 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('websocket.client_ev')` | có | có | có | third_party/lua-websockets/websocket/client_ev.lua:10 | tests/compat_net/calls_net.lua:75; tests/compat_net/ev.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('websocket.client_gcd')` | có | có | có | Lua/compat/net_wsgcd.lua:109 → Lua/compat/net_wsgcd.lua:55 | tests/compat_net/observed_wsgcd.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.client_sync')` | có | có | có | third_party/lua-websockets/websocket/client_sync.lua:5 | tests/compat_net/tls.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.ev_common').async_send` | có | có | có | third_party/lua-websockets/websocket/ev_common.lua:21 → third_party/lua-websockets/websocket/ev_common.lua:7 | tests/compat_net/calls_net.lua:77 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.ev_common').message_io` | có | có | có | third_party/lua-websockets/websocket/ev_common.lua:99 → iOS/AutoBridge.c:7082 | tests/compat_net/calls_net.lua:77 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').decode` | có | có | có | third_party/lua-websockets/websocket/frame.lua:107 → Lua/compat/std_libs.c:2 | tests/compat_net/tls.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').decode_close` | có | có | có | third_party/lua-websockets/websocket/frame.lua:187 → third_party/lua-websockets/websocket/tools.lua:27 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').encode` | có | có | có | third_party/lua-websockets/websocket/frame.lua:70 → Lua/compat/std_libs.c:2 | tests/compat_net/observed_wsgcd.lua:12; tests/compat_net/calls_net.lua:77; tests/compat_net/tls.lua:47 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.frame').encode_close` | có | có | có | third_party/lua-websockets/websocket/frame.lua:176 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').encode_header_big` | có | có | có | third_party/lua-websockets/websocket/frame.lua:66 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').encode_header_medium` | có | có | có | third_party/lua-websockets/websocket/frame.lua:62 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').encode_header_small` | có | có | có | third_party/lua-websockets/websocket/frame.lua:58 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.frame').new_decoder` | — | có NEW | có | Lua/compat/net_wsgcd.lua:8 | tests/compat_net/observed_wsgcd.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.handshake').accept_upgrade` | có | có | có | third_party/lua-websockets/websocket/handshake.lua:70 → third_party/lua-websockets/websocket/handshake.lua:14 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.handshake').http_headers` | có | có | có | third_party/lua-websockets/websocket/handshake.lua:14 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.handshake').sec_websocket_accept` | có | có | có | third_party/lua-websockets/websocket/handshake.lua:7 → Lua/compat/net_wsgcd.lua:21 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.handshake').upgrade_request` | có | có | có | third_party/lua-websockets/websocket/handshake.lua:42 | tests/compat_net/matrix_libs.lua; tests/compat_net/matrix_net.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('websocket.server_copas').listen` | có | có | có | third_party/lua-websockets/websocket/server_copas.lua:52 → third_party/lua-websockets/websocket/server_copas.lua:13 | tests/compat_net/matrix_ready.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.server_ev').listen` | có | có | có | third_party/lua-websockets/websocket/server_ev.lua:142 → third_party/lua-websockets/websocket/server_ev.lua:14 | tests/compat_net/calls_net.lua:75 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.server_gcd').listen` | có | có | có | Lua/compat/net_wsgcd.lua:164 → Lua/compat/net_wsgcd.lua:51 | tests/compat_net/observed_n4net.lua:27; tests/compat_net/observed_wsgcd.lua:26; tests/compat_net/stream.lua:22 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('websocket.sync').extend` | có | có | có | third_party/lua-websockets/websocket/sync.lua:192 → third_party/lua-websockets/websocket/sync.lua:8 | tests/compat_net/matrix_ready.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').base64.encode` | có | có | có | third_party/lua-websockets/websocket/tools.lua:161 → third_party/luasocket/src/mime.c:350 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').create_tcp_for_family` | — | có NEW | có | Lua/compat/net_wsgcd.lua:29 → iOS/AutoBridge.c:7082 | tests/compat_net/observed_wsgcd.lua:9 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').generate_key` | có | có | có | third_party/lua-websockets/websocket/tools.lua:185 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_ssl.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').parse_url` | có | có | có | third_party/lua-websockets/websocket/tools.lua:167 | tests/compat_net/observed_netrest.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').read_int16` | có | có | có | third_party/lua-websockets/websocket/tools.lua:27 → third_party/lua-websockets/websocket/tools.lua:18 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').read_int32` | có | có | có | third_party/lua-websockets/websocket/tools.lua:32 → third_party/lua-websockets/websocket/tools.lua:18 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').read_int8` | có | có | có | third_party/lua-websockets/websocket/tools.lua:23 → third_party/lua-websockets/websocket/tools.lua:18 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').resolve_tcp_addresses` | — | có NEW | có | Lua/compat/net_wsgcd.lua:25 → third_party/luasocket/src/inet.c:165 | tests/compat_net/observed_wsgcd.lua:7 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').sha1` | có | có | có | Lua/compat/net_wsgcd.lua:21 → third_party/lua-websockets/websocket/tools.lua:71 | tests/compat_net/observed_netgap.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').write_int16` | có | có | có | third_party/lua-websockets/websocket/tools.lua:45 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').write_int32` | có | có | có | third_party/lua-websockets/websocket/tools.lua:49 → Lua/compat/std_libs.c:2 | tests/compat_net/matrix_net.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('websocket.tools').write_int8` = `string.char` | có | có | có | Lua/lstrlib.c:195 | tests/compat/observed_cbase.lua:56; tests/compat/observed_cs.lua:401; tests/compat/observed_cv_hog.lua:7; tests/compat/observed_cv_obj.lua:108 | PC đạt (43 bài) | không | TEST-PASS |  |

## xui_dialog

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('xui_dialog').alert` = `dialog.alert` | — | — | có | Lua/handbook/handbook.lua:1544 → Lua/handbook/handbook.lua:1536 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').choose` = `dialog.choose` | — | — | có | Lua/handbook/handbook.lua:1558 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').confirm` = `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1554 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').input` = `dialog.input` | — | — | có | Lua/handbook/handbook.lua:1555 | tests/apicover (C); tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (3 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').number` = `dialog.number` | — | — | có | Lua/handbook/handbook.lua:1562 → iOS/AutoBridge.c:4361 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').ok` = `dialog.ok` | — | — | có | Lua/handbook/handbook.lua:1556 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').prompt` = `dialog.prompt` | — | — | có | Lua/handbook/handbook.lua:1549 → Lua/handbook/handbook.lua:1536 | tests/dataapi (C) | PC đạt (1 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |
| `require('xui_dialog').register_record_notification` = `register_record_notification` | có | có | có | Lua/compat/input.lua:395 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('xui_dialog').unregister_record_notification` = `unregister_record_notification` | có | có | có | Lua/compat/input.lua:396 | tests/compat/observed_uin.lua:26; tests/compat/input.lua:123 | PC đạt (2 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('xui_dialog').yesno` = `dialog.yesno` | — | — | có | Lua/handbook/handbook.lua:1557 → Lua/handbook/handbook.lua:1554 | tests/dataapi (C); tests/handbook/device.lua:22 | PC đạt (2 bài) | không | UNVERIFIED (riêng XtouchPR) | cần mốc đối chiếu |

## yaml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yaml').emitter` | có | có | có | third_party/lyaml/lyaml_emitter.c:414 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yaml').parser` | có | có | có | third_party/lyaml/lyaml_parser.c:383 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yaml').scanner` | có | có | có | third_party/lyaml/lyaml_scanner.c:313 | tests/compat_net/matrix_libs.lua | PC đạt (1 bài) | không | TEST-PASS |  |

## yolo_backend_common

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_backend_common').available_provider_names_contains` | có | có | có | Lua/compat/image_models.lua:43 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').bounds_from_points` | có | có | có | Lua/compat/image_models.lua:76 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').build_decoder_schema` | có | có | có | Lua/compat/image_models.lua:69 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').build_label_search_roots` | có | có | có | Lua/compat/image_models.lua:54 → Lua/compat/image_models.lua:52 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').build_ort_model_info` | có | có | có | Lua/compat/image_models.lua:48 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').build_ort_session_options` | có | có | có | Lua/compat/image_models.lua:44 | tests/compat/image.lua:33; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').build_search_roots` | có | có | có | Lua/compat/image_models.lua:53 → Lua/compat/image_models.lua:52 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').clamp` | có | có | có | Lua/compat/image_models.lua:11 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').clip_box` | có | có | có | Lua/compat/image_models.lua:72 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').clone_array` | có | có | có | Lua/compat/image_models.lua:12 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').contains_null_byte` | có | có | có | Lua/compat/image_models.lua:14 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').copy_decoder_schema_overrides` | có | có | có | Lua/compat/image_models.lua:68 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').ends_with` | có | có | có | Lua/compat/image_models.lua:15 | tests/compat/image.lua:34; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').enrich_detection` | có | có | có | Lua/compat/image_models.lua:78 → Lua/compat/image_models.lua:77 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').enrich_obb_detection` | có | có | có | Lua/compat/image_models.lua:79 → Lua/compat/image_models.lua:77 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').file_exists` | có | có | có | Lua/compat/image_models.lua:16 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').flatten_tensor_to_vector` | có | có | có | Lua/compat/image_models.lua:74 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').load_class_names_from_file` | có | có | có | Lua/compat/image_models.lua:24 | tests/compat/image.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').load_nonempty_lines_from_file` | có | có | có | Lua/compat/image_models.lua:20 | tests/compat/matrix_ready.lua:58 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').normalize_class_names` | có | có | có | Lua/compat/image_models.lua:29 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').normalize_provider_list` | có | có | có | Lua/compat/image_models.lua:38 | tests/compat/image.lua:33; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').normalize_task` | có | có | có | Lua/compat/image_models.lua:37 | tests/compat/image.lua:33; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').obb_points_from_xywhr` | có | có | có | Lua/compat/image_models.lua:75 | tests/compat/image.lua:34; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').parent_dir` | có | có | có | Lua/compat/image_models.lua:17 | tests/compat/image.lua:34; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').parse_classify_options` | có | có | có | Lua/compat/image_models.lua:63 | tests/compat/image.lua:33; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').parse_detect_options` | có | có | có | Lua/compat/image_models.lua:64 | tests/compat/image.lua:33; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').provider_list_contains` | có | có | có | Lua/compat/image_models.lua:42 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').push_unique` | có | có | có | Lua/compat/image_models.lua:19 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').resolve_class_names` | có | có | có | Lua/compat/image_models.lua:35 | tests/compat/matrix_yolocommon.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').resolve_image_input` | có | có | có | Lua/compat/image_models.lua:91 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('yolo_backend_common').resolve_image_object` | có | có | có | Lua/compat/image_models.lua:83 → iOS/AutoBridge.c:4078 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').resolve_label_path` | có | có | có | Lua/compat/image_models.lua:62 | tests/compat/observed_refcv_more.lua | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').resolve_named_resource` | có | có | có | Lua/compat/image_models.lua:56 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').scale_box_to_original` | có | có | có | Lua/compat/image_models.lua:73 | tests/compat/image.lua:34; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').shallow_copy_table` | có | có | có | Lua/compat/image_models.lua:13 | tests/compat/observed_refcv_more.lua; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_backend_common').split_lines` | có | có | có | Lua/compat/image_models.lua:18 | tests/compat/image.lua:34; tests/compat/matrix_yolocommon.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## yolo_coreml

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_coreml').clear_compiled_model_cache` | có | có | có | Lua/compat/image_yolo_backends.lua:129 → Lua/compat/image_yolo_backends.lua:117 | tests/compat/observed_backends.lua:36 | PC đạt (1 bài) | không | UNVERIFIED | xoá mô hình đã biên dịch của bản gốc trên máy của chủ dự án nên không gọi (tests/compat/observed_backends.lua) |
| `require('yolo_coreml').compile_model_cached` | có | có | có | Lua/compat/image_yolo_backends.lua:120 → Lua/compat/image_yolo_backends.lua:9 | tests/compat/observed_backends.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_coreml').create` = `require('yolo_coreml').new` | có | có | có | Lua/compat/image_yolo_backends.lua:131 → Lua/compat/image_yolo_backends.lua:9 | tests/compat/observed_backends.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | đối tượng đang mở chưa đối chiếu: cần mô hình trên máy (docs/ORIGINAL-20261225.md dòng 980) |
| `require('yolo_coreml').new` | có | có | có | Lua/compat/image_yolo_backends.lua:131 → Lua/compat/image_yolo_backends.lua:9 | tests/compat/observed_backends.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | đối tượng đang mở chưa đối chiếu: cần mô hình trên máy (docs/ORIGINAL-20261225.md dòng 980) |
| `require('yolo_coreml').open` = `require('yolo_coreml').new` | có | có | có | Lua/compat/image_yolo_backends.lua:131 → Lua/compat/image_yolo_backends.lua:9 | tests/compat/observed_backends.lua:25 | PC đạt (1 bài) | không | UNVERIFIED | đối tượng đang mở chưa đối chiếu: cần mô hình trên máy (docs/ORIGINAL-20261225.md dòng 980) |
| `require('yolo_coreml').supported_tasks` | có | có | có | Lua/compat/image_yolo_backends.lua:115 | tests/compat/observed_backends.lua:9; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_coreml').tracker` = `require('yolo_onnx').tracker` | có | có | có | Lua/compat/image_yolo.lua:11 → Lua/compat/image_yolo.lua:7 | tests/compat/observed_refcv_more.lua; tests/compat/observed_yolo.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |

## yolo_ncnn

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_ncnn').backend_version` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:55 → Lua/compat/image_yolo_backends.lua:8 | tests/compat/observed_ncnn.lua:69; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_ncnn').has_vulkan` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:56 | tests/compat/observed_ncnn.lua:69; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_ncnn').new` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:63 → Lua/compat/image_yolo_backends.lua:10 | chỉ gọi sai đối số hoặc bị từ chối | PC: chỉ kiểm lỗi | không | SOURCE-READY | cần bài kiểm gọi đúng |
| `require('yolo_ncnn').supported_tasks` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:57 | tests/compat/observed_ncnn.lua:69; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_ncnn').version` | — | có NEW | có | Lua/compat/image_yolo_backends.lua:54 | tests/compat/observed_ncnn.lua:69; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## yolo_onnx

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_onnx').create` = `require('yolo_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:60 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:12; tests/ort/observed_prep.lua:10; tests/ort/observed_yolo.lua:26 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('yolo_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:60 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:12; tests/ort/observed_prep.lua:10; tests/ort/observed_yolo.lua:26 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('yolo_onnx').open` = `require('yolo_onnx').new` | có | có | có | Lua/compat/image_yolo.lua:60 → Lua/compat/image_yolo.lua:34 | tests/ort/observed_options.lua:12; tests/ort/observed_prep.lua:10; tests/ort/observed_yolo.lua:26 | PC đạt (3 bài) | không | UNVERIFIED | cần mốc đối chiếu |
| `require('yolo_onnx').supported_tasks` | có | có | có | Lua/compat/image_yolo.lua:17 | tests/compat/observed_refcv_more.lua; tests/compat/observed_yolo.lua:7 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_onnx').tracker` | có | có | có | Lua/compat/image_yolo.lua:11 → Lua/compat/image_yolo.lua:7 | tests/compat/observed_refcv_more.lua; tests/compat/observed_yolo.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |

## yolo_profile_runtime

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_profile_runtime').attach_pose_keypoints` | có | có | có | Lua/compat/image_yolo_profile.lua:126 | tests/compat/observed_yoloprof.lua:42 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').attach_segmentation_masks` | có | có | có | Lua/compat/image_yolo_profile.lua:134 | tests/compat/observed_yoloprof.lua:44 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').base_task_for_profile_task` | có | có | có | Lua/compat/image_yolo_profile.lua:22 → Lua/compat/image_yolo_profile.lua:19 | tests/compat/observed_yoloprof.lua:12 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').build_public_model_info` | có | có | có | Lua/compat/image_yolo_profile.lua:167 | tests/compat/observed_yoloprof.lua:55 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').build_runtime_decoder_schema` | có | có | có | Lua/compat/image_yolo_profile.lua:97 → Lua/compat/image_yolo_profile.lua:19 | tests/compat/observed_yoloprof.lua:31 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').build_transform_options` | có | có | có | Lua/compat/image_yolo_profile.lua:49 | tests/compat/observed_yoloprof.lua:21 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').close_instance` | có | có | có | Lua/compat/image_yolo_profile.lua:173 | tests/compat/observed_yoloprof.lua:57 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').decode_anchor_grid_profile` | có | có | có | Lua/compat/image_yolo_profile.lua:151 → Lua/compat/image_yolo_profile.lua:65 | tests/compat/observed_yoloprof.lua:52 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').decode_classify_tensor` | có | có | có | Lua/compat/image_yolo_profile.lua:146 → Lua/compat/image_yolo_profile.lua:113 | tests/compat/observed_yoloprof.lua:48 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').decode_with_decoder` | có | có | có | Lua/compat/image_yolo_profile.lua:142 | tests/compat/observed_yoloprof.lua:47 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').deep_copy` | có | có | có | Lua/compat/image_yolo_profile.lua:10 → Lua/compat/image_yolo_profile.lua:9 | tests/compat/observed_backends.lua:22 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').deep_merge` | có | có | có | Lua/compat/image_yolo_profile.lua:13 → Lua/compat/image_yolo_profile.lua:9 | tests/compat/observed_backends.lua:22; tests/compat/observed_yoloprof.lua:24 | PC đạt (2 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').enrich_detections` | có | có | có | Lua/compat/image_yolo_profile.lua:106 | tests/compat/observed_yoloprof.lua:36 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').filter_detections` | có | có | có | Lua/compat/image_yolo_profile.lua:108 | tests/compat/observed_yoloprof.lua:35 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').materialize_detect_detections` | có | có | có | Lua/compat/image_yolo_profile.lua:116 → Lua/compat/image_yolo_profile.lua:114 | tests/compat/observed_yoloprof.lua:39 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').materialize_obb_detections` | có | có | có | Lua/compat/image_yolo_profile.lua:121 → Lua/compat/image_yolo_profile.lua:65 | tests/compat/observed_yoloprof.lua:40 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').normalize_profile_task` | có | có | có | Lua/compat/image_yolo_profile.lua:19 | tests/compat/observed_yoloprof.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').parse_task_call_options` | có | có | có | Lua/compat/image_yolo_profile.lua:53 | tests/compat/observed_yoloprof.lua:23 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').pick_first_output` | có | có | có | Lua/compat/image_yolo_profile.lua:45 | tests/compat/observed_yoloprof.lua:18 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').resolve_output_spec` | có | có | có | Lua/compat/image_yolo_profile.lua:37 → Lua/compat/image_yolo_profile.lua:36 | tests/compat/observed_yoloprof.lua:17 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').resolve_profile` | có | có | có | Lua/compat/image_yolo_profile.lua:68 → Lua/compat/image_yolo_profile.lua:19 | tests/compat/observed_yoloprof.lua:25 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').resolve_runtime_task` | có | có | có | Lua/compat/image_yolo_profile.lua:29 → Lua/compat/image_yolo_profile.lua:19 | tests/compat/observed_yoloprof.lua:13 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_backend_profile_task` | có | có | có | Lua/compat/image_yolo_profile.lua:183 | tests/compat/observed_yoloprof.lua:64 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_classify_entry` | có | có | có | Lua/compat/image_yolo_profile.lua:201 | tests/compat/observed_yoloprof.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_detect_entry` | có | có | có | Lua/compat/image_yolo_profile.lua:195 | tests/compat/observed_yoloprof.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_obb_entry` | có | có | có | Lua/compat/image_yolo_profile.lua:198 | tests/compat/observed_yoloprof.lua:60 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_profiled_entry` | có | có | có | Lua/compat/image_yolo_profile.lua:204 | tests/compat/observed_yoloprof.lua:61 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').run_unprofiled_entry` | có | có | có | Lua/compat/image_yolo_profile.lua:205 | tests/compat/observed_yoloprof.lua:61 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').select_feature_columns` | có | có | có | Lua/compat/image_yolo_profile.lua:47 | tests/compat/observed_yoloprof.lua:19 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('yolo_profile_runtime').supported_tasks` | có | có | có | Lua/compat/image_yolo_profile.lua:17 | tests/compat/observed_backends.lua:21; tests/compat/observed_refcv_more.lua | PC đạt (2 bài) | không | TEST-PASS |  |

## yolo_tracker

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('yolo_tracker').tracker` = `require('yolo_onnx').tracker` | có | có | có | Lua/compat/image_yolo.lua:11 → Lua/compat/image_yolo.lua:7 | tests/compat/observed_refcv_more.lua; tests/compat/observed_yolo.lua:10 | PC đạt (2 bài) | không | TEST-PASS |  |

## zip

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('zip').OR` | có | có | có | third_party/lua-zip/lua_zip.c:783 | tests/compat_net/zip.lua:11 | PC đạt (1 bài) | không | TEST-PASS |  |
| `require('zip').open` | có | có | có | third_party/lua-zip/lua_zip.c:91 | tests/compat_net/zip.lua:10 | PC đạt (1 bài) | không | TEST-PASS |  |

## zlib

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `require('zlib').adler32` | có | có | có | Lua/compat/std_libs.c:50 | tests/compat/observed_refstd_text.lua; tests/compat/matrix_zlib.lua; tests/compat_net/libs.lua:5 | PC đạt (3 bài) | không | TEST-PASS |  |
| `require('zlib').crc32` | có | có | có | Lua/compat/std_libs.c:51 | tests/compat/observed_refstd_text.lua; tests/compat/matrix_zlib.lua; tests/compat/std_new.lua:11; tests/compat_net/libs.lua:5 | PC đạt (4 bài) | không | TEST-PASS |  |
| `require('zlib').deflate` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_zlib.lua; tests/compat/std_new.lua:11; tests/compat_net/libs.lua:5; tests/device/net_check.lua:40 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('zlib').inflate` | có | có | có | Lua/compat/std_libs.c | tests/compat/matrix_zlib.lua; tests/compat/std_new.lua:11; tests/compat_net/libs.lua:5; tests/device/net_check.lua:40 | PC đạt (3 bài); bộ kiểm iPhone đạt | không | TEST-PASS |  |
| `require('zlib').version` | có | có | có | Lua/compat/std_libs.c | tests/compat/observed_refstd_text.lua; tests/compat/matrix_zlib.lua; tests/compat_net/matrix_libs.lua | PC đạt (3 bài) | không | TEST-PASS |  |

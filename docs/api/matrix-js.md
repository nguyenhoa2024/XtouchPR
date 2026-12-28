<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Môi trường JavaScript (jscore)

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## js

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `AbortController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:119 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortController.prototype.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:171 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:113 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.any` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:49 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.prototype._abort` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `AbortSignal.prototype.addEventListener` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_ws.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.prototype.dispatchEvent` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:56 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.prototype.removeEventListener` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:56 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.prototype.throwIfAborted` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:114 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `AbortSignal.timeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob.prototype.arrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:46 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob.prototype.bytes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:119 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob.prototype.slice` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1044 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob.prototype.stream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:47 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Blob.prototype.text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:49 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.alloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.allocUnsafe` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:136 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.byteLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:140 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.compare` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:142 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.concat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1094 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.from` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:484 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.isBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.compare` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:142 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.copy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:442 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.equals` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:159 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.fill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.includes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.indexOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:998 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.lastIndexOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:151 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readDoubleBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readDoubleLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readFloatBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readFloatLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUint16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUint16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUint32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUint32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.readUint8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.slice` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1044 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.subarray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:60 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.swap16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.swap32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.swap64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:371 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeDoubleBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeDoubleLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeFloatBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeFloatLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:68 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:68 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUint16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUint16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUint32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUint32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Buffer.prototype.writeUint8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.bool` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.getInstanceBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.instantiate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.pointer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.ptrAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.setupStruct` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.sizeOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.string` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.struct` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.union` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `BunboxStructLite.view` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ByteLengthQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ByteLengthQueuingStrategy.prototype.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CDefParser.SyntaxError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CDefParser.SyntaxError.buildMessage` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `CDefParser.SyntaxError.prototype.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CDefParser.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Canvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CanvasGradient` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CanvasPattern` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CanvasRenderingContext2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CountQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CountQueuingStrategy.prototype.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CryptoKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:229 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `CryptoKey.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `DOMException` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:115 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `DecompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Duplex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `EventEmitter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `File` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:49 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:19 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype._contentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype._encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype._getContentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype._toMultipartBody` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.getAll` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `FormData.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype._toObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.getSetCookie` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Headers.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `NSLog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `PassThrough` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Path2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Readable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableByteStreamController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ReadableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:20 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStream.prototype._callPullIfNeeded` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStream.prototype._cancelSteps` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ReadableStream.prototype._close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ReadableStream.prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStream.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:156 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStream.prototype.getReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:22 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamBYOBReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:162 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamBYOBRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ReadableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `ReadableStreamDefaultController.prototype.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultController.prototype.enqueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:20 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultController.prototype.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:161 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultReader.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:156 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultReader.prototype.read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `ReadableStreamDefaultReader.prototype.releaseLock` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Request.prototype.clone` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:59 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Response` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Response.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Response.json` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Response.prototype.clone` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:59 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Response.redirect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextDecoder.prototype.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextDecoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextEncoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextEncoder.prototype.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextEncoder.prototype.encodeInto` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TextEncoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Transform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TransformStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `TransformStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `URL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:161 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.canParse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:203 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.createObjectURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.prototype._updateSearchFromParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:5 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URL.revokeObjectURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype._parseString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype._resetFromString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:8 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype._syncToURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.getAll` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.sort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:228 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `URLSearchParams.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WebSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WebSocket.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WebSocketServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `Writable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStream.prototype._advanceQueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStream.prototype._enqueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStream.prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStream.prototype.getWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `WritableStreamDefaultWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:165 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStreamDefaultWriter.prototype.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStreamDefaultWriter.prototype.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStreamDefaultWriter.prototype.releaseLock` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `WritableStreamDefaultWriter.prototype.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:371 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `XMLHttpRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:75 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `XMLHttpRequest.getDefaultCookieJar` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:19 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `XMLHttpRequest.setDefaultCookieJar` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:62 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__base64ToUint8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__canvas_create_path2d` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_deregister_all_fonts` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_register_font` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_set_image_src` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_create_proxy_object` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:79 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_eval_with_source` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:114 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_buffer_ctor` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.CFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.CString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.fromHiLo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:113 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.add` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/ffi/jscore.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.and` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.cmp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.eq` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:5 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.gt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.lt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.mul` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.neg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.not` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:81 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.or` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.shl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.shr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.sub` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1085 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toBigInt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toHex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.xor` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_bun_ffi.JSCallback` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi._gc` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.allocArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.dlopen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:16 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.dlopenEx` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.dlsym` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.errno` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:46 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.free` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.freeArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.linkSymbols` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.malloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.memcpy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.memset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.ptr64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:11 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.intptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.read.uint64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.toArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.toArrayBufferCopy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.toBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:474 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.wrapId` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.write.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.intptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_bun_ffi.write.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_child_process.ChildProcess` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:392 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.exec` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:357 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.execFileSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:336 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.execSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:329 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.spawn` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:370 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.spawnSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:340 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.Hash` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.Hmac` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.checkPrime` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.cipher` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.createHash` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:27 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.createHmac` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:41 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.decryptPrivateKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhComputeSecret` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhCreate` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhDestroy` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGenerateKeys` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGetGenerator` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGetPrime` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGetPrivateKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGetPublicKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhGetVerifyError` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhSetPrivateKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.dhSetPublicKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.digest` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:29 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecConvertKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecdhComputeSecret` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecdhGenerateKeys` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.generateKeyPairSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:199 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.generatePrime` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getCiphers` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getHashes` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getKeyType` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.hkdf` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:93 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.hmac` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.jwkToPem` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.pbkdf2` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:79 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.pemToJwk` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.privateDecrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.privateEncrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.publicDecrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.publicEncrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomBytes` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomInt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:55 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomUUID` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:54 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.scrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:86 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.sign` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.timingSafeEqual` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:69 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.verify` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x25519ComputeSecret` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509CheckEmail` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509CheckHost` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509CheckIP` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509CheckIssued` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509CheckPrivateKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509Free` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetFingerprint` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetInfoAccess` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetIssuer` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetKeyUsage` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetPem` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetPublicKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetRaw` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetSerialNumber` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetSubject` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetSubjectAltName` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetValidFrom` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509GetValidTo` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509IsCA` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509Parse` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.x509Verify` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_dns.Resolver` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:156 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.Resolver.prototype.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns._resolve4WithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_dns._resolve6WithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_dns._resolveWithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_dns._reverseWithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_dns.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.isIPv4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.isIPv6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.lookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.lookupService` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.Resolver` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.lookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.lookupService` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.promises.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_dns.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.FSWatcher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_fs.FileHandle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_fs.ReadStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_fs.WriteStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_fs.access` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.accessSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:221 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.appendFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:15 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.appendFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:219 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.chmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.chmodSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.chown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:33 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.chownSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.closeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:13 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.copyFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.copyFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.cp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:114 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.cpSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:237 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.createReadStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.createWriteStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:141 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.exists` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.existsSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fdatasync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fdatasyncSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fstatSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fsync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.fsyncSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.ftruncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.ftruncateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lchmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lchmodSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:96 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lchown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lchownSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.link` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:62 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.linkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:233 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:66 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lstatSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:221 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lutimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:91 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.lutimesSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.mkdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.mkdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.mkdtemp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.mkdtempSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:236 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.open` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.openSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.opendir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:107 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.opendirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:240 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.access` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.appendFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:15 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.chmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.chown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:33 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.copyFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.lchmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.lchown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.link` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:62 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.lstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:66 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.lutimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:91 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.mkdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.mkdtemp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.open` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.readFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:241 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.readdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:100 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.readlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:56 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.realpath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.rename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:73 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.rm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.rmdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:131 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.stat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:168 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.symlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.truncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.unlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:117 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.utimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:85 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.promises.writeFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:13 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:241 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:8 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:100 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:56 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.readlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:233 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.realpath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:70 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.realpathSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.rename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:73 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.renameSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.rm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.rmSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.rmdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:131 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.rmdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:236 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.stat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:168 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.statSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.symlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.symlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:12 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.truncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.truncateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.unlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:117 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.unlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.utimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:85 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.utimesSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.watch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:49 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:371 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.writeFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:13 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.writeFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_fs.writeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.ClientRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_http.IncomingMessage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_http.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.ServerResponse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_http.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:36 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.validateHeaderName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http.validateHeaderValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http_server.IncomingMessage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_http_server.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_http_server.ServerResponse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `__jsc_native_http_server.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_key.down` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_key.up` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_log` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_net.BlockList` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.isBlockList` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:123 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.addAddress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.addRange` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.addSubnet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.check` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.fromJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsgap.lua:11 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.BlockList.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.Socket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.SocketAddress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.SocketAddress.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.connect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:73 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.createConnection` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:124 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.isIPv4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_net.isIPv6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.availableParallelism` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.cpus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.freemem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.hostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.loadavg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.machine` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:185 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.networkInterfaces` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:31 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.release` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1119 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.totalmem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.userInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_os.version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.basename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:22 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.dirname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.extname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.isAbsolute` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:20 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.join` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.normalize` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.relative` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:33 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_path.toNamespacedPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.toASCII` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:121 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.toUnicode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:121 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.ucs2.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_punycode.ucs2.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_screen.captureCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_screen.captureCanvasSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_screen.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_set_unhandled_rejection_callback` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_sys.MGCopyAnswer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.cfversion` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.ctlbyname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.log` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:2 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.mgcopyanswer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.msleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.mtime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.port` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.toast` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_sys.xtversion` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__jsc_native_touch.down` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.move` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.sendMulti` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.setAccuracy` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.setMode` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.up` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.decrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:241 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.deriveBits` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:250 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.digest` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:29 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.encrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:241 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.exportKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:235 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.generateKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:216 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.getKeyInfo` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.importKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:234 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.releaseKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.sign` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.verify` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliCompressAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliCompressSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliDecompressAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliDecompressSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.closeStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.crc32` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.createStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateRawAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateRawSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:283 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:280 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.finishStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.getBytesWritten` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gunzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gunzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:287 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:284 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateRawAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateRawSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:286 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:285 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.isStreamFinished` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.paramsStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.processStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.resetStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.unzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.unzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:288 | đọc mã bài kiểm: có gọi | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__node_internal.defineErrorCode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:20 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__node_internal.errInvalidArgType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__node_internal.errMissingArgs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__node_internal.errOutOfRange` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__node_internal.isThenable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:108 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__node_internal.received` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:108 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__typedArrayToBase64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `__xxt_ffi_shared.platformUtils.getPtrSize` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.proxyUtils.makeIndexProxy` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.proxyUtils.ownKeysWithNumericIndexes` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.proxyUtils.parseIndex` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.alignTo` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.calculateFieldSize` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.calculateStructLayout` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.calculateStructLayoutFromDesc` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.getFieldAlignment` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.getOwnKeysInOrder` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__xxt_ffi_shared.structLayout.isPointerField` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `_arrayLikeToArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_asyncToGenerator` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_createClass` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_createForOfIteratorHelperLoose` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:111 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_defineProperties` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:111 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_extends` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_readOnlyError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_regenerator` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_regeneratorDefine2` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:78 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_toPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_toPropertyKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `_unsupportedIterableToArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `alert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:209 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.AssertionError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.AssertionError.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.AssertionError.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.deepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.deepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.doesNotMatch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.doesNotReject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:153 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.doesNotThrow` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.equal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.fail` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:123 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.ifError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.match` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1143 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.notDeepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.notDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.notEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.notStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.ok` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.rejects` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:148 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `assert.strict.AssertionError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.deepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.deepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.doesNotMatch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.doesNotReject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:153 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.doesNotThrow` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.equal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.fail` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:123 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.ifError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.match` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1143 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.notDeepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:57 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.notDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.notEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.notStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.ok` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.rejects` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:148 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.strict` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `assert.strict.strictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strict.throws` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.strictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `assert.throws` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `asyncGeneratorStep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `atob` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:82 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `btoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:82 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.CFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.CString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.FFI_Int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `bun_ffi.JSCallback` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi._cleanup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.abi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:13 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.addressof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.alignof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.allocArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:15 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.cast` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.cdef` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.copy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:442 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.dlopen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:16 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.dlsym` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.errno` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:46 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.fill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:42 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.free` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.freeArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.gc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.istype` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:16 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.linkSymbols` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.malloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.memcpy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.memset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.new` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:426 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.offsetof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.ptr64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:11 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.sizeof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.string` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:52 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.toArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.toArrayBufferCopy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.toBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:474 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.tonumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:14 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `bun_ffi.typeof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:31 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `clearImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `clearInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `clearTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:87 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `confirm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `console.assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.count` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:22 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.countReset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:22 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.debug` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.dir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.dirxml` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.group` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.groupCollapsed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.groupEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.log` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:2 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.profile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.profileEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.record` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `console.recordEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `console.screenshot` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `console.table` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.takeHeapSnapshot` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `console.time` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.timeEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.timeLog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.timeStamp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.trace` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `console.warn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `createCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `createImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `deregisterAllFonts` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `dofile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:13 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.EventEmitter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.getEventListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:104 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.getMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.listenerCount` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.once` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:149 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `events.setMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:103 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `fetch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `loadCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:896 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `loadImage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `mSleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:143 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `mSleepSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:143 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `module assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `module form-data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `module node:form-data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `msleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `nextTick` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:139 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.put` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queueClear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queueCountValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePop` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePopBack` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePopFront` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePopValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePush` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePushBack` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queuePushFront` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.queueRead` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `procDict.run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_dict_run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proc_get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:409 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_put` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:409 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_count_value` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_pop` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_pop_back` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_pop_front` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_pop_value` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_push` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_push_back` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_push_front` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `proc_queue_read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `process.chdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `process.cwd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `process.exit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `process.hrtime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `process.nextTick` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:139 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `process.uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `prompt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `querystring.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `querystring.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `querystring.escape` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:116 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `querystring.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `querystring.stringify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `querystring.unescape` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:116 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `queueMicrotask` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:106 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `registerFont` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).allProcs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).all_procs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).bidForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).bid_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).bundlePath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).bundle_path` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).bundles` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).dataPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).data_path` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).entitlements` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).frontBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).frontPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).front_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).front_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).groupInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).group_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).iconData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).icon_data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).idfv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).infoForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).info_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).isRunning` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).is_running` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).kill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:372 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).launch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).localizedName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).localized_name` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).lsof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).nowPlayingBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).now_playing_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).openUrl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).open_url` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).pidForBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).pid_for_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).pluginInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).plugin_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).popBanner` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).pop_banner` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).quit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).setBadge` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).set_badge` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).stateForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).state_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).teamId` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).team_id` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).usedMemory` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(app).used_memory` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(buffer).Buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:49 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).Canvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).CanvasGradient` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).CanvasPattern` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).CanvasRenderingContext2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).Image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).ImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).Path2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).createCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).createImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).deregisterAllFonts` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).loadImage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(canvas).registerFont` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).ChildProcess` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:392 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).exec` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:357 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).execFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:365 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).execFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:336 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).execSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:329 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).spawn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:370 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(child_process).spawnSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:340 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Cipher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Decipher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).DiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).ECDH` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).ECDH.convertKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsgap.lua:16 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Hash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Hmac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).KeyObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Sign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).Verify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).X509Certificate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).checkPrime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).checkPrimeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).cipher` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(crypto).createCipheriv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:98 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createDecipheriv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createDiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createECDH` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:217 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createHash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createHmac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:41 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createPrivateKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:144 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createPublicKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:146 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createSecretKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:48 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createSign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).createVerify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).dhDestroy` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(crypto).diffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:203 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generateKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:216 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generateKeyPair` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:211 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generateKeyPairSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:199 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generateKeySync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:213 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generatePrime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).generatePrimeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getCiphers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getCurves` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getDiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getFips` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:223 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getHashes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).getRandomValues` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:66 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).hash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).hkdf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).hkdfSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).pbkdf2` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:79 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).pbkdf2Sync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:72 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).privateDecrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).privateEncrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).publicDecrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).publicEncrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).randomBytes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).randomFill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).randomFillSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:60 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).randomInt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).randomUUID` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:54 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).scrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:86 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).scryptSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:80 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).setFips` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).sign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).timingSafeEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:69 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).verify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(crypto).x509Free` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(device).airplaneModeOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).airplaneModeOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).airplane_mode_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).airplane_mode_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).assistiveTouchOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).assistiveTouchOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).assistive_touch_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).assistive_touch_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).auto_brightness_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).auto_brightness_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).batteryLevel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).batteryState` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).battery_level` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).battery_state` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetoothMac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetoothOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetoothOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetooth_mac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetooth_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).bluetooth_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).brightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).changeResolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).change_resolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).chipid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).dataOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).dataOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).data_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).data_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).disconnectWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).disconnect_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).doublePressHome` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).double_press_home` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).ecid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).forgetWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).forget_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).frontOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).front_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).getBrightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).getVolume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).homeDoubleTap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).homeTap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).home_double_tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).home_tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).ifaddrs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).imei` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isAirplaneModeOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isAssistiveTouchOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isAutoBrightnessEnabled` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isBluetoothOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isDataOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isMuteOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isOrientationLocked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isReduceMotionOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isReduceMotionSlideOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isScreenLocked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isVpnOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).isWifiOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_airplane_mode_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_assistive_touch_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_auto_brightness_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_bluetooth_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_data_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_mute_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_orien_locked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_reduce_motion_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_reduce_motion_slide_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_screen_locked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_vpn_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).is_wifi_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).joinWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).join_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).listScannedWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).list_scanned_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).lockOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).lockScreen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).lock_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).lock_screen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).muteOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).muteOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).mute_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).mute_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).playSound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).play_sound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).pressHome` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).press_home` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduceMotionOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduceMotionOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduceMotionSlideOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduceMotionSlideOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduce_motion_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduce_motion_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduce_motion_slide_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reduce_motion_slide_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).resetIdle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).resetResolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reset_idle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).reset_resolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).scanWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).scan_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).serialNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).serial_number` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).setAutoBrightnessEnabled` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).setAutolockTime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).setBrightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).setName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).setVolume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).set_autolock_time` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).set_brightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).set_name` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).set_volume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).startJoinWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).startScanWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).start_join_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).start_scan_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).stopSound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).stop_sound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).udid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).unlockOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).unlockScreen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).unlock_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).unlock_screen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vibrate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).volume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpnOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpnOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpnStatus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpn_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpn_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).vpn_status` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifiInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifiMac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifiOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifiOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifiOperationInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifi_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifi_mac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifi_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifi_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(device).wifi_operation_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(dgram).Socket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(dgram).createSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:67 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._ensureStarted` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._generateBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._getContentDisposition` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:86 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._getContentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._lastBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:71 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._lengthRetriever` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._multiPartHeader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:72 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._pumpQueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._pumpStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype._trackLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(form-data).prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.getBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:68 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.getBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.getHeaders` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.getLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.getLengthSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.hasKnownLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:22 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.pause` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.pipe` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:174 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.resume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.setBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.submit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:27 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(form-data).prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(https).createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(https).get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(https).request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:36 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(image).load_data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:486 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(image).load_file` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:393 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/http_lookup).getHostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:103 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/http_lookup).replaceHostInOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:105 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/http_lookup).replaceHostInUrl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:104 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/http_lookup).wrapRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:53 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/lookup).defaultLookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(internal/lookup).isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/lookup).resolveHost` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:33 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/lookup).wrapConnect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:54 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/lookup).wrapSend` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(internal/net_utils).badPort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).copyOwn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:100 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).invalidArgType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).makeRangeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).makeTypeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).missingArgs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).normalizeFamily` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).normalizePort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:98 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).setErrorCode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).typeName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:97 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(internal/net_utils).validateFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:101 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(key).down` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(key).press` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:396 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(key).up` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(module).createRequire` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(module).isBuiltin` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:188 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(module).wrap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).arch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).availableParallelism` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).cpus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).endianness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).freemem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).getPriority` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).homedir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).hostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).loadavg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).machine` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:185 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).networkInterfaces` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:31 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).platform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).release` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1119 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).setPriority` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).tmpdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).totalmem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).userInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(os).version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).dump` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).types` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:371 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).writeItems` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(pasteboard).write_items` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).dataConvert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).dataConvertSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).dump` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).dumpSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).loadSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).readSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:371 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(plist).writeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).captureCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).captureCanvasSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).find_color` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:430 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).find_image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:458 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).init` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).init_home_on_bottom` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).init_home_on_left` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).init_home_on_right` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).init_home_on_top` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).is_color` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:434 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).is_colors` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:436 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).keep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).ocr_text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:460 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).orientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(screen).unkeep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Duplex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).PassThrough` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:93 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Readable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Readable.fromWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:40 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Readable.toWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:38 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Stream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream).Stream.getEventListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:104 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Stream.listenerCount` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Stream.once` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:149 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Stream.setMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:103 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Transform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Writable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).Writable.toWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:38 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).addAbortSignal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:119 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).destroy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:82 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).finished` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:113 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).getDefaultHighWaterMark` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:132 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).isDestroyed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).isDisturbed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).isErrored` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).isReadable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).isWritable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:37 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).pipeline` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).promises.finished` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:113 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).promises.pipeline` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream).setDefaultHighWaterMark` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:38 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).ByteLengthQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).CompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).CountQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).DecompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).ReadableByteStreamController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream/web).ReadableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:20 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).ReadableStreamBYOBReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:162 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).ReadableStreamBYOBRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream/web).ReadableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream/web).ReadableStreamDefaultReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:161 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).TextDecoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).TextEncoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).TransformStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).TransformStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream/web).WritableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:24 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(stream/web).WritableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(stream/web).WritableStreamDefaultWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:165 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(string_decoder).StringDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:117 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).clearImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).clearInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).clearTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:87 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(timers).setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:374 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(tls).Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(tls).TLSSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `require(tls).connect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:73 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(tls).createSecureContext` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:64 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(tls).createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:26 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(tls).getCiphers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).down` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).move` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).sendMulti` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).setAccuracy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).setMode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(touch).up` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).BrotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).BrotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).Deflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).DeflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).Gunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).Gzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).Inflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).InflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).Unzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).brotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).brotliCompressSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).brotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).brotliDecompressSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).crc32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createBrotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createBrotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createDeflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createDeflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createGunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createGzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createInflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createInflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).createUnzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).deflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:318 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).deflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).deflateRawSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:283 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).deflateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:280 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).gunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:319 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).gunzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:287 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).gzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:319 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).gzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:284 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).inflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:320 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).inflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:322 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).inflateRawSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:286 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).inflateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:285 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).unzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:321 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require(zlib).unzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:288 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._getEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._isPreloaded` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._popEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._pushEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require._setMain` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.getBaseDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:462 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.isBuiltin` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:188 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.preload` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:85 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.register` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.resolve.paths` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:462 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `require.setBaseDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:80 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:374 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `timers.promises.scheduler.wait` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:54 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `timers.promises.scheduler.yield` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:115 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `timers.promises.setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `timers.promises.setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `timers.promises.setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:374 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.URL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:161 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.URLSearchParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.Url` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.Url.prototype.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.Url.prototype.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.Url.prototype.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.Url.prototype.resolveObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:212 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.domainToASCII` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.domainToUnicode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.fileURLToPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.fileURLToPathBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.pathToFileURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.resolveObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:212 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `url.urlToHttpOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.TextDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.TextEncoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.callbackify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:71 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.createProxyObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:21 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.debuglog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:73 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.deprecate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:18 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:3 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.formatWithOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:15 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.inherits` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:127 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.inspect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:46 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:416 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isBoolean` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isDate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:65 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:75 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isNull` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isNullOrUndefined` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isRegExp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isSymbol` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.isUndefined` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.promisify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:368 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isArrayBufferView` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isAsyncFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isBigInt64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isBigUint64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isBooleanObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isBoxedPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isDataView` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isDate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:75 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isFloat32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isFloat64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isGeneratorFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isGeneratorObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isInt16Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isInt32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isInt8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isMap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isNativeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isNumberObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isPromise` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isRegExp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isSet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isStringObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isSymbol` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isTypedArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isUint16Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isUint32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isUint8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isUint8ClampedArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isWeakMap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |
| `util.types.isWeakSet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:10 | đọc mã bài kiểm: có gọi | không | TEST-PASS |  |

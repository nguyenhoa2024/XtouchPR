<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Môi trường JavaScript (jscore)

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## js

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `AbortController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:119 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortController.prototype.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:171 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:113 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.any` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:49 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.prototype._abort` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `AbortSignal.prototype.addEventListener` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_ws.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.prototype.dispatchEvent` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:56 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.prototype.removeEventListener` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:56 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.prototype.throwIfAborted` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:114 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `AbortSignal.timeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob.prototype.arrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:46 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob.prototype.bytes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:119 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob.prototype.slice` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob.prototype.stream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:47 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Blob.prototype.text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:49 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.alloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.allocUnsafe` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:136 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.byteLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:140 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.compare` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:142 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.concat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.from` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.isBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.compare` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:142 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.copy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:442 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.equals` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:159 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.fill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.includes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.indexOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.lastIndexOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:151 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readDoubleBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readDoubleLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readFloatBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readFloatLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUint16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUint16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUint32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUint32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.readUint8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:167 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.slice` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.subarray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:60 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.swap16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.swap32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.swap64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:165 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeDoubleBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeDoubleLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeFloatBE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeFloatLE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUInt16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:24 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUInt16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUInt32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:68 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUInt32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUInt8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUint16BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUint16LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUint32BE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUint32LE` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Buffer.prototype.writeUint8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.bool` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.getInstanceBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.instantiate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.pointer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.ptrAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.setupStruct` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.sizeOf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.string` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.struct` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.union` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `BunboxStructLite.view` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ByteLengthQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ByteLengthQueuingStrategy.prototype.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CDefParser.SyntaxError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CDefParser.SyntaxError.buildMessage` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `CDefParser.SyntaxError.prototype.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CDefParser.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Canvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CanvasGradient` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CanvasPattern` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CanvasRenderingContext2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CountQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CountQueuingStrategy.prototype.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CryptoKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:229 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `CryptoKey.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `DOMException` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:115 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `DecompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Duplex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `EventEmitter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `File` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:49 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype._contentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype._encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype._getContentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype._toMultipartBody` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.getAll` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `FormData.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype._toObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.getSetCookie` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Headers.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `NSLog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `PassThrough` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Path2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Readable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableByteStreamController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype._callPullIfNeeded` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype._cancelSteps` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype._close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStream.prototype.getReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamBYOBReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:162 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamBYOBRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultController.prototype.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultController.prototype.enqueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultController.prototype.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:161 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultReader.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultReader.prototype.read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `ReadableStreamDefaultReader.prototype.releaseLock` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Request.prototype.clone` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:59 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Response` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Response.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Response.json` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Response.prototype.clone` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:59 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Response.redirect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextDecoder.prototype.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextDecoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextEncoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextEncoder.prototype.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextEncoder.prototype.encodeInto` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TextEncoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Transform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TransformStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `TransformStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:161 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.canParse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:203 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.createObjectURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.prototype._updateSearchFromParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:5 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URL.revokeObjectURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype._parseString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype._resetFromString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:8 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype._syncToURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.delete` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.entries` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:197 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.forEach` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:948 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.getAll` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.has` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.keys` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.set` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:108 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.sort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:228 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `URLSearchParams.prototype.values` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1089 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WebSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WebSocket.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WebSocketServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `Writable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStream.prototype._advanceQueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStream.prototype._enqueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStream.prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStream.prototype.getWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:165 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultWriter.prototype.abort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultWriter.prototype.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultWriter.prototype.releaseLock` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `WritableStreamDefaultWriter.prototype.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `XMLHttpRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:75 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `XMLHttpRequest.getDefaultCookieJar` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `XMLHttpRequest.setDefaultCookieJar` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:62 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__base64ToUint8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__canvas_create_path2d` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_deregister_all_fonts` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_register_font` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__canvas_set_image_src` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_create_proxy_object` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:79 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_eval_with_source` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:114 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_buffer_ctor` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.CFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.CString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.fromHiLo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.add` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/ffi/jscore.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.and` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.cmp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.eq` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:5 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.gt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.lt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.mul` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.neg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.not` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:81 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.or` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.shl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.shr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.sub` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toBigInt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toHex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.FFI_Int64.prototype.xor` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.JSCallback` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi._gc` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.allocArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.dlopen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.dlopenEx` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.dlsym` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.errno` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:46 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.free` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.freeArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.linkSymbols` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.malloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.memcpy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.memset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.ptr64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:11 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.intptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.read.uint64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.toArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.toArrayBufferCopy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.toBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:474 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.wrapId` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_bun_ffi.write.f32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.f64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.i16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.i32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.i64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.i8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.intptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.u16` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.u32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.u64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_bun_ffi.write.u8` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_child_process.ChildProcess` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:392 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.exec` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:357 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.execFileSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:336 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.execSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:329 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.spawn` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:370 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_child_process.spawnSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:340 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.Hash` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.Hmac` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.checkPrime` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.cipher` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.createHash` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:27 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.createHmac` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:41 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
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
| `__jsc_native_crypto.digest` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:29 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecConvertKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecdhComputeSecret` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.ecdhGenerateKeys` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.generateKeyPairSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:199 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.generatePrime` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getCiphers` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getHashes` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.getKeyType` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.hkdf` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:93 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.hmac` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.jwkToPem` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.pbkdf2` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:79 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.pemToJwk` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.privateDecrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.privateEncrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.publicDecrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.publicEncrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomBytes` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomInt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:55 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.randomUUID` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:54 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.scrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:86 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.sign` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.timingSafeEqual` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:69 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_crypto.verify` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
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
| `__jsc_native_dns.Resolver` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.cancel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.Resolver.prototype.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns._resolve4WithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns._resolve6WithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns._resolveWithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns._reverseWithServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.isIPv4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.isIPv6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.lookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.lookupService` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.Resolver` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.getServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.lookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.lookupService` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.promises.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolve4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolve6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveAny` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:188 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveCaa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveCname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveMx` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveNaptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveNs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolvePtr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveSoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveSrv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.resolveTxt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.reverse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_dns.setServers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.FSWatcher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.FileHandle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.ReadStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.WriteStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.access` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.accessSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:221 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.appendFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:15 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.appendFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:219 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.chmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.chmodSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.chown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:33 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.chownSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.closeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:13 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.copyFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.copyFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.cp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:114 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.cpSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:237 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.createReadStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.createWriteStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:141 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.exists` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.existsSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fdatasync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fdatasyncSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fstatSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fsync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.fsyncSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.ftruncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.ftruncateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lchmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lchmodSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:96 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lchown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lchownSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.link` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:62 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.linkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:233 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:66 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lstatSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:221 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lutimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:91 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.lutimesSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.mkdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.mkdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.mkdtemp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.mkdtempSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:236 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.open` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.openSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:225 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.opendir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:107 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.opendirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:240 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.access` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.appendFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:15 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.chmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.chown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:33 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.copyFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.lchmod` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.lchown` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.link` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:62 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.lstat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:66 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.lutimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:91 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.mkdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.mkdtemp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.open` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.readFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.readdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:100 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.readlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:56 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.realpath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.rename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:73 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.rm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.rmdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:131 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.stat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:168 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.symlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.truncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.unlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:117 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.utimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:85 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.promises.writeFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:13 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:8 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:100 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:56 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.readlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:233 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.realpath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:70 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.realpathSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.rename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:73 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.renameSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.rm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.rmSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.rmdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:131 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.rmdirSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:236 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.stat` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:168 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.statSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.symlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.symlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.truncate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.truncateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.unlink` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:117 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.unlinkSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.utimes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:85 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.utimesSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.watch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:49 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.writeFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:13 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.writeFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_fs.writeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.ClientRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.IncomingMessage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.ServerResponse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.validateHeaderName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http.validateHeaderValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http_server.IncomingMessage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http_server.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http_server.ServerResponse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_http_server.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_key.down` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_key.up` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_log` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_net.BlockList` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.isBlockList` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:123 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.addAddress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.addRange` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.addSubnet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.check` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_names.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.fromJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsgap.lua:11 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.BlockList.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.Socket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.SocketAddress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:61 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.SocketAddress.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.connect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.createConnection` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:124 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.isIPv4` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_net.isIPv6` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.availableParallelism` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.cpus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.freemem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.hostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.loadavg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.machine` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:185 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.networkInterfaces` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:31 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.release` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1119 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.totalmem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.userInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_os.version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.basename` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:22 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.dirname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.extname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.isAbsolute` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.join` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.normalize` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.relative` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:33 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_path.toNamespacedPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.toASCII` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:121 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.toUnicode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:121 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.ucs2.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_punycode.ucs2.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_screen.captureCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_screen.captureCanvasSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_screen.size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_set_unhandled_rejection_callback` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_sys.MGCopyAnswer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.cfversion` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.ctlbyname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.log` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:2 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.mgcopyanswer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.msleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.mtime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.port` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.toast` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_sys.xtversion` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__jsc_native_touch.down` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.move` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.sendMulti` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.setAccuracy` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.setMode` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_touch.up` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.decrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:241 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.deriveBits` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:250 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.digest` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:29 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.encrypt` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:241 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.exportKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:235 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.generateKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:216 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.getKeyInfo` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.importKey` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:234 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.releaseKey` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.sign` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_webcrypto.verify` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliCompressAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliCompressSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliDecompressAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.brotliDecompressSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.closeStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.crc32` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.createStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateRawAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateRawSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:283 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.deflateSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:280 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.finishStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.getBytesWritten` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gunzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gunzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:287 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.gzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:284 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateRawAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateRawSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:286 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.inflateSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:285 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.isStreamFinished` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.paramsStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.processStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.resetStream` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.unzipAsync` | chưa ghi | có | — |  |  |  | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__jsc_native_zlib.unzipSync` | chưa ghi | có | — |  | tests/compat/jsmore_node.lua:288 | đọc mã bài kiểm | không | MISSING | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |
| `__node_internal.defineErrorCode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:20 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__node_internal.errInvalidArgType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__node_internal.errMissingArgs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__node_internal.errOutOfRange` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:109 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__node_internal.isThenable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:108 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__node_internal.received` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:108 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `__typedArrayToBase64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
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
| `_arrayLikeToArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_asyncToGenerator` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_createClass` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_createForOfIteratorHelperLoose` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:111 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_defineProperties` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:111 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_extends` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_readOnlyError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_regenerator` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_regeneratorDefine2` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:78 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_toPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_toPropertyKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `_unsupportedIterableToArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:110 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `alert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:209 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.AssertionError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.AssertionError.prototype.toJSON` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:127 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.AssertionError.prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.deepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.deepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.doesNotMatch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.doesNotReject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:153 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.doesNotThrow` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.equal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.fail` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:123 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.ifError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.match` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1143 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.notDeepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.notDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.notEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.notStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.ok` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.rejects` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:148 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.AssertionError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.deepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.deepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.doesNotMatch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.doesNotReject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:153 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.doesNotThrow` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.equal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.fail` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:123 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.ifError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.match` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1143 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.notDeepEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:57 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.notDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.notEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.notStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.ok` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.rejects` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsfs.lua:148 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.strict` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:34 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.strictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strict.throws` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.strictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `assert.throws` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:122 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `asyncGeneratorStep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `atob` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:82 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `btoa` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:82 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.CFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.CString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.FFI_Int64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.JSCallback` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi._cleanup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.abi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:13 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.addressof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.alignof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.allocArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:15 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.cast` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.cdef` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.copy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:442 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.dlopen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.dlsym` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.errno` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:46 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.fill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:42 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.free` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.freeArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.gc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.istype` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.linkSymbols` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.malloc` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.memcpy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.memset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.new` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:426 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.offsetof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.ptr` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.ptr64` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:11 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.sizeof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:63 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.string` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:52 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.toArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.toArrayBufferCopy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:51 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.toBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:474 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.tonumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `bun_ffi.typeof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:31 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `clearImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `clearInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `clearTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:87 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `confirm` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.count` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:22 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.countReset` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:22 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.debug` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.dir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.dirxml` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:4 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.group` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.groupCollapsed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.groupEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:24 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.log` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:2 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.profile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.profileEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.record` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.recordEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.screenshot` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.table` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.takeHeapSnapshot` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.time` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.timeEnd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.timeLog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.timeStamp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.trace` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `console.warn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `createCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `createImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `deregisterAllFonts` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `dofile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:13 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.EventEmitter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.getEventListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:104 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.getMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.listenerCount` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.once` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `events.setMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:103 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `fetch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `loadCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:896 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `loadImage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `mSleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:143 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `mSleepSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:143 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `module assert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `module form-data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `module node:form-data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `msleep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `nextTick` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:139 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.put` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queueClear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queueCountValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePop` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePopBack` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePopFront` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePopValue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePush` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePushBack` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queuePushFront` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.queueRead` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `procDict.run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_dict_run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `proc_get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:409 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_put` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:409 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_count_value` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_pop` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_pop_back` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_pop_front` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_pop_value` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_push` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:410 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_push_back` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_push_front` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `proc_queue_read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:77 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.chdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.cwd` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.exit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.hrtime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.nextTick` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:139 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `process.uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `prompt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.decode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.encode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.escape` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:116 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.stringify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:5 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `querystring.unescape` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:116 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `queueMicrotask` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:106 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `registerFont` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/js_origpath.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).allProcs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).all_procs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).bidForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).bid_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).bundlePath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).bundle_path` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).bundles` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).close` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).dataPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).data_path` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).entitlements` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).frontBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).frontPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).front_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).front_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).groupInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).group_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).iconData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).icon_data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).idfv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).infoForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).info_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).isRunning` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).is_running` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).kill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:372 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).launch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).localizedName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).localized_name` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).lsof` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).nowPlayingBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).now_playing_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).openUrl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).open_url` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).pidForBid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).pid_for_bid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).pluginInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).plugin_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).popBanner` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).pop_banner` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).quit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).run` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).setBadge` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).set_badge` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).stateForPid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).state_for_pid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).teamId` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).team_id` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).usedMemory` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(app).used_memory` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(buffer).Buffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:49 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).Canvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).CanvasGradient` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).CanvasPattern` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).CanvasRenderingContext2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).Image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).ImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).Path2D` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).createCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).createImageData` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).deregisterAllFonts` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).loadImage` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(canvas).registerFont` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:17 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).ChildProcess` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:392 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).exec` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:357 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).execFile` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:365 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).execFileSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:336 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).execSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:329 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).spawn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:370 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(child_process).spawnSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:340 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Cipher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Decipher` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).DiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).ECDH` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).ECDH.convertKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsgap.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Hash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Hmac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).KeyObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Sign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).Verify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).X509Certificate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).checkPrime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).checkPrimeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).cipher` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(crypto).createCipheriv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:98 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createDecipheriv` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createDiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createECDH` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:217 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createHash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createHmac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:41 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createPrivateKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:144 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createPublicKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:146 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createSecretKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:48 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createSign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).createVerify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).dhDestroy` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(crypto).diffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:203 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generateKey` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:216 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generateKeyPair` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:211 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generateKeyPairSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:199 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generateKeySync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:213 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generatePrime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).generatePrimeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getCiphers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getCurves` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getDiffieHellman` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getFips` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:223 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getHashes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).getRandomValues` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:66 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).hash` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).hkdf` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).hkdfSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).pbkdf2` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:79 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).pbkdf2Sync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:72 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).privateDecrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).privateEncrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).publicDecrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:196 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).publicEncrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:193 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).randomBytes` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).randomFill` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).randomFillSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:60 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).randomInt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).randomUUID` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:54 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).scrypt` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:86 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).scryptSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:80 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).setFips` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:387 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).sign` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:175 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).timingSafeEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:69 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).verify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:177 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(crypto).x509Free` | chưa ghi | có | — |  |  |  | không | MISSING | chưa có tên này trong runtime của XtouchPR 0.49 |
| `require(device).airplaneModeOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).airplaneModeOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).airplane_mode_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).airplane_mode_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).assistiveTouchOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).assistiveTouchOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).assistive_touch_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).assistive_touch_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).auto_brightness_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).auto_brightness_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).batteryLevel` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).batteryState` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).battery_level` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).battery_state` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetoothMac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetoothOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetoothOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetooth_mac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetooth_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).bluetooth_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).brightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).changeResolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).change_resolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).chipid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).dataOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).dataOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).data_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).data_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).disconnectWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).disconnect_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).doublePressHome` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).double_press_home` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).ecid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).forgetWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).forget_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).frontOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).front_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).getBrightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).getVolume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).homeDoubleTap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).homeTap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).home_double_tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).home_tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).ifaddrs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).imei` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isAirplaneModeOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isAssistiveTouchOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isAutoBrightnessEnabled` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isBluetoothOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isDataOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isMuteOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isOrientationLocked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isReduceMotionOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isReduceMotionSlideOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isScreenLocked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isVpnOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).isWifiOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_airplane_mode_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_assistive_touch_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_auto_brightness_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_bluetooth_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_data_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_mute_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_orien_locked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_reduce_motion_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_reduce_motion_slide_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_screen_locked` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_vpn_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).is_wifi_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).joinWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).join_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).listScannedWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).list_scanned_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).lockOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).lockScreen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).lock_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).lock_screen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).muteOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).muteOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).mute_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).mute_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).playSound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).play_sound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).pressHome` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).press_home` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduceMotionOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduceMotionOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduceMotionSlideOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduceMotionSlideOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduce_motion_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduce_motion_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduce_motion_slide_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reduce_motion_slide_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).resetIdle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).resetResolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reset_idle` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).reset_resolution` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).scanWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).scan_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).serialNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).serial_number` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).setAutoBrightnessEnabled` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).setAutolockTime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).setBrightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).setName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).setVolume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).set_autolock_time` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).set_brightness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).set_name` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).set_volume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).startJoinWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).startScanWifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).start_join_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).start_scan_wifi` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).stopSound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).stop_sound` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).udid` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).unlockOrientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).unlockScreen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).unlock_orien` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).unlock_screen` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vibrate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).volume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpnOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpnOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpnStatus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpn_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpn_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).vpn_status` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifiInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifiMac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifiOff` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifiOn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifiOperationInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifi_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifi_mac` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifi_off` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifi_on` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(device).wifi_operation_info` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:400 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(dgram).Socket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(dgram).createSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._ensureStarted` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._error` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._generateBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:24 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._getContentDisposition` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:86 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._getContentType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:95 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._lastBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:71 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._lengthRetriever` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._multiPartHeader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:72 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._pumpQueue` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._pumpStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c |  |  | không | INCOMPLETE | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) |
| `require(form-data).prototype._read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype._trackLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.append` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.getBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:68 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.getBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.getHeaders` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.getLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.getLengthSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.hasKnownLength` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:22 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.pause` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.pipe` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:174 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.resume` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.setBoundary` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:423 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.submit` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_formdata.lua:27 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(form-data).prototype.toString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(https).createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(https).get` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:402 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(https).request` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:36 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(image).load_data` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:486 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(image).load_file` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:393 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/http_lookup).getHostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:103 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/http_lookup).replaceHostInOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:105 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/http_lookup).replaceHostInUrl` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:104 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/http_lookup).wrapRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:53 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/lookup).defaultLookup` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:28 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/lookup).isIP` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_net.lua:45 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/lookup).resolveHost` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:33 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/lookup).wrapConnect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:54 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/lookup).wrapSend` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:28 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).badPort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).copyOwn` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:100 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).invalidArgType` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).makeRangeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).makeTypeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).missingArgs` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).normalizeFamily` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).normalizePort` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:98 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).setErrorCode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:99 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).typeName` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:97 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(internal/net_utils).validateFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:101 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(key).down` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(key).press` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:396 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(key).up` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(module).createRequire` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(module).isBuiltin` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:188 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(module).wrap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).arch` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).availableParallelism` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).cpus` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).endianness` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).freemem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).getPriority` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).homedir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).hostname` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).loadavg` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).machine` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:185 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).networkInterfaces` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:31 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).platform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).release` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:1119 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).setPriority` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).tmpdir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).totalmem` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:29 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).type` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:399 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).uptime` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:90 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).userInfo` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(os).version` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:398 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).clear` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).dump` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).types` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).writeItems` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(pasteboard).write_items` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:401 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).dataConvert` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).dataConvertSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).dump` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).dumpSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).loadSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).read` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).readSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).write` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(plist).writeSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:397 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).captureCanvas` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).captureCanvasSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).find_color` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:430 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).find_image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:458 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).image` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).init` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).init_home_on_bottom` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).init_home_on_left` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).init_home_on_right` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).init_home_on_top` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).is_color` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:434 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).is_colors` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:436 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).keep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).ocr_text` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:460 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).orientation` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).size` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscanvas.lua:440 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(screen).unkeep` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:394 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Duplex` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).PassThrough` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:93 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Readable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Readable.fromWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:40 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Readable.toWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Stream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Stream.getEventListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:104 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Stream.listenerCount` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Stream.once` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Stream.setMaxListeners` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:103 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Transform` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Writable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).Writable.toWeb` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).addAbortSignal` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:119 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).destroy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).finished` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:113 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).getDefaultHighWaterMark` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:132 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).isDestroyed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).isDisturbed` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).isErrored` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).isReadable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:133 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).isWritable` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:37 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).pipeline` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).promises.finished` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:113 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).promises.pipeline` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_more_streams.lua:23 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream).setDefaultHighWaterMark` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:38 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ByteLengthQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).CompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).CountQueuingStrategy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:25 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).DecompressionStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:26 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableByteStreamController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:14 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableStreamBYOBReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:162 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableStreamBYOBRequest` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).ReadableStreamDefaultReader` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:161 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).TextDecoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).TextEncoderStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:30 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).TransformStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).TransformStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).WritableStream` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).WritableStreamDefaultController` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:12 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(stream/web).WritableStreamDefaultWriter` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:165 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(string_decoder).StringDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:117 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).clearImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).clearInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).clearTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:87 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(timers).setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).Server` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_jsown.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).TLSSocket` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:33 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).connect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:32 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).createSecureContext` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:64 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).createServer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:19 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(tls).getCiphers` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:94 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).down` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).move` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).sendMulti` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).setAccuracy` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).setMode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).tap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(touch).up` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:395 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).BrotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).BrotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).Deflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).DeflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).Gunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).Gzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).Inflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).InflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).Unzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).brotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).brotliCompressSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).brotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).brotliDecompressSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).crc32` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createBrotliCompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createBrotliDecompress` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createDeflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createDeflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createGunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createGzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createInflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createInflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).createUnzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).deflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:318 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).deflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:390 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).deflateRawSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:283 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).deflateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:280 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).gunzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:319 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).gunzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:287 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).gzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:319 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).gzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:284 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).inflate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:320 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).inflateRaw` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:322 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).inflateRawSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:286 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).inflateSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:285 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).unzip` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:321 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require(zlib).unzipSync` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:288 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._getEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._isPreloaded` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._load` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._popEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._pushEntryDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require._setMain` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:83 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.getBaseDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:462 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.isBuiltin` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsnode.lua:188 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.preload` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsproc.lua:85 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.register` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:55 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.resolve.paths` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:462 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `require.setBaseDir` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:80 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `timers.promises.scheduler.wait` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:54 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `timers.promises.scheduler.yield` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:115 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `timers.promises.setImmediate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:88 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `timers.promises.setInterval` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsrest.lua:44 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `timers.promises.setTimeout` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:16 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.URL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_http.lua:161 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.URLSearchParams` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_web.lua:67 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.Url` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.Url.prototype.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.Url.prototype.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.Url.prototype.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.Url.prototype.resolveObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:212 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.domainToASCII` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.domainToUnicode` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.fileURLToPath` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.fileURLToPathBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/observed_jsurl.lua:35 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.parse` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_xhr.lua:39 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.pathToFileURL` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.resolve` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.resolveObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:212 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `url.urlToHttpOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:204 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.TextDecoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.TextEncoder` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:76 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.callbackify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:71 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.createProxyObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:21 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.debuglog` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:73 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.deprecate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:18 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.format` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jscalls.lua:3 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.formatWithOptions` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:15 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.inherits` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnet_stream.lua:127 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.inspect` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:46 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:416 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isBoolean` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:50 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isDate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isDeepStrictEqual` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:65 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:75 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isNull` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isNullOrUndefined` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isNumber` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:7 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isRegExp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isString` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isSymbol` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.isUndefined` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.promisify` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsmore_node.lua:368 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isArrayBuffer` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isArrayBufferView` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isAsyncFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isBigInt64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isBigUint64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isBooleanObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isBoxedPrimitive` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isDataView` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isDate` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:75 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isFloat32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isFloat64Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isGeneratorFunction` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isGeneratorObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isInt16Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isInt32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isInt8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isMap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isNativeError` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isNumberObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isPromise` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isRegExp` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isSet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isStringObject` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isSymbol` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:6 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isTypedArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isUint16Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isUint32Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isUint8Array` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isUint8ClampedArray` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:9 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isWeakMap` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/jsnode_node.lua:74 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
| `util.types.isWeakSet` | chưa ghi | có | có | Lua/compat/jsnode, Lua/compat/ffi_js*.c | tests/compat/matrix_js.lua:10 | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |

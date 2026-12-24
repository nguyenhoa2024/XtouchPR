# onnxruntime.xcframework

| | |
|---|---|
| Library | ONNX Runtime 1.24.4, the version the original contains (MIT, `LICENSE`; notices of its parts: `Resources/onnxruntime-notices.txt`) |
| Package | `Microsoft.ML.OnnxRuntime` 1.24.4 from nuget.org, file `runtimes/ios/native/onnxruntime.xcframework.zip` |
| SHA-256 (nupkg) | `4b978d5065b85e7004b6c6f60ca494bd978fbe6836cbf0a0b52d82b61ab99638` |
| SHA-256 (`ios-arm64/onnxruntime.framework/onnxruntime`) | `52409a255ce5b9d0b80254aff2b17c80a9c371ee00846747968f174ceaa5f6bc` |

Changed: the parts for the simulator and Mac Catalyst are left out, `Info.plist` names the device part only. The library is static and unchanged; it asks for iOS 15.1.

# paddlelite.xcframework

| | |
|---|---|
| Library | Paddle Lite 2.14-rc (Apache-2.0, `LICENSE`) |
| Package | `inference_lite_lib.ios.armv8.with_extra.tiny_publish.tar.gz` of the release v2.14-rc at https://github.com/PaddlePaddle/Paddle-Lite/releases |
| SHA-256 (package) | `12674c869c0729d5ee932c2b0f6a8b01fd8d9056aa28df82561564fc727354eb` |
| SHA-256 (`ios-arm64/libpaddle_api_light_bundled.a`) | `6093ca34ec399c8757ae6fed029d2166ba0cec484a9082424454472d1e381481` |

Changed: only the five headers the bridge needs are here, and the `Info.plist` of the bundle is ours. The library is unchanged; its objects are LLVM bitcode, so the machine code comes from the linker of Xcode.

Why this release: its scores are those of the original on the same pictures where 2.10 to 2.12 differ in the fifth digit, and 2.10 writes past the end of a buffer for some widths of a line (19, 20, 27, 44, 49, 51, 55, 56).

## Models: `Resources/models/ppocr_ch`

PP-OCR mobile 2.0, slim, for simplified Chinese, English and digits (Apache-2.0), from https://paddleocr.bj.bcebos.com/dygraph_v2.0/lite/ (`ch_ppocr_mobile_v2.0_{det,rec,cls}_slim_opt.nb`); `dict.txt` is `ppocr/utils/ppocr_keys_v1.txt` of PaddleOCR 2.6,
`config.txt` has the settings of its example `deploy/lite`. A folder of the same name in `1ferver/models` comes first.

| File | SHA-256 |
|---|---|
| `det_opt.nb` | `0581b78e2b2cfb9e5514a6be16d7bbec0661a7b8f5b18ef9d4714bcc92dcb3f3` |
| `rec_opt.nb` | `bfe47674854c9f3de40fbb94000e42493db473de35592a9908f837847c0ab692` |
| `cls_opt.nb` | `00650d4a6ee840e8d49ca7e6fbcd469cee77b2cbb15706ccabd610a7811f1497` |
| `dict.txt` | `28b2362ad4ab2dc38769aa72feb535e3a9ddb3fd2a7585a05920e6393b1dc7f7` |

# onnxruntime.xcframework

| | |
|---|---|
| Library | ONNX Runtime 1.24.4, the version the original contains (MIT, `LICENSE`; notices of its parts: `Resources/onnxruntime-notices.txt`) |
| Package | `Microsoft.ML.OnnxRuntime` 1.24.4 from nuget.org, file `runtimes/ios/native/onnxruntime.xcframework.zip` |
| SHA-256 (nupkg) | `4b978d5065b85e7004b6c6f60ca494bd978fbe6836cbf0a0b52d82b61ab99638` |
| SHA-256 (`ios-arm64/onnxruntime.framework/onnxruntime`) | `52409a255ce5b9d0b80254aff2b17c80a9c371ee00846747968f174ceaa5f6bc` |

Changed: the parts for the simulator and Mac Catalyst are left out, `Info.plist` names the device part only. The library is static and unchanged; it asks for iOS 15.1.

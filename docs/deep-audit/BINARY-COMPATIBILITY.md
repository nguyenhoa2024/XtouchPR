# Binary compatibility · device-tested=0

The supplied reference path is absent here. [Prior static inventory](../DYLIB-INVENTORY.md)
records 14 native libraries including arm64 and some arm64e slices. No independent
Mach-O verification in this checkout.

|Reference component|Current boundary|Status|
|---|---|---|
|libxxtouch.so|Lua 5.4 C registration in AutoBridge.c with Swift @_cdecl hosts|I&T Linux subsets, I&U native|
|cv.so|CvBridge.mm and optional native OpenCV dependency|EV? compile/link|
|tess_ocr.so|Vision observations, different schemas and models|I&U|
|openssl.so|Selected Lua crypto functions, no general OpenSSL ABI|I&U AES, M generic binding|
|onnxruntime.so|No runtime dependency declared in either spec|M|

XtouchPR and MocWidget are separate build products. Matching CPU architecture
does not establish loader, symbol or Lua userdata compatibility. No third-party
reference modules were linked. Verify generated products against
[the build audit](BUILD-READINESS.md) before assigning native results.

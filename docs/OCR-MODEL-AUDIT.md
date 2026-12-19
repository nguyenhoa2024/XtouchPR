# OCR and model audit at 49720f3

Static read only, relative to 1ferver. All six files present and nonempty. Device-tested=0.

|Path|Bytes|Role and language|Dependency and version evidence|Integrity check|
|---|---:|---|---|---|
|models/ppocr_ch/det_opt.nb|892326|Text regions, Chinese pipeline|Likely Paddle Lite, v2.10-rc|02 00 prefix and version present|
|models/ppocr_ch/cls_opt.nb|438582|Orientation, Chinese pipeline|Likely Paddle Lite, v2.10-rc|02 00 prefix and version present|
|models/ppocr_ch/rec_opt.nb|2009694|Character recognition, Chinese pipeline|Likely Paddle Lite, v2.10-rc|02 00 prefix and version present|
|models/ppocr_ch/config.txt|155|Detector and classifier settings|Same pipeline, no version|UTF-8, seven lines including direction flag|
|models/ppocr_ch/dict.txt|26249|Recognition vocabulary including Han characters|Must match recognizer indices, no version|UTF-8, 6623 lines|
|tessdata/eng.traineddata|3112137|English only|Tesseract via bin/lib/image/tess_ocr.so, exact release unknown|13 directory entries, populated offsets increasing from 108 through 2050031 within file|

EV? for corruption beyond these checks and runtime compatibility. The embedded version is a producer clue. No trusted checksums or inference results. No other trained languages here. The separate bin/lib/onnxruntime.so would run compatible ONNX graphs for custom inference. Zero .onnx files in these two trees. Do not assign the .nb payloads to that runtime based on Lua wrapper names.

## XtouchPR

I&U for Apple Vision. iOS/AutoBridge.c routes screen.ocr and its screen.ocr_text alias through ensure_frame to moc_host_ocr in iOS/Automation.swift. Full frame, accurate mode, all reported languages with vi then en preferred (Vision defaults on discovery failure or empty list), first candidate per observation joined with newlines, UTF-8 bounded to 16383 bytes plus terminator. No explicit Lua language selector, guaranteed Chinese support, region argument or confidence output here. W for privileged full-screen acquisition. Recognition on available pixels is separate.

Keep Vision. The six inputs alone total 6,479,143 bytes (~6.48 MB or 6.18 MiB) before engines. Tesseract would offer explicit language packs, Paddle a configurable Chinese pipeline. Neither is needed for the current public OCR interface. YOLO, Paddle ONNX and ddddocr captcha workflows are outside scope. No model copies or duplicate packs.

On iOS 15 and a current device check supportedRecognitionLanguages() for the active request revision, then run known English, Vietnamese diacritic, mixed, blank and long fixtures. Record unsupported languages separately from capture failure. Validate real screen capture only with approved permissions.

# OCR replacement audit

I&U for Vision recognition, W for privileged screen capture, device-tested=0.
Static inspection of the local Moc checkout's .ai/mktouch/extracted/Payload/XXTExplorer.app
and [inventory](DYLIB-INVENTORY.md) found bin/lib/image/tess_ocr.so (4.6M)
and exactly one file in 1ferver/tessdata, **eng.traineddata** (3,112,137 bytes, English).
The pack establishes English data only. Other OCR engines are separate.

| Reference capability | Moc implementation | Compatibility and loss |
|---|---|---|
| Tesseract image recognition | AutoBridge.c screen.ocr() → ensure_frame → Automation.swift moc_host_ocr(RGBA,w,h,out,cap) | Vision accurate mode on the full frame. No tess_ocr module or direct Lua image argument. Original binding exports and defaults EV? |
| screen.ocr_text(rect) appears in a commented snippet index | screen.ocr_text aliases screen.ocr | Extra arguments ignored. A rectangle does not crop. Exact original screen.ocr signature and engine routing EV? |
| Text result suggested by snippet | One Lua string, top candidate per observation, newline joined, UTF-8 prefix ≤16,383 bytes | Empty string for no observations, Lua error on capture or recognition failure. No boxes, confidence or truncation flag. Original layout and error contract EV? |
| English trained model | English is covered by Vision via English locales such as en-US | Confirm en on each OS/request revision. No loading or pinning traineddata, no guarantee of matching segmentation or spelling. |

On iOS 15+ the host queries Apple's [supportedRecognitionLanguages()](https://developer.apple.com/documentation/vision/vnrecognizetextrequest/supportedrecognitionlanguages())
after selecting accurate mode. It preserves returned identifiers and orders Vietnamese, English, then remaining languages in device order. Empty results or query errors retain Vision defaults. Studio has its own selection policy.
This expands the old vi/en request. It does not establish that the reference bundled Vietnamese or that all scripts can be recognized simultaneously. No Lua language override.

No paired timing exists. Omitting about 7.6M of bundled files says nothing about latency or peak RAM.
Measure language discovery and recognition together per [benchmark plan](BENCHMARK-PLAN.md).

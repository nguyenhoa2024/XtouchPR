# Text recognition: which engine reads

State since work/tess. The older audit is below; where it says that Tesseract was replaced by Vision it is out of date.

| Call | Engine |
|---|---|
| `ocr_text()`, engine "apple" / "vision", `lang` = a name of Vision ("en-US", "zh-Hans"), a table of languages | Apple Vision |
| `ocr_text("eng")`, `{}`, engine "tesseract" or unknown, `img:tess_ocr(...)`, `require("image.tess_ocr")` | Tesseract 3.02.02 |
| engine "paddle", `img:paddle_ocr()`, `require("image.cv").paddle_ocr` / `new_paddle_ocr` | PP-OCR mobile 2.0 in Paddle Lite 2.14-rc; `lang` is a folder in `1ferver/models` (`ppocr_ch`), see [PADDLE-OCR.md](PADDLE-OCR.md) |
| `lang` without a file in tessdata, engine not named, known to Vision (chi_sim, jpn, kor, fra ...); Vietnamese in every case | Vision, with a line in the log |
| any other language without a file | error, words of the original |

**Language files.** `<data_path or /var/mobile/Media/1ferver>/tessdata/<lang>.traineddata` is read first, so own files for digits or game fonts work, and an own `eng.traineddata` wins. Without `data_path` a missing `eng` comes from
the application (XtouchPR.app/tessdata, 2.0 MB: the English data of 3.01 without the unused "cube" parts). Files of the 3.x series, and those of 4.x that still contain the old data (repository `tessdata`, not `tessdata_fast` / `_best`).

**Pieces.** Lua/compat/image.lua (choice, options, messages), Lua/compat/image.c (`tess`), iOS/TessBridge.h, third_party/tesseract/port/bridge.cpp, third_party/tesseract, third_party/leptonica, target MocTesseract in project.yml.

**Memory and Stop.** The recognizer of the last language stays for the next call (4 MB for English, 80 MB for Chinese) and is given back 20 s after the last script or when iOS reports low memory (iOS/VisionMemory.swift). Stop is
looked at before every word, inside of long words and paths; the longest part without a look is finding the lines: 5 to 35 ms on normal pictures, 0.35 s on a 750 x 1334 pattern made to be bad (PC).

**Speed (PC, one core).** A line of 43 characters 59 ms, a line of digits with white_list 12 ms, a whole screen of 750 x 1334 with 162 letters 258 ms. The original on an iPhone 6s: 39 ms for a line of 30 characters, 466 ms for that screen.

**Size.** At most 2.2 MB of program code for arm64 (measured on macOS objects without removing unused functions) and 2.0 MB of data; packed at most 1.1 and 0.8 MB.

**Tests.** `bash tests/tess/run.sh` (recorded answers of the original, damaged files, Stop, places on the screen), `tests/tess/darwin.sh` (compiles for arm64 iOS), `tests/device/image_check.lua` (exact answers on the phone).
With address checks: 6,000 damaged language files, every one either usable or refused; 5,000 odd pictures (noise, patterns, dirty pieces of real ones), no fault, no leak.

---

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

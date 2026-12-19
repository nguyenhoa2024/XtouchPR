# OCR compatibility · I&U · device-tested=0

Automation.swift shares an accurate Vision request between screen.ocr() (newline text)
and screen.ocr_detail([EXIF orientation 1..8], default 1). The latter returns a Lua array.
Each row contains text, confidence, language, x/y/w/h in outward-rounded pixels and
normalized={x,y,w,h}. Both use the upright top-left origin. Orientations 5–8 swap dimensions.
NaturalLanguage estimates language from each string (und if unknown). Short strings can
be ambiguous. Vision does not supply this as per-row model metadata.

|Dimension|Reference and gap|
|---|---|
|Language and Unicode|[Inventory](../OCR-MODEL-AUDIT.md) identifies English Tesseract traineddata and separate Chinese models. Vision queries supported tags, prioritizes vi/en where available and returns Unicode via UTF-8 JSON. No traineddata loading.|
|ROI|Tesseract rectangle selection has no argument here. Both calls process the current app frame.|
|Geometry and confidence|One best candidate per observation, Vision score 0–1. No Tesseract word hierarchy, TSV or calibrated score conversion.|
|Orientation|Explicit EXIF transform, no automatic script/rotation detection. Capture remains limited to the app window.|
|Speed, accuracy, RAM|EV? Compare cold/warm latency, CER, box IoU and peak memory on identical fixtures. Model memory varies by OS. JSON at or above 1 MiB raises an error.|

Native OCRPerformanceTests exercises synthetic English text and detail fields with MOC_BENCH=1.
Mirrored, rotated, Vietnamese and empty fixtures still need device validation.

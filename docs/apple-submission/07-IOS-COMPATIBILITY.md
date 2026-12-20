# 07 — Tương thích iOS 15.0+

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Both Moc and MocWidget target iOS 15.0 in project.yml. The app uses availability checks to keep the native iOS 16+ paths.

| API or behavior on iOS 16+ | iOS 15 implementation |
| --- | --- |
| NavigationStack | NavStack uses NavigationView with stack style. |
| navigationDestination(isPresented:) | A hidden NavigationLink driven by the same binding opens editors and image tools. |
| ShareLink(item:) | A button opens UIActivityViewController for text or a file URL. Explorer presents from the list so closing the context menu keeps the sheet alive. |
| LabeledContent with a value or custom content | HStack with a title, spacer and trailing content. |
| autocorrectionDisabled | disableAutocorrection with the same Boolean. |
| PhotosPicker and PhotosPickerItem | PHPickerViewController and NSItemProvider with one image for OCR or up to eight ordered images in ImageLab. |
| loadTransferable(type: Data.self) | NSItemProvider.loadDataRepresentation for image data, bridged to async. |
| PasteButton | Read UIPasteboard.general.string when the user taps the paste button. |
| onTapGesture with a CGPoint | UITapGestureRecognizer reports local coordinates to the same pixel selection code. |
| TextField inside a SwiftUI alert | A sheet with a text field and Save and Cancel actions for creation and renaming. |

## Verification limits

Source-level checks only on Linux. Swift parsing does not type-check Apple APIs. No iOS SDK build, simulator run or device test was performed. On iOS 15 and 16+, check navigation and back actions, file naming, all three share actions, paste, OCR, ordered image selection, pixel taps and cropping.


Dùng `@available` cho khai báo cần SDK mới và `if #available(iOS 16, *)` để chọn nhánh runtime. Đối chiếu Compat.swift, Studio.swift và Explorer.swift. Ghi chú cũ về ba Label đã hết hiệu lực. MocWidget hiện dùng Font.bold() trong .font().

Kiểm tra bảng dịch vi, en và zh-Hans trong bundle đã build. Localization.swift trả khóa tiếng Việt khi thiếu bản dịch. Kiểm tra cả giao diện widget khi thiếu App Group.

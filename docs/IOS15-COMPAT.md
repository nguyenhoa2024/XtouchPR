# iOS 15 compatibility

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

The widget target still needs the three Label calls to View.bold() in MocWidget/MocWidget.swift changed to Font.bold() inside .font(...) for iOS 15. That file is outside Group B ownership. Text.bold() in EditorPanel is available on iOS 15.

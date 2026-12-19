# XtouchPR package audit at 49720f3

Static XcodeGen review. Device-tested=0. EV? for final bundle and linkage. No TIPA exported.

|Input|Target and declaration|Expected unthinned product|
|---|---|---|
|iOS, Lua, Shared|project.yml Moc recursive sources, iOS/Bridge.h, Lua header search path|XtouchPR.app/XtouchPR and generated Info.plist|
|Resources/PrivacyInfo.xcprivacy|Moc explicit resources phase|PrivacyInfo.xcprivacy at app root|
|iOS/{vi,en,zh-Hans}.lproj|Moc via iOS directory, known regions and CFBundleLocalizations|Localizable.strings and InfoPlist.strings in each locale directory|
|iOS/Assets.xcassets|Moc via iOS, AppIcon compiler setting|Assets.car and primary icon metadata, compiler-generated icon files|
|MocWidget and Shared|MocWidget extension, Moc target dependency|PlugIns/MocWidget.appex/{Info.plist,MocWidget}|
|Resources/Widget/PrivacyInfo.xcprivacy|MocWidget explicit resources phase|PlugIns/MocWidget.appex/PrivacyInfo.xcprivacy|

All 13 distinct PNG filenames match the icon catalog. No required first-party resource found outside target coverage. Resources is not recursively included. The widget manifest belongs only in the extension. The icon generator is tooling. PRELUDE in iOS/AutoBridge.c and HTML in iOS/WebControlPage.swift compile into code. No loose Lua, web, model or tessdata payload expected. Native tests have separate targets.

## Dependencies

- ZIPFoundation is pinned to e7048f0569f0ba37df26f8357f560b9d25e9a284 and declared on Moc. Verify SwiftPM resolution and any package resource bundles in the build log. Static linkage need not leave a framework directory.
- Swift SDK imports including Combine, Vision, UIKit, SwiftUI, Photos, PhotosUI, ImageIO, Network, Security, AVFoundation and BackgroundTasks rely on SDK autolinking. WidgetKit belongs to the extension. Verify actual linkage in Xcode.
- CvBridge.mm is under iOS. C++14, libc++ and inherited -lc++ are explicit. Base builds without OpenCV headers use capability_unavailable. project.native.yml includes project.yml and adds Frameworks/opencv2.xcframework with link and embed enabled, codeSign false. That input is absent locally. Verify the merged target retains ZIPFoundation and MocWidget. Check the supplied slice type before signing. Dynamic frameworks require embedding and valid signatures. Static libraries require linking only. W for App Group sharing pending owner configuration.

## After macOS build

Generate each variant separately with XcodeGen and inspect Copy Bundle Resources, Embed App Extensions and Link Binary With Libraries. Run `bash tests/check-app-bundle.sh "/path/to/XtouchPR.app"` on each unthinned iPhone product. The script checks the table above and the embedded OpenCV binary when dynamically referenced. Inspect icon rendering, switch all three locales, exercise ZIP round trips and confirm native cv operations use the real implementation. Check signed products with codesign. Structure alone cannot establish runtime behavior.

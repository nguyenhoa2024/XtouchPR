# Build readiness · EV? · device-tested=0

Static comparison of project.yml and project.native.yml. All four targets specify
iOS 15.0 and Swift 5 language mode. Use a compiler supporting shorthand optional binding.

|Target|Compile, link and packaging checks|
|---|---|
|Moc|iOS, Lua and Shared sources include CryptoHost.swift and AutoBridge.c. Bridge.h, Lua headers, C++14 and -lc++ configured. ZIPFoundation pinned at e7048f05, widget dependency, AppIcon, localized folders and app privacy resource. Confirm Apple framework autolinking for Vision, NaturalLanguage and CryptoKit and both new C symbols.|
|MocWidget|MocWidget and Shared, WidgetKit extension Info and separate privacy resource. No app bridge dependency. Verify embedding and App Group provisioning.|
|XtouchPRTests|Single native Swift source, Moc dependency, TEST_HOST resolves XtouchPR.app/XtouchPR and BUNDLE_LOADER follows it. Requires testable module XtouchPR. Generated Info, no separate fixtures.|
|XtouchPRUITests|Single UI test source, generated Info, Moc dependency and TEST_TARGET_NAME Moc. Confirm launch of renamed product. No separate resources.|

Native overlay includes project.yml and adds Frameworks/opencv2.xcframework to Moc
with link and embed true, codeSign false. Framework absent here. Inspect generated
dependency list for retained ZIPFoundation and widget. Verify slices and linkage type
before embedding or signing. Other targets inherit base configuration.
Generate both specs separately on macOS, inspect Copy Bundle Resources and extension
embedding, build Debug and run NativeTests. Linux parse cannot resolve those checks.

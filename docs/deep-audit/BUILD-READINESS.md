# Build readiness · EV? · device-tested=0

Static comparison of project.yml and project.native.yml. All four targets specify
iOS 15.0 and Swift 5 language mode. Use a compiler supporting shorthand optional binding.

|Target|Compile, link and packaging checks|
|---|---|
|Moc|iOS, Lua and Shared sources include CryptoHost.swift and AutoBridge.c. Bridge.h, Lua headers, C++14 and -lc++ configured. ZIPFoundation pinned at e7048f05, widget dependency, AppIcon, localized folders and app privacy resource. Confirm Apple framework autolinking for Vision, NaturalLanguage and CryptoKit and both new C symbols.|
|MocWidget|MocWidget and Shared, WidgetKit extension Info and separate privacy resource. No app bridge dependency. Verify embedding and App Group provisioning.|
|XtouchPRTests|Native suite plus tests/device/CryptoHostTests.swift, Moc dependency, TEST_HOST resolves XtouchPR.app/XtouchPR and BUNDLE_LOADER follows it. Requires testable module XtouchPR. Generated Info, no separate fixtures.|
|XtouchPRUITests|Single UI test source, generated Info, Moc dependency and TEST_TARGET_NAME Moc. Confirm launch of renamed product. No separate resources.|

Native overlay includes project.yml and adds Frameworks/opencv2.xcframework to Moc
with link and embed true, codeSign true. Framework absent here. Inspect generated
dependency list for retained ZIPFoundation and widget. Verify slices and linkage type
before embedding or signing. Other targets inherit base configuration.
Generate both specs separately on macOS, inspect Copy Bundle Resources and extension
embedding, build Debug and run NativeTests. Linux parse cannot resolve those checks.

## 366bf38 + local changes · 9/20 static, 11 pending

[Runbook](../BUILD-RUNBOOK.md) covers the nine missing execution checks
(toolchain, generation, resolution, XCFramework, compile, link, bundle, embedding,
XCTest/UI tests) plus signing and shared provisioning. Remote git tag 0.9.21
matched the full pinned ZIPFoundation revision via git ls-remote. Resolution pending.
The dynamic dependency uses code signing on copy for signed builds.

Bridge.h exposes plain C declarations via SWIFT_OBJC_BRIDGING_HEADER. No custom
module map is required for that header or textual OpenCV includes in CvBridge.mm.
Use SDK modules for CommonCrypto and Swift frameworks. Explicit framework links,
gnu11 and inherited -fmodules apply to Moc. Lua/luaconf.h detects LUA_USE_IOS,
AutoBridge uses TargetConditionals and local limits. No extra MOC defines needed.
XcodeGen uses sources with buildPhase resources for catalogs, three localizations
and two privacy manifests. Generated bundle validation remains mandatory.
Both targets compile Shared with group.com.xtouchpr.XXTExplorer. Matching source
constants do not grant access. Widget extension point com.apple.widgetkit-extension.

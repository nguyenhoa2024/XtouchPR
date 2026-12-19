# D6 build and resource review

## XcodeGen and resources

Both targets specify iOS 15.0 and display XtouchPR. Moc remains the project,
scheme and app target. Its product is XtouchPR, ID com.xtouchpr.XXTExplorer.
The embedded MocWidget uses the same prefix with .widget appended.
The iOS source directory includes Assets.xcassets. The app explicitly selects
AppIcon once. All referenced PNG dimensions match Contents.json. No manual
CFBundleIconName was added.

Generated/Info.plist has NSLocalNetworkUsageDescription for LAN access,
NSCameraUsageDescription for the torch, NSPhotoLibraryUsageDescription
for selected images and NSPhotoLibraryAddUsageDescription for saving.
All four mention XtouchPR. Device.swift:151 checks existing video authorization.
The new purpose string alone cannot prompt for access. Compat.swift uses PHPicker
and ImageLab.swift requests add-only access.
UIBackgroundModes contains fetch and processing. The permitted task identifier
com.xtouchpr.XXTExplorer.refresh matches BackgroundScheduler.swift:23–24.

## Packaging

package.sh now leaves bundle identifiers to each target. A global override
would give the widget the app ID. BUNDLE_ID can be omitted or match the app.
Release-iphoneos/XtouchPR.app is copied into Payload. The script checks
Payload/XtouchPR.app/XtouchPR, Info.plist and three locales in XtouchPR.ipa.

build-tipa.yml:55–101 locates XtouchPR.app, signs its XtouchPR executable
with ldid using root Entitlements.plist, compares the extracted plist,
handles embedded extensions and archives Payload into XtouchPR.tipa.
The upload path matches. The workflow was neither changed nor triggered.

## Owner follow-up

- Apple signing remains unresolved. package.sh does not strip HID.
  project.yml points to Entitlements.plist with com.apple.private.hid.client.event-dispatch
  and com.apple.private.hid.client.service-protected. Automatic signing may fail.
  Supply a profile-compatible Apple signing configuration excluding those keys
  and inspect the signed app before distribution. No entitlement changes made.
- Enable com.apple.security.application-groups with group.com.xtouchpr.XXTExplorer
  from Shared/MocShared.swift:14 for both targets and provisioning profiles.
  Supply app and widget entitlements and configure widget signing. The workflow
  looks for MocWidget.entitlements at repository root and otherwise signs without it.
  Cross-app capture permissions remain deferred per docs/ENTITLEMENT-MATRIX.md.
- No further plist keys identified for the checklist. Each of
  iOS/{vi,en,zh-Hans}.lproj/InfoPlist.strings line 1 still overrides the photo
  add prompt with Mộc or Moc. These files were outside D6 ownership.

## Verification limits

PyYAML parsed both files. Bash syntax passed for package.sh and workflow run
blocks. swiftparse.sh and run-automation.sh passed. The linker warned about
Lua tmpnam. macOS and Xcode are still needed to inspect generated project settings,
compiled icons, final plists, widget embedding, signatures and real packages.
Device checks remain for prompts, shared state, background execution and HID.

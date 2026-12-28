# Nội dung gói XtouchPR.tipa

Tệp này do `scripts/package-manifest.py` tạo từ gói đã đóng, không sửa tay. Tạo lại: `python3 -I scripts/package-manifest.py <tệp .tipa>`.

| Mục | Giá trị |
|---|---|
| Phiên bản | 0.49 (build 53) |
| Bundle ID | `com.xtouchpr.XXTExplorer`, widget `com.xtouchpr.XXTExplorer.widget` |
| iOS thấp nhất | 15.0 |
| Đóng bằng | Xcode 1640, SDK iphoneos18.5 |
| Số tệp | 50 |
| Tổng dung lượng khi giải nén | 73.5 MB |
| SHA-256 | `29b8b56381559651f62f347aa44ce27929e68d0fb5caacb62607634af0f63e9f` |

## Kết quả đối chiếu với mã nguồn

`bash tests/check-app-bundle.sh <gói>`: 98 mục đúng, 1 sai, 0 bỏ qua (bỏ qua không tính là đúng). Đây là kiểm cấu trúc trên máy tính, không thay cho thử trên điện thoại.

| Kết quả | Mục | Chi tiết |
|---|---|---|
| FAIL | web pages: all 5 in the executable | missing or of another version: iOS/WebCentralPage.swift, iOS/WebConsolePage.swift, iOS/WebControlPage.swift, iOS/WebMatrixDictPage.swift, iOS/WebUpgradePage.swift |

## Tệp trong gói

| Tệp | Dung lượng | Dùng cho |
|---|---|---|
| `AppIcon60x60@2x.png` | 15 KB | biểu tượng |
| `AppIcon76x76@2x~ipad.png` | 20 KB | biểu tượng |
| `Assets.car` | 562 KB | biểu tượng, ảnh và màu màn hình khởi động |
| `Info.plist` | 4558 byte | khai báo của ứng dụng |
| `PkgInfo` | 8 byte | Xcode tạo |
| `PlugIns/MocWidget.appex/Info.plist` | 991 byte | phần mở rộng widget |
| `PlugIns/MocWidget.appex/MocWidget` | 301 KB | phần mở rộng widget |
| `PlugIns/MocWidget.appex/PrivacyInfo.xcprivacy` | 598 byte | phần mở rộng widget |
| `PrivacyInfo.xcprivacy` | 1475 byte | khai báo quyền riêng tư |
| `XtouchPR` | 65.9 MB | mã của ứng dụng và mọi thư viện (liên kết tĩnh) |
| `models/ppocr_ch/cls_opt.nb` | 428 KB | mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = "paddle"}` |
| `models/ppocr_ch/config.txt` | 154 byte | mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = "paddle"}` |
| `models/ppocr_ch/det_opt.nb` | 872 KB | mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = "paddle"}` |
| `models/ppocr_ch/dict.txt` | 26 KB | mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = "paddle"}` |
| `models/ppocr_ch/rec_opt.nb` | 1.9 MB | mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = "paddle"}` |
| `onnxruntime-notices.txt` | 323 KB | giấy phép trong Cài đặt > Giấy phép thư viện |
| `tessdata/eng.traineddata` | 2.0 MB | dữ liệu tiếng Anh của Tesseract: `ocr_text`, `tess_ocr` |

Bản dịch (11 ngôn ngữ: de, en, es, fr, ja, ko, pt-BR, ru, vi, zh-Hans, zh-Hant): `InfoPlist.strings` × 11; `Localizable.strings` × 11; `PlugIns/MocWidget.appex/Localizable.strings` × 11.

## Tệp chạy

| Tệp | Bộ xử lý | iOS thấp nhất | SDK | Thư viện bắt buộc | Thư viện có thì dùng | Quyền đã ký |
|---|---|---|---|---|---|---|
| `PlugIns/MocWidget.appex/MocWidget` | arm64 | 15.0 | 18.5 | 11 | 16 | 1 |
| `XtouchPR` | arm64 | 15.0 | 18.5 | 55 | 19 | 385 |

Thư viện động đi kèm: không có, nên gói không có thư mục `Frameworks`. Mọi thư viện còn lại là của iOS:

- Bắt buộc: AVFAudio, AVFoundation, AudioToolbox, BackgroundTasks, CallKit, Combine, Contacts, CoreFoundation, CoreGraphics, CoreImage, CoreLocation, CoreML, CoreMedia, CoreVideo, CryptoKit, Foundation, ImageIO, MapKit, MediaPlayer, MessageUI, NaturalLanguage, NetworkExtension, Photos, PhotosUI, QuartzCore, QuickLook, ReplayKit, SafariServices, Security, SwiftUI, UIKit, UserNotifications, Vision, WebKit, WidgetKit, libSystem.B.dylib, libc++.1.dylib, libiconv.2.dylib, libobjc.A.dylib, libsqlite3.dylib, libswiftCore.dylib, libswiftCoreFoundation.dylib, libswiftCoreGraphics.dylib, libswiftCoreMedia.dylib, libswiftDarwin.dylib, libswiftDispatch.dylib, libswiftFoundation.dylib, libswiftNetwork.dylib, libswiftObjectiveC.dylib, libswiftPhotosUI.dylib, libswiftUIKit.dylib, libswiftUniformTypeIdentifiers.dylib, libswift_Concurrency.dylib, libswiftos.dylib, libz.1.dylib.
- Có thì dùng: CoreTransferable, _PhotosUI_SwiftUI, libswiftAVFoundation.dylib, libswiftAccelerate.dylib, libswiftCallKit.dylib, libswiftCoreAudio.dylib, libswiftCoreImage.dylib, libswiftCoreLocation.dylib, libswiftCoreMIDI.dylib, libswiftDataDetection.dylib, libswiftIntents.dylib, libswiftMapKit.dylib, libswiftMetal.dylib, libswiftNaturalLanguage.dylib, libswiftOSLog.dylib, libswiftQuartzCore.dylib, libswiftSpatial.dylib, libswiftXPC.dylib, libswiftsimd.dylib.

## Nằm trong tệp chạy, không phải tệp rời

### Lua và JavaScript

186 phần, 3.6 MB, trong 64 tệp nguồn. Engine nạp từ bộ nhớ, không đọc tệp.

| Tệp nguồn | Số phần | Dung lượng | Có trong gói |
|---|---|---|---|
| `Lua/compat/ffi_alien_embed.c` | 1 | 6717 byte | có |
| `Lua/compat/ffi_embed.c` | 1 | 2261 byte | có |
| `Lua/compat/ffi_jsmore_embed.c` | 1 | 4936 byte | có |
| `Lua/compat/ffi_objc_embed.c` | 1 | 28 KB | có |
| `Lua/compat/ffi_spawn_embed.c` | 1 | 1293 byte | có |
| `Lua/compat/image_cv_embed.c` | 1 | 91 KB | có |
| `Lua/compat/image_cv_feat2_embed.c` | 1 | 11 KB | có |
| `Lua/compat/image_cv_feat_embed.c` | 1 | 16 KB | có |
| `Lua/compat/image_cv_more_embed.c` | 1 | 35 KB | có |
| `Lua/compat/image_cv_obj_embed.c` | 1 | 37 KB | có |
| `Lua/compat/image_cv_video_embed.c` | 1 | 23 KB | có |
| `Lua/compat/image_embed.c` | 1 | 43 KB | có |
| `Lua/compat/image_models_embed.c` | 1 | 29 KB | có |
| `Lua/compat/image_ncnn_embed.c` | 1 | 23 KB | có |
| `Lua/compat/image_paddle_embed.c` | 1 | 16 KB | có |
| `Lua/compat/image_ppdict_embed.c` | 1 | 72 KB | có |
| `Lua/compat/image_yolo_backends_embed.c` | 1 | 17 KB | có |
| `Lua/compat/image_yolo_embed.c` | 1 | 26 KB | có |
| `Lua/compat/image_yolo_profile_embed.c` | 1 | 24 KB | có |
| `Lua/compat/input_devices_embed.c` | 1 | 18 KB | có |
| `Lua/compat/input_dialog_embed.c` | 1 | 25 KB | có |
| `Lua/compat/input_elements_embed.c` | 1 | 48 KB | có |
| `Lua/compat/input_elert_embed.c` | 1 | 15 KB | có |
| `Lua/compat/input_embed.c` | 1 | 43 KB | có |
| `Lua/compat/jsnode_embed.c` | 44 | 886 KB | có |
| `Lua/compat/net_appobj_embed.c` | 1 | 3935 byte | có |
| `Lua/compat/net_asyncreq_embed.c` | 1 | 3617 byte | có |
| `Lua/compat/net_bit32_embed.c` | 1 | 2027 byte | có |
| `Lua/compat/net_curl_embed.c` | 1 | 9346 byte | có |
| `Lua/compat/net_embed.c` | 1 | 7765 byte | có |
| `Lua/compat/net_ev_embed.c` | 1 | 10044 byte | có |
| `Lua/compat/net_ftp_embed.c` | 1 | 5612 byte | có |
| `Lua/compat/net_http_embed.c` | 1 | 18 KB | có |
| `Lua/compat/net_misc_embed.c` | 1 | 631 byte | có |
| `Lua/compat/net_modules_embed.c` | 36 | 272 KB | có |
| `Lua/compat/net_sockext_embed.c` | 1 | 5193 byte | có |
| `Lua/compat/net_sz_embed.c` | 1 | 2567 byte | có |
| `Lua/compat/net_wsgcd_embed.c` | 1 | 12 KB | có |
| `Lua/compat/oss_modules_embed.c` | 29 | 328 KB | có |
| `Lua/compat/std_awk_embed.c` | 1 | 9806 byte | có |
| `Lua/compat/std_builtins_embed.c` | 1 | 57 KB | có |
| `Lua/compat/std_embed.c` | 1 | 43 KB | có |
| `Lua/compat/std_extra_embed.c` | 1 | 57 KB | có |
| `Lua/compat/std_filters_embed.c` | 1 | 11 KB | có |
| `Lua/compat/std_grep_embed.c` | 1 | 17 KB | có |
| `Lua/compat/std_lang_embed.c` | 1 | 113 KB | có |
| `Lua/compat/std_luaposix_embed.c` | 8 | 59 KB | có |
| `Lua/compat/std_more_embed.c` | 1 | 295 KB | có |
| `Lua/compat/std_posix_embed.c` | 1 | 6827 byte | có |
| `Lua/compat/std_sed_embed.c` | 1 | 29 KB | có |
| `Lua/compat/std_shell_embed.c` | 1 | 45 KB | có |
| `Lua/compat/std_tar_embed.c` | 1 | 3769 byte | có |
| `Lua/compat/system_embed.c` | 1 | 47 KB | có |
| `Lua/compat/system_net_embed.c` | 1 | 32 KB | có |
| `Lua/compat/ts_body_embed.c` | 1 | 57 KB | có |
| `Lua/compat/ts_embed.c` | 1 | 4290 byte | có |
| `Lua/extlibs/extlibs_embed.c` | 2 | 42 KB | có |
| `Lua/extlibs/luasocket_embed.c` | 9 | 67 KB | có |
| `Lua/handbook/coreml_embed.c` | 1 | 148 KB | có |
| `Lua/handbook/handbook_embed.c` | 1 | 157 KB | có |
| `Lua/lpeg/re_embed.c` | 1 | 6562 byte | có |
| `Lua/lpeglabel/relabel_embed.c` | 1 | 9986 byte | có |
| `Lua/luapanda/luapanda_embed.c` | 1 | 147 KB | có |
| `Lua/xui/xui_embed.c` | 1 | 27 KB | có |

### Trang web

| Tệp nguồn | Có trong gói |
|---|---|
| `iOS/WebCentralPage.swift` | KHÔNG đúng bản này |
| `iOS/WebConsolePage.swift` | KHÔNG đúng bản này |
| `iOS/WebControlPage.swift` | KHÔNG đúng bản này |
| `iOS/WebMatrixDictPage.swift` | KHÔNG đúng bản này |
| `iOS/WebUpgradePage.swift` | KHÔNG đúng bản này |

### Thư viện C và C++ liên kết tĩnh

Nhận ra bằng một câu chỉ có trong mã của thư viện đó.

| Thư viện | Có trong gói |
|---|---|
| LPeg | có |
| LuaSocket | có |
| LuaSQLite3 | có |
| cffi-lua | có |
| libyaml | có |
| Mbed TLS | có |
| libcurl | có |
| Lua-cURLv3 | có |
| libssh2 | có |
| OpenSSL | có |
| libzip | có |
| Tesseract | có |
| ncnn | có |
| ONNX Runtime | có |
| Paddle Lite | có |
| OpenCV functions (Lua/compat/image_cv*.c) | có |

`project.native.yml` (bản thử với `opencv2.xcframework`) và `project.broadcast.yml` (phần mở rộng ghi màn hình) là cấu hình khác, không nằm trong gói này. Các hàm `image.cv` của gói là mã trong `Lua/compat/image_cv*.c`.

## Khoá Info.plist

| Khoá | Giá trị |
|---|---|
| `BGTaskSchedulerPermittedIdentifiers` | `['com.xtouchpr.XXTExplorer.refresh']` |
| `BuildMachineOSBuild` | `24H241` |
| `CFBundleDevelopmentRegion` | `vi` |
| `CFBundleDisplayName` | `XtouchPR` |
| `CFBundleDocumentTypes` | 3 mục |
| `CFBundleExecutable` | `XtouchPR` |
| `CFBundleIcons` | `{'CFBundlePrimaryIcon': {'CFBundleIconFiles': ['AppIcon60x60'], 'CFBundleIconName': 'AppIcon'}}` |
| `CFBundleIcons~ipad` | `{'CFBundlePrimaryIcon': {'CFBundleIconFiles': ['AppIcon60x60', 'AppIcon76x76'], 'CFBundleIconName': 'AppIcon'}}` |
| `CFBundleIdentifier` | `com.xtouchpr.XXTExplorer` |
| `CFBundleInfoDictionaryVersion` | `6.0` |
| `CFBundleLocalizations` | `['vi', 'en', 'zh-Hans', 'zh-Hant', 'ja', 'ko', 'es', 'pt-BR', 'ru', 'fr', 'de']` |
| `CFBundleName` | `XtouchPR` |
| `CFBundlePackageType` | `APPL` |
| `CFBundleShortVersionString` | `0.49` |
| `CFBundleSupportedPlatforms` | `['iPhoneOS']` |
| `CFBundleVersion` | `53` |
| `DTCompiler` | `com.apple.compilers.llvm.clang.1_0` |
| `DTPlatformBuild` | `22F76` |
| `DTPlatformName` | `iphoneos` |
| `DTPlatformVersion` | `18.5` |
| `DTSDKBuild` | `22F76` |
| `DTSDKName` | `iphoneos18.5` |
| `DTXcode` | `1640` |
| `DTXcodeBuild` | `16F6` |
| `LSSupportsOpeningDocumentsInPlace` | `False` |
| `MinimumOSVersion` | `15.0` |
| `MocServerURL` | `https://xtouchpr.purysever.com/api/v1/license` |
| `MocUpdateURL` | `https://changer.purysever.com/dl/xtouch.manifest.json` |
| `NSAccentColorName` | `AccentColor` |
| `NSAppTransportSecurity` | `{'NSAllowsArbitraryLoads': True}` |
| `NSCameraUsageDescription` | `XtouchPR dùng camera để quét mã QR/vạch và bật đèn pin khi script yêu cầu.` |
| `NSContactsUsageDescription` | `XtouchPR thêm hoặc xoá liên hệ khi script của bạn yêu cầu.` |
| `NSLocalNetworkUsageDescription` | XtouchPR kết nối tới XXTouch trong mạng nội bộ để điều khiển script từ xa, tới máy tính đang gỡ lỗi script (VS Code/LuaPanda) khi bạn bắt đầu gỡ lỗi, và để máy khác trong mạng tìm thấy, mở tệp (WebDAV) hoặc xem nhật ký khi bạn bật các dịch vụ đó. |
| `NSLocationWhenInUseUsageDescription` | `XtouchPR đọc tên mạng Wi-Fi đang nối khi script của bạn yêu cầu; iOS đòi quyền Vị trí cho việc này.` |
| `NSPhotoLibraryAddUsageDescription` | `XtouchPR thêm bản sao ảnh/video vào album khi bạn chọn lưu.` |
| `NSPhotoLibraryUsageDescription` | XtouchPR đọc ảnh bạn chọn để nhận dạng (OCR) và dò ảnh mẫu; khi script gọi clear.all_photos và bạn xác nhận, XtouchPR xoá ảnh/video khỏi thư viện. |
| `UIApplicationSceneManifest` | `{'UIApplicationSupportsMultipleScenes': False}` |
| `UIBackgroundModes` | `['audio', 'fetch', 'processing']` |
| `UIDeviceFamily` | `[1, 2]` |
| `UIFileSharingEnabled` | `True` |
| `UILaunchScreen` | `{'UIColorName': 'LaunchBackground', 'UIImageName': 'LaunchLogo', 'UIImageRespectsSafeAreaInsets': True}` |
| `UIRequiredDeviceCapabilities` | `['arm64']` |
| `UIStatusBarStyle` | `UIStatusBarStyleLightContent` |
| `UISupportedInterfaceOrientations` | `['UIInterfaceOrientationPortrait', 'UIInterfaceOrientationLandscapeLeft', 'UIInterfaceOrientationLandscapeRight']` |
| `UISupportedInterfaceOrientations~ipad` | 4 mục |
| `UIViewControllerBasedStatusBarAppearance` | `False` |
| `UTExportedTypeDeclarations` | 5 mục |

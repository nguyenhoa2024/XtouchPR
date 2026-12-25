#!/bin/bash
# Kiểm KIỂU mã Swift của ứng dụng (kể cả SwiftUI/UIKit) trên Linux bằng SDK GIẢ chỉ có chữ ký (tests/typecheck/stubs, viết tay theo tài liệu công khai).
#   [SDK=xcode16] bash tests/typecheck/run.sh [thư mục tạm]
# Bắt được: sai tên/kiểu/đối số giữa các tệp của dự án, thiếu import, thiếu case, biểu thức SwiftUI hỏng. KHÔNG thay cho build Xcode: chữ ký giả có thể
# lệch SDK thật; không kiểm @objc/#selector, @MainActor, available, liên kết, tài nguyên.
set -euo pipefail
cd "$(dirname "$0")/../.."
. tests/gentle.sh
out=${1:-$(mktemp -d "${TMPDIR:-/tmp}/moc-typecheck.XXXXXXXX")}
mkdir -p "$out/mod" "$out/app" "$out/widget" "$out/broadcast" "$out/stubs"
cp tests/typecheck/stubs/*.swift "$out/stubs/"
# SDK=xcode16: từ Xcode 16 cả giao thức View/ViewModifier/App/…Representable là @MainActor (trước đó chỉ `body`) — kiểm cả hai.
if [ "${SDK:-}" = xcode16 ]; then
  sed -i -E 's/^public protocol (View|ViewModifier|App|Scene|UIViewRepresentable|UIViewControllerRepresentable|ButtonStyle)\b/@MainActor @preconcurrency public protocol \1/' "$out/stubs/SwiftUI.swift"
  sed -i -E 's/^(open class UIResponder|open class UIScene|public final class UIScreen|public final class UIDevice|open class UIGestureRecognizer|public protocol WKUIDelegate|public protocol WKNavigationDelegate|public final class WKWebViewConfiguration)\b/@MainActor @preconcurrency \1/' "$out/stubs/UIKit.swift"
fi
build() { swiftc -emit-module -parse-as-library -suppress-warnings -module-name "$1" -I "$out/mod" -emit-module-path "$out/mod/$1.swiftmodule" "$2"; }
for m in Combine UIKit SwiftUI WidgetKit CommonCrypto; do build $m "$out/stubs/$m.swift"; done
for m in Security ImageIO CoreGraphics Photos Vision PhotosUI CryptoKit AVFoundation WebKit UniformTypeIdentifiers Network Contacts SafariServices QuickLook NaturalLanguage MessageUI MapKit \
         CoreImage CoreFoundation BackgroundTasks AudioToolbox ReplayKit CoreTransferable CoreMedia CoreVideo CallKit CoreLocation MediaPlayer NetworkExtension CoreML UserNotifications; do
  echo "@_exported import UIKit" > "$out/shell.swift"; build $m "$out/shell.swift"
done
python3 -I tests/shadow_check.py . || exit 1
python3 -I tests/typecheck/prepare.py "$out" iOS Shared MocWidget MocBroadcast
echo "== ứng dụng"
# Not only -typecheck: a missing return is found one step later.
swiftc -emit-sil -Onone -o /dev/null -wmo -swift-version 5 -module-name XtouchPR -parse-as-library -I "$out/mod" -import-objc-header iOS/Bridge.h -I iOS -Xfrontend -debug-time-function-bodies "$out"/app/*.swift >"$out/app.log" 2>&1 || stopped="app ${stopped:-}"
echo "== widget"
swiftc -typecheck -wmo -swift-version 5 -module-name MocWidget -parse-as-library -I "$out/mod" "$out"/widget/*.swift 2>"$out/widget.log" || stopped="widget ${stopped:-}"
echo "== phần mở rộng ghi màn hình"
swiftc -typecheck -wmo -swift-version 5 -module-name MocBroadcast -parse-as-library -I "$out/mod" -import-objc-header MocBroadcast/Bridge.h "$out"/broadcast/*.swift 2>"$out/broadcast.log" || stopped="broadcast ${stopped:-}"
# Xcode refuses an expression that is too heavy to type-check ("unable to type-check this expression in reasonable time"). The fake SDK has far fewer overloads and
# still accepts it, but the body stands out: Explorer.body took 586 ms with everything else below 125. Relative to its neighbours, so machine load does not matter.
grep -E '^[0-9.]+ms' "$out/app.log" | sort -rn | awk -F'\t' '!seen[$2]++' > "$out/slow.txt" || true
heavy=$(awk -F'ms' 'NR==1{top=$1} NR==6{if (top > 3 * $1) print "yes"}' "$out/slow.txt")
if [ -n "$heavy" ]; then echo "TYPECHECK: too heavy for Xcode, split it: $(head -1 "$out/slow.txt" | sed "s|$out/app/||")"; exit 1; fi
errors=$(cat "$out/app.log" "$out/widget.log" "$out/broadcast.log" | grep -cE '^/.*: error:' || true)
grep -hE '^/.*: error:' "$out/app.log" "$out/widget.log" "$out/broadcast.log" | sed "s|$out/||" | head -${MAX:-60} || true
# The compiler can end without a line of that form, for example over the bridging header.
if [ "$errors" -eq 0 ] && [ -n "${stopped:-}" ]; then for l in $stopped; do grep -E "error" "$out/$l.log" | head -8; done; echo "TYPECHECK: the compiler stopped ($stopped)"; exit 1; fi
if [ "$errors" -eq 0 ]; then echo "TYPECHECK OK (SDK giả${SDK:+, kiểu $SDK} — không phải build Xcode)"; else echo "TYPECHECK: $errors lỗi"; exit 1; fi

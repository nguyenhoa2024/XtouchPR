# Resource inventory at 49720f3

Static scan relative to 1ferver. Regular files and logical bytes, device-tested=0.

|Tree|Files|Bytes|
|---|---:|---:|
|web|110|2823035|
|models|5|3367006|
|tessdata|1|3112137|
|bundles|12|13514|
|snippets|0|0|
|Total| 128 | 9315692 |

XtouchPR has **23 resource inputs** across both targets (22 app, 1 widget). Resources/ contains two privacy manifests. iOS/{vi,en,zh-Hans}.lproj contributes six strings files. iOS/Assets.xcassets contributes 13 icon PNGs and two Contents.json files. Exclude generate_icons.py (tool). These are source counts, not compiled bundle counts or functional coverage. See [package checks](PACKAGE-CONTENT-MANIFEST.md).

All 110 web files support the reference browser distribution (61 JS, 20 HTML, 19 CSS, two PNG, seven font/map assets and one license). No separate locale catalog identified. The full remote service, browser editor and WebRTC stack are out of scope. XtouchPR has its own embedded page and client. No direct asset mapping is implied. Dependency labels identify consumer families inferred from paths, not proven runtime imports. SIAlertView -d denotes apparent alternate state. Empty snippets needs no payload (user snippets via iOS/TextDocument.swift).

I&U means implemented substitute awaiting device validation. EV? means insufficient test evidence. No reference code was run.

|Original path|Filename|Type|Size B|Function|Dependency|Corresponding XtouchPR file|Integration status|Test status|Reason if missing|Valid implementation or substitute plan|
|---|---|---|---:|---|---|---|---|---|---|---|
|web/about.html|about.html|html|5938|page · about|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/action_conf.html|action_conf.html|html|3260|page · action_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/action_conf.js|action_conf.js|js|3069|script · action_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/applist.html|applist.html|html|1634|page · applist|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/applist.js|applist.js|js|2904|script · applist|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/cc.html|cc.html|html|6225|page · cc|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/cc.js|cc.js|js|18080|script · cc|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/scroll/annotatescrollbar.js|annotatescrollbar.js|js|4443|script · annotatescrollbar|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/scroll/scrollpastend.js|scrollpastend.js|js|1581|script · scrollpastend|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/scroll/simplescrollbars.css|simplescrollbars.css|css|1347|style · simplescrollbars|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/scroll/simplescrollbars.js|simplescrollbars.js|js|5462|script · simplescrollbars|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/jump-to-line.js|jump-to-line.js|js|1940|script · jump-to-line|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/match-highlighter.js|match-highlighter.js|js|5994|script · match-highlighter|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/matchesonscrollbar.css|matchesonscrollbar.css|css|188|style · matchesonscrollbar|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/matchesonscrollbar.js|matchesonscrollbar.js|js|3808|script · matchesonscrollbar|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/search.js|search.js|js|10214|script · search|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/search/searchcursor.js|searchcursor.js|js|7723|script · searchcursor|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/selection/active-line.js|active-line.js|js|2506|script · active-line|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/selection/mark-selection.js|mark-selection.js|js|3845|script · mark-selection|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/addon/selection/selection-pointer.js|selection-pointer.js|js|3292|script · selection-pointer|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/codemirror.css|codemirror.css|css|8131|style · codemirror|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/codemirror.js|codemirror.js|js|347154|script · codemirror|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/mode/lua.js|lua.js|js|10598|script · lua|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/codemirror/theme/base16-dark.css|base16-dark.css|css|2162|style · base16-dark|codemirror|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/css/matrix_common.css|matrix_common.css|css|15840|style · matrix_common|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/css/xxtouch_web.css|xxtouch_web.css|css|409|style · xxtouch_web|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/encript.html|encript.html|html|3614|page · encript|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/encript.js|encript.js|js|4358|script · encript|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/index.html|index.html|html|236|page · index|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/Go.js|Go.js|js|1238|script · Go|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/UPNG.js|UPNG.js|js|31520|script · UPNG|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/base64.min.js|base64.min.js|js|3826|script · base64.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/clipboard.min.js|clipboard.min.js|js|10000|script · clipboard.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/jcanvas.min.js|jcanvas.min.js|js|33892|script · jcanvas.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/jquery.json.min.js|jquery.json.min.js|js|1925|script · jquery.json.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/jquery.min.js|jquery.min.js|js|85659|script · jquery.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/matrix_helpers.js|matrix_helpers.js|js|9942|script · matrix_helpers|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/pako.min.js|pako.min.js|js|46859|script · pako.min|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/remote_touch_allocator.js|remote_touch_allocator.js|js|2397|script · remote_touch_allocator|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/remote_wheel.js|remote_wheel.js|js|6018|script · remote_wheel|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/js/xxtouch_web.js|xxtouch_web.js|js|5519|script · xxtouch_web|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/log.html|log.html|html|2136|page · log|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/log.js|log.js|js|3642|script · log|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/matrix_dict.html|matrix_dict.html|html|45053|page · matrix_dict|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/matrix_dict.js|matrix_dict.js|js|189833|script · matrix_dict|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/css/mdui.min.css|mdui.min.css|css|246443|style · mdui.min|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/LICENSE.txt|LICENSE.txt|txt|18524|license · LICENSE|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.eot|MaterialIcons-Regular.eot|eot|143258|icon font · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.ijmap|MaterialIcons-Regular.ijmap|ijmap|28416|glyph map · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.svg|MaterialIcons-Regular.svg|svg|281658|icon font · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.ttf|MaterialIcons-Regular.ttf|ttf|128180|icon font · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.woff|MaterialIcons-Regular.woff|woff|57620|icon font · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/icons/material-icons/MaterialIcons-Regular.woff2|MaterialIcons-Regular.woff2|woff2|44300|icon font · MaterialIcons-Regular|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mdui/js/mdui.min.js|mdui.min.js|js|53289|script · mdui.min|mdui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/app.css|app.css|css|337|style · app|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/feedback-page.css|feedback-page.css|css|1437|style · feedback-page|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.dtpicker.css|mui.dtpicker.css|css|3085|style · mui.dtpicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.imageviewer.css|mui.imageviewer.css|css|2512|style · mui.imageviewer|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.indexedlist.css|mui.indexedlist.css|css|2159|style · mui.indexedlist|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.listpicker.css|mui.listpicker.css|css|2158|style · mui.listpicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.min.css|mui.min.css|css|71723|style · mui.min|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.picker.all.css|mui.picker.all.css|css|6380|style · mui.picker.all|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.picker.css|mui.picker.css|css|2044|style · mui.picker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.picker.min.css|mui.picker.min.css|css|4841|style · mui.picker.min|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/css/mui.poppicker.css|mui.poppicker.css|css|1249|style · mui.poppicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/fonts/mui.ttf|mui.ttf|ttf|29884|icon font · mui|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/images/logo.png|logo.png|png|4008|branding · logo|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/feedback-page.js|feedback-page.js|js|3100|script · feedback-page|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/feedback.js|feedback.js|js|2870|script · feedback|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.dtpicker.js|mui.dtpicker.js|js|11518|script · mui.dtpicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.imageViewer.js|mui.imageViewer.js|js|9423|script · mui.imageViewer|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.indexedlist.js|mui.indexedlist.js|js|6526|script · mui.indexedlist|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.lazyload.img.js|mui.lazyload.img.js|js|3048|script · mui.lazyload.img|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.lazyload.js|mui.lazyload.js|js|7774|script · mui.lazyload|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.listpicker.js|mui.listpicker.js|js|12444|script · mui.listpicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.locker.js|mui.locker.js|js|10118|script · mui.locker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.min.js|mui.min.js|js|110952|script · mui.min|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.picker.all.js|mui.picker.all.js|js|27411|script · mui.picker.all|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.picker.js|mui.picker.js|js|11377|script · mui.picker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.picker.min.js|mui.picker.min.js|js|16359|script · mui.picker.min|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.poppicker.js|mui.poppicker.js|js|4514|script · mui.poppicker|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.previewimage.js|mui.previewimage.js|js|13324|script · mui.previewimage|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.pullToRefresh.js|mui.pullToRefresh.js|js|12293|script · mui.pullToRefresh|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.pullToRefresh.material.js|mui.pullToRefresh.material.js|js|12189|script · mui.pullToRefresh.material|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.view.js|mui.view.js|js|20486|script · mui.view|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/mui/js/mui.zoom.js|mui.zoom.js|js|11703|script · mui.zoom|mui|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/picker.html|picker.html|html|46744|page · picker|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/picker.js|picker.js|js|129359|script · picker|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/screen.html|screen.html|html|16268|page · screen|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/screen.js|screen.js|js|30902|script · screen|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/script_choose.html|script_choose.html|html|3154|page · script_choose|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/script_choose.js|script_choose.js|js|23921|script · script_choose|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/script_edit.html|script_edit.html|html|3830|page · script_edit|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/script_edit.js|script_edit.js|js|4877|script · script_edit|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/startup_conf.html|startup_conf.html|html|2228|page · startup_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/startup_conf.js|startup_conf.js|js|2504|script · startup_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/update.html|update.html|html|301|page · update|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/upgrade.html|upgrade.html|html|2823|page · upgrade|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/upgrade.js|upgrade.js|js|3944|script · upgrade|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/user_conf.html|user_conf.html|html|7350|page · user_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/user_conf.js|user_conf.js|js|2865|script · user_conf|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/webrtc/css/style.min.css|style.min.css|css|7580|style · style.min|webrtc|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/webrtc/index.html|index.html|html|5894|page · index|webrtc|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/webrtc/js/main.min.js|main.min.js|js|71004|script · main.min|webrtc|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/wstest.html|wstest.html|html|13167|page · wstest|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/xxtouch.png|xxtouch.png|png|22148|branding · xxtouch|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/xxtouch_auth.html|xxtouch_auth.html|html|6006|page · xxtouch_auth|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/xxtouch_auth.js|xxtouch_auth.js|js|4175|script · xxtouch_auth|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/xxtouch_service.html|xxtouch_service.html|html|2392|page · xxtouch_service|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|web/xxtouch_service.js|xxtouch_service.js|js|3251|script · xxtouch_service|remote UI|iOS/WebControlPage.swift (limited UI)|intentionally-not-shipped|EV?|remote suite excluded|retain local page only|
|models/ppocr_ch/cls_opt.nb|cls_opt.nb|nb|438582|orientation classifier|Paddle Lite likely|iOS/PaddleBridge.cpp|same models, public files|0.26|Resources/models/ppocr_ch|docs/PADDLE-OCR.md|
|models/ppocr_ch/config.txt|config.txt|txt|155|pipeline parameters|Paddle Lite likely|iOS/PaddleBridge.cpp|same models, public files|0.26|Resources/models/ppocr_ch|docs/PADDLE-OCR.md|
|models/ppocr_ch/det_opt.nb|det_opt.nb|nb|892326|text detector|Paddle Lite likely|iOS/PaddleBridge.cpp|same models, public files|0.26|Resources/models/ppocr_ch|docs/PADDLE-OCR.md|
|models/ppocr_ch/dict.txt|dict.txt|txt|26249|character dictionary|Paddle Lite likely|iOS/PaddleBridge.cpp|same models, public files|0.26|Resources/models/ppocr_ch|docs/PADDLE-OCR.md|
|models/ppocr_ch/rec_opt.nb|rec_opt.nb|nb|2009694|text recognizer|Paddle Lite likely|iOS/PaddleBridge.cpp|same models, public files|0.26|Resources/models/ppocr_ch|docs/PADDLE-OCR.md|
|tessdata/eng.traineddata|eng.traineddata|traineddata|3112137|English recognition data|Tesseract|third_party/tesseract/port/bridge.cpp|I&U own copy|same answers|public file of the Tesseract project, 2048496 bytes|Resources/tessdata/eng.traineddata|
|bundles/SIAlertView.bundle/button-cancel-d.png|button-cancel-d.png|png|1041|button-cancel-d|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-cancel-d@2x.png|button-cancel-d@2x.png|png|1245|button-cancel pressed 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-cancel.png|button-cancel.png|png|1030|button-cancel|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-cancel@2x.png|button-cancel@2x.png|png|1179|button-cancel 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-default-d.png|button-default-d.png|png|1045|button-default-d|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-default-d@2x.png|button-default-d@2x.png|png|1247|button-default pressed 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-default.png|button-default.png|png|1035|button-default|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-default@2x.png|button-default@2x.png|png|1178|button-default 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-destructive-d.png|button-destructive-d.png|png|1057|button-destructive-d|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-destructive-d@2x.png|button-destructive-d@2x.png|png|1237|button-destructive pressed 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-destructive.png|button-destructive.png|png|1033|button-destructive|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|
|bundles/SIAlertView.bundle/button-destructive@2x.png|button-destructive@2x.png|png|1187|button-destructive 2x|SIAlertView|iOS/Explorer.swift|I&U substitute|EV?|no SIAlertView|SwiftUI alerts|

## Cập nhật 2026-12-20 — tài nguyên bản gốc KHÔNG tái tạo (quyết định phạm vi)
Đối chiếu bundle gốc (ORIGINAL-FUNCTIONAL-INVENTORY.md §1): các tài nguyên sau bản gốc có, XtouchPR **cố ý
không bundle** vì thay bằng kiến trúc native hoặc ngoài phạm vi:
- `1ferver/models/ppocr_ch/*` + `1ferver/tessdata/eng.traineddata` — model OCR (PaddleOCR/Tesseract). XtouchPR có Tesseract 3.02 và dữ liệu tiếng Anh riêng (`docs/REPL-COMPAT-OCR.md`); PaddleOCR chạy bằng Paddle Lite từ 0.26 (`docs/PADDLE-OCR.md`). → không gap tính năng OCR cơ bản; thiếu nhận dạng ML/captcha (SCOPE).
- `1ferver/web/{codemirror,mui,mdui,webrtc}` — UI web server điều khiển. XtouchPR không có web-control server (SCOPE).
- `*.tmTheme`/`*.tmLanguage`/`Highlightr/` — theme/syntax soạn thảo. XtouchPR dùng trình soạn SwiftUI riêng.
- `MWPhotoBrowser/SIAlertView/Settings.Pro/TOWebViewController` bundles — thay bằng SwiftUI native.
- `onnxruntime`-driven models — không có suy luận ML.
Kết luận: khác biệt tài nguyên = **khác kiến trúc (native thay bundle)** + **SCOPE (web-control/ML)**, không phải lỗi thiếu.

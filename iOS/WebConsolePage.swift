import Foundation

/// Web console: one page for every address of the original (script_choose.html, script_edit.html, screen.html…). Same functions, own layout and code: a header with the state and
/// run/stop, a short menu (the licence and "about" stand on the device page, volume buttons and start-up script on the settings page), dense lists, light and dark. The pages that are
/// written apart from it get the same frame from WebTheme: change both together, tests/webpage/console.py compares the menus. No external files. Commands: iOS/WebConsoleApi.swift and the routes of iOS/WebControl.swift.
enum WebConsolePage {
    static let names: Set<String> = Set(["script_choose", "script_edit", "screen", "log", "applist", "xxtouch_service", "xxtouch_auth", "picker", "action_conf", "startup_conf", "user_conf", "about"].flatMap { $0 == "applist" ? ["/applist.html"] : ["/" + $0, "/" + $0 + ".html"] }).union(["/encript.html"])          // GET /applist and POST /encript are commands
    /// The page with the folder the scripts are really in, for "Copy path": it is another one where iOS refuses the folder of the original (AppScope.home).
    static func html(home: String) -> String {
        guard let text = (try? JSONSerialization.data(withJSONObject: [home], options: .withoutEscapingSlashes)).flatMap({ String(data: $0, encoding: .utf8) }) else { return html }
        return html.replacingOccurrences(of: "var home=\"" + AppScope.original + "\";", with: "var home=" + text.replacingOccurrences(of: "<", with: "\\u003c") + "[0];")
    }
    static let html = #"""
<!DOCTYPE html>
<html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><title>XtouchPR</title><link rel="icon" type="image/svg+xml" href="data:image/svg+xml,%3Csvg xmlns=%22http://www.w3.org/2000/svg%22 width=%221024%22 height=%221024%22 viewBox=%220 0 1024 1024%22%3E%3CradialGradient id=%22b%22 cx=%22.32%22 cy=%22.12%22 r=%22.95%22%3E%3Cstop offset=%220.0%22 stop-color=%22%23138894%22/%3E%3Cstop offset=%220.5%22 stop-color=%22%23064e62%22/%3E%3Cstop offset=%221.0%22 stop-color=%22%2303192e%22/%3E%3C/radialGradient%3E%3ClinearGradient id=%22f%22 x1=%220%22 y1=%220%22 x2=%22.18%22 y2=%221%22%3E%3Cstop offset=%220.0%22 stop-color=%22%23ffffe4%22/%3E%3Cstop offset=%220.5%22 stop-color=%22%2375ffda%22/%3E%3Cstop offset=%221.0%22 stop-color=%22%2314bbbf%22/%3E%3C/linearGradient%3E%3Crect width=%221024%22 height=%221024%22 fill=%22url(%23b)%22/%3E%3Cfilter id=%22s%22 x=%22-40%25%22 y=%22-40%25%22 width=%22180%25%22 height=%22180%25%22%3E%3CfeGaussianBlur stdDeviation=%2217%22/%3E%3C/filter%3E%3Cg opacity=%22.34%22 transform=%22translate(0 21)%22 filter=%22url(%23s)%22%3E%3Cg transform=%22translate(61 0) skewX(-7)%22%3E%3Cpath fill=%22%23100329%22 fill-rule=%22evenodd%22 d=%22M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z%22/%3E%3C/g%3E%3C/g%3E%3Cg opacity=%22.38%22 transform=%22translate(0 9)%22%3E%3Cg transform=%22translate(61 0) skewX(-7)%22%3E%3Cpath fill=%22%23190943%22 fill-rule=%22evenodd%22 d=%22M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z%22/%3E%3C/g%3E%3C/g%3E%3Cg transform=%22translate(0 -3)%22%3E%3Cg transform=%22translate(61 0) skewX(-7)%22%3E%3Cpath fill=%22white%22 fill-rule=%22evenodd%22 d=%22M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z%22/%3E%3C/g%3E%3C/g%3E%3Cg transform=%22translate(61 0) skewX(-7)%22%3E%3Cpath fill=%22url(%23f)%22 fill-rule=%22evenodd%22 d=%22M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z%22/%3E%3C/g%3E%3C/svg%3E"><meta name="theme-color" content="#00757f">
<script>(function(){var t='';try{t=localStorage.getItem('moc_theme')||''}catch(e){}var m=matchMedia('(prefers-color-scheme:dark)'),d=document.documentElement;function set(){d.dataset.theme=t||(m.matches?'dark':'light')}set();if(m.addEventListener)m.addEventListener('change',set)})()</script>
<style>
:root{color-scheme:light;--bg:#f4f6f9;--card:#fff;--line:#e1e6ed;--text:#182230;--mute:#66758a;--tint:#1467c8;--tint2:#e8f1fc;--go:#0b8058;--bad:#cf3028;--head:#0f2f57;--code:#0f172a}
:root[data-theme=dark]{color-scheme:dark;--bg:#0e131a;--card:#161d27;--line:#273241;--text:#e6ecf4;--mute:#93a3b8;--tint:#5aa9ff;--tint2:#19304d;--go:#2fbf8b;--bad:#ff6b62;--head:#0b1d35}
*{box-sizing:border-box}html,body{height:100%}body{margin:0;background:var(--bg);color:var(--text);font:14px/1.45 -apple-system,system-ui,"Segoe UI",Roboto,sans-serif}
header{position:fixed;inset:0 0 auto 0;height:52px;display:flex;align-items:center;gap:10px;padding:0 14px;background:var(--head);color:#fff;z-index:30}
header b{font-size:16px;letter-spacing:.2px}header .t{opacity:.85;border-left:1px solid #ffffff40;padding-left:10px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sp{flex:1}.chip{display:inline-flex;align-items:center;gap:6px;padding:3px 10px;border-radius:99px;background:#ffffff1f;font-size:12.5px;white-space:nowrap;max-width:260px;overflow:hidden;text-overflow:ellipsis}
.chip i{width:8px;height:8px;border-radius:50%;background:#9fb2c8;flex:none}.chip.on i{background:#3ddc97}
button{font:inherit;color:var(--text);background:var(--card);border:1px solid var(--line);border-radius:8px;padding:6px 12px;cursor:pointer;min-height:34px}
button:hover{border-color:var(--tint)}button:disabled{opacity:.45;cursor:default}button.p{background:var(--tint);border-color:var(--tint);color:#fff}button.g{background:var(--go);border-color:var(--go);color:#fff}button.d{color:var(--bad)}
:root[data-theme=dark] main button.p{color:#04211f}
header button{background:#ffffff1a;border-color:#ffffff33;color:#fff}header button.g{background:#12996b;border-color:#12996b;color:#fff}header button.x{background:#c8372f;border-color:#c8372f}
header button i{font-style:normal;font-size:11px;margin-right:6px}:focus-visible{outline:2px solid var(--tint);outline-offset:1px}
nav{position:fixed;top:52px;left:0;bottom:0;width:212px;overflow:auto;background:var(--card);border-right:1px solid var(--line);padding:8px;z-index:25}
nav h4{margin:12px 10px 4px;font-size:11px;letter-spacing:.5px;text-transform:uppercase;color:var(--mute);font-weight:600}
nav a{display:flex;align-items:center;gap:10px;padding:7px 10px;border-radius:8px;color:var(--text);text-decoration:none}nav a svg{width:18px;height:18px;flex:none;stroke:var(--mute);fill:none;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
nav a:hover{background:var(--bg)}nav a.on{background:var(--tint2);color:var(--tint);font-weight:600}nav a.on svg{stroke:var(--tint)}
main{margin:52px 0 0 212px;padding:14px;min-height:calc(100% - 52px)}#menu{display:none}
.card{background:var(--card);border:1px solid var(--line);border-radius:12px;overflow:hidden}.card>h3{margin:0;padding:10px 14px;font-size:13.5px;border-bottom:1px solid var(--line);display:flex;align-items:center;gap:8px}.pad{padding:14px}
.split{display:grid;grid-template-columns:minmax(0,1fr) 290px;gap:14px;align-items:start}.stack{display:grid;gap:14px}.bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:9px 12px;border-bottom:1px solid var(--line)}
.crumb{display:flex;flex-wrap:wrap;gap:2px;align-items:center;font-size:13px}.crumb button{border:0;background:none;padding:3px 6px;min-height:28px;color:var(--tint)}
input,select,textarea{font:inherit;color:var(--text);background:var(--bg);border:1px solid var(--line);border-radius:8px;padding:6px 10px;min-height:34px}input[type=radio],input[type=checkbox]{min-height:0;width:17px;height:17px;accent-color:var(--tint);flex:none}
.row{display:flex;align-items:center;gap:10px;padding:7px 14px;border-bottom:1px solid var(--line);min-height:44px}.row:last-child{border-bottom:0}.row:hover{background:var(--bg)}.row.sel{background:color-mix(in srgb,var(--go) 11%,transparent)}.row.sel .n{color:var(--go);font-weight:600}
.n{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.m{color:var(--mute);font-size:12.5px;white-space:nowrap}.tag{font:600 10.5px/1 ui-monospace,Menlo,monospace;color:#fff;background:#566579;border-radius:4px;padding:4px 5px;min-width:36px;text-align:center;flex:none}.tag.lua{background:#1467c8}.tag.txt{background:#2f3b4a}.tag.json{background:#6b46c1}.tag.dir{background:#b7791f}.tag.img{background:#b4480f}.tag.xpp,.tag.xui{background:#0b8058}
.icon{border:0;background:none;padding:4px 8px;min-height:30px;color:var(--mute)}.pop{position:fixed;background:var(--card);border:1px solid var(--line);border-radius:10px;box-shadow:0 10px 30px #0003;padding:5px;z-index:60;min-width:168px}.pop button{display:block;width:100%;text-align:left;border:0;background:none}.pop button:hover{background:var(--bg)}
.drop{border:1.5px dashed var(--line);border-radius:10px;padding:18px 10px;text-align:center;color:var(--mute)}.drop.over{border-color:var(--tint);background:var(--tint2)}
.phone{display:block;width:100%;height:auto;background:#000;border-radius:10px;touch-action:none;user-select:none;-webkit-user-drag:none;cursor:crosshair}.live{max-width:min(420px,calc((100vh - 150px)*.5625));margin:auto}.keys{display:flex;flex-wrap:wrap;gap:6px;justify-content:center;padding-top:10px}
.ed{display:grid;grid-template-columns:auto 1fr;height:calc(100vh - 330px);min-height:240px;background:var(--code);color:#dbe5f3;font:13px/1.5 ui-monospace,Menlo,Consolas,monospace}.ed pre{margin:0;padding:10px 8px 10px 12px;text-align:right;color:#64748b;overflow:hidden;user-select:none}.ed textarea{border:0;border-radius:0;background:none;color:inherit;font:inherit;padding:10px;resize:none;outline:0;white-space:pre;overflow:auto;tab-size:4}
.logs{height:180px;overflow:auto;background:var(--code);color:#cbd5e1;font:12.5px/1.5 ui-monospace,Menlo,Consolas,monospace;padding:10px 12px;white-space:pre-wrap;word-break:break-word}.logs.big{height:calc(100vh - 150px)}.logs .e{color:#ff9b94}
.kv{display:grid;grid-template-columns:minmax(110px,170px) 1fr;gap:9px 14px;margin:0}.kv dt{color:var(--mute)}.kv dd{margin:0;word-break:break-all}.set{display:flex;gap:14px;align-items:center;padding:10px 14px;border-bottom:1px solid var(--line)}.set:last-child{border:0}.set div{flex:1}.set small{display:block;color:var(--mute)}.off{opacity:.5}
.grid{display:grid;gap:14px;grid-template-columns:repeat(auto-fit,minmax(260px,1fr))}.act{display:grid;gap:8px}#toast{position:fixed;left:50%;bottom:26px;transform:translateX(-50%);background:#0f172aee;color:#fff;padding:9px 16px;border-radius:9px;opacity:0;pointer-events:none;transition:opacity .2s;z-index:80;max-width:88vw}#toast.on{opacity:1}#toast.bad{background:#b42318}
.app img{width:32px;height:32px;border-radius:7px;background:var(--bg);flex:none}pre.out{background:var(--code);color:#dbe5f3;border-radius:9px;padding:10px 12px;overflow:auto;font:12.5px/1.5 ui-monospace,Menlo,monospace;margin:0}
@media(max-width:1020px){.split{grid-template-columns:1fr}}@media(max-width:760px){header{gap:6px;padding:0 8px}header b{display:none}header .t{border:0;padding:0;flex:1;opacity:1;font-weight:600}header .sp{display:none}header button{padding:6px 10px}header button i{margin:0}header button span{display:none}nav{transform:translateX(-102%);transition:transform .18s}nav.open{transform:none;box-shadow:0 0 40px #0006}#menu{display:block}main{margin-left:0;padding:10px}header .t{display:none}.hide{display:none}}
:root{--bg:#f4f8f8;--line:#dde8e8;--text:#14282c;--mute:#546b70;--tint:#00757f;--tint2:#e0f4f2;--go:#0a7d4f;--soft:#e2f6ea;--dot:#d3e2e2;--bad:#bb3046;--code:#0b1c22}
:root[data-theme=dark]{color-scheme:dark;--bg:#0c1417;--card:#131d21;--line:#263539;--text:#e8f3f3;--mute:#9fb6ba;--tint:#5fe0cc;--tint2:#12383c;--go:#63dc93;--soft:#12362a;--dot:#22343a;--bad:#ff96a2;--code:#091417}
body{font-size:13px}
header{height:54px;background:var(--card);color:var(--text);border-bottom:1px solid var(--line);padding:0 16px;gap:8px}
header b{display:flex;align-items:center;gap:10px;font-size:16.5px;letter-spacing:-.5px;width:168px}
header b svg{width:28px;height:28px;border-radius:7px;flex:none}
header .t small{display:none}
header .t{font-size:16px;font-weight:650;opacity:1;border-color:var(--line);padding-left:16px}
header button,header button.g:disabled,header button.x:disabled{background:var(--card);color:var(--text);border-color:var(--line)}
header button.g,button.g{background:#0a7d4f;border-color:#0a7d4f;color:white}
header button.x{background:#c22e46;border-color:#c22e46;color:white}
button{font-weight:550;box-shadow:0 1px 2px #16215109;transition:transform .14s}
button:enabled:active{transform:translateY(1px)}
.chip{background:var(--bg);color:var(--mute);padding:6px 12px;gap:9px;margin-right:4px;font-size:12px}
.chip.on{background:var(--soft);color:var(--go)}
.chip.on i{background:var(--go);box-shadow:0 0 0 3px #18ae8022}
.chip span{overflow:hidden;text-overflow:ellipsis}
.trouble{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:0;padding:8px 14px;color:var(--bad);border-bottom:1px solid var(--line)}.trouble[hidden]{display:none}.trouble span{flex:1 1 180px;min-width:0;overflow-wrap:anywhere;white-space:pre-line}#toast{overflow-wrap:anywhere}.pop{max-width:calc(100vw - 12px);max-height:calc(100vh - 12px);overflow:auto;overscroll-behavior:contain}.pop button{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
@media(hover:none){.row .q{opacity:1}}
nav{top:54px;padding:4px 10px 10px;width:200px}
nav h4{font-size:10px;letter-spacing:1.1px;margin:14px 10px 5px}
nav a{padding:7px 10px;gap:11px;font-weight:500}
nav a.on{box-shadow:inset 3px 0 var(--tint)}
body{padding-top:54px}main{margin:0 0 0 200px;padding:14px;min-height:100%;max-width:1680px}
.card{box-shadow:0 2px 5px #14203c05,0 6px 18px #14203c04;border-radius:14px;min-width:0}
.bar,.card>h3{padding:8px 12px;min-height:48px}
.split{grid-template-columns:minmax(0,1fr) clamp(320px,27vw,430px);gap:14px}
.stack,.ed{grid-template-columns:minmax(0,1fr)}
.ed{grid-template-columns:auto minmax(0,1fr)}
.ed pre{padding:18px;color:#86a3a9;border-right:1px solid #ffffff18}
.ed textarea{padding:18px;min-width:0;caret-color:#8ff0df}
.ed textarea:focus{box-shadow:inset 0 0 0 2px #2fb7ab}
.logs{padding:12px 16px;line-height:1.7}.script_edit .logs{height:150px}.logs.big{height:calc(100vh - 132px)}
.logs .e{background:#ee435314}
.row{gap:10px;padding:3px 12px;min-height:38px}
.row.sel{background:var(--tint2);box-shadow:inset 3px 0 var(--tint)}
.row.sel .n,.crumb button:last-child{color:var(--tint);font-weight:650}
.row input{margin:0}
.row .m{font-size:12px;text-align:right;font-variant-numeric:tabular-nums}
.icon,.crumb button{box-shadow:none}
.icon{font-size:17px;line-height:1}
.icon:hover,.keys button:hover{background:var(--tint2);color:var(--tint)}
.tag[class]{background:none;color:var(--mute);min-width:22px;padding:0;display:grid;place-items:center}
.tag.lua{color:var(--tint)}.tag.dir{color:#ac6900}.tag.dir path{fill:#ffc757}.tag.img{color:var(--go)}.tag.xpp{color:var(--go)}
svg.ui{width:18px;height:18px;vertical-align:middle;stroke:currentColor;fill:none;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.tag svg{width:21px;height:21px}
.crumb{color:var(--mute);gap:4px}
.crumb button{color:var(--mute);overflow-wrap:anywhere}
.files .bar{gap:6px}
.files input[type=search]{width:clamp(110px,12vw,240px)}
input::placeholder{color:var(--mute);opacity:1}
.labels{display:flex;gap:10px;padding:0 54px 0 71px;background:var(--bg);border-bottom:1px solid var(--line);position:sticky;top:54px;z-index:5}
.labels button{border:0;background:none;box-shadow:none;padding:5px 0;min-height:30px;font-size:11.5px;font-weight:600;color:var(--mute);text-align:right;white-space:nowrap}.labels button[aria-pressed=true]{color:var(--tint)}.labels .s-name{flex:1;text-align:left}
.files{overflow:clip}.s-size{width:74px}.s-date{width:104px}.gap{width:17px;flex:none}.files .n{cursor:pointer;padding:6px 0}
.q{opacity:0;font-size:0;padding:4px 7px;color:var(--mute)}.q svg.ui{width:16px;height:16px}.q.go{color:var(--go)}.row:hover .q,.row:focus-within .q,.row.sel .q{opacity:1}.kv .q{opacity:.6;min-height:22px;padding:0 6px;vertical-align:middle}.kv .q:hover{opacity:1}
.tog{white-space:nowrap}.rest{display:block;width:100%;border:0;border-radius:0;box-shadow:none;background:none;color:var(--tint);min-height:40px}
.look{border:0;border-radius:14px;padding:12px;background:var(--card);color:var(--text);max-width:94vw;cursor:zoom-out}.look::backdrop{background:#000a}.look img{display:block;max-width:100%;max-height:82vh;margin:auto;border-radius:8px;background:repeating-conic-gradient(var(--bg) 0 25%,var(--line) 0 50%) 0 0/18px 18px}.look .m{text-align:center;padding-top:8px}
.open{color:var(--tint);text-decoration:none;font-size:12.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-width:0}.open:hover{text-decoration:underline}.pad .open{white-space:normal}.qs .open{align-self:center;padding:4px 6px}
.more>summary{padding:11px 14px;color:var(--mute)}.more[open]>summary{border-bottom:1px solid var(--line)}
.wide{grid-template-columns:minmax(0,1fr) clamp(320px,34vw,520px)}.act textarea{width:100%;resize:vertical}.logs.only>div:not(.e){display:none}
.out{margin:4px 6px;width:calc(100% - 12px)}.grid{align-items:start}.kv{gap:7px 14px}.kv+.m,.pad>p.m{margin:12px 0 0;white-space:normal}
.stage>.pad,.screen,.picker .split>section{background:radial-gradient(var(--dot) .9px,transparent 1px) 0 0/15px 15px,var(--bg)}
.stage{position:sticky;top:68px}
.stage .pad{padding:18px 10px 12px}
.stage h3 a{text-decoration:none;font-size:12px}
.phone{width:min(100%,max(176px,calc((100vh - 236px)*.562)),372px);margin:auto;border-radius:22px;box-shadow:0 0 0 6px #12141b,0 0 0 8px #787b87,0 14px 28px #10152738}
.live{max-width:430px;padding:10px;margin:0 auto;align-self:start;position:sticky;top:64px}
.live .phone{width:min(100%,calc((100vh - 178px)*.562))}
.keys{margin:16px auto 0;background:var(--card);border:1px solid var(--line);box-shadow:0 3px 8px #1923420b;border-radius:12px;width:fit-content;padding:4px;gap:1px}
.keys button{padding:0;width:44px;height:38px;box-shadow:none;border:none}
.picker .bar{background:var(--card)}
.picker .split>section>.pad{width:min(100%,calc((100vh - 188px)*.562 + 28px))}
.app{padding:6px 14px;min-height:46px}.app img{width:32px;height:32px;border-radius:8px}.app .v{flex:none!important;width:86px;text-align:right!important;margin:0!important;overflow:hidden;text-overflow:ellipsis}
.app .m:first-of-type{flex:1}
.set{padding:9px 14px;min-height:46px}.set select{max-width:58%}.off{opacity:1;color:var(--mute)}
input,select,.stack,.set div{min-width:0;max-width:100%}
.drop.over{position:fixed;inset:66px 14px auto 214px;z-index:40;background:var(--card);padding:34px 10px;font-weight:600;color:var(--tint)}
@media(max-width:1180px){.split{grid-template-columns:minmax(0,1fr) 300px;gap:12px}main{padding:12px}.files .s-size,.files .q{display:none}.files .row.sel .q{display:inline-block}.files .crumb{width:100%}.files .sp{display:none}.files input[type=search]{flex:1}}
@media(max-width:960px){header b{width:auto}header .t{display:none}nav{transform:translateX(-102%);width:232px}nav.open{transform:none;box-shadow:0 0 0 100vmax #0006}#menu{display:block}main{margin-left:0}.drop.over{left:14px}.wide{grid-template-columns:minmax(0,1fr)}}
@media(max-width:760px){
header{padding:0 9px;gap:6px}header b,.chip{display:none}header .t{display:grid;font-size:14px;line-height:1.25;padding:0}header .t span,header .t small{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}header .t small{display:block;font-size:11px;font-weight:500;color:var(--mute)}header .t small.on{color:var(--go)}
header button{padding:0;width:35px;flex:none}header button i{display:inline-block}
main{padding:10px}
.split,.wide{grid-template-columns:minmax(0,1fr)}.bar,.card>h3{padding:8px 10px;gap:6px}
.bar button{padding:6px 8px;font-size:12px}.files input[type=search]{width:64px}
.row{padding:3px 10px;gap:9px;min-height:44px}.stage,.live{position:static}.labels{display:none}.files .s-date{width:auto;font-size:11px}
.live .phone{width:min(100%,calc((100vh - 170px)*.562))}
.ed .nums{padding:0 6px}
.app{padding:6px 12px;min-height:52px}.app .m{display:none}.q{opacity:1}
}
.ed{font:13.5px/22px ui-monospace,SFMono-Regular,Menlo,Consolas,"DejaVu Sans Mono",monospace;height:calc(100vh - 348px);-webkit-text-size-adjust:100%;font-variant-ligatures:none}
.ed .nums{padding:0 12px;min-width:4ch;color:#7f8dab;border-right:1px solid #ffffff18;text-align:right;overflow:hidden;user-select:none;-webkit-user-select:none;white-space:pre}
.code{position:relative;overflow:hidden;min-width:0}.code>*{position:absolute;inset:0;margin:0;width:100%;height:100%}.back{overflow:hidden;pointer-events:none;color:#dbe5f3}.h-lines{position:absolute;top:0;left:14px;white-space:pre;tab-size:4}
.ed .code textarea{padding:14px;font:inherit;line-height:inherit;letter-spacing:0;color:transparent;-webkit-text-fill-color:transparent;caret-color:#8ff0df;tab-size:4;font-variant-ligatures:none}.ed textarea::selection{background:#2fb7ab59}.ed .code textarea::placeholder{color:#7f95a3;-webkit-text-fill-color:#7f95a3}
.h-k{color:#c792ea}.h-s{color:#a5d6a7}.h-n{color:#f7b267}.h-c{color:#8593ad}.h-f{color:#82aaff}.h-b{color:#5fd7e6}.h-l{color:#4fd1c5}.h-d{color:#ffd580}.h-p{color:#cbd5e1}.h-o{color:#89ddff}
pre.out{color:#dbe5f3}
select.lang{display:block;box-sizing:border-box;width:calc(100% - 8px);margin:6px 4px;min-height:32px;font-size:12.5px}
.themes{display:flex;gap:4px;margin:14px 4px 6px;padding:3px;background:var(--bg);border-radius:10px}.themes button{flex:auto;border:0;background:none;box-shadow:none;padding:4px 2px;min-height:30px;font-size:11.5px;white-space:nowrap;color:var(--mute)}.themes button[aria-pressed=true]{background:var(--card);color:var(--text);box-shadow:0 1px 3px #0002}
@media(pointer:coarse){.ed{font-size:16px;line-height:25px}}
.pick{display:grid;grid-template-columns:minmax(0,1fr) 288px minmax(300px,340px);gap:16px;align-items:start}.pcanvas{position:sticky;top:68px}
.pwrap{height:calc(100vh - 226px);min-height:340px;background:repeating-conic-gradient(var(--bg) 0 25%,var(--line) 0 50%) 0 0/18px 18px}.pv{display:block;width:100%;height:100%;touch-action:none;cursor:crosshair;outline-offset:-2px;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}.pv[data-tool=tap]{cursor:pointer}
.tools .sp{flex:1}.tools button{padding:6px 9px}.tools{gap:5px}.seg{display:inline-flex;border:1px solid var(--line);border-radius:9px;overflow:hidden}.seg button{border:0;border-radius:0;box-shadow:none;border-right:1px solid var(--line)}.seg button:last-child{border:0}.seg button[aria-pressed=true],.tog[aria-pressed=true],.quick button.on{background:var(--tint2);color:var(--tint);border-color:var(--tint)}
.warn{background:#fff3d6;color:#7a4b00;border-color:#e9c87a}.help{border-top:1px solid var(--line);padding:8px 14px;color:var(--mute);font-size:12.5px}.help ul{margin:6px 0 2px;padding-left:18px}summary{cursor:pointer;color:var(--tint);font-size:12.5px;padding:3px 0}
.pwrap{position:relative}.mag{position:absolute;top:10px;right:10px;display:flex;gap:11px;align-items:center;padding:8px 12px 8px 8px;background:var(--card);border:1px solid var(--line);border-radius:14px;box-shadow:0 6px 20px #0003;opacity:.96;pointer-events:none}.mag.other{right:auto;left:10px}.mag input{pointer-events:auto}.lens{width:112px;height:112px;border-radius:9px;border:1px solid var(--line);flex:none}.mi{display:grid;gap:5px;width:104px;font-variant-numeric:tabular-nums}.mi b{font-size:16px}.mi code{font-size:13px;margin-left:7px}.mi input{padding:0;min-height:0;width:100%}.sw{display:inline-block;width:18px;height:18px;border-radius:5px;border:1px solid var(--line);vertical-align:middle;flex:none}
.qs{display:flex;flex-wrap:wrap;gap:6px}.qs button{padding:4px 9px;min-height:30px;font-size:12.5px}.quick h4{margin:12px 0 6px;font-size:11px;letter-spacing:.6px;text-transform:uppercase;color:var(--mute)}.sim{display:flex;align-items:center;gap:8px;margin:10px 0 6px;color:var(--mute);font-size:12.5px}.quick+.out{margin:14px 0 10px}.pcode .sim{margin:0}.sim input[type=number]{width:70px;min-height:30px;padding:3px 8px}
.plist{max-height:300px;overflow:auto}.pr{display:flex;align-items:center;gap:8px;min-height:33px;border-bottom:1px solid var(--line);font-size:12.5px;font-variant-numeric:tabular-nums}.pr:last-child{border:0}.pr>b{min-width:20px}.pr .xy{flex:1}.pr input{flex:1;min-width:0;width:90px;min-height:28px;padding:3px 7px;font-size:12px}.pr .ok{width:14px;color:var(--go)}.pr .icon{font-size:12px;padding:2px 6px;min-height:26px}
.picker .pick .stack .pad{text-align:left}.areas .pr{min-height:44px}.areas b{width:72px}.areas small{display:block;font-weight:400;color:var(--mute);font-size:11px}.pick .out{max-height:230px;white-space:pre-wrap;word-break:break-word;text-align:left}.tpl{border-bottom:1px solid var(--line);padding:0 0 8px;margin:0 0 10px}.th{display:flex;align-items:center;margin-bottom:6px}.th button{min-height:28px;padding:3px 10px}.tpl textarea{width:100%;font:12.5px/1.5 ui-monospace,Menlo,monospace;margin:4px 0 6px}.tpl .out{max-height:110px}
@media(max-width:1320px){.pick{grid-template-columns:minmax(0,1fr) 330px}.pcanvas{grid-row:1/3}.pcode{grid-column:2;grid-row:1}.pdata{grid-column:2}}
@media(max-width:760px){.lens{width:72px;height:72px}.mag{top:6px;right:6px;padding:5px 9px 5px 5px;gap:8px}.mag.other{left:6px}.mi{width:78px;gap:1px;font-size:12px}.mi b{font-size:13px}.mi>.m,.mi input{display:none}.pick{grid-template-columns:minmax(0,1fr)}.pcanvas{position:static;grid-row:auto}.pcode,.pdata{grid-column:1;grid-row:auto}.pwrap{height:62vh}.seg button{padding:6px 7px}}
@media(prefers-reduced-motion:reduce){*{transition:none!important}}
.phone:not([src]){aspect-ratio:375/667;color:white}
.turn{position:relative}.turn.side{width:100%}.live.side{max-width:min(100%,720px)}.phone.mouse{cursor:none}.keys .icon.q{width:44px;height:38px;opacity:1}.m.bad{color:var(--bad)}.tuned summary{cursor:pointer;font-size:12.5px;color:var(--mute)}.tune{display:grid;gap:8px;padding-top:8px;justify-items:start}.tune label{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr) 58px;gap:8px;align-items:center;width:100%;font-size:12.5px}.tune input{min-width:0;width:100%}.tune output{text-align:right;color:var(--mute)}.lic{display:flex;gap:6px;margin-top:10px}.lic input{flex:1;min-width:0;font-family:ui-monospace,Menlo,monospace}
.stage{align-self:start}.stage .card{background:var(--card)}.picker .stack canvas{display:block;margin:auto;background:repeating-conic-gradient(var(--bg) 0 25%,var(--line) 0 50%) 0 0/18px 18px}.picker .stack .pad{text-align:center}.picker pre{text-align:left}
.app .m{margin-right:24px;text-align:left}
.app .n{font-weight:600}
nav a{letter-spacing:-.15px}
button:disabled{opacity:1;color:var(--mute)!important;background:var(--bg)!important;border-color:var(--line)!important}
@media(max-width:760px){
header button{flex:none}header .t{flex:1 1 40px;min-width:40px;max-width:none}
.files .bar{gap:5px}.files .bar>*{order:2}.files .bar .crumb{order:0;width:auto;flex:1 1 60%}.files .bar>button:nth-last-child(-n+2){order:1}.files .bar input{flex:1 1 90px;min-width:0}
.script_edit .bar b{flex-basis:100%}.script_edit .bar button{flex:auto}
.app .m{margin:0}
}
</style></head><body>
<header><button id="menu" aria-label="Menu">☰</button><b><svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" viewBox="0 0 1024 1024"><radialGradient id="b" cx=".32" cy=".12" r=".95"><stop offset="0.0" stop-color="#138894"/><stop offset="0.5" stop-color="#064e62"/><stop offset="1.0" stop-color="#03192e"/></radialGradient><linearGradient id="f" x1="0" y1="0" x2=".18" y2="1"><stop offset="0.0" stop-color="#ffffe4"/><stop offset="0.5" stop-color="#75ffda"/><stop offset="1.0" stop-color="#14bbbf"/></linearGradient><rect width="1024" height="1024" fill="url(#b)"/><filter id="s" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="17"/></filter><g opacity=".34" transform="translate(0 21)" filter="url(#s)"><g transform="translate(61 0) skewX(-7)"><path fill="#100329" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g opacity=".38" transform="translate(0 9)"><g transform="translate(61 0) skewX(-7)"><path fill="#190943" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(0 -3)"><g transform="translate(61 0) skewX(-7)"><path fill="white" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(61 0) skewX(-7)"><path fill="url(#f)" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></svg>XtouchPR</b><span class="t"><span id="title"></span><small id="sub"></small></span><span class="sp"></span><span class="chip" role="status" id="state"><i></i><span></span></span><button class="g" id="run"><i>▶</i><span></span></button><button id="pause"><i>❚❚</i><span></span></button><button class="x" id="stop"><i>■</i><span></span></button></header>
<nav id="nav"></nav><main id="main"></main><div id="toast" role="status"></div>
<script>
(function(){var S=[["vi","Tiếng Việt"],["en","English"],["zh-Hans","简体中文"],["zh-Hant","繁體中文"],["ja","日本語"],["ko","한국어"],["es","Español"],["pt-BR","Português (Brasil)"],["ru","Русский"],["fr","Français"],["de","Deutsch"]],l="",i,j;
function has(c){return S.some(function(s){return s[0]===c})}
try{l=localStorage.getItem("moc_lang")||""}catch(e){}
if(!has(l)){l="";var want=navigator.languages&&navigator.languages.length?navigator.languages:[navigator.language||"en"];
for(i=0;i<want.length&&!l;i++){var w=String(want[i]).toLowerCase(),p=w.split("-")[0];
if(p==="zh")l=/hant|-tw|-hk|-mo/.test(w)?"zh-Hant":"zh-Hans";else if(p==="pt")l="pt-BR";else for(j=0;j<S.length;j++)if(S[j][0]===p)l=p}
if(!l)l="en"}
window.MOC_LANG=l;window.MOC_LANGS=S;document.documentElement.lang=l;
if(l!=="vi"&&l!=="en")document.write('<script src="/moc_lang/'+l+'.js"><\/script>')})();
</script>
<script>
"use strict";
(function(){
var store={get:function(s,k){try{return window[s].getItem(k)||""}catch(e){return ""}},set:function(s,k,v){try{v?window[s].setItem(k,v):window[s].removeItem(k);return true}catch(e){return false}}};
// The language: the script above (WebTheme.langBoot) has chosen it and read its table. Texts are written in Vietnamese and English; the other languages are looked up by the English text (iOS/WebLang.swift).
var lang=window.MOC_LANG||"en",TR=(window.MOC_T||{}).c||{};
function L(vi,en){return lang==="vi"?vi:lang==="en"?en:typeof TR[en]==="string"?TR[en]:en}
var $=function(i){return document.getElementById(i)},main=$("main"),page=(location.pathname.replace(/^\//,"").replace(/\.html$/,"")||"script_choose"),query=new URLSearchParams(location.search);
function el(tag,at){var n=document.createElement(tag);if(at&&at.spellcheck===false)[["spellcheck","false"],["autocorrect","off"],["autocapitalize","off"],["autocomplete","off"],["data-gramm","false"],["translate","no"]].forEach(function(a){n.setAttribute(a[0],a[1])});for(var k in at||{}){var v=at[k];if(v==null||v===false)continue;if(k==="on")for(var e in v)n.addEventListener(e,v[e]);else if(k==="text")n.textContent=v;else if(k==="class")n.className=v;else if(k in n&&k!=="list"&&k!=="style")n[k]=v;else n.setAttribute(k,v)}for(var i=2;i<arguments.length;i++)[].concat(arguments[i]).forEach(function(c){if(c!=null&&c!==false)n.append(c)});return n}
function btn(text,fn,cls){return el("button",{type:"button",class:cls||"",text:text,on:{click:fn}})}
function card(title,body,extra){return el("section",{class:"card"},el("h3",{},title,el("span",{class:"sp"}),extra||null),body)}
var toastTimer;function say(t,bad){var n=$("toast");n.textContent=t;n.className="on"+(bad?" bad":"");clearTimeout(toastTimer);toastTimer=setTimeout(function(){n.className=""},bad?5000:2200)}
function fail(e){say(e&&e.message||String(e),true)}
// What did not work stays on the page, with the button that tries again; a text that fades away is not enough for it.
function strip(){return el("p",{class:"trouble",role:"alert",hidden:true})}
function trouble(at,text,again,shut){at.replaceChildren();at.hidden=!text;if(!text)return;at.append(el("span",{text:text}));if(again)at.append(btn(L("Thử lại","Retry"),again));if(shut)at.append(el("button",{type:"button",class:"icon",text:"✕","aria-label":L("Đóng","Close"),on:{click:function(){trouble(at)}}}))}
function why(e){return e&&e.message||String(e)}
function task(fn,done){return function(){return Promise.resolve().then(fn).then(function(){if(done)say(done)}).catch(fail)}}
// --- session: no password in the local network (setting of the app), otherwise it is asked for
var token=store.get("sessionStorage","moc_token"),entering=null;
function login(pw){return fetch("/api/login",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({password:pw})}).then(function(r){return r.ok?r.json():null}).then(function(j){if(!j||!j.token)return false;token=j.token;store.set("sessionStorage","moc_token",token);store.set("sessionStorage","moc_role",j.role||"");return true})}
// quiet: asked for by the page itself, again and again (state, screen, log). It never opens the question for the password a second time after the user has closed it.
var refused=false;
function enter(quiet){if(quiet&&refused)return Promise.reject(new Error(L("Cần đăng nhập","Sign in needed")));if(!entering)entering=login("").then(function(ok){return ok||ask()}).finally(function(){entering=null});return entering}
function ask(){var pw=window.prompt(L("Mật khẩu của XtouchPR","XtouchPR password"));refused=!pw;askAgain();if(!pw)return Promise.reject(new Error(L("Cần đăng nhập","Sign in needed")));return login(pw).then(function(ok){if(ok){store.set("sessionStorage","moc_asked","1");return true}say(L("Sai mật khẩu","Wrong password"),true);return ask()})}
// The question was closed without a password: the page says so and asks again when that is wanted.
function askAgain(){var n=$("signin");if(!refused){if(n)n.remove();return}if(!n){n=el("p",{class:"trouble card",role:"alert",id:"signin"});main.prepend(n)}trouble(n,L("Cần đăng nhập","Sign in needed"),task(function(){return enter().then(function(){askAgain();state();selected()})}))}
function call(path,opt,again){opt=opt||{};var h=Object.assign({},opt.headers),mine;
 return (token?Promise.resolve():enter(opt.quiet)).then(function(){mine=token;if(token)h.Authorization="Bearer "+token;return fetch(path,Object.assign({},opt,{headers:h}))}).then(function(r){if(r.status!==401||again)return r;
  if(token===mine){token="";store.set("sessionStorage","moc_token","")}                       // another request may have signed in again meanwhile
  return (token?Promise.resolve():enter(opt.quiet)).then(function(){return call(path,opt,true)})})}
function post(path,body){return call(path,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(body||{})}).then(function(r){return r.json().catch(function(){return null}).then(function(j){if(!r.ok||!j||j.code!==0)throw Object.assign(new Error(j&&(j.message||j.error)||"HTTP "+r.status),{detail:j&&j.detail});return j.data})})}
function files(dir){return post("/file_list",{directory:dir}).then(function(d){return (d&&d.list||d||[]).filter(function(f){return f.name!=="."&&f.name!==".."})})}
// The folder is looked at again before something is put there: a file that was made meanwhile must not be lost.
function there(path){var i=path.lastIndexOf("/");return files(path.slice(0,i)||"/").then(function(l){return l.filter(function(f){return f.name===path.slice(i+1)})[0]||null})}
function when(t){var d=new Date(t*1000),y=d.getFullYear()!==new Date().getFullYear();return d.toLocaleString(lang,Object.assign({month:"2-digit",day:"2-digit",hour:"2-digit",minute:"2-digit",hour12:false},y?{year:"numeric",hour:undefined,minute:undefined}:{}))}
function mini(k,t,fn,c){return symbol(btn("",fn,"icon q "+(c||"")),k,t)}
function text64(s){var b=new TextEncoder().encode(s),o="";for(var i=0;i<b.length;i+=8192)o+=String.fromCharCode.apply(null,b.subarray(i,i+8192));return btoa(o)}
function copy(t){(navigator.clipboard&&window.isSecureContext?navigator.clipboard.writeText(t):new Promise(function(ok,no){var a=el("textarea",{value:t});document.body.append(a);a.select();document.execCommand("copy")?ok():no(new Error("copy"));a.remove()})).then(function(){say(L("Đã sao chép","Copied"))}).catch(fail)}
function menu(at,items){var again=popAt===at;close();if(again)return;popAt=at;var p=el("div",{class:"pop",id:"pop"},items.filter(Boolean).map(function(i){return btn(i[0],function(){close();i[1]()},i[2])}));document.body.append(p);var r=at.getBoundingClientRect(),y=r.bottom+4;if(y+p.offsetHeight>innerHeight-6)y=Math.max(6,r.top-p.offsetHeight-4);p.style.left=Math.max(6,Math.min(r.right-p.offsetWidth,innerWidth-p.offsetWidth-6))+"px";p.style.top=y+"px";p.firstChild.focus()}
var popAt=null;function close(){var p=$("pop");popAt=null;if(p)p.remove()}
addEventListener("click",function(e){var p=$("pop");if(p&&!p.contains(e.target)&&!(popAt&&popAt.contains(e.target)))close()},true);addEventListener("scroll",close,true);addEventListener("resize",close);
addEventListener("keydown",function(e){if(e.key==="Escape")close()});
// --- menu
var I={script:"M6 3h8l4 4v14H6zM14 3v4h4",edit:"M4 20h4L19 9l-4-4L4 16z",screen:"M7 2h10v20H7zM11 19h2",log:"M5 4h14v16H5zM8 9h8M8 13h8M8 17h5",apps:"M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",dev:"M12 3v8M6.5 7a8 8 0 1 0 11 0",key:"M14 10a4 4 0 1 0-3 3l2 2h2v2h2v2h3v-3l-6-6z",color:"M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.500 6-11 6-11z",dict:"M5 5h14M12 5v14M8 19h8",cc:"M3 5h12v9H3zM15 9h6v11h-6zM6 18h6",vol:"M4 9v6h4l5 4V5L8 9zM17 9a4 4 0 0 1 0 6",boot:"M12 2c4 3 5 7 5 11l2 3-4 1-3 4-3-4-4-1 2-3c0-4 1-8 5-11z",conf:"M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4",up:"M12 16V4M7 9l5-5 5 5M4 20h16",info:"M12 11v6M12 7v.1M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z"};
Object.assign(I,{script:"M4 5h16v14H4zM7 9l3 3-3 3m6 0h4",dir:"M2 6q0-2 2-2h6l2 3h8q2 0 2 2v9q0 2-2 2H4q-2 0-2-2z",lua:"M7 7l-5 5 5 5m10-10 5 5-5 5M14 4l-4 16",img:"M3 3h18v18H3zM3 17l6-6 5 5 3-3 4 4M15 8h1",xpp:"M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5m-9 5v10",home:"M3 10l9-8 9 8v11h-7v-7h-4v7H3z",lock:"M5 10h14v11H5zM8 10V7a4 4 0 0 1 8 0v3",minus:I.vol+"M17 12h5",plus:I.vol+"M17 12h5m-2.5-2.5v5",type:"M2 5h20v14H2zM6 9h.2M10 9h.2M14 9h.2M18 9h.2M8 15h8",refresh:"M20 10a8 8 0 1 0 0 5M20 4v6h-6",menu:"M3 6h18M3 12h18M3 18h18",run:"M6 3l14 9-14 9z",pause:"M8 5v14M16 5v14",stop:"M5 5h14v14H5z",copy:"M8 8h12v12H8zM4 16V4h12",rotl:"M4 4v6h6M5 15a8 8 0 1 0 1-8l-2 3",rotr:"M20 4v6h-6M19 15a8 8 0 1 1-1-8l2 3"});
function svg(k){var a=document.createElementNS("http://www.w3.org/2000/svg","svg");a.setAttribute("viewBox","0 0 24 24");a.setAttribute("class","ui");a.setAttribute("aria-hidden","true");var p=document.createElementNS(a.namespaceURI,"path");p.setAttribute("d",I[k]||I.log);a.append(p);return a}
function symbol(b,k,t){b.title=t;b.setAttribute("aria-label",t);b.replaceChildren(svg(k));return b}
symbol($("menu"),"menu",L("Danh mục","Menu"));
["run","pause","stop"].forEach(function(k){$(k).firstChild.replaceChildren(svg(k))});
var M=[[L("Điều khiển","Control"),[["script_choose","script",L("Script","Scripts")],["script_edit","edit",L("Soạn mã","Editor")],["screen","screen",L("Màn hình","Screen")],["log","log",L("Nhật ký","Log")]]],
[L("Công cụ","Tools"),[["picker","color",L("Lấy màu, toạ độ","Colour picker")],["matrix_dict","dict",L("Từ điển chữ","Glyph dictionary")],["cc","cc",L("Nhiều thiết bị","Many devices")]]],
[L("Thiết bị","Device"),[["applist","apps",L("Ứng dụng","Apps")],["xxtouch_service","dev",L("Thiết bị","Device")],["user_conf","conf",L("Cài đặt","Settings")],["upgrade","up",L("Cập nhật","Update")]]]];
// addresses of the original whose content stands on one page here
var entry={xxtouch_auth:"xxtouch_service",about:"xxtouch_service",action_conf:"user_conf",startup_conf:"user_conf",encript:"script_choose"}[page]||page;
var here="";M.forEach(function(g){$("nav").append(el("h4",{text:g[0]}));g[1].forEach(function(p){var a=el("a",{href:"/"+p[0]+".html",class:p[0]===entry?"on":""});a.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="'+I[p[1]]+'"/></svg>';a.append(p[2]);if(p[0]===entry){here=p[2];a.setAttribute("aria-current","page")}$("nav").append(a)})});
(function(){var b=el("div",{class:"themes",role:"group","aria-label":L("Giao diện","Theme")}),now=store.get("localStorage","moc_theme");[["",L("Tự động","Auto")],["light",L("Sáng","Light")],["dark",L("Tối","Dark")]].forEach(function(t){b.append(el("button",{type:"button",text:t[1],"aria-pressed":String(t[0]===now),on:{click:function(){store.set("localStorage","moc_theme",t[0]);location.reload()}}}))});$("nav").append(b);
 var mine=store.get("localStorage","moc_lang"),pick=el("select",{class:"lang","aria-label":L("Ngôn ngữ","Language"),on:{change:function(){store.set("localStorage","moc_lang",pick.value);location.reload()}}},[["",L("Tự động","Auto")]].concat(window.MOC_LANGS||[]).map(function(t){return el("option",{value:t[0],text:t[1]})}));pick.setAttribute("translate","no");pick.value=(window.MOC_LANGS||[]).some(function(t){return t[0]===mine})?mine:"";$("nav").append(pick);
 if(store.get("sessionStorage","moc_asked"))$("nav").append(btn(L("Đăng xuất","Sign out"),signOut,"out"))})();
// This tab forgets its session at once; the phone is told, and when it does not say yes that is shown: the session may live on there.
var leaving="";
function signOut(){var stop=window.AbortController?new AbortController():null,t=setTimeout(function(){if(stop)stop.abort()},6000);leaving=token||leaving;token="";refused=true;["moc_token","moc_role","moc_asked"].forEach(function(k){store.set("sessionStorage",k,"")});
 (leaving?fetch("/api/logout",{method:"POST",headers:{Authorization:"Bearer "+leaving},signal:stop?stop.signal:undefined}):Promise.resolve({ok:true})).then(function(r){if(!r.ok&&r.status!==401)throw new Error("HTTP "+r.status);location.href="/"}).catch(function(){var n=$("signout")||el("p",{class:"trouble card",role:"alert",id:"signout"});main.prepend(n);trouble(n,L("Đã đăng xuất ở trang này, nhưng máy chưa xác nhận.","Signed out on this page, but the phone has not confirmed it."),signOut)}).then(function(){clearTimeout(t)})}
$("title").textContent=here;document.title=here+" · XtouchPR";$("menu").onclick=function(){$("nav").classList.toggle("open")};main.addEventListener("click",function(){$("nav").classList.remove("open")});
// --- state and the three buttons of the header
var running=false,paused=false,chosen="";function word(id,t){$(id).lastChild.textContent=t;$(id).setAttribute("aria-label",t)}word("run",L("Chạy","Run"));word("stop",L("Dừng","Stop"));
// Only the newest question counts, whatever order the answers come in. The page asks again and again, but never a second time while one is on its way: a phone that sleeps would be left with a row of them.
var asked=0,polling=0,rounds=0,acting={};
function state(poll){if(poll&&polling)return Promise.resolve();var me=++asked,stop=window.AbortController?new AbortController():null,t=setTimeout(function(){if(stop)stop.abort();if(polling===me)polling=0},8000);polling=me;
 return call("/api/status",{quiet:!!poll,signal:stop?stop.signal:undefined}).then(function(r){if(!r.ok)throw 0;return r.json()}).then(function(j){if(me===asked){running=!!j.running;paused=!!j.paused;show()}}).catch(function(){if(me===asked){$("state").className="chip";$("state").lastChild.textContent=$("sub").textContent=L("Mất kết nối","Not connected")}}).then(function(){clearTimeout(t);if(polling===me)polling=0})}
function show(){$("state").className="chip"+(running?" on":"");$("state").lastChild.textContent=running?(paused?L("Tạm dừng","Paused"):L("Đang chạy","Running"))+(chosen?" · "+chosen.split("/").pop():""):chosen?chosen.split("/").pop():L("Sẵn sàng","Ready");$("state").title=$("sub").textContent=$("state").lastChild.textContent;$("sub").className=running?"on":"";$("run").disabled=running||!!acting.run;$("stop").disabled=!running;$("pause").disabled=!running||!!acting.pause;$("pause").firstChild.replaceChildren(svg(paused?"run":"pause"));word("pause",paused?L("Tiếp tục","Resume"):L("Tạm dừng","Pause"))}
var onChosen=null,which=0,reported="";
function selected(quiet){var me=++which;return call("/get_selected_script_file",{method:"POST",headers:{"Content-Type":"application/json"},body:'{"path":true}',quiet:!!quiet}).then(function(r){return r.json()}).then(function(j){if(me!==which||!j||j.code!==0)return chosen;var d=j.data,now=d&&(d.filename||d)||"";if(typeof now!=="string")now="";reported=d&&d.path||"";if(reported.indexOf(home+"/")===0)now=reported.slice(home.length);if(now&&!/^\/?lua\//.test(now)&&now[0]!=="/")now="/lua/scripts/"+now;
 if(now!==chosen){chosen=now;show();if(onChosen)onChosen()}return chosen}).catch(function(){return chosen})}
function short(p){return p.replace(/^\/?lua\/scripts\//,"")}
// The phone looks for a name in lua/scripts first: a file elsewhere is named with its whole path, else one of the same name there would be taken for it.
function whole(p){return /^\/?lua\/scripts\//.test(p)?short(p):p.indexOf(home+"/")===0?p:home+(p[0]==="/"?"":"/")+p}
// The script is named in the request: what was chosen meanwhile, here or on the phone, is never run in its place.
function launch(p){return begin({filename:whole(p)})}
// The button in the head: the script shown there, by its whole path. The phone refuses when another one is chosen by now.
function launchShown(){return begin({filename:reported,reported:true}).catch(function(e){if(e.detail==="selection changed")e=new Error(L("Script được chọn vừa đổi, chưa chạy gì. Hãy bấm Chạy lại.","The chosen script has changed, nothing was run. Press Run again."));throw e})}
function begin(what){return post("/launch_script_file",what).then(function(){say(L("Đã chạy","Started"));setTimeout(state,300)})}
function order(k,fn){return task(function(){if(acting[k])return;acting[k]=true;show();return fn().then(function(){return new Promise(function(ok){setTimeout(ok,200)}).then(function(){return state()})},function(e){selected();return state().then(function(){throw e})}).finally(function(){acting[k]=false;show()})})}
$("run").onclick=order("run",function(){return launchShown()});$("stop").onclick=order("stop",function(){return post("/stop_script")});$("pause").onclick=order("pause",function(){return post(paused?"/resume_script":"/pause_script")});
show();state().then(function(){return selected()});setInterval(function(){if(document.hidden||leaving)return;state(true);if(++rounds%2===0)selected(true)},2500);
document.addEventListener("visibilitychange",function(){if(!document.hidden&&!leaving){polling=0;state(true);selected(true)}});
// --- live screen: pictures one after the other, touches in the order they were made
var WHEEL={step:[100,25,400,25],more:[0,0,200,25],time:[0,0,800,10],back:[0,0,20,1],brake:[0,0,500,10],wait:[90,40,300,10]};                 // value unless chosen, least, most, step
function wheelSet(){var a={},o={};try{a=JSON.parse(store.get("localStorage","moc_wheel_set"))||{}}catch(e){}Object.keys(WHEEL).forEach(function(k){var w=WHEEL[k],n=+a[k];o[k]=a[k]!=null&&isFinite(n)?Math.max(w[1],Math.min(w[2],n)):w[0]});return o}
function live(wide,keysOnly){
 var img=el("img",{class:"phone",alt:L("Màn hình thiết bị","Device screen"),draggable:false}),scale=wide?.6:.4,old="",tail=Promise.resolve(),down=false,last=0,pic=[0,0];
 function put(b,then){var u=URL.createObjectURL(b);img.onload=img.onerror=function(){if(old)URL.revokeObjectURL(old);old=u;if(img.naturalWidth&&img.naturalHeight)pic=[img.naturalWidth,img.naturalHeight];if(rot&1&&pic[0]&&pic[0]/pic[1]!==ratio)fit();then()};img.src=u}
 function away(){return document.hidden||!img.isConnected&&img.dataset.seen}
 function next(){if(document.hidden){document.addEventListener("visibilitychange",next,{once:true});return}if(away()){setTimeout(next,600);return}img.dataset.seen=1;if(flow<2){stream();return}
  var stop=window.AbortController?new AbortController():null,late=setTimeout(function(){if(stop)stop.abort()},20000);
  call("/snapshot?ext=jpg&compress=0.6&zoom="+scale+"&t="+Date.now(),{quiet:true,signal:stop?stop.signal:undefined}).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){clearTimeout(late);put(b,function(){setTimeout(next,wide?40:350)})}).catch(function(){clearTimeout(late);setTimeout(next,1500)})}
 // The view takes its pictures from one answer without end (/api/screen/stream: 4 bytes of length, then the JPEG; length 0 = nothing new). Only the newest one is shown when several have come.
 // flow: streams in a row that brought no picture. After two of them the page asks for picture after picture, as every phone knows it.
 var flow=0;
 function stream(){var stop=window.AbortController?new AbortController():null,got=false,busy=false,wait=null,parts=[],size=0,over=false,dog=setInterval(function(){if(away()||Date.now()-heard>20000)end()},1000),heard=Date.now();
  function end(){if(over)return;over=true;clearInterval(dog);document.removeEventListener("visibilitychange",gone);flow=got||away()?0:flow+1;if(stop)stop.abort();setTimeout(next,got?300:0)}
  function gone(){if(document.hidden)end()}document.addEventListener("visibilitychange",gone);
  function shown(){busy=false;if(wait&&!over){var b=wait;wait=null;show(b)}}
  function show(b){busy=true;put(new Blob([b],{type:"image/jpeg"}),shown)}
  function take(d){heard=Date.now();parts.push(d);size+=d.length;if(size<4||parts.length>1&&size<need)return;var all=parts[0];if(parts.length>1){all=new Uint8Array(size);var at=0;parts.forEach(function(p){all.set(p,at);at+=p.length})}
   var i=0,n,last=null;while(all.length-i>=4){n=(all[i]*16777216)+(all[i+1]<<16|all[i+2]<<8|all[i+3]);if(n>33554432)throw new Error("stream");if(all.length-i-4<n)break;if(n)last=all.slice(i+4,i+4+n);i+=4+n}
   need=all.length-i>=4?4+n:4;all=all.subarray(i);parts=all.length?[all]:[];size=all.length;if(last){got=true;flow=0;if(busy)wait=last;else show(last)}}
  var need=4;
  call("/api/screen/stream?compress=0.6&zoom="+scale+(wide?"":"&every=400"),{quiet:true,signal:stop?stop.signal:undefined}).then(function(r){if(!r.ok||!r.body||!/octet-stream/.test(r.headers.get("Content-Type")||""))throw 0;var rd=r.body.getReader();(function read(){rd.read().then(function(x){if(x.done||over)throw 0;take(x.value);read()}).catch(function(){rd.cancel().catch(function(){});end()})})()}).catch(end)}
 // pic: size of the last picture that was shown. While the next one is taken in, the browser gives 0 for the image: a touch made in that moment must not be lost.
 // The picture turned by quarters (moc_rot: 1 = to the right, 3 = to the left). Sideways it lies in a box as wide as the column; a place on it is counted back to the screen as the phone holds it.
 var rot=wide?(+store.get("localStorage","moc_rot")||0)&3:0,ratio=0,wideNow=0,turn=el("div",{class:"turn"},img);
 function fit(){var odd=rot&1,a=pic[0]?pic[0]/pic[1]:.5625;ratio=a;turn.classList.toggle("side",!!odd);var host=turn.closest(".live");if(host)host.classList.toggle("side",!!odd);
  if(!odd){turn.style.height="";img.style.cssText=rot?"transform:rotate(180deg)":"";return}
  var w=Math.min(turn.clientWidth,Math.max(200,(innerHeight-190)/a));turn.style.height=Math.round(w*a)+"px";img.style.cssText="position:absolute;left:50%;top:50%;max-width:none;margin:0;width:"+Math.round(w*a)+"px;height:"+Math.round(w)+"px;transform:translate(-50%,-50%) rotate("+(rot===1?90:-90)+"deg)"}
 function turnBy(d){rot=rot+d&3;store.set("localStorage","moc_rot",rot?String(rot):"");fit()}
 function at(cx,cy){var r=img.getBoundingClientRect(),w=pic[0]/scale,h=pic[1]/scale,u=(cx-r.left)/r.width,v=(cy-r.top)/r.height,f=rot===1?[v,1-u]:rot===2?[1-u,1-v]:rot===3?[1-v,u]:[u,v];
  return w?{x:Math.max(0,Math.min(w-1,f[0]*w)),y:Math.max(0,Math.min(h-1,f[1]*h))}:null}
 function send(phase,e){var p=at(e.clientX,e.clientY);if(!p)return;tail=tail.then(function(){return post("/touch",{phase:phase,x:p.x,y:p.y})}).catch(fail)}
 // Hardware mouse: the mouse over the picture is a pointer device of the phone (/api/mouse). Ways and buttons wait in a row and go one request after the other; ways made meanwhile are added up.
 var mouse=false,way=[0,0,0,0],clicks=[],going=false,held=0,seen=null,finger=null,turned2=[0,0];
 function locked(){return document.pointerLockElement===img}
 function pump(){if(going||!mouse)return;var b={};if(clicks.length)b.buttons=clicks.shift();["dx","dy","wheel","pan"].forEach(function(k,i){var n=Math.trunc(Math.max(-(i<2?4000:127),Math.min(i<2?4000:127,way[i])));if(n){b[k]=n;way[i]-=n}});
  if(!Object.keys(b).length)return;going=true;post("/api/mouse",b).then(function(){going=false;pump()},function(e){going=false;setMouse(false);fail(e)})}
 function moved(dx,dy){var d=rot===1?[dy,-dx]:rot===2?[-dx,-dy]:rot===3?[-dy,dx]:[dx,dy];way[0]+=d[0];way[1]+=d[1];pump()}
 function button(m){m&=7;if(m!==held){held=m;clicks.push(m);pump()}}
 function setMouse(v){if(mouse===!!v)return;if(!v){way=[0,0,0,0];clicks=[];held=0;if(locked())document.exitPointerLock();post("/api/mouse",{off:true}).catch(function(){})}mouse=!!v;img.classList.toggle("mouse",mouse);if(api.changed)api.changed(mouse)}
 document.addEventListener("pointerlockchange",function(){if(mouse&&!locked())button(0)});
 img.addEventListener("pointerdown",function(e){e.preventDefault();
  if(mouse){if(e.pointerType!=="mouse"){img.setPointerCapture(e.pointerId);finger={x:e.clientX,y:e.clientY,t:e.timeStamp,far:0};return}
   if(img.requestPointerLock&&!locked()){img.requestPointerLock();return}if(!locked())img.setPointerCapture(e.pointerId);button(e.buttons);return}
  img.setPointerCapture(e.pointerId);down=true;send("down",e)});
 img.addEventListener("pointermove",function(e){
  if(mouse){if(finger){var fx=e.clientX-finger.x,fy=e.clientY-finger.y;finger.x=e.clientX;finger.y=e.clientY;finger.far+=Math.abs(fx)+Math.abs(fy);moved(fx*1.5,fy*1.5);return}if(e.pointerType!=="mouse")return;
   if(locked())moved(e.movementX,e.movementY);else if(!img.requestPointerLock){if(seen)moved(e.clientX-seen[0],e.clientY-seen[1]);seen=[e.clientX,e.clientY]}return}
  if(down&&e.timeStamp-last>30){last=e.timeStamp;send("move",e)}});
 img.addEventListener("pointerleave",function(){seen=null});
 ["pointerup","pointercancel"].forEach(function(n){img.addEventListener(n,function(e){
  if(mouse){if(finger){var f=finger;finger=null;if(n==="pointerup"&&f.far<8&&e.timeStamp-f.t<350){clicks.push(1,0);pump()}}else if(e.pointerType==="mouse"&&(locked()||!img.requestPointerLock))button(e.buttons);return}
  if(down){down=false;send("up",e)}})});img.addEventListener("contextmenu",function(e){e.preventDefault()});
 function key(name){return task(function(){return post("/press",{key:name})})}
 // The wheel over the picture: the steps of one turn become one swipe at that place, or steps of the wheel of the hardware mouse. moc_wheel: "0" off, "n" the other direction.
 // moc_wheel_set (WHEEL): step, per cent of the way; more, how much further a quick turn goes; time, ms the swipe lasts (0: as quick as the phone answers); back, pixels the finger goes back before it leaves; brake, ms the finger rests before it leaves (the list stops there instead of running on); wait, ms that belong to one turn.
 var turned=0,turnAt=null,turnTimer=0;
 img.addEventListener("wheel",function(e){var m=store.get("localStorage","moc_wheel");if(!wide||m==="0")return;e.preventDefault();var s=m==="n"?-1:1,W=wheelSet(),k=(e.deltaMode?1:1/40)*W.step/100;
  if(mouse){turned2[0]-=e.deltaY*k*s;turned2[1]+=e.deltaX*k*s;[0,1].forEach(function(i){var n=Math.trunc(turned2[i]);if(n){turned2[i]-=n;way[2+i]+=n}});pump();return}
  turned+=(e.deltaMode?e.deltaY*40:e.deltaY)*s;turnAt=e;clearTimeout(turnTimer);
  turnTimer=setTimeout(function(){var r=img.getBoundingClientRect(),d=turned*W.step/100*(1+W.more/100*Math.min(3,Math.abs(turned)/400));turned=0;if(!d)return;
   var y=Math.max(r.top+1,Math.min(r.bottom-2,turnAt.clientY)),y2=Math.max(r.top+1,Math.min(r.bottom-2,y-Math.max(-r.height*.4,Math.min(r.height*.4,d*1.5)))),a=at(turnAt.clientX,y),b=at(turnAt.clientX,y2);if(!a||!b)return;
   var n=Math.max(4,Math.min(20,Math.round(W.time/30))),way=Math.hypot(b.x-a.x,b.y-a.y),end=1-(way?Math.min(W.back,way/2)/way:0),began=0;
   function go(p,i){return function(){return post("/touch",{phase:p,x:a.x+(b.x-a.x)*i,y:a.y+(b.y-a.y)*i})}}
   function rest(ms){return function(){return ms>0?new Promise(function(ok){setTimeout(ok,ms)}):0}}
   // Each step has its time from the start of the swipe: what the phone needs to answer is part of it.
   function step(i){return function(){return rest(began+W.time*i/n-Date.now())()}}
   tail=tail.then(go("down",0)).then(function(){began=Date.now()});for(var i=1;i<=n;i++){if(W.time)tail=tail.then(step(i));tail=tail.then(go("move",i/n))}
   if(end<1)tail=tail.then(go("move",end));if(W.brake)tail=tail.then(rest(W.brake)).then(go("move",end));tail=tail.then(go("up",end)).catch(fail)},W.wait)},{passive:false});
 if(wide){if(window.ResizeObserver)new ResizeObserver(function(){var w=turn.clientWidth;if(rot&1&&w!==wideNow){wideNow=w;requestAnimationFrame(fit)}}).observe(turn);else addEventListener("resize",fit);addEventListener("pagehide",function(){setMouse(false)})}
 next();var api=el("div",{},turn,el("div",{class:"keys"},btn("Home",key("HOMEBUTTON")),btn(L("Khoá","Lock"),key("LOCK")),btn("Vol −",key("VOLUMEDOWN")),btn("Vol +",key("VOLUMEUP")),keysOnly?null:btn(L("Gõ chữ…","Type…"),task(function(){var t=prompt(L("Chữ gửi tới ô đang nhập","Text for the focused field"));if(t)return type_(t)})),
  wide?mini("rotl",L("Xoay trái 90°","Rotate left 90°"),function(){turnBy(-1)}):null,wide?mini("rotr",L("Xoay phải 90°","Rotate right 90°"),function(){turnBy(1)}):null));
 api.setMouse=setMouse;if(rot)requestAnimationFrame(fit);return api}
// --- log stream
// JSON that a script logs as it came: its \\n, \\t, \\/ and \\u1ea1 are shown as what they mean. The file keeps the text.
function readable(t){return /["{\[].*\\[nrtu\/]/.test(t)?t.replace(/\\u([\da-f]{4})/gi,function(a,h){return String.fromCharCode(parseInt(h,16))}).replace(/\\r\\n|\\n/g,"\n    ").replace(/\\t/g,"    ").replace(/\\\//g,"/"):t}
// The device ends a stream after half an hour, or when the application starts again, and sends the last lines once more to a new one: those that stand here already are left out.
function logs(big){var box=el("div",{class:"logs"+(big?" big":"")}),hold=false,all=0,seen=[],fresh=null;box.setAttribute("translate","no");
 function wipe(){box.textContent="";all=0}
 function add(t){if(fresh){fresh.push(t);return}seen.push(t);if(seen.length>8)seen.shift();put(t)}
 function settle(){var l=fresh||[],i=seen.length?l.length-1:-1;fresh=null;while(i>=0&&!seen.every(function(t,k){var n=i-seen.length+1+k;return n<0||l[n]===t}))i--;l.slice(i+1).forEach(add)}
 function put(t){if(hold)return;var end=box.scrollTop+box.clientHeight>box.scrollHeight-30;box.append(el("div",{text:readable(t),class:/⛔|error|lỗi/i.test(t)?"e":""}));if(++all>3000){box.firstChild.remove();all--}if(end)box.scrollTop=box.scrollHeight}
 // One stream at a time, none while nobody looks: the phone has four of them for everybody. It says something every 15 seconds; 50 without a word mean that the line is dead, though the browser does not know yet.
 var run=0,ctl=null,timer=0,dog=0,join=0;
 function stop(){run++;[timer,dog,join].forEach(clearTimeout);if(ctl)ctl.abort();ctl=null;if(fresh)settle()}
 function open(){stop();if(document.hidden)return;var me=run;ctl=window.AbortController?new AbortController():null;
  function again(ms){if(me!==run)return;stop();timer=setTimeout(open,ms)}
  function beat(){clearTimeout(dog);dog=setTimeout(function(){again(0)},50000)}
  beat();call("/api/log/stream"+(seen.length?"?last=500":""),{quiet:true,signal:ctl?ctl.signal:undefined}).then(function(r){if(me!==run)return;if(!r.ok||!r.body)throw 0;var rd=r.body.getReader(),dec=new TextDecoder(),buf="",name="";if(seen.length){fresh=[];join=setTimeout(settle,500)}
   (function read(){rd.read().then(function(x){if(me!==run){rd.cancel().catch(function(){});return}if(x.done)throw 0;beat();buf+=dec.decode(x.value,{stream:true});var i;while((i=buf.indexOf("\n"))>=0){var l=buf.slice(0,i).replace(/\r$/,"");buf=buf.slice(i+1);if(l.indexOf("event:")===0)name=l.slice(6).trim();else if(!l)name="";else if(l.indexOf("data:")===0){var d=l.slice(5).replace(/^ /,"");if(name==="clear"){wipe();seen=[];if(fresh)fresh=[]}else if(name==="dropped")put("… ("+d+L(" dòng bị bỏ qua)"," lines skipped)"));else if(!name)add(d)}}read()}).catch(function(){again(2000)})})()}).catch(function(){again(3000)})}
 document.addEventListener("visibilitychange",function(){if(document.hidden)stop();else open()});addEventListener("pagehide",stop);addEventListener("pageshow",function(e){if(e.persisted)open()});
 open();return{box:box,hold:function(v){hold=v},clear:wipe}}
var P={};
// --- scripts
P.script_choose=function(){
 var dir=query.get("path")||"/lua/scripts",list=el("div",{class:"list"}),crumb=el("div",{class:"crumb"}),filter=el("input",{placeholder:L("Tìm…","Search…"),type:"search","aria-label":L("Tìm","Search"),on:{input:draw}}),items=[],ready=false,turn=0,lost=strip(),unsent=el("div"),drop,head=el("div",{class:"labels"}),
  only=store.get("localStorage","moc_only")!=="0",sort=(store.get("localStorage","moc_sort")||"date-").match(/^(name|size|date)([+-])$/)||["","date","-"],by=sort[1],up_=sort[2]==="+";
 var BIN=/^(zip|gz|7z|tar|deb|ipa|tipa|db|sqlite|dylib|nb|onnx|mlmodel|mp3|m4a|wav|mp4|mov|pdf|ttf|otf|dat|bin|xxt)$/;
 function under(d,n){return (d==="/"?"":d)+"/"+n}
 function join(n){return under(dir,n)}
 function edit(p){location.href="/script_edit.html?file="+encodeURIComponent(p)}
 function kind(f){var d=f.mode==="directory",x=d?"dir":(/\.([^.]+)$/.exec(f.name)||["",""])[1].toLowerCase();if(d&&/\.xpp$/i.test(f.name))x="xpp";return{dir:d,x:x,run:/^(lua|xxt|xpp)$/.test(x),img:/^(png|jpe?g|gif|bmp|webp)$/.test(x)}}
 // Only the answer to the newest question is shown, and no row of the folder that was left stays under the path of the next one.
 function load(){var me=++turn;return Promise.all([files(dir),selected()]).then(function(r){if(me!==turn)return;items=r[0];ready=true;trouble(lost);draw()},function(e){if(me!==turn)return;if(!ready)list.textContent="";trouble(lost,L("Không đọc được danh sách: ","Cannot read the list: ")+why(e),load)})}
 function go(d){dir=d||"/";filter.value="";items=[];ready=false;close();trouble(lost);list.replaceChildren(el("div",{class:"pad m",text:L("Đang tải…","Loading…")}));history.replaceState(null,"","?path="+encodeURIComponent(dir));path();load()}
 function path(){crumb.textContent="";crumb.append(btn("~",function(){go("/")}));var at="";dir.split("/").filter(Boolean).forEach(function(p){at+="/"+p;var t=at;crumb.append("/",btn(p,function(){go(t)}))})}
 function same(p){return chosen.replace(/^\//,"")===p.replace(/^\//,"")}
 onChosen=function(){[].forEach.call(list.children,function(n){if(!n.dataset.path)return;var on=same(n.dataset.path),r=n.querySelector("input[type=radio]");n.classList.toggle("sel",on);if(r)r.checked=on})};
 var picks=Promise.resolve();                                                               // choices go out one after the other: the last one made is the one that stays
 function choose(p){var mine=picks.then(function(){return post("/select_script_file",{filename:whole(p)})}).then(function(){return selected()},function(e){return selected().then(function(){onChosen();throw e})}).then(function(){onChosen()});picks=mine.catch(function(){});return mine}
 function look(f,p){return call("/download_file?filename="+encodeURIComponent(p)).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){var u=URL.createObjectURL(b),d=el("dialog",{class:"look",on:{click:function(){d.close()},close:function(){URL.revokeObjectURL(u);d.remove()}}},el("img",{src:u,alt:f.name}),el("div",{class:"m",text:f.name+" · "+size(f.size)}));document.body.append(d);d.showModal()})}
 var names=new Intl.Collator(undefined,{numeric:true}),tail=null,further=window.IntersectionObserver?new IntersectionObserver(function(es){if(tail&&es.some(function(e){return e.isIntersecting}))tail()},{rootMargin:"900px"}):null;
 function order(a,b){var d=(b.mode==="directory")-(a.mode==="directory"),v=by==="size"?a.size-b.size:by==="date"?a.modification-b.modification:0;return d||(up_?v:-v)||(by==="name"&&!up_?-1:1)*names.compare(a.name,b.name)}
 function heads(){head.textContent="";[["name",L("Tên","Name")],["size",L("Dung lượng","Size")],["date",L("Sửa lần cuối","Modified")]].forEach(function(h){head.append(el("button",{type:"button",class:"s-"+h[0],"aria-pressed":String(by===h[0]),text:h[1]+(by===h[0]?up_?" ↑":" ↓":""),on:{click:function(){if(by===h[0])up_=!up_;else{by=h[0];up_=by==="name"}store.set("localStorage","moc_sort",by+(up_?"+":"-"));draw()}}}))})}
 function draw(){heads();close();if(!ready)return;var q=filter.value.trim().toLowerCase(),hidden=0,l=[];
  items.slice().sort(order).forEach(function(f){var k=kind(f);if(f.name.toLowerCase().indexOf(q)<0)return;if(only&&!q&&!k.run&&!k.dir){hidden++;return}l.push([f,k])});
  // A folder of thousands: the rows are made as the page is scrolled to them, all at once they would hold the browser for many seconds.
  var end=el("div"),at=0;list.textContent="";list.append(end);if(further)further.disconnect();
  tail=function(){var out=document.createDocumentFragment(),to=further?Math.min(l.length,at+200):l.length;for(;at<to;at++)out.append(row(l[at][0],l[at][1]));end.before(out);if(further)further.unobserve(end);if(at<l.length)further.observe(end);else{tail=null;if(hidden)end.before(rest());end.remove()}};tail();if(!list.firstChild)list.append(el("div",{class:"pad m",text:q?L("Không tìm thấy","Nothing found"):L("Không có mục nào","Nothing here")}));
  function rest(){return btn(L("Hiện thêm ","Show ")+hidden+L(" tệp khác"," other files"),function(){only=false;store.set("localStorage","moc_only","0");all.setAttribute("aria-pressed","true");draw()},"rest")}}
 function row(f,k){
  var p=join(f.name),beside=p.slice(0,p.length-f.name.length);                               // everything in the row is about this file, wherever the page has gone meanwhile
  function runIt(){return choose(p).then(function(){return launch(p)})}
  function open(){return k.dir&&!k.run?go(p):k.run?task(function(){return choose(p)})():k.img?task(function(){return look(f,p)})():BIN.test(k.x)?more.click():edit(p)}
  var n=el("div",{class:"row"+(same(p)?" sel":""),"data-path":p},k.run?el("input",{type:"radio",name:"s",checked:same(p),"aria-label":f.name,on:{change:task(function(){return choose(p)})}}):el("span",{class:"gap"}),el("span",{class:"tag "+(k.img?"img":k.x),title:k.x.toUpperCase()},svg(k.img?"img":k.x==="json"?"lua":/^(dir|lua|xpp)$/.test(k.x)?k.x:k.x==="xxt"?"lua":"log")),
   el("span",{class:"n",tabIndex:0,role:"button",title:f.name,text:f.name,on:{click:open,dblclick:function(){if(k.x==="lua")edit(p)}}}),
   k.run&&mini("run",L("Chạy ngay","Run now"),task(runIt),"go"),!k.dir&&!k.img&&!BIN.test(k.x)&&mini("edit",L("Sửa","Edit"),function(){edit(p)}),
   el("span",{class:"m hide s-size",text:k.dir?"":size(f.size)}),el("span",{class:"m hide s-date",title:new Date(f.modification*1000).toLocaleString(lang),text:when(f.modification)}));
  var more=el("button",{class:"icon",text:"⋯","aria-label":L("Thao tác","Actions")+" "+f.name,on:{click:function(){menu(more,[k.run&&[L("Chạy ngay","Run now"),task(runIt)],!k.dir&&!BIN.test(k.x)&&!k.img&&[L("Sửa","Edit"),function(){edit(p)}],k.img&&[L("Xem","View"),task(function(){return look(f,p)})],!k.dir&&[L("Tải về","Download"),task(function(){return save(p,f.name)})],[L("Chép đường dẫn","Copy path"),function(){copy(home+p)}],
    [L("Đổi tên","Rename"),task(function(){var t=prompt(L("Tên mới","New name"),f.name);if(t&&t!==f.name)return post("/rename_file",{filename:p,newfilename:beside+t}).then(load)})],
    [L("Xoá","Delete"),task(function(){if(confirm(k.dir?L("Xoá thư mục ","Delete the folder ")+f.name+L(" và mọi thứ bên trong?"," and everything in it?"):L("Xoá ","Delete ")+f.name+"?"))return post(k.dir?"/rmdir":"/remove_file",k.dir?{directory:p}:{filename:p}).then(load)}),"d"]])}}});
  n.querySelector(".n").onkeydown=function(e){if(e.key==="Enter"||e.key===" "){e.preventDefault();this.click()}};n.append(more);return n}
 // What was dropped, folders opened: {list: [{name, rel: path below the folder shown, file}], lost: what the browser could not read}. A browser without entries gives the files as they are.
 function dropped(dt){var es=[].map.call(dt.items||[],function(i){return i.webkitGetAsEntry&&i.webkitGetAsEntry()}).filter(Boolean);if(!es.some(function(e){return e.isDirectory}))return Promise.resolve({list:[].slice.call(dt.files),lost:[]});
  var out=[],lost=[];function walk(e,pre){if(e.isFile)return new Promise(function(ok){e.file(function(f){out.push(pre?{name:f.name,rel:pre+f.name,file:f}:f);ok()},function(){lost.push(pre+e.name);ok()})});
   var rd=e.createReader();function more(){return new Promise(function(ok){rd.readEntries(ok,function(){lost.push(pre+e.name+"/");ok([])})}).then(function(l){return l.length?l.reduce(function(p,c){return p.then(function(){return walk(c,pre+e.name+"/")})},Promise.resolve()).then(more):null})}return more()}
  return es.reduce(function(p,e){return p.then(function(){return walk(e,"")})},Promise.resolve()).then(function(){return{list:out,lost:lost}})}
 // base: the folder that was open when the files were given; they go there wherever the page goes meanwhile. One lot after the other.
 var lots=Promise.resolve(),sending=0;
 addEventListener("beforeunload",function(e){if(sending){e.preventDefault();e.returnValue=""}});
 function up(l,base,lost){deliver([].map.call(l,function(f){return{to:f.rel||f.webkitRelativePath||f.name,file:f.file||f}}),base,lost||[])}
 // at: the message of this lot, with its own Retry; it stays until it is tried again or closed, whatever becomes of the other lots.
 function deliver(a,base,lost,at){if(at)trouble(at);sending++;lots=lots.then(function(){return send(a,base,lost,at||unsent.appendChild(strip()))}).catch(fail).then(function(){sending--})}
 function overwrite(a){return confirm(a.map(function(f){return f.to}).slice(0,8).join("\n")+(a.length>8?"\n…":"")+"\n\n"+L("Đã có trên máy. Ghi đè?","Already on the device. Overwrite?"))}
 // Names that are taken are asked for once, before anything is sent. Everything else is sent as new only (If-None-Match), so a file that is there after all, or in a folder below, is not replaced: those are asked for together at the end.
 function send(a,base,lost,at){var n=0,q=a.slice(),taken=[],left=[],said="",made={};
  function step(f){var parts=f.to.split("/").slice(0,-1),way="",dirs=Promise.resolve(),over=[];say(L("Đang tải lên ","Uploading ")+f.to+"…");
   parts.forEach(function(d){way+=(way?"/":"")+d;var p=under(base,way);over.push(p);if(!made[p])dirs=dirs.then(function(){return post("/mkdir",{directory:p}).then(function(){made[p]=1},function(){})})});       // one that is there already is refused as well: the file will tell
   return dirs.then(function(){return call("/api/file?path="+encodeURIComponent(under(base,f.to)),{method:"PUT",headers:f.over?{}:{"If-None-Match":"*"},body:f.file})}).then(function(r){
     if(r.ok){n++;over.forEach(function(p){made[p]=1});return}if(r.status===412&&!f.over){taken.push(f);return}
     return r.json().catch(function(){return{}}).then(function(j){left.push(f);said=f.to+": "+(j.message||"HTTP "+r.status);if(r.status===401||r.status===403){left=left.concat(q);q=[]}})},
    function(e){left=left.concat(f,q);q=[];said=f.to+": "+why(e)})}                         // no line to the phone: the others would only fail one by one
  return files(base).then(function(now){var old=q.filter(function(f){return !f.over&&f.to.indexOf("/")<0&&now.some(function(x){return x.name.normalize()===f.to.normalize()})});
   if(old.length){if(overwrite(old))old.forEach(function(f){f.over=true});else q=q.filter(function(f){return old.indexOf(f)<0})}},function(e){left=q;q=[];said=why(e)}).then(function(){return new Promise(function(done){(function go_(){
    if(q.length){step(q.shift()).then(go_,function(e){said=why(e);go_()});return}
    if(taken.length){var t=taken;taken=[];if(overwrite(t)){t.forEach(function(f){f.over=true});q=t;go_();return}}done()})()})}).then(function(){
    say(n+L(" tệp đã tải lên"," files uploaded"),left.length>0);
    trouble(at,[left.length?left.length+L(" tệp chưa tải lên"," files not uploaded")+". "+said:"",lost.length?L("Không đọc được, đã bỏ qua: ","Could not be read, skipped: ")+lost.slice(0,8).join(", ")+(lost.length>8?"…":""):""].filter(Boolean).join("\n"),left.length?function(){deliver(left,base,[],at)}:null,true);if(at.hidden)at.remove();
    if(n||base===dir)return load()})}
 function make(folder){var n=prompt(folder?L("Tên thư mục","Folder name"):L("Tên tệp","File name"),folder?"":"script.lua");if(!n)return;if(folder)return post("/mkdir",{directory:join(n)}).then(load);
  if(!/\.[^.\/]+$/.test(n))n+=".lua";var p=join(n);return there(p).then(function(f){if(f)throw new Error(n+": "+L("đã có tệp tên này","this name is taken"));return post("/write_file",{filename:p,data:text64(/\.lua$/i.test(n)?"-- "+n+"\n":"")})}).then(function(){edit(p)})}
 var pick=el("input",{type:"file",multiple:true,style:"display:none",on:{change:function(){up([].slice.call(pick.files),dir);pick.value=""}}}),
  all=el("button",{type:"button",class:"tog","aria-pressed":String(!only),text:L("Mọi tệp","All files"),title:L("Hiện cả tệp không phải script","Also show files that are no scripts"),on:{click:function(){only=!only;store.set("localStorage","moc_only",only?"":"0");all.setAttribute("aria-pressed",String(!only));draw()}}});
 drop=el("div",{class:"drop"},el("div",{text:L("Thả tệp hoặc thư mục vào đây để tải lên","Drop files or folders here to upload")}));
 ["dragover","dragleave","drop"].forEach(function(n){document.addEventListener(n,function(e){e.preventDefault();drop.hidden=n!=="dragover";drop.classList.toggle("over",n==="dragover");if(n==="drop"&&e.dataTransfer.files.length){var base=dir;dropped(e.dataTransfer).then(function(d){up(d.list,base,d.lost)}).catch(fail)}})});
 addEventListener("keydown",function(e){if(e.key==="/"&&!/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)){e.preventDefault();filter.focus()}});
 document.body.append(pick,drop);drop.hidden=true;main.append(el("div",{class:"split"},el("section",{class:"card files"},el("div",{class:"bar"},crumb,el("span",{class:"sp"}),filter,all,btn(L("+ Tệp","+ File"),task(function(){return make(false)})),btn(L("+ Thư mục","+ Folder"),task(function(){return make(true)})),symbol(btn("",function(){load()}),"refresh",L("Làm mới","Refresh")),symbol(btn("",function(){pick.click()},"p"),"up",L("Tải lên","Upload"))),unsent,lost,head,list),el("div",{class:"stage"},card(L("Màn hình","Screen"),el("div",{class:"pad"},live(false)),el("a",{href:"/screen.html",text:L("Mở lớn","Enlarge"),style:"color:var(--tint);font-weight:400"})))));path();load()};
var home="/var/mobile/Media/1ferver";
function size(n){return n<1024?n+" B":n<1048576?(n/1024).toFixed(1)+" KB":(n/1048576).toFixed(1)+" MB"}
function save(path,name){return call("/download_file?filename="+encodeURIComponent(path)).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){var a=el("a",{href:URL.createObjectURL(b),download:name});document.body.append(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove()},4000)})}
// --- editor
// --- Lua colours: a transparent textarea over the coloured lines. Only the lines on screen are drawn; every line keeps the state it starts in (long string or comment), so typing in a big file stays fast.
var LUA=(function(){
 function set(s){var o=Object.create(null);s.split(" ").forEach(function(w){o[w]=1});return o}
 var KEY=set("and break do else elseif end for function goto if in local not or repeat return then until while"),CONST=set("true false nil _G _ENV _VERSION self"),
 BASE=set("assert collectgarbage dofile error getmetatable ipairs load loadfile loadstring next pairs pcall print rawequal rawget rawlen rawset require select setfenv setmetatable tonumber tostring type unpack xpcall nLog mSleep toast dialog"),
 LIB=set("string table math io os debug coroutine utf8 package bit32 bit screen touch key app device sys file image img cv dm matrix_dict json plist http https ftp socket ssl webview dialog pasteboard clipboard thread timer proc xpp xui zip lfs posix clear gps vpnconf utils color pos ui_element accelerometer gamepad mouse keyboard profile base64 crypto coreml onnxruntime ffi objc alien functor lpeg re cjson sqlite3 lsqlite3 curl lcurl websocket copas ev");
 function esc(s){return s.replace(/[&<>]/g,function(c){return c==="&"?"&amp;":c==="<"?"&lt;":"&gt;"})}
 function span(k,s){return s?'<span class="h-'+k+'">'+esc(s)+"</span>":""}
 // state: "" or "s2" / "c2" = inside a long string / comment with two "=", "q" / "a" = short string that goes on after a backslash at the end of the line
 function close(line,from,n){var e="]"+"=".repeat(n)+"]",i=line.indexOf(e,from);return i<0?-1:i+e.length}
 function short(line,i,q){for(;i<line.length;i++){if(line[i]==="\\")i++;else if(line[i]===q)return i+1}return i>line.length?-1:-2}   // -1: ends with a backslash, -2: not closed
 var TOK=/[A-Za-z_\u0080-\uffff][\w\u0080-\uffff]*|0[xX][\da-fA-F.]*(?:[pP][+-]?\d+)?|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?|::|\.\.\.?|[-+*\/%^#&~|<>=]+|\s+|[\s\S]/y;
 function line(src,state,draw){
  var out="",i=0,j,m,prev="",before="";
  if(state){
   if(state==="q"||state==="a"){j=short(src,0,state==="q"?'"':"'");if(j===-1)return[draw?span("s",src):"",state];if(j===-2)return[draw?span("s",src):"",""];if(draw)out=span("s",src.slice(0,j));i=j}
   else{var k=state[0]==="c"?"c":"s";j=close(src,0,+state.slice(1));if(j<0)return[draw?span(k,src):"",state];if(draw)out=span(k,src.slice(0,j));i=j}}
  while(i<src.length){
   var c=src[i];
   if(c==="-"&&src[i+1]==="-"){m=/^--\[(=*)\[/.exec(src.slice(i,i+80));if(m){j=close(src,i+m[0].length,m[1].length);if(j<0)return[out+(draw?span("c",src.slice(i)):""),"c"+m[1].length];if(draw)out+=span("c",src.slice(i,j));i=j;continue}return[out+(draw?span("c",src.slice(i)):""),""]}
   if(c==="["&&(m=/^\[(=*)\[/.exec(src.slice(i,i+80)))){j=close(src,i+m[0].length,m[1].length);if(j<0)return[out+(draw?span("s",src.slice(i)):""),"s"+m[1].length];if(draw)out+=span("s",src.slice(i,j));i=j;prev="x";continue}
   if(c==='"'||c==="'"){j=short(src,i+1,c);if(j<0)return[out+(draw?span("s",src.slice(i)):""),j===-1?(c==='"'?"q":"a"):""];if(draw)out+=span("s",src.slice(i,j));i=j;prev="x";continue}
   TOK.lastIndex=i;m=TOK.exec(src);var t=m[0];i=TOK.lastIndex;
   if(!draw){continue}
   if(/^\s/.test(t)){out+=t;continue}
   if(/^[A-Za-z_\u0080-\uffff]/.test(t)){
    var rest=src.slice(i),call=/^\s*(?:\(|["'{]|\[=*\[)/.test(rest),dot=prev==="."||prev===":",kind="";
    if(!dot&&KEY[t])kind="k";else if(!dot&&CONST[t])kind="n";else if(before==="function"||(dot&&before==="function."))kind="d";else if(dot)kind=call?"f":"p";
    else if(LIB[t]&&/^\s*[.:]/.test(rest))kind="l";else if(BASE[t]&&call)kind="b";else if(call)kind="f";else if(LIB[t])kind="l";
    out+=kind?span(kind,t):esc(t);before=t==="function"?"function":(before==="function"||before==="function.")&&/^\s*[.:]/.test(rest)?"function.":"";prev="w";continue}
   if(/^[\d.]*\d/.test(t)){out+=span("n",t);prev="x";before="";continue}
   if(t==="::"||/^[-+*\/%^#&~|<>=.]+$/.test(t)&&t!=="."){out+=span("o",t);prev="o";before="";continue}
   out+=esc(t);prev=t;if(t!=="."&&t!==":")before=""}
  return[out,""]}
 return{line:line}})();
function colourEditor(area,back,nums){
 // area: textarea; back: element behind it in the same place with the same font; nums: element of the line numbers. All three share one line height.
 var text=null,lines=[],states=[""],high=0,first=-1,last=-1,frame=0,inner=document.createElement("div");inner.className="h-lines";back.textContent="";back.append(inner);
 function sync(){
  if(area.value===text)return 0;
  text=area.value;var now=text.split("\n"),a=0,end=lines.length,e2=now.length;
  while(a<end&&a<e2&&lines[a]===now[a])a++;
  while(end>a&&e2>a&&lines[end-1]===now[e2-1]){end--;e2--}
  states=states.slice(0,a+1).concat(new Array(Math.max(0,e2-a)),states.slice(end+1));lines=now;
  for(var i=a;i<lines.length;i++){var next=LUA.line(lines[i],states[i]||"",false)[1];if(i>=e2-1&&states[i+1]===next)break;states[i+1]=next}
  states.length=lines.length+1;first=-1;return 1}
 function draw(){
  frame=0;sync();var h=high||(high=parseFloat(getComputedStyle(area).lineHeight)||20),pad=parseFloat(getComputedStyle(area).paddingTop)||0,top=area.scrollTop,f=Math.max(0,Math.floor((top-pad)/h)-4),l=Math.min(lines.length,f+Math.ceil(area.clientHeight/h)+9);
  if(f!==first||l!==last){var o="",g="";for(var i=f;i<l;i++){o+=(lines[i].length>4000?esc4(lines[i]):LUA.line(lines[i],states[i]||"",true)[0])+"\n";g+=(i+1)+"\n"}inner.innerHTML=o;first=f;last=l;if(nums)nums.firstChild?nums.firstChild.textContent=g:nums.append(Object.assign(document.createElement("div"),{className:"h-nums",textContent:g}))}
  var y="translateY("+(pad+first*h-top)+"px)";inner.style.transform="translate("+(-area.scrollLeft)+"px,"+(pad+first*h-top)+"px)";if(nums&&nums.firstChild){nums.firstChild.style.transform=y;nums.style.minWidth=(String(lines.length).length+2)+"ch"}}
 function esc4(s){return s.replace(/[&<>]/g,function(c){return c==="&"?"&amp;":c==="<"?"&lt;":"&gt;"})}
 function soon(){if(!frame)frame=requestAnimationFrame(draw)}
 area.addEventListener("input",soon);area.addEventListener("scroll",function(){if(frame)cancelAnimationFrame(frame);draw()});addEventListener("resize",function(){high=0;first=-1;soon()});draw();
 return function(){first=-1;soon()}}
// --- end of Lua colours
P.script_edit=function(){
 var file=query.get("file")||"",clean="",area=el("textarea",{spellcheck:false,autocapitalize:"off",autocomplete:"off","aria-label":L("Mã nguồn","Source")}),nums=el("div",{class:"nums","aria-hidden":"true"}),back=el("div",{class:"back","aria-hidden":"true"}),paint=function(){},name=el("b",{class:"n"}),L1=logs(false),stamp=0,foreign=false,ready=!file,kept=true,bad=strip(),draft=strip(),run_=btn("",task(go),"g"),
  save_=btn(L("Lưu","Save"),task(function(){return store_()},L("Đã lưu","Saved")),"p"),check_=btn(L("Kiểm cú pháp","Check"),task(function(){return call("/check_syntax",{method:"POST",body:area.value}).then(function(r){return r.json()}).then(function(j){if(j.code){var n=/:(\d+):/.exec(j.detail||j.message||"");if(n)line_(+n[1]);throw new Error(j.detail||j.message)}say(L("Cú pháp đúng","Syntax is correct"))})}));
 // Until the file has been read there is nothing to change, to save or to run: an empty field is not its text.
 function lock(){area.readOnly=!ready;save_.disabled=run_.disabled=check_.disabled=!ready}
 function mark(){name.textContent=(file&&ready&&area.value!==clean?"● ":"")+(file||L("Bản nháp","Draft"));name.title=file;run_.textContent=file?L("Lưu và chạy","Save and run"):L("Chạy","Run")}
 // The file as it was when it was opened or saved here: another program may have written it since, and a name for a new file may be taken.
 // Writes of this document go one after the other, each with the text it was asked for; then: what belongs to that very text (run it) before the next one is written.
 var work=Promise.resolve();
 function no(){var e=new Error(L("Chưa lưu","Not saved"));e.own=true;return e}
 function store_(then){if(!ready)return Promise.reject(new Error(L("Đang tải…","Loading…")));var t=area.value,p=work.then(function(){return write(t)}).then(function(){return then?then(file):null});work=p.catch(function(){});return p}
 function write(t){var to=file;if(!to){to=prompt(L("Lưu thành","Save as"),"/lua/scripts/script.lua")||"";if(to&&to.indexOf("/")<0)to="/lua/scripts/"+to;if(!to)return Promise.reject(no())}trouble(bad);
  return there(to).then(function(f){var ask=!file?f&&L(" đã có trên máy. Ghi đè?"," is already on the device. Overwrite?"):f&&stamp&&f.modification!==stamp&&L(" đã bị sửa ở nơi khác sau khi mở. Ghi đè bằng nội dung đang soạn?"," was changed elsewhere after it was opened. Overwrite it with the text shown here?");
   if(ask&&!confirm(to.split("/").pop()+ask))throw no();if(foreign&&!confirm(L("Tệp này không phải văn bản UTF-8: lưu lại sẽ làm hỏng những chỗ hiện dấu \ufffd. Vẫn lưu?","This file is no UTF-8 text: saving it damages the places that show \ufffd. Save anyway?")))throw no();
   return post("/write_file",{filename:to,data:text64(t)})}).then(function(){if(!file){file=to;store.set("sessionStorage","moc_draft","");trouble(draft);history.replaceState(null,"","?file="+encodeURIComponent(file))}clean=t;foreign=false;mark();return there(file).then(function(f){stamp=f&&f.modification},function(){stamp=-1})})      // -1: not known, asked before the next time
   .catch(function(e){if(!e.own)trouble(bad,L("Chưa lưu","Not saved")+": "+why(e),task(function(){return store_()},L("Đã lưu","Saved")));throw e})}
 function keep(){if(file)return;kept=store.set("sessionStorage","moc_draft",area.value);trouble(draft,kept||!area.value?"":L("Trình duyệt không giữ được bản nháp này. Lưu thành tệp trước khi rời trang.","The browser cannot keep this draft. Save it as a file before you leave."))}
 area.addEventListener("input",function(){mark();keep()});
 function put(t){if(area.readOnly)return;if(!document.execCommand("insertText",false,t)){area.setRangeText(t,area.selectionStart,area.selectionEnd,"end");area.dispatchEvent(new Event("input"))}}
 // whole lines of the selection through f
 function lines(f){var v=area.value,a=v.lastIndexOf("\n",area.selectionStart-1)+1,e=area.selectionEnd;if(e>area.selectionStart&&v[e-1]==="\n")e--;var b=v.indexOf("\n",e);if(b<0)b=v.length;var t=f(v.slice(a,b).split("\n")).join("\n");area.setSelectionRange(a,b);put(t);area.setSelectionRange(a,a+t.length)}
 function line_(n){var v=area.value,i=0;while(--n>0&&(i=v.indexOf("\n",i)+1));var e=v.indexOf("\n",i);area.focus();area.setSelectionRange(i,e<0?v.length:e);area.scrollTop=Math.max(0,v.slice(0,i).split("\n").length*(parseFloat(getComputedStyle(area).lineHeight)||22)-area.clientHeight/2)}
 area.addEventListener("keydown",function(e){var c=e.ctrlKey||e.metaKey,many=area.value.slice(area.selectionStart,area.selectionEnd).indexOf("\n")>=0;if(e.isComposing)return;
  if(e.key==="Tab"&&!c&&!e.altKey){e.preventDefault();if(e.shiftKey)lines(function(a){return a.map(function(l){return l.replace(/^(?: {1,4}|\t)/,"")})});else if(many)lines(function(a){return a.map(function(l){return l?"    "+l:l})});else put("    ")}
  else if(e.key==="Enter"&&!c&&!e.altKey&&!e.shiftKey){var s=area.value.slice(area.value.lastIndexOf("\n",area.selectionStart-1)+1,area.selectionStart),d=/^[ \t]*/.exec(s)[0];e.preventDefault();put("\n"+d+(/(?:\b(?:then|do|else|repeat)|\bfunction\b[^()]*\([^()]*\)|[{(])\s*$/.test(s.replace(/--.*$/,""))?"    ":""))}
  else if(c&&e.key==="/"){e.preventDefault();lines(function(a){var on=a.every(function(l){return !l.trim()||/^\s*--/.test(l)});return a.map(function(l){return on?l.replace(/^(\s*)-- ?/,"$1"):l.trim()?l.replace(/^(\s*)/,"$1-- "):l})})}
  else if(c&&e.key==="Enter"){e.preventDefault();task(go)()}
  else if(c&&e.key.toLowerCase()==="s"){e.preventDefault();if(!e.repeat)save_.click()}});
 addEventListener("beforeunload",function(e){if(file?ready&&area.value!==clean:area.value&&!kept){e.preventDefault();e.returnValue=""}});
 function go(){if(!file)return call("/spawn",{method:"POST",body:area.value}).then(function(r){return r.json()}).then(function(j){if(j.code)throw new Error(j.detail||j.message);say(L("Đã chạy","Started"));setTimeout(state,300)});return store_(function(p){return post("/select_script_file",{filename:whole(p)}).then(function(){return selected()}).then(function(){return launch(p)})})}
 main.append(el("div",{class:"stack"},el("section",{class:"card"},el("div",{class:"bar"},name,el("a",{class:"m",href:"/picker.html",target:"_blank",text:L("Lấy màu ↗","Picker ↗"),style:"color:var(--tint);text-decoration:none"}),check_,save_,run_),bad,draft,el("div",{class:"ed"},nums,el("div",{class:"code"},back,area))),card(L("Nhật ký","Log"),L1.box,btn(L("Xoá","Clear"),L1.clear))));lock();mark();paint=colourEditor(area,back,nums);
 // Code sent by the picker page in another tab. It first asks who is there (who), every editor that can take text answers with a number of its own (here), and the text goes to one of them (to), which says that it has it (done).
 if(window.BroadcastChannel){var ch=new BroadcastChannel("moc_code"),me=Math.random().toString(36).slice(2),used=Date.now();["focus","pointerdown"].forEach(function(n){addEventListener(n,function(){used=Date.now()},true)});
  ch.onmessage=function(e){var d=e.data;if(!d||!ready)return;if(d.who)ch.postMessage({here:me,ask:d.who,name:file||L("tệp mới","new file"),used:used});else if(d.to===me&&typeof d.code==="string"){area.setRangeText(d.code+"\n",area.selectionStart,area.selectionEnd,"end");area.dispatchEvent(new Event("input"));ch.postMessage({done:(file||L("tệp mới","new file")).split("/").pop(),ask:d.ask})}}}
 // Its date is read first: a change between the two is noticed at the first save.
 function read(){trouble(bad);area.placeholder=L("Đang tải…","Loading…");return there(file).then(function(f){return f?f.modification:0},function(){return -1}).then(function(at){return call("/read_file?filename="+encodeURIComponent(file)).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.arrayBuffer()}).then(function(b){var t;try{t=new TextDecoder("utf-8",{fatal:true}).decode(b)}catch(e){foreign=true;t=new TextDecoder().decode(b);say(L("Tệp không phải UTF-8: chỉ nên xem","This file is no UTF-8: better only look at it"),true)}stamp=at;area.value=t;clean=area.value;area.placeholder="";ready=true;lock();mark();paint()})}).catch(function(e){area.placeholder="";trouble(bad,L("Không mở được ","Cannot open ")+file+": "+why(e),read)})}
 if(file)read();
 else{area.value=store.get("sessionStorage","moc_draft");area.placeholder="-- "+L("gõ mã rồi bấm Chạy (Ctrl+Enter), không cần lưu","type code and press Run (Ctrl+Enter), nothing has to be saved");mark();paint();selected().then(function(f){if(f&&/\.lua$/i.test(f)&&!file)name.after(el("a",{class:"open",href:"/script_edit.html?file="+encodeURIComponent(f),text:L("Mở ","Open ")+f.split("/").pop()}))})}};
// Text goes to the phone as a small script of about 0.7 s. The next key or text waits for its end: a key would arrive before the text, a second script would be refused.
var typing=Promise.resolve();
function key_(name){return task(function(){return typing.then(function(){return post("/press",{key:name})})})}
function type_(t){var p=typing.then(function(){return type1(t)});typing=p.catch(function(){});return p}
function typedOut(until){return call("/is_running",{method:"POST"}).then(function(r){return r.json()}).then(function(j){if(j.code===3&&Date.now()<until)return new Promise(function(ok){setTimeout(ok,80)}).then(function(){return typedOut(until)})})}
function type1(t){var q="";while((t+"]"+q+"]").indexOf("]"+q+"]")<t.length)q+="=";return call("/spawn",{method:"POST",body:"sys.input_text(["+q+"["+(t[0]==="\n"?"\n":"")+t+"]"+q+"])"}).then(function(r){return r.json()}).then(function(j){if(j.code)throw new Error(j.message);return typedOut(Date.now()+15000)})}
P.screen=function(){var t=el("textarea",{rows:2,spellcheck:false,placeholder:L("Chữ gửi vào ô đang nhập trên máy","Text for the focused field on the phone"),on:{keydown:function(e){if(e.key==="Enter"&&!e.shiftKey&&!e.isComposing){e.preventDefault();send()}}}}),send=task(function(){if(t.value)return type_(t.value).then(function(){t.value=""})}),l=logs(false),
 rec=btn(L("Ghi thao tác","Record"),task(function(){var on=rec.on;asked_++;rec.disabled=true;return (on?post("/stop_record").then(function(d){show_(false);said.textContent="";said.append(el("a",{class:"open",href:"/script_edit.html?file="+encodeURIComponent(d.path),text:d.filename}))}):post("/start_record").then(function(){show_(true);said.textContent=L("Đang ghi. Chạm trên máy hoặc trên hình bên cạnh; bấm phím âm lượng cũng dừng được.","Recording. Touch the phone or the picture here; a volume button ends it too.")})).catch(function(e){return recState().then(function(){throw e})})})),said=el("p",{class:"m"}),recBad=strip(),asked_=0;
 function show_(on){rec.disabled=false;rec.on=on;rec.textContent=on?L("Dừng và lưu","Stop and save"):L("Ghi thao tác","Record");rec.classList.toggle("d",on)}
 // Whether the phone records is known only from the phone: until it has said so the button waits, and after an error it is asked again.
 function recState(quiet){var me=++asked_;if(!quiet)rec.disabled=true;return post("/record_state").then(function(d){if(me!==asked_)return;var on=!!(d&&d.recording);trouble(recBad);if(!on)said.textContent="";show_(on)},function(e){if(me!==asked_||quiet)return;rec.disabled=true;trouble(recBad,why(e),function(){recState()})})}
 recState();document.addEventListener("visibilitychange",function(){if(!document.hidden&&!rec.disabled&&rec.on)recState(true)});
 // Keys of this computer go to the phone while the switch is on: letters as text (in the order typed), the others as key presses. Tab stays with the page, Escape ends it.
 var KEYS={Enter:"RETURN",Backspace:"BACKSPACE",Delete:"DELETE",ArrowUp:"UPARROW",ArrowDown:"DOWNARROW",ArrowLeft:"LEFTARROW",ArrowRight:"RIGHTARROW",PageUp:"PAGEUP",PageDown:"PAGEDOWN",End:"END"},typed="",typeTimer=0,jobs=[],busy=false;
 // What is typed while the phone is still busy is collected into one text.
 function push(text,k){var last=jobs[jobs.length-1];if(text&&last&&last.text)last.text+=text;else jobs.push({text:text,key:k});pump()}
 function pump(){if(busy||!jobs.length)return;busy=true;var j=jobs.shift();(j.key?typing.then(function(){return post("/press",{key:j.key})}):type_(j.text)).catch(fail).then(function(){busy=false;pump()})}
 function flush(){clearTimeout(typeTimer);if(!typed)return;var s=typed;typed="";push(s)}
 var kb=el("button",{type:"button",class:"tog","aria-pressed":"false",text:L("Bàn phím máy tính","Computer keyboard"),on:{click:function(){var on=kb.getAttribute("aria-pressed")!=="true";if(on)setBoard(false);kb.setAttribute("aria-pressed",String(on));kb.blur();note.textContent=on?L("Đang bật: phím gõ ở đây được gửi tới máy. Esc để tắt.","On: keys typed here go to the phone. Esc turns it off."):""}}}),note=el("p",{class:"m",role:"status"});
 // Hardware keyboard: which keys are down goes to a keyboard device of the phone (/api/keyboard) as numbers of the HID table, by their place on the board; the phone knows its layout. Escape and Tab are
 // keys like the others here, the switch ends it. A sign goes out while it is on, more often while a key is down: without it the phone lets the keys go.
 var HID={Enter:40,Escape:41,Backspace:42,Tab:43,Space:44,Minus:45,Equal:46,BracketLeft:47,BracketRight:48,Backslash:49,Semicolon:51,Quote:52,Backquote:53,Comma:54,Period:55,Slash:56,CapsLock:57,PrintScreen:70,ScrollLock:71,Pause:72,Insert:73,Home:74,PageUp:75,Delete:76,End:77,PageDown:78,ArrowRight:79,ArrowLeft:80,ArrowDown:81,ArrowUp:82,NumLock:83,NumpadDivide:84,NumpadMultiply:85,NumpadSubtract:86,NumpadAdd:87,NumpadEnter:88,Numpad0:98,NumpadDecimal:99,IntlBackslash:100,ContextMenu:101,NumpadEqual:103,NumpadComma:133,IntlRo:135,KanaMode:136,IntlYen:137,Convert:138,NonConvert:139,Lang1:144,Lang2:145,ControlLeft:224,ShiftLeft:225,AltLeft:226,MetaLeft:227,ControlRight:228,ShiftRight:229,AltRight:230,MetaRight:231};
 "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("").forEach(function(c,i){HID["Key"+c]=4+i});for(var i_=1;i_<=12;i_++){HID["F"+i_]=57+i_;HID["F"+(12+i_)]=103+i_}for(i_=1;i_<=9;i_++){HID["Digit"+i_]=29+i_;HID["Numpad"+i_]=88+i_}HID.Digit0=39;
 var hard=false,keysDown={},states=[],keysGoing=false,sign=0;
 var hk=el("button",{type:"button",class:"tog","aria-pressed":"false",text:L("Bàn phím cứng","Hardware keyboard"),on:{click:function(){setBoard(!hard);hk.blur()}}});
 function setBoard(v){if(hard===!!v)return;hard=!!v;hk.setAttribute("aria-pressed",String(hard));keysDown={};states=[];clearTimeout(sign);
  if(hard){if(kb.getAttribute("aria-pressed")==="true")kb.click();note.textContent=L("Đang bật: mọi phím, cả phím tắt, Esc và Tab, được gửi tới máy như từ một bàn phím thật. Bấm lại nút để tắt.","On: every key, also shortcuts, Esc and Tab, goes to the phone as from a real keyboard. Press the switch again to turn it off.");states=[[]];keysOut()}
  else{note.textContent="";if(!keysGoing)boardOff()}}
 function boardOff(){post("/api/keyboard",{off:true}).catch(function(){})}
 function keysNow(){return Object.keys(keysDown).map(Number)}
 function keysPut(){states.push(keysNow());keysOut()}
 function keysOut(){if(keysGoing||!hard)return;clearTimeout(sign);if(!states.length){sign=setTimeout(function(){states.push(keysNow());keysOut()},keysNow().length?1000:8000);return}
  keysGoing=true;post("/api/keyboard",{keys:states.splice(0,32)}).then(function(){keysGoing=false;if(hard)keysOut();else boardOff()},function(e){keysGoing=false;if(hard){setBoard(false);fail(e)}})}
 function keysUp(){if(hard&&keysNow().length){keysDown={};keysPut()}}
 function mine_(e){return hard&&!e.isComposing&&!/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)&&HID[e.code]}
 document.addEventListener("keydown",function(e){var u=mine_(e);if(!u)return;e.preventDefault();e.stopPropagation();if(e.repeat||keysDown[u])return;keysDown[u]=1;keysPut();if(u===57){delete keysDown[u];keysPut()}},true);
 document.addEventListener("keyup",function(e){var u=hard&&HID[e.code];if(!u)return;if(mine_(e))e.preventDefault();if(u===57&&/Mac/.test(navigator.platform)&&mine_(e)){keysDown[u]=1;keysPut()}else if(e.key==="Meta"){                    // macOS names no key that goes up while Command is held
   Object.keys(keysDown).forEach(function(k){if(k<224)delete keysDown[k]})}else if(!keysDown[u])return;delete keysDown[u];keysPut()},true);
 addEventListener("blur",keysUp);document.addEventListener("visibilitychange",function(){if(document.hidden)keysUp()});addEventListener("pagehide",function(){if(hard){setBoard(false);if(keysGoing)boardOff()}});
 document.addEventListener("keydown",function(e){if(kb.getAttribute("aria-pressed")!=="true"||e.ctrlKey||e.metaKey||e.altKey||e.isComposing||/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName))return;
  if(e.key==="Escape"){flush();kb.click();kb.focus();return}
  if(e.key.length===1){e.preventDefault();typed+=e.key;clearTimeout(typeTimer);typeTimer=setTimeout(flush,140);return}
  var k=KEYS[e.key];if(k){e.preventDefault();flush();push("",k)}});
 var ms=el("button",{type:"button",class:"tog","aria-pressed":"false",text:L("Chuột cứng","Hardware mouse"),on:{click:function(){view.setMouse(ms.getAttribute("aria-pressed")!=="true");ms.blur()}}}),msNote=el("p",{class:"m",role:"status"}),view=live(true,true);
 view.changed=function(on){ms.setAttribute("aria-pressed",String(on));msNote.textContent=on?L("Đang bật: bấm vào hình để giữ con trỏ ở đó. Di chuột, bấm nút, kéo và con lăn được gửi tới máy như một con chuột thật. Esc để nhả.","On: click the picture to hold the pointer there. Moves, buttons, drags and the wheel go to the phone as a real mouse. Esc lets it go."):""};
 var wheel=el("select",{"aria-label":L("Con lăn chuột trên hình","Mouse wheel over the picture"),on:{change:function(){store.set("localStorage","moc_wheel",wheel.value)}}},[["",L("Con lăn: cuộn","Wheel: scrolls")],["n",L("Con lăn: cuộn ngược","Wheel: reversed")],["0",L("Con lăn: tắt","Wheel: off")]].map(function(o){return el("option",{value:o[0],text:o[1]})}));wheel.value=store.get("localStorage","moc_wheel");
 var tune=el("div",{class:"tune"});
 function tuning(){tune.replaceChildren.apply(tune,[["step",L("Quãng cuộn mỗi nấc","Distance of a step")," %"],["more",L("Gia tốc khi lăn nhanh","Acceleration of quick turns")," %"],["time",L("Thời lượng một lần vuốt (0: nhanh nhất)","Length of a swipe (0: as quick as possible)")," ms"],["back",L("Kéo ngược trước khi nhả","Pull back before letting go")," px"],["brake",L("Phanh cuối (dừng hẳn, không trôi)","Brake at the end (stops, no gliding)")," ms"],["wait",L("Gộp các nấc trong","Steps taken together within")," ms"]].map(function(t){var w=WHEEL[t[0]],o=el("output",{}),i=el("input",{type:"range",min:w[1],max:w[2],step:w[3],value:wheelSet()[t[0]],"aria-label":t[1],on:{input:function(){var a=wheelSet();a[t[0]]=+i.value;o.textContent=i.value+t[2];store.set("localStorage","moc_wheel_set",JSON.stringify(a))}}});o.textContent=i.value+t[2];return el("label",{},el("span",{text:t[1]}),i,o)}).concat(btn(L("Về mặc định","Defaults"),function(){store.set("localStorage","moc_wheel_set","");tuning()})))}
 tuning();
 // The clipboard of the phone: text only on this page.
 var clip=el("textarea",{rows:2,spellcheck:false,"aria-label":L("Bộ nhớ tạm của máy","Clipboard of the phone"),placeholder:L("Chữ để đưa vào bộ nhớ tạm của máy, hoặc chữ lấy về từ máy","Text for the clipboard of the phone, or the text got from it")});
 var clipPut=btn(L("Đưa vào máy","Send to phone"),task(function(){return call("/api/pasteboard/write",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({uti:"public.plain-text",data:clip.value})}).then(function(r){if(!r.ok)return r.json().catch(function(){return{}}).then(function(j){throw new Error(j.message||"HTTP "+r.status)})})},L("Đã đưa vào bộ nhớ tạm của máy","Put on the clipboard of the phone")),"p"),
  clipGet=btn(L("Lấy từ máy","Get from phone"),task(function(){return call("/api/pasteboard/read").then(function(r){var t=r.headers.get("Content-Type")||"";if(!r.ok)return r.json().catch(function(){return{}}).then(function(j){throw new Error(j.message||"HTTP "+r.status)});if(!/^text\//.test(t)){say(L("Bộ nhớ tạm của máy đang giữ ảnh, không phải chữ","The clipboard of the phone holds a picture, not text"),true);return}return r.text().then(function(x){clip.value=x;say(x?L("Đã lấy","Got it"):L("Bộ nhớ tạm của máy đang trống","The clipboard of the phone is empty"))})})}));
 main.append(el("div",{class:"split wide"},el("div",{class:"live"},view),el("div",{class:"stack"},card(L("Gõ chữ","Type"),el("div",{class:"pad act"},t,el("div",{class:"qs"},btn(L("Gửi","Send"),send,"p"),btn("Enter",key_("RETURN")),btn(L("Xoá lùi","Backspace"),key_("BACKSPACE"))),el("div",{class:"qs"},kb,hk,ms,wheel),note,msNote,el("details",{class:"tuned"},el("summary",{text:L("Chỉnh con lăn","Wheel settings")}),tune))),
  card(L("Bộ nhớ tạm","Clipboard"),el("div",{class:"pad act"},clip,el("div",{class:"qs"},clipPut,clipGet))),
  card(L("Ảnh màn hình","Picture"),el("div",{class:"pad qs"},btn(L("Tải ảnh PNG","Download PNG"),task(function(){return call("/snapshot?ext=png").then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){var d=new Date(),a=el("a",{href:URL.createObjectURL(b),download:"screen_"+d.toISOString().slice(0,19).replace(/\D/g,"")+".png"});document.body.append(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove()},4000)})})),el("a",{class:"open",href:"/picker.html",text:L("Lấy màu, toạ độ","Colour picker")}))),
  card(L("Ghi thao tác chạm thành script","Record touches as a script"),el("div",{},recBad,el("div",{class:"pad qs"},rec,said))),
  card(L("Nhật ký","Log"),l.box,btn(L("Xoá","Clear"),l.clear)))))};
P.log=function(){var l=logs(true),hold=false,b=btn(L("Tạm ngưng","Pause"),function(){hold=!hold;l.hold(hold);b.textContent=hold?L("Nhận tiếp","Continue"):L("Tạm ngưng","Pause")}),bad=el("button",{type:"button",class:"tog","aria-pressed":"false",text:L("Chỉ lỗi","Errors only"),on:{click:function(){bad.setAttribute("aria-pressed",String(l.box.classList.toggle("only")));l.box.scrollTop=l.box.scrollHeight}}});
 main.append(el("section",{class:"card"},el("div",{class:"bar"},el("b",{text:L("Nhật ký","Log")}),el("span",{class:"sp"}),bad,b,btn(L("Sao chép","Copy"),function(){copy([].filter.call(l.box.children,function(d){return !l.box.classList.contains("only")||d.classList.contains("e")}).map(function(d){return d.textContent}).join("\n"))}),btn(L("Xoá màn hình","Clear"),l.clear)),l.box))};
// --- applications
P.applist=function(){
 var list=el("div"),all=[],bad=strip(),icons={},sys=el("input",{type:"checkbox",on:{change:draw}}),q=el("input",{type:"search",placeholder:L("Tên hoặc mã ứng dụng","Name or identifier"),on:{input:draw}}),seen="IntersectionObserver" in window?new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting){seen.unobserve(e.target);icon(e.target)}})}):null;
 function own(a){return a.type==="User"||!/^com\.apple\./.test(a.bid)}
 // One picture for each application, kept while the page stands: drawing the list again asks for none of them twice and leaves none behind.
 function icon(i){var b=i.dataset.bid;if(!icons[b])icons[b]=call("/app_icon?bid="+encodeURIComponent(b)).then(function(r){return r.ok?r.blob():null}).then(function(p){return p?URL.createObjectURL(p):""}).catch(function(){delete icons[b];return ""});icons[b].then(function(u){if(u&&i.isConnected)i.src=u})}
 function draw(){close();if(seen)seen.disconnect();var s=q.value.toLowerCase();list.textContent="";all.filter(function(a){return(sys.checked||own(a))&&(a.name+" "+a.bid).toLowerCase().indexOf(s)>=0}).forEach(function(a){var img=el("img",{alt:"",width:32,height:32});img.dataset.bid=a.bid;
  var more=el("button",{class:"icon",text:"⋯","aria-label":a.name,on:{click:function(){menu(more,[[L("Mở","Open"),task(function(){return post("/app_run",{bid:a.bid})})],[L("Đóng","Close"),task(function(){return post("/app_close",{bid:a.bid})},L("Đã đóng","Closed"))],[L("Sao chép mã","Copy identifier"),function(){copy(a.bid)}],[L("Sao chép đường dẫn app","Copy app path"),function(){copy(a.bundle_path)}],a.data_path&&[L("Sao chép đường dẫn dữ liệu","Copy data path"),function(){copy(a.data_path)}],a.type==="User"&&[L("Xoá dữ liệu…","Clear data…"),task(function(){if(confirm(L("Xoá toàn bộ dữ liệu của ","Clear all data of ")+a.name+"? "+L("Không khôi phục được.","This cannot be undone.")))return post("/clear_app_data",{bid:a.bid}).then(function(){say(L("Đã xoá dữ liệu","Data cleared"))})}),"d"]])}}});
  list.append(el("div",{class:"row app"},img,el("span",{class:"n",text:a.name}),el("span",{class:"m hide",text:a.bid,style:"flex:1;overflow:hidden;text-overflow:ellipsis"}),el("span",{class:"m hide v",text:a.version}),mini("run",L("Mở","Open")+" "+a.name,task(function(){return post("/app_run",{bid:a.bid})}),"go"),more));seen?seen.observe(img):icon(img)});if(!list.firstChild)list.append(el("div",{class:"pad m",text:L("Không có kết quả","No results")}))}
 main.append(el("section",{class:"card"},el("div",{class:"bar"},q,el("label",{style:"display:flex;gap:6px;align-items:center"},sys,L("Cả ứng dụng của Apple","Also those of Apple"))),bad,list));
 (function load(){trouble(bad);list.replaceChildren(el("div",{class:"pad m",text:L("Đang tải…","Loading…")}));return post("/applist",{no_icon:true}).then(function(d){all=d.sort(function(a,b){return a.name.localeCompare(b.name)});draw()}).catch(function(e){list.textContent="";trouble(bad,L("Không đọc được danh sách: ","Cannot read the list: ")+why(e),load)})})()};
// --- device
P.xxtouch_service=P.xxtouch_auth=P.about=function(){function b(t,p,q,c){return btn(t,task(function(){if(!q||confirm(q))return post(p).then(function(){say(L("Đã gửi lệnh","Sent"))})}),c)}
 function kv(a){return el("dl",{class:"kv"},a.filter(function(x){return x[1]}).map(function(x){return[el("dt",{text:x[0]}),el("dd",{},x[1],x[2]?mini("copy",L("Sao chép","Copy")+" "+x[0],function(){copy(x[1])}):null)]}).reduce(function(p,c){return p.concat(c)},[]))}
 var bad=strip(),facts=el("div",{class:"pad"}),key=el("div",{class:"pad"});
 main.append(el("div",{class:"grid"},card(L("Thiết bị","Device"),el("div",{},bad,facts)),el("div",{class:"stack"},card(L("Giấy phép","License"),key),card(L("Dịch vụ","Services"),el("div",{class:"pad qs"},b(L("Khởi động lại dịch vụ","Restart services"),"/restart"),b(L("Tắt truy cập từ xa","Turn off remote access"),"/close_remote_access",L("Tắt truy cập từ xa? Trang này sẽ mất kết nối.","Turn off remote access? This page will disconnect."),"d"),b(L("Xoá bộ nhớ đệm","Clear cache"),"/uicache"),b(L("Dọn bộ nhớ đệm và cookie của XtouchPR","Clear XtouchPR cache and cookies"),"/clear_all",L("Dọn dữ liệu tạm của XtouchPR?","Clear temporary data of XtouchPR?")))),
  card(L("Nguồn","Power"),el("div",{class:"pad qs"},b(L("Khởi động lại SpringBoard","Restart SpringBoard"),"/respring",L("Khởi động lại SpringBoard?","Restart SpringBoard?"),"d"),b(L("Khởi động lại máy","Restart device"),"/reboot2",L("Khởi động lại máy?","Restart the device?"),"d"),b(L("Tắt máy","Shut down"),"/halt",L("Tắt máy? Phải bật lại bằng tay.","Shut down? It must be turned on by hand."),"d"))),
  card(L("Giới thiệu","About"),el("div",{class:"pad"},el("a",{class:"open",href:"/panel.html#aboutBox",text:L("Thư viện mã nguồn mở và giấy phép của chúng","Open source libraries and their licenses")}))))));
 // The licence: what the phone knows, and a new key for it. The key goes to the application on the phone (POST /bind_code), which asks the licence server as it does for a key typed there;
 // this page forgets it at once and shows only what comes back, the key masked.
 var code=el("input",{type:"text",spellcheck:false,maxLength:256,placeholder:"XTPR-XXXX-XXXX-XXXX-XXXX","aria-label":L("Mã giấy phép","License key"),on:{keydown:function(e){if(e.key==="Enter"&&!e.isComposing)go.click()}}}),told=el("p",{class:"m",role:"status"}),
  go=btn(L("Kích hoạt","Activate"),function(){var k=code.value.trim();if(!k){say(L("Nhập mã giấy phép","Enter a license key"),true);code.focus();return}code.value="";go.disabled=code.disabled=true;told.className="m";told.textContent=L("Đang kích hoạt…","Activating…");
   call("/bind_code",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({code:k})}).then(function(r){k="";return r.json().catch(function(){return null}).then(function(j){
     if(j&&j.code===0&&j.data){told.textContent=L("Đã kích hoạt: ","Activated: ")+j.data.key;return state_()}
     throw new Error(!j?"HTTP "+r.status:j.code===8?L("Nhập mã giấy phép","Enter a license key"):j.code===2?L("Thử quá nhiều lần. Chờ một phút rồi thử lại.","Too many tries. Wait a minute and try again."):j.code===3?L("Ứng dụng trên máy không trả lời. Mở XtouchPR trên máy rồi thử lại.","The app on the phone did not answer. Open XtouchPR on the phone and try again."):j.message||"HTTP "+r.status)})})
    .catch(function(e){told.className="m bad";told.textContent=e&&e.message||String(e)}).then(function(){go.disabled=code.disabled=false})},"p"),lic=el("div");
 function state_(){return post("/device_auth_info").then(function(d){lic.replaceChildren(kv([[L("Trạng thái","State"),d.active?L("Đã kích hoạt","Activated"):L("Chưa kích hoạt","Not activated")],[L("Hết hạn","Expires"),d.expires>0?new Date(d.expires*1000).toLocaleDateString(lang):d.expires===0?L("Không giới hạn","Never"):"—"]]));return d})}
 key.append(lic,el("div",{class:"lic"},code,go),told,el("p",{class:"m",text:L("Nhập mã mới rồi bấm Kích hoạt. Mã được gửi tới máy, máy hỏi máy chủ giấy phép. Trang này không giữ lại mã.","Enter a new key and press Activate. The key goes to the phone, which asks the license server. This page does not keep it.")}));
 return (function load(){trouble(bad);return state_().then(function(d){
  facts.replaceChildren(kv([[L("Tên máy","Name"),d.name],[L("Kiểu máy","Model"),d.model],["iOS",d.system],["XtouchPR",d.version],[L("Số sê-ri","Serial number"),d.serial,1],["MAC",d.mac,1],["UDID",d.udid,1],[L("Địa chỉ","Address"),location.origin+"/",1]]))}).catch(function(e){trouble(bad,why(e),load)})})()};
// --- settings
// Changes of one field go out one after the other; only the newest counts, and a refused one brings back what the phone has.
function field(c,get,set,sure,fn){var tail=Promise.resolve(),n=0;c.addEventListener("change",function(){var want=get(),me=++n;tail=tail.then(function(){if(me!==n)return;return Promise.resolve().then(function(){return fn(want)}).then(function(){sure=want},function(e){if(me===n)set(sure);fail(e)})})});return c}
function toggle(t,s,v,off,fn){var c=el("input",{type:"checkbox",checked:!!v,disabled:off});field(c,function(){return c.checked},function(x){c.checked=x},!!v,fn);return el("label",{class:"set"+(off?" off":"")},el("div",{},t,s?el("small",{text:s}):null),c)}
function choice(s,fn){return field(s,function(){return s.value},function(x){s.value=x},s.value,function(x){return fn(x).then(function(){say(L("Đã lưu","Saved"))})})}
P.user_conf=P.action_conf=P.startup_conf=function(){var bad=strip();bad.classList.add("card");main.append(bad);
 return (function load(){trouble(bad);return Promise.all([post("/get_user_conf"),post("/get_volume_action_conf"),post("/get_startup_conf")]).then(function(r){var grid=el("div",{class:"grid"}),right=el("div",{class:"stack"});var d=r[0],no=d.unsupported||[],box=el("div"),rest=el("div"),off=0;
  // Each switch sends its own key and no other: the answer to one cannot take back another.
  [["no_idle",L("Giữ màn hình sáng","Keep the screen on"),L("Khi XtouchPR đang mở","While XtouchPR is open")],["script_end_hint",L("Báo khi script kết thúc","Notice when a script ends"),""],["show_user_touch_pose",L("Hiện điểm chạm","Show touches"),""],["launch_daemons",L("Dịch vụ nền tự viết","Custom daemons"),L("Chạy các tệp .lua trong thư mục daemons bằng quyền root","Runs the .lua files in the daemons folder as root")],["touchelf_httpd",L("Cổng cho tiện ích VS Code","Port for the VS Code extension"),""],["allow_cors",L("Cho phép trang web khác gọi (CORS)","Allow other web pages (CORS)"),L("Chỉ bật khi thật sự cần","Turn on only when needed")],
   ["script_on_daemon",L("Tự chạy lại script khi dịch vụ lỗi","Restart the script after a crash"),""],["no_nosim_alert",L("Chặn hộp “Không có SIM”","Block the “No SIM” dialog"),""],["no_nosim_statusbar",L("Ẩn chữ “Không có SIM”","Hide the “No SIM” text"),""],["no_low_power_alert",L("Chặn báo pin yếu","Block low battery alerts"),""],["no_need_pushid_alert",L("Chặn hộp “Kết nối iTunes”","Block the “Connect to iTunes” dialog"),""],["use_classic_control_alert",L("Hộp điều khiển kiểu cũ","Classic control dialog"),""]].forEach(function(x){var k=x[0],un=no.indexOf(k)>=0;if(un)off++;
    (un?rest:box).append(toggle(x[1],x[2],!!d[k],un,function(v){var o={};o[k]=v;return post("/set_user_conf",o).then(function(r){if(r)throw new Error(L("Không áp dụng được","Not applied"));say(L("Đã lưu","Saved"))})}))});
  if(off)box.append(el("details",{class:"more"},el("summary",{text:off+L(" mục cần jailbreak đầy đủ, không dùng được trên máy này"," entries need a full jailbreak and do not work on this device")}),rest));
  var v=r[1],vol=el("div");vol.append(toggle(L("Bật phím tắt âm lượng","Volume shortcuts"),L("Trong mọi ứng dụng, kể cả khi đã đóng XtouchPR","In every application, also with XtouchPR closed"),v.enabled,false,function(x){return post("/set_volume_action_conf",{enabled:x})}));
  [["click_volume_up",L("Nhấn âm lượng +","Press volume +")],["click_volume_down",L("Nhấn âm lượng −","Press volume −")],["hold_volume_up",L("Giữ âm lượng +","Hold volume +")],["hold_volume_down",L("Giữ âm lượng −","Hold volume −")]].forEach(function(k){var s=el("select",{},[L("Mở menu","Open menu"),L("Chạy hoặc dừng script","Run or stop the script"),L("Không làm gì","Do nothing")].map(function(t,i){return el("option",{value:i,text:t,selected:+v[k[0]]===i})}));choice(s,function(x){var o={};o[k[0]]=+x;return post("/set_volume_action_conf",o)});vol.append(el("label",{class:"set"},el("div",{text:k[1]}),s))});
  [["record_volume_up",L("Ghi cả phím âm lượng +","Record volume + too")],["record_volume_down",L("Ghi cả phím âm lượng −","Record volume − too")]].forEach(function(k){vol.append(toggle(k[1],"",r[0][k[0]],false,function(x){return post("/set_"+k[0]+(x?"_on":"_off"))}))});
  var b=r[2],boot=el("div"),now=(b.startup_script||"").replace(/^\/?(lua\/scripts\/)?/,""),none=strip();
  var pick=el("select",{});function names(l){if(now&&l.indexOf(now)<0)l.unshift(now);var v=pick.value||now;pick.replaceChildren(el("option",{value:"",text:L("— chọn script —","— choose a script —"),disabled:true}));l.forEach(function(n){pick.append(el("option",{value:n,text:n}))});pick.value=l.indexOf(v)<0?"":v}
  function scripts(){trouble(none);return files("/lua/scripts").then(function(l){names(l.filter(function(f){return /\.(lua|xpp|xxt)$/i.test(f.name)}).map(function(f){return f.name}).sort(function(a,b){return a.localeCompare(b,undefined,{numeric:true})}))},function(e){trouble(none,L("Không đọc được danh sách: ","Cannot read the list: ")+why(e),scripts)})}
  names([]);choice(pick,function(x){return post("/set_startup_conf",{startup_script:x?"lua/scripts/"+x:""})});scripts();
  boot.append(toggle(L("Chạy script khi khởi động","Run a script at the start"),L("Một lần sau khi bật nguồn hoặc cài bản mới; mở XtouchPR một lần sau khi bật nguồn","Once after switching the device on or installing a new version; open XtouchPR once after switching it on"),b.startup_run,false,function(x){return post("/set_startup_conf",{startup_run:x})}),el("label",{class:"set"},el("div",{text:L("Script","Script")}),pick),none);
  right.append(card(L("Phím âm lượng","Volume buttons"),vol),card(L("Script khởi động","Start-up script"),boot));grid.append(card(L("Tuỳ chọn","Preferences"),box),right);main.append(grid)}).catch(function(e){trouble(bad,why(e),load)})})()};
// --- picker: colours, points and regions of the screen, and the Lua code for them
P.picker=function(){
 var view=el("canvas",{class:"pv",tabIndex:0,"aria-label":L("Ảnh màn hình","Screen picture")}),g=view.getContext("2d"),pic=document.createElement("canvas"),pg=pic.getContext("2d",{willReadFrequently:true}),px=null,W=0,H=0,z=1,ox=0,oy=0,frame=0;
 var kept={};try{kept=JSON.parse(store.get("sessionStorage","moc_pick"))||{}}catch(e){}
 var pts=kept.pts||[],rec=kept.rec||[null,null,null,null,null],box=kept.box||{a:null,b:null},turn=0,cur=[0,0],tool="point",marks={pts:true,rec:true},sim=+store.get("localStorage","moc_sim")||90,big=10,last=null,auto=store.get("localStorage","moc_autocopy")==="1";
 function keep(){store.set("sessionStorage","moc_pick",JSON.stringify({pts:pts,rec:rec,box:box}))}
 // picture
 function hex(c){return "0x"+("00000"+c.toString(16)).slice(-6)}
 function colour(x,y){if(!px||x<0||y<0||x>=W||y>=H)return 0;var i=(y*W+x)*4;return px[i]<<16|px[i+1]<<8|px[i+2]}
 function read(){W=pic.width;H=pic.height;px=pg.getImageData(0,0,W,H).data}
 function use(b){return new Promise(function(ok,no){var i=new Image();i.onload=function(){var same=i.naturalWidth===W&&i.naturalHeight===H;pic.width=i.naturalWidth;pic.height=i.naturalHeight;pg.drawImage(i,0,0);URL.revokeObjectURL(i.src);read();if(!same)fit();fresh();ok()};i.onerror=function(){no(new Error(L("Ảnh không đọc được","Unreadable picture")))};i.src=URL.createObjectURL(b)})}
 // The picture comes from this phone or from one of the devices of the page "Many devices"; those are asked through this phone (/api/cc/picture), their password stays in this tab.
 var other=null,theirs=[],words={},source=el("select",{hidden:true,"aria-label":L("Ảnh của máy","Picture of"),on:{change:function(){if(source.value==="?"){source.value=other?other.id:"";task(scan)();return}other=theirs.filter(function(d){return d.id===source.value})[0]||null;task(shot)()}}});
 function sources(l){theirs=Array.isArray(l)?l.filter(function(d){return d&&d.id&&d.ip&&!d.tls}):[];if(other&&!theirs.some(function(d){return d.id===other.id}))other=null;
  source.replaceChildren.apply(source,[["",L("Máy này","This phone")]].concat(theirs.map(function(d){return[d.id,(d.name||d.ip)+" · "+d.ip]}),[["?",L("Quét mạng…","Scan the network…")]]).map(function(t){var o=el("option",{value:t[0],text:t[1]});if(t[0]&&t[0]!=="?")o.setAttribute("translate","no");return o}));source.value=other?other.id:"";source.hidden=false}
 function scan(){return post("/api/cc/scan",{}).then(function(l){sources(l);say(theirs.length?L("Đã quét xong, chọn máy trong danh sách","Scan finished, choose a device in the list"):L("Không thấy máy nào khác","No other device found"))})}
 function theirPicture(d,asked){return call("/api/cc/picture",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({device:d.id,password:words[d.id]||""})}).then(function(r){if(r.ok&&/^image\//.test(r.headers.get("Content-Type")||""))return r.blob();return r.json().catch(function(){return{}}).then(function(j){
   if(j.data&&j.data.password&&!asked){var w=prompt((j.message?j.message+". ":"")+L("Mật khẩu admin của ","Admin password of ")+(d.name||d.ip));if(w){words[d.id]=w;return theirPicture(d,true)}}delete words[d.id];throw new Error(j.message||"HTTP "+r.status)})})}
 function shot(){return (other?theirPicture(other):call("/snapshot?ext=png&t="+Date.now()).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()})).then(function(b){var n=turn;turn=0;return use(b).then(function(){while(turn<n)left(true)})})}
 function left(quiet){if(!W)return;var t=document.createElement("canvas"),w=W;t.width=H;t.height=W;var c=t.getContext("2d");c.translate(0,W);c.rotate(-Math.PI/2);c.drawImage(pic,0,0);pic.width=t.width;pic.height=t.height;pg.drawImage(t,0,0);read();turn=(turn+1)%4;
  if(!quiet){pts.concat(rec.filter(Boolean)).forEach(function(p){var x=p.x;p.x=p.y;p.y=w-1-x});["a","b"].forEach(function(k){var r=box[k];if(r)box[k]=[r[1],w-1-r[2],r[3],w-1-r[0]]})}fit();fresh()}
 // the script needs the same orientation as the turned picture
 var ORI=[0,1,3,2];function device(x,y){return turn===1?[H-1-y,x]:turn===2?[W-1-x,H-1-y]:turn===3?[y,W-1-x]:[x,y]}
 function similar(a,b,d){var r=255-Math.abs((a>>16)-(b>>16)),q=255-Math.abs((a>>8&255)-(b>>8&255)),s=255-Math.abs((a&255)-(b&255));return d>=100?a===b:r*q*s>=Math.ceil(Math.max(1,d-2)*16777216/100)}
 // drawing: the picture at (ox, oy) with z screen points per pixel
 function size_(){var r=view.getBoundingClientRect(),d=window.devicePixelRatio||1;if(view.width!==Math.round(r.width*d)||view.height!==Math.round(r.height*d)){view.width=Math.round(r.width*d);view.height=Math.round(r.height*d)}return[r.width,r.height,d]}
 function fit(){var s=size_();z=W?Math.min(s[0]/W,s[1]/H)*.97:1;ox=(s[0]-W*z)/2;oy=(s[1]-H*z)/2;soon()}
 function zoom(k,X,Y){var n=Math.max(.05,Math.min(40,z*k)),s;if(X==null){s=size_();X=s[0]/2;Y=s[1]/2}ox=X-(X-ox)*n/z;oy=Y-(Y-oy)*n/z;z=n;soon()}
 function soon(){if(!frame)frame=requestAnimationFrame(draw)}
 function dot(p,t,c){var x=ox+(p.x+.5)*z,y=oy+(p.y+.5)*z;g.beginPath();g.arc(x,y,4,0,7);g.fillStyle="#"+hex(p.c).slice(2);g.fill();g.lineWidth=2.5;g.strokeStyle="#fff";g.stroke();g.lineWidth=1.2;g.strokeStyle=c;g.stroke();g.font="bold 11px system-ui,sans-serif";g.lineWidth=3;g.strokeStyle="#fff";g.strokeText(t,x+7,y-5);g.fillStyle=c;g.fillText(t,x+7,y-5)}
 function draw(){frame=0;var s=size_();g.setTransform(s[2],0,0,s[2],0,0);g.clearRect(0,0,s[0],s[1]);if(!W)return;g.imageSmoothingEnabled=z<1;g.drawImage(pic,ox,oy,W*z,H*z);
  [["a","#e5484d"],["b","#2f6fed"]].forEach(function(k){var r=box[k[0]];if(!r)return;var x=ox+r[0]*z,y=oy+r[1]*z,w=(r[2]-r[0]+1)*z,h=(r[3]-r[1]+1)*z;g.fillStyle=k[1]+"22";g.fillRect(x,y,w,h);g.lineWidth=3;g.strokeStyle="#ffffffcc";g.strokeRect(x,y,w,h);g.lineWidth=1.5;g.strokeStyle=k[1];g.strokeRect(x,y,w,h);[[x,y],[x+w,y],[x,y+h],[x+w,y+h]].forEach(function(c){g.fillStyle=k[1];g.fillRect(c[0]-3,c[1]-3,6,6)})});
  if(marks.rec)rec.forEach(function(p,i){if(p)dot(p,"R"+(i+1),"#8e24aa")});if(marks.pts)pts.forEach(function(p,i){dot(p,String(i+1),"#d6203a")});
  var cx=ox+(cur[0]+.5)*z,cy=oy+(cur[1]+.5)*z;g.lineWidth=1;[["#0009",0],["#fff9",1]].forEach(function(l){g.strokeStyle=l[0];g.beginPath();g.moveTo(cx-14,cy+l[1]);g.lineTo(cx-4,cy+l[1]);g.moveTo(cx+4,cy+l[1]);g.lineTo(cx+14,cy+l[1]);g.moveTo(cx+l[1],cy-14);g.lineTo(cx+l[1],cy-4);g.moveTo(cx+l[1],cy+4);g.lineTo(cx+l[1],cy+14);g.stroke()});scale.textContent=Math.round(z*100)+"%"}
 // magnifier
 var lens=el("canvas",{width:308,height:308,class:"lens"}),lg=lens.getContext("2d"),where=el("b"),chip=el("i",{class:"sw"}),code_=el("code"),rgb=el("span",{class:"m"}),scale=el("button",{type:"button",title:L("Vừa khung","Fit"),on:{click:fit}});
 function look(){var n=Math.max(5,Math.floor(154/big)|1),s=308/n,h=n>>1;lg.imageSmoothingEnabled=false;lg.fillStyle="#000";lg.fillRect(0,0,308,308);if(W)lg.drawImage(pic,cur[0]-h,cur[1]-h,n,n,0,0,308,308);lg.lineWidth=4;lg.strokeStyle="#fff";lg.strokeRect(h*s,h*s,s,s);lg.lineWidth=2;lg.strokeStyle="#ff3b30";lg.strokeRect(h*s,h*s,s,s);
  var c=colour(cur[0],cur[1]);where.textContent=cur[0]+", "+cur[1];code_.textContent=hex(c);chip.style.background="#"+hex(c).slice(2);rgb.textContent=(c>>16)+", "+(c>>8&255)+", "+(c&255)}
 function point(x,y){return{x:x,y:y,c:colour(x,y)}}
 function pick(){if(!W)return;var i=pts.findIndex(function(p){return p.x===cur[0]&&p.y===cur[1]});if(i>=0)pts[i]=point(cur[0],cur[1]);else pts.push(point(cur[0],cur[1]));fresh();again()}
 function at(e){var r=view.getBoundingClientRect();return[Math.max(0,Math.min(W-1,Math.floor((e.clientX-r.left-ox)/z))),Math.max(0,Math.min(H-1,Math.floor((e.clientY-r.top-oy)/z)))]}
 // mouse and fingers
 var down={},mode=null;
 function begin(e){view.focus({preventScroll:true});down[e.pointerId]=[e.clientX,e.clientY];try{view.setPointerCapture(e.pointerId)}catch(x){}
  var ids=Object.keys(down);if(ids.length===2){if(mode&&mode.k==="tap")tap("up",mode.p);mode={k:"pinch",d:span(ids)};return}if(!W||ids.length>2)return;
  var p=at(e),own=e.ctrlKey||e.metaKey?"b":e.shiftKey?"a":tool==="a"||tool==="b"?tool:"";cur=p;look();soon();
  if(e.button===2){var k=e.ctrlKey||e.metaKey||tool==="b"?"b":"a";if(box[k])mode={k:"move",b:k,p:p,r:box[k].slice()};return}
  if(e.button)return;
  if(own){var r=box[own],n=null;if(r&&!e.shiftKey&&!e.ctrlKey&&!e.metaKey)[[0,1],[2,1],[0,3],[2,3]].forEach(function(c){if(Math.hypot((r[c[0]]-p[0])*z,(r[c[1]]-p[1])*z)<12)n=[r[2-c[0]],r[4-c[1]]]});mode={k:"box",b:own,p:n||p,moved:!!n}}
  else if(tool==="tap"){mode={k:"tap",p:p,t:0};tap("down",p)}else mode={k:"pan",x:e.clientX,y:e.clientY,ox:ox,oy:oy,moved:false}}
 function span(ids){var a=down[ids[0]],b=down[ids[1]],r=view.getBoundingClientRect();return[Math.hypot(a[0]-b[0],a[1]-b[1])||1,(a[0]+b[0])/2-r.left,(a[1]+b[1])/2-r.top]}
 function moved(e){if(down[e.pointerId])down[e.pointerId]=[e.clientX,e.clientY];if(!W)return;
  if(mode&&mode.k==="pinch"){var ids=Object.keys(down);if(ids.length>1){var n=span(ids);ox+=n[1]-mode.d[1];oy+=n[2]-mode.d[2];zoom(n[0]/mode.d[0],n[1],n[2]);mode.d=n}return}
  if(e.pointerType==="mouse"||mode){cur=at(e);look();soon();var q=glass.getBoundingClientRect();if(e.clientX>q.left-30&&e.clientX<q.right+30&&e.clientY<q.bottom+30)glass.classList.toggle("other")}if(!mode)return;
  if(mode.k==="pan"){var dx=e.clientX-mode.x,dy=e.clientY-mode.y;if(!mode.moved&&Math.hypot(dx,dy)<5)return;mode.moved=true;ox=mode.ox+dx;oy=mode.oy+dy}
  else if(mode.k==="box"){if(!mode.moved&&cur[0]===mode.p[0]&&cur[1]===mode.p[1])return;mode.moved=true;box[mode.b]=[Math.min(mode.p[0],cur[0]),Math.min(mode.p[1],cur[1]),Math.max(mode.p[0],cur[0]),Math.max(mode.p[1],cur[1])];regions()}
  else if(mode.k==="move"){var r=mode.r,x=Math.max(-r[0],Math.min(W-1-r[2],cur[0]-mode.p[0])),y=Math.max(-r[1],Math.min(H-1-r[3],cur[1]-mode.p[1]));box[mode.b]=[r[0]+x,r[1]+y,r[2]+x,r[3]+y];regions()}
  else if(mode.k==="tap"){mode.p=cur;if(e.timeStamp-mode.t>30){mode.t=e.timeStamp;tap("move",cur)}}}
 function end(e){delete down[e.pointerId];var m=mode;if(!m)return;if(m.k==="pinch"){if(!Object.keys(down).length)mode=null;return}mode=null;
  if(m.k==="tap"){tap("up",e.type==="pointerup"&&W?at(e):m.p).then(function(){setTimeout(task(shot),700)})}else if(m.k==="pan"){if(!m.moved&&e.type==="pointerup"){cur=at(e);look();pick()}}else if(m.k==="move"||m.moved){fresh();again()}}
 var tail=Promise.resolve();function tap(phase,p){if(other){if(phase==="down")say(L("Đang xem ảnh của máy khác: chỉ bấm được máy này","This is the picture of another device: only this phone can be touched"),true);return tail}var d=device(p[0],p[1]);tail=tail.then(function(){return post("/touch",{phase:phase,x:d[0],y:d[1]})}).catch(fail);return tail}
 view.addEventListener("pointerdown",begin);view.addEventListener("pointermove",moved);view.addEventListener("pointerup",end);view.addEventListener("pointercancel",end);view.addEventListener("contextmenu",function(e){e.preventDefault()});
 view.addEventListener("wheel",function(e){e.preventDefault();var r=view.getBoundingClientRect();zoom(Math.exp(-Math.max(-60,Math.min(60,e.deltaMode?e.deltaY*20:e.deltaY))/200),e.clientX-r.left,e.clientY-r.top)},{passive:false});
 addEventListener("keydown",function(e){var t=e.target;if(/^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName)||!W)return;var c=e.ctrlKey||e.metaKey,k=e.key.toLowerCase(),n=e.shiftKey?10:1,go={arrowleft:[-n,0],arrowright:[n,0],arrowup:[0,-n],arrowdown:[0,n]}[k];
  if(c&&k==="z"||!c&&(k==="backspace"||k==="delete")){pts.pop();fresh()}else if(c||e.altKey)return;
  else if(go){cur=[Math.max(0,Math.min(W-1,cur[0]+go[0])),Math.max(0,Math.min(H-1,cur[1]+go[1]))];look();soon()}
  else if(k==="0"||k==="enter"&&t===view)pick();else if(/^[1-5]$/.test(k)){rec[k-1]=point(cur[0],cur[1]);fresh();again()}
  else if(k==="m"&&pts.length){var dx=cur[0]-pts[0].x,dy=cur[1]-pts[0].y;pts.forEach(function(p){p.x+=dx;p.y+=dy});fresh()}
  else if(k==="+"||k==="=")zoom(1.25);else if(k==="-")zoom(.8);else if(k==="f")fit();else if(k==="r")task(shot)();else if(k==="c"&&last)last();else return;e.preventDefault()});
 addEventListener("paste",function(e){var f=[].filter.call(e.clipboardData&&e.clipboardData.files||[],function(f){return /^image\//.test(f.type)})[0];if(f){e.preventDefault();turn=0;use(f).catch(fail)}});
 ["dragover","drop"].forEach(function(n){document.addEventListener(n,function(e){e.preventDefault();var f=e.type==="drop"&&e.dataTransfer.files[0];if(f){turn=0;use(f).catch(fail)}})});
 // lists
 var table=el("div",{class:"plist"}),count=el("span",{class:"m"}),recs=el("div",{class:"plist"}),areas=el("div",{class:"plist areas"});
 function row(n,p,drop,mark){return el("div",{class:"pr",on:{click:function(e){if(e.target.tagName!=="BUTTON"&&p){cur=[Math.max(0,Math.min(W-1,p.x)),Math.max(0,Math.min(H-1,p.y))];look();soon()}}}},el("b",{text:n}),el("i",{class:"sw",style:p?"background:#"+hex(p.c).slice(2):""}),el("span",{class:"xy",text:p?p.x+", "+p.y:"–"}),el("code",{text:p?hex(p.c):"–"}),el("span",{class:"ok",text:mark||""}),p?el("button",{class:"icon",type:"button",text:"✕","aria-label":L("Bỏ điểm ","Remove point ")+n,on:{click:drop}}):el("span"))}
 function good(p){return p.x>=0&&p.y>=0&&p.x<W&&p.y<H&&similar(p.c,colour(p.x,p.y),sim)}
 function regions(){soon();areas.textContent="";[["a",L("Vùng 1","Region 1"),"#e5484d"],["b",L("Vùng 2","Region 2"),"#2f6fed"]].forEach(function(k){var r=box[k[0]],i=el("input",{value:r?r.join(", "):"",placeholder:L("trái, trên, phải, dưới","left, top, right, bottom"),"aria-label":k[1],inputMode:"numeric",on:{change:function(){var v=(i.value.match(/\d+/g)||[]).map(Number);box[k[0]]=v.length===4?[Math.min(v[0],v[2]),Math.min(v[1],v[3]),Math.max(v[0],v[2]),Math.max(v[1],v[3])]:null;fresh()}}});
  areas.append(el("div",{class:"pr"},el("b",{style:"color:"+k[2]},k[1],el("small",{text:r?(r[2]-r[0]+1)+" × "+(r[3]-r[1]+1):""})),i,el("button",{class:"icon",type:"button",text:"✕","aria-label":L("Bỏ ","Remove ")+k[1],on:{click:function(){box[k[0]]=null;fresh()}}})))})}
 function fresh(){keep();look();regions();table.textContent="";pts.forEach(function(p,i){table.append(row(String(i+1),p,function(){pts.splice(i,1);fresh()},W?good(p)?"✓":"✗":""))});if(!pts.length)table.append(el("div",{class:"m",style:"padding:10px 4px",text:L("Bấm lên ảnh để lấy điểm","Click the picture to pick a point")}));
  var n=pts.filter(good).length;count.textContent=pts.length?n+"/"+pts.length+" "+L("khớp","match"):"";recs.textContent="";rec.forEach(function(p,i){recs.append(row("R"+(i+1),p,function(){rec[i]=null;fresh()},p&&W?good(p)?"✓":"✗":""))});turned.hidden=!turn;turned.textContent="screen.init("+ORI[turn]+")";own()}
 function area(){return box.a||box.b||[0,0,W-1,H-1]}
 // points that identify a place well: flat around them (a small shift does not matter) and unlike the points already taken
 function choose(){if(!W)return;var r=area(),n=5,had=[],w=r[2]-r[0]+1,h=r[3]-r[1]+1;function flat(x,y){var c=colour(x,y),d=0;[[1,0],[-1,0],[0,1],[0,-1]].forEach(function(k){var q=colour(x+k[0],y+k[1]);d+=Math.abs((c>>16)-(q>>16))+Math.abs((c>>8&255)-(q>>8&255))+Math.abs((c&255)-(q&255))});return d}
  for(var k=0;k<n;k++){var best=null,top=-1e9;for(var i=0;i<500;i++){var x=r[0]+Math.floor(Math.random()*w),y=r[1]+Math.floor(Math.random()*h),c=colour(x,y),v=-flat(x,y)*2;had.forEach(function(p){v+=Math.min(200,Math.abs((c>>16)-(p.c>>16))+Math.abs((c>>8&255)-(p.c>>8&255))+Math.abs((c&255)-(p.c&255)))/had.length+Math.min(60,Math.hypot((x-p.x)/w,(y-p.y)/h)*120)/had.length});if(v>top){top=v;best=point(x,y)}}if(best&&!had.some(function(p){return p.x===best.x&&p.y===best.y}))had.push(best)}
  pts=had;fresh();again()}
 function search(){if(!W||!pts.length)throw new Error(L("Lấy điểm trước","Pick points first"));var r=box.b||[0,0,W-1,H-1],o=pts.map(function(p){return[p.x-pts[0].x,p.y-pts[0].y,p.c]}),n=0,f=null;for(var y=r[1];y<=Math.min(r[3],H-1);y++)for(var x=r[0];x<=Math.min(r[2],W-1);x++){for(var i=0;i<o.length;i++){var X=x+o[i][0],Y=y+o[i][1];if(X<0||Y<0||X>=W||Y>=H||!similar(o[i][2],colour(X,Y),sim))break}if(i===o.length){if(!f)f=[x,y];if(++n>=1000)break}if(n>=1000)break}
  if(!f)return say(L("Không tìm thấy trên ảnh này","Not found in this picture"),true);cur=f;look();soon();say(L("Thấy tại ","Found at ")+f.join(", ")+(n>1?" · "+(n>=1000?"1000+":n)+L(" chỗ khớp, nên thêm điểm"," places match, add points"):L(" · chỉ một chỗ khớp"," · the only match")))}
 // code
 function list(a,rel,pad){return "{\n"+a.map(function(p){return(pad||"")+"    {"+(rel?p.x-a[0].x:p.x)+", "+(rel?p.y-a[0].y:p.y)+", "+hex(p.c)+"},"}).join("\n")+"\n"+(pad||"")+"}"}
 function need(v,t){if(!v)throw new Error(t);return v}
 function pt(i){return need(pts[i<0?pts.length+i:i],i===0&&pts.length||i<0&&pts.length>-i-1?"":L("Bấm lên ảnh để lấy điểm trước","Click the picture to pick a point first"))}
 function reg(){return need(box.a||box.b,L("Kéo chọn vùng trước (giữ Shift và kéo)","Drag a region first (hold Shift and drag)"))}
 function some(){pt(0);return pts}
 function find(){return "screen.find_color("+list(some())+", "+sim+(box.b?", "+box.b.join(", "):"")+")"}
 function crop(r){var c=document.createElement("canvas");c.width=r[2]-r[0]+1;c.height=r[3]-r[1]+1;need(W,L("Chụp ảnh trước","Take a picture first"));c.getContext("2d").drawImage(pic,-r[0],-r[1]);return c}
 function data64(r){return crop(r).toDataURL("image/png").split(",")[1]}
 function bytes(r){return atob(data64(r)).replace(/[\s\S]/g,function(c){return "\\x"+("0"+c.charCodeAt(0).toString(16)).slice(-2)})}
 var tail_=function(){return box.b?", "+sim+", "+box.b.join(", "):", "+sim};
 var QUICK=[
  [L("Điểm","Point"),[["x, y",function(){var p=pt(-1);return p.x+", "+p.y}],[L("Màu","Colour"),function(){return hex(pt(-1).c)}],["{x, y, "+L("màu","colour")+"}",function(){return list(some())}],["get_color",function(){var p=pt(-1);return "if screen.get_color("+p.x+", "+p.y+") == "+hex(p.c)+" then\n    \nend"}]]],
  [L("Chạm","Touch"),[["tap",function(){var p=pt(-1);return "touch.tap("+p.x+", "+p.y+")"}],[L("Giữ","Hold"),function(){var p=pt(-1);return "touch.on("+p.x+", "+p.y+"):msleep(1000):off()"}],[L("Vuốt","Swipe"),function(){var a=pt(0),b=need(pts.length>1&&pt(-1),L("Cần hai điểm: đầu và cuối","Two points are needed: start and end"));return "touch.on("+a.x+", "+a.y+"):step_len(5):step_delay(1):move("+b.x+", "+b.y+"):off()"}],[L("Tap ngẫu nhiên trong vùng","Random tap in the region"),function(){var r=reg();return "touch.tap(math.random("+r[0]+", "+r[2]+"), math.random("+r[1]+", "+r[3]+"))"}]]],
  [L("Màu","Colours"),[["is_colors",function(){return "if screen.is_colors("+list(some())+", "+sim+") then\n    \nend"}],[L("Đúng màu thì tap","Tap when it matches"),function(){var p=pt(0);return "if screen.is_colors("+list(some())+", "+sim+") then\n    touch.tap("+p.x+", "+p.y+")\nend"}],[L("Chờ hiện màu","Wait for the colours"),function(){return "while not screen.is_colors("+list(some())+", "+sim+") do\n    sys.msleep(200)\nend"}],["find_color",function(){return "local x, y = "+find()+"\nif x ~= -1 then\n    \nend"}],[L("Tìm rồi tap","Find and tap"),function(){return "local x, y = "+find()+"\nif x ~= -1 then\n    touch.tap(x, y)\nend"}],[L("Chờ tìm rồi tap","Wait, find and tap"),function(){return "for _ = 1, 50 do\n    local x, y = "+find().replace(/\n/g,"\n    ")+"\n    if x ~= -1 then\n        touch.tap(x, y)\n        break\n    end\n    sys.msleep(200)\nend"}]]],
  [L("Vùng","Region"),[[L("trái, trên, phải, dưới","left, top, right, bottom"),function(){return reg().join(", ")}],["ocr_text",function(){return "local text = screen.ocr_text("+reg().join(", ")+")"}],["screen.image",function(){return "local img = screen.image("+reg().join(", ")+")"}]]],
  [L("Ảnh (vùng 1)","Picture (region 1)"),[["find_image",function(){return "local x, y = screen.find_image(image.load_data(\""+bytes(reg())+"\")"+tail_()+")\nif x ~= -1 then\n    \nend"}],["load_data",function(){return "local img = image.load_data(\""+bytes(reg())+"\")"}],[L("Lưu vào máy + find_image","Save on the phone + find_image"),function(){var r=reg(),n=(prompt(L("Tên ảnh (lưu trong thư mục res)","Picture name (saved in the res folder)"),"anh1")||"").replace(/\.png$/i,"").replace(/[\/\\"]/g,"_");if(!n)return null;var body={filename:"/res/"+n+".png",data:data64(r)};post("/write_file",body).then(function(){say(L("Đã lưu res/","Saved res/")+n+".png"+L(" và chép mã"," and copied the code"))}).catch(fail);return "local x, y = screen.find_image(image.load_file(XXT_HOME_PATH .. \"/res/"+n+".png\")"+tail_()+")\nif x ~= -1 then\n    \nend"}],[L("Tải ảnh vùng về","Download the region"),function(){crop(reg()).toBlob(function(b){var a=el("a",{href:URL.createObjectURL(b),download:"region.png"});document.body.append(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove()},4000)});return null}]]]];
 var out=el("pre",{class:"out",text:L("-- Bấm một mẫu ở trên: mã được chép luôn vào bộ nhớ tạm","-- Press a template above: its code is copied at once")}),quick=el("div",{class:"quick"});
 function give(f,b,quiet){var t;try{t=f()}catch(e){if(!quiet)fail(e);return}if(t==null)return;last=function(q){give(f,b,q)};quick.querySelectorAll("button").forEach(function(x){x.classList.toggle("on",x===b)});out.innerHTML=t.length>6000?"":t.split("\n").map(function(l){return LUA.line(l,"",true)[0]}).join("\n");if(t.length>6000)out.textContent=t.slice(0,300)+" … "+t.slice(-120);out.dataset.code=t;copy(t)}
 function again(){if(auto&&last)last(true)}
 QUICK.forEach(function(q){var d=el("div",{class:"qs"});q[1].forEach(function(t){var b=btn(t[0],function(){give(t[1],b)});d.append(b)});quick.append(el("h4",{text:q[0]}),d)});
 // the owner's own templates, with the variables of the original
 var FIRST=["$pointInitList","if screen.is_colors($pointInitList, 90) then\n    \nend","local x, y = screen.find_color($pointInitList, 90, $metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom)","local x, y = screen.find_color($pointInitList, 90, $xMin, $yMin, $xMax, $yMax)","$xMin, $yMin, $xMax, $yMax"],mine=FIRST.slice(),mybox=el("div"),shown=[];
 try{var saved=JSON.parse(store.get("localStorage","moc_templates"));if(Array.isArray(saved)&&saved.length)mine=saved.map(String)}catch(e){}
 function fill(t){var X=pts.map(function(p){return p.x}),Y=pts.map(function(p){return p.y}),lim=function(f,a){return a.length?f.apply(null,a):0},side={left:0,top:1,right:2,bottom:3};
  return t.replace(/\$(pointInitList|pointList|recordInitList|recordList|xMin|yMin|xMax|yMax|xFirst|yFirst|(shift|meta)RectImgData|(shift|meta)Rect\.(left|top|right|bottom)|(point|record)\[(\d+)\]\.([xyc]))/g,function(all,w,di,rk,rs,pk,pn,pf){var a=/^record/.test(w)?rec.filter(Boolean):pts;
   if(/List$/.test(w))return a.length?list(a,!/Init/.test(w)):"{\n}";if(di){var r=box[di==="shift"?"a":"b"];return r&&W?bytes(r):""}if(rk){var q=box[rk==="shift"?"a":"b"];return q?q[side[rs]]:0}
   if(pk){var p=(pk==="record"?rec:pts)[pn-1];return p?pf==="c"?hex(p.c):p[pf]:pf==="c"?"0x000000":0}return{xMin:lim(Math.min,X),yMin:lim(Math.min,Y),xMax:lim(Math.max,X),yMax:lim(Math.max,Y),xFirst:X[0]||0,yFirst:Y[0]||0}[w]})}
 function own(){shown.forEach(function(s,i){var t=mine[i];s.textContent=/ImgData/.test(t)?t:fill(t)})}
 function owns(){mybox.textContent="";shown=[];mine.forEach(function(t,i){var p=el("pre",{class:"out"}),a=el("textarea",{value:t,spellcheck:false,rows:3,"aria-label":L("Mẫu ","Template ")+(i+1),on:{input:function(){mine[i]=a.value;store.set("localStorage","moc_templates",JSON.stringify(mine));own()}}});shown.push(p);
   var b=btn(L("Chép","Copy"),function(){give(function(){return fill(mine[i])},b)});mybox.append(el("div",{class:"tpl"},el("div",{class:"th"},el("b",{text:L("Mẫu ","Template ")+(i+1)}),el("span",{class:"sp"}),b),p,el("details",{},el("summary",{text:L("Sửa mẫu","Edit template")}),a,mine.length>1&&btn(L("Bỏ mẫu này","Remove"),function(){mine.splice(i,1);store.set("localStorage","moc_templates",JSON.stringify(mine));owns()},"d"))))});
  mybox.append(el("div",{class:"qs"},btn(L("+ Thêm mẫu","+ Template"),function(){mine.push("touch.tap($xFirst, $yFirst)");store.set("localStorage","moc_templates",JSON.stringify(mine));owns()}),btn(L("Mẫu gốc","Defaults"),function(){if(confirm(L("Thay mọi mẫu bằng mẫu gốc?","Replace all templates with the defaults?"))){mine=FIRST.slice();store.set("localStorage","moc_templates","");owns()}})),el("details",{},el("summary",{text:L("Các biến dùng trong mẫu","Template variables")}),el("pre",{class:"out",text:"$pointInitList  $pointList\n$recordInitList  $recordList\n$point[n].x .y .c   $record[n].x .y .c\n$xMin $yMin $xMax $yMax $xFirst $yFirst\n$shiftRect.left .top .right .bottom   "+L("(vùng 1)","(region 1)")+"\n$metaRect.left .top .right .bottom   "+L("(vùng 2)","(region 2)")+"\n$shiftRectImgData  $metaRectImgData"})));own()}
 // To one editor open in another tab of this browser: the only one, or the one chosen from the list, the last used first (what they say to each other: P.script_edit).
 var tabs=null;
 function insert(){var t=out.dataset.code;if(!t)return say(L("Chọn mẫu trước","Choose a template first"),true);if(!window.BroadcastChannel)return say(L("Trình duyệt không hỗ trợ","Not supported by this browser"),true);if(tabs)tabs.close();
  var c=tabs=new BroadcastChannel("moc_code"),ask=Math.random().toString(36).slice(2),found=[],ok=false;function none(){say(L("Chưa có trình soạn nào mở ở tab khác","No editor is open in another tab"),true)}
  function give_(d){c.postMessage({to:d.here,code:t,ask:ask});setTimeout(function(){if(!ok)none()},1000)}
  c.onmessage=function(e){var d=e.data;if(!d||d.ask!==ask)return;if(d.here)found.push(d);else if(d.done){ok=true;say(L("Đã chèn vào ","Inserted into ")+d.done)}};c.postMessage({who:ask});
  setTimeout(function(){if(c!==tabs)return;found.sort(function(a,b){return b.used-a.used});if(!found.length)none();else if(found.length===1)give_(found[0]);else menu(insertion,found.map(function(d){return[short(d.name),function(){give_(d)}]}))},300)}
 var insertion=btn(L("Chèn vào trình soạn đang mở","Insert into the open editor"),insert);
 // page
 var tools=el("div",{class:"seg",role:"group","aria-label":L("Công cụ","Tool")});[["point",L("Lấy điểm","Points")],["a",L("Vùng 1","Region 1")],["b",L("Vùng 2","Region 2")],["tap",L("Bấm máy thật","Touch the phone")]].forEach(function(t){var b=btn(t[1],function(){tool=t[0];tools.querySelectorAll("button").forEach(function(x){x.setAttribute("aria-pressed",x===b)});view.dataset.tool=tool});b.setAttribute("aria-pressed",t[0]===tool);tools.append(b)});view.dataset.tool=tool;
 var f=el("input",{type:"file",accept:"image/*",style:"display:none",on:{change:function(){if(f.files[0]){turn=0;use(f.files[0]).catch(fail)}f.value=""}}}),turned=el("button",{type:"button",class:"warn",title:L("Ảnh đang xoay: thêm dòng này ở đầu script","The picture is turned: put this line at the top of the script"),on:{click:function(){copy(turned.textContent)}}});
 var deg=el("input",{type:"number",min:1,max:100,value:sim,"aria-label":L("Độ giống","Similarity"),on:{input:function(){sim=Math.max(1,Math.min(100,Math.round(+deg.value)||90));store.set("localStorage","moc_sim",String(sim));fresh()}}}),mag=el("input",{type:"range",min:4,max:28,value:big,"aria-label":L("Phóng to","Magnification"),on:{input:function(){big=+mag.value;look()}}}),same=el("input",{type:"checkbox",checked:auto,on:{change:function(){auto=same.checked;store.set("localStorage","moc_autocopy",auto?"1":"")}}});
 var glass=el("div",{class:"mag"},lens,el("div",{class:"mi"},where,el("div",{},chip,code_),rgb,mag)),wrap=el("div",{class:"pwrap"},view,glass);
 function show(k){var b=btn(L("Hiện","Show"),function(){marks[k]=!marks[k];b.setAttribute("aria-pressed",marks[k]);soon()});b.setAttribute("aria-pressed",true);b.className="tog";return b}
 function reread(a){a.forEach(function(p){if(p)p.c=colour(p.x,p.y)});fresh()}
 function import_(){var t=prompt(L("Dán danh sách điểm dạng {x, y, 0xRRGGBB}, …","Paste a list of points {x, y, 0xRRGGBB}, …"));if(!t)return;var a=[];t.replace(/\{\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(0x[\da-f]+|\d+)/gi,function(s,x,y,c){a.push({x:+x,y:+y,c:Number(c)&0xffffff})});if(!a.length)return say(L("Không thấy điểm nào","No points found"),true);pts=a;fresh()}
 main.append(el("div",{class:"pick"},
  el("section",{class:"card pcanvas"},el("div",{class:"bar"},btn(L("Chụp lại","Take picture"),task(shot),"p"),source,btn(L("Mở ảnh…","Open picture…"),function(){f.click()}),f,btn(L("Lưu ảnh","Save picture"),function(){if(!W)return;pic.toBlob(function(b){var a=el("a",{href:URL.createObjectURL(b),download:"screen.png"});document.body.append(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove()},4000)})}),btn(L("Xoay trái 90°","Turn left 90°"),function(){left()}),turned),el("div",{class:"bar tools"},tools,el("span",{class:"sp"}),btn("−",function(){zoom(.8)}),scale,btn("+",function(){zoom(1.25)})),wrap,
   el("details",{class:"help"},el("summary",{text:L("Phím tắt và cách dùng","Shortcuts and help")}),el("ul",{},[L("Bấm: lấy điểm. Kéo: dời ảnh. Lăn chuột hoặc hai ngón: phóng to, thu nhỏ.","Click: pick a point. Drag: move the picture. Wheel or two fingers: zoom."),L("Shift + kéo: vùng 1. Ctrl/⌘ + kéo: vùng 2. Kéo chuột phải: dời vùng. Kéo góc để chỉnh.","Shift + drag: region 1. Ctrl/⌘ + drag: region 2. Right drag: move the region. Drag a corner to adjust."),L("0: lấy điểm tại con trỏ. 1–5: ghi vào R1–R5. Mũi tên: nhích 1 điểm ảnh (Shift: 10).","0: pick at the pointer. 1–5: store in R1–R5. Arrows: move by one pixel (Shift: 10)."),L("M: dời cả danh sách điểm tới con trỏ. Delete: bỏ điểm cuối. C: chép lại mẫu vừa dùng. R: chụp lại. F: vừa khung.","M: move the whole list to the pointer. Delete: remove the last point. C: copy the last template again. R: new picture. F: fit."),L("Ctrl/⌘ + V: dán ảnh. Có thể kéo thả tệp ảnh vào trang.","Ctrl/⌘ + V: paste a picture. Picture files can be dropped on the page.")].map(function(t){return el("li",{text:t})})))),
  el("div",{class:"stack pdata"},
   card(L("Danh sách điểm","Points"),el("div",{class:"pad"},el("div",{class:"qs"},show("pts"),btn(L("Tự chọn","Auto pick"),choose),btn(L("Lấy lại màu","Read again"),function(){reread(pts)}),btn(L("Nhập","Import"),import_),btn(L("Tìm thử","Test"),task(search)),btn(L("Xoá hết","Clear"),function(){pts=[];fresh()},"d")),el("label",{class:"sim"},L("Độ giống","Similarity"),deg,"%"),table),count),
   card(L("Vùng","Regions"),el("div",{class:"pad"},areas)),
   card(L("Điểm nhớ R1–R5","Records R1–R5"),el("div",{class:"pad"},el("div",{class:"qs"},show("rec"),btn(L("Đưa vào danh sách","To the list"),function(){pts=rec.filter(Boolean).map(function(p){return{x:p.x,y:p.y,c:p.c}});fresh()}),btn(L("Lấy lại màu","Read again"),function(){reread(rec)}),btn(L("Xoá","Clear"),function(){rec=[null,null,null,null,null];fresh()},"d")),recs))),
  el("div",{class:"stack pcode"},card(L("Mã nhanh","Quick code"),el("div",{class:"pad"},el("label",{class:"sim"},same,L("Tự chép lại mẫu đang chọn mỗi khi lấy điểm hoặc vùng","Copy the chosen template again after every pick")),quick,out,el("div",{class:"qs"},btn(L("Chép","Copy"),function(){if(out.dataset.code)copy(out.dataset.code)},"p"),insertion))),card(L("Mẫu của tôi","My templates"),el("div",{class:"pad"},mybox)))));
 if(window.ResizeObserver){var was=0;new ResizeObserver(function(){var w=view.clientWidth;if(w!==was){was=w;fit()}else soon()}).observe(view)}else addEventListener("resize",fit);
 owns();fresh();shot().catch(fail);call("/api/cc/devices").then(function(r){return r.ok?r.json():null}).then(function(j){if(j&&j.code===0)sources(j.data)}).catch(function(){})};
main.className=entry;
// --- encript.html of the original: its encrypted format is its own, nothing here pretends to make it
P.encript=function(){main.append(card(L("Mã hoá script","Script encryption"),el("div",{class:"pad stack"},el("p",{text:L("XtouchPR không tạo được tệp .xxt: đó là định dạng mã hoá riêng của XXTouch. Lệnh /encript và /encript_file trả lỗi thay vì tạo một tệp giả.","XtouchPR cannot make .xxt files: that is the encrypted format of XXTouch alone. The commands /encript and /encript_file answer with an error instead of a made-up file.")}),
 el("p",{class:"m",text:L("Để giao script cho người khác, đóng gói thành .xpp trong ứng dụng hoặc gửi tệp .lua.","To hand a script to somebody else, pack it as .xpp in the app or send the .lua file.")}),el("a",{class:"open",href:"/script_choose.html",text:L("Về danh sách script","Back to the scripts")}))))};
(P[page]||P.script_choose)();
document.querySelectorAll(".keys button:not(.icon)").forEach(function(b,i){symbol(b,["home","lock","minus","plus","type"][i],b.textContent)});
addEventListener("keydown",function(e){if(e.key==="Escape")$("nav").classList.remove("open")});
})();
</script></body></html>
"""#
}

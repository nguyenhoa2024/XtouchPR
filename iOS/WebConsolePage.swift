/// Web console: one page for every address of the original (script_choose.html, script_edit.html, screen.html…). Same functions, own layout and code: a header with the state and
/// run/stop, a grouped menu, dense lists, light and dark. No external files. Commands: iOS/WebConsoleApi.swift and the routes of iOS/WebControl.swift.
enum WebConsolePage {
    static let names: Set<String> = Set(["script_choose", "script_edit", "screen", "log", "applist", "xxtouch_service", "xxtouch_auth", "picker", "action_conf", "startup_conf", "user_conf", "about"].flatMap { $0 == "applist" ? ["/applist.html"] : ["/" + $0, "/" + $0 + ".html"] })          // GET /applist is the command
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
header{height:62px;background:var(--card);color:var(--text);border-bottom:1px solid var(--line);padding:0 20px;gap:8px}
header b{display:flex;align-items:center;gap:10px;font-size:17px;letter-spacing:-.5px;width:184px}
header b svg{width:32px;height:32px;border-radius:8px;flex:none}
header .t{font-size:17px;font-weight:650;opacity:1;border-color:var(--line);padding-left:20px}
header button,header button.g:disabled,header button.x:disabled{background:var(--card);color:var(--text);border-color:var(--line)}
header button.g,button.g{background:#0a7d4f;border-color:#0a7d4f;color:white}
header button.x{background:#c22e46;border-color:#c22e46;color:white}
button{font-weight:550;box-shadow:0 1px 2px #16215109;transition:transform .14s}
button:enabled:active{transform:translateY(1px)}
.chip{background:var(--bg);color:var(--mute);padding:7px 12px;gap:9px;margin-right:6px;font-size:12px}
.chip.on{background:var(--soft);color:var(--go)}
.chip.on i{background:var(--go);box-shadow:0 0 0 3px #18ae8022}
.chip span{overflow:hidden;text-overflow:ellipsis}
nav{top:62px;padding:6px 12px}
nav h4{font-size:10px;letter-spacing:1.25px;margin:16px 11px 6px}
nav a{padding:8px 10px;gap:11px;font-weight:500}
nav a.on{box-shadow:inset 3px 0 var(--tint)}
main{margin-top:62px;padding:20px;min-height:calc(100% - 62px);max-width:1600px}
.card{box-shadow:0 2px 5px #14203c05,0 6px 18px #14203c04;border-radius:14px;min-width:0}
.bar,.card>h3{padding:12px 16px;min-height:59px}
.split{grid-template-columns:minmax(0,1fr) clamp(340px,29vw,460px);gap:20px}
.stack,.ed{grid-template-columns:minmax(0,1fr)}
.ed{grid-template-columns:auto minmax(0,1fr);height:calc(100vh - 390px);font:14px/1.7 monospace}
.ed pre{padding:18px;color:#86a3a9;border-right:1px solid #ffffff18}
.ed textarea{padding:18px;min-width:0;caret-color:#8ff0df}
.ed textarea:focus{box-shadow:inset 0 0 0 2px #2fb7ab}
.logs{padding:16px 20px;line-height:1.75}
.logs .e{background:#ee435314}
.row{gap:12px;padding:9px 16px;min-height:50px}
.row.sel{background:var(--tint2);box-shadow:inset 3px 0 var(--tint)}
.row.sel .n,.crumb button:last-child{color:var(--tint);font-weight:650}
.row input{margin:0}
.row .m{font-size:12px;text-align:right;font-variant-numeric:tabular-nums}
.row:not(.app) .m+.m{width:126px}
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
.files input[type=search]{width:clamp(104px,11vw,220px)}
input::placeholder{color:var(--mute);opacity:1}
.labels{display:flex;gap:12px;padding:9px 60px 9px 79px;background:var(--bg);border-bottom:1px solid var(--line);color:var(--mute);font-size:11px;font-weight:600}
.labels span:last-child{width:126px;text-align:right}
.stage>.pad,.screen,.picker .split>section{background:radial-gradient(var(--dot) .9px,transparent 1px) 0 0/15px 15px,var(--bg)}
.stage{position:sticky;top:82px}
.stage>.pad{padding:26px 10px 16px}
.stage h3 a{text-decoration:none;font-size:12px}
.phone{width:min(100%,max(176px,calc((100vh - 272px)*.562)),380px);margin:auto;border-radius:22px;box-shadow:0 0 0 6px #12141b,0 0 0 8px #787b87,0 14px 28px #10152738}
.live{max-width:430px;padding:10px}
.live .phone{width:min(100%,calc((100vh - 204px)*.562))}
.keys{margin:25px auto 0;background:var(--card);border:1px solid var(--line);box-shadow:0 3px 8px #1923420b;border-radius:12px;width:fit-content;padding:4px;gap:1px}
.keys button{padding:0;width:44px;height:38px;box-shadow:none;border:none}
.picker .bar{background:var(--card)}
.picker .split>section>.pad{width:min(100%,calc((100vh - 188px)*.562 + 28px))}
.app{padding:15px 20px}.app img{width:40px;height:40px;border-radius:10px}
.app .m:first-of-type{flex:1}
.set{padding:14px 18px}.off{opacity:1;color:var(--mute)}
input,select,.stack,.set div{min-width:0;max-width:100%}
.drop.over{position:fixed;inset:75px 20px auto;z-index:40}
@media(max-width:1100px){.split{grid-template-columns:minmax(0,1fr) 302px;gap:12px}main{padding:12px}.files .hide,.labels{display:none}.files .crumb{width:100%}.files input[type=search]{flex:1}}
@media(max-width:960px){header b{width:auto}header .t{display:none}nav{transform:translateX(-102%)}nav.open{transform:none;box-shadow:0 10px 40px #0003}#menu{display:block}main{margin-left:0}}
@media(max-width:760px){
header{padding:0 9px;gap:5px;height:56px}header b{display:none}header .t{display:block;font-size:14px;padding:0;flex:auto;max-width:30vw}
header button{padding:0;width:35px;flex:none}header button i{display:inline-block}
.chip{padding:7px;margin:0;min-width:22px;gap:0}.chip span{margin-left:7px}
nav{top:56px}main{margin-top:56px;padding:10px}
.split{grid-template-columns:minmax(0,1fr)}.bar,.card>h3{padding:10px;gap:6px}
.bar button{padding:6px 8px;font-size:12px}.files input[type=search]{width:64px}
.row{padding:8px 12px;gap:9px}.stage{position:static}
.live .phone{width:min(100%,calc((100vh - 184px)*.562))}
.ed .nums{padding:0 6px}
.app{padding:12px}.app .m{display:none}
}
.ed{font:13.5px/22px ui-monospace,SFMono-Regular,Menlo,Consolas,"DejaVu Sans Mono",monospace;height:calc(100vh - 372px);-webkit-text-size-adjust:100%;font-variant-ligatures:none}
.ed .nums{padding:0 12px;min-width:4ch;color:#7f8dab;border-right:1px solid #ffffff18;text-align:right;overflow:hidden;user-select:none;-webkit-user-select:none;white-space:pre}
.code{position:relative;overflow:hidden;min-width:0}.code>*{position:absolute;inset:0;margin:0;width:100%;height:100%}.back{overflow:hidden;pointer-events:none;color:#dbe5f3}.h-lines{position:absolute;top:0;left:14px;white-space:pre;tab-size:4}
.ed .code textarea{padding:14px;font:inherit;line-height:inherit;letter-spacing:0;color:transparent;-webkit-text-fill-color:transparent;caret-color:#8ff0df;tab-size:4;font-variant-ligatures:none}.ed textarea::selection{background:#2fb7ab59}
.h-k{color:#c792ea}.h-s{color:#a5d6a7}.h-n{color:#f7b267}.h-c{color:#8593ad}.h-f{color:#82aaff}.h-b{color:#5fd7e6}.h-l{color:#4fd1c5}.h-d{color:#ffd580}.h-p{color:#cbd5e1}.h-o{color:#89ddff}
pre.out{color:#dbe5f3}
.themes{display:flex;gap:4px;margin:16px 6px 10px;padding:3px;background:var(--bg);border-radius:10px}.themes button{flex:auto;border:0;background:none;box-shadow:none;padding:4px 2px;min-height:30px;font-size:11.5px;white-space:nowrap;color:var(--mute)}.themes button[aria-pressed=true]{background:var(--card);color:var(--text);box-shadow:0 1px 3px #0002}
@media(pointer:coarse){.ed{font-size:16px;line-height:25px}}
.pick{display:grid;grid-template-columns:minmax(0,1fr) 288px minmax(300px,340px);gap:16px;align-items:start}.pcanvas{position:sticky;top:78px}
.pwrap{height:calc(100vh - 252px);min-height:340px;background:repeating-conic-gradient(var(--bg) 0 25%,var(--line) 0 50%) 0 0/18px 18px}.pv{display:block;width:100%;height:100%;touch-action:none;cursor:crosshair;outline-offset:-2px;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}.pv[data-tool=tap]{cursor:pointer}
.tools .sp{flex:1}.seg{display:inline-flex;border:1px solid var(--line);border-radius:9px;overflow:hidden}.seg button{border:0;border-radius:0;box-shadow:none;border-right:1px solid var(--line)}.seg button:last-child{border:0}.seg button[aria-pressed=true],.tog[aria-pressed=true],.quick button.on{background:var(--tint2);color:var(--tint);border-color:var(--tint)}
.warn{background:#fff3d6;color:#7a4b00;border-color:#e9c87a}.help{border-top:1px solid var(--line);padding:8px 14px;color:var(--mute);font-size:12.5px}.help ul{margin:6px 0 2px;padding-left:18px}summary{cursor:pointer;color:var(--tint);font-size:12.5px;padding:3px 0}
.pwrap{position:relative}.mag{position:absolute;top:10px;right:10px;display:flex;gap:11px;align-items:center;padding:8px 12px 8px 8px;background:var(--card);border:1px solid var(--line);border-radius:14px;box-shadow:0 6px 20px #0003;opacity:.96;pointer-events:none}.mag.other{right:auto;left:10px}.mag input{pointer-events:auto}.lens{width:112px;height:112px;border-radius:9px;border:1px solid var(--line);flex:none}.mi{display:grid;gap:5px;width:104px;font-variant-numeric:tabular-nums}.mi b{font-size:16px}.mi code{font-size:13px;margin-left:7px}.mi input{padding:0;min-height:0;width:100%}.sw{display:inline-block;width:18px;height:18px;border-radius:5px;border:1px solid var(--line);vertical-align:middle;flex:none}
.qs{display:flex;flex-wrap:wrap;gap:6px}.qs button{padding:4px 9px;min-height:30px;font-size:12.5px}.quick h4{margin:12px 0 6px;font-size:11px;letter-spacing:.6px;text-transform:uppercase;color:var(--mute)}.sim{display:flex;align-items:center;gap:8px;margin:10px 0 6px;color:var(--mute);font-size:12.5px}.quick+.out{margin:14px 0 10px}.pcode .sim{margin:0}.sim input[type=number]{width:70px;min-height:30px;padding:3px 8px}
.plist{max-height:300px;overflow:auto}.pr{display:flex;align-items:center;gap:8px;min-height:33px;border-bottom:1px solid var(--line);font-size:12.5px;font-variant-numeric:tabular-nums}.pr:last-child{border:0}.pr>b{min-width:20px}.pr .xy{flex:1}.pr input{flex:1;min-width:0;width:90px;min-height:28px;padding:3px 7px;font-size:12px}.pr .ok{width:14px;color:var(--go)}.pr .icon{font-size:12px;padding:2px 6px;min-height:26px}
.picker .pick .stack .pad{text-align:left}.areas .pr{min-height:44px}.areas b{width:72px}.areas small{display:block;font-weight:400;color:var(--mute);font-size:11px}.pick .out{max-height:230px;white-space:pre-wrap;word-break:break-word;text-align:left}.tpl{border-bottom:1px solid var(--line);padding:0 0 8px;margin:0 0 10px}.th{display:flex;align-items:center;margin-bottom:6px}.th button{min-height:28px;padding:3px 10px}.tpl textarea{width:100%;font:12.5px/1.5 ui-monospace,Menlo,monospace;margin:4px 0 6px}.tpl .out{max-height:110px}
@media(max-width:1320px){.pick{grid-template-columns:minmax(0,1fr) 330px}.pcanvas{grid-row:1/3}.pcode{grid-column:2;grid-row:1}.pdata{grid-column:2}}
@media(max-width:760px){.lens{width:72px;height:72px}.mag{top:6px;right:6px;padding:5px 9px 5px 5px;gap:8px}.mag.other{left:6px}.mi{width:78px;gap:1px;font-size:12px}.mi b{font-size:13px}.mi>.m,.mi input{display:none}.pick{grid-template-columns:minmax(0,1fr)}.pcanvas{position:static;grid-row:auto}.pcode,.pdata{grid-column:1;grid-row:auto}.pwrap{height:62vh}.seg button{padding:6px 7px}}
@media(prefers-reduced-motion:reduce){*{transition:none!important}}
.phone:not([src]){aspect-ratio:375/667;color:white}
.stage{align-self:start}.stage .card{background:var(--card)}.picker .stack canvas{display:block;margin:auto;background:repeating-conic-gradient(var(--bg) 0 25%,var(--line) 0 50%) 0 0/18px 18px}.picker .stack .pad{text-align:center}.picker pre{text-align:left}
.app .m{margin-right:24px;text-align:left}
.app .n{font-weight:600}
#lang{color:var(--mute);font-size:12px}
nav a{letter-spacing:-.15px}
button:disabled{opacity:1;color:var(--mute)!important;background:var(--bg)!important;border-color:var(--line)!important}
@media(max-width:760px){
header button{flex:none}header .t{flex:1 1 40px;min-width:40px;max-width:none;font-size:13px}
.chip{flex:0 1 auto;min-width:28px;max-width:30vw}.chip.on span{position:absolute;clip-path:inset(100%);width:1px}
.files .sp{display:none}.files .bar{gap:5px}.files .bar input{flex:1}
.script_edit .bar b{flex-basis:100%}.script_edit .bar button{flex:auto}
.app .m{margin:0}
}
</style></head><body>
<header><button id="menu" aria-label="Menu">☰</button><b><svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" viewBox="0 0 1024 1024"><radialGradient id="b" cx=".32" cy=".12" r=".95"><stop offset="0.0" stop-color="#138894"/><stop offset="0.5" stop-color="#064e62"/><stop offset="1.0" stop-color="#03192e"/></radialGradient><linearGradient id="f" x1="0" y1="0" x2=".18" y2="1"><stop offset="0.0" stop-color="#ffffe4"/><stop offset="0.5" stop-color="#75ffda"/><stop offset="1.0" stop-color="#14bbbf"/></linearGradient><rect width="1024" height="1024" fill="url(#b)"/><filter id="s" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="17"/></filter><g opacity=".34" transform="translate(0 21)" filter="url(#s)"><g transform="translate(61 0) skewX(-7)"><path fill="#100329" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g opacity=".38" transform="translate(0 9)"><g transform="translate(61 0) skewX(-7)"><path fill="#190943" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(0 -3)"><g transform="translate(61 0) skewX(-7)"><path fill="white" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(61 0) skewX(-7)"><path fill="url(#f)" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></svg>XtouchPR</b><span class="t" id="title"></span><span class="sp"></span><span class="chip" role="status" id="state"><i></i><span></span></span><button class="g" id="run"><i>▶</i><span></span></button><button id="pause"><i>❚❚</i><span></span></button><button class="x" id="stop"><i>■</i><span></span></button><button id="lang" title="Ngôn ngữ / Language"></button></header>
<nav id="nav"></nav><main id="main"></main><div id="toast" role="status"></div>
<script>
"use strict";
(function(){
var store={get:function(s,k){try{return window[s].getItem(k)||""}catch(e){return ""}},set:function(s,k,v){try{v?window[s].setItem(k,v):window[s].removeItem(k)}catch(e){}}};
var lang=store.get("localStorage","moc_lang")||"vi";
function L(vi,en){return lang==="en"?en:vi}
document.documentElement.lang=lang;
var $=function(i){return document.getElementById(i)},main=$("main"),page=(location.pathname.replace(/^\//,"").replace(/\.html$/,"")||"script_choose"),query=new URLSearchParams(location.search);
function el(tag,at){var n=document.createElement(tag);if(at&&at.spellcheck===false)[["spellcheck","false"],["autocorrect","off"],["autocapitalize","off"],["autocomplete","off"],["data-gramm","false"],["translate","no"]].forEach(function(a){n.setAttribute(a[0],a[1])});for(var k in at||{}){var v=at[k];if(v==null||v===false)continue;if(k==="on")for(var e in v)n.addEventListener(e,v[e]);else if(k==="text")n.textContent=v;else if(k==="class")n.className=v;else if(k in n&&k!=="list"&&k!=="style")n[k]=v;else n.setAttribute(k,v)}for(var i=2;i<arguments.length;i++)[].concat(arguments[i]).forEach(function(c){if(c!=null&&c!==false)n.append(c)});return n}
function btn(text,fn,cls){return el("button",{type:"button",class:cls||"",text:text,on:{click:fn}})}
function card(title,body,extra){return el("section",{class:"card"},el("h3",{},title,el("span",{class:"sp"}),extra||null),body)}
var toastTimer;function say(t,bad){var n=$("toast");n.textContent=t;n.className="on"+(bad?" bad":"");clearTimeout(toastTimer);toastTimer=setTimeout(function(){n.className=""},bad?5000:2200)}
function fail(e){say(e&&e.message||String(e),true)}
function task(fn,done){return function(){return Promise.resolve().then(fn).then(function(){if(done)say(done)}).catch(fail)}}
// --- session: no password in the local network (setting of the app), otherwise it is asked for
var token=store.get("sessionStorage","moc_token"),entering=null;
function login(pw){return fetch("/api/login",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({password:pw})}).then(function(r){return r.ok?r.json():null}).then(function(j){if(!j||!j.token)return false;token=j.token;store.set("sessionStorage","moc_token",token);store.set("sessionStorage","moc_role",j.role||"");return true})}
function enter(){if(!entering)entering=login("").then(function(ok){return ok||ask()}).finally(function(){entering=null});return entering}
function ask(){var pw=window.prompt(L("Mật khẩu của XtouchPR","XtouchPR password"));if(!pw)return Promise.reject(new Error(L("Cần đăng nhập","Sign in needed")));return login(pw).then(function(ok){if(ok)return true;say(L("Sai mật khẩu","Wrong password"),true);return ask()})}
function call(path,opt,again){opt=opt||{};var h=Object.assign({},opt.headers);if(token)h.Authorization="Bearer "+token;
 return (token?Promise.resolve():enter()).then(function(){if(token)h.Authorization="Bearer "+token;return fetch(path,Object.assign({},opt,{headers:h}))}).then(function(r){if(r.status!==401||again)return r;token="";store.set("sessionStorage","moc_token","");return enter().then(function(){return call(path,opt,true)})})}
function post(path,body){return call(path,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(body||{})}).then(function(r){return r.json().catch(function(){return null}).then(function(j){if(!r.ok||!j||j.code!==0)throw new Error(j&&(j.message||j.error)||"HTTP "+r.status);return j.data})})}
function files(dir){return post("/file_list",{directory:dir}).then(function(d){return (d&&d.list||d||[]).filter(function(f){return f.name!=="."&&f.name!==".."})})}
function text64(s){var b=new TextEncoder().encode(s),o="";for(var i=0;i<b.length;i+=8192)o+=String.fromCharCode.apply(null,b.subarray(i,i+8192));return btoa(o)}
function copy(t){(navigator.clipboard&&window.isSecureContext?navigator.clipboard.writeText(t):new Promise(function(ok,no){var a=el("textarea",{value:t});document.body.append(a);a.select();document.execCommand("copy")?ok():no(new Error("copy"));a.remove()})).then(function(){say(L("Đã sao chép","Copied"))}).catch(fail)}
function menu(at,items){close();var p=el("div",{class:"pop",id:"pop"},items.filter(Boolean).map(function(i){return btn(i[0],function(){close();i[1]()},i[2])}));document.body.append(p);var r=at.getBoundingClientRect();p.style.left=Math.max(6,Math.min(r.right-p.offsetWidth,innerWidth-p.offsetWidth-6))+"px";p.style.top=Math.min(r.bottom+4,innerHeight-p.offsetHeight-6)+"px";p.firstChild.focus();setTimeout(function(){addEventListener("click",close,{once:true})},0)}
function close(){var p=$("pop");if(p)p.remove()}
addEventListener("keydown",function(e){if(e.key==="Escape")close()});
// --- menu
var I={script:"M6 3h8l4 4v14H6zM14 3v4h4",edit:"M4 20h4L19 9l-4-4L4 16z",screen:"M7 2h10v20H7zM11 19h2",log:"M5 4h14v16H5zM8 9h8M8 13h8M8 17h5",apps:"M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",dev:"M12 3v8M6.5 7a8 8 0 1 0 11 0",key:"M14 10a4 4 0 1 0-3 3l2 2h2v2h2v2h3v-3l-6-6z",color:"M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.500 6-11 6-11z",dict:"M5 5h14M12 5v14M8 19h8",cc:"M3 5h12v9H3zM15 9h6v11h-6zM6 18h6",vol:"M4 9v6h4l5 4V5L8 9zM17 9a4 4 0 0 1 0 6",boot:"M12 2c4 3 5 7 5 11l2 3-4 1-3 4-3-4-4-1 2-3c0-4 1-8 5-11z",conf:"M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4",up:"M12 16V4M7 9l5-5 5 5M4 20h16",info:"M12 11v6M12 7v.1M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z"};
Object.assign(I,{script:"M4 5h16v14H4zM7 9l3 3-3 3m6 0h4",dir:"M2 6q0-2 2-2h6l2 3h8q2 0 2 2v9q0 2-2 2H4q-2 0-2-2z",lua:"M7 7l-5 5 5 5m10-10 5 5-5 5M14 4l-4 16",img:"M3 3h18v18H3zM3 17l6-6 5 5 3-3 4 4M15 8h1",xpp:"M3 7l9-5 9 5v10l-9 5-9-5zM3 7l9 5 9-5m-9 5v10",home:"M3 10l9-8 9 8v11h-7v-7h-4v7H3z",lock:"M5 10h14v11H5zM8 10V7a4 4 0 0 1 8 0v3",minus:I.vol+"M17 12h5",plus:I.vol+"M17 12h5m-2.5-2.5v5",type:"M2 5h20v14H2zM6 9h.2M10 9h.2M14 9h.2M18 9h.2M8 15h8",refresh:"M20 10a8 8 0 1 0 0 5M20 4v6h-6",menu:"M3 6h18M3 12h18M3 18h18",run:"M6 3l14 9-14 9z",pause:"M8 5v14M16 5v14",stop:"M5 5h14v14H5z"});
function svg(k){var a=document.createElementNS("http://www.w3.org/2000/svg","svg");a.setAttribute("viewBox","0 0 24 24");a.setAttribute("class","ui");a.setAttribute("aria-hidden","true");var p=document.createElementNS(a.namespaceURI,"path");p.setAttribute("d",I[k]||I.log);a.append(p);return a}
function symbol(b,k,t){b.title=t;b.setAttribute("aria-label",t);b.replaceChildren(svg(k));return b}
symbol($("menu"),"menu",L("Danh mục","Menu"));
["run","pause","stop"].forEach(function(k){$(k).firstChild.replaceChildren(svg(k))});
var M=[[L("Điều khiển","Control"),[["script_choose","script",L("Script","Scripts")],["script_edit","edit",L("Soạn mã","Editor")],["screen","screen",L("Màn hình trực tiếp","Live screen")],["log","log",L("Nhật ký","Log")]]],
[L("Thiết bị","Device"),[["applist","apps",L("Ứng dụng","Apps")],["xxtouch_service","dev",L("Thiết bị & dịch vụ","Device & services")],["xxtouch_auth","key",L("Giấy phép","License")]]],
[L("Công cụ","Tools"),[["picker","color",L("Lấy màu, toạ độ","Colours & coordinates")],["panel","conf",L("Bảng tổng hợp","All-in-one panel")],["matrix_dict","dict",L("Từ điển chữ","Glyph dictionary")],["cc","cc",L("Nhiều thiết bị","Many devices")]]],
[L("Cài đặt","Settings"),[["action_conf","vol",L("Phím âm lượng","Volume buttons")],["startup_conf","boot",L("Script khởi động","Start-up script")],["user_conf","conf",L("Tuỳ chọn","Preferences")],["upgrade","up",L("Cập nhật","Update")],["about","info",L("Giới thiệu","About")]]]];
var here="";M.forEach(function(g){$("nav").append(el("h4",{text:g[0]}));g[1].forEach(function(p){var a=el("a",{href:"/"+p[0]+".html",class:p[0]===page?"on":""});a.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="'+I[p[1]]+'"/></svg>';a.append(p[2]);if(p[0]===page){here=p[2];a.setAttribute("aria-current","page")}$("nav").append(a)})});
(function(){var b=el("div",{class:"themes",role:"group","aria-label":L("Giao diện","Theme")}),now=store.get("localStorage","moc_theme");[["",L("Tự động","Auto")],["light",L("Sáng","Light")],["dark",L("Tối","Dark")]].forEach(function(t){b.append(el("button",{type:"button",text:t[1],"aria-pressed":String(t[0]===now),on:{click:function(){store.set("localStorage","moc_theme",t[0]);location.reload()}}}))});$("nav").append(b)})();
$("title").textContent=here;document.title=here+" · XtouchPR";$("menu").onclick=function(){$("nav").classList.toggle("open")};main.addEventListener("click",function(){$("nav").classList.remove("open")});
$("lang").textContent=lang.toUpperCase();$("lang").onclick=function(){store.set("localStorage","moc_lang",lang==="en"?"vi":"en");location.reload()};
// --- state and the three buttons of the header
var running=false,paused=false,chosen="";function word(id,t){$(id).lastChild.textContent=t;$(id).setAttribute("aria-label",t)}word("run",L("Chạy","Run"));word("stop",L("Dừng","Stop"));
function state(){return call("/api/status").then(function(r){return r.json()}).then(function(j){running=!!j.running;paused=!!j.paused;show()}).catch(function(){$("state").className="chip";$("state").lastChild.textContent=L("Mất kết nối","Not connected")})}
function show(){$("state").className="chip"+(running?" on":"");$("state").lastChild.textContent=running?(paused?L("Tạm dừng","Paused"):L("Đang chạy","Running"))+(chosen?" · "+chosen.split("/").pop():""):chosen?chosen.split("/").pop():L("Sẵn sàng","Ready");$("state").title=$("state").lastChild.textContent;$("run").disabled=running;$("stop").disabled=!running;$("pause").disabled=!running;$("pause").firstChild.replaceChildren(svg(paused?"run":"pause"));word("pause",paused?L("Tiếp tục","Resume"):L("Tạm dừng","Pause"))}
function selected(){return post("/get_selected_script_file").then(function(d){chosen=d&&(d.filename||d)||"";if(typeof chosen!=="string")chosen="";if(chosen&&!/^\/?lua\//.test(chosen)&&chosen[0]!=="/")chosen="/lua/scripts/"+chosen;show();return chosen}).catch(function(){return ""})}
function runSelected(){return post("/launch_script_file").then(function(){say(L("Đã chạy","Started"));setTimeout(state,300)})}
$("run").onclick=task(runSelected);$("stop").onclick=task(function(){return post("/stop_script").then(function(){setTimeout(state,300)})});$("pause").onclick=task(function(){return post(paused?"/resume_script":"/pause_script").then(function(){setTimeout(state,200)})});
show();state().then(selected);setInterval(function(){if(!document.hidden)state()},2500);
// --- live screen: pictures one after the other, touches in the order they were made
function live(wide){
 var img=el("img",{class:"phone",alt:L("Màn hình thiết bị","Device screen"),draggable:false}),on=true,scale=wide?.6:.4,old="",tail=Promise.resolve(),down=false,last=0;
 function next(){if(!on)return;if(document.hidden||!img.isConnected&&img.dataset.seen){setTimeout(next,600);return}img.dataset.seen=1;
  call("/snapshot?ext=jpg&compress=0.6&zoom="+scale+"&t="+Date.now()).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){var u=URL.createObjectURL(b);img.onload=img.onerror=function(){if(old)URL.revokeObjectURL(old);old=u;setTimeout(next,wide?40:350)};img.src=u}).catch(function(){setTimeout(next,1500)})}
 function send(phase,e){var r=img.getBoundingClientRect(),w=img.naturalWidth/scale,h=img.naturalHeight/scale,x=(e.clientX-r.left)/r.width*w,y=(e.clientY-r.top)/r.height*h;if(!w)return;tail=tail.then(function(){return post("/touch",{phase:phase,x:Math.max(0,Math.min(w-1,x)),y:Math.max(0,Math.min(h-1,y))})}).catch(fail)}
 img.addEventListener("pointerdown",function(e){e.preventDefault();img.setPointerCapture(e.pointerId);down=true;send("down",e)});img.addEventListener("pointermove",function(e){if(down&&e.timeStamp-last>30){last=e.timeStamp;send("move",e)}});
 ["pointerup","pointercancel"].forEach(function(n){img.addEventListener(n,function(e){if(down){down=false;send("up",e)}})});img.addEventListener("contextmenu",function(e){e.preventDefault()});
 function key(name){return task(function(){return post("/press",{key:name})})}
 next();return el("div",{},img,el("div",{class:"keys"},btn("Home",key("HOMEBUTTON")),btn(L("Khoá","Lock"),key("LOCK")),btn("Vol −",key("VOLUMEDOWN")),btn("Vol +",key("VOLUMEUP")),btn(L("Gõ chữ…","Type…"),task(function(){var t=prompt(L("Chữ gửi tới ô đang nhập","Text for the focused field"));if(!t)return;var q="";while(t.indexOf("]"+q+"]")>=0)q+="=";return call("/spawn",{method:"POST",body:"sys.input_text(["+q+"["+t+"]"+q+"])"}).then(function(r){return r.json()}).then(function(j){if(j.code)throw new Error(j.message)})}))))}
// --- log stream
// JSON that a script logs as it came: its \\n, \\t, \\/ and \\u1ea1 are shown as what they mean. The file keeps the text.
function readable(t){return /["{\[].*\\[nrtu\/]/.test(t)?t.replace(/\\u([\da-f]{4})/gi,function(a,h){return String.fromCharCode(parseInt(h,16))}).replace(/\\r\\n|\\n/g,"\n    ").replace(/\\t/g,"    ").replace(/\\\//g,"/"):t}
// The device ends a stream after half an hour, or when the application starts again, and sends the last lines once more to a new one: those that stand here already are left out.
function logs(big){var box=el("div",{class:"logs"+(big?" big":"")}),hold=false,all=0,seen=[],fresh=null;box.setAttribute("translate","no");
 function wipe(){box.textContent="";all=0}
 function add(t){if(fresh){fresh.push(t);return}seen.push(t);if(seen.length>8)seen.shift();put(t)}
 function settle(){var l=fresh||[],i=seen.length?l.length-1:-1;fresh=null;while(i>=0&&!seen.every(function(t,k){var n=i-seen.length+1+k;return n<0||l[n]===t}))i--;l.slice(i+1).forEach(add)}
 function put(t){if(hold)return;var end=box.scrollTop+box.clientHeight>box.scrollHeight-30;box.append(el("div",{text:readable(t),class:/⛔|error|lỗi/i.test(t)?"e":""}));if(++all>3000){box.firstChild.remove();all--}if(end)box.scrollTop=box.scrollHeight}
 function open(){call("/api/log/stream").then(function(r){if(!r.ok||!r.body)throw 0;var rd=r.body.getReader(),dec=new TextDecoder(),buf="",name="";if(seen.length){fresh=[];setTimeout(settle,500)}(function read(){rd.read().then(function(x){if(x.done)throw 0;buf+=dec.decode(x.value,{stream:true});var i;while((i=buf.indexOf("\n"))>=0){var l=buf.slice(0,i).replace(/\r$/,"");buf=buf.slice(i+1);if(l.indexOf("event:")===0)name=l.slice(6).trim();else if(!l)name="";else if(l.indexOf("data:")===0){var d=l.slice(5).replace(/^ /,"");if(name==="clear"){wipe();seen=[];if(fresh)fresh=[]}else if(name==="dropped")put("… ("+d+L(" dòng bị bỏ qua)"," lines skipped)"));else if(!name)add(d)}}read()}).catch(function(){setTimeout(open,2000)})})()}).catch(function(){setTimeout(open,3000)})}
 open();return{box:box,hold:function(v){hold=v},clear:wipe}}
var P={};
// --- scripts
P.script_choose=function(){
 var dir=query.get("path")||"/lua/scripts",list=el("div"),crumb=el("div",{class:"crumb"}),filter=el("input",{placeholder:L("Tìm…","Search…"),type:"search",on:{input:draw}}),items=[],drop;
 function join(n){return (dir==="/"?"":dir)+"/"+n}
 function load(){return Promise.all([files(dir),selected()]).then(function(r){items=r[0].sort(function(a,b){return (b.mode==="directory")-(a.mode==="directory")||b.change-a.change||a.name.localeCompare(b.name)});draw()}).catch(fail)}
 function go(d){dir=d||"/";history.replaceState(null,"","?path="+encodeURIComponent(dir));path();load()}
 function path(){crumb.textContent="";crumb.append(btn("~",function(){go("/")}));var at="";dir.split("/").filter(Boolean).forEach(function(p){at+="/"+p;var t=at;crumb.append("/",btn(p,function(){go(t)}))})}
 function same(n){return chosen.replace(/^\//,"")===join(n).replace(/^\//,"")}
 function choose(n){return post("/select_script_file",{filename:join(n).replace(/^\/lua\/scripts\//,"")}).then(selected).then(draw)}
 function draw(){var q=filter.value.toLowerCase();list.textContent="";items.filter(function(f){return f.name.toLowerCase().indexOf(q)>=0}).forEach(function(f){
  var d=f.mode==="directory",x=d?"dir":(f.name.split(".").pop()||"").toLowerCase(),r=/^(lua|xxt|xpp)$/.test(x);
  if(d&&/\.xpp$/i.test(f.name)){r=true;x="xpp"}
  var row=el("div",{class:"row"+(same(f.name)?" sel":"")},r?el("input",{type:"radio",name:"s",checked:same(f.name),"aria-label":f.name,on:{change:task(function(){return choose(f.name)})}}):el("span",{style:"width:17px"}),el("span",{class:"tag "+(/^(png|jpe?g|gif)$/.test(x)?"img":x),title:x.toUpperCase()},svg(/^(png|jpe?g|gif)$/.test(x)?"img":x==="json"?"lua":/^(dir|lua|xpp)$/.test(x)?x:"log")),
   el("span",{class:"n",tabIndex:0,role:"button",title:f.name,text:f.name,style:"cursor:pointer",on:{click:function(){d&&!r?go(join(f.name)):r?task(function(){return choose(f.name)})():location.href="/script_edit.html?file="+encodeURIComponent(join(f.name))}}}),el("span",{class:"m hide",text:d?"":size(f.size)}),el("span",{class:"m hide",text:new Date(f.change*1000).toLocaleString(lang,{month:"short",day:"numeric",hour:"2-digit",minute:"2-digit",hour12:false})}));
  var more=el("button",{class:"icon",text:"⋯","aria-label":L("Thao tác","Actions")+" "+f.name,on:{click:function(){menu(more,[r&&[L("Chạy ngay","Run now"),task(function(){return choose(f.name).then(runSelected)})],!d&&[L("Sửa","Edit"),function(){location.href="/script_edit.html?file="+encodeURIComponent(join(f.name))}],!d&&[L("Tải về","Download"),task(function(){return save(join(f.name),f.name)})],[L("Đổi tên","Rename"),task(function(){var n=prompt(L("Tên mới","New name"),f.name);if(n&&n!==f.name)return post("/rename_file",{filename:join(f.name),newfilename:join(n)}).then(load)})],[L("Xoá","Delete"),task(function(){if(confirm(L("Xoá ","Delete ")+f.name+"?"))return post(d?"/rmdir":"/remove_file",d?{directory:join(f.name)}:{filename:join(f.name)}).then(load)}),"d"]])}}});
  row.querySelector(".n").onkeydown=function(e){if(e.key==="Enter"||e.key===" "){e.preventDefault();this.click()}};row.append(more);list.append(row)});if(!list.firstChild)list.append(el("div",{class:"pad m",text:L("Không có mục nào","Nothing here")}))}
 function up(files){var a=[].slice.call(files),n=0;(function one(){if(!a.length){say(n+L(" tệp đã tải lên"," files uploaded"));return load()}var f=a.shift();call("/api/file?path="+encodeURIComponent(join(f.webkitRelativePath||f.name)),{method:"PUT",body:f}).then(function(r){if(!r.ok)return r.json().catch(function(){return{}}).then(function(j){throw new Error(f.name+": "+(j.message||"HTTP "+r.status))});n++;one()}).catch(function(e){fail(e);load()})})()}
 function make(folder){var n=prompt(folder?L("Tên thư mục","Folder name"):L("Tên tệp","File name"),folder?"":"script.lua");if(n)return (folder?post("/mkdir",{directory:join(n)}):post("/write_file",{filename:join(n),data:text64(/\.lua$/i.test(n)?"-- "+n+"\n":"")})).then(load)}
 var pick=el("input",{type:"file",multiple:true,style:"display:none",on:{change:function(){up(pick.files);pick.value=""}}});
 drop=el("div",{class:"drop"},el("div",{text:L("Kéo thả tệp vào đây","Drop files here")}),el("div",{style:"padding-top:8px"},btn(L("Chọn tệp","Choose files"),function(){pick.click()})),pick);
 ["dragover","dragleave","drop"].forEach(function(n){document.addEventListener(n,function(e){e.preventDefault();drop.hidden=n!=="dragover";drop.classList.toggle("over",n==="dragover");if(n==="drop"&&e.dataTransfer.files.length)up(e.dataTransfer.files)})});
 document.body.append(pick,drop);drop.hidden=true;main.append(el("div",{class:"split"},el("section",{class:"card files"},el("div",{class:"bar"},crumb,el("span",{class:"sp"}),filter,btn(L("+ Tệp","+ File"),task(function(){return make(false)})),btn(L("+ Thư mục","+ Folder"),task(function(){return make(true)})),symbol(btn("",load),"refresh",L("Làm mới","Refresh")),symbol(btn("",function(){pick.click()},"p"),"up",L("Tải lên","Upload"))),el("div",{class:"labels"},L("Tên","Name"),el("span",{class:"sp"}),L("Dung lượng","Size"),el("span",{text:L("Sửa lần cuối","Modified")})),list),el("div",{class:"stage"},card(L("Màn hình","Screen"),el("div",{class:"pad"},live(false)),el("a",{href:"/screen.html",text:L("Mở lớn","Enlarge"),style:"color:var(--tint);font-weight:400"})))));path();load()};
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
 var file=query.get("file")||"",clean="",area=el("textarea",{spellcheck:false,autocapitalize:"off",autocomplete:"off","aria-label":L("Mã nguồn","Source")}),nums=el("div",{class:"nums","aria-hidden":"true"}),back=el("div",{class:"back","aria-hidden":"true"}),paint=function(){},name=el("b",{class:"n"}),L1=logs(false);
 function mark(){name.textContent=(area.value!==clean?"● ":"")+(file||L("Chưa mở tệp","No file"))}
 function store_(){if(!file){file=prompt(L("Lưu thành","Save as"),"/lua/scripts/script.lua")||"";if(!file)return Promise.reject(new Error(L("Chưa lưu","Not saved")))}var t=area.value;return post("/write_file",{filename:file,data:text64(t)}).then(function(){clean=t;mark()})}
 area.addEventListener("input",mark);
 function put(t){if(!document.execCommand("insertText",false,t)){area.setRangeText(t,area.selectionStart,area.selectionEnd,"end");area.dispatchEvent(new Event("input"))}}
 // whole lines of the selection through f
 function lines(f){var v=area.value,a=v.lastIndexOf("\n",area.selectionStart-1)+1,e=area.selectionEnd;if(e>area.selectionStart&&v[e-1]==="\n")e--;var b=v.indexOf("\n",e);if(b<0)b=v.length;var t=f(v.slice(a,b).split("\n")).join("\n");area.setSelectionRange(a,b);put(t);area.setSelectionRange(a,a+t.length)}
 function line_(n){var v=area.value,i=0;while(--n>0&&(i=v.indexOf("\n",i)+1));var e=v.indexOf("\n",i);area.focus();area.setSelectionRange(i,e<0?v.length:e);area.scrollTop=Math.max(0,v.slice(0,i).split("\n").length*(parseFloat(getComputedStyle(area).lineHeight)||22)-area.clientHeight/2)}
 area.addEventListener("keydown",function(e){var c=e.ctrlKey||e.metaKey,many=area.value.slice(area.selectionStart,area.selectionEnd).indexOf("\n")>=0;if(e.isComposing)return;
  if(e.key==="Tab"&&!c&&!e.altKey){e.preventDefault();if(e.shiftKey)lines(function(a){return a.map(function(l){return l.replace(/^(?: {1,4}|\t)/,"")})});else if(many)lines(function(a){return a.map(function(l){return l?"    "+l:l})});else put("    ")}
  else if(e.key==="Enter"&&!c&&!e.altKey&&!e.shiftKey){var s=area.value.slice(area.value.lastIndexOf("\n",area.selectionStart-1)+1,area.selectionStart),d=/^[ \t]*/.exec(s)[0];e.preventDefault();put("\n"+d+(/(?:\b(?:then|do|else|repeat)|\bfunction\b[^()]*\([^()]*\)|[{(])\s*$/.test(s.replace(/--.*$/,""))?"    ":""))}
  else if(c&&e.key==="/"){e.preventDefault();lines(function(a){var on=a.every(function(l){return !l.trim()||/^\s*--/.test(l)});return a.map(function(l){return on?l.replace(/^(\s*)-- ?/,"$1"):l.trim()?l.replace(/^(\s*)/,"$1-- "):l})})}
  else if(c&&e.key.toLowerCase()==="s"){e.preventDefault();task(store_,L("Đã lưu","Saved"))()}});
 addEventListener("beforeunload",function(e){if(area.value!==clean)e.preventDefault()});
 function go(){return store_().then(function(){return post("/select_script_file",{filename:file.replace(/^\/?lua\/scripts\//,"")})}).then(selected).then(runSelected)}
 main.append(el("div",{class:"stack"},el("section",{class:"card"},el("div",{class:"bar"},name,el("a",{class:"m",href:"/picker.html",target:"_blank",text:L("Lấy màu ↗","Picker ↗"),style:"color:var(--tint);text-decoration:none"}),btn(L("Kiểm cú pháp","Check"),task(function(){return call("/check_syntax",{method:"POST",body:area.value}).then(function(r){return r.json()}).then(function(j){if(j.code){var n=/:(\d+):/.exec(j.detail||j.message||"");if(n)line_(+n[1]);throw new Error(j.detail||j.message)}say(L("Cú pháp đúng","Syntax is correct"))})})),btn(L("Lưu","Save"),task(store_,L("Đã lưu","Saved")),"p"),btn(L("Lưu và chạy","Save and run"),task(go),"g")),el("div",{class:"ed"},nums,el("div",{class:"code"},back,area))),card(L("Nhật ký","Log"),L1.box,btn(L("Xoá","Clear"),L1.clear))));mark();paint=colourEditor(area,back,nums);
 // code sent by the picker page in another tab
 if(window.BroadcastChannel){var ch=new BroadcastChannel("moc_code");ch.onmessage=function(e){if(!e.data||typeof e.data.code!=="string")return;var s=area.selectionStart,v=area.value;area.setRangeText(e.data.code+"\n",s,area.selectionEnd,"end");area.dispatchEvent(new Event("input"));ch.postMessage({done:(file||L("tệp mới","new file")).split("/").pop()})}}
 if(file)call("/read_file?filename="+encodeURIComponent(file)).then(function(r){if(!r.ok)throw new Error(L("Không mở được ","Cannot open ")+file);return r.text()}).then(function(t){clean=area.value=t;clean=area.value;mark();paint()}).catch(fail)};
P.screen=function(){main.append(el("div",{class:"live"},live(true)))};
P.log=function(){var l=logs(true),hold=false,b=btn(L("Tạm ngưng nhận","Pause"),function(){hold=!hold;l.hold(hold);b.textContent=hold?L("Nhận tiếp","Continue"):L("Tạm ngưng nhận","Pause")});main.append(el("section",{class:"card"},el("div",{class:"bar"},el("b",{text:L("Nhật ký thiết bị","Device log")}),el("span",{class:"sp"}),b,btn(L("Xoá màn hình","Clear"),l.clear)),l.box))};
// --- applications
P.applist=function(){
 var list=el("div"),all=[],sys=el("input",{type:"checkbox",on:{change:draw}}),q=el("input",{type:"search",placeholder:L("Tên hoặc mã ứng dụng","Name or identifier"),on:{input:draw}}),seen="IntersectionObserver" in window?new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting){seen.unobserve(e.target);icon(e.target)}})}):null;
 function icon(i){call("/app_icon?bid="+encodeURIComponent(i.dataset.bid)).then(function(r){return r.ok?r.blob():null}).then(function(b){if(b)i.src=URL.createObjectURL(b)}).catch(function(){})}
 function draw(){var s=q.value.toLowerCase();list.textContent="";all.filter(function(a){return(sys.checked||a.type==="User")&&(a.name+" "+a.bid).toLowerCase().indexOf(s)>=0}).forEach(function(a){var img=el("img",{alt:"",width:32,height:32});img.dataset.bid=a.bid;
  var more=el("button",{class:"icon",text:"⋯","aria-label":a.name,on:{click:function(){menu(more,[[L("Mở","Open"),task(function(){return post("/app_run",{bid:a.bid})})],[L("Đóng","Close"),task(function(){return post("/app_close",{bid:a.bid})},L("Đã đóng","Closed"))],[L("Sao chép mã","Copy identifier"),function(){copy(a.bid)}],[L("Sao chép đường dẫn app","Copy app path"),function(){copy(a.bundle_path)}],a.data_path&&[L("Sao chép đường dẫn dữ liệu","Copy data path"),function(){copy(a.data_path)}],a.type==="User"&&[L("Xoá dữ liệu…","Clear data…"),task(function(){if(confirm(L("Xoá toàn bộ dữ liệu của ","Clear all data of ")+a.name+"? "+L("Không khôi phục được.","This cannot be undone.")))return post("/clear_app_data",{bid:a.bid}).then(function(){say(L("Đã xoá dữ liệu","Data cleared"))})}),"d"]])}}});
  list.append(el("div",{class:"row app"},img,el("span",{class:"n",text:a.name}),el("span",{class:"m hide",text:a.bid,style:"flex:1;overflow:hidden;text-overflow:ellipsis"}),el("span",{class:"m hide",text:a.version}),more));seen?seen.observe(img):icon(img)});if(!list.firstChild)list.append(el("div",{class:"pad m",text:L("Không có kết quả","No results")}))}
 main.append(el("section",{class:"card"},el("div",{class:"bar"},q,el("label",{style:"display:flex;gap:6px;align-items:center"},sys,L("Hiện ứng dụng hệ thống","Show system apps"))),list));post("/applist",{no_icon:true}).then(function(d){all=d.sort(function(a,b){return a.name.localeCompare(b.name)});draw()}).catch(fail)};
// --- device
P.xxtouch_service=function(){function b(t,p,q,c){return btn(t,task(function(){if(!q||confirm(q))return post(p).then(function(){say(L("Đã gửi lệnh","Sent"))})}),c)}
 main.append(el("div",{class:"grid"},card(L("Dọn dẹp","Clean up"),el("div",{class:"pad act"},b(L("Xoá bộ nhớ đệm","Clear cache"),"/uicache"),b(L("Dọn bộ nhớ đệm và cookie của XtouchPR","Clear XtouchPR cache and cookies"),"/clear_all",L("Dọn dữ liệu tạm của XtouchPR?","Clear temporary data of XtouchPR?")))),
 card(L("Dịch vụ","Services"),el("div",{class:"pad act"},b(L("Khởi động lại dịch vụ","Restart services"),"/restart"),b(L("Tắt truy cập từ xa","Turn off remote access"),"/close_remote_access",L("Tắt truy cập từ xa? Trang này sẽ mất kết nối.","Turn off remote access? This page will disconnect."),"d"))),
 card(L("Nguồn","Power"),el("div",{class:"pad act"},b(L("Khởi động lại SpringBoard","Restart SpringBoard"),"/respring",L("Khởi động lại SpringBoard?","Restart SpringBoard?"),"d"),b(L("Khởi động lại máy","Restart device"),"/reboot2",L("Khởi động lại máy?","Restart the device?"),"d"),b(L("Tắt máy","Shut down"),"/halt",L("Tắt máy? Phải bật lại bằng tay.","Shut down? It must be turned on by hand."),"d")))))};
P.xxtouch_auth=function(){post("/device_auth_info").then(function(d){function kv(a){return el("dl",{class:"kv"},a.filter(function(x){return x[1]}).map(function(x){return[el("dt",{text:x[0]}),el("dd",{text:x[1]})]}).reduce(function(p,c){return p.concat(c)},[]))}
 main.append(el("div",{class:"grid"},card(L("Giấy phép","License"),el("div",{class:"pad"},kv([[L("Trạng thái","State"),d.active?L("Đã kích hoạt","Activated"):L("Chưa kích hoạt","Not activated")],[L("Hết hạn","Expires"),d.expires>0?new Date(d.expires*1000).toLocaleString(lang,{month:"short",day:"numeric",hour:"2-digit",minute:"2-digit",hour12:false}):d.expires===0?L("Không giới hạn","Never"):"—"]]),el("p",{class:"m",style:"white-space:normal",text:L("Nhập mã mới trong ứng dụng: Khác → Giấy phép & thiết bị.","Enter a new key in the app: More → License & Device.")}))),
 card(L("Thiết bị","Device"),el("div",{class:"pad"},kv([[L("Phiên bản","Version"),d.version],["iOS",d.system],[L("Kiểu máy","Model"),d.model],[L("Tên máy","Name"),d.name],[L("Số sê-ri","Serial number"),d.serial],["MAC",d.mac],["UDID",d.udid]]))),card(L("Địa chỉ","Address"),el("div",{class:"pad"},el("code",{text:location.origin+"/"}))))) }).catch(fail)};
// --- settings
function toggle(t,s,v,off,fn){var c=el("input",{type:"checkbox",checked:v,disabled:off,on:{change:function(){Promise.resolve(fn(c.checked)).catch(function(e){c.checked=!c.checked;fail(e)})}}});return el("label",{class:"set"+(off?" off":"")},el("div",{},t,s?el("small",{text:s}):null),c)}
P.action_conf=function(){post("/get_volume_action_conf").then(function(d){var box=el("div");box.append(toggle(L("Bật phím tắt âm lượng","Volume shortcuts"),L("Có tác dụng khi XtouchPR đang mở trên màn hình","Work while XtouchPR is open on screen"),d.enabled,false,function(v){return post("/set_volume_action_conf",{enabled:v})}));
 [["click_volume_up",L("Nhấn âm lượng +","Press volume +")],["click_volume_down",L("Nhấn âm lượng −","Press volume −")],["hold_volume_up",L("Giữ âm lượng +","Hold volume +")],["hold_volume_down",L("Giữ âm lượng −","Hold volume −")]].forEach(function(k){var s=el("select",{on:{change:task(function(){var o={};o[k[0]]=+s.value;return post("/set_volume_action_conf",o)},L("Đã lưu","Saved"))}},[L("Mở menu","Open menu"),L("Chạy hoặc dừng script","Run or stop the script"),L("Không làm gì","Do nothing")].map(function(t,i){return el("option",{value:i,text:t,selected:+d[k[0]]===i})}));box.append(el("label",{class:"set"},el("div",{text:k[1]}),s))});main.append(card(L("Phím âm lượng","Volume buttons"),box))}).catch(fail)};
P.startup_conf=function(){Promise.all([post("/get_startup_conf"),files("/lua/scripts")]).then(function(r){var d=r[0],box=el("div");box.append(toggle(L("Chạy script khi mở XtouchPR","Run a script when XtouchPR opens"),L("Chạy một lần mỗi khi ứng dụng khởi động và giấy phép đã xác nhận","Once per launch, after the license is confirmed"),d.startup_run,false,function(v){return post("/set_startup_conf",{startup_run:v})}));
 r[1].filter(function(f){return /\.(lua|xpp)$/i.test(f.name)}).sort(function(a,b){return a.name.localeCompare(b.name)}).forEach(function(f){var p="lua/scripts/"+f.name;box.append(el("label",{class:"set"},el("div",{text:f.name}),el("input",{type:"radio",name:"b",checked:(d.startup_script||"").replace(/^\/?(lua\/scripts\/)?/,"")===f.name,on:{change:task(function(){return post("/set_startup_conf",{startup_script:p})},L("Đã lưu","Saved"))}})))});main.append(card(L("Script khởi động","Start-up script"),box))}).catch(fail)};
P.user_conf=function(){post("/get_user_conf").then(function(d){var names={no_idle:[L("Giữ màn hình sáng","Keep the screen on"),""],script_end_hint:[L("Báo khi script kết thúc","Notice when a script ends"),""],show_user_touch_pose:[L("Hiện điểm chạm","Show touches"),""],touchelf_httpd:[L("Cổng cho tiện ích VS Code","Port for the VS Code extension"),""],allow_cors:[L("Cho phép trang web khác gọi (CORS)","Allow other web pages (CORS)"),L("Chỉ bật khi thật sự cần","Turn on only when needed")],script_on_daemon:[L("Tự chạy lại script khi dịch vụ lỗi","Restart the script after a crash"),""],no_nosim_alert:[L("Chặn hộp “Không có SIM”","Block the “No SIM” dialog"),""],no_nosim_statusbar:[L("Ẩn chữ “Không có SIM”","Hide the “No SIM” text"),""],no_low_power_alert:[L("Chặn báo pin yếu","Block low battery alerts"),""],no_need_pushid_alert:[L("Chặn hộp “Kết nối iTunes”","Block the “Connect to iTunes” dialog"),""],use_classic_control_alert:[L("Hộp điều khiển kiểu cũ","Classic control dialog"),""],launch_daemons:[L("Dịch vụ nền tự viết","Custom daemons"),L("Chạy các tệp .lua trong thư mục daemons bằng quyền root","Runs the .lua files in the daemons folder as root")]},no=d.unsupported||[],box=el("div");
 Object.keys(names).forEach(function(k){var off=no.indexOf(k)>=0;box.append(toggle(names[k][0],off?L("Cần jailbreak đầy đủ","Needs a full jailbreak"):names[k][1],!!d[k],off,function(v){var o={};Object.keys(names).forEach(function(n){o[n]=!!d[n]});o[k]=v;return post("/set_user_conf",o).then(function(r){if(r)throw new Error(L("Không áp dụng được","Not applied"));d[k]=v;say(L("Đã lưu","Saved"))})}))});main.append(card(L("Tuỳ chọn","Preferences"),box))}).catch(fail)};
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
 function shot(){return call("/snapshot?ext=png&t="+Date.now()).then(function(r){if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(function(b){var n=turn;turn=0;return use(b).then(function(){while(turn<n)left(true)})})}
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
 var tail=Promise.resolve();function tap(phase,p){var d=device(p[0],p[1]);tail=tail.then(function(){return post("/touch",{phase:phase,x:d[0],y:d[1]})}).catch(fail);return tail}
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
 // to an editor open in another tab of this browser
 function insert(){var t=out.dataset.code;if(!t)return say(L("Chọn mẫu trước","Choose a template first"),true);if(!window.BroadcastChannel)return say(L("Trình duyệt không hỗ trợ","Not supported by this browser"),true);var c=new BroadcastChannel("moc_code"),ok=false;c.onmessage=function(e){if(e.data&&e.data.done){ok=true;say(L("Đã chèn vào ","Inserted into ")+e.data.done)}};c.postMessage({code:t});setTimeout(function(){c.close();if(!ok)say(L("Chưa có trình soạn nào mở ở tab khác","No editor is open in another tab"),true)},500)}
 // page
 var tools=el("div",{class:"seg",role:"group","aria-label":L("Công cụ","Tool")});[["point",L("Lấy điểm","Points")],["a",L("Vùng 1","Region 1")],["b",L("Vùng 2","Region 2")],["tap",L("Bấm máy thật","Touch the phone")]].forEach(function(t){var b=btn(t[1],function(){tool=t[0];tools.querySelectorAll("button").forEach(function(x){x.setAttribute("aria-pressed",x===b)});view.dataset.tool=tool});b.setAttribute("aria-pressed",t[0]===tool);tools.append(b)});view.dataset.tool=tool;
 var f=el("input",{type:"file",accept:"image/*",style:"display:none",on:{change:function(){if(f.files[0]){turn=0;use(f.files[0]).catch(fail)}f.value=""}}}),turned=el("button",{type:"button",class:"warn",title:L("Ảnh đang xoay: thêm dòng này ở đầu script","The picture is turned: put this line at the top of the script"),on:{click:function(){copy(turned.textContent)}}});
 var deg=el("input",{type:"number",min:1,max:100,value:sim,"aria-label":L("Độ giống","Similarity"),on:{input:function(){sim=Math.max(1,Math.min(100,Math.round(+deg.value)||90));store.set("localStorage","moc_sim",String(sim));fresh()}}}),mag=el("input",{type:"range",min:4,max:28,value:big,"aria-label":L("Phóng to","Magnification"),on:{input:function(){big=+mag.value;look()}}}),same=el("input",{type:"checkbox",checked:auto,on:{change:function(){auto=same.checked;store.set("localStorage","moc_autocopy",auto?"1":"")}}});
 var glass=el("div",{class:"mag"},lens,el("div",{class:"mi"},where,el("div",{},chip,code_),rgb,mag)),wrap=el("div",{class:"pwrap"},view,glass);
 function show(k){var b=btn(L("Hiện","Show"),function(){marks[k]=!marks[k];b.setAttribute("aria-pressed",marks[k]);soon()});b.setAttribute("aria-pressed",true);b.className="tog";return b}
 function reread(a){a.forEach(function(p){if(p)p.c=colour(p.x,p.y)});fresh()}
 function import_(){var t=prompt(L("Dán danh sách điểm dạng {x, y, 0xRRGGBB}, …","Paste a list of points {x, y, 0xRRGGBB}, …"));if(!t)return;var a=[];t.replace(/\{\s*(-?\d+)\s*,\s*(-?\d+)\s*,\s*(0x[\da-f]+|\d+)/gi,function(s,x,y,c){a.push({x:+x,y:+y,c:Number(c)&0xffffff})});if(!a.length)return say(L("Không thấy điểm nào","No points found"),true);pts=a;fresh()}
 main.append(el("div",{class:"pick"},
  el("section",{class:"card pcanvas"},el("div",{class:"bar"},btn(L("Chụp lại","Take picture"),task(shot),"p"),btn(L("Mở ảnh…","Open picture…"),function(){f.click()}),f,btn(L("Lưu ảnh","Save picture"),function(){if(!W)return;pic.toBlob(function(b){var a=el("a",{href:URL.createObjectURL(b),download:"screen.png"});document.body.append(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove()},4000)})}),btn(L("Xoay trái 90°","Turn left 90°"),function(){left()}),turned),el("div",{class:"bar tools"},tools,el("span",{class:"sp"}),btn("−",function(){zoom(.8)}),scale,btn("+",function(){zoom(1.25)})),wrap,
   el("details",{class:"help"},el("summary",{text:L("Phím tắt và cách dùng","Shortcuts and help")}),el("ul",{},[L("Bấm: lấy điểm. Kéo: dời ảnh. Lăn chuột hoặc hai ngón: phóng to, thu nhỏ.","Click: pick a point. Drag: move the picture. Wheel or two fingers: zoom."),L("Shift + kéo: vùng 1. Ctrl/⌘ + kéo: vùng 2. Kéo chuột phải: dời vùng. Kéo góc để chỉnh.","Shift + drag: region 1. Ctrl/⌘ + drag: region 2. Right drag: move the region. Drag a corner to adjust."),L("0: lấy điểm tại con trỏ. 1–5: ghi vào R1–R5. Mũi tên: nhích 1 điểm ảnh (Shift: 10).","0: pick at the pointer. 1–5: store in R1–R5. Arrows: move by one pixel (Shift: 10)."),L("M: dời cả danh sách điểm tới con trỏ. Delete: bỏ điểm cuối. C: chép lại mẫu vừa dùng. R: chụp lại. F: vừa khung.","M: move the whole list to the pointer. Delete: remove the last point. C: copy the last template again. R: new picture. F: fit."),L("Ctrl/⌘ + V: dán ảnh. Có thể kéo thả tệp ảnh vào trang.","Ctrl/⌘ + V: paste a picture. Picture files can be dropped on the page.")].map(function(t){return el("li",{text:t})})))),
  el("div",{class:"stack pdata"},
   card(L("Danh sách điểm","Points"),el("div",{class:"pad"},el("div",{class:"qs"},show("pts"),btn(L("Tự chọn","Auto pick"),choose),btn(L("Lấy lại màu","Read again"),function(){reread(pts)}),btn(L("Nhập","Import"),import_),btn(L("Tìm thử","Test"),task(search)),btn(L("Xoá hết","Clear"),function(){pts=[];fresh()},"d")),el("label",{class:"sim"},L("Độ giống","Similarity"),deg,"%"),table),count),
   card(L("Vùng","Regions"),el("div",{class:"pad"},areas)),
   card(L("Điểm nhớ R1–R5","Records R1–R5"),el("div",{class:"pad"},el("div",{class:"qs"},show("rec"),btn(L("Đưa vào danh sách","To the list"),function(){pts=rec.filter(Boolean).map(function(p){return{x:p.x,y:p.y,c:p.c}});fresh()}),btn(L("Lấy lại màu","Read again"),function(){reread(rec)}),btn(L("Xoá","Clear"),function(){rec=[null,null,null,null,null];fresh()},"d")),recs))),
  el("div",{class:"stack pcode"},card(L("Mã nhanh","Quick code"),el("div",{class:"pad"},el("label",{class:"sim"},same,L("Tự chép lại mẫu đang chọn mỗi khi lấy điểm hoặc vùng","Copy the chosen template again after every pick")),quick,out,el("div",{class:"qs"},btn(L("Chép","Copy"),function(){if(out.dataset.code)copy(out.dataset.code)},"p"),btn(L("Chèn vào trình soạn đang mở","Insert into the open editor"),insert)))),card(L("Mẫu của tôi","My templates"),el("div",{class:"pad"},mybox)))));
 if(window.ResizeObserver){var was=0;new ResizeObserver(function(){var w=view.clientWidth;if(w!==was){was=w;fit()}else soon()}).observe(view)}else addEventListener("resize",fit);
 owns();fresh();shot().catch(fail)};
P.about=function(){main.append(card("XtouchPR",el("div",{class:"pad"},el("p",{text:L("Bảng điều khiển trên web của XtouchPR. Trang này tự viết, không tải tệp từ bên ngoài.","Web console of XtouchPR. Written for the app, loads nothing from outside.")}),el("p",{},el("a",{href:"/panel.html",text:L("Bảng tổng hợp","All-in-one panel"),style:"color:var(--tint)"})))))};
main.className=page;
(P[page]||P.script_choose)();
document.querySelectorAll(".keys button").forEach(function(b,i){symbol(b,["home","lock","minus","plus","type"][i],b.textContent)});
addEventListener("keydown",function(e){if(e.key==="Escape")$("nav").classList.remove("open")});
})();
</script></body></html>
"""#
}

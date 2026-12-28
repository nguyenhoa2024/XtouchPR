// tests/webpage/harness.js — chạy JS THẬT của trang Web Control (iOS/WebControlPage.swift) dưới gjs (SpiderMonkey)
// với DOM/fetch GIẢ: kiểm cú pháp + luồng đăng nhập/chọn script/nhật ký/thoát ký tự HTML. Không phải trình duyệt thật.
const GLib = imports.gi.GLib;
const [, bytes] = GLib.file_get_contents(ARGV[0]);
const src = new TextDecoder().decode(bytes);

let fails = 0;
function check(ok, msg) { if (!ok) { print("FAIL: " + msg); fails++; } }

// ---- DOM giả ----
const els = {};
function el(id) {
  if (!els[id]) {
    const cls = new Set();
    els[id] = {
      id, value: "", checked: false, disabled: false, textContent: "", innerHTML: "", className: "",
      scrollTop: 0, clientHeight: 100, scrollHeight: 100, children: [], listeners: {},
      style: {}, selectionStart: 0, selectionEnd: 0,
      classList: {
        add: c => cls.add(c), remove: c => cls.delete(c), contains: c => cls.has(c),
        toggle: (c, on) => { if (on === undefined ? !cls.has(c) : on) cls.add(c); else cls.delete(c); },
      },
      addEventListener(t, f) { this.listeners[t] = f; },
      appendChild(c) { this.children.push(c); },
      click() { if (this.listeners.click) this.listeners.click(); },
    };
    Object.defineProperty(els[id], "textContent", {
      get() { return this._t || ""; },
      set(v) { this._t = String(v); if (v === "") this.children = []; },
    });
  }
  return els[id];
}
globalThis.document = {
  hidden: false, addEventListener() {},
  getElementById: el,
  createElement: () => ({ value: "", textContent: "", selected: false }),
};
const store = {};
globalThis.sessionStorage = { getItem: k => (k in store ? store[k] : null), setItem: (k, v) => { store[k] = String(v); }, removeItem: k => { delete store[k]; } };
// confirm/prompt: trả lời theo hàng đợi (confirm rỗng -> true, prompt rỗng -> null = Huỷ); ghi lại câu hỏi.
let confirmAnswers = [], promptAnswers = [];
const confirms = [];
globalThis.confirm = m => { confirms.push(String(m)); return confirmAnswers.length ? confirmAnswers.shift() : true; };   // gjs: window === globalThis
globalThis.prompt = () => (promptAnswers.length ? promptAnswers.shift() : null);
// setTimeout: ghi lại (không tự chạy) để kiểm hẹn kết nối lại của luồng nhật ký.
const timeouts = [];
globalThis.setTimeout = (f, ms) => { timeouts.push({ f, ms, live: true }); return timeouts.length; };
globalThis.clearTimeout = id => { if (timeouts[id - 1]) timeouts[id - 1].live = false; };
const liveTimeouts = () => timeouts.filter(t => t.live && t.ms !== 8000);   // 8000: how long the page waits for the answer to a sign-out
let intervals = 0;
globalThis.setInterval = () => ++intervals;
globalThis.clearInterval = () => { intervals = Math.max(0, intervals - 1); };
// requestAnimationFrame: hàng đợi riêng (không lẫn với setTimeout của luồng nhật ký); flushRaf() chạy khung kế.
const rafs = [];
globalThis.requestAnimationFrame = f => { rafs.push(f); return rafs.length; };
function flushRaf() { rafs.splice(0).forEach(f => f()); }
const winListeners = {};
// ResizeObserver giả: giữ callback + phần tử được theo dõi (R21-04)
let roCb = null;
const leaving = () => { const e = { stop: false, preventDefault() { this.stop = true; } }; winListeners.beforeunload(e); return e.stop; };
let confDev = null, confPend = [], UNS = [];
const roTargets = [];
globalThis.ResizeObserver = class { constructor(cb) { roCb = cb; } observe(t) { roTargets.push(t && t.id); } };
globalThis.addEventListener = (t, f) => { winListeners[t] = f; };

// ---- fetch giả ----
const calls = [];
let routes = {};
function resp(status, body, isJSON) {
  return { status, ok: status >= 200 && status < 300,
           json: () => isJSON ? Promise.resolve(JSON.parse(body)) : Promise.reject(new Error("not json")),
           text: () => Promise.resolve(body) };
}
let openAsked = 0;
globalThis.fetch = (url, opt) => {
  const method = (opt && opt.method) || "GET";
  const auth = opt && opt.headers && opt.headers["Authorization"];
  // The page first asks to be let in without a password (local network). Refused unless a scenario allows it.
  if (method === "POST" && url === "/api/login" && opt.body === '{"password":""}') {
    openAsked++;
    return Promise.resolve(routes["OPEN"] ? routes["OPEN"]() : resp(401, "{}", true));
  }
  calls.push({ url, method, auth, body: opt && opt.body, accept: opt && opt.headers && opt.headers["Accept"], signal: opt && opt.signal,
               inm: opt && opt.headers && opt.headers["If-None-Match"] });
  const key = method + " " + url.split("?")[0];
  const h = routes[key];
  // Danh sách thư mục gốc lua/scripts (trang: GET /api/file?path=lua/scripts) mặc định suy từ route "GET /api/script"
  // (mảng tên) của các kịch bản cũ -> dạng thư mục của GET /api/file [{name, type}]; lỗi/không phải mảng đi nguyên.
  if (!h && key === "GET /api/file" && routes["GET /api/script"] && /[?&]path=lua%2Fscripts(&|$)/.test(url)) {
    return Promise.resolve(routes["GET /api/script"](opt, url)).then(r => (r.status !== 200 ? r : r.json().then(
      arr => resp(200, JSON.stringify(Array.isArray(arr) ? arr.map(n => ({ name: String(n), type: "file" })) : arr), true),
      () => r)));
  }
  return Promise.resolve(h ? h(opt, url) : resp(404, '{"code":404,"message":"không có"}', true));
};

// ---- kịch bản: đã có token (admin) ----
store.moc_token = "T0K"; store.moc_role = "admin";
const evil = "<img src=x onerror=alert(1)>";
routes = {
  "GET /api/status": () => resp(200, JSON.stringify({ engineRunning: false, nextRunName: evil, lastRunName: "a&b" }), true),
  "GET /api/script": () => resp(200, JSON.stringify(["a.lua", evil + ".lua"]), true),
  "GET /api/script/selected": () => resp(200, "a.lua", false),
  "GET /api/system/log": () => resp(200, "dòng 1\n<b>dòng 2</b>", false),
  "PUT /api/script/selected": () => resp(204, "", false),
  "POST /api/script/run": () => resp(404, '{"code":404,"message":"chưa chọn script"}', true),
  "DELETE /api/system/log": () => resp(204, "", false),
};

el("editHiOn").checked = true;      // <input type=checkbox checked> của trang
// textarea thật chuẩn hoá xuống dòng: gán "a\r\nb" -> đọc lại "a\nb" (HTML: normalize newlines)
(function () {
  let v = "";
  Object.defineProperty(el("editText"), "value", { get() { return v; }, set(x) { v = String(x).replace(/\r\n?/g, "\n"); }, configurable: true });
})();
// setSelectionRange giả: như trình duyệt, đặt lại hướng vùng chọn (mặc định "none")
el("editText").setSelectionRange = function (x, y, d) { this.selectionStart = x; this.selectionEnd = y; this.selectionDirection = d || "none"; };
// execCommand giả cấu hình được (R20-10): undefined = không hỗ trợ (trang ghép tay); "native" = như WebKit (thay vùng chọn,
// con trỏ sau chữ chèn, phát input ĐỒNG BỘ, trả true); "false" = sửa rồi trả false; "noop" = trả true mà không sửa;
// "throw" = sửa + phát input rồi ném lỗi; "dup" = chèn HAI lần (trình duyệt/bộ gõ lỗi); "nodata" = như native nhưng
// sự kiện input không có data (engine không điền). execLog ghi mọi lần gọi.
let execMode;
const execLog = [];
// R21-06: chế độ undefined = KHÔNG có document.execCommand (gỡ hẳn), các chế độ khác gắn lại hàm giả.
function setExec(mode) { execMode = mode; if (mode === undefined) delete document.execCommand; else document.execCommand = execImpl; }
const execImpl = (cmd, ui, txt) => {
  execLog.push(cmd);
  if (!execMode || cmd !== "insertText") return false;
  if (execMode === "noop") return true;
  const ta = el("editText"), v = ta.value, a = ta.selectionStart, b = ta.selectionEnd;
  const ins = execMode === "dup" ? txt + txt : txt;
  ta.value = v.slice(0, a) + ins + v.slice(b);
  ta.selectionStart = ta.selectionEnd = a + ins.length;
  if (ta.listeners.input) ta.listeners.input(execMode === "nodata" ? { inputType: "insertText" } : { inputType: "insertText", data: ins, isComposing: false });
  if (execMode === "throw") throw new Error("execCommand lỗi giả");
  return execMode !== "false";
};
try { new Function(src); } catch (e) { print("FAIL: cú pháp JS: " + e); fails++; }
(new Function(src))();

function drain(then) {
  // Chờ các Promise (microtask) chạy hết qua vòng lặp GLib.
  const loop = new GLib.MainLoop(null, false);
  GLib.timeout_add(GLib.PRIORITY_DEFAULT, 30, () => { loop.quit(); return false; });
  loop.run();
  then();
}

// Chuỗi bước: mỗi bước chạy rồi chờ Promise (microtask) xong qua vòng lặp GLib.
function steps(list) {
  if (!list.length) {
    print(fails ? "WEBPAGE FAIL (" + fails + ")" : "WEBPAGE OK");
    if (fails) imports.system.exit(1);
    return;
  }
  // bước ném lỗi -> FAIL có thông điệp (không chỉ dừng script giữa chừng); các bước sau vẫn chạy
  try { list[0](); } catch (e) { print("FAIL: bước ném lỗi: " + e + "\n" + (e && e.stack || "")); fails++; }
  drain(() => steps(list.slice(1)));
}
// Thân phản hồi luồng giả: push() từng khúc byte, end() = server đóng, cancel() từ trang.
function fakeStream() {
  const q = [], waiters = [];
  let ended = false, cancelled = false, reads = 0;
  const enc = new TextEncoder();
  const reader = {
    read() {
      reads++;
      if (q.length) return Promise.resolve({ done: false, value: q.shift() });
      if (ended || cancelled) return Promise.resolve({ done: true });
      return new Promise(r => waiters.push(r));
    },
    cancel() { cancelled = true; while (waiters.length) waiters.shift()({ done: true }); return Promise.resolve(); },
  };
  return {
    push(x) { const v = typeof x === "string" ? enc.encode(x) : x; if (waiters.length) waiters.shift()({ done: false, value: v }); else q.push(v); },
    end() { ended = true; while (waiters.length) waiters.shift()({ done: true }); },
    get cancelled() { return cancelled; },
    get reads() { return reads; },
    response() { return { status: 200, ok: true, body: { getReader: () => reader }, json: () => Promise.reject(new Error("x")), text: () => Promise.resolve("") }; },
  };
}
const ctls = [];
// gjs 1.72: TextDecoder không có {stream:true} (trình duyệt có) -> bọc: giữ lại chuỗi byte UTF-8 chưa trọn ở cuối khúc.
const NativeTD = TextDecoder;
function StreamingTD(label) {
  const nat = new NativeTD(label || "utf-8");
  let pend = new Uint8Array(0);
  this.decode = (chunk, opt) => {
    const c = chunk || new Uint8Array(0);
    const all = new Uint8Array(pend.length + c.length); all.set(pend); all.set(c, pend.length);
    if (!(opt && opt.stream)) { pend = new Uint8Array(0); return nat.decode(all); }
    let i = all.length - 1, n = 0;
    while (i >= 0 && (all[i] & 0xC0) === 0x80 && n < 3) { i--; n++; }
    let cut = all.length;
    if (i >= 0) { const b = all[i], need = b >= 0xF0 ? 4 : b >= 0xE0 ? 3 : b >= 0xC0 ? 2 : 1; if (need > n + 1) cut = i; }
    pend = all.slice(cut);
    return nat.decode(all.slice(0, cut));
  };
}
function enableStreams() {
  globalThis.AbortController = function () { this.signal = { aborted: false }; this.abort = () => { this.signal.aborted = true; }; ctls.push(this); };
}
const streamCalls = () => calls.filter(c => c.url.indexOf("/api/log/stream") === 0);
const logShown = () => el("logText").textContent;
let fs1, fs2, fs3, dS;
// Phản hồi mà THÂN (json/text) về sau — để kiểm đổi phiên trong lúc đang đọc thân (R15-03).
function respLateBody(status, d, isJSON) {
  return { status, ok: status >= 200 && status < 300,
           json: () => d.p.then(b => isJSON ? JSON.parse(b) : Promise.reject(new Error("not json"))),
           text: () => d.p };
}
let dB, dL, dSnap, fs4, n0;
function deferred() { let res; const p = new Promise(r => { res = r; }); return { p, res }; }
const loggedIn = () => !el("panel").classList.contains("hidden") && el("loginBox").classList.contains("hidden");
let d1, d2;
let heldGet;
let setMsgSpy = "", listNow = [], putBody, newBody, moveBodies = [], upA, dO, dU, dK, fsDirs, mkUrl, delUrl, dF;
let aBody, dW, dK2, rejW, dL2;
let dR1, dR2, dC;
const setMsgReset = () => { el("scriptMsg").textContent = ""; el("scriptMsg").className = "muted"; };

steps([
  () => {},
  () => {
    check(loggedIn(), "panel hiện khi có token");
    check(!el("scriptBox").classList.contains("hidden") && !el("logBox").classList.contains("hidden"), "hộp script + nhật ký hiện");
    check(!el("scriptPick").classList.contains("hidden") && !el("logClear").classList.contains("hidden"), "admin thấy nút ghi");
    check(el("statusList").innerHTML.indexOf("<img") < 0 && el("statusList").innerHTML.indexOf("&lt;img") >= 0, "tên tác vụ được thoát HTML");
    check(el("statusList").innerHTML.indexOf("a&amp;b") >= 0, "& được thoát");
    const opts = el("scriptSel").children;
    check(opts.length === 2 && opts[0].selected === true && opts[1].textContent === evil + ".lua", "danh sách script (textContent, chọn đúng mục)");
    check(el("scriptCur").textContent === "a.lua", "hiện script đang chọn");
    check(el("logText").textContent.indexOf("<b>dòng 2</b>") >= 0 && el("logText").innerHTML === "", "nhật ký là văn bản");
    check(calls.every(c => c.url === "/api/login" || c.auth === "Bearer T0K"), "mọi lời gọi gửi Bearer");
    calls.length = 0;
    el("scriptSel").value = "a.lua";
    el("scriptPick").click();
    el("scriptRun").click();
    el("logAuto").checked = true; el("logAuto").listeners.change();
    el("logClear").click();
  },
  () => {
    const put = calls.find(c => c.method === "PUT" && c.url === "/api/script/selected");
    check(put && put.body === "a.lua", "PUT chọn script gửi tên");
    check(el("scriptMsg").textContent === "chưa chọn script" && el("scriptMsg").className === "err", "lỗi chạy hiện message của route");
    check(intervals === 1, "bật tự làm mới tạo đúng 1 timer");
    check(calls.some(c => c.method === "DELETE" && c.url === "/api/system/log"), "xoá nhật ký gọi DELETE");
    // R14-10: danh sách lỗi 500 -> báo lỗi, GIỮ danh sách cũ; selected 404 = chưa chọn (không phải lỗi)
    routes["GET /api/script"] = () => resp(500, '{"code":500,"message":"x"}', true);
    el("scriptReload").click();
  },
  () => {
    check(el("scriptMsg").textContent.indexOf("Không tải được danh sách") === 0 && el("scriptMsg").className === "err", "lỗi danh sách không báo 'trống'");
    check(el("scriptSel").children.length === 2, "lỗi tải giữ danh sách trước");
    routes["GET /api/script"] = () => resp(200, "[]", true);
    routes["GET /api/script/selected"] = () => resp(404, '{"code":404,"message":"configuration error"}', true);
    el("scriptReload").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Thư mục lua/scripts trống" && el("scriptCur").textContent === "—", "404 selected = chưa chọn; thư mục trống thật");
    // R14-09: Dừng thất bại không báo "đã yêu cầu"; chạy mã gặp 401 -> đăng xuất
    routes["POST /api/stop"] = () => resp(500, '{"error":"không dừng được"}', true);
    el("stopBtn").click();
  },
  () => {
    check(el("statusMsg").textContent === "không dừng được" && el("statusMsg").className === "err muted", "Dừng thất bại hiện lỗi thật");
    // R14-08: phản hồi trễ của phiên cũ không được đổ vào phiên mới, 401 trễ không đăng xuất phiên mới
    d1 = deferred(); d2 = deferred();
    routes["GET /api/system/log"] = () => d1.p;
    routes["GET /api/status"] = () => d2.p;
    el("logReload").click();
    el("refreshBtn").click();
    el("logoutBtn").click();
  },
  () => {
    check(!loggedIn() && store.moc_token === undefined && intervals === 0, "đăng xuất ngay, dừng timer");
    check(calls.some(c => c.url === "/api/logout" && c.auth === "Bearer T0K"), "logout gửi token cũ");
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "N2", role: "admin" }), true);
    routes["GET /api/system/log"] = () => resp(200, "NEW", false);
    routes["GET /api/status"] = () => resp(200, JSON.stringify({ engineRunning: false }), true);
    el("pw").value = "mk";
    el("loginBtn").click();
  },
  () => {
    check(loggedIn() && store.moc_token === "N2" && el("logText").textContent === "NEW", "đăng nhập lại: phiên mới");
    d1.res(resp(200, "OLD", false));
    d2.res(resp(401, '{"error":"unauthorized"}', true));
  },
  () => {
    check(el("logText").textContent === "NEW", "phản hồi nhật ký của phiên cũ bị bỏ");
    check(loggedIn() && store.moc_token === "N2", "401 trễ của phiên cũ không đăng xuất phiên mới");
    // Phiên hết hạn thật: 401 -> đăng xuất, dừng timer, xoá token
    // (bật tự làm mới gọi loadLog ngay; bấm "Làm mới" khi yêu cầu đang bay bị bỏ qua — không chồng yêu cầu)
    routes["GET /api/system/log"] = () => resp(401, '{"error":"unauthorized"}', true);
    el("logAuto").checked = true; el("logAuto").listeners.change();
    el("logReload").click();
  },
  () => {
    check(!el("loginBox").classList.contains("hidden") && el("logBox").classList.contains("hidden"), "401 -> về màn đăng nhập");
    check(intervals === 0 && store.moc_token === undefined, "401 -> dừng timer + xoá token");
    check(calls.filter(c => c.url.indexOf("/api/system/log?") === 0 && c.auth === "Bearer N2").length === 2, "không chồng yêu cầu nhật ký (2 = lúc đăng nhập + lúc bật tự làm mới)");
    check(el("loginMsg").textContent.indexOf("hết hạn") >= 0, "báo phiên hết hạn");
    // Vai trò viewer: không thấy nút ghi.
    store.moc_token = "V"; store.moc_role = "viewer";
    routes["GET /api/system/log"] = () => resp(200, "", false);
    routes["GET /api/script"] = () => resp(200, '["a.lua"]', true);
    (new Function(src))();
  },
  () => {
    check(el("scriptPick").classList.contains("hidden") && el("scriptRun").classList.contains("hidden")
          && el("logClear").classList.contains("hidden") && el("runBox").classList.contains("hidden"), "viewer không thấy nút ghi");
    check(el("logText").textContent === "(trống)", "nhật ký rỗng hiện (trống)");
    // /api/run 401 -> đăng xuất (R14-09)
    store.moc_token = "A"; store.moc_role = "admin";
    routes["POST /api/run"] = () => resp(401, '{"error":"unauthorized"}', true);
    (new Function(src))();
  },
  () => {
    el("script").value = "sys.log(1)";
    el("runBtn").click();
  },
  () => {
    check(!loggedIn() && el("runBtn").disabled === false, "/api/run 401 -> đăng xuất, nút chạy mở lại");
    // ---- Nhật ký trực tiếp (SSE qua fetch) ----
    enableStreams();
    fs1 = fakeStream();
    routes["GET /api/log/stream"] = () => fs1.response();
    routes["GET /api/system/log"] = () => resp(200, "cũ 1\ncũ 2\n", false);
    store.moc_token = "S"; store.moc_role = "viewer";
    calls.length = 0; timeouts.length = 0;
    // TextDecoder toàn cục của gjs không ghi đè được -> che bằng tham số cùng tên khi chạy mã trang.
    (new Function("TextDecoder", src))(StreamingTD);
  },
  () => {
    check(logShown() === "cũ 1\ncũ 2", "ảnh chụp nhật ký bỏ dòng trống cuối");
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    const c = streamCalls();
    check(c.length === 1 && c[0].url === "/api/log/stream?last=500" && c[0].auth === "Bearer S", "mở luồng có Bearer + last=500");
    check(c[0].accept === "text/event-stream" && c[0].signal && ctls.length === 1, "Accept SSE + có tín hiệu huỷ");
    check(intervals === 0, "luồng không tạo timer hỏi lại");
    check(logShown() === "(trống)" && el("logMsg").textContent === "Đang nhận trực tiếp", "mở luồng: xoá vùng, chờ backlog");
    fs1.push("retry: 2000\n\n: chú thích\n\ndata: a\n\ndata: <b>x</b>\n");
  },
  () => {
    check(logShown() === "a", "sự kiện chưa trọn (thiếu dòng trống) chưa hiện [" + logShown() + "|" + el("logMsg").textContent + "]");
    fs1.push("\nevent: dropped\r");   // CR cuối khúc: có thể là nửa đầu CRLF
  },
  () => {
    check(logShown() === "a\n<b>x</b>", "sự kiện thứ 2 trọn");
    fs1.push("\ndata: 3\n\ndata: l1\r\ndata: l2\r");   // nếu coi CR là hết dòng thì "\n" kế tiếp thành dòng trống -> mất tên sự kiện
  },
  () => {
    check(logShown() === "a\n<b>x</b>\n… (bỏ qua 3 dòng)", "dropped + văn bản (không HTML)");
    check(el("logText").innerHTML === "", "không dùng innerHTML");
    const bytes = new TextEncoder().encode("\n\r\ndata: tiếng\n\nevent: foo\ndata: z\n\n");
    const cut = 9;   // "\n\r\ndata: ti" = 3 + 6 = 9 byte -> cắt giữa chữ "ế" (3 byte) thì lệch: tìm vị trí giữa ký tự
    let k = 0; for (let i = 0; i < bytes.length; i++) { if ((bytes[i] & 0xC0) === 0x80) { k = i; break; } }
    fs1.push(bytes.slice(0, k)); fs1.push(bytes.slice(k));
    check(cut > 0 && k > 0, "có byte tiếp nối UTF-8 để cắt");
  },
  () => {
    check(logShown() === "a\n<b>x</b>\n… (bỏ qua 3 dòng)\nl1\nl2\ntiếng", "CR cuối khúc + CRLF tách khúc; UTF-8 cắt giữa ký tự; sự kiện lạ bị bỏ");
    fs1.push("event: clear\ndata: \n\ndata: sau\n\ndata:\n\n");
  },
  () => {
    check(logShown() === "sau\n", "clear xoá vùng; data rỗng = dòng rỗng");
    let big = ""; for (let i = 0; i < 1005; i++) big += "data: m" + i + "\n\n";
    fs1.push(big);
  },
  () => {
    const lines = logShown().split("\n");
    check(lines.length === 1000 && lines[0] === "m5" && lines[999] === "m1004", "trần 1000 dòng giữ phần mới");
    fs1.end();
  },
  () => {
    const t = liveTimeouts();
    check(t.length === 1 && t[0].ms === 1000 && el("logMsg").textContent === "Đang kết nối lại…", "server đóng -> hẹn nối lại 1 s");
    fs2 = fakeStream();
    routes["GET /api/log/stream"] = () => fs2.response();
    t[0].live = false; t[0].f();
  },
  () => {
    check(streamCalls().length === 2 && logShown() === "(trống)", "nối lại mở luồng mới");
    fs2.push("data: n1\n\n");
  },
  () => {
    check(logShown() === "n1", "luồng mới nhận dữ liệu");
    check(liveTimeouts().length === 1 && liveTimeouts()[0].ms === 50000, "canh nhịp: đúng một hẹn, đặt lại sau mỗi lần nhận");
    // Làm mới khi đang có luồng = mở lại luồng (không trộn ảnh chụp với luồng)
    const getsBefore = calls.filter(c => c.url.indexOf("/api/system/log") === 0).length;
    fs3 = fakeStream();
    dS = deferred();
    routes["GET /api/log/stream"] = () => dS.p;
    fs2.push("data: CU\n\n");   // khúc đã tới (callback đang chờ) đúng lúc người dùng bấm Làm mới
    el("logReload").click();
    check(calls.filter(c => c.url.indexOf("/api/system/log") === 0).length === getsBefore, "Làm mới khi có luồng không gọi ảnh chụp");
  },
  () => {
    check(streamCalls().length === 3 && ctls[1].signal.aborted && fs2.cancelled, "Làm mới huỷ luồng cũ + mở luồng mới");
    check(logShown() === "n1", "khúc của luồng đã huỷ không được hiện [" + logShown() + "]");
    dS.res(fs3.response());
  },
  () => {
    fs3.push("data: moi\n\n");
  },
  () => {
    check(logShown() === "moi", "dữ liệu luồng cũ không lọt");
    // Tắt trực tiếp: huỷ luồng, không hẹn gì
    el("logAuto").checked = false; el("logAuto").listeners.change();
  },
  () => {
    check(ctls[2].signal.aborted && fs3.cancelled && liveTimeouts().length === 0 && intervals === 0, "tắt: huỷ luồng, không timer");
    check(el("logMsg").textContent === "", "tắt: xoá thông báo");
    // Server không có route luồng -> hỏi lại 2 s
    routes["GET /api/log/stream"] = () => resp(404, '{"code":404,"message":"x"}', true);
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    check(intervals === 1 && el("logMsg").textContent.indexOf("Không có luồng trực tiếp") === 0, "404 -> hỏi lại 2 s + báo");
    el("logAuto").checked = false; el("logAuto").listeners.change();
    routes["GET /api/log/stream"] = () => resp(503, '{"code":503,"message":"too many"}', true);
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    check(intervals === 1 && el("logMsg").textContent.indexOf("quá nhiều luồng") >= 0, "503 -> hỏi lại 2 s (không bão nối lại)");
    check(liveTimeouts().length === 0, "503 không hẹn nối lại");
    el("logAuto").checked = false; el("logAuto").listeners.change();
    // Lỗi mạng -> hẹn thử lại 2 s
    routes["GET /api/log/stream"] = () => Promise.reject(new Error("net"));
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    const t = liveTimeouts();
    check(t.length === 1 && t[0].ms === 2000 && el("logMsg").className === "err muted", "lỗi mạng -> thử lại sau 2 s");
    // Đăng xuất khi đang hẹn: huỷ hẹn
    el("logoutBtn").click();
    check(liveTimeouts().length === 0, "đăng xuất huỷ hẹn nối lại");
    t[0].f();   // hẹn cũ có chạy cũng không mở luồng (khác thế hệ, đã tắt)
  },
  () => {
    const n = streamCalls().length;
    check(!loggedIn() && streamCalls().filter(c => c.auth === undefined).length === 0, "không mở luồng khi đã đăng xuất");
    // 401 trên luồng -> đăng xuất, không hẹn nối lại
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "S2", role: "admin" }), true);
    routes["GET /api/log/stream"] = () => resp(401, '{"error":"unauthorized"}', true);
    el("pw").value = "mk"; el("loginBtn").click();
    check(n > 0, "đã có lời gọi luồng trước đó");
  },
  () => {
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    check(!loggedIn() && el("loginMsg").textContent.indexOf("hết hạn") >= 0 && liveTimeouts().length === 0, "401 luồng -> đăng xuất, không nối lại");
    // Phản hồi luồng của phiên cũ về sau khi đăng nhập lại -> bỏ, không đọc
    dS = deferred();
    routes["GET /api/log/stream"] = () => dS.p;
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "S3", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    el("logoutBtn").click();
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "S4", role: "admin" }), true);
    routes["GET /api/system/log"] = () => resp(200, "PHIEN MOI", false);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    fs1 = fakeStream();
    dS.res(fs1.response());
    fs1.push("data: RO_RI\n\n");
  },
  () => {
    check(loggedIn() && logShown() === "PHIEN MOI" && fs1.reads === 0, "luồng của phiên cũ không được đọc");
    // Xoá nhật ký khi đang có luồng: không gọi ảnh chụp (server gửi clear)
    fs2 = fakeStream();
    routes["GET /api/log/stream"] = () => fs2.response();
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    const before = calls.filter(c => c.method === "GET" && c.url.indexOf("/api/system/log") === 0).length;
    el("logClear").click();
    drain(() => {
      check(calls.filter(c => c.method === "GET" && c.url.indexOf("/api/system/log") === 0).length === before, "xoá khi có luồng: không gọi ảnh chụp");
    });
    fs2.push("event: clear\ndata: \n\n");
  },
  () => {
    check(logShown() === "(trống)", "clear từ server xoá vùng");
    // R15-08: CR đơn ở CUỐI luồng kết thúc sự kiện cuối
    fs2.push("data: fin\r\r");
  },
  () => {
    check(logShown() === "(trống)", "CR cuối khúc còn chờ (có thể là CRLF)");
    fs2.end();
  },
  () => {
    check(logShown() === "fin", "luồng đóng: CR cuối được xử lý, sự kiện cuối không mất [" + logShown() + "]");
    el("logAuto").checked = false; el("logAuto").listeners.change();
    check(liveTimeouts().length === 0 && intervals === 0, "tắt trực tiếp: không còn hẹn/timer");
    // R15-07: 200 nhưng không đọc được thân -> huỷ yêu cầu luồng, lùi về hỏi lại
    routes["GET /api/log/stream"] = () => ({ status: 200, ok: true, body: null, json: () => Promise.reject(new Error("x")), text: () => Promise.resolve("") });
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    check(ctls[ctls.length - 1].signal.aborted === true, "không đọc được thân -> huỷ yêu cầu luồng");
    check(intervals === 1 && el("logMsg").textContent.indexOf("Không có luồng trực tiếp") === 0, "lùi về hỏi lại 2 s");
    // R15-06: từ hỏi lại chuyển sang luồng -> dừng hỏi lại
    fs4 = fakeStream();
    routes["GET /api/log/stream"] = () => fs4.response();
    el("logAuto").checked = false; el("logAuto").listeners.change();
    check(intervals === 0, "tắt khi đang hỏi lại -> dừng timer");
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    check(intervals === 0 && el("logMsg").textContent === "Đang nhận trực tiếp", "sang luồng: không còn hỏi lại song song");
    // R15-05: ảnh chụp đang bay KHÔNG đè luồng mới
    el("logAuto").checked = false; el("logAuto").listeners.change();
    dSnap = deferred();
    routes["GET /api/system/log"] = () => dSnap.p;
    el("logReload").click();                       // ảnh chụp đang bay
    fs4 = fakeStream();
    routes["GET /api/log/stream"] = () => fs4.response();
    el("logAuto").checked = true; el("logAuto").listeners.change();
  },
  () => {
    fs4.push("data: L1\n\n");
  },
  () => {
    dSnap.res(resp(200, "SNAP CU", false));
  },
  () => {
    check(logShown() === "L1", "ảnh chụp cũ về sau không đè luồng [" + logShown() + "]");
    // R15-10: ảnh chụp cũng theo trần 1000 dòng hiển thị
    el("logAuto").checked = false; el("logAuto").listeners.change();
    let big = []; for (let i = 0; i < 1500; i++) big.push("s" + i);
    routes["GET /api/system/log"] = () => resp(200, big.join("\n") + "\n", false);
    el("logReload").click();
  },
  () => {
    const lines = logShown().split("\n");
    check(lines.length === 1000 && lines[0] === "s500" && lines[999] === "s1499", "ảnh chụp theo trần 1000 dòng");
    // R15-03: thân phản hồi về SAU khi đổi phiên -> bỏ
    dB = deferred();
    let first = true;
    routes["GET /api/script"] = () => { if (first) { first = false; return respLateBody(200, dB, true); } return resp(200, '["NEW.lua"]', true); };
    routes["GET /api/script/selected"] = () => resp(200, "", false);
    el("scriptReload").click();
    dS = deferred();
    routes["POST /api/stop"] = () => respLateBody(500, dS, true);
    el("stopBtn").click();
  },
  () => {
    el("logoutBtn").click();
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "S5", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("scriptSel").children.map(o => o.textContent).join() === "NEW.lua", "phiên mới có danh sách mới");
    dB.res('["OLD.lua"]');
    dS.res('{"error":"LOI CU"}');
  },
  () => {
    check(el("scriptSel").children.map(o => o.textContent).join() === "NEW.lua", "thân danh sách của phiên cũ bị bỏ");
    check(el("statusMsg").textContent !== "LOI CU", "lỗi Dừng của phiên cũ không hiện ở phiên mới");
    // Đăng nhập treo: sau 15 s mở lại nút + báo; phản hồi về muộn bị bỏ (không đăng nhập bằng token cũ)
    el("logoutBtn").click();
    const dT = deferred();
    routes["POST /api/login"] = () => dT.p;
    el("pw").value = "mk"; el("loginBtn").click();
    const lt = timeouts.filter(t => t.live && t.ms === 15000);
    check(lt.length === 1 && el("loginBtn").disabled === true, "đăng nhập: hẹn 15 s");
    lt[0].live = false; lt[0].f();
    check(el("loginBtn").disabled === false && /không phản hồi sau 15 giây/.test(el("loginMsg").textContent) && el("loginMsg").className === "err",
          "quá 15 s -> mở lại nút + báo: " + el("loginMsg").textContent);
    dT.res(resp(200, JSON.stringify({ token: "LATE", role: "admin" }), true));
  },
  () => {
    check(!loggedIn() && store.moc_token !== "LATE" && /không phản hồi/.test(el("loginMsg").textContent), "phản hồi về muộn sau quá hạn: bỏ");
    // sessionStorage ném khi ghi: vẫn đăng nhập (token trong bộ nhớ), không báo "Lỗi mạng"
    globalThis.__ssSet = sessionStorage.setItem;
    sessionStorage.setItem = () => { throw new Error("QuotaExceededError"); };
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "SSX", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    sessionStorage.setItem = globalThis.__ssSet;
    check(loggedIn() && el("loginMsg").textContent === "" && store.moc_token !== "SSX" && timeouts.filter(t => t.live && t.ms === 15000).length === 0,
          "sessionStorage ghi lỗi: vẫn đăng nhập, hẹn 15 s đã huỷ");
    // R27-05: ghi token được nhưng role lỗi -> không để nửa phiên (token không có role) trong sessionStorage
    el("logoutBtn").click();
    sessionStorage.setItem = (k, v) => { if (k === "moc_role") { throw new Error("QuotaExceededError"); } store[k] = String(v); };
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "HALF", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    sessionStorage.setItem = globalThis.__ssSet;
    check(loggedIn() && !("moc_token" in store) && !("moc_role" in store), "ghi role lỗi: xoá token đã ghi (không nửa phiên): " + JSON.stringify(store));
    // R15-04: Enter liên tiếp không tạo 2 lần đăng nhập chồng nhau
    el("logoutBtn").click();
    dL = deferred();
    routes["POST /api/login"] = () => dL.p;
    n0 = calls.filter(c => c.url === "/api/login").length;
    el("pw").value = "mk";
    el("pw").listeners.keydown({ key: "Enter" });
    el("pw").listeners.keydown({ key: "Enter" });
    el("loginBtn").click();
  },
  () => {
    check(calls.filter(c => c.url === "/api/login").length === n0 + 1, "chỉ 1 yêu cầu đăng nhập khi đang chờ");
    dL.res(resp(200, JSON.stringify({ token: "S6", role: "viewer" }), true));
  },
  () => {
    check(loggedIn() && store.moc_token === "S6" && el("loginBtn").disabled === false, "đăng nhập xong, nút mở lại");
    // ---- Quản lý script (script_choose/script_edit): viewer chỉ xem ----
    const hid = id => el(id).classList.contains("hidden");
    check(!hid("scriptOpen") && !hid("scriptUp") && ["scriptNew", "scriptRename", "scriptDelete", "scriptUpload", "scriptMkdir", "editSave", "editRun"].every(hid), "viewer: chỉ thấy nút Mở/Lên");
    check(!hid("editCheck"), "viewer: được Kiểm cú pháp (route viewer)");
    routes["GET /api/script/a.lua"] = () => resp(200, "print('x')", false);
    routes["GET /api/script"] = () => resp(200, JSON.stringify(["a.lua"]), true);
    el("scriptReload").click();          // trang chỉ thao tác trên mục CÓ trong danh sách đang hiện (R18-01)
  },
  () => {
    el("scriptSel").value = "a.lua";
    calls.length = 0;
    el("scriptOpen").click();
    flushRaf();      // lần vẽ do closeEditor xếp chạy TRƯỚC khi nội dung về -> lần sau phải do openScript xếp
  },
  () => {
    check(!el("editBox").classList.contains("hidden") && el("editText").value === "print('x')" && el("editText").readOnly === true,
          "viewer mở script: chỉ đọc");
    check(el("editMsg").textContent.indexOf("Chỉ xem") === 0, "báo chỉ xem");
    flushRaf();
    check(el("editWrap").classList.contains("hl") && el("editHi").innerHTML === "print(<span class=\"hs\">'x'</span>)\n",
          "mở script -> lớp phủ tô màu: " + el("editHi").innerHTML);
    let pd = false;
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "z.lua", size: 1 }] }, preventDefault() { pd = true; } });
    check(!calls.some(c => c.method === "PUT") && !pd, "viewer kéo thả không tải lên");
    // đăng nhập admin, danh sách động
    listNow = ["a.lua", "b.lua"];
    routes["GET /api/script"] = () => resp(200, JSON.stringify(listNow), true);
    routes["GET /api/script/selected"] = () => resp(200, "a.lua", false);
    el("logoutBtn").click();
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "AD", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("editBox").classList.contains("hidden") && el("editText").value === "", "đổi phiên đóng khung sửa");
    check(["scriptNew", "scriptRename", "scriptDelete", "scriptUpload", "scriptMkdir", "editSave", "editRun", "editCheck"].every(id => !el(id).classList.contains("hidden")), "admin thấy nút quản lý");
    routes["GET /api/script/a.lua"] = () => resp(200, "old", false);
    routes["PUT /api/script/a.lua"] = o => { putBody = o.body; return resp(204, "", false); };
    el("scriptSel").value = "a.lua";
    el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "old" && el("editText").readOnly === false && el("editName").textContent === "a.lua", "admin mở để sửa");
    el("editText").value = "new content";
    calls.length = 0;
    el("editSave").click();
  },
  () => {
    const put = calls.find(c => c.method === "PUT" && c.url === "/api/script/a.lua");
    check(put && put.body === "new content" && put.auth === "Bearer AD", "Lưu = PUT /api/script/<tên> thân văn bản");
    check(el("editMsg").textContent === "Đã lưu" && el("editSave").disabled === false, "báo đã lưu, nút mở lại");
    const n = confirms.length;
    el("editClose").click();
    check(confirms.length === n && el("editBox").classList.contains("hidden"), "đã lưu -> đóng không hỏi");
    el("scriptOpen").click();
  },
  // ---- Kiểm cú pháp / Chạy nội dung đang soạn (script_edit gốc: /check_syntax, /spawn) ----
  () => {
    routes["POST /check_syntax"] = () => resp(200, JSON.stringify({ code: 2, message: "Lỗi cú pháp", detail: "[string]:1: 'end' expected" }), true);
    el("editText").value = "if x then";
    calls.length = 0;
    el("editCheck").click();
    check(el("editCheck").disabled === true && el("editMsg").textContent === "Đang kiểm…", "đang kiểm: khoá nút");
  },
  () => {
    const c = calls.find(c => c.url === "/check_syntax");
    check(c && c.method === "POST" && c.body === "if x then" && c.auth === "Bearer AD", "Kiểm cú pháp = POST /check_syntax, thân = nội dung đang soạn");
    check(el("editMsg").textContent === "Lỗi cú pháp: [string]:1: 'end' expected" && el("editMsg").className === "err"
          && el("editCheck").disabled === false, "báo lỗi cú pháp kèm chi tiết, nút mở lại");
    routes["POST /check_syntax"] = () => resp(200, '{"code":0,"message":"Thao tác hoàn tất"}', true);
    el("editText").value = "print(1)";
    el("editCheck").click();
  },
  () => {
    check(el("editMsg").textContent === "Cú pháp hợp lệ" && el("editMsg").className === "ok", "cú pháp hợp lệ");
    // Chạy như script_edit gốc: lưu (có thay đổi) -> kiểm cú pháp -> /spawn
    routes["POST /spawn"] = () => resp(200, '{"code":1,"message":"Engine đang bận"}', true);
    putBody = undefined;
    calls.length = 0;
    el("editRun").click();
    check(el("editRun").disabled === true, "đang gửi: khoá nút Chạy");
  },
  () => {
    const seq = calls.map(c => c.method + " " + c.url);
    check(seq.join() === "PUT /api/script/a.lua,POST /check_syntax,POST /spawn", "Chạy = lưu -> kiểm -> spawn: " + seq.join());
    check(putBody === "print(1)" && calls.filter(c => c.method === "POST").every(c => c.body === "print(1)"), "cùng một nội dung ở cả 3 bước");
    check(el("editMsg").textContent === "Engine đang bận" && el("editMsg").className === "err" && el("editRun").disabled === false,
          "HTTP 200 + code 1 -> báo lỗi, không báo thành công");
    routes["POST /spawn"] = () => resp(200, '{"code":0,"message":"Đã chạy"}', true);
    calls.length = 0;
    el("editRun").click();
  },
  () => {
    check(!calls.some(c => c.method === "PUT") && calls.some(c => c.url === "/spawn"), "đã lưu rồi -> không ghi lại");
    check(el("editMsg").textContent === "Đã bắt đầu" && el("editMsg").className === "ok", "chạy được -> Đã bắt đầu");
    routes["POST /check_syntax"] = () => resp(200, JSON.stringify({ code: 2, message: "Lỗi cú pháp", detail: "E1" }), true);
    el("editText").value = "if";
    calls.length = 0;
    el("editRun").click();
  },
  () => {
    check(calls.some(c => c.method === "PUT") && calls.some(c => c.url === "/check_syntax") && !calls.some(c => c.url === "/spawn"),
          "lỗi cú pháp -> không spawn");
    check(el("editMsg").textContent === "Lỗi cú pháp: E1" && el("editMsg").className === "err" && el("editRun").disabled === false, "báo lỗi cú pháp khi chạy");
    routes["PUT /api/script/a.lua"] = () => resp(500, '{"code":1,"message":"đĩa đầy"}', true);
    el("editText").value = "print(2)";
    calls.length = 0;
    el("editRun").click();
  },
  () => {
    check(calls.length === 1 && calls[0].method === "PUT", "lưu hỏng -> dừng, không kiểm/không chạy");
    check(el("editMsg").textContent === "Không lưu được: đĩa đầy" && el("editRun").disabled === false, "báo lưu hỏng");
    routes["PUT /api/script/a.lua"] = o => { putBody = o.body; return resp(204, "", false); };
    routes["POST /check_syntax"] = () => resp(200, '{"code":0,"message":"ok"}', true);
    routes["POST /spawn"] = () => resp(500, "oops", false);
    el("editRun").click();
  },
  () => {
    check(el("editMsg").textContent === "HTTP 500" && el("editMsg").className === "err", "phản hồi không phải JSON -> lỗi HTTP");
    // Ctrl-S / Cmd-S = Lưu; phím s thường không lưu
    let pd = 0;
    el("editText").value = "ctrl-s";
    calls.length = 0;
    el("editText").listeners.keydown({ key: "s", ctrlKey: false, metaKey: false, preventDefault() { pd++; } });
    check(calls.length === 0 && pd === 0, "phím s thường: không lưu");
    el("editText").listeners.keydown({ key: "s", ctrlKey: true, preventDefault() { pd++; } });
  },
  () => {
    check(putBody === "ctrl-s" && el("editMsg").textContent === "Đã lưu", "Ctrl-S lưu");
    el("editText").value = "cmd-s";
    el("editText").listeners.keydown({ key: "S", metaKey: true, preventDefault() {} });
  },
  () => {
    check(putBody === "cmd-s", "Cmd-S lưu");
    calls.length = 0;
    el("editText").value = "  \n";
    el("editRun").click(); el("editCheck").click();
    check(el("editMsg").textContent === "Script trống" && calls.length === 0, "nội dung trống: không gửi");
    el("editText").value = "y".repeat(262145);
    el("editCheck").click();
    check(/quá lớn/.test(el("editMsg").textContent) && calls.length === 0, "quá 256 KiB: không gửi");
    // kết quả kiểm về MUỘN sau khi khung soạn đã đóng/mở lại -> không ghi lên khung mới
    dK = deferred();
    routes["POST /check_syntax"] = () => dK.p;
    el("editText").value = "if";
    el("editCheck").click();
    confirmAnswers = [true];
    el("editClose").click();
    el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "old" && el("editCheck").disabled === true, "khung mới mở; yêu cầu cũ còn chờ");
    dK.res(resp(200, JSON.stringify({ code: 2, message: "Lỗi cú pháp", detail: "CU" }), true));
  },
  () => {
    check(el("editMsg").textContent.indexOf("CU") < 0 && el("editCheck").disabled === false, "kết quả kiểm của khung cũ bị bỏ, nút mở lại");
  },
  () => {
    calls.length = 0;
    el("editText").value = "x".repeat(262145);
    el("editSave").click();
    check(el("editMsg").textContent.indexOf("quá lớn") >= 0 && !calls.some(c => c.method === "PUT"), "trần 256 KiB (ASCII)");
    el("editText").value = "ố".repeat(90000);          // 90 000 ký tự nhưng 270 000 byte UTF-8
    el("editSave").click();
    check(el("editMsg").textContent.indexOf("quá lớn") >= 0 && !calls.some(c => c.method === "PUT"), "trần tính theo byte UTF-8");
    confirmAnswers = [false];
    el("editClose").click();
    check(!el("editBox").classList.contains("hidden") && /bỏ thay đổi/.test(confirms[confirms.length - 1]), "chưa lưu: hỏi, Huỷ giữ khung");
    confirmAnswers = [true];
    el("editClose").click();
    check(el("editBox").classList.contains("hidden"), "đồng ý bỏ -> đóng");
    // Tạo mới: tên sai bị chặn ngay; trùng tên (theo danh sách mới tải) không ghi đè
    ["x/evil", "x\\evil", "a\u0001b", ".an"].forEach(bad => {
      setMsgReset();
      promptAnswers = [bad];
      el("scriptNew").click();
      check(/không hợp lệ/.test(el("scriptMsg").textContent) && el("scriptMsg").className === "err", "tên sai bị từ chối: " + JSON.stringify(bad));
    });
    promptAnswers = [null];
    el("scriptNew").click();
    promptAnswers = ["b"];
    el("scriptNew").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Đã có script tên b.lua" && !calls.some(c => c.method === "PUT"), "trùng tên: không PUT");
    const enc = "/api/script/" + encodeURIComponent("mới 1.lua");
    routes["PUT " + enc] = o => { listNow.push("mới 1.lua"); newBody = o.body; return resp(204, "", false); };
    routes["GET " + enc] = () => resp(200, "", false);
    promptAnswers = ["mới 1"];
    el("scriptNew").click();
  },
  () => {
    check(newBody === "" && el("scriptMsg").textContent === "Đã tạo mới 1.lua", "tạo tệp rỗng, thêm .lua");
    const selOpt = el("scriptSel").children.find(o => o.selected);
    check(selOpt && selOpt.value === "mới 1.lua", "danh sách chọn sẵn script mới");
    check(!el("editBox").classList.contains("hidden") && el("editName").textContent === "mới 1.lua", "mở script mới để sửa");
    // Đổi tên: KHÔNG ghi đè (server từ chối đích có sẵn); khung sửa theo tên mới
    routes["POST /api/file/move"] = o => {
      const b = JSON.parse(o.body), from = b.from.replace("lua/scripts/", ""), to = b.to.replace("lua/scripts/", "");
      moveBodies.push(b);
      if (listNow.indexOf(to) >= 0) return resp(400, '{"code":400,"message":"destination exists"}', true);
      listNow = listNow.map(x => x === from ? to : x);
      return resp(204, "", false);
    };
    el("scriptSel").value = "mới 1.lua";
    promptAnswers = ["c"];
    el("scriptRename").click();
  },
  () => {
    check(moveBodies.length === 1 && moveBodies[0].from === "lua/scripts/mới 1.lua" && moveBodies[0].to === "lua/scripts/c.lua", "đổi tên = /api/file/move trong lua/scripts");
    check(el("scriptMsg").textContent === "Đã đổi tên thành c.lua" && el("editName").textContent === "c.lua", "báo + khung sửa theo tên mới");
    const selOpt = el("scriptSel").children.find(o => o.selected);
    check(selOpt && selOpt.value === "c.lua", "danh sách chọn tên mới");
    el("scriptSel").value = "c.lua";
    promptAnswers = ["a.lua"];
    el("scriptRename").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Đã có tệp trùng tên" && el("scriptMsg").className === "err" && listNow.indexOf("c.lua") >= 0, "đổi sang tên có sẵn bị từ chối");
    routes["DELETE /api/script/c.lua"] = () => { listNow = listNow.filter(x => x !== "c.lua"); return resp(204, "", false); };
    calls.length = 0;
    el("scriptSel").value = "c.lua";
    confirmAnswers = [false];
    el("scriptDelete").click();
    check(!calls.some(c => c.method === "DELETE"), "Huỷ xác nhận -> không xoá");
    confirmAnswers = [true];
    el("scriptDelete").click();
  },
  () => {
    check(calls.some(c => c.method === "DELETE" && c.url === "/api/script/c.lua") && el("scriptMsg").textContent === "Đã xoá c.lua", "xoá script");
    check(el("editBox").classList.contains("hidden"), "xoá script đang mở -> đóng khung sửa");
    check(el("scriptSel").children.map(o => o.value).join() === "a.lua,b.lua", "danh sách sau xoá");
    // Tải lên: hợp lệ -> PUT thân là tệp; đuôi khác / quá 256 KiB bị bỏ; trùng tên hỏi ghi đè (Huỷ -> bỏ qua)
    routes["PUT /api/script/u1.lua"] = () => { listNow.push("u1.lua"); return resp(204, "", false); };
    calls.length = 0;
    upA = { name: "u1.lua", size: 10 };
    el("upFile").files = [upA, { name: "x.txt", size: 5 }, { name: "big.lua", size: 262145 }, { name: "a.lua", size: 3 }];
    el("upFile").value = "C:\\fakepath\\u1.lua";
    confirmAnswers = [false];
    el("upFile").listeners.change();
  },
  () => {
    const puts = calls.filter(c => c.method === "PUT");
    check(puts.length === 1 && puts[0].url === "/api/script/u1.lua" && puts[0].body === upA, "chỉ tải u1.lua, thân là tệp");
    check(/^Đã tải lên 1\/4/.test(el("scriptMsg").textContent) && /x\.txt: Chỉ nhận/.test(el("scriptMsg").textContent)
          && /big\.lua: quá 256 KiB/.test(el("scriptMsg").textContent), "báo tệp bị bỏ [" + el("scriptMsg").textContent + "]");
    check(/Ghi đè a\.lua/.test(confirms[confirms.length - 1]) && el("upFile").value === "", "hỏi ghi đè; ô chọn tệp được xoá");
    routes["PUT /api/script/d.lua"] = () => resp(204, "", false);
    let pd = false;
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "d.lua", size: 1 }] }, preventDefault() { pd = true; } });
    check(pd, "kéo thả (admin) chặn hành vi mặc định");
  },
  () => {
    check(calls.some(c => c.method === "PUT" && c.url === "/api/script/d.lua") && el("scriptMsg").textContent === "Đã tải lên 1 tệp", "kéo thả tải lên");
    // Mở chồng: kết quả mở cũ về sau bị bỏ
    dO = deferred();
    routes["GET /api/script/a.lua"] = () => respLateBody(200, dO, false);
    routes["GET /api/script/b.lua"] = () => resp(200, "B", false);
    el("scriptSel").value = "a.lua"; el("scriptOpen").click();
    el("scriptSel").value = "b.lua"; el("scriptOpen").click();
  },
  () => {
    dO.res("A cũ");
  },
  () => {
    check(el("editName").textContent === "b.lua" && el("editText").value === "B", "kết quả mở cũ không đè script mở sau");
    // Đổi phiên giữa lúc tải lên nhiều tệp: tệp sau không được gửi
    dU = deferred();
    routes["PUT /api/script/s1.lua"] = () => dU.p;
    calls.length = 0;
    el("upFile").files = [{ name: "s1.lua", size: 1 }, { name: "s2.lua", size: 1 }];
    el("upFile").listeners.change();
  },
  () => {
    el("logoutBtn").click();
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    dU.res(resp(204, "", false));
  },
  () => {
    check(!calls.some(c => c.url === "/api/script/s2.lua"), "đổi phiên dừng hàng tải lên");
    check(el("scriptMsg").textContent.indexOf("Đã tải lên") < 0, "không báo kết quả tải lên của phiên cũ");
    // R16-02: nút Chạy — đổi phiên đặt lại nút; yêu cầu của phiên cũ về sau không mở nút của yêu cầu mới
    dR1 = deferred(); dR2 = deferred();
    let nRun = 0;
    routes["POST /api/run"] = () => (++nRun === 1 ? dR1.p : dR2.p);
    el("script").value = "sys.log(1)";
    el("runBtn").click();
    check(el("runBtn").disabled === true, "đang chạy: nút khoá");
  },
  () => {
    el("logoutBtn").click();
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("runBtn").disabled === false, "phiên mới: nút Chạy mở (không thừa hưởng trạng thái cũ)");
    el("script").value = "sys.log(2)";
    el("runBtn").click();
    check(el("runBtn").disabled === true, "yêu cầu mới khoá nút");
    dR1.res(resp(204, "", false));
  },
  () => {
    check(el("runBtn").disabled === true, "yêu cầu phiên cũ về sau KHÔNG mở nút của yêu cầu mới");
    dR2.res(resp(204, "", false));
  },
  () => {
    check(el("runBtn").disabled === false, "yêu cầu mới xong -> mở nút");
    // R16-03: ảnh chụp đang chờ lúc xoá nhật ký không khôi phục nội dung đã xoá
    el("logAuto").checked = false; el("logAuto").listeners.change();
    dC = deferred();
    let nLog = 0;
    routes["GET /api/system/log"] = () => (++nLog === 1 ? respLateBody(200, dC, false) : resp(200, "SAU XOA", false));
    routes["DELETE /api/system/log"] = () => resp(204, "", false);
    el("logReload").click();
  },
  () => {
    confirmAnswers = [true];
    el("logClear").click();
  },
  () => {
    check(logShown() === "SAU XOA", "sau khi xoá: ảnh chụp mới [" + logShown() + "]");
    dC.res("CU 1\nCU 2");
  },
  () => {
    check(logShown() === "SAU XOA", "ảnh chụp cũ (trước lúc xoá) về sau bị bỏ [" + logShown() + "]");
    // ---- R17-04: tạo mới = PUT "If-None-Match: *"; máy chủ 412 (vừa có ở nơi khác) -> báo trùng, không mở
    listNow = ["a.lua", "b.lua"];
    routes["GET /api/script"] = () => resp(200, JSON.stringify(listNow), true);
    routes["PUT /api/script/race.lua"] = () => resp(412, '{"code":412,"message":"file exists"}', true);
    calls.length = 0;
    promptAnswers = ["race"];
    el("scriptNew").click();
  },
  () => {
    const put = calls.find(c => c.method === "PUT" && c.url === "/api/script/race.lua");
    check(put && put.inm === "*", "tạo mới gửi If-None-Match: *");
    check(el("scriptMsg").textContent === "Đã có script tên race.lua" && el("editBox").classList.contains("hidden"), "412 -> báo trùng, không mở khung soạn");
    // tải lên tên chưa có trong danh sách: If-None-Match; 412 -> hỏi; đồng ý -> ghi lại KHÔNG điều kiện
    routes["PUT /api/script/new9.lua"] = o => (o.headers["If-None-Match"] === "*" ? resp(412, '{"code":412,"message":"file exists"}', true) : resp(204, "", false));
    calls.length = 0;
    confirmAnswers = [true];
    el("upFile").files = [{ name: "new9.lua", size: 3 }];
    el("upFile").listeners.change();
  },
  () => {
    const puts = calls.filter(c => c.method === "PUT" && c.url === "/api/script/new9.lua");
    check(puts.length === 2 && puts[0].inm === "*" && puts[1].inm === undefined, "tải lên: 412 -> hỏi -> ghi đè không điều kiện");
    check(/vừa được tạo ở nơi khác/.test(confirms[confirms.length - 1]) && el("scriptMsg").textContent === "Đã tải lên 1 tệp", "hỏi rõ lý do; báo đã tải");
    calls.length = 0;
    confirmAnswers = [false];
    el("upFile").files = [{ name: "new9.lua", size: 3 }];
    el("upFile").listeners.change();
  },
  () => {
    check(calls.filter(c => c.method === "PUT").length === 1 && el("scriptMsg").textContent === "Đã tải lên 0 tệp", "không đồng ý ghi đè -> bỏ qua");
    // ---- R17-05: tải lên đè script đang mở
    aBody = "v1";
    routes["GET /api/script/a.lua"] = () => resp(200, aBody, false);
    el("scriptSel").value = "a.lua";
    el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "v1", "mở a.lua v1");
    routes["PUT /api/script/a.lua"] = () => { aBody = "v2"; return resp(204, "", false); };
    confirmAnswers = [true];
    el("upFile").files = [{ name: "a.lua", size: 2 }];
    el("upFile").listeners.change();
  },
  () => {
    check(el("editText").value === "v2" && el("editName").textContent === "a.lua", "khung chưa sửa -> nạp lại bản tải lên");
    el("editText").value = "my edit";
    confirmAnswers = [true];
    el("upFile").files = [{ name: "a.lua", size: 2 }];
    el("upFile").listeners.change();
  },
  () => {
    check(el("editText").value === "my edit" && /bị thay/.test(el("editMsg").textContent), "đang sửa -> giữ nội dung, báo tệp bị thay");
    calls.length = 0;
    confirmAnswers = [false];
    el("editSave").click();
    check(!calls.some(c => c.method === "PUT") && /đã bị thay trên máy/.test(confirms[confirms.length - 1]), "Lưu hỏi trước khi ghi đè bản tải lên; Huỷ -> không ghi");
    confirmAnswers = [false];
    el("editRun").click();
    check(!calls.some(c => c.method === "PUT") && !calls.some(c => c.url === "/spawn"), "Chạy (cần lưu) cũng hỏi; Huỷ -> không ghi, không chạy");
    // ---- R17-03: đang lưu -> khoá Lưu + Chạy, Ctrl-S không PUT lần hai, xoá tệp đang lưu bị từ chối
    dW = deferred();
    routes["PUT /api/script/a.lua"] = () => dW.p;
    confirmAnswers = [true];
    el("editSave").click();
    check(el("editSave").disabled && el("editRun").disabled, "đang lưu: khoá cả Lưu và Chạy");
    let pd = 0;
    el("editText").value = "newer";
    el("editText").listeners.keydown({ key: "s", ctrlKey: true, preventDefault() { pd++; } });
    check(pd === 1 && calls.filter(c => c.method === "PUT").length === 1, "Ctrl-S khi đang lưu: chặn mặc định, không PUT thứ hai");
    calls.length = 0;
    el("scriptSel").value = "a.lua";
    confirmAnswers = [true];
    el("scriptDelete").click();
    check(!calls.some(c => c.method === "DELETE") && /Đang có thao tác khác trên a.lua/.test(el("scriptMsg").textContent), "xoá tệp đang được lưu bị từ chối");
    dW.res(resp(204, "", false));
  },
  () => {
    check(!el("editSave").disabled && !el("editRun").disabled && el("editMsg").textContent === "Đã lưu", "lưu xong: mở khoá");
    // ---- R17-02: khung soạn đổi giữa chuỗi Chạy -> không kiểm, không spawn
    dW = deferred();
    routes["PUT /api/script/a.lua"] = () => dW.p;
    routes["POST /check_syntax"] = () => resp(200, '{"code":0}', true);
    routes["POST /spawn"] = () => resp(200, '{"code":0}', true);
    calls.length = 0;
    el("editText").value = "run me";
    el("editRun").click();
    confirmAnswers = [true];
    el("editClose").click();
    routes["GET /api/script/b.lua"] = () => resp(200, "B", false);
    el("scriptSel").value = "b.lua";
    el("scriptOpen").click();
  },
  () => {
    dW.res(resp(204, "", false));
  },
  () => {
    check(calls.some(c => c.method === "PUT") && !calls.some(c => c.url === "/check_syntax" || c.url === "/spawn"),
          "khung soạn đổi giữa chuỗi Chạy -> không kiểm, không spawn");
    check(/Đã dừng chạy a.lua/.test(el("scriptMsg").textContent) && el("editName").textContent === "b.lua" && el("editText").value === "B",
          "báo đã dừng; khung mới không bị ghi");
    check(!el("editRun").disabled && !el("editSave").disabled, "nút mở lại sau khi dừng");
    // ---- R17-12: kết quả kiểm của nội dung cũ không báo "hợp lệ"
    dK2 = deferred();
    routes["POST /check_syntax"] = () => dK2.p;
    el("editText").value = "print(1)";
    el("editCheck").click();
    el("editText").value = "if";
    dK2.res(resp(200, '{"code":0}', true));
  },
  () => {
    check(/Nội dung đã đổi/.test(el("editMsg").textContent) && el("editMsg").className !== "ok", "kết quả kiểm của nội dung cũ không báo hợp lệ");
    // lỗi mạng của lần lưu CŨ không ghi vào khung soạn mới
    routes["PUT /api/script/b.lua"] = () => new Promise((_, rj) => { rejW = rj; });
    el("editText").value = "B2";
    el("editSave").click();
    confirmAnswers = [true];
    el("editClose").click();
    el("scriptSel").value = "a.lua";
    el("scriptOpen").click();
  },
  () => {
    rejW(new Error("net"));
  },
  () => {
    check(el("editName").textContent === "a.lua" && el("editMsg").textContent.indexOf("Lỗi mạng") < 0, "lỗi lưu của khung cũ không hiện ở khung mới");
    // ---- R17-13: yêu cầu danh sách cũ về muộn không đè danh sách mới hơn
    dL2 = deferred();
    let nList = 0;
    routes["GET /api/script"] = () => (++nList === 1 ? dL2.p : resp(200, JSON.stringify(["a.lua", "b.lua", "NEW.lua"]), true));
    el("scriptReload").click();
    el("scriptReload").click();
  },
  () => {
    check(el("scriptSel").children.some(o => o.value === "NEW.lua"), "danh sách mới hiện");
    dL2.res(resp(200, JSON.stringify(["a.lua"]), true));
  },
  () => {
    check(el("scriptSel").children.some(o => o.value === "NEW.lua"), "danh sách cũ về muộn không đè danh sách mới");
    routes["GET /api/script"] = () => resp(200, JSON.stringify(["a.lua", "b.lua"]), true);
  },
  () => {
    // ---- Thư mục con (script_choose gốc: duyệt thư mục, tạo/xoá thư mục) — FS giả cho GET/PUT/DELETE /api/file ----
    fsDirs = {
      "lua/scripts": [["a.lua", "file"], ["sub", "dir"], ["Gói.xpp", "dir"], [".hid", "dir"], ["n.txt", "file"], [".x.lua", "file"]],
      "lua/scripts/sub": [["s.lua", "file"], ["deep", "dir"]],
      "lua/scripts/sub/deep": [],
    };
    routes["GET /api/file"] = (o, url) => {
      const d = fsDirs[decodeURIComponent((url.match(/[?&]path=([^&]*)/) || [])[1] || "")];
      return d ? resp(200, JSON.stringify(d.map(([name, type]) => ({ name, type, mode: type === "dir" ? "directory" : "file" }))), true)
               : resp(404, '{"code":404,"message":"GET can not open file"}', true);
    };
    routes["GET /api/script/selected"] = () => resp(200, "sub/s.lua", false);
    el("scriptReload").click();
  },
  () => {
    check(el("scriptSel").children.map(o => o.textContent).join() === "📁 sub/,📦 Gói.xpp,a.lua",
          "thư mục trước; ẩn tên chấm + tệp không phải script: " + el("scriptSel").children.map(o => o.textContent).join());
    check(el("scriptDir").textContent === "lua/scripts" && el("scriptUp").disabled === true, "ở gốc: không Lên");
    check(el("scriptCur").textContent === "sub/s.lua", "script đang chọn hiện đường dẫn tương đối");
    calls.length = 0;
    el("scriptSel").value = "Gói.xpp";
    el("scriptPick").click();
  },
  () => {
    check(calls.some(c => c.method === "PUT" && c.url === "/api/script/selected" && c.body === "Gói.xpp") && el("scriptMsg").className !== "err", "gói XPP chọn được như script: " + el("scriptMsg").textContent);
    calls.length = 0;
    el("scriptSel").value = "sub";
    el("scriptPick").click();
    check(/thư mục/.test(el("scriptMsg").textContent) && el("scriptMsg").className === "err" && !calls.some(c => c.method === "PUT"),
          "Chọn thư mục bị từ chối");
    el("scriptOpen").click();
  },
  () => {
    check(calls.some(c => c.method === "GET" && c.url === "/api/file?path=" + encodeURIComponent("lua/scripts/sub") + "&scripts"), "Mở thư mục = liệt kê thư mục con (lọc script ở máy chủ)");
    check(el("scriptDir").textContent === "lua/scripts/sub" && el("scriptUp").disabled === false, "đang ở sub: có Lên");
    check(el("scriptSel").children.map(o => o.value).join() === "deep,s.lua", "danh sách sub");
    const selOpt = el("scriptSel").children.find(o => o.selected);
    check(selOpt && selOpt.value === "s.lua", "script đang chọn được chọn sẵn trong thư mục của nó");
    routes["GET /api/script/" + encodeURIComponent("sub/s.lua")] = () => resp(200, "S", false);
    el("scriptSel").value = "s.lua";
    el("scriptOpen").click();
  },
  () => {
    check(el("editName").textContent === "sub/s.lua" && el("editText").value === "S", "mở tệp trong thư mục con (đường dẫn tương đối lua/scripts)");
    calls.length = 0;
    el("scriptPick").click();
  },
  () => {
    const put = calls.find(c => c.method === "PUT" && c.url === "/api/script/selected");
    check(put && put.body === "sub/s.lua", "Chọn = đường dẫn tương đối lua/scripts");
    const enc = "/api/script/" + encodeURIComponent("sub/n2.lua");
    routes["PUT " + enc] = () => { fsDirs["lua/scripts/sub"].push(["n2.lua", "file"]); return resp(204, "", false); };
    routes["GET " + enc] = () => resp(200, "", false);
    promptAnswers = ["s"];
    el("scriptNew").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Đã có script tên s.lua", "trùng tên kiểm trong thư mục đang mở");
    promptAnswers = ["n2"];
    el("scriptNew").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Đã tạo n2.lua" && el("editName").textContent === "sub/n2.lua", "tạo script trong thư mục đang mở");
    routes["PUT /api/file"] = (o, url) => {
      mkUrl = url;
      const p = decodeURIComponent(url.match(/[?&]path=([^&]*)/)[1]);
      fsDirs[p] = []; fsDirs[p.slice(0, p.lastIndexOf("/"))].push([p.slice(p.lastIndexOf("/") + 1), "dir"]);
      return resp(204, "", false);
    };
    ["", "a/b", ".x", "a\\b", "x\u0007"].forEach(bad => {
      setMsgReset(); promptAnswers = [bad]; el("scriptMkdir").click();
      check(el("scriptMsg").className === "err" && mkUrl === undefined, "tên thư mục sai bị từ chối: " + JSON.stringify(bad));
    });
    promptAnswers = ["deep"];
    el("scriptMkdir").click();
  },
  () => {
    check(el("scriptMsg").textContent === "Đã có mục tên deep" && mkUrl === undefined, "thư mục trùng tên: không tạo");
    promptAnswers = ["k"];
    el("scriptMkdir").click();
  },
  () => {
    check(mkUrl === "/api/file?path=" + encodeURIComponent("lua/scripts/sub/k") + "&directory", "Thư mục mới = PUT /api/file?path=…&directory: " + mkUrl);
    const selOpt = el("scriptSel").children.find(o => o.selected);
    check(el("scriptMsg").textContent === "Đã tạo thư mục k" && selOpt && selOpt.value === "k", "báo + chọn sẵn thư mục mới");
    // tải lên vào thư mục đang mở
    routes["PUT /api/script/" + encodeURIComponent("sub/up.lua")] = () => { fsDirs["lua/scripts/sub"].push(["up.lua", "file"]); return resp(204, "", false); };
    calls.length = 0;
    el("upFile").files = [{ name: "up.lua", size: 2 }];
    el("upFile").listeners.change();
  },
  () => {
    check(calls.some(c => c.method === "PUT" && c.url === "/api/script/" + encodeURIComponent("sub/up.lua")), "tải lên vào thư mục đang mở");
    el("scriptUp").click();
  },
  () => {
    const selOpt = el("scriptSel").children.find(o => o.selected);
    check(el("scriptDir").textContent === "lua/scripts" && selOpt && selOpt.value === "sub", "Lên: về gốc, chọn sẵn thư mục vừa rời");
    // đổi tên thư mục chứa script đang mở -> khung soạn theo đường dẫn mới
    moveBodies = [];
    routes["POST /api/file/move"] = o => {
      const b = JSON.parse(o.body); moveBodies.push(b);
      Object.keys(fsDirs).forEach(k => {
        if (k === b.from || k.indexOf(b.from + "/") === 0) { fsDirs[b.to + k.slice(b.from.length)] = fsDirs[k]; delete fsDirs[k]; }
      });
      fsDirs["lua/scripts"] = fsDirs["lua/scripts"].map(e => (e[0] === "sub" ? ["sub2", "dir"] : e));
      return resp(204, "", false);
    };
    el("scriptSel").value = "sub";
    promptAnswers = ["sub2"];
    el("scriptRename").click();
  },
  () => {
    check(moveBodies.length === 1 && moveBodies[0].from === "lua/scripts/sub" && moveBodies[0].to === "lua/scripts/sub2", "đổi tên thư mục = /api/file/move");
    check(el("editName").textContent === "sub2/n2.lua", "khung soạn theo thư mục mới: " + el("editName").textContent);
    // xoá thư mục chứa script đang mở: hỏi rõ "toàn bộ nội dung", DELETE /api/file?path=, đóng khung soạn
    routes["DELETE /api/file"] = (o, url) => { delUrl = url; fsDirs["lua/scripts"] = fsDirs["lua/scripts"].filter(e => e[0] !== "sub2"); return resp(204, "", false); };
    el("scriptSel").value = "sub2";
    confirmAnswers = [false];
    el("scriptDelete").click();
    check(delUrl === undefined && /TOÀN BỘ/.test(confirms[confirms.length - 1]), "xoá thư mục: hỏi rõ, Huỷ -> không xoá");
    confirmAnswers = [true];
    el("scriptDelete").click();
  },
  () => {
    check(delUrl === "/api/file?path=" + encodeURIComponent("lua/scripts/sub2"), "xoá thư mục = DELETE /api/file?path=: " + delUrl);
    check(el("editBox").classList.contains("hidden") && el("scriptMsg").textContent === "Đã xoá sub2", "xoá thư mục chứa script đang mở -> đóng khung soạn");
    // danh sách của thư mục cũ về MUỘN sau khi đã sang thư mục khác -> không đè
    fsDirs["lua/scripts"].push(["slow", "dir"]);
    el("scriptReload").click();
  },
  () => {
    dF = deferred();
    const fsGet = routes["GET /api/file"];
    routes["GET /api/file"] = (o, url) => (url.indexOf(encodeURIComponent("lua/scripts/slow")) >= 0 ? dF.p : fsGet(o, url));
    calls.length = 0;
    el("scriptSel").value = "slow";
    el("scriptOpen").click();
  },
  () => {
    check(el("scriptDir").textContent === "lua/scripts/slow" && calls.some(c => c.url === "/api/file?path=" + encodeURIComponent("lua/scripts/slow") + "&scripts"),
          "đang mở thư mục chậm");
    el("scriptUp").click();
  },
  () => {
    dF.res(resp(200, JSON.stringify([{ name: "CU.lua", type: "file" }]), true));
  },
  () => {
    check(el("scriptDir").textContent === "lua/scripts" && !el("scriptSel").children.some(o => o.value === "CU.lua"), "danh sách thư mục cũ về muộn không đè");
    // đăng xuất -> về gốc
    el("scriptSel").value = "a.lua";
    el("logoutBtn").click();
    check(el("scriptDir").textContent === "lua/scripts" && el("scriptUp").disabled === true, "đăng xuất: về thư mục gốc");
    // ---- tô màu cú pháp + khớp ngoặc (FA6) ----
    flushRaf();
    check(el("editHi").innerHTML === "\n", "đóng khung soạn -> lớp phủ rỗng: " + JSON.stringify(el("editHi").innerHTML));
    const ta = el("editText");
    ta.value = "if f(a) then -- <b>&\nend";
    ta.selectionStart = ta.selectionEnd = 4;
    ta.listeners.input();
    ta.listeners.input();
    check(rafs.length === 1, "nhiều lần gõ trong một khung -> một lần vẽ: " + rafs.length);
    flushRaf();
    check(el("editHi").innerHTML === '<span class="hk">if</span> f<span class="hm">(</span>a<span class="hm">)</span> <span class="hk">then</span> ' +
          '<span class="hc">-- &lt;b&gt;&amp;</span>\n<span class="hk">end</span>\n', "tô màu + cặp ngoặc + thoát HTML: " + el("editHi").innerHTML);
    check(el("editGut").textContent === "1\n2\n" && ta.style.marginLeft === "1.62em" && ta.style.width === "calc(100% - 1.62em)"
          && el("editHi").style.left === "1.62em" && el("editGutBox").style.width === "1.62em", "cột số dòng 1–2, code bắt đầu sau cột: " + JSON.stringify(el("editGut").textContent));
    ta.selectionStart = 4; ta.selectionEnd = 7;       // vùng chọn bắt đầu NGAY ở '('
    ta.listeners.select(); flushRaf();
    check(el("editHi").innerHTML.indexOf("hm") < 0, "đang chọn vùng -> không đánh dấu ngoặc");
    ta.selectionStart = ta.selectionEnd = 2;
    ta.value = "x = f(";
    ta.listeners.keyup(); flushRaf();
    check(el("editHi").innerHTML === 'x = f(\n' || el("editHi").innerHTML.indexOf("hb") < 0, "con trỏ xa ngoặc -> không đánh dấu");
    ta.selectionStart = ta.selectionEnd = 6;
    ta.listeners.click(); flushRaf();
    check(el("editHi").innerHTML === 'x = f<span class="hb">(</span>\n', "ngoặc không có cặp -> đánh dấu lỗi: " + el("editHi").innerHTML);
    ta.value = "-- " + "x".repeat(65536);
    ta.listeners.input(); flushRaf();
    check(!el("editWrap").classList.contains("hl") && el("editHi").innerHTML === "" && el("editGut").textContent === "1\n",
          "quá 64 KiB -> tắt tô màu (chữ textarea hiện lại), số dòng vẫn có");
    ta.value = "local x";
    ta.listeners.input(); flushRaf();
    check(el("editWrap").classList.contains("hl") && el("editHi").innerHTML.indexOf('<span class="hk">local</span>') === 0, "nhỏ lại -> bật lại");
    el("editHiOn").checked = false;
    el("editHiOn").listeners.change(); flushRaf();
    check(!el("editWrap").classList.contains("hl") && el("editHi").innerHTML === "", "tắt hộp chọn -> bỏ tô màu");
    el("editHiOn").checked = true;
    el("editHiOn").listeners.change(); flushRaf();
    // cột số dòng rộng theo số chữ số; vạch dòng hiện tại + cuộn đồng bộ theo textarea (CodeMirror lineNumbers/styleActiveLine)
    ta.value = Array.from({ length: 12 }, (_, k) => "x" + k).join("\n");
    ta.selectionStart = ta.selectionEnd = ta.value.indexOf("x10");
    ta.listeners.input(); flushRaf();
    check(el("editGut").textContent.split("\n").length === 13 && el("editGut").textContent.indexOf("12\n") > 0 &&
          ta.style.marginLeft === "2.24em" && el("editHi").style.left === "2.24em" && el("editGutBox").style.width === "2.24em" && el("editAl").style.left === "2.24em",
          "12 dòng: 2 chữ số -> cột rộng hơn: " + ta.style.marginLeft + " / " + el("editGutBox").style.width);
    check(el("editAl").style.top === "240px" && el("editAl").style.height === "23.2px", "vạch dòng 11 (chỉ số 10): " + el("editAl").style.top);
    ta.scrollTop = 46.4; ta.scrollLeft = 30;
    ta.listeners.scroll();
    check(el("editHi").scrollTop === 46.4 && el("editHi").scrollLeft === 30 && el("editGut").style.top === "-46.4px" &&
          el("editAl").style.top === "193.6px", "cuộn textarea -> lớp phủ/số dòng/vạch dòng cuộn theo NGAY: " + el("editAl").style.top);
    ta.scrollTop = 0; ta.scrollLeft = 0; ta.listeners.scroll();
    ta.selectionStart = ta.selectionEnd = ta.value.indexOf("\n");      // con trỏ ở CUỐI dòng đầu (ngay trước "\n")
    ta.listeners.click(); flushRaf();
    check(el("editAl").style.top === "8px", "con trỏ cuối dòng 1 -> vạch ở dòng 1: " + el("editAl").style.top);
    // chỗ trùng của từ dưới con trỏ / vùng chọn (CodeMirror highlightSelectionMatches, showToken)
    const W = t => '<span class="hw">' + t + "</span>";
    ta.value = "local ab = 1\nprint(ab, abc, ab)";
    ta.selectionStart = ta.selectionEnd = 7;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === '<span class="hk">local</span> ' + W("ab") + ' = <span class="hn">1</span>\nprint(' + W("ab") + ", abc, " + W("ab") + ")\n",
          "từ dưới con trỏ: tô mọi chỗ trùng NGUYÊN TỪ: " + el("editHi").innerHTML);
    ta.selectionStart = ta.value.indexOf("abc"); ta.selectionEnd = ta.selectionStart + 3;
    ta.listeners.select(); flushRaf();
    check(el("editHi").innerHTML.indexOf("hw") < 0, "chỉ một chỗ -> không tô");
    ta.value = "end x end"; ta.selectionStart = 0; ta.selectionEnd = 3;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === '<span class="hk">' + W("end") + '</span> x <span class="hk">' + W("end") + "</span>\n", "vùng chọn một từ, lồng trong từ khoá: " + el("editHi").innerHTML);
    ta.value = "a <b> a <b>"; ta.selectionStart = 0; ta.selectionEnd = 5;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === "a &lt;b&gt; a &lt;b&gt;\n", "vùng chọn không phải một từ -> không tô; vẫn thoát HTML: " + el("editHi").innerHTML);
    ta.value = "0x1Fg 0x1Fg"; ta.selectionStart = ta.selectionEnd = 0;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === '<span class="hn">0x1F</span>g <span class="hn">0x1F</span>g\n', "chỗ trùng vắt qua hai token -> bỏ qua: " + el("editHi").innerHTML);
    ta.value = "<x> zz <x> zz"; ta.selectionStart = ta.selectionEnd = 4;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === "&lt;x&gt; " + W("zz") + " &lt;x&gt; " + W("zz") + "\n", "chỗ trùng + thoát HTML quanh: " + el("editHi").innerHTML);
    // bảng ca biên của bộ tách token Lua (qua DOM thật của trang)
    const S = (c, t) => '<span class="h' + c + '">' + t + "</span>";
    [
      ['local s = "a\\"b" -- c', 0, S("k", "local") + " s = " + S("s", '"a\\"b"') + " " + S("c", "-- c")],
      ["x = [[a\n]] .. [==[b]]c]==]", 0, "x = " + S("s", "[[a\n]]") + " .. " + S("s", "[==[b]]c]==]")],
      ["--[==[ a ]] b ]==] end", 0, S("c", "--[==[ a ]] b ]==]") + " " + S("k", "end")],
      ["--[[ dài\nchú ]] y", 0, S("c", "--[[ dài\nchú ]]") + " y"],
      ["a = 0x1F + 3.14 + 1e10 + .5", 0, "a = " + S("n", "0x1F") + " + " + S("n", "3.14") + " + " + S("n", "1e10") + " + " + S("n", ".5")],
      ["abc1 x2y endx", 0, "abc1 x2y endx"],
      ["'không đóng\nlocal", 0, S("s", "'không đóng\n") + S("k", "local")],
      ["[[mở mãi", 0, S("s", "[[mở mãi")],
      ['f("(")', 2, 'f<span class="hm">(</span>' + S("s", '"("') + '<span class="hm">)</span>'],
      ["a[b(c)]", 7, 'a<span class="hm">[</span>b(c)<span class="hm">]</span>'],
      ["(]", 1, '(<span class="hb">]</span>'],          // ký tự NGAY SAU con trỏ được ưu tiên
      ["(]", 0, '<span class="hb">(</span>]'],
      ['"a\\z\n   (b)" x', 0, S("s", '"a\\z\n   (b)"') + " x"],                 // \z nuốt khoảng trắng + xuống dòng (R19-05)
      ['"a\\\nb" end', 0, S("s", '"a\\\nb"') + " " + S("k", "end")],            // \ + xuống dòng: chuỗi tiếp tục
      ['"a\\\\" end', 0, S("s", '"a\\\\"') + " " + S("k", "end")],            // "\\" rồi đóng
      ["v" + "a".repeat(255) + "end x", 0, "v" + "a".repeat(255) + "end x"],       // định danh 259 ký tự: không tách đuôi "end" ở biên 256 (R19-06)
      ["0x" + "f".repeat(80) + " y", 0, S("n", "0x" + "f".repeat(80)) + " y"],     // số hex dài: một token
      ["3.14e-2+1E+5", 0, S("n", "3.14e-2") + "+" + S("n", "1E+5")],
    ].forEach(([code, caret, want]) => {
      ta.value = code; ta.selectionStart = ta.selectionEnd = caret;
      ta.listeners.input(); flushRaf();
      check(el("editHi").innerHTML === want + "\n", "token " + JSON.stringify(code) + ": " + el("editHi").innerHTML);
    });
    // ngoặc trong chú thích/chuỗi không tham gia khớp
    ta.value = "f( -- )\n)"; ta.selectionStart = ta.selectionEnd = 1;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === 'f<span class="hm">(</span> ' + S("c", "-- )") + '\n<span class="hm">)</span>\n', "ngoặc trong chú thích bị bỏ qua: " + el("editHi").innerHTML);
    // nút Đóng -> lớp phủ phải vẽ lại rỗng (không còn mã cũ dưới textarea trống)
    flushRaf();
    el("editClose").click(); flushRaf();
    check(el("editText").value === "" && el("editHi").innerHTML === "\n", "Đóng -> lớp phủ rỗng: " + JSON.stringify(el("editHi").innerHTML));
  },
  () => {
    // ---- R18: thư mục con + khung soạn đồng bộ với thao tác tệp (Codex R18-01..07) ----
    globalThis.r18 = { gets: 0, put: null };
    fsDirs = {
      "lua/scripts": [["__proto__", "dir"], ["d1", "dir"], ["work ", "dir"], ["a.lua", "file"], ["b.lua", "file"], ["\u00e9.lua", "file"]],
      "lua/scripts/__proto__": [["p.lua", "file"]],
      "lua/scripts/d1": [["x.lua", "file"]],
    };
    routes["GET /api/file"] = (o, url) => {
      const d = fsDirs[decodeURIComponent((url.match(/[?&]path=([^&]*)/) || [])[1] || "")];
      return d ? resp(200, JSON.stringify(d.map(([name, type]) => ({ name, type }))), true)
               : resp(404, '{"code":404,"message":"GET can not open file"}', true);
    };
    routes["GET /api/script/selected"] = () => resp(404, '{"code":404,"message":"none"}', true);
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "R18", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    const opts = el("scriptSel").children.map(o => o.textContent).join("|");
    check(loggedIn() && opts === "📁 __proto__/|📁 d1/|📁 work /  ⚠ khoảng trắng đầu/cuối|a.lua|b.lua|\u00e9.lua", "R18 danh sách: " + opts);
    // R18-02: tên có khoảng trắng đầu/cuối -> không xoá/mở (API cắt khoảng trắng sẽ trỏ sang mục KHÁC)
    calls.length = 0;
    el("scriptSel").value = "work ";
    el("scriptDelete").click();
    el("scriptOpen").click();
    check(calls.length === 0 && /khoảng trắng/.test(el("scriptMsg").textContent), "tên khoảng trắng đầu/cuối: không thao tác");
    // R18-07: thư mục tên "__proto__" vẫn là thư mục
    el("scriptSel").value = "__proto__";
    el("scriptOpen").click();
  },
  () => {
    check(el("scriptDir").textContent === "lua/scripts/__proto__" && el("scriptSel").children.map(o => o.textContent).join() === "p.lua",
          "thư mục __proto__ mở như thư mục: " + el("scriptDir").textContent);
    // R18-01: đổi thư mục -> danh sách cũ xoá NGAY; trong lúc tải, mục cũ không dùng được
    dF = deferred();
    const base = routes["GET /api/file"];
    routes["GET /api/file"] = (o, url) => (url.indexOf(encodeURIComponent("lua/scripts") + "&") >= 0 ? dF.p : base(o, url));
    el("scriptSel").value = "p.lua";
    el("scriptUp").click();
    check(el("scriptSel").children.length === 0 && el("scriptSel").value === "", "Lên: danh sách cũ xoá ngay");
    calls.length = 0;
    el("scriptSel").value = "p.lua";
    el("scriptDelete").click(); el("scriptRename").click(); el("scriptPick").click(); el("scriptOpen").click();
    check(calls.length === 0 && /chưa tải xong/.test(el("scriptMsg").textContent), "đang tải danh sách mới: không thao tác theo mục cũ");
    routes["GET /api/file"] = base;
    dF.res(base(null, "/api/file?path=" + encodeURIComponent("lua/scripts") + "&scripts"));
  },
  () => {
    check(el("scriptDir").textContent === "lua/scripts" && el("scriptSel").value === "__proto__", "về gốc, chọn lại thư mục vừa rời");
    // R18-03: đổi tên giữ cả ĐÍCH — tải lên trùng đích trong lúc đổi tên bị từ chối
    dO = deferred();
    routes["POST /api/file/move"] = () => dO.p;
    el("scriptSel").value = "a.lua";
    promptAnswers.push("c.lua");
    el("scriptRename").click();
    calls.length = 0;
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "c.lua", size: 1 }] }, preventDefault() {} });
  },
  () => {
    check(!calls.some(c => c.method === "PUT") && /c\.lua: đang có thao tác khác/.test(el("scriptMsg").textContent),
          "tải lên trùng ĐÍCH của đổi tên đang chạy bị từ chối: " + el("scriptMsg").textContent);
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].map(e => (e[0] === "a.lua" ? ["c.lua", "file"] : e));
    dO.res(resp(204, "", false));
  },
  () => {
    check(/Đã đổi tên thành c\.lua/.test(el("scriptMsg").textContent), "đổi tên xong");
    // R18-04: GET mở còn chờ + tải lên đè thành công -> bản đọc trước KHÔNG được nạp; đọc lại bản mới
    dU = deferred();
    routes["GET /api/script/b.lua"] = () => (++r18.gets === 1 ? dU.p : resp(200, "NEW", false));
    routes["PUT /api/script/b.lua"] = () => resp(204, "", false);
    el("scriptSel").value = "b.lua";
    el("scriptOpen").click();
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "b.lua", size: 3 }] }, preventDefault() {} });
  },
  () => {
    check(/Đã tải lên 1 tệp/.test(el("scriptMsg").textContent), "tải lên đè b.lua xong khi GET mở còn chờ: " + el("scriptMsg").textContent);
    dU.res(resp(200, "OLD", false));
  },
  () => {
    check(el("editText").value === "NEW" && r18.gets === 2 && el("editName").textContent === "b.lua",
          "bản đọc trước khi bị thay KHÔNG được nạp — đọc lại bản mới: " + el("editText").value + " / " + r18.gets);
    // R18-05 (a): mở lại cùng tệp trong lúc đổi tên còn chờ -> đổi tên xong, khung theo đường dẫn mới
    dO = deferred();
    routes["POST /api/file/move"] = () => dO.p;
    el("scriptSel").value = "b.lua";
    promptAnswers.push("b2.lua");
    el("scriptRename").click();
    el("scriptOpen").click();
  },
  () => {
    check(el("editName").textContent === "b.lua" && el("editText").value === "NEW", "mở lại xong trước khi đổi tên xong");
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].map(e => (e[0] === "b.lua" ? ["b2.lua", "file"] : e));
    dO.res(resp(204, "", false));
  },
  () => {
    check(el("editName").textContent === "b2.lua", "đổi tên xong -> khung theo đường dẫn mới (bất kể editSeq): " + el("editName").textContent);
    routes["PUT /api/script/b2.lua"] = o => { r18.put = o.body; return resp(204, "", false); };
    calls.length = 0;
    el("editText").value = "NEW2";
    el("editSave").click();
  },
  () => {
    check(r18.put === "NEW2" && !calls.some(c => c.url === "/api/script/b.lua"), "Lưu ghi vào b2.lua, không tạo lại b.lua");
    // R18-05 (b): xoá trong lúc GET mở còn chờ -> không mở bản đã xoá
    dU = deferred();
    routes["GET /api/script/" + encodeURIComponent("\u00e9.lua")] = () => dU.p;
    routes["DELETE /api/script/" + encodeURIComponent("\u00e9.lua")] = () => resp(204, "", false);
    el("scriptSel").value = "\u00e9.lua";
    el("scriptOpen").click();
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].filter(e => e[0] !== "\u00e9.lua");
    el("scriptDelete").click();
  },
  () => {
    check(/Đã xoá/.test(el("scriptMsg").textContent), "xoá xong khi GET mở còn chờ");
    dU.res(resp(200, "STALE", false));
  },
  () => {
    check(el("editBox").classList.contains("hidden") && el("editText").value === "" && /vừa bị xoá/.test(el("scriptMsg").textContent),
          "nội dung của tệp đã xoá không được mở: " + el("scriptMsg").textContent);
    // R18-06: tên tương đương chuẩn Unicode (NFC é / NFD e+◌́) = cùng tệp
    fsDirs["lua/scripts"].push(["\u00e9.lua", "file"]);
    routes["GET /api/script/" + encodeURIComponent("\u00e9.lua")] = () => resp(200, "E1", false);
    el("scriptReload").click();
  },
  () => {
    el("scriptSel").value = "\u00e9.lua";
    el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "E1", "mở é.lua");
    dU = deferred();
    routes["PUT /api/script/" + encodeURIComponent("\u00e9.lua")] = () => dU.p;
    el("editText").value = "E2";
    el("editSave").click();
    calls.length = 0;
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "e\u0301.lua", size: 1 }] }, preventDefault() {} });
    check(!calls.some(c => c.method === "PUT") && /đang có thao tác khác/.test(el("scriptMsg").textContent),
          "tải lên tên NFD trong lúc lưu tên NFC: bị khoá: " + el("scriptMsg").textContent);
    dU.res(resp(204, "", false));
  },
  () => {
    calls.length = 0;
    routes["PUT /api/script/" + encodeURIComponent("e\u0301.lua")] = () => resp(204, "", false);
    routes["GET /api/script/" + encodeURIComponent("\u00e9.lua")] = () => resp(200, "E3", false);
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "e\u0301.lua", size: 1 }] }, preventDefault() {} });
  },
  () => {
    check(el("editText").value === "E3" && calls.some(c => c.method === "GET" && c.url === "/api/script/" + encodeURIComponent("\u00e9.lua")),
          "tải lên tên NFD đè tệp NFC đang mở (chưa sửa) -> khung nạp lại: " + el("editText").value);
    // nhật ký thao tác bị cắt (> 64 mục) trong lúc GET mở còn chờ -> coi như bị đụng, đọc lại
    dU = deferred();
    r18.gets = 0;
    routes["GET /api/script/c.lua"] = () => (++r18.gets === 1 ? dU.p : resp(200, "FRESH", false));
    const many = [];
    for (let k = 0; k < 66; k++) { routes["PUT /api/script/m" + k + ".lua"] = () => resp(204, "", false); many.push({ name: "m" + k + ".lua", size: 1 }); }
    el("scriptSel").value = "c.lua";
    el("scriptOpen").click();
    el("scriptBox").listeners.drop({ dataTransfer: { files: many }, preventDefault() {} });
  },
  () => {
    check(/Đã tải lên 66 tệp/.test(el("scriptMsg").textContent), "66 tệp tải lên: " + el("scriptMsg").textContent);
    dU.res(resp(200, "MAYBE-OLD", false));
  },
  () => {
    check(el("editText").value === "FRESH" && r18.gets === 2, "nhật ký đã cắt -> đọc lại cho chắc: " + el("editText").value);
    // LUA_KW / SERVER_MSG không dính thuộc tính kế thừa của Object
    const ta = el("editText");
    ta.value = "constructor toString __proto__ valueOf"; ta.selectionStart = ta.selectionEnd = 0;
    ta.listeners.input(); flushRaf();
    check(el("editHi").innerHTML === "constructor toString __proto__ valueOf\n", "tên thuộc tính Object không phải từ khoá: " + el("editHi").innerHTML);
    routes["POST /api/file/move"] = () => resp(400, '{"code":400,"message":"constructor"}', true);
    el("scriptSel").value = "c.lua";
    promptAnswers.push("c3.lua");
    el("scriptRename").click();
  },
  () => {
    check(el("scriptMsg").textContent.indexOf("function") < 0 && /constructor/.test(el("scriptMsg").textContent),
          "SERVER_MSG chỉ khoá riêng: " + el("scriptMsg").textContent);
  },
  () => {
    // đổi tên TỆP trong lúc GET mở còn chờ; GET về lỗi 404 -> mở lại theo tên mới (nhánh lỗi)
    dU = deferred();
    routes["GET /api/script/c.lua"] = () => dU.p;
    routes["GET /api/script/c4.lua"] = () => resp(200, "C4", false);
    routes["POST /api/file/move"] = () => resp(204, "", false);
    el("scriptSel").value = "c.lua";
    el("scriptOpen").click();
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].map(e => (e[0] === "c.lua" ? ["c4.lua", "file"] : e));
    promptAnswers.push("c4.lua");
    el("scriptRename").click();
  },
  () => {
    dU.res(resp(404, '{"code":404,"message":"không có"}', true));
  },
  () => {
    check(el("editName").textContent === "c4.lua" && el("editText").value === "C4", "GET lỗi sau khi bị đổi tên -> mở theo tên mới: " + el("editName").textContent);
    // đổi tên THƯ MỤC chứa tệp đang mở dở; GET về bản cũ -> mở lại theo đường dẫn mới (nhánh thành công)
    el("scriptSel").value = "d1";
    el("scriptOpen").click();
  },
  () => {
    dU = deferred();
    routes["GET /api/script/" + encodeURIComponent("d1/x.lua")] = () => dU.p;
    routes["GET /api/script/" + encodeURIComponent("d9/x.lua")] = () => resp(200, "X9", false);
    el("scriptSel").value = "x.lua";
    el("scriptOpen").click();
    el("scriptUp").click();
  },
  () => {
    fsDirs["lua/scripts/d9"] = fsDirs["lua/scripts/d1"]; delete fsDirs["lua/scripts/d1"];
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].map(e => (e[0] === "d1" ? ["d9", "dir"] : e));
    el("scriptSel").value = "d1";
    promptAnswers.push("d9");
    el("scriptRename").click();
  },
  () => {
    check(/Đã đổi tên thành d9/.test(el("scriptMsg").textContent), "đổi tên thư mục d1 -> d9");
    dU.res(resp(200, "OLDX", false));
  },
  () => {
    check(el("editName").textContent === "d9/x.lua" && el("editText").value === "X9", "GET bản cũ sau khi thư mục bị đổi tên -> mở lại d9/x.lua: " + el("editName").textContent + " / " + el("editText").value);
  },
  () => {
    // R19-07: tệp CRLF -> textarea chuẩn hoá LF; mở xong KHÔNG bị coi là đã sửa (tải lên đè -> nạp lại, không "bị thay")
    r18.gets = 0;
    routes["GET /api/script/c4.lua"] = () => { r18.gets++; return resp(200, "a\r\nb", false); };
    routes["PUT /api/script/c4.lua"] = () => resp(204, "", false);
    el("scriptSel").value = "c4.lua";
    el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "a\nb" && r18.gets === 1, "mở tệp CRLF");
    setMsgSpy = el("editMsg").textContent;
    el("scriptBox").listeners.drop({ dataTransfer: { files: [{ name: "c4.lua", size: 3 }] }, preventDefault() {} });
  },
  () => {
    check(r18.gets === 2 && el("editMsg").textContent.indexOf("bị thay") < 0, "CRLF chưa sửa + tải lên đè -> nạp lại (không đánh dấu bị thay): " + el("editMsg").textContent);
    // R19-02: xoá tệp đang SỬA DỞ -> giữ nội dung, Lưu hỏi trước khi tạo lại
    el("editText").value = "a\nb\nEDIT";
    routes["DELETE /api/script/c4.lua"] = () => resp(204, "", false);
    fsDirs["lua/scripts"] = fsDirs["lua/scripts"].filter(e => e[0] !== "c4.lua");
    el("scriptSel").value = "c4.lua";
    el("scriptDelete").click();
  },
  () => {
    check(!el("editBox").classList.contains("hidden") && el("editText").value === "a\nb\nEDIT" && /đã bị xoá/.test(el("editMsg").textContent),
          "xoá tệp đang sửa dở -> GIỮ nội dung chưa lưu, báo rõ: " + el("editMsg").textContent);
    confirmAnswers.push(false);
    calls.length = 0;
    el("editSave").click();
    check(!calls.some(c => c.method === "PUT") && /đã bị xoá/.test(confirms[confirms.length - 1]), "Lưu hỏi trước khi tạo lại; từ chối -> không ghi");
    r18.put = null;
    routes["PUT /api/script/c4.lua"] = o => { r18.put = o.body; return resp(204, "", false); };
    el("editSave").click();
  },
  () => {
    check(r18.put === "a\nb\nEDIT" && /Đã lưu/.test(el("editMsg").textContent), "đồng ý -> tạo lại tệp với nội dung đang soạn");
    const nC = confirms.length;
    el("editText").value = "a\nb\nEDIT2";
    el("editSave").click();
    check(confirms.length === nC, "đã tạo lại -> lần Lưu sau không hỏi nữa");
    // R19-03: tên có ký tự máy chủ cắt (U+0085) / điều khiển C1 -> từ chối trước khi gửi
    calls.length = 0;
    el("scriptSel").value = "__proto__";
    promptAnswers.push("archive\u0085");
    el("scriptRename").click();
    const m1 = el("scriptMsg").textContent;
    promptAnswers.push("x\u0085");
    el("scriptMkdir").click();
    const m2 = el("scriptMsg").textContent;
    promptAnswers.push("a\u0090b.lua");
    el("scriptNew").click();
    check(calls.length === 0 && /đầu hoặc cuối/.test(m1) && /đầu hoặc cuối/.test(m2) && /không hợp lệ/.test(el("scriptMsg").textContent),
          "U+0085 ở cuối / C1 giữa tên: từ chối, không gửi: " + [m1, m2, el("scriptMsg").textContent].join(" | "));
  },
  () => {
    // ---- phím như CodeMirror của script_edit gốc: Tab/Shift-Tab, Enter thụt dòng, tự lùi end/else (electricInput) ----
    const ta = el("editText");
    const key = (k, o) => { let pd = false; ta.listeners.keydown(Object.assign({ key: k, preventDefault() { pd = true; } }, o || {})); return pd; };
    const at = (v, c) => { ta.value = v; ta.selectionStart = ta.selectionEnd = (c === undefined ? v.length : c); };
    ta.readOnly = false;
    at("x", 0);
    check(key("Tab") && ta.value === "\tx" && ta.selectionStart === 1, "Tab không chọn -> chèn tab, không rời ô: " + JSON.stringify(ta.value));
    ta.value = "a\nb\nc"; ta.selectionStart = 0; ta.selectionEnd = 3;
    key("Tab");
    check(ta.value === "    a\n    b\nc" && ta.selectionStart === 0 && ta.selectionEnd === 11, "Tab có chọn nhiều dòng -> thụt cả khối: " + JSON.stringify(ta.value));
    key("Tab", { shiftKey: true });
    check(ta.value === "a\nb\nc" && ta.selectionEnd === 3, "Shift-Tab -> lùi cả khối: " + JSON.stringify(ta.value));
    at("\t  y", 4);
    key("Tab", { shiftKey: true });
    check(ta.value === "\ty" && ta.selectionStart === 2, "Shift-Tab không chọn: bỏ tối đa 4 dấu cách / 1 tab, con trỏ theo: " + JSON.stringify(ta.value) + " " + ta.selectionStart);
    at("  if x then -- c");
    check(key("Enter") && ta.value === "  if x then -- c\n      " && ta.selectionStart === ta.value.length, "Enter sau then (bỏ chú thích) -> giữ thụt + 4: " + JSON.stringify(ta.value));
    at("  print(1)"); key("Enter");
    check(ta.value === "  print(1)\n  ", "Enter dòng thường -> giữ thụt: " + JSON.stringify(ta.value));
    at("local f = function(a)"); key("Enter");
    check(ta.value === "local f = function(a)\n    ", "function(...) -> thụt thêm: " + JSON.stringify(ta.value));
    at('s = "then"'); key("Enter");
    check(ta.value === 's = "then"\n', "then trong chuỗi không tính: " + JSON.stringify(ta.value));
    at("t = {"); key("Enter");
    check(ta.value === "t = {\n    ", "{ -> thụt thêm");
    at("f(x)"); key("Enter");
    check(ta.value === "f(x)\n", ") không có function -> không thụt thêm: " + JSON.stringify(ta.value));
    at("ab", 1); key("Enter");
    check(ta.value === "a\nb" && ta.selectionStart === 2, "Enter giữa dòng: tách dòng, chỉ dùng phần trước con trỏ");
    at("if x then y", 9); key("Enter");
    check(ta.value === "if x then\n     y", "Enter ngay sau then giữa dòng -> thụt theo phần TRƯỚC con trỏ: " + JSON.stringify(ta.value));
    at("\tz", 2); key("Tab", { shiftKey: true });
    check(ta.value === "z" && ta.selectionStart === 1, "Shift-Tab bỏ một tab: " + JSON.stringify(ta.value));
    at("if x then"); key("Enter", { isComposing: true });
    check(ta.value === "if x then", "đang gõ IME: Enter không bị chặn");
    // tự lùi khi gõ xong end/else/until/}
    const typed = v => { at(v); ta.listeners.input({ inputType: "insertText", data: v.slice(-1) }); };
    typed("if x then\n    y()\n    end");
    check(ta.value === "if x then\n    y()\nend" && ta.selectionStart === ta.value.length, "gõ end ở mức tự thụt -> lùi về mức khối: " + JSON.stringify(ta.value));
    typed("if x then\n    else");
    check(ta.value === "if x then\nelse", "else ngay sau then -> về mức của if: " + JSON.stringify(ta.value));
    typed("  if x then\n      else");
    check(ta.value === "  if x then\n  else", "else sau then của khối đã thụt -> về đúng mức if: " + JSON.stringify(ta.value));
    typed("t = {\n    a = 1,\n    }");
    check(ta.value === "t = {\n    a = 1,\n}", "} -> lùi: " + JSON.stringify(ta.value));
    typed("do\n\n    end");
    check(ta.value === "do\n\nend", "bỏ qua dòng trống phía trên: " + JSON.stringify(ta.value));
    typed("if x then\n  end");
    check(ta.value === "if x then\n  end", "thụt do người dùng tự đặt: không đụng");
    typed("    y()\n    endx");
    check(ta.value === "    y()\n    endx", "endx không phải end");
    at("if x then\n    y()\n    end"); ta.listeners.input({ inputType: "insertFromPaste" });
    check(ta.value === "if x then\n    y()\n    end", "dán: không tự lùi");
    ta.readOnly = true;
    at("x", 0);
    check(!key("Tab") && ta.value === "x", "chỉ đọc (viewer): Tab không chặn, không sửa");
    ta.readOnly = false;
    check(key("s", { ctrlKey: true }), "Ctrl-S vẫn được chặn để Lưu");
  },
  () => {
    // ---- R20: sửa an toàn qua execCommand, tự lùi theo ngữ cảnh/IME, hướng vùng chọn, cột số dòng ảo, bước dòng thật ----
    const ta = el("editText");
    const key = (k, o) => { let pd = false; ta.listeners.keydown(Object.assign({ key: k, preventDefault() { pd = true; } }, o || {})); return pd; };
    const at = (v, c) => { ta.value = v; ta.selectionStart = ta.selectionEnd = (c === undefined ? v.length : c); ta.selectionDirection = "none"; };
    const typed = v => { at(v); ta.listeners.input({ inputType: "insertText", data: v.slice(-1) }); };
    const typeCh = c => {
      const v = ta.value, p = ta.selectionStart;
      ta.value = v.slice(0, p) + c + v.slice(ta.selectionEnd); ta.selectionStart = ta.selectionEnd = p + c.length;
      ta.listeners.input({ inputType: "insertText", data: c });
    };
    ta.readOnly = false;
    for (const mode of [undefined, "native", "false", "noop", "throw", "dup", "nodata"]) {
      setExec(mode);
      const M = " [" + mode + "]";
      at("x", 0); key("Tab");
      check(ta.value === "\tx" && ta.selectionStart === 1, "R20-03 Tab chèn đúng MỘT lần" + M + ": " + JSON.stringify(ta.value));
      at("ab", 1); key("Enter");
      check(ta.value === "a\nb" && ta.selectionStart === 2, "R20-03 Enter tách dòng một lần" + M + ": " + JSON.stringify(ta.value));
      at("\nprint(1)"); ta.selectionStart = 0; ta.selectionEnd = 1; key("Tab");
      check(ta.value === "    \nprint(1)" && ta.selectionStart === 0 && ta.selectionEnd === 4,
            "R20-02 chọn dòng trống đầu tệp + Tab" + M + ": " + JSON.stringify(ta.value) + " " + ta.selectionStart + "-" + ta.selectionEnd);
      at("\nprint(1)", 0); key("Tab", { shiftKey: true });
      check(ta.value === "\nprint(1)" && ta.selectionStart === 0, "R20-02 Shift-Tab ở vị trí 0" + M + ": " + JSON.stringify(ta.value));
      typed("if x then\n    y()\n    end");
      check(ta.value === "if x then\n    y()\nend" && ta.selectionStart === ta.value.length, "tự lùi" + M + ": " + JSON.stringify(ta.value));
    }
    setExec("native"); execLog.length = 0;
    at("x", 0); key("Tab");
    check(ta.value === "\tx" && execLog.length === 1, "native: một lệnh insertText, không ghép tay");
    for (const mode of ["native", "nodata"]) {
      setExec(mode);
      at("if x then\nend"); ta.selectionStart = 10; ta.selectionEnd = 13; execLog.length = 0;
      key("Tab");
      check(ta.value === "if x then\n    end" && execLog.length === 1 && ta.selectionStart === 10 && ta.selectionEnd === 17,
            "R20-04 Tab thụt dòng end: input đồng bộ của chính lệnh không kích tự lùi [" + mode + "] (" + execLog.length + " lệnh): " + JSON.stringify(ta.value));
      execLog.length = 0;
      typed("if x then\n    y()\n    end");
      check(ta.value === "if x then\n    y()\nend" && execLog.length === 1, "tự lùi chỉ một lệnh (không lồng) [" + mode + "]: " + execLog.length);
    }
    setExec(undefined);
    check(typeof document.execCommand === "undefined", "R21-06 chế độ không hỗ trợ: execCommand không tồn tại");
    // R20-05: không tự lùi/thụt trong chuỗi dài, chú thích dài, chuỗi nối dòng
    typed("local t = [[\n    example\n    end");
    check(ta.value === "local t = [[\n    example\n    end", "R20-05 end trong chuỗi dài: không đụng: " + JSON.stringify(ta.value));
    typed("--[[\n    if x then\n        end");
    check(ta.value === "--[[\n    if x then\n        end", "end trong chú thích dài: không đụng: " + JSON.stringify(ta.value));
    typed('    s = "abc\\\n    end');
    check(ta.value === '    s = "abc\\\n    end', "end trong chuỗi nối dòng (\\ + xuống dòng): không đụng: " + JSON.stringify(ta.value));
    typed('    s = "a\\z\n    end');
    check(ta.value === '    s = "a\\z\n    end', "end sau \\z (chuỗi chưa đóng): không đụng");
    at("--[[\n    if x then"); key("Enter");
    check(ta.value === "--[[\n    if x then\n    ", "Enter trong chú thích dài: giữ thụt, không +4: " + JSON.stringify(ta.value));
    at("s = [=[\n  do"); key("Enter");
    check(ta.value === "s = [=[\n  do\n  ", "Enter trong chuỗi dài: giữ thụt, không +4: " + JSON.stringify(ta.value));
    typed("s = [[\nx\n]] if y then\n    end");
    check(ta.value === "s = [[\nx\n]] if y then\nend", "chuỗi đóng ở dòng trên rồi mới then -> vẫn lùi: " + JSON.stringify(ta.value));
    at("s = [[\nx]] .. f(function()"); key("Enter");
    check(ta.value === "s = [[\nx]] .. f(function()\n    ", "chuỗi đóng giữa dòng, phần sau mở khối -> thụt: " + JSON.stringify(ta.value));
    at("if x then\n    -- ghi chú"); key("Enter");
    check(ta.value === "if x then\n    -- ghi chú\n    ", "dòng chỉ có chú thích: then của dòng TRÊN không tính: " + JSON.stringify(ta.value));
    at("   \n    end\nwhile x do ", 11); ta.listeners.input({ inputType: "insertText", data: "d" });
    check(ta.value === "   \n    end\nwhile x do ", "phía trên chỉ có dòng trắng: không tự lùi (không lấy nhầm phần sau con trỏ): " + JSON.stringify(ta.value));
    // R20-06: gõ tiếp định danh ngay sau khi vừa lùi -> trả thụt cũ
    typed("if x then\n    y()\n    end"); typeCh("p");
    check(ta.value === "if x then\n    y()\n    endp" && ta.selectionStart === ta.value.length, "R20-06 endp -> trả lại thụt: " + JSON.stringify(ta.value) + " " + ta.selectionStart);
    typeCh("o");
    check(ta.value === "if x then\n    y()\n    endpo", "ký tự sau nữa: giữ nguyên: " + JSON.stringify(ta.value));
    typed("if x then\n    y()\n    else"); typeCh("i");
    check(ta.value === "if x then\n    y()\n    elsei", "elsei -> trả thụt: " + JSON.stringify(ta.value));
    typeCh("f");
    check(ta.value === "if x then\n    y()\nelseif", "elseif -> lùi lại: " + JSON.stringify(ta.value));
    typed("if x then\n    y()\n    end"); typeCh(" ");
    check(ta.value === "if x then\n    y()\nend ", "end + dấu cách: giữ mức đã lùi: " + JSON.stringify(ta.value));
    typed("if x then\n    y()\n    end"); ta.listeners.input({ inputType: "insertFromPaste" }); typeCh("p");
    check(ta.value === "if x then\n    y()\nendp", "sự kiện khác chen giữa: không trả thụt: " + JSON.stringify(ta.value));
    typed("t = {\n    a = 1,\n    }"); typeCh("x");
    check(ta.value === "t = {\n    a = 1,\n}x", "} không phải từ khoá: không trả thụt: " + JSON.stringify(ta.value));
    // R20-07: IME đang soạn / chèn nhiều ký tự một lần -> không tự lùi
    at("if x then\n    y()\n    end"); ta.listeners.input({ inputType: "insertText", data: "d", isComposing: true });
    check(ta.value === "if x then\n    y()\n    end", "R20-07 đang soạn IME: không tự lùi");
    at("if x then\n    y()\n    end"); ta.listeners.input({ inputType: "insertText", data: "end" });
    check(ta.value === "if x then\n    y()\n    end", "chèn cả từ một lần (gợi ý bàn phím): không tự lùi");
    // R20-08: vạch dòng theo đầu di động của vùng chọn; Tab giữ hướng vùng chọn
    ta.value = Array.from({ length: 12 }, (_, k) => "x" + k).join("\n");
    ta.scrollTop = 0; ta.scrollLeft = 0;
    ta.selectionStart = ta.value.indexOf("x1"); ta.selectionEnd = ta.value.indexOf("x9"); ta.selectionDirection = "backward";
    ta.listeners.select(); flushRaf();
    check(el("editAl").style.top === "31.2px", "R20-08 chọn ngược lên: vạch ở dòng con trỏ (dòng 2): " + el("editAl").style.top);
    ta.selectionDirection = "forward"; ta.listeners.select(); flushRaf();
    check(el("editAl").style.top === "216.8px", "chọn xuôi: vạch ở dòng cuối vùng chọn: " + el("editAl").style.top);
    ta.selectionDirection = "backward"; key("Tab");
    check(ta.selectionDirection === "backward" && ta.value.indexOf("    x1") > 0, "Tab giữ hướng vùng chọn: " + ta.selectionDirection);
    // R20-09: cột số dòng ảo (chỉ vùng thấy ± 200 dòng)
    ta.value = Array.from({ length: 5000 }, (_, k) => "y" + k).join("\n");
    ta.selectionStart = ta.selectionEnd = 0; ta.selectionDirection = "none"; ta.scrollTop = 0;
    ta.listeners.input(); flushRaf();
    let gt = el("editGut").textContent;
    check(gt.split("\n").length === 401 && gt.indexOf("1\n2\n") === 0 && gt.endsWith("\n400\n") && el("editGut").style.top === "0px",
          "R20-09 tệp 5000 dòng: chỉ dựng 400 số đầu: " + gt.split("\n").length + " " + el("editGut").style.top);
    ta.scrollTop = 23.2 * 3000; ta.listeners.scroll();
    gt = el("editGut").textContent;
    check(gt.indexOf("2601\n") === 0 && gt.slice(-5) === "3400\n" && el("editGut").style.top === "-9280px",
          "cuộn tới dòng 3000: vùng số 2601–3400, khối số dịch 2600 × 23,2 − 69600: " + gt.slice(0, 6) + "… " + el("editGut").style.top);
    el("editGut").textContent = "X";
    ta.scrollTop = 23.2 * 2990; ta.listeners.scroll();
    check(el("editGut").textContent === "X" && el("editGut").style.top === "-9048px", "cuộn trong cùng vùng: không dựng lại, chỉ dịch: " + el("editGut").style.top);
    ta.value = "a\nb"; ta.scrollTop = 0; ta.listeners.input(); flushRaf();
    check(el("editGut").textContent === "1\n2\n" && el("editGut").style.top === "0px", "tệp nhỏ lại: cột về 1–2: " + JSON.stringify(el("editGut").textContent));
    // bước dòng đo từ bố cục (WebKit: 23 px/dòng chứ không phải 23,2)
    el("editProbe").getBoundingClientRect = function () { return { height: this.textContent ? this.textContent.split("\n").length * 23 : 0 }; };
    ta.value = Array.from({ length: 12 }, (_, k) => "x" + k).join("\n");
    ta.selectionStart = ta.selectionEnd = ta.value.indexOf("x10"); ta.scrollTop = 0;
    ta.listeners.input(); flushRaf();
    check(el("editAl").style.top === "238px" && el("editAl").style.height === "23px" && el("editProbe").textContent === "",
          "vạch dòng theo bước dòng ĐO (23 px): " + el("editAl").style.top + " / " + el("editAl").style.height);
    delete el("editProbe").getBoundingClientRect;
    ta.listeners.input(); flushRaf();
    check(el("editAl").style.top === "240px", "chưa đo được (khung ẩn) -> line-height CSS: " + el("editAl").style.top);
    // ---- R21-01: bản ghi trả thụt không áp sang tệp khác có cùng vị trí dòng ----
    typed("if x then\n    end");
    check(ta.value === "if x then\nend", "tệp A: tự lùi");
    ta.value = "x = [[abc\nend\n]]"; ta.selectionStart = ta.selectionEnd = 13;      // mở tệp B (gán bằng mã, không có input)
    typeCh("p");
    check(ta.value === "x = [[abc\nendp\n]]", "R21-01 tệp khác cùng vị trí: không chèn thụt vào chuỗi: " + JSON.stringify(ta.value));
    typed("if x then\n    end"); ta.value = "if x then\nend"; ta.selectionStart = ta.selectionEnd = 10; typeCh("p");
    check(ta.value === "if x then\npend", "con trỏ không ở chỗ vừa lùi: không trả thụt: " + JSON.stringify(ta.value));
    // ---- R21-02/05: phần trước con trỏ > HI_MAX -> không tự lùi/thụt khối; ngay dưới ngưỡng vẫn theo ngữ cảnh ----
    const big = "-- " + "x".repeat(70000) + "\n";
    typed(big + "local s = [[\n    value\n    end");
    check(ta.value === big + "local s = [[\n    value\n    end", "R21-02 trên ngưỡng: end trong chuỗi dài không bị lùi");
    typed(big + "if x then\n    y()\n    end");
    check(ta.value === big + "if x then\n    y()\n    end", "trên ngưỡng: không ngữ cảnh -> không tự lùi");
    at(big + "  if x then"); key("Enter");
    check(ta.value === big + "  if x then\n  ", "trên ngưỡng: Enter chỉ giữ thụt cũ");
    at("if x then" + "x".repeat(70000) + " do"); key("Enter");
    check(ta.value.endsWith(" do\n"), "R21-05 một dòng rất dài: không tách token, chỉ giữ thụt");
    const near = "-- " + "x".repeat(65400) + "\n";
    typed(near + "if x then\n    y()\n    end");
    check(ta.value === near + "if x then\n    y()\nend" && ta.value.length <= 65536, "ngay dưới ngưỡng: vẫn tự lùi theo ngữ cảnh (" + ta.value.length + ")");
    at(near + "if x then"); key("Enter");
    check(ta.value === near + "if x then\n    ", "ngay dưới ngưỡng: Enter sau then vẫn +4");
    // ---- R21-03: Enter trong chú thích dài CHƯA đóng trên dòng có then ----
    at("if ready then --[["); key("Enter");
    check(ta.value === "if ready then --[[\n", "R21-03 then --[[ (chưa đóng): không +4: " + JSON.stringify(ta.value));
    at("if ready then --[==[ a ]]"); key("Enter");
    check(ta.value === "if ready then --[==[ a ]]\n", "--[==[ … ]] chưa đóng đúng mức: không +4");
    at("if ready then --[[ a ]]"); key("Enter");
    check(ta.value === "if ready then --[[ a ]]\n    ", "chú thích dài đã đóng: +4 như thường");
    at("if ready then --[[]]"); key("Enter");
    check(ta.value === "if ready then --[[]]\n    ", "--[[]] rỗng đã đóng: +4");
    // ---- R21-04/07: đo lại bước dòng khi bố cục đổi; bộ nhớ đệm theo kiểu chữ ----
    check(roTargets.indexOf("editText") >= 0 && typeof winListeners.resize === "function", "R21-04 theo dõi kích thước textarea + cửa sổ");
    let probes = 0, probeH = 0;
    const cs = { fontSize: "16px", lineHeight: "23.2px", fontFamily: "ui-monospace" };
    globalThis.getComputedStyle = () => cs;
    el("editProbe").getBoundingClientRect = function () {
      if (this.textContent) probes++;
      return { height: this.textContent ? this.textContent.split("\n").length * probeH : 0 };
    };
    ta.value = Array.from({ length: 12 }, (_, k) => "x" + k).join("\n");
    ta.selectionStart = ta.selectionEnd = ta.value.indexOf("x10"); ta.scrollTop = 0;
    ta.listeners.input(); flushRaf();
    check(el("editAl").style.top === "240px" && probes === 1, "R21-07 khung ẩn (cao 0): dùng line-height CSS: " + el("editAl").style.top + " đo " + probes);
    probeH = 23; ta.listeners.input(); flushRaf();
    check(el("editAl").style.top === "238px" && probes === 2, "khung hiện: đo thật thay giá trị tạm (không ghi nhớ giá trị tạm): " + el("editAl").style.top + " đo " + probes);
    ta.listeners.input(); flushRaf(); ta.listeners.scroll(); ta.listeners.scroll();
    check(probes === 2 && el("editAl").style.top === "238px", "đã đo: dùng lại, không đo mỗi lần vẽ/cuộn (đo " + probes + ")");
    cs.fontSize = "20px"; cs.lineHeight = "29px"; probeH = 29;
    ta.listeners.input(); flushRaf();
    check(probes === 3 && el("editAl").style.top === "298px", "đổi kiểu chữ: đo lại: " + el("editAl").style.top + " đo " + probes);
    probeH = 30; roCb([]); flushRaf();
    check(probes === 4 && el("editAl").style.top === "308px", "R21-04 ResizeObserver: đo lại + vẽ lại dù kiểu chữ không đổi: " + el("editAl").style.top + " đo " + probes);
    probeH = 31; winListeners.resize(); flushRaf();
    check(probes === 5 && el("editAl").style.top === "318px", "sự kiện resize: đo lại + vẽ lại: " + el("editAl").style.top);
    // R22-03: đổi kích thước chỉ đồng bộ hình học (không dựng lại lớp phủ), nhiều lần trong một khung -> một lần
    el("editHi").innerHTML = "GIỮ";
    const nr = rafs.length;
    probeH = 32; roCb([]); roCb([]); winListeners.resize();
    check(rafs.length === nr + 1, "R22-03 nhiều lần đổi kích thước trong một khung -> một lần đồng bộ: " + (rafs.length - nr));
    flushRaf();
    check(el("editHi").innerHTML === "GIỮ" && el("editAl").style.top === "328px" && probes === 6,
          "resize: chỉ đo lại + đặt lại vị trí, không tách token/dựng lại lớp phủ: " + el("editAl").style.top + " đo " + probes);
    // R22-01: đóng khung soạn xoá bản ghi trả thụt — mở tệp có nội dung GIỐNG HỆT không bị áp nhầm
    typed("if x then\n    end");
    check(ta.value === "if x then\nend", "R22-01 tệp A: tự lùi");
    el("editClose").click();
    ta.value = "if x then\nend"; ta.selectionStart = ta.selectionEnd = 13; ta.readOnly = false;
    typeCh("p");
    check(ta.value === "if x then\nendp", "R22-01 đóng rồi mở tệp giống hệt: không trả thụt: " + JSON.stringify(ta.value));
    // R22-02: tài liệu > HI_MAX: vẫn tự lùi (ngữ cảnh phía trước ≤ HI_MAX) nhưng không giữ bản chụp để trả thụt
    const tail = "\n-- " + "y".repeat(70000);
    at("if x then\n    end" + tail, 17); ta.listeners.input({ inputType: "insertText", data: "d" });
    check(ta.value === "if x then\nend" + tail && ta.selectionStart === 13, "R22-02 tài liệu lớn: vẫn tự lùi");
    typeCh("p");
    check(ta.value === "if x then\nendp" + tail, "R22-02 tài liệu lớn: không giữ bản chụp -> không trả thụt");
    delete globalThis.getComputedStyle;
    delete el("editProbe").getBoundingClientRect;
    ta.listeners.input(); flushRaf();
  },
  () => {
    // ---- FA7a: mục Tuỳ chọn (user_conf gốc): POST /get_user_conf, POST /set_user_conf đủ 12 khoá ----
    // Máy giả (R23): ghi THẬT vào confDev theo thứ tự yêu cầu được TRẢ LỜI, kiểm vai trò theo token (viewer -> 403).
    UNS = ["script_on_daemon", "use_classic_control_alert", "no_nosim_alert", "no_nosim_statusbar", "no_low_power_alert",
                 "no_need_pushid_alert", "touchelf_httpd", "launch_daemons"];
    // danh sách ĐỘC LẬP 12 khoá của client gốc (đã sắp) — so nguyên tập khoá gửi đi (R23-05)
    globalThis.CONF12 = ["allow_cors", "launch_daemons", "no_idle", "no_low_power_alert", "no_need_pushid_alert", "no_nosim_alert",
                         "no_nosim_statusbar", "script_end_hint", "script_on_daemon", "show_user_touch_pose", "touchelf_httpd",
                         "use_classic_control_alert"];
    confDev = { no_idle: true, script_on_daemon: false, script_end_hint: false, use_classic_control_alert: false,
                no_nosim_alert: false, no_nosim_statusbar: false, no_low_power_alert: false, no_need_pushid_alert: false,
                show_user_touch_pose: false, touchelf_httpd: false, allow_cors: true, launch_daemons: false };
    globalThis.confAdmins = ["C", "C3"];
    globalThis.confGet = () => resp(200, JSON.stringify({ code: 0, message: "", data: Object.assign({ unsupported: UNS }, confDev) }), true);
    globalThis.confApply = (opt) => {
      if (confAdmins.indexOf(String(opt.headers.Authorization || "").replace("Bearer ", "")) < 0) {
        return resp(403, '{"error":"Không đủ quyền"}', true);
      }
      const b = JSON.parse(opt.body), rej = [];
      Object.keys(b).forEach(k => { if (UNS.indexOf(k) >= 0) { if (b[k]) rej.push(k); } else if (k in confDev) confDev[k] = b[k]; });
      return resp(200, JSON.stringify(rej.length ? { code: 0, message: "Không áp dụng được trên iOS không jailbreak: " + rej.join(", "), data: 1 }
                                                 : { code: 0, message: "Thành công", data: 0 }), true);
    };
    globalThis.getPend = [];
    routes["POST /get_user_conf"] = () => new Promise(r => getPend.push(r));     // lần đọc đầu còn đang chờ
    routes["POST /set_user_conf"] = opt => confApply(opt);
    store.moc_token = "C"; store.moc_role = "admin";
    calls.length = 0;
    (new Function(src))();
  },
  () => {
    const g = calls.filter(x => x.url === "/get_user_conf");
    check(g.length === 1 && g[0].method === "POST" && g[0].auth === "Bearer C", "FA7a đăng nhập -> POST /get_user_conf kèm Bearer: " + JSON.stringify(g));
    check(CONF12.every(k => el("conf_" + k).disabled === true), "R23-01 chưa đọc xong: mọi ô mờ");
    // ép (bỏ mờ) rồi đổi trước khi đọc xong: KHÔNG được lưu (sẽ ghi đè no_idle/allow_cors bằng giá trị mặc định)
    el("conf_script_end_hint").disabled = false;
    el("conf_script_end_hint").checked = true; el("conf_script_end_hint").listeners.change();
    check(calls.filter(x => x.url === "/set_user_conf").length === 0 && confDev.no_idle === true && confDev.allow_cors === true,
          "R23-01 đổi trước khi đọc xong: không gửi /set_user_conf, tuỳ chọn của máy giữ nguyên");
    getPend[0](confGet());
  },
  () => {
    check(!el("confBox").classList.contains("hidden") && el("conf_no_idle").checked === true && el("conf_allow_cors").checked === true
          && el("conf_script_end_hint").checked === false && el("conf_no_nosim_alert").checked === false, "hiện giá trị thật của máy");
    check(el("conf_no_idle").disabled === false && el("conf_show_user_touch_pose").disabled === false
          && el("conf_no_nosim_alert").disabled === true && el("conf_launch_daemons").disabled === true, "admin: ô làm được mở; ô cần jailbreak mờ");
    check(el("confRetry").classList.contains("hidden"), "đọc được: không hiện nút Tải lại");
    routes["POST /get_user_conf"] = () => confGet();
    el("conf_script_end_hint").checked = true; el("conf_script_end_hint").listeners.change();
  },
  () => {
    const s = calls.filter(x => x.url === "/set_user_conf");
    const b = s.length === 1 ? JSON.parse(s[0].body) : {};
    check(s.length === 1 && s[0].method === "POST" && s[0].auth === "Bearer C" && Object.keys(b).sort().join() === CONF12.join()
          && Object.keys(b).every(k => typeof b[k] === "boolean") && b.script_end_hint === true && b.no_idle === true && b.no_nosim_alert === false,
          "lưu: gửi ĐÚNG tập 12 khoá bool của client gốc: " + (s[0] && s[0].body));
    check(el("confMsg").textContent === "Đã lưu" && el("confMsg").className === "ok" && el("conf_script_end_hint").checked === true
          && confDev.script_end_hint === true && confDev.no_idle === true
          && calls.filter(x => x.url === "/get_user_conf").length === 2, "lưu xong -> máy ghi đúng, báo + đọc lại giá trị thật: " + el("confMsg").textContent);
    el("conf_no_nosim_alert").disabled = false;      // ép (trình duyệt không cho bấm ô mờ) để kiểm đường từ chối của máy
    el("conf_no_nosim_alert").checked = true; el("conf_no_nosim_alert").listeners.change();
  },
  () => {
    check(/jailbreak/.test(el("confMsg").textContent) && el("confMsg").className === "err" && el("conf_no_nosim_alert").checked === false
          && el("conf_no_nosim_alert").disabled === true, "máy từ chối khoá không làm được: báo lỗi, ô trở về tắt + mờ: " + el("confMsg").textContent);
    // R23-03: từ chối + đọc lại lỗi -> GIỮ thông báo từ chối, nối cảnh báo, hiện nút Tải lại
    routes["POST /get_user_conf"] = () => resp(200, '{"code":1,"message":"máy bận"}', true);
    el("conf_no_low_power_alert").disabled = false;
    el("conf_no_low_power_alert").checked = true; el("conf_no_low_power_alert").listeners.change();
  },
  () => {
    const m = el("confMsg").textContent;
    check(/jailbreak: no_low_power_alert/.test(m) && /máy bận/.test(m) && el("confMsg").className === "err"
          && !el("confRetry").classList.contains("hidden"), "R23-03 từ chối rồi đọc lại lỗi: giữ danh sách khoá bị từ chối + báo lỗi đọc: " + m);
    routes["POST /get_user_conf"] = () => confGet();
    el("confRetry").click();
  },
  () => {
    check(el("conf_no_low_power_alert").checked === false && el("confRetry").classList.contains("hidden") && el("confMsg").textContent === "",
          "Tải lại: đọc giá trị thật, ẩn nút");
    // R23-02: hai lần đổi nhanh -> chỉ MỘT lần lưu đang bay; lần sau gửi ảnh chụp MỚI NHẤT khi lần trước xong
    globalThis.setPend = [];
    routes["POST /set_user_conf"] = opt => new Promise(r => setPend.push(() => r(confApply(opt))));
    globalThis.g0 = calls.filter(x => x.url === "/get_user_conf").length;
    el("conf_no_idle").checked = false; el("conf_no_idle").listeners.change();
    el("conf_allow_cors").checked = false; el("conf_allow_cors").listeners.change();
  },
  () => {
    const s = calls.filter(x => x.url === "/set_user_conf");
    check(setPend.length === 1, "R23-02 hai lần đổi nhanh: chỉ một lần lưu đang bay: " + setPend.length);
    const b0 = JSON.parse(s[s.length - 1].body);
    check(b0.no_idle === false && b0.allow_cors === true, "lần lưu 1 = ảnh chụp lúc đổi lần 1");
    setPend[0]();
  },
  () => {
    const s = calls.filter(x => x.url === "/set_user_conf");
    check(setPend.length === 2, "lần 1 xong -> gửi lần 2: " + setPend.length);
    const b1 = JSON.parse(s[s.length - 1].body);
    check(b1.no_idle === false && b1.allow_cors === false, "lần lưu 2 = ảnh chụp MỚI NHẤT (gồm cả hai thay đổi): " + s[s.length - 1].body);
    check(calls.filter(x => x.url === "/get_user_conf").length === g0, "chưa đọc lại giữa chừng (còn lần lưu chờ gửi)");
    setPend[1]();
  },
  () => {
    check(confDev.no_idle === false && confDev.allow_cors === false && el("conf_no_idle").checked === false && el("conf_allow_cors").checked === false
          && el("confMsg").textContent === "Đã lưu" && calls.filter(x => x.url === "/get_user_conf").length === g0 + 1,
          "máy giữ giá trị MỚI NHẤT, đọc lại đúng một lần sau lần lưu cuối");
    // lần đọc lại đang chờ + người dùng đổi tiếp: lần đọc CŨ về muộn không đè ô vừa đổi
    routes["POST /set_user_conf"] = opt => confApply(opt);
    getPend = [];
    routes["POST /get_user_conf"] = () => new Promise(r => getPend.push(r));
    el("conf_show_user_touch_pose").checked = true; el("conf_show_user_touch_pose").listeners.change();
  },
  () => {
    check(getPend.length === 1 && confDev.show_user_touch_pose === true, "lưu xong, lần đọc lại đang chờ");
    globalThis.oldSnap = confGet();
    el("conf_no_idle").checked = true; el("conf_no_idle").listeners.change();
  },
  () => {
    check(getPend.length === 2 && confDev.no_idle === true, "đổi tiếp khi đang đọc lại: lưu ngay, lần đọc thứ hai");
    getPend[0](oldSnap);
  },
  () => {
    check(el("conf_no_idle").checked === true, "lần đọc CŨ về muộn: không đè ô vừa đổi");
    getPend[1](confGet());
  },
  () => {
    check(el("conf_no_idle").checked === true && el("conf_show_user_touch_pose").checked === true && el("confMsg").textContent === "Đã lưu",
          "lần đọc mới nhất áp dụng, giữ thông báo Đã lưu");
    // đăng xuất khi đang lưu: phiên mới không bị kẹt "đang lưu" của phiên cũ
    setPend = [];
    routes["POST /set_user_conf"] = opt => new Promise(r => setPend.push(() => r(confApply(opt))));
    routes["POST /get_user_conf"] = () => confGet();
    el("conf_script_end_hint").checked = false; el("conf_script_end_hint").listeners.change();
  },
  () => {
    check(setPend.length === 1, "lưu đang bay");
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "C3", role: "admin" }), true);
    el("logoutBtn").click();
    check(el("confBox").classList.contains("hidden") && CONF12.every(k => el("conf_" + k).checked === false && el("conf_" + k).disabled === true)
          && el("confMsg").textContent === "", "đăng xuất: ẩn mục Tuỳ chọn, xoá + khoá mọi ô");
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(store.moc_token === "C3" && el("conf_no_idle").disabled === false, "đăng nhập lại cùng trang: đọc xong, ô mở");
    el("conf_no_idle").checked = false; el("conf_no_idle").listeners.change();
    check(setPend.length === 2, "phiên mới lưu được ngay (không kẹt lần lưu của phiên cũ): " + setPend.length);
    setPend[0]();                                    // phản hồi của phiên cũ về muộn
  },
  () => {
    check(el("confMsg").textContent === "Đang lưu…", "phản hồi lưu của phiên cũ không ghi lên trang: " + el("confMsg").textContent);
    setPend[1]();
  },
  () => {
    check(el("confMsg").textContent === "Đã lưu" && confDev.no_idle === false, "lần lưu của phiên mới xong");
    // viewer: đọc được, mọi ô mờ; ép đổi cũng KHÔNG gửi lưu (máy giả trả 403 cho viewer)
    routes["POST /set_user_conf"] = opt => confApply(opt);
    store.moc_token = "V2"; store.moc_role = "viewer";
    (new Function(src))();
  },
  () => {
    check(el("conf_no_idle").disabled === true && el("conf_allow_cors").disabled === true && el("conf_no_idle").checked === false,
          "viewer: thấy giá trị nhưng mọi ô đều mờ");
    const before = calls.filter(x => x.url === "/set_user_conf").length;
    el("conf_no_idle").disabled = false; el("conf_no_idle").checked = true; el("conf_no_idle").listeners.change();
    check(calls.filter(x => x.url === "/set_user_conf").length === before && confDev.no_idle === false,
          "viewer ép đổi: trang không gửi lưu, máy không đổi");
    // đọc lỗi -> báo message của máy, giữ mờ, hiện nút Tải lại
    routes["POST /get_user_conf"] = () => resp(200, '{"code":1,"message":"máy bận"}', true);
    store.moc_token = "C"; store.moc_role = "admin";
    (new Function(src))();
  },
  () => {
    check(el("confMsg").textContent === "máy bận" && el("confMsg").className === "err" && !el("confRetry").classList.contains("hidden")
          && el("conf_no_idle").disabled === true, "R23-01 đọc lỗi: báo message của máy, ô vẫn mờ, có nút Tải lại: " + el("confMsg").textContent);
    const before = calls.filter(x => x.url === "/set_user_conf").length;
    el("conf_no_idle").disabled = false; el("conf_no_idle").checked = true; el("conf_no_idle").listeners.change();
    check(calls.filter(x => x.url === "/set_user_conf").length === before, "đọc lỗi: ép đổi cũng không lưu");
    routes["POST /get_user_conf"] = () => confGet();
    el("confRetry").click();
  },
  () => {
    check(el("conf_no_idle").checked === false && el("conf_no_idle").disabled === false && el("confRetry").classList.contains("hidden"),
          "Tải lại thành công: giá trị thật, ô mở");
    // M13: lần ĐỌC lại đang chờ + lần LƯU mới đang bay, lần đọc CŨ về trước -> không đè ô vừa đổi
    getPend = [];
    routes["POST /get_user_conf"] = () => new Promise(r => getPend.push(r));
    routes["POST /set_user_conf"] = opt => confApply(opt);
    el("conf_script_end_hint").checked = true; el("conf_script_end_hint").listeners.change();
  },
  () => {
    check(getPend.length === 1, "lưu xong, lần đọc lại đang chờ (2)");
    globalThis.oldSnap = confGet();
    setPend = [];
    routes["POST /set_user_conf"] = opt => new Promise(r => setPend.push(() => r(confApply(opt))));
    el("conf_no_idle").checked = true; el("conf_no_idle").listeners.change();
    check(setPend.length === 1, "lần lưu mới đang bay");
    getPend[0](oldSnap);
  },
  () => {
    check(el("conf_no_idle").checked === true, "lần đọc CŨ về khi lần lưu mới còn bay: không đè ô vừa đổi");
    setPend[0]();
  },
  () => {
    check(getPend.length === 2, "lưu xong -> đọc lại: " + getPend.length);
    getPend[1](confGet());
  },
  () => {
    check(el("conf_no_idle").checked === true && confDev.no_idle === true && el("confMsg").textContent === "Đã lưu", "đọc lại sau lần lưu: đúng");
    // M16: lưu lỗi mạng -> báo lỗi, nhả cờ đang lưu (lần đổi sau vẫn gửi được)
    routes["POST /get_user_conf"] = () => confGet();
    routes["POST /set_user_conf"] = () => Promise.reject(new Error("net"));
    el("conf_no_idle").checked = false; el("conf_no_idle").listeners.change();
  },
  () => {
    check(el("confMsg").textContent === "Lỗi mạng" && el("confMsg").className === "err" && el("conf_no_idle").checked === true,
          "lưu lỗi mạng: báo lỗi, đọc lại giá trị thật của máy: " + el("confMsg").textContent);
    routes["POST /set_user_conf"] = opt => confApply(opt);
    el("conf_no_idle").checked = false; el("conf_no_idle").listeners.change();
  },
  () => {
    check(confDev.no_idle === false && el("confMsg").textContent === "Đã lưu", "sau lỗi mạng vẫn lưu lại được (không kẹt cờ đang lưu)");
    // M15: đọc lỗi mạng -> báo, giữ mờ, hiện Tải lại
    routes["POST /get_user_conf"] = () => Promise.reject(new Error("net"));
    store.moc_token = "C"; store.moc_role = "admin";
    (new Function(src))();
  },
  () => {
    check(el("confMsg").textContent === "Lỗi mạng" && el("confMsg").className === "err" && !el("confRetry").classList.contains("hidden")
          && el("conf_no_idle").disabled === true, "đọc lỗi mạng: báo, ô mờ, có Tải lại: " + el("confMsg").textContent);
    routes["POST /get_user_conf"] = () => confGet();
    el("confRetry").click();
  },
  () => {
    check(el("conf_no_idle").disabled === false && el("confRetry").classList.contains("hidden"), "Tải lại sau lỗi mạng: ô mở");
    // M8: đăng xuất + đăng nhập lại cùng trang, lần đọc đầu của phiên mới còn chờ -> chưa được lưu
    getPend = [];
    routes["POST /get_user_conf"] = () => new Promise(r => getPend.push(r));
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "C3", role: "admin" }), true);
    el("logoutBtn").click();
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(getPend.length === 1 && CONF12.every(k => el("conf_" + k).disabled === true), "đăng nhập lại: lần đọc đang chờ, mọi ô mờ");
    const before = calls.filter(x => x.url === "/set_user_conf").length;
    el("conf_no_idle").disabled = false; el("conf_no_idle").checked = true; el("conf_no_idle").listeners.change();
    check(calls.filter(x => x.url === "/set_user_conf").length === before, "phiên mới chưa đọc xong: ép đổi không lưu (không mang cờ đã đọc của phiên cũ)");
    getPend[0](confGet());
  },
  () => {
    check(el("conf_no_idle").disabled === false && el("conf_no_idle").checked === false, "phiên mới đọc xong: giá trị thật, ô mở");
  },
  ...(function () {
    // ---- R24-01: phản hồi cấu hình KHÔNG đầy đủ/sai kiểu -> coi như đọc lỗi: ô mờ, có Tải lại, KHÔNG bật lưu ----
    const full = () => Object.assign({ unsupported: UNS.slice() }, confDev);
    const cases = [
      ["{}", () => ({})],
      ["[]", () => []],
      ["data null", () => null],
      ["thiếu no_idle", () => { const d = full(); delete d.no_idle; return d; }],
      ["no_idle là chuỗi", () => Object.assign(full(), { no_idle: "true" })],
      ["launch_daemons là số", () => Object.assign(full(), { launch_daemons: 0 })],
      ["thiếu unsupported", () => { const d = full(); delete d.unsupported; return d; }],
      ["unsupported có khoá lạ", () => Object.assign(full(), { unsupported: ["xyz"] })],
      ["unsupported là chuỗi", () => Object.assign(full(), { unsupported: "no_nosim_alert" })],
    ];
    return cases.flatMap(([name, mk]) => [
      () => {
        routes["POST /get_user_conf"] = () => resp(200, JSON.stringify({ code: 0, message: "", data: mk() }), true);
        routes["POST /set_user_conf"] = opt => confApply(opt);
        store.moc_token = "C"; store.moc_role = "admin";
        (new Function(src))();
      },
      () => {
        check(el("confMsg").className === "err" && el("confMsg").textContent === "Phản hồi tuỳ chọn không hợp lệ"
              && !el("confRetry").classList.contains("hidden") && CONF12.every(k => el("conf_" + k).disabled === true),
              "R24-01 " + name + ": đọc lỗi, ô mờ, có Tải lại: " + el("confMsg").textContent);
        const before = calls.filter(x => x.url === "/set_user_conf").length;
        el("conf_no_idle").disabled = false; el("conf_no_idle").checked = !el("conf_no_idle").checked; el("conf_no_idle").listeners.change();
        check(calls.filter(x => x.url === "/set_user_conf").length === before, "R24-01 " + name + ": ép đổi không lưu");
      },
    ]);
  })(),
  () => {
    routes["POST /get_user_conf"] = () => confGet();
    store.moc_token = "C"; store.moc_role = "admin";
    (new Function(src))();
  },
  () => {
    check(el("conf_no_idle").disabled === false && el("confRetry").classList.contains("hidden"), "khuôn đủ: ô mở");
    // đọc lại SAU khi lưu trả khuôn thiếu khoá: giữ kết quả lưu + báo lỗi đọc; ô giữ lựa chọn vừa lưu
    routes["POST /get_user_conf"] = () => resp(200, JSON.stringify({ code: 0, message: "", data: { no_idle: !confDev.no_idle } }), true);
    globalThis.wantHint = !el("conf_script_end_hint").checked;
    el("conf_script_end_hint").checked = wantHint; el("conf_script_end_hint").listeners.change();
  },
  () => {
    check(el("confMsg").textContent === "Đã lưu · Đọc lại lỗi: Phản hồi tuỳ chọn không hợp lệ" && el("conf_script_end_hint").checked === wantHint
          && el("conf_no_idle").checked === confDev.no_idle && confDev.script_end_hint === wantHint,
          "đọc lại khuôn thiếu: giữ Đã lưu + báo lỗi, ô không bị đổi theo khuôn thiếu: " + el("confMsg").textContent);
    routes["POST /get_user_conf"] = () => confGet();
  },
  () => {
    // ---- FA7b: Giới thiệu (about gốc) — phiên bản từ POST /deviceinfo sau khi đăng nhập ----
    check(el("aboutVer").textContent === "", "chưa có /deviceinfo -> không hiện phiên bản (không đoán): " + el("aboutVer").textContent);
    routes["POST /deviceinfo"] = () => resp(200, JSON.stringify({ code: 0, message: "Thành công",
      data: { devname: "iPhone", model: "iPhone", system_version: "16.7", app_version: "1.2.3" } }), true);
    calls.length = 0;
    store.moc_token = "A1"; store.moc_role = "viewer";
    (new Function(src))();
  },
  () => {
    const d = calls.filter(x => x.url === "/deviceinfo");
    check(d.length === 1 && d[0].method === "POST" && d[0].auth === "Bearer A1", "FA7b đăng nhập -> POST /deviceinfo kèm Bearer: " + JSON.stringify(d));
    check(el("aboutVer").textContent === " — phiên bản 1.2.3", "hiện phiên bản ứng dụng: " + el("aboutVer").textContent);
    check(!el("aboutBox").classList.contains("hidden"), "mục Giới thiệu hiện");
    el("logoutBtn").click();
    check(el("aboutVer").textContent === "" && !el("aboutBox").classList.contains("hidden"),
          "đăng xuất: xoá phiên bản, mục Giới thiệu (tĩnh) vẫn hiện: " + el("aboutVer").textContent);
    // khuôn lạ / lỗi -> không hiện; phản hồi muộn của phiên cũ không ghi đè phiên mới
    routes["POST /deviceinfo"] = () => resp(200, '{"code":0,"message":"","data":{"app_version":7}}', true);
    store.moc_token = "A2"; store.moc_role = "viewer";
    (new Function(src))();
  },
  () => {
    check(el("aboutVer").textContent === "", "app_version không phải chuỗi -> không hiện: " + el("aboutVer").textContent);
    routes["POST /deviceinfo"] = () => resp(200, '{"code":1,"message":"x","data":{"app_version":"9.9"}}', true);
    el("aboutVer").textContent = " — phiên bản CŨ";
    (new Function(src))();
  },
  () => {
    check(el("aboutVer").textContent === "", "code != 0 -> xoá, không hiện: " + el("aboutVer").textContent);
    globalThis.aboutPend = [];
    routes["POST /deviceinfo"] = () => new Promise(r => aboutPend.push(r));
    store.moc_token = "A3"; store.moc_role = "viewer";
    (new Function(src))();
  },
  () => {
    check(aboutPend.length === 1, "đăng nhập A3: /deviceinfo đang chờ: " + aboutPend.length);
    // đăng xuất + đăng nhập lại TRONG CÙNG trang (tải lại trang thật sẽ huỷ trang cũ — không phải phiên cũ)
    routes["POST /deviceinfo"] = () => resp(200, '{"code":0,"message":"","data":{"app_version":"2.0"}}', true);
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "A4", role: "viewer" }), true);
    el("logoutBtn").click();
    el("pw").value = "mk";
    el("loginBtn").click();
  },
  () => {
    check(store.moc_token === "A4" && el("aboutVer").textContent === " — phiên bản 2.0", "phiên mới (đăng nhập lại): 2.0: " + el("aboutVer").textContent);
    aboutPend[0](resp(200, '{"code":0,"message":"","data":{"app_version":"1.0-CU"}}', true));
  },
  () => {
    check(el("aboutVer").textContent === " — phiên bản 2.0", "phản hồi muộn của phiên CŨ không đè: " + el("aboutVer").textContent);
    routes["POST /deviceinfo"] = () => Promise.reject(new Error("net"));
    el("aboutVer").textContent = " — phiên bản CŨ";
    store.moc_token = "A5"; store.moc_role = "viewer";
    (new Function(src))();
  },
  () => {
    check(el("aboutVer").textContent === "", "lỗi mạng -> không hiện phiên bản cũ: " + el("aboutVer").textContent);
    // R27-05: truy cập sessionStorage NÉM (SecurityError) ngay khi khởi động — trang vẫn chạy, đăng nhập/đăng xuất được
    globalThis.__ssObj = globalThis.sessionStorage;
    Object.defineProperty(globalThis, "sessionStorage", { configurable: true, get() { throw new Error("SecurityError"); } });
    routes["POST /deviceinfo"] = () => resp(200, '{"code":0,"message":"","data":{"app_version":"3.0"}}', true);
    let threw = null;
    try { (new Function(src))(); } catch (e) { threw = e; }
    check(threw === null, "sessionStorage bị chặn: trang khởi động không ném: " + threw);
    check(!loggedIn(), "sessionStorage bị chặn: không đọc được phiên cũ -> màn đăng nhập");
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "BLK", role: "admin" }), true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("loginMsg").textContent === "", "sessionStorage bị chặn: đăng nhập trong trang được: " + el("loginMsg").textContent);
    check(calls.filter(c => c.url === "/deviceinfo").some(c => c.auth === "Bearer BLK"), "sessionStorage bị chặn: token trong bộ nhớ dùng cho API");
    let threw = null;
    try { el("logoutBtn").click(); } catch (e) { threw = e; }
    check(threw === null && !loggedIn(), "sessionStorage bị chặn: đăng xuất không ném: " + threw);
    // đối tượng có nhưng getItem/setItem/removeItem đều ném
    const bad = () => { throw new Error("SecurityError"); };
    Object.defineProperty(globalThis, "sessionStorage", { configurable: true, writable: true, value: { getItem: bad, setItem: bad, removeItem: bad } });
    threw = null;
    try { (new Function(src))(); } catch (e) { threw = e; }
    check(threw === null && !loggedIn(), "getItem/removeItem ném: trang vẫn khởi động: " + threw);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn(), "getItem/setItem ném: vẫn đăng nhập trong trang");
    Object.defineProperty(globalThis, "sessionStorage", { configurable: true, writable: true, value: globalThis.__ssObj });
  },
  // ---- hết phiên hoặc rời trang giữa lúc đang sửa ----
  () => {
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "KD", role: "admin" }), true);
    delete routes["GET /api/file"]; routes["GET /api/script"] = () => resp(200, '["a.lua"]', true);
    el("logoutBtn").click(); el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    routes["GET /api/script/a.lua"] = () => resp(200, "old", false);
    el("scriptSel").value = "a.lua"; el("scriptOpen").click();
  },
  () => {
    check(el("editText").value === "old", "mở để sửa");
    check(!leaving(), "chưa sửa gì: rời trang không hỏi");
    el("editText").value = "đang sửa";
    check(leaving(), "chưa lưu: rời trang phải hỏi");
    routes["PUT /api/script/a.lua"] = () => resp(401, '{"error":"unauthorized"}', true);
    el("editSave").click();
  },
  () => {
    check(!loggedIn() && el("editBox").classList.contains("hidden") && /a\.lua/.test(el("loginMsg").textContent) && leaving(), "hết phiên: báo nội dung còn giữ");
    routes["GET /api/script/a.lua"] = () => resp(200, "bản khác trên máy", false);
    routes["PUT /api/script/a.lua"] = () => resp(204, "", false);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("editText").value === "đang sửa" && el("editName").textContent === "a.lua" && el("editText").readOnly === false, "đăng nhập lại: nội dung trở lại");
    check(/bị thay/.test(el("editMsg").textContent), "báo tệp trên máy đã đổi: " + el("editMsg").textContent);
    const n = confirms.length; confirmAnswers = [true]; el("editSave").click();
    check(confirms.length === n + 1 && /thay/.test(confirms[n]), "lưu đè phải hỏi");
  },
  () => {
    check(el("editMsg").textContent === "Đã lưu" && !leaving(), "lưu xong");
    el("editText").value = "sửa nữa"; confirmAnswers = [false]; el("logoutBtn").click();
    check(loggedIn() && el("editText").value === "sửa nữa", "đăng xuất khi chưa lưu: Huỷ giữ nguyên");
    confirmAnswers = [true]; el("logoutBtn").click(); check(!loggedIn() && !leaving(), "đồng ý thì bỏ");
  },
  // hết phiên lần nữa: vào bằng viewer rồi đăng xuất vẫn giữ nội dung; quản trị vào lại, chưa so xong thì chưa lưu được
  () => {
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "K2", role: "admin" }), true);
    routes["GET /api/script/a.lua"] = () => resp(200, "old", false);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => { el("scriptSel").value = "a.lua"; el("scriptOpen").click(); },
  () => {
    el("editText").value = "bản dở"; routes["PUT /api/script/a.lua"] = () => resp(401, "{}", true); el("editSave").click();
  },
  () => {
    check(!loggedIn() && leaving(), "hết phiên lần hai");
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "V2", role: "viewer" }), true); el("pw").value = "xem"; el("loginBtn").click();
  },
  () => {
    check(loggedIn() && el("editBox").classList.contains("hidden"), "viewer không thấy nội dung đang giữ"); el("logoutBtn").click(); check(leaving(), "viewer đăng xuất: nội dung còn giữ");
    heldGet = deferred(); routes["GET /api/script/a.lua"] = () => heldGet.p; routes["PUT /api/script/a.lua"] = () => resp(204, "", false);
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "K3", role: "admin" }), true); el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    calls.length = 0; el("editSave").click();
    check(el("editText").value === "bản dở" && !calls.some(c => c.method === "PUT") && /Đang so/.test(el("editMsg").textContent), "chưa so xong: chưa lưu");
    heldGet.rej ? heldGet.rej(new Error("mạng")) : heldGet.res(resp(500, "", false));
  },
  () => {
    check(/không so được/.test(el("editMsg").textContent), "không so được thì nói rõ: " + el("editMsg").textContent);
    const n = confirms.length; confirmAnswers = [false]; el("editSave").click(); check(confirms.length === n + 1 && !calls.some(c => c.method === "PUT"), "và hỏi trước khi ghi đè");
    confirmAnswers = [true]; el("logoutBtn").click(); check(!leaving(), "bỏ");
  },
  // local network without a password: an expired session is renewed once, a session refused at once is not renewed in circles; signing out stays signed out
  () => {
    check(openAsked > 0 && !loggedIn(), "asked when the page opened"); openAsked = 0; el("logoutBtn").click(); check(openAsked === 0, "signing out does not sign in again");
    routes["POST /api/login"] = () => resp(200, JSON.stringify({ token: "OLD", role: "admin" }), true); routes["GET /api/status"] = () => resp(200, "{}", true);
    el("pw").value = "mk"; el("loginBtn").click();
  },
  () => {
    check(loggedIn(), "signed in"); const real = Date.now, later = real.call(Date) + 60000; Date.now = () => later;
    routes["OPEN"] = () => resp(200, JSON.stringify({ token: "LAN", role: "admin" }), true); routes["GET /api/script/a.lua"] = () => resp(401, "{}", true);
    el("scriptSel").value = "a.lua"; el("scriptOpen").click();
  },
  () => {
    check(loggedIn() && openAsked === 1, "renewed without a password: " + openAsked);
    el("scriptSel").value = "a.lua"; el("scriptOpen").click();
  },
  () => { check(!loggedIn() && openAsked === 1, "refused again at once: asks for the password, no loop: " + openAsked); },
]);

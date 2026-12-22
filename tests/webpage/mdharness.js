// tests/webpage/mdharness.js — chạy JS THẬT của trang "Dựng từ điển chữ" (iOS/WebMatrixDictPage.swift) dưới gjs với
// DOM/canvas/fetch/localStorage GIẢ: lõi thuần window.MocMD (cùng vector với tests/matrixdict.c) + luồng giao diện
// (ảnh, dải màu, chọn vùng, cắt sát, tách ký tự, danh sách, nhập/xuất, lưu vào máy). Không phải trình duyệt thật.
// Dùng: gjs tests/webpage/mdharness.js <page.js> <iOS/WebMatrixDictPage.swift> [<fixture.txt> [<tplfixture.txt>]]
//   fixture: dòng/ảnh nhị phân cho tests/mdcross.c (đối chiếu lõi C iOS/MatrixDict.c).
const GLib = imports.gi.GLib;
const [, bytes] = GLib.file_get_contents(ARGV[0]);
const src = new TextDecoder().decode(bytes);
const [, hbytes] = GLib.file_get_contents(ARGV[1]);
const html = new TextDecoder().decode(hbytes);
const fixturePath = ARGV[2] || null;
const tplFixturePath = ARGV[3] || null;     // fixture mã Lua cho tests/mdtpl.c (R28-02)
const tplFx = [];
const hexU8 = t => Array.from(new TextEncoder().encode(String(t)), b => b.toString(16).padStart(2, "0")).join("");

let fails = 0;
function check(ok, msg) { if (!ok) { print("FAIL: " + msg); fails++; } }

// ---------- DOM giả ----------
const els = {};
const elRegLog = [];   // "id:sự kiện" mỗi lần phần tử có id đăng ký bộ nghe (kiểm không đăng ký trùng trong một lần nạp — R30-05)
function mkEl(tag, id) {
  const cls = new Set();
  const e = {
    tagName: String(tag || "div").toUpperCase(), id: id || "", value: "", checked: false, disabled: false,
    className: "", style: {}, children: [], listeners: {}, files: null, clientWidth: 0, _t: "",
    classList: { add: c => cls.add(c), remove: c => cls.delete(c), contains: c => cls.has(c) },
    addEventListener(t, f) { this.listeners[t] = f; if (this.id) { elRegLog.push(this.id + ":" + t); } },
    appendChild(c) { this.children.push(c); c.parentNode = this; return c; },
    removeChild(c) { const i = this.children.indexOf(c); if (i >= 0) { this.children.splice(i, 1); } return c; },
    get firstChild() { return this.children[0] || null; },
    click() { if (this.listeners.click) { this.listeners.click({ stopPropagation() {}, preventDefault() {} }); } },
    setAttribute(k, v) { this[k] = v; }, focus() {},
    select() {}, setPointerCapture(id) { captured[id] = this; },
    getBoundingClientRect() { return this.rect || { left: 0, top: 0, width: 0, height: 0 }; },
  };
  Object.defineProperty(e, "textContent", { get() { return this._t; }, set(v) { this._t = String(v); if (v === "") { this.children = []; } } });
  Object.defineProperty(e, "innerHTML", { get() { throw new Error("trang không được dùng innerHTML"); }, set() { throw new Error("trang không được dùng innerHTML"); } });
  if (e.tagName === "CANVAS") {
    e.width = 1; e.height = 1;
    e.ctxLog = [];
    e.getContext = () => ({
      imageSmoothingEnabled: true, fillStyle: "",
      drawImage(im) { e.drew = im; },
      getImageData(x, y, w, h) {
        if (e.drew && e.drew.taint) { throw new Error("SecurityError"); }
        return { data: e.drew && e.drew.px ? e.drew.px : new Uint8ClampedArray(w * h * 4) };
      },
      createImageData(w, h) { return { width: w, height: h, data: new Uint8ClampedArray(w * h * 4) }; },
      putImageData(d) { e.ctxLog.push(["put", d.width, d.height, d.data]); },
      fillRect(x, y, w, h) { e.ctxLog.push(["fill", this.fillStyle, x, y, w, h]); },
      strokeRect(x, y, w, h) { e.ctxLog.push(["stroke", this.strokeStyle, x, y, w, h]); },
    });
    // toBlob giả: "PNG" = ảnh putImageData cuối (kiểm điểm ảnh); toBlobNull -> trình duyệt không tạo được
    e.toBlob = (cb, type) => {
      const last = e.ctxLog.filter(x => x[0] === "put").pop(), go = () => cb(globalThis.toBlobNull ? null : { size: 1, type, put: last, w: e.width, h: e.height });
      if (globalThis.toBlobDefer) { globalThis.toBlobDefer.push(go); } else { go(); }   // toBlobDefer: mã hoá bất đồng bộ (R28-08)
    };
  }
  return e;
}
function el(id) { if (!els[id]) { els[id] = mkEl(["cv", "bitCv", "loupe"].includes(id) ? "canvas" : (["ranges", "imp", "tplCode", "tplOut", "pngTpl"].includes(id) ? "textarea" : "input"), id); } return els[id]; }
const created = [];
const docListeners = {};
const body = mkEl("body");
globalThis.document = {
  getElementById: el,
  createElement: t => { const e = mkEl(t); created.push(e); return e; },
  addEventListener: (t, f) => { docListeners[t] = f; },
  body, activeElement: null,
  execCommand: c => { execCalls.push(c); return execResult; },
};
let execCalls = [], execResult = true;
globalThis.window = globalThis;
globalThis.navigator = {};
globalThis.isSecureContext = false;
// window: bộ nghe pha BẮT (capture) và pha NỔI tách riêng; mỗi lần nạp trang đăng ký lại (bản mới thay bản cũ). winRegLog ghi
// mọi lần đăng ký để kiểm KHÔNG đăng ký trùng trong một lần nạp (R30-05).
const winListeners = {}, winCapture = {}, winRegLog = [];
globalThis.addEventListener = (t, f, opt) => {
  const cap = opt === true || !!(opt && opt.capture);
  (cap ? winCapture : winListeners)[t] = f; winRegLog.push(t + (cap ? "@bắt" : "@nổi"));
};
const captured = {};   // pointerId -> phần tử đã bắt con trỏ (setPointerCapture thành công); nhả khi pointerup/pointercancel
// localStorage / sessionStorage giả (lsThrow: mô phỏng chế độ riêng tư của Safari — truy cập ném lỗi)
let lsThrow = false, lsFail = null;   // lsFail(k, v) -> true: setItem ném (đầy bộ nhớ — R26-09)
function mkStore() {
  const m = {};
  return { m, getItem: k => { if (lsThrow) { throw new Error("denied"); } return k in m ? m[k] : null; },
           setItem: (k, v) => { if (lsThrow || (lsFail && lsFail(k, v))) { throw new Error("QuotaExceededError"); } m[k] = String(v); },
           removeItem: k => { delete m[k]; } };
}
let ls = mkStore();
Object.defineProperty(globalThis, "localStorage", { get() { return ls; }, configurable: true });
const ss = mkStore();
globalThis.sessionStorage = ss;
let confirmAnswers = [];
const confirms = [];
globalThis.confirm = m => { confirms.push(String(m)); return confirmAnswers.length ? confirmAnswers.shift() : true; };
const timers = [];
globalThis.setTimeout = (f, ms) => { timers.push({ f, ms, live: true }); return timers.length; };
globalThis.clearTimeout = id => { if (timers[id - 1]) { timers[id - 1].live = false; } };
function runTimers() { timers.splice(0).forEach(t => { if (t.live) { t.f(); } }); }
globalThis.ImageData = class { constructor(data, w, h) { this.data = data; this.width = w; this.height = h; } };
const blobs = [];
globalThis.Blob = class { constructor(parts, opt) { this.text = parts.join(""); this.size = this.text.length; this.type = opt && opt.type; blobs.push(this); } };
let urlSeq = 0;
const revoked = [];
globalThis.URL = { createObjectURL: b => { const u = "blob:" + (++urlSeq); urlMap[u] = b; return u; }, revokeObjectURL: u => revoked.push(u) };
const urlMap = {};
// Image giả: onload/onerror do bài test gọi (giữ trong images[]); px/taint lấy từ "ảnh" được đặt theo src.
const images = [];
const imgSrc = {};
globalThis.Image = class {
  constructor() { images.push(this); }
  set src(u) { this._src = u; const d = imgSrc[u] || (urlMap[u] && urlMap[u].img); if (d) { Object.assign(this, d); } }
  get src() { return this._src; }
};
globalThis.FileReader = class {
  readAsText(b) { this.result = b.text; readers.push(this); }
  abort() { this.aborted = true; }
};
const readers = [];

// fetch giả
const calls = [];
let routes = {};
function resp(status, bodyText, isJSON) {
  return { status, ok: status >= 200 && status < 300,
           json: () => isJSON ? Promise.resolve(JSON.parse(bodyText)) : Promise.reject(new Error("not json")),
           text: () => Promise.resolve(bodyText) };
}
globalThis.fetch = (url, opt) => {
  const method = (opt && opt.method) || "GET";
  calls.push({ url, method, headers: (opt && opt.headers) || {}, body: opt && opt.body });
  const h = routes[method + " " + url.split("?")[0]];
  return h ? Promise.resolve(h(opt, url)) : Promise.resolve(resp(404, '{"code":404,"message":"không có"}', true));
};

// ---------- tiện ích ----------
function grid(rows) { return rows.map(r => Uint8Array.from(r.split(""), ch => (ch === "#" ? 1 : 0))); }
function gridStr(g) { return g.map(r => Array.from(r, v => (v ? "#" : ".")).join("")).join("/"); }
// Ảnh RGBA nền trắng; glyph vẽ màu col tại (x, y).
function makeImage(W, H) { const px = new Uint8ClampedArray(W * H * 4); px.fill(255); return { W, H, px }; }
function drawG(im, x, y, rows, col) {
  rows.forEach((r, dy) => r.split("").forEach((ch, dx) => {
    if (ch === "#") { const o = ((y + dy) * im.W + x + dx) * 4; im.px[o] = col[0]; im.px[o + 1] = col[1]; im.px[o + 2] = col[2]; im.px[o + 3] = 255; }
  }));
}
function ev(x, y) { return { clientX: x, clientY: y, pointerId: 1, preventDefault() {} }; }
// Sự kiện con trỏ trên ảnh: gọi bộ nghe của canvas rồi NỔI lên window (như trình duyệt); winFire: sự kiện tới nơi khác
// (nhấc ngoài ảnh khi không bắt được con trỏ) chỉ tới window.
// Thứ tự như trình duyệt: pha bắt ở window -> phần tử đích -> pha nổi ở window; pointerup/pointercancel nhả bắt con trỏ.
function release(t, e) { if ((t === "pointerup" || t === "pointercancel") && e && e.pointerId !== undefined) { delete captured[e.pointerId]; } }
const dispatchLog = [];   // "sự kiện>đích" (đích = id phần tử hoặc "window") — kiểm định tuyến (R31-02)
function dispatch(target, t, e) {
  dispatchLog.push(t + ">" + (target ? target.id : "window"));
  const c = winCapture[t]; if (c) { c(e); }
  const f = target && target.listeners[t]; if (f) { f(e); }
  const g = winListeners[t]; if (g) { g(e); }
  release(t, e);
}
function cvFire(t, e) { dispatch(el("cv"), t, e); }
function winFire(t, e) { dispatch(null, t, e); }
function elFire(id, t, e) { dispatch(el(id), t, e); }
// Sự kiện xảy ra NGOÀI ảnh: con trỏ đã được canvas bắt -> giao cho canvas (rồi nổi lên window); không bắt -> phần tử dưới con trỏ.
function outFire(t, e, id) { dispatch(captured[e.pointerId] === el("cv") ? el("cv") : (id ? el(id) : null), t, e); }
function drain(cb) {
  const loop = GLib.MainLoop.new(null, false);
  GLib.timeout_add(GLib.PRIORITY_DEFAULT, 30, () => { loop.quit(); return false; });
  loop.run();
  cb();
}
function steps(list) {
  let i = 0;
  function next() {
    if (i >= list.length) { print(fails ? "MDPAGE FAIL (" + fails + ")" : "MDPAGE OK"); if (fails) { imports.system.exit(1); } return; }
    const f = list[i++];
    try { f(); } catch (e) { check(false, "bước " + i + " ném: " + e + "\n" + e.stack); }
    drain(next);
  }
  next();
}

// Giá trị mặc định của các ô (value=, checked, disabled, <option selected>) lấy từ CHÍNH HTML của trang — không chép tay.
function applyDefaults() {
  for (const m of html.matchAll(/<(input|button)\b([^>]*)>/g)) {
    const a = m[2], id = /\bid="([^"]+)"/.exec(a);
    if (!id) { continue; }
    const e = el(id[1]), v = /\bvalue="([^"]*)"/.exec(a);
    if (v) { e.value = v[1]; }
    e.checked = /\bchecked\b/.test(a);
    e.disabled = /\bdisabled\b/.test(a);
  }
  for (const m of html.matchAll(/<select id="([^"]+)"[^>]*>([\s\S]*?)<\/select>/g)) {
    const opts = [...m[2].matchAll(/<option value="([^"]*)"( selected)?>/g)];
    if (opts.length) { el(m[1]).value = (opts.find(o => o[2]) || opts[0])[1]; }   // <select> rỗng (tplSel): JS tự điền
  }
  for (const m of html.matchAll(/<option\b([^>]*)>/g)) {          // <option id=… disabled> (mục Thu phóng tuỳ chỉnh)
    const id = /\bid="([^"]+)"/.exec(m[1]);
    if (id) { el(id[1]).disabled = /\bdisabled\b/.test(m[1]); }
  }
}
applyDefaults();
check(el("zoomC").disabled === true, "R29-09: mục Thu phóng tuỳ chỉnh tắt khi chưa có mức");
check(el("tol").value === "101010" && el("zoom").value === "fit" && el("mode").value === "sel" && el("word").value === "?"
      && el("undo").disabled === true && el("gap").value === "1", "đọc mặc định từ HTML");

// ---------- khởi động 1: bộ nhớ trình duyệt có dòng hỏng / trùng ----------
ls.m.moc_md_list = JSON.stringify(["5D0$+$0.0.5$3.3", "ZZ$x$0.0.1$4.2", 7, "F1$L$0.0.5$4.2"]);
ls.m.moc_md_ranges = "000000-101010";
ls.m.moc_md_tol = "zz";
(new Function(src))();
const MD = globalThis.MocMD;
let fx = [];   // dòng fixture cho tests/mdcross.c

steps([
  () => {
    const st = MD.state();
    check(st.list.length === 2 && st.list[0].word === "+" && st.list[1].word === "L", "khôi phục 2 mục hợp lệ: " + st.list.map(x => x.word));
    check(el("listMsg").textContent === "Bỏ 2 mục hỏng trong bộ nhớ trình duyệt" && el("listMsg").className === "err", "báo mục hỏng: " + el("listMsg").textContent);
    check(el("count").textContent === "2" && el("list").children.length === 2, "bảng 2 hàng");
    check(el("tol").value === "101010", "dung sai lưu hỏng -> giữ mặc định: " + el("tol").value);
    check(el("ranges").value === "000000-101010", "khôi phục dải màu");

    // ---- lõi: parse — cùng vector với tests/matrixdict.c ----
    const ok = [
      ["5D0$+$0.0.5$3.3", "5D0$+$0.0.5$3.3"], ["5d0$+$5$3$3", "5D0$+$0.0.5$3.3"], ["5D@0$+$0.0.5$3.3", "5D0$+$0.0.5$3.3"],
      ["5D@1$x$0.0.6$3.3", "5D8$x$0.0.6$3.3"], ["F1$L$0.0.5$4", "F1$L$0.0.5$4.2"], ["F1$a$b$-1.2.5$4.2", "F1$a$b$-1.2.5$4.2"],
      ["  F1$L$0.0.5$4.2 \r\n", "F1$L$0.0.5$4.2"], ["8$i$0.0.1$4.2", "80$i$0.0.1$4.2"],
      ["5D0$q$9.8.7$3.3", "5D0$q$9.8.7$3.3"], ["5D0$q$7$3$3", "5D0$q$0.0.7$3.3"],   // số điểm GHI khác số điểm thật: giữ nguyên
    ];
    // R25-09: dòng chuẩn hoá LỚN NHẤT (512x512 = 65536 hex, chữ 1024 byte, số 9 chữ số) > 64 KiB vẫn nạp lại được (C + JS)
    { const big = "F".repeat(65536) + "$" + "w".repeat(1024) + "$-123456789.-123456789.999999999$512.512";
      check(big.length > 65536 && big.length <= 67584, "dòng lớn nhất nằm giữa 64 KiB và MAXLINE: " + big.length);
      ok.push([big, big]);
      const sh = "F" + "$" + "w".repeat(1024) + "$-123456789.-123456789.999999999$512.512";   // BITS ngắn -> bù 0 tới 65536 hex
      ok.push([sh, "F" + "0".repeat(65535) + sh.slice(1)]); }
    ok.forEach(([l, n]) => { const p = MD.parse(l); check(!p.err && MD.normLine(p) === n, "parse " + JSON.stringify(l) + " -> " + (p.err || MD.normLine(p))); fx.push("N " + l.trim() + "\t" + n); });
    const bad = ["", "   ", "ZZ$x$0.0.1$4.2", "F1$$0.0.5$4.2", "F1$x$0.0$4.2", "F1$x$0.0.5$0.2", "F1$x$0.0.5$4.999",
                 "F1@0000$x$0.0.5$4.2", "F1@2$x$0.0.5$4.2", "F1$x$a.0.5$4.2", "F1$x$0.0.5$4.2.3", "F1$x$0.0.5", "F1$x$0.0.5$4.0",
                 "F1$x$1.2.3.4$4.2", "F1@$x$0.0.5$4.2", "F1$x$0.0.5$1234567890",
                 "F1$" + "a".repeat(1025) + "$0.0.5$4.2", "F1$x$0.0.5$513.1", "F1$x$0.0.5$4.513", "F1" + "$".repeat(1040) + "0.0.5$4.2",
                 "F".repeat(67600) + "$x$0.0.1$1.1",          // > MD_MAX_LINE (67584) -> "dòng quá dài"
                 "F".repeat(65538) + "$x$0.0.1$512.512"];     // dòng <= trần nhưng BITS > 512*512/4 + 1 -> "BITS quá dài"
    bad.push("F1$5$4$2");      // 3 dấu $ + số: KHÔNG phải dạng giản lược (cần >= 4 dấu $)
    // R26-07: độ dài đuôi "@" tính theo BYTE UTF-8 như C (😀 = 4 byte, é = 2 byte)
    bad.push("F@\u{1F600}$x$0.0.1$1.1", "F@éé$x$0.0.1$1.1", "F@é$x$0.0.1$1.1");
    bad.forEach(l => { const p = MD.parse(l); check(!!p.err, "dòng sai phải lỗi: " + JSON.stringify(l.slice(0, 40))); fx.push("B " + p.err + "\t" + l); });
    check(MD.parse("F@\u{1F600}$x$0.0.1$1.1").err === "đuôi @ phải 1..3 bit" && MD.parse("F@éé$x$0.0.1$1.1").err === "đuôi @ phải 1..3 bit"
          && MD.parse("F@é$x$0.0.1$1.1").err === "đuôi @ chỉ gồm 0/1", "R26-07: đuôi @ đo theo byte UTF-8 (như C)");
    check(MD.parse("F1$" + "é".repeat(512) + "$0.0.5$4.2").err === undefined && MD.parse("F1$" + "é".repeat(513) + "$0.0.5$4.2").err === "chữ quá dài",
          "trần chữ tính theo BYTE UTF-8 (512 × 2 byte ok, 513 × 2 lỗi)");
    check(MD.parse("F1$x$0.0.5$512").err === "chiều rộng ngoài 1..512" && MD.parse("FF$x$0.0.8$8").w === 1 && MD.parse("FF$x$0.0.8$8.1").w === 1,
          "rộng suy = số bit / cao (0 -> lỗi)");

    // ---- lõi: bits / makeLine (mã hoá THEO CỘT, bit cao trước) ----
    const plus = grid([".#.", "###", ".#."]);
    check(MD.bits(plus) === "5D0" && MD.ones(plus) === 5, "bits '+' = 5D0: " + MD.bits(plus));
    check(MD.makeLine(plus, "+", "0", "0").line === "5D0$+$0.0.5$3.3", "makeLine '+'");
    const L = grid(["#.", "#.", "#.", "##"]);
    check(MD.bits(L) === "F1" && MD.makeLine(L, "L", "-1", "2").line === "F1$L$-1.2.5$4.2", "makeLine 'L' trái âm: " + MD.makeLine(L, "L", "-1", "2").line);
    check(MD.bits(grid(["#"])) === "8" && MD.bits(grid(["##", "##", "#."])) === "F8", "bù 0 tới bội 4");
    check(MD.makeLine(plus, "", 0, 0).err === "Thiếu chữ" && /xuống dòng/.test(MD.makeLine(plus, "a\nb", 0, 0).err)
          && /số nguyên/.test(MD.makeLine(plus, "x", "1.5", 0).err) && /số nguyên/.test(MD.makeLine(plus, "x", "0", "1234567890").err)
          && /1024/.test(MD.makeLine(plus, "a".repeat(1025), 0, 0).err) && MD.makeLine(null, "x", 0, 0).err === "Chưa có mẫu",
          "makeLine: lỗi chữ rỗng / xuống dòng / trái-phải / quá dài / chưa có mẫu");
    const wide = [new Uint8Array(513)]; wide[0][0] = 1;
    check(/vượt 512/.test(MD.makeLine(wide, "x", 0, 0).err), "mẫu rộng 513 -> lỗi");
    const g512 = [new Uint8Array(512)]; g512[0][511] = 1;
    const l512 = MD.makeLine(g512, "x", 0, 0).line, p512 = MD.parse(l512);
    check(l512 && p512.w === 512 && p512.h === 1 && MD.normLine(p512) === l512, "mẫu 512×1 khứ hồi");
    // khứ hồi ngẫu nhiên: makeLine -> parse -> lưới y hệt
    let seed = 12345;
    const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed; };
    let rtBad = 0;
    for (let t = 0; t < 300; t++) {
      const h = 1 + rnd() % 13, w = 1 + rnd() % 11, gg = [];
      for (let r = 0; r < h; r++) { gg.push(Uint8Array.from({ length: w }, () => rnd() % 3 === 0 ? 1 : 0)); }
      const ln = MD.makeLine(gg, "w" + t, 0, 0).line, p = MD.parse(ln);
      if (p.err || gridStr(p.grid) !== gridStr(gg) || MD.normLine(p) !== ln || MD.normBits(p) !== MD.bits(p.grid)) { rtBad++; }
      if (t < 40) { fx.push("N " + ln + "\t" + ln); }
    }
    check(rtBad === 0, "300 lưới ngẫu nhiên khứ hồi makeLine/parse: lệch " + rtBad);
    // normBits (không giải mã lưới) = bits(lưới) cho mọi dạng: BITS ngắn/dài, đuôi @, cạnh không chia hết 4
    let nbBad = 0;
    for (let t = 0; t < 400; t++) {
      const h = 1 + rnd() % 9, w = 1 + rnd() % 9, nh = rnd() % (Math.ceil(w * h / 4) + 3);
      let hex = ""; for (let k = 0; k < nh; k++) { hex += "0123456789abcdef".charAt(rnd() % 16); }
      const tl = rnd() % 4, tail = tl ? "@" + Array.from({ length: tl }, () => rnd() % 2).join("") : "";
      const p = MD.parse(hex + tail + "$z$0.0.1$" + h + "." + w);
      if (p.err) { continue; }
      if (MD.normBits(p) !== MD.bits(p.grid) || MD.normBits(MD.parseHead(hex + tail + "$z$0.0.1$" + h + "." + w)) !== MD.bits(p.grid)) { nbBad++; }
    }
    check(nbBad === 0, "normBits = bits(lưới) trên 400 dòng ngẫu nhiên: lệch " + nbBad);
    check(MD.normBits(MD.parseHead("8$x$0.0.1$512.512")) === "8" + "0".repeat(65535), "normBits bù 0 nhanh (512×512)");

    // ---- lõi: dải màu / mặt nạ ----
    const pr = MD.parseRanges("# 111111-000000\n000000-101010, ff0000-0a0a0a\n\nxyz\n12345-000000");
    check(pr.ranges.length === 2 && pr.ranges[1].text === "FF0000-0A0A0A" && pr.bad.join("|") === "xyz|12345-000000", "parseRanges: # tắt, dấu phẩy, chữ thường, sai");
    const px = new Uint8ClampedArray([16, 16, 16, 255, 17, 0, 0, 255, 0, 0, 0, 0, 245, 10, 10, 255, 255, 0, 11, 255]);
    const mk = MD.mask(px, 5, 1, pr.ranges);
    check(Array.from(mk).join("") === "10010", "mặt nạ: biên dung sai đúng = khớp, vượt 1 = không, trong suốt = không: " + Array.from(mk).join(""));
    check(Array.from(MD.mask(px, 5, 1, [])).join("") === "00000", "không có dải màu -> không điểm nào");

    // ---- lõi: cắt sát / tách / nền ----
    const g1 = grid(["......", "..#.#.", "..###.", "......"]);
    const t1 = MD.trim(g1, 1);
    check(t1 && t1.r0 === 1 && t1.c0 === 2 && gridStr(t1.grid) === "#.#/###", "trim nền đen");
    const gw = grid(["######", "##.#.#", "##...#", "######"]);
    const tw = MD.trim(gw, 0);
    check(tw && tw.r0 === 1 && tw.c0 === 2 && gridStr(tw.grid) === ".#./...", "trim nền trắng (nội dung = 0): " + (tw && gridStr(tw.grid)));
    check(MD.trim(grid(["...", "..."]), 1) === null, "trim vùng không có nội dung -> null");
    // cột: 0..2 "#.#" (cột 1 trống), 3-4 trống, 5..7 "#.#/#.#/###" (cột 6 có điểm ở hàng 2), 8-10 trống, 11 "#/#/."
    const g2 = grid(["#.#..#.#...#", "#.#..#.#...#", "#.#..###...."]);
    const s1 = MD.split(g2, 1, 1), s2 = MD.split(g2, 2, 1), s3 = MD.split(g2, 3, 1);
    check(s1.map(p => p.c0).join(",") === "0,2,5,11", "tách khe 1: " + s1.map(p => p.c0));
    check(s2.map(p => p.c0).join(",") === "0,5,11" && gridStr(s2[0].grid) === "#.#/#.#/#.#" && gridStr(s2[1].grid) === "#.#/#.#/###"
          && s2[2].r0 === 0 && gridStr(s2[2].grid) === "#/#", "tách khe 2 (khe 1 cột trong ký tự giữ nguyên; cắt sát hàng): " + s2.map(p => p.c0));
    check(s3.map(p => p.c0).join(",") === "0,11" && gridStr(s3[0].grid) === "#.#..#.#/#.#..#.#/#.#..###", "tách khe 3: " + s3.map(p => p.c0));
    check(MD.split(grid(["...", "..."]), 1, 1).length === 0, "tách vùng trống -> 0");
    const sW = MD.split(grid(["#####", "#.###", "###.#", "#####"]), 1, 0);
    check(sW.length === 2 && sW[0].c0 === 1 && sW[0].r0 === 1 && sW[1].c0 === 3 && sW[1].r0 === 2, "tách nền trắng");
    // tự nhận nền: >= 85 % viền khớp màu -> trắng
    const e20 = grid(["#####", "#...#", "#...#", "#####"]);           // viền 14/14
    check(MD.edgeWhite(e20) === true && MD.content(e20, "auto") === 0 && MD.content(e20, "black") === 1 && MD.content(g1, "auto") === 1
          && MD.content(g1, "white") === 0, "edgeWhite/content");
    const e85 = grid(["#######", "#.....#", "#.....#", ".......", "#######"]);   // viền 16, khớp 14 -> 87,5 %
    const e80 = grid(["#####", "#...#", "....#", ".....", "#####"]);               // viền 16, khớp 13 -> 81 %
    check(MD.edgeWhite(e85) === true && MD.edgeWhite(e80) === false && MD.edgeWhite(grid(["##", "##"])) === false, "ngưỡng 85 % + vùng < 3");

    // ---- lõi: xoay ----
    const im = { w: 3, h: 2, px: new Uint8ClampedArray(24) };
    for (let i = 0; i < 6; i++) { im.px[i * 4] = i; im.px[i * 4 + 3] = 255; }
    const cw = MD.rotatePx(im, true), ccw = MD.rotatePx(im, false);
    const reds = o => Array.from({ length: o.w * o.h }, (_, i) => o.px[i * 4]).join("");
    check(cw.w === 2 && cw.h === 3 && reds(cw) === "304152", "xoay phải: " + reds(cw));
    check(ccw.w === 2 && ccw.h === 3 && reds(ccw) === "251403", "xoay trái: " + reds(ccw));
    check(reds(MD.rotatePx(cw, false)) === "012345", "xoay phải rồi trái = ảnh gốc");
  },

  // ---------- giao diện: ảnh + dải màu + chọn vùng ----------
  () => {
    globalThis.IMG = makeImage(40, 16);
    const A = [".###.", "#...#", "#####", "#...#", "#...#"], B = ["###.", "#..#", "###.", "#..#", "###."];
    const C = ["##.##", "#...#", "##.##"];              // khe 1 cột ở giữa (hàng 1 rỗng giữa nhưng cột 2 có điểm ở hàng 0? không)
    drawG(IMG, 2, 3, A, [0, 0, 0]);
    drawG(IMG, 10, 4, B, [8, 8, 8]);
    drawG(IMG, 17, 6, C, [0, 0, 0]);
    drawG(IMG, 26, 5, ["###", "###", "###"], [255, 0, 0]);   // đỏ: không thuộc dải màu đen
    globalThis.EXP = [["A", 2, 3, A], ["B", 10, 4, B], ["C", 17, 6, C]];
    el("view").clientWidth = 400;
    MD.setImage(IMG.W, IMG.H, IMG.px);
    const st = MD.state();
    check(st.img.w === 40 && el("imgMsg").textContent === "Ảnh 40×16" && el("cv").width === 40 && el("cv").height === 16, "setImage: kích thước");
    check(el("cv").style.width === "400px" && el("cv").style.height === "160px", "vừa khung: 400/40 = 10×: " + el("cv").style.width);
    check(st.msk && st.msk[3 * 40 + 3] === 1 && st.msk[4 * 40 + 10] === 1 && st.msk[5 * 40 + 26] === 0 && st.msk[0] === 0, "mặt nạ: đen/xám khớp, đỏ/trắng không");
    // chọn vùng bằng con trỏ: khung hiển thị 400×160 (×10)
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    cvFire("pointerdown", ev(100 + 2 * 10 + 5, 50 + 3 * 10 + 5));
    cvFire("pointermove", ev(100 + 6 * 10 + 5, 50 + 7 * 10 + 5));
    check(MD.state().sel && MD.state().sel.w === 5 && el("sel").style.width === "50px", "kéo: khung chọn theo con trỏ");
    cvFire("pointerup", ev(100 + 6 * 10 + 5, 50 + 7 * 10 + 5));
    const s2 = MD.state();
    check(s2.sel.x === 2 && s2.sel.y === 3 && s2.sel.w === 5 && s2.sel.h === 5 && el("sx").value === 2 && el("sw").value === 5, "chọn vùng (2,3) 5×5");
    check(gridStr(s2.grid) === A.join("/"), "lưới = chữ A: " + gridStr(s2.grid));
    el("word").value = "A";
    el("word").listeners.input();
    check(el("line").value === MD.makeLine(s2.grid, "A", 0, 0).line && el("dims").textContent === "5×5 · 14 điểm", "dòng + cỡ: " + el("line").value + " " + el("dims").textContent);
    check(el("pix").textContent === "6, 7 = 000000 (khớp màu)", "điểm dưới con trỏ: " + el("pix").textContent);
    // kéo ngược (phải-dưới -> trái-trên) vẫn ra cùng vùng; ngoài ảnh bị kẹp
    cvFire("pointerdown", ev(100 + 6 * 10, 50 + 7 * 10));
    cvFire("pointerup", ev(0, 0));
    check(MD.state().sel.x === 0 && MD.state().sel.y === 0 && MD.state().sel.w === 7 && MD.state().sel.h === 8, "kéo ngược + kẹp mép: " + JSON.stringify(MD.state().sel));
    // chế độ cuộn: không chọn
    el("mode").value = "pan"; el("mode").listeners.change();
    check(el("cv").style.touchAction === "auto", "chế độ cuộn: touch-action auto");
    cvFire("pointerdown", ev(110, 60)); cvFire("pointerup", ev(300, 150));
    check(MD.state().sel.w === 7, "chế độ cuộn không đổi vùng chọn");
    el("mode").value = "sel"; el("mode").listeners.change();
    check(el("cv").style.touchAction === "none", "chế độ chọn: touch-action none");
  },
  () => {
    // cắt sát: vùng rộng quanh A -> co về (2,3) 5×5; đặt vùng tay sai
    el("sx").value = "0"; el("sy").value = "0"; el("sw").value = "9"; el("sh").value = "10";
    el("selApply").click();
    el("bg").value = "auto";
    el("fit").click();
    const s = MD.state().sel;
    check(s.x === 2 && s.y === 3 && s.w === 5 && s.h === 5 && el("selMsg").textContent === "Đã cắt sát (nền đen)", "cắt sát: " + JSON.stringify(s) + " " + el("selMsg").textContent);
    el("sx").value = "38"; el("sw").value = "5"; el("selApply").click();
    check(el("selMsg").className === "err" && /ngoài ảnh/.test(el("selMsg").textContent) && MD.state().sel.x === 2, "vùng ngoài ảnh -> lỗi, giữ vùng cũ");
    el("sx").value = "1.5"; el("sw").value = "2"; el("selApply").click();
    check(el("selMsg").className === "err" && MD.state().sel.x === 2, "toạ độ không nguyên -> lỗi");
    el("sx").value = "30"; el("sy").value = "0"; el("sw").value = "5"; el("sh").value = "3"; el("selApply").click();
    el("fit").click();
    check(el("selMsg").textContent === "Vùng chọn không có điểm chữ" && el("selMsg").className === "err", "cắt sát vùng trống -> lỗi");
    // thêm mục A
    el("sx").value = "2"; el("sy").value = "3"; el("sw").value = "5"; el("sh").value = "5"; el("selApply").click();
    el("word").value = "A"; el("add").click();
    const st = MD.state();
    check(st.list.length === 3 && st.list[2].word === "A" && st.cur === 2 && el("glyphMsg").textContent === "Đã thêm mục 3"
          && el("add").textContent === "Cập nhật mục 3", "thêm mục A: " + el("glyphMsg").textContent);
    check(JSON.parse(ls.m.moc_md_list).length === 3 && JSON.parse(ls.m.moc_md_list)[2] === el("line").value, "lưu danh sách vào localStorage");
    // R26-04: thêm lại bản ghi GIỐNG HỆT -> từ chối; cùng hình khác chữ -> mục RIÊNG + cảnh báo (không gộp mục cũ)
    el("newItem").click();
    el("word").value = "A"; el("add").click();
    check(MD.state().list.length === 3 && el("glyphMsg").textContent === "Giống hệt mục 3 — không thêm" && el("glyphMsg").className === "err", "giống hệt -> không thêm");
    el("word").value = "Ā"; el("add").click();
    check(MD.state().list.length === 4 && MD.state().list[3].word === "Ā" && MD.state().list[2].word === "A" && el("glyphMsg").className === "warn"
          && /^Đã thêm mục 4 — cùng hình với mục 3 \("A"\)/.test(el("glyphMsg").textContent), "cùng hình khác chữ -> mục riêng + cảnh báo: " + el("glyphMsg").textContent);
    // sửa mục 4 thành GIỐNG HỆT mục 3 -> từ chối (trước: hai bản trùng, mở lại trang thì mục sau biến mất)
    el("word").value = "A"; el("add").click();
    check(MD.state().list[3].word === "Ā" && el("glyphMsg").textContent === "Giống hệt mục 3 — không cập nhật", "sửa thành giống hệt mục khác -> từ chối");
    MD.listMenu(3).filter(m => m && m.label === "Xoá")[0].run();
    check(MD.state().list.length === 3 && MD.state().cur === -1, "xoá mục cùng hình vừa thêm");
  },
  () => {
    // tách ký tự cả ảnh (nền tự nhận = đen), khe 2 -> A, B, C (khe 1 cột trong C giữ nguyên), bỏ ô đỏ
    el("sx").value = "0"; el("sy").value = "0"; el("sw").value = "40"; el("sh").value = "16"; el("selApply").click();
    el("gap").value = "2";
    el("split").click();
    const st = MD.state();
    check(st.list.length === 5 && el("selMsg").textContent === "Đã thêm 2 mẫu chữ \"?\", bỏ 1 mẫu đã có — chọn từng mục để đặt chữ",
          "tách: thêm B, C (A đã có): " + el("selMsg").textContent);
    check(gridStr(MD.gridOf(st.list[3])) === EXP[1][3].join("/") && gridStr(MD.gridOf(st.list[4])) === EXP[2][3].join("/") && !("grid" in st.list[3]), "mẫu tách = B, C (mục không giữ lưới)");
    el("split").click();
    check(MD.state().list.length === 5 && /bỏ 3 mẫu đã có/.test(el("selMsg").textContent), "tách lại: bỏ trùng");
    // đặt chữ cho B, C qua chọn mục
    el("list").children[3].listeners.click();
    check(MD.state().cur === 3 && el("word").value === "?" && el("list").children[3].className === "on", "chọn mục 4");
    el("word").value = "B"; el("add").click();
    el("list").children[4].listeners.click();
    el("word").value = "C"; el("add").click();
    el("list").children[2].listeners.click();
    el("word").value = "A"; el("add").click();
    const l = MD.state().list;
    check(l[2].word === "A" && l[3].word === "B" && l[4].word === "C", "đặt chữ A/B/C: " + l.map(x => x.word));
    // fixture: ảnh nhị phân + dòng + vị trí mong đợi
    const m = MD.state().msk;
    fx.push("I " + IMG.W + " " + IMG.H);
    for (let y = 0; y < IMG.H; y++) { fx.push("R " + Array.from(m.slice(y * IMG.W, (y + 1) * IMG.W)).join("")); }
    EXP.forEach(([w, x, y], k) => fx.push("G " + l[2 + k].line + "\t" + w + "\t" + x + "\t" + y));
  },
  () => {
    // đảo điểm bằng chạm vào lưới xem trước (mục C đang chọn -> chọn lại A)
    el("list").children[2].listeners.click();
    const before = el("line").value;
    el("bitCv").rect = { left: 0, top: 0, width: 5 * 20, height: 5 * 20 };
    el("bitCv").listeners.click({ clientX: 5, clientY: 5 });           // ô (0,0): . -> #
    check(gridStr(MD.state().grid).slice(0, 5) === "####." && el("line").value !== before && el("dims").textContent === "5×5 · 15 điểm", "đảo ô (0,0)");
    el("bitCv").listeners.click({ clientX: 500, clientY: 5 });         // ngoài lưới (bên phải): bỏ qua
    el("bitCv").listeners.click({ clientX: 5, clientY: 500 });         // ngoài lưới (bên dưới): bỏ qua
    check(el("dims").textContent === "5×5 · 15 điểm", "chạm ngoài lưới không đổi");
    el("add").click();
    check(MD.state().list[2].line === el("line").value && /^FD29478\$A\$0\.0\.15\$5\.5$/.test(MD.state().list[2].line), "cập nhật mục A sau đảo điểm: " + MD.state().list[2].line);
    // chọn vùng mới khi đang sửa một mục -> bỏ chọn mục (không ghi đè mục cũ bằng mẫu mới)
    el("sx").value = "10"; el("sy").value = "4"; el("sw").value = "4"; el("sh").value = "5"; el("selApply").click();
    check(MD.state().cur === -1 && el("add").textContent === "Thêm vào danh sách" && el("list").children[2].className !== "on", "vùng mới -> bỏ chọn mục");
    el("list").children[2].listeners.click();
    // xoá mục 1 khi đang chọn mục 3 -> chỉ số đang chọn lùi 1
    MD.listMenu(0).filter(m => m && m.label === "Xoá")[0].run();
    check(MD.state().list.length === 4 && MD.state().cur === 1 && el("add").textContent === "Cập nhật mục 2", "xoá mục trước mục đang chọn");
    MD.listMenu(1).filter(m => m && m.label === "Xoá")[0].run();
    check(MD.state().cur === -1 && el("add").textContent === "Thêm vào danh sách", "xoá chính mục đang chọn -> bỏ chọn");
    // chữ chứa HTML: hiện nguyên văn (textContent), không innerHTML
    el("sx").value = "26"; el("sy").value = "5"; el("sw").value = "3"; el("sh").value = "3"; el("selApply").click();
    el("word").value = "<img src=x onerror=alert(1)>"; el("add").click();
    const rows = el("list").children;
    check(rows[rows.length - 1].children[2].textContent === "<img src=x onerror=alert(1)>", "chữ HTML hiện nguyên văn");
    check(!/innerHTML/.test(src), "mã trang không dùng innerHTML");
    el("word").value = ""; el("word").listeners.input();
    check(el("glyphMsg").textContent === "Thiếu chữ" && el("glyphMsg").className === "err" && el("line").value === "", "chữ rỗng -> lỗi, không có dòng");
    el("add").click();
    check(MD.state().list.length === 4, "chữ rỗng không thêm");
    el("word").value = "x"; el("left").value = "a"; el("word").listeners.input();
    check(/số nguyên/.test(el("glyphMsg").textContent), "trái không phải số -> lỗi");
    el("left").value = "0"; el("word").listeners.input();
  },
  () => {
    // dải màu: lấy màu (chế độ pick) + trùng + dung sai sai + hoàn tác
    el("mode").value = "pick"; el("mode").listeners.change();
    const n0 = MD.state().msk.reduce((a, v) => a + v, 0);
    cvFire("pointerdown", ev(100 + 27 * 10, 50 + 6 * 10));      // ô đỏ (27,6)
    cvFire("pointerup", ev(100 + 27 * 10, 50 + 6 * 10));
    check(el("ranges").value === "000000-101010\nFF0000-101010", "lấy màu đỏ: " + JSON.stringify(el("ranges").value));
    check(MD.state().msk[6 * 40 + 27] === 1 && MD.state().msk.reduce((a, v) => a + v, 0) === n0 + 9 && !el("undo").disabled, "mặt nạ thêm 9 điểm đỏ");
    cvFire("pointerdown", ev(100 + 26 * 10, 50 + 5 * 10)); cvFire("pointerup", ev(100 + 26 * 10, 50 + 5 * 10));
    check(el("rangeMsg").textContent === "Đã có FF0000-101010" && el("ranges").value.split("\n").length === 2, "lấy màu trùng");
    el("tol").value = "12"; cvFire("pointerdown", ev(105, 55)); cvFire("pointerup", ev(105, 55));
    check(el("rangeMsg").className === "err" && /6 chữ số hex/.test(el("rangeMsg").textContent), "dung sai sai -> lỗi");
    el("tol").value = "101010";
    el("undo").click();
    check(el("ranges").value === "000000-101010" && MD.state().msk[6 * 40 + 27] === 0 && el("undo").disabled, "hoàn tác màu");
    // gõ dải màu: chờ hẹn giờ rồi mới tính
    el("ranges").value = "000000-101010\nqq";
    el("ranges").listeners.input();
    check(el("rangeMsg").textContent !== "Sai định dạng (bỏ qua): qq", "chưa tính trước hẹn giờ");
    runTimers();
    check(el("rangeMsg").textContent === "Sai định dạng (bỏ qua): qq" && el("rangeMsg").className === "err" && ls.m.moc_md_ranges === "000000-101010\nqq", "dải sai báo lỗi + lưu");
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
    el("mode").value = "sel"; el("mode").listeners.change();
    // xem nhị phân
    el("bin").checked = true; el("bin").listeners.change();
    const put = el("cv").ctxLog.filter(x => x[0] === "put").pop();
    check(put && put[1] === 40 && put[3][(3 * 40 + 3) * 4] === 255 && put[3][0] === 0 && put[3][3] === 255, "xem nhị phân: khớp = trắng, còn lại đen");
    el("bin").checked = false; el("bin").listeners.change();
    check(el("cv").ctxLog.filter(x => x[0] === "put").pop()[3] === IMG.px, "tắt nhị phân: vẽ ảnh gốc");
    // vùng 513 rộng -> lỗi dòng
    MD.setImage(600, 2, (function () { const p = new Uint8ClampedArray(600 * 2 * 4); for (let i = 3; i < p.length; i += 4) { p[i] = 255; } return p; })());
    check(MD.state().sel === null && MD.state().grid === null && MD.state().cur === -1, "ảnh mới: xoá vùng/mẫu");
    el("sx").value = "0"; el("sy").value = "0"; el("sw").value = "513"; el("sh").value = "2"; el("selApply").click();
    check(/vượt 512/.test(el("glyphMsg").textContent) && el("line").value === "", "vùng 513 -> lỗi");
    // R26-05: không vẽ xem trước mẫu > 512 (trước: canvas 1027×5 với 513×2, tới 8193² với 4096²); chạm lưới bị bỏ qua
    check(el("bitCv").width === 1 && el("bitCv").height === 1 && /không vẽ xem trước/.test(el("dims").textContent), "mẫu > 512: không vẽ xem trước: " + el("bitCv").width);
    const ones0 = MD.ones(MD.state().grid);
    el("bitCv").listeners.click({ clientX: 0, clientY: 0 });
    check(MD.ones(MD.state().grid) === ones0, "chạm lưới mẫu > 512: bỏ qua");
    el("split").click();
    check(/bỏ 1 mẫu vượt 512/.test(el("selMsg").textContent), "tách: mẫu vượt 512 bị bỏ: " + el("selMsg").textContent);
    el("sw").value = "512"; el("selApply").click();
    check(el("bitCv").width === 1025 && el("bitCv").height === 5 && !/không vẽ/.test(el("dims").textContent), "mẫu 512×2: vẽ (ô 2 điểm): " + el("bitCv").width);
    MD.setImage(IMG.W, IMG.H, IMG.px);
  },
  () => {
    // nhập: một dòng sai -> không nhập gì; thành công: thêm + cập nhật; CRLF/dòng trống
    const n = MD.state().list.length;
    el("imp").value = "5D0$+$0.0.5$3.3\n\nXX$y$0.0.1$4.2\n";
    el("impBtn").click();
    check(el("impMsg").textContent === "Dòng 3: BITS không phải hex — chưa nhập gì" && MD.state().list.length === n && el("imp").value !== "", "nhập: dòng 3 sai -> không gì");
    // R26-03: mọi bản ghi khác nhau đều GIỮ — Lmới cùng hình với L có sẵn, x cùng hình với "cộng" vừa nhập: thêm riêng
    el("imp").value = "5D0$cộng$0.0.5$3.3\r\n  \r\nF22F$相$0.0.10$4.4\r\n F1$Lmới$5$4$2 \r\n5D@0$x$5$3$3";
    el("impBtn").click();
    const l = MD.state().list;
    check(el("impMsg").textContent === "Đã nhập: thêm 4, 2 mẫu cùng hình với mẫu khác chữ (giữ cả hai)" && el("impMsg").className === "warn"
          && l.length === n + 4 && el("imp").value === "", "nhập: thêm 4, báo 2 cùng hình: " + el("impMsg").textContent);
    check(l.some(x => x.word === "相" && x.line === "F22F$相$0.0.10$4.4") && l.some(x => x.word === "x" && x.line === "5D@0$x$5$3$3")
          && l[0].word === "L" && l.some(x => x.word === "Lmới" && x.line === "F1$Lmới$5$4$2") && l.some(x => x.word === "cộng"),
          "giữ mục cũ + thêm mục cùng hình + giữ nguyên văn dòng nhập (đã cắt khoảng trắng)");
    // I/l cùng hình 1×1 (ví dụ của Codex) -> cả hai vào danh sách; nhập lại y hệt -> bỏ dòng giống hệt; trùng TRONG lần nhập -> 1
    el("imp").value = "8$I$0.0.1$1.1\n8$l$0.0.1$1.1\n8$l$0.0.1$1.1\n8$l$1$1$1"; el("impBtn").click();   // dạng giản lược = cùng bản ghi
    check(el("impMsg").textContent === "Đã nhập: thêm 2, bỏ 2 dòng giống hệt, 1 mẫu cùng hình với mẫu khác chữ (giữ cả hai)"
          && MD.state().list.filter(x => x.key === "1.1:8").map(x => x.word).join() === "I,l", "I/l giữ cả hai; trùng trong lần nhập bỏ: " + el("impMsg").textContent);
    el("imp").value = "8$I$0.0.1$1.1\n F22F$相$0.0.10$4.4"; el("impBtn").click();
    check(el("impMsg").textContent === "Đã nhập: thêm 0, bỏ 2 dòng giống hệt" && MD.state().list.length === n + 6, "nhập lại y hệt: không thêm");
    el("imp").value = "  \n\t";
    el("impBtn").click();
    check(el("impMsg").textContent === "Không có dòng nào", "nhập rỗng");
    // nhập từ tệp
    el("impFile").files = [new Blob(["F1$L2$0.0.5$4.3\n"])];
    el("impFile").listeners.change();
    check(el("impMsg").textContent === "Đang đọc tệp…", "đang đọc tệp");
    readers.pop().onload();
    check(MD.state().list.some(x => x.word === "L2") && el("impFile").value === "", "nhập từ tệp");
    // R26-08: chọn tệp B khi tệp A chưa đọc xong -> A bị huỷ; A về muộn bị bỏ (không đụng danh sách / ô chọn tệp của B)
    const nA = MD.state().list.length;
    el("impFile").files = [new Blob(["F1$từA$0.0.5$4.3\n"])]; el("impFile").listeners.change();
    const rA = readers.pop();
    el("impFile").files = [new Blob(["F1$từB$0.0.5$4.3\n"])]; el("impFile").value = "B.txt"; el("impFile").listeners.change();
    const rB = readers.pop();
    rA.onload();
    check(rA.aborted === true && MD.state().list.length === nA && el("impFile").value === "B.txt", "tệp A về muộn: bỏ, đã huỷ đọc");
    rB.onload();
    check(MD.state().list.length === nA + 1 && MD.state().list.some(x => x.word === "từB") && !MD.state().list.some(x => x.word === "từA") && el("impFile").value === "",
          "tệp B nhập bình thường");
    // nhập từ ô dán khi đang đọc tệp -> huỷ lần đọc tệp
    el("impFile").files = [new Blob(["F1$từC$0.0.5$4.3\n"])]; el("impFile").listeners.change();
    const rC = readers.pop();
    el("imp").value = "F1$dán$0.0.5$4.3"; el("impBtn").click();
    rC.onload();
    check(rC.aborted === true && MD.state().list.some(x => x.word === "dán") && !MD.state().list.some(x => x.word === "từC"), "nhập ô dán huỷ lần đọc tệp đang chờ");
    // tệp quá lớn: từ chối TRƯỚC khi đọc
    const nR = readers.length;
    el("impFile").files = [Object.assign(new Blob(["x"]), { size: 67108865 })]; el("impFile").listeners.change();
    check(readers.length === nR && el("impMsg").textContent === "Tệp quá lớn (> 64 MiB) — chưa nhập gì", "tệp > 64 MiB: không đọc");
  },
  () => {
    // xuất: tải tệp + sao chép (không có clipboard an toàn -> execCommand)
    el("dl").click();
    const b = blobs[blobs.length - 1], a = created.filter(e => e.tagName === "A").pop();
    const want = MD.state().list.map(x => x.line).join("\n") + "\n";
    check(b.text === want && /^text\/plain/.test(b.type) && /^matrix_dict_\d{4}-\d\d-\d\d_\d\d-\d\d-\d\d\.txt$/.test(a.download), "tải .txt: nội dung + tên: " + a.download);
    el("copyAll").click();
    check(execCalls.pop() === "copy" && el("listMsg").textContent === "Đã sao chép", "sao chép tất cả (execCommand)");
    execResult = false;
    el("list").children[0].listeners.click();
    check(el("line").value !== "", "chọn mục -> có dòng để sao chép");
    el("copyLine").click();
    check(el("glyphMsg").className === "err" && /thủ công/.test(el("glyphMsg").textContent), "sao chép bị chặn -> báo");
    execResult = true;
    // lưu vào máy: chưa đăng nhập / viewer
    calls.length = 0;
    el("save").click();
    check(/Chưa đăng nhập/.test(el("listMsg").textContent) && calls.length === 0, "lưu khi chưa đăng nhập");
    ss.m.moc_token = "TK"; ss.m.moc_role = "viewer";
    el("save").click();
    check(el("listMsg").textContent === "Cần quyền admin để lưu" && calls.length === 0, "viewer không lưu");
    ss.m.moc_role = "admin";
    el("savePath").value = "/etc/x"; el("save").click();
    check(el("listMsg").textContent === "Đường dẫn lưu không hợp lệ" && calls.length === 0, "đường dẫn tuyệt đối -> lỗi");
    el("savePath").value = "res/"; el("save").click();
    check(el("listMsg").textContent === "Đường dẫn lưu không hợp lệ", "thiếu tên tệp -> lỗi");
    // R26-10: sessionStorage bị chặn -> báo rõ, không gửi gì (trước: ném lỗi không bắt)
    el("savePath").value = "res/dict.txt";
    lsThrow = true; el("save").click(); lsThrow = false;
    check(/sessionStorage/.test(el("listMsg").textContent) && el("listMsg").className === "err" && calls.length === 0 && el("save").disabled === false,
          "sessionStorage bị chặn -> báo, không gửi: " + el("listMsg").textContent);
    // R26-01: MỘT PUT kèm "If-None-Match: *" — máy chủ chỉ tạo mới (không còn dựa vào liệt kê thư mục)
    routes = { "PUT /api/file": opt => resp(opt.headers["If-None-Match"] === "*" ? 204 : 500, "", false) };
    el("save").click();
    el("save").click();                 // bấm hai lần khi đang lưu: một yêu cầu
    check(el("save").disabled === true && el("listMsg").textContent === "Đang lưu…", "đang lưu: khoá nút");
  },
  () => {
    const p = calls.filter(c => c.method === "PUT");
    check(!calls.some(c => c.method === "GET"), "không liệt kê thư mục đích (R26-01)");
    check(p.length === 1 && p[0].url === "/api/file?path=res%2Fdict.txt" && p[0].headers.Authorization === "Bearer TK" && p[0].headers["If-None-Match"] === "*"
          && p[0].body === MD.state().list.map(x => x.line).join("\n") + "\n" && /^text\/plain/.test(p[0].headers["Content-Type"]), "PUT tạo-mới đúng đường dẫn/token/nội dung");
    check(el("listMsg").textContent === "Đã lưu " + MD.state().list.length + " mẫu vào res/dict.txt" && el("save").disabled === false, "lưu xong: " + el("listMsg").textContent);
    // đích đã có -> máy chủ 412 -> hỏi; Huỷ -> không ghi lần hai
    calls.length = 0;
    routes = { "PUT /api/file": opt => opt.headers["If-None-Match"] === "*"
      ? resp(412, '{"code":412,"message":"/api/file: operation failed: PUT file exists \\"res/dict.txt\\""}', true) : resp(204, "", false) };
    confirmAnswers = [false];
    el("save").click();
  },
  () => {
    check(confirms.pop() === "Ghi đè res/dict.txt trên máy?" && el("listMsg").textContent === "Đã huỷ" && calls.filter(c => c.method === "PUT").length === 1,
          "tệp có sẵn (412) + Huỷ -> không ghi");
    calls.length = 0;
    confirmAnswers = [true];
    el("save").click();
  },
  () => {
    const p = calls.filter(c => c.method === "PUT");
    check(p.length === 2 && p[0].headers["If-None-Match"] === "*" && !("If-None-Match" in p[1].headers) && p[1].body === p[0].body
          && p[1].headers.Authorization === "Bearer TK" && /^Đã lưu/.test(el("listMsg").textContent), "đồng ý ghi đè -> PUT lần hai KHÔNG kèm If-None-Match");
    // 412 cả ở lần ghi đè (máy chủ lạ): báo lỗi, không hỏi/lặp lại
    calls.length = 0;
    routes = { "PUT /api/file": () => resp(412, '{"code":412,"message":"x file exists"}', true) };
    confirmAnswers = [true, true, true];
    el("save").click();
  },
  () => {
    check(calls.filter(c => c.method === "PUT").length === 2 && el("listMsg").textContent === "Lưu lỗi: x file exists" && confirmAnswers.length === 2,
          "412 ở lần ghi đè -> báo lỗi, không lặp: " + el("listMsg").textContent);
    confirmAnswers = [];
    routes = { "PUT /api/file": () => resp(404, '{"code":404,"message":"/api/file: operation failed: PUT path is directory \\"res/x\\""}', true) };
    el("savePath").value = "res/x"; el("save").click();
  },
  () => {
    check(el("listMsg").textContent === "res/x là thư mục" && el("listMsg").className === "err", "đích là thư mục -> lỗi");
    routes = { "PUT /api/file": () => resp(404, '{"code":404,"message":"/api/file: operation failed: PUT path is symlink \\"lk\\""}', true) };
    el("savePath").value = "lk"; el("save").click();
  },
  () => {
    check(/^lk là liên kết/.test(el("listMsg").textContent) && el("listMsg").className === "err", "đích là symlink -> lỗi rõ: " + el("listMsg").textContent);
    routes = { "PUT /api/file": () => resp(403, '{"code":403,"message":"cấm"}', true) };
    el("savePath").value = "dict.txt"; el("save").click();
  },
  () => {
    check(calls.filter(c => c.method === "PUT").pop().url === "/api/file?path=dict.txt" && el("listMsg").textContent === "Cần quyền admin để lưu", "lưu ở gốc + 403: " + el("listMsg").textContent);
    routes = { "PUT /api/file": () => resp(404, '{"code":404,"message":"PUT invalid path"}', true) };
    el("save").click();
  },
  () => {
    check(el("listMsg").textContent === "Lưu lỗi: PUT invalid path", "lỗi máy chủ -> message: " + el("listMsg").textContent);
    routes = { "PUT /api/file": () => resp(500, "không phải json", false) };
    el("save").click();
  },
  () => {
    check(el("listMsg").textContent === "Lưu lỗi (500)", "lỗi không JSON -> mã: " + el("listMsg").textContent);
    routes = { "PUT /api/file": opt => opt.headers["If-None-Match"] === "*" ? resp(412, "{}", true) : resp(401, "", false) };
    confirmAnswers = [true];
    el("save").click();
  },
  () => {
    check(/hết hạn/.test(el("listMsg").textContent), "401 sau khi đồng ý ghi đè -> phiên hết hạn");
    routes = {};
    globalThis.fetch0 = globalThis.fetch;
    globalThis.fetch = () => Promise.reject(new Error("net"));
    el("save").click();
  },
  () => {
    check(el("listMsg").textContent === "Lỗi mạng" && el("save").disabled === false, "lỗi mạng -> báo, mở lại nút");
    globalThis.fetch = globalThis.fetch0;
    // xoá hết: Huỷ / Đồng ý
    confirmAnswers = [false];
    el("clear").click();
    check(MD.state().list.length > 0, "xoá hết + Huỷ: giữ");
    confirmAnswers = [true];
    el("clear").click();
    check(MD.state().list.length === 0 && el("count").textContent === "0" && ls.m.moc_md_list === "[]", "xoá hết");
    el("save").click();
    check(el("listMsg").textContent === "Danh sách rỗng", "lưu danh sách rỗng -> lỗi");
  },
  () => {
    // tải ảnh: tệp (blob) / URL (CORS) / sai giao thức / quá lớn / ảnh tải sau bị bỏ (loadSeq)
    const small = makeImage(4, 3);
    el("file").files = [Object.assign(new Blob(["x"]), { img: { naturalWidth: 4, naturalHeight: 3, px: small.px } })];
    el("file").listeners.change();
    const im1 = images[images.length - 1];
    check(im1.crossOrigin === undefined && /^blob:/.test(im1.src) && el("imgMsg").textContent === "Đang tải ảnh…", "tệp: blob, không crossOrigin");
    el("url").value = "ftp://x/y.png"; el("urlBtn").click();
    check(/http:\/\//.test(el("imgMsg").textContent) && el("imgMsg").className === "err", "URL sai giao thức");
    imgSrc["http://10.0.0.9:46952/snapshot?ext=png"] = { naturalWidth: 2, naturalHeight: 2, px: makeImage(2, 2).px };
    el("url").value = " http://10.0.0.9:46952/snapshot?ext=png "; el("urlBtn").click();
    const im2 = images[images.length - 1];
    check(im2.crossOrigin === "anonymous", "URL: crossOrigin anonymous");
    im2.onload();
    check(MD.state().img.w === 2 && el("imgMsg").textContent === "Ảnh 2×2", "URL tải xong");
    im1.onload();          // ảnh tệp về MUỘN (đã có yêu cầu mới hơn) -> bỏ
    check(MD.state().img.w === 2 && revoked.includes(im1.src), "ảnh cũ về muộn bị bỏ + thu hồi blob");
    imgSrc["http://h/t.png"] = { naturalWidth: 3, naturalHeight: 3, taint: true };
    el("url").value = "http://h/t.png"; el("urlBtn").click();
    images[images.length - 1].onload();
    check(/CORS/.test(el("imgMsg").textContent) && MD.state().img.w === 2, "ảnh nhiễm CORS -> lỗi, giữ ảnh cũ");
    imgSrc["http://h/big.png"] = { naturalWidth: 5000, naturalHeight: 4000 };
    el("url").value = "http://h/big.png"; el("urlBtn").click();
    images[images.length - 1].onload();
    check(/quá lớn/.test(el("imgMsg").textContent), "ảnh > 16 triệu điểm -> lỗi");
    el("url").value = "http://h/none.png"; el("urlBtn").click();
    images[images.length - 1].onerror();
    check(/Không tải được ảnh/.test(el("imgMsg").textContent), "ảnh lỗi tải");
    // xoay
    MD.setImage(3, 2, (function () { const p = new Uint8ClampedArray(24); for (let i = 0; i < 6; i++) { p[i * 4] = i; p[i * 4 + 3] = 255; } return p; })());
    el("rotR").click();
    check(MD.state().img.w === 2 && MD.state().img.h === 3 && MD.state().img.px[0] === 3, "xoay phải trên giao diện");
    el("rotL").click();
    check(MD.state().img.w === 3 && MD.state().img.px[4] === 1, "xoay trái trả lại");
    // dán ảnh: ô nhập đang focus -> bỏ; có ảnh + Huỷ -> bỏ; đồng ý -> tải
    const pasteBlob = Object.assign(new Blob(["p"]), { img: { naturalWidth: 1, naturalHeight: 1, px: new Uint8ClampedArray(4) } });
    const pev = { clipboardData: { items: [{ type: "text/plain", getAsFile: () => null }, { type: "image/png", getAsFile: () => pasteBlob }] }, preventDefault() { this.pd = true; } };
    const nImg = images.length;
    document.activeElement = el("word");
    docListeners.paste(pev);
    check(images.length === nImg && !pev.pd, "dán khi đang gõ ô nhập: bỏ qua");
    document.activeElement = null;
    confirmAnswers = [false];
    docListeners.paste(pev);
    check(images.length === nImg && pev.pd && /Thay ảnh/.test(confirms.pop()), "dán khi có ảnh + Huỷ: không tải");
    docListeners.paste(pev);
    images[images.length - 1].onload();
    check(MD.state().img.w === 1, "dán ảnh: tải");
  },
  () => {
    // localStorage bị chặn (Safari riêng tư): trang vẫn chạy, không lưu
    lsThrow = true;
    (new Function(src))();
    check(globalThis.MocMD.state().list.length === 0 && el("count").textContent === "0", "localStorage bị chặn: trang vẫn chạy");
    lsThrow = false;
    // JSON hỏng
    ls = mkStore(); ls.m.moc_md_list = "{hỏng";
    (new Function(src))();
    check(el("listMsg").textContent === "Bỏ 1 mục hỏng trong bộ nhớ trình duyệt", "JSON danh sách hỏng -> báo");
    lsThrow = true; (new Function(src))(); lsThrow = false;
    check(/không cho lưu cục bộ/.test(el("persistMsg").textContent) && el("persistMsg").className === "err", "localStorage bị chặn -> cảnh báo bền");

    // R26-04: khôi phục GIỮ mục cùng hình / trùng (trước: mục sau bị coi là hỏng và mất) — chỉ bỏ mục hỏng
    ls = mkStore(); ls.m.moc_md_list = JSON.stringify(["5D0$+$0.0.5$3.3", "5D0$cộng$0.0.5$3.3", "x", "5D0$+$0.0.5$3.3"]);
    (new Function(src))();
    let M2 = globalThis.MocMD;
    check(M2.state().list.map(x => x.word).join() === "+,cộng,+" && el("listMsg").textContent === "Bỏ 1 mục hỏng trong bộ nhớ trình duyệt",
          "khôi phục giữ mục cùng hình: " + M2.state().list.map(x => x.word) + " / " + el("listMsg").textContent);
    // khôi phục theo trần matrix_dict: 257 mẫu 512×512 -> giữ 256, báo bỏ 1 mục vượt trần
    ls = mkStore(); ls.m.moc_md_list = JSON.stringify(Array.from({ length: 257 }, (_, i) => "8$r" + i + "$0.0.1$512.512"));
    (new Function(src))(); M2 = globalThis.MocMD;
    check(M2.state().list.length === 256 && el("listMsg").textContent === "Bỏ 1 mục vượt trần matrix_dict trong bộ nhớ trình duyệt",
          "khôi phục > 64 Mi điểm: giữ 256 + báo: " + el("listMsg").textContent);

    // R26-09: ghi localStorage thất bại SAU khi đã ghi được -> cảnh báo bền + dấu "cũ"; mở lại trang báo bản khôi phục cũ
    ls = mkStore(); lsFail = null;
    (new Function(src))(); M2 = globalThis.MocMD;
    el("imp").value = "F1$a$0.0.5$4.2"; el("impBtn").click();
    check(JSON.parse(ls.m.moc_md_list).length === 1 && el("persistMsg").textContent === "", "ghi được -> không cảnh báo");
    lsFail = k => k === "moc_md_list";
    el("imp").value = "F1$b$0.0.5$4.2"; el("impBtn").click();
    check(M2.state().list.length === 2 && JSON.parse(ls.m.moc_md_list).length === 1 && ls.m.moc_md_stale === "1"
          && el("persistMsg").className === "err" && /Chưa lưu được/.test(el("persistMsg").textContent), "ghi thất bại -> cảnh báo + dấu cũ");
    el("list").children[0].listeners.click();
    check(/Chưa lưu được/.test(el("persistMsg").textContent), "vẫn lỗi -> cảnh báo giữ nguyên");
    (new Function(src))(); M2 = globalThis.MocMD;
    check(M2.state().list.length === 1 && /CŨ hơn/.test(el("persistMsg").textContent), "mở lại trang: báo bản khôi phục cũ");
    lsFail = null;
    el("list").children[0].listeners.click();
    check(!("moc_md_stale" in ls.m) && el("persistMsg").textContent === "", "ghi lại được -> bỏ dấu cũ + cảnh báo");
    lsFail = k => k === "moc_md_list" || (k === "moc_md_stale" && "moc_md_list" in ls.m);   // đầy tới mức không ghi nổi dấu
    el("imp").value = "F1$c$0.0.5$4.2"; el("impBtn").click();
    check(!("moc_md_list" in ls.m) && ls.m.moc_md_stale === "1", "không ghi nổi dấu -> bỏ bản cũ rồi ghi dấu");
    lsFail = null;
    (new Function(src))(); M2 = globalThis.MocMD;
    check(M2.state().list.length === 0 && /CŨ hơn/.test(el("persistMsg").textContent), "mở lại: danh sách rỗng + báo");

    // R26-02: trần matrix_dict kiểm TRƯỚC khi giải mã — 257 mẫu 512×512 bằng dòng 17 byte -> lỗi dòng 257, không nhập gì
    ls = mkStore(); (new Function(src))(); M2 = globalThis.MocMD;
    const big = n => Array.from({ length: n }, (_, i) => "8$b" + i + "$0.0.1$512.512").join("\n");
    el("imp").value = big(257); el("impBtn").click();
    check(el("impMsg").textContent === "Dòng 257: từ điển vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì" && M2.state().list.length === 0,
          "257×512² -> lỗi trước khi giải mã: " + el("impMsg").textContent);
    el("imp").value = big(256); el("impBtn").click();
    check(M2.state().list.length === 256 && el("impMsg").textContent === "Đã nhập: thêm 256, 255 mẫu cùng hình với mẫu khác chữ (giữ cả hai)",
          "256×512² = đúng trần -> nhập được: " + el("impMsg").textContent);
    el("imp").value = "8$x$0.0.1$1.1"; el("impBtn").click();
    check(el("impMsg").textContent === "Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì" && M2.state().list.length === 256,
          "danh sách đủ trần -> nhập thêm bị từ chối");
    el("list").children[0].listeners.click(); el("newItem").click(); el("word").value = "khác"; el("add").click();
    check(el("glyphMsg").textContent === "Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict)" && M2.state().list.length === 256, "thêm tay vượt trần -> từ chối");
    // tách ký tự cũng theo trần: danh sách đã đủ 64 Mi điểm -> mọi mẫu tách bị bỏ "vì đầy danh sách"
    M2.setImage(IMG.W, IMG.H, IMG.px);
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
    el("sx").value = "0"; el("sy").value = "0"; el("sw").value = "40"; el("sh").value = "16"; el("selApply").click();
    el("gap").value = "2"; el("split").click();
    check(M2.state().list.length === 256 && /bỏ 3 vì đầy danh sách/.test(el("selMsg").textContent), "tách khi đủ trần -> bỏ: " + el("selMsg").textContent);
    el("list").children[0].listeners.click(); el("word").value = "sửa"; el("add").click();
    check(M2.state().list[0].word === "sửa" && /^Đã cập nhật mục 1 — cùng hình với mục 2/.test(el("glyphMsg").textContent),
          "sửa mục đang chọn không tính chính nó hai lần: " + el("glyphMsg").textContent);
    confirmAnswers = [true]; el("clear").click();
    el("imp").value = Array(65537).fill("8$a$0.0.1$1.1").join("\n"); el("impBtn").click();
    check(el("impMsg").textContent === "Quá 65536 dòng mẫu (trần matrix_dict) — chưa nhập gì" && M2.state().list.length === 0, "65537 dòng (kể cả trùng) -> lỗi");
    el("imp").value = "x".repeat(67108865); el("impBtn").click();
    check(el("impMsg").textContent === "Nội dung quá lớn (> 64 MiB) — chưa nhập gì", "nội dung > 64 MiB -> lỗi");
    // R27-01: trần là BYTE UTF-8 — 33 554 433 ký tự "é" (< 64 Mi đơn vị UTF-16) = 67 108 866 byte -> lỗi;
    // đúng 64 MiB byte -> qua bước kích thước (lỗi ở bước phân tích dòng, không phải "quá lớn")
    el("imp").value = "é".repeat(33554433); el("impBtn").click();
    check(el("impMsg").textContent === "Nội dung quá lớn (> 64 MiB) — chưa nhập gì", "R27-01: 'é' × 33554433 (> 64 MiB UTF-8) -> lỗi: " + el("impMsg").textContent.slice(0, 60));
    el("imp").value = "é".repeat(33554432); el("impBtn").click();
    check(/^Dòng 1: /.test(el("impMsg").textContent), "R27-01: đúng 64 MiB UTF-8 -> qua trần kích thước: " + el("impMsg").textContent.slice(0, 60));
    el("imp").value = "€".repeat(22369622); el("impBtn").click();      // 3 byte × 22369622 = 67108866 (chuỗi chỉ ~1/3 trần)
    check(el("impMsg").textContent === "Nội dung quá lớn (> 64 MiB) — chưa nhập gì", "R27-01: '€' (3 byte) × 22369622 -> lỗi");
    el("imp").value = "\u{1F600}".repeat(16777217); el("impBtn").click();
    check(el("impMsg").textContent === "Nội dung quá lớn (> 64 MiB) — chưa nhập gì", "R27-01: emoji (4 byte) × 16777217 -> lỗi");
    el("imp").value = "";
    // utf8len khớp TextEncoder (kể cả nửa cặp thay thế lẻ)
    const enc = new TextEncoder();
    const pool = ["a", "é", "€", "\u{1F600}", "\uD800", "\uDC00", "\u07FF", "\u0800", "\uFFFF", "\0"];
    let ub = 0;
    for (let i = 0; i < 2000; i++) {
      let t = ""; const n = (i * 7) % 13;
      for (let k = 0; k < n; k++) { t += pool[(i * 31 + k * 17) % pool.length]; }
      if (MD.utf8len(t) !== enc.encode(t).length) { ub++; if (ub < 3) { print("utf8len lệch: " + JSON.stringify(t)); } }
    }
    check(ub === 0, "utf8len khớp TextEncoder (2000 chuỗi, có nửa cặp lẻ): lệch " + ub);

    // R26-06: 65535 mẫu khác nhau nhập một lần (Map, không dò tuyến tính); 2 dòng GIỐNG NHAU mới vẫn vừa mục cuối
    const many = [];
    for (let i = 0; i < 65535; i++) { many.push(("000" + i.toString(16)).slice(-4) + "$m$0.0.1$4.4"); }
    const t0 = Date.now();
    el("imp").value = many.join("\n"); el("impBtn").click();
    const dt = Date.now() - t0;
    check(M2.state().list.length === 65535 && el("impMsg").textContent === "Đã nhập: thêm 65535", "nhập 65535 mẫu: " + el("impMsg").textContent + " (" + dt + " ms)");
    check(dt < 30000, "nhập 65535 mẫu < 30 s (trước: ~2 tỉ phép so khoá): " + dt + " ms");
    el("imp").value = "FFFF$m$0.0.1$4.4\nFFFF$m$0.0.1$4.4"; el("impBtn").click();
    check(M2.state().list.length === 65536 && el("impMsg").textContent === "Đã nhập: thêm 1, bỏ 1 dòng giống hệt", "2 dòng trùng mới vừa mục cuối: " + el("impMsg").textContent);
    el("imp").value = "8$z$0.0.1$1.1"; el("impBtn").click();
    check(el("impMsg").textContent === "Vượt 65536 mẫu — chưa nhập gì" && M2.state().list.length === 65536, "vượt 65536 -> lỗi");
    // R26-08: xoá danh sách khi đang đọc tệp -> huỷ; kết quả về muộn không đổ lại vào danh sách mới
    el("impFile").files = [new Blob(["F1$từD$0.0.5$4.3\n"])]; el("impFile").listeners.change();
    const rD = readers.pop();
    confirmAnswers = [true]; el("clear").click();
    rD.onload();
    check(rD.aborted === true && M2.state().list.length === 0 && el("impMsg").textContent === "Đã huỷ nhập tệp đang đọc", "xoá danh sách huỷ lần đọc tệp đang chờ");
    // R27-02: danh sách RỖNG + đang đọc tệp -> Xoá vẫn huỷ (không hỏi xác nhận), kết quả về sau không đổ vào danh sách
    el("impFile").files = [new Blob(["F1$từE$0.0.5$4.3\n"])]; el("impFile").value = "tep.txt"; el("impFile").listeners.change();
    const rE = readers.pop(), nConf = confirms.length;
    el("clear").click();
    rE.onload();
    check(rE.aborted === true && M2.state().list.length === 0 && confirms.length === nConf && el("impFile").value === ""
          && el("impMsg").textContent === "Đã huỷ nhập tệp đang đọc", "R27-02: danh sách rỗng: Xoá huỷ lần đọc đang chờ: " + el("impMsg").textContent);
    el("clear").click();
    check(confirms.length === nConf && el("impMsg").textContent === "Đã huỷ nhập tệp đang đọc", "R27-02: rỗng + không đọc gì: Xoá không làm gì");
    if (fixturePath) {
      GLib.file_set_contents(fixturePath, fx.join("\n") + "\n");
    }
  },

  // ---------- FA17c: mã mẫu (biến như bản gốc, thay MỘT lượt), vùng tìm (meta), kính lúp, ảnh bit PNG ----------
  () => {
    const T = MD.applyTpl;
    check(T("$word|$matrix|$matrixList", { "$word": "$matrix", "$matrix": "M", "$matrixList": "L" }) === "$matrix|M|L",
          "mã mẫu: thay MỘT lượt (giá trị \"$matrix\" không bị thay tiếp) + khoá dài trước ($matrixList ≠ $matrix+List)");
    check(T("$matrixList/$word", { "$matrixList": "$word", "$word": "W" }) === "$word/W",
          "mã mẫu: giá trị của khoá DÀI chứa khoá ngắn -> không bị thay tiếp (bản gốc thay tuần tự thì có)");
    check(T("$shiftRectXleft $shiftRect.left", { "$shiftRect.left": "7" }) === "$shiftRectXleft 7", "mã mẫu: '.' trong khoá là ký tự thường");
    check(T("a $word b", { "$word": "$&$1$$`" }) === "a $&$1$$` b", "mã mẫu: giá trị chèn nguyên văn ($& $1 $$ không phải mẫu thay)");
    check(T("x", {}) === "x" && T("$word $word", { "$word": "w" }) === "w w", "mã mẫu: thay mọi chỗ, không khoá -> giữ nguyên");
    const z = MD.rectVars("$metaRect", null), r = MD.rectVars("$shiftRect", { x: 2, y: 3, w: 4, h: 5 });
    check(z["$metaRect.left"] === "0" && z["$metaRect.top"] === "0" && z["$metaRect.right"] === "0" && z["$metaRect.bottom"] === "0", "vùng chưa đặt -> 0, 0, 0, 0");
    check(r["$shiftRect.left"] === "2" && r["$shiftRect.top"] === "3" && r["$shiftRect.right"] === "6" && r["$shiftRect.bottom"] === "8", "vùng: phải = x + rộng, dưới = y + cao (như bản gốc)");
    let L = MD.loadTpls(null);
    check(L.bad === 0 && Object.keys(L.tpls).join() === "tpl1,tpl2,tpl3,tpl4,tpl5,tpl6" && L.tpls.tpl1.name === "Nhận dạng chữ (Ocr)", "6 mẫu mặc định");
    L = MD.loadTpls("{hỏng");
    check(L.bad === 1 && L.tpls.tpl3.name === "Tìm ma trận (FindMatrix)", "JSON hỏng -> mặc định, báo 1");
    L = MD.loadTpls(JSON.stringify({ tpl2: { name: "Của tôi", code: "print('$word')" }, tpl3: { name: 5, code: "x" },
                                     tpl4: { name: "x".repeat(41), code: "" }, tpl9: { name: "a", code: "b" } }));
    check(L.bad === 2 && L.tpls.tpl2.name === "Của tôi" && L.tpls.tpl2.code === "print('$word')" && L.tpls.tpl3.name === "Tìm ma trận (FindMatrix)"
          && L.tpls.tpl4.name === "Nạp từ điển (LoadDict)" && !("tpl9" in L.tpls), "mẫu: giữ ô hợp lệ, ô hỏng về mặc định, bỏ khoá lạ");
    L = MD.loadTpls(JSON.stringify({ tpl1: { name: "a", code: "x".repeat(65537) }, tpl2: { name: "b", code: "x".repeat(65536) } }));
    check(L.bad === 1 && L.tpls.tpl1.name === "Nhận dạng chữ (Ocr)" && L.tpls.tpl2.name === "b", "mã > 65536 ký tự -> mặc định; = 65536 giữ");
    check(["null", "[1]", "7", '"x"', ""].every(r => { const q = MD.loadTpls(r); return q.bad === 1 && q.tpls.tpl1.name === "Nhận dạng chữ (Ocr)"; }) && MD.loadTpls(null).bad === 0,
          "R28-09: gốc JSON không phải đối tượng (null/mảng/số/chuỗi/rỗng) -> mặc định + báo 1; chưa lưu -> 0");
    L = MD.loadTpls(JSON.stringify({ tpl1: null, tpl2: 0, tpl3: "", tpl4: { name: "   ", code: "x" }, tpl5: { name: "ok", code: "y" } }));
    check(L.bad === 4 && L.tpls.tpl5.name === "ok" && L.tpls.tpl4.name === "Nạp từ điển (LoadDict)", "R28-09: ô có mặt mà sai (null/0/\"\"/tên toàn khoảng trắng) đều tính hỏng: " + L.bad);

    // trang mới: mẫu riêng ô 6 + dải màu + danh sách trong bộ nhớ trình duyệt
    ls = mkStore();
    ls.m.moc_md_tpl = JSON.stringify({ tpl6: { name: "Riêng", code: "-- $word @ $metaRect.left,$metaRect.top,$metaRect.right,$metaRect.bottom / $shiftRect.left,$shiftRect.top,$shiftRect.right,$shiftRect.bottom / $colorRange / $matrix" } });
    ls.m.moc_md_ranges = "000000-101010\nFF0000-101010";
    ls.m.moc_md_list = JSON.stringify(["5D0$+$0.0.5$3.3", "F1$L$0.0.5$4.2"]);
    (new Function(src))();
    globalThis.M3 = globalThis.MocMD;
    const opts = el("tplSel").children.map(o => o.value + "=" + o.textContent);
    check(opts.join("|") === "tpl1=1. Nhận dạng chữ (Ocr)|tpl2=2. Tìm chữ (FindStr)|tpl3=3. Tìm ma trận (FindMatrix)|tpl4=4. Nạp từ điển (LoadDict)|tpl5=5. Toạ độ vùng chọn|tpl6=6. Riêng",
          "6 ô mẫu (ô 6 khôi phục từ bộ nhớ): " + opts.join("|"));
    check(el("tplSel").value === "tpl1" && el("tplName").value === "Nhận dạng chữ (Ocr)" && /dm\.Ocr\(\$metaRect\.left/.test(el("tplCode").value), "hiện mẫu 1");
    check(el("metaInfo").textContent === "Vùng tìm: chưa đặt (mã mẫu dùng 0, 0, 0, 0 = toàn màn hình)" && el("tplMsg").textContent === "", "khởi động: chưa có vùng tìm, không lỗi mẫu");
    check(el("pngTpl").value === 'local img = image.load_file(XXT_RES_PATH .. "/$imgFileBaseName.png")' && el("pngCode").value === 'local img = image.load_file(XXT_RES_PATH .. "/matrix_<thời_gian>.png")'
          && el("pngName").value === "", "mẫu PNG mặc định + chỗ giữ tên (ô tên KHÔNG bị điền khi chưa tải/lưu): " + el("pngCode").value);

    // ảnh + vùng chọn (mẫu "A" ở 2,3 5×5) + vùng tìm kéo bằng con trỏ
    el("view").clientWidth = 400;
    M3.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    el("sx").value = "2"; el("sy").value = "3"; el("sw").value = "5"; el("sh").value = "5"; el("selApply").click();
    el("word").value = "A"; el("word").listeners.input();
    const line = el("line").value.trim();
    check(/\$A\$/.test(line), "có dòng mẫu A: " + line);
    el("mode").value = "meta"; el("mode").listeners.change();
    cvFire("pointerdown", ev(100 + 1 * 10 + 5, 50 + 2 * 10 + 5));
    cvFire("pointermove", ev(100 + 20 * 10 + 5, 50 + 10 * 10 + 5));
    check(M3.state().meta && M3.state().meta.w === 20 && el("metaSel").style.width === "200px" && !el("metaSel").classList.contains("hidden"), "kéo vùng tìm: khung xanh theo con trỏ");
    cvFire("pointerup", ev(100 + 20 * 10 + 5, 50 + 10 * 10 + 5));
    const st = M3.state();
    check(st.meta.x === 1 && st.meta.y === 2 && st.meta.w === 20 && st.meta.h === 9 && el("metaInfo").textContent === "Vùng tìm: 1, 2 → 21, 11", "vùng tìm 1,2 → 21,11: " + el("metaInfo").textContent);
    check(st.sel.x === 2 && st.sel.w === 5 && st.list.length === 2, "kéo vùng tìm không đổi vùng chọn / danh sách");
    // sinh mã: ô 6 (mẫu riêng) — mọi biến
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    check(el("tplOut").value === "-- A @ 1,2,21,11 / 2,3,7,8 / 000000-101010,FF0000-101010 / " + line, "sinh mã ô 6: " + el("tplOut").value);
    // ô 3 mặc định: FindMatrix trong vùng tìm
    el("tplSel").value = "tpl3"; el("tplSel").listeners.change();
    check(el("tplOut").value.indexOf('dm.FindMatrix(1, 2, 21, 11, "' + line + '", "000000-101010,FF0000-101010", 0.9)') >= 0, "ô 3: FindMatrix(vùng tìm, dòng, màu): " + el("tplOut").value);
    el("tplSel").value = "tpl4"; el("tplSel").listeners.change();
    check(el("tplOut").value.indexOf("dm.LoadDict(0, [[\n5D0$+$0.0.5$3.3\nF1$L$0.0.5$4.2]])") >= 0, "ô 4: $lua:matrixList = chuỗi dài, mọi dòng nối \\n: " + el("tplOut").value);
    // chữ chứa tên biến: KHÔNG bị thay tiếp
    el("word").value = " $matrix "; el("word").listeners.input();
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    check(el("tplOut").value.indexOf("-- $matrix @ 1,2,21,11") === 0, "chữ \"$matrix\" (đã trim) chèn nguyên văn: " + el("tplOut").value.slice(0, 40));
    el("word").value = "A"; el("word").listeners.input();
    el("tplSel").value = "tpl9"; el("tplSel").listeners.change();
    check(M3.state().tplCur === "tpl6", "ô mẫu lạ -> bỏ qua");
    // sửa mã / tên -> lưu bộ nhớ trình duyệt
    el("tplCode").value = "X=$word"; el("tplCode").listeners.input();
    check(JSON.parse(ls.m.moc_md_tpl).tpl6.code === "X=$word", "sửa mã -> lưu");
    el("tplGen").click();
    check(el("tplOut").value === "X=A" && el("tplMsg").textContent === "Đã sinh mã từ mẫu Riêng", "Sinh mã: " + el("tplOut").value);
    el("tplName").value = ""; el("tplName").listeners.input();
    check(el("tplMsg").textContent === "Tên mẫu 1..40 ký tự" && M3.state().tpls.tpl6.name === "Riêng", "tên rỗng -> lỗi, giữ tên");
    el("tplName").value = "x".repeat(41); el("tplName").listeners.input();
    check(M3.state().tpls.tpl6.name === "Riêng", "tên > 40 -> giữ tên");
    el("tplName").value = "Mới"; el("tplName").listeners.input();
    check(JSON.parse(ls.m.moc_md_tpl).tpl6.name === "Mới" && el("tplSel").children[5].textContent === "6. Mới" && el("tplSel").value === "tpl6", "đổi tên -> lưu + cập nhật danh sách");
    el("tplCode").value = "y".repeat(65537); el("tplCode").listeners.input();
    check(/quá dài/.test(el("tplMsg").textContent) && JSON.parse(ls.m.moc_md_tpl).tpl6.code === "X=$word", "mã > 65536 -> không lưu");
    lsFail = k => k === "moc_md_tpl";
    el("tplCode").value = "Z"; el("tplCode").listeners.input();
    lsFail = null;
    check(el("tplMsg").textContent === "Không lưu được mẫu vào bộ nhớ trình duyệt (đầy hoặc bị chặn)" && el("tplMsg").className === "err", "bộ nhớ đầy -> báo lỗi");
    confirmAnswers = [false]; el("tplReset").click();
    check(M3.state().tpls.tpl6.name === "Mới", "về mặc định + Huỷ -> giữ");
    confirmAnswers = [true]; el("tplReset").click();
    check(/^Đưa mẫu "Mới" về mặc định\?$/.test(confirms[confirms.length - 1]) && M3.state().tpls.tpl6.name === "Tự soạn" && el("tplName").value === "Tự soạn"
          && !("tpl6" in JSON.parse(ls.m.moc_md_tpl)), "về mặc định -> ô 6 mặc định + lưu (thưa: ô mặc định không ghi)");
    const nx = execCalls.length;
    el("tplCopy").click();
    check(execCalls.length === nx + 1 && el("tplMsg").textContent === "Đã sao chép", "sao chép mã");

    // vùng tìm: cả ảnh / bỏ / ảnh mới xoá vùng tìm
    el("metaAll").click();
    check(el("metaInfo").textContent === "Vùng tìm: 0, 0 → 40, 16", "vùng tìm = cả ảnh");
    el("metaClear").click();
    check(M3.state().meta === null && el("metaSel").classList.contains("hidden") && /chưa đặt/.test(el("metaInfo").textContent), "bỏ vùng tìm");
    el("tplSel").value = "tpl1"; el("tplSel").listeners.change();
    check(el("tplOut").value.indexOf("dm.Ocr(0, 0, 0, 0, ") >= 0, "chưa có vùng tìm -> 0,0,0,0 (toàn màn hình)");

    // kính lúp
    el("mode").value = "sel"; el("mode").listeners.change();
    const lg = el("loupe");
    el("loupeOn").checked = true; el("loupeOn").listeners.change();
    check(!lg.classList.contains("hidden"), "bật kính lúp -> hiện");
    lg.ctxLog = [];
    cvFire("pointermove", ev(100 + 28 * 10 + 5, 50 + 6 * 10 + 5));        // mép phải ô đỏ (28,6); (29,6) trắng
    const fills = lg.ctxLog.filter(x => x[0] === "fill"), strokes = lg.ctxLog.filter(x => x[0] === "stroke");
    check(fills.length === 121 && fills[60][1] === "rgb(255,0,0)" && fills[60][2] === 45 && fills[60][4] === 9 && strokes.length === 1
          && fills[59][1] === "rgb(255,0,0)" && fills[61][1] === "rgb(255,255,255)" && fills[49][1] === "rgb(255,0,0)",
          "kính lúp: 11×11 ô, ô giữa = màu điểm, trái/phải/trên đúng: " + (fills[60] || []).join());
    lg.ctxLog = [];
    cvFire("pointermove", ev(100 + 0 * 10 + 5, 50 + 0 * 10 + 5));
    const f0 = lg.ctxLog.filter(x => x[0] === "fill");
    check(f0[0][1] === "#808080" && f0[60][1] === "rgb(255,255,255)", "kính lúp ở góc: ngoài ảnh xám");
    lg.ctxLog = [];
    cvFire("pointermove", ev(100 + 39 * 10 + 5, 50 + 15 * 10 + 5));
    const f1 = lg.ctxLog.filter(x => x[0] === "fill");
    check(f1[120][1] === "#808080" && f1[66][1] === "#808080" && f1[60][1] === "rgb(255,255,255)", "kính lúp góc dưới phải: ngoài ảnh (phải/dưới) xám");
    el("loupeOn").checked = false; el("loupeOn").listeners.change();
    lg.ctxLog = [];
    cvFire("pointermove", ev(100 + 5, 50 + 5));
    check(lg.classList.contains("hidden") && lg.ctxLog.length === 0, "tắt kính lúp -> không vẽ");

    // ảnh bit PNG
    el("pngName").value = "chuA"; el("pngName").listeners.input();
    check(el("pngCode").value === 'local img = image.load_file(XXT_RES_PATH .. "/chuA.png")', "mã PNG theo tên: " + el("pngCode").value);
    const nC = created.length;
    el("pngDl").click();
    const a = created.slice(nC).find(e => e.tagName === "A");
    const pb = a && urlMap[a.href];
    check(a && a.download === "chuA.png" && pb && pb.type === "image/png" && el("pngMsg").textContent === "Đã tải chuA.png", "Tải PNG: tên + kiểu");
    const g = M3.state().grid, put = pb && pb.put;
    let pxOK = put && put[1] === g[0].length && put[2] === g.length;
    for (let rr = 0; pxOK && rr < g.length; rr++) {
      for (let cc = 0; cc < g[0].length; cc++) {
        const o = (rr * g[0].length + cc) * 4, want = g[rr][cc] ? 0 : 255;
        if (put[3][o] !== want || put[3][o + 1] !== want || put[3][o + 2] !== want || put[3][o + 3] !== 255) { pxOK = false; break; }
      }
    }
    check(pxOK, "PNG: điểm chữ đen, nền trắng, đúng rộng×cao");
    runTimers();
    check(revoked.indexOf(a.href) >= 0, "PNG: thu hồi URL tạm");
    for (const bad of ["a/b", "a\\b", "..", "x".repeat(101), "t\u0001"]) {
      el("pngName").value = bad; el("pngDl").click();
      check(/Tên tệp không hợp lệ/.test(el("pngMsg").textContent), "tên PNG sai: " + JSON.stringify(bad));
    }
    el("pngName").value = "Ok.PNG"; el("pngName").listeners.input();
    check(/"\/Ok\.png"\)$/.test(el("pngCode").value), "bỏ đuôi .png (không phân biệt hoa thường): " + el("pngCode").value);
    // tên trống: sinh một lần, điền vào ô — mã PNG khớp tên tệp vừa tải
    el("pngName").value = ""; const nC2 = created.length;
    el("pngDl").click();
    const a2 = created.slice(nC2).find(e => e.tagName === "A"), nm2 = el("pngName").value;
    check(/^matrix_\d+$/.test(nm2) && a2 && a2.download === nm2 + ".png" && el("pngCode").value.indexOf('"/' + nm2 + '.png"') >= 0,
          "tên trống: tên tự sinh khớp giữa ô tên, tệp tải và mã PNG: " + nm2);
    el("pngName").value = "Ok.PNG"; el("pngName").listeners.input();
    globalThis.toBlobNull = true; el("pngDl").click(); globalThis.toBlobNull = false;
    check(el("pngMsg").textContent === "Không tạo được PNG", "toBlob trả null -> lỗi");
    el("pngTpl").value = "img = '$imgFileBaseName' -- $word"; el("pngTpl").listeners.input();
    check(el("pngCode").value === "img = 'Ok' -- $word" && ls.m.moc_md_png_tpl === "img = '$imgFileBaseName' -- $word", "sửa mẫu PNG -> lưu; chỉ thay $imgFileBaseName");

    // Lưu PNG vào máy: PUT tạo-mới res/<tên>.png kiểu image/png; 412 -> hỏi ghi đè
    ss.m.moc_token = "TK"; ss.m.moc_role = "viewer";
    el("pngSave").click();
    check(el("pngMsg").textContent === "Cần quyền admin để lưu", "PNG: viewer -> từ chối");
    ss.m.moc_role = "admin";
    globalThis.pngPend = [];
    routes["PUT /api/file"] = () => new Promise(res => pngPend.push(res));
    const nP = calls.filter(c => c.method === "PUT").length;
    el("pngSave").click(); el("pngSave").click();
    const pc = calls.filter(c => c.method === "PUT").slice(nP);
    check(pc.length === 1 && pc[0].url === "/api/file?path=" + encodeURIComponent("res/Ok.png") && pc[0].headers["Content-Type"] === "image/png"
          && pc[0].headers["If-None-Match"] === "*" && pc[0].body && pc[0].body.type === "image/png" && el("pngSave").disabled === true,
          "PNG: 1 PUT tạo-mới res/Ok.png image/png (bấm 2 lần không gửi 2)");
    pngPend[0](resp(412, '{"code":412,"message":"file exists"}', true));
  },
  () => {
    const pc = calls.filter(c => c.method === "PUT");
    check(/^Ghi đè res\/Ok\.png trên máy\?$/.test(confirms[confirms.length - 1]) && pc.length >= 2 && !("If-None-Match" in pc[pc.length - 1].headers), "PNG 412 -> hỏi + ghi đè");
    pngPend[1](resp(204, "", false));
  },
  () => {
    check(el("pngMsg").textContent === "Đã lưu res/Ok.png" && el("pngMsg").className === "ok" && el("pngSave").disabled === false, "PNG: đã lưu: " + el("pngMsg").textContent);
    // chưa có mẫu -> lỗi; ảnh mới xoá vùng tìm
    el("metaAll").click();
    check(M3.state().meta !== null, "có vùng tìm trước khi đổi ảnh");
    M3.setImage(IMG.W, IMG.H, IMG.px);
    check(M3.state().meta === null && /chưa đặt/.test(el("metaInfo").textContent), "ảnh mới -> bỏ vùng tìm");
    el("pngName").value = "x"; el("pngDl").click();
    check(el("pngMsg").textContent === "Chưa có mẫu", "PNG khi chưa có mẫu -> lỗi");
    // khôi phục mẫu PNG + mẫu mã khi tải lại trang
    (new Function(src))();
    check(el("pngTpl").value === "img = '$imgFileBaseName' -- $word" && globalThis.MocMD.state().tpls.tpl6.name === "Tự soạn", "tải lại: khôi phục mẫu PNG + mẫu mã");
    ls.m.moc_md_tpl = "{hỏng";
    (new Function(src))();
    check(el("tplMsg").textContent === "Bỏ 1 mẫu hỏng trong bộ nhớ trình duyệt (dùng mẫu mặc định)", "mẫu hỏng trong bộ nhớ -> báo: " + el("tplMsg").textContent);
  },

  // ---------- FA17d: phóng bánh xe / véo quanh điểm, ô toạ độ vùng tìm, huỷ kéo trả vùng cũ ----------
  () => {
    const M4 = globalThis.MocMD;
    el("view").clientWidth = 400; el("view").scrollLeft = 0; el("view").scrollTop = 0;
    el("zoom").value = "fit";
    M4.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    check(M4.state().scale === 10, "vừa khung = 10×");
    let pd = 0;
    const wh = (dy, x, y, extra) => Object.assign({ deltaY: dy, clientX: x, clientY: y, preventDefault() { pd++; } }, extra || {});
    el("view").listeners.wheel(wh(-1, 100 + 200, 50 + 80));         // điểm ảnh (20, 8)
    check(M4.state().scale === 11 && el("zoom").value === "c" && el("zoomC").textContent === "1100 %" && el("cv").style.width === "440px" && pd === 1,
          "bánh xe lên: ×1,1 (10 → 11), ô Thu phóng = 1100 %: " + M4.state().scale + " " + el("zoomC").textContent);
    check(Math.abs(el("view").scrollLeft - 20) < 1e-9 && Math.abs(el("view").scrollTop - 8) < 1e-9, "điểm dưới con trỏ đứng yên (cuộn += điểm × Δtỉ lệ): " + el("view").scrollLeft + "," + el("view").scrollTop);
    el("view").listeners.wheel(wh(1, 300, 130));
    check(Math.abs(M4.state().scale - 9.9) < 1e-9, "bánh xe xuống: ×0,9: " + M4.state().scale);
    const s0 = M4.state().scale;
    el("view").listeners.wheel(wh(-1, 300, 130, { shiftKey: true }));
    el("view").listeners.wheel(wh(0, 300, 130));
    check(M4.state().scale === s0 && pd === 2, "Shift + bánh xe / deltaY 0: không phóng, không chặn cuộn");
    for (let i = 0; i < 60; i++) { el("view").listeners.wheel(wh(-1, 300, 130)); }
    check(M4.state().scale === 20 && el("zoomC").textContent === "2000 %", "trần 20×: " + M4.state().scale);
    for (let i = 0; i < 120; i++) { el("view").listeners.wheel(wh(1, 300, 130)); }
    check(Math.abs(M4.state().scale - 0.1) < 1e-12, "sàn 0,1×: " + M4.state().scale);
    el("zoom").value = "4"; el("zoom").listeners.change();
    check(M4.state().scale === 4 && el("cv").style.width === "160px", "chọn lại 4× -> bỏ mức tuỳ chỉnh");

    // véo hai ngón (chế độ chọn vùng): ngón 2 huỷ lần kéo của ngón 1, vùng chọn về như trước
    el("zoom").value = "fit"; el("zoom").listeners.change();
    el("mode").value = "sel"; el("mode").listeners.change();
    el("sx").value = "2"; el("sy").value = "3"; el("sw").value = "5"; el("sh").value = "5"; el("selApply").click();
    const t = (id, x, y) => ({ pointerId: id, pointerType: "touch", clientX: x, clientY: y, preventDefault() {} });
    cvFire("pointerdown", t(1, 100 + 10 * 10 + 5, 50 + 5));
    cvFire("pointermove", t(1, 100 + 15 * 10 + 5, 50 + 4 * 10 + 5));
    check(M4.state().sel.x === 10 && M4.state().drag, "ngón 1 kéo: vùng chọn đổi tạm");
    cvFire("pointerdown", t(2, 100 + 25 * 10 + 5, 50 + 4 * 10 + 5));
    const st = M4.state();
    check(st.pinch && st.drag === null && st.sel.x === 2 && st.sel.w === 5 && el("sw").value === 5, "ngón 2: bắt đầu véo, vùng chọn trả về (2,3 5×5)");
    cvFire("pointermove", t(2, 100 + 35 * 10 + 5, 50 + 4 * 10 + 5));     // khoảng cách 100 -> 200
    check(Math.abs(M4.state().scale - 20) < 1e-9 && el("zoom").value === "c", "véo ra ×2: 10 → 20: " + M4.state().scale);
    cvFire("pointermove", t(2, 100 + 25 * 10 + 5 - 50, 50 + 4 * 10 + 5)); // khoảng cách 50 -> ×0,5
    check(Math.abs(M4.state().scale - 5) < 1e-9, "véo vào: 10 × 50/100 = 5: " + M4.state().scale);
    cvFire("pointerdown", t(3, 400, 100));
    check(M4.state().pinch && M4.state().drag === null, "ngón thứ 3: bỏ qua");
    cvFire("pointerup", t(3, 400, 100));
    cvFire("pointerup", t(2, 200, 100));
    check(M4.state().pinch === null, "nhấc còn < 2 ngón: hết véo");
    cvFire("pointermove", t(1, 100 + 30 * 10, 50 + 10 * 10));
    cvFire("pointerup", t(1, 100 + 30 * 10, 50 + 10 * 10));
    check(M4.state().sel.x === 2 && M4.state().sel.w === 5, "ngón 1 nhấc sau véo: không tạo vùng chọn mới");
    // chế độ Cuộn: hai ngón để trình duyệt xử lý (không véo của trang)
    el("mode").value = "pan"; el("mode").listeners.change();
    cvFire("pointerdown", t(5, 150, 100)); cvFire("pointerdown", t(6, 250, 100));
    check(M4.state().pinch === null, "chế độ Cuộn: không véo của trang");
    cvFire("pointerup", t(5, 150, 100)); cvFire("pointerup", t(6, 250, 100));
    el("mode").value = "sel"; el("mode").listeners.change();
    // pointercancel giữa lúc kéo: vùng chọn / vùng tìm về như trước
    cvFire("pointerdown", ev(100 + 20 * 10 + 5, 50 + 5));
    cvFire("pointermove", ev(100 + 30 * 10 + 5, 50 + 9 * 10 + 5));
    cvFire("pointercancel", { pointerId: 1 });
    check(M4.state().sel.x === 2 && M4.state().sel.w === 5 && M4.state().drag === null && el("sx").value === 2, "huỷ kéo vùng chọn -> vùng cũ");
    el("mode").value = "meta"; el("mode").listeners.change();
    cvFire("pointerdown", ev(100 + 5, 50 + 5)); cvFire("pointermove", ev(100 + 9 * 10 + 5, 50 + 9 * 10 + 5));
    cvFire("pointercancel", { pointerId: 1 });
    check(M4.state().meta === null && el("metaSel").classList.contains("hidden"), "huỷ kéo vùng tìm -> chưa đặt");

    // ô toạ độ vùng tìm (= "Sửa" ở menu chuột phải gốc)
    el("mx").value = "3"; el("my").value = "4"; el("mw").value = "10"; el("mh").value = "6"; el("metaApply").click();
    check(M4.state().meta && M4.state().meta.x === 3 && M4.state().meta.h === 6 && el("metaInfo").textContent === "Vùng tìm: 3, 4 → 13, 10", "Đặt vùng tìm bằng số: " + el("metaInfo").textContent);
    for (const bad of [["35", "0", "6", "1"], ["0", "0", "0", "1"], ["1.5", "0", "2", "2"], ["-1", "0", "2", "2"]]) {
      [el("mx").value, el("my").value, el("mw").value, el("mh").value] = bad;
      el("metaApply").click();
      check(M4.state().meta.x === 3 && /^Vùng tìm nằm ngoài ảnh 40×16/.test(el("selMsg").textContent), "vùng tìm sai " + bad.join(",") + " -> lỗi, giữ vùng cũ");
    }
    // R29-07: ô trống / số dở (trình duyệt trả "") -> lỗi rõ, KHÔNG thành 0
    for (const bad of [["", "1", "4", "4"], ["1", " ", "4", "4"], ["1", "1", "", "4"], ["1", "1", "4", ""], ["", "", "", ""], ["abc", "0", "2", "2"]]) {
      [el("mx").value, el("my").value, el("mw").value, el("mh").value] = bad;
      el("selMsg").textContent = "";
      el("metaApply").click();
      check(M4.state().meta.x === 3 && M4.state().meta.y === 4 && M4.state().meta.w === 10 && el("selMsg").textContent === "Nhập đủ 4 số nguyên: X, Y, Rộng, Cao",
            "R29-07: vùng tìm có ô trống " + JSON.stringify(bad) + " -> lỗi, giữ vùng cũ: " + el("selMsg").textContent);
    }
    const sel0 = M4.state().sel;
    [el("sx").value, el("sy").value, el("sw").value, el("sh").value] = ["", "0", "3", "3"];
    el("selApply").click();
    check(M4.state().sel === sel0 && el("selMsg").textContent === "Nhập đủ 4 số nguyên: X, Y, Rộng, Cao", "R29-07: vùng chọn có ô X trống -> lỗi, giữ vùng cũ");
    [el("sx").value, el("sy").value, el("sw").value, el("sh").value] = ["1", "", "3", "3"];
    el("selApply").click();
    check(M4.state().sel === sel0 && el("selMsg").textContent === "Nhập đủ 4 số nguyên: X, Y, Rộng, Cao", "R29-07: vùng chọn có ô Y trống -> lỗi, giữ vùng cũ");
    cvFire("pointerdown", ev(100 + 1 * 10 + 5, 50 + 2 * 10 + 5)); cvFire("pointerup", ev(100 + 4 * 10 + 5, 50 + 5 * 10 + 5));
    check(el("mx").value === 1 && el("my").value === 2 && el("mw").value === 4 && el("mh").value === 4, "kéo vùng tìm -> điền ô số");
  },

  // ---------- R28: mã Lua an toàn ($lua:*), trần đầu ra, sao chép luôn mới, cảnh báo thiếu đầu vào, PNG, bản nháp ----------
  () => {
    const M5 = globalThis.MocMD;
    // luaQ / luaLong — vector cho tests/mdtpl.c (Lua 5.4 THẬT dịch `return <biểu thức>` và so đúng byte)
    check(M5.luaQ('a"b\\c\n\u00011') === '"a\\"b\\\\c\\n\\0011"', "luaQ: thoát \" \\ \\n, \\ddd đủ 3 chữ số: " + M5.luaQ('a"b\\c\n\u00011'));
    check(M5.luaLong("") === "[[\n]]" && M5.luaLong("a]]b") === "[=[\na]]b]=]" && M5.luaLong("x]") === "[=[\nx]]=]" && M5.luaLong("x]=") === "[[\nx]=]]"
          && M5.luaLong("a\r\nb") === '"a\\r\\nb"', "luaLong: mức = nhỏ nhất an toàn (cả đuôi ']'), có \\r -> chuỗi \"…\"");
    const qv = ["", "a", 'a"b', "a\\b", "x\ny\r\tz", "\u0000\u00011\u007f9", "é€\u{1F600}", "]]", "[[", "--[[", "]==]", "\\\"", "\u001f0", "\u00099"];
    const lv = ["", "]", "]]", "]=]", "]==]", "x]", "x]=", "x]==", "a\nb", "\n\nđầu", "]]]=]]==]", "[[x]]", "a]]b]=]c", "\r\n", "]=", "]=]]"];
    const pool = ["]", "=", "[", "a", "\n", "é", '"', "\\", "\u0001", "1"];
    for (let i = 0; i < 80; i++) {
      let t = ""; const n = (i * 5) % 13;
      for (let k = 0; k < n; k++) { t += pool[(i * 7 + k * 3 + (i >> 2)) % pool.length]; }
      qv.push(t); if (t.indexOf("\u0001") < 0) { lv.push(t); }
    }
    for (const t of qv) { tplFx.push("E\t" + hexU8(M5.luaQ(t)) + "\t" + hexU8(t)); }
    for (const t of lv) { tplFx.push("E\t" + hexU8(M5.luaLong(t)) + "\t" + hexU8(t)); }
    tplFx.push("X\t" + hexU8("local s = [==[a]==]b]==]") + "\tr28");     // đối chứng: dấu ngoặc cố định + nội dung "]==]" -> lỗi cú pháp
    // trần đầu ra tính TRƯỚC khi dựng; giá trị lười dựng đúng một lần, không dựng nếu mẫu không dùng
    let built = 0;
    const big = M5.lazy(() => { built++; return "y".repeat(5000); });
    let r = M5.expandTpl("$x".repeat(30000), { "$x": big }, 134217728);
    check(r.out === null && r.len === 150000000 && built === 1, "R28-01: 30000 × 5000 ký tự -> từ chối trước khi dựng (len " + r.len + ", dựng giá trị " + built + " lần)");
    r = M5.expandTpl("$x$x", { "$x": big }, 10000);
    check(r.out !== null && r.out.length === 10000 && built === 1, "R28-01: đúng trần -> sinh");
    check(M5.expandTpl("$x$x", { "$x": big }, 9999).out === null, "R28-01: vượt 1 ký tự -> từ chối");
    let built2 = 0;
    r = M5.expandTpl("chỉ toạ độ", { "$m": M5.lazy(() => { built2++; return "z"; }) }, 100);
    check(r.out === "chỉ toạ độ" && built2 === 0, "R28-01: mẫu không dùng biến danh sách -> không dựng danh sách");

    // trang mới (mẫu mặc định), dải màu RỖNG
    ls = mkStore();
    ls.m.moc_md_list = JSON.stringify(["5D0$+$0.0.5$3.3"]);
    (new Function(src))();
    globalThis.M6 = globalThis.MocMD;
    el("view").clientWidth = 400; el("zoom").value = "fit";
    M6.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    el("sx").value = "2"; el("sy").value = "3"; el("sw").value = "5"; el("sh").value = "5"; el("selApply").click();
    el("word").value = "A"; el("word").listeners.input();
    el("ranges").value = "";
    el("tplSel").value = "tpl1"; el("tplSel").listeners.change();
    check(el("tplMsg").textContent === "Đã sinh mã từ mẫu Nhận dạng chữ (Ocr) — thiếu dải màu hợp lệ — mã sẽ lỗi khi chạy" && el("tplMsg").className === "warn",
          "R28-04: thiếu dải màu -> cảnh báo (không báo thành công): " + el("tplMsg").textContent);
    el("word").value = ""; el("word").listeners.input();
    el("tplSel").value = "tpl2"; el("tplSel").listeners.change();
    check(/thiếu dải màu hợp lệ, chữ — mã sẽ lỗi khi chạy$/.test(el("tplMsg").textContent), "R28-04: FindStr thiếu dải màu + chữ: " + el("tplMsg").textContent);
    let nT = created.length;
    el("tplCopy").click();
    check(el("tplMsg").textContent === "Đã sao chép — thiếu dải màu hợp lệ, chữ — mã sẽ lỗi khi chạy" && el("tplMsg").className === "warn", "R28-04: sao chép vẫn kèm cảnh báo: " + el("tplMsg").textContent);
    el("ranges").value = "000000-101010"; el("word").value = "A"; el("word").listeners.input();
    el("tplSel").value = "tpl1"; el("tplSel").listeners.change();
    check(el("tplMsg").textContent === "Đã sinh mã từ mẫu Nhận dạng chữ (Ocr)" && el("tplMsg").className === "ok", "R28-04: đủ đầu vào -> ok");
    // R28-03: sao chép luôn sinh lại từ trạng thái hiện tại
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    check(el("tplOut").value.indexOf('local word, line = "A", "') >= 0, "ô 6 mặc định: chữ A: " + el("tplOut").value);
    el("word").value = "B"; el("word").listeners.input();
    nT = created.length;
    el("tplCopy").click();
    const ta = created.slice(nT).filter(e => e.tagName === "TEXTAREA").pop();
    check(ta && ta.value.indexOf('local word, line = "B", "') >= 0 && ta.value.indexOf('"A"') < 0 && el("tplOut").value === ta.value,
          "R28-03: đổi chữ rồi Sao chép -> chép mã MỚI (chữ B): " + (ta ? ta.value.slice(-60) : "không chép"));
    // R28-02: chữ chứa dấu đóng chuỗi dài / nháy / gạch chéo -> mã mặc định vẫn đúng cú pháp (Lua thật kiểm ở mdtpl)
    for (const w of ["a]]b", 'c]=]d"\\', "x]==]y", "--[["]) {
      el("newItem").click(); el("word").value = w; el("word").listeners.input(); el("add").click();
    }
    check(M6.state().list.length === 5, "thêm 4 mục chữ khó: " + M6.state().list.length + " " + el("glyphMsg").textContent);
    el("word").value = 'q]==]"\\'; el("word").listeners.input();
    el("mx").value = "1"; el("my").value = "2"; el("mw").value = "20"; el("mh").value = "9"; el("metaApply").click();
    for (const k of ["tpl1", "tpl2", "tpl3", "tpl4", "tpl5", "tpl6"]) {
      el("tplSel").value = k; el("tplSel").listeners.change();
      check(el("tplOut").value.length > 0, "sinh " + k);
      tplFx.push("C\t" + hexU8(el("tplOut").value) + "\tr28");
    }
    el("tplSel").value = "tpl4"; el("tplSel").listeners.change();
    check(/^local dm = require\("dm"\)\ndm\.LoadDict\(0, \[===\[\n/.test(el("tplOut").value), "R28-02: danh sách có ']]', ']=]', ']==]' -> mức [===[: " + el("tplOut").value.slice(0, 50));
    // R28-01 trên giao diện: mẫu lặp $lua:matrixList 4000 lần với danh sách ~42 nghìn ký tự -> từ chối, ô kết quả trống
    const many = [];
    for (let i = 0; i < 2500; i++) { many.push(("000" + i.toString(16)).slice(-4) + "$m$0.0.1$4.4"); }
    el("imp").value = many.join("\n"); el("impBtn").click();
    el("tplCode").value = "$lua:matrixList".repeat(4000); el("tplCode").listeners.input();
    el("tplGen").click();
    check(el("tplOut").value === "" && /^Mã sinh ra vượt 128 Mi ký tự — chưa sinh/.test(el("tplMsg").textContent) && el("tplMsg").className === "err",
          "R28-01: mẫu lặp danh sách -> từ chối, không giữ mã cũ: " + el("tplMsg").textContent);
    nT = created.length; el("tplCopy").click();
    check(created.slice(nT).filter(e => e.tagName === "TEXTAREA").length === 0, "R28-01: vượt trần -> không sao chép");
    confirmAnswers = [true]; el("tplReset").click();
    confirmAnswers = [true]; el("clear").click();

    // R28-05: tên PNG có nháy kép / nửa cặp thay thế -> từ chối
    for (const bad of ['sample"one', "\uD800x"]) {
      el("pngName").value = bad; el("pngDl").click();
      check(/^Tên tệp không hợp lệ \(không chứa \/ \\ " hoặc ký tự điều khiển/.test(el("pngMsg").textContent), "R28-05: tên PNG " + JSON.stringify(bad) + " -> lỗi");
    }
    // R28-06: lỗi dựng yêu cầu đồng bộ -> vẫn gọi done (nút không kẹt)
    let got = null;
    const nPut = calls.filter(c => c.method === "PUT").length;
    M6.putToDevice("T", "res/\uD800.txt", "x", "text/plain", (t, c) => { got = [t, c]; });
    check(got && got[0] === "Đường dẫn chứa ký tự không hợp lệ" && got[1] === "err" && calls.filter(c => c.method === "PUT").length === nPut, "R28-06: encodeURIComponent ném -> done(lỗi), không gửi");
    ss.m.moc_token = "TK"; ss.m.moc_role = "admin";
    el("newItem").click(); el("word").value = "A"; el("word").listeners.input(); el("add").click();
    el("savePath").value = "res/\uDC00.txt"; el("save").click();
    check(el("listMsg").textContent === "Đường dẫn lưu không hợp lệ" && el("save").disabled === false, "R28-06: đường dẫn lưu có nửa cặp lẻ -> lỗi, nút không kẹt");
    // R28-07: đổi ảnh giữa lúc kéo vùng tìm -> lần kéo bị huỷ
    el("mode").value = "meta"; el("mode").listeners.change();
    el("metaClear").click();
    cvFire("pointerdown", ev(100 + 15, 50 + 15));
    M6.setImage(IMG.W, IMG.H, IMG.px);
    cvFire("pointermove", ev(100 + 300, 50 + 120));
    check(M6.state().meta === null && M6.state().drag === null, "R28-07: ảnh mới -> lần kéo cũ không áp (meta null)");
    cvFire("pointerup", ev(100 + 300, 50 + 120));
    check(M6.state().meta === null, "R28-07: thả sau khi đổi ảnh -> không tạo vùng tìm");
    el("mode").value = "sel"; el("mode").listeners.change();
    el("sx").value = "2"; el("sy").value = "3"; el("sw").value = "5"; el("sh").value = "5"; el("selApply").click();
    // R28-10: lưu mẫu PNG thất bại -> báo
    lsFail = k => k === "moc_md_png_tpl";
    el("pngTpl").value = "x = '$imgFileBaseName'"; el("pngTpl").listeners.input();
    lsFail = null;
    check(el("pngMsg").textContent === "Không lưu được mẫu PNG vào bộ nhớ trình duyệt (đầy hoặc bị chặn)" && el("pngMsg").className === "err", "R28-10: mẫu PNG không lưu được -> báo");
    // R28-08: đổi tên trong lúc mã hoá PNG (toBlob bất đồng bộ) -> thông báo nêu tệp ĐÃ lưu, mã theo ô tên
    routes["PUT /api/file"] = () => resp(204, "", false);
    globalThis.toBlobDefer = [];
    el("pngName").value = "A1"; el("pngName").listeners.input();
    el("pngSave").click();
    el("pngName").value = "B1"; el("pngName").listeners.input();
    toBlobDefer.splice(0).forEach(f => f());
    el("pngName").value = "C1"; el("pngName").listeners.input();
    const nC = created.length;
    el("pngDl").click();
    el("pngName").value = "D1"; el("pngName").listeners.input();
    toBlobDefer.splice(0).forEach(f => f());
    globalThis.toBlobDefer = null;
    const a = created.slice(nC).find(e => e.tagName === "A");
    check(a && a.download === "C1.png" && el("pngMsg").textContent === "Đã tải C1.png (ô tên đã đổi — mã PNG bên dưới theo tên mới)" && el("pngCode").value === "x = 'D1'",
          "R28-08: tải: tệp C1, mã theo D1: " + el("pngMsg").textContent + " | " + el("pngCode").value);
  },
  () => {
    const pc = calls.filter(c => c.method === "PUT").pop();
    check(pc.url === "/api/file?path=" + encodeURIComponent("res/A1.png") && el("pngMsg").textContent === "Đã lưu res/A1.png (ô tên đã đổi — mã PNG bên dưới theo tên mới)"
          && el("pngCode").value === "x = 'D1'", "R28-08: lưu res/A1.png, thông báo nêu đổi tên: " + el("pngMsg").textContent);
    // R28-11: bản nháp mã quá dài không bị thay âm thầm
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    const saved = M6.state().tpls.tpl6.code;
    el("tplCode").value = "z".repeat(65537); el("tplCode").listeners.input();
    el("tplName").value = "Tên mới"; el("tplName").listeners.input();
    check(el("tplCode").value.length === 65537 && el("tplSel").children[5].textContent === "6. Tên mới" && M6.state().tpls.tpl6.name === "Tên mới",
          "R28-11: đổi tên giữ bản nháp mã (chỉ sửa nhãn)");
    const nq = confirms.length;
    confirmAnswers = [false];
    el("tplSel").value = "tpl1"; el("tplSel").listeners.change();
    check(confirms.length === nq + 1 && /^Bỏ bản nháp mã quá dài \(chưa lưu\) của mẫu "Tên mới"\?$/.test(confirms[nq]) && el("tplSel").value === "tpl6"
          && M6.state().tplCur === "tpl6" && el("tplCode").value.length === 65537, "R28-11: đổi ô + Huỷ -> ở lại, giữ bản nháp");
    confirmAnswers = [true];
    el("tplSel").value = "tpl1"; el("tplSel").listeners.change();
    check(M6.state().tplCur === "tpl1", "R28-11: đồng ý bỏ nháp -> đổi ô");
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    check(el("tplCode").value === saved && confirms.length === nq + 2, "R28-11: quay lại ô 6 -> mã đã lưu, không hỏi lại");
    el("tplSel").value = "tpl9"; el("tplSel").listeners.change();
    check(el("tplSel").value === "tpl6" && M6.state().tplCur === "tpl6", "ô lạ -> trả lựa chọn về ô hiện tại");
  },

  // ---------- R29: thao tác con trỏ có chủ, ngón treo, ngón thứ ba, cuộn khi thu nhỏ, sàn thu phóng, ô số trống/nháp, mẫu cũ ----------
  () => {
    const M7 = globalThis.MocMD, V = el("view");
    V.clientWidth = 400; V.clientHeight = 100; el("zoom").value = "fit";
    M7.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    el("mode").value = "sel"; el("mode").listeners.change();
    const T = (id, x, y, prim) => ({ pointerId: id, pointerType: "touch", isPrimary: !!prim, clientX: x, clientY: y, preventDefault() {} });
    const P = (gx, gy) => [100 + gx * 10 + 5, 50 + gy * 10 + 5];      // toạ độ màn hình của điểm ảnh (gx, gy)
    const S = () => { const q = M7.state().sel; return q ? [q.x, q.y, q.w, q.h].join() : "null"; };
    const idle = () => M7.state().drag === null && M7.state().pinch === null && Object.keys(M7.state().touches).length === 0;
    const setS = (x, y, w, h) => { [el("sx").value, el("sy").value, el("sw").value, el("sh").value] = [x, y, w, h].map(String); el("selApply").click(); };
    setS(2, 3, 5, 5);
    // R29-02: không bắt được con trỏ + nhấc ngoài ảnh (sự kiện chỉ tới window) -> vẫn kết thúc đúng
    const cap0 = el("cv").setPointerCapture;
    el("cv").setPointerCapture = () => { throw new Error("InvalidPointerId"); };
    cvFire("pointerdown", T(11, ...P(1, 1), true)); cvFire("pointermove", T(11, ...P(6, 4)));
    winFire("pointerup", T(11, ...P(6, 4)));
    el("cv").setPointerCapture = cap0;
    check(S() === "1,1,6,4" && idle(), "R29-02: không bắt được con trỏ, nhấc chỉ tới window -> vẫn chọn vùng, không ngón treo: " + S());
    el("cv").setPointerCapture = () => { throw new Error("InvalidPointerId"); };
    cvFire("pointerdown", T(10, ...P(2, 2), true)); cvFire("pointermove", T(10, ...P(9, 9)));
    winFire("pointercancel", T(10, ...P(9, 9)));
    el("cv").setPointerCapture = cap0;
    check(S() === "1,1,6,4" && idle(), "R29-02: không bắt được con trỏ, huỷ chỉ tới window -> huỷ kéo, vùng cũ: " + S());
    // mất hẳn tín hiệu nhấc -> lần chạm CHÍNH sau không thành véo; lần kéo treo bị huỷ (vùng cũ)
    setS(2, 3, 5, 5);
    cvFire("pointerdown", T(12, ...P(1, 1), true)); cvFire("pointermove", T(12, ...P(9, 9)));
    cvFire("pointerdown", T(13, ...P(3, 2), true));
    check(M7.state().pinch === null && M7.state().drag && M7.state().drag.id === 13 && S() === "2,3,5,5", "R29-02: chạm chính mới -> dọn lần kéo treo, không véo: " + S());
    cvFire("pointermove", T(13, ...P(5, 6))); cvFire("pointerup", T(13, ...P(5, 6)));
    check(S() === "3,2,3,5" && idle(), "R29-02: sau đó kéo bình thường: " + S());
    // véo mất cả hai tín hiệu nhấc -> chạm chính mới dọn véo
    cvFire("pointerdown", T(14, ...P(1, 1), true)); cvFire("pointerdown", T(15, ...P(9, 1)));
    check(M7.state().pinch !== null, "véo bắt đầu");
    cvFire("pointerdown", T(16, ...P(2, 2), true));
    check(M7.state().pinch === null && M7.state().drag && M7.state().drag.id === 16, "R29-02: véo treo + chạm chính mới -> kéo mới");
    cvFire("pointerup", T(16, ...P(4, 4)));
    check(S() === "2,2,3,3" && idle(), "R29-02: kéo sau véo treo: " + S());
    // đổi ảnh giữa lúc chạm -> dọn sạch; ngón khác (không chính) kéo bình thường, không thành véo
    cvFire("pointerdown", T(17, ...P(1, 1), true)); cvFire("pointermove", T(17, ...P(3, 3)));
    M7.setImage(IMG.W, IMG.H, IMG.px);
    check(idle(), "R29-02: đổi ảnh -> không còn ngón / kéo / véo");
    cvFire("pointerdown", T(18, ...P(2, 1))); cvFire("pointermove", T(18, ...P(4, 5))); cvFire("pointerup", T(18, ...P(4, 5)));
    check(M7.state().pinch === null && S() === "2,1,3,5" && idle(), "R29-02: sau đổi ảnh ngón khác kéo được: " + S());
    winFire("pointerup", T(17, ...P(3, 3)));
    check(S() === "2,1,3,5" && idle(), "nhấc ngón của ảnh cũ: không tác dụng");
    // cửa sổ mất tiêu điểm / trang bị ẩn giữa lúc kéo -> huỷ, vùng cũ
    setS(2, 3, 5, 5);
    cvFire("pointerdown", T(19, ...P(1, 1), true)); cvFire("pointermove", T(19, ...P(8, 8)));
    winFire("blur", {});
    check(S() === "2,3,5,5" && idle() && el("sx").value === 2, "R29-02: blur -> huỷ kéo, vùng cũ: " + S());
    cvFire("pointerdown", ev(...P(1, 1))); cvFire("pointermove", ev(...P(8, 8)));
    document.hidden = true; docListeners.visibilitychange();
    check(S() === "2,3,5,5" && idle(), "R29-02: trang bị ẩn -> huỷ kéo");
    document.hidden = false;
    cvFire("pointerdown", ev(...P(1, 1))); docListeners.visibilitychange();
    check(M7.state().drag && M7.state().drag.id === 1, "trang hiện (không ẩn) -> không huỷ");
    // chuột mất pointerup -> lần nhấn sau dọn rồi kéo mới
    cvFire("pointermove", ev(...P(8, 8)));
    cvFire("pointerdown", ev(...P(3, 3)));
    check(S() === "2,3,5,5", "R29-02: chuột nhấn lại -> lần kéo treo bị huỷ: " + S());
    cvFire("pointerup", ev(...P(5, 4)));
    check(S() === "3,3,3,2" && idle(), "R29-02: chuột kéo mới: " + S());

    // R29-03: ngón thứ ba không thay ngón véo (kể cả id nhỏ hơn), nhấc MỘT ngón véo (bất kỳ) -> hết véo
    setS(2, 3, 5, 5);
    for (const firstUp of [21, 22]) {
      el("zoom").value = "fit"; el("zoom").listeners.change();
      const s0 = M7.state().scale, other = firstUp === 21 ? 22 : 21;
      cvFire("pointerdown", T(21, 200, 100, true)); cvFire("pointerdown", T(22, 300, 100));
      cvFire("pointerdown", T(5, 450, 180)); cvFire("pointermove", T(5, 460, 190));
      check(M7.state().scale === s0 && M7.state().pinch && M7.state().pinch.a === 21 && M7.state().pinch.b === 22 && Object.keys(M7.state().touches).join() === "21,22",
            "R29-03: ngón thứ ba (id nhỏ hơn) chạm/di -> không đổi cặp véo, không phóng: " + M7.state().scale);
      cvFire("pointermove", T(22, 400, 100));
      check(Math.abs(M7.state().scale - 2 * s0) < 1e-9, "R29-03: véo theo đúng 2 ngón gốc (100 -> 200 = ×2): " + M7.state().scale);
      cvFire("pointerup", T(firstUp, 0, 0));
      check(M7.state().pinch === null, "R29-03: nhấc ngón véo " + firstUp + " trước -> hết véo");
      const s1 = M7.state().scale;
      cvFire("pointermove", T(5, 100, 100)); cvFire("pointermove", T(other, 480, 200));
      check(M7.state().scale === s1 && M7.state().drag === null && S() === "2,3,5,5", "R29-03: ngón còn lại + ngón thứ ba di -> không phóng, không kéo");
      cvFire("pointerup", T(5, 100, 100)); cvFire("pointerup", T(other, 480, 200));
      check(idle() && S() === "2,3,5,5", "R29-03: nhấc hết -> rảnh, vùng chọn không đổi: " + S());
    }
    cvFire("pointerdown", T(21, 200, 100, true)); cvFire("pointerdown", T(22, 300, 100)); cvFire("pointerdown", T(5, 450, 180));
    cvFire("pointerup", T(5, 450, 180)); cvFire("pointercancel", T(5, 450, 180));
    check(M7.state().pinch && M7.state().pinch.a === 21, "R29-03: nhấc / huỷ ngón thứ ba -> vẫn véo");
    cvFire("pointercancel", T(22, 300, 100));
    check(M7.state().pinch === null, "R29-03: huỷ một ngón véo -> hết véo");
    cvFire("pointerup", T(21, 200, 100)); cvFire("pointerup", T(22, 300, 100));
    check(idle(), "rảnh");

    // R29-04: lần kéo có chủ — con trỏ khác không chen vào / không thả / không huỷ hộ
    el("zoom").value = "fit"; el("zoom").listeners.change();
    const mouse = (x, y) => Object.assign(ev(x, y), { pointerType: "mouse" });
    cvFire("pointerdown", mouse(...P(1, 1)));
    cvFire("pointerdown", T(40, ...P(9, 9), true));
    cvFire("pointermove", T(40, ...P(12, 12)));
    cvFire("pointerup", T(40, ...P(12, 12)));
    check(M7.state().drag && M7.state().drag.id === 1 && S() === "2,3,5,5", "R29-04: chạm giữa lúc kéo chuột -> bỏ qua: " + S());
    cvFire("pointercancel", T(40, 0, 0));
    check(M7.state().drag && M7.state().drag.id === 1, "R29-04: huỷ con trỏ khác -> không huỷ lần kéo");
    cvFire("pointermove", mouse(...P(4, 6))); cvFire("pointerup", mouse(...P(4, 6)));
    check(S() === "1,1,4,6" && idle(), "R29-04: chuột thả -> vùng theo chuột: " + S());
    el("loupeOn").checked = true; el("loupeOn").listeners.change();
    const lpA = el("loupe").ctxLog.length;
    cvFire("pointerdown", T(41, ...P(2, 2), true));
    check(el("loupe").ctxLog.length > lpA, "R30-04: kính lúp bật: ngón chủ chạm -> có vẽ (đối chứng dương)");
    const pix0 = el("pix").textContent, lp0 = el("loupe").ctxLog.length;
    cvFire("pointermove", mouse(...P(20, 10)));
    check(S() === "1,1,4,6" && el("pix").textContent === pix0 && pix0.indexOf("2, 2 =") === 0 && el("loupe").ctxLog.length === lp0,
          "R29-04: chuột rê giữa lúc kéo chạm -> không đổi vùng / ô điểm ảnh / kính lúp: " + S() + " | " + el("pix").textContent);
    cvFire("pointerdown", mouse(...P(9, 9)));
    cvFire("pointercancel", mouse(0, 0)); cvFire("pointerup", mouse(...P(20, 10)));
    check(M7.state().drag && M7.state().drag.id === 41 && S() === "1,1,4,6", "R29-04: chuột nhấn / huỷ / thả -> không đụng lần kéo chạm");
    const lp1 = el("loupe").ctxLog.length;
    cvFire("pointermove", T(41, ...P(5, 3)));
    check(el("loupe").ctxLog.length > lp1, "R30-04: ngón chủ di -> kính lúp vẽ lại (đối chứng dương)");
    cvFire("pointerup", T(41, ...P(5, 3)));
    el("loupeOn").checked = false; el("loupeOn").listeners.change();
    check(S() === "2,2,4,2" && idle(), "R29-04: ngón thả -> vùng theo ngón: " + S());
    el("mode").value = "pick"; el("mode").listeners.change();
    el("ranges").value = "";
    cvFire("pointerdown", T(43, ...P(27, 6), true));
    cvFire("pointerup", mouse(...P(26, 5)));
    check(el("ranges").value === "" && M7.state().drag && M7.state().drag.id === 43, "R29-04: lấy màu: chuột thả -> không thêm màu");
    cvFire("pointerup", T(43, ...P(27, 6)));
    check(el("ranges").value.split("\n").length === 1 && el("ranges").value !== "" && idle(), "R29-04: ngón thả -> thêm đúng một màu: " + JSON.stringify(el("ranges").value));
    el("mode").value = "sel"; el("mode").listeners.change();

    // R29-05: thu nhỏ khi đã cuộn sát mép — mô phỏng trình duyệt kẹp vị trí cuộn theo cỡ ảnh
    let slv = 0, stv = 0;
    const maxL = () => Math.max(0, parseFloat(el("cv").style.width) - V.clientWidth), maxT = () => Math.max(0, parseFloat(el("cv").style.height) - V.clientHeight);
    Object.defineProperty(V, "scrollLeft", { configurable: true, get() { return Math.min(slv, maxL()); }, set(v) { slv = Math.max(0, Math.min(v, maxL())); } });
    Object.defineProperty(V, "scrollTop", { configurable: true, get() { return Math.min(stv, maxT()); }, set(v) { stv = Math.max(0, Math.min(v, maxT())); } });
    el("zoom").value = "16"; el("zoom").listeners.change();          // ảnh 640×256 trong khung 400×100
    V.scrollLeft = 1e9; V.scrollTop = 1e9;
    check(V.scrollLeft === 240 && V.scrollTop === 156, "mô phỏng cuộn kẹp: " + V.scrollLeft + "," + V.scrollTop);
    el("cv").rect = { left: -240, top: -156, width: 640, height: 256 };
    V.listeners.wheel({ deltaY: 1, clientX: 400, clientY: 100, preventDefault() {} });    // con trỏ ở góc phải dưới = điểm ảnh (40, 16)
    check(Math.abs(M7.state().scale - 14.4) < 1e-9 && Math.abs(V.scrollLeft - 176) < 1e-9 && Math.abs(V.scrollTop - 130.4) < 1e-9,
          "R29-05: thu nhỏ sát mép -> cuộn 176, 130,4: " + V.scrollLeft + "," + V.scrollTop);
    check(Math.abs((400 + V.scrollLeft) / M7.state().scale - 40) < 1e-9 && Math.abs((100 + V.scrollTop) / M7.state().scale - 16) < 1e-9,
          "R29-05: điểm ảnh dưới con trỏ đứng yên (40, 16)");
    delete V.scrollLeft; delete V.scrollTop; V.scrollLeft = 0; V.scrollTop = 0;
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };

    // R29-06: ảnh rất rộng (vừa khung 0,05×): thu nhỏ không làm to ra; phóng to đi từng nấc
    el("zoom").value = "fit";
    M7.setImage(8000, 2, new Uint8ClampedArray(8000 * 2 * 4).fill(255));
    const wz = dy => V.listeners.wheel({ deltaY: dy, clientX: 100, clientY: 10, preventDefault() {} });
    check(M7.state().scale === 0.05, "vừa khung ảnh rộng 8000 = 0,05×: " + M7.state().scale);
    wz(1);
    check(M7.state().scale === 0.05, "R29-06: thu nhỏ từ 0,05× -> giữ 0,05× (không nhảy lên 0,1×): " + M7.state().scale);
    wz(-1);
    check(Math.abs(M7.state().scale - 0.055) < 1e-12, "R29-06: phóng to từ 0,05× -> 0,055×: " + M7.state().scale);
    wz(1);
    check(Math.abs(M7.state().scale - 0.05) < 1e-12, "R29-06: thu nhỏ lại -> 0,05× (vừa khung): " + M7.state().scale);
    V.clientWidth = 800;                                             // khung rộng ra (vừa khung = 0,1×) mà ảnh vẫn 0,05×
    wz(1);
    check(Math.abs(M7.state().scale - 0.05) < 1e-12, "R29-06: khung rộng ra rồi thu nhỏ -> giữ 0,05× (không to lên 0,1×): " + M7.state().scale);
    V.clientWidth = 400;

    // R29-08: phóng không ghi đè ô số đang sửa; vùng trống -> ô số trống (huỷ kéo / xoá / ảnh mới)
    el("zoom").value = "fit";
    M7.setImage(IMG.W, IMG.H, IMG.px);
    el("mx").value = "1"; el("my").value = "1"; el("mw").value = "2"; el("mh").value = "2"; el("metaApply").click(); setS(1, 1, 2, 2);
    check(el("mw").value === 2 && el("sw").value === 2, "đặt vùng tìm + vùng chọn");
    M7.setImage(IMG.W, IMG.H, IMG.px);
    check(["mx", "my", "mw", "mh", "sx", "sy", "sw", "sh"].every(id => el(id).value === ""), "R29-08: ảnh mới -> ô số vùng chọn / vùng tìm trống");
    el("mx").value = "3"; el("my").value = "4"; el("mw").value = "10"; el("mh").value = "6"; el("metaApply").click();
    setS(2, 3, 5, 5);
    el("mx").value = "7"; el("sw").value = "9";
    wz(-1); el("zoomIn").click();
    check(el("mx").value === "7" && el("sw").value === "9" && M7.state().meta.x === 3 && M7.state().sel.w === 5, "R29-08: phóng -> giữ ô số đang sửa (chưa áp)");
    el("metaClear").click();
    check(["mx", "my", "mw", "mh"].every(id => el(id).value === ""), "R29-08: xoá vùng tìm -> ô số trống");
    el("mode").value = "meta"; el("mode").listeners.change();
    cvFire("pointerdown", ev(...P(1, 1))); cvFire("pointermove", ev(...P(6, 6)));
    check(el("mw").value === 6, "kéo vùng tìm -> ô số theo vùng tạm");
    cvFire("pointercancel", ev(0, 0));
    check(M7.state().meta === null && ["mx", "my", "mw", "mh"].every(id => el(id).value === ""), "R29-08: huỷ kéo vùng tìm (chưa có vùng) -> ô số trống, không để nháp");
    el("metaApply").click();
    check(M7.state().meta === null && el("selMsg").textContent === "Nhập đủ 4 số nguyên: X, Y, Rộng, Cao", "R29-08: Đặt sau khi huỷ -> không áp vùng bỏ dở");
    el("mode").value = "sel"; el("mode").listeners.change();
    M7.setImage(IMG.W, IMG.H, IMG.px);
    cvFire("pointerdown", ev(...P(1, 1))); cvFire("pointermove", ev(...P(6, 6))); winFire("blur", {});
    check(M7.state().sel === null && ["sx", "sy", "sw", "sh"].every(id => el(id).value === ""), "R29-08: huỷ kéo vùng chọn (chưa có vùng) -> ô số trống");

    // R29-09: nút −/+ phóng quanh giữa khung (dùng được bằng bàn phím); mục "—" bật khi đã có mức tuỳ chỉnh
    el("zoom").value = "fit"; el("zoom").listeners.change();
    el("zoomIn").click();
    check(Math.abs(M7.state().scale - 11) < 1e-9 && el("zoom").value === "c" && el("zoomC").disabled === false && el("zoomC").textContent === "1100 %",
          "R29-09: nút + -> ×1,1, mục tuỳ chỉnh bật: " + M7.state().scale);
    el("zoomOut").click();
    check(Math.abs(M7.state().scale - 9.9) < 1e-9, "R29-09: nút − -> ×0,9: " + M7.state().scale);

    // R29-10: về mặc định mà không lưu được -> báo lỗi (không bị thông báo sinh mã che)
    el("tplSel").value = "tpl6"; el("tplSel").listeners.change();
    el("tplCode").value = "-- riêng $word"; el("tplCode").listeners.input();
    lsFail = k => k === "moc_md_tpl";
    confirmAnswers = [true]; el("tplReset").click();
    lsFail = null;
    check(el("tplMsg").className === "err" && /^Đã đưa về mặc định nhưng KHÔNG lưu được vào bộ nhớ trình duyệt/.test(el("tplMsg").textContent)
          && JSON.parse(ls.m.moc_md_tpl).tpl6.code === "-- riêng $word", "R29-10: về mặc định mà không lưu được -> báo lỗi: " + el("tplMsg").textContent);

    // R29-01: cấu hình mẫu bản FA17c (lưu đủ 6 ô, mã mặc định cũ dùng [==[…]==] cố định)
    const LEG = {
      tpl1: '-- Nhận dạng chữ trong vùng tìm bằng từ điển đang dựng\nlocal dm = require("dm")\ndm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)\n'
        + 'local text, boxes = dm.Ocr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, "$colorRange", 0.9)\nnLog("Ocr", text)',
      tpl2: '-- Tìm chữ đang soạn trong vùng tìm\nlocal dm = require("dm")\ndm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)\n'
        + 'local found, x, y, boxes = dm.FindStr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, [==[$word]==], "$colorRange", 0.9)\n'
        + 'if found then nLog("FindStr", x, y) end',
      tpl3: '-- Tìm đúng mẫu đang soạn (không cần nạp từ điển)\nlocal dm = require("dm")\n'
        + 'local found, x, y, word = dm.FindMatrix($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, [==[$matrix]==], "$colorRange", 0.9)\n'
        + 'if found then nLog("FindMatrix", word, x, y) end',
      tpl4: 'local dm = require("dm")\ndm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)',
      tpl6: '-- Tự soạn: $word | $matrix | $colorRange | $metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom',
    };
    const D0 = M7.loadTpls(null).tpls, legacyCfg = {};
    for (const k of Object.keys(D0)) { legacyCfg[k] = { name: D0[k].name, code: LEG[k] || D0[k].code }; }
    legacyCfg.tpl2.name = "Tìm của tôi"; legacyCfg.tpl4.code = "print(1) -- $word";
    const legacyJSON = JSON.stringify(legacyCfg), sparse = JSON.stringify({ tpl2: { name: "Tìm của tôi" }, tpl4: { code: "print(1) -- $word" } });
    let L = M7.loadTpls(legacyJSON);
    check(L.bad === 0 && L.mig === 4 && ["tpl1", "tpl2", "tpl3", "tpl6"].every(k => L.tpls[k].code === D0[k].code) && L.tpls.tpl2.name === "Tìm của tôi"
          && L.tpls.tpl4.code === "print(1) -- $word" && L.tpls.tpl5.code === D0.tpl5.code, "R29-01: mã mặc định cũ -> mặc định mới (giữ tên + mã tự sửa): mig " + L.mig);
    check(M7.tplStore(L.tpls) === sparse, "R29-01: lưu thưa: " + M7.tplStore(L.tpls));
    L = M7.loadTpls(JSON.stringify({ tpl1: { code: LEG.tpl1 + " " } }));
    check(L.mig === 0 && L.tpls.tpl1.code === LEG.tpl1 + " ", "R29-01: mã cũ đã sửa (dù một ký tự) -> giữ nguyên");
    L = M7.loadTpls(JSON.stringify({ tpl2: { name: "X" }, tpl3: {}, tpl4: { code: 5 }, tpl5: [], tpl6: { name: "" } }));
    check(L.bad === 3 && L.tpls.tpl2.name === "X" && L.tpls.tpl2.code === D0.tpl2.code && L.tpls.tpl3.code === D0.tpl3.code && L.tpls.tpl4.code === D0.tpl4.code
          && L.tpls.tpl6.name === D0.tpl6.name, "R29-01: ô thiếu trường -> mặc định trường đó; trường sai / mảng -> hỏng: " + L.bad);
    // mở trang với cấu hình cũ: ghi lại dạng thưa; mã sinh ra (chữ / danh sách chứa "]==]") dịch được bằng Lua thật (mdtpl)
    ls = mkStore();
    ls.m.moc_md_tpl = legacyJSON;
    ls.m.moc_md_list = JSON.stringify(["5D0$+$0.0.5$3.3"]);
    ls.m.moc_md_ranges = "000000-101010";
    el("tplMsg").textContent = "";
    (new Function(src))();
    const M8 = globalThis.MocMD;
    check(ls.m.moc_md_tpl === sparse && el("tplMsg").textContent === "", "R29-01: mở trang -> ghi lại dạng thưa (hết mã cũ): " + ls.m.moc_md_tpl);
    V.clientWidth = 400; el("zoom").value = "fit";
    M8.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    setS(2, 3, 5, 5);
    for (const w of ["x]==]y", "a]]b"]) { el("newItem").click(); el("word").value = w; el("word").listeners.input(); el("add").click(); }
    check(M8.state().list.length === 3, "R29-01: danh sách có mục chứa ']==]': " + M8.state().list.length);
    el("word").value = 'q]==]"\\'; el("word").listeners.input();
    el("mx").value = "1"; el("my").value = "2"; el("mw").value = "20"; el("mh").value = "9"; el("metaApply").click();
    for (const k of ["tpl1", "tpl2", "tpl3", "tpl4", "tpl5", "tpl6"]) {
      el("tplSel").value = k; el("tplSel").listeners.change();
      check(el("tplOut").value.length > 0, "R29-01: sinh " + k);
      tplFx.push("C\t" + hexU8(el("tplOut").value) + "\tr29");
    }
    check(el("tplSel").children[1].textContent === "2. Tìm của tôi", "R29-01: giữ tên người dùng đặt");
    tplFx.push("X\t" + hexU8(M8.applyTpl(LEG.tpl2, M8.tplVars())) + "\tr29");     // đối chứng: mã cũ với cùng dữ liệu -> lỗi cú pháp
  },

  // ---------- R30: chuột mất tín hiệu nhả, huỷ kéo khi dải màu tính lại trễ, phóng giữa lúc véo, định tuyến bắt con trỏ ----------
  () => {
    // R30-05: một lần nạp trang đăng ký mỗi bộ nghe ĐÚNG một lần (window theo pha; phần tử theo id)
    const regMark = winRegLog.length, elMark = elRegLog.length;
    ls = mkStore();
    ls.m.moc_md_ranges = "000000-101010";
    (new Function(src))();
    const regs = winRegLog.slice(regMark), eregs = elRegLog.slice(elMark);
    check(new Set(regs).size === regs.length && ["pointerdown@bắt", "pointermove@nổi", "pointerup@nổi", "pointercancel@nổi", "blur@nổi"].every(r => regs.includes(r))
          && !regs.includes("pointerdown@nổi"), "R30-05: window: mỗi sự kiện một bộ nghe mỗi pha: " + regs.join());
    check(eregs.length > 30 && new Set(eregs).size === eregs.length, "R30-05: phần tử: không đăng ký trùng: " + eregs.filter((x, i) => eregs.indexOf(x) !== i).join());
    const M = globalThis.MocMD, V = el("view");
    V.clientWidth = 400; el("zoom").value = "fit";
    M.setImage(IMG.W, IMG.H, IMG.px);
    el("cv").rect = { left: 100, top: 50, width: 400, height: 160 };
    el("mode").value = "sel"; el("mode").listeners.change();
    const T = (id, x, y, prim) => ({ pointerId: id, pointerType: "touch", isPrimary: !!prim, clientX: x, clientY: y, preventDefault() {} });
    const P = (gx, gy) => [100 + gx * 10 + 5, 50 + gy * 10 + 5];
    const S = () => { const q = M.state().sel; return q ? [q.x, q.y, q.w, q.h].join() : "null"; };
    const idle = () => M.state().drag === null && M.state().pinch === null && Object.keys(M.state().touches).length === 0;
    const setS = (x, y, w, h) => { [el("sx").value, el("sy").value, el("sw").value, el("sh").value] = [x, y, w, h].map(String); el("selApply").click(); };
    const mouse = (x, y) => Object.assign(ev(x, y), { pointerType: "mouse" });
    const mb = (x, y, b) => Object.assign(ev(x, y), { pointerType: "mouse", buttons: b });
    const G = () => gridStr(M.state().grid);

    // R30-01: chuột mất pointerup — rê KHÔNG giữ nút -> huỷ; nhấn ở ô khác -> pha bắt dọn TRƯỚC khi thả
    setS(2, 3, 5, 5);
    cvFire("pointerdown", mb(...P(1, 1), 1)); cvFire("pointermove", mb(...P(8, 8), 1));
    check(S() === "1,1,8,8" && M.state().drag, "kéo chuột (giữ nút) -> vùng tạm");
    winFire("pointermove", mb(700, 400, 0));
    check(S() === "2,3,5,5" && idle(), "R30-01: rê không giữ nút (đã nhả ngoài trình duyệt) -> huỷ lần kéo, vùng cũ: " + S());
    cvFire("pointerdown", mb(...P(1, 1), 1)); cvFire("pointermove", mb(...P(7, 9), 1));
    check(S() === "1,1,7,9" && M.state().drag, "R31-04: lần kéo chuột mới đang xem trước");
    elFire("word", "pointerdown", mb(700, 400, 1));
    check(S() === "2,3,5,5" && idle(), "R31-04: nhấn ở ô chữ (không có lần rê 0 nút) -> pha bắt dọn NGAY, vùng cũ: " + S());
    elFire("word", "pointerup", mb(700, 400, 0));
    check(S() === "2,3,5,5" && idle(), "R30-01: nhả ở ô chữ -> không thả hộ");
    el("mode").value = "pick"; el("mode").listeners.change(); el("ranges").value = "";
    cvFire("pointerdown", mouse(...P(27, 6)));
    elFire("word", "pointerdown", mouse(700, 400)); elFire("word", "pointerup", mouse(700, 400));
    check(el("ranges").value === "" && idle(), "R30-01: lấy màu treo + nhấn/thả ở ô khác -> không thêm màu: " + JSON.stringify(el("ranges").value));
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
    el("mode").value = "sel"; el("mode").listeners.change();
    // trộn loại: chuột / ngón KHÔNG chính ở ô khác giữa lúc kéo chạm -> giữ lần kéo chạm
    setS(2, 3, 5, 5);
    cvFire("pointerdown", T(50, ...P(1, 1), true));
    elFire("word", "pointerdown", mouse(700, 400)); elFire("word", "pointerup", mouse(700, 400));
    elFire("word", "pointerdown", T(51, 700, 400));
    check(M.state().drag && M.state().drag.id === 50, "R30-01: chuột / ngón không chính ở ô khác -> giữ lần kéo chạm");
    cvFire("pointermove", T(50, ...P(3, 4))); cvFire("pointerup", T(50, ...P(3, 4)));
    elFire("word", "pointerup", T(51, 700, 400));
    check(S() === "1,1,3,4" && idle(), "R30-01: ngón thả -> vùng theo ngón: " + S());
    // ngón CHÍNH mới ở ô khác (ngón cũ đã nhấc mà mất tín hiệu) -> dọn lần kéo chạm treo
    cvFire("pointerdown", T(52, ...P(5, 5), true)); cvFire("pointermove", T(52, ...P(9, 9)));
    elFire("word", "pointerdown", T(53, 700, 400, true)); elFire("word", "pointerup", T(53, 700, 400));
    check(S() === "1,1,3,4" && idle(), "R30-01: ngón chính mới ở ô khác -> dọn lần kéo chạm treo: " + S());
    // giữ nút suốt lần kéo (buttons = 1) -> vẫn kéo bình thường
    cvFire("pointerdown", mb(...P(2, 2), 1)); winFire("pointermove", mb(...P(6, 7), 1)); winFire("pointerup", mb(...P(6, 7), 0));
    check(S() === "2,2,5,6" && idle(), "R30-01: giữ nút khi di -> kéo bình thường: " + S());

    // R30-02: dải màu đổi (tính lại trễ 250 ms) giữa lúc kéo rồi HUỶ -> lưới theo vùng ĐÃ khôi phục (không theo vùng tạm)
    for (const how of ["cancel", "blur", "pinch"]) {
      el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
      setS(2, 3, 5, 5);
      check(G() === ".###./#...#/#####/#...#/#...#", "vùng (2,3) đã xử lý = chữ A (dải màu đen): " + G());
      const gA = G();
      el("ranges").value = "FF0000-101010"; el("ranges").listeners.input();      // chỉ đỏ — chưa tính (hẹn 250 ms)
      if (how === "pinch") { cvFire("pointerdown", T(70, ...P(26, 5), true)); cvFire("pointermove", T(70, ...P(28, 7))); }
      else { cvFire("pointerdown", mb(...P(26, 5), 1)); cvFire("pointermove", mb(...P(28, 7), 1)); }
      check(S() === "26,5,3,3", "vùng tạm ở ô đỏ (" + how + ")");
      runTimers();                                                                // tính lại GIỮA lúc kéo
      check(G() === gA && S() === "26,5,3,3" && M.state().msk[5 * IMG.W + 26] === 1 && M.state().msk[3 * IMG.W + 3] === 0,
            "R31-03 (" + how + "): tính lại giữa lúc kéo -> mặt nạ mới, lưới VẪN theo vùng đã đặt (không dựng từ vùng tạm): " + G());
      if (how === "cancel") { winFire("pointercancel", mb(0, 0, 0)); }
      if (how === "blur") { winFire("blur", {}); }
      if (how === "pinch") { cvFire("pointerdown", T(71, ...P(35, 5))); cvFire("pointerup", T(70, 0, 0)); cvFire("pointerup", T(71, 0, 0)); }
      const want = gridStr(M.cut(M.state().msk, IMG.W, M.state().sel));
      check(S() === "2,3,5,5" && G() === want && G() !== gA && G().split("/").length === 5 && !/#/.test(G()),
            "R30-02 (" + how + "): huỷ -> lưới theo vùng khôi phục với dải màu MỚI (5×5 rỗng, không phải 3×3 đỏ): " + G());
    }
    // thả (không huỷ) sau khi tính lại giữa lúc kéo -> lưới theo vùng mới, dải màu mới
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
    setS(2, 3, 5, 5);
    el("ranges").value = "FF0000-101010"; el("ranges").listeners.input();
    cvFire("pointerdown", mb(...P(26, 5), 1)); cvFire("pointermove", mb(...P(28, 7), 1));
    const gC = G();
    runTimers();
    check(G() === gC && gC === ".###./#...#/#####/#...#/#...#", "R31-03: thả — giữa chừng lưới chưa đổi theo vùng tạm: " + G());
    cvFire("pointerup", mb(...P(28, 7), 0));
    check(S() === "26,5,3,3" && G() === "###/###/###", "R30-02: thả -> lưới vùng mới, dải màu mới: " + G());
    // lưới sửa tay (fromSel = false) KHÔNG bị thay khi huỷ
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();
    setS(2, 3, 5, 5);
    el("bitCv").rect = { left: 0, top: 0, width: 100, height: 100 };
    el("bitCv").listeners.click({ clientX: 5, clientY: 5 });
    const gMan = G();
    el("ranges").value = "FF0000-101010"; el("ranges").listeners.input();
    cvFire("pointerdown", mb(...P(26, 5), 1)); cvFire("pointermove", mb(...P(28, 7), 1));
    runTimers();
    winFire("pointercancel", mb(0, 0, 0));
    check(S() === "2,3,5,5" && G() === gMan, "R30-02: lưới sửa tay giữ nguyên khi huỷ kéo: " + G());
    el("ranges").value = "000000-101010"; el("ranges").listeners.input(); runTimers();

    // R30-03: phóng bằng nút / ô chọn / bánh xe giữa lúc véo -> mốc véo đặt lại (lần di sau không hoàn tác)
    el("zoom").value = "fit"; el("zoom").listeners.change();
    cvFire("pointerdown", T(60, 200, 100, true)); cvFire("pointerdown", T(61, 300, 100));
    el("zoomIn").click();
    check(Math.abs(M.state().scale - 11) < 1e-9 && M.state().pinch, "nút + giữa lúc véo: 11×");
    cvFire("pointermove", T(61, 300, 101));
    check(Math.abs(M.state().scale - 11) < 0.01, "R30-03: di ngón véo sau khi bấm + -> giữ ~11× (không về 10×): " + M.state().scale);
    el("zoom").value = "4"; el("zoom").listeners.change();
    cvFire("pointermove", T(61, 300, 100));
    check(Math.abs(M.state().scale - 4) < 0.01, "R30-03: chọn 4× giữa lúc véo -> giữ 4×: " + M.state().scale);
    V.listeners.wheel({ deltaY: -1, clientX: 250, clientY: 100, preventDefault() {} });
    cvFire("pointermove", T(61, 300, 100));
    check(Math.abs(M.state().scale - 4.4) < 0.01, "R30-03: bánh xe giữa lúc véo -> giữ 4,4×: " + M.state().scale);
    cvFire("pointermove", T(61, 400, 100));
    check(Math.abs(M.state().scale - 8.8) < 0.01, "R30-03: véo ×2 từ mốc mới -> 8,8×: " + M.state().scale);
    cvFire("pointerup", T(60, 200, 100)); cvFire("pointerup", T(61, 400, 100));
    check(idle(), "rảnh sau véo");
    // véo vượt trần 20× rồi trở lại khoảng cách đầu -> về đúng tỉ lệ đầu (tỉ lệ tuyệt đối theo mốc, không cộng dồn)
    el("zoom").value = "fit"; el("zoom").listeners.change();
    cvFire("pointerdown", T(62, 200, 100, true)); cvFire("pointerdown", T(63, 300, 100));
    cvFire("pointermove", T(63, 500, 100));
    check(M.state().scale === 20, "véo ×3 -> chạm trần 20×");
    cvFire("pointermove", T(63, 300, 100));
    check(Math.abs(M.state().scale - 10) < 1e-9, "R30-03: véo về khoảng cách đầu -> về 10× (mốc không đổi theo chính lần véo): " + M.state().scale);
    cvFire("pointerup", T(62, 0, 0)); cvFire("pointerup", T(63, 0, 0));

    // R30-05: bắt con trỏ THÀNH CÔNG: di/thả ngoài ảnh vẫn giao cho canvas, thả nhả bắt; THẤT BẠI: chỉ tới phần tử dưới con trỏ + window
    el("zoom").value = "fit"; el("zoom").listeners.change();
    cvFire("pointerdown", mb(...P(1, 1), 1));
    check(captured[1] === el("cv"), "R30-05: bắt con trỏ thành công");
    let dm = dispatchLog.length;
    outFire("pointermove", mb(700, 400, 1), "word");
    check(S() === "1,1,39,15" && M.state().drag && M.state().drag.m === "sel", "R32-01: đã bắt -> di ngoài ảnh: xem trước tới mép NGAY (trước khi thả): " + S());
    outFire("pointerup", mb(700, P(0, 7)[1], 0), "word");
    check(dispatchLog.slice(dm).join() === "pointermove>cv,pointerup>cv", "R31-02: đã bắt -> di/thả ngoài ảnh giao cho canvas: " + dispatchLog.slice(dm).join());
    check(S() === "1,1,39,7" && idle() && captured[1] === undefined, "R30-05/R32-01: thả ngoài ảnh (hàng 7, khác lúc di) khi đã bắt -> vùng theo điểm thả, nhả bắt: " + S());
    const cap0 = el("cv").setPointerCapture;
    el("cv").setPointerCapture = () => { throw new Error("InvalidPointerId"); };
    cvFire("pointerdown", mb(...P(2, 2), 1));
    el("cv").setPointerCapture = cap0;
    check(captured[1] === undefined, "bắt thất bại");
    dm = dispatchLog.length;
    outFire("pointermove", mb(700, 400, 1), "word");
    check(S() === "2,2,38,14" && M.state().drag && M.state().drag.m === "sel", "R32-01: bắt thất bại -> di ngoài ảnh vẫn tới window: xem trước tới mép NGAY: " + S());
    outFire("pointerup", mb(700, P(0, 9)[1], 0), "word");
    check(dispatchLog.slice(dm).join() === "pointermove>word,pointerup>word", "R31-02: bắt thất bại -> di/thả tới phần tử dưới con trỏ (rồi window): " + dispatchLog.slice(dm).join());
    check(S() === "2,2,38,8" && idle(), "R30-05/R32-01: bắt thất bại -> thả ngoài ảnh (hàng 9) vẫn tới window, vùng theo điểm thả: " + S());
  },

  // ---------- R31: chỉ nút chính bắt đầu kéo; bút; thiếu thuộc tính buttons ----------
  () => {
    const M = globalThis.MocMD;
    const P = (gx, gy) => [100 + gx * 10 + 5, 50 + gy * 10 + 5];
    const S = () => { const q = M.state().sel; return q ? [q.x, q.y, q.w, q.h].join() : "null"; };
    const idle = () => M.state().drag === null && M.state().pinch === null && Object.keys(M.state().touches).length === 0;
    const setS = (x, y, w, h) => { [el("sx").value, el("sy").value, el("sw").value, el("sh").value] = [x, y, w, h].map(String); el("selApply").click(); };
    const T = (id, x, y, prim) => ({ pointerId: id, pointerType: "touch", isPrimary: !!prim, clientX: x, clientY: y, preventDefault() {} });
    const pt = (type, id, x, y, extra) => Object.assign({ pointerId: id, pointerType: type, isPrimary: true, clientX: x, clientY: y, preventDefault() {} }, extra || {});
    el("mode").value = "sel"; el("mode").listeners.change();
    setS(2, 3, 5, 5);
    // R31-01: nút phải chuột / nút thân bút không bắt đầu kéo (chọn vùng, vùng tìm, lấy màu)
    for (const mode of ["sel", "meta", "pick"]) {
      el("mode").value = mode; el("mode").listeners.change();
      const meta0 = M.state().meta, rg0 = el("ranges").value;
      for (const e of [pt("mouse", 1, ...P(1, 1), { button: 2, buttons: 2 }), pt("pen", 9, ...P(1, 1), { button: 5, buttons: 32 }), pt("pen", 9, ...P(1, 1), { button: 2, buttons: 2 })]) {
        cvFire("pointerdown", e);
        check(idle(), "R31-01 (" + mode + "): nút " + e.button + " của " + e.pointerType + " -> không bắt đầu kéo");
        winFire("pointermove", Object.assign({}, e, { clientX: P(27, 6)[0], clientY: P(27, 6)[1] }));
        cvFire("pointerup", Object.assign({}, e, { clientX: P(27, 6)[0], clientY: P(27, 6)[1] }));
      }
      check(S() === "2,3,5,5" && M.state().meta === meta0 && el("ranges").value === rg0, "R31-01 (" + mode + "): nút phụ không đổi vùng / vùng tìm / dải màu");
    }
    el("mode").value = "sel"; el("mode").listeners.change();
    // nút chính (button 0) của chuột và bút vẫn kéo được
    cvFire("pointerdown", pt("mouse", 1, ...P(1, 1), { button: 0, buttons: 1 })); cvFire("pointerup", pt("mouse", 1, ...P(3, 2), { button: 0, buttons: 0 }));
    check(S() === "1,1,3,2" && idle(), "R31-01: chuột nút trái -> kéo được: " + S());
    cvFire("pointerdown", pt("pen", 9, ...P(2, 2), { button: 0, buttons: 1 })); cvFire("pointerup", pt("pen", 9, ...P(4, 4), { button: 0, buttons: 0 }));
    check(S() === "2,2,3,3" && idle(), "R31-01: bút chạm -> kéo được: " + S());
    // nút phải khi còn lần kéo chuột treo -> vẫn dọn (pha bắt), không bắt đầu kéo mới
    setS(2, 3, 5, 5);
    cvFire("pointerdown", pt("mouse", 1, ...P(1, 1), { button: 0, buttons: 1 })); cvFire("pointermove", pt("mouse", 1, ...P(6, 6), { buttons: 1 }));
    cvFire("pointerdown", pt("mouse", 1, ...P(9, 9), { button: 2, buttons: 2 }));
    check(S() === "2,3,5,5" && idle(), "R31-01: nút phải khi lần kéo trái treo -> dọn lần treo, không kéo mới: " + S());
    // R31-05: bút chạm rồi rê (buttons 0) -> huỷ; thiếu thuộc tính buttons -> vẫn kéo (chuột và bút)
    cvFire("pointerdown", pt("pen", 9, ...P(1, 1), { button: 0, buttons: 1 })); cvFire("pointermove", pt("pen", 9, ...P(4, 4), { buttons: 1 }));
    check(S() === "1,1,4,4", "bút đang kéo");
    winFire("pointermove", pt("pen", 9, ...P(6, 6), { buttons: 0 }));
    check(S() === "2,3,5,5" && idle(), "R31-05: bút nhấc mà mất pointerup, rê (buttons 0) -> huỷ, vùng cũ: " + S());
    for (const type of ["mouse", "pen"]) {
      const id = type === "mouse" ? 1 : 9;
      cvFire("pointerdown", pt(type, id, ...P(1, 1))); winFire("pointermove", pt(type, id, ...P(3, 3)));
      check(S() === "1,1,3,3" && M.state().drag, "R31-05: " + type + " di KHÔNG có thuộc tính buttons -> vẫn kéo: " + S());
      winFire("pointerup", pt(type, id, ...P(3, 3)));
      check(S() === "1,1,3,3" && idle(), "R31-05: " + type + " thả -> vùng: " + S());
      setS(2, 3, 5, 5);
    }
    // R31-05: lấy màu — rê 0 nút huỷ, nhả ở ô khác không thêm màu
    el("mode").value = "pick"; el("mode").listeners.change();
    const rg = el("ranges").value;
    el("tol").value = "101010"; el("ranges").value = ""; el("ranges").listeners.input(); runTimers();   // R32-02: dải rỗng -> mọi lần lấy màu đều lộ
    cvFire("pointerdown", pt("mouse", 1, ...P(27, 6), { button: 0, buttons: 1 }));
    check(M.state().drag && M.state().drag.m === "pick", "R32-02: nhấn ở chế độ lấy màu -> đang lấy màu");
    winFire("pointermove", pt("mouse", 1, ...P(27, 6), { buttons: 0 }));
    check(idle() && el("ranges").value === "", "R32-02: rê 0 nút -> huỷ NGAY (trước khi nhả), dải màu vẫn rỗng: " + JSON.stringify(el("ranges").value));
    cvFire("pointerup", pt("mouse", 1, ...P(3, 3), { buttons: 0 }));
    elFire("word", "pointerup", pt("mouse", 1, 700, 400, { buttons: 0 }));
    check(el("ranges").value === "" && idle(), "R31-05/R32-02: lấy màu: nhả sau khi đã huỷ (trên ảnh lẫn ô khác) không thêm màu: " + JSON.stringify(el("ranges").value));
    cvFire("pointerdown", pt("mouse", 1, ...P(3, 3), { button: 0, buttons: 1 }));
    cvFire("pointerup", pt("mouse", 1, ...P(3, 3), { buttons: 0 }));
    check(/^[0-9A-F]{6}-101010$/.test(el("ranges").value) && idle(), "R32-02 đối chứng: lấy màu thật (không rê 0 nút) -> thêm đúng 1 màu: " + JSON.stringify(el("ranges").value));
    el("ranges").value = rg; el("ranges").listeners.input(); runTimers();
    el("mode").value = "sel"; el("mode").listeners.change();
    // R31-05: bút rê (không phải chủ) giữa lúc kéo chạm -> không huỷ, không đổi
    cvFire("pointerdown", T(80, ...P(1, 1), true));
    winFire("pointermove", pt("pen", 9, ...P(8, 8), { buttons: 0 }));
    cvFire("pointermove", pt("pen", 9, ...P(8, 8), { buttons: 0 }));
    check(M.state().drag && M.state().drag.id === 80 && S() === "2,3,5,5", "R31-05: bút rê không phải chủ -> giữ lần kéo chạm");
    cvFire("pointermove", T(80, ...P(5, 2))); cvFire("pointerup", T(80, ...P(5, 2)));
    check(S() === "1,1,5,2" && idle(), "R31-05: ngón thả -> vùng theo ngón: " + S());
    if (tplFixturePath) { GLib.file_set_contents(tplFixturePath, tplFx.join("\n") + "\n"); }
  },
]);

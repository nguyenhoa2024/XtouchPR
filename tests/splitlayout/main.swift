// tests/splitlayout — SplitLayout + DetailState (iOS/SplitLayout.swift) chạy THẬT trên Linux.
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }

// Bề rộng thật của iPad (điểm) theo tư thế/chia màn hình.
for w in [1366.0, 1194, 1180, 1112, 1080, 1024, 1010] {
    let l = SplitLayout.make(width: w, regular: true, sidebarHidden: false, open: false)
    check(l.sidebar == SplitLayout.sidebarWidth && l.isSplit && l.detail >= SplitLayout.minDetail && l.hidesTabBar, "ngang \(w): \(l)")
    check(abs(l.sidebar + l.list + l.detail + 2 - w) < 0.001, "tổng cột = bề rộng \(w)")
    let h = SplitLayout.make(width: w, regular: true, sidebarHidden: true, open: true)
    check(h.sidebar == 0 && h.isSplit && !h.hidesTabBar && abs(h.list + h.detail + 1 - w) < 0.001, "ẩn cột trái \(w)")
}
for w in [834.0, 820, 810, 768, 744, 678] {
    let l = SplitLayout.make(width: w, regular: true, sidebarHidden: false, open: false)
    check(l.sidebar == 0 && l.isSplit && l.list >= 300 && l.detail >= 360, "dọc \(w): \(l)")
    check(!SplitLayout.canShowSidebar(width: w, regular: true), "dọc \(w) không đủ cho 3 cột")
}
for (w, reg) in [(320.0, false), (375, false), (507, false), (660, true), (1024, false)] {
    check(SplitLayout.make(width: w, regular: reg, sidebarHidden: false, open: false) == SplitLayout(sidebar: 0, list: w, detail: 0), "hẹp \(w): danh sách")
    check(SplitLayout.make(width: w, regular: reg, sidebarHidden: false, open: true) == SplitLayout(sidebar: 0, list: 0, detail: w), "hẹp \(w): nội dung")
}
check(SplitLayout.make(width: .nan, regular: true, sidebarHidden: false, open: false).list == 0 && SplitLayout.make(width: -5, regular: true, sidebarHidden: false, open: true).detail == 0, "bề rộng vô nghĩa")

func u(_ p: String) -> URL { URL(fileURLWithPath: "/r/" + p) }
var s = DetailState()
check(s.request(.open(u("a.lua"), nil)) && s.item?.url == u("a.lua"), "mở")
let t1 = s.item!.token
check(s.request(.open(u("a.lua"), nil)) && s.item?.token == t1, "mở lại chính nó không dựng lại")
check(s.request(.open(u("a.lua"), "text")) && s.item?.token != t1, "đổi trình mở")
let t2 = s.item!.token
s.report(dirty: true, token: t1)
check(!s.dirty, "báo cáo của khung cũ bị bỏ")
s.report(dirty: true, token: t2)
check(!s.request(.open(u("b.lua"), nil)) && s.item?.url == u("a.lua") && s.pending == .open(u("b.lua"), nil), "chưa lưu -> chờ")
s.cancel(); check(s.pending == nil && s.dirty && s.item?.token == t2, "huỷ giữ nguyên")
check(!s.request(.close), "đóng khi chưa lưu -> chờ"); s.confirmDiscard()
check(s.item == nil && !s.dirty && s.pending == nil, "bỏ thay đổi -> đóng")
s.request(.open(u("o.lua"), nil)); s.report(dirty: true, token: s.item!.token); s.request(.open(u("p.lua"), nil))
let asked = s.pending; s.cancel(); s.confirmDiscard(asked)
check(s.item?.url == u("p.lua") && !s.dirty, "SwiftUI huỷ isPresented trước khi gọi nút vẫn thực hiện đúng yêu cầu")
s.confirmDiscard(); check(s.item?.url == u("p.lua"), "không có gì chờ -> không đổi")
s.request(.open(u("d/x/c.lua"), nil)); let t3 = s.item!.token; s.report(dirty: true, token: t3)
s.moved(from: u("d"), to: u("e/d2"))
check(s.item?.url == u("e/d2/x/c.lua") && s.dirty && s.item?.token == t3, "đổi tên thư mục cha giữ chỉnh sửa: \(s.item!.url)")
s.moved(from: u("e/d2/x/c.lua"), to: u("z.lua")); check(s.item?.url == u("z.lua") && s.item?.token == t3, "đổi tên chính tệp")
s.moved(from: u("z.lu"), to: u("q")); check(s.item?.url == u("z.lua"), "tiền tố chữ không phải thư mục cha")
check(!s.removed(u("khác")) && s.item != nil, "xoá tệp khác")
check(s.loses(u("z.lua")) && s.loses(URL(fileURLWithPath: "/r")) && !s.loses(u("z.lu")) && !s.loses(u("khác")) && s.item != nil && s.dirty, "hỏi trước khi xoá: chỉ khi tệp đang mở còn thay đổi, không đổi trạng thái")
var clean = s; clean.report(dirty: false, token: clean.item!.token); check(!clean.loses(u("z.lua")), "đã lưu thì không cảnh báo")
// Bản nháp qua lần dựng lại giao diện
let store = DraftStore(), d1 = DraftStore.Draft(text: "đang gõ", original: "cũ")
check(store.begin(u("a.lua")) == nil, "chưa có nháp"); store.leave(u("a.lua"), d1)
check(store.begin(u("./a.lua")) == d1 && store.begin(u("a.lua")) == nil, "nhận lại một lần")
store.leave(u("a.lua"), d1); store.leave(u("a.lua"), nil); check(store.begin(u("a.lua")) == nil, "đã lưu thì quên nháp")
store.discard(u("a.lua")); store.leave(u("a.lua"), d1); check(store.begin(u("a.lua")) == nil, "người dùng đã bỏ: khung biến mất không lưu lại")
store.leave(u("a.lua"), d1); check(store.begin(u("a.lua")) == d1, "mở lại sau khi bỏ: nháp mới lại được giữ")
store.leave(u("d/x.lua"), d1); store.moved(from: u("d"), to: u("e")); check(store.begin(u("d/x.lua")) == nil && store.begin(u("e/x.lua")) == d1, "nháp đi theo thư mục")
store.leave(u("d/x.lua"), d1); store.discard(u("d")); check(store.begin(u("d/x.lua")) == nil, "xoá thư mục cha")
for i in 0 ..< 60 { store.leave(u("n/\(i)"), d1) }; check(store.holds(u("n")) && store.holds(u("n/0")) && !store.holds(u("n/60")) && !store.holds(u("m")), "xoá thư mục có nháp phải được hỏi")
check((0 ..< 60).allSatisfy { store.begin(u("n/\($0)")) == d1 } && !store.holds(u("n")), "không âm thầm bỏ nháp nào")
check(s.removed(u("z.lua")) && s.item == nil && !s.dirty, "xoá tệp đang mở báo mất chỉnh sửa")
check(!s.removed(u("z.lua")) && s.request(.close), "không còn gì")
check(Set(AppSection.allCases.map(\.titleKey)).count == 7 && AppSection.allCases.first == .files && AppSection.allCases.last == .settings, "mục chức năng")
if fails == 0 { print("SPLITLAYOUT OK") } else { print("SPLITLAYOUT FAIL (\(fails))"); exit(1) }

import Foundation
import Dispatch

// DialogWait (R11-05): hạn tự đóng được tôn trọng (không cắt sớm), 0 = không tự đóng, dừng/biến mất phân biệt rõ.
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { fails += 1; print("FAIL:", what) } }
func ms(_ t0: DispatchTime) -> Int { Int((DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1_000_000) }

// 1) chọn trước hạn
do {
    let sem = DispatchSemaphore(value: 0); var ended = 0
    DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(150)) { sem.signal() }
    let r = DialogWait.wait(sem, timeoutMs: 2000, shouldStop: { false }, isGone: { false }, onEnd: { ended += 1 })
    check(r == .signaled && ended == 0, "chọn trước hạn: \(r)")
}
// 2) hết hạn đúng lúc (không sớm, không quá trễ), onEnd được gọi để đóng hộp
do {
    let sem = DispatchSemaphore(value: 0); var ended = 0; let t0 = DispatchTime.now()
    let r = DialogWait.wait(sem, timeoutMs: 700, pollMs: 300, shouldStop: { false }, isGone: { false }, onEnd: { ended += 1 })
    let took = ms(t0)
    check(r == .timedOut && ended == 1, "hết hạn: \(r) \(ended)")
    check(took >= 690 && took < 1000, "hết hạn đúng lúc (bước poll bị chặn bởi hạn): \(took) ms")
}
// 3) hạn dài hơn bước poll cũ: KHÔNG kết thúc sớm (mô phỏng trần cứng cũ = 300 ms ở đây)
do {
    let sem = DispatchSemaphore(value: 0); let t0 = DispatchTime.now()
    DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(900)) { sem.signal() }
    let r = DialogWait.wait(sem, timeoutMs: 1500, pollMs: 50, shouldStop: { false }, isGone: { false }, onEnd: {})
    check(r == .signaled && ms(t0) >= 850, "không cắt sớm khi hạn còn: \(r)")
}
// 4) 0 = không tự đóng: chỉ kết thúc khi chọn
do {
    let sem = DispatchSemaphore(value: 0)
    DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(400)) { sem.signal() }
    let r = DialogWait.wait(sem, timeoutMs: 0, pollMs: 20, shouldStop: { false }, isGone: { false }, onEnd: {})
    check(r == .signaled, "không tự đóng: \(r)")
}
// 5) dừng script: onEnd + stopped, phản hồi trong vài bước poll
do {
    let sem = DispatchSemaphore(value: 0); var ended = 0; let t0 = DispatchTime.now()
    let stopAt = DispatchTime.now() + .milliseconds(200)
    let r = DialogWait.wait(sem, timeoutMs: 0, pollMs: 50, shouldStop: { DispatchTime.now() >= stopAt }, isGone: { false }, onEnd: { ended += 1 })
    check(r == .stopped && ended == 1 && ms(t0) < 500, "dừng script: \(r) \(ms(t0))")
}
// 6) hộp rời màn hình không có lựa chọn -> dismissed (sau thời gian ân hạn); lựa chọn tới muộn trong ân hạn -> signaled
do {
    let sem = DispatchSemaphore(value: 0)
    let r = DialogWait.wait(sem, timeoutMs: 0, pollMs: 20, shouldStop: { false }, isGone: { true }, onEnd: {})
    check(r == .dismissed, "hộp biến mất: \(r)")
    let sem2 = DispatchSemaphore(value: 0)
    DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(250)) { sem2.signal() }
    let r2 = DialogWait.wait(sem2, timeoutMs: 0, pollMs: 20, shouldStop: { false }, isGone: { true }, onEnd: {})
    check(r2 == .signaled, "lựa chọn muộn sau khi hộp đóng: \(r2)")
}
// 7) chọn đúng lúc hết hạn: ưu tiên lựa chọn
do {
    let sem = DispatchSemaphore(value: 0)
    let r = DialogWait.wait(sem, timeoutMs: 100, pollMs: 10, shouldStop: { false }, isGone: { false }, onEnd: { sem.signal() })
    check(r == .signaled, "lựa chọn đúng lúc hết hạn: \(r)")
}
// 8) DialogPresence: cần 2 lần liên tiếp không hiển thị; finish chặn chuyển trạng thái
do {
    let p = DialogPresence()
    check(!p.observe(visible: false) && !p.isGone, "1 lần chưa đủ")
    check(!p.observe(visible: true) && !p.observe(visible: false) && !p.isGone, "hiển thị lại thì đếm lại")
    check(p.observe(visible: false) && p.isGone, "2 lần liên tiếp -> gone")
    let q = DialogPresence(); q.finish()
    check(!q.observe(visible: false) && !q.observe(visible: false) && !q.isGone && q.isFinished, "đã finish thì không đổi")
}
// R12-01: hộp giải phóng -> markGone báo ngay (không cần 2 lần trượt); sau finish thì không đổi
do {
    let p = DialogPresence(); p.markGone()
    check(p.isGone, "markGone")
    let q = DialogPresence(); q.finish(); q.markGone()
    check(!q.isGone, "markGone sau finish không đổi")
}
// R12-06: biến mất sát hạn -> ân hạn không vượt hạn tự đóng; kết quả timedOut (không dismissed muộn)
do {
    let sem = DispatchSemaphore(value: 0); var ended = 0; let t0 = DispatchTime.now()
    let goneAt = DispatchTime.now() + .milliseconds(250)
    let r = DialogWait.wait(sem, timeoutMs: 400, pollMs: 50, shouldStop: { false },
                            isGone: { DispatchTime.now() >= goneAt }, onEnd: { ended += 1 })
    let took = ms(t0)
    check(r == .timedOut && ended == 1 && took >= 390 && took < 600, "ân hạn bị chặn bởi hạn: \(r) \(took) ms")
}
// R12-06: dừng script trong lúc ân hạn -> stopped nhanh
do {
    let sem = DispatchSemaphore(value: 0); var ended = 0; let t0 = DispatchTime.now()
    let stopAt = DispatchTime.now() + .milliseconds(120)
    let r = DialogWait.wait(sem, timeoutMs: 0, pollMs: 20, shouldStop: { DispatchTime.now() >= stopAt },
                            isGone: { true }, onEnd: { ended += 1 })
    check(r == .stopped && ended == 1 && ms(t0) < 400, "dừng trong ân hạn: \(r) \(ms(t0))")
}
// A box with fields is a real alert of iOS (its keyboard is open at once) where that can work; everything else stays with the helper process.
do {
    check(AlertWay.real(buttons: 1, fields: 1, locked: false, missed: nil) && AlertWay.real(buttons: 3, fields: 2, locked: false, missed: nil), "a box with fields")
    check(!AlertWay.real(buttons: 2, fields: 0, locked: false, missed: nil), "a box without fields")
    check(!AlertWay.real(buttons: 4, fields: 1, locked: false, missed: nil) && !AlertWay.real(buttons: 1, fields: 3, locked: false, missed: nil), "more than an alert has room for")
    check(!AlertWay.real(buttons: 2, fields: 1, locked: true, missed: nil), "locked display")
    check(!AlertWay.real(buttons: 2, fields: 1, locked: false, missed: 5) && AlertWay.real(buttons: 2, fields: 1, locked: false, missed: 61), "left alone for a minute after it did not come")
}
if fails == 0 { print("DIALOGWAIT OK") }

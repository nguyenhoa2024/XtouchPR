import Foundation

var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
func to(_ f: String, _ t: Double, _ tz: String = "GMT", _ lo: String = "en-US") -> String? { try? DateHost.text(f, t, tz: tz, locale: lo) }
func from(_ f: String, _ s: String, _ tz: String = "GMT", _ lo: String = "en-US") -> Double? { try? DateHost.timestamp(f, s, tz: tz, locale: lo) }
let t = 1_720_278_309.0                                        // 2024-07-06 15:05:09 GMT, thứ Bảy (ví dụ trong bảng của tài liệu)
for (f, want) in [("yyyy", "2024"), ("yy", "24"), ("MMMM", "July"), ("MMM", "Jul"), ("MM", "07"), ("M", "7"), ("dd", "06"), ("d", "6"), ("EEEE", "Saturday"), ("EEE", "Sat"), ("HH", "15"), ("hh", "03"), ("h", "3"), ("a", "PM"), ("mm", "05"), ("m", "5"), ("ss", "09"),
                  ("yyyy-MM-dd'T'HH:mm:ssZZZZZ", "2024-07-06T15:05:09Z")] { check(to(f, t) == want, "\(f) -> \(to(f, t) ?? "nil")") }
check(to("yyyy-MM-dd HH:mm:ss ZZZZZ", t, "America/Los_Angeles") == "2024-07-06 08:05:09 -07:00" && to("zzzz", t, "America/Los_Angeles") == "Pacific Daylight Time", "múi giờ IANA")
check(to("yyyy-MM-dd HH:mm", t, "Asia/Ho_Chi_Minh") == "2024-07-06 22:05" && to("EEEE", t, "GMT", "vi") == "Thứ Bảy" && to("SSS", t + 0.123) == "123", "Việt Nam, tiếng Việt, mili giây")
check(from("yyyy-MM-dd HH:mm:ss", "2024-07-06 15:05:09") == t && from("yyyy-MM-dd HH:mm:ss", "2024-07-06 22:05:09", "Asia/Ho_Chi_Minh") == t && from("dd MMM yyyy HH:mm:ss Z", "06 Jul 2024 08:05:09 -0700") == t, "đọc ngược")
check(from("yyyy-MM-dd", "2024-02-30") == nil && from("yyyy-MM-dd", "rác") == nil && to("yyyy", t, "Khong/Co") == to("yyyy", t) && to("", t) == nil && to("yyyy", .infinity) == nil, "đầu vào sai")
check(to("yyyy", t, "GMT", "th_TH") == "2024" && to("yyyy", t, "GMT", "ja_JP@calendar=japanese") == "2024", "luôn dùng lịch Gregory")
var out = [CChar](repeating: 0, count: 5), err = [CChar](repeating: 0, count: 64), v = 0.0
check(moc_host_date(0, "yyyy", "", t, "GMT", "en-US", &out, 5, &v, &err, 64) == 0 && String(cString: out) == "2024" && moc_host_date(0, "yyyy-MM", "", t, "GMT", "", &out, 5, &v, &err, 64) == 1 && !String(cString: err).isEmpty, "cầu C: bộ đệm vừa khít / quá ngắn")
check(moc_host_date(1, "yyyy-MM-dd", "1970-01-02", 0, "GMT", "", nil, 0, &v, &err, 64) == 0 && v == 86400, "cầu C: đọc")
if fails == 0 { print("DATEHOST OK") } else { print("DATEHOST: \(fails) lỗi"); exit(1) }

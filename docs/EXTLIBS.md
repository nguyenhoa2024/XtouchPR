# Thư viện nguồn mở của handbook: sqlite3, iconv, LuaSocket, openssl, lcurl, unix

Trang gốc: https://xxtouch.app/docs/handbook/ (mục thư viện mở rộng tích hợp sẵn). `cjson`, `lfs`, `lpeg`, `lpeglabel`, `re`, `posix` ghi ở tài liệu khác.

Tất cả nạp bằng `require` từ `package.preload`, chỉ chạy khi script gọi tới. Kiểm trên Linux; **chưa** dựng bằng Xcode, **chưa** chạy trên iPhone.

## 1. Kết quả theo thư viện

| Thư viện | Trạng thái | Phần chưa có |
|---|---|---|
| `sqlite3`, `lsqlite3` | XONG (LuaSQLite3 0.9.6 đủ API) | `db:load_extension(tên)` trả `false, lý do` (iOS không cho) |
| `iconv` | XONG (lua-iconv 7.1.0 nguyên bản) | `iconv.list` (bản gốc cũng chỉ có khi dịch với `HAS_ICONVLIST`) |
| `socket`, `socket.core/url/headers/tp/http/smtp/ftp`, `mime`, `ltn12` | XONG, có công tắc | `https` qua LuaSocket (cần LuaSec), `socket.unix`, `socket.serial` (`mbox`: có từ 0.41) |
| `openssl` | XONG (lua-openssl 0.11.1 trên OpenSSL 1.1.1w, đủ 191 hàm của bản gốc) | `engine` (bản gốc cũng không có) |
| `lcurl`, `curl`, `cURL` và bản `.safe` | XONG (Lua-cURLv3 0.3.13 trên libcurl) | TLS-SRP: mục 3.5 |
| `unix` | XONG (lunix rel-20230807, đủ tên của bản gốc) | `fork` (iOS từ chối); mục 3.6 |

## 2. Cách ghép

- `Lua/extlibs/extlibs.c` (tự viết): đăng ký module, cổng socket, băm theo luồng, chế độ AES. `Lua/extlibs/lunix.c`: thư viện của `unix`. Engine cho mượn phần của nó qua `MocExtHost`
  (`extlibs.h`), nên `iOS/AutoBridge.c` chỉ thêm một khối ~10 dòng, một lời gọi đăng ký và một lời gọi dọn.
- `require 'openssl'`: `ext_openssl` gọi `luaopen_openssl` của `third_party/lua-openssl` (thư viện tĩnh `MocOpenSSL`). Bản dựng không có OpenSSL (đa số chương trình test) dùng `Lua/extlibs/openssl.lua` + `openssl_pk.c`, một phần của module.
- `Lua/extlibs/{openssl,unix}.lua` (tự viết) và 9 tệp Lua nguyên bản của LuaSocket được nhúng bằng `tests/gen_lua_pack.py` (hai lệnh sinh lại nằm trong
  `tests/run-automation.sh`, mục 3y1b; regression sinh lại rồi `cmp`).
- Ký hiệu weak: bản dựng/test không liên kết SQLite, iconv hay LuaSocket vẫn liên kết được; `require` khi đó báo "bản dựng này không có …".
- Kết thúc lần chạy: `moc_extlibs_end()` gỡ móc Dừng của LuaSocket/lsqlite3/libcurl, trả nhật ký hệ thống và `sqlite3_temp_directory`; umask, môi trường, tín hiệu, giới hạn: `moc_std_leave` (`Lua/compat/std_proc.c`). Thư mục làm việc do engine trả như trước.
- Phiên gỡ lỗi: mã `=ext/…` là hộp đen như mã nội bộ khác.
- Sửa kèm: lỗi không bắt là đối tượng có `__tostring` (vd. lỗi lcurl) nay hiện nội dung thay cho "lỗi không rõ".

### Công tắc socket (cổng an toàn)
Cài đặt > Tự động hóa > **"Cho script dùng socket mạng (LuaSocket)"**, `UserDefaults` `scriptSockets`, mặc định TẮT, có trong "Khôi phục cài đặt mặc định".
Mục này nằm ở `iOS/Explorer.swift` (nhóm Tự động hóa ở đó, không ở `Moc.swift`). Engine hỏi `moc_host_app_str("script_sockets")` ở mỗi lần nạp module.
Tắt: `socket`, `socket.core`, `socket.http/smtp/ftp/tp/headers` ném lỗi nêu tên mục cài đặt; `ltn12`, `mime`, `socket.url` luôn dùng được.
Web Control không bật được công tắc. Phiên gỡ lỗi: `socket.core` như cũ, không phụ thuộc công tắc.

## 3. API công khai (cho tài liệu)

### 3.1 sqlite3
API đầy đủ của LuaSQLite3: http://lua.sqlite.org/home/doc/tip/doc/lsqlite3.wiki. Khác bản gốc:

| Hàm | Khác biệt |
|---|---|
| mọi truy vấn, `backup:step` | bấm Dừng -> ném "Đã dừng" |
| `db:progress_handler(n, f, ud)` | vẫn dùng được cùng nút Dừng; n > 1000 làm tròn lên bội 1000; n <= 0 -> lỗi |
| `db:busy_timeout(ms)`, `PRAGMA busy_timeout = ms` | chờ theo lát 10 ms; câu PRAGMA không trả dòng, `PRAGMA busy_timeout` đọc ra 0 |
| `close`, `close_vm`, `finalize`, `reset`, `step` gọi trong callback của câu lệnh đang chạy | lỗi "statement is running" thay vì sập |
| `sqlite3.open_ptr(ptr)` | chỉ nhận con trỏ của CSDL đang mở, trả đúng đối tượng đó |
| chuỗi/BLOB | trần 128 MiB (`TOOBIG`) |

### 3.2 iconv
`iconv.new(đích, nguồn)` = `iconv.open` -> bộ chuyển | `nil, mã`. `cd:iconv(s)` -> `chuỗi, nil` | `phần đã đổi, mã`. Mã: `ERROR_INVALID`, `ERROR_INCOMPLETE`,
`ERROR_NO_MEMORY`, `ERROR_UNKNOWN`, `ERROR_FINALIZED`. Bảng mã có sẵn do iconv của iOS quyết định: tên `gbk`, `utf-16le`, `utf-16be` trên iOS cần kiểm máy thật.

### 3.3 LuaSocket
API như https://lunarmodules.github.io/luasocket/. Mọi lời gọi chờ (kể cả phân giải tên) kết thúc trong khoảng 100 ms sau khi bấm Dừng và ném "Đã dừng".
Lời gọi socket chặn cả máy ảo Lua (như bản gốc): `thread.dispatch` không chạy xen kẽ. Hằng `_VERSION` là "LuaSocket 3.0.0" do upstream 3.1.0 quên đổi.

### 3.4 openssl
lua-openssl 0.11.1 (đúng phiên bản của bản gốc) trên OpenSSL 1.1.1w: `third_party/lua-openssl` (README.provenance.md: nguồn, bản vá), thư viện tĩnh `MocOpenSSL` trong `project.yml`. Mã nguồn OpenSSL không nằm trong kho: `scripts/build-openssl.sh`
tải lúc build, kiểm SHA-256, dựng `build/openssl`. Tài liệu: https://zhaozg.github.io/lua-openssl/ và thư mục `test` của https://github.com/zhaozg/lua-openssl/tree/0.11.1-1.

- Có đủ: `asn1 bio bn cipher cms dh digest dsa ec hmac kdf ocsp pkcs12 pkcs7 pkey rsa srp ssl ts x509` và `random hex base64 version list error errors clear_error rand_* FIPS_mode lhash_*`. Danh sách tên của bản gốc: `tests/ossl/names.txt`.
- Thuật toán: mọi thứ một bản OpenSSL 1.1.1 thường có (142 tên mã hoá, 22 tên băm trên arm64), kể cả md4, ripemd160, mdc2, whirlpool, sm2/sm3/sm4, camellia, aria, chacha20-poly1305, idea, seed, bf, cast, rc2, rc4, des.
- `bio.connect`, `bio.accept`, đọc, ghi, bắt tay TLS và sinh khoá: chặn script như bản gốc, bấm Dừng thì kết thúc trong khoảng 0,1 giây. `kdf.derive` với hàng tỉ vòng chạy tới hết.
- Tệp (`bio.file`, `lhash_load`, `verify_locations`…) đi qua ánh xạ đường dẫn `1ferver`; `bio.file` và `lhash_load` qua cả root helper.
- Lỗi của OpenSSL: `nil, lý do, mã`. Đối số sai, đối tượng đã đóng: ném lỗi (ở bản gốc nhiều trường hợp làm sập tiến trình).
- Kho chứng chỉ của iOS không dùng được ở đây: tự nạp bằng `ssl_ctx:verify_locations` hay `x509.store.new`, như bản gốc.
- Khác module tự viết trước đây và khác bản gốc: `docs/ORIGINAL-COMPARISON.md`, mục openssl.

### 3.5 lcurl, curl, cURL
Lua-cURLv3 0.3.13 (đúng phiên bản của bản gốc) trên libcurl 8.24.0 với mbedTLS 3.6.8 và zlib của iOS: `third_party/lua-curl`, `third_party/curl`, thư viện tĩnh `MocCurl` trong `project.yml`.
`lcurl`, `curl`, `cURL` ném đối tượng lỗi; thêm `.safe` thì trả `nil, lỗi`. Có thêm `cURL.utils`, `cURL.impl.cURL`. Đủ hàm và hằng của bản gốc: `easy`, `multi`, `share`, `form`, `mime`, `url`, `error`, `version_info`…
Tài liệu: https://github.com/Lua-cURL/Lua-cURLv3 (README, `doc/`) và trang `curl_easy_setopt` của curl.

- Giao thức: HTTP(S), FTP(S), FILE, SMTP(S), IMAP(S), POP3(S), RTSP, TELNET, TFTP, MQTT(S), DICT, GOPHER(S), SCP, SFTP, SMB(S). Xác thực NTLM (HTTP, proxy, SMTP…). **Không có**: TLS-SRP, NTLM_WB, HTTP/2 (hai thứ sau bản gốc cũng không dùng được).
- SCP/SFTP: libssh2 (`third_party/libssh2`, trong `MocOpenSSL`). Đăng nhập bằng mật khẩu (`userpwd`) hoặc khoá (`ssh_private_keyfile`, `ssh_public_keyfile`, `keypasswd`; RSA, ECDSA, Ed25519). Khoá của máy chủ chỉ được kiểm khi script đặt `ssh_knownhosts` hoặc `ssh_host_public_key_md5`, như bản gốc.
- NTLM và SMB đã bị bỏ khỏi libcurl từ 8.23/8.24; ở đây được đưa lại từ mã của chính libcurl (`third_party/curl/README.provenance.md`). SMB chỉ là SMBv1.
- Chứng chỉ: script không đặt gì thì kho tin cậy của iOS quyết định (bản gốc không có kho nên từ chối mọi máy chủ); chứng chỉ xấu báo `PEER_FAILED_VERIFICATION` như bản gốc. `ssl_verifypeer = false`, `ssl_verifyhost`, `cainfo`,
  `sslcert`… như curl. TLS 1.2 và 1.3 bằng mbedTLS. Máy chủ chỉ có TLS 1.0/1.1: xem mục TLS cũ dưới đây.
- Tệp (`cookiejar`, `cainfo`, `filedata`, `file://`…) đi qua ánh xạ đường dẫn `1ferver` và root helper như các hàm tệp khác.
- `perform` và `multi:wait` chặn script (tác vụ khác không chạy trong lúc đó, như bản gốc); bấm Dừng thì kết thúc trong khoảng 0,1 giây, kể cả khi đang phân giải tên, đang nối hay đang bắt tay TLS.
- Không đặt `writefunction` thì nội dung in ra bằng `io.write`.
- TLS cũ (`Lua/oldtls.h`, `third_party/lua-openssl/src/moc_tls.c`): `lcurl`, `ssl` và `http.download` luôn thử mbedTLS trước. Chỉ khi máy chủ trả lời rằng nó không có TLS 1.2/1.3 (ServerHello của phiên bản cũ, hoặc cảnh báo
  `protocol_version` khi ta đã mời tới 1.3) thì nối lại một lần bằng OpenSSL 1.1.1w, mời mọi phiên bản script cho phép, nên một cảnh báo giả không hạ được máy chủ tốt xuống phiên bản cũ. Lỗi khác: không thử lại. Chứng chỉ, tên
  máy chủ, CA, kho của iOS, khoá ghim vẫn do mã mbedTLS cũ kiểm, ngay trong lúc bắt tay. `sslversion` từ `TLSv1_2` trở lên, `protocol = 'tlsv1_2'` hoặc `no_tlsv1`, `no_tlsv1_1`: không dùng phiên bản cũ. Mặc định của `ssl.https` cấm
  TLS 1.0 (LuaSec gốc đặt `no_tlsv1`): cần 1.0 thì đưa `options = {'all'}`. `ssl.wrap` với `protocol = 'any'` nối lại trên cùng số descriptor và chỉ khi socket chưa chuyển dữ liệu gì; socket đã dùng (STARTTLS, proxy) phải ghi
  `protocol = 'tlsv1'` hoặc `'tlsv1_1'`. Không có PSK dưới TLS 1.2.
- Đã so 354 trường hợp với curl 7.85.0 + OpenSSL dựng trên máy tính (`tests/compat_net/lcurl.lua`, `lcurl.expected`) và 141 kết quả với bản gốc trên máy. Còn khác: xem `docs/ORIGINAL-COMPARISON.md`.

### 3.6 unix
lunix `rel-20230807`, cùng thư viện với bản gốc (bản gốc dùng phiên bản nào thì chưa rõ): `third_party/lunix` (gần như nguyên bản, `moc.patch`), dựng qua `Lua/extlibs/lunix.c`; `Lua/extlibs/unix.lua` chỉ thay vài hàm. Tài liệu: https://github.com/wahern/lunix (README, `doc/lunix.pdf`).
Đủ 548 tên của bản gốc (hàm và hằng; danh sách ở `tests/extlibs/unix_names.lua`; kiểm bằng header Darwin ở `tests/darwin-headers.sh`, trên Linux thiếu 13 hằng chỉ Darwin có), thêm `openat fopenat fstatat mkdirat renameat unlinkat symlinkat readlinkat` và hằng `S_IF*`, `S_IR*`…, `RLIMIT_AS`, `SIGWINCH`….
Không có trên iOS nên là `nil`, như bản gốc: `dup3 fdatasync posix_fallocate posix_fadvise mkfifoat`. `unix.unsafe` (đọc ghi bộ nhớ trực tiếp) không đăng ký.

Lỗi: hàm trả giá trị -> `nil, thông báo, errno`; hàm chỉ báo xong -> `false, thông báo, errno`; mã gần nhất: `unix.errno`.

Script chạy trong một luồng của tiến trình sống lâu, không có tiến trình riêng, nên:

| Việc | Cách làm |
|---|---|
| `sleep` | qua `sys.msleep`: Dừng được, tác vụ khác vẫn chạy |
| `read write send* recv* accept connect poll wait* lockf fcntl(F_SETLKW) fgetc sigwait sigtimedwait getaddrinfo getnameinfo`, `open`/`fopen` một tệp FIFO | Dừng được trong khoảng 0,1 giây; tác vụ khác đứng chờ, như `posix.*` |
| `exit _exit raise kill` (chính mình) `alarm`, `exec*` | kết thúc script, không kết thúc ứng dụng. `exec*` chạy chương trình thay chỗ script, `execve` với đúng môi trường được đưa |
| `sigaction sigprocmask` | tín hiệu của script: script đọc lại đúng cái nó đặt, bộ xử lý của ứng dụng không bị lộ và được trả lại; mặt nạ của các luồng không đổi |
| mô tả tệp của `open socket pipe dup opendir posix_openpt`… | script không đóng thì đóng khi nó kết thúc; 0, 1, 2 bị `dup2` hay `close` thì được trả lại |
| `chdir umask setenv unsetenv environ setlocale setrlimit setlogmask openlog`, khoá `stdout` của `flockfile` | trả lại khi script kết thúc; trong lúc chạy có tác dụng với cả tiến trình |
| `chroot` | luôn `EPERM` (không quay lại được) |
| `fork` | iOS từ chối: `nil, thông báo, 1` |
| đường dẫn | ánh xạ `1ferver`, việc bị từ chối thì nhờ root helper, như các hàm tệp khác |

Khác lunix, có chủ ý:
- Ký hiệu quyền (`"u+rw,go-w"`) tính từ quyền hiện tại như chmod(1) và như tài liệu của lunix. lunix nguyên bản bắt đầu từ 0: ở đó `chmod(f, "u+x")` để lại đúng một quyền, `"u=rw,go=r"` thành 0044. Chuỗi vô nghĩa là lỗi, lunix đặt quyền 0. `420.0` là 420 (lunix: 0). Số lớn hơn 07777 lấy 12 bit cuối, như lunix.
- `open(f, "a")` tạo tệp nếu chưa có, `"a+"` đọc được. Đường dẫn chứa byte 0 là lỗi. Tệp đã đóng là lỗi. `getprogname()` là `"XtouchPR"`; `getuid`… là 0 khi có root helper, như `sys.getuid`.
- Công tắc socket ở mục 2 chỉ nói về LuaSocket; `unix.socket` như `posix.sys.socket`, không theo công tắc.

Giới hạn: `h:read()` trên tệp mở từ ống hay ổ cắm (`fpipe`, `fdopen`) chờ trong hệ thống, Dừng chỉ có tác dụng khi có dữ liệu; dùng `unix.read` hoặc `unix.fgetc`.

## 4. Nguồn

| Thành phần | Nguồn | SHA-256 |
|---|---|---|
| lsqlite3 0.9.6 (MIT) | http://lua.sqlite.org/home/zip/lsqlite3_v096.zip?uuid=v0.9.6 | `ecc6e7636a54f021bca5b4a01b35af06fd7a6fc8b21c4b3eccd4fdb5dd32ad82` |
| lua-iconv 7.1.0, commit a94fdb1 (MIT) | https://github.com/lunarmodules/lua-iconv | `4923d38a4e3ba54138df59649f80a91aa9d9740c5b861b1451b4652332441879` |
| LuaSocket 3.1.0 (MIT) | https://github.com/lunarmodules/luasocket/archive/refs/tags/v3.1.0.tar.gz | `bf033aeb9e62bcaa8d007df68c119c966418e8c9ef7e4f2d7e96bddeca9cca6e` |
| curl 8.24.0 (curl) | https://curl.se/download/curl-8.24.0.tar.xz | `fc2186817a3966cc99567da5d7284bcd5ed0538d654a634f666ebeeeebe4b174` |
| lua-openssl 0.11.1-1 (MIT) | https://github.com/zhaozg/lua-openssl/releases/download/0.11.1-1/openssl-0.11.1-1.tar.gz | `b49a010d254a44669d4bb84292a5211d805fdd57e312ee78f799c261525abcaf` |
| libssh2, commit 8e93749d (BSD 3-Clause) | https://github.com/libssh2/libssh2/archive/8e93749dc2.tar.gz | xem README.provenance.md |
| OpenSSL 1.1.1w (OpenSSL), tải lúc build | https://github.com/openssl/openssl/releases/download/OpenSSL_1_1_1w/openssl-1.1.1w.tar.gz | `cf3098950cb4d853ad95c0841f1f9c6d3dc102dccfcacd521d93925208b76ac8` |
| Lua-cURLv3 0.3.13 (MIT) | https://github.com/Lua-cURL/Lua-cURLv3 | `aba40511a7cac4422c0238d1db42b2124ea5a727b0745f7f434f3dc119cbb2db` |
| lunix rel-20230807, commit e868d18 (MIT) | https://github.com/wahern/lunix | `769874aa5a282ac12174125024b00d632ad3c68781d073c135ef9f539d791ee2` |

Bản vá: `third_party/lsqlite3/moc.patch`, `third_party/lunix/moc.patch` (gỡ ra đúng bản gốc, regression kiểm), `usocket.c`/`timeout.c`/`inet.c` của LuaSocket (+ `moc_resolve.c` tự viết). `luaiconv.c`, `mime.c` và các tệp Lua: nguyên bản.
Bản vá của curl, Lua-cURLv3, lua-openssl và libssh2: `xtouchpr.patch` trong thư mục của chúng.
Giao diện của `unix` và của `openssl`/`Lua/extlibs/openssl.lua` tra ở: tài liệu + README + thư mục test của zhaozg/lua-openssl, README + `doc/lunix.tex` của wahern/lunix; khi tài liệu mâu thuẫn thì xem thêm
chữ ký hàm trong mã nguồn (cả hai dự án đều giấy phép MIT). Không chép mã. Số hằng lấy từ `evp.h`/`obj_mac.h` công khai.

## 5. Kiểm thử

Module `openssl` thật: đặt `MOC_OPENSSL_PREFIX` (`bash scripts/build-openssl.sh host <thư mục>`), nếu không bước đó SKIP. Tệp C với header Apple và liên kết arm64: `MOC_OPENSSL_IOS` (`bash scripts/build-openssl.sh ios <thư mục>` kèm `MOC_DARWIN_INCLUDE`, chạy được trên Linux).

Bước 3y1b của `tests/run-automation.sh`: `tests/extlibs.c` + `tests/extlibs/*.lua` (ví dụ nguyên văn của tài liệu, vectơ NIST SP 800-38A, GCM, FIPS 180-4, RFC 4231/2202, 21 ca bấm Dừng) và 300 ca ngẫu nhiên đối chiếu Python (`tests/extlibs_diff.py`). ASan/UBSan và TSan sạch. AES khối và HTTP trên Linux do libcrypto và một máy khách TCP nhỏ làm thay: phần CommonCrypto và URLSession **chưa** chạy thật.

## 6. Giới hạn và việc còn lại

- Chưa dựng Xcode: cần xác nhận `libiconv.tbd` và các ký hiệu `sqlite3_trace`, `sqlite3_aggregate_count`, `sqlite3_temp_directory`, `sqlite3_close_v2` trong SDK iOS.
- Chưa chạy trên iPhone: AES qua CommonCrypto (có `testAESBlocks` theo FIPS-197 trong `tests/device/CryptoHostTests.swift`), tên bảng mã iconv, mã NSURLError, hộp thoại Mạng cục bộ khi mở socket.
- Nút Dừng không cắt được giữa chừng: một lệnh máy ảo SQLite rất dài (vd. sắp xếp lớn khi tạo chỉ mục) và một lần `cd:iconv` trên chuỗi rất lớn.
- Bấm Dừng khi DNS treo: luồng phân giải bị bỏ lại và tự kết thúc khi iOS trả lời.
- `unix.umask`, `chdir`, `setenv`, `setlocale`, `setrlimit` có tác dụng với cả ứng dụng trong lúc script chạy.
- `unix` chưa chạy trên iPhone: tín hiệu và `alarm`, `unix.open` một FIFO, `poll` trên ống, `getifaddrs`, `readdir`, mở lại mô tả tệp qua `/dev/fd` và `/.vol` (`unix.opendir(fd)`, `unix.open(fd)`).

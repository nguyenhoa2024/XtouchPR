#!/bin/bash
# The net part against real local servers: engine + Swift HTTP hosts (Foundation on Linux). Loopback only. compat-net.sh [work folder] [file.lua …]
cd "$(dirname "$0")/.." || exit 1
command -v swiftc >/dev/null || { echo "SKIP: compat-net needs swiftc"; exit 0; }
python3 -I tests/gen_lua_embed.py Lua/handbook/handbook.lua MOC_HANDBOOK_LUA moc_load_handbook "tự viết theo handbook công khai, docs/HANDBOOK-PARITY.md" load | cmp -s - Lua/handbook/handbook_embed.c && bash tests/compat_embed.sh check || { echo "FAIL: an embedded copy is older than its Lua file"; exit 1; }
D=${1:-$(mktemp -d)}; shift; mkdir -p "$D/o" "$D/tmp"; D=$(cd "$D" && pwd); T=tests/compat_net
for f in iOS/AutoBridge.c iOS/FtpBackend.c iOS/HttpFile.c iOS/MatrixDict.c tests/hoststub.c $T/host.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c Lua/luapanda/*.c third_party/{luasocket/src,libyaml,lyaml,luasec,libzip,lua-zip,lua-archive}/*.c; do
  o="$D/o/$(tr / _ <<<"$f").o"; [ "$o" -nt "$f" ] || cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -I Lua -I iOS -I third_party/mbedtls/include -c "$f" -o "$o" 2>"$D/cc.log" || { head -5 "$D/cc.log"; exit 1; }
done
bash tests/curl/build.sh "$D/o" || exit 1      # mbedTLS, libcurl, Lua-cURLv3
SSL=(); if [ -n "$MOC_OPENSSL_PREFIX" ]; then bash tests/ossl/build.sh "$D/o" || exit 1; SSL=("$MOC_OPENSSL_PREFIX/lib/libssl.a" "$MOC_OPENSSL_PREFIX/lib/libcrypto.a" -Xlinker --exclude-libs -Xlinker ALL); else rm -f "$D"/o/lossl_*.o; fi      # lua-openssl; without it Lua/extlibs/openssl.lua
[ "$D/run" -nt iOS/CompatNet.swift ] && [ "$D/run" -nt iOS/HttpHost.swift ] && [ "$D/run" -nt iOS/HttpSessions.swift ] && [ -z "$(find "$D/o" -newer "$D/run" -name '*.o')" ] || \
  swiftc -O -import-objc-header $T/bridge.h iOS/HttpHost.swift iOS/HttpSessions.swift iOS/CompatNet.swift $T/main.swift "$D"/o/*.o "${SSL[@]}" -lm -lpthread -ldl -lz -o "$D/run" 2>"$D/swift.log" || { grep -E "error|undefined" "$D/swift.log" | head; exit 1; }
row() { python3 -I -c 'import socket,random
while True:
    p=random.randrange(20000,32000); s=[socket.socket(socket.AF_INET,socket.SOCK_DGRAM if i==10 else socket.SOCK_STREAM) for i in range(11)]
    try: [k.bind(("127.0.0.1",p+i)) for i,k in enumerate(s)]; print(p); break
    except OSError: pass
    finally: [k.close() for k in s]'; }      # the first of eleven free ports
port() { python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }
rm -rf "$D/ftp"; mkdir -p "$D/ftp/d/sub" "$D/ftp/lc"; printf hello > "$D/ftp/lc/a.txt"; echo 1 > "$D/ftp/lc/one.txt"; printf hello > "$D/ftp/a.txt"; printf worldwide > "$D/ftp/d/b.txt"; echo 1 > "$D/ftp/rmf_one.txt"; echo 2 > "$D/ftp/rmf_two.txt"
rm -rf "$D/home"; mkdir -p "$D/home"      # Foundation on Linux keeps its cookie file under the home folder: never the real one
# TLS: a throw-away authority, a server certificate signed by it, and one it does not know. openssl s_server/s_client is the other side.
if command -v openssl >/dev/null; then ( set -e; mkdir -p "$D/tls"; cd "$D/tls"; [ -f ok ] || { openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 3650 -subj "/CN=Test CA" 2>/dev/null; openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout srv.key -out srv.csr -subj "/C=VN/O=Moc test/CN=localhost" 2>/dev/null
  printf 'subjectAltName=DNS:localhost,DNS:example.test,IP:127.0.0.1' > ext; openssl x509 -req -in srv.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out srv.pem -days 3650 -extfile ext 2>/dev/null; openssl req -x509 -newkey rsa:2048 -nodes -keyout other.key -out other.pem -days 3650 -subj "/CN=localhost" 2>/dev/null; openssl rsa -aes128 -passout pass:secret -in ca.key -out enc.key 2>/dev/null; touch ok; } ) || { echo "FAIL: openssl setup"; exit 1; }
  export TLS_DIR="$D/tls" TLS_PORT TLS_PORT12; TLS_PORT=$(port); TLS_PORT12=$(port); python3 $T/httpd.py "$TLS_PORT" "$D/https.log" "$D/tls/srv.pem" "$D/tls/srv.key" & X1=$!
  openssl s_server -accept "127.0.0.1:$TLS_PORT12" -cert "$D/tls/srv.pem" -key "$D/tls/srv.key" -tls1_2 -www -alpn http/1.1 >/dev/null 2>&1 & X2=$!; fi
[ -n "$TLS_DIR" ] && [ -n "$MOC_OPENSSL_PREFIX" ] && { export OLD_PORT OLD_FTP; OLD_PORT=$(row); OLD_FTP=$(port); }      # servers with TLS 1.0, 1.1 … only
command -v openssl >/dev/null && bash $T/keys.sh "$D/keys" && export KEYS_DIR="$D/keys" MOC_STUB_RANDOM=1
export HTTP_PORT=$(port) FTP_PORT; FTP_PORT=$(port); export FTP_TMP="$D/tmp" MOC_STUB_DATA="$D/tmp" MOC_STUB_SOCKETS=1
export LCURL_EXPECTED="$PWD/$T/lcurl.expected" CURLD_PORT; CURLD_PORT=$(row); [ -n "$TLS_DIR" ] && { python3 $T/curld.py "$CURLD_PORT" "$D/tls/srv.pem" "$D/tls/srv.key" & C=$!; }
# NTLM, SMB, SFTP (authd.py) and OpenSSH's server as this user, when it is installed
export AUTHD_PORT AUTHD_DIR="$D/authd"; AUTHD_PORT=$(row); rm -rf "$AUTHD_DIR"; mkdir -p "$AUTHD_DIR"; python3 $T/authd.py "$AUTHD_PORT" "$AUTHD_DIR" c337cd5cbd44fc9782a667af6d427c6de67c20c2d3e77c56 25a98c1c31e81847466b29b2df4680f39958fb8c213a9cc6 & N=$!; python3 -c 'import paramiko' 2>/dev/null && export AUTHD_SFTP=1
[ -n "$MOC_OPENSSL_PREFIX" ] && [ -x "$(command -v sshd || echo /usr/sbin/sshd)" ] && { export SSHD_PORT SSHD_DIR="$D/sshd" SSHD_USER; SSHD_USER=$(id -un); SSHD_PORT=$(port); rm -rf "$SSHD_DIR"; bash $T/sshd.sh "$SSHD_DIR" "$SSHD_PORT" & O=$!; for i in $(seq 100); do [ -f "$SSHD_DIR/log" ] && break; sleep 0.1; done; }
export DEBUGD_PORT; DEBUGD_PORT=$(row); python3 -I $T/debugd.py "$DEBUGD_PORT" & G=$!
python3 $T/httpd.py "$HTTP_PORT" "$D/http.log" & H=$!; python3 $T/ftpd.py "$FTP_PORT" "$D/ftp" "$D/ftp.log" ${TLS_DIR:+"$D/tls/srv.pem" "$D/tls/srv.key"} & F=$!; [ -n "$OLD_PORT" ] && { python3 -W ignore $T/oldtlsd.py "$OLD_PORT" "$D/tls" & Q=$!; FTP_TLS=TLSv1 python3 -W ignore $T/ftpd.py "$OLD_FTP" "$D/ftp" "$D/ftp-old.log" "$D/tls/srv.pem" "$D/tls/srv.key" & R=$!; }
trap 'kill $G $Q $R $H $F $X1 $X2 $C $N $O 2>/dev/null' EXIT; sleep 0.7
bad=0; [ $# -gt 0 ] || set -- $T/*.lua
for f in "$@"; do rm -rf "$D/home/data"; [ "$(basename "$f")" = many.lua ] && export NET_SESSIONS=20 || unset NET_SESSIONS; [ "$(basename "$f")" = lcurl_own.lua ] && export MOC_CURL_TRUST="$D/tls/ca.pem" || unset MOC_CURL_TRUST; HOME="$D/home" XDG_DATA_HOME="$D/home/data" XDG_CONFIG_HOME="$D/home/config" XDG_CACHE_HOME="$D/home/cache" timeout 120 "${NET_RUN:-$D/run}" "$f" > "$D/out" 2>&1 && grep -qE "^[A-Z0-9 ]+ OK$" "$D/out" || { bad=1; echo "FAIL $f"; tail -${LINES_SHOWN:-12} "$D/out" | cut -c1-600; }; done
[ $bad = 0 ] && echo "COMPAT-NET OK"; exit $bad

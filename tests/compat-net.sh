#!/bin/bash
# The net part against real local servers: engine + Swift HTTP hosts (Foundation on Linux). Loopback only. compat-net.sh [work folder] [file.lua …]
cd "$(dirname "$0")/.." || exit 1
command -v swiftc >/dev/null || { echo "SKIP: compat-net needs swiftc"; exit 0; }
python3 -I tests/gen_lua_embed.py Lua/handbook/handbook.lua MOC_HANDBOOK_LUA moc_load_handbook "tự viết theo handbook công khai, docs/HANDBOOK-PARITY.md" load | cmp -s - Lua/handbook/handbook_embed.c && bash tests/compat_embed.sh check || { echo "FAIL: an embedded copy is older than its Lua file"; exit 1; }
D=${1:-$(mktemp -d)}; shift; mkdir -p "$D/o" "$D/tmp"; D=$(cd "$D" && pwd); T=tests/compat_net
for f in iOS/AutoBridge.c iOS/FtpBackend.c iOS/MatrixDict.c tests/hoststub.c $T/host.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c third_party/{luasocket/src,libyaml,lyaml,lua-zlib}/*.c; do
  o="$D/o/$(tr / _ <<<"$f").o"; [ "$o" -nt "$f" ] || cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -I Lua -I iOS -c "$f" -o "$o" 2>"$D/cc.log" || { head -5 "$D/cc.log"; exit 1; }
done
[ "$D/run" -nt iOS/CompatNet.swift ] && [ "$D/run" -nt iOS/HttpHost.swift ] && [ -z "$(find "$D/o" -newer "$D/run" -name '*.o')" ] || \
  swiftc -O -import-objc-header $T/bridge.h iOS/HttpHost.swift iOS/CompatNet.swift $T/main.swift "$D"/o/*.o -lm -lpthread -ldl -lz -o "$D/run" 2>"$D/swift.log" || { grep -E "error|undefined" "$D/swift.log" | head; exit 1; }
port() { python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }
rm -rf "$D/ftp"; mkdir -p "$D/ftp/d/sub"; printf hello > "$D/ftp/a.txt"; printf worldwide > "$D/ftp/d/b.txt"; echo 1 > "$D/ftp/rmf_one.txt"; echo 2 > "$D/ftp/rmf_two.txt"
rm -rf "$D/home"; mkdir -p "$D/home"      # Foundation on Linux keeps its cookie file under the home folder: never the real one
export HTTP_PORT=$(port) FTP_PORT; FTP_PORT=$(port); export FTP_TMP="$D/tmp" MOC_STUB_DATA="$D/tmp" MOC_STUB_SOCKETS=1
python3 $T/httpd.py "$HTTP_PORT" "$D/http.log" & H=$!; python3 $T/ftpd.py "$FTP_PORT" "$D/ftp" "$D/ftp.log" & F=$!; trap 'kill $H $F 2>/dev/null' EXIT; sleep 0.7
bad=0; [ $# -gt 0 ] || set -- $T/*.lua
for f in "$@"; do rm -rf "$D/home/data"; HOME="$D/home" XDG_DATA_HOME="$D/home/data" XDG_CONFIG_HOME="$D/home/config" XDG_CACHE_HOME="$D/home/cache" timeout 120 "$D/run" "$f" > "$D/out" 2>&1 && grep -qE "^[A-Z0-9 ]+ OK$" "$D/out" || { bad=1; echo "FAIL $f"; tail -${LINES_SHOWN:-12} "$D/out" | cut -c1-600; }; done
[ $bad = 0 ] && echo "COMPAT-NET OK"; exit $bad

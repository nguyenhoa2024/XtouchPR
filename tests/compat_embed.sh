#!/bin/bash
# Regenerate Lua/compat/*_embed.c; with "check": only compare.
cd "$(dirname "$0")/.." || exit 1
for f in Lua/compat/*.lua; do
  p=$(basename "$f" .lua); o=Lua/compat/${p}_embed.c
  python3 -I tests/gen_lua_embed.py "$f" "MOC_COMPAT_$(tr a-z A-Z <<<"$p")" "moc_load_compat_$p" "Lua/compat" load > "$o.new" || exit 1
  if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match $f: run tests/compat_embed.sh"; exit 1; }
  else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
done
# Open source pure-Lua modules of the net part.
W=third_party/lua-websockets/websocket C=third_party/copas U=third_party/lua-curl/lua o=Lua/compat/net_modules_embed.c
python3 -I tests/gen_lua_pack.py MOC_COMPAT_NET_LUA "third_party, unmodified" copas=$C/copas.lua copas.ftp=$C/copas/ftp.lua copas.http=$C/copas/http.lua copas.future=$C/copas/future.lua copas.lock=$C/copas/lock.lua copas.queue=$C/copas/queue.lua \
  copas.semaphore=$C/copas/semaphore.lua copas.smtp=$C/copas/smtp.lua copas.timer=$C/copas/timer.lua binaryheap=third_party/binaryheap/binaryheap.lua timerwheel=third_party/timerwheel/timerwheel/init.lua \
  date=third_party/date/date.lua lyaml=third_party/lyaml/lyaml/init.lua lyaml.explicit=third_party/lyaml/lyaml/explicit.lua lyaml.implicit=third_party/lyaml/lyaml/implicit.lua lyaml.functional=third_party/lyaml/lyaml/functional.lua \
  websocket=third_party/lua-websockets/websocket.lua websocket.bit=$W/bit.lua websocket.client=$W/client.lua websocket.client_copas=$W/client_copas.lua websocket.client_ev=$W/client_ev.lua websocket.client_sync=$W/client_sync.lua \
  websocket.ev_common=$W/ev_common.lua websocket.frame=$W/frame.lua websocket.handshake=$W/handshake.lua websocket.server=$W/server.lua websocket.server_copas=$W/server_copas.lua websocket.server_ev=$W/server_ev.lua \
  websocket.sync=$W/sync.lua websocket.tools=$W/tools.lua luasec.ssl=third_party/luasec/ssl.lua luasec.ssl.https=third_party/luasec/ssl_https.lua luasec.https=third_party/luasec/https.lua \
  cURL=$U/cURL.lua cURL.safe=$U/cURL/safe.lua cURL.utils=$U/cURL/utils.lua cURL.impl.cURL=$U/cURL/impl/cURL.lua > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match third_party: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
# Lua files of luaposix (std part), unchanged.
o=Lua/compat/std_luaposix_embed.c; P=third_party/luaposix/lib/posix
python3 -I tests/gen_lua_pack.py MOC_LUAPOSIX_LUA "luaposix 36.3, third_party/luaposix/lib" posix=$P/init.lua posix._base=$P/_base.lua posix._bitwise=$P/_bitwise.lua posix._strict=$P/_strict.lua \
  posix.compat=$P/compat.lua posix.deprecated=$P/deprecated.lua posix.sys=$P/sys.lua posix.util=$P/util.lua > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match third_party/luaposix/lib: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
# Open source pure-Lua modules the original ships as files in its lua folder (docs/ORIGINAL-20261225.md, "Mô-đun mã nguồn mở đi kèm").
o=Lua/compat/oss_modules_embed.c; Q=third_party/lua-path M=third_party/luamqtt/mqtt
python3 -I tests/gen_lua_pack.py MOC_COMPAT_OSS_LUA "third_party, unmodified" serpent=third_party/serpent/serpent.lua inspect=third_party/inspect/inspect.lua mbox=third_party/luasocket/lua/mbox.lua \
  slaxml=third_party/slaxml/slaxml.lua slaxdom=third_party/slaxml/slaxdom.lua path=$Q/path.lua path.module=$Q/path/module.lua path.findfile=$Q/path/findfile.lua path.fs=$Q/path/fs.lua path.lfs.fs=$Q/path/lfs/fs.lua \
  path.lfs.impl.fs=$Q/path/lfs/impl/fs.lua path.syscall.fs=$Q/path/syscall/fs.lua path.win32.fs=$Q/path/win32/fs.lua path.win32.wcs=$Q/path/win32/wcs.lua mqtt=$M/init.lua mqtt.init=$M/init.lua mqtt.client=$M/client.lua \
  mqtt.bit53=$M/bit53.lua mqtt.bitwrap=$M/bitwrap.lua mqtt.const=$M/const.lua mqtt.ioloop=$M/ioloop.lua mqtt.luasocket=$M/luasocket.lua mqtt.luasocket-copas=$M/luasocket-copas.lua mqtt.luasocket_ssl=$M/luasocket_ssl.lua \
  mqtt.ngxsocket=$M/ngxsocket.lua mqtt.protocol=$M/protocol.lua mqtt.protocol4=$M/protocol4.lua mqtt.protocol5=$M/protocol5.lua mqtt.tools=$M/tools.lua mobdebug=third_party/mobdebug/mobdebug.lua > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match third_party: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
# The dictionary paddleocr_ncnn uses when it is given none.
o=Lua/compat/image_ppdict_embed.c
python3 -I tests/gen_lua_pack.py MOC_PPOCR_DICT "PaddleOCR, third_party/paddleocr" ppocrv5_dict=third_party/paddleocr/ppocrv5_dict.txt > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match third_party/paddleocr: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
# JavaScript of the jscore runtime (Lua/compat/jsnode/*.js, our own code).
o=Lua/compat/jsnode_embed.c
python3 -I tests/gen_js_embed.py Lua/compat/jsnode jsnet_webstreams_lib=third_party/web-streams-polyfill/ponyfill.js > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match Lua/compat/jsnode: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi

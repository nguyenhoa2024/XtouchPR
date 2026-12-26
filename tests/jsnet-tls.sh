#!/bin/bash
# TLS of the jscore runtime (tls, https) on the PC: the usual PC test build has no mbedTLS, so this one builds the test binary with the vendored mbedTLS (third_party/mbedtls),
# makes throw-away certificates with the openssl command, and runs tests/jsnet-tls/*.lua (answers of Node.js 20) plus the jsnet tests of tests/compat in that build.
#   bash tests/jsnet-tls.sh        -> "JSNET-TLS OK" or the failures. Everything it builds is in a temporary folder that is removed at the end.
cd "$(dirname "$0")/.." || exit 1
command -v openssl > /dev/null || { echo "JSNET-TLS SKIPPED: no openssl command"; exit 0; }
D=$(mktemp -d "${TMPDIR:-/tmp}/jsnet-tls.XXXXXX"); trap 'chmod -R u+rwx "$D" 2>/dev/null; rm -rf "$D"' EXIT
mkdir -p $D/o $D/m $D/w $D/c $D/t; export D
printf '%s\0' tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c |
  xargs -0 -P 8 -I{} bash -c 'nice -n 15 cc -std=c11 -O1 -w -I Lua -I iOS -I third_party/mbedtls/include -c "$1" -o "$D/o/$(tr / _ <<<"$1").o" || echo "BUILD FAILED $1"' _ {} > $D/build.txt 2>&1
printf '%s\0' third_party/mbedtls/library/*.c |
  xargs -0 -P 8 -I{} bash -c 'nice -n 15 cc -std=c11 -D_DEFAULT_SOURCE -O1 -w -I third_party/mbedtls/include -c "$1" -o "$D/m/$(basename "$1").o" || echo "BUILD FAILED $1"' _ {} >> $D/build.txt 2>&1
if grep -q "BUILD FAILED" $D/build.txt; then cat $D/build.txt; echo "JSNET-TLS FAILED: build"; exit 1; fi
cc $D/o/*.o $D/m/*.o -lm -lpthread -o $D/handbook 2>&1 | grep -v tmpnam | grep -i "error\|undefined" | head -5
( cd $D/c &&
  openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 3650 -subj "/CN=cb jsnet test CA" &&
  openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout srv.key -out srv.csr -subj "/C=VN/O=cb jsnet test/CN=localhost" &&
  printf 'subjectAltName=DNS:localhost,DNS:*.example.test,IP:127.0.0.1' > ext &&
  openssl x509 -req -in srv.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out srv.pem -days 3650 -extfile ext &&
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout self.key -out self.pem -days 3650 -subj "/CN=localhost" ) > $D/certs.txt 2>&1 || { cat $D/certs.txt; echo "JSNET-TLS FAILED: certificates"; exit 1; }
python3 -I - "$D" <<'PY' || exit 1
import json, os, sys
d = sys.argv[1]
pem = json.dumps(dict((k, open(os.path.join(d, 'c', f)).read()) for k, f in dict(ca='ca.pem', cert='srv.pem', key='srv.key', selfCert='self.pem', selfKey='self.key').items()))
for n in os.listdir('tests/jsnet-tls'):
    open(os.path.join(d, 't', 'jsnet_' + n), 'w').write(open(os.path.join('tests/jsnet-tls', n)).read().replace('@PEM@', pem))
PY
nice -n 15 bash tests/box.sh $D/w $D/handbook $D/w $D/t/*.lua tests/compat/jsnet_*.lua > $D/out.txt 2>&1
if grep -q "HANDBOOK OK" $D/out.txt && ! grep -q "SKIPPED: this build has no TLS" $D/out.txt; then echo "JSNET-TLS OK"; else grep -E "FAIL|SKIPPED|differ|got |want " $D/out.txt | head -40; tail -3 $D/out.txt; echo "JSNET-TLS FAILED"; exit 1; fi

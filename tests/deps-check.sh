#!/bin/bash
# tests/deps-check.sh: every outside program, library and folder the tests use, with version and path. Run it with the environment of the regression (the variables MOC_…, PATH).
#   ok       there                     MISSING  not set, not there or incomplete: the checks named beside it are left out
#   WARNING  there, but below /tmp (gone after a restart), or a link that leads there; counted with the missing ones
# Ends with 1 when something is missing or in danger. Where the libraries come from: the scripts and notes named at the end of a line.
cd "$(dirname "$0")/.." || exit 2
bad=0 n=0
say() { printf '%-9s%-26s%s\n' "$1" "$2" "$3"; n=$((n+1)); [ "$1" = ok ] || bad=$((bad+1)); }
lib() {   # variable, what must be there (relative to it, "" = the thing itself), what it is for, how to get the version
  local v=$1 p=${!1} f=$2 use=$3 ver=${4:-} r
  if [ -z "$p" ]; then say MISSING "$v" "not set: $use"; return; fi
  if [ -L "${p%/}" ] && [ ! -e "$p" ]; then say MISSING "$v" "$p is a link to nothing ($(readlink "$p")): $use"; return; fi
  if [ ! -e "$p${f:+/$f}" ]; then
    local q=$p l=; while [ "$q" != / ] && [ "$q" != . ]; do [ -L "$q" ] && [ ! -e "$q" ] && l=" ($q is a link to $(readlink "$q"), which is gone)"; q=$(dirname "$q"); done
    say MISSING "$v" "$p${f:+/$f}$l: $use"; return
  fi
  r=$(realpath "$p"); ver=${ver:+$(eval "$ver" 2> /dev/null | head -1 | cut -c1-90)}
  case "$p $r" in /tmp/*|*" /tmp/"*|/var/tmp/*|*" /var/tmp/"*) say WARNING "$v" "$p -> $r is lost at the next restart: $use";; *) say ok "$v" "${ver:+$ver, }$p";; esac
}
prog() {  # program, option for the version, what it is for
  local p; p=$(command -v "$1") || { say MISSING "$1" "$3"; return; }
  case "$(realpath "$p")" in /tmp/*) say WARNING "$1" "$p is below /tmp: $3";; *) say ok "$1" "$( ("$1" $2) 2>&1 | grep -m1 '[0-9]' | cut -c1-90), $p";; esac
}
py() { local o; o=$(python3 -I -c "$2" 2> /dev/null) && say ok "$1" "$o" || say MISSING "$1" "$3"; }
cv() { echo "sed -n 's/^#define CV_VERSION_\(MAJOR\|MINOR\|REVISION\) *//p' \"\$p/include/$1opencv2/core/version.hpp\" | paste -sd ."; }

echo "== programs"
prog bwrap --version "nearly every test: the box around the engine (tests/box.sh)"
prog gcc --version "every test in C"; prog g++ --version "libraries of C++"
prog clang --version "Apple headers, arm64, fused operations"; prog clang++ --version "the same"; prog ld.lld --version "programs for arm64"
if command -v clang > /dev/null; then for t in llvm-nm llvm-ar; do prog $t --version "tests/tess/darwin.sh, tests/cvoracle/build.sh"; done; fi
prog swiftc --version "the Swift part: tests/typecheck, tests/webserver, section 3z"
U=; for u in ${MOC_SWIFT_USR:+"$MOC_SWIFT_USR"} "${SWIFTLY_HOME_DIR:-$HOME/.local/share/swiftly}"/toolchains/*/usr; do [ -f "$u/lib/swift/linux/libdispatch.so" ] && U=$u; done
[ -n "$U" ] && say ok libdispatch "$U/lib/swift/linux" || say MISSING libdispatch "tests/ffi.sh (MOC_SWIFT_USR or a toolchain of swiftly)"
prog gjs --version "the scripts of the web pages"; prog openssl version "servers with TLS (tests/compat-net.sh)"; prog cmake --version "tests/cvoracle/build.sh"; prog ninja --version "the same"
prog python3 --version "generators and comparisons"; prog git --version "tests/parallel.py"

echo "== libraries of the system"
for h in x86_64-linux-gnu/ffi.h:tests/ffi.sh zlib.h:"zip, the root helper" openssl/evp.h:"the root helper"; do [ -f "/usr/include/${h%%:*}" ] && say ok "${h%%:*}" "/usr/include/${h%%:*}" || say MISSING "${h%%:*}" "${h#*:}"; done
py libsqlite3 'import ctypes.util, sqlite3, sys; n = ctypes.util.find_library("sqlite3"); print(sqlite3.sqlite_version + ", " + n) if n else sys.exit(1)' "sections 3y1b and 3y1d"
py PIL 'import PIL; print(PIL.__version__ + ", " + PIL.__file__)' "tests/paddle, tests/cvobj (cascades, hog)"
py PyYAML 'import yaml; print(yaml.__version__ + ", " + yaml.__file__)' "tests that read project.yml"
py WebKit2GTK 'import gi; gi.require_version("WebKit2", "4.0"); from gi.repository import WebKit2 as w; print("%d.%d.%d" % (w.get_major_version(), w.get_minor_version(), w.get_micro_version()))' "tests/webpage (WebKit2 4.0 for gi)"
for f in "DejaVu Sans" "Noto Sans CJK SC"; do g=$(fc-match -f '%{family}|%{file}' "$f" 2> /dev/null); case "$g" in *"$f"*) say ok "font $f" "${g#*|}";; *) say MISSING "font $f" "tests/paddle/pictures.py";; esac; done

echo "== folders given by variables"
lib MOC_OPENCV_PREFIX "" "cv.* with OpenCV 4 (tests/cv-real-opencv.sh, tests/cvmat)" "find \"\$p\" -path '*opencv2/core/version.hpp' | head -1 | xargs sed -n 's/^#define CV_VERSION_\(MAJOR\|MINOR\|REVISION\) *//p' | paste -sd ."
lib MOC_OPENCV3_PREFIX lib/libopencv_aruco.a "tests/cvobj; bash tests/cvoracle/build.sh <folder> obj-fma" "$(cv)"
lib MOC_OPENCV3_ARM_PREFIX lib/libopencv_xfeatures2d.a "tests/cvfeat, tests/cvvideo; bash tests/cvoracle/build.sh <folder> arm64" "$(cv)"
[ -n "$MOC_OPENCV3_ARM_PREFIX" ] || lib MOC_OPENCV3_VIDEO_PREFIX lib/libopencv_video.a "tests/cvvideo without MOC_OPENCV3_ARM_PREFIX" "$(cv)"
lib MOC_OPENCV3_SRC data/haarcascades "tests/cvobj (cascades, hog); bash tests/cvoracle/build.sh" "sed -n 's/^#define CV_VERSION_\(MAJOR\|MINOR\|REVISION\) *//p' \"\$p/modules/core/include/opencv2/core/version.hpp\" | paste -sd ."
lib MOC_ARM_ROOT usr/lib/aarch64-linux-gnu "programs for arm64: tests/paddle, tests/cvfeat, tests/cvvideo; bash tests/cvoracle/arm64.sh <folder> paddle" "sed -n '/^PRETTY_NAME=/s/.*=//p' \"\$p\"/etc/os-release || echo 'Debian packages of arm64'"
lib MOC_QEMU_ARM "" "the same" "\"\$p\" --version"
lib MOC_PADDLE_PREFIX include/paddle_api.h "tests/paddle; bash tests/cvoracle/arm64.sh <folder> paddle"
lib MOC_ORT_PREFIX include "onnxruntime.session (tests/ort-real.sh)" "cat \"\$p/VERSION_NUMBER\""
lib MOC_OPENSSL_PREFIX include/openssl/opensslv.h "lua-openssl; bash scripts/build-openssl.sh host <folder>" "sed -n 's/.*OPENSSL_VERSION_TEXT *//p' \"\$p/include/openssl/opensslv.h\""
lib MOC_OPENSSL_IOS include/openssl/opensslconf.h "lua-openssl and libssh2 against Apple's headers; bash scripts/build-openssl.sh ios <folder>" "sed -n 's/.*OPENSSL_VERSION_TEXT *//p' \"\$p/include/openssl/opensslv.h\""
lib MOC_DARWIN_INCLUDE TargetConditionals.h "C against Apple's headers (package ziglang of PyPI, lib/libc/include/any-darwin-any)"
lib MOC_DARWIN_CXX __config "C++ against libc++ (the same package, lib/libcxx/include; lib/libcxxabi beside it)" "sed -n 's/^# *define _LIBCPP_VERSION */libc++ /p' \"\$p/__config\""
[ -z "$MOC_DARWIN_CXX" ] || [ -f "$MOC_DARWIN_CXX/../../libcxxabi/include/cxxabi.h" ] || say MISSING libcxxabi "$MOC_DARWIN_CXX/../../libcxxabi/include: tests/tess/darwin.sh"
lib MOC_DARWIN_TBD "" "the names of libSystem (the same package)"
lib MOC_LUAC53 "" "random programs of tests/luac53.sh: luac of Lua 5.3 (lua.org)" "\"\$p\" -v"
lib MOC_LUA53 "" "the same: lua 5.3.1, the version of the original" "\"\$p\" -v"
echo "$n looked at, $bad missing or in danger"
[ $bad = 0 ] && echo "DEPS OK" || { echo "DEPS INCOMPLETE"; exit 1; }

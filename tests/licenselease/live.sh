#!/bin/bash
# live.sh <folder with the built test> <folder of the License Server>: the licence code of the application asks a real License Server on this computer (memory only, keys of its own). Needs Node.js.
set -e; T=$(cd "$1" && pwd)/licenselease; cd "$2"
coproc S { node --import tsx test/live-server.ts 2>/dev/null; }
exec 8<&"${S[0]}" 9>&"${S[1]}"                       # the pipe below runs in a shell of its own, which does not get those of coproc
read -r -t 30 ready base root kid pub key <&8; [ "$ready" = ready ] || { echo "the server did not start (node in PATH?)" >&2; exit 1; }
# The test writes a word to the server and waits for its answer; what is not a word ("> ...") goes to the screen.
P=$(mktemp -u); mkfifo "$P"; trap 'rm -f "$P"; kill $S_PID 2>/dev/null || true' EXIT
"$T" live "$base" "$root" "$kid" "$pub" "$key" < "$P" | while IFS= read -r line; do case "$line" in "> "*) echo "$line" >&9; read -r -t 20 answer <&8; echo "$answer";; *) echo "$line" >&2;; esac; done > "$P"
[ "${PIPESTATUS[0]}" = 0 ]

#!/bin/bash
# box.sh <folder> <command…>: runs a test program that can delete files, send signals or start programs. Only <folder> can be changed (and an empty /tmp of its own, gone afterwards);
# no network but its own loopback, no other processes.
D=$(cd "$1" && pwd) || exit 9; shift
tmp=(--tmpfs /tmp); for a in "$PWD" "$@"; do case "$a" in /tmp/*) e=/tmp/$(cut -d/ -f3 <<<"$a"); [ -e "$e" ] && tmp+=(--ro-bind "$e" "$e");; esac; done
exec bwrap --ro-bind / / --dev /dev --proc /proc "${tmp[@]}" --bind "$D" "$D" --unshare-all --die-with-parent --new-session --setenv HOME "$D" --setenv TMPDIR "$D" "$@"

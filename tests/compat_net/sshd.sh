#!/bin/bash
# sshd.sh FOLDER PORT: OpenSSH's own server for tests/compat_net/lcurl_auth.lua, in the foreground, as the user who calls it, on 127.0.0.1 only, with throw-away keys in FOLDER. Files: FOLDER/files.
set -e; mkdir -p "$1/files"; D=$(cd "$1" && pwd); P=$2; S=$(command -v sshd || echo /usr/sbin/sshd); [ -x "$S" ] || exit 1
if [ ! -f "$D/ok" ]; then
  k() { local f=$1; shift; ssh-keygen -q -C test -f "$D/$f" "$@"; }
  k host -t ed25519 -N ''; k ed -t ed25519 -N ''; k ed_pw -t ed25519 -N secret; k rsa -t rsa -b 2048 -N ''; k pem -t rsa -b 2048 -m PEM -N ''; k pem_pw -t rsa -b 2048 -m PEM -N secret; k ec -t ecdsa -b 256 -N ''; k stranger -t ed25519 -N ''
  for f in ed ed_pw rsa pem pem_pw ec; do cat "$D/$f.pub"; done > "$D/authorized"
  printf 'Port %s\nListenAddress 127.0.0.1\nHostKey %s\nAuthorizedKeysFile %s\nPidFile none\nUsePAM no\nStrictModes no\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitTTY no\nAllowTcpForwarding no\nMaxAuthTries 20\nMaxStartups 50\nSubsystem sftp internal-sftp\n' "$P" "'$D/host'" "'$D/authorized'" | tr "'" '"' > "$D/config"; touch "$D/ok"
fi
sed -i.bak "s/^Port .*/Port $P/" "$D/config"; exec "$S" -D -e -f "$D/config" 2> "$D/log"

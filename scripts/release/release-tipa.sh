#!/usr/bin/env bash
# One command from source to download link: raise the version, push, build on GitHub, check the .tipa, publish it.
#   scripts/release/release-tipa.sh                next version (0.4 -> 0.5), build number +1
#   scripts/release/release-tipa.sh --version 1.0  this version, build number +1
#   scripts/release/release-tipa.sh --publish-only <file.tipa>   check and publish a .tipa that is already built from this commit
# Needs: gh logged in, a clean tree on build/moc-tipa. MOC_PUBLISH_DIR: folder served as https://changer.purysever.com/dl/. Earlier files go to ../backups/xtouch.
set -euo pipefail
cd "$(dirname "$0")/../.."
REPO=nguyenhoa2024/XtouchPR BRANCH=build/moc-tipa NAME=xtouch
DEST=${MOC_PUBLISH_DIR:-$HOME/QuanLyPort/Sever-VietSpoof/server/downloads}
URL=https://changer.purysever.com/dl/$NAME.tipa
die(){ echo "release-tipa: $*" >&2; exit 1; }
want="" file=""
while [ $# -gt 0 ]; do case "$1" in --version) want=$2; shift 2;; --publish-only) file=$(realpath "$2"); shift 2;; *) die "unknown option $1";; esac; done
[ -d "$DEST" ] || die "publish folder not found: $DEST"
value(){ sed -nE "s/^  $1: \"([^\"]*)\"$/\1/p" project.yml; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

if [ -z "$file" ]; then
  [ "$(git branch --show-current)" = "$BRANCH" ] || die "switch to $BRANCH first"
  [ -z "$(git status --porcelain)" ] || die "the tree has uncommitted changes"
  bash tests/compat_embed.sh check || die "an embedded copy is older than its Lua file: the app would run the old one"
  git fetch -q origin "$BRANCH"
  [ "$(git rev-list --count "HEAD..origin/$BRANCH")" = 0 ] || die "GitHub has newer commits"
  old=$(value APP_VERSION) build=$(( $(value APP_BUILD) + 1 ))
  version=${want:-${old%.*}.$(( ${old##*.} + 1 ))}
  [[ "$version" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || die "bad version $version"
  sed -i -E "s/^  APP_VERSION: .*/  APP_VERSION: \"$version\"/; s/^  APP_BUILD: .*/  APP_BUILD: \"$build\"/" project.yml
  git commit -q -m "Release $version (build $build)" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" project.yml
  git push -q origin "$BRANCH"
  head=$(git rev-parse HEAD)
  echo "version $old -> $version (build $build), commit ${head:0:7}"
  gh workflow run build-tipa.yml -R $REPO --ref "$BRANCH"
  run=""
  for _ in $(seq 30); do sleep 4; run=$(gh api "repos/$REPO/actions/workflows/build-tipa.yml/runs?head_sha=$head&per_page=1" --jq '.workflow_runs[0].id // empty'); [ -n "$run" ] && break; done
  [ -n "$run" ] || die "the build did not start"
  echo "build https://github.com/$REPO/actions/runs/$run"
  while :; do state=$(gh api "repos/$REPO/actions/runs/$run" --jq '.status+" "+(.conclusion//"")'); [[ "$state" == completed* ]] && break; sleep 10; done
  [ "$state" = "completed success" ] || die "build failed: $state"
  gh run download "$run" -R $REPO -n XtouchPR-tipa -D "$work"
  file=$work/XtouchPR.tipa
else
  version=$(value APP_VERSION) build=$(value APP_BUILD)
fi

cat > "$work/r.c" <<'C'
#include <stdio.h>
extern long moc_read_signed_entitlements(const char *path, char *out, size_t cap);
int main(int c, char **v){ static char b[1<<20]; if(c < 2 || moc_read_signed_entitlements(v[1], b, sizeof b) <= 0) return 1; fputs(b, stdout); return 0; }
C
cc -std=c11 -O1 -o "$work/reader" "$work/r.c" iOS/EntitlementReader.c
python3 -I scripts/release/tipa_check.py "$file" "$version" "$build" "$work/reader" || die "the .tipa is not what was asked for; nothing published"
python3 -I tests/bundle.py "$file" > "$work/bundle.txt" || { grep -v "^OK" "$work/bundle.txt"; die "the package does not hold what this checkout needs; nothing published"; }

# Keep the file that is online now, then replace both files in one step each (a download in progress keeps reading the old file).
if [ -f "$DEST/$NAME.tipa" ]; then
  mkdir -p "$DEST/../backups/$NAME"
  was=$(python3 -I scripts/release/tipa_check.py "$DEST/$NAME.tipa" --version | tr ' ' '-') || was=unknown
  cp -p "$DEST/$NAME.tipa" "$DEST/../backups/$NAME/$NAME-$was-$(date -r "$DEST/$NAME.tipa" +%Y%m%d-%H%M%S).tipa"
fi
sum=$(sha256sum "$file" | cut -d' ' -f1)
install -m 644 "$file" "$DEST/.$NAME.tipa.new" && mv -f "$DEST/.$NAME.tipa.new" "$DEST/$NAME.tipa"
python3 -I - "$DEST/.$NAME.manifest.new" "$NAME" "$version" "$build" "$URL" "$sum" "$(stat -c %s "$file")" <<'PY'
import datetime, json, sys
out, name, version, build, url, digest, size = sys.argv[1:]
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")
json.dump({"tag": name, "cfBundleVersion": build, "versionName": version, "file": name + ".tipa", "url": url, "sha256": digest, "size": int(size), "builtAt": now}, open(out, "w"), indent=2)
PY
mv -f "$DEST/.$NAME.manifest.new" "$DEST/$NAME.manifest.json"
got=$(curl -fsS -m 120 -H 'Cache-Control: no-cache' "$URL" | sha256sum | cut -d' ' -f1)
[ "$got" = "$sum" ] || die "the link still serves another file"
echo "published $version (build $build): $URL"

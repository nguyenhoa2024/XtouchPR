#!/usr/bin/env bash
# Shared definitions for XtouchPR workspace tools.
# MAIN  = official, full source of record (do NOT auto-edit/build).
# TEST  = development / fix / regression workspace (Claude + Codex work here).
# Paths are absolute and quoted everywhere (TEST path contains a space).
set -euo pipefail

MAIN_DIR="${MOC_MAIN_DIR:-$HOME/Documents/XtouchPR}"
TEST_DIR="${MOC_TEST_DIR:-$HOME/QuanLyPort/File deb/xxtouch/Moc}"
BACKUP_ROOT="${MOC_BACKUP_DIR:-$HOME/Documents/XtouchPR-backups}"

# Dirs/patterns that are NOT project source and must never flow TEST->MAIN.
# (.ai = copyrighted originals + temp; .codex-watch = TEST-only Codex logs;
#  runtime/build/secret/db artifacts.)
SYNC_EXCLUDES=(
  --exclude='/.ai/'
  --exclude='/.codex-watch/'
  --exclude='/output/'
  --exclude='*.tipa'
  --exclude='*.sqlite'
  --exclude='*.sqlite-*'
  --exclude='.env'
  --exclude='*.pem'
  --exclude='*.key'
  --exclude='/.git/worktrees/'
  --exclude='/license-server/backups/'
  --exclude='/license-server/dist/'
)

LS_EXPECTED=36   # license-server source files expected in MAIN (loss guard); not tracked by git since 2026-12-20

c_red()   { printf '\033[31m%s\033[0m\n' "$*"; }
c_grn()   { printf '\033[32m%s\033[0m\n' "$*"; }
c_ylw()   { printf '\033[33m%s\033[0m\n' "$*"; }

git_head()  { git -C "$1" rev-parse HEAD 2>/dev/null || echo "(no git)"; }
git_tree()  { git -C "$1" rev-parse HEAD^{tree} 2>/dev/null || echo "(no git)"; }
git_dirty() { git -C "$1" status --porcelain 2>/dev/null | wc -l | tr -d ' '; }
tracked()   { git -C "$1" ls-files 2>/dev/null | wc -l | tr -d ' '; }
ls_tracked(){ git -C "$1" ls-files license-server 2>/dev/null | wc -l | tr -d ' '; }
# License server source on disk: the live service runs from MAIN/license-server, so an update must leave it byte-identical.
ls_files()  { ( cd "$1/license-server" 2>/dev/null && find . \( -name node_modules -o -name dist -o -name backups \) -prune -o -type f ! -name .env -print | wc -l | tr -d ' ' ) || echo 0; }
ls_hash()   { ( cd "$1/license-server" 2>/dev/null && find . -name node_modules -prune -o -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1 ) || echo none; }
dir_size()  { du -sh "$1" 2>/dev/null | cut -f1; }

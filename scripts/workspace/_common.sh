#!/usr/bin/env bash
# Shared definitions for XtouchPR workspace tools.
# MAIN  = official, full source of record (do NOT auto-edit/build).
# TEST  = development / fix / regression workspace (Claude + Codex work here).
# Paths are absolute and quoted everywhere (TEST path contains a space).
set -euo pipefail

MAIN_DIR="/home/hoanguyen/Documents/XtouchPR"
TEST_DIR="/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc"
BACKUP_ROOT="/home/hoanguyen/Documents/XtouchPR-backups"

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

LS_EXPECTED=36   # license-server tracked files expected (loss guard)

c_red()   { printf '\033[31m%s\033[0m\n' "$*"; }
c_grn()   { printf '\033[32m%s\033[0m\n' "$*"; }
c_ylw()   { printf '\033[33m%s\033[0m\n' "$*"; }

git_head()  { git -C "$1" rev-parse HEAD 2>/dev/null || echo "(no git)"; }
git_tree()  { git -C "$1" rev-parse HEAD^{tree} 2>/dev/null || echo "(no git)"; }
git_dirty() { git -C "$1" status --porcelain 2>/dev/null | wc -l | tr -d ' '; }
tracked()   { git -C "$1" ls-files 2>/dev/null | wc -l | tr -d ' '; }
ls_tracked(){ git -C "$1" ls-files license-server 2>/dev/null | wc -l | tr -d ' '; }
dir_size()  { du -sh "$1" 2>/dev/null | cut -f1; }

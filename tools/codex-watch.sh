#!/usr/bin/env bash
# codex-watch.sh — theo dõi commit mới trên build/moc-tipa, đưa vào hàng đợi và chạy Codex review.
#
# Vai trò: PHÁT HIỆN + REVIEW. Watcher KHÔNG tự vá, KHÔNG tự commit, KHÔNG push, KHÔNG merge.
# Bản vá do Claude thực hiện, kiểm thử và phê duyệt trước khi tích hợp (xem REVIEW_WORKFLOW.md).
#
# Ràng buộc (yêu cầu):
#   - Chỉ theo dõi repository XtouchPR, chỉ branch build/moc-tipa.
#   - Không review trùng SHA (dedup qua state).
#   - Không chạy nhiều phiên review chồng chéo (khoá qua pidfile).
#   - Có log + trạng thái; có Start/Stop/Status/Once.
#   - Tối đa 3 vòng xử lý một SHA; vượt -> ghi BLOCKER.
#
# Dùng:
#   tools/codex-watch.sh once            # một chu kỳ: phát hiện + review (foreground)
#   tools/codex-watch.sh start [giây]    # chạy nền, mặc định 300s/lần
#   tools/codex-watch.sh stop
#   tools/codex-watch.sh status
#   tools/codex-watch.sh reset <sha>     # xoá đếm vòng cho 1 SHA (cho phép review lại)
set -euo pipefail

REPO_SLUG="XtouchPR"
BRANCH="build/moc-tipa"
MAX_ROUNDS=3
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

STATE_DIR="$ROOT/.codex-watch"
LOG="$STATE_DIR/watch.log"
PIDFILE="$STATE_DIR/watch.pid"
LOCK="$STATE_DIR/review.lock"
REVIEWED="$STATE_DIR/reviewed"          # danh sách SHA đã review xong (dedup)
ROUNDS_DIR="$STATE_DIR/rounds"          # đếm vòng mỗi SHA
RAW_DIR="$STATE_DIR/reviews"            # log thô Codex (gitignored)
BLOCKER="$STATE_DIR/BLOCKER"
mkdir -p "$STATE_DIR" "$ROUNDS_DIR" "$RAW_DIR"
touch "$REVIEWED"

log(){ printf '%s %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG" >&2; }

guard_repo(){
  local url; url="$(git remote get-url origin 2>/dev/null || true)"
  case "$url" in
    *"$REPO_SLUG"*) : ;;
    *) log "TỪ CHỐI: origin ($url) không phải $REPO_SLUG"; exit 2 ;;
  esac
}

current_sha(){ git rev-parse HEAD; }   # HEAD của branch đang làm việc (== cái sẽ push)

rounds_of(){ local s="$1"; [ -f "$ROUNDS_DIR/$s" ] && cat "$ROUNDS_DIR/$s" || echo 0; }
bump_rounds(){ local s="$1" n; n=$(( $(rounds_of "$s") + 1 )); echo "$n" > "$ROUNDS_DIR/$s"; echo "$n"; }

review_once(){
  guard_repo
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$BRANCH" ] || { log "Bỏ qua: không ở branch $BRANCH"; return 0; }

  local sha; sha="$(current_sha)"
  if grep -qx "$sha" "$REVIEWED"; then log "Dedup: $sha đã review, bỏ qua."; return 0; fi
  if [ -f "$BLOCKER" ]; then log "Có BLOCKER ($(cat "$BLOCKER")); dừng chu kỳ. Xoá file để tiếp tục."; return 0; fi

  # khoá chống chồng chéo
  if ! ( set -o noclobber; echo "$$" > "$LOCK" ) 2>/dev/null; then
    log "Đang có phiên review khác (lock $LOCK); bỏ qua."; return 0
  fi
  trap 'rm -f "$LOCK"' RETURN

  local n; n="$(bump_rounds "$sha")"
  if [ "$n" -gt "$MAX_ROUNDS" ]; then
    echo "SHA $sha vượt $MAX_ROUNDS vòng review mà chưa sạch — cần người xử lý." > "$BLOCKER"
    log "BLOCKER: $sha vượt $MAX_ROUNDS vòng."; return 0
  fi

  log "Review vòng $n cho $sha ..."
  local raw="$RAW_DIR/$sha.log"
  if codex review --trust --commit "$sha" >"$raw" 2>&1; then
    log "Codex xong (exit 0) cho $sha. Log thô: $raw"
    # Đánh dấu đã review (dedup). Việc đọc findings + vá là của Claude (REVIEW_WORKFLOW.md).
    grep -qx "$sha" "$REVIEWED" || echo "$sha" >> "$REVIEWED"
    log "Hàng đợi: trống. Chờ Claude curate reviews/$sha.md nếu có findings."
  else
    local rc=$?
    log "Codex LỖI (exit $rc) cho $sha. Xem $raw. Vòng này tính vào MAX_ROUNDS."
    return 0
  fi
}

STOP=0
daemon_loop(){
  local interval="${1:-300}"
  log "Watcher BẮT ĐẦU (repo=$REPO_SLUG branch=$BRANCH interval=${interval}s pid=$$)"
  echo "$$" > "$PIDFILE"
  trap 'STOP=1' TERM INT
  while [ "$STOP" -eq 0 ]; do
    review_once || true
    # ngủ theo bước 1s để Stop phản hồi trong ~1s (không hoãn tín hiệu sau sleep dài)
    local i=0
    while [ "$i" -lt "$interval" ] && [ "$STOP" -eq 0 ]; do sleep 1; i=$((i+1)); done
  done
  log "Watcher DỪNG (pid=$$)"; rm -f "$PIDFILE"
}

cmd="${1:-status}"
case "$cmd" in
  once)  review_once ;;
  start)
    if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
      echo "Đã chạy (pid $(cat "$PIDFILE"))."; exit 0
    fi
    nohup "$0" __loop "${2:-300}" >/dev/null 2>&1 &
    sleep 1; echo "Đã khởi động watcher (pid $(cat "$PIDFILE" 2>/dev/null || echo '?'))."
    ;;
  __loop) daemon_loop "${2:-300}" ;;   # nội bộ: thân daemon
  stop)
    if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
      kill -TERM "$(cat "$PIDFILE")"; echo "Đã gửi tín hiệu dừng."
    else echo "Không có watcher đang chạy."; fi
    ;;
  status)
    echo "repo=$REPO_SLUG branch=$BRANCH max_rounds=$MAX_ROUNDS"
    if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then echo "trạng thái: ĐANG CHẠY (pid $(cat "$PIDFILE"))"; else echo "trạng thái: dừng"; fi
    echo "HEAD hiện tại: $(current_sha 2>/dev/null || echo '?')"
    echo "SHA đã review: $(wc -l < "$REVIEWED" 2>/dev/null || echo 0)"
    [ -f "$BLOCKER" ] && echo "BLOCKER: $(cat "$BLOCKER")" || echo "BLOCKER: không"
    ;;
  reset) [ -n "${2:-}" ] && rm -f "$ROUNDS_DIR/$2" && sed -i "/^$2$/d" "$REVIEWED" 2>/dev/null; rm -f "$BLOCKER"; echo "Đã reset ${2:-}." ;;
  *) echo "Dùng: $0 {once|start [giây]|stop|status|reset <sha>}"; exit 1 ;;
esac

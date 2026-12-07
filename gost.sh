#!/usr/bin/env bash
# gost 进程管理脚本：start | stop | status | restart
# 默认：configs/local/gost.plugin.yml（真实部署）；可用 GOST_CONF 覆盖

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 可通过环境变量覆盖
GOST_BIN="${GOST_BIN:-${SCRIPT_DIR}/gost}"
GOST_CONF="${GOST_CONF:-${SCRIPT_DIR}/configs/local/gost.plugin.yml}"
GOST_PID_FILE="${GOST_PID_FILE:-${SCRIPT_DIR}/gost.pid}"
GOST_LOG_FILE="${GOST_LOG_FILE:-${SCRIPT_DIR}/gost.log}"

usage() {
    cat <<EOF
Usage: $(basename "$0") {start|stop|status|restart}

Environment (optional):
  GOST_BIN       gost 可执行文件路径 (default: ${SCRIPT_DIR}/gost)
  GOST_CONF      配置文件路径       (default: ${SCRIPT_DIR}/configs/local/gost.plugin.yml)
  GOST_PID_FILE  PID 文件路径       (default: ${SCRIPT_DIR}/gost.pid)
  GOST_LOG_FILE  日志文件路径       (default: ${SCRIPT_DIR}/gost.log)

Examples:
  ./gost.sh start
  GOST_CONF=${SCRIPT_DIR}/configs/gost.plugin.example.yml ./gost.sh restart
  GOST_CONF=${SCRIPT_DIR}/configs/local/gost.plugin.yml ./gost.sh restart
EOF
}

is_running() {
    local pid
    if [ ! -f "$GOST_PID_FILE" ]; then
        return 1
    fi
    pid=$(cat "$GOST_PID_FILE" 2>/dev/null || true)
    if [ -z "${pid}" ]; then
        return 1
    fi
    if kill -0 "$pid" 2>/dev/null; then
        return 0
    fi
    return 1
}

get_pid() {
    if [ -f "$GOST_PID_FILE" ]; then
        cat "$GOST_PID_FILE" 2>/dev/null || true
    fi
}

do_start() {
    if is_running; then
        echo "gost is already running (pid=$(get_pid))"
        return 0
    fi

    if [ ! -x "$GOST_BIN" ]; then
        # 尝试 PATH 中的 gost
        if command -v gost >/dev/null 2>&1; then
            GOST_BIN="$(command -v gost)"
        else
            echo "error: gost binary not found: $GOST_BIN" >&2
            echo "  build it first: go build -o gost ./cmd/gost/..." >&2
            echo "  or set GOST_BIN=/path/to/gost" >&2
            return 1
        fi
    fi

    if [ ! -f "$GOST_CONF" ]; then
        echo "error: config not found: $GOST_CONF" >&2
        return 1
    fi

    # 清理残留 pid
    rm -f "$GOST_PID_FILE"

    nohup "$GOST_BIN" -C "$GOST_CONF" >>"$GOST_LOG_FILE" 2>&1 &
    local pid=$!
    echo "$pid" >"$GOST_PID_FILE"

    # 短暂等待，确认进程仍在
    sleep 0.5
    if kill -0 "$pid" 2>/dev/null; then
        echo "gost started (pid=$pid, conf=$GOST_CONF)"
        echo "log: $GOST_LOG_FILE"
        return 0
    fi

    rm -f "$GOST_PID_FILE"
    echo "error: gost failed to start; see $GOST_LOG_FILE" >&2
    return 1
}

do_stop() {
    if ! is_running; then
        echo "gost is not running"
        rm -f "$GOST_PID_FILE"
        return 0
    fi

    local pid
    pid=$(get_pid)
    echo "stopping gost (pid=$pid)..."
    kill "$pid" 2>/dev/null || true

    local i=0
    while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 20 ]; do
        sleep 0.25
        i=$((i + 1))
    done

    if kill -0 "$pid" 2>/dev/null; then
        echo "gost did not exit in time, sending SIGKILL"
        kill -9 "$pid" 2>/dev/null || true
        sleep 0.2
    fi

    rm -f "$GOST_PID_FILE"
    echo "gost stopped"
}

do_status() {
    if is_running; then
        local pid
        pid=$(get_pid)
        echo "gost is running (pid=$pid)"
        echo "  bin:  $GOST_BIN"
        echo "  conf: $GOST_CONF"
        echo "  log:  $GOST_LOG_FILE"
        return 0
    fi

    if [ -f "$GOST_PID_FILE" ]; then
        echo "gost is not running (stale pid file: $GOST_PID_FILE)"
        return 1
    fi
    echo "gost is not running"
    return 1
}

do_restart() {
    do_stop
    do_start
}

case "${1:-}" in
start)
    do_start
    ;;
stop)
    do_stop
    ;;
status)
    do_status
    ;;
restart)
    do_restart
    ;;
-h | --help | help)
    usage
    ;;
*)
    usage >&2
    exit 2
    ;;
esac

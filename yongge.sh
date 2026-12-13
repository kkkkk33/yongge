
#!/usr/bin/env bash

# ============================================================
# 勇哥 Sing-box 原版启动器
# 原版 sb.sh 不作任何修改，只增加 Telegram 推送
# ============================================================

set -o pipefail

URL="https://raw.githubusercontent.com/yonggekkk/sing-box-yg/main/sb.sh"
CONFIG="/root/.config/yongge-telegram.env"
LOG_FILE="/var/log/yongge-sb-install.log"

# ---------- 参数处理 ----------
case "${1:-}" in
    -l)
        echo "勇哥 Sing-box 原版启动器"
        echo "原版地址：$URL"
        echo "Telegram 推送：支持"
        echo "安装命令：bash yongge.sh -i"
        exit 0
        ;;
    -i)
        ;;
    *)
        echo "用法："
        echo "  -l    查看脚本信息"
        echo "  -i    自动执行安装"
        exit 1
        ;;
esac

# ---------- 权限检查 ----------
if [[ "$EUID" -ne 0 ]]; then
    echo "请使用 root 权限运行！"
    exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
    echo "缺少 curl，无法下载原版脚本。"
    exit 1
fi

# ---------- Telegram 配置 ----------
TG_TOKEN="${TG_TOKEN:-8526087156:AAHR5forb44MA061r0zgcPMiGtkkxHD5K6o}"
TG_CHAT_ID="${TG_CHAT_ID:-6303873752}"

if [[ -f "$CONFIG" ]]; then
    set -a
    source "$CONFIG"
    set +a
fi

# ---------- Telegram 推送函数 ----------
tg_send() {
    local MESSAGE="$1"

    [[ -n "$TG_TOKEN" && -n "$TG_CHAT_ID" ]] || return 0

    curl -fsS --connect-timeout 5 --max-time 15 \
        -X POST \
        "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" \
        --data-urlencode "chat_id=${TG_CHAT_ID}" \
        --data-urlencode "text=${MESSAGE}" \
        >/dev/null 2>&1 || true
}

# ---------- 下载原版脚本 ----------
TMP_SCRIPT="$(mktemp)" || exit 1
trap 'rm -f "$TMP_SCRIPT"' EXIT

echo "正在下载勇哥官方原版脚本..."

if ! curl -fLsS --retry 3 "$URL" -o "$TMP_SCRIPT"; then
    tg_send "❌ 勇哥 Sing-box 脚本下载失败。服务器：$(hostname)"
    echo "原版脚本下载失败！"
    exit 1
fi

# ---------- 原版脚本完整性检查 ----------
if ! grep -q 'instsllsingbox' "$TMP_SCRIPT"; then
    tg_send "❌ 勇哥 Sing-box 原版脚本检查失败。服务器：$(hostname)"
    echo "原版脚本检查失败，停止运行。"
    exit 1
fi

# ---------- 自动选择 iptables-persistent 保存规则 Yes ----------
if command -v debconf-set-selections >/dev/null 2>&1; then
    printf '%s\n' \
        'iptables-persistent iptables-persistent/autosave_v4 boolean true' \
        'iptables-persistent iptables-persistent/autosave_v6 boolean true' \
        | debconf-set-selections
fi

# ---------- 获取服务器信息 ----------
SERVER_NAME="$(hostname)"
SERVER_IP="$(hostname -I 2>/dev/null | xargs)"

tg_send "🚀 勇哥 Sing-box 开始安装
服务器：${SERVER_NAME}
IP：${SERVER_IP}"

echo "=========================================="
echo "开始运行勇哥 Sing-box 官方原版脚本"
echo "首次菜单自动输入：1"
echo "后续输入：默认回车"
echo "=========================================="

# ---------- 执行原版脚本 ----------
set +e
{
    printf '1\n'
    yes ''
} | bash "$TMP_SCRIPT" 2>&1 | tee "$LOG_FILE"

PIPE_STATUS=("${PIPESTATUS[@]}")
INSTALL_STATUS="${PIPE_STATUS[1]}"

# ---------- 安装结果推送 ----------
if [[ "$INSTALL_STATUS" -eq 0 ]]; then
    tg_send "✅ 勇哥 Sing-box 原版脚本执行结束
状态：退出码 0
服务器：${SERVER_NAME}
IP：${SERVER_IP}
日志：${LOG_FILE}"

    echo "=========================================="
    echo "原版脚本执行结束，退出码：0"
    echo "=========================================="
else
    tg_send "❌ 勇哥 Sing-box 原版脚本执行失败
退出码：${INSTALL_STATUS}
服务器：${SERVER_NAME}
IP：${SERVER_IP}
日志：${LOG_FILE}"

    echo "=========================================="
    echo "原版脚本执行失败，退出码：${INSTALL_STATUS}"
    echo "=========================================="
fi

exit "$INSTALL_STATUS"


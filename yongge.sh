
#!/usr/bin/env bash

# ============================================================
# 勇哥 Sing-box 原版启动器
# 原版 sb.sh 完全不修改
# 外部增加：Telegram 代理节点和订阅推送
# ============================================================

set -o pipefail

URL="https://raw.githubusercontent.com/yonggekkk/sing-box-yg/main/sb.sh"
CONFIG="/root/.config/yongge-telegram.env"
LOG_FILE="/var/log/yongge-sb-install.log"

# ---------- 参数处理 ----------
case "${1:-}" in
    -l)
        echo "勇哥 Sing-box 原版启动器"
        echo "功能：安装原版 Sing-box，并推送代理节点和订阅到 Telegram"
        echo "原版地址：$URL"
        echo "安装命令：bash yongge.sh -i"
        exit 0
        ;;
    -i)
        ;;
    *)
        echo "用法："
        echo "  -l    查看脚本信息"
        echo "  -i    自动执行安装并推送代理"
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

# ---------- Telegram 发送文本 ----------
tg_send() {
    local MESSAGE="$1"

    [[ -n "$TG_TOKEN" && -n "$TG_CHAT_ID" ]] || return 0

    curl -fsS --connect-timeout 5 --max-time 20 \
        -X POST \
        "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" \
        --data-urlencode "chat_id=${TG_CHAT_ID}" \
        --data-urlencode "text=${MESSAGE}" \
        >/dev/null 2>&1 || true
}

# ---------- Telegram 发送文件 ----------
tg_send_file() {
    local TITLE="$1"
    local FILE="$2"

    [[ -s "$FILE" ]] || return 0
    [[ -n "$TG_TOKEN" && -n "$TG_CHAT_ID" ]] || return 0

    curl -fsS --connect-timeout 5 --max-time 60 \
        -X POST \
        "https://api.telegram.org/bot${TG_TOKEN}/sendDocument" \
        -F "chat_id=${TG_CHAT_ID}" \
        -F "document=@${FILE}" \
        -F "caption=${TITLE}" \
        >/dev/null 2>&1 || true
}

# ---------- 自动判断文本还是文件发送 ----------
tg_send_proxy_file() {
    local TITLE="$1"
    local FILE="$2"
    local CONTENT

    [[ -s "$FILE" ]] || return 0

    CONTENT="$(cat "$FILE" 2>/dev/null)"

    [[ -n "$CONTENT" ]] || return 0

    if [[ ${#CONTENT} -le 3500 ]]; then
        tg_send "🚀 ${TITLE}

${CONTENT}"
    else
        tg_send_file "$TITLE" "$FILE"
    fi
}

# ---------- 推送实际代理节点 ----------
tg_send_proxy() {

    if [[ -z "$TG_TOKEN" || -z "$TG_CHAT_ID" ]]; then
        echo "未配置 Telegram，跳过代理推送。"
        return 0
    fi

    if [[ ! -d /etc/s-box ]]; then
        echo "没有找到 /etc/s-box，无法读取代理文件。"
        return 0
    fi

    echo "=========================================="
    echo "开始推送实际生成的代理节点"
    echo "=========================================="

    # ---------- VLESS ----------
    tg_send_proxy_file \
        "VLESS-Reality 节点" \
        "/etc/s-box/vl_reality.txt"

    # ---------- VMess ----------
    tg_send_proxy_file \
        "VMess-WS 节点" \
        "/etc/s-box/vm_ws.txt"

    tg_send_proxy_file \
        "VMess-WS-TLS 节点" \
        "/etc/s-box/vm_ws_tls.txt"

    # ---------- VMess Argo ----------
    tg_send_proxy_file \
        "VMess-Argo 临时节点" \
        "/etc/s-box/vm_ws_argols.txt"

    tg_send_proxy_file \
        "VMess-Argo 固定节点" \
        "/etc/s-box/vm_ws_argogd.txt"

    # ---------- Hysteria2 ----------
    tg_send_proxy_file \
        "Hysteria2 节点" \
        "/etc/s-box/hy2.txt"

    # ---------- TUIC ----------
    tg_send_proxy_file \
        "TUIC v5 节点" \
        "/etc/s-box/tuic5.txt"

    # ---------- AnyTLS ----------
    tg_send_proxy_file \
        "AnyTLS 节点" \
        "/etc/s-box/an.txt"

    # ---------- Sing-box 订阅 ----------
    if [[ -s /etc/s-box/sing_box_gitlab.txt ]]; then

        tg_send_proxy_file \
            "Sing-box 订阅链接" \
            "/etc/s-box/sing_box_gitlab.txt"

    else

        # 没有订阅链接时，发送原版生成的分段客户端配置
        tg_send_file "Sing-box 客户端配置 1/4" \
            "/etc/s-box/sing_box_client1.txt"

        tg_send_file "Sing-box 客户端配置 2/4" \
            "/etc/s-box/sing_box_client2.txt"

        tg_send_file "Sing-box 客户端配置 3/4" \
            "/etc/s-box/sing_box_client3.txt"

        tg_send_file "Sing-box 客户端配置 4/4" \
            "/etc/s-box/sing_box_client4.txt"
    fi

    # ---------- Mihomo / Clash Meta 订阅 ----------
    if [[ -s /etc/s-box/clash_meta_gitlab.txt ]]; then

        tg_send_proxy_file \
            "Mihomo / Clash Meta 订阅链接" \
            "/etc/s-box/clash_meta_gitlab.txt"

    else

        # 没有订阅链接时，发送原版生成的分段客户端配置
        tg_send_file "Mihomo 客户端配置 1/2" \
            "/etc/s-box/clash_meta_client1.txt"

        tg_send_file "Mihomo 客户端配置 2/2" \
            "/etc/s-box/clash_meta_client2.txt"
    fi

    # ---------- 聚合订阅 ----------
    tg_send_proxy_file \
        "聚合节点订阅" \
        "/etc/s-box/jhsub.txt"

    echo "代理节点和订阅推送流程结束。"
}

# ---------- 下载勇哥官方原版 ----------
TMP_SCRIPT="$(mktemp)" || exit 1
trap 'rm -f "$TMP_SCRIPT"' EXIT

echo "正在下载勇哥官方原版脚本..."

if ! curl -fLsS --retry 3 "$URL" -o "$TMP_SCRIPT"; then
    echo "原版脚本下载失败！"
    exit 1
fi

# ---------- 原版完整性检查 ----------
if ! grep -q 'instsllsingbox' "$TMP_SCRIPT"; then
    echo "原版脚本检查失败，停止运行。"
    exit 1
fi

# ---------- iptables-persistent 自动选择 Yes ----------
if command -v debconf-set-selections >/dev/null 2>&1; then
    printf '%s\n' \
        'iptables-persistent iptables-persistent/autosave_v4 boolean true' \
        'iptables-persistent iptables-persistent/autosave_v6 boolean true' \
        | debconf-set-selections
fi

# ---------- 开始安装 ----------
echo "=========================================="
echo "开始执行勇哥 Sing-box 官方原版"
echo "首次菜单输入：1"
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

# ---------- 安装成功后推送代理 ----------
if [[ "$INSTALL_STATUS" -eq 0 ]]; then

    echo "原版脚本执行结束。"

    sleep 3

    tg_send_proxy

else

    echo "原版脚本执行失败，退出码：${INSTALL_STATUS}"
    echo "本次不推送代理信息。"

fi

exit "$INSTALL_STATUS"

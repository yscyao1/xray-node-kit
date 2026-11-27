#!/usr/bin/env bash
# xray-node-kit / install.sh
# 一键在全新 VPS 上部署 VLESS + REALITY 节点（默认 443 端口）
# 目标系统：Ubuntu 20.04+ / Debian 11+，需 root 权限
# 用法：
#   sudo bash install.sh
#   PORT=8443 SNI=www.microsoft.com sudo -E bash install.sh
set -euo pipefail

PORT="${PORT:-443}"
SNI="${SNI:-www.microsoft.com}"
DEST="${DEST:-www.microsoft.com:443}"
NAME="${NAME:-xray-node}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="/usr/local/etc/xray/config.json"

die()  { echo "错误: $*" >&2; exit 1; }
info() { echo "==> $*"; }

[ "$(id -u)" -eq 0 ] || die "请用 root 运行：sudo bash install.sh"
command -v curl >/dev/null 2>&1 || die "缺少 curl，请先安装：apt-get install -y curl"

# ---- 1. 检查系统 ----
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian) info "系统：${PRETTY_NAME:-$ID}" ;;
    *) die "仅支持 Ubuntu / Debian，当前系统：${PRETTY_NAME:-未知}" ;;
  esac
else
  die "无法识别系统（缺少 /etc/os-release）"
fi

# ---- 2. 安装 Xray（官方安装脚本）----
if ! command -v xray >/dev/null 2>&1; then
  info "正在安装 Xray..."
  bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install
else
  info "Xray 已安装：$(xray version | head -n 1)"
fi

# ---- 3. 生成身份材料（每次安装全新生成，绝不复用旧密钥）----
info "正在生成 UUID / 密钥..."
UUID="$(xray uuid 2>/dev/null || cat /proc/sys/kernel/random/uuid)"
KEYS="$(xray x25519)"
PRIVATE_KEY="$(echo "$KEYS" | grep -i "private" | sed 's/.*:[[:space:]]*//')"
PUBLIC_KEY="$(echo "$KEYS" | grep -i "public" | sed 's/.*:[[:space:]]*//')"
SHORT_ID="$(openssl rand -hex 4 2>/dev/null || head -c 4 /dev/urandom | od -An -tx1 | tr -d ' \n')"
[ -n "$UUID" ] && [ -n "$PRIVATE_KEY" ] && [ -n "$PUBLIC_KEY" ] && [ -n "$SHORT_ID" ] \
  || die "密钥生成失败"

# ---- 4. 写 Xray 配置 ----
info "正在写入配置：$CONFIG_FILE"
mkdir -p "$(dirname "$CONFIG_FILE")"
cat > "$CONFIG_FILE" <<EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "port": $PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          { "id": "$UUID", "flow": "xtls-rprx-vision" }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "$DEST",
          "xver": 0,
          "serverNames": [ "$SNI" ],
          "privateKey": "$PRIVATE_KEY",
          "shortIds": [ "$SHORT_ID" ]
        }
      },
      "sniffing": { "enabled": true, "destOverride": [ "http", "tls" ] }
    }
  ],
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "block" }
  ]
}
EOF

# ---- 5. 校验并启动 ----
info "正在校验配置..."
xray -test -config "$CONFIG_FILE"
systemctl enable xray >/dev/null 2>&1 || true
systemctl restart xray
sleep 2
systemctl is-active --quiet xray || die "Xray 启动失败，请运行：journalctl -u xray -n 50"

# ---- 6. 放行防火墙 ----
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw allow "$PORT"/tcp >/dev/null && info "ufw 已放行 $PORT/tcp"
else
  info "未检测到启用的 ufw，如云厂商有安全组，请自行放行 $PORT/tcp"
fi

# ---- 7. 输出客户端配置 ----
info "部署完成！"
echo
bash "$SCRIPT_DIR/scripts/gen-client.sh" "$NAME"
echo
echo "自检：bash $SCRIPT_DIR/scripts/check.sh"
echo "卸载：bash $SCRIPT_DIR/uninstall.sh"

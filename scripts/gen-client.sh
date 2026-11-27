#!/usr/bin/env bash
# xray-node-kit / scripts/gen-client.sh
# 从服务端配置生成客户端连接信息：vless:// 链接、Clash YAML、二维码
# 用法：bash scripts/gen-client.sh [节点名]   （默认节点名：xray-node）
set -euo pipefail

NAME="${1:-xray-node}"
CONFIG_FILE="${XRAY_CONFIG:-/usr/local/etc/xray/config.json}"
OUT_DIR="${OUT_DIR:-$HOME/xray-client}"

die() { echo "错误: $*" >&2; exit 1; }
[ -r "$CONFIG_FILE" ] || die "找不到服务端配置：$CONFIG_FILE（先运行 install.sh）"
command -v python3 >/dev/null 2>&1 || die "缺少 python3"
command -v xray >/dev/null 2>&1 || die "找不到 xray"

# ---- 从配置里提取字段 ----
read -r UUID PORT SNI PRIVATE_KEY SHORT_ID DEST < <(python3 - "$CONFIG_FILE" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))
ib = c["inbounds"][0]
rs = ib["streamSettings"]["realitySettings"]
print(ib["settings"]["clients"][0]["id"],
      ib["port"],
      rs["serverNames"][0],
      rs["privateKey"],
      rs["shortIds"][0],
      rs["dest"])
PY
)

PUBLIC_KEY="$(xray x25519 -i "$PRIVATE_KEY" | grep -i "public" | sed 's/.*:[[:space:]]*//')"
[ -n "$PUBLIC_KEY" ] || die "无法从私钥推导公钥"
SERVER_IP="$(curl -fsSL --max-time 10 https://api.ipify.org 2>/dev/null || curl -fsSL --max-time 10 https://ip.sb 2>/dev/null || echo "")"
[ -n "$SERVER_IP" ] || die "无法获取服务器公网 IP，请检查网络后重试"

# ---- vless:// 链接 ----
VLESS="vless://${UUID}@${SERVER_IP}:${PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=${SNI}&fp=chrome&pb=${PUBLIC_KEY}&sid=${SHORT_ID}&type=tcp#${NAME}"

mkdir -p "$OUT_DIR"
echo "$VLESS" > "$OUT_DIR/vless-link.txt"

# ---- Clash YAML ----
cat > "$OUT_DIR/clash.yaml" <<EOF
# xray-node-kit 生成的 Clash 配置（Meta / Mihomo 兼容）
proxies:
  - name: "$NAME"
    type: vless
    server: $SERVER_IP
    port: $PORT
    uuid: $UUID
    network: tcp
    tls: true
    udp: true
    flow: xtls-rprx-vision
    servername: $SNI
    reality-opts:
      public-key: $PUBLIC_KEY
      short-id: $SHORT_ID
    client-fingerprint: chrome

proxy-groups:
  - name: PROXY
    type: select
    proxies:
      - "$NAME"

rules:
  - MATCH,PROXY
EOF

# ---- 输出 ----
echo "节点名：$NAME"
echo "服务器：$SERVER_IP:$PORT（SNI: $SNI）"
echo
echo "vless 链接："
echo "$VLESS"
echo
echo "文件已保存到 $OUT_DIR："
echo "  vless-link.txt   链接文本"
echo "  clash.yaml       Clash / Mihomo 配置"
echo
# 二维码：优先本地 qrencode，否则给在线生成地址
if command -v qrencode >/dev/null 2>&1; then
  echo "二维码（扫码导入）："
  qrencode -t ANSIUTF8 "$VLESS"
else
  ENCODED="$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1], safe=''))" "$VLESS")"
  echo "二维码链接（浏览器打开扫码）："
  echo "https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${ENCODED}"
  echo "（本机安装 qrencode 可直接在终端显示二维码：apt-get install -y qrencode）"
fi

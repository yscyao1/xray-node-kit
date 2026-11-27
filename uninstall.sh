#!/usr/bin/env bash
# xray-node-kit / uninstall.sh
# 卸载 Xray 节点：停服务、删程序与配置、清理防火墙规则
# 用法：sudo bash uninstall.sh
set -euo pipefail

die() { echo "错误: $*" >&2; exit 1; }
info() { echo "==> $*"; }

[ "$(id -u)" -eq 0 ] || die "请用 root 运行：sudo bash uninstall.sh"

PORT="$(python3 -c "import json; print(json.load(open('/usr/local/etc/xray/config.json'))['inbounds'][0]['port'])" 2>/dev/null || echo "")"

info "正在停止 xray..."
systemctl stop xray 2>/dev/null || true
systemctl disable xray 2>/dev/null || true

info "正在删除程序与配置..."
rm -f /etc/systemd/system/xray.service /etc/systemd/system/xray@.service
systemctl daemon-reload 2>/dev/null || true
rm -rf /usr/local/bin/xray /usr/local/etc/xray /usr/local/share/xray \
       /var/log/xray /tmp/xray-install* 2>/dev/null || true

if [ -n "$PORT" ] && command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw delete allow "$PORT"/tcp >/dev/null 2>&1 || true
  info "已删除 ufw 规则 $PORT/tcp"
fi

info "卸载完成。客户端配置在 ~/xray-client/，如不需要可自行删除。"

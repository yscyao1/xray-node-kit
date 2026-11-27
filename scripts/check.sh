#!/usr/bin/env bash
# xray-node-kit / scripts/check.sh
# 自检节点状态：服务、配置、端口监听
# 用法：bash scripts/check.sh
set -uo pipefail

CONFIG_FILE="${XRAY_CONFIG:-/usr/local/etc/xray/config.json}"
FAIL=0

ok()   { echo "[OK] $*"; }
bad()  { echo "[FAIL] $*"; FAIL=1; }

echo "== Xray 服务 =="
if systemctl is-active --quiet xray 2>/dev/null; then
  ok "xray 正在运行"
else
  bad "xray 未运行（查看日志：journalctl -u xray -n 50）"
fi

echo "== 配置文件 =="
if [ -r "$CONFIG_FILE" ]; then
  ok "配置存在：$CONFIG_FILE"
  if command -v xray >/dev/null 2>&1; then
    if xray -test -config "$CONFIG_FILE" >/dev/null 2>&1; then
      ok "配置校验通过"
    else
      bad "配置校验失败（xray -test -config $CONFIG_FILE）"
    fi
  fi
else
  bad "找不到配置：$CONFIG_FILE"
fi

echo "== 端口监听 =="
PORT="$(python3 -c "import json; print(json.load(open('$CONFIG_FILE'))['inbounds'][0]['port'])" 2>/dev/null || echo "")"
if [ -n "$PORT" ]; then
  if ss -tln 2>/dev/null | grep -q ":$PORT " || netstat -tln 2>/dev/null | grep -q ":$PORT "; then
    ok "正在监听 $PORT/tcp"
  else
    bad "未监听 $PORT/tcp"
  fi
else
  bad "无法从配置读取端口"
fi

echo "== 公网 IP =="
IP="$(curl -fsSL --max-time 10 https://api.ipify.org 2>/dev/null || echo "")"
[ -n "$IP" ] && ok "服务器公网 IP：$IP" || bad "无法获取公网 IP"

echo
if [ "$FAIL" -eq 0 ]; then
  echo "自检全部通过。注意：本机自检通过不代表国内能连，"
  echo "请在客户端导入配置实测；若客户端超时，先检查云厂商安全组是否放行了端口，"
  echo "再用多端口 + traceroute 判断是不是 IP 被墙。"
else
  echo "自检发现问题，按上面 FAIL 项排查。"
fi
exit "$FAIL"

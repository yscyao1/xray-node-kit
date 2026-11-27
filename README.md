# xray-node-kit

一键在 VPS 上部署 **VLESS + REALITY** 节点：装完即得 vless 链接、Clash 配置与扫码二维码。

[English](./README_EN.md)

## 特点

- **一键部署**：一条命令装好 Xray、生成 UUID / 密钥、写入配置、启动服务
- **VLESS + REALITY**：443 端口、无需域名与证书，抗封锁能力强
- **每次全新生成密钥**：UUID、x25519 密钥对、shortId 全部现生成，不复用、不硬编码
- **开箱即用的客户端配置**：自动生成 vless:// 链接、Clash / Mihomo YAML、二维码
- **自检与卸载**：`check.sh` 查服务、配置与端口；`uninstall.sh` 一键清理

## 快速开始

要求：Ubuntu 20.04+ / Debian 11+ 的 VPS，root 权限。

```bash
git clone https://github.com/<你的用户名>/xray-node-kit.git
cd xray-node-kit
sudo bash install.sh
```

装完终端会直接打印 vless 链接和二维码，配置文件保存在 `~/xray-client/`（`vless-link.txt`、`clash.yaml`）。

自定义端口与伪装域名：

```bash
PORT=8443 SNI=www.microsoft.com sudo -E bash install.sh
```

## 常用命令

| 命令 | 作用 |
| --- | --- |
| `sudo bash install.sh` | 部署 / 重装节点（重装会重新生成全部密钥，旧客户端配置失效） |
| `bash scripts/gen-client.sh [节点名]` | 重新生成客户端配置 |
| `bash scripts/check.sh` | 自检：服务状态、配置校验、端口监听 |
| `sudo bash uninstall.sh` | 卸载节点并清理 |

## 工作原理

1. `install.sh` 调用 Xray 官方安装脚本装好 Xray
2. 现场生成 UUID、`xray x25519` 密钥对、shortId，写入 `/usr/local/etc/xray/config.json`
3. 入站协议 VLESS + REALITY（`xtls-rprx-vision`），出站直连
4. `ufw` 启用时自动放行端口；云厂商安全组需自行放行
5. `gen-client.sh` 从服务端配置提取参数，生成客户端链接与 Clash 配置

配置文件格式见 [`xray/config.example.json`](./xray/config.example.json)。

## 连不上？先这样排查

1. 跑 `bash scripts/check.sh`，看服务、配置、端口是否正常
2. 云厂商安全组（Security Group）有没有放行端口——最常见的原因
3. 客户端超时 + 服务端零握手 + 多端口都超时 + traceroute 全超时，大概率是 IP 被墙，换机房或换 IP
4. 换 IP 后重新跑 `install.sh`（会生成新密钥，客户端配置也要重新生成）

## 安全提醒

- **不要把真实的 UUID / 私钥 / vless 链接公开**：拿到链接的人就能用你的节点。`.gitignore` 已排除本地生成物，提交前请检查
- 节点只给自己或信任的人用；不要分发给不认识的人
- 遵守服务器所在地与使用地的法律法规，本项目仅供学习与个人自用

## License

MIT

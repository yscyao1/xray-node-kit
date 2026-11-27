# xray-node-kit

Deploy a **VLESS + REALITY** node on a VPS with one command. When it finishes you get a vless link, a Clash config and a QR code.

[中文](./README.md)

## Features

- **One-command deploy**: installs Xray, generates a UUID / keypair, writes the config and starts the service
- **VLESS + REALITY**: port 443, no domain or certificate needed, strong anti-blocking
- **Fresh keys every install**: UUID, x25519 keypair and shortId are generated on the spot — never reused or hardcoded
- **Ready-to-use client configs**: auto-generates a vless:// link, Clash / Mihomo YAML and a QR code
- **Health check & uninstall**: `check.sh` verifies service, config and port; `uninstall.sh` cleans everything up

## Quick start

Requires a VPS running Ubuntu 20.04+ / Debian 11+, with root access.

```bash
git clone https://github.com/<your-username>/xray-node-kit.git
cd xray-node-kit
sudo bash install.sh
```

After install, the terminal prints the vless link and QR code. Client files are saved to `~/xray-client/` (`vless-link.txt`, `clash.yaml`).

Custom port and camouflage domain:

```bash
PORT=8443 SNI=www.microsoft.com sudo -E bash install.sh
```

## Commands

| Command | What it does |
| --- | --- |
| `sudo bash install.sh` | Deploy / reinstall the node (reinstall regenerates all keys; old client configs stop working) |
| `bash scripts/gen-client.sh [name]` | Regenerate client configs |
| `bash scripts/check.sh` | Health check: service status, config validation, port listening |
| `sudo bash uninstall.sh` | Uninstall the node and clean up |

## How it works

1. `install.sh` installs Xray via the official install script
2. Generates a UUID, an `xray x25519` keypair and a shortId on the spot, writes `/usr/local/etc/xray/config.json`
3. Inbound is VLESS + REALITY (`xtls-rprx-vision`), outbound is direct
4. Opens the port in `ufw` when active; cloud security groups must be opened manually
5. `gen-client.sh` reads the server config and generates the client link and Clash config

See [`xray/config.example.json`](./xray/config.example.json) for the config format.

## Can't connect? Check in this order

1. Run `bash scripts/check.sh` for service, config and port status
2. Check the cloud security group — the most common cause
3. Client timeout + zero handshakes server-side + all ports timeout + traceroute timeout usually means the IP is blocked; change region or IP
4. After changing IP, rerun `install.sh` (new keys are generated; regenerate client configs too)

## Security notes

- **Never publish your real UUID / private key / vless link**: anyone with the link can use your node. `.gitignore` excludes locally generated files — check before committing
- Share the node only with yourself or people you trust
- Follow the laws of the server location and where you use it. This project is for learning and personal use only

## License

MIT

# WireGuard

## Config
- Systemd-managed config path: `/etc/wireguard/wg0.conf`
- Interface name: `wg0`

## Install
Copy the local config into the system location with the correct permissions:

```bash
sudo install -m 600 "$HOME/wg0.conf" /etc/wireguard/wg0.conf
```

## DNS Resolver Fix
If `wg-quick` fails with `resolvconf: signature mismatch: /etc/resolv.conf`, run:

```bash
sudo resolvconf -u
```

If `resolvconf` is missing on Arch/Omarchy:

```bash
sudo pacman -S openresolv
```

## Systemd Usage
Enable at boot and start now:

```bash
sudo systemctl enable --now wg-quick@wg0
```

Start manually:

```bash
sudo systemctl start wg-quick@wg0
```

Stop:

```bash
sudo systemctl stop wg-quick@wg0
```

Restart:

```bash
sudo systemctl restart wg-quick@wg0
```

## Verify
Check service status:

```bash
systemctl status wg-quick@wg0
```

Check tunnel state and handshake:

```bash
sudo wg show
```

Check the interface address:

```bash
ip addr show wg0
```

## Notes
- `wg-quick@wg0` reads `/etc/wireguard/wg0.conf`
- If the service fails with `wg0 already exists`, the interface was likely started manually first. Stop or delete the old interface, then restart the service.

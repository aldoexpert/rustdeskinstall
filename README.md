# RustDesk Server Install Script

**Author:** Aldo · [aldo-expert.com](https://aldo-expert.com)
**Company:** indonetsoft · [indonetsoft.com](https://indonetsoft.com)

One-command installer for a self-hosted [RustDesk](https://rustdesk.com) server — your own private remote-desktop relay, with ready-to-run client installers for **Windows**, **Linux**, and **macOS**.

Works on any 64-bit Debian or CentOS-based Linux distribution with systemd (32-bit ARM installs the RustDesk server component only).

---

## Table of Contents

- [Features](#features)
- [Prerequisites](#prerequisites)
- [Install the Server](#install-the-server)
- [Update the Server](#update-the-server)
- [Client Install Scripts](#client-install-scripts)
  - [Windows](#windows)
  - [Linux](#linux)
  - [macOS](#macos)
- [Client Uninstall Scripts](#client-uninstall-scripts)
- [Operations](#operations)
- [Support](#support)
- [License](#license)

---

## Features

- Installs and configures the RustDesk signal (`hbbs`) and relay (`hbbr`) services as systemd units.
- Generates ready-to-distribute client installers, pre-filled with your server's ID/key — no manual configuration needed on the client side.
- Optionally serves those installers over HTTP (via [gohttpserver](https://github.com/codeskyblue/gohttpserver)), organized into `/Windows`, `/Linux`, and `/MacOS` folders, so end users can just download and run. No login is required by default (see [Operations](#operations) to re-enable basic-auth if you want it restricted).
- Client installers for all three major platforms, each designed so a non-technical user can finish the install with a single double-click:
  - **Windows** — `.bat` launcher wrapping a PowerShell script, auto-elevates via UAC.
  - **Linux** — a straightforward root shell script, auto-detects your distro's package manager.
  - **macOS** — a `.command` file (double-clickable from Finder), auto-elevates via a native macOS admin prompt.
- Enables **Direct IP Access** by default on every client, so LAN-to-LAN connections can bypass the relay entirely.

## Prerequisites

- A Linux server (VPS or dedicated) with a public IP or DNS name.
- Root or sudo access.
- An open firewall for the ports RustDesk needs (see below).

You can use Hetzner to test this with a $20 credit using this referral code: https://hetzner.cloud/?ref=p6iUr7jEXmoB

## Install the Server

Set up your firewall **before** running the script. Make sure SSH access is already in place first:

```bash
ufw allow proto tcp from YOURIP to any port 22
```

Then open the ports RustDesk needs (port 8000 is only required if you use the preconfigured client installers over HTTP):

```bash
ufw allow 21115:21119/tcp
ufw allow 8000/tcp
ufw allow 21116/udp
sudo ufw enable
```

> **Cloud VMs:** if you're on a managed cloud provider (AWS, IDCloudHost, etc.), also check its **security group / network firewall** — `ufw` only controls the OS firewall. A provider-level security group can silently block these same ports even when `ufw` shows everything open.

Download and run the installer:

```bash
wget https://raw.githubusercontent.com/aldoexpert/rustdeskinstall/master/install.sh
chmod +x install.sh
./install.sh
```

Follow the interactive prompts to choose your preferences.

> **Note:** If you let the script generate the preconfigured client installers (with your IP/DNS and key already filled in), it also installs `gohttpserver` on port 8000 so you can distribute them with a simple download link.

## Update the Server

```bash
wget https://raw.githubusercontent.com/aldoexpert/rustdeskinstall/master/update.sh
chmod +x update.sh
./update.sh
```

## Client Install Scripts

When the server is set up with preconfigured installers enabled, three ready-to-run client scripts are generated — one per platform — each already containing your server's host, key, and relay settings. They're served at `http://your-server:8000/Windows`, `/Linux`, and `/MacOS`.

### Windows

`WindowsAgentAIOInstall.ps1` downloads, installs, and configures RustDesk as a Windows service.

A `WindowsAgentAIOInstall.bat` launcher is generated alongside it. **Give end users the `.bat` file, not the `.ps1`.** Windows opens `.ps1` files in Notepad by default when double-clicked instead of running them — the `.bat` launcher runs the PowerShell script for them and handles the admin (UAC) prompt automatically.

### Linux

`linuxclientinstall.sh` auto-detects the client's distro (Debian/Ubuntu, RHEL/CentOS/Fedora, or openSUSE) and installs the matching RustDesk package, then applies your server configuration. Must be run as root.

### macOS

`macclientinstall.command` installs RustDesk from the official `.dmg` and applies your server configuration. It uses the `.command` extension so it's double-clickable from Finder — unlike `.sh`, which macOS normally just opens in a text editor instead of running.

It auto-elevates with a native macOS admin password prompt (via `osascript`) whenever privileges are required, so end users never need to open Terminal or type `sudo` manually.

**Known macOS limitations (cannot be scripted away):**

- The downloaded file loses its executable bit and gets Gatekeeper's quarantine flag, since browsers don't preserve Unix permissions and macOS flags anything downloaded from the internet. If double-clicking does nothing, or shows an "unidentified developer" warning, right-click the file → **Open**, then confirm once.
- macOS requires the user to manually grant RustDesk **Screen Recording** and **Accessibility** permissions in **System Settings → Privacy & Security** — no script can approve this silently on the user's behalf.

## Client Uninstall Scripts

Generated alongside the installers (same download folder when preconfigured installers are enabled), one matching uninstaller per platform — no configuration needed, so these work as-is without any substitution step.

- **Windows** — `WindowsClientUninstall.bat` (give this to end users, same reasoning as the installer's `.bat`) runs `WindowsClientUninstall.ps1`, which auto-elevates via UAC, runs RustDesk's own `--uninstall` flag, force-removes a leftover service if any, then deletes leftover config folders (`%APPDATA%\RustDesk`, the service-profile config copy, and the install folder).
- **Linux** — `linuxclientuninstall.sh` auto-detects the distro (same detection logic as the installer) and runs the matching package manager's purge/remove command, then deletes leftover config/cache folders for both root and the invoking `sudo` user. Must be run as root.
- **macOS** — `macclientuninstall.command` quits RustDesk, removes `/Applications/RustDesk.app` (auto-elevates via a native admin prompt, same `osascript` pattern as the installer), and deletes leftover Preferences/Logs/Application Support folders for the current user.
  - **Known limitation:** macOS does not auto-revoke Privacy permissions when an app is deleted — check **System Settings → Privacy & Security → Screen Recording / Accessibility** and remove any leftover RustDesk entry manually.

## Operations

Restart the server-side services:

```bash
sudo systemctl restart rustdesksignal
sudo systemctl restart rustdeskrelay
```

### Restrict the download page with a username/password

By default `http://your-server:8000` is open to anyone with the link, so end users can download client scripts without a login. If you want to lock it down, edit `/etc/systemd/system/gohttpserver.service`: comment out the active `ExecStart` line and uncomment the `--auth-type http --auth-http admin:...` line right above it (both are already in the file), then apply the change:

```bash
sudo systemctl daemon-reload
sudo systemctl restart gohttpserver
```

## Support

We provide professional hosting and support for RustDesk OSS and RustDesk Pro. Contact **hello@aldoexpert.com** if you need assistance.

## License

Released under the [MIT License](LICENSE).

---

<sub>Author: Aldo ([aldo-expert.com](https://aldo-expert.com)) · Company: [indonetsoft](https://indonetsoft.com)</sub>

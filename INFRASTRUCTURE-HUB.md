# Infrastructure — Hub (hub-x9scl-f)

Home server. Hosts Forgejo, Uptime Kuma, Minecraft instances, Zulip, website
content, and the hub Forgejo Actions runner. Connected to the VPS via WireGuard.

---

## Table of Contents

- [Drives](#drives)
- [File Structure](#file-structure)
- [Services](#services)
- [Users and Permissions](#users-and-permissions)
- [CI/CD Security Model](#cicd-security-model)
  - [Deploy Keys](#deploy-keys)
  - [SSH authorized_keys Restrictions](#ssh-authorized_keys-restrictions)
  - [Root-Owned Deploy Scripts](#root-owned-deploy-scripts)
  - [sudoers Entries](#sudoers-entries)
- [Forgejo Runner](#forgejo-runner)
- [Secrets Layout](#secrets-layout)
- [Storage](#storage)
- [Minecraft Hot-Swap](#minecraft-hot-swap)

---

## Drives

| Label | Size | Mount | Contents |
| --- | --- | --- | --- |
| `os` | 119GB SSD | `/` | OS, service binaries, instance files, Forgejo data |
| `data` | 931GB HDD | `/media/data` | Minecraft worlds, web assets, user uploads |
| `backup` | 931GB HDD | `/media/backup` | Nightly rsync mirror of `/media/data` |

> **Warning:** Kernel drive names (`sda`, `sdb`, `sdc`) can shift at boot.
> Always use `LABEL=` or `UUID=` in fstab — never device names.

Rsync schedule: `data` → `backup` nightly at 03:00 via cron.

---

## File Structure

```txt
/
├── /opt/
│   ├── forgejo/                    Forgejo server binary + config
│   │   └── (managed by hub-forgejo CI/CD)
│   ├── minecraft/
│   │   ├── survival/               Purpur survival instance (SSD — fast I/O)
│   │   │   ├── purpur-x.x.jar
│   │   │   ├── server.properties   level-name → /media/data/minecraft/survival/worlds/world
│   │   │   ├── plugins/            managed by hub-minecraft-survival CI/CD
│   │   │   ├── logs/
│   │   │   └── cache/
│   │   └── modded/                 Purpur modded instance (SSD — fast I/O)
│   │       ├── purpur-x.x.jar
│   │       ├── server.properties   level-name → /media/data/minecraft/modded/worlds/world
│   │       └── plugins/            managed by hub-minecraft-modded CI/CD
│   ├── zulip/                      Zulip Docker compose + config
│   │   └── (managed by hub-zulip CI/CD)
│   ├── discord-bot/                Discord bot (*)
│   │   └── (managed by hub-discord-bot CI/CD)
│   └── twitch/                     Twitch bot/overlay (*)
│       └── (managed by hub-twitch CI/CD)
│
├── /var/
│   ├── lib/
│   │   ├── forgejo/                Forgejo data — repos, Actions artifacts, LFS
│   │   └── uptime-kuma/            Uptime Kuma app + monitoring database
│   ├── www/                        Nginx + PHP app code (SSD for fast reads)
│   │   ├── xegames/public/         PHP/HTML served by nginx
│   │   └── brgutah/public/         PHP/HTML served by nginx (*)
│   └── log/
│       ├── nginx/
│       ├── journal/                cap: 200MB (journald.conf)
│       └── syslog                  cap: 50MB (logrotate)
│
├── /etc/
│   ├── nginx/
│   │   └── sites-enabled/
│   │       ├── xegames.conf        managed by hub-nginx CI/CD
│   │       ├── brgutah.conf        managed by hub-nginx CI/CD (*)
│   │       ├── git.conf            Forgejo (now local to hub)
│   │       └── status.conf         Uptime Kuma
│   ├── php/fpm/pool.d/             (*)
│   │   ├── xegames.conf            PHP-FPM pool, runs as site-xegames
│   │   └── brgutah.conf            PHP-FPM pool, runs as site-brgutah
│   ├── systemd/system/
│   │   ├── forgejo.service
│   │   ├── minecraft-survival.service
│   │   ├── minecraft-modded.service
│   │   ├── zulip.service
│   │   ├── uptime-kuma.service
│   │   ├── discord-bot.service     (*)
│   │   └── twitch.service          (*)
│   ├── sudoers.d/
│   │   ├── svc-nginx               NOPASSWD: /bin/systemctl reload nginx
│   │   ├── svc-forgejo             NOPASSWD: /bin/systemctl restart forgejo
│   │   ├── svc-mc-survival         NOPASSWD: /bin/systemctl restart minecraft-survival
│   │   ├── svc-mc-modded           NOPASSWD: /bin/systemctl restart minecraft-modded
│   │   ├── svc-zulip               NOPASSWD: /bin/systemctl restart zulip
│   │   ├── svc-uptime-kuma         NOPASSWD: /bin/systemctl restart uptime-kuma
│   │   ├── svc-discord             NOPASSWD: /bin/systemctl restart discord-bot (*)
│   │   └── svc-twitch              NOPASSWD: /bin/systemctl restart twitch (*)
│   ├── fstab                       LABEL= based mounts for data + backup
│   ├── server-network.txt
│   └── server-files.txt
│
├── /media/
│   ├── data/                       931GB HDD
│   │   ├── minecraft/
│   │   │   ├── survival/worlds/    overworld, nether, end (grows over time)
│   │   │   └── modded/worlds/
│   │   └── www/
│   │       ├── xegames/assets/     user uploads, images, large assets
│   │       └── brgutah/assets/     (*)
│   └── backup/                     931GB HDD — nightly rsync mirror of /media/data
│       └── archives/               old world backups
│
└── /home/
    ├── xeplosion/                  admin/owner
    │   ├── server-network.txt      symlink → /etc/server-network.txt
    │   ├── server-files.txt        symlink → /etc/server-files.txt
    │   └── dotfiles/
    ├── dev/                        maintenance user (restricted sudo, no login shell)
    ├── forgejo-runner/             runner daemon user (no SSH, no sudo)
    │   └── (runner workspace)
    ├── svc-nginx/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-nginx/              repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-forgejo/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-forgejo/            repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-mc-survival/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-minecraft-survival/ repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-mc-modded/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-minecraft-modded/   repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-zulip/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-zulip/              repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-uptime-kuma/
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-uptime-kuma/        repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-discord/                (*)
    │   ├── .ssh/authorized_keys
    │   ├── hub-discord-bot/
    │   └── deploy.sh
    ├── svc-twitch/                 (*)
    │   ├── .ssh/authorized_keys
    │   ├── hub-twitch/
    │   └── deploy.sh
    ├── site-xegames/               PHP-FPM process user — no SSH, no login (*)
    └── site-brgutah/               PHP-FPM process user — no SSH, no login (*)

(*) = not yet implemented
```

---

## Services

| Service | Managed by | Binary/data location |
| --- | --- | --- |
| Forgejo | `hub-forgejo` CI/CD | `/opt/forgejo/` + `/var/lib/forgejo/` |
| nginx | `hub-nginx` CI/CD | `/etc/nginx/`, `/var/www/` |
| Uptime Kuma | `hub-uptime-kuma` CI/CD | `/var/lib/uptime-kuma/` |
| Minecraft survival | `hub-minecraft-survival` CI/CD | `/opt/minecraft/survival/` |
| Minecraft modded | `hub-minecraft-modded` CI/CD | `/opt/minecraft/modded/` |
| Zulip | `hub-zulip` CI/CD | `/opt/zulip/` |
| Discord bot | `hub-discord-bot` CI/CD (*) | `/opt/discord-bot/` |
| Twitch bot | `hub-twitch` CI/CD (*) | `/opt/twitch/` |
| Forgejo runner (hub) | Manual / systemd | `/home/forgejo-runner/` |

---

## Users and Permissions

| User | Shell | SSH | sudo | Owns |
| --- | --- | --- | --- | --- |
| `xeplosion` | bash | yes (key only) | full | everything (admin) |
| `dev` | `/usr/sbin/nologin` | yes (key only) | select maintenance cmds | nothing |
| `forgejo-runner` | `/usr/sbin/nologin` | no | none | runner workspace only |
| `svc-nginx` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl reload nginx` | `/home/svc-nginx/` |
| `svc-forgejo` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart forgejo` | `/home/svc-forgejo/` |
| `svc-mc-survival` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart minecraft-survival` | `/home/svc-mc-survival/`, `/opt/minecraft/survival/` |
| `svc-mc-modded` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart minecraft-modded` | `/home/svc-mc-modded/`, `/opt/minecraft/modded/` |
| `svc-zulip` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart zulip` | `/home/svc-zulip/`, `/opt/zulip/` |
| `svc-uptime-kuma` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart uptime-kuma` | `/home/svc-uptime-kuma/` |
| `svc-discord` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart discord-bot` | `/home/svc-discord/`, `/opt/discord-bot/` (*) |
| `svc-twitch` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart twitch` | `/home/svc-twitch/`, `/opt/twitch/` (*) |
| `site-xegames` | `/usr/sbin/nologin` | no | none | `/var/www/xegames/`, `/media/data/www/xegames/` (*) |
| `site-brgutah` | `/usr/sbin/nologin` | no | none | `/var/www/brgutah/`, `/media/data/www/brgutah/` (*) |

No service user can read another's home directory. No service user has an
interactive shell. `site-*` users have no SSH access at all — they exist only
as PHP-FPM process identities.

---

## CI/CD Security Model

### Deploy Keys

Each service repo in Forgejo has a **deploy key** registered against it:

- The **public key** is placed in `/home/svc-<service>/.ssh/authorized_keys`
  on this server with a `command=` restriction
- The **private key** is stored as `SSH_PRIVATE_KEY` in the corresponding
  Forgejo repo's secrets — **never at org level**
- Each repo has its own unique keypair — a leaked key for one repo cannot be
  used against any other service

To generate a keypair for a new service:

```bash
ssh-keygen -t ed25519 -C "forgejo-<repo-name>" -f ~/.ssh/forgejo_<repo-name>
# Add public key to /home/svc-<service>/.ssh/authorized_keys with command= restriction
# Add private key as SSH_PRIVATE_KEY in the Forgejo repo secrets
```

### SSH authorized_keys Restrictions

Each entry in a service user's `authorized_keys` uses a forced command that
limits what the key can do. The attacker cannot run arbitrary commands even with
the private key.

Example entry for `svc-mc-survival`:

```
command="/home/svc-mc-survival/deploy.sh",no-port-forwarding,no-X11-forwarding,no-agent-forwarding,no-pty ssh-ed25519 AAAA... forgejo-hub-minecraft-survival
```

### Root-Owned Deploy Scripts

The `deploy.sh` files on this server are **not in any repository**. They are
owned by `root` and not writable by the service user. A push to a service repo
cannot change what the deploy script does.

Example for `svc-mc-survival`:

```bash
#!/bin/bash
set -e
git -C /home/svc-mc-survival/hub-minecraft-survival pull
sudo systemctl restart minecraft-survival
```

To update a deploy script, `xeplosion` must SSH in and edit it directly.

### sudoers Entries

Each service user is granted exactly one `sudo` command, no password:

```
# /etc/sudoers.d/svc-mc-survival
svc-mc-survival ALL=(ALL) NOPASSWD: /bin/systemctl restart minecraft-survival
```

No wildcards. No shell access via sudo.

---

## Forgejo Runner

The hub hosts one Forgejo Actions runner registered to the local Forgejo instance.

| Setting | Value |
| --- | --- |
| Runner user | `forgejo-runner` |
| Label | `hub` |
| Execution mode | Host (no Docker) |
| Job workspace | `/home/forgejo-runner/workspace/` (cleaned after each job) |
| Forgejo URL | `https://git.xegames.online` (local) |

Workflows route to this runner with:

```yaml
runs-on: hub
```

The `forgejo-runner` user has no SSH keys and no sudo. Privileged operations
happen inside the job via per-repo deploy keys — not via the runner user itself.

### Two-Runner Topology

```txt
Forgejo (hub) ──registers──► hub-runner   (runs on hub,  label: hub)
              ──registers──► vps-runner   (runs on VPS,  label: vps, connects via WireGuard)
```

Each runner only holds credentials for its own machine. A compromised hub runner
cannot access the VPS, and vice versa. Workflows select the target runner via
`runs-on:`, which also determines which server the deploy reaches.

---

## Secrets Layout

### Org-level variables (non-sensitive)

| Variable | Value |
| --- | --- |
| `SSH_PORT` | SSH port for both servers |
| `VPS_HOST` | VPS server address |
| `HUB_HOST` | This server's WireGuard address |

### Org-level secrets

| Secret | Description |
| --- | --- |
| `ZULIP_BOT_EMAIL` | Notification bot email |
| `ZULIP_BOT_KEY` | Notification bot API key |

### Per-repo secrets (set on each service repo individually)

| Secret | Description |
| --- | --- |
| `SSH_PRIVATE_KEY` | Private key for this repo's service user on this server |
| `SSH_USER` | Service username (e.g. `svc-mc-survival`) |
| `DEPLOY_TARGET` | `hub` — routes job to the hub runner |
| `RELEASE_TOKEN` | Forgejo application token scoped to this repo |

`SSH_PRIVATE_KEY` and `SSH_USER` are **never** set at org level.

---

## Storage

```txt
OS SSD (119GB):
  OS + services:  ~8GB
  /var/lib/forgejo: grows with repos + Actions artifacts
  /var/www/:      PHP app code (~1GB)
  Logs:           capped at 250MB

Data HDD (931GB):
  /media/data/minecraft/: worlds grow over time (~35GB+)
  /media/data/www/:       user uploads and assets

Backup HDD (931GB):
  /media/backup/: nightly rsync mirror of /media/data
```

SSD stores fast-access files (binary, code, Forgejo). HDD stores large growing
data (worlds, uploads). This split means Minecraft I/O stays fast while world
data has room to grow without threatening the OS drive.

---

## Minecraft Hot-Swap

Instance config and binaries live on the SSD. World data lives on the data HDD,
pointed to by `level-name` in `server.properties`. To swap the active world:

```bash
sudo systemctl stop minecraft-survival
# Edit /opt/minecraft/survival/server.properties
# Change: level-name=worlds/world_event
sudo systemctl start minecraft-survival
```

No files need to move — only the pointer in `server.properties` changes.
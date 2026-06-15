# Infrastructure — VPS (node-i440fx)

IONOS VPS. Public-facing entry point for all XeplosionGames services. Hosts the
reverse proxy (nginx), BungeeCord Minecraft proxy, and the VPS Forgejo Actions
runner. Forgejo and Uptime Kuma live on the hub.

Connected to the hub via WireGuard (`10.43.43.x`).

---

## Table of Contents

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

---

## File Structure

```txt
/
├── /opt/
│   └── bungeecord/                 BungeeCord proxy server
│       ├── BungeeCord.jar
│       ├── config.yml              server routing (hub survival/modded)
│       └── plugins/
│
├── /var/
│   ├── log/
│   │   ├── syslog                  cap: 50MB (logrotate)
│   │   ├── nginx/                  access.log + error.log
│   │   └── journal/                cap: 200MB (journald.conf)
│   └── www/                        empty — nginx proxies only, no local content
│
├── /etc/
│   ├── nginx/
│   │   └── sites-enabled/
│   │       ├── xegames.conf        managed by node-nginx CI/CD
│   │       ├── brgutah.conf        managed by node-nginx CI/CD
│   │       ├── chat.conf           managed by node-nginx CI/CD
│   │       ├── git.conf            proxies to hub (Forgejo)
│   │       └── status.conf         proxies to hub (Uptime Kuma)
│   ├── systemd/
│   │   └── journald.conf           SystemMaxUse=200M
│   ├── logrotate.d/
│   │   └── rsyslog                 daily, maxsize 50M, rotate 3
│   ├── letsencrypt/                SSL certs (Certbot managed)
│   ├── sudoers.d/
│   │   ├── svc-nginx               NOPASSWD: /bin/systemctl reload nginx
│   │   └── svc-bungeecord          NOPASSWD: /bin/systemctl restart bungeecord
│   ├── server-network.txt
│   └── server-files.txt
│
└── /home/
    ├── xeplosion/                  admin/owner
    │   ├── server-network.txt      symlink → /etc/server-network.txt
    │   ├── server-files.txt        symlink → /etc/server-files.txt
    │   └── dotfiles/
    ├── dev/                        maintenance user (restricted sudo, no login shell)
    ├── forgejo-runner/             runner daemon user (no SSH, no sudo)
    │   └── (runner workspace)
    ├── svc-nginx/                  nginx CI/CD service user
    │   ├── .ssh/
    │   │   └── authorized_keys     command= restricted deploy key entry
    │   ├── node-nginx/             repo clone
    │   └── deploy.sh               root-owned — not in any repo
    └── svc-bungeecord/             BungeeCord CI/CD service user
        ├── .ssh/
        │   └── authorized_keys     command= restricted deploy key entry
        ├── node-bungeecord/        repo clone
        └── deploy.sh               root-owned — not in any repo
```

---

## Services

| Service | Managed by | Binary/data location |
| --- | --- | --- |
| nginx (reverse proxy) | `node-nginx` CI/CD | `/etc/nginx/` |
| BungeeCord | `node-bungeecord` CI/CD | `/opt/bungeecord/` |
| Forgejo runner (VPS) | Manual / systemd | `/home/forgejo-runner/` |
| Certbot (SSL) | Manual | `/etc/letsencrypt/` |

---

## Users and Permissions

| User | Shell | SSH | sudo | Owns |
| --- | --- | --- | --- | --- |
| `xeplosion` | bash | yes (key only) | full | everything (admin) |
| `dev` | `/usr/sbin/nologin` | yes (key only) | select maintenance cmds | nothing |
| `forgejo-runner` | `/usr/sbin/nologin` | no | none | runner workspace only |
| `svc-nginx` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl reload nginx` | `/home/svc-nginx/`, nginx configs via deploy script |
| `svc-bungeecord` | `/usr/sbin/nologin` | yes (command= restricted) | `systemctl restart bungeecord` | `/home/svc-bungeecord/`, `/opt/bungeecord/` |

No service user can read another service user's home directory. No service user
has an interactive shell — if a key were stolen, the attacker cannot explore
the filesystem or run arbitrary commands.

---

## CI/CD Security Model

### Deploy Keys

Each service repo in Forgejo has a **deploy key** registered against it:

- The deploy key is the SSH keypair used by the Forgejo runner to authenticate
  to the target server's service user
- The **public key** is added to `/home/svc-<service>/.ssh/authorized_keys`
  on this server with a `command=` restriction (see below)
- The **private key** is stored as the `SSH_PRIVATE_KEY` repo-level secret in
  the corresponding Forgejo repo — **never at org level**
- Each repo has its own unique keypair — a leaked key for one repo cannot be
  used against any other service

To generate a keypair for a new service:

```bash
ssh-keygen -t ed25519 -C "forgejo-<repo-name>" -f ~/.ssh/forgejo_<repo-name>
# Add public key to /home/svc-<service>/.ssh/authorized_keys with command= restriction
# Add private key as SSH_PRIVATE_KEY in the Forgejo repo secrets
```

### SSH authorized_keys Restrictions

Each service user's `authorized_keys` file uses a forced command (`command=`)
that limits what the key can do. Even if a private key is stolen, the attacker
can only execute the one pre-defined script — they cannot run arbitrary commands,
open an interactive shell, or access any other part of the system.

Example entry for `svc-nginx`:

```
command="/home/svc-nginx/deploy.sh",no-port-forwarding,no-X11-forwarding,no-agent-forwarding,no-pty ssh-ed25519 AAAA... forgejo-node-nginx
```

The `restrict` flags prevent tunneling, X forwarding, and interactive shell
access. The `command=` means SSH ignores whatever the client tried to run and
always executes `deploy.sh` instead.

For operations requiring multiple keys (e.g. deploy vs rollback), each uses a
different key pointing at a different script.

### Root-Owned Deploy Scripts

The `deploy.sh` scripts that actually execute on this server are **not in any
repository**. They are owned by `root` and not writable by the service user:

```bash
# Ownership
-rwxr-xr-x root root /home/svc-nginx/deploy.sh
```

This means a malicious push to `node-nginx` cannot change what `deploy.sh` does.
The repo controls what gets pulled — the script controls what happens with it.

A typical deploy script is intentionally minimal:

```bash
#!/bin/bash
set -e
git -C /home/svc-nginx/node-nginx pull
sudo systemctl reload nginx
```

To update a deploy script, `xeplosion` must SSH in and edit it directly. This
is a deliberate friction point — deploy script changes are a privileged operation,
not an automated one.

### sudoers Entries

Service users are granted exactly one `sudo` command each, with no password:

```
# /etc/sudoers.d/svc-nginx
svc-nginx ALL=(ALL) NOPASSWD: /bin/systemctl reload nginx

# /etc/sudoers.d/svc-bungeecord
svc-bungeecord ALL=(ALL) NOPASSWD: /bin/systemctl restart bungeecord
```

No wildcards. No shell access via sudo. The service user cannot restart any
service other than its own.

---

## Forgejo Runner

The VPS hosts one Forgejo Actions runner registered to the hub-hosted Forgejo
instance. It connects outbound over WireGuard — no inbound ports needed.

| Setting | Value |
| --- | --- |
| Runner user | `forgejo-runner` |
| Label | `vps` |
| Execution mode | Host (no Docker) |
| Job workspace | `/home/forgejo-runner/workspace/` (cleaned after each job) |
| Forgejo URL | `https://git.xegames.online` (hub, via WireGuard) |

Workflows route to this runner with:

```yaml
runs-on: vps
```

The `forgejo-runner` user has **no SSH keys and no sudo**. It receives jobs from
Forgejo and runs them in its workspace. Privileged operations (SSH into service
users, systemctl) happen inside the job via the per-repo deploy key — not via
the runner user's own permissions. The runner is a conduit only.

---

## Secrets Layout

### Org-level variables (non-sensitive)

| Variable | Value |
| --- | --- |
| `SSH_PORT` | SSH port for this server |
| `VPS_HOST` | This server's address |
| `HUB_HOST` | Hub address (WireGuard IP) |

### Org-level secrets

| Secret | Description |
| --- | --- |
| `ZULIP_BOT_EMAIL` | Notification bot email |
| `ZULIP_BOT_KEY` | Notification bot API key |

### Per-repo secrets (set on each service repo individually)

| Secret | Description |
| --- | --- |
| `SSH_PRIVATE_KEY` | Private key for this repo's service user on this server |
| `SSH_USER` | Service username (e.g. `svc-nginx`) |
| `DEPLOY_TARGET` | `vps` — routes job to the VPS runner |
| `RELEASE_TOKEN` | Forgejo application token scoped to this repo |

`SSH_PRIVATE_KEY` and `SSH_USER` are **never** set at org level.

---

## Storage

```txt
Total:    ~8.7GB
OS:       ~5.2GB used
Forgejo:  moved to hub
Services: nginx (minimal), BungeeCord (~26MB)
Logs:     capped at 250MB total (50MB syslog + 200MB journal)
```

All website content and app data lives on the hub. This server proxies only.
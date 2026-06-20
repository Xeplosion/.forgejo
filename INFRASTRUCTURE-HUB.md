# Infrastructure — Hub (hub-x9scl-f)

Home server. Hosts Forgejo, Uptime Kuma, Minecraft instances, Zulip, website
content, and the hub Forgejo Actions runner. Connected to the VPS via WireGuard.

> **Last validated:** 2026-06-20, against live system state (`zpool status`,
> `zfs list`, `systemctl list-unit-files`, `getent passwd`, `df -h`). Sections
> below are marked accordingly; anything not explicitly re-verified retains
> its prior status from the original document.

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
- [Snapshot Policy](#snapshot-policy)

---

## Drives

**Re-architected 2026-06-20.** The original `data` / `backup` HDD pair (one
live copy, one nightly rsync mirror) has been replaced with a ZFS mirror pool
across the same two physical disks. The old approach kept two identical
copies in sync but had no defense against silent corruption — a bad write
or bitrot would propagate to "backup" on the next sync. ZFS adds per-block
checksums (catches silent corruption) and snapshots (point-in-time recovery,
not just a live mirror) on the same two drives.

| Label | Size | Mount | Contents |
| --- | --- | --- | --- |
| `os` (`sdb2`) | 117GB SSD | `/` | OS, service binaries, Forgejo data*, site code (`/var/www`) |
| `storage` pool (`sda` + `sdc`, mirrored) | 931GB each, ~930GB usable | `/storage` | Minecraft worlds, Zulip Postgres, Forgejo data, NAS/uploads, website uploads — see [Storage](#storage) |

\* Forgejo's data directory was relocated from `/var/lib/forgejo` (SSD) to
`/storage/forgejo` (ZFS mirror) on 2026-06-20 — see Services table below.

> **Warning:** Kernel drive names (`sda`, `sdb`, `sdc`) can shift at boot.
> The ZFS pool is imported by pool name (`storage`), not device path, so this
> is a non-issue for the pool itself. The root filesystem on `sdb2` is
> mounted by UUID in `/etc/fstab`, which is also shift-safe.

The old `LABEL=data` / `LABEL=backup` fstab entries are commented out, not
deleted, in case of rollback reference. No nightly rsync job runs anymore —
replaced by ZFS snapshots (see [Snapshot Policy](#snapshot-policy)).

---

## File Structure

```txt
/
├── /opt/
│   ├── forgejo/                    Forgejo server binary + config (data moved off this drive — see below)
│   ├── minecraft/
│   │   ├── survival/               Purpur survival instance (SSD — fast I/O)
│   │   │   ├── purpur-x.x.jar
│   │   │   ├── server.properties   level-name → /storage/minecraft-worlds/survival/worlds/world
│   │   │   ├── plugins/            managed by hub-minecraft-survival CI/CD
│   │   │   ├── logs/
│   │   │   └── cache/
│   │   └── modded/                 Purpur modded instance (SSD — fast I/O)
│   │       ├── purpur-x.x.jar
│   │       ├── server.properties   level-name → /storage/minecraft-worlds/modded/worlds/world
│   │       └── plugins/            managed by hub-minecraft-modded CI/CD
│   │       └── (not yet populated — no live world data as of 2026-06-20)
│   ├── zulip/                      Zulip Docker compose + config (confirmed live, 2026-06-20)
│   │   └── (managed by hub-zulip CI/CD)
│   ├── discord-bot/                Discord bot (*)
│   │   └── (managed by hub-discord-bot CI/CD)
│   └── twitch/                     Twitch bot/overlay (*)
│       └── (managed by hub-twitch CI/CD)
│
├── /var/
│   ├── lib/
│   │   └── uptime-kuma/            Uptime Kuma app + monitoring database (SSD — not yet on ZFS, candidate for future storage/kuma dataset)
│   ├── www/                        Nginx + PHP **application code** (templates, HTML, PHP — not user data)
│   │   ├── xegames/                owned by www-data, served by nginx
│   │   └── brgutah/                owned by www-data, served by nginx (*)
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
│   │       ├── git.conf            Forgejo (local to hub)
│   │       └── status.conf         Uptime Kuma
│   ├── php/fpm/pool.d/             (*)
│   │   ├── xegames.conf            PHP-FPM pool, runs as site-xegames
│   │   └── brgutah.conf            PHP-FPM pool, runs as site-brgutah
│   ├── forgejo/
│   │   └── app.ini                 WORK_PATH = /storage/forgejo (updated 2026-06-20, was /var/lib/forgejo)
│   ├── systemd/system/
│   │   ├── forgejo.service         confirmed enabled, 2026-06-20
│   │   ├── uptime-kuma.service     confirmed enabled, 2026-06-20
│   │   ├── forgejo-runner.service  confirmed enabled, 2026-06-20
│   │   ├── minecraft-survival.service   NOT YET CREATED — see note below
│   │   ├── minecraft-modded.service     NOT YET CREATED — see note below
│   │   ├── zulip.service           managed via Docker Compose (/opt/zulip), not a systemd unit directly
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
│   ├── fstab                       UUID-based root mount; old data/backup LABEL lines commented out
│   ├── server-network.txt
│   └── server-files.txt
│
├── /storage/                       ZFS pool — mirror across the two 931GB HDDs (was /media/data + /media/backup)
│   ├── minecraft-worlds/           recordsize=16K, quota=400G, snapshots: daily+weekly
│   │   ├── survival/               live world data
│   │   └── modded/                 not yet populated — no active modded instance
│   ├── zulip-postgres/             recordsize=8K, snapshots: full schedule (frequent/hourly/daily/weekly/monthly)
│   │   └── _data/                  bind-mounted into the zulip-database-1 container as the postgresql-14 volume
│   ├── forgejo/                    reservation=50G, snapshots: full schedule
│   │   └── (Forgejo WORK_PATH — repos, Actions artifacts, LFS, forgejo.db)
│   ├── nas/                        general bulk storage, snapshots: weekly+monthly
│   │   └── archive/InvicticusXE/   archived old world export (not an active world)
│   └── website/                    quota=50G, snapshots: daily — **user uploads/assets only, not site code** (see /var/www above)
│
└── /home/
    ├── xeplosion/                  admin/owner
    │   ├── server-network.txt      symlink → /etc/server-network.txt
    │   ├── server-files.txt        symlink → /etc/server-files.txt
    │   └── dotfiles/
    ├── dev/                        maintenance user (restricted sudo, no login shell) — confirmed exists, 2026-06-20
    ├── forgejo-runner/              runner daemon user (no SSH, no sudo)
    │   └── (runner workspace)
    ├── svc-nginx/                  confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-nginx/              repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-forgejo/                confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-forgejo/            repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-mc-survival/             confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-minecraft-survival/ repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-mc-modded/               confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-minecraft-modded/   repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-zulip/                   confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-zulip/              repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-uptime-kuma/             confirmed exists, 2026-06-20
    │   ├── .ssh/authorized_keys    command= restricted deploy key entry
    │   ├── hub-uptime-kuma/        repo clone
    │   └── deploy.sh               root-owned — not in any repo
    ├── svc-discord/                 (*)
    │   ├── .ssh/authorized_keys
    │   ├── hub-discord-bot/
    │   └── deploy.sh
    ├── svc-twitch/                  (*)
    │   ├── .ssh/authorized_keys
    │   ├── hub-twitch/
    │   └── deploy.sh
    ├── site-xegames/               PHP-FPM process user — no SSH, no login (*)
    └── site-brgutah/               PHP-FPM process user — no SSH, no login (*)

(*) = not yet implemented
```

> **Note on Minecraft systemd units:** `minecraft-survival.service` and
> `minecraft-modded.service` do not currently exist on this host — no
> Minecraft server process was running as of 2026-06-20 (`ps aux` showed no
> `java` processes). A prior `minecraft-proxy.service` existed as a stopgap
> to validate/start BungeeCord, but was outdated and has been removed in
> favor of a future replacement (TBD).

---

## Services

| Service | Managed by | Binary/data location | Status (2026-06-20) |
| --- | --- | --- | --- |
| Forgejo | `hub-forgejo` CI/CD | `/opt/forgejo/` (binary) + `/storage/forgejo/` (data, moved from `/var/lib/forgejo`) | confirmed running |
| nginx | `hub-nginx` CI/CD | `/etc/nginx/`, `/var/www/` | not independently re-verified this session |
| Uptime Kuma | `hub-uptime-kuma` CI/CD | `/var/lib/uptime-kuma/` | confirmed enabled; not yet migrated to ZFS |
| Minecraft survival | `hub-minecraft-survival` CI/CD | `/opt/minecraft/survival/` (binary) + `/storage/minecraft-worlds/survival/` (world) | not currently running; no systemd unit yet |
| Minecraft modded | `hub-minecraft-modded` CI/CD | `/opt/minecraft/modded/` (binary) + `/storage/minecraft-worlds/modded/` (world) | not yet stood up; no world data exists yet |
| Zulip | `hub-zulip` CI/CD | `/opt/zulip/` (app/config) + `/storage/zulip-postgres/_data` (db, bind-mounted) | confirmed running, healthy |
| Discord bot | `hub-discord-bot` CI/CD (*) | `/opt/discord-bot/` | not implemented |
| Twitch bot | `hub-twitch` CI/CD (*) | `/opt/twitch/` | not implemented |
| Forgejo runner (hub) | systemd (`forgejo-runner.service`) | `/home/forgejo-runner/` | confirmed enabled |

---

## Users and Permissions

*(Unchanged from original — confirmed accurate against `getent passwd` on
2026-06-20: `svc-forgejo`, `svc-nginx`, `svc-mc-survival`, `svc-mc-modded`,
`svc-zulip`, `svc-uptime-kuma`, and `dev` all exist exactly as documented,
with correct shells and UID/GID pattern.)*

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
| `site-xegames` | `/usr/sbin/nologin` | no | none | `/var/www/xegames/`, `/storage/website/xegames/` (*) |
| `site-brgutah` | `/usr/sbin/nologin` | no | none | `/var/www/brgutah/`, `/storage/website/brgutah/` (*) |

No service user can read another's home directory. No service user has an
interactive shell. `site-*` users have no SSH access at all — they exist only
as PHP-FPM process identities.

---

## CI/CD Security Model

*(Unchanged from original — not contradicted by anything found during this
session's validation. Re-verify the VPS-side runner and deploy key registry
separately; this document only covers the hub.)*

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
Confirmed via `systemctl list-unit-files` on 2026-06-20: `forgejo-runner.service`
is enabled.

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

> **Not independently re-verified this session** — this section describes
> the VPS side, which wasn't checked from the hub. Confirm `vps-runner`
> directly on the VPS next time it's accessed.

---

## Secrets Layout

*(Unchanged from original — not independently re-verified this session.)*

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

**Re-architected 2026-06-20.** Replaced the single rsync-mirrored "backup"
HDD model with a ZFS mirror pool (`storage`) spanning both 931GB HDDs, split
into purpose-specific datasets. The mirror protects against drive failure;
ZFS checksums protect against silent corruption (which a plain rsync mirror
could not detect or prevent — it would just copy corruption to "backup" on
the next sync); per-dataset snapshots protect against accidental deletion or
bad writes by keeping point-in-time history, not just a live second copy.

```txt
OS SSD (117GB, sdb2):
  OS + services:     confirmed ~78GB used as of 2026-06-20 (71%, 33GB free)
  /opt/forgejo/:      binary only — data lives on storage/forgejo now
  /var/www/:          PHP/HTML application code
  /var/lib/uptime-kuma/: app + db, not yet migrated to ZFS
  Logs:               capped at 250MB

ZFS pool "storage" (931GB x2 HDDs, mirrored, ~806GB usable after mirroring):
  storage/minecraft-worlds   recordsize=16K, quota=400G   — active worlds, small frequent writes
  storage/zulip-postgres     recordsize=8K, no quota      — database, small frequent writes
  storage/forgejo            reservation=50G, no quota     — repos/LFS/Actions artifacts; reservation guarantees space even if other datasets fill the pool
  storage/nas                no quota                      — general bulk storage, includes archived old-world export
  storage/website            quota=50G                     — user uploads/assets only (site code stays on SSD at /var/www)
```

Dataset-level `recordsize` tuning matters because ZFS is copy-on-write: a
small modification to a file forces a full block rewrite. Matching
`recordsize` to the typical write size (small for databases and Minecraft
region files, default 128K for bulk/sequential NAS data) reduces write
amplification. `quota` caps growth on datasets that could otherwise balloon
and starve the pool (mirroring the original disk-full incident on this
server); `reservation` guarantees Forgejo always has space regardless of
what else fills up.

SSD stores fast-access files (binaries, code, site templates). The ZFS pool
stores large/growing or high-value data (worlds, database, repos, uploads).
This split means Minecraft I/O and Forgejo/Zulip data benefit from
appropriate tuning, while the OS drive stays lean and the original
disk-full failure mode (one runaway directory taking down unrelated
services) is mitigated by per-dataset quotas/reservations rather than one
shared, uncapped filesystem.

---

## Minecraft Hot-Swap

Instance config and binaries live on the SSD. World data lives on the ZFS
pool (`storage/minecraft-worlds/`), pointed to by `level-name` in
`server.properties`. To swap the active world:

```bash
sudo systemctl stop minecraft-survival
# Edit /opt/minecraft/survival/server.properties
# Change: level-name=worlds/world_event
sudo systemctl start minecraft-survival
```

No files need to move — only the pointer in `server.properties` changes.

> As of 2026-06-20, no Minecraft systemd units or running server processes
> exist yet on this host. World data for `survival` (~30GB) has been staged
> into `storage/minecraft-worlds/survival/`; `modded` has no world data yet.
> This section describes the intended hot-swap mechanism for when the
> service is stood up, not current live behavior.

---

## Snapshot Policy

Added 2026-06-20, replacing the nightly rsync-mirror approach entirely.
Managed via `zfs-auto-snapshot`, with per-dataset overrides on the
`com.sun:auto-snapshot` property so high-value/low-volume data gets denser
retention than large/fast-changing data:

| Dataset | Frequent (15m) | Hourly | Daily | Weekly | Monthly |
| --- | --- | --- | --- | --- | --- |
| `storage/forgejo` | yes | yes | yes | yes | yes |
| `storage/zulip-postgres` | yes | yes | yes | yes | yes |
| `storage/minecraft-worlds` | no | no | yes | yes | no |
| `storage/nas` | no | no | no | yes | yes |
| `storage/website` | no | no | yes | no | no |

Forgejo and Zulip get the full schedule since their data is small and
high-value. Minecraft worlds are large and constantly changing, so frequent
snapshots are skipped to avoid excessive space consumption — daily/weekly is
enough to recover from a bad write or accidental world deletion without
ballooning snapshot storage. NAS archive data changes rarely, so
weekly/monthly is sufficient.

Verify snapshots are running:

```bash
zfs list -t snapshot
```

Per-dataset policy can be inspected with:

```bash
zfs get com.sun:auto-snapshot,com.sun:auto-snapshot:daily,com.sun:auto-snapshot:weekly,com.sun:auto-snapshot:monthly storage/<dataset>
```
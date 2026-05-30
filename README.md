# template-python

Template for XeplosionGames Python projects. Includes ruff formatting and
linting, pytest testing, virtual environment management, and systemd service
deployment to hub via CI/CD workflows.

---

## Creating a repo from this template

1. Click **Use this template** on Forgejo
2. Update `pyproject.toml` — set `name` and `description`
3. Follow the setup checklist below

---

## Setup checklist

- [ ] Set `RELEASE_TOKEN` secret in Settings → Secrets
- [ ] Update `name` and `description` in `pyproject.toml`
- [ ] Set `SERVICE_NAME` and `DEPLOY_PATH` in `scripts/service-start.sh` and `scripts/service-stop.sh`
- [ ] Set `healthcheck.endpoint` in `xegames.config.yml` if service exposes HTTP
- [ ] Create the service directory on hub:

```bash
  sudo mkdir -p /opt/
  sudo chown cicd:cicd /opt/
```

- [ ] Clone repo on hub as `cicd` user:

```bash
  sudo -u cicd git clone git@git.xegames.online:XeplosionGames/.git /opt/
```

- [ ] Create the systemd service file (see below)
- [ ] Add sudoers entry on hub for service restart
- [ ] Run `create-project.sh` from `XeplosionGames/.forgejo` to seed project board
- [ ] Push to `main` and verify CI passes
- [ ] Enable `notify.zulip: true` once service is stable

---

## Virtual environment

This template uses Python's built-in `venv` for dependency isolation.
The venv lives at `<DEPLOY_PATH>/venv/` on the server and is created
automatically by `service-start.sh` on first deploy.

Dependencies are defined in `pyproject.toml`:
- `[project.dependencies]` — runtime dependencies
- `[project.optional-dependencies.dev]` — dev/test dependencies (ruff, pytest)

To set up locally:

```bash
python -m venv venv
source venv/bin/activate        # Linux/Mac
venv\Scripts\activate           # Windows
pip install -e ".[dev]"
```

---

## Systemd service

Python services run via systemd using the venv Python directly — no shell
activation needed. Create a service file at `/etc/systemd/system/<service>.service`
on hub:

```ini
[Unit]
Description=
After=network.target

[Service]
Type=simple
User=
WorkingDirectory=/opt/
ExecStart=/opt//venv/bin/python -m 
Restart=always
RestartSec=5
Environment=PYTHONUNBUFFERED=1

[Install]
WantedBy=multi-user.target
```

Then enable and start:

```bash
sudo systemctl daemon-reload
sudo systemctl enable 
sudo systemctl start 
```

Add a sudoers entry for the `cicd` user:
cicd ALL=(ALL) NOPASSWD: /bin/systemctl restart <service-name>
cicd ALL=(ALL) NOPASSWD: /bin/systemctl stop <service-name>

---

## Code style

This repo uses [ruff](https://docs.astral.sh/ruff/) for both formatting
and linting, configured via `pyproject.toml`.

To check locally:

```bash
ruff format --check .
ruff check .
```

To fix locally:

```bash
ruff format .
ruff check --fix .
```

### Conventions

| Rule | Value |
| --- | --- |
| Indentation | 4 spaces |
| Quotes | Double quotes |
| Line length | 100 characters |
| Line endings | LF |
| Import sorting | Enforced via ruff `I` rules |

---

## Testing

Tests live in `tests/` and use pytest. Add test files following the
`test_*.py` naming convention.

To run tests locally:

```bash
pytest
```

To run with coverage:

```bash
pytest --cov=src --cov-report=term-missing
```

---

## Workflows

| Workflow | Trigger | Purpose |
| --- | --- | --- |
| `ci-python.yml` | Every push / PR | Format check + lint + pytest |
| `deploy-production.yml` | Push to `main` | Deploy to hub, setup venv, restart service |
| `deploy-test.yml` | Push to `dev` | Deploy to test environment (if enabled) |
| `rollback.yml` | Manual / auto | Roll back to previous commit |
| `healthcheck.yml` | Scheduled | Periodic service health check |
| `release.yml` | Tag push `v*` | Generate release notes + attach artifacts |

---

## Branch structure

| Branch | Purpose |
| --- | --- |
| `main` | Production-ready, auto-deploys to hub |
| `dev` | Active development, auto-deploys to test (if enabled) |
| `feature/*` | Short-lived feature branches, PR to `dev` |
| `hotfix/*` | Urgent fixes off `main`, PR to both `main` and `dev` |

---

## Commit convention

All commits use [Conventional Commits](https://www.conventionalcommits.org/)
format with a trailing period:
<type>: <description>.

| Type | Use for |
| --- | --- |
| `feat:` | New functionality |
| `fix:` | Bug fixes |
| `chore:` | Dependencies, tooling, refactors |
| `docs:` | Documentation only |
| `ci:` | CI/CD workflow changes |
| `perf:` | Performance improvements |
| `test:` | Adding or updating tests |
| `style:` | Formatting only, no logic change |
# Flamenco Manager – Docker image for TrueNAS

Docker image of [Blender Flamenco](https://flamenco.blender.org/) **Manager** (v3.9.3, linux/amd64), set up to run as a TrueNAS SCALE Custom App.

GitHub Actions builds it and publishes it to `ghcr.io/c0deous/flamenco-manager` on every push to `main`.

## Volumes

| Container path | Purpose |
|---|---|
| `/data` | `flamenco-manager.yaml`, the SQLite database, manager-local storage |
| `/shared` | Shared storage. Workers need the same files, e.g. through an SMB/NFS share of the same dataset |

## Environment variables

These only apply the **first** time the container starts, when `/data/flamenco-manager.yaml` is created. After that, edit the YAML file.

| Variable | Default | Notes |
|---|---|---|
| `PUID` / `PGID` | `568` | TrueNAS `apps` user |
| `FLAMENCO_MANAGER_NAME` | `Flamenco` | |
| `FLAMENCO_LISTEN` | `:8080` | |
| `FLAMENCO_SHARED_STORAGE` | `/shared` | Path inside the container |
| `FLAMENCO_AUTODISCOVERABLE` | `true` | Needs host networking |
| `FLAMENCO_BLENDER_LINUX` / `_WINDOWS` / `_DARWIN` | `blender` | Blender path on each worker platform |
| `FLAMENCO_SHAMAN_ENABLED` | `false` | |

## TrueNAS SCALE setup

1. **Make the image pullable.** The repo is private, so its GHCR package is private too. Either
   - make the package public: GitHub → Packages → `flamenco-manager` → Package settings → Change visibility, **or**
   - add a registry credential in TrueNAS (Apps → Configuration → Docker Registries: `ghcr.io`, your username, and a PAT with `read:packages`).
2. Create the datasets, e.g. `tank/apps/flamenco` and `tank/renders/flamenco`, and give the `apps` user (568) access.
3. Go to **Apps → Discover Apps → Custom App** (or **Install via YAML** and paste `docker-compose.yml`):
   - Image: `ghcr.io/c0deous/flamenco-manager`, tag `latest`
   - Network: **Host Network** (needed for auto-discovery). Otherwise, publish port 8080.
   - Storage: host path `/mnt/tank/apps/flamenco` → `/data`, `/mnt/tank/renders/flamenco` → `/shared`
4. Open `http://<truenas-ip>:8080`.

## Workers and path mapping

Workers run on your render machines. Download them from the Manager web UI or flamenco.blender.org. Each worker must see the shared storage at a path the Manager knows about. Because the Manager sees it as `/shared`, add a **two-way variable** to `/data/flamenco-manager.yaml` so paths get translated:

```yaml
variables:
  storage:
    is_twoway: true
    values:
      - platform: linux
        value: /shared            # path inside the container
      - platform: windows
        value: "\\\\truenas\\renders\\flamenco"
      - platform: darwin
        value: /Volumes/flamenco
```

Restart the app after you edit the config. If auto-discovery doesn't work, start workers with `-manager http://<truenas-ip>:8080`.

## Updating Flamenco

Bump `FLAMENCO_VERSION` and `FLAMENCO_SHA256` in the `Dockerfile` (checksums are at `https://flamenco.blender.org/downloads/flamenco-<ver>.sha256`), then push.

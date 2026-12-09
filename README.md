# Flamenco Manager – Docker image for TrueNAS

Docker image of [Blender Flamenco](https://flamenco.blender.org/) **Manager** (v3.9.3, linux/amd64), set up to run as a TrueNAS SCALE Custom App.

GitHub Actions builds it and publishes it to `ghcr.io/c0deous/flamenco-manager` on every push to `main`.

## Volumes

| Container path | Purpose |
|---|---|
| `/data` | `flamenco-manager.yaml`, the SQLite database, manager-local storage |
| `/opt/flamenco/scripts` | Optional. Custom job type scripts (`*.js`), mount read-only |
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
| `FLAMENCO_SHAMAN_ENABLED` | `true` | Shaman file upload + dedup (see below) |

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

## Shaman

Shaman lets the Blender add-on upload a job's files to the Manager instead of copying them to shared storage yourself. It saves each unique file once in `/shared/file-store`, and each job gets a folder in `/shared/jobs/` made of symlinks to those files.

- The Manager creates the symlinks inside the container, directly on the ZFS dataset, so no special setup is needed there.
- Since Flamenco 3.x, Shaman symlinks are **relative** (e.g. `../../file-store/...`). They still resolve when workers mount the share at a different path (`S:\`, `/Volumes/flamenco`, ...).
- Workers only *read* through the symlinks; they never create them. On Windows workers you don't need Developer Mode or the symlink security policy.
- **SMB:** Samba follows the links on the server, so workers see ordinary files. Keep the share pointed at the dataset that contains *both* `jobs/` and `file-store/`, i.e. the whole `/shared` dataset, not a subfolder.
- **Linux workers using CIFS:** mount with `mfsymlinks` if links show up as broken files.
- To enable Shaman on an existing install, set `shaman: enabled: true` in `/data/flamenco-manager.yaml` and restart the app.

## Custom job types

Flamenco Manager loads custom job types from a `scripts/` folder next to its executable. In this image that folder is `/opt/flamenco/scripts`.

1. Create a folder on TrueNAS, e.g. `/mnt/tank/apps/flamenco/scripts`, and put your `*.js` job type files in it. The `apps` user (568) needs read access.
2. Mount it at `/opt/flamenco/scripts`. Read-only is fine. In the TrueNAS Custom App UI, add a Host Path storage entry. In YAML, use the line already in `docker-compose.yml`.
3. Restart the app. In Blender's Flamenco add-on, click **Refresh from Manager** to see the new job types.

A script with the same filename as a built-in job type (e.g. `simple_blender_render.js`) replaces the built-in one.

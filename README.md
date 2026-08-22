# dArkOS RK2023 → PowKiddy X35H / X35S

Mod the official **RK2023** image of [dArkOS v06072026](https://github.com/christianhaitian/dArkOS/releases/tag/v06072026) into a version that can boot on the **PowKiddy X35H / X35S**, with automatic building, GitHub Release publishing, and Baidu Netdisk uploading through GitHub Actions.

## Modifications

| Component | File | Description |
| --- | --- | --- |
| U-Boot | `RK3566-Specific_uboot.bin` | Written to sector 64 of the image (same as `flash-uboot.sh`) |
| Kernel | `Image` | Replaces `/Image` in the boot partition |
| DTB | `rk3566-powkiddy-x35h.dtb` / `rk3566-powkiddy-x35s.dtb` | Copied to the root of the boot partition |
| extlinux | `overlay/extlinux/*.extlinux.conf` | Entire file replaced; three changes to `APPEND` compared with upstream (see below) |
| rootfs | `overlay/rootfs/` | s2idle, device identification, audio, and emulator restore scripts (see below) |

### extlinux.conf APPEND Changes (Compared with Upstream RK2023)

| Item | Upstream | This Mod |
| --- | --- | --- |
| LCD console | `console=tty1` | **Removed** |
| Kernel log level | `loglevel=5` | **Removed** |
| Serial console | None | `console=ttyS2,1500000n8` (logs go through UART instead of occupying the LCD) |

`FDT` is also changed to the corresponding X35H / X35S DTB. Templates are located in `overlay/extlinux/`.

### rootfs Changes

| Path | Description |
| --- | --- |
| `/etc/systemd/sleep.conf.d/s2idle.conf` | Forces `MemorySleepMode=s2idle` and `SuspendState=mem` (deep sleep cannot wake up on this board) |
| `/home/ark/.config/.DEVICE` | Set to `X35H` / `X35S` (written according to the build variant; no longer uses the upstream `RK2023`) |
| `/usr/local/bin/spktoggle.sh` | X35 mute restoration / speaker path uses **SPK** (RK2023/RGB30 continue using the historical HP logic) |
| root crontab | **Removes** `@reboot spktoggle.sh` (if the device is already using SPK at boot, this would switch it to HP → resulting in no speaker audio) |
| `/usr/local/bin/Fix Audio.sh` | Detects X35H/X35S and sets **SPK** when fixing audio |
| `/opt/system/Advanced/Fix Audio.sh` | Same as above |
| `/usr/local/bin/headphone-audio-switch.sh` | Prioritizes reading `HEADPHONE=` from extcon, falling back to dmesg |
| `Restore Default {Drastic,GZdoom,LZdoom,PPSSPP}*.sh` | X35 uses the RK2023 configuration profiles (also 640×480) |

Templates are located in `overlay/rootfs/`. During the build, they are copied into the mounted rootfs partition (p4, btrfs); `.DEVICE` is overridden by `mod-image.sh` according to the variant.

> **Note:** Upstream writes the RK2023/RGB30 "speaker" as `Playback Path=HP`. On the X35, HP disables `spk-ctl`, resulting in no speaker audio. **SPK must be used instead.**

The X35H and X35S have identical hardware and differ only in screen orientation, so two separate images are produced.

## Directory Structure

.
├── config.env                 # Upstream version, output naming, variant configuration
├── flash-uboot.sh             # U-Boot flashing (shared by local/CI)
├── Image                      # Custom kernel
├── RK3566-Specific_uboot.bin  # Custom U-Boot
├── rk3566-powkiddy-x35h.dtb
├── rk3566-powkiddy-x35s.dtb
├── overlay/
│   ├── extlinux/              # extlinux.conf templates
│   │   ├── X35H.extlinux.conf
│   │   └── X35S.extlinux.conf
│   └── rootfs/                # rootfs file overlays (paths preserved)
│       ├── etc/systemd/sleep.conf.d/s2idle.conf
│       ├── home/ark/.config/.DEVICE
│       ├── usr/local/bin/{spktoggle,Fix Audio,headphone-audio-switch}.sh
│       └── opt/system/Advanced/{Fix Audio,Restore Default *}.sh
└── scripts/
    ├── download-base.sh       # Download and extract upstream RK2023 image
    ├── mod-image.sh           # Mod a single variant (uboot + kernel + dtb)
    ├── build-all.sh           # Build all variants and split into 7z volumes
    └── upload-baidu.sh        # Upload to Baidu Netdisk

## Local Build

Dependencies: `p7zip-full`, `curl`, `sgdisk` (`gdisk` package), `dosfstools`, `btrfs-progs`.

sudo apt-get install -y p7zip-full curl gdisk dosfstools btrfs-progs
sudo bash scripts/build-all.sh

Output is placed in `dist/` (approximately 3 volumes per variant, each volume < 2 GiB so they can be uploaded to GitHub Releases):

- `dArkOS_RK2023_X35H_trixie_06082026.img.7z.001` … `.002` …
- `dArkOS_RK2023_X35S_trixie_06082026.img.7z.001` … `.002` …

After compression, the raw `.img` is deleted. Only the `.7z.*` split volumes are published to GitHub Release / Baidu Netdisk.

### Build Only One Variant

sudo bash scripts/build-all.sh --variant X35H

## Manual U-Boot Flashing (Optional)

If you already have a dArkOS RK2023 image or SD card, you can flash U-Boot separately:

sudo ./flash-uboot.sh /dev/sdX
sudo ./flash-uboot.sh darkos-rk2023.img

## GitHub Actions

Workflow: `.github/workflows/build-release.yml`

### Trigger Methods

1. **Create a tag to publish a release** (recommended)

git tag v1.0.0
git push origin v1.0.0

2. **Run manually:** Actions → Build and Release → Run workflow

### Actions Artifacts (Downloads from Manual Builds)

`upload-artifact` packages the files into **ZIP archives** before uploading them to Actions. Each upload step on the page represents **one** artifact entry. This is normal GitHub behavior and does not mean that the split volumes failed.

After downloading the artifact ZIP and extracting it, you will see the `.7z.001`, `.7z.002`, etc. split volumes.

| Artifact Name | Contents |
| --- | --- |
| `darkos-x35h-7z` | All X35H split volumes |
| `darkos-x35s-7z` | All X35S split volumes |
| `release-notes` | Release notes |

If you want each split volume to be **listed individually** for download, create a **GitHub Release by pushing a tag** (each attachment must be < 2 GiB).

### Repository Secrets (Baidu Netdisk)

| Secret | Description |
| --- | --- |
| `BDUSS` | Baidu account BDUSS Cookie |
| `STOKEN` | Baidu account STOKEN Cookie |

After logging into [pan.baidu.com](https://pan.baidu.com), retrieve these from your browser cookies (**do not expose them**).

### Repository Variables (Optional)

| Variable | Default Value | Description |
| --- | --- | --- |
| `BAIDU_REMOTE_DIR` | `/Apps/dArkOS-X35/` | Netdisk root directory (a date subdirectory is automatically created under it) |
| `DARKOS_RELEASE` | `v06072026` | Upstream version referenced in the release notes |

Actual upload path:

`/Apps/dArkOS-X35/YYYY-MM-DD/`

The date is based on `Asia/Shanghai`.

An optional `BAIDU_DATE` variable can override the date folder. Locally, you can use:

`BAIDU_DATE=2026-07-19`

to specify the date.

If `BDUSS` / `STOKEN` are not configured, the build and GitHub Release will still run; only the Baidu upload will be skipped.

## Updating Mod Resources

1. Replace `Image`, `RK3566-Specific_uboot.bin`, or the DTB files in the repository root.
2. If the upstream dArkOS version changes, edit `DARKOS_RELEASE` and `BASE_IMAGE_BASENAME` in `config.env`.
3. Create a new tag to trigger CI, or verify locally with:

sudo bash scripts/build-all.sh

## Flashing

1. Download **all** `.7z.00x` split volumes for the appropriate variant (X35H / X35S).
2. Open the `.001` file with 7-Zip and extract the `.img`.
3. Write the image to an SD card using Rufus, balenaEtcher, `dd`, etc.

## License and Disclaimer

- Copyright for upstream dArkOS belongs to https://github.com/christianhaitian/dArkOS.
- This repository only provides image modification scripts and automation workflows. **You assume all risk of bricking your device; back up your data first.**
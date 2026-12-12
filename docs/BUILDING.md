# Building locally

## Dependencies

`p7zip-full`, `curl`, `sgdisk` (`gdisk` package), `dosfstools`, `btrfs-progs`, `kmod`, and `dpkg-deb` (provided by `dpkg`).

```sh
sudo apt-get install -y p7zip-full curl gdisk dosfstools btrfs-progs kmod
```

## Build both variants

```sh
sudo bash scripts/build-all.sh
```

The script downloads the upstream RK2023 image (see `config.env`), verifies the kernel asset checksums, applies the changes in [MODIFICATIONS.md](MODIFICATIONS.md), and compresses the result.

Output is placed in `dist/` (approximately 3 volumes per variant, each volume < 2 GiB so they can be uploaded to GitHub Releases):

- `dArkOS_X35H_trixie_11192026.img.7z.001` … `.002` …
- `dArkOS_X35S_trixie_11192026.img.7z.001` … `.002` …

After compression the raw `.img` is deleted. Only the `.7z.*` split volumes are published.

## Options

```sh
sudo bash scripts/build-all.sh --variant X35H   # build only one variant (X35H or X35S)
sudo bash scripts/build-all.sh --skip-compress  # keep the raw .img, skip the 7z split
sudo bash scripts/build-all.sh -o DIR           # output directory (default: ./dist)
```

## Manual U-Boot flashing (optional)

If you already have a dArkOS RK2023 image or SD card, you can flash U-Boot separately:

```sh
sudo ./flash-uboot.sh /dev/sdX
sudo ./flash-uboot.sh darkos-rk2023.img
```

## Updating mod resources

1. **Kernel:** update `Image`, both DTB files, `modules.tar.gz`, and `kernel-build-info.txt` together from one kernel build of [AeolusUX/kernel_5_10_226](https://github.com/AeolusUX/kernel_5_10_226). Keep the firmware assets and provenance in sync, then regenerate `kernel-assets.sha256` for the kernel and firmware files. The image builder verifies these checksums and installs the matching modules, so the files must always change together. `scripts/verify-kernel-assets.sh` checks them (CI runs it too, see [ACTIONS.md](ACTIONS.md)).
2. **U-Boot:** update `RK3566-Specific_uboot.bin` only when changing U-Boot.
3. **dArkOS base:** if the upstream dArkOS version changes, edit `DARKOS_RELEASE` and `BASE_IMAGE_BASENAME` in `config.env`.
4. Create a new tag to trigger CI, or verify locally with `sudo bash scripts/build-all.sh`.

#!/usr/bin/env bash
# Exercise rootfs installation without downloading or mounting an SD image.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/mod-image.sh"

cd "${REPO_ROOT}"
sha256sum -c kernel-assets.sha256
check_root="$(mktemp -d)"
trap 'rm -rf -- "${check_root}"' EXIT
release="$(sed -n 's/^Kernel release: //p' "${KERNEL_BUILD_INFO}" | tr -d '\r')"

for variant in X35H X35S; do
  resolve_variant "${variant}"
  stage="${check_root}/${variant}"
  mkdir -p "${stage}/usr/lib" "${stage}/home/ark" "${stage}/var/spool/cron/crontabs"
  # Match Debian trixie's merged /usr layout, including its /lib symlink.
  ln -s usr/lib "${stage}/lib"
  printf '@reboot spktoggle.sh\n' > "${stage}/var/spool/cron/crontabs/root"
  install_kernel_modules "${stage}"
  apply_rootfs_overlay "${stage}"
  verify_rootfs_overlay "${stage}"
  module="${stage}/lib/modules/${release}/kernel/drivers/net/wireless/rockchip_wlan/rtl8188eu/8188eu.ko"
  [[ "$(modinfo -F name "${module}")" == 8188eu ]]
  [[ "$(modinfo -F vermagic "${module}")" == "${release} "* ]]
  modinfo -F alias "${module}" | grep -F 'usb:v0BDAp8179' > /dev/null
  cmp "${KERNEL_WIFI_FIRMWARE}" "${stage}/lib/firmware/rtlwifi/rtl8188eufw.bin"
  cmp "${KERNEL_WIFI_FIRMWARE_LICENCE}" "${stage}/usr/share/licenses/rtl8188eus/LICENCE.rtlwifi-firmware.txt"
  echo "Verified ${variant}: matching 8188eu module, USB alias, firmware, licence, and rootfs overlay"
done

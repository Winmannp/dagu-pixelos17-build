#!/usr/bin/env bash
# Wait for HyperOS fastboot ROM download, verify, extract, then run LineageOS extract-utils.
set -uo pipefail
D=/home/ubuntu/dagu-build
ROOT=/home/ubuntu/pixelos
ROMTGZ=/home/ubuntu/rom/dagu_images_OS2.0.10.0.ULZCNXM_20250701.0000.00_14.0_cn_8b79098f43.tgz
ROMX=/home/ubuntu/rom/romx
log() { echo "[$(date -Is)] [extract] $*"; }

log "waiting for firmware download to complete"
while pgrep -x aria2c >/dev/null 2>&1 || [ -f "$ROMTGZ.aria2" ]; do sleep 20; done
[ -f "$ROMTGZ" ] || { log "ROM file missing"; exit 1; }
sz=$(stat -c%s "$ROMTGZ")
if [ "$sz" -ne 5491129350 ]; then log "size mismatch: $sz"; exit 1; fi

log "verifying md5 (about 30s)"
md5=$(md5sum "$ROMTGZ" | awk '{print $1}')
if [ "$md5" != "8b79098f43ffaf9813285dd3ffdc718f" ]; then log "MD5 MISMATCH: $md5"; exit 1; fi
log "md5 ok"

if [ ! -d "$ROMX" ] || [ -z "$(ls -A "$ROMX" 2>/dev/null)" ]; then
  log "extracting tgz"
  mkdir -p "$ROMX"
  tar -xzf "$ROMTGZ" -C "$ROMX" || { log "tar failed"; exit 1; }
fi
log "contents:"; find "$ROMX" -maxdepth 3 -type f | head -40

[ -d "$ROOT/tools/extract-utils/extract_utils" ] || { log "extract-utils missing"; exit 1; }
[ -d "$ROOT/hardware/xiaomi" ] || { log "hardware/xiaomi missing"; exit 1; }

log "running extract-files.py"
cd "$ROOT/device/xiaomi/dagu" || exit 1
PYTHONPATH=../../../tools/extract-utils python3 extract-files.py "$ROMX"
rc=$?
log "extract-files rc=$rc"
[ "$rc" -eq 0 ] || exit 1

[ -f "$ROOT/vendor/xiaomi/dagu/dagu-vendor.mk" ] || { log "vendor/xiaomi/dagu makefile missing"; exit 1; }
[ -f "$ROOT/vendor/xiaomi/sm8250-common/sm8250-common-vendor.mk" ] || { log "vendor/xiaomi/sm8250-common makefile missing"; exit 1; }
log "vendor makefiles generated OK"

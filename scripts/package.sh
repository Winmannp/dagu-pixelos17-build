#!/usr/bin/env bash
# Collect build artifacts (OTA zip + fastboot images) and generate checksums / fastboot zip.
set -uo pipefail
D=/home/ubuntu/dagu-build
ROOT=/home/ubuntu/pixelos
OUT=$ROOT/out/target/product/dagu
DATE=$(date +%Y%m%d)
PKG=$D/out/dagu-pixelos17-$DATE
OTA_NAME=PixelOS-17.0-$DATE-UNOFFICIAL-dagu.zip
log() { echo "[$(date -Is)] [package] $*"; }

mkdir -p "$PKG/images"
for img in boot.img dtbo.img vendor_boot.img vbmeta.img vbmeta_system.img super.img \
           system.img system_ext.img product.img vendor.img odm.img; do
  if [ -f "$OUT/$img" ]; then
    cp -f "$OUT/$img" "$PKG/images/"
    log "copied $img"
  else
    log "WARN missing image: $img"
  fi
done

if [ -f "$OUT/custom_dagu-ota.zip" ]; then
  cp -f "$OUT/custom_dagu-ota.zip" "$PKG/$OTA_NAME"
  log "copied OTA: custom_dagu-ota.zip -> $OTA_NAME"
elif ls "$OUT"/PixelOS-*.zip >/dev/null 2>&1; then
  cp -f "$(ls -1 "$OUT"/PixelOS-*.zip | head -1)" "$PKG/$OTA_NAME"
  log "copied OTA: $(basename "$(ls -1 "$OUT"/PixelOS-*.zip | head -1)") -> $OTA_NAME"
else
  log "WARN no OTA zip found under $OUT"
fi

cp -f /home/ubuntu/dagu-pixelos17/fastboot/flash_all.sh "$PKG/"
cp -f /home/ubuntu/dagu-pixelos17/fastboot/flash_all.bat "$PKG/"
cp -f /home/ubuntu/dagu-pixelos17/TUTORIAL.md "$PKG/TUTORIAL.md"
cp -f /home/ubuntu/dagu-pixelos17/README.md "$PKG/README-upstream.md"
chmod +x "$PKG/flash_all.sh"

# checksums of images + OTA
( cd "$PKG" && sha256sum images/*.img *.zip > SHA256SUMS )

# fastboot package zip: images + scripts + docs + checksums (no OTA inside)
rm -f "$D/out/dagu-pixelos17-fastboot-$DATE.zip"
( cd "$PKG" && zip -r -1 -q "$D/out/dagu-pixelos17-fastboot-$DATE.zip" images flash_all.sh flash_all.bat TUTORIAL.md README-upstream.md SHA256SUMS )
log "fastboot zip size: $(du -h "$D/out/dagu-pixelos17-fastboot-$DATE.zip" | cut -f1)"
log "PKG=$PKG OTA=$OTA_NAME"
( cd "$PKG" && sha256sum -c SHA256SUMS ) | tail -15
ls -la "$D/out"
ls -la "$PKG"
echo PACKAGE_OK

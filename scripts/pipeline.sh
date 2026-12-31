#!/usr/bin/env bash
# Automatic pipeline for dagu PixelOS 17 QPR2 build.
# Stages: wait sync -> patches -> extract vendor blobs -> build -> package.
set -uo pipefail
D=/home/ubuntu/dagu-build
ROOT=/home/ubuntu/pixelos
export PATH=/home/ubuntu/bin:$PATH
log() { echo "[$(date -Is)] [pipeline] $*"; }

log "pipeline started pid=$$"
rm -f "$D/pipeline.exit"

# ---- stage 1: wait for repo sync ----
while true; do
  if [ -f "$D/sync2.exit" ]; then
    rc=$(cat "$D/sync2.exit")
    if [ "$rc" = "0" ]; then break; fi
    log "repo sync failed rc=$rc; restarting"
    rm -f "$D/sync2.exit"
    nohup bash "$D/resume-sync.sh" >> "$D/resume.out" 2>&1 &
  fi
  sleep 30
done
log "repo sync done"

# ---- sanity ----
for p in device/xiaomi/dagu device/xiaomi/sm8250-common kernel/xiaomi/sm8250 hardware/xiaomi \
         tools/extract-utils frameworks/base frameworks/av packages/modules/Connectivity \
         packages/apps/Settings vendor/custom build/envsetup.sh prebuilts/jdk/jdk21; do
  if [ ! -e "$ROOT/$p" ]; then
    log "MISSING $p"
    echo 1 > "$D/pipeline.exit"
    exit 1
  fi
done
log "sanity ok"

# ---- stage 2: patches ----
if bash "$D/apply-patches.sh" > "$D/patches.log" 2>&1; then
  log "patches applied"
else
  log "PATCH STAGE FAILED"
  tail -60 "$D/patches.log"
  echo 1 > "$D/pipeline.exit"
  exit 1
fi

# ---- stage 3: vendor blobs ----
if bash "$D/extract_blobs.sh" > "$D/extract.log" 2>&1; then
  log "vendor blobs extracted"
else
  log "EXTRACT STAGE FAILED"
  tail -80 "$D/extract.log"
  echo 1 > "$D/pipeline.exit"
  exit 1
fi

# ---- stage 4: build ----
if bash "$D/do_build.sh" > "$D/build.log" 2>&1; then
  log "BUILD OK"
else
  log "BUILD STAGE FAILED"
  tail -80 "$D/build.log"
  echo 1 > "$D/pipeline.exit"
  exit 1
fi

# ---- stage 5: package ----
if bash "$D/package.sh" > "$D/package.log" 2>&1; then
  log "PACKAGE OK"
else
  log "PACKAGE STAGE FAILED"
  tail -80 "$D/package.log"
  echo 1 > "$D/pipeline.exit"
  exit 1
fi

echo 0 > "$D/pipeline.exit"
log "pipeline finished successfully"

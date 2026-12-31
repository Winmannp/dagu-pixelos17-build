#!/usr/bin/env bash
# Source envsetup, lunch custom_dagu-userdebug, build full OTA (bacon).
set -o pipefail
D=/home/ubuntu/dagu-build
ROOT=/home/ubuntu/pixelos
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890
export all_proxy=socks5h://127.0.0.1:7890
export no_proxy=localhost,127.0.0.1,::1
cd "$ROOT" || exit 1

echo "[$(date -Is)] source build/envsetup.sh"
source build/envsetup.sh || { echo "envsetup failed"; exit 1; }

echo "[$(date -Is)] lunch custom_dagu-userdebug"
lunch custom_dagu-userdebug
echo "[$(date -Is)] TARGET_PRODUCT=${TARGET_PRODUCT:-?} TARGET_BUILD_VARIANT=${TARGET_BUILD_VARIANT:-?}"
if [ "${TARGET_PRODUCT:-}" != "custom_dagu" ]; then echo "lunch failed"; exit 1; fi

echo "[$(date -Is)] m -j16 bacon"
m -j16 bacon
rc=$?
echo "[$(date -Is)] build rc=$rc"
exit "$rc"

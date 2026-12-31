#!/usr/bin/env bash
# Assemble chromium-webview partial tree and themepicker (uwu mirror) repo refs, then repo sync -l.
set -uo pipefail
D=/home/ubuntu/dagu-build
U=/home/ubuntu/uploads
ROOT=/home/ubuntu/pixelos
LOG=$D/assemble.log
exec >> "$LOG" 2>&1
echo "[$(date -Is)] assemble start"

echo "== stop slow downloaders =="
pkill -f 'hunt_cw_parts.sh' 2>/dev/null || true
pkill -f 'dl_tp_files2.py' 2>/dev/null || true
pkill -f 'dl_tp_files.py' 2>/dev/null || true
for pid in $(pgrep -f 'o /tmp/cwparts|o /tmp/cw149|repository/files'); do kill -9 "$pid" 2>/dev/null; done
sleep 1

echo "== verify uploads =="
for f in arm64 arm arm x86_64 x86; do :; done
for f in arm64 arm x86_64 x86; do
  gzip -t "$U/$f.tar.gz" || { echo "BAD $f"; exit 1; }
done
gzip -t "$U/uwu_tp.tar.gz" || { echo "BAD uwu"; exit 1; }
echo uploads_ok
ls -la /tmp/cwroot/ | head -5

echo "== assemble chromium-webview tree =="
rm -rf /tmp/cw149x /tmp/cw-src
mkdir -p /tmp/cw149x
for a in arm64 arm x86_64 x86; do
  mkdir -p "/tmp/cw149x/$a"
  tar -xzf "$U/$a.tar.gz" -C "/tmp/cw149x/$a" || { echo "tar $a failed"; exit 1; }
done
ls -la /tmp/cw149x/arm64
mkdir -p /tmp/cw-src/149.0.7827.5
cp -a /tmp/cwroot/. /tmp/cw-src/ || exit 1
cp -a /tmp/cw149x/. /tmp/cw-src/149.0.7827.5/ || exit 1
cd /tmp/cw-src || exit 1
git init -q
git add -A
git -c user.email=a@b -c user.name=rebuild commit -qm "chromium-webview partial tree (149.0.7827.5) from googlesource archive"
git tag android-17.0.0_r2
echo "cw commit: $(git rev-parse HEAD)"
git ls-tree HEAD
G=/home/ubuntu/pixelos/.repo/project-objects/platform/external/chromium-webview.git
rm -f "$G/shallow.lock" "$G"/objects/pack/tmp_pack_* 2>/dev/null
git -C "$G" fetch -q --depth=1 /tmp/cw-src refs/tags/android-17.0.0_r2:refs/tags/android-17.0.0_r2 --no-tags
echo "cw inject rc=$? tag=$(git -C "$G" rev-parse --short refs/tags/android-17.0.0_r2 2>/dev/null || echo MISSING)"

echo "== assemble themepicker from uwu mirror =="
rm -rf /tmp/tp-uwu /tmp/tp-uwu-src
mkdir -p /tmp/tp-uwu
tar -xzf "$U/uwu_tp.tar.gz" -C /tmp/tp-uwu || { echo "uwu tar failed"; exit 1; }
TOP=$(ls -d /tmp/tp-uwu/*/ | head -1)
echo "uwu top: $TOP"
mv "$TOP" /tmp/tp-uwu-src
cd /tmp/tp-uwu-src || exit 1
git init -q
git add -A
git -c user.email=a@b -c user.name=rebuild commit -qm "Pixel themepicker vendor from uwuAOSP uwu-17.0 mirror"
echo "tp commit: $(git rev-parse HEAD)"
git ls-tree HEAD
G2=/home/ubuntu/pixelos/.repo/project-objects/PixelOS-AOSP/proprietary_vendor_pixel_themepicker.git
git -C "$G2" update-ref -d refs/remotes/gitlab/seventeen-qpr2 2>/dev/null || true
rm -f "$G2/shallow.lock" "$G2"/objects/pack/tmp_pack_* 2>/dev/null
git -C "$G2" fetch -q --depth=1 /tmp/tp-uwu-src HEAD:refs/remotes/gitlab/seventeen-qpr2 --no-tags
echo "tp inject rc=$? ref=$(git -C "$G2" rev-parse --short refs/remotes/gitlab/seventeen-qpr2 2>/dev/null || echo MISSING)"

echo "== sanity: themepicker makefile-required dirs exist =="
ls /tmp/tp-uwu-src/products /tmp/tp-uwu-src/common /tmp/tp-uwu-src/overlay | head -20

echo "== repo sync -l =="
cd "$ROOT" || exit 1
export PATH=/home/ubuntu/bin:$PATH
timeout 1200 repo sync -l -j8 2>&1 | tail -25
rc=${PIPESTATUS[0]}
echo "repo sync -l rc=$rc"

echo "== missing after local sync =="
python3 - <<'PY'
import os
root='/home/ubuntu/pixelos'
miss=[l.strip() for l in open(os.path.join(root,'.repo/project.list')) if l.strip() and not os.path.isdir(os.path.join(root,l.strip(),'.git'))]
print("missing:", len(miss), miss[:10])
PY
echo "== key dirs =="
ls -d "$ROOT/external/chromium-webview/149.0.7827.5/arm64" "$ROOT/vendor/pixel/themepicker/products" 2>&1
echo "ASSEMBLE_DONE"

# dagu PixelOS 17 构建报告（2026-12-31）

## 交付物（位于 123云盘：自用空间 > 手机 > 小米平板12.4 > pixelos）

| 文件 | 大小（字节） | SHA256 |
|---|---:|---|
| `dagu-pixelos17-fastboot-20261231.zip`（线刷包：images/ 11 个镜像 + flash_all.bat/.sh + TUTORIAL.md + SHA256SUMS） | 6,471,636,980 | `7c5b277b182556f3d07bba454c4ccbb60439cb502aea9fa0de6914664c77d8e4` |
| `PixelOS-17.0-20261231-UNOFFICIAL-dagu.zip`（A/B 完整 OTA，含 payload.bin） | 2,677,663,356 | `92fe9f5dda074e60972d280ee8c60fb4fdb31d906dbcc824e8eda0d131eed221` |
| `SHA256SUMS.txt` | 1,041 | 11 个分区镜像 + OTA zip 的校验值（已与云端生成值核对） |

注：`SHA256SUMS.txt` 是线刷包校验清单（文件名带 `images/` 前缀），拿到 `dagu-pixelos17-fastboot-20261231.zip` 解压后可在其中 `sha256sum -c SHA256SUMS` 校验。

## 构建环境与流程

- 云主机：117.50.33.112（Ubuntu 22.04，16 核，62GB 内存 + 构建时新增 32GB swap）
- 源码：PixelOS `seventeen-qpr2`（`repo sync` 全量同步，1238 个项目）+ `OldFishKog` 的 dagu / sm8250-common / kernel 分支
- 厂商 blob：官方 HyperOS 2.0.10.0.ULZCNXM dagu 线刷包（`dagu_images_OS2.0.10.0.ULZCNXM_20250701.0000.00_14.0_cn_8b79098f43.tgz`，MD5 `8b79098f43ffaf9813285dd3ffdc718f`）经 `extract-files.py --allow-prohibited-files` 提取
- 补丁：10 / 11 / 12 / 30 / 31（20/21/22 已内置于设备树；仓库里文档未覆盖的 `32-zram-swap-settings.diff` **未应用**）
- 目标：`lunch custom_dagu-trunk_staging-userdebug`；`m -j16 bacon`
- 结果：`Build Succeeded: 2824 steps`，`build rc=0`（2026-12-31 06:17）

## 为让今天的上游源码可编译所做的适配（与仓库文档不同之处）

1. **audio AIDL 版本漂移**：作者补丁把 vendor 库依赖改到 `android.media.audio.common.types-V5-cpp`，但同步到的 PixelOS 源码里 system 侧已到 V6。已把 `device/xiaomi/sm8250-common/extract-files.py` 中 3 处 V5 替换改为 V6、`kona.mk` 中 V5 包名改为 V6；并移除 `libwfdservice` 生成 `Android.bp` 里的 `libaudiofoundation` 依赖（该库 vendor variant 仍为 V5，会造成同接口双版本冲突）。
2. **WFD（无线投屏）旧 MIUI 库**：32 位 wfdservice 的依赖链在 A17 上无法全部满足（ROM 的 32 位 wfd 库缺少上游可用变体，且旧库引用了 A17 已改动的符号），改用 ROM 自带的 **64 位 wfdservice64**（不做 `wfdservice64→wfdservice` 重命名）；WFD 预编译库统一加 `allow_undefined_symbols: true` / `check_elf_files: false`。**无线投屏功能可能不可用**。
3. **chromium-webview**：`external/chromium-webview` 仅从 googlesource 归档重建了 root 文件 + `149.0.7827.5/`（trunk_staging/cp3a 使用的版本，含 4 个 ABI 的 webview.apk）+ `prebuilt/METADATA`，git tag `android-17.0.0_r2` 指向该重建提交（非官方 commit id）；仓库里其它旧 WebView 版本目录未包含。
4. **vendor/pixel/themepicker**：GitLab 拉取被限流/长时间超时，改用同分支（uwu-17.0，Android 17）GitHub 镜像 `uwuAOSP/platform_vendor_pixel_themepicker`；其 `products/` 安装规则与 PixelOS 完全相同，部分预置 Pixel 主题/壁纸 APK 版本略旧。
5. **vendor/pixel/gms**：仓库使用 Git LFS，9 个文件（约 1.5GB：Velvet、Gmail、Photos、Maps、GMS apex 等）已 `git lfs pull` 拉取真身。
6. **hardware/xiaomi**：`hardware/xiaomi/packages/RemoteButtons` 依赖 `device/lineage/atv` 命名空间，PixelOS 清单无此仓库；已补克隆 LineageOS `android_device_lineage_atv`（lineage-24.0）到 `device/lineage/atv`。
7. 构建过程：Soong 分析内存占用大，曾 OOM / 拖死 sshd；已加 32GB swap 并设 `SOONG_SISO_RACING=false`、`SOONG_INCREMENTAL_ANALYSIS=false`，最终用 `-j16` 完成。

这些是编译期适配；未对真机做刷机与功能验证。安装请按 `TUTORIAL.md`：解压 fastboot zip，Windows 执行 `flash_all.bat --wipe`（首次/换 ROM 必须 `--wipe`，会执行 `fastboot format userdata`，使 /data f2fs 带 encrypt 特性）。设备需已解锁 bootloader 且在 slot a。

# Xiaomi Pad 5 Pro 12.4 (dagu) — PixelOS 17 QPR2 编译项目

> 基于 [**OldFishKog/dagu-pixelos17**](https://github.com/OldFishKog/dagu-pixelos17) 的 dagu PixelOS 17 QPR2 移植，于 **2026-12-31** 从源码完整编译出的可刷机版本（Android 17 / CP4A.261205.010 / userdebug）。

> 📦 **发布**：[GitHub Release v17.0-20261231](https://github.com/Winmannp/dagu-pixelos17-build/releases/tag/v17.0-20261231) · **源码汇总预览**：[docs/source-summary.html](docs/source-summary.html)

## 下载（123 云盘，无需提取码）

| 文件 | 说明 | 大小（字节） | 下载链接 |
|---|---|---:|---|
| `dagu-pixelos17-fastboot-20261231.zip` | **线刷包（推荐）**：`images/` 11 个分区镜像 + `flash_all.bat/.sh` + `TUTORIAL.md` + `SHA256SUMS` | 6,471,636,980 | https://1818684070.share.123pan.cn/123pan/dcTHjv-eSQ1h |
| `PixelOS-17.0-20261231-UNOFFICIAL-dagu.zip` | A/B 完整 OTA（内含 `payload.bin`） | 2,677,663,356 | https://1818684070.share.123pan.cn/123pan/dcTHjv-fJv4h |
| 整个 `pixelos` 文件夹 | 以上两个包 + 说明/脚本/校验（共 8 个文件） | — | https://1818684070.share.123pan.cn/123pan/dcTHjv-kIg1h |

三个分享均已设为**无提取码**。

### SHA256

```
dagu-pixelos17-fastboot-20261231.zip       7c5b277b182556f3d07bba454c4ccbb60439cb502aea9fa0de6914664c77d8e4
PixelOS-17.0-20261231-UNOFFICIAL-dagu.zip  92fe9f5dda074e60972d280ee8c60fb4fdb31d906dbcc824e8eda0d131eed221
```

线刷包内含的 11 个镜像与 OTA 的完整 SHA256 见 [`SHA256SUMS.txt`](SHA256SUMS.txt)，云端已全部 `sha256sum -c` 通过，下载后也做了 SHA256 校验。

## 这次编译做了什么

- 源码：PixelOS `seventeen-qpr2`（`repo sync`，1238 个项目）+ OldFishKog 的 dagu 设备树 / sm8250-common / 4.19 内核分支。
- 厂商 blob：从官方 **HyperOS 2.0.10.0.ULZCNMX** dagu 线刷包（`dagu_images_OS2.0.10.0.ULZCNMX_20250701.0000.00_14.0_cn_8b79098f43.tgz`，MD5 `8b79098f43ffaf9813285dd3ffdc718f`）提取（`extract-files.py --allow-prohibited-files`）。
- 补丁：应用了仓库的 10 / 11 / 12 / 30 / 31（20/21/22 已内置于设备树）；**未应用**仓库里文档未覆盖的 `32-zram-swap-settings.diff`。
- 编译：`lunch custom_dagu-trunk_staging-userdebug` → `m -j16 bacon` → `Build Succeeded: 2824 steps`、`rc=0`。
- 环境：Ubuntu 22.04，16 核，62GB 内存（构建时加了 32GB swap），云主机完成。
- 产物：线刷包（11 个镜像）+ A/B OTA zip。

### 为在 2026-12-31 的上游源码上编译通过所做的适配

详细说明见 [`BUILD-REPORT-20261231.md`](BUILD-REPORT-20261231.md)，设备树改动见 [`docs/device-tree-changes.diff`](docs/device-tree-changes.diff)。要点：

1. **audio AIDL 版本漂移**：作者补丁里的 `android.media.audio.common.types-V5-cpp` 在今天的 PixelOS 源码中 system 侧已到 V6；已把 `extract-files.py` 3 处替换目标与 `kona.mk` 改为 V6，并移除 `libwfdservice` 生成 `Android.bp` 中的 `libaudiofoundation` 依赖，避免同接口 V5/V6 双版本冲突。
2. **WFD（无线投屏）**：原 32 位 `wfdservice` 的依赖链在 A17 上不完整、旧 MIUI 库又引用了 A17 已改动的符号，因此改用 ROM 自带的 **64 位 `wfdservice64`**（不再重命名为 `wfdservice`），并对 WFD 预编译库加了 `allow_undefined_symbols: true` / `check_elf_files: false`。**无线投屏功能可能不可用。**
3. **chromium-webview**：按 release 配置（trunk_staging/cp3a）只需要 `149.0.7827.5`，故从 googlesource 归档重建了根文件 + `149.0.7827.5/`（4 个 ABI 的 `webview.apk`）+ `prebuilt/METADATA`，git tag `android-17.0.0_r2` 指向重建提交（非官方 commit id）。
4. **vendor/pixel/themepicker**：PixelOS 的 GitLab 仓库拉取被限流/长时间超时，改用同分支（Android 17）GitHub 镜像 `uwuAOSP/platform_vendor_pixel_themepicker`（`uwu-17.0`）。其 `products/` 安装规则与 PixelOS 完全相同，部分预置 Pixel 主题/壁纸 APK 版本略旧。
5. **vendor/pixel/gms**：仓库使用 Git LFS，9 个 LFS 文件（约 1.5GB：Velvet、Gmail、Photos、Maps、GMS apex 等）已 `git lfs pull` 拉取真身。
6. **device/lineage/atv**：`hardware/xiaomi/packages/RemoteButtons` 依赖该 Soong 命名空间，PixelOS 清单未包含；补克隆了 LineageOS `android_device_lineage_atv`（`lineage-24.0`）。
7. **内存**：Soong 分析阶段内存峰值很高（曾 OOM 并拖死 sshd），最终通过 32GB swap + `SOONG_SISO_RACING=false` + `SOONG_INCREMENTAL_ANALYSIS=false` + `-j16` 完成。
8. 提取 blob 时加了 `--allow-prohibited-files`（绕过 SenseTime `st_license.lic` 的提取策略拦截）。

## 刷机

1. 下载并解压 `dagu-pixelos17-fastboot-20261231.zip`，进入 `dagu-pixelos17-fastboot-20261231/`。
2. 设备解锁 bootloader 并进入 bootloader（关机后按住 **音量下 + 电源**）。
3. Windows 运行 `flash_all.bat --wipe`（首次/换 ROM 必须 `--wipe`）；Linux/macOS 运行 `bash flash_all.sh --wipe`。手动命令见 [`docs/TUTORIAL.md`](docs/TUTORIAL.md)。

本次实机刷入记录：`boot_a`、`dtbo_a`、`vendor_boot_a`、`vbmeta_a`、`vbmeta_system_a`、`system_a`、`system_ext_a`、`product_a`、`vendor_a`、`odm_a` 全部 `OKAY`；重启后进入 PixelOS 设置向导/桌面。

两个实测注意点：

- 在**非交互/重定向输出**的环境里，`flash_all.bat` 的 `timeout /t` 会报 `Input redirection is not supported`，导致“等待 fastbootd”循环瞬间跑完而误判失败。此时按 `docs/TUTORIAL.md` 手动执行 `fastboot reboot fastboot`、等待约 10 秒，再逐个 `fastboot flash <partition>_a images/<partition>.img` 即可。
- 若 `userdata` 当前是 `raw`（刷完底包后可能如此），`fastboot format userdata` 会报 `Formatting is not supported for file system with type 'raw'`；本次改为 `fastboot erase userdata` + `fastboot erase metadata` 后重启，首次开机由系统自动完成 f2fs 格式化并正常进入系统（没有出现 `enablefilecrypto_failed` 循环）。

## 已知限制 / 未验证项

- 非官方 ROM，未在真机逐项测试：相机、音频、蓝牙、键盘盖/手写笔、无线投屏、电话/SIM 等。
- 如上所述：WFD 相关旧库改了方案（无线投屏可能不可用）；themepicker vendor 用了 uwu 镜像；chromium-webview 为子集重建。
- 32-zram-swap-settings 补丁未应用。
- 刷机风险自负；请先备份数据。

## 致谢（参考与鸣谢项目）

- **[OldFishKog/dagu-pixelos17](https://github.com/OldFishKog/dagu-pixelos17)** — ⭐ 本项目最重要的参考与基础：dagu 的 PixelOS 17 QPR2 移植、启动修复（NetBpfLoad / BpfHandler / CameraService）、FBE 修复、键盘盖与桌面模式补丁、刷机脚本与教程、local manifest。**没有这个仓库就没有本次编译。**
  - [OldFishKog/android_device_xiaomi_dagu](https://github.com/OldFishKog/android_device_xiaomi_dagu)（`lineage-24.0`）
  - [OldFishKog/android_device_xiaomi_sm8250-common](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common)（`dagu-24.0`）
  - [OldFishKog/android_kernel_xiaomi_sm8250](https://github.com/OldFishKog/android_kernel_xiaomi_sm8250)（`dagu-24.0`）
- **PixelOS** — 系统源码：[PixelOS-AOSP](https://github.com/PixelOS-AOSP)、[PixelOS-External](https://github.com/PixelOS-External)（`seventeen-qpr2` 分支）。
- **LineageOS** — [android_hardware_xiaomi](https://github.com/LineageOS/android_hardware_xiaomi)（lineage-24.0）、[android_device_lineage_atv](https://github.com/LineageOS/android_device_lineage_atv)（lineage-24.0）、android_tools_extract-utils、sm8250 公共设备树上游等。
- **Google AOSP / android.googlesource.com** — `platform/external/chromium-webview` 的 `149.0.7827.5` 子集及众多 AOSP 组件。
- **[uwuAOSP/platform_vendor_pixel_themepicker](https://github.com/uwuAOSP/platform_vendor_pixel_themepicker)**（`uwu-17.0`）— 本次作为 themepicker vendor 的替代来源。
- **小米（Xiaomi）官方 HyperOS 2.0.10.0.ULZCNMX 固件** — vendor blob 提取来源。
- 其他开源工具：Git LFS、LineageOS extract-utils、apktool、patchelf、[p123client](https://github.com/ChenyangGao/p123client)（用于生成 123 云盘分享链接）等。

## 感谢参考项目与文件链接

### 参考项目与具体文件

| 参考项目 | 链接 | 本项目引用的内容 / 文件链接 |
|---|---|---|
| **OldFishKog/dagu-pixelos17**（核心参考） | https://github.com/OldFishKog/dagu-pixelos17 | [local_manifests/dagu.xml](https://github.com/OldFishKog/dagu-pixelos17/blob/main/local_manifests/dagu.xml) · [patches/](https://github.com/OldFishKog/dagu-pixelos17/tree/main/patches) · [TUTORIAL.md](https://github.com/OldFishKog/dagu-pixelos17/blob/main/TUTORIAL.md) · [SUMMARY.md](https://github.com/OldFishKog/dagu-pixelos17/blob/main/SUMMARY.md) · [FBE-DEBUG-NOTES.md](https://github.com/OldFishKog/dagu-pixelos17/blob/main/FBE-DEBUG-NOTES.md) · [scripts/](https://github.com/OldFishKog/dagu-pixelos17/tree/main/scripts) |
| OldFishKog/android_device_xiaomi_dagu | https://github.com/OldFishKog/android_device_xiaomi_dagu （`lineage-24.0`） | [BoardConfig.mk](https://github.com/OldFishKog/android_device_xiaomi_dagu/blob/lineage-24.0/BoardConfig.mk) · [custom_dagu.mk](https://github.com/OldFishKog/android_device_xiaomi_dagu/blob/lineage-24.0/custom_dagu.mk) · [device.mk](https://github.com/OldFishKog/android_device_xiaomi_dagu/blob/lineage-24.0/device.mk) · [extract-files.py](https://github.com/OldFishKog/android_device_xiaomi_dagu/blob/lineage-24.0/extract-files.py) · [proprietary-files.txt](https://github.com/OldFishKog/android_device_xiaomi_dagu/blob/lineage-24.0/proprietary-files.txt) |
| OldFishKog/android_device_xiaomi_sm8250-common | https://github.com/OldFishKog/android_device_xiaomi_sm8250-common （`dagu-24.0`） | [extract-files.py](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common/blob/dagu-24.0/extract-files.py) · [kona.mk](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common/blob/dagu-24.0/kona.mk) · [proprietary-files.txt](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common/blob/dagu-24.0/proprietary-files.txt) · [BoardConfigCommon.mk](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common/blob/dagu-24.0/BoardConfigCommon.mk) · [fstab_AB.qcom](https://github.com/OldFishKog/android_device_xiaomi_sm8250-common/blob/dagu-24.0/rootdir/etc/fstab_AB.qcom) |
| OldFishKog/android_kernel_xiaomi_sm8250 | https://github.com/OldFishKog/android_kernel_xiaomi_sm8250 （`dagu-24.0`） | 4.19.325 内核源码（HEAD `318d096155`） |
| PixelOS-AOSP / PixelOS-External | https://github.com/PixelOS-AOSP · https://github.com/PixelOS-External | [android_manifest](https://github.com/PixelOS-AOSP/android_manifest/tree/seventeen-qpr2)（`seventeen-qpr2`）· [android_vendor_custom](https://github.com/PixelOS-AOSP/android_vendor_custom) · 全部 1238 个仓库见 [源码汇总](docs/source-summary.html) |
| LineageOS | https://github.com/LineageOS | [android_hardware_xiaomi](https://github.com/LineageOS/android_hardware_xiaomi/tree/lineage-24.0) · [android_device_lineage_atv](https://github.com/LineageOS/android_device_lineage_atv/tree/lineage-24.0) · [android_tools_extract-utils](https://github.com/LineageOS/android_tools_extract-utils/tree/lineage-24.0) |
| Google AOSP | https://android.googlesource.com | [platform/external/chromium-webview @ android-17.0.0_r2](https://android.googlesource.com/platform/external/chromium-webview/+/refs/tags/android-17.0.0_r2)（本次使用 `149.0.7827.5` 子集） |
| uwuAOSP/platform_vendor_pixel_themepicker | https://github.com/uwuAOSP/platform_vendor_pixel_themepicker/tree/uwu-17.0 | themepicker vendor 替代来源（`uwu-17.0`） |
| 小米官方 HyperOS 2.0.10.0.ULZCNMX 固件 | https://mirom.ezbox.idv.tw/en/phone/dagu/ | `dagu_images_OS2.0.10.0.ULZCNMX_20250701.0000.00_14.0_cn_8b79098f43.tgz`（MD5 `8b79098f43ffaf9813285dd3ffdc718f`，vendor blobs 来源） |
| p123client | https://github.com/ChenyangGao/p123client | 生成 123 云盘无提取码分享链接 |

### 本仓库文件链接

| 文件 | 说明 |
|---|---|
| [README.md](README.md) | 本文件：下载链接、构建说明、致谢 |
| [BUILD-REPORT-20261231.md](BUILD-REPORT-20261231.md) | 构建报告（流程 / 适配 / 校验值） |
| [SHA256SUMS.txt](SHA256SUMS.txt) | 11 个镜像 + OTA 的 SHA256 |
| [docs/TUTORIAL.md](docs/TUTORIAL.md) | 线刷教程（来自 OldFishKog/dagu-pixelos17） |
| [docs/device-tree-changes.diff](docs/device-tree-changes.diff) | 本次设备树全部改动（43 行） |
| [docs/source-summary.html](docs/source-summary.html) | **可预览源码汇总**（1238 个仓库清单可搜索） |
| [docs/source-summary.json](docs/source-summary.json) | 源码汇总原始数据 |
| [scripts/](scripts) | 云端自动构建脚本 |
| [Release v17.0-20261231](https://github.com/Winmannp/dagu-pixelos17-build/releases/tag/v17.0-20261231) | Release 说明 + 3 个附件（SHA256SUMS / device-tree-changes.diff / BUILD-REPORT） |

### 产物下载（123 云盘，无需提取码）

- 整个文件夹：https://1818684070.share.123pan.cn/123pan/dcTHjv-kIg1h
- 线刷包：https://1818684070.share.123pan.cn/123pan/dcTHjv-eSQ1h
- OTA：https://1818684070.share.123pan.cn/123pan/dcTHjv-fJv4h

## 仓库结构

```
.
├── README.md                      ← 本文件（下载链接 + 说明 + 致谢）
├── BUILD-REPORT-20261231.md       ← 构建报告（流程 / 适配 / 校验值）
├── SHA256SUMS.txt                 ← 11 个镜像 + OTA 的 SHA256
├── docs/
│   ├── TUTORIAL.md                ← 线刷教程（来自 OldFishKog/dagu-pixelos17）
│   └── device-tree-changes.diff   ← 本次对 sm8250-common 设备树的全部改动
└── scripts/
    ├── pipeline.sh / extract_blobs.sh / do_build.sh / package.sh   ← 云端自动构建流水线（参考）
    ├── assemble_final.sh          ← 补齐缺失仓库/重建 git 树的脚本记录
    └── cleanup_orphans.py         ← 清理卡死的 git fetch 进程
```

## 云主机编译源码汇总（可预览）

- [`docs/source-summary.html`](docs/source-summary.html) — 自包含可预览的源码汇总报告：构建信息、目录结构、1238 个仓库清单（可搜索/筛选）、关键仓库与本地改动、补丁与适配、Manifest 信息、设备树 diff、产物链接。
- [`docs/source-summary.json`](docs/source-summary.json) — 汇总原始数据（`repo manifest -r` + 各仓库 HEAD/状态 + 大小统计）。

## 许可与免责声明

- 本仓库仅限于对 **OldFishKog/dagu-pixelos17** 的一次构建记录与适配说明。上游移植、设备树、内核、补丁、教程的版权归 OldFishKog 及各原作者所有；AOSP/PixelOS/LineageOS 等源码版权归其各自作者所有，并遵循各自许可（Apache-2.0 / GPL-2.0 等）。
- 本仓库中的脚本、文档按“现状”提供，不附带任何担保。
- 非官方 ROM，刷机有风险，后果自负。

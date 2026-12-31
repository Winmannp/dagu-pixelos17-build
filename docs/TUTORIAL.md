# 小米平板 5 Pro 12.4（dagu）PixelOS 17 线刷教程

> 适用设备：小米平板 5 Pro 12.4（代号 **dagu**，骁龙 870 / SM8250）
> 系统：PixelOS 17 QPR2（Android 17，CP4A.261205.010，2026Q4）移植版
> 构建：2026-12-29（含「开发者选项 → 启用桌面版体验功能」开关，默认关闭）
> 前提：设备已解锁 bootloader，且当前在 **slot a**

---

## 0. 网盘上传的两个文件

| 文件 | 用途 | 大小 | SHA256 |
|---|---|---|---|
| `PixelOS-17.0-20261228-UNOFFICIAL-dagu.zip` | **OTA 完整包**（A/B OTA，`payload.bin`） | 2.66 GB | `bc1cb776bf58de3cb6ddd5984b2af9f3a3e250a98de8cb94c9e58616bb0edc46` |
| `dagu-pixelos17-fastboot.img` | **线刷包整体镜像**（ISO 格式，内含 10 个分区镜像 + 刷机脚本 + 本教程） | ≈ 4.9 GB | 见 `SHA256SUMS.txt` |

> **日常刷机推荐用 `dagu-pixelos17-fastboot.img`（线刷，已实机验证）**。
> OTA 包是 A/B 完整 OTA，可留给系统更新 / recovery sideload 使用（见第 5 节，**未在本机实测 sideload**）。
> 校验值也放在同目录 `SHA256SUMS.txt`。

### IMG 里有什么

```
dagu-pixelos17-fastboot.img（ISO 镜像）
├── images/
│   ├── boot.img          ← 内核 + ramdisk（含修复后的 fstab）
│   ├── dtbo.img          ← 设备树 overlay
│   ├── vendor_boot.img   ← vendor ramdisk（fstab / recovery / fastbootd）
│   ├── vbmeta.img        ← AVB（关闭 verification，允许自编译镜像）
│   ├── vbmeta_system.img
│   ├── system.img        ← 系统（含启动修复 + 桌面模式开关补丁）
│   ├── system_ext.img    ← 含 Settings（桌面模式开关所在）
│   ├── product.img
│   ├── vendor.img
│   └── odm.img
├── flash_all.sh          ← 一键线刷脚本（Linux / macOS）
├── flash_all.bat         ← 一键线刷脚本（Windows）
├── SHA256SUMS            ← 10 个镜像的校验值
├── README.md             ← 线刷包说明
└── TUTORIAL.md           ← 本教程
```

---

## 1. 前置条件

1. **已解锁 bootloader**（未解锁无法 fastboot 刷机）。
2. 电脑安装 **Android platform-tools**（`adb` / `fastboot` 在 PATH 中）；Windows 另需 **高通/小米 USB 驱动**（或 Google USB Driver）。
3. **数据线**能传数据；平板电量 **> 50%**。
4. **备份数据**：首次安装 / 从别的 ROM 换过来**必须 `--wipe`**（会清空 userdata）。
5. （可选）如果设备还是很旧的固件，建议先刷一次 **HyperOS 2.0.10.0.ULZCNMX 基本包**
   （本 ROM 的 vendor blob 来源；若之前已刷过 LineageOS 24 移植版或本 ROM，则**不需要**这一步）。
6. 设备当前在 **slot a**（脚本会自动 `fastboot --set-active=a` 清除 unbootable 标记）。

> ⚠️ 本 ROM 的 FBE（文件级加密）依赖 `/data` 的 f2fs 带 **`encrypt` 特性**。
> 若不做 `--wipe`，旧 `/data` 格式化可能缺该特性 → 开机 `enablefilecrypto_failed` 循环重启。
> 换 ROM / 首次安装请务必加 `--wipe`。

---

## 2. 打开 IMG（解出线刷包）

`dagu-pixelos17-fastboot.img` 是 **ISO 格式的磁盘镜像**，用它自带的文件即可线刷。

**Windows 10/11**
- 把文件后缀从 `.img` 改成 `.iso` → 双击挂载（或 右键 → 装载）；**或者**
- 用 **7-Zip** 右键 → 打开压缩包 → 把里面的文件解压出来；**或者**
- PowerShell：`Mount-DiskImage -ImagePath .\dagu-pixelos17-fastboot.img`

**Linux**
```bash
sudo mount -o loop -t iso9660 dagu-pixelos17-fastboot.img /mnt/dagu
```

**macOS**
```bash
hdiutil attach dagu-pixelos17-fastboot.img     # 若不行，先改后缀为 .iso 再双击
```

> 把里面的 `images/`、`flash_all.sh`、`flash_all.bat` 等**复制到硬盘目录**（例如 `D:\dagu-pixelos17-fastboot\`）再运行脚本，
> 不要直接在只读挂载的镜像里运行。

---

## 3. 一键线刷（推荐）

### Windows

```bat
cd /d D:\dagu-pixelos17-fastboot
flash_all.bat --wipe       :: 首次安装 / 换 ROM（清空数据）
:: 或
flash_all.bat              :: 升级（保留数据）
```

### Linux / macOS

```bash
cd dagu-pixelos17-fastboot
sha256sum -c SHA256SUMS          # 校验 10 个镜像（可选，推荐）
bash flash_all.sh --wipe         # 首次安装 / 换 ROM（清空数据）
# bash flash_all.sh              # 升级（保留数据）
```

### 脚本自动流程（约 3 分钟）

1. 检测到系统内设备 → 自动 `adb reboot bootloader`（也可先手动关机，按住 **音量下 + 电源** 进 bootloader）
2. `fastboot --set-active=a`（清 slot-unbootable）
3. 刷 bootloader 分区：`boot_a` / `dtbo_a` / `vendor_boot_a` / `vbmeta_a` / `vbmeta_system_a`
4. `fastboot reboot fastboot` 进入 **fastbootd**
5. 刷逻辑分区：`system_a` / `system_ext_a` / `product_a` / `vendor_a` / `odm_a`
6. 若 `--wipe`：`fastboot format userdata`（重新格式化 /data，带 f2fs `encrypt` 特性）
7. `fastboot reboot` 自动重启

> 刷完首次开机约 **40–90 秒**（开机动画 → PixelOS 设置向导）。

---

## 4. 手动线刷（脚本失败 / 想自己敲）

```bash
adb reboot bootloader

fastboot --set-active=a
fastboot flash boot_a          images/boot.img
fastboot flash dtbo_a          images/dtbo.img
fastboot flash vendor_boot_a   images/vendor_boot.img
fastboot flash vbmeta_a        images/vbmeta.img
fastboot flash vbmeta_system_a images/vbmeta_system.img

fastboot reboot fastboot        # 进入 fastbootd
fastboot flash system_a        images/system.img
fastboot flash system_ext_a    images/system_ext.img
fastboot flash product_a       images/product.img
fastboot flash vendor_a        images/vendor.img
fastboot flash odm_a           images/odm.img

# 仅首次安装 / 换 ROM 需要（清空数据）：
fastboot format userdata

fastboot reboot
```

> 查看设备：`fastboot devices`（第二列 `fastboot`=bootloader，`fastbootd`=用户空间）。
> 在 fastbootd 下**不要用 `fastboot getvar`**（可能卡住）；本包脚本不依赖它。

---

## 5. OTA 包（可选，未在本机实测）

`PixelOS-17.0-20261228-UNOFFICIAL-dagu.zip` 是 **A/B 完整 OTA**（内含 `payload.bin`）：

```bash
adb reboot recovery
adb sideload PixelOS-17.0-20261228-UNOFFICIAL-dagu.zip
```

- ⚠️ 本机只实测了**线刷**路径；`adb sideload` 未验证，刷机请优先用第 3 节线刷。
- OTA 包保留用于系统更新 / recovery 场景，也可作为线刷的备用下载源。

---

## 6. 刷完之后

- 首次开机：PixelOS 设置向导 → 主屏（普通平板全屏界面）。
- **桌面模式（自由窗口）开关**（默认关闭）：
  **设置 → 系统 → 开发者选项 → 窗口管理 → 「启用桌面版体验功能」**
  - 勾选 → 按提示**重启** → 桌面模式（自由窗口 + 桌面壁纸 + 任务栏）
  - 取消勾选 → 重启 → 回到普通全屏平板界面
  - adb 等价：`settings put global override_desktop_experience_features 1`（开）/ `0`（关）+ `adb reboot`
- 确认开机成功：`adb shell getprop sys.boot_completed` 返回 `1`
- 已知限制：电话/SIM 可能不可用（RIL 限制）；相机/音频/蓝牙/键盘盖未逐项测试；testkey 签名。

---

## 7. 常见问题（FAQ）

| 现象 | 原因 / 解决 |
|---|---|
| 开机卡动画 / 反复自动进 recovery（`enablefilecrypto_failed`） | `/data` 未用带 `encrypt` 特性格式化 → 重新执行 `fastboot format userdata` 后重刷（或重新 `flash_all.sh --wipe`） |
| 开机直接进 fastboot | slot 被标 unbootable → `fastboot --set-active=a` 后重启 |
| `fastboot devices` 没设备 | 换线/换 USB 口；Windows 装驱动；确认平板在 bootloader（音量下+电源） |
| `adb devices` 显示 `unauthorized` | 平板上点“允许 USB 调试”；开发者选项里撤销授权后重连 |
| `fastboot reboot fastboot` 没反应 / 进不去 fastbootd | 在系统里 `adb reboot fastboot`；检查 vendor_boot 是否刷入、platform-tools 是否最新 |
| `fastboot flash` 报 `Invalid sparse file format at header magic` | 正常提示（非 sparse 镜像），继续刷即可 |
| 脚本报 `fastboot` 找不到 | 安装 Android platform-tools 并加入 PATH |
| 启动后无信号/不能打电话 | 已知限制：QPR2 不再支持旧 vendor radio HAL（`IRadio <1.4`），电话/SIM 可能不可用 |
| 刷机中途断电/失败 | 设备一般仍可进 fastboot：重新运行 `flash_all.sh`（首次请加 `--wipe`）即可重刷救回 |
| 想彻底重置 | `flash_all.sh --wipe` 或手动 `fastboot format userdata` |

---

## 8. 校验

```bash
# 镜像校验（在线刷包目录里）
sha256sum -c SHA256SUMS

# OTA / IMG 校验（网盘下载后与 SHA256SUMS.txt 对照）
sha256sum PixelOS-17.0-20261228-UNOFFICIAL-dagu.zip
sha256sum dagu-pixelos17-fastboot.img
```

- 10 个分区镜像逐个校验：`SHA256SUMS`（在线刷包里）
- OTA 与 IMG 整体校验：`SHA256SUMS.txt`（与下载文件放一起）

---

*本教程随构建 2026-12-29 生成；线刷包 `flash_all.sh` 已在该设备上实机跑通（无 `--wipe` 保留数据，`boot_completed=1`），桌面模式开关已在 UI 上验证开/关。*

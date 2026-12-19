<div align="center">

# CMIOT-AX18 / 兆能 M2 (ZN-M2) NSS OpenWrt 云编译固件 / Cloud Build

**基于 `LiBwrt/openwrt-6.x`（`25.12-nss` 分支 · Linux `6.12`）的和目 CMIOT-AX18 / 兆能 M2（`ZN-M2` / `zn_m2`）自动化云编译固件**

[中文说明](#中文说明) | [English](#english)

</div>

---

<a id="中文说明"></a>

## 中文说明

本仓库目前仅使用单一代码分支 `main`，通过 GitHub Actions 构建矩阵自动发布 **4 个固件变体**（均预装 **ZeroTier**，使用 `1024K` `xz` SquashFS 压缩）。

> **适用机型（固件通用）**：**中国移动和目 `CMIOT-AX18`**（老款光滑外壳、4 指示灯、高通 IPQ60xx 方案）与 **兆能 `ZN-M2`（兆能 M2）** 硬件方案一致，**固件与 U-Boot 通用**（刷机与 `0:CDT` 内存时序请按自己实际硬件核对）。**⚠️ 新款和目 AX18 已更换其他 CPU 方案，切勿刷入本固件！**

### 一、固件变体与适用环境

| 变体 (`VARIANT`) | 代理内核 | OpenList | UPX 5.3.1 压缩 | 最新 `factory.ubi` / `sysupgrade.bin` | 内存要求与建议 |
| --- | --- | :---: | :---: | :---: | --- |
| **`nikki-openlist`** | `luci-app-nikki` (`mihomo-meta`) + `yq` | ✅ `v4.2.10` | ✅ 已压缩 | `75.8 MB` / `73.0 MB` | **必须 / 强烈建议 1GB 内存硬改**（见下方实测说明） |
| **`momo-openlist`** | `luci-app-momo` (`sing-box` 完整版) | ✅ `v4.2.10` | ✅ 已压缩 | `69.0 MB` / `66.5 MB` | **必须 / 强烈建议 1GB 内存硬改** |
| **`nikki`** | `luci-app-nikki` (`mihomo-meta`) + `yq` | ❌ 无 | ❌ 原生 ELF | `40.9 MB` / `39.2 MB` | **建议 ≥512MB 内存**（含完整 Wi-Fi 6 `ath11k`，原厂 256MB 不推荐） |
| **`momo`** | `luci-app-momo` (`sing-box` 完整版) | ❌ 无 | ❌ 原生 ELF | `33.4 MB` / `31.9 MB` | **建议 ≥512MB 内存**；轻量最稳、剩余 `/overlay` 最大 |

> **历史 Release 说明**：早期 `26.12.17-16.08.42` / `16.09.01`（标题含 `NSS + OpenList`）为未启用 UPX 的旧构建，体积偏大（`86.6 MB` / `78.8 MB`），已贴近闪存上限；**请优先下载最新 `19.14.x` 系列 Release**（`nikki-openlist` `26.12.17-19.14.50` 等）。  
> **关于 UPX 兜底**：如真机上 UPX 二进制出现段错误或无法启动，请改刷不带 UPX 的 `nikki` 或 `momo` 变体。

---

### 二、关键硬件与刷机注意事项（必读！）

#### 1. 为什么 `nikki-openlist` / `momo-openlist` 需要 1GB 内存？
UPX 压缩虽然把文件体积压进了 128 MiB 闪存，但**运行时会把完整 Go 程序解压到内存匿名映射 `/memfd:upx`（`Shmem`）**。  
以下为 **`cmiot_ax18`（1GB 硬改）实机运行 `nikki-openlist`（`26.12.17-19.14.50`）实测数据**：

- `openlist`（文件 `35.5 MB`）：解压占 **`~148.8 MiB` `Shmem`** + 堆内存 `~24.5 MiB` ≈ **`~173 MiB`**
- `mihomo`（文件 `12.7 MB`）：解压占 **`~47.6 MiB` `Shmem`** + Go 堆内存（默认加载 `GeoSite.dat` 时 `~173 MiB`；按下方瘦身后可降至 **`~38 MiB`**）
- `ath11k` + `qca-nss-drv` / `ecm` 内核不可回收 slab 与系统进程：≈ **`~150–195 MiB`**
- **结论**：双开 `openlist` + 代理内核时，256MB 内存必 OOM，512MB 内存也极易触顶/OOM；**请确保已硬改 1GB 内存并刷入对应 1G 时序的 `0:CDT`**。原厂内存请选用不含 OpenList 的 **`nikki`** 或 **`momo`** 变体。

#### 2. 需要改大分区吗？
- **如已刷过社区大分区表（`ax18-mibib.bin` / `rootfs` ≈ `96.5 MiB`）**：**不需要再次改分区**。4 个变体（含最大的 `nikki-openlist` `75.8 MB`）均直接适配该 128 MiB SPI-NAND 大分区布局（UBI `ubi0` 实测可用 `93.4 MiB`，其中 `kernel` `5.4 MiB`、`rootfs` `67.6 MiB`、`rootfs_data` `17.4 MiB`）。
- **如仍是原厂分区表**：请先刷入适配 AX18 / 兆能 M2 的 **`0:MIBIB` 大分区表（如 `ax18-mibib.bin`）** 与不死 U-Boot，再刷入本仓库固件（特别是 `*-openlist` 变体，原厂双分区放不下）。
- 实测 `nikki-openlist` 刷入后 **`/overlay` 总计 `14.2 MiB`、可用约 `13.4 MiB`**——**空间非常紧张，务必遵循下方「小闪存防爆」建议**。

#### 3. 需要刷 U-Boot 吗？
- **强烈建议刷入不死 U-Boot**（如 [`chenxin527/uboot-qsdk12.5-build`](https://github.com/chenxin527/uboot-qsdk12.5-build) 最新发布同时提供 `uboot-ipq60xx-cmiot_ax18-*.bin` 与 `uboot-ipq60xx-zn_m2-*.bin`；基于 [`1980490718/u-boot-2016`](https://github.com/1980490718/u-boot-2016)）。
  - **网口提示**：进 U-Boot 恢复界面（`192.168.1.1`）时，请避开靠近复位键的网口（通常是 WAN），插其他 LAN 口访问。
  - **上传坑提示（实测）**：部分老版 U-Boot Web UI 限制**最大并发连接数为 2**，浏览器上传大型 `.ubi`（如 `75.8 MB`）时可能因多连接失败；如遇上传中断，请改用单连接命令行/Shell（如 `curl` 单线程）直接向 U-Boot 推送 `.ubi` 文件，或换用新版 U-Boot。
- **硬改 512MB / 1GB 内存的机器**：必须先刷入对应容量与颗粒的 **`0:CDT` 内存时序**（可至恩山论坛检索“和目 AX18 / 兆能 M2 1G CDT”与 `ax18-mibib.bin`，按自身内存颗粒核对；如扩容后随机重启，优先排查内存颗粒与 `CDT`）。
- **备份与安全警告**：刷机前请自行备份 **`0:art`（唯一无线校准与 MAC）** 与 `0:appsblenv`，**切勿刷入他人的 `0:art` 或将其上传至公开仓库**。

#### 4. 本机已验证的大分区参考（`cat /proc/mtd`）
刷机前可执行 `cat /proc/mtd` 核对关键分区（以下为 `cmiot_ax18` 实测可用布局）：
```text
mtd1:  00100000 00020000 "0:mibib"      # 分区表（1 MiB）
mtd10: 00080000 00020000 "0:cdt"        # 内存时序配置（512 KiB）
mtd13: 00180000 00020000 "0:appsbl"     # U-Boot（1.5 MiB）
mtd15: 00080000 00020000 "0:art"        # 无线校准数据，仅限本机备份！
mtd16: 06080000 00020000 "rootfs"       # 96.5 MiB（UBI 实测可用 93.4 MiB）
```

#### 5. 刷机包选择
- 从 **4.4.60 老内核** 或其他分支首次刷入本 **6.12 / `25.12-nss`** 固件：**在 U-Boot Web UI（`192.168.1.1`）刷入 `*-squashfs-factory.ubi`，切勿保留旧配置**；
- 后续同属 **`25.12-nss`** 系列之间的升级：使用 **`*-squashfs-sysupgrade.bin`**。

---

### 三、默认参数与预装组件

- **默认后台 IP**：`192.168.10.1`（主题 `luci-theme-argon`，`root` 初始无密码）
- **默认 Wi-Fi**：SSID `1900`（无密码、国家码 `CN`、默认开启，`ath11k` + `wpad-openssl`）
- **核心架构**：
  - 高通 **IPQ6018** + **NSS 硬件加速**（`qca-nss-drv`、`qca-nss-ecm`、`qca-nss-pppoe`）+ **`kmod-tcp-bbr`**
  - 防火墙：**`firewall4` (`nftables`)** + IPv6 原生支持（**禁止使用 `iptables` / `fw3` 语法**）
  - 包管理器：**`apk`**（OpenWrt `25.12-SNAPSHOT`，**不是 `opkg`**！请用 `apk info` / `apk update && apk add`）
- **预装软件**：`luci-app-zerotier` + `zerotier`、WireGuard（`luci-proto-wireguard` + `kmod-wireguard` + `wireguard-tools`）、`luci-app-ddns`（Cloudflare / Aliyun / DNSPod）、`luci-app-wol`（`etherwake`）、`luci-app-vlmcsd`（KMS）、`luci-app-arpbind`、`luci-app-cpufreq`、`luci-app-ttyd`、`iputils-ping`、`tcping`、`curl`、`iperf3`、`bind-dig`、`mtr-nojson`、`ethtool`、`ip-full`、`tcpdump-mini`、`htop`。

---

### 四、真机实测与刷机后避坑建议

1. **首启必做安全加固**
   - 立即修改 `root` 登录密码；
   - 将 Wi-Fi 加密改为 **`sae-mixed`（WPA2/WPA3 混合）** 并设置密码，按周围信道干扰情况手动调整 2.4G（推荐 `HE20`）/ 5G（推荐 `HE80`）信道。
2. **小闪存防爆（`nikki-openlist` 必看！）**
   - **Nikki 没有内置“小闪存模式”**，默认把 `GeoSite.dat`、`.mrs` 规则集、`ui` 面板、`cache.db` 全写入 `/etc/nikki/run`（闪存），首次启动会直接撑爆 `13.4 MiB` 的 `/overlay`！
   - **推荐做法**：将 `/etc/nikki/run` **软链到 `/tmp/nikki_run`**（内存盘），并在 `/etc/nikki/scripts/include.sh` 的 `prepare_files()`（及 `/etc/rc.local`）中开机自动 `mkdir -p /tmp/nikki_run/providers/rule /tmp/nikki_run/providers/proxy`；订阅和配置仍留在 `/etc/nikki/` 持久化，重启不丢。
   - **OpenList**：默认 `temp_dir='/tmp/openlist'` 和日志 `/var/log/openlist.log` 已在内存（`/tmp`），但数据库 `/etc/openlist/data.db` 必须在闪存；**切勿开启 Bleve 全文搜索索引**（或提前将 `/etc/openlist/bleve` 软链到 `/tmp/openlist/bleve`）。
3. **Mihomo / Nikki 内存瘦身**
   - 将 DNS 配置（`fake-ip-filter` / `nameserver-policy`）中的 `geosite:` 替换为复用已加载 `.mrs` 规则的 `rule-set:`（避免重复加载 `GeoSite.dat` 的 11 万条 CN 域名），并在 `nikki.procd` 设置 `env_go_mem_limit='128MiB'`：实测 `mihomo` RSS 从 `211.7 MiB` 降至 **`75.0 MiB`**，冷启校验从 `9.5s` 缩至 **`< 1s`**。
4. **NSS 加速与防火墙避坑**
   - **不要开启 `fw4` 通用 `flow_offloading` 或安装 Turbo ACC**！本固件已由高通 `qca-nss-ecm` 接管硬件加速，混开会导致断流或透明代理失效。
   - **不要混用过时的 `wan6` 绑物理口 `wan` 配置**：PPPoE 拨号时建议 `wan` 设 `ipv6='1'`、`wan6` 设 `device='@wan'`，避免与动态生成的 `wan_6` 冲突。
5. **其他已知无害细节**
   - **`luci-app-wol`**：页面显示 `Install WAKEONLAN` 按钮属正常提示，固件已预装功能更全的 `etherwake`，**无需点击安装**（避免 Perl 占用闪存）。
   - **TCP BBR**：`/etc/sysctl.d/99-bbr.conf` 已启用 `bbr`，因镜像未预装 `sch_fq.ko`，实际队列调度为 `fq_codel`（正常可用）。
   - **无线发射功率**：CMIOT-AX18 `ath11k` 硬件 BDF 实测封顶 **`25 dBm`**。
   - **UPX 真机冒烟状态**：`nikki-openlist (26.12.17-19.14.50)` 上的 `mihomo v1.19.35`、`yq v4.54.1`、`openlist v4.2.10` 均已在 IPQ6018 真机实测启动通过（`RC=0`）。

---

### 五、仓库结构与云编译

- `.github/workflows/build-cmiot-ax18-nss.yml`：4 变体并行构建与自动发布 Release（支持 `workflow_dispatch` 单变体选择与 `TEST` 干跑）。
- `Config/`：基础配置 `CMIOT-AX18-NSS-BASE.txt`、代理变体 `PROXY-{nikki,momo}.txt`、OpenList 开关 `OPENLIST-{yes,no}.txt`。
- `Scripts/`：`Packages.sh`、`Handles.sh`、`Settings.sh`、`PackRootfs.sh`（UPX 5.3.1 打包 + QEMU 冒烟校验 + 失败自动回退）。

---

<a id="english"></a>

## English

Automated cloud build of **ImmortalWrt** (`LiBwrt/openwrt-6.x`, branch `25.12-nss`, Linux `6.12`) for **CMIOT-AX18 (和目 AX18)** and **ZN-M2 (兆能 M2, `zn_m2`)** (`qualcommax/ipq60xx`).

> **Compatible Hardware**: The legacy **CMIOT-AX18** (smooth shell, 4 LEDs, Qualcomm IPQ60xx) and **ZN-M2 (兆能 M2)** share the same hardware platform and firmware/U-Boot. **⚠️ Do NOT flash on the newer CMIOT-AX18 revision using a different SoC.**

This repository uses a single branch (`main`) and builds **4 firmware variants** via GitHub Actions matrix. All variants come with **ZeroTier** pre-installed and `1024K` `xz` SquashFS compression.

### 1. Firmware Variants

| Variant | Proxy Core | OpenList | UPX 5.3.1 | Latest `factory.ubi` / `sysupgrade.bin` | RAM Recommendation |
| --- | --- | :---: | :---: | :---: | --- |
| **`nikki-openlist`** | `luci-app-nikki` (`mihomo-meta`) + `yq` | ✅ `v4.2.10` | ✅ Packed | `75.8 MB` / `73.0 MB` | **1 GB RAM hardware mod required/strongly recommended** |
| **`momo-openlist`** | `luci-app-momo` (`sing-box` full) | ✅ `v4.2.10` | ✅ Packed | `69.0 MB` / `66.5 MB` | **1 GB RAM hardware mod required/strongly recommended** |
| **`nikki`** | `luci-app-nikki` (`mihomo-meta`) + `yq` | ❌ No | ❌ Native ELF | `40.9 MB` / `39.2 MB` | **≥512 MB RAM recommended** (full `ath11k` Wi-Fi 6; stock 256 MB not recommended) |
| **`momo`** | `luci-app-momo` (`sing-box` full) | ❌ No | ❌ Native ELF | `33.4 MB` / `31.9 MB` | **≥512 MB RAM recommended**; lightest variant with largest free `/overlay` |

> **Legacy Releases**: Older builds tagged `26.12.17-16.08.42` / `16.09.01` (`NSS + OpenList`) were built without UPX (`86.6 MB` / `78.8 MB`) and sit very close to the flash ceiling. **Prefer the latest `19.14.x` releases** (e.g. `nikki-openlist` `26.12.17-19.14.50`).  
> **UPX Fallback**: If any UPX-packed binary fails or segfaults on real hardware, flash the unpacked `nikki` or `momo` variant instead.

---

### 2. Hardware, Partition & U-Boot Notes (Read Before Flashing)

#### 1. Why `*-openlist` Variants Need 1 GB RAM
Although UPX shrinks the binary on flash, **it decompresses the entire Go executable into anonymous `/memfd:upx` (`Shmem`) at runtime**.  
Measured on a real **`cmiot_ax18` (1 GB RAM mod) running `nikki-openlist` (`26.12.17-19.14.50`)**:

- `openlist` (`35.5 MB` on flash): **`~148.8 MiB` `Shmem`** decompressed + `~24.5 MiB` heap ≈ **`~173 MiB`**
- `mihomo` (`12.7 MB` on flash): **`~47.6 MiB` `Shmem`** decompressed + Go heap (`~173 MiB` with `GeoSite.dat`, reducible to **`~38 MiB`** with the tuning below)
- `ath11k` + `qca-nss-drv`/`ecm` unreclaimable slab & system daemons: ≈ **`~150–195 MiB`**
- **Takeaway**: Running `openlist` + proxy together will OOM on 256 MB and is unsafe on 512 MB. **Use a 1 GB RAM mod with a matching 1 GB `0:CDT` timing table** for `*-openlist`, or pick the unpacked `nikki` / `momo` variants on stock RAM.

#### 2. Do You Need to Repartition Flash?
- **Already on the community large partition table (`ax18-mibib.bin`, `rootfs` ≈ `96.5 MiB`)?** **No further change needed.** All 4 variants (including `nikki-openlist` at `75.8 MB`) fit directly (`ubi0` usable ≈ `93.4 MiB`: `kernel` `5.4 MiB`, `rootfs` `67.6 MiB`, `rootfs_data` `17.4 MiB`).
- **Still on the stock partition table?** Flash a large-partition **`0:MIBIB` table (e.g. `ax18-mibib.bin`)** and recovery U-Boot first—especially for `*-openlist` images, which will not fit in the stock dual-partition layout.
- On `nikki-openlist`, `/overlay` reports `14.2 MiB` total (**`~13.4 MiB` free**), so keep runtime caches in `/tmp` RAM (see tips below).

#### 3. Do You Need a Custom U-Boot?
- **Strongly recommended.** Use the actively maintained [`chenxin527/uboot-qsdk12.5-build`](https://github.com/chenxin527/uboot-qsdk12.5-build) (latest release ships both `uboot-ipq60xx-cmiot_ax18-*.bin` and `uboot-ipq60xx-zn_m2-*.bin`, derived from [`1980490718/u-boot-2016`](https://github.com/1980490718/u-boot-2016)).
  - **Port note**: Avoid the Ethernet port next to the Reset button (usually WAN) when accessing the U-Boot Web UI (`192.168.1.1`).
  - **Upload quirk (verified)**: Some older U-Boot builds cap **concurrent connections at 2**, which can cause browser uploads of large `.ubi` files (`~75.8 MB`) to fail. If that happens, upload via a single-connection CLI/shell request (e.g. `curl`) or update to a newer U-Boot.
- **512 MB / 1 GB RAM mod users**: Flash a **`0:CDT`** matching your DRAM size and chip timings (source `ax18-mibib.bin` and `1G CDT` from the community matching your exact RAM chip; random reboots after modding usually point to `CDT`/RAM mismatch).
- **Backup warning**: Back up your own **`0:art` (unique Wi-Fi calibration & MACs)** and `0:appsblenv` before flashing. **Never publish or flash another device's `0:art`.**

#### 4. Verified Large-Partition Reference (`cat /proc/mtd`)
Run `cat /proc/mtd` to confirm your layout matches before flashing:
```text
mtd1:  00100000 00020000 "0:mibib"      # Partition table (1 MiB)
mtd10: 00080000 00020000 "0:cdt"        # RAM timings (512 KiB)
mtd13: 00180000 00020000 "0:appsbl"     # U-Boot (1.5 MiB)
mtd15: 00080000 00020000 "0:art"        # Radio calibration — keep private!
mtd16: 06080000 00020000 "rootfs"       # 96.5 MiB (93.4 MiB usable UBI)
```

#### 5. Which Image to Flash
- Upgrading from **kernel `4.4.60`** or another firmware branch: flash **`*-squashfs-factory.ubi`** via U-Boot Web UI (`192.168.1.1`) **without keeping old settings**.
- Upgrading between **`25.12-nss`** builds: use **`*-squashfs-sysupgrade.bin`**.

---

### 3. Defaults & Key Features

- **SoC & Acceleration**: Qualcomm IPQ6018 (`cmiot_ax18`) with NSS offloading (`qca-nss-drv`, `qca-nss-ecm`, `qca-nss-pppoe`) + `kmod-tcp-bbr`
- **Wi-Fi 6**: `ath11k` + `ath11k-firmware-ipq6018` + `ipq-wifi-cmiot_ax18` + `wpad-openssl`
- **Defaults**:
  - LAN IP: `192.168.10.1` (`root` password empty by default; theme: `luci-theme-argon`)
  - Wi-Fi SSID: `1900` (Open / no password, country `CN`, enabled by default)
  - Firewall: `firewall4` (`nftables`) + IPv6 enabled (**do not use legacy `iptables` / `fw3`**)
  - Package Manager: **`apk`** (OpenWrt `25.12-SNAPSHOT`, **not `opkg`**)
  - SquashFS Block Size: `1024 KiB` (`xz`)
- **Pre-installed Packages**:
  - `luci-app-zerotier` + `zerotier`
  - `luci-proto-wireguard` + `wireguard-tools` + `kmod-wireguard`
  - `luci-app-ddns` + Cloudflare / Aliyun / DNSPod scripts
  - `luci-app-wol` (`etherwake`), `luci-app-vlmcsd` (KMS), `luci-app-arpbind`, `luci-app-cpufreq`, `luci-app-ttyd`
  - Diagnostics: `iputils-ping`, `tcping`, `curl`, `iperf3`, `bind-dig`, `mtr-nojson`, `ethtool`, `ip-full`, `tcpdump-mini`, `htop`

---

### 4. Real-Hardware Verification & Post-Flash Tips

1. **First-Boot Security**: Set a `root` password and change Wi-Fi encryption from `none` to **`sae-mixed` (WPA2/WPA3)** immediately.
2. **Prevent `/overlay` Exhaustion on `nikki-openlist`**:
   - Nikki has **no built-in "Small Flash Mode"** and writes `GeoSite.dat`, `.mrs` rule sets, dashboard UI, and `cache.db` into `/etc/nikki/run` (flash), which quickly fills the `~13.4 MiB` `/overlay`.
   - **Recommended**: Symlink **`/etc/nikki/run -> /tmp/nikki_run`** (RAM `tmpfs`) and add `mkdir -p /tmp/nikki_run/providers/rule /tmp/nikki_run/providers/proxy` to `prepare_files()` in `/etc/nikki/scripts/include.sh` (and `/etc/rc.local`). Subscriptions and profiles in `/etc/nikki/` remain persistent across reboots.
   - **OpenList**: `temp_dir='/tmp/openlist'` and `/var/log/openlist.log` already use RAM, while `/etc/openlist/data.db` stays on flash. **Avoid enabling Bleve full-text indexing on flash** (symlink `/etc/openlist/bleve` to `/tmp/openlist/bleve` if needed).
3. **Mihomo / Nikki Memory Tuning**:
   - Replace `geosite:` entries in `dns.fake-ip-filter` / `dns.nameserver-policy` with `rule-set:` reusing your `.mrs` providers (eliminates duplicate `GeoSite.dat` loading) and set `nikki.procd.env_go_mem_limit='128MiB'`. Measured result: `mihomo` RSS dropped from `211.7 MiB` to **`75.0 MiB`** and config validation sped up ~10× (`9.5s` → **`< 1s`**).
4. **NSS Acceleration Compatibility**:
   - Keep `fw4` generic **`flow_offloading='0'`** and **do not install Turbo ACC**; Qualcomm `qca-nss-ecm` already handles hardware offloading. Mixing both causes drops or bypasses transparent proxy rules.
   - For PPPoE IPv6, set `wan.ipv6='1'` and `wan6.device='@wan'` to avoid spawning a duplicate dynamic `wan_6` interface.
5. **Minor Verified Notes**:
   - **`luci-app-wol`**: Ignore the `Install WAKEONLAN` button—`etherwake` is already pre-installed and supports interface/broadcast/password options (unlike `wakeonlan`, which also pulls in Perl).
   - **BBR qdisc**: `bbr` is enabled via `/etc/sysctl.d/99-bbr.conf`; `sch_fq.ko` is not bundled, so the kernel runs `fq_codel` (works cleanly).
   - **Wi-Fi TX Power**: Hardware BDF on CMIOT-AX18 caps `ath11k` TX power at **`25 dBm`**.
   - **UPX Smoke Test**: `mihomo v1.19.35`, `yq v4.54.1`, and `openlist v4.2.10` in `nikki-openlist (26.12.17-19.14.50)` all passed on real IPQ6018 hardware (`RC=0`).

---

### 5. Repository Layout

- `.github/workflows/build-cmiot-ax18-nss.yml`: 4-variant matrix build & GitHub Release workflow (`workflow_dispatch` supports building a single variant or `TEST` dry-run).
- `Config/`: `CMIOT-AX18-NSS-BASE.txt`, `PROXY-{nikki,momo}.txt`, `OPENLIST-{yes,no}.txt`.
- `Scripts/`: `Packages.sh`, `Handles.sh`, `Settings.sh`, `PackRootfs.sh` (UPX 5.3.1 packing + QEMU smoke test + auto-fallback).

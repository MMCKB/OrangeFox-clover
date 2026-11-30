# OrangeFox R12 for Xiaomi Mi Pad 4 / 4 Plus (clover)

基于 pix106 的 TWRP 12.1 设备树（`twrp-12.1-4.19-dynamic`）+ 4.19 预编译内核 + OrangeFox `fox_12.1`，
目标是支持 retrofit 动态分区、能解密/刷入 Android 17（lineage-24.0-clover）ROM。

---

## 当前状态：**尚未编译**

不是不想编，是这台机器在当前沙箱里有三个硬阻塞，任何一个都足以让构建失败。
下面把证据和解决办法写清楚，你选一条路就能继续。

### 阻塞 1：不走代理时，GitHub / GitLab 连不上

实测（已清空 `http_proxy/https_proxy`）：

| 目标 | 结果 |
|---|---|
| `github.com:443` | TCP 连接超时（DNS 解析到 20.6.7.17，连不上） |
| `gitlab.com` | 同上 |
| `mirrors.tuna.tsinghua.edu.cn` | 正常 |
| `gitee.com` / `baidu.com` | 正常 |
| `raw.githubusercontent.com` / `api.github.com` / `codeload.github.com` | **正常**（只能取静态文件，不能 `git clone`） |

`repo sync` 需要 `git clone` 走 `github.com`（TWRP minimal manifest 及上百个子项目）和 `gitlab.com`
（OrangeFox 的 recovery / vendor / sync）。这两条路现在都不通，而 `fox_12.1` 全套源码约 **45GB**，
没法靠 raw/codeload 一个个下 tar 包拼出来。

你机器上的代理是 `127.0.0.1:37389`，你明确说不能用，所以我没有碰它。

### 阻塞 2：机械2 是 NTFS 机械盘，当前没有 root / fuse 可以做 ext4

- `/dev/sda3` 挂载为 `ntfs3`，449GB 可用（够）。
- 沙箱里 `sudo` 被 `no_new_privs` 挡住；`/dev/fuse` 不存在，`fuse2fs` 也用不了。
- NTFS 虽然能 chmod 755、能建符号链接，但 AOSP 官方只支持 Linux 原生文件系统；NTFS 的权限/大小写/
  硬链接行为不可靠，加上这是机械盘（`rotational=1`），直接在上面 `repo sync` + 编译，
  大概率是“能跑但极慢 + 各种诡异错误”。

**结论：源码和 out 强烈建议放 ext4。** 数据仍然可以全部放在机械2——用 ext4 镜像文件（见下文方案 A）。

### 阻塞 3：系统太新，AOSP 12.1 的工具链不匹配

- Ubuntu 26.10，Python 3.13，GCC 15。
- AOSP/TWRP 12.1 的官方推荐环境是 Ubuntu 22.04 + Python 3.10 + OpenJDK 11。
- 本机 `openjdk-11-jdk` 在 apt 源里有（11.0.33），但装它需要 sudo。
- Python 3.13 对 12.1 的个别构建脚本偏新，可能在 `soong`/python 脚本阶段报错。

---

## 你需要做的选择

### 路线 A：就在这台机器上编（需要你手动给权限）

1. 给机械2 做一个 ext4 镜像（**非破坏**，NTFS 上的文件不动）：

```bash
cd "/run/media/mmckb/机械2/OrangeFox"
truncate -s 240G fox.img      # NTFS 上会立刻实占 240G（不是稀疏文件）
mkfs.ext4 -F -L fox fox.img
sudo mkdir -p /mnt/fox
sudo mount -o loop,rw fox.img /mnt/fox
sudo mkdir -p /mnt/fox/OrangeFox
sudo chown -R "$USER:$USER" /mnt/fox
```

> 240G 对 recovery 构建足够（源码 + out 约 70~90G，见下面的磁盘预算）。
> 这样实际数据都落在 `机械2/OrangeFox/fox.img` 里，符合“全部放机械2”的要求。
> 机械盘 + loop 的性能一般，`repo sync` 预计 3~6 小时，编译 2~4 小时。

如果你更在意速度，也可以把机械2 整个格式化成 ext4（**会清空整块盘，先备份**），
然后直接 `sudo mount /dev/sda3 /mnt/fox`。

2. 装依赖（需要 sudo，Ubuntu 22.04 最稳；26.10 也能试）：

```bash
sudo apt update
sudo apt install -y git gnupg flex bison build-essential zip unzip zlib1g-dev \
  g++-multilib libc6-dev-i386 lib32ncurses5-dev x11proto-core-dev libx11-dev \
  lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc ccache openjdk-11-jdk \
  python3 python-is-python3 libssl-dev libncurses5 rsync
sudo update-alternatives --set java /usr/lib/jvm/java-11-openjdk-amd64/bin/java
```

3. 解决国际网络：要么让 GitHub/GitLab 直连可用（路由器/系统级），要么你本人允许走代理。
   只要 `git ls-remote https://github.com/...` 和 `https://gitlab.com/...` 能通即可。

4. 跑构建：

```bash
BUILD_ROOT=/mnt/fox/OrangeFox JOBS=6 "/run/media/mmckb/机械2/OrangeFox/build.sh"
```

### 路线 B：换一台有直连的 Ubuntu 22.04 机器/虚拟机

把机械2 挂上去（或把本目录拷过去），同样：

```bash
BUILD_ROOT=/mnt/fox/OrangeFox JOBS=6 ./build.sh
```

产物会回到本目录的 `out/`。

### 路线 C：GitHub Actions（推荐，绕过本机网络和磁盘）

见 `GITHUB-ACTIONS.md`。把本目录推到一个 GitHub 仓库，Actions 里点一次，
runner 自己拉 45GB 源码、自己编译，产物在 Releases 下载。public 仓库不计分钟数，
standard runner 4 vCPU / 16GB / 84GB 盘，`slimhub` 清完够用。

---

## 目录里有什么

```
OrangeFox/
├── README.md                     # 本文件
├── GITHUB-ACTIONS.md             # 用 GitHub Actions 编译的步骤
├── build.sh                      # 一键：sync → 设备树 → 配置 → 打补丁 → 编译 → 收产物
├── .github/workflows/
│   └── build-orangefox.yml       # GitHub Actions 工作流
├── scripts/
│   └── insert-inherit.py         # 把 fox_clover.mk 接进 twrp_clover.mk（幂等）
├── overlay/
│   ├── fox_clover.mk             # OrangeFox 设备配置（屏幕、keymaster、备份列表等）
│   └── vendorsetup.sh            # 动态分区、预编译内核、keymaster 3.0 等构建变量
├── patches/
│   ├── 0001-fbe-v2-data-mounting.patch     # FBE v2 /data 挂载修复（inlinecrypt 回退 + 多行 fstab）
│   └── 0002-persist-bind-mount.patch       # /persist 从 /mnt/vendor/persist bind mount
├── device_tree/
│   └── clover-twrp-12.1-4.19-dynamic.tar.gz # 设备树离线备份（21MB，含 4.19 预编译内核，已校验）
└── out/                          # 编译产物（尚未生成）
```

### 源码清单（build.sh 会自动拉）

| 部分 | 仓库 | 分支 |
|---|---|---|
| OrangeFox 全套 | `https://gitlab.com/OrangeFox/sync.git` | `--branch 12.1` |
| recovery / vendor | `gitlab.com/OrangeFox/bootable/recovery`、`vendor/recovery` | `fox_12.1`（sync 自动） |
| 设备树 | `github.com/pix106/android_device_xiaomi_clover` | `twrp-12.1-4.19-dynamic` |
| 内核 | 设备树内 `prebuilt/Image.gz-dtb` | SouthWest-NG v0.21.0.1（4.19） |
| 补丁来源 | `github.com/pix106/android_bootable_recovery` | `android-12.1` |

### 磁盘预算（fox_12.1，只编 recovery）

| 项 | 大小 |
|---|---|
| `.repo`（git 对象 + manifest） | 18~22 GB |
| 源码工作区（不含 `.repo`） | 18~25 GB |
| `out/`（recovery 目标） | 12~25 GB |
| ccache（可选） | 20~50 GB |
| 日志/杂项 | <1 GB |
| **合计（不含 ccache）** | **约 50~70 GB，留 150 GB 很稳** |

官方 wiki 写的 “45GB” 是源码同步的**下限**，不含 `out` 和 ccache。400 多 G 的机械2 绰绰有余，
240G 的 ext4 镜像足够；而且 NTFS 上 `truncate` 不是稀疏文件，会立刻实占，所以别一上来就切 320G。

---

## build.sh 做了什么

1. 检查 `BUILD_ROOT` 必须是 ext4/xfs/btrfs，剩余 ≥150GB；
2. 检查 JDK 11、`repo`（没有就从清华镜像装）；
3. 检查 GitHub / GitLab 可达；
4. `orangefox_sync.sh --branch 12.1` 同步 45GB 源码；
5. clone 设备树（失败则用本地 tar.gz）；
6. 放入 `fox_clover.mk` / `vendorsetup.sh`，并让 `twrp_clover.mk` inherit 它；
7. 从 pix106 的 recovery 仓库取两个补丁，`git am -3` 打进 `bootable/recovery`；
8. `lunch twrp_clover-eng && mka adbd recoveryimage`；
9. 把 `OrangeFox-*.img` / `.zip` 和 sha256 收到 `out/`。

**补丁可能冲突**：OrangeFox 的 `partition.cpp` 与 TeamWin 12.1 差异不小。我已经把补丁的上下文
和 OrangeFox `fox_12.1` 的源码逐处对过：`TWPartition::Mount()` 的两次 `mount()` 调用、
`Process_Fstab()` 里的 `data/meta` 处理、`Save_FS_Flags()`、`TWFLAG_WRAPPEDKEY` 都在，
`git am -3` 大概率能直接过；如果停住，重点看：

- `TWPartition::Mount()`：把“带 options 失败就用 NULL 重挂”改成按
  `完整 options → 只加 inlinecrypt → 去掉 inlinecrypt → 无 options` 的顺序回退；
- `Apply_TW_Flag()` 的 `fileencryption=` / `wrappedkey` 分支：给 `/data` 打上 `Needs_Inline_Crypt`；
- `partitionmanager.cpp` 读 ROM fstab 时：同一挂载点的多行（f2fs/ext4）按文件系统分别存 flags，不要互相覆盖；
- `/persist`：先看 `/mnt/vendor/persist` 是否已挂载，是就 bind mount。

---

## 产物与刷机

```bash
# 临时测试（clover 支持 fastboot boot）
fastboot boot OrangeFox-R12.0-Unofficial-clover.img

# 确认能进、能解密后，再刷入 recovery
fastboot flash recovery OrangeFox-R12.0-Unofficial-clover.img
fastboot reboot recovery
```

验证顺序：

1. 进 OrangeFox，输入 PIN，确认 `/data` 能解密（看 `recovery.log` 里 `/data` 的 mount options 是否含 `inlinecrypt`）；
2. 挂载 system/vendor（应看到 `/dev/block/mapper/system`）；
3. 进 fastbootd，确认能识别 super 逻辑分区；
4. 刷 `lineage-24.0-clover-*.zip`；
5. 备份/恢复 boot + data；
6. MTP / adb sideload。

## 已知风险（未实机验证）

- 两个补丁是给 TeamWin 12.1 写的，OrangeFox `fox_12.1` 需要手工适配；
- OrangeFox 没有 TWRP 12-2 的 `TW_PREPARE_DATA_MEDIA_EARLY`，解密时序可能仍需调整；
- recovery 分区 64MB，TWRP 版 47MB，OrangeFox 全功能可能超；超了就加
  `OF_USE_LZMA_COMPRESSION=1` 或 `FOX_DRASTIC_SIZE_REDUCTION=1`；
- keymaster 默认按 3.0 配，解密失败可改 `OF_DEFAULT_KEYMASTER_VERSION=4.0` 并加
  `TW_FORCE_KEYMASTER_VER := true`；
- A17 ROM 的 fstab 还有 `fsverity`、`readahead_size_kb=128` 等新 flag，TWRP 12.1 一般会忽略，不影响挂载。

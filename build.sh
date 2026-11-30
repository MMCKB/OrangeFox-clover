#!/usr/bin/env bash
#
# OrangeFox R12 (fox_12.1) builder for Xiaomi Mi Pad 4 / 4 Plus (clover)
# Base: pix106 twrp-12.1-4.19-dynamic device tree + SouthWest-NG 4.19 kernel
# Target: retrofit dynamic partitions + Android 17 ROM support
#
# Usage:
#   BUILD_ROOT=/mnt/fox/OrangeFox JOBS=6 ./build.sh
#
# BUILD_ROOT must be on ext4/xfs/btrfs (NOT ntfs), with >=150GB free.
#
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_ROOT="${BUILD_ROOT:-/mnt/fox/OrangeFox}"
SRC="$BUILD_ROOT/fox_12.1"
JOBS="${JOBS:-6}"
LOG_DIR="$KIT_DIR/logs"
OUT_DIR="$KIT_DIR/out"

die()  { echo -e "\n[ERROR] $*" >&2; exit 1; }
info() { echo -e "\n[INFO ] $*"; }
warn() { echo -e "\n[WARN ] $*"; }

mkdir -p "$LOG_DIR" "$OUT_DIR"

# ---------------------------------------------------------------- preflight
info "检查构建目录: $BUILD_ROOT"
[ -d "$BUILD_ROOT" ] || die "目录不存在: $BUILD_ROOT（先按 README 建 ext4 镜像并挂载）"

FSTYPE="$(stat -f -c %T "$BUILD_ROOT")"
case "$FSTYPE" in
    ext2/ext3|ext4|xfs|btrfs) ;;
    *) die "BUILD_ROOT 文件系统是 '$FSTYPE'，AOSP 不能放在 NTFS/exFAT 上。请用 ext4 镜像或 ext4 分区。" ;;
esac

AVAIL_GB="$(df -BG --output=avail "$BUILD_ROOT" | tail -1 | tr -dc '0-9')"
[ "${AVAIL_GB:-0}" -ge 150 ] || die "剩余空间只有 ${AVAIL_GB}GB，至少需要 150GB（建议 250GB+）"
info "文件系统 $FSTYPE，剩余 ${AVAIL_GB}GB，OK"

if ! java -version 2>&1 | grep -q 'version "11\.'; then
    warn "当前 java 不是 11：$(java -version 2>&1 | head -1)"
    warn "AOSP 12.1 需要 OpenJDK 11。若确认要用其它版本，设 SKIP_JAVA_CHECK=1 跳过。"
    [ "${SKIP_JAVA_CHECK:-0}" = "1" ] || die "请安装 openjdk-11-jdk 并切换 java"
fi

for t in git python3 make; do
    command -v "$t" >/dev/null || die "缺少命令: $t（见 README 依赖列表）"
done

# repo launcher (TUNA mirror; no need for Google)
if ! command -v repo >/dev/null; then
    info "安装 repo 到 ~/bin（清华镜像）"
    mkdir -p "$HOME/bin"
    wget -q -O "$HOME/bin/repo" https://mirrors.tuna.tsinghua.edu.cn/git/git-repo \
        || die "下载 repo 失败"
    chmod +x "$HOME/bin/repo"
    export PATH="$HOME/bin:$PATH"
fi
export REPO_URL="${REPO_URL:-https://mirrors.tuna.tsinghua.edu.cn/git/git-repo}"

# repo / git am 都需要身份信息
if ! git config --global user.email >/dev/null 2>&1; then
    git config --global user.email "clover-builder@localhost"
fi
if ! git config --global user.name >/dev/null 2>&1; then
    git config --global user.name "clover builder"
fi

# ---------------------------------------------------------------- network
info "检查 GitHub / GitLab 可达性（不走任何本地代理，除非你自己 export 了）"
timeout 25 git ls-remote https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git HEAD >/dev/null 2>&1 \
    || die "github.com 不可达。需要直连或你本人允许的网络出口。"
timeout 25 git ls-remote https://gitlab.com/OrangeFox/sync.git HEAD >/dev/null 2>&1 \
    || die "gitlab.com 不可达。需要直连或你本人允许的网络出口。"
info "网络 OK"

# ---------------------------------------------------------------- sync
if [ ! -d "$SRC/.repo" ]; then
    info "首次同步 OrangeFox fox_12.1（约 45GB，机械盘 3~6 小时）"
    mkdir -p "$BUILD_ROOT"
    if [ ! -d "$BUILD_ROOT/sync/.git" ]; then
        git clone https://gitlab.com/OrangeFox/sync.git "$BUILD_ROOT/sync"
    fi
    ( cd "$BUILD_ROOT/sync" && ./orangefox_sync.sh --branch 12.1 --path "$SRC" ) \
        2>&1 | tee "$LOG_DIR/sync.log"
else
    info "已有源码，执行增量更新"
    ( cd "$SRC" && repo sync -j"$JOBS" --no-clone-bundle --no-tags ) 2>&1 | tee -a "$LOG_DIR/sync.log"
    ( cd "$SRC/bootable/recovery" && git pull --ff-only ) || warn "bootable/recovery 有本地修改，跳过 pull"
    ( cd "$SRC/vendor/recovery" && git pull --ff-only ) || warn "vendor/recovery 有本地修改，跳过 pull"
fi

[ -d "$SRC/bootable/recovery" ] || die "同步不完整：$SRC/bootable/recovery 不存在"

# ---------------------------------------------------------------- device tree
DT="$SRC/device/xiaomi/clover"
if [ ! -d "$DT" ]; then
    info "克隆设备树 pix106/android_device_xiaomi_clover (twrp-12.1-4.19-dynamic)"
    mkdir -p "$SRC/device/xiaomi"
    if ! git clone --depth=1 -b twrp-12.1-4.19-dynamic \
            https://github.com/pix106/android_device_xiaomi_clover "$DT"; then
        TARBALL="$(ls "$KIT_DIR"/device_tree/*.tar.gz 2>/dev/null | head -1 || true)"
        [ -n "$TARBALL" ] || die "设备树克隆失败，且没有本地 tar.gz 备份"
        warn "改用本地备份: $TARBALL"
        mkdir -p "$DT"
        tar -xzf "$TARBALL" --strip-components=1 -C "$DT"
    fi
fi
[ -f "$DT/BoardConfig.mk" ] || die "设备树不完整: $DT/BoardConfig.mk 不存在"

# ---------------------------------------------------------------- overlay
info "写入 OrangeFox 设备配置"
cp -f "$KIT_DIR/overlay/fox_clover.mk"  "$DT/fox_clover.mk"
cp -f "$KIT_DIR/overlay/fox_env.sh"     "$DT/fox_env.sh"
# 体积优先：关闭 NTFS；语言只留 en + zh_CN + zh_TW（保留中文字体）
sed -i -e 's/^TW_INCLUDE_NTFS_3G := true/TW_INCLUDE_NTFS_3G :=/' \
       "$DT/BoardConfig.mk"
LANGDIR="$SRC/bootable/recovery/gui/theme/common/languages"
EXTRADIR="$SRC/bootable/recovery/gui/theme/extra-languages/languages"
[ -d "$LANGDIR" ] && find "$LANGDIR" -maxdepth 1 -name '*.xml' ! -name 'en.xml' -delete
[ -d "$EXTRADIR" ] && find "$EXTRADIR" -maxdepth 1 -name '*.xml' ! -name 'zh_CN.xml' ! -name 'zh_TW.xml' -delete

python3 "$KIT_DIR/scripts/insert-inherit.py" "$DT/twrp_clover.mk"

# ---------------------------------------------------------------- patches
info "合入 pix106 的两个 recovery 补丁"
cd "$SRC/bootable/recovery"
if [ "${SKIP_PATCHES:-0}" = "1" ]; then
    warn "SKIP_PATCHES=1，跳过补丁（可能解不开 /data）"
elif grep -q "Mount_With_Fallback" partition.cpp 2>/dev/null; then
    info "补丁已存在，跳过"
else
    patch -p1 --forward --fuzz=3 < "$KIT_DIR/patches/0001-fbe-v2-data-mounting.patch" \
        || die "0001 FBE v2 补丁失败"
    patch -p1 --forward --fuzz=3 < "$KIT_DIR/patches/0002-persist-bind-mount.patch" \
        || die "0002 persist 补丁失败"
fi

# ---------------------------------------------------------------- build
info "开始编译（JOBS=$JOBS）"
cd "$SRC"
set +eu
export FOX_BUILD_DEVICE=clover
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C
export OF_FORCE_PREBUILT_KERNEL=1
# shellcheck disable=SC1091
source build/envsetup.sh
# shellcheck disable=SC1091
. device/xiaomi/clover/fox_env.sh
lunch "twrp_clover-eng"
rc=$?
set -e
[ "$rc" -eq 0 ] || die "envsetup/lunch 失败（rc=$rc）"

mka adbd recoveryimage -j"$JOBS" 2>&1 | tee "$LOG_DIR/build-$(date +%Y%m%d-%H%M).log"

# ---------------------------------------------------------------- collect
PRODUCT_OUT="$SRC/out/target/product/clover"
info "收集产物"
shopt -s nullglob
imgs=("$PRODUCT_OUT"/OrangeFox*.img)
zips=("$PRODUCT_OUT"/OrangeFox*.zip)
if [ ${#imgs[@]} -eq 0 ]; then
    die "没有找到 OrangeFox*.img，请查看 $LOG_DIR 下的编译日志"
fi
cp -f "${imgs[@]}" "$OUT_DIR"/
[ ${#zips[@]} -gt 0 ] && cp -f "${zips[@]}" "$OUT_DIR"/
( cd "$OUT_DIR" && sha256sum OrangeFox* > SHA256SUMS.txt )

info "完成："
ls -lh "$OUT_DIR"

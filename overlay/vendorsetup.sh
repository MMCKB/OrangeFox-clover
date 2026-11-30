#
# OrangeFox build variables for clover (Mi Pad 4 / 4 Plus)
# 用法：source build/envsetup.sh 之后，. device/xiaomi/clover/vendorsetup.sh
#
FDEVICE="clover"

fox_get_target_device() {
    local chkdev
    chkdev=$(echo "$BASH_SOURCE" | grep "$FDEVICE")
    if [ -n "$chkdev" ]; then
        FOX_BUILD_DEVICE="$FDEVICE"
    else
        chkdev=$(set | grep BASH_ARGV | grep "$FDEVICE")
        [ -n "$chkdev" ] && FOX_BUILD_DEVICE="$FDEVICE"
    fi
    return 0
}

if [ -z "$1" ] && [ -z "$FOX_BUILD_DEVICE" ]; then
    fox_get_target_device
fi

if [ "$1" = "$FDEVICE" ] || [ "$FOX_BUILD_DEVICE" = "$FDEVICE" ]; then
    TOPDIR="$PWD"
    export FOX_BUILD_DEVICE="$FDEVICE"
    export FOX_VARIANT="kernel_419"

    # ---- 动态分区（retrofit：super = system + vendor + cust）----
    export FOX_USE_DYNAMIC_PARTITIONS=1
    export FOX_BASH_TO_SYSTEM_BIN=1
    export FOX_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
    export FOX_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"

    # 设置文件放 /data/recovery，避免 /sdcard 未解密时丢配置
    export FOX_USE_DATA_RECOVERY_FOR_SETTINGS=1

    # 自定义 ROM（非 MIUI），关掉 MIUI 专用逻辑
    export FOX_VANILLA_BUILD=1

    # 用设备树里的 prebuilt/Image.gz-dtb（SouthWest-NG 4.19）
    export OF_FORCE_PREBUILT_KERNEL=1

    # clover 是 keymaster 3.0；解不开可改 4.0
    export OF_DEFAULT_KEYMASTER_VERSION=3.0

    # 常用工具（体积够就用；超 64MB 时把这几行注释掉）
    export FOX_USE_BASH_SHELL=1
    export FOX_ASH_IS_BASH=1
    export FOX_USE_TAR_BINARY=1
    export FOX_USE_SED_BINARY=1
    export FOX_USE_XZ_UTILS=1
    export FOX_USE_LZ4_BINARY=1
    export FOX_USE_ZSTD_BINARY=1
    export FOX_USE_DATE_BINARY=1

    # 超过 recovery 分区（64MB）时再打开：
    # export OF_USE_LZMA_COMPRESSION=1
    # export FOX_DRASTIC_SIZE_REDUCTION=1
else
    if [ -z "$FOX_BUILD_DEVICE" ] && [ -z "$BASH_SOURCE" ]; then
        echo "I: This script requires bash. Not processing the $FDEVICE $(basename "$0")"
    fi
fi

# 被 envsetup.sh 自动 source 时，别让最后一个 test 的 1 触发调用方的 set -e
return 0 2>/dev/null || true

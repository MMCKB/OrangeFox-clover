# OrangeFox clover build variables
# 必须在 `source build/envsetup.sh` 之后手动 source。
# 不要改名成 vendorsetup.sh —— envsetup.sh 会自动 source 它，
# 在 bash -e 下容易因为返回码把整个构建中断。
#
# 这一版是“先能启动”的体积优先配置：ramdisk 压到 32MB 以下、整包压到 48MiB 以下。

export FOX_BUILD_DEVICE=clover
export FOX_VARIANT=kernel_419

# retrofit 动态分区：super = system + vendor + cust
export FOX_USE_DYNAMIC_PARTITIONS=1
export FOX_RECOVERY_SYSTEM_PARTITION=/dev/block/mapper/system
export FOX_RECOVERY_VENDOR_PARTITION=/dev/block/mapper/vendor

export FOX_USE_DATA_RECOVERY_FOR_SETTINGS=1
export FOX_VANILLA_BUILD=1

# 设备树里的 prebuilt/Image.gz-dtb（SouthWest-NG 4.19）
export OF_FORCE_PREBUILT_KERNEL=1
export OF_DEFAULT_KEYMASTER_VERSION=3.0

# 体积优先：去掉可选二进制（bash/tar/xz/lz4/zstd/date/sed），
# 先确认镜像能不能过 bootloader。
export FOX_DRASTIC_SIZE_REDUCTION=1

true

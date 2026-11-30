# OrangeFox clover build variables
# 必须在 `source build/envsetup.sh` 之后手动 source。
# 不要改名成 vendorsetup.sh —— envsetup.sh 会自动 source 它，
# 在 bash -e 下容易因为返回码把整个构建中断。

export FOX_BUILD_DEVICE=clover
export FOX_VARIANT=kernel_419

# retrofit 动态分区：super = system + vendor + cust
export FOX_USE_DYNAMIC_PARTITIONS=1
export FOX_BASH_TO_SYSTEM_BIN=1
export FOX_RECOVERY_SYSTEM_PARTITION=/dev/block/mapper/system
export FOX_RECOVERY_VENDOR_PARTITION=/dev/block/mapper/vendor

export FOX_USE_DATA_RECOVERY_FOR_SETTINGS=1
export FOX_VANILLA_BUILD=1

# 设备树里的 prebuilt/Image.gz-dtb（SouthWest-NG 4.19）
export OF_FORCE_PREBUILT_KERNEL=1
export OF_DEFAULT_KEYMASTER_VERSION=3.0

export FOX_USE_BASH_SHELL=1
export FOX_ASH_IS_BASH=1
export FOX_USE_TAR_BINARY=1
export FOX_USE_SED_BINARY=1
export FOX_USE_XZ_UTILS=1
export FOX_USE_LZ4_BINARY=1
export FOX_USE_ZSTD_BINARY=1
export FOX_USE_DATE_BINARY=1

# 超过 64MB 时再打开：
# export OF_USE_LZMA_COMPRESSION=1
# export FOX_DRASTIC_SIZE_REDUCTION=1

true

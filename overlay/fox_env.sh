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

export OF_MAINTAINER="MMCKB"
export OF_MAINTAINER_AVATAR="misc/MMCKB.png"

export FOX_USE_DATA_RECOVERY_FOR_SETTINGS=1
export FOX_VANILLA_BUILD=1

# 去掉内置 Magisk 安装包，并禁用 Fox Addons 里的 Magisk 菜单
export FOX_DELETE_MAGISK_ADDON=1

export FOX_USE_BASH_SHELL=1
export FOX_ASH_IS_BASH=1
export FOX_USE_TAR_BINARY=1
export FOX_USE_SED_BINARY=1
export FOX_USE_XZ_UTILS=1
export FOX_USE_LZ4_BINARY=1
export FOX_USE_ZSTD_BINARY=1
export FOX_USE_DATE_BINARY=1


# 设备树里的 prebuilt/Image.gz-dtb（SouthWest-NG 4.19）
export OF_FORCE_PREBUILT_KERNEL=1
export OF_DEFAULT_KEYMASTER_VERSION=3.0

# 只保留中文 + 英文，不要把全部语言和额外字体都打进去。
# 语言文件在 build 前由 workflow 裁剪，这里不要再开 DRASTIC（会连主题资源一起裁掉）。
true

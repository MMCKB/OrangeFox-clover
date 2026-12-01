#
# OrangeFox device configuration for Xiaomi Mi Pad 4 / 4 Plus (clover)
# Base device tree: pix106/android_device_xiaomi_clover (twrp-12.1-4.19-dynamic)
#
# 这些是 OrangeFox 自己的设备参数，不要放 FOX_/OF_ 的环境变量（那些在 vendorsetup.sh）。
#

# 屏幕：1920x1200，状态栏给正常高度，避免时间和电量被顶边裁掉
OF_MAINTAINER := MMCKB

OF_SCREEN_H := 1920
OF_STATUS_H := 48
OF_STATUS_INDENT_LEFT := 16
OF_STATUS_INDENT_RIGHT := 16
OF_HIDE_NOTCH := 0
OF_CLOCK_POS := 1

OF_USE_GREEN_LED := 0

# 不要做 Treble 兼容性检查（clover 是 A-only + retrofit 动态分区）
OF_NO_TREBLE_COMPATIBILITY_CHECK := 1

# 卸载 SD 卡前先解绑 f2fs，避免偶发 mount 失败
OF_UNBIND_SDCARD_F2FS := 1

# 一键备份：动态分区下不备份 system_image/vendor_image
OF_QUICK_BACKUP_LIST := /boot;/data;

# clover 出厂 Android 8.1，keymaster 3.0
OF_DEFAULT_KEYMASTER_VERSION := 3.0

# 自定义 ROM 不需要 patch AVB2.0
OF_PATCH_AVB20 := 0

# 不做 MIUI 属性检查、不要 OTA 菜单
OF_NO_ADDITIONAL_MIUI_PROPS_CHECK := 1
OF_DISABLE_OTA_MENU := 1

# 不保留历史日志，节省 /data 空间
OF_DONT_KEEP_LOG_HISTORY := 1

# 列表项超过 9 个再出滚动条
OF_OPTIONS_LIST_NUM := 9

# 体积优先：先不编全部分区工具（f2fs/ext4/exfat/ntfs），减小 ramdisk
OF_ENABLE_ALL_PARTITION_TOOLS := 1

# 老设备时钟问题，用 legacy 方式修正
OF_USE_LEGACY_TIME_FIXUP := 1

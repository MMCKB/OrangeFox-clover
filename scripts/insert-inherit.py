#!/usr/bin/env python3
"""Insert the OrangeFox product inherit into twrp_<device>.mk (idempotent)."""
import sys

if len(sys.argv) != 2:
    sys.exit("usage: insert-inherit.py <path/to/twrp_clover.mk>")

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    src = f.read()

if "fox_$(PRODUCT_RELEASE_NAME).mk" in src:
    print("already present")
    sys.exit(0)

anchor = "# Inherit some common Omni stuff."
if anchor not in src:
    sys.exit("anchor not found in " + path)

line = (
    "# Inherit OrangeFox-specific settings\n"
    "$(call inherit-product-if-exists, $(DEVICE_PATH)/fox_$(PRODUCT_RELEASE_NAME).mk)\n\n"
)
src = src.replace(anchor, line + anchor, 1)
with open(path, "w", encoding="utf-8") as f:
    f.write(src)
print("inserted")

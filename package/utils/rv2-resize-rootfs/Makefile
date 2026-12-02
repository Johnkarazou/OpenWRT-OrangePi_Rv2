# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=rv2-resize-rootfs
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/rv2-resize-rootfs
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=Grow the rootfs partition to the full SD/eMMC size on boot
  DEPENDS:=@TARGET_spacemit +sfdisk +partx-utils
  PKGARCH:=all
endef

define Package/rv2-resize-rootfs/description
  Grows the GPT rootfs partition (the last partition of the boot disk) to
  the end of the card in preinit, before the overlay is mounted, so the
  writable overlay is created at full size. Keeps the partition's start,
  UUID and name. Only ever grows. Port of ky-resize-rootfs for the
  mainline spacemit target.
endef

define Build/Compile
endef

define Package/rv2-resize-rootfs/install
	$(INSTALL_DIR) $(1)/usr/libexec $(1)/lib/preinit
	$(INSTALL_BIN) ./files/rv2-resize-rootfs $(1)/usr/libexec/rv2-resize-rootfs
	$(INSTALL_DATA) ./files/78_rv2_resize_rootfs $(1)/lib/preinit/78_rv2_resize_rootfs
endef

$(eval $(call BuildPackage,rv2-resize-rootfs))

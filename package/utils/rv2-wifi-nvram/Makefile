# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=rv2-wifi-nvram
PKG_RELEASE:=2
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/rv2-wifi-nvram
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=Fetch the Orange Pi RV2 WiFi NVRAM from Orange Pi on first internet access
  DEPENDS:=@TARGET_spacemit +uclient-fetch +ca-bundle +libustream-mbedtls
  PKGARCH:=all
endef

define Package/rv2-wifi-nvram/description
  brcmfmac needs a board NVRAM file for the AP6256 SDIO module and will not
  bring up the radio without it. Orange Pi publishes that file without a
  redistribution licence, so it is not shipped in the image. On the first
  ifup of an interface with a default route (internet), this downloads it from Orange Pi's own GitHub repository at a
  pinned commit, checks its sha256, installs it and probes the WiFi.
  It is kept across sysupgrade.
endef

define Build/Compile
endef

define Package/rv2-wifi-nvram/install
	$(INSTALL_DIR) $(1)/usr/libexec $(1)/etc/hotplug.d/iface $(1)/lib/upgrade/keep.d
	$(INSTALL_BIN) ./files/rv2-wifi-nvram $(1)/usr/libexec/rv2-wifi-nvram
	$(INSTALL_DATA) ./files/90-rv2-wifi-nvram $(1)/etc/hotplug.d/iface/90-rv2-wifi-nvram
	printf "%s\n" /lib/firmware/brcm/brcmfmac43456-sdio.xunlong,orangepi-rv2.txt /etc/rv2-wifi-nvram.rebooted > $(1)/lib/upgrade/keep.d/rv2-wifi-nvram
endef

$(eval $(call BuildPackage,rv2-wifi-nvram))

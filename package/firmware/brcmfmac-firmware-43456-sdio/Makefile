# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=brcmfmac-firmware-43456-sdio
PKG_RELEASE:=1

PKG_LICENSE:=Synaptics-binary-redist
PKG_LICENSE_FILES:=copyright

# BCM43456 (BCM4345 rev 9) SDIO firmware, e.g. AP6256 module on the
# Orange Pi RV2. Not in linux-firmware; taken from Raspberry Pi's
# firmware-nonfree (Synaptics binary redistribution licence, see
# debian/copyright "Files: debian/added-firmware/*/*43456*").
FW_COMMIT:=b1833f18a816cf8fd73ca86e27f9eecea11bf991
FW_URL:=https://raw.githubusercontent.com/RPi-Distro/firmware-nonfree/$(FW_COMMIT)
FW_DL:=rpi-firmware-nonfree-$(shell echo $(FW_COMMIT) | cut -c1-12)

include $(INCLUDE_DIR)/package.mk

define Download/fw-bin
  URL:=$(FW_URL)/debian/added-firmware/brcm
  URL_FILE:=brcmfmac43456-sdio.bin
  FILE:=$(FW_DL)-brcmfmac43456-sdio.bin
  HASH:=dc4429f13b59f8c271e940c28b2a197455a8e02270fcc7a2f9036aa1e4c739fb
endef
$(eval $(call Download,fw-bin))

define Download/fw-clm
  URL:=$(FW_URL)/debian/added-firmware/brcm
  URL_FILE:=brcmfmac43456-sdio.clm_blob
  FILE:=$(FW_DL)-brcmfmac43456-sdio.clm_blob
  HASH:=2dbd7d22fc9af0eb560ceab45b19646d211bc7b34a1dd00c6bfac5dd6ba25e8a
endef
$(eval $(call Download,fw-clm))

define Download/fw-copyright
  URL:=$(FW_URL)/debian
  URL_FILE:=copyright
  FILE:=$(FW_DL)-copyright
  HASH:=07082fd0bb65e32c73af39a2292dd6c83f169be7427d338ba1fe34f9b86c0e30
endef
$(eval $(call Download,fw-copyright))

define Package/brcmfmac-firmware-43456-sdio
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=Broadcom BCM43456 SDIO firmware (AP6256)
  URL:=https://github.com/RPi-Distro/firmware-nonfree
endef

define Package/brcmfmac-firmware-43456-sdio/description
  Firmware and CLM blob for the Broadcom/Cypress/Synaptics BCM43456
  (BCM4345/9) SDIO WiFi chip, as used by the AP6256 module. The board
  specific NVRAM file is not included.
endef

define Build/Prepare
	rm -rf $(PKG_BUILD_DIR)
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) $(DL_DIR)/$(FW_DL)-brcmfmac43456-sdio.bin $(PKG_BUILD_DIR)/brcmfmac43456-sdio.bin
	$(CP) $(DL_DIR)/$(FW_DL)-brcmfmac43456-sdio.clm_blob $(PKG_BUILD_DIR)/brcmfmac43456-sdio.clm_blob
	$(CP) $(DL_DIR)/$(FW_DL)-copyright $(PKG_BUILD_DIR)/copyright
endef

define Build/Compile
endef

define Package/brcmfmac-firmware-43456-sdio/install
	$(INSTALL_DIR) $(1)/lib/firmware/brcm
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/brcmfmac43456-sdio.bin $(1)/lib/firmware/brcm/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/brcmfmac43456-sdio.clm_blob $(1)/lib/firmware/brcm/
endef

$(eval $(call BuildPackage,brcmfmac-firmware-43456-sdio))

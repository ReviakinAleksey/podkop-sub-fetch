include $(TOPDIR)/rules.mk

PKG_NAME:=podkop-sub-fetch
PKG_VERSION:=1.0.10
PKG_RELEASE:=1
PKG_MAINTAINER:=Aleksey Reviakin <it.blackdog@gmail.com>
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/podkop-sub-fetch
	SECTION:=net
	CATEGORY:=Network
	TITLE:=Fetch and update proxy links for podkop
	DEPENDS:=+curl +ca-bundle +ucode +ucode-mod-fs +ucode-mod-uci
	PKGARCH:=all
endef

define Package/podkop-sub-fetch/description
	Периодически загружает список прокси-серверов из URL подписки
	и обновляет UCI конфигурацию podkop для секции типа URLTest
endef

define Build/Compile
endef

define Package/podkop-sub-fetch/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/usr/bin/podkop-sub-fetch.uc $(1)/usr/bin/podkop-sub-fetch.uc

	$(INSTALL_DIR) $(1)/usr/share/ucode
	$(INSTALL_DATA) ./src/sub-fetch.uc $(1)/usr/share/ucode/sub-fetch.uc

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/etc/config/podkop-sub-fetch $(1)/etc/config/podkop-sub-fetch

	$(INSTALL_DIR) $(1)/etc/cron.d
	$(INSTALL_CONF) ./files/etc/cron.d/podkop-sub-fetch $(1)/etc/cron.d/podkop-sub-fetch
endef

$(eval $(call BuildPackage,podkop-sub-fetch))
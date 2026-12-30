#!/bin/bash

for NAME in mtun-xd luci-app-mtun-xd mtun-xd-expose mtun-xd-generator mihomo metacubexd; do
	find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "$NAME" -exec rm -rf {} + 2>/dev/null
	rm -rf "./package/$NAME"
done

MTUN_TMP="./package/OpenWrt-MTUN-XD"
rm -rf "$MTUN_TMP"
git clone --depth=1 --single-branch --branch main "https://github.com/OpenWrt-MTUN-XD/OpenWrt-MTUN-XD.git" "$MTUN_TMP"

cp -rf "$MTUN_TMP/openwrt/luci-app-mtun-xd" ./package/
cp -rf "$MTUN_TMP/openwrt/packages/mtun-xd" ./package/
cp -rf "$MTUN_TMP/openwrt/packages/mtun-xd-expose" ./package/
cp -rf "$MTUN_TMP/openwrt/packages/mihomo" ./package/
cp -rf "$MTUN_TMP/openwrt/packages/metacubexd" ./package/
cp -rf "$MTUN_TMP/openwrt/packages/mtun-xd-generator" ./package/
rm -rf "$MTUN_TMP"

# 1. 修正 luci-app-mtun-xd 的 luci.mk 相对路径
sed -i 's|include \.\./\.\./luci\.mk|include $(TOPDIR)/feeds/luci/luci.mk|g' ./package/luci-app-mtun-xd/Makefile

# 2. 修正 mihomo：golang-package.mk 路径、删除错误的 PKGARCH:=$(GO_ARCH)、补上 GO_PKG_BUILD_PKG 和 with_gvisor 标签
sed -i \
	-e 's|include \.\./\.\./lang/golang/golang-package\.mk|include $(TOPDIR)/feeds/packages/lang/golang/golang-package.mk|g' \
	-e '/^[[:space:]]*PKGARCH:=\$(GO_ARCH)[[:space:]]*$/d' \
	./package/mihomo/Makefile
if ! grep -q '^GO_PKG_BUILD_PKG:=' ./package/mihomo/Makefile; then
	sed -i '/^GO_PKG:=/a GO_PKG_BUILD_PKG:=github.com/metacubex/mihomo' ./package/mihomo/Makefile
fi
if ! grep -q '^GO_PKG_TAGS:=' ./package/mihomo/Makefile; then
	sed -i '/^GO_PKG:=/a GO_PKG_TAGS:=with_gvisor' ./package/mihomo/Makefile
fi

# 3. 修正 metacubexd：compressed-dist.tgz 顶层直接是 ./index.html，解压到 $(PKG_BUILD_DIR)/dist 避免 $(CP) $(PKG_BUILD_DIR)/. 递归复制自身
sed -i \
	-e 's|\$(call Build/Prepare/Default)|mkdir -p $(PKG_BUILD_DIR)/dist\n\t$(TAR) -C $(PKG_BUILD_DIR)/dist -xzf $(DL_DIR)/$(PKG_SOURCE)|g' \
	-e 's|\$(CP) \$(PKG_BUILD_DIR)/\. \$(1)/etc/mihomo/ui/|$(CP) $(PKG_BUILD_DIR)/dist/. $(1)/etc/mihomo/ui/|g' \
	./package/metacubexd/Makefile

# 4. 修正 mtun-xd-generator：mihomo-deploy.tar.gz 顶层是 config/，显式解压到 $(PKG_BUILD_DIR)，并确保 CGI 脚本可执行
sed -i \
	-e 's|\$(call Build/Prepare/Default)|mkdir -p $(PKG_BUILD_DIR)\n\t$(TAR) -C $(PKG_BUILD_DIR) -xzf $(DL_DIR)/$(PKG_SOURCE)|g' \
	-e '/\$(CP) \$(PKG_BUILD_DIR)\/config\/\. \$(1)\/etc\/mihomo\/ui\/config\//a \	chmod 755 $(1)/etc/mihomo/ui/config/mihomo-apply $(1)/etc/mihomo/ui/config/mihomo-sub' \
	./package/mtun-xd-generator/Makefile

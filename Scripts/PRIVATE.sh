#!/bin/bash

UPDATE_PACKAGE "mtun-xd" "OpenWrt-MTUN-XD/OpenWrt-MTUN-XD" "main" "pkg"
sed -i 's|include \.\./\.\./luci\.mk|include $(TOPDIR)/feeds/luci/luci.mk|g' ./package/luci-app-mtun-xd/Makefile
rm -rf ./package/mtun-xd-generator

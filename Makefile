ARCHS = arm64
TARGET = iphone:clang:16.5:15.0
INSTALL_TARGET_PROCESSES = BiliBiliHD

TWEAK_NAME = BiliPlus
BiliPlus_FILES = $(wildcard src/*.x src/*.m) src/sponsor_index.s
BiliPlus_CFLAGS = -fobjc-arc -I src
BiliPlus_FRAMEWORKS = UIKit Foundation

include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk

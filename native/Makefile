# Pocket Scratch 6 - native iOS 6 application (iPhone 3GS, armv7).
#
# Build on macOS or Linux with Theos and an iOS 6.1 SDK:
#   export THEOS=/opt/theos
#   make clean package FINALPACKAGE=1
#
# The result is packages/com.jellytose.pocketscratch6_1.0.0_iphoneos-arm.deb.
# It installs to /Applications and needs no code signing on a jailbroken phone.

TARGET = iphone:clang:6.1:6.0
ARCHS = armv7
GO_EASY_ON_ME = 1
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = PocketScratch6
PocketScratch6_FILES = $(wildcard *.m)
PocketScratch6_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AudioToolbox
PocketScratch6_CFLAGS = -fobjc-arc -Wno-deprecated-module-dot-map -Wno-error=deprecated-module-dot-map
PocketScratch6_INSTALL_PATH = /Applications
PocketScratch6_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/application.mk

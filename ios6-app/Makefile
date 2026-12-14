# Pocket Scratch 6 - Theos application wrapper for jailbroken iOS 6.
#
# This assumes Theos has an iOS 6.x SDK installed. If your Theos only has a
# newer SDK, change the target below. The app is 32-bit (armv7/armv7s), which
# is what iOS 6 runs on.

TARGET = iphone:clang:6.1:6.0
ARCHS = armv7 armv7s
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = PocketScratch6
PocketScratch6_FILES = main.m
PocketScratch6_FRAMEWORKS = UIKit Foundation
PocketScratch6_CFLAGS = -fobjc-arc
PocketScratch6_INSTALL_PATH = /Applications
PocketScratch6_RESOURCE_DIRS = Resources

include $(THEOS_MAKE_PATH)/application.mk

# Build the web app files into Resources/ before Theos stages the app.
before-all::
	@echo "-> copying the web app into Resources/"
	@mkdir -p Resources
	@cp ../index.html ../icon.png Resources/
	@rm -rf Resources/css Resources/js
	@cp -R ../css Resources/css
	@cp -R ../js Resources/js
	@cp -f Icon.png Icon@2x.png Icon-72.png Icon-72@2x.png Resources/ 2>/dev/null || true

# Safety net: if Theos puts the Resources contents into a Resources/
# subfolder instead of the app root, lift them up. The app loads either path,
# but images and the apple-touch icon are looked up from the bundle root.
after-stage::
	@APP="$(THEOS_STAGING_DIR)/Applications/PocketScratch6.app"; \
	if [ -f "$$APP/Resources/index.html" ] && [ ! -f "$$APP/index.html" ]; then \
		echo "-> moving web assets to the app bundle root"; \
		cp -R "$$APP/Resources/." "$$APP/"; \
	fi

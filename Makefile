TARGET := iphone:clang:16.5:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LilIsla8
LilIsla8_FILES = Sources/Tweak.xm
LilIsla8_CFLAGS = -fobjc-arc
LilIsla8_FRAMEWORKS = UIKit QuartzCore
LilIsla8_USE_MODULES = 0

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += lilisla8prefs ligestalt
include $(THEOS_MAKE_PATH)/aggregate.mk

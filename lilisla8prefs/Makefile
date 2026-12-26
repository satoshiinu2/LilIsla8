TARGET := iphone:clang:16.5:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = LilIsla8Prefs
LilIsla8Prefs_FILES = LIPrefsRootListController.m LISliderCell.m
LilIsla8Prefs_CFLAGS = -fobjc-arc
LilIsla8Prefs_FRAMEWORKS = UIKit CoreGraphics
LilIsla8Prefs_PRIVATE_FRAMEWORKS = Preferences
LilIsla8Prefs_INSTALL_PATH = /Library/PreferenceBundles
LilIsla8Prefs_USE_MODULES = 0

include $(THEOS_MAKE_PATH)/bundle.mk

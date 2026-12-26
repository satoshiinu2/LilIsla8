TARGET := iphone:clang:16.5:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TOOL_NAME = ligestalt
ligestalt_FILES = main.m
ligestalt_CFLAGS = -fobjc-arc
ligestalt_INSTALL_PATH = /usr/bin
ligestalt_USE_MODULES = 0

include $(THEOS_MAKE_PATH)/tool.mk

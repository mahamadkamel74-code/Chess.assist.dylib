export THEOS ?= $(HOME)/theos
ARCHS = arm64
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ChessAssist

ChessAssist_FILES = Tweak.xm
ChessAssist_FRAMEWORKS = UIKit Foundation CoreGraphics
ChessAssist_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk

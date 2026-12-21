# FRKit example appliance for Apple TV 3 (iOS 8.4.x, armv7). Run `make` inside example/.
# Uses the SDK that `make sdk` (FRKit's tools/setup-sdk.sh) puts in FRKit's vendor/ folder, and needs ldid.
#
#   make                   build build/ExampleTV.frappliance (makes Resources/AppIcon.png first if missing)
#   make install IP=...    copy it to a jailbroken Apple TV and restart its UI
#   make log IP=...        follow the app log
#   make icon              regenerate Resources/AppIcon.png (needs `swift`)
#
# The app shows an "Example" icon in the main menu. It opens a gallery: a menu of every FRKit
# component with one scene per feature (src/Scenes.m).
#
# This is also the template for a new app: appliance.mk does the build, install and log targets.

NAME     := ExampleTV
ICON     := Resources/AppIcon.png

include ../appliance.mk

$(BUNDLE): $(ICON)

$(ICON): make-icon.swift
	@mkdir -p $(dir $(ICON))
	swift make-icon.swift $(dir $(ICON))

icon:
	@mkdir -p $(dir $(ICON))
	swift make-icon.swift $(dir $(ICON))

.PHONY: icon

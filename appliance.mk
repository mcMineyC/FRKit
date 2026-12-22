# FRKit: the complete build for an appliance. A Makefile can be as short as:
#
#   NAME := MyApp
#   include FRKit/appliance.mk
#
# Set these before the include. All except NAME are optional.
#   NAME         bundle and executable name. Use the same string for FRKConfig's appName, so
#                `make log` and the boot-guard reset in `make install` find the right files.
#   KEY          bundle identifier and main-menu key (default com.apple.frontrow.appliance.<name>,
#                lowercased). Must match CFBundleIdentifier in Info.plist.
#   SRC_DIR      your sources (default src). Every $(SRC_DIR)/*.m is built; it is also on the include path.
#   SRCS         override the source list
#   INFO_PLIST   default Info.plist
#   RESOURCES    folder copied into the bundle (default Resources). An AppIcon.png there becomes the
#                main-menu icon.
#   SDK          the iOS 9.3 SDK (default FRKit/vendor/sdk/iPhoneOS9.3.sdk). If it doesn't exist, the build
#                fetches it there first; an existing folder or symlink is used as it is.
#   APP_CFLAGS   extra compiler flags
#   APP_LDFLAGS  extra linker flags (more frameworks, libraries)
#   DEB_PACKAGE, DEB_DESCRIPTION, DEB_MAINTAINER, DEB_DEPENDS
#                for `make deb`; see tools/make-deb.sh for the defaults
#   DEB_DIR      where `make deb` puts the package (default out)
#
# Targets: all (default), sdk, install IP=..., uninstall IP=..., log IP=..., deb VERSION=1.2.0, clean.
# Add your own targets after the include; `all` stays the default.
# Needs the Xcode Command Line Tools and ldid (brew install ldid).

ifndef NAME
$(error FRKit appliance.mk: set NAME before including it)
endif

FRK_DIR    ?= $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))

all:

include $(FRK_DIR)/framework.mk

KEY        ?= com.apple.frontrow.appliance.$(shell echo '$(NAME)' | tr '[:upper:]' '[:lower:]')
SRC_DIR    ?= src
SRCS       ?= $(wildcard $(SRC_DIR)/*.m)
INFO_PLIST ?= Info.plist
RESOURCES  ?= Resources
SDK        ?= $(FRK_SDK)
BUILD_DIR  ?= build
BUNDLE     := $(BUILD_DIR)/$(NAME).frappliance
APP_OBJS   := $(patsubst $(SRC_DIR)/%.m,$(BUILD_DIR)/obj/app/%.o,$(SRCS))
OBJS       := $(APP_OBJS) $(FRK_OBJS)
CFLAGS     := -target $(FRK_TARGET) -isysroot $(SDK) -fobjc-arc -Os -g -Wall -Wno-unused-function \
              -Wno-deprecated-declarations -Wno-objc-property-no-attribute -I$(SRC_DIR) $(APP_CFLAGS)
# Linked without -fobjc-arc on purpose: the driver would demand libarclite, which iOS 8 doesn't need.
LDFLAGS    := -target $(FRK_TARGET) -isysroot $(SDK) -bundle -undefined dynamic_lookup \
              $(FRK_LDFLAGS) -Wl,-w $(APP_LDFLAGS)
DEST       := /Applications/AppleTV.app/Appliances/$(NAME).frappliance
ATV        := sh $(FRK_DIR)/tools/atv.sh

all: $(BUNDLE)

# Only runs when $(SDK) doesn't exist (a symlink to an SDK counts as existing).
$(SDK):
	@if [ -L "$(SDK)" ]; then echo "$(SDK) is a broken symlink: fix or remove it"; exit 1; fi
	@if [ "$(notdir $(SDK))" != iPhoneOS9.3.sdk ]; then echo "SDK not found: $(SDK)"; exit 1; fi
	@echo "SDK missing: fetching it into $(SDK)"
	sh $(FRK_DIR)/tools/setup-sdk.sh $(patsubst %/,%,$(dir $(SDK)))

sdk:
	sh $(FRK_DIR)/tools/setup-sdk.sh $(patsubst %/,%,$(dir $(SDK)))

$(BUILD_DIR)/obj/app/%.o: $(SRC_DIR)/%.m $(wildcard $(SRC_DIR)/*.h) $(FRK_HDRS) | $(SDK)
	@mkdir -p $(dir $@)
	clang $(CFLAGS) $(FRK_CFLAGS) -c $< -o $@

$(BUNDLE): $(OBJS) $(INFO_PLIST) $(wildcard $(RESOURCES)/* $(RESOURCES)/*/*)
	@rm -rf $@ && mkdir -p $@
	clang $(LDFLAGS) -o $@/$(NAME) $(OBJS)
	cp $(INFO_PLIST) $@/Info.plist
	@if ls $(RESOURCES)/* >/dev/null 2>&1; then cp -R $(RESOURCES)/* $@/; fi
	ldid -S $@/$(NAME)
	@echo "built $@"

install: $(BUNDLE)
	@test -n "$(IP)" || (echo "usage: make install IP=<apple tv address>"; exit 1)
	sh $(FRK_DIR)/tools/install.sh $(IP) $(BUNDLE) $(KEY)

uninstall:
	@test -n "$(IP)" || (echo "usage: make uninstall IP=<apple tv address>"; exit 1)
	$(ATV) $(IP) 'rm -rf $(DEST); killall AppleTV'

log:
	@test -n "$(IP)" || (echo "usage: make log IP=<apple tv address>"; exit 1)
	$(ATV) $(IP) 'tail -n 200 -f /var/mobile/Library/Logs/$(NAME).log'

DEB_DIR ?= out
deb: export DEB_PACKAGE := $(DEB_PACKAGE)
deb: export DEB_DESCRIPTION := $(DEB_DESCRIPTION)
deb: export DEB_MAINTAINER := $(DEB_MAINTAINER)
deb: export DEB_DEPENDS := $(DEB_DEPENDS)
deb: $(BUNDLE)
	@test -n "$(VERSION)" || (echo "usage: make deb VERSION=1.2.0"; exit 1)
	bash $(FRK_DIR)/tools/make-deb.sh $(BUNDLE) $(VERSION) $(DEB_DIR)

clean:
	rm -rf $(BUILD_DIR)

.PHONY: all sdk install uninstall log deb clean

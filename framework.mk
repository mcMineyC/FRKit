# FRKit build rules: the toolkit's objects, include path and header list.
#
# Include it from your appliance's Makefile *after* defining SDK and CFLAGS:
#
#   include FRKit/framework.mk         # FRK_DIR is worked out from this path
#   CFLAGS  += $(FRK_CFLAGS)
#   OBJS    += $(FRK_OBJS)
#   LDFLAGS += $(FRK_LDFLAGS)
#   # app objects should depend on the headers:  build/obj/%.o: src/%.m $(FRK_HDRS) | $(SDK)
#
# It only adds a pattern rule, so it does not change your default target.
# For a complete appliance build (bundle, signing, install, log), include appliance.mk instead.
#
# Variables you can set before the include:
#   FRK_DIR     where FRKit lives (default: the folder holding this file)
#   FRK_OBJDIR  where toolkit objects go (default: build/obj/frk)
#
# Variables it sets:
#   FRK_SRCS, FRK_OBJS, FRK_HDRS, FRK_CFLAGS, FRK_LDFLAGS (system frameworks the toolkit needs),
#   FRK_SDK (FRKit/vendor/sdk/iPhoneOS9.3.sdk, made by FRKit/tools/setup-sdk.sh),
#   FRK_TARGET (armv7-apple-ios8.0)

FRK_DIR     ?= $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
FRK_OBJDIR  ?= build/obj/frk
FRK_MODULES := Core Debug Media Net Storage UI
FRK_SRCS    := $(foreach m,$(FRK_MODULES),$(wildcard $(FRK_DIR)/$(m)/*.m))
FRK_OBJS    := $(patsubst $(FRK_DIR)/%.m,$(FRK_OBJDIR)/%.o,$(FRK_SRCS))
FRK_HDRS    := $(wildcard $(FRK_DIR)/FRKit.h) $(foreach m,$(FRK_MODULES),$(wildcard $(FRK_DIR)/$(m)/*.h))
FRK_CFLAGS  := -I$(FRK_DIR)
FRK_LDFLAGS := -framework Foundation -framework UIKit -framework QuartzCore -framework CoreGraphics \
               -framework AVFoundation -framework CoreMedia -framework CoreVideo
FRK_SDK     := $(FRK_DIR)/vendor/sdk/iPhoneOS9.3.sdk
FRK_TARGET  := armv7-apple-ios8.0

$(FRK_OBJDIR)/%.o: $(FRK_DIR)/%.m $(FRK_HDRS) | $(SDK)
	@mkdir -p $(dir $@)
	clang $(CFLAGS) $(FRK_CFLAGS) -c $< -o $@

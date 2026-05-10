MAKEFLAGS += --no-print-directory

# Variables
TAILWINDCSS_VERSION = v4.2.2
ESBUILD_VERSION = 0.28.0

# OS and Architecture Detection
OS := $(shell uname -s | tr '[:upper:]' '[:lower:]')
UNAME_M := $(shell uname -m)

# Normalize Architecture (x86_64 -> x64, arm64/aarch64 -> arm64)
ifeq ($(UNAME_M),x86_64)
    ARCH := x64
else ifneq (,$(filter $(UNAME_M),arm64 aarch64))
    ARCH := arm64
else
    ARCH := $(UNAME_M)
endif

# Map OS names for specific binary providers
# Tailwind uses "macos", Esbuild uses "darwin"
TAILWIND_OS := $(subst darwin,macos,$(OS))
ESBUILD_OS := $(OS)

BINARY_URL = https://github.com/tailwindlabs/tailwindcss/releases/download/$(TAILWINDCSS_VERSION)/tailwindcss-$(TAILWIND_OS)-$(ARCH)
ESBUILD_BINARY_URL = https://registry.npmjs.org/@esbuild/$(ESBUILD_OS)-$(ARCH)/-/$(ESBUILD_OS)-$(ARCH)-$(ESBUILD_VERSION).tgz

BINARY = ./.gitignored/tailwindcss
ESBUILD_BINARY = ./.gitignored/esbuild

# Targets that aren't actual files
# .PHONY: all dev build-prod install help

# Install task
install:
	@echo "📥 Downloading Tailwind CSS $(TAILWINDCSS_VERSION)..."
	@mkdir -p ./.gitignored/
	curl -sL $(BINARY_URL) -o $(BINARY)
	@chmod +x $(BINARY)
	@echo "📥 Downloading esbuild CSS $(TAILWINDCSS_VERSION)..."
	curl -sL $(ESBUILD_BINARY_URL) | tar -xz package/bin/esbuild --strip-components=2
	@mv ./esbuild $(ESBUILD_BINARY)
	@chmod +x $(ESBUILD_BINARY)
	@echo "✅ Esbuild and Tailwind installed and executable."

# Base tasks
define base-task-manager.js
	@$(ESBUILD_BINARY) --bundle ./static/javascript/task-manager.js --outfile=./static/javascript/dist/task-manager.bundle.js --banner:js="//{% load i18n %}" $(or $(1),--minify)
endef

# Individual Watchers
watch-task-manager.js:
	@$(call base-task-manager.js,--watch=forever)

ALL_JS_FUNCTIONS = $(filter base-%js, $(.VARIABLES))
BUILD_RUNNERS = $(addprefix run-,$(ALL_JS_FUNCTIONS))

$(BUILD_RUNNERS): run-%:
	@$(call $*)

# Parallel Development Task
dev:
	@echo "🚀 Starting parallel watchers..."
	@$(MAKE) -j $(shell grep -E '^watch-[^:]+:' Makefile | sed 's/://')

# Production Build Task
build-prod:
	@echo "📦 Building minified production files..."
	@$(MAKE) -j $(BUILD_RUNNERS)
	@echo "✅ Build complete!"

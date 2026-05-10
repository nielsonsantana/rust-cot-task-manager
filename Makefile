MAKEFLAGS += --no-print-directory

help:
	@echo "Available commands:"
	@echo "  make install    - Download binaries"
	@echo "  make dev        - Run all JS/CSS watchers in parallel"
	@echo "  make build-prod - Minify all JS/CSS files"
	@echo "  Targets found:  $(MODULES)"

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

BIN_DIR = ./.gitignored
TAILWIND_BINARY = $(BIN_DIR)/tailwindcss
ESBUILD_BINARY = $(BIN_DIR)/esbuild

# Targets that aren't actual files
# .PHONY: all dev build-prod install help

# Install needed binaries
install:
	@echo "📥 Downloading Tailwind CSS $(TAILWINDCSS_VERSION)..."
	@mkdir -p $(BIN_DIR)
	curl -sL $(BINARY_URL) -o $(TAILWIND_BINARY)
	@chmod +x $(TAILWIND_BINARY)
	@echo "📥 Downloading esbuild CSS $(ESBUILD_VERSION)..."
	curl -sL $(ESBUILD_BINARY_URL) | tar -xz -C $(BIN_DIR) package/bin/esbuild --strip-components=2
	@chmod +x $(ESBUILD_BINARY)
	@echo "✅ Esbuild and Tailwind installed and executable."

# Bundle tasks
define bundle-task-manager.js
	@$(ESBUILD_BINARY) --bundle ./static/javascript/task-manager.js --outfile=./static/javascript/dist/task-manager.bundle.js $(or $(1),--minify)
endef

# Scans for all variables starting with 'bundle-'
ALL_BUNDLES   = $(filter bundle-%, $(.VARIABLES))

# Generate target names (e.g watch-bundle-task-manager.js)
WATCH_TARGETS = $(addprefix watch-,$(ALL_BUNDLES))
BUILD_TARGETS = $(addprefix build-,$(ALL_BUNDLES))

# Generic Pattern: Development (Watch)
watch-%:
	@$(call $*,--watch=forever)

# Generic Pattern: Production (Build)
build-%:
	@$(call $*,--minify)

# Parallel Development Task
dev:
	@echo "🚀 Starting parallel watchers..."
	@$(MAKE) -j $(WATCH_TARGETS)

# Production Build Task
build-prod:
	@echo "📦 Building minified production files..."
	@$(MAKE) -j $(BUILD_TARGETS)
	@echo "✅ Build complete!"

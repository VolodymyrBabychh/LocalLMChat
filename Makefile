SHELL := /bin/bash

export PATH := /opt/homebrew/bin:/usr/local/bin:$(HOME)/.local/bin:$(PATH)

.DEFAULT_GOAL := help

PROJECT_ROOT := $(CURDIR)
PROJECT_FILE := $(PROJECT_ROOT)/Project.swift
XCODE_PROJECT := $(PROJECT_ROOT)/LocalLMChat.xcodeproj
XCODE_SCHEME := LocalLMChat
APP_DERIVED_DATA := /tmp/LocalLMChatDerivedData
APP_BUNDLE := $(APP_DERIVED_DATA)/Build/Products/Debug/LocalLMChat.app
LOCAL_LLM_KIT_PACKAGE_DIR := $(PROJECT_ROOT)/Packages/LocalLLMKit
LOCAL_LLM_MODEL_DOWNLOADER_PACKAGE_DIR := $(PROJECT_ROOT)/Packages/LocalLLMModelDownloader
LOCAL_LLM_CHAT_UI_PACKAGE_DIR := $(PROJECT_ROOT)/Packages/LocalLMChatUI
MLX_LM_TOKENIZERS_LOCAL_PACKAGE_DIR := $(PROJECT_ROOT)/Packages/MLXLMTokenizersLocal
SWIFT_TOKENIZERS_PACKAGE_DIR := $(PROJECT_ROOT)/Packages/swift-tokenizers

TUIST_MIN_VERSION ?= 4.162.1
MODEL_REPO ?= mlx-community/Llama-3.2-1B-Instruct-4bit
MODEL_NAME ?= $(notdir $(MODEL_REPO))
MODELS_DIR ?= $(HOME)/Documents/LocalLMChat/Models
MODEL_DIR := $(MODELS_DIR)/$(MODEL_NAME)
LEGACY_MODELS_DIR := $(PROJECT_ROOT)/Models
LEGACY_MODEL_DIR := $(LEGACY_MODELS_DIR)/$(MODEL_NAME)

LOG_DIR := $(PROJECT_ROOT)/.logs
MODEL_DOWNLOAD_LOG := $(LOG_DIR)/model-download.log
MODEL_DOWNLOAD_PID := $(LOG_DIR)/model-download.pid

HF_INSTALL_URL := https://hf.co/cli/install.sh
MODEL_STATE_SCRIPT := $(PROJECT_ROOT)/Scripts/model_directory_state.py

PROJECT_STATE_PATHS := \
	"$(PROJECT_ROOT)/LocalLMChat.xcodeproj" \
	"$(PROJECT_ROOT)/LocalLMChat.xcworkspace" \
	"$(PROJECT_ROOT)/.swiftpm" \
	"$(PROJECT_ROOT)/.package.resolved" \
	"$(PROJECT_ROOT)/Derived" \
	"$(PROJECT_ROOT)/.logs" \
	"$(APP_DERIVED_DATA)"

PACKAGE_STATE_PATHS := \
	"$(LOCAL_LLM_KIT_PACKAGE_DIR)/.build" \
	"$(LOCAL_LLM_KIT_PACKAGE_DIR)/.swiftpm" \
	"$(LOCAL_LLM_KIT_PACKAGE_DIR)/Package.resolved" \
	"$(LOCAL_LLM_MODEL_DOWNLOADER_PACKAGE_DIR)/.build" \
	"$(LOCAL_LLM_MODEL_DOWNLOADER_PACKAGE_DIR)/.swiftpm" \
	"$(LOCAL_LLM_CHAT_UI_PACKAGE_DIR)/.build" \
	"$(LOCAL_LLM_CHAT_UI_PACKAGE_DIR)/.swiftpm" \
	"$(LOCAL_LLM_CHAT_UI_PACKAGE_DIR)/Package.resolved" \
	"$(SWIFT_TOKENIZERS_PACKAGE_DIR)/.build" \
	"$(SWIFT_TOKENIZERS_PACKAGE_DIR)/.swiftpm" \
	"$(SWIFT_TOKENIZERS_PACKAGE_DIR)/Package.resolved" \
	"$(MLX_LM_TOKENIZERS_LOCAL_PACKAGE_DIR)/.build" \
	"$(MLX_LM_TOKENIZERS_LOCAL_PACKAGE_DIR)/.swiftpm"

.PHONY: help setup clear clean-package-state ensure-tuist ensure-python generate ensure-hf download-model download-model-bg model-status unit-test snapshot-test integration-test test run run_logic

help:
	@echo "Available targets:"
	@echo "  make setup             Install/update tools if needed, reset local state, generate the project, and download the default model"
	@echo "  make clear             Stop active downloads and remove generated project artifacts without touching models in Documents"
	@echo "  make generate          Generate the Tuist project"
	@echo "  make download-model    Download or resume the default lightweight MLX model into ~/Documents/LocalLMChat/Models"
	@echo "  make model-status      Show the status of the background model download"
	@echo "  make unit-test         Run Swift Package tests for LocalLLMKit and LocalLLMModelDownloader"
	@echo "  make snapshot-test     Run UI snapshot tests for LocalLMChatUI"
	@echo "  make integration-test  Run model integration tests against the generated Xcode project and default model"
	@echo "  make test              Run the full test suite: packages, UI snapshots, and model integration tests"
	@echo "  make run               Build and launch the macOS app without opening Xcode"

setup: ensure-tuist ensure-hf clean-package-state generate download-model
	@echo "Setup complete."
	@echo "Default model repo: $(MODEL_REPO)"
	@echo "Default model directory: $(MODEL_DIR)"
	@echo "Project generated and default model is ready."

clean-package-state:
	@rm -rf $(PROJECT_STATE_PATHS) $(PACKAGE_STATE_PATHS)
	@echo "Cleaned local package resolution state."

clear:
	@if [ -f "$(MODEL_DOWNLOAD_PID)" ] && kill -0 "$$(cat "$(MODEL_DOWNLOAD_PID)")" >/dev/null 2>&1; then \
		echo "Stopping background model download with PID $$(cat "$(MODEL_DOWNLOAD_PID)")..."; \
		kill "$$(cat "$(MODEL_DOWNLOAD_PID)")"; \
	else \
		echo "No active background model download."; \
	fi
	@rm -f "$(MODEL_DOWNLOAD_PID)" "$(MODEL_DOWNLOAD_LOG)"
	@rm -rf "$(LEGACY_MODELS_DIR)"
	@rm -rf $(PROJECT_STATE_PATHS) $(PACKAGE_STATE_PATHS)
	@echo "Cleared generated project artifacts and local caches. Models in Documents were left untouched."

ensure-tuist:
	@if command -v tuist >/dev/null 2>&1; then \
		version_ge() { \
			local left="$$1"; \
			local right="$$2"; \
			local IFS=.; \
			local i; \
			local left_parts=($$left); \
			local right_parts=($$right); \
			for ((i=$${#left_parts[@]}; i<$${#right_parts[@]}; i++)); do left_parts[i]=0; done; \
			for ((i=$${#right_parts[@]}; i<$${#left_parts[@]}; i++)); do right_parts[i]=0; done; \
			for ((i=0; i<$${#left_parts[@]}; i++)); do \
				if ((10#$${left_parts[i]} > 10#$${right_parts[i]})); then return 0; fi; \
				if ((10#$${left_parts[i]} < 10#$${right_parts[i]})); then return 1; fi; \
			done; \
			return 0; \
		}; \
		current_version="$$(tuist version 2>/dev/null | awk 'NR==1 { print $$1 }')"; \
		if [ -z "$$current_version" ]; then \
			echo "error: Tuist is installed, but its version could not be determined."; \
			exit 1; \
		fi; \
		if version_ge "$$current_version" "$(TUIST_MIN_VERSION)"; then \
			echo "Tuist already installed: $$(command -v tuist) (version $$current_version)"; \
		elif command -v brew >/dev/null 2>&1; then \
			echo "Updating Tuist from $$current_version to >= $(TUIST_MIN_VERSION) with Homebrew..."; \
			brew tap tuist/tuist; \
			brew upgrade --formula tuist || brew install --formula tuist; \
		elif command -v mise >/dev/null 2>&1; then \
			echo "Updating Tuist from $$current_version to >= $(TUIST_MIN_VERSION) with mise..."; \
			mise use -g tuist@$(TUIST_MIN_VERSION); \
		else \
			echo "error: Tuist $$current_version is older than required $(TUIST_MIN_VERSION), and neither Homebrew nor mise is available for upgrade."; \
			exit 1; \
		fi; \
	elif command -v brew >/dev/null 2>&1; then \
		echo "Installing Tuist with Homebrew..."; \
		brew tap tuist/tuist; \
		brew install --formula tuist; \
	elif command -v mise >/dev/null 2>&1; then \
		echo "Installing Tuist with mise..."; \
		mise use -g tuist@latest; \
	else \
		echo "error: Tuist is not installed and neither Homebrew nor mise is available."; \
		exit 1; \
	fi

generate:
	@test -f "$(PROJECT_FILE)" || (echo "error: Project.swift not found in $(PROJECT_ROOT)"; exit 1)
	@tuist generate

unit-test:
	@swift test --package-path "$(LOCAL_LLM_KIT_PACKAGE_DIR)"
	@swift test --package-path "$(LOCAL_LLM_MODEL_DOWNLOADER_PACKAGE_DIR)"

snapshot-test:
	@LOCAL_LLM_RUN_SNAPSHOTS=1 swift test --package-path "$(LOCAL_LLM_CHAT_UI_PACKAGE_DIR)"

integration-test:
	@test -f "$(PROJECT_ROOT)/LocalLMChat.xcodeproj/project.pbxproj" || (echo "error: LocalLMChat.xcodeproj is missing. Run 'make generate' or 'make setup' first."; exit 1)
	@if ! python3 "$(MODEL_STATE_SCRIPT)" first-complete "$(MODEL_DIR)" "$(LEGACY_MODEL_DIR)" >/dev/null; then \
		echo "error: Default model is missing or incomplete at $(MODEL_DIR). Run 'make setup' or 'make download-model' first."; \
		exit 1; \
	fi
	@xcodebuild test \
		-project "$(PROJECT_ROOT)/LocalLMChat.xcodeproj" \
		-scheme "LocalLMChat" \
		-destination 'platform=macOS' \
		-derivedDataPath /tmp/LocalLMChatProjectTestsDerivedData \
		CODE_SIGNING_ALLOWED=NO

test: unit-test snapshot-test integration-test
	@echo "Full test suite passed."

run_logic: ensure-tuist generate
	@xcodebuild build \
		-project "$(XCODE_PROJECT)" \
		-scheme "$(XCODE_SCHEME)" \
		-destination 'platform=macOS' \
		-derivedDataPath "$(APP_DERIVED_DATA)" \
		CODE_SIGNING_ALLOWED=NO
	@echo "Built app: $(APP_BUNDLE)"

run: run_logic
	@test -d "$(APP_BUNDLE)" || (echo "error: App bundle not found at $(APP_BUNDLE)"; exit 1)
	@open -n "$(APP_BUNDLE)"
	@echo "Launched app: $(APP_BUNDLE)"

ensure-python:
	@if command -v python3 >/dev/null 2>&1 && python3 -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)'; then \
		echo "Python already suitable: $$(python3 --version 2>&1)"; \
	elif command -v brew >/dev/null 2>&1; then \
		echo "Installing Python 3.10+ with Homebrew..."; \
		brew install python; \
	else \
		echo "error: Python 3.10+ is required to install the Hugging Face CLI, and Homebrew is unavailable."; \
		exit 1; \
	fi

ensure-hf: ensure-python
	@if command -v hf >/dev/null 2>&1; then \
		echo "hf already installed: $$(command -v hf)"; \
	else \
		echo "Installing Hugging Face CLI..."; \
		curl -LsSf "$(HF_INSTALL_URL)" | bash; \
	fi

download-model: ensure-hf
	@mkdir -p "$(MODELS_DIR)" "$(LOG_DIR)"
	@echo "Downloading or resuming $(MODEL_REPO) into $(MODEL_DIR)..."; \
	hf download "$(MODEL_REPO)" --local-dir "$(MODEL_DIR)"

download-model-bg:
	@mkdir -p "$(MODELS_DIR)" "$(LOG_DIR)"
	@if python3 "$(MODEL_STATE_SCRIPT)" first-complete "$(MODEL_DIR)" "$(LEGACY_MODEL_DIR)" >/dev/null; then \
			echo "Model already downloaded."; \
		elif [ -f "$(MODEL_DOWNLOAD_PID)" ] && kill -0 "$$(cat "$(MODEL_DOWNLOAD_PID)")" >/dev/null 2>&1; then \
			echo "Model download already running with PID $$(cat "$(MODEL_DOWNLOAD_PID)")"; \
		echo "Log: $(MODEL_DOWNLOAD_LOG)"; \
	else \
		echo "Starting background model download for $(MODEL_REPO)..."; \
		nohup $(SHELL) -lc 'cd "$(PROJECT_ROOT)" && make download-model' >"$(MODEL_DOWNLOAD_LOG)" 2>&1 & echo $$! >"$(MODEL_DOWNLOAD_PID)"; \
		echo "Download started."; \
		echo "PID file: $(MODEL_DOWNLOAD_PID)"; \
		echo "Log file: $(MODEL_DOWNLOAD_LOG)"; \
	fi

model-status:
	@READY_DIR="$$(python3 "$(MODEL_STATE_SCRIPT)" first-complete "$(MODEL_DIR)" "$(LEGACY_MODEL_DIR)" 2>/dev/null)"; \
	if [ -n "$$READY_DIR" ]; then \
			echo "Model is ready: $$READY_DIR"; \
		elif [ -f "$(MODEL_DOWNLOAD_PID)" ] && kill -0 "$$(cat "$(MODEL_DOWNLOAD_PID)")" >/dev/null 2>&1; then \
			echo "Model download is running with PID $$(cat "$(MODEL_DOWNLOAD_PID)")"; \
			echo "Tail the log with:"; \
			echo "  tail -f $(MODEL_DOWNLOAD_LOG)"; \
	elif [ -d "$(MODEL_DIR)" ] || [ -d "$(LEGACY_MODEL_DIR)" ]; then \
			echo "Model files are present but incomplete."; \
			echo "Run: make download-model"; \
	else \
		echo "Model is not downloaded yet."; \
		echo "Run: make download-model"; \
	fi

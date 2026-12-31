.PHONY: all generate test build build-only dmg install reset-ql clean clean-derived

DERIVED_ROOT := $(HOME)/Library/Developer/Xcode/DerivedData/DevLook-Build
SWIFTPM_SCRATCH := $(DERIVED_ROOT)/swift-build
SWIFTPM_CACHE := $(HOME)/Library/Caches/org.swift.swiftpm

all: test build

generate:
	python3 scripts/generate_project.py

# Uses shared global SwiftPM cache & out-of-repo DerivedData scratch path (keeps repo < 5 MB)
test:
	swift test --package-path Packages/DevLookCore --scratch-path "$(SWIFTPM_SCRATCH)" --cache-path "$(SWIFTPM_CACHE)"

# Incremental arm64 Release build + atomic deployment to /Applications/DevLook.app
build:
	./scripts/build.sh

# Pure build to ./dist/DevLook.app without touching /Applications
build-only:
	./scripts/build.sh --no-install

# Package arm64 Release DMG, ZIP, and SHA256SUMS.txt into ./dist/
dmg:
	./scripts/package_dmg.sh

install: build

reset-ql:
	killall CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
	pluginkit -e use -i com.devlook.app.CodePreviewExtension
	pluginkit -e use -i com.devlook.app.MarkdownPreviewExtension
	qlmanage -r

clean:
	rm -rf dist build .build Packages/*/.build

clean-derived: clean
	rm -rf "$(DERIVED_ROOT)" $(HOME)/Library/Developer/Xcode/DerivedData/DevLook-*

.PHONY: all generate test build build-universal build-only install reset-ql clean clean-derived

HOST_ARCH := $(shell uname -m)

all: test build

generate:
	python3 scripts/generate_project.py

# Uses shared global SwiftPM cache & scratch path outside the repo (keeps project directory ~2 MB)
SWIFTPM_CACHE := $(HOME)/Library/Caches/org.swift.swiftpm
SWIFTPM_SCRATCH := $(HOME)/Library/Developer/Xcode/DerivedData/DevLookCore-SwiftPM

test:
	swift test --package-path Packages/DevLookCore --scratch-path "$(SWIFTPM_SCRATCH)" --cache-path "$(SWIFTPM_CACHE)"

# Builds native-arch Release DevLook.app and installs to /Applications/DevLook.app
build:
	./scripts/build.sh

# Builds Universal Binary (arm64 + x86_64) for public distribution
build-universal:
	./scripts/build.sh --universal

build-only:
	./scripts/build.sh --no-install

install: build

reset-ql:
	killall CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
	pluginkit -e use -i com.devlook.app.CodePreviewExtension
	pluginkit -e use -i com.devlook.app.MarkdownPreviewExtension
	qlmanage -r

# Removes any legacy local build folders inside the project directory
clean:
	rm -rf build Packages/DevLookCore/.build

# Cleans Xcode's DerivedData and SwiftPM scratch for DevLook as well
clean-derived: clean
	rm -rf "$(SWIFTPM_SCRATCH)"
	xcodebuild clean -project DevLook.xcodeproj -scheme DevLook -configuration Release

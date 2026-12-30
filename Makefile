.PHONY: all generate test build build-only install reset-ql clean clean-derived

HOST_ARCH := $(shell uname -m)

all: test build

generate:
	python3 scripts/generate_project.py

# Uses Xcode's shared DerivedData & global SwiftPM cache (no duplicate .build folder inside repo)
test:
	xcodebuild test -project DevLook.xcodeproj -scheme DevLookCore -destination "platform=macOS,arch=$(HOST_ARCH)"

# Builds Release DevLook.app and automatically installs it to /Applications/DevLook.app
build:
	./scripts/build.sh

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

# Cleans Xcode's DerivedData for DevLook as well
clean-derived: clean
	xcodebuild clean -project DevLook.xcodeproj -scheme DevLook -configuration Release

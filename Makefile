.PHONY: all generate test build install reset-ql clean

DERIVED_DATA := build/DerivedData
RELEASE_APP := $(DERIVED_DATA)/Build/Products/Release/DevLook.app
LSREGISTER := /System/Library/Frameworks/CoreServices.framework/Versions/Current/Frameworks/LaunchServices.framework/Versions/Current/Support/lsregister

all: test build

generate:
	python3 scripts/generate_project.py

test:
	cd Packages/DevLookCore && swift test

build:
	xcodebuild -project DevLook.xcodeproj -scheme DevLook -configuration Release -derivedDataPath $(DERIVED_DATA) build

install: build
	rm -rf /Applications/DevLook.app
	cp -R $(RELEASE_APP) /Applications/DevLook.app
	$(LSREGISTER) -u $(RELEASE_APP) 2>/dev/null || true
	$(LSREGISTER) -f -R -trusted /Applications/DevLook.app
	killall CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
	pluginkit -e use -i com.devlook.app.CodePreviewExtension
	pluginkit -e use -i com.devlook.app.MarkdownPreviewExtension
	qlmanage -r
	@echo "Installed /Applications/DevLook.app and activated Quick Look extensions."

reset-ql:
	killall CodePreviewExtension MarkdownPreviewExtension 2>/dev/null || true
	pluginkit -e use -i com.devlook.app.CodePreviewExtension
	pluginkit -e use -i com.devlook.app.MarkdownPreviewExtension
	qlmanage -r

clean:
	rm -rf build Packages/DevLookCore/.build

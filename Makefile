.PHONY: all generate test build build-only install reset-ql clean

all: test build

generate:
	python3 scripts/generate_project.py

test:
	cd Packages/DevLookCore && swift test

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

clean:
	rm -rf build Packages/DevLookCore/.build

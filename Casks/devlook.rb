cask "devlook" do
  arch arm: "arm64"

  version "1.1.0"
  sha256 :no_check

  url "https://github.com/ShiFangJuMie/DevLook/releases/download/v#{version}/DevLook-#{version}-#{arch}.dmg"
  name "DevLook"
  desc "Native Quick Look for developers on macOS 15+ (code, dotfiles, wrappers, JSON, notebooks & Markdown)"
  homepage "https://github.com/ShiFangJuMie/DevLook"

  depends_on macos: ">= :sequoia"
  depends_on arch: :arm64

  app "DevLook.app"

  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-cr", "#{appdir}/DevLook.app"],
                   sudo: false
  end

  uninstall quit: [
    "com.devlook.app",
    "com.devlook.app.CodePreviewExtension",
    "com.devlook.app.MarkdownPreviewExtension",
  ]

  zap trash: [
    "~/Library/Containers/com.devlook.app",
    "~/Library/Containers/com.devlook.app.CodePreviewExtension",
    "~/Library/Containers/com.devlook.app.MarkdownPreviewExtension",
    "~/Library/Group Containers/group.com.devlook.shared",
  ]

  caveats <<~EOS
    DevLook is ad-hoc signed without an Apple Developer ID certificate.
    If macOS blocks the first launch, run:
      xattr -cr /Applications/DevLook.app

    Launch DevLook once, then enable its Quick Look extensions in:
      System Settings → General → Login Items & Extensions → Quick Look
    You can also flush Finder's preview cache with:
      qlmanage -r
  EOS
end

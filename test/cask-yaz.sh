#!/usr/bin/env bash
# Keceli Mağaza'nın ürettiği biçimde, yerel dmg'yi gösteren cask yazar (denemeler için).
# Kullanım: test/cask-yaz.sh <dmg> <sürüm>
set -euo pipefail
cat <<CASK
cask "super-arama" do
  version "$2"
  sha256 "$(shasum -a 256 "$1" | cut -d' ' -f1)"

  url "file://$1"
  name "Super Arama"
  desc "Sağ Command ile açılan uygulama ve dosya arama kutusu"
  homepage "https://github.com/a-guer/super-arama"

  depends_on macos: :tahoe

  app "Super Arama.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/Super Arama.app"],
        writable_paths: ["Super Arama.app"],
        writable_base:  :appdir
  end

  zap trash: [
    "~/Library/LaunchAgents/me.guer.super-arama.plist",
    "~/Library/Preferences/me.guer.super-arama.plist",
  ]

  caveats "Kurulumu bitirmek için Super Arama'yı bir kez açın: open -a 'Super Arama'"
end
CASK

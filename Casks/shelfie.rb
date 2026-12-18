cask "shelfie" do
  version "0.2.0"
  sha256 "4dc8e45eb16ef98f4bfd7a14240aa417de6ba19b7d26341e003e1a27255a4757"

  url "https://github.com/zeaiso/shelfie/releases/download/v#{version}/Shelfie-#{version}.zip"
  name "Shelfie"
  desc "Make, see and keep your terminal shortcuts in one place"
  homepage "https://zeaiso.github.io/shelfie/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :sonoma

  app "Shelfie.app"

  zap trash: [
    "~/.config/fish/conf.d/shelfie.fish",
    "~/.shelfie.sh",
    "~/Library/Application Support/Shelfie",
    "~/Library/Preferences/io.github.zeaiso.shelfie.plist",
  ]
end

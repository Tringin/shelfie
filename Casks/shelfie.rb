cask "shelfie" do
  version "0.1.0"
  sha256 "ea219e63b9925a4ec4e0a54fa177938f63732d210069f29bd97a67766791d913"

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

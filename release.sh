#!/bin/bash
# Builds a signed and notarized Shelfie for a GitHub release:
#   dist/Shelfie-<version>.dmg  drag to Applications
#   dist/Shelfie-<version>.zip  the same app zipped
#
# Usage: ./release.sh 1.0.0
#
# Needs Xcode, a "Developer ID Application" certificate and stored notary credentials:
#   xcrun notarytool store-credentials shelfie --apple-id you@example.com --team-id TEAMID
# For a quick local test without any of that: SIGN_IDENTITY=- SKIP_NOTARIZE=1 ./release.sh 0.0.0
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${1:?Usage: ./release.sh 1.0.0}"
BUILD_NUMBER="$(git rev-list --count HEAD)"
PROFILE="${NOTARY_PROFILE:-shelfie}"
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning \
  | grep -o '"Developer ID Application: [^"]*"' | head -1 | tr -d '"' || true)}"
if [[ -z "$IDENTITY" ]]; then
  echo "No Developer ID Application certificate found."
  echo "Create one in Xcode: Settings, Accounts, Manage Certificates, plus, Developer ID Application."
  exit 1
fi

if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p 2>/dev/null)" != *Xcode*.app* ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

echo "Building Shelfie $VERSION ($BUILD_NUMBER), signing as: $IDENTITY"
rm -rf dist build/ReleaseData
mkdir -p dist
xcodebuild -project Shelfie.xcodeproj -scheme Shelfie -configuration Release \
  -derivedDataPath build/ReleaseData -destination 'generic/platform=macOS' \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO -quiet build

APP="dist/Shelfie.app"
cp -R build/ReleaseData/Build/Products/Release/Shelfie.app "$APP"
cp Support/AppIcon.icns "$APP/Contents/Resources/"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$BUILD_NUMBER" "$APP/Contents/Info.plist"

sign() {
  if [[ "$IDENTITY" == "-" ]]; then
    codesign --force --sign - "$@"
  else
    codesign --force --options runtime --timestamp --sign "$IDENTITY" "$@"
  fi
}
sign --entitlements Support/Shelfie.entitlements "$APP"
codesign --verify --strict --verbose=1 "$APP"

notarize() {
  [[ "${SKIP_NOTARIZE:-}" == "1" ]] && { echo "Skipping notarization for $1"; return; }
  xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait
}

# Notarize the app, then staple the ticket so it opens without a warning even offline.
ditto -c -k --keepParent "$APP" dist/notarize.zip
notarize dist/notarize.zip
rm dist/notarize.zip
[[ "${SKIP_NOTARIZE:-}" == "1" ]] || xcrun stapler staple "$APP"

# Zip
ditto -c -k --keepParent "$APP" "dist/Shelfie-$VERSION.zip"

# Disk image with a shortcut to Applications to drag the app onto
STAGE="$(mktemp -d)"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Shelfie" -srcfolder "$STAGE" -ov -format UDZO -quiet "dist/Shelfie-$VERSION.dmg"
rm -rf "$STAGE"
sign "dist/Shelfie-$VERSION.dmg"
notarize "dist/Shelfie-$VERSION.dmg"
[[ "${SKIP_NOTARIZE:-}" == "1" ]] || xcrun stapler staple "dist/Shelfie-$VERSION.dmg"

if [[ "${SKIP_NOTARIZE:-}" != "1" ]]; then
  spctl --assess --type execute --verbose "$APP"
fi

echo
echo "Done:"
(cd dist && shasum -a 256 "Shelfie-$VERSION.dmg" "Shelfie-$VERSION.zip")

# Remember the version in the source too, so local builds (./build.sh) know which version they are.
plutil -replace CFBundleShortVersionString -string "$VERSION" "$(dirname "$0")/Support/Info.plist"

# Homebrew: point the cask at this version (the zip is what brew downloads).
CASK="$(dirname "$0")/Casks/shelfie.rb"
if [[ -f "$CASK" ]]; then
  SHA="$(shasum -a 256 "dist/Shelfie-$VERSION.zip" | cut -d' ' -f1)"
  sed -i '' -E "s/^  version \".*\"/  version \"$VERSION\"/; s/^  sha256 \".*\"/  sha256 \"$SHA\"/" "$CASK"
  echo
  echo "Updated Casks/shelfie.rb and Support/Info.plist to $VERSION. Commit and push them once the GitHub release is up."
fi

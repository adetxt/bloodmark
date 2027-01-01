#!/bin/sh
# Builds build/bloodmark.app, which Finder can open.
set -eu
cd "$(dirname "$0")"
export PATH="$HOME/.blood/bin:$PATH"
app=build/bloodmark.app/Contents
# The first `version` in package.blood is the app's own.
version=$(sed -n 's/^ *version: "\(.*\)".*/\1/p' package.blood | head -n 1)
[ -n "$version" ] || { echo "no version in package.blood" >&2; exit 1; }
mkdir -p "$app/MacOS" "$app/Resources"
cp licenses/lucide.txt "$app/Resources/lucide-license.txt"
cp licenses/openmono.txt "$app/Resources/openmono-license.txt"
cp licenses/anton.txt "$app/Resources/anton-license.txt"
rm -rf "$app/Resources/fonts"
cp fonts/fonts.zst "$app/Resources/fonts.zst"
cp icon/bloodmark.icns "$app/Resources/bloodmark.icns"
blood build bloodmark.main --release --opt z --lto full -o "$app/MacOS/bloodmark"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>bloodmark</string>
<key>CFBundleIconFile</key><string>bloodmark</string>
<key>CFBundleIdentifier</key><string>local.bloodmark</string>
<key>CFBundleName</key><string>bloodmark</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSFileProviderDomainUsageDescription</key><string>bloodmark reads and saves the notes in your vault.</string>
<key>NSDocumentsFolderUsageDescription</key><string>bloodmark reads and saves the notes in your vault.</string>
</dict></plist>
PLIST
codesign --force --sign - build/bloodmark.app

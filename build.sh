#!/bin/bash
# Builds build/zStore.ipa: LiveContainer with AltStore in the slot it reserves for SideStore.
# To update LiveContainer, change the three LC_ values below. LC_IPA can also point to a local LiveContainer+SideStore.ipa for testing.
set -euo pipefail
cd "$(dirname "$0")"

# LiveContainer replaces its nightly builds, so the one we use is mirrored in this repository's releases.
LC_VERSION=3.8.18-527ea7e
LC_URL="https://github.com/RazvanO2/zStore/releases/download/livecontainer-$LC_VERSION/LiveContainer-$LC_VERSION.ipa"
LC_SHA256=c240af93c151cb488265b1432f85227e557555b5ef374a3f5560f77bd357afe9

DYLIBIFY_URL=https://github.com/LiveContainer/dylibify/releases/download/1.0/dylibify
DYLIBIFY_SHA256=6d23f6a2fc4d8442f87caa1161aebe6ecaafd0e8c41ce205da007efb04fc82c7

# xcode-select may point to the Command Line Tools, which can't build iOS apps.
if [[ -z "${DEVELOPER_DIR:-}" ]] && ! xcodebuild -version &>/dev/null; then
	export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

fetch() { # url sha256 destination
	if [[ ! -f "$3" ]]; then
		curl -fL --progress-bar -o "$3.tmp" "$1"
		mv "$3.tmp" "$3"
	fi
	if ! echo "$2  $3" | shasum -a 256 -c - >/dev/null 2>&1; then
		echo "error: $3 doesn't have the expected checksum. Delete it and try again." >&2
		exit 1
	fi
}

plist() { /usr/libexec/PlistBuddy -c "$1" "$2"; }

CACHE=build/cache
DYLIBIFY="$CACHE/dylibify"
mkdir -p "$CACHE"
if [[ -z "${LC_IPA:-}" ]]; then
	LC_IPA="$CACHE/LiveContainer-$LC_VERSION.ipa"
	fetch "$LC_URL" "$LC_SHA256" "$LC_IPA"
fi
fetch "$DYLIBIFY_URL" "$DYLIBIFY_SHA256" "$DYLIBIFY"
chmod +x "$DYLIBIFY"

echo "==> Building AltStore (log: build/xcodebuild.log)"
# The prefix map keeps this folder's path, which may contain your name, out of __FILE__.
if ! xcodebuild -workspace AltStore.xcworkspace -scheme AltStore -configuration Release \
	-destination 'generic/platform=iOS' -derivedDataPath build/dd \
	CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO \
	OTHER_CFLAGS="\$(inherited) \"-ffile-prefix-map=$PWD=.\"" build >build/xcodebuild.log 2>&1; then
	grep -E '^/.*error:|^ld: |^Undefined' build/xcodebuild.log | sort -u >&2 || tail -20 build/xcodebuild.log >&2
	exit 1
fi

echo "==> Packaging"
STAGE=build/stage
rm -rf "$STAGE"
mkdir -p "$STAGE"
unzip -q "$LC_IPA" -d "$STAGE"

APP="$STAGE/Payload/LiveContainer.app"
STORE="$APP/Frameworks/SideStoreApp.framework"

cp "$STORE/LCAppInfo.plist" "$STAGE/"
rm -rf "$STORE"
cp -R build/dd/Build/Products/Release-iphoneos/AltStore.app "$STORE"
mv "$STAGE/LCAppInfo.plist" "$STORE/"

# LiveContainer loads the store with dlopen(), which doesn't accept executables.
"$DYLIBIFY" "$STORE/AltStore" "$STAGE/AltStore.dylib" >/dev/null
mv "$STAGE/AltStore.dylib" "$STORE/AltStore"

# Debug symbols also contain this folder's path.
for binary in "$STORE/AltStore" "$STORE"/Frameworks/*.framework; do
	[[ -d "$binary" ]] && binary="$binary/$(basename "$binary" .framework)"
	xcrun strip -S "$binary" 2>/dev/null
done
codesign -f -s - "$STORE/AltStore" "$STORE"/Frameworks/*.framework

VERSION="$(plist 'Print :ZSVersion' "$STORE/Info.plist")"
plist 'Set :CFBundleDisplayName zStore' "$STORE/Info.plist" 2>/dev/null || plist 'Add :CFBundleDisplayName string zStore' "$STORE/Info.plist"
# iloader only provides the signing certificate to an embedded store with this identifier.
plist 'Set :CFBundleIdentifier com.SideStore.SideStore' "$STORE/Info.plist"
# Placeholders that AltServer replaces but iloader doesn't.
plist 'Delete :ALTDeviceID' "$STORE/Info.plist"
plist 'Delete :ALTServerID' "$STORE/Info.plist"

# Neither AltStore's nor SideStore's widget can read the embedded AltStore's data, and each one costs an App ID.
rm -rf "$STORE/PlugIns" "$APP/PlugIns/LiveWidgetExtension.appex"

# iOS only allows discovering AltServer if its Bonjour service is declared.
plist 'Add :NSBonjourServices: string _altserver._tcp' "$APP/Info.plist"
plist 'Add :NSBonjourServices: string _altserver._tcp' "$APP/PlugIns/LiveProcess.appex/Info.plist"
plist 'Set :NSLocalNetworkUsageDescription zStore needs this to find AltServer. Apps you run in LiveContainer may use it too.' "$APP/Info.plist"

plist 'Set :CFBundleDisplayName zStore' "$APP/Info.plist"

# LiveContainer's icon is compiled into its asset catalog, so use image files instead. iOS prefers the catalog unless we remove its name.
ICON=AltStore/Resources/Icons.xcassets/AppIcon.appiconset/zStore.png
for icon in 60x60@2x:120 60x60@3x:180 76x76@2x~ipad:152 83.5x83.5@2x~ipad:167; do
	sips -z "${icon#*:}" "${icon#*:}" "$ICON" --out "$APP/zStoreIcon${icon%:*}.png" >/dev/null
done
plist 'Delete :CFBundleIconName' "$APP/Info.plist"
for icons in CFBundleIcons CFBundleIcons~ipad; do
	plist "Delete :$icons:CFBundlePrimaryIcon" "$APP/Info.plist"
	plist "Add :$icons:CFBundlePrimaryIcon:CFBundleIconFiles array" "$APP/Info.plist"
	plist "Add :$icons:CFBundlePrimaryIcon:CFBundleIconFiles: string zStoreIcon60x60" "$APP/Info.plist"
done
plist 'Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles: string zStoreIcon76x76' "$APP/Info.plist"
plist 'Add :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconFiles: string zStoreIcon83.5x83.5' "$APP/Info.plist"

# AltStore re-caches the installed app only when its version changes.
plist "Set :CFBundleVersion $(plist 'Print :CFBundleVersion' "$APP/Info.plist").$(date +%y%m%d%H%M)" "$APP/Info.plist"
plist 'Set :PreferenceSpecifiers:3:Title Open zStore' "$APP/Settings.bundle/Root.plist"

# LiveContainer calls the embedded store SideStore. Texts about SideStore itself use other keys.
python3 - "$APP"/*.lproj/Localizable.strings <<'EOF'
import plistlib, sys

for path in sys.argv[1:]:
    with open(path, "rb") as file:
        strings = plistlib.load(file)
    for key, value in strings.items():
        if "builtinsidestore" in key.lower():
            strings[key] = value.replace("Built-in SideStore", "zStore").replace("built-in SideStore", "zStore").replace("SideStore", "zStore")
    with open(path, "wb") as file:
        plistlib.dump(strings, file, fmt=plistlib.FMT_BINARY)
EOF

rm -rf "$APP/_CodeSignature" build/zStore.ipa

if LEAKS="$(grep -rlaF -e "$HOME" -e "$PWD" "$STORE")"; then
	echo "error: These files contain the path of your home or build folder:" >&2
	echo "$LEAKS" >&2
	exit 1
fi

(cd "$STAGE" && zip -qryX ../zStore.ipa Payload)

echo "==> build/zStore.ipa: zStore $VERSION ($(du -h build/zStore.ipa | cut -f1 | xargs), LiveContainer $(plist 'Print :CFBundleShortVersionString' "$APP/Info.plist") $(plist 'Print :LCVersionInfo' "$APP/Info.plist"))"

#!/bin/bash
# Builds build/zStore.ipa: LiveContainer's nightly build with AltStore in the slot it reserves for SideStore.
# Set LC_IPA to use a specific LiveContainer+SideStore.ipa instead of the cached nightly. Delete build/cache to fetch a newer one.
set -euo pipefail
cd "$(dirname "$0")"

# xcode-select may point to the Command Line Tools, which can't build iOS apps.
if [[ -z "${DEVELOPER_DIR:-}" ]] && ! xcodebuild -version &>/dev/null; then
	export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

CACHE=build/cache
LC_IPA="${LC_IPA:-$CACHE/LiveContainer+SideStore.ipa}"
DYLIBIFY="$CACHE/dylibify"
DYLIBIFY_SHA256=6d23f6a2fc4d8442f87caa1161aebe6ecaafd0e8c41ce205da007efb04fc82c7

fetch() { # url destination
	[[ -f "$2" ]] && return
	curl -fL --progress-bar -o "$2.tmp" "$1"
	mv "$2.tmp" "$2"
}

plist() { /usr/libexec/PlistBuddy -c "$1" "$2"; }

mkdir -p "$CACHE"
fetch "https://github.com/LiveContainer/LiveContainer/releases/download/nightly/LiveContainer+SideStore.ipa" "$LC_IPA"
fetch "https://github.com/LiveContainer/dylibify/releases/download/1.0/dylibify" "$DYLIBIFY"
echo "$DYLIBIFY_SHA256  $DYLIBIFY" | shasum -a 256 -c - >/dev/null
chmod +x "$DYLIBIFY"

echo "==> Building AltStore (log: build/xcodebuild.log)"
if ! xcodebuild -workspace AltStore.xcworkspace -scheme AltStore -configuration Release \
	-destination 'generic/platform=iOS' -derivedDataPath build/dd \
	CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO build >build/xcodebuild.log 2>&1; then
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
"$DYLIBIFY" "$STORE/AltStore" "$STAGE/AltStore.dylib"
codesign -f -s - "$STAGE/AltStore.dylib"
mv "$STAGE/AltStore.dylib" "$STORE/AltStore"
find "$STORE/Frameworks" -maxdepth 1 -name '*.framework' -exec codesign -f -s - {} +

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

plist 'Set :CFBundleDisplayName zStore' "$APP/Info.plist"
# AltStore re-caches the installed app only when its version changes.
plist "Set :CFBundleVersion $(plist 'Print :CFBundleVersion' "$APP/Info.plist").$(date +%y%m%d%H%M)" "$APP/Info.plist"
plist 'Set :PreferenceSpecifiers:3:Title Open AltStore' "$APP/Settings.bundle/Root.plist"

rm -rf "$APP/_CodeSignature" build/zStore.ipa
(cd "$STAGE" && zip -qryX ../zStore.ipa Payload)

echo "==> build/zStore.ipa ($(du -h build/zStore.ipa | cut -f1 | xargs), LiveContainer $(plist 'Print :CFBundleShortVersionString' "$APP/Info.plist") $(plist 'Print :LCVersionInfo' "$APP/Info.plist"))"

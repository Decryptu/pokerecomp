#!/usr/bin/env bash
# Exports the macOS zip and the unsigned IPA into dist/, from the project in the
# current directory. The release workflow and tools/release_from_mac.sh share it.
#
# Usage: GODOT=<binary> tools/build_apple.sh <version> <dir with the macOS and iOS templates>
# HOME decides where Godot looks for its stock templates, which must be there.
set -euo pipefail

v="${1:?version}"
templates="${2:?template directory}"
: "${GODOT:?the Godot binary}"
pin() { sed -n "s/^  $1: //p" .github/workflows/release.yml; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail() { echo "::error::$1"; exit 1; }

echo "templates"
installed="$HOME/Library/Application Support/Godot/export_templates/$(pin GODOT_TEMPLATE_DIR)"
cp -f "$templates/macos.zip" "$installed/macos.zip"
# iOS replaces one static library inside the stock template archive.
slice=libgodot.ios.release.xcframework/ios-arm64
mkdir -p "$work/ios/$slice"
cp "$templates/libgodot.ios.release.a" "$work/ios/$slice/libgodot.a"
( cd "$work/ios" && zip -q "$installed/ios.zip" "$slice/libgodot.a" )

# iOS has no system picker at this pin; the exporter silently skips absent plugin libraries.
echo "iOS plugins"
if [ ! -d .references/godot/.git ]; then
	git init -q .references/godot
	git -C .references/godot remote add origin https://github.com/godotengine/godot.git
	git -C .references/godot fetch -q --depth 1 origin "$(pin GODOT_COMMIT)"
	git -C .references/godot checkout -q FETCH_HEAD
fi
# A plain engine checkout lacks these generated headers.
( cd .references/godot && scons platform=ios target=template_debug arch=arm64 \
	core/extension/gdextension_interface.gen.h \
	core/extension/ext_wrappers.gen.h \
	core/disabled_classes.gen.h )
tools/build_ios_plugin.sh

echo "import"
GODOT_CAP=900 tools/ci_godot.sh "$GODOT" --headless --editor --path . --quit
[ -d .godot ] || fail "import produced no .godot"

# Ad-hoc signing requires no Apple account; Gatekeeper prompts on first launch.
echo "macOS"
mkdir -p dist build/ios
GODOT_CAP=1200 tools/ci_godot.sh "$GODOT" --headless --path . \
	--export-release "macOS" "dist/pokerecomp-${v}-macos.zip"
[ -s "dist/pokerecomp-${v}-macos.zip" ] || fail "no macOS zip"

# Sideloaders sign the IPA for each player; published IPAs must contain no maintainer identity.
echo "iOS"
sed -i '' 's/app_store_team_id=""/app_store_team_id="0000000000"/' export_presets.cfg
GODOT_CAP=1200 tools/ci_godot.sh "$GODOT" --headless --path . \
	--export-release "iOS" build/ios/pokerecomp.ipa
git checkout export_presets.cfg
xcodebuild -project build/ios/pokerecomp.xcodeproj -scheme pokerecomp \
	-configuration Release -sdk iphoneos -derivedDataPath "$work/dd" \
	CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
app="$work/dd/Build/Products/Release-iphoneos/pokerecomp.app"
[ -d "$app" ] || fail "no built .app"
# The debug map only names folders of the machine that built it.
xcrun strip -S "$app/pokerecomp"
# Remove unused permission descriptions from the generated Info.plist.
for key in NSCameraUsageDescription NSMicrophoneUsageDescription NSPhotoLibraryUsageDescription; do
	/usr/libexec/PlistBuddy -c "Delete :$key" "$app/Info.plist" 2>/dev/null || true
done
plutil -lint "$app/Info.plist"
mkdir -p "$work/ipa/Payload"
cp -R "$app" "$work/ipa/Payload/"
ipa="$PWD/dist/pokerecomp-${v}-ios.ipa"
rm -f "$ipa"
( cd "$work/ipa" && zip -qry "$ipa" Payload )

# The preset can claim a plugin whose binary the exporter dropped.
# Avoid `grep -q` on a pipe: early closure triggers SIGPIPE under `pipefail`.
for symbol in NativeFilePicker NativePower; do
	found=$(strings -a "$app/pokerecomp" | grep -c "$symbol" || true)
	[ "$found" -gt 0 ] || fail "the IPA carries no $symbol; the plugin did not link"
	echo "$symbol ✓ ($found)"
done
signed=$(unzip -l "$ipa" | grep -cE 'mobileprovision|_CodeSignature' || true)
[ "$signed" -eq 0 ] || fail "the IPA is signed; it must not be"
echo "unsigned ✓"
ls -lh dist

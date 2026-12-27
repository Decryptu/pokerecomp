#!/usr/bin/env bash
# Finishes a release on this Mac when GitHub has no macOS machine free: builds
# the macOS and iOS files from the tag and joins them to the ones the release
# workflow built. The Mac is never registered as a runner, so no pull request
# can run code on it.
#
# Usage: tools/release_from_mac.sh <version> [--publish]
# Without --publish it only builds, and says where the files are.
set -euo pipefail

repo="Decryptu/pokerecomp"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
v="${1:-}"
fail() { echo "release_from_mac: $1" >&2; exit 1; }
grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$' <<<"$v" || fail "usage: tools/release_from_mac.sh <version> [--publish]"
case "${2:-}" in ""|--publish) ;; *) fail "unknown option $2" ;; esac
[ "$(uname -sm)" = "Darwin arm64" ] || fail "needs an Apple Silicon Mac"
for tool in gh python3 xcodebuild sha256sum jq; do
	command -v "$tool" > /dev/null || fail "$tool is not installed"
done
if [ "${2:-}" = "--publish" ] && gh release view "v$v" --repo "$repo" > /dev/null 2>&1; then
	fail "v$v is already published"
fi

work="$root/builds/release-$v"
[ ! -e "$work" ] || fail "$work exists; look at it and remove it first"
mkdir -p "$work/templates" "$work/staged"
git -c advice.detachedHead=false clone -q --depth 1 --branch "v$v" "https://github.com/$repo.git" "$work/src"
declared="$(sed -n 's/^const VERSION: String = "\(.*\)"$/\1/p' "$work/src/game/main/app_version.gd")"
[ "$declared" = "$v" ] || fail "v$v declares version $declared"

run="$(gh run list --repo "$repo" --workflow release.yml --branch "v$v" --limit 1 \
	--json databaseId --jq '.[0].databaseId')"
[ -n "$run" ] || fail "no release run for v$v"
for part in dist-linux-windows-android dist-switch; do
	gh run download "$run" --repo "$repo" --name "$part" --dir "$work/staged" \
		|| fail "run $run has no $part yet"
done

pin() { sed -n "s/^  $1: //p" "$work/src/.github/workflows/release.yml"; }
godot="$(pin GODOT_VERSION)"
base="https://github.com/godotengine/godot-builds/releases/download/$godot"
curl -fsSL "$base/Godot_v${godot}_macos.universal.zip" -o "$work/godot.zip"
curl -fsSL "$base/Godot_v${godot}_export_templates.tpz" -o "$work/templates.tpz"
curl -fsSL "$base/SHA512-SUMS.txt" -o "$work/sums.txt"
for pair in "godot.zip Godot_v${godot}_macos.universal.zip" \
		"templates.tpz Godot_v${godot}_export_templates.tpz"; do
	want="$(awk -v name="${pair#* }" '$2 == name { print $1 }' "$work/sums.txt")"
	got="$(shasum -a 512 "$work/${pair%% *}" | cut -d' ' -f1)"
	[ -n "$want" ] && [ "$want" = "$got" ] || fail "${pair#* } does not match its checksum"
done
unzip -q "$work/godot.zip" -d "$work/godot"
unzip -q "$work/templates.tpz" -d "$work/tpz"

python3 -m venv "$work/venv"
"$work/venv/bin/pip" install -q --disable-pip-version-check scons
export PATH="$work/venv/bin:$PATH"

# Its own HOME keeps this Godot's templates and settings apart from the user's.
home="$work/home"
installed="$home/Library/Application Support/Godot/export_templates/$(pin GODOT_TEMPLATE_DIR)"
mkdir -p "$installed"
cp -R "$work/tpz/templates/." "$installed/"
for target in macos ios; do
	gh run download "$run" --repo "$repo" --name "templates-$target" --dir "$work/templates" && continue
	echo "The run has no $target template: building it, which takes a while."
	engine="$work/engine"
	if [ ! -d "$engine" ]; then
		git init -q "$engine"
		git -C "$engine" remote add origin https://github.com/godotengine/godot.git
		git -C "$engine" fetch -q --depth 1 origin "$(pin GODOT_COMMIT)"
		git -C "$engine" checkout -q FETCH_HEAD
	fi
	SCONSFLAGS="-j$(sysctl -n hw.ncpu)" \
		"$work/src/tools/build_export_templates.sh" "$engine" "$work/templates" "$target"
done

( cd "$work/src" && HOME="$home" GODOT="$work/godot/Godot.app/Contents/MacOS/Godot" \
	"$root/tools/build_apple.sh" "$v" "$work/templates" )
# The plugins compile here, and a path would publish the account's name.
for file in macos.zip ios.ipa; do
	unzip -q "$work/src/dist/pokerecomp-$v-$file" -d "$work/audit-$file"
	! grep -rqaF "$HOME" "$work/audit-$file" || fail "$file carries a path from $HOME"
done
cp "$work/src/dist/"* "$work/staged/"

if [ "${2:-}" != "--publish" ]; then
	echo "Built, not published: $work/staged"
	exit 0
fi
# A run that still waits for a machine would try to publish the same tag later.
if [ "$(gh run view "$run" --repo "$repo" --json status --jq .status)" != "completed" ]; then
	gh run cancel "$run" --repo "$repo"
fi
( cd "$work/src" && "$root/tools/publish_release.sh" "$v" "$work/staged" "$repo" )

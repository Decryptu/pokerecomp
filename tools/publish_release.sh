#!/usr/bin/env bash
# Publishes a release from its built files, then lists it in the AltStore feed
# through a pull request. Runs in a throwaway checkout of the tag.
#
# Usage: tools/publish_release.sh <version> <directory of built files> <owner/repo>
set -euo pipefail

v="${1:?version}"
staged="${2:?directory of built files}"
repo="${3:?owner/repo}"
fail() { echo "::error::$1"; exit 1; }

for file in linux-x86_64 linux-arm64 windows-x86_64.exe windows-arm64.exe \
		android.apk macos.zip ios.ipa switch.zip; do
	[ -s "$staged/pokerecomp-$v-$file" ] || fail "pokerecomp-$v-$file is missing"
done
chmod +x "$staged/pokerecomp-$v-linux-x86_64" "$staged/pokerecomp-$v-linux-arm64"

# RecompLauncher needs a zip; the in-app updater downloads the bare files by name.
pack="$(mktemp -d)"
cp -p "$staged/pokerecomp-$v-windows-x86_64.exe" "$pack/pokerecomp.exe"
cp -p "$staged/pokerecomp-$v-linux-x86_64" "$pack/pokerecomp"
zip -qj "$staged/pokerecomp-$v-windows-x86_64.zip" "$pack/pokerecomp.exe" recomplauncher.json
zip -qj "$staged/pokerecomp-$v-linux-x86_64.zip" "$pack/pokerecomp" recomplauncher.json
zip -qj "$staged/pokerecomp-$v-macos.zip" recomplauncher.json
rm -rf "$pack"

( cd "$staged" && sha256sum pokerecomp-* > sha256sums.txt && cat sha256sums.txt )

# Keep the template's HTML editing note out of the published body.
notes="$(sed '/^<!--/,/-->$/d' .github/release-notes.md | sed "s/{VERSION}/${v}/g" | sed '/./,$!d')"
# Catch an unclosed editing note or an empty release body.
grep -q '^## ' <<<"$notes" || fail "release notes rendered no sections"
gh release create "v$v" --repo "$repo" --verify-tag --title "$v" --notes "$notes" "$staged"/*

branch="altstore-$v"
git fetch --depth 1 origin main
git checkout -f -B "$branch" FETCH_HEAD
tools/altstore_source.sh "$repo"
git add .github/altstore/source.json
git diff --cached --quiet && { echo "already listed"; exit 0; }
git -c user.name='github-actions[bot]' \
	-c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
	commit -m "List $v in the AltStore source"
git push --force origin "$branch"
gh pr create --repo "$repo" --base main --head "$branch" \
	--title "List $v in the AltStore source" \
	--body "\`tools/altstore_source.sh\` output for the $v release."
for _ in 1 2 3 4 5 6; do
	gh pr merge "$branch" --repo "$repo" --merge --delete-branch && exit 0
	sleep 10
done
fail "the feed pull request would not merge"

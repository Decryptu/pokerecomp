#!/usr/bin/env bash
# Builds Godot export templates carrying only what a published build can reach.
#
# Stock templates are where a release's weight comes from: the engine is around
# nine tenths of a download and the game's own data is the rest. They ship every
# renderer and every importable format, and they ship unstripped, so most of
# that engine is code this project cannot execute.
#
# What may be removed is bounded by the mod API, not by the game. Mods are
# interpreted GDScript with the whole engine in front of them, and one of them
# draws the overworld in 3D, so `disable_3d` is not available here however
# little of 3D the game itself uses. What goes is what no mod can reach: the
# renderers the project never selects, hardware nobody has, and formats with no
# loader in front of them.
#
# Usage: tools/build_export_templates.sh <godot-source-dir> <out-dir> <target...>
# A target is one of the case labels below. The built templates are named the
# way Godot's template directory expects, so the out directory can be copied
# over an installed one and only the targets built here are replaced.
#
# With --stamp it only prints what identifies a build: this script and the
# engine pins. Cached templates carry it in their key.
set -euo pipefail

if [ "${1:-}" = "--stamp" ]; then
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  { sed -n 's/^  GODOT_.*COMMIT: //p' "$root/.github/workflows/export-templates.yml"
    cat "${BASH_SOURCE[0]}"; } | git hash-object --stdin | cut -c1-16
  exit 0
fi

src="${1:?godot source directory}"
out="${2:?output directory}"
shift 2
[ "$#" -gt 0 ] || { echo "no targets given" >&2; exit 2; }

# Audio, image and archive formats stay: a mod ships its own assets and loads
# them through these. What goes is 3D asset pipelines with no runtime loader,
# XR and camera hardware, and the video and network services nothing calls.
DISABLED_MODULES=(
  camera csg dds fbx gltf glslang gridmap hdr jolt_physics jsonrpc ktx
  lightmapper_rd meshoptimizer mobile_vr mono msdfgen noise objectdb_profiler
  openxr raycast theora tinyexr upnp vhacd visionos_xr webrtc webxr
  xatlas_unwrap
)

flags=(
  platform=PLACEHOLDER
  target=template_release
  production=yes
  optimize=size
  lto=full
  debug_symbols=no
  # SConstruct defines RD_ENABLED unless this is off, whatever the drivers,
  # and turning it off turns Vulkan, Direct3D 12 and Metal off.
  rendering_device=no
  opengl3=yes
)
for m in "${DISABLED_MODULES[@]}"; do flags+=("module_${m}_enabled=no"); done

build() { # <platform> <extra scons args...>
  local platform="$1"; shift
  ( cd "$src" && scons "${flags[@]/platform=PLACEHOLDER/platform=$platform}" "$@" )
}

mkdir -p "$out"
src="$(cd "$src" && pwd)"
out="$(cd "$out" && pwd)"

# display_server_windows.cpp includes the RD compositor outside RD_ENABLED,
# where its own header already includes it inside, so `rendering_device=no`
# fails on a shader header nothing generated. The other platforms guard it.
unguard_windows_rd() {
  local file="$src/platform/windows/display_server_windows.cpp"
  sed -i.orig '/^#include "servers\/rendering\/renderer_rd\/renderer_compositor_rd.h"$/d' "$file"
  rm -f "$file.orig"
}

for t in "$@"; do
  case "$t" in
    linux-x86_64)
      build linuxbsd arch=x86_64
      cp "$src/bin/godot.linuxbsd.template_release.x86_64" "$out/linux_release.x86_64" ;;
    linux-arm64)
      build linuxbsd arch=arm64
      cp "$src/bin/godot.linuxbsd.template_release.arm64" "$out/linux_release.arm64" ;;
    windows-x86_64)
      unguard_windows_rd
      build windows arch=x86_64
      cp "$src/bin/godot.windows.template_release.x86_64.exe" "$out/windows_release_x86_64.exe" ;;
    windows-arm64)
      unguard_windows_rd
      build windows arch=arm64
      cp "$src/bin/godot.windows.template_release.arm64.exe" "$out/windows_release_arm64.exe" ;;
    macos)
      build macos arch=arm64
      build macos arch=x86_64
      lipo -create \
        "$src/bin/godot.macos.template_release.arm64" \
        "$src/bin/godot.macos.template_release.x86_64" \
        -output "$src/bin/godot.macos.template_release.universal"
      rm -rf "$src/bin/macos_template.app"
      cp -R "$src/misc/dist/macos_template.app" "$src/bin/"
      mkdir -p "$src/bin/macos_template.app/Contents/MacOS"
      cp "$src/bin/godot.macos.template_release.universal" \
        "$src/bin/macos_template.app/Contents/MacOS/godot_macos_release.universal"
      chmod +x "$src/bin/macos_template.app/Contents/MacOS/godot_macos_release.universal"
      rm -f "$out/macos.zip"
      ( cd "$src/bin" && zip -qry "$out/macos.zip" macos_template.app ) ;;
    # Only the release device slice is rebuilt. The iOS template is an Xcode
    # project around several xcframeworks, and the export only ever reaches for
    # this one, so the workflow splices it into the stock archive rather than
    # reassembling a project this cannot test.
    ios)
      # Xcode links this archive again on every release, and a full LTO link
      # runs on one core.
      build ios arch=arm64 ios_simulator=no lto=thin
      cp "$src/bin/libgodot.ios.template_release.arm64.a" "$out/libgodot.ios.release.a" ;;
    android)
      # Stock templates carry Swappy, and Godot refuses an Android build
      # without it rather than quietly shipping one that stutters.
      ( cd "$src" && python3 misc/scripts/install_swappy_android.py )
      build android arch=arm64 generate_android_binary=no
      ( cd "$src/platform/android/java" && ./gradlew generateGodotTemplates )
      # The preset builds through gradle, which takes its engine from here and
      # never from android_release.apk.
      cp "$src/bin/android_source.zip" "$out/android_source.zip" ;;
    # The Switch platform is not in godotengine/godot: the source directory has
    # to be a checkout that carries platform/nx. devkitA64 and switch-mesa are
    # what it builds against, and DEVKITPRO is where detect.py looks for both.
    switch)
      [ -d "$src/platform/nx" ] || {
        echo "the source at $src carries no platform/nx; check out the Switch fork" >&2
        exit 2
      }
      build nx arch=arm64
      cp "$src/bin/godot.nx.template_release.arm64.elf" "$out/switch_release.elf" ;;
    *) echo "unknown target: $t" >&2; exit 2 ;;
  esac
done

ls -lh "$out"

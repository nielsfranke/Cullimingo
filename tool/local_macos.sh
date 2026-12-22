#!/usr/bin/env bash
# Opt-in fallback when hosted macOS runners are unavailable. See DISTRIBUTION.md.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
hash() { shasum -a 256 "$1" | awk '{print $1}'; }

# Only a tag annotation can pin both packages. Never interpret a commit
# message, shell code, asset name or URL supplied in the annotation.
source_for_tag() {
  local ref=$1 line
  [[ "$(git rev-parse "$ref^{commit}")" == "$commit" ]] || die "tag moved"
  if [[ "$(git cat-file -t "$ref")" == tag ]]; then
    line=$(git for-each-ref --format='%(contents)' "$ref" | sed -n '/^Local-macOS:/p')
    if [[ -n "$line" ]]; then
      [[ "${GITHUB_REF_NAME:-}" == "v$version" ]] || die "tag does not match pubspec version"
      [[ "$line" =~ ^Local-macOS:\ ([0-9a-f]{64})\ ([0-9a-f]{64})$ ]] || die "invalid local DMG checksums"
      printf 'source=local\narm64=%s\nx86_64=%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
      return
    fi
  fi
  echo source=hosted
}

check_dmgs() {
  [[ "$2" =~ ^[0-9a-f]{64}$ && "$3" =~ ^[0-9a-f]{64}$ ]] || die "missing DMG checksums"
  [[ "$(hash "$1/$arm")" == "$2" ]] || die "wrong Apple Silicon DMG"
  [[ "$(hash "$1/$intel")" == "$3" ]] || die "wrong Intel DMG"
}

# Check the entire draft against the final signed distribution immediately
# before publishing, including unexpected files and incomplete uploads.
check_assets() {
  gh release view "$1" --json assets | python3 -c '
import hashlib, json, pathlib, sys
dist = pathlib.Path(sys.argv[1])
expected = {f.name: "sha256:" + hashlib.sha256(f.read_bytes()).hexdigest()
            for f in dist.iterdir() if f.is_file()}
assets = json.load(sys.stdin)["assets"]
if (not expected or {a["name"] for a in assets} != set(expected) or
        len(assets) != len(expected) or
        any(a["state"] != "uploaded" or a["name"] not in expected or
            a.get("digest") != expected[a["name"]] for a in assets)):
    sys.exit("Release assets differ from verified packages")
' "$2"
}

build_dmg() (
  local arch=$1 work="$out/source" lib
  case "$arch" in
    arm64) lib="$(brew --prefix)/lib" ;;
    x86_64)
      tool/build_macos_deps.sh x86_64
      lib="$PWD/build/macos-deps/x86_64/prefix/lib" ;;
    *) die "expected arm64 or x86_64" ;;
  esac
  # Build only committed sources. Keep the two Flutter builds separate and
  # keep CocoaPods from rewriting the maintainer's Podfile.lock.
  mkdir -p "$out"
  mkdir "$work" || die "another build or stale directory: $work"
  trap 'rm -rf "${work:?}"' EXIT
  git archive "$commit" | tar -xf - -C "$work"
  cd "$work"
  export CULLIMINGO_MACOS_ARCH="$arch" CULLIMINGO_DEPS_LIB="$lib"
  export XCODE_XCCONFIG_FILE="$work/local.xcconfig"
  printf 'ARCHS = %s\nMACOSX_DEPLOYMENT_TARGET = 12.0\n' "$arch" > "$XCODE_XCCONFIG_FILE"
  # Xcode 27.3's linker can produce unloadable Rust proc-macros.
  if [[ -x /opt/homebrew/opt/lld@22/bin/ld64.lld ]]; then
    printf '%s\n' '#!/bin/sh' 'exec /usr/bin/clang -fuse-ld=/opt/homebrew/opt/lld@22/bin/ld64.lld "$@"' > linker
    chmod u+x linker
    for cpu in AARCH64 X86_64; do
      echo "CARGO_TARGET_${cpu}_APPLE_DARWIN_LINKER = $work/linker" >> "$XCODE_XCCONFIG_FILE"
    done
  fi
  if [[ -n "${CARGO_BUILD_JOBS:-}" ]]; then
    echo "CARGO_BUILD_JOBS = $CARGO_BUILD_JOBS" >> "$XCODE_XCCONFIG_FILE"
  fi
  flutter pub get --enforce-lockfile
  flutter build macos --release --no-pub
  tool/bundle_macos.sh
  tool/sign_macos_release.sh --app build/macos/Build/Products/Release/Cullimingo.app
  tool/build_dmg.sh
  local dmg="Cullimingo-$arch.dmg"
  tool/sign_macos_release.sh --finish "build/macos/$dmg"
  mv "build/macos/$dmg" "$out/$dmg"
  hash "$out/$dmg" > "$out/$arch.sha256"
)

stage_release() {
  local tag="v$version" first second
  [[ "$(git ls-remote origin refs/heads/main | cut -f1)" == "$commit" ]] || die "push main first"
  first=$(cat "$out/arm64.sha256")
  second=$(cat "$out/x86_64.sha256")
  check_dmgs "$out" "$first" "$second"
  tool/sign_macos_release.sh --verify "$out/$arm" "$out/$intel"
  git tag -a "$tag" "$commit" -m "Cullimingo $version" -m "Local-macOS: $first $second"
  git push origin "refs/tags/$tag"
  # A tag push starts the build jobs. Only the final release job needs
  # the draft. If uploading fails, publication stops before signing updates.
  gh release create "$tag" --draft --verify-tag --target "$commit" \
    --title "Cullimingo $version" --notes "" "$out/$arm" "$out/$intel"
}

commit=$(git rev-parse HEAD)
version=$(sed -n 's/^version: \([^+]*\)+.*/\1/p' pubspec.yaml)
out="$PWD/build/local-macos/$commit"
arm=Cullimingo-arm64.dmg
intel=Cullimingo-x86_64.dmg
case "${1:-}" in
  source) source_for_tag "${2:?missing ref}" ;;
  check) check_dmgs "${2:?missing directory}" "${3:-}" "${4:-}" ;;
  assets) check_assets "${2:?missing tag}" "${3:?missing directory}" ;;
  build|stage)
    [[ "$(uname -s)" == Darwin && -n "$version" ]] || die "run from the project root on macOS"
    [[ -z "$(git status --porcelain)" ]] || die "commit changes before packaging"
    if [[ "$1" == build ]]; then build_dmg "${2:?missing architecture}"; else stage_release; fi ;;
  *) die "usage: tool/local_macos.sh build arm64|x86_64 OR tool/local_macos.sh stage" ;;
esac

#!/usr/bin/env bash
# Exercise tag selection and the draft checks without signing or uploading.
set -euo pipefail
script="$PWD/tool/local_macos.sh"
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
cd "$work"
fail_if_accepted() {
  if "$script" "$@" >/dev/null 2>&1; then
    echo "Unexpectedly accepted: $*" >&2
    exit 1
  fi
}

mkdir dist
echo arm > dist/Cullimingo-arm64.dmg
echo intel > dist/Cullimingo-x86_64.dmg
arm=$(shasum -a 256 dist/Cullimingo-arm64.dmg | awk '{print $1}')
intel=$(shasum -a 256 dist/Cullimingo-x86_64.dmg | awk '{print $1}')
git init -q
git config user.email test@example.org
git config user.name Test
git config commit.gpgsign false
git config tag.gpgsign false
git config core.hooksPath /dev/null
echo 'version: 1.2.3+4' > pubspec.yaml
git add pubspec.yaml
marker="Local-macOS: $arm $intel"
git commit -qm "$marker"
git tag lightweight
git tag -a hosted -m 'Normal tag'
git tag -a bad -m 'Local-macOS: invalid'
git tag -a repeated -m "$marker" -m "$marker"
git tag -a v1.2.3 -m 'Cullimingo 1.2.3' -m "$marker"
export GITHUB_REF_NAME=v1.2.3
for name in lightweight hosted; do
  [[ "$("$script" source "refs/tags/$name")" == source=hosted ]]
done
fail_if_accepted source refs/tags/bad
fail_if_accepted source refs/tags/repeated
git fetch -q --depth=1 --no-tags "file://$work" refs/tags/v1.2.3:refs/cullimingo/release
[[ "$("$script" source refs/cullimingo/release)" == "$(printf 'source=local\narm64=%s\nx86_64=%s' "$arm" "$intel")" ]]
GITHUB_REF_NAME=v2.0.0 fail_if_accepted source refs/cullimingo/release
git commit --allow-empty -qm 'other commit'
fail_if_accepted source refs/cullimingo/release

"$script" check dist "$arm" "$intel"
fail_if_accepted check dist "$intel" "$arm"
fail_if_accepted check dist "$arm" ""
printf '#!/bin/sh\ncat draft.json\n' > gh
chmod +x gh
export PATH="$work:$PATH"
cat >draft.json <<EOF
{"assets":[
  {"name":"Cullimingo-arm64.dmg","state":"uploaded","digest":"sha256:$arm"},
  {"name":"Cullimingo-x86_64.dmg","state":"uploaded","digest":"sha256:$intel"}
]}
EOF
"$script" assets v1.2.3 dist
echo changed >> dist/Cullimingo-arm64.dmg
fail_if_accepted check dist "$arm" "$intel"
fail_if_accepted assets v1.2.3 dist
mv dist/Cullimingo-x86_64.dmg .
fail_if_accepted assets v1.2.3 dist
echo 'macOS release checks passed'

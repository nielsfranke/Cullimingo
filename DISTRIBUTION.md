# Distributing Cullimingo

## macOS

Released DMGs are **signed with a Developer ID and notarized** (since 1.10.2),
so they open like any downloaded app. The app is self-contained — the native
`libvips`/`libraw` dylibs are bundled — so it does **not** need Homebrew.

The release workflow signs and notarizes them itself (below). A local build,
or a CI run without the signing secrets (a fork), stays ad hoc — see *Opening
an unsigned build* below.

### Build a distributable .app

```sh
flutter build macos --release
tool/bundle_macos.sh            # bundles the native dylibs into the .app
```

This produces a self-contained but **ad-hoc-signed (unsigned)**
`build/macos/Build/Products/Release/Cullimingo.app`, thinned to this Mac's
architecture. Package it as a drag-to-install `.dmg` (what the GitHub Release
ships):

```sh
tool/build_dmg.sh               # → build/macos/Cullimingo-arm64.dmg
```

#### Intel (x86_64) build

Homebrew no longer ships Intel bottles, so the Intel build bundles a native
stack cross-compiled from source on Apple Silicon (`brew install meson ninja
nasm cmake pkg-config dylibbundler`; Rosetta runs glib's build helpers):

```sh
tool/build_macos_deps.sh x86_64   # → build/macos-deps/x86_64/prefix (~20 min once)
flutter build macos --release
CULLIMINGO_MACOS_ARCH=x86_64 \
CULLIMINGO_DEPS_LIB=$PWD/build/macos-deps/x86_64/prefix/lib \
  tool/bundle_macos.sh
tool/build_dmg.sh                 # → build/macos/Cullimingo-x86_64.dmg
```

`build_macos_deps.sh` builds LibRaw, libvips and their tree (glib, libjpeg-turbo,
libpng, lcms2, libexif, libwebp, libheif + libde265/dav1d/aom) with the same
feature set as the Flatpak, for macOS 12+. The result runs on Apple Silicon
too, under Rosetta — handy for checking the Intel build without an Intel Mac.

Why thin at all: Flutter builds a universal app, and a universal app with
arm64-only dylibs *starts* on an Intel Mac but can't load LibRaw — every RAW
stays a grey placeholder while JPEGs (decoded in Dart) look fine. Thinned, a
Mac refuses the wrong build up front.

Or just zip the `.app` to share it directly:

```sh
ditto -c -k --keepParent \
  build/macos/Build/Products/Release/Cullimingo.app Cullimingo.zip
```

### Signing and notarizing a release

`.github/workflows/release.yml` signs in its macOS job, which runs in the
`release` environment (deploys only to `v*` tags and `main`):
`tool/sign_macos_release.sh --app` after `tool/bundle_macos.sh`, then
`--finish` on the DMG from `tool/build_dmg.sh`. The script signs every bundled
dylib, framework and the app inside-out with the hardened runtime and a secure
timestamp (`macos/Runner/Release.entitlements` on the app), signs the DMG,
notarizes it with `notarytool`, staples the ticket and checks a quarantined
copy with `spctl` ("Notarized Developer ID"). A tag run without the secrets
fails instead of publishing ad-hoc DMGs.

Secrets of the `release` environment:

| Secret | Value |
|---|---|
| `APPLE_CERTIFICATE` | the Developer ID Application certificate **with its private key**, exported from Keychain Access as `.p12`, base64 on one line |
| `APPLE_CERTIFICATE_PASSWORD` | that `.p12`'s export password |
| `APPLE_API_KEY_BASE64` | App Store Connect team API key (`.p8`), base64 on one line |
| `APPLE_API_KEY` | its key ID |
| `APPLE_API_ISSUER` | its issuer ID |

The certificate expires (the current one on 2027-02-01): export the renewed
one and replace the two certificate secrets. Notarized releases stay valid.

**Fallback, on the maintainer's Mac** (when CI couldn't sign): with
`~/.config/cullimingo/signing.env` exporting `APPLE_SIGNING_IDENTITY` (the
SHA-1 when two certificates share a name), `APPLE_API_ISSUER`, `APPLE_API_KEY`
and `APPLE_API_KEY_PATH`:

```sh
gh release download vX.Y.Z -p 'Cullimingo-*.dmg' -D /tmp/dmg
tool/sign_macos_release.sh --out /tmp/dmg/signed /tmp/dmg/Cullimingo-*.dmg
gh release upload vX.Y.Z /tmp/dmg/signed/Cullimingo-*.dmg --clobber
```

### Release when GitHub has no free Macs

Use this path **before pushing the version tag**. The normal tag path
still uses GitHub's Macs. If the macOS jobs never got a runner, run the
full Flutter tests locally, including the real camera samples below.
Investigate any actual failure before releasing. Check that analysis and
the Linux and Windows jobs passed for the commit on `main`.

On the maintainer's Apple Silicon Mac, use a clean checkout of that
commit, the Flutter version in `release.yml`, the signing configuration
above and the native build tools for both architectures. Run these from
the repository root. Each build signs the app, creates a DMG, submits it
to Apple and verifies the stapled ticket and Gatekeeper results.

```sh
tool/local_macos.sh build arm64
tool/local_macos.sh build x86_64
# Only after approval to publish the release
tool/local_macos.sh stage
```

The builds use an archive of HEAD, a separate staging directory under
`build/local-macos/<commit>` and the reusable Intel dependency prefix in
`build/macos-deps`. The stage command checks version, build number, CPU
and both digests again, creates and pushes the single annotated version
tag, then uploads both DMGs to a draft for that tag. Do not push a second
tag. If the upload is interrupted, complete the draft from that exact
directory. Rebuilding and signing again changes the digests.

The tag's `Local-macOS:` line pins the two SHA-256 digests in arm64,
x86_64 order. GitHub skips its Mac runners only for that annotation.
Linux and Windows still build on GitHub. The release job checks the
DMGs before signing the update manifest and checks all draft assets
before publishing. Missing or different files stop publication.
Retry failed jobs after correcting an interrupted upload. The Flatpak
site deploys only after publication succeeds.

### Opening an unsigned build

A build that isn't notarized (your own, or a CI run artifact) is quarantined
when downloaded and Gatekeeper blocks it. Pick **one**:

**A. Right-click → Open (simplest, no Terminal)**
1. Move `Cullimingo.app` to `/Applications`.
2. Right-click (or Control-click) it → **Open** → **Open** in the dialog.
   (Plain double-click won't offer this; the right-click menu does.)
3. If macOS still refuses, open **System Settings → Privacy & Security**, scroll
   down, and click **Open Anyway**, then reopen.

**B. Clear the quarantine flag (Terminal, most reliable)**
```sh
xattr -dr com.apple.quarantine /Applications/Cullimingo.app
open /Applications/Cullimingo.app
```

If you ever see *"Cullimingo is damaged and can't be opened"*, that's the
quarantine flag on an un-notarized app — option **B** clears it.

### Notes

- Two builds: `Cullimingo-arm64.dmg` (Apple Silicon) and
  `Cullimingo-x86_64.dmg` (Intel, macOS 12+). Each is single-architecture.
- The first launch may still prompt for access to network/removable volumes —
  that's the normal macOS file-access prompt, click **Allow**.

## Linux (AppImage)

Like the macOS build, the AppImage is self-contained: LibRaw, libvips and
their non-system dependencies (incl. the WebP/AVIF runtime modules) are
bundled, so the app runs with **no distro packages installed**.

### Build an AppImage

```sh
flutter build linux --release
tool/bundle_linux.sh            # bundles the native .so's into the app bundle
tool/build_appimage.sh          # wraps the bundle into an AppImage
```

This produces `build/linux/Cullimingo-x86_64.AppImage` (~48 MB) — the file the
GitHub Release ships.
`build_appimage.sh` fetches `appimagetool` itself if it isn't already on your
machine, and builds with `--appimage-extract-and-run`, so packaging doesn't
need FUSE installed.

### Running it

```sh
chmod +x Cullimingo-x86_64.AppImage
./Cullimingo-x86_64.AppImage
```

### Notes

- **x86_64 only** for now.
- **glibc is forward-compatible only**: an AppImage built on a given distro
  runs on that glibc version *or newer*, not older. Build on the oldest distro
  you need to support (this project currently builds on Ubuntu 24.04).
- `libsecret-1` (delivery-server passwords) is a **host runtime dependency**,
  not bundled — install it via your distro's package manager
  (`libsecret-1-0` on Debian/Ubuntu) if it isn't already present.
- **Host-preferred libs** (`<bundle>/lib/fallback/`, currently `librsvg`):
  libvips depends on them, but so does the host's GTK stack — gdk-pixbuf's SVG
  loader dlopens librsvg the first time GTK draws an SVG icon (the file
  chooser). The loader dedupes by soname, so a bundled copy already in the
  process would be what the host's plugin binds to; if ours is older, the
  plugin dies on a missing symbol and GTK aborts the app (GitHub #2). So they
  sit outside `RUNPATH`, and the app dlopens the host's copy before libvips,
  taking ours only when the host has none (`core/native/bundled_libs.dart`).

### In-place updates

`build_appimage.sh` embeds update info
(`gh-releases-zsync|nielsfranke|Cullimingo|latest|Cullimingo-x86_64.AppImage.zsync`)
and writes `Cullimingo-x86_64.AppImage.zsync` next to the AppImage; the
Release publishes both. AppImageUpdate, Gear Lever and AppImageLauncher read
the embedded info and fetch only the changed blocks of the newest
non-prerelease. Check a build with
`./Cullimingo-x86_64.AppImage --appimage-updateinformation`.

## Linux (Flatpak)

Cullimingo ships its Flatpak from its **own signed repository on GitHub
Pages** (<https://nielsfranke.github.io/Cullimingo/>), not Flathub (see
"Flathub" below). Installed copies update through `flatpak update` or the
software centre, and every Release also carries `.flatpak` bundles.

The Flatpak is built **entirely from source**, offline inside
flatpak-builder's sandbox. `flatpak/flatpak-flutter.yml` is the input; the
[flatpak-flutter](https://github.com/TheAppgineer/flatpak-flutter)
pre-processor turns it into the real manifest
(`io.github.nielsfranke.Cullimingo.yml`) plus `generated/` modules and
sources: the Flutter SDK, every pub package, and the Rust toolchain + crates
for `super_native_extensions`. Those are regenerated on every build and not
kept in the repo.

What the manifest builds, on the GNOME 51 runtime:

- **LibRaw 0.22**, **libvips** (HEIF linked in, no modules) and our own
  **libheif** with **libde265** (HEIC/HIF), plus the runtime's aom (AVIF
  export) and dav1d. The runtime already has JPEG, PNG, WebP, TIFF, lcms2,
  libexif and librsvg.
- **SQLite** from the amalgamation, via the `sqlite3` package's `source`
  hook mode (`flatpak/foreign.json` + a `user_defines` block the manifest
  appends to `pubspec.yaml`), instead of the package's default prebuilt
  download.
- **jsoncpp**, build-time only (flutter_secure_storage_linux's CMake).
- **The app**, from the git tag. The Flutter bundle goes straight into
  `/app`, so its `lib/` is `/app/lib`, where the modules above install — the
  bundled-lib lookup (`core/native/bundled_libs.dart`) finds libvips and
  LibRaw there unchanged. glib/gobject resolve by soname
  (`core/cache/vips.dart`), which also covers aarch64.

The Flatpak app ID (`io.github.nielsfranke.Cullimingo`) differs from the
compiled-in GTK application ID (`cc.nielsbox.cullimingo`, `linux/CMakeLists.txt`).
The runner (`linux/runner/my_application.cc`) takes the ID from `FLATPAK_ID`
when it's set, so inside the sandbox the Wayland app_id, the desktop file and
the icon all match. Outside Flatpak the compiled-in ID stays, because
`path_provider` names the settings + database folder after it — changing it
would strand existing AppImage users' data.

### Build locally

```sh
tool/build_flatpak.sh "$(git rev-parse HEAD)"   # commit must be on GitHub
flatpak install --user build/flatpak/Cullimingo-$(flatpak --default-arch).flatpak
flatpak run io.github.nielsfranke.Cullimingo
```

`build_flatpak.sh` fetches flatpak-flutter at a pinned commit, pins the
manifest's app source to the given commit, generates, installs the GNOME 51
runtime/SDK + llvm22 if missing, builds with `flatpak-builder --sandbox`, and
exports `build/flatpak/repo` plus a bundle. It needs network (generator +
runtime downloads) and a Linux host with flatpak-builder — or privileged
Docker: `ghcr.io/flathub-infra/flatpak-github-actions:gnome-51` is what CI
uses. The app source is fetched from GitHub, so the commit must be pushed.

### Releases and the repo

`release.yml` runs it on every `v*` tag:

1. `build-flatpak` builds natively on `ubuntu-24.04` (x86_64) and
   `ubuntu-24.04-arm` (aarch64) in the image above, signing each exported
   commit.
2. `release` attaches `Cullimingo-x86_64.flatpak` and
   `Cullimingo-aarch64.flatpak` to the GitHub Release. A bundle install also
   adds the Pages repo as the app's origin, so it updates like a repo install.
3. `publish-flatpak` (stable tags only — not `-rc` pre-releases) runs
   `tool/publish_flatpak_repo.sh`: a fresh repo holding just the new app +
   Locale commits for both arches (no history, no Debug extension, so Pages
   stays small; clients update from any older commit), a signed summary, the
   `cullimingo.flatpakrepo` / `.flatpakref` files and an install page. It's
   deployed with `actions/deploy-pages`; the `github-pages` environment allows
   `v*` tags.

**Signing key:** RSA 4096, "Cullimingo Flatpak repository", fingerprint
`430D C906 4406 D37A DED9  A827 627F BB55 9766 1E4E`. The public key is
`flatpak/cullimingo-repo.gpg` (embedded in the `.flatpakrepo`, `.flatpakref`
and bundles); the private key is the `FLATPAK_GPG_PRIVATE_KEY` Actions secret,
with no passphrase so CI can use it. **Keep an offline backup** of the private
key: installed copies trust exactly this key, so losing it means every user
has to re-add the repo.

### Sandbox

- **Files:** `--filesystem=home` plus `/media`, `/run/media` and `/mnt`.
  Cullimingo works on photos in place and writes XMP sidecars next to them,
  which the per-file document portal can't grant. `xdg-run/gvfs` covers
  network shares the desktop mounts through gvfs: without it the folder
  picker returns a document-portal path (`/run/user/<uid>/doc/…`) that host
  tools such as the file manager can't resolve (GitHub #14).
- **Host tools:** `--talk-name=org.freedesktop.Flatpak`, so
  `core/files/host_command.dart` can run `gio trash` (the sandbox's own trash
  would be app-private), `lsblk`/`udisksctl` (card auto-mount), `ffmpeg` /
  `ffmpegthumbnailer` (video posters, via a temp dir under the app's cache
  dir, since the sandbox `/tmp` is private), the user's "Send to" editors and
  the FileManager1 reveal via `flatpak-spawn --host`. `xdg-open` stays in the
  sandbox and goes through the OpenURI portal.
- **Updates:** the in-app update check and its setting are hidden under
  Flatpak (`runningInFlatpak`); `flatpak update` delivers updates.
- **Data** lives in `~/.var/app/io.github.nielsfranke.Cullimingo/`, so a
  Flatpak install starts with fresh settings and cache, separate from an
  AppImage install.

### Flathub

**Not submitted, and this manifest can't be submitted as is.** Flathub's
[generative AI policy](https://docs.flathub.org/docs/for-app-authors/requirements#generative-ai-policy)
says manifests "must not contain AI-generated or AI-assisted content", and
disclosure doesn't exempt them. The manifest in `flatpak/` was written with an
AI agent. The policy also forbids AI tools from opening the submission PR or
writing its description, commits or review replies, and it requires
disclosing AI-generated material in the app itself. Reviewers decide case by
case whether that material is acceptable.

A Flathub submission therefore needs a manifest written by a human. The
findings recorded above are facts about the build: what the GNOME 51 runtime
already ships, the sqlite3 `source` hook mode, the `/app` layout, and the
soname fallback. The submitter opens the PR personally against `new-pr` and
fills in the template, including a demo video and the AI disclosure. Expect
review questions about `--filesystem=home` and
`--talk-name=org.freedesktop.Flatpak` (see Sandbox for why each is needed).

The `io.github.nielsfranke.Cullimingo` ID is verified through the GitHub
account that owns the repo — no website file needed.

## Windows (unsigned)

Built by `.github/workflows/windows.yml`, which `release.yml` calls for every
`v*` tag (and which runs on its own from the Actions tab). Packaged the same
way as rawtonic, and **not code-signed** (a deliberate decision): three x64 downloads with the
same files,

- `Cullimingo_<v>_x64-setup.exe` — NSIS, per user into
  `%LOCALAPPDATA%\Programs\Cullimingo`, no administrator rights;
- `Cullimingo_<v>_x64.msi` — per machine into `Program Files` (administrator),
  for PCs whose Defender deletes unsigned NSIS setups;
- `Cullimingo_<v>_x64-portable.zip` — one `Cullimingo\` folder that runs from
  anywhere,

plus `SHA256SUMS-windows.txt`. Each carries the Flutter release bundle, the
libvips/LibRaw DLLs from libvips' official `build-win64-mxe` zip (SHA-256
pinned in `windows/packaging/vips.sha256`) and the Visual C++ runtime
app-local. Build them on Windows with

```powershell
flutter build windows --release
pwsh tool/bundle_windows.ps1 -VipsZip vips-dev-x64-all-8.18.7.zip
```

(needs NSIS's `makensis` and `dotnet tool install --global wix --version
5.0.2`). CI scans every download with Microsoft Defender on a fresh runner and
installs, starts and uninstalls each one there.

Unsigned means SmartScreen shows "Windows protected your PC" on first start:
users click **More info → Run anyway**, after comparing the download's SHA-256
with `SHA256SUMS-windows.txt`. App data lives in
`%APPDATA%\cc.nielsbox\Cullimingo` (settings, catalog) and
`%LOCALAPPDATA%\cc.nielsbox\Cullimingo` (preview cache); uninstalling keeps it.

Building from source needs the Visual Studio 2022 Build Tools with the C++
desktop workload **and** "C++ ATL for latest v143 build tools"
(`Microsoft.VisualStudio.Component.VC.ATL`, needed by
`flutter_secure_storage`), plus Windows Developer Mode for plugin symlinks.

## In-app updates

The startup update check (once a day, opt-out in Settings) offers a newer
release; where Cullimingo can replace itself, its notice has **Install
update**: the app downloads this copy's package from the release, verifies
it and, on **Restart now**, quits while a small helper installs it and
starts the new version.

| Installation | How it updates |
|---|---|
| Windows setup (per user) | the new setup runs silently (`/S`) over the old folder |
| Windows MSI (per machine) | `msiexec /passive` — one UAC prompt |
| macOS `.app` (DMG) | the DMG is mounted and the bundle swapped (old one restored on failure) |
| Linux AppImage | the file is replaced (`$APPIMAGE`) |
| Windows portable zip, Flatpak, other Linux builds, debug builds | no self-update: the notice links to the release (Flatpak: `flatpak update`) |

**Trust.** Every release carries `latest.json` (built by
`tool/update_manifest.py` in `release.yml`): per package its name, size,
SHA-256, URL and an **Ed25519 signature** over
`cullimingo-update-v1 / version / package key / file name / SHA-256`. The
app checks it against the public key it ships
(`kUpdatePublicKey` in `lib/core/update/update_manifest.dart`) before
downloading, and the file's size and hash after — a package that isn't
signed for exactly this version and kind is never installed. This is not OS
code signing (the Windows downloads stay unsigned), only the app trusting its
own updates. `release.yml` re-verifies the manifest against the app's key
before publishing, so a mismatched secret stops the release.

The private key is the Actions secret `UPDATE_SIGNING_KEY` (PEM), backed up
at `~/.config/cullimingo/update-signing-key.pem` on the release Mac — keep an
offline copy too. Losing it means shipping a new public key in a release that
users must install by hand once.

**Testing an update** without publishing a newer stable release: start an
installed build with `CULLIMINGO_UPDATE_OFFER=<version>` (e.g. a
pre-release `1.14.0-rc.2`) — it offers exactly that version, and everything
else (download, signature, install) runs as for real.

## Releases (automated)

`.github/workflows/release.yml` builds both artifacts and attaches them to a
GitHub Release on every `v*` tag push: the AppImage on `ubuntu-24.04` and both
`.dmg`s on `macos-15` (arm64 — the x86_64 one cross-compiled, its native stack
cached per `build_macos_deps.sh` revision), each running the same `tool/`
scripts above. The
Release notes carry the install steps (chmod for Linux; drag to Applications
for macOS); the DMGs it attaches are signed and notarized (*Signing and
notarizing a release* above). Run it without cutting a tag via the **workflow_dispatch** trigger — it
builds both and leaves them as downloadable run artifacts (no Release). The
published Release is what the in-app update check reads.

### Before tagging

1. Run the real-sample check (`test/core/raw/raw_samples_test.dart`) against
   the samples folder, on the same LibRaw the release links — Homebrew's for
   the `.dmg` (`CULLIMINGO_LIBRAW=$(brew --prefix libraw)/lib/libraw.dylib`):

   ```sh
   CULLIMINGO_SAMPLES=~/.cache/cullimingo/samples \
     flutter test test/core/raw/raw_samples_test.dart
   ```

   Real camera files (HLG/HE* NEFs, an SDR NEF, a Sony HIF, …) never go into
   the repo; the test is skipped without `CULLIMINGO_SAMPLES`. Its doc comment
   lists the `expectations.json` values. Do the same **before any LibRaw
   upgrade** (a `brew upgrade` changes what the next `.dmg` bundles): a new
   LibRaw can pick a different embedded thumbnail or decode what it used to
   refuse, and only real files show it.
2. Date the `## Unreleased` section of `CHANGELOG.md` with the version — the
   Release notes are extracted from `## <version>`.
3. Bump `version:` in `pubspec.yaml`, run `dart run tool/gen_version.dart`,
   commit `chore(release): X.Y.Z`, push `main`, then push the single `vX.Y.Z`
   tag. For [locally built Mac packages](#release-when-github-has-no-free-macs),
   use the stage command above in place of the tag push.

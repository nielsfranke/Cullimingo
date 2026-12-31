# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Cullimingo is a fast, keyboard-first photo-culling desktop app (Flutter, macOS + Linux + Windows). `BUILD_PLAN.md` is the master spec; `ARCHITECTURE.md` records what's actually built and any deviations — keep it honest when you deviate.

## Commands

```bash
flutter pub get
dart run build_runner watch                              # keep running during dev
flutter run -d macos                                       # or: -d linux / -d windows

flutter test                                               # all unit/widget tests
CULLIMINGO_SAMPLES=~/.cache/cullimingo/samples flutter test  # include local RAW/EXIF tests when expectations.json is present
flutter test test/features/cull/some_test.dart             # single test file
flutter test --plain-name "name substring"                 # single test by name
flutter test integration_test/<file> -d macos              # integration tests need a device

git ls-files -co --exclude-standard -z -- '*.dart' | xargs -0 dart format  # skip ignored Xcode files under build/ after macOS builds
flutter analyze
```

Don't run several `flutter test` processes at once in one checkout: they overwrite each other's `build/native_assets` and fail while loading. One run with more workers (`flutter test --no-pub -j 14` on the 18-core Mac, about 30 s) is safe, and `flutter analyze` can run beside it.

For widget tests that save settings, pump until `AppSettings.pendingWrites` completes and the last expected key is on disk. Use a 20 s wall-clock deadline as in `contactsheet_dialog_test.dart`. A fixed number of pumps can expire before a busy CI runner finishes the write.

For Windows desktop tests, give a disposable copy of the exe unique `CompanyName` and `ProductName` version strings. `path_provider_windows` uses these to choose the settings, database and cache folders. Renaming the exe alone still opens the user's data. Use copies of photos too, since ratings write XMP beside them.

Native deps for RAW/thumbnail decode: LibRaw and libvips (`brew install libraw vips`, or distro `-dev` packages; on Windows the DLLs from libvips' `build-win64-mxe` zip, which includes LibRaw, beside the exe). macOS also needs full Xcode + CocoaPods; Windows needs the VS 2022 Build Tools C++ workload **plus** the `VC.ATL` component, and Developer Mode.

Release bundling: `flutter build macos --release` + `tool/bundle_macos.sh` + `tool/build_dmg.sh` (macOS), `tool/build_appimage.sh` (Linux AppImage), `tool/build_flatpak.sh` + `tool/publish_flatpak_repo.sh` (Flatpak, self-hosted signed repo on GitHub Pages — not Flathub), `tool/bundle_windows.ps1` (Windows: unsigned NSIS setup + MSI + portable zip, packaged like rawtonic — no code signing on Windows). See `DISTRIBUTION.md`.

Local macOS builds with Xcode 27.3 and Flutter 3.44.4 can fail even when
`lipo -info` lists both architectures. Point `XCODE_XCCONFIG_FILE` at a
temporary file with `MACOSX_DEPLOYMENT_TARGET = 12.0` and one `ARCHS` value
per build (`arm64` or `x86_64`). If Cargo reports a misaligned LINKEDIT
string pool in `serde_derive`, set `CARGO_TARGET_AARCH64_APPLE_DARWIN_LINKER`
and `CARGO_TARGET_X86_64_APPLE_DARWIN_LINKER` in that file to an executable
shell script running `exec /usr/bin/clang -fuse-ld=/opt/homebrew/opt/lld@22/bin/ld64.lld "$@"`.
Keep these overrides local. Each build replaces the previous app.

If hosted Macs are unavailable, see “Release when GitHub has no free Macs”
in `DISTRIBUTION.md` **before tagging**. `tool/local_macos.sh` builds and
notarizes both DMGs locally. Its `stage` command pushes the annotated tag
with their checksums and creates the draft for GitHub to finish.

## Codegen

Riverpod (`@riverpod`), freezed, json_serializable and drift all use build_runner. After editing any annotated file, generated `*.g.dart` / `*.freezed.dart` files must be regenerated (`dart run build_runner build` if watch isn't running). Generated files are committed but excluded from analysis.

`lib/core/version/app_version.g.dart` is generated from pubspec's `version:` by `dart run tool/gen_version.dart` — lefthook regenerates it automatically when pubspec.yaml changes.

UI strings use Flutter's built-in `gen-l10n` (`l10n.yaml`, `lib/l10n/app_en.arb`, `app_fr.arb`, `app_de.arb`). Always add new visible UI strings to all three ARB files and run `flutter gen-l10n`. Keep logs, MCP tool descriptions/responses (`lib/features/automation/`), XMP values, stored keys, and naming tokens (`name_element.dart`) in English. The naming fields only show the tokens translated (`localizedTokenLabels`); each label must be unique per language.

Show shortcuts and sizes through `localizedShortcut` and `localizedBytes` (`l10n_helpers.dart`), not `modShortcut` / `formatBytes`, which stay English.

German uses "du", no dashes as punctuation, and Pick / Abgelehnt / Flagge / Bewertung / Farbmarkierung / Markierungen (marks) / Lupe / Sidecar / Sichten (cull). French uses "vous" and Marquée / Rejetée / Neutre (pick / reject / unflagged), Sélectionnées (grid selection), marqueur / note / libellé de couleur / annotations (marks) / loupe / fichier annexe / tri (cull). `test/l10n/locale_layout_*_test.dart` lay out the main pages and dialogs per language at the minimum window size and fail on overflows. The macOS menu bar is translated in `AppDelegate.swift` (`MenuLanguage`), because it follows the language chosen in the app; new entries in `MainMenu.xib` need a line there. Entries macOS adds itself follow the system language. Add new dialogs to `locale_layout.dart`. With `CULLIMINGO_SHOTS=/some/dir` they also save a PNG per screen and print cut-off texts (`CUT`).

## Hooks & CI

- lefthook pre-commit: `dart format` on staged files, `flutter analyze`, version regen. Pre-push runs `flutter test` — red code can't reach the remote; main stays green.
- GitHub (`origin`) is the source of truth; Forgejo only pull-mirrors it (Actions off there). CI is GitHub Actions: `.github/workflows/ci.yml` (format check, analyze, tests on Linux + macOS + Windows, release builds for all three) on push to main and PRs; `release.yml` builds the AppImage, Flatpak, DMG and (via the reusable `windows.yml`: package, Defender scan, install smoke test) the Windows downloads, and publishes the GitHub Release when a `v*` tag is pushed.
- Lint set is `very_good_analysis`. riverpod_lint/custom_lint are deliberately disabled (dependency conflict — see the note in `analysis_options.yaml`); don't try to re-add them without checking that note.
- `CHANGELOG.md` tracks user-facing changes manually (Keep-a-Changelog style).

## Architecture

Feature-first, layered Flutter desktop app. One window, no router.

- `lib/app/` — MaterialApp, dark and light themes, design tokens
- `lib/core/` — cross-cutting: isolate pool, two-tier cache, drift db, LibRaw/libvips FFI (`raw/`, `vips/`, `native/`), files, logging, settings, update check
- `lib/features/<name>/` — each feature owns `data/` (repositories), `domain/` (models, logic), `presentation/` (widgets, Riverpod providers). Features: cull, loupe, filter, inspector, metadata, ingest, export, handoff, delivery, library, naming, settings
- `lib/l10n/` — ARB translation files (`app_en.arb`, `app_fr.arb`, `app_de.arb`), generated `AppLocalizations`, `context.l10n`, and domain-to-UI display helpers
- `lib/shared/` — reusable widgets + freezed models
- `packages/cullimingo_raw/` — placeholder for future FFI package

Key invariants (from `ARCHITECTURE.md`):

- **State:** Riverpod 3 with codegen. Repositories/isolates read state without `BuildContext`.
- **Appearance:** Use `context.palette` for UI colours. Construct `ColorScheme` directly so derived colours follow the palette. Give overlay icons a fixed `AppColors.photoScrim` backing so they work on white pixels too. `PhotoBackground` stays independent of ThemeMode and includes the grid scrollbar. Its standard grid, cell and loupe/compare colours differ. Keep focus borders the same width in all states to avoid image jumps. Keep filmstrip thumbnails on black because dimming uses opacity. Mac and Windows frames follow `app/window_theme.dart`. Leave GTK brightness alone. Layout tests cover both themes. With `CULLIMINGO_SHOTS`, light screenshots go under `light/` and English also cycles every shade with N.
- **Sort and filter:** `Workspace.openImport` reads `defaultSortProvider` once per new tab. Existing tabs keep their own sort. `PhotoSort.isDefault` means the database order (capture time ascending). Saved star filters keep the `minRating` key and default to ≥ when `ratingComparison` is missing.
- **Read model vs. truth:** drift (SQLite) is the fast read model the UI binds to; the filesystem + XMP sidecars are the durable source of truth. Sync on import and on manual refresh (⌘R) — there is no filesystem watcher. XMP round-trips rating/colour/keywords with Capture One and Lightroom; pick/reject lives in a private `cullimingo:` namespace.
- **Keywords:** One entry per keyword, levels joined by `|` (`keyword_text.dart`, #46). `dc:subject` gets the single words and never a `|` (Lightroom can hang on it). `lr:hierarchicalSubject` gets the full list once a keyword has levels or the field exists, because darktable then reads only that. Lightroom Classic 16.1 writes the same form and reads ours cleanly. Capture One 16.6 also adds a middle level (`dogs` in `animals|dogs|poodle`) as a flat keyword, with files from Lightroom too, so keep the format. `darktable|…` entries are hidden but kept. `photos.keywordsEdited` decides whether a write may touch keyword fields: true = edited here, false = leave the file's alone, NULL = not read yet (import still running, or a row from before schema 14), read by `MetadataRepository.withKeywordLevels`. If such a row also has a pending change, the keywords of both sides are kept (with JPEG embedding on, also those inside the JPEG, since it gets rewritten too), since file times can't tell who edited last. `readEmbeddedXmp` must find a JPEG's packet the way `setJpegXmp` does, or a write replaces keywords nobody read. Await that before exporting or editing keywords, and change keywords only through `setKeywords*`. A new import's rows also lack every other mark until `_applyMarks` ran, while the grid is already live and a sidecar write replaces all owned fields. So `withKeywordLevels` also fills such a row from its files (`_fillUnread`, own marks win) before a write, together with their EXIF, since a rotation only means something on top of the file's own orientation. The EXIF pass then skips it. `setOwnMark` tells a mark cleared here from one not read yet. Await it before a rotate too. Editors save IPTC through `CullController.editIptc`, never from the photo they show, which can be older. `CullUndoEntry.unread` plus `fileMarks` let undo bring back a file's mark that was not read yet when it was replaced. `digiKam:TagsList` is not updated, and digiKam prefers it. Sidecar and JPEG writes, imports of marks and syncs go through the queue in `MetadataRepository` (`_queued`), which reads the rows when it is their turn (never await a queued method inside a job), and adopting marks from disk skips rows changed since the snapshot (`_untouched`). Keep both, or an older batch undoes a newer edit. `photos.marksBase` (schema 15) holds the marks from before the first pending change. A database trigger fills and clears it with `marksMtime`, so setters need not know about it. When a sidecar changed since we last read it, the write merges field by field from that base (`marks_merge.dart`); ours wins where both changed. A sync does the same and only calls it a conflict (newer file time wins) when both sides changed the same field. darktable stores a reject as rating -1, so such a file says nothing about the stars. In any file of darktable's (`XmpData.darktable`, also with the setting off) stars and reject are one field, so changing one here and the other there is a conflict. A sidecar that can't be read counts as unchanged, and the marks inside the JPEG beside it are not used. A JPEG changed by another app while a sidecar lies beside it is not merged: the sidecar wins, as on import. NULL base with a pending change means it dates from before schema 15, and the write replaces as before. Everything that rewrites a JPEG goes through `rewriteJpeg`. The undo history is only touched inside a database transaction, which keeps it in the order of the keys.
- **Shutter count:** `{shuttercount}` uses Nikon MakerNote tag `0x00a7` (total), distinct from `0x0037` (mechanical) and `{originalcounter}` (filename). `nikon_shutter_count.dart` reads the nested TIFF in its own byte order from the existing EXIF buffer. Keep `details: false` on the scan path. Schema 13 uses the existing NULL exposure-time marker to refresh Nikon rows once. Import uses `photoStemKey` to fill missing JPEG/HIF counts from a RAW in the same folder. Use `IngestPlan.sampleInput` for the example so the pair and sort order match the copy.
- **Send-to editors:** `ExternalEditor.args` holds typed parameters (Linux and Windows only, since `open -a` drops them for a running Mac app). `parseEditorCommand` splits per platform and nothing goes through a shell. `editorArguments` puts all photos in place of a standalone `%f`/`%F`, else at the end. Under Flatpak `flatpak-spawn` always starts, so `openInApp` checks `hostProgramExists` first.
- **UI isolate is sacred:** decode/encode/hash/large I/O/XMP go through the isolate pool (`lib/core/isolates/preview_pool.dart`). The UI only ever receives results — never block the UI isolate.
- **Two-tier disk cache:** grid thumbnails + screen-res loupe previews, keyed by `path + size + mtime` (+ tier/long-edge salt; no file content is read). Decode once, reuse.
- **Window controls:** Keep `WindowBar` at 52 logical pixels while it hosts window controls, matching the macOS buttons in `MainFlutterWindow.swift`. Keep drag gestures behind interactive widgets. `WindowFrame` reserves the top safe area for other routes, so remove it only on the home page. On KDE Wayland keep the `notify::decorated` hook in `my_application.cc` to prevent a second title bar. For the native title bar use Settings → General and restart, or launch with `CULLIMINGO_SYSTEM_TITLEBAR=1`. Always close via `windowManager.close()` to preserve the exit guard.
- **Quitting on Linux:** window_manager disconnects Flutter's own close handler, so `main.dart` sets `setPreventClose` and quits through `exitApplication`; only then does the exit guard in `app.dart` (sidecars, settings, database) run. `linux/runner/main.cc` ends with `_exit`, because library destructors crash under still-running decodes. Anything that must be saved on quit belongs in that guard.
- libvips must be initialised once on the main isolate before worker isolates spawn (`Vips.warmUpProcess` in `main.dart`) — first-use races freeze the app.

Keyboard shortcuts live in `lib/features/cull/domain/cull_shortcuts.dart` and `lib/features/cull/presentation/cull_page.keyboard.dart`; the wiki's Keyboard page is the as-built source of truth for the keymap, not BUILD_PLAN §7. The grid key handler (`Focus(_gridFocus, onKeyEvent: _onKey)` in `cull_page.dart`) wraps both the grid and `NoMatchesState`; keep it above that branch, or filter keys stop working once a filter empties the grid. When nothing on the page holds the focus, `_reclaimFocus` (`cull_page.grid.dart`) gives it back to the grid, so new toolbar controls and dialogs need no `requestFocus` of their own. Form dialogs with `barrierDismissible: false` need `EscapeCancelsForm` (`lib/shared/widgets/escape.dart`), since Flutter ignores Esc there.

Non-goals (v1): not a RAW developer, not a forever catalog, no AI culling, no in-app video playback.

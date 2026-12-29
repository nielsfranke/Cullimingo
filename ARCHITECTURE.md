# ARCHITECTURE.md — Cullimingo

Short, living architecture notes. The master spec is `BUILD_PLAN.md` (§3 for the
detail); this file records what's actually built and any deviations.

## Shape
Feature-first, layered Flutter desktop app. One window, no router yet.

```
lib/
  main.dart            # entrypoint: window_manager + ProviderScope
  app/                 # MaterialApp, dark and light themes, design tokens (§7)
  core/                # cross-cutting: isolates, cache, db, raw/vips/native
                       # (FFI), files, logging, settings, secrets, update
  features/<name>/     # each owns data / domain / presentation
  l10n/                # ARB files (en/fr/de), generated AppLocalizations, helpers
  shared/              # reusable widgets + freezed models
packages/
  cullimingo_raw/      # (placeholder) future home of LibRaw/libvips FFI
```

## Key decisions
- **Window controls** share a 52-point row with the active toolbar. The
  grid, loupe and comparison each own a `WindowBar` with a drag surface
  behind its controls. `WindowFrame` in the MaterialApp builder listens for
  window events, reserves space for dialogs and secondary routes and keeps
  the Windows and Linux buttons above the Navigator. Only OS full screen
  removes these controls and the resize edges. Keep normal window bounds
  when maximized, minimized or in full screen. `WindowBoundsPersister`
  saves a restored window's position and size together. Flush its timer
  on exit before draining the settings queue.
  macOS uses AppKit's native buttons in a transparent title bar. Disable
  automatic title-bar dragging with `isMovable = false` in this mode.
  Otherwise AppKit also zooms on double clicks on Flutter tools. Explicit
  `performDrag(with:)` still works. Check both the Info button and an empty
  spot on the bar in the running app. Widget tests bypass AppKit.
  Windows keeps its side and bottom frame through `WM_NCCALCSIZE` for the
  current display. On Wayland, GTK 3 requests server decorations at realization.
  When window_manager later disables decorations, the Linux runner tells
  KWin the app draws its own frame. Keep the GNOME header bar choice for
  the system fallback (#21). Right-click menus depend on window manager
  support. Openbox lacks `_GTK_SHOW_WINDOW_MENU` and uses Alt+Space.
  Closing uses the existing guarded path on every platform (#41).
  `systemTitleBar` takes effect at startup. The environment override
  `CULLIMINGO_SYSTEM_TITLEBAR=1` also restores the desktop frame.
- **State:** Riverpod 3 with codegen (`@riverpod`). Repositories/isolates read
  state without `BuildContext`. Convention: providers that expose a
  drift-generated row type (`Photo`, `SavedSelection`) stay classic — the
  generator can't resolve part-file types (InvalidTypeException); everything
  else uses codegen.
- **Read model vs. truth:** drift (SQLite) is the fast read model the UI binds
  to; the filesystem + XMP sidecars are the durable source of truth. Sync on
  import and on manual refresh (⌘R re-scans the folder *and* re-reads the
  sidecars, since 1.17.1 — before that it only picked up added/removed files;
  reopening a folder does both too) — there is **no** filesystem watcher. A refresh only removes
  rows when the listing is complete: a missing/empty root, or a scan that
  couldn't read part of the folder (`FolderScan.unreadable`), adds and
  updates but never deletes. The ingest scan reports the same unreadable
  entries in the plan and the summary, and always reads EXIF for capture
  dates (mtime is only the fallback).
- **Tabs show folders, not owned rows** (#31): `photos.path` is UNIQUE (one
  row per physical file, so marks agree everywhere), and a tab shows every
  row under its folder by path range (`AppDatabase.photosForImport`), not the
  rows whose `importId` matches. A folder and its subfolder can be open side
  by side, both full; `importId` only records who inserted the row. The
  "sub-folders" toggle is a view filter (direct children only) and deletes
  nothing.
- **Import picks** (#36). `_ingestPicks` snapshots the active tab when the
  dialog opens. The Picks filter uses the visible grid result, including
  other filters. Manually enabling "Only import picks" otherwise uses every
  pick in the tab. `IngestPicks` matches full paths against the card scan,
  including when the tab is a DCIM subfolder. In `IngestDialog` a null
  `_pickedSources` means no matching tab. An empty list means zero matches
  and must keep a picks-only import disabled. A paired JPEG leaves the
  shared-stem XMP with its RAW even if only the JPEG was picked.
- **Delete = OS Trash** (`core/files/move_to_trash.dart`), never a silent hard
  delete. Where the trash refuses (network shares have none, GitHub #14) the
  user picks a fallback per run (`core/files/trash_fallback.dart`): a
  same-volume rename into a `_Rejected` folder beside the photos (the folder
  scan skips it below the root), or a permanent delete behind a second
  confirmation. Decided on the real refusal, not by guessing the filesystem.
- **Sidecar naming** (`core/files/sidecar_path.dart`): RAW uses the LR/C1
  shared-stem `DSC1.xmp`. The non-RAW half of a RAW+JPEG pair uses a per-file
  `DSC1.JPG.xmp` (darktable style) so both keep independent marks; a lone
  JPEG keeps `DSC1.xmp` (or an orphaned `DSC1.JPG.xmp` once its RAW is gone).
  A RAW with only darktable's `DSC1.ARW.xmp` reads and writes that one.
  Resolved against the folder listing by `SidecarResolver` (GitHub #3).
- **darktable sidecars** (opt-in, GitHub #35): darktable reads `DSC1.ARW.xmp`
  (5.0 also takes stars and `xmp:Label` from a stem `DSC1.xmp` on import,
  but not a -1 reject; the per-file one wins), rejects as `xmp:Rating=-1`
  (no pick) and labels as
  `darktable:colorlabels`; an `xmp:Label` wins over those but darktable never
  writes it, so a stale one would override later label changes made there.
  With Settings → darktable on, `SidecarResolver(darktable: true)` reads the
  per-file sidecar (falling back to an existing stem one until the first
  write) and `encodeXmp(darktable: true)` writes that dialect: rating always
  (darktable gives a sidecar without one its default 1 star), reject as -1,
  only a pick in `cullimingo:flag`, colour as a dt label. A sidecar that
  binds darktable's namespace is always merged in that dialect, setting or
  not, and its extra labels survive while the colour is unchanged. Reading
  takes rating -1 as reject in every dialect. darktable reads sidecars only
  on import (or with "look for updated XMP files on startup") and rewrites
  them from its own DB, keeping foreign keys like `cullimingo:flag`.
  Marks stay per-file by default; the opt-in propagate-to-pair setting
  (GitHub #12) writes the same mark to both halves (and both sidecars) via
  `CullController._grown`, using `RawJpegPairs.groupOf` (same folder only).
  Rename always takes a target's same-folder, same-stem twins
  (`withStemPartners`) so a `{seq}` rename never splits a pair.
- **darktable edit status**. Opening the darkroom can populate
  `darktable:history_end` with automatic steps alone. [darktable](https://github.com/darktable-org/darktable/blob/release-5.8.0/src/common/history.c#L2051-L2078)
  compares `history_current_hash` with `history_basic_hash` and
  `history_auto_hash`. A match means basic or automatic processing.
  A legacy history without comparison data gets a question mark. The
  sparse `DarktableIndex` reads per-file XMP on a worker on open, refresh
  and XMP re-sync. Grid, loupe and inspector share it (#37). Image previews
  still come from the original file.
- **darktable versions** ([sidecar format](https://docs.darktable.org/usermanual/5.8/en/overview/sidecar-files/sidecar/)).
  `DSC1_01.ARW.xmp` can describe another edit of `DSC1.ARW` (#38). A real
  `DSC1_01.ARW` takes priority. `darktableCompanions` pairs numbered XMP
  and DTDATA masks for ingest, backup, transfer and rename. Reserve virtual
  names in both directions. Even a photo arriving without sidecars can claim
  an existing duplicate's XMP or mask, including at the backup destination.
  A numbered camera filename alone is ambiguous. Only treat an existing
  XMP or mask as a duplicate on import if the base photo is present.
  When planning renames, collect all moving sidecars before allocating
  targets. The batch frees their names along with the photos' names.
  On rename failure, return completed targets to staging before
  restoring the batch so name swaps remain reversible.
  Duplicate marks bypass the photo row and its undo, filter and trash paths.
  Check `xmpMM:DerivedFrom` against the original or its base packet (a
  byte-preserving rename keeps the old reference). Re-read before merging
  marks, reject changed marks and damaged XMP, then replace atomically.
  Deleting a version's XMP leaves its entry in darktable's library. Remove
  individual versions in darktable. Deleting the RAW affects all versions.
- **Orphaned XMPs** (#38). `scanOrphanedXmps` in
  `features/library/data/folder_scanner.dart` uses the same directory listing
  as import. Run it on demand even for tabs with zero photos. An empty
  mount point or incomplete listing is inconclusive. Only report XMPs
  with a recognized photo extension. Bare `a.xmp` files can be presets.
  Check both the exact photo and the possible original of a numbered
  version in the same directory. Links and unsupported files count too.
  For example, `a.raw.xmp` can belong to `a.raw.exr`. Use `composeLatin`
  and lowercase for name comparisons only. Recheck each folder with hits
  once before reporting. This check never edits or removes files.
- **Open Folder** (#39) stores `openFolderParent` only on a manual choice.
  The recent folders list also includes drops and ingest destinations.
- **Embedded XMP in JPEGs** (opt-in, GitHub #32): Lightroom Classic reads
  sidecars only for RAW files, so Settings → JPEG metadata also writes the
  marks into the JPEG's own XMP APP1 segment
  (`features/metadata/data/jpeg_xmp_writer.dart`), after the sidecar write in
  `MetadataRepository`. Only rating, label, pick/reject and keywords are
  replaced (`mergeXmpMarks`), so camera/LR IPTC in the original survives; the
  scan data is copied byte for byte (tmp + rename, on an isolate). Extended
  XMP or a packet over 64 KB leaves the file alone. The new photo mtime is
  stored so ⌘R doesn't report our own write as a change. Off by default: the
  only other write to originals is the lossless EXIF rotate.
- **UI isolate is sacred:** decode/encode/hash/large I/O/XMP go through the
  isolate pool (built in Phase 2). The UI only ever receives results.
- **Localization:** Flutter's built-in `gen-l10n` (`l10n.yaml`, template
  `lib/l10n/app_en.arb`, plus `app_fr.arb` and `app_de.arb`; `format: true`
  keeps generated files formatted for CI). Language defaults to the OS locale
  with English fallback (`resolveAppLocale` overrides `gen-l10n`'s alphabetical
  `supportedLocales` order so unsupported locales never fall back to `de`), and
  can be switched in Settings → General (`AppLanguage`, persisted in
  `AppSettings.language`). Widgets read `context.l10n` (falls back to English
  when an isolated widget test omits delegates); non-widget UI controllers
  (e.g. `CullJobRunner`) use `resolveAppLocalizations`. Errors crossing
  isolates or data layers carry structured enums/sealed types
  (`DestinationProblem`, `TemplateFileErrorKind`, `ContactSheetErrorDetail`)
  and are formatted at the UI edge (`lib/l10n/l10n_helpers.dart`) so
  `BuildContext` never enters isolates. Logs, MCP tool descriptions/responses,
  XMP field values, engine tokens, stored preset/enum keys, and naming tokens
  (`name_element.dart`) stay in English.
- **Two-tier disk cache:** grid thumbnails + screen-res loupe previews, keyed by
  `path + size + mtime` (+ tier/long-edge salt; no file content is read — see
  `core/cache/file_signature.dart`). Orientation is covered indirectly: a JPEG
  rotate rewrites EXIF (new mtime), a RAW rotate is a widget-layer turn.
  Decode-once, reuse.

- **Copy pipeline** (import + handoff, `core/files/`): `verifiedCopy` writes
  each copy to a hidden `.<name>.<random>.part` (O_EXCL), flushes and
  verifies it there, then publishes it with `publishNoReplace` (`link(2)`,
  else `renameat2`/`renamex_np` no-replace, else a checked rename) — a final
  name is never replaced and never holds a partial file. Sources modified
  within `kSourceQuietPeriod` are held back (`sourceBusy`). The app's copies
  run through `watchedCopy`: own isolate, progress heartbeat, killed after
  `kCopyStallTimeout` without progress or when the run abandons it (Cancel
  grace in `runIngest`, listener cancel in `runTransfer`). Before a run,
  `checkDestinations` refuses a destination whose remembered volume (mount
  point, `AppSettings.destinationVolumes`) isn't the one it now resolves to,
  a vanished import root, and too little free space per filesystem; its
  mount points become per-copy volume guards. Without a remembered volume,
  `unmountedDriveFor` still refuses a root under `/Volumes` / `/media` /
  `/run/media` whose path resolves to a volume outside that folder, and (Linux)
  one under an `/etc/fstab` mount point missing from mountinfo; `/mnt` is
  judged by fstab only. Each run first sweeps stale part files (created > 1 h
  ago by the epoch seconds in their name — file times can't tell: a copy
  backdates its part's mtime and exFAT/FAT have no real ctime — exact
  `kPartFileName` pattern) from its destination folders,
  non-recursively, on an isolate alongside the copies (`part_cleanup.dart`).
  The import's backup root is
  always verified. Volume info is libc FFI (`posix_fs.dart`): `statfs` on
  macOS, `/proc/self/mountinfo` + `statvfs` on Linux, 64-bit layouts only;
  Windows uses kernel32 (`windows_fs.dart`: `MoveFileExW` without the
  replace flag as the atomic no-replace publish, `GetVolumePathNameW` +
  `GetDiskFreeSpaceExW` for volume and room). The POSIX mount heuristics
  (`/Volumes`, `/media`, fstab) don't apply on Windows, where a gone drive
  letter leaves no folder behind.

- **ContactSheet jobs and folder links** (`features/handoff/`): a send
  resolves its gallery *before* rendering. A "New shoot"
  (`GalleryJobPlan`: optional parent, optional year, shoot, optional upload
  sub-gallery, siblings; `data/gallery_job.dart`) re-lists the tree, matches
  each level among its siblings only (trimmed, case-folded), refuses an
  ambiguous level before creating anything, then creates the missing levels.
  Only the upload target (sub-gallery, or the shoot itself when there is none)
  gets `mode: collaboration` (Review), and only when asked; other levels send
  no mode, so the server inherits parent/preset. After an upload the shoot
  folder is linked to the gallery in `AppSettings.contactSheetLinks`
  (`domain/cs_links.dart`: gallery id, server, uploaded local paths, plus the
  uploads into earlier galleries from that folder; capped, oldest pruned).
  The dialog preselects the folder's (or nearest ancestor's) link. A pull
  trusts the uploaded paths: a name they record only matches in the folder it
  was uploaded from, even with a single candidate — a same-named photo in
  another folder is skipped and counted ("n skipped") instead of marked; only
  what reached the gallery is recorded (a cancelled upload doesn't record the
  rest). The pull pins the import and reads its rows from the database before
  the network call, so a tab switch can't redirect its marks, and only one
  ContactSheet job runs at a time, whether the app or automation started it.
- **AI access / MCP** (`features/automation/`, off by default): the running
  app serves MCP over HTTP (`POST /mcp`, plain JSON replies, no SSE or
  sessions) on 127.0.0.1 only. `mcpRefusal` rejects a foreign `Host` (DNS
  rebinding), any `Origin` (browsers) and a missing/wrong Bearer key (constant
  time); the key lives in the SecretStore (`mcp.token`). Tool calls that
  change state run one at a time through an `McpLock`; status, cancel and
  the gallery list bypass it so they answer while a pull or an approval
  waits. Unknown argument names and out-of-range numbers are refused (a typo
  must not fall back to "the whole selection", a rating of 42 is not a 5);
  only JSON-RPC 2.0 with a real id, and an unknown `MCP-Protocol-Version`
  header is a 400. `McpController` (keepAlive) keeps what Settings asked for
  apart from what runs, restarts one at a time, and bumps a generation on
  every on/off/port/key change: a server or a queued call of an old
  generation does nothing. It starts at launch from
  `AppSettings.mcpEnabled/mcpPort` and from Settings → AI access. Without
  `photo_ids`, tools use the selection as the app's actions do (photos the
  filter hides are left out) and refuse when the user switched tabs since
  the call read the folder; a pull finds its tab by folder path, never as
  "the active tab", and reports its own outcome. Paths and names are compared after
  `composeLatin` (`core/text/latin_text.dart`, tables generated by
  `tool/gen_unicode_latin.py`): macOS hands out decomposed umlauts, models
  and ContactSheet send composed ones. Accents are never dropped when
  comparing paths ("Muller" ≠ "Müller"); only the loose gallery search strips
  them, and offers ranked `similar` galleries (edit distance) when nothing
  matches. The model instructions stay workflow-neutral; ContactSheet search
  advice lives in that tool's own description. The tools (`cullimingo_tools.dart`) read the active tab's rows
  straight from the database and compute brackets with `groupingsOf` — the
  grid's photo stream can lag right after a scan or tab switch — and a pull
  passes its pinned import id to the runner. The few page-owned steps (open
  or switch to a folder, refresh, reveal, the approval dialog) go through
  `AutomationBridge`, which the cull page fills while mounted; an already
  open folder is switched to without a re-scan. Besides ContactSheet the
  tools cover the general culling loop: select by a file-name list
  (`matchPhotoIds`), saved selections, list filters (rating range, camera,
  capture time, keyword), RAW+JPEG twins (`expand_pairs`/`whole_pair`), the
  grid's view filter (`set_view_filter` → `PhotoFilter`), and local export /
  copy / move through the same `CullJobRunner` paths the dialogs use (export
  refuses to overwrite an original and names earlier renders it replaces).
  Export and transfer compare folders and files by disk identity
  (`identicalSync`), not text: a destination that is the source folder in
  other case, other Unicode composition or through a symlink is refused,
  an export never replaces an original and replaces earlier renders only
  with `replace_existing`, and `runTransfer` itself skips (never deletes) a
  file whose destination is the source. `job_status` / `cancel_job` cover
  ContactSheet, export and transfer (`CullJobRunner.last*Result`);
  `set_marks` honours the propagate-to-bracket/pair settings like keyboard
  marking; export/transfer carry `destructiveHint`.
  Uploads, exports and copies/moves always need an
  in-app yes (`approval_dialog.dart`, declined after 50 s, under typical
  60 s client timeouts; a yes after the deadline never counts) and refuse
  while another ContactSheet job runs;
  `CullJobRunner.lastContactSheetResult` reports how a send/pull ended (a
  cancelled job's late finish can't overwrite the next one's). Marks go
  through `CullController` batch paths, so ⌘Z undoes them. Deviation from the
  Gemini review: open folder/refresh stay in the page mixin behind the bridge
  instead of moving into providers.

## Deviations from BUILD_PLAN.md (keep this list honest)
- **Missing/tiny-preview RAW fallback:** embedded JPEGs remain the normal fast
  path, including previews smaller than the current loupe tier. When a RAW has
  no JPEG preview or only an unusably small one (long edge below 512 px), the
  preview workers perform a neutral LibRaw demosaic and cache an sRGB JPEG.
  This is a culling fallback for files such as Nikon HLG NEFs, not a
  colour-managed RAW developer. `core/raw/raw_display_jpeg.dart` is the one
  entry point (preview pool, export, legacy extractor); the inspector and the
  folder scanner read the embedded JPEG directly because they only want its
  EXIF. Grid/loupe decodes use LibRaw's half-size mode whenever half the
  sensor still covers the tier (LibRaw has no C setter for it and the struct
  bindings are 0.21-only, so `setLibRawHalfSize` locates the field on the
  running library via two C setters; if it can't, a downscaled request fails
  over to the embedded JPEG rather than a full-sensor demosaic). LibRaw reports
  undecodable data (Nikon HE/HE\*) only through its data-error callback, which
  some decoders call from OpenMP threads, so it is a `NativeCallable.listener`
  and a reported error discards the render. The pool's watchdog is 12 s per
  job; a worker announces when it enters the demosaic, and only that job gets
  the 60 s budget (GitHub #5). Each worker keeps its last demosaic bitmap
  (`DemosaicCache`: one entry, ≤ 64 MB, 20 s TTL, keyed by path + size +
  mtime), and the pool routes other tiers of that file to that worker —
  holding them back while the decode is still running — so the grid and loupe
  tiers share one half-size decode (GitHub #7). A large sensor's full-size
  bitmap (45 MP ≈ 135 MB) is over the cap, so its full tier still decodes on
  its own. RAW cache keys carry a render version (`_rawRenderVersion` in
  `preview_cache.dart`) so pipeline changes re-extract stale previews.
- **Deliberate cull ↔ filter/inspector coupling** (July 2026): pure grouping
  domain (bursts, RAW+JPEG pairs, brackets) lives in `shared/grouping/` and
  orientation math in `core/raw/`, so features no longer reach into
  `cull/domain`. What remains is presentation-level and intentional: the
  session state (`workspaceProvider` → `currentImportProvider` →
  `photosProvider`) and the selection (`cullControllerProvider`) are owned by
  cull, and filter/inspector read them (e.g. the "selected only" chip); cull
  composes filter's widgets. Fully inverting that means extracting a session
  module — do it only with a concrete need, not for the diagram.
- **Naming:** package `cullimingo`; native package `packages/cullimingo_raw/`.
- **riverpod_lint + custom_lint deferred** (June 2026): riverpod_lint (dev) needs
  `analyzer_plugin ^0.14.0`; custom_lint only supports `<=0.13.0`. Not
  co-resolvable with riverpod 3.3 + drift_dev. `very_good_analysis` is the active
  linter. Re-add + uncomment the `custom_lint` plugin in `analysis_options.yaml`
  once custom_lint catches up.
- **freezed on prerelease** `^3.2.6-dev.1`, forced by `riverpod_generator 4.0.4`.
  Pin to stable freezed 3.x when possible.
- **Keymap grew past the §7 draft**: `M` (edit metadata), `T` (apply metadata
  template) and `,`/`.` (rotate) were added; `E` was repurposed from the
  draft's "export selected" to "send to primary editor" once export moved to
  `⌘/Ctrl-S` (`lib/features/cull/domain/cull_shortcuts.dart`,
  `lib/features/cull/presentation/cull_page.keyboard.dart`). The wiki's
  [Keyboard](https://github.com/nielsfranke/Cullimingo/wiki/Keyboard) page
  is the as-built source of truth, not §7.

## Build / CI
- CI on GitHub Actions (`.github/workflows/ci.yml`; originally Forgejo Actions,
  moved once GitHub became the source of truth and Forgejo a pull mirror).
  Jobs: `analyze`, `test-linux`, `test-macos`, `test-windows`, `build-linux`,
  `build-macos`, `build-windows`.
  Releases: `.github/workflows/release.yml` on a `v*` tag.
- Local dev: macOS needs full Xcode + CocoaPods; Linux needs the GTK dev libs
  listed in the CI workflow.
- Linux ships as the AppImage (with zsync update info) and as a Flatpak built
  from source (`flatpak/flatpak-flutter.yml` → flatpak-flutter →
  `tool/build_flatpak.sh`, served from a self-hosted signed repo on GitHub
  Pages; the
  native libs are manifest modules installed into `/app/lib`, which is also
  the Flutter bundle's `lib/`). Under Flatpak, host tools (`gio trash`, `lsblk`/`udisksctl`,
  `ffmpeg`, "Send to" editors, FileManager1 reveal) run via
  `flatpak-spawn --host` (`core/files/host_command.dart`), and the in-app
  update check is off because `flatpak update` delivers updates. The Flatpak's ID
  (`io.github.nielsfranke.Cullimingo`) comes in at runtime from `FLATPAK_ID`
  (`linux/runner/my_application.cc`); other Linux builds keep the compiled-in
  `cc.nielsbox.cullimingo`, which names their data folder.
- In-app updates (`lib/core/update/`): `install_target.dart` detects how this
  copy was installed (NSIS/MSI/`.app`/AppImage, else none),
  `update_installer.dart` downloads the release's package, checks it against
  the Ed25519-signed `latest.json` (`update_manifest.dart`, key in
  `release.yml` → `tool/update_manifest.py`) and hands it to a detached helper
  (PowerShell / `sh`) that installs after the app quits and relaunches it.
- Windows: the `windows/` runner applies the resolved interface brightness
  to the caption through `cullimingo/appearance`. The libvips/LibRaw DLLs come
  from libvips' official
  `build-win64-mxe` zip (LibRaw ships inside it as `libraw_r-25.dll`; its
  SHA-256 is pinned in `windows/packaging/vips.sha256`) and sit beside
  `cullimingo.exe` with the VC++ runtime. Shipped **unsigned**, packaged like
  rawtonic: per-user NSIS setup, per-machine MSI, portable zip, checksums
  (`tool/bundle_windows.ps1`, `.github/workflows/windows.yml`: Defender scan
  + install/start/uninstall smoke per download, called by `release.yml`).
  Cards are drive letters (`GetLogicalDrives`/`GetDriveTypeW`, the system
  drive excluded) picked up by the same poll as macOS volumes; Recycle Bin
  through PowerShell + .NET `FileSystem.DeleteFile(SendToRecycleBin)`; Store
  apps as editors through their execution aliases. App data lives under
  `%APPDATA%`/`%LOCALAPPDATA%\cc.nielsbox\Cullimingo` (the runner's
  CompanyName).

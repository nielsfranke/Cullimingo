<p align="center">
  <img src="assets/branding/cullimingo_icon.png" width="120" height="120" alt="Cullimingo">
</p>

<h1 align="center">Cullimingo</h1>

<p align="center">
  A fast, open-source, cross-platform <b>photo-culling</b> app for professional
  workflows.<br>
  <b>Ingest → cull → filter → export → hand off.</b> Speed is the product. 🦩
</p>

<p align="center">
  <img alt="License" src="https://img.shields.io/badge/license-AGPL--3.0-blue">
  <img alt="Platform" src="https://img.shields.io/badge/platform-macOS%20%C2%B7%20Linux%20%C2%B7%20Windows-1f6feb">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.44-027DFD?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white">
</p>

<p align="center">
  <a href="https://github.com/nielsfranke/Cullimingo/wiki"><b>User guide</b></a> ·
  <a href="https://github.com/nielsfranke/Cullimingo/wiki/Keyboard">Keyboard</a> ·
  <a href="https://github.com/nielsfranke/Cullimingo/wiki/Screenshots">Screenshots</a> ·
  <a href="ARCHITECTURE.md">Architecture</a> ·
  <a href="BUILD_PLAN.md">Build plan</a> ·
  <a href="LICENSE">License</a>
</p>

A flamingo is nature's culler: a *filter feeder* that pumps in huge volumes,
ejects the water and mud, and keeps only what's worth keeping. That's the job —
get through thousands of frames and keep the keepers, fast.

<p align="center">
  <a href="https://github.com/nielsfranke/Cullimingo/wiki/Screenshots">
    <img src="docs/screenshots/01-cull-grid.jpg" alt="Culling a shoot in the Cullimingo grid" width="860">
  </a>
</p>
<p align="center"><sub>Rating, flagging and colouring a shoot in the grid · <a href="https://github.com/nielsfranke/Cullimingo/wiki/Screenshots">more screenshots →</a> · placeholder photos via <a href="https://picsum.photos/">Lorem Picsum</a> (Unsplash; see <a href="docs/screenshots/CREDITS.md">credits</a>)</sub></p>

## About

Photography software keeps drifting behind subscriptions and the cloud, while
the open-source side stays thin — capable, but rarely polished for a real
culling session. I wanted a fast, keyboard-first culling app I owned outright,
so I built one for my own photo workflow and shared it. Bug reports and
feedback are very welcome — see [Bug reports & feedback](#bug-reports--feedback).

## Download

Grab the latest build from the
[**Releases**](https://github.com/nielsfranke/Cullimingo/releases/latest) page.

- **Linux** — download the `.AppImage`, make it executable, and run it:
  ```sh
  chmod +x Cullimingo-x86_64.AppImage
  ./Cullimingo-x86_64.AppImage
  ```
- **Linux (Flatpak)** — install from Cullimingo's own Flatpak repository
  (x86_64 and ARM); it updates through `flatpak update` or your software
  centre:
  ```sh
  flatpak install --user https://nielsfranke.github.io/Cullimingo/io.github.nielsfranke.Cullimingo.flatpakref
  ```
- **macOS** — download `Cullimingo-arm64.dmg` for Apple Silicon (M1 and
  later) or `Cullimingo-x86_64.dmg` for Intel Macs (macOS 12 or later). Open
  it and drag **Cullimingo** to **Applications**. The app is signed and
  notarized by Apple.
- **Windows** (10 and 11, x64) — three downloads with the same app:
  `Cullimingo_<version>_x64-setup.exe` installs it for your user (no
  administrator rights), `Cullimingo_<version>_x64.msi` for everyone on the
  PC (needs an administrator), and `Cullimingo_<version>_x64-portable.zip`
  runs from any folder. They are **not code-signed**, so Windows shows
  "Windows protected your PC" on first start: compare the file's SHA-256
  (`Get-FileHash <file>` in PowerShell) with `SHA256SUMS-windows.txt` on the
  release page, then click **More info → Run anyway**. If your antivirus
  removes the setup `.exe`, use the `.msi` or the portable zip.

All builds are self-contained — no Homebrew, apt or other libraries needed. See
[DISTRIBUTION.md](DISTRIBUTION.md) for the details.

## What it does

- **Cull at speed** — open a folder of RAWs, JPEGs or HEIC/HIF → virtualized,
  dense dark grid → keyboard rate / flag / colour that persists instantly. Turn
  on auto-advance (Settings → General) to jump to the next photo after each mark.
  Multi-select + batch marking, a right-click menu and tabs for multiple
  folders. Delete moves originals and their main XMP files to the Trash.
  **Open Folder** starts one level above the last folder you chose.
  Hover over a filename in the grid, loupe or compare view to see the full
  path. Press `I` to see and copy it in the inspector, or right-click the
  photo in the grid or loupe and choose **Copy file path**.
- **Loupe & compare** — full-screen loupe (zoom/pan, neighbour prefetch) and a
  2-up / n-up compare view, both keyboard-cullable.
- **Exposure brackets** — auto-detected from EXIF and collapsed to one cell per
  bracket in the grid (the reference frame badged with its count). Expand a
  selection to every ±EV sibling with `G` — so client picks re-attach their
  brackets before export — plus optional mark-the-whole-bracket, and manual
  stack / unstack that round-trips via XMP.
- **Real filtering & selections** — quick-filter bar (rating / flag / colour /
  keyworded / selected, live counts), live filename search, a RAW / JPEG
  file-type filter, saved named selections, and ⌘F find by a pasted filename
  list. Import a Picdrop/CSV list to select the matching RAWs.
- **Ingest** — verified (SHA-256) card import with a token-based rename template,
  dual-destination (the backup is always read back), throughput readout, and
  auto card-detect that opens Import on insert. Pick which shooting days to
  bring in, with or without the JPEGs. To cull before copying, open the card,
  flag keepers with `P`, then choose **Import → Only import picks**. Turn on
  the Picks filter first to import just the picks visible in the grid.
  Cullimingo writes to hidden temporary files and never replaces existing
  files. It checks for full or disconnected drives before copying and warns
  you if it couldn't read part of the card.
- **Metadata & interop** — XMP sidecars round-trip rating + colour + keywords
  with Capture One and Lightroom (read embedded XMP too); pick/reject lives in a
  private `cullimingo:` namespace. Re-sync adopts external edits, flags conflicts.
- **darktable**. Open a folder or refresh it with `Ctrl+R` or `⌘R`.
  `dt ✓` means the original's XMP reports a darktable edit. `dt ?` means
  the history is inconclusive. Previews do not render darktable edits.
  Click the `+N` count in the grid, loupe or inspector to rate, flag or
  label individual duplicates. These controls save directly to the numbered
  XMP files. Grid shortcuts and filters still apply to the original.
  Picks are private to Cullimingo. To load changed marks in an existing
  darktable library, enable [checking for updated XMP files on startup](https://docs.darktable.org/usermanual/5.8/en/overview/sidecar-files/sidecar/)
  and accept the updates. Remove individual duplicates in darktable.
  If you delete an original, **More → Find orphaned XMP files…** checks the
  open folder for leftover files like `IMG.CR2.xmp` and `IMG_01.CR2.xmp`.
  It follows the subfolder setting and works even when no photos remain.
  You can copy each path or reveal the XMP in your file manager. The photo
  may still be in the Trash or in `_Rejected`. The check leaves all files
  untouched and skips ambiguous names like `IMG.xmp`.
- **Captioning for journalists** — a full IPTC Core editor (single photo or
  batch), saved metadata templates with named snapshots and apply-on-ingest,
  `=code=` replacements and multi-field "hot codes",
  IPTC Subject Code / Media Topics, and offline GPS→city reverse geocoding.
  Exports embed IPTC as both XMP and legacy IIM.
- **Export** — non-modal background export (bounded-concurrency isolate pool):
  resize / quality / sharpen / rename template / size cap, into one folder or
  beside each original — keep culling while it runs. RAW exports use the
  embedded preview.
- **Hand-off** — drag originals straight to Finder, verified copy / move the
  selection (with XMP sidecars) to any folder, send it to your own editors
  (Capture One / Lightroom / Photoshop / GIMP / …) via the right-click menu or
  ⌘E, wire it straight to an agency over FTP / FTPS / SFTP, or send to / pull
  client ratings back from a
  [ContactSheet](https://github.com/nielsfranke/contactsheet) gallery.
- **Polish** — metadata inspector, burst & duplicate grouping (+ perceptual-hash
  "find similar"), RAW+JPEG pairing, configurable shortcuts, performance presets,
  in-app log viewer, reopen-last-folders.

RAW preview extraction is C/C++ FFI via **LibRaw** (no Rust); thumbnails decode
and resize off the UI isolate through **libvips**. The UI isolate never blocks.

Cullimingo is **not** a RAW developer, not a forever catalog, and **no AI
culling** in v1 — see [`BUILD_PLAN.md`](BUILD_PLAN.md) for the non-goals. Video
is culled by its poster frame; playback hands off to your **system player**
(no in-app playback).

## Keyboard

| Keys | Action |
| --- | --- |
| arrows | navigate the grid · `Home` / `End` first / last photo · `PgUp` / `PgDn` one screen |
| `1`–`5` | rate · `0` / `Delete` clears |
| `P` / `X` | pick / reject |
| `6 7 8 9` | colour: red / yellow / green / blue · `Backspace` purple |
| `Space` | select · ⌘/Ctrl-click toggle · Shift-click range |
| `G` | expand the selection to its exposure bracket |
| `Enter` / `F` | loupe · `C` compare · `B` burst |
| `I` | metadata inspector · `K` keywords |
| ⌘/Ctrl `O` `T` `W` `A` `F` `S` `E` `R` | open · new tab · close tab · select all · find · export · send to primary editor · refresh |
| `?` | shortcuts cheat sheet (rebindable in Settings) |

**Instantly familiar** — the defaults follow the de-facto culling keys
(`1`–`5` rate, `0` clears, `P`/`X` pick/reject, `6`–`9` colours). No new
muscle memory to learn, and every key is rebindable in Settings. For a
pick/reject-through-the-shoot pass, enable **Auto-advance to the next photo
after rating or flagging** in Settings → General.

Full list: [**Keyboard** on the wiki](https://github.com/nielsfranke/Cullimingo/wiki/Keyboard).

## Documentation

| | |
|---|---|
| 📖 **[User guide](https://github.com/nielsfranke/Cullimingo/wiki)** | What Cullimingo does and how to cull with it |
| ⌨️ **[Keyboard](https://github.com/nielsfranke/Cullimingo/wiki/Keyboard)** | The full keyboard map |
| 🖼️ **[Screenshots](https://github.com/nielsfranke/Cullimingo/wiki/Screenshots)** | Grid, loupe, compare and the inspector |
| 🛠️ **[Development](https://github.com/nielsfranke/Cullimingo/wiki/Development)** | Set up, run and build from source |
| 🎞️ **[RAW & interop](https://github.com/nielsfranke/Cullimingo/wiki/RAW-and-Interop)** | LibRaw, libvips, XMP round-trip with C1 / Lightroom |
| ✍️ **[Captioning & delivery](https://github.com/nielsfranke/Cullimingo/wiki/Captioning-and-Delivery)** | IPTC templates, hot codes, reverse geocoding, FTP/FTPS/SFTP wire transmission |
| 🏗️ **[Architecture](ARCHITECTURE.md)** | Layers, isolates, cache — the technical map |
| 🗺️ **[Build plan](BUILD_PLAN.md)** | Phased plan, locked stack and rationale |

## Develop

```bash
flutter pub get
dart run build_runner watch --delete-conflicting-outputs   # keep running
flutter run -d macos      # or: -d linux / -d windows
```

macOS needs Xcode + CocoaPods; Windows needs the Visual Studio 2022 Build Tools
(C++ workload plus "C++ ATL") and Developer Mode. Every platform needs LibRaw
and libvips for RAW/thumbnail decode (`brew install libraw vips`, the distro
`-dev` packages, or on Windows the DLLs from libvips' `build-win64-mxe` zip,
which includes LibRaw, next to `cullimingo.exe`).
Full setup and the pre-commit checks are in
[**Development**](https://github.com/nielsfranke/Cullimingo/wiki/Development).

## Bug reports & feedback

Please [**open a GitHub issue**](https://github.com/nielsfranke/Cullimingo/issues/new)
for bugs, questions and feature ideas — rather than email. Issues keep the
details, screenshots and follow-ups in one place, other users with the same
problem can find them, and you get notified when a fix ships. A useful bug
report says which Cullimingo version you run (Settings → About), your OS
(Mac model, Linux distro or Windows version), and — for files that don't display — the camera
model and file type (e.g. Sony `.ARW`).

## Support

Cullimingo is free, open-source, and built in my spare time. If it saves you
time on a shoot and you'd like to help keep it going, you can buy me a coffee —
every bit is appreciated. ☕

[![Support me on Ko-fi](https://img.shields.io/badge/Support%20me-Ko--fi-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/nielsfranke)

## License

[GNU AGPL-3.0-or-later](LICENSE). Cullimingo is free software — use, modify, and
self-host it freely. If you distribute a modified version, you must release your
changes under the same license and make the corresponding source available.

Contributions are welcome under a simple
[Contributor License Agreement](CLA.md).

Reverse geocoding uses place data from [GeoNames](https://www.geonames.org)
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), bundled as
`assets/geo/cities.tsv.gz` (regenerate with `tool/build_gazetteer.sh`).

The Media-Topics autocomplete uses the [IPTC Media Topics
NewsCodes](https://cv.iptc.org/newscodes/mediatopic/) ([CC BY
4.0](https://creativecommons.org/licenses/by/4.0/), © IPTC), bundled as
`assets/iptc/mediatopics.tsv.gz` (regenerate with
`tool/build_media_topics.sh`).

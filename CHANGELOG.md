# Changelog

All notable user-facing changes to Cullimingo. The format loosely follows
[Keep a Changelog](https://keepachangelog.com/); dates are `YYYY-MM-DD`.

## 1.31.2 — 2026-12-31

### Changed
- The naming elements (job name, counter, date and so on) are in German or
  French when Cullimingo is. Saved presets keep working, and the English names
  can still be typed.

### Fixed
- Clicking several naming elements one after another adds them to the pattern.
  Before, each one replaced what was already in the field.

## 1.31.1 — 2026-12-31

### Added
- Hasselblad `.fff` files (saved by Phocus) are shown next to `.3FR`. Checked
  with files from the CFV, H3D, H4D, H6D, X1D II and X2D.

### Fixed
- Marking a photo here after Lightroom or another app changed its sidecar no
  longer undoes that app's changes. Each field you did not touch in Cullimingo
  keeps what the other app wrote, and keywords from both sides are kept. Before,
  this only worked after a Refresh.
- The macOS menu bar is in German or French when Cullimingo is.
- In German and French, the filter bar shows all colour labels at the default
  window size.
- The IPTC editor offers GPS lookup and capture time also for photos that were
  still being read when it was opened.
- Marking a photo while its folder is still being opened for the first time no
  longer erases what its sidecar already says: caption and other IPTC fields,
  colour label, rating, pick/reject and rotation. Undo brings back the
  sidecar's mark.
- Rotating a JPEG right after rating it no longer loses the rotation in the file
  when marks are also written into JPEGs, and undo takes back quick changes in
  the right order.
- Rotating a photo in that time turns it from its real orientation. Before, a
  portrait JPEG could get a wrong orientation written into the file.
- The IPTC editor and the inspector only save the fields you changed, even if
  the folder finished loading while they were open.
- A folder whose first import was cut short gets the missing capture times,
  sizes and orientations when it is opened again.

## 1.31.0 — 2026-12-31

### Added
- On Linux and Windows, editor commands can say where the photos go: write
  `%f`, for example `editor %f --new-window`. Without it they are added at the
  end, as before. Thanks to elfroggio for the suggestion (#45).
- Keywords can have levels: type `animals | dogs | chihuahua` in the keyword
  editor (**K**) or a metadata template. darktable, Lightroom Classic and
  Capture One read them as a keyword tree, and levels written by darktable or
  Lightroom now show in Cullimingo. Capture One also lists a middle level such
  as `dogs` on its own, as it does with files from Lightroom.
  Thanks to elfroggio for the suggestion (#46).

### Changed
- Rating or labelling a photo no longer rewrites the keywords in its files.
  Only editing keywords does.
- A keyword containing a comma is shown in quotes in the editor and stays one
  keyword when saved.

### Fixed
- Keywords changed in Cullimingo now also reach darktable when the file
  already had keywords with levels.
- Marking a photo while a large batch is still being saved no longer risks the
  older marks landing in the file last.
- A JPEG that could not be written (see **Settings → JPEG metadata**) is tried
  again the next time the photo is marked.
- With darktable sidecars on, a JPEG next to a RAW file no longer takes over
  the RAW file's marks.

## 1.30.1 — 2026-12-30

### Fixed
- On Windows, **Add editor…** now refuses batch files (`.bat`, `.cmd`) typed
  into the file window, like the command dialog already does.
- Stacking and unstacking no longer change selected photos that the current
  filter hides. Frames inside a collapsed stack still come along.

## 1.30.0 — 2026-12-30

### Added
- On Linux and Windows, add an editor as a command with parameters in
  **Settings → Delivery**, for example `darktable --library :memory:`.
  Existing editors can be edited there too. Thanks to elfroggio for the
  suggestion (#45).
- The keyword editor (**K**) offers the last keywords you saved when a photo
  has none yet. Enter applies them, typing replaces them (#45).

### Fixed
- Saving keywords now asks first when a photo would lose keywords the
  editor didn't show, for example with several photos selected.
- **Edit keywords** and **Edit metadata** in the menu no longer change a
  photo that the current filter hides.
- On macOS and in the Flatpak, sending photos to an editor now shows an
  error when it can't be opened, instead of reporting success.

## 1.29.0 — 2026-12-29

### Changed
- Window controls now share the toolbar on macOS, Windows and Linux,
  leaving more space for photos. Drag a free area to move the window.
  Use the back arrow or Esc to leave the loupe or comparison. To restore
  the separate title bar, select it in **Settings → General** and restart.
  On Windows 11, use Win+Z for Snap Layouts. Hovering over the integrated
  maximize button does not open that menu.

## 1.28.0 — 2026-12-29

### Added
- Choose a dark, light or system interface in **Settings → General**. The
  default stays dark. Set the photo background independently to black,
  dark grey, 50% grey, light grey, white or the original background.
  Press **N** to cycle through them in the grid, loupe and comparison view.
  Both choices are saved. Thanks to krasnovmain for the suggestion (#44).

## 1.27.0 — 2026-12-27

### Added
- **Shutter count** in Import, Rename and Export reads the total count from
  Nikon NEF, NRW and JPEG files that contain it. Combine compact date, time
  and shutter count to get `20260928_091613_7177.NEF`. On import, a JPEG
  or HIF without a count can use its paired RAW's count. If no count is
  available, the element stays blank. An otherwise empty filename keeps
  its original name. Thanks to olidie for the suggestion (#42).

## 1.26.0 — 2026-12-26

### Added
- **Original counter** in Import, Rename and Export keeps the digits at the
  end of a filename, including leading zeros. Both `DSCF0042.RAF` and
  `_SCF0042.RAF` give `0042`. If no digits end the name, the element keeps
  the full name without its extension (#43).
- Choose the default sort field and direction for new folder tabs in
  **Settings → General**. Open tabs keep their current order (#43).
- Use the menu beside the stars to filter by **exactly** (=), **at least**
  (≥) or **more than** (>) the selected number of stars (#43).

### Changed
- Refined French labels for selections, flags, import and keyboard
  shortcuts, thanks to jcguillot (#42).

## 1.25.0 — 2026-12-25

### Added
- **French and German** interface. Cullimingo follows the system language and
  falls back to English; choose another in Settings → General. Key names and
  file sizes follow the language too (Strg, Maj, Go).

## 1.24.0 — 2026-12-24

### Added
- **Camera serial** element for file and folder names in Import, Rename and
  Export, to tell two bodies of the same model apart. It stays empty when a
  camera doesn't store its serial number in the standard EXIF field, as Sony
  doesn't (#42).

## 1.23.0 — 2026-12-24

### Added
- **Page Up** and **Page Down** move by one screen in the grid and by one
  photo in the loupe. Both keys are fixed now: a shortcut you had put on one
  of them goes back to its default (#41).
- **Tab** in the filename search keeps the search and returns to the grid,
  like Enter (#41).

## 1.22.0 — 2026-12-23

### Added
- **Home** and **End** jump to the first and last photo in the grid, the
  loupe and the compare view. Both keys are fixed now: a shortcut you had
  put on one of them goes back to its default (#41).
- **Esc** clears the filename search and returns to the grid. It also closes
  Settings, Keywords, Hot codes, Code replacements and the metadata template,
  and asks first if you changed something (#41).

### Fixed
- After a filename search the arrow keys changed the thumbnail size instead of
  moving between photos, even after clicking a photo. The grid now takes the
  keyboard back when you press Enter, click a photo or close a menu (#41).
- On Linux, closing the window could crash Cullimingo, and it didn't wait for
  XMP files that were still being written. It now finishes those and closes its
  database first (#41).
- Ratings, flags and labels set right before quitting now reach their XMP
  file. Before, they could end up in Cullimingo's own database only.

## 1.21.0 — 2026-12-22

### Added
- **More → Find orphaned XMP files…** lists per-file and numbered XMPs
  without a matching photo in the same folder. You can show them in your
  file manager or copy their paths. The check never deletes files (#38).
- See and copy the full photo path in the inspector and the darktable
  duplicates dialog. Hover over a filename in the grid, loupe or compare
  view to see its path. The grid and loupe also offer **Copy file path**
  on right-click (#38).

### Fixed
- A missing source folder now counts as an incomplete scan, so a
  disconnected drive can no longer look like a successful empty scan.

## 1.20.1 — 2026-12-22

### Fixed
- **DJI drone photos were stacked as exposure brackets that aren't any**:
  single shots up to 15 seconds apart ended up in one bracket, so sending,
  selecting or pulling "whole brackets" took along photos nobody chose.
  Exposure compensation and GPS position of these DNGs were not read either.
  Folders you already opened are corrected the next time you open or refresh
  them.
- A bracket with an even number of frames (e.g. a series stopped after 0 and
  +3 EV) shows its normal exposure as the reference, not the overexposed one.

## 1.20.0 — 2026-12-21

### Added
- **AI access (MCP)**, off by default (Settings → AI access): AI assistants
  on this computer such as Claude Code or Codex can open folders, list,
  select and mark photos (e.g. the 0 EV frame of every bracket, or whole
  brackets), and send to or pull from ContactSheet, also for several tabs in
  one go. Only reachable from this computer with a key; uploads always ask in
  the app first. Settings copies the setup command. Also without
  ContactSheet: select photos from a list of file names, restore saved
  selections, list by rating range, camera, capture time or keyword, mark
  RAW+JPEG twins together, set the grid's filter, and export or copy/move
  photos (each export, copy or move is approved in the app first).
- **New shoot** in the ContactSheet dialog: choose a parent gallery (or the
  top level), check the year (from the capture dates) and the shoot name
  (from the folder name), and Cullimingo creates `parent / year / shoot` with
  an upload sub-gallery in Review mode ("Proofs"). The layout folds into one
  line: grouping by year, the upload sub-gallery (blank = straight into the
  shoot), further sub-galleries to create alongside (e.g. "Final") and Review
  mode can be changed there and are remembered. Only missing levels are
  created; the dialog previews what exists and what is new, and two
  galleries with the same name stop it instead of guessing.
- Each shoot folder remembers the gallery it was uploaded to. Send and Pull
  preselect it, also for a sub-folder tab of that shoot.
- **Copy link** on the success notice after a ContactSheet upload.
- Pulling client marks can apply all of them or only the liked, rated, or
  red/yellow/green/blue ones.
- The ContactSheet dialog shows the full path of the chosen gallery and opens
  the tree down to it.
- `O` stacks exposure brackets (one cell per bracket) and shows every frame
  again.

### Changed
- Galleries are created before the JPEGs are rendered, so a missing token
  permission or an ambiguous name fails at once. A newly created gallery is
  remembered for next time.
- Sending with nothing selected says so and labels the button "Send all".
- Pulled marks follow "Apply ratings, flags and colours to the whole
  bracket", like marks you set yourself.
- "Send to" (⌘E) and Copy/Move carry the hidden bracket frames when brackets
  are stacked, the same as dragging the photos out.

### Fixed
- Moving photos into their own folder spelled differently (other letter
  case, or reached through a symlink) no longer deletes them: the files are
  recognised as the same and left alone.
- Folder and file names with umlauts or accents (as macOS stores them) now
  match the same names from ContactSheet: a pull finds photos like
  `Küche_01`, a typed gallery path finds the existing gallery instead of
  creating a second one, and a folder's gallery link is found again.
- A pull no longer marks same-named photos in other sub-folders when
  Cullimingo knows which photo was uploaded, also after the same folder was
  later sent to another gallery, or when that is the only same-named photo
  in the tab. Such marks are skipped and counted in the summary.
- A cancelled upload no longer records the photos it never sent as
  uploaded.
- Switching tabs while a pull runs no longer lands its marks and collections
  in the other folder.
- After a pull with brackets stacked, focus stays on a visible photo (it
  landed on a hidden −EV frame, so the next arrow key jumped to the top),
  and the grid scrolls to the first pulled photo.

## 1.19.0 — 2026-12-21

### Added
- Open Folder starts in the parent of the last folder chosen in that dialog
  when the parent is available (#39).
- The grid, loupe and inspector indicate which photos have darktable edits
  or duplicates. Click the duplicate count to rate, flag or label each
  version in its XMP. The preview still shows the original (#37, #38).
- Ingest, backups, transfers with sidecars and in-place renames carry
  darktable duplicates and mask files. The trash confirmation warns when
  duplicates depend on a selected original (#38).

### Changed
- If any photo or sidecar fails to rename, Cullimingo tries to undo the
  entire batch so that photos and their edits stay together.

## 1.18.0 — 2026-12-19

### Added
- **Only import picks** (#36). Cull on the card and copy just the keepers
  to the destination and optional backup. With the Picks filter active,
  Import starts with the visible picks on the matching source. The import
  preview updates as you change the date and JPEG filters.

## 1.17.1 — 2026-12-18

### Fixed
- **Refresh (Ctrl+R / ⌘R) now picks up marks changed in other programs**
  (#35): ratings, flags, labels and metadata edited in darktable, Lightroom or
  Capture One since the folder was opened. Before, Refresh only found added
  or removed files; changed sidecars were read only when the folder was
  reopened or via ⋮ → Re-sync sidecars from disk.

## 1.17.0 — 2026-12-17

### Added
- **darktable sidecars** (#35): Settings → darktable → "Write sidecars the way
  darktable reads them". Marks then go to `IMG_0001.CR2.xmp` (the name
  darktable looks for) instead of `IMG_0001.xmp`, a reject is saved as rating
  −1 and colour labels as darktable labels, so darktable shows your stars,
  rejects and colours when it imports the folder. Off by default.

### Changed
- A RAW file whose only sidecar is darktable's `IMG_0001.CR2.xmp` now shows
  the marks from it, and deleting a reject also trashes that sidecar.
- A rating of −1 (how Lightroom and darktable store a reject) now reads as
  a reject.

## 1.16.2 — 2026-12-09

### Added
- **`U` shows only RAW files, `L` only JPEGs** (#33): press the same key again
  to show everything. Next to `V`, which cycles all → RAW → JPEG. Both are
  rebindable.

### Fixed
- **The AppImage window is recognised on GNOME** (#34): its desktop entry now
  names the window class, so Alt+Tab and the dock show the Cullimingo icon
  instead of a generic one (the window no longer appears as "untracked").
- When a filter left the grid empty ("No photos match"), the keyboard stopped
  working: `V` (and now `U`/`L`) couldn't switch back. The keys now work there
  too.
- "JPEG only" now shows paired JPEGs even while **Hide JPEG** is on, instead
  of an empty grid.

## 1.16.1 — 2026-12-09

### Added
- **Write marks into JPEG files…** (More menu, #32): copies the rating,
  colour label, pick/reject and keywords of every marked JPEG in the folder
  into the file itself, for photos you rated before turning on Settings →
  JPEG metadata. Asks first, since it changes the originals; the image data
  is never re-compressed and other metadata stays as it was.

### Fixed
- With *write into JPEG files* on, marking a JPEG again with unchanged marks
  no longer rewrites the file a second time.

## 1.16.0 — 2026-12-09

### Added
- **Ratings for JPEGs now reach Lightroom Classic** (#32): Lightroom Classic
  ignores `.xmp` sidecars for JPEGs. Turn on Settings → JPEG metadata →
  *Also write ratings, labels and keywords into JPEG files* and Cullimingo
  also updates the XMP inside each JPEG you mark. Only those marks change:
  the image data is never re-compressed, other metadata (copyright, creator,
  location…) stays as it was, and the sidecar is still written. Off by
  default.

## 1.15.0 — 2026-12-09

### Added
- **`V` cycles which files the grid shows** (#33): all → RAW only → JPEG
  only → all, the same choice as the Grouping menu, with a short notice
  naming the current step. Rebindable like the other cull keys.

## 1.14.2 — 2026-11-25

### Fixed
- **A folder and its subfolders can be open as tabs side by side** (#31):
  each tab now shows every photo inside its folder, so opening, refreshing
  (⌘/Ctrl+R) or restarting no longer empties the other tabs — and 1.14.1's
  empty tab when opening a subfolder is gone. Marks are shared: rate a photo
  in one tab and the other shows the same rating.

### Changed
- **Turning "sub-folders" off only hides their photos** — it no longer drops
  them from the read model, so turning it back on is instant and nothing
  stored only in Cullimingo (rotation, stacks, saved selections) is lost.

## 1.14.1 — 2026-11-25

### Fixed
- **Subfolder tabs no longer come up empty after a restart** (#31): with a
  folder and one of its subfolders open as separate tabs, the parent's
  background rescan used to take the subfolder tab's photos, leaving it on
  the welcome screen until ⌘/Ctrl+R. Reopened tabs now keep their photos.

## 1.14.0 — 2026-11-23

### Added
- **Install updates from inside the app:** when a new version is out, the
  update notice now offers **Install update** — Cullimingo downloads it,
  checks its signature, and installs it on **Restart now** (Windows setup
  and MSI, macOS, Linux AppImage; Flatpak keeps updating through
  `flatpak update`, the Windows portable zip links to the download page).
  Available for updates *from* this version on.

## 1.13.0 — 2026-11-23

### Added
- **Windows version** (x64, Windows 10 and 11): an installer for your user,
  an MSI for the whole PC and a portable zip. Not code-signed — see the
  README for the one-time SmartScreen step.
- **Log file:** the log is now also written to `logs/cullimingo.log` in the
  app's data folder, so a problem can still be read after a restart.
  Settings → About → "Show log file".
- **Free space under the import destination:** the import dialog shows how
  much room is left on each destination's drive.
- **The window remembers being maximized** across restarts.

### Fixed
- **A photo the Trash refused keeps its sidecar:** when one photo couldn't
  be moved to the Trash (open in another app, say), its `.xmp` went to the
  Trash anyway and the marks were separated from the photo. Sidecars now
  follow only photos that actually went.
- **"Move to _Rejected" reports every failure** and no longer leaves an
  empty `_Rejected` folder behind when nothing could be moved.
- The import dialog says "1 photo", not "1 photos", and the export
  destination menu reads "Into one folder" instead of a misleading
  "Choose a folder…".
- **New "Send to" editors show up right away:** an editor added (or
  removed) in Settings only reached the toolbar button, the right-click menu
  and `⌘E` after a restart. They now update as soon as you press Apply.

## 1.12.0 — 2026-11-22

### Added
- **"Send to" button in the toolbar:** once an editor is set up in Settings,
  the toolbar shows "Send to <editor>", with the app's own icon on macOS. It
  hands the selection over just like `⌘E`. With several editors, the arrow
  next to it lists them all (GitHub #30).

## 1.11.2 — 2026-11-22

### Fixed
- **macOS: "Add editor…" can pick apps:** the picker greyed out every
  application, so no "Send to" editor could be added. It now lists `.app`
  bundles, starting in `/Applications` (GitHub #29).

## 1.11.1 — 2026-11-18

### Changed
- **Batch marks only reach photos you can see:** with a filter active, a
  rating, flag, colour or rotate key no longer touches selected photos the
  filter hides (GitHub #28).
- **The selection is easy to see and to drop:** `Esc` in the grid clears it,
  and a selection of more than one photo stands out in the status bar —
  with how many of them the filter hides (GitHub #28).
- **Keywords follow the same rule:** like metadata, export and copy/move,
  the keyword editor now applies only to the selected photos the grid shows,
  and the export button and right-click menu count those, not hidden ones.

## 1.11.0 — 2026-11-17

### Added
- **Eased loupe zoom:** the Fit / 100% presets and the zoom-toggle key (`Z`)
  now glide into place over 190 ms instead of snapping, zooming about the
  pointer on every frame and staying inside the frame while they travel.
  Continuous controls (slider, ⌘/Ctrl+wheel, pinch) and stepping between
  frames stay instant.
- **Ratings and colour labels on the loupe filmstrip:** the strip under the
  loupe now carries the same gold stars and colour dot as the grid, so a frame
  that hasn't been rated yet is visible while stepping through a set instead of
  only after filtering for "no rating" (GitHub #26).
- **Loupe overlay shortcuts:** histogram (`H`), clipping warning (`J`) and
  focus peaking (`E`) toggle straight from the keyboard, without the analysis
  menu. Each is its own entry in the shortcut editor, so it can be rebound —
  or put on a gamepad button (GitHub #25).
- **Stepped loupe zoom (50% / 200%):** two new presets beside Fit and 100%,
  measured against true 1:1 so they mean the same on every photo. Fit, 50%,
  100% and 200% each have their own rebindable key (`A` / `S` / `D` / `W`), so
  every step can sit on its own (gamepad) button. A step zooms at the pointer,
  carries over from photo to photo, and uses the full-resolution source even
  at 50% (GitHub #24).

### Fixed
- **100% zoom on Retina/HiDPI screens is true 1:1:** one image pixel per
  physical screen pixel, instead of per logical pixel (which on a 2× screen
  was really 200%). At 100% and above the photo is drawn unsmoothed, so focus
  checks show the real pixels.

## 1.10.2 — 2026-11-09

### Fixed
- **Loupe zoom between Fit and 150% is sharp:** the full-resolution source now
  loads as soon as you zoom in past Fit, instead of only beyond 1.5×, so the
  screen-size preview is no longer stretched in between (GitHub #22).
- **RAW 100% zoom:** when a RAW embeds several previews, the loupe and 100%
  zoom use one large enough for them instead of LibRaw's default; when no
  embedded preview is near full resolution (e.g. Sony A7 III's 1616×1080),
  100% renders the RAW itself instead of upscaling the preview (GitHub #22).
- Nikon HE* RAWs that can't be decoded now show their small embedded
  thumbnail instead of an empty cell.

### Changed
- **macOS:** the DMGs are signed with a Developer ID and notarized by Apple,
  so the app opens without clearing the quarantine flag in Terminal.

## 1.10.1 — 2026-11-03

### Fixed
- **Linux (KDE Plasma and other non-GNOME desktops):** the window now gets the
  desktop's own title bar with minimise/maximise instead of a GNOME-style
  close-only bar, so it can be maximised and kept on screen (GitHub #21).

## 1.10.0 — 2026-10-28

### Added
- **Zoom in Compare:** the mouse wheel / pinch zooms and a drag pans, in all
  tiles at once, so the same spot of every frame stays side by side. `Z`
  toggles Fit ↔ 100%, zoomed tiles load the full-resolution source, the link
  button in the top bar zooms tiles separately, and *Fit* resets.

## 1.9.1 — 2026-10-18

### Fixed
- **Rename keeps your preset (GitHub #20):** the Rename dialog now reopens
  on the naming scheme you last renamed with, so a saved preset stays
  selected instead of falling back to *Custom*.

## 1.9.0 — 2026-10-18

### Added
- **Filmstrip beside the photo (GitHub #19):** *Settings → General →
  Interface → Loupe filmstrip position* puts the loupe filmstrip on the left
  or right of the photo instead of along the bottom. On a wide screen that
  uses the empty space at the sides and leaves the photo its full height.
  On the right it sits between the photo and the Info panel. Bottom stays
  the default.

### Changed
- **Histogram in the Info panel:** with the Info panel open, the loupe
  histogram sits at the top of the panel instead of over the bottom-left
  corner of the photo. With the panel closed it floats over the photo as
  before.

## 1.8.2 — 2026-10-13

### Changed
- **Picks in the loupe filmstrip (GitHub #18):** the filmstrip under the
  loupe now shows the same green pick and red reject badges as the grid,
  top left. It used to mark only rejects.

## 1.8.1 — 2026-10-12

### Fixed
- **Show in File Manager on network shares (GitHub #14):** for photos on an
  SMB share mounted by the desktop (gvfs), the file manager opened the home
  folder instead of the photo's folder. The share's path contains commas,
  which split the request in two on its way to the file manager.

## 1.8.0 — 2026-10-10

### Added
- **Fit / 100% zoom key (GitHub #16):** `Z` in the loupe flips between Fit
  and 100% at the mouse pointer, like Photo Mechanic, for a quick focus check.
  100% now loads the full-resolution file straight away and stays true 1:1
  when it arrives and as you step through the shoot with `[`/`]`. Rebindable
  under *Keyboard shortcuts*.

### Changed
- **Mouse wheel pans the zoomed loupe:** the wheel scrolls up and down, Shift
  + wheel sideways; ⌘/Ctrl + wheel zooms at the pointer (it used to zoom
  without a modifier). Trackpad pan and pinch work as before.

### Fixed
- **Zoom on rotated photos:** 100% on a photo rotated by a quarter-turn now
  really is 1:1.
- **Shortcut hints on Linux (GitHub #15):** menus, tooltips and the shortcut
  list now show `Ctrl+R`, `Ctrl+Backspace`, … instead of the Mac `⌘` symbols;
  macOS keeps `⌘R`, `⌘⌫`.
- **Deleting on network shares (GitHub #14):** network shares have no
  Trash, so deleting photos there used to just fail. Cullimingo now asks what
  to do instead: move them into a `_Rejected` folder next to the photos
  (nothing is deleted, and Cullimingo ignores that folder), or delete them
  permanently after a second confirmation.
- **Flatpak and network shares (GitHub #14):** the Flatpak can now see shares
  your desktop mounts through gvfs (e.g. `smb://`) under their real path
  instead of a sandbox-only one, which *Show in File Manager* needs to find
  the folder.
- **Moved photos leave the grid (GitHub #14):** after *Move to folder…* a
  moved photo stayed in the grid at its old location, and deleting it then
  reported "Moved 1 photo to the Trash" although nothing was deleted. Moved
  photos are now dropped from the folder view as soon as the move finishes
  or is cancelled.

## 1.7.1 — 2026-10-10

### Added
- **Intel Macs:** a `Cullimingo-x86_64.dmg` for Intel Macs (macOS 12 or
  later). The Apple Silicon build started on Intel Macs, but couldn't decode
  RAW files there — they stayed grey placeholders while JPEGs showed. Each
  `.dmg` now holds one architecture, so a Mac refuses the wrong one up front.

## 1.7.0 — 2026-10-09

### Added
- **Flatpak with automatic updates (GitHub #13):** Cullimingo now has its own
  signed Flatpak repository for x86_64 and ARM Linux. Install it with
  `flatpak install --user https://nielsfranke.github.io/Cullimingo/io.github.nielsfranke.Cullimingo.flatpakref`;
  updates arrive through `flatpak update` or your software centre. Each
  release also carries `.flatpak` files.

## 1.6.1 — 2026-10-09

### Changed
- **Flatpak built from source (GitHub #13):** the Flatpak manifest now builds
  Cullimingo and its native libraries (LibRaw, libvips, libheif with HEVC,
  SQLite) from source, as Flathub requires — ready for submission. It
  replaces the manifest that repackaged the release build, and the Release
  no longer carries the Linux tarball that manifest needed.

### Fixed
- libvips now loads on Linux setups where glib isn't at the usual x86_64
  paths (aarch64, Flatpak): it falls back to the loader's own search.

## 1.6.0 — 2026-10-09

### Added
- **Easier Linux updates (GitHub #13):** the AppImage now carries update
  info, so AppImageUpdate or Gear Lever can update it in place and download
  only what changed. A Flatpak manifest (`flatpak/`) is in the repo, ready for
  Flathub; inside the Flatpak, Move to Trash, card auto-mount, video posters,
  "Send to" editors and Show in File Manager reach the host system.

## 1.5.0 — 2026-10-06

### Added
- **Marks can follow RAW+JPEG pairs:** a new setting (Settings → RAW+JPEG
  pairs, also in the ⋮ menu when the folder has pairs) applies ratings,
  flags, colours and rotation to both files of a pair, so `DSCF8912.RAF` and
  `DSCF8912.JPG` can be culled as one photo. With auto-advance on, one
  keypress moves past the twin to the next shot. Off by default, so each file
  still keeps its own marks unless you turn it on (GitHub #12).
- **Unflagged and Unrated filter chips:** show only photos that are neither
  picked nor rejected, or only photos with no star rating (GitHub #12).
  Unrated and the star threshold switch each other off. Both are saved in
  filter presets.

### Fixed
- **Renaming no longer splits a RAW+JPEG pair:** renaming the RAW now also
  renames its JPEG twin in the same folder, even when *Hide JPEG* or
  another filter keeps the JPEG out of the grid. Before, the JPEG kept its
  old name and was no longer paired with the renamed RAW (GitHub #12).

## 1.4.0 — 2026-10-04

### Changed
- **Import date folders always follow the capture date in the photo's
  EXIF**, not only when `{camera}` is in the naming template. The file date
  is used only when a file has no valid capture date.
- **Reading capture dates is much faster**, for the import scan and for
  opening a folder: only the start of each file is read, in one go, where
  RAWs used to be read a few bytes at a time (a 24 MP NEF took ~0.2 s).
- **The import's backup copy is always verified.** The checksum checkbox now
  only governs the main destination; the backup is read back regardless,
  since a bad backup is otherwise found out on the day it's needed.

### Fixed
- **Mac metadata files on cards and drives are no longer listed as
  photos:** the hidden `._DSC1.ARW` files macOS writes beside every file on
  an exFAT or FAT card or drive, and photos inside a card's `.Trashes`, are
  skipped like any hidden file. Protected system folders such as
  `.Spotlight-V100` no longer count as part of the card that couldn't be
  read.
- **HEIC and Sony HIF photos open on Linux:** the AppImage shipped without an
  HEVC decoder, so these files showed only a placeholder in the grid and the
  loupe. It now bundles one, and a HEIF whose built-in thumbnail can't be
  decoded (Sony `.HIF` on some libheif versions) is decoded in full instead.
  Thanks to heinerjost-dev for the report and sample file.
  ([#10](https://github.com/nielsfranke/Cullimingo/issues/10))
- **A stuck thumbnail recovers in seconds again:** since 1.3.4 a preview that
  hung (e.g. a corrupt RAW) kept its cell spinning and a decode slot blocked
  for a full minute. Only a RAW that actually needs the slow full demosaic now
  gets the long allowance; everything else is reclaimed after 12 s.
  ([#5](https://github.com/nielsfranke/Cullimingo/issues/5))
- **RAWs without a usable embedded preview open faster in the loupe:** the
  grid and loupe sizes now share one demosaic instead of decoding the same
  file again for each size.
  ([#7](https://github.com/nielsfranke/Cullimingo/issues/7))
- **Import tells you when it couldn't read part of the card:** an unreadable
  folder (or a card reader that stalls) used to be skipped silently, and the
  summary still said "Import complete". The dialog now warns before
  importing, the summary lists what couldn't be read and reads "finished
  with issues", and both say not to format the card yet.
- **Refreshing (⌘R) a folder that's only partly readable no longer removes
  photos:** when part of the folder can't be read (a locked sub-folder, a
  stalling card reader), new files are still picked up but nothing is
  removed, and a warning says how many items couldn't be read.
  ([#9](https://github.com/nielsfranke/Cullimingo/issues/9))
- **An interrupted copy no longer leaves half a photo under its real name:**
  import and handoff write each copy to a hidden `.part` file, verify it
  there, and only then give it its name — never replacing a file that's
  already there. A crash or a dropped drive used to leave a truncated file
  that the next import called a conflict and kept, so that photo never
  arrived. A symlink at the destination can no longer redirect a copy
  elsewhere, and two handoffs into one folder can't truncate or delete each
  other's files.
- **Files still being written are held back:** a file changed in the last
  few seconds (a tether, a sync tool, a camera still writing over USB) is
  no longer copied while it's momentarily idle. The summary lists it as
  "still being written"; import again once it has settled.
- **A drive or network share that stops responding no longer freezes the
  import:** a copy that makes no progress for a minute is given up on and
  listed as failed, and Cancel ends the run within a few seconds even when
  a copy is stuck (that file is listed as "cancelled mid-copy").
- **An unplugged destination drive is no longer filled in from the system
  disk:** Cullimingo remembers which drive a destination folder lives on
  and refuses to import or hand off into it when that drive isn't mounted
  — including the empty mount-point folder an unplugged drive leaves
  behind on Linux. A destination folder that has vanished is never
  recreated. If a folder really moved, choose it again. Destinations chosen
  before this update are protected too: a folder on an external drive
  (under `/Volumes`, `/media` or `/run/media`) or on a drive listed in
  `/etc/fstab` is refused while that drive isn't mounted.
- **Leftovers from an interrupted copy are tidied up:** the hidden `.part`
  files a crash or a dropped drive can leave in a destination folder are
  removed on the next import or handoff into that folder.
- **Moving a photo no longer leaves its marks behind:** if its `.xmp`
  sidecar couldn't be copied, the photo used to be moved anyway and reported
  as done, with its rating and labels left in the old folder. The original
  now stays put next to its sidecar, and the result says why.
- **Not enough room? The import doesn't start:** free space is checked per
  drive before anything is copied (main and backup on one drive add up;
  files already there don't count), instead of failing part-way through.
  ([#9](https://github.com/nielsfranke/Cullimingo/issues/9))

## 1.3.5 — 2026-10-02

### Fixed
- **Import no longer hangs on a full or failing destination:** a write error
  (disk full, dropped mount) used to escape the copy, leave truncated files
  behind and keep the dialog on "Importing…" forever. The file now fails with
  its reason, partial copies are removed, and the run finishes.
- **Switching the source while it scans can't import the previous card:**
  Import stays disabled until the new source's scan has finished, and a
  failed scan no longer leaves the old plan importable.
- **Cancelling an import reports what actually happened:** copies already
  running finish and are counted, the summary reads "Import cancelled" with the
  files not copied — not "Import complete". The dialog can no longer be closed
  mid-import by Escape or a click outside it.
- **"Verified" only when it's true:** with checksum verification off, the
  summary says "Copied (not verified)", and the backup option no longer claims
  to be verified.
- **Refreshing (⌘R) an unplugged folder no longer removes its photos:** when
  the folder is gone or lists empty, nothing is removed and a warning says to
  check the card or drive.
- **A file that changes while it's being copied is no longer reported as
  copied:** the copy is discarded and the file listed as failed ("still being
  written?"). A handoff *move* used to delete such an original after keeping a
  stale copy; a move now also always verifies before deleting anything.
- **Copies keep the original's file date**, so re-importing or re-scanning a
  copied folder files photos under their capture day instead of today.
- Impossible EXIF dates (e.g. 31 February from a corrupt camera clock) are
  treated as unknown instead of rolling into the next month; a failed sidecar
  copy shows its reason in the import summary; skipped and failed files no
  longer inflate the import speed readout.

## 1.3.4 — 2026-10-02

### Fixed
- **RAW files without a usable embedded JPEG now render usable previews:** when
  cameras such as the Nikon Z6 III in HLG mode provide only a 160×120 JPEG — or
  no JPEG thumbnail at all — Cullimingo falls back to a LibRaw demosaic for the
  grid, loupe and exports instead of stretching the thumbnail or leaving the
  photo blank. Normal embedded previews remain on the original fast path.
  Previews of such RAWs cached by earlier versions are re-rendered once
  automatically. Files LibRaw can't decode (e.g. Nikon HE/HE\* "TicoRAW")
  keep showing their embedded thumbnail (or the placeholder) instead of a
  noise frame, and a failed decode isn't retried every time the photo scrolls
  back into view.

## 1.3.3 — 2026-10-01

### Fixed
- **"Apply marks to whole bracket" now works in the loupe** (GitHub #4).
  Rating, flagging or colouring a photo in the loupe only marked that frame,
  even with the setting on; it now carries to the whole bracket just like
  marking in the grid. (Compare view stays per-frame on purpose.)
- **RAW+JPEG pairs keep separate ratings, flags and colours** (GitHub #3).
  Both halves of a pair used to share one `DSC1.xmp`, so a re-sync or reopen
  copied the RAW's marks onto the JPEG (and trashing a rejected JPEG took the
  RAW's sidecar with it). The JPEG of a pair now gets its own `DSC1.JPG.xmp`
  (the darktable convention); the RAW keeps `DSC1.xmp` for Lightroom and
  Capture One. Rename, transfer, ingest and reject-delete carry the right
  sidecar along. JPEG marks that were previously written to the shared file
  aren't migrated — re-mark the JPEG once if it should differ from its RAW.

## 1.3.2 — 2026-10-01

### Fixed
- **Linux: opening a folder no longer crashes the app** (GitHub #2). On
  Debian 13 and other distros with a librsvg newer than the one bundled in the
  AppImage, the first GTK file chooser killed the app outright: GTK's SVG icon
  loader bound to our older bundled librsvg and aborted on a missing symbol.
  The AppImage now uses the host's librsvg whenever there is one and falls
  back to its own copy only when there isn't.

## 1.3.1 — 2026-08-19

### Fixed
- **Dragging a multi-selection out of the window keeps every photo:** pressing
  an already-selected thumbnail and dragging it to Finder (or just dragging to
  scroll) collapsed the selection to the pressed photo, so only that one file
  was dragged out. The deferred collapse now drops as soon as the press moves,
  and a press whose release never comes back (the native drag takes the
  pointer) can no longer be cashed in by a later click or right-click.
- **Culling with a filter on no longer loses your place:** un-picking (or
  otherwise marking) a photo so it drops out of the active filter used to
  snap the fullscreen viewer and the grid back to the first photo. Focus now
  moves to the photo that took its slot — the previous one when it was the
  last — so a filtered cull run carries on where it was.

## 1.3.0 — 2026-07-16

### Changed
- **Marking got much cheaper in big folders:** burst, RAW+JPEG and bracket
  grouping no longer recompute on every rating/flag/colour keystroke (they
  only depend on capture time, names and exposure data), and exports now run
  through a small pool of long-lived render workers that load LibRaw once
  instead of once per file — a 500-RAW export used to spawn 500 isolates.

### Fixed
- **Externally changed photos now refresh their previews:** a file
  overwritten in place (re-exported from an editor, re-copied from a card)
  kept showing its old RAM-cached thumbnail until restart. Folder refresh
  (⌘R and the background resync) now detects moved mtimes, updates the row's
  EXIF-derived data and drops the stale previews.
- **Import summary no longer claims "all ok" when a sidecar failed to copy:**
  a photo whose `.xmp`/`.thm` companion errored now counts as failed, so
  marks can't silently stay behind on the card.
- **IPTC Date Created no longer turns into an explicit value on round-trip:**
  the sidecar's capture-time fallback was read back as if the user had set
  it; syncing now clears the echo so "empty = follows capture time" sticks.
- **Keyboard navigation no longer clips the focused row at the bottom edge**
  (the scroll math missed the grid's padding).
- **A mark made while a folder was still syncing can no longer be lost:** the
  background sidecar resync ran from a snapshot, so rating a photo right
  after opening a folder with externally-changed sidecars could be silently
  overwritten by the disk state. The sync now only adopts a sidecar while the
  photo has no fresh local change; otherwise it surfaces as a conflict.
- **Import dialog: overlapping card scans could import the wrong files** — a
  slow scan finishing after you'd switched sources landed its files under the
  new source's name. Stale scans are now discarded.
- **Settings save is no longer all-or-nothing:** one failing write (e.g. a
  keychain error) used to silently skip every remaining setting, including a
  just-picked performance preset. Each write now proceeds independently and
  failures are logged.
- **Cameras with an unset clock no longer sort to year 0:** the EXIF
  placeholder date "0000:00:00" was parsed as a real (absurd) date, pushing
  those photos to the top of the grid and into rename tokens.
- Smaller fixes: a failed delivery connection no longer leaks a socket per
  retry; "Move to Trash" no longer miscounts already-trashed files as
  failures after a partial refusal; clearing the preview cache no longer
  races photos still being decoded; the serial captioning walk can't
  double-apply on a fast ⌘Enter, and a slow GPS lookup can't fill the wrong
  photo's location fields; multiline IPTC fields (Instructions, AI prompt
  info) survive the XMP round-trip; libvips' error buffer is cleared after
  failed decodes (slow native-memory growth on folders with corrupt files);
  full-resolution previews reach the UI without an extra 10–40 MB copy.
- **Marking a photo no longer wipes foreign XMP data:** writing the sidecar
  used to replace the whole file, so a single rating keystroke destroyed
  Lightroom develop settings, crops, GPS and hierarchical keywords that lived
  in the same `.xmp`. Sidecar writes now merge: only Cullimingo's own fields
  are replaced, everything else passes through untouched. Sidecar writes are
  also atomic now (temp file + rename).
- **Ratings/labels from exiftool- or digiKam-written sidecars were ignored:**
  the reader only understood the attribute form of `xmp:Rating`/`xmp:Label`/
  `tiff:Orientation`; the element form (and marks split across multiple
  `rdf:Description` blocks) now parses too.
- **A rotation made in Lightroom now shows up in Cullimingo:** the sidecar's
  `tiff:Orientation` was read but never adopted, so an external rotate was
  silently overwritten on the next mark. Sync now translates it into the
  photo's rotation (mirror-mismatched values are left alone).
- **Marks could land on the wrong photo after a filter change:** if the
  focused photo was hidden by a new filter, a mark key silently acted on the
  first visible photo while the actual target stayed hidden — and the keyword
  editor (K) died with an internal error. Both now refocus the first visible
  photo instead.
- **Preview pool no longer leaks workers on slow media:** a job timeout used
  to spawn a replacement but never kill the stuck worker, so every timeout on
  a slow NAS/SD grew the pool (and its native LibRaw/libvips memory) by one —
  permanently. The watchdog now kills the hung worker and drops its late
  answers.
- **Cold folder opens no longer decode every visible photo twice:** the
  viewport prefetch re-requested the cells already on screen, and nothing
  coalesced concurrent requests for the same preview — each visible RAW was
  extracted twice on first open. Requests now share one in-flight extraction
  and the prefetch warms only the ring around the viewport.
- **A failed move could lose culling marks:** when "Send to…" moved photos and
  the sidecar's copy failed verification, the original `.xmp` was deleted
  anyway — the ratings/keywords then existed nowhere. The source sidecar (and,
  on cancel, the photo) is now only removed after its copy verified.
- **Rotating a JPEG is now crash-safe:** the lossless EXIF patch used to
  rewrite the original in place, so a crash mid-write could destroy the photo.
  It now writes a temp file next to it and swaps it in atomically.
- **Corrupt thumbnails could stick forever:** a crash (or a concurrent read)
  during a preview-cache write could leave a torn cache file that kept being
  served across sessions until the cache was cleared manually. Cache writes
  are now atomic, and a vanished cache file re-extracts instead of erroring
  the cell.
- **Loupe filmstrip got cheaper:** each strip cell decoded the full ~1024 px
  thumbnail for an 84×60 frame; it now decodes at cell size. Marking photos in
  a long-lived library also got snappier — the photo query that refreshes the
  grid on every mark is now index-backed instead of scanning every import ever
  opened.

## 1.2.8 — 2026-07-15

### Changed
- **Import dialog redesigned:** the form now reads as three cards along the
  natural flow — Source, Destination, Naming — matching the export dialog.
  Days on the card are grouped by year (multi-year cards were ambiguous
  before), run newest-first, and gained a "Newest day" quick action; the
  chips themselves are calmer check-toggles instead of a wall of solid pink.
  The Job-name field moved up right under the naming preset, and the full
  pattern editor is tucked behind a "Customise…" disclosure. A new footer
  always shows the running total ("104 photos · 20 MB") and — when Import is
  greyed out — the reason ("Choose a destination to import"). The naming
  example now previews the first file that will actually be copied.

### Fixed
- **Inspector showed no EXIF for Fuji `.RAF`:** the metadata inspector's
  detail reader only understood JPEG/TIFF-style headers, so opaque RAW
  containers like RAF left Lens/Shutter/Aperture/ISO/Focal length/Exp. comp.
  all showing "—". It now falls back to reading the EXIF from the RAW's
  embedded preview via LibRaw, the same way the folder scanner already did.
- **Scroll jank when culling straight off a memory card:** the preview cache
  stat'ed the original file with blocking calls on the UI isolate for every
  grid cell — instant on an internal SSD, but a visible stutter on slow
  removable media. Those lookups are now asynchronous, so scrolling stays
  smooth regardless of how slow the source volume is.

## 1.2.7 — 2026-07-14

### Changed
- **Export button polished:** the status bar's Export button no longer looks
  cramped — it gained an export icon, a slightly larger hit target and
  roomier padding, while the bar itself stays slim.

## 1.2.6 — 2026-07-14

### Fixed
- **Loupe analysis overlays broken since 1.2.4:** the histogram, clipping
  warning and focus peaking silently showed nothing — the sped-up native
  decode disposed a buffer the engine had already disposed, and the resulting
  error killed the analysis unseen. Decode failures are now logged and fall
  back to the (slower) Dart decoder instead of breaking the overlays.

## 1.2.5 — 2026-07-14

### Changed
- **Slim status bar instead of the big export button:** the full-width
  "Export N Photos" bar is now a compact status bar — photo, filter and
  selection counts on the left ("12 of 165 photos · 2 selected"), a small
  Export button on the right ("Export 2 selected" / "Export 165 photos",
  still ⌘/Ctrl-S). Roughly half the height, and the grid gets the room.

## 1.2.4 — 2026-07-14

### Added
- **Auto-open Import on card insert:** inserting a memory card now opens the
  Import dialog directly, preselected on the card (previously it only showed a
  "card detected" notice). Opt out in Settings → General → Ingest.

### Changed
- **Sticky loupe overlays:** the histogram, clipping warning and focus peaking
  now stay on across photos, loupe sessions and app restarts until you turn
  them off — like the filmstrip.

### Fixed
- **Loupe overlays appear much faster:** the histogram / clipping / focus
  peaking analysis now decodes natively at a bounded size instead of running a
  pure-Dart decode over the full preview (which took seconds on big files, and
  far longer once zoomed into the full-resolution source). Toggling another
  overlay on the same photo reuses the already-decoded pixels.

## 1.2.3 — 2026-07-08

### Added
- **RAW-only filename selection:** the *Find photos by filename* (⌘F) and
  *Import selection list* dialogs now offer an **"Only RAWs (skip JPEG twins)"**
  option. When a pasted or imported name matches both a RAW and its JPEG
  sibling, only the RAW is selected; a JPEG with no RAW twin is still selected.
  The option starts checked when the grid is already filtered to RAW-only or
  hiding JPEG pairs, so a RAW+JPEG card selects just the RAWs from a file list.

## 1.2.2 — 2026-07-07

### Added
- **Live filename search:** a search box in the filter bar that filters the
  grid as you type — by any part of the filename (extension included, so
  `DSC_004` and `jpg` both match).
- **RAW / JPEG file-type filter:** show all files, only RAW, or only JPEG —
  offered when a folder mixes both.
- **RAW-only import:** an "Include JPEGs" toggle in the Import dialog, so a
  RAW+JPEG card can be brought in as RAW only.
- **Nested ContactSheet sub-galleries:** name a new gallery inline in the
  picker, and use each row's "+" to nest another level — a whole chain (e.g.
  *Shoot › Day 1 › Selects*) is created when you Send, with the upload landing
  in the deepest one.
- **Apply-marks-to-bracket toggle** is now a checkable entry in the ⋮ menu, so
  it's reachable without opening Settings.
- **Import date bulk actions:** "Select all" / "Clear" for the per-day chips,
  which also label today and yesterday (e.g. *Today · Jul 7 · 24*).

### Changed
- **Tidier filter bar:** the situational filters (keyworded, needs-caption,
  bursts, hide-JPEG, stack-brackets, file-type) now live in two grouped
  dropdowns — *Metadata* and *Grouping* — so the core cull filters stay inline
  and easy to scan.
- **Instant "Include videos" toggle** in Import — it re-filters the cached scan
  instead of re-scanning the whole card.
- **The Import Job-name field** only appears when the naming pattern actually
  uses it, and sits below the name builder so it reads in context.

### Fixed
- **Import no longer hangs on "Scanning…"** for a card with a macOS-protected
  `.Trashes` (seen on a DJI microSD): the scan skips unreadable entries and
  finishes over the real media files.
- **The ⋮ overflow menu can be clicked again to close it** (its button stayed
  put but ignored the second click before).

## 1.2.1 — 2026-07-07

### Added
- **Apply marks to bracket:** a right-click action that copies the focused
  frame's rating, flag and colour onto the rest of its exposure bracket — a
  one-shot alternative to the always-on "apply marks to the whole bracket"
  setting, shown only on a frame that belongs to a bracket.
- **Click empty grid space to clear the selection** — a left-click off any
  thumbnail (the padding, the gaps, or below the last row) now deselects.

### Changed
- **Tighter right-click menu:** shorter rows and thinner dividers so the full
  menu fits on screen without running off the top or bottom.

### Fixed
- **Dragging a multi-selection out keeps every photo:** starting a drag-out on
  a selected thumbnail no longer collapses the selection to just that one — all
  selected files are carried to Finder/Desktop. A plain click still selects a
  single photo.
- **Dragging a collapsed exposure bracket carries all its frames**, not just
  the visible reference — the collapsed cell stands in for the whole stack.
- **ContactSheet actions show reliably in the right-click menu** once a
  connection is configured; they could be missing from the first menu opened
  after launch.

## 1.2.0 — 2026-07-06

### Added
- **Filter import by capture date:** the import dialog now shows a day-per-chip
  breakdown when a card holds more than one day's photos, so leftovers from an
  old shoot don't get swept in with today's — tap a day to exclude/re-include
  it, no re-scan needed.
- **Selection-aware Delete… in the right-click menu:** move the current
  selection to the Trash (with its `.xmp` sidecars) after a confirmation,
  without leaving the grid.

### Fixed
- **Right-click no longer collapses a multi-selection:** right-clicking a
  photo that's part of an existing selection keeps the whole selection instead
  of narrowing it down to just that photo before the context menu opens.
- **"Open in library" opens the actual imported folder:** after an import with
  a dated-shoot naming template, the completion screen now opens the
  sub-folder the photos landed in, not the whole destination root.
- **A failing SD card/reader no longer hangs the app:** card detection and
  folder scanning tolerate an unresponsive device — the app stays responsive
  and the scan skips the stuck file instead of hanging forever.

## 1.1.0 — 2026-07-05

### Added
- **Exposure-bracket workflow.** Cullimingo now understands bracketed shots:
  - **Automatic detection** of exposure brackets from EXIF, with a
    shutter-aware time gap that keeps long-exposure + NR frames together and
    splits back-to-back brackets. The scan now also reads exposure compensation
    and shutter speed (with a LibRaw fallback that recovers them from Fuji
    `.RAF` files the pure-Dart reader can't open).
  - **Collapse to one frame:** a **Stack brackets** filter chip (shown only when
    the folder has brackets) hides the ±EV siblings so the grid shows one cell
    per bracket — its reference (normal-exposure) frame, badged with the frame
    count.
  - **Expand selection to bracket (`G`):** after client picks come back (a
    ⌘F paste-list or a ContactSheet pull), grow the selection to every ±EV
    sibling before export. Optional settings auto-propagate ratings/flags/
    colours to the whole bracket and auto-expand pulled-in client picks.
  - **Manual corrections:** **Stack as bracket** / **Remove from bracket** in
    the right-click menu override detection, persist, and round-trip through the
    XMP sidecar so they survive re-import.
- **Export beside the originals:** the export dialog can now write each photo
  into a subfolder next to its own source file (default `Exports`), alongside
  the existing "choose one folder" mode. Blank subfolder writes straight
  alongside.
- **ContactSheet from the right-click menu:** when ContactSheet is set up, the
  thumbnail (and loupe) context menu offers **Send to ContactSheet…** and
  **Pull marks from ContactSheet…**, opening the dialog straight into the right
  mode.

### Changed
- **Calmer first launch:** the welcome dialog now shows just the essential keys
  to get culling — move, rate, pick/reject, colour, select, loupe — with a note
  to press `?` any time for the full list, instead of dumping the whole keymap.

### Fixed
- **Export naming beside originals:** identically-named files in different
  source folders no longer pick up a needless `_2` suffix — they land in
  separate destinations and never actually collide.

## 1.0.2 — 2026-07-04

### Fixed
- **Window size on dual-monitor macOS:** the remembered window height was
  clamped to the shorter display when reopening. The window now restores at its
  full saved size on the correct monitor.

## 1.0.1 — 2026-07-04

### Changed
- **Smoother grid zoom:** the thumbnail-size slider now resizes the grid live
  around the photo you're looking at, without the flicker, jumping, or
  on-release jump the first release had.

## 1.0.0 — 2026-07-04

- Initial public release: fast, keyboard-driven photo culling for macOS and
  Linux — ingest, cull (rate / flag / colour), filter, export and hand-off,
  with IPTC captioning and XMP round-trip to Lightroom / Capture One.

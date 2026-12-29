part of 'cull_page.dart';

/// Keyboard dispatch and the compare overlay.
mixin _CullKeyboard on _CullJobs {
  // Fullscreen compare overlay: the snapshot of photo ids being compared (taken
  // from the selection when it opens), independent of later selection changes.
  bool _compareOpen = false;

  List<int> _compareIds = const [];

  // The compare tile the cull keys (1-5/P/X/colours) act on (§8); also drawn
  // with an accent ring. Null until compare opens.
  int? _compareFocusedId;

  // App-level keyboard shortcuts (⌘/Ctrl + key), wired through CallbackShortcuts
  // so they work whether or not the grid has focus (e.g. on the empty state).
  Map<ShortcutActivator, VoidCallback> _appShortcuts() {
    void both(
      LogicalKeyboardKey key,
      VoidCallback action,
      Map<ShortcutActivator, VoidCallback> m,
    ) {
      m[SingleActivator(key, meta: true)] = action;
      m[SingleActivator(key, control: true)] = action;
    }

    final m = <ShortcutActivator, VoidCallback>{};
    both(LogicalKeyboardKey.keyO, () => unawaited(_openFolder()), m);
    both(LogicalKeyboardKey.keyT, () => unawaited(_openFolder()), m);
    both(LogicalKeyboardKey.keyW, _closeActiveTab, m);
    both(LogicalKeyboardKey.keyA, _selectAllVisible, m);
    both(LogicalKeyboardKey.keyR, () => unawaited(_refreshFolder()), m);
    both(LogicalKeyboardKey.keyF, () => unawaited(_findByList()), m);
    both(LogicalKeyboardKey.keyS, () => unawaited(_export()), m);
    both(LogicalKeyboardKey.keyE, () => unawaited(_sendToPrimary()), m);
    // ⌘/Ctrl+Backspace = delete rejected photos (the Lightroom key). Plain
    // Backspace stays the colour-purple cull key — no clash, cull keys ignore
    // modifier combos.
    both(LogicalKeyboardKey.backspace, () => unawaited(_deleteRejects()), m);
    // Undo/redo for mark changes. `both` binds plain ⌘/Ctrl+Z (shift: false),
    // so the Shift variants below don't collide with it.
    both(LogicalKeyboardKey.keyZ, () => unawaited(_undoMarks()), m);
    m[const SingleActivator(
      LogicalKeyboardKey.keyZ,
      meta: true,
      shift: true,
    )] = () =>
        unawaited(_redoMarks());
    m[const SingleActivator(
      LogicalKeyboardKey.keyZ,
      control: true,
      shift: true,
    )] = () =>
        unawaited(_redoMarks());
    // `?` is handled in _onKey via the typed character (layout-independent).
    return m;
  }

  Future<void> _undoMarks() async {
    final undone = await ref.read(cullControllerProvider.notifier).undoEntry();
    if (!mounted) return;
    final l10n = context.l10n;
    _notify(
      undone == null ? l10n.noticeNothingToUndo : undone.localizedUndid(l10n),
    );
  }

  Future<void> _redoMarks() async {
    final redone = await ref.read(cullControllerProvider.notifier).redoEntry();
    if (!mounted) return;
    final l10n = context.l10n;
    _notify(
      redone == null ? l10n.noticeNothingToRedo : redone.localizedRedid(l10n),
    );
  }

  void _showShortcuts() => showKeyboardShortcuts(context);

  /// Pops the keyboard cheat sheet once, the first time the app is ever run, so
  /// new users discover the keyboard-first workflow. Persisted via
  /// [ShortcutsHintSeen] so it never shows again. No-op when already seen —
  /// which includes widget tests, whose seed defaults to "seen".
  void _maybeShowFirstRunShortcuts() {
    if (!mounted || ref.read(shortcutsHintSeenProvider)) return;
    ref.read(shortcutsHintSeenProvider.notifier).markSeen();
    showKeyboardShortcuts(context, firstRun: true);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    // `?` opens the shortcuts sheet. Match the character, not Shift+/, so it
    // works on layouts where `?` isn't Shift+Slash (e.g. German QWERTZ).
    if (event.character == '?') {
      _showShortcuts();
      return KeyEventResult.handled;
    }
    // File-type keys (GitHub #33): V cycles all / RAW / JPEG, U and L jump
    // to RAW-only / JPEG-only (again = all). Before the empty-set bail-out
    // below: "JPEG only" on a RAW-only shoot shows nothing, and the keys must
    // still work from there. Grid only — in the loupe/compare the photo on
    // screen could vanish under the user.
    final action = ref
        .read(cullShortcutsControllerProvider)
        .actionFor(event.logicalKey);
    if (!_loupeOpen &&
        !_compareOpen &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isControlPressed &&
        (action == CullAction.cycleFileType ||
            action == CullAction.showRawOnly ||
            action == CullAction.showJpegOnly)) {
      if (event is KeyRepeatEvent) return KeyEventResult.handled;
      final filter = ref.read(photoFilterControllerProvider.notifier);
      if (action == CullAction.showRawOnly) {
        filter.toggleFileType(FileTypeFilter.raw);
      } else if (action == CullAction.showJpegOnly) {
        filter.toggleFileType(FileTypeFilter.jpeg);
      } else {
        filter.cycleFileType();
      }
      final l10n = context.l10n;
      final type = ref.read(photoFilterControllerProvider).fileType;
      _notify(switch (type) {
        FileTypeFilter.all => l10n.noticeShowingAllFiles,
        FileTypeFilter.raw => l10n.noticeShowingRawOnly,
        FileTypeFilter.jpeg => l10n.noticeShowingJpegOnly,
      });
      return KeyEventResult.handled;
    }
    // O: stack exposure brackets (one cell per bracket) / show every frame.
    // Same placement rules as the file-type keys above.
    if (!_loupeOpen &&
        !_compareOpen &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isControlPressed &&
        action == CullAction.stackBrackets) {
      if (event is KeyRepeatEvent) return KeyEventResult.handled;
      final l10n = context.l10n;
      if (ref.read(bracketGroupsProvider).referenceIds.isEmpty &&
          !ref.read(photoFilterControllerProvider).collapseBrackets) {
        _notify(l10n.noticeNoExposureBrackets);
        return KeyEventResult.handled;
      }
      ref.read(photoFilterControllerProvider.notifier).toggleCollapseBrackets();
      _notify(
        ref.read(photoFilterControllerProvider).collapseBrackets
            ? l10n.noticeBracketsStacked
            : l10n.noticeShowingEveryBracketFrame,
      );
      return KeyEventResult.handled;
    }
    // Navigate over the filtered set the user actually sees.
    final photos = ref.read(filteredPhotosProvider);
    if (photos.isEmpty) return KeyEventResult.ignored;

    final controller = ref.read(cullControllerProvider.notifier);

    // ⌘/Ctrl combos are app-level shortcuts (open/new-tab/close/select-all):
    // let them bubble to the CallbackShortcuts ancestor instead of acting as
    // cull keys (e.g. ⌘P must not toggle the pick flag).
    if (HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed) {
      return KeyEventResult.ignored;
    }

    // Works before the first click and while either viewer is open.
    if (action == CullAction.cyclePhotoBackground &&
        !HardwareKeyboard.instance.isAltPressed) {
      if (event is KeyDownEvent) {
        final current = ref.read(photoBackgroundSettingProvider);
        // Standard and black differ only in the grid. Each key press
        // should visibly change the surround in the current view.
        final skip =
            (_loupeOpen || _compareOpen) &&
            current.next.canvas == current.canvas;
        ref
            .read(photoBackgroundSettingProvider.notifier)
            .set(
              skip ? current.next.next : current.next,
            );
      }
      return KeyEventResult.handled;
    }

    // Home/End jump to the first/last photo, in the grid and the loupe. Before
    // the focus checks below, so End works as the very first key too.
    final edge = edgeIndexFor(event.logicalKey, photos.length);
    if (edge != null && !_compareOpen) {
      controller.focus(photos[edge].id);
      _ensureRowVisible(edge, jump: true);
      return KeyEventResult.handled;
    }

    final focusedId = ref.read(cullControllerProvider).focusedId;
    if (focusedId == null) {
      controller.focus(photos.first.id);
      return KeyEventResult.handled;
    }
    final index = photos.indexWhere((p) => p.id == focusedId);
    if (index < 0) {
      // The focused photo fell out of the filtered set (the filter changed
      // after it was focused). Refocus the first visible photo instead of
      // acting on photos[0] while markTargets still point at the hidden one —
      // clamping to 0 here used to write marks to the wrong photo.
      controller.focus(photos.first.id);
      return KeyEventResult.handled;
    }
    final photo = photos[index];
    final id = photo.id;
    final key = event.logicalKey;

    if (_compareOpen) {
      // Esc, or the compare/group keys, toggle it shut. Cull keys mark the
      // focused tile; arrows move the focus. Everything else is swallowed so it
      // can't leak to the grid underneath.
      if (key == LogicalKeyboardKey.escape ||
          action == CullAction.compare ||
          action == CullAction.compareBurst) {
        setState(() => _compareOpen = false);
        return KeyEventResult.handled;
      }
      if (action == CullAction.zoomToggle) {
        ref.read(loupeZoomToggleProvider.notifier).toggle();
        return KeyEventResult.handled;
      }
      _handleCompareKey(key, action);
      return KeyEventResult.handled;
    }
    if (!_loupeOpen && action == CullAction.compare) {
      _openCompare();
      return KeyEventResult.handled;
    }
    if (!_loupeOpen && action == CullAction.compareBurst) {
      _compareBurst();
      return KeyEventResult.handled;
    }
    // Grid-only: grow the selection to each bracket's ±EV siblings. Acts on the
    // whole selection, so it runs before the per-photo mark handling below.
    if (!_loupeOpen && action == CullAction.expandBrackets) {
      _expandSelectionToBrackets();
      return KeyEventResult.handled;
    }

    if (_loupeOpen) {
      // Esc / Enter / loupe-key leave the loupe; `[`/`]` and arrows blit.
      if (key == LogicalKeyboardKey.escape ||
          key == LogicalKeyboardKey.enter ||
          action == CullAction.loupe) {
        setState(() => _loupeOpen = false);
        return KeyEventResult.handled;
      }
      if (action == CullAction.zoomToggle) {
        ref.read(loupeZoomToggleProvider.notifier).toggle();
        return KeyEventResult.handled;
      }
      if (_toggleLoupeOverlay(action)) return KeyEventResult.handled;
      final zoomStep = switch (action) {
        CullAction.zoomFit => (factor: null),
        CullAction.zoom50 => (factor: 0.5),
        CullAction.zoom100 => (factor: 1.0),
        CullAction.zoom200 => (factor: 2.0),
        _ => null,
      };
      if (zoomStep != null) {
        ref.read(loupeZoomStepProvider.notifier).request(zoomStep.factor);
        return KeyEventResult.handled;
      }
      final step = loupeStepFor(key);
      if (step != null) {
        final next = (index + step).clamp(0, photos.length - 1);
        controller.focus(photos[next].id);
        _ensureRowVisible(next); // keep the grid in sync for when we exit
        return KeyEventResult.handled;
      }
      // Fall through: rate/flag/colour/select also work inside the loupe.
    } else {
      // Esc in the grid drops the selection, so one key always gets back to
      // "this photo only" before a batch mark lands on it (GitHub #28).
      if (key == LogicalKeyboardKey.escape) {
        if (ref.read(cullControllerProvider).selectedIds.isEmpty) {
          return KeyEventResult.ignored;
        }
        controller.clearSelection();
        return KeyEventResult.handled;
      }
      final direction = gridDirectionFor(key);
      if (direction != null) {
        final next = moveFocus(
          current: index,
          count: photos.length,
          columns: _columns,
          direction: direction,
        );
        controller.focus(photos[next].id);
        _ensureRowVisible(next);
        return KeyEventResult.handled;
      }
      final page = pageStepFor(key);
      if (page != null) {
        final next = moveFocusByRows(
          current: index,
          count: photos.length,
          columns: _columns,
          rows: page * _rowsPerPage,
        );
        controller.focus(photos[next].id);
        _ensureRowVisible(next, jump: true);
        return KeyEventResult.handled;
      }
      // Enter or the loupe key: videos open externally, photos open the loupe.
      if (key == LogicalKeyboardKey.enter || action == CullAction.loupe) {
        if (isVideoPath(photo.path)) {
          unawaited(openExternally(photo.path));
        } else {
          setState(() => _loupeOpen = true);
        }
        return KeyEventResult.handled;
      }
    }

    // Rate/flag/colour: in the grid these apply to the whole selection (batch
    // marking); in the loupe you're viewing one photo, so they affect just it
    // (plus its bracket when "apply marks to whole bracket" is on).
    // The toggle value is always computed from the focused photo.
    // In the loupe, a mark also flashes an ephemeral confirmation (event-driven
    // so it fires even when auto-advance blits to the next photo).
    Future<void> rate(int r) {
      if (!_loupeOpen) return controller.applyRating(r);
      ref.read(loupeMarkFlashProvider.notifier).rating(r);
      return controller.markRating(id, r);
    }

    Future<void> flagAs(PickFlag f) {
      if (!_loupeOpen) return controller.applyFlag(f);
      ref.read(loupeMarkFlashProvider.notifier).flag(f);
      return controller.markFlag(id, f);
    }

    Future<void> colorAs(ColorLabel c) {
      if (!_loupeOpen) return controller.applyColor(c);
      ref.read(loupeMarkFlashProvider.notifier).color(c);
      return controller.markColor(id, c);
    }

    Future<void> rotateBy(int turns) => _loupeOpen
        ? controller.rotate(id, turns)
        : controller.applyRotation(turns);

    // Numpad 1–5 stays a fixed secondary alongside the (rebindable) digits.
    final rating = ratingForAction(action) ?? numpadRatingFor(key);
    if (rating != null) {
      unawaited(rate(photo.rating == rating ? 0 : rating));
      _advanceAfterMark(index, photos);
      return KeyEventResult.handled;
    }
    // Delete stays fixed alongside the (rebindable) clear-rating key.
    if (action == CullAction.clearRating || key == LogicalKeyboardKey.delete) {
      unawaited(rate(0));
      _advanceAfterMark(index, photos);
      return KeyEventResult.handled;
    }
    if (action == CullAction.pick) {
      unawaited(
        flagAs(photo.flag == PickFlag.pick ? PickFlag.none : PickFlag.pick),
      );
      _advanceAfterMark(index, photos);
      return KeyEventResult.handled;
    }
    if (action == CullAction.reject) {
      unawaited(
        flagAs(photo.flag == PickFlag.reject ? PickFlag.none : PickFlag.reject),
      );
      _advanceAfterMark(index, photos);
      return KeyEventResult.handled;
    }
    final color = colorForAction(action);
    if (color != null) {
      unawaited(colorAs(photo.colorLabel == color ? ColorLabel.none : color));
      _advanceAfterMark(index, photos);
      return KeyEventResult.handled;
    }
    if (action == CullAction.select) {
      controller.toggleSelect(id);
      return KeyEventResult.handled;
    }
    if (action == CullAction.keywords) {
      // A dialog, so typing doesn't trip cull keys. Restore grid focus after.
      unawaited(
        showKeywordEditor(context, ref).then((_) => _gridFocus.requestFocus()),
      );
      return KeyEventResult.handled;
    }
    if (action == CullAction.metadata) {
      unawaited(
        showIptcEditor(context, ref).then((_) => _gridFocus.requestFocus()),
      );
      return KeyEventResult.handled;
    }
    if (action == CullAction.applyTemplate) {
      unawaited(_applyTemplate());
      return KeyEventResult.handled;
    }
    if (action == CullAction.rename) {
      unawaited(_rename());
      return KeyEventResult.handled;
    }
    if (action == CullAction.rotateRight) {
      unawaited(rotateBy(1));
      return KeyEventResult.handled;
    }
    if (action == CullAction.rotateLeft) {
      unawaited(rotateBy(-1));
      return KeyEventResult.handled;
    }
    if (action == CullAction.inspector) {
      ref.read(inspectorOpenProvider.notifier).toggle();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Flips the loupe analysis overlay bound to [action] (histogram, clipping
  /// warning, focus peaking) — the same sticky, persisted switch as the
  /// loupe's analysis menu, so the keypress is the whole interaction (GitHub
  /// #25). Returns false when [action] isn't an overlay toggle.
  bool _toggleLoupeOverlay(CullAction? action) {
    final toggle = switch (action) {
      CullAction.toggleHistogram =>
        ref.read(loupeHistogramVisibleProvider.notifier).toggle,
      CullAction.toggleClipping =>
        ref.read(loupeClippingVisibleProvider.notifier).toggle,
      CullAction.toggleFocusPeaking =>
        ref.read(loupeFocusPeakingVisibleProvider.notifier).toggle,
      _ => null,
    };
    toggle?.call();
    return toggle != null;
  }

  /// Photo-Mechanic-style auto-advance: after marking a *single* photo, step
  /// focus to the next one (blitting the loupe forward when it's open). Batch
  /// marks — a multi-photo selection — stay put, since the user is deliberately
  /// tagging a group. No-op unless enabled in Settings, or already on the last
  /// photo. [index] is the just-marked photo's position in [photos]. When
  /// marks follow RAW+JPEG pairs, the twin the mark just landed on is skipped
  /// too, so one keypress moves on to the next shot, not its other file.
  void _advanceAfterMark(int index, List<Photo> photos) {
    if (!ref.read(autoAdvanceAfterMarkProvider)) return;
    if (!_loupeOpen &&
        ref.read(cullControllerProvider).markTargets.length > 1) {
      return;
    }
    final twins = ref.read(propagateMarksToPairProvider)
        ? ref.read(rawJpegPairsProvider).groupOf(photos[index].id)
        : const <int>{};
    var next = index + 1;
    while (next < photos.length && twins.contains(photos[next].id)) {
      next++;
    }
    if (next >= photos.length) return; // already on the last photo
    ref.read(cullControllerProvider.notifier).focus(photos[next].id);
    _ensureRowVisible(next);
  }

  /// Opens the compare view on the current selection (≥2 photos), grid order.
  void _openCompare() {
    final selected = ref.read(cullControllerProvider).selectedIds;
    final ordered = [
      for (final p in ref.read(filteredPhotosProvider))
        if (selected.contains(p.id)) p.id,
    ];
    if (ordered.length < 2) {
      _notify(context.l10n.noticeSelectTwoToCompare, kind: NoticeKind.warning);
      return;
    }
    final focused = ref.read(cullControllerProvider).focusedId;
    setState(() {
      _compareIds = ordered;
      _compareFocusedId = ordered.contains(focused) ? focused : ordered.first;
      _compareOpen = true;
    });
  }

  /// Opens the compare view on the focused photo's group — the perceptual-hash
  /// similarity group when computed, else its capture-time burst (§8).
  void _compareBurst() {
    final focusedId = ref.read(cullControllerProvider).focusedId;
    if (focusedId == null) return;
    final group = ref.read(effectiveGroupsProvider).groupOf(focusedId);
    if (group.length < 2) {
      _notify(context.l10n.noticePhotoNotInGroup, kind: NoticeKind.warning);
      return;
    }
    setState(() {
      _compareIds = group;
      _compareFocusedId = group.contains(focusedId) ? focusedId : group.first;
      _compareOpen = true;
    });
  }

  /// Routes a key inside the compare overlay (§8 keyboard culling): arrows move
  /// the focused tile, the cull keys (1-5/0/P/X/colours/K/M/T) mark its
  /// photo — single-tile, like the loupe.
  void _handleCompareKey(LogicalKeyboardKey key, CullAction? action) {
    if (_compareIds.isEmpty) return;
    final all = ref.read(photosProvider).value ?? const <Photo>[];
    final byId = {for (final p in all) p.id: p};
    final focusedId =
        (_compareFocusedId != null && _compareIds.contains(_compareFocusedId))
        ? _compareFocusedId!
        : _compareIds.first;

    final direction = gridDirectionFor(key);
    if (direction != null) {
      final next = compareFocusAfterMove(
        ids: _compareIds,
        focusedId: focusedId,
        columns: CompareView.columnsFor(_compareIds.length),
        direction: direction,
      );
      setState(() => _compareFocusedId = next);
      return;
    }

    final edge = edgeIndexFor(key, _compareIds.length);
    if (edge != null) {
      setState(() => _compareFocusedId = _compareIds[edge]);
      return;
    }

    final photo = byId[focusedId];
    if (photo == null) return;
    final controller = ref.read(cullControllerProvider.notifier);

    final rating = ratingForAction(action) ?? numpadRatingFor(key);
    if (rating != null) {
      unawaited(
        controller.setRating(photo.id, photo.rating == rating ? 0 : rating),
      );
      return;
    }
    if (action == CullAction.clearRating || key == LogicalKeyboardKey.delete) {
      unawaited(controller.setRating(photo.id, 0));
      return;
    }
    if (action == CullAction.pick) {
      unawaited(
        controller.setFlag(
          photo.id,
          photo.flag == PickFlag.pick ? PickFlag.none : PickFlag.pick,
        ),
      );
      return;
    }
    if (action == CullAction.reject) {
      unawaited(
        controller.setFlag(
          photo.id,
          photo.flag == PickFlag.reject ? PickFlag.none : PickFlag.reject,
        ),
      );
      return;
    }
    final color = colorForAction(action);
    if (color != null) {
      unawaited(
        controller.setColor(
          photo.id,
          photo.colorLabel == color ? ColorLabel.none : color,
        ),
      );
      return;
    }
    if (action == CullAction.keywords) {
      // Keyword editor targets the focused photo; point it at this tile first.
      controller.selectOnly(photo.id);
      unawaited(
        showKeywordEditor(context, ref).then((_) => _gridFocus.requestFocus()),
      );
    }
    if (action == CullAction.metadata) {
      controller.selectOnly(photo.id);
      unawaited(
        showIptcEditor(context, ref).then((_) => _gridFocus.requestFocus()),
      );
    }
    if (action == CullAction.applyTemplate) {
      // The template stamps the mark targets; point them at this tile first.
      controller.selectOnly(photo.id);
      unawaited(_applyTemplate());
    }
  }

  /// Drops one photo from the open comparison; closes it when none remain.
  void _removeFromCompare(int photoId) {
    setState(() {
      _compareFocusedId = compareFocusAfterRemove(
        ids: _compareIds,
        removedId: photoId,
        focusedId: _compareFocusedId,
      );
      _compareIds = _compareIds.where((e) => e != photoId).toList();
      if (_compareIds.isEmpty) _compareOpen = false;
    });
  }
}

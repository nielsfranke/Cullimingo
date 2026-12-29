import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/core/files/supported_files.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/features/cull/domain/loupe_analysis.dart';
import 'package:cullimingo/features/cull/domain/loupe_zoom.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/loupe_analysis_decode.dart';
import 'package:cullimingo/features/cull/presentation/widgets/cull_toolbar.dart';
import 'package:cullimingo/features/cull/presentation/widgets/loupe_filmstrip.dart';
import 'package:cullimingo/features/cull/presentation/widgets/thumbnail_context_menu.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/transfer_service.dart';
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/features/handoff/presentation/send_to_providers.dart';
import 'package:cullimingo/features/inspector/presentation/inspector_panel.dart';
import 'package:cullimingo/features/inspector/presentation/inspector_providers.dart';
import 'package:cullimingo/features/metadata/domain/crop_rect.dart';
import 'package:cullimingo/features/metadata/presentation/darktable_badge.dart';
import 'package:cullimingo/features/metadata/presentation/iptc_editor_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/keyword_dialog.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:cullimingo/shared/widgets/file_path.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fullscreen loupe preview (`BUILD_PLAN.md` §7): a single photo at screen
/// resolution ([PreviewTier.loupe], scaled to the display's pixel long edge)
/// with its cull marks. Opened from the grid on double-click or `Enter`/`F`;
/// `[`/`]` blit between photos.
///
/// Zoomable: `Fit` (the whole frame) and `100%` (1 image-pixel : 1 logical-px,
/// for checking focus) presets plus a slider, and the zoom-toggle key (`Z`)
/// flips Fit ↔ 100% at the mouse pointer. Drag, trackpad or the mouse wheel
/// (Shift = sideways) pan when magnified; ⌘/Ctrl+wheel and pinch zoom. Zoom and
/// pan carry over when blitting to the next photo.
///
/// Keyboard is owned by the cull page (one focus node, no fighting) — this is
/// a pure visual overlay driven by the focused photo over the filtered set.
class LoupeView extends ConsumerStatefulWidget {
  /// Creates the loupe overlay.
  const LoupeView({
    required this.onClose,
    required this.onTransfer,
    required this.onSendTo,
    this.onEditMetadata,
    this.onRename,
    this.onApplyTemplate,
    this.onGeocode,
    this.onExport,
    this.onContactSheet,
    super.key,
  });

  /// Called when the close button is tapped.
  final VoidCallback onClose;

  /// Copies/moves the shown photo to a folder (right-click menu).
  final ValueChanged<TransferMode> onTransfer;

  /// Opens the shown photo in a configured external editor (right-click menu).
  final ValueChanged<ExternalEditor> onSendTo;

  /// Opens the metadata editor (right-click menu). Null disables it.
  final VoidCallback? onEditMetadata;

  /// Renames the shown photo (right-click menu). Null disables it.
  final VoidCallback? onRename;

  /// Stamps the metadata template (right-click menu). Null disables it.
  final VoidCallback? onApplyTemplate;

  /// Fills IPTC location from GPS (right-click menu). Null disables it.
  final VoidCallback? onGeocode;

  /// Exports the shown photo (right-click menu). Null disables it.
  final VoidCallback? onExport;

  /// Opens the ContactSheet dialog for the shown photo; the bool is pull mode
  /// (true = fetch marks, false = send). Only offered when configured (§7b).
  final ValueChanged<bool>? onContactSheet;

  @override
  ConsumerState<LoupeView> createState() => _LoupeViewState();
}

class _LoupeViewState extends ConsumerState<LoupeView>
    with SingleTickerProviderStateMixin {
  /// Pan/zoom transform for the [InteractiveViewer]; scale 1.0 == Fit.
  final TransformationController _tc = TransformationController();

  /// Eases a preset zoom (Fit ↔ 100%, the zoom-toggle key) instead of
  /// snapping to it. Short enough to stay out of a keyboard run's way, long
  /// enough that the eye follows where the frame is going.
  late final AnimationController _zoomAnim;

  /// How long an eased zoom takes.
  static const Duration _zoomDuration = Duration(milliseconds: 190);

  /// The transform an eased zoom started from, its target scale and focal
  /// point — null while nothing is easing.
  double? _animFromScale;
  Offset? _animFromTranslation;
  double _animToScale = 1;
  Offset _animFocal = Offset.zero;

  /// Whether [_zoomAnim] is driving the transform, so the per-tick
  /// [_onTransform] work (persisting the zoom mode, rebuilding) waits for the
  /// landing frame instead of running ~12 times.
  bool _zooming = false;

  /// Set around the synchronous landing of an eased zoom started from
  /// `build`, where reporting the mode would write a provider mid-build.
  bool _settling = false;

  /// Native pixel size of the decoded preview, once resolved.
  Size? _intrinsic;

  /// The shown photo's extra quarter-turns, so the zoom math fits it on its
  /// side when rotated.
  int _quarterTurns = 0;

  /// Mouse position over the image area (viewport coordinates), or null when
  /// the pointer is elsewhere — where the zoom-toggle key zooms in.
  Offset? _pointer;

  /// The user asked for a 1:1-relative step — 50%, 100% or 200% (step keys,
  /// toggle key, presets, or restored on open) — and hasn't zoomed away since:
  /// the multiple of true 1:1 held (`0.5` / `1` / `2`), else null. Re-snaps
  /// to that step whenever the native size changes — the full-res source
  /// replacing the preview, or a blit to a differently sized frame. Panning
  /// keeps it; slider/pinch/wheel zoom and Fit clear it.
  double? _holdFactor;

  /// Where the held step was asked for (viewport coordinates; null = centre),
  /// so a re-snap keeps that spot under the pointer.
  Offset? _holdFocal;

  /// Set while the inner wheel listener is undoing the InteractiveViewer's
  /// built-in wheel zoom (see [_onWheel]), so that transient change is neither
  /// persisted nor taken as the user zooming away from 100%.
  bool _wheelPending = false;

  /// Bytes whose [_intrinsic] we resolved, to skip redundant decodes.
  Uint8List? _resolvedBytes;

  /// Current viewport (loupe image area) size in logical pixels.
  Size _viewport = Size.zero;

  /// The focused photo we're showing — changing it refreshes the native size.
  int? _photoId;

  /// Where the shown photo sat in the filtered set last build. When the focused
  /// photo disappears (a mark that no longer passes the filter) this is the
  /// slot the next photo slides into, so the loupe stays put instead of
  /// snapping back to the first photo.
  int _lastIndex = 0;

  /// Whether we've restored the persisted zoom for this loupe session yet.
  bool _restored = false;

  /// Latched true once the user zooms in on the current photo, so we pull the
  /// full-resolution source (original / embedded JPEG) for true 100% pixel-
  /// peeping. Reset on each photo change so a blit stays on the fast preview.
  bool _wantFull = false;

  /// Zoom (relative to Fit) past which we fetch the full-resolution source.
  /// The loupe preview is sized to the display, so any zoom-in past Fit
  /// already upscales it: the slack only absorbs float noise at Fit (a 1.5
  /// trigger left 1–1.5× visibly soft, GitHub #22).
  static const double _fullZoomTrigger = 1.01;

  /// Whether the read-only Lightroom/Camera-Raw crop outline is shown (only has
  /// an effect on photos that carry a crop).
  bool _showCrop = true;

  /// The source bytes the current histogram/clipping/peaking results were
  /// computed from, and which of the three were requested — so a rebuild that
  /// changes neither skips the (isolate) recompute.
  Uint8List? _analyzedSource;
  ({bool histogram, bool clipping, bool peaking})? _analyzedFlags;

  /// Decoded straight-RGBA pixels of [_analyzedSource] (downscaled to
  /// [_analysisMaxLongEdge]), cached so toggling an overlay on the same photo
  /// re-runs only the cheap pixel loop, not the decode.
  Uint8List? _analysisRgba;
  int _analysisWidth = 0;
  int _analysisHeight = 0;

  /// Long-edge cap for the analysis decode. The overlays stretch over the
  /// photo anyway, so analysing more pixels than roughly a screen's worth
  /// costs seconds (on a 45-MP original) for no visible gain. Close to the
  /// loupe preview's own resolution so the peaking threshold keeps meaning
  /// what it was tuned to mean.
  static const int _analysisMaxLongEdge = 2048;

  /// Guards against a stale analysis (superseded by a newer photo/toggle)
  /// landing after the fact.
  int _analysisGen = 0;

  /// The current photo's RGB histogram, once computed.
  RgbHistogram? _histogram;

  /// Decoded clipping-warning / focus-peaking overlays, once computed. Same
  /// pixel dimensions as the analysed source; painted over the photo aligned
  /// via `_letterboxedImageRect`.
  ui.Image? _clippingImage;
  ui.Image? _peakingImage;

  /// Ephemeral mark-confirmation HUD: the current flash, whether it's visible
  /// (drives the fade), and the one-shot hide timer. Null when nothing to show.
  _MarkFlash? _flash;
  bool _flashVisible = false;
  Timer? _flashTimer;

  /// The last mark-signal sequence we flashed, so a rebuild doesn't re-show it.
  int _shownFlashSeq = 0;

  static const Duration _flashHold = Duration(milliseconds: 600);
  static const Duration _flashFadeOut = Duration(milliseconds: 150);

  @override
  void initState() {
    super.initState();
    _zoomAnim = AnimationController(vsync: this, duration: _zoomDuration)
      ..addListener(_onZoomFrame);
    _tc.addListener(_onTransform);
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _disposeAnalysisImages();
    _zoomAnim.dispose();
    _tc
      ..removeListener(_onTransform)
      ..dispose();
    super.dispose();
  }

  // Releases the decoded overlay images' native memory. Safe to call
  // repeatedly (e.g. once per toggle-off and again in dispose()).
  void _disposeAnalysisImages() {
    _clippingImage?.dispose();
    _peakingImage?.dispose();
    _clippingImage = null;
    _peakingImage = null;
  }

  // Handles a mark signal from the keyboard/toolbar: show the HUD for the
  // applied mark, then start the hide timer. Event-driven (not derived from the
  // shown photo), so it still fires when auto-advance has already blitted on.
  void _onMarkSignal(LoupeMarkSignal? signal) {
    if (signal == null || signal.seq == _shownFlashSeq) return;
    _shownFlashSeq = signal.seq;
    if (!ref.read(markConfirmationEnabledProvider)) return;
    // With auto-advance on, the mark blits to the next photo — flashing the
    // confirmation over *that* photo is confusing, and the advance already
    // confirms the action, so skip it.
    if (ref.read(autoAdvanceAfterMarkProvider)) return;

    final flash = signal.rating != null
        ? _MarkFlash.rating(signal.rating!)
        : signal.flag != null
        ? _MarkFlash.flag(signal.flag!)
        : _MarkFlash.color(signal.color!);

    _flashTimer?.cancel();
    setState(() {
      _flash = flash;
      _flashVisible = true;
    });
    _flashTimer = Timer(_flashHold, () {
      if (mounted) setState(() => _flashVisible = false);
    });
  }

  // Rebuild so the zoom slider/percent reflect a pinch or drag-zoom, and
  // persist the *mode* (Fit / 100% / custom) so it carries to the next loupe
  // session — a raw scale wouldn't mean 100% on the next photo.
  void _onTransform() {
    if (_wheelPending) return;
    // An eased zoom writes the transform every frame; one rebuild and one
    // persist at the landing frame is enough (see [_onZoomFrame]).
    if (_zooming) return;
    final scale = _scale;
    setState(() {
      // Past a modest zoom-in, pull the full-resolution source so 100% renders
      // true 1:1 instead of an upscaled preview.
      if (scale > _fullZoomTrigger) _wantFull = true;
    });
    ref
        .read(loupeZoomLevelProvider.notifier)
        .set(
          _heldMode ?? _zoom.modeForScale(scale),
          scale,
        );
  }

  double get _scale => _tc.value.getMaxScaleOnAxis();

  Offset get _translation {
    final t = _tc.value.getTranslation();
    return Offset(t.x, t.y);
  }

  LoupeZoom get _zoom => LoupeZoom(
    intrinsic: _intrinsic,
    viewport: _viewport,
    quarterTurns: _quarterTurns,
    devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
  );

  // The loupe transform is always a uniform scale plus a translation, so it
  // is written in one place.
  void _setTransform(Offset translation, double scale) {
    _tc.value = Matrix4.identity()
      ..translateByDouble(translation.dx, translation.dy, 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  // Sets an absolute zoom [target] (relative to Fit), keeping the content
  // under [focal] (default: the viewport centre) in place. Drives the presets,
  // the slider, the zoom-toggle key and ⌘/Ctrl+wheel; [animate] eases the trip
  // where a snap would lose the reader (the presets and the toggle key), and
  // is left off for continuous controls (slider drag, wheel, pinch) that are
  // already a stream of small steps.
  void _zoomTo(double target, {Offset? focal, bool animate = false}) {
    final zoom = _zoom;
    final scale = target.clamp(zoom.minScale, zoom.maxScale);
    final fromScale = _scale;
    final at = focal ?? _viewport.center(Offset.zero);
    // A new zoom supersedes one still easing: carry on from the frame on
    // screen rather than from where the old trip was heading.
    _endZoom();
    if (!animate || (scale - fromScale).abs() < _zoomEpsilon) {
      _setTransform(
        zoom.translationForZoom(
          scale: fromScale,
          translation: _translation,
          target: scale,
          focal: at,
        ),
        scale,
      );
      return;
    }
    _animFromScale = fromScale;
    _animFromTranslation = _translation;
    _animToScale = scale;
    _animFocal = at;
    _zooming = true;
    unawaited(_zoomAnim.forward(from: 0));
  }

  // Close enough to call two scales the same zoom (the slider's own steps are
  // far coarser).
  static const double _zoomEpsilon = 0.001;

  // One frame of an eased zoom: the curve is the presentation's taste
  // ([Curves.easeOutCubic]), the scale and translation come from the same
  // pure zoom math the instant path uses ([LoupeZoom.zoomStep] →
  // [LoupeZoom.translationForZoom]), so the focal point holds still and the
  // view stays clamped on every frame of the trip.
  void _onZoomFrame() {
    final fromScale = _animFromScale;
    final fromTranslation = _animFromTranslation;
    if (fromScale == null || fromTranslation == null) return;
    final step = _zoom.zoomStep(
      scale: fromScale,
      translation: fromTranslation,
      target: _animToScale,
      focal: _animFocal,
      progress: Curves.easeOutCubic.transform(_zoomAnim.value),
    );
    _setTransform(step.translation, step.scale);
    if (!_zoomAnim.isCompleted) return;
    // Landed: report the zoom the user asked for (once) from [_onTransform].
    _zooming = false;
    _animFromScale = null;
    _animFromTranslation = null;
    if (!_settling) _onTransform();
  }

  // Stops an eased zoom where it stands: the user grabbing the wheel, the
  // slider or the photo takes over from the frame on screen.
  void _endZoom() {
    if (!_zooming) return;
    _zooming = false;
    _zoomAnim.stop();
    _animFromScale = null;
    _animFromTranslation = null;
  }

  // Ends an eased zoom on its target instead of continuing. Used where a new
  // frame or a new native size makes the trip meaningless (a blit): the next
  // frame must appear at the zoom that was asked for, not mid-flight.
  //
  // [report] is false when this runs from `build`: persisting the zoom mode
  // there would write a provider mid-build, so the landing is reported after
  // the frame instead.
  void _settleZoom({bool report = true}) {
    if (!_zooming) return;
    _settling = !report;
    _zoomAnim
      ..stop()
      ..value = 1; // the frame listener lands it
    _settling = false;
    if (!report) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onTransform();
      });
    }
  }

  // A zoom the user dialled in (slider, Fit, pinch, ⌘/Ctrl+wheel): no longer
  // holding 100%.
  void _zoomFreely(double target, {Offset? focal, bool animate = false}) {
    _holdFactor = null;
    _zoomTo(target, focal: focal, animate: animate);
  }

  // The persisted mode for the held step, if any.
  LoupeZoomMode? get _heldMode {
    final f = _holdFactor;
    return f == null ? null : LoupeZoomMode.forHundredFactor(f);
  }

  // A 1:1-relative step ([factor] × true 1:1: 50%, 100%, 200%): fetch the
  // full-resolution source right away — even for 50%, which a screen-size
  // preview would render soft — and hold the step, so the zoom re-snaps to the
  // original's pixels once it lands (until then the preview's own step stands
  // in). The step is clamped to the zoom range: 50% of a small image can be
  // under Fit, which then stands in for it.
  void _zoomToStep(double factor, {Offset? focal, bool animate = false}) {
    final hundred = _zoom.hundredScale;
    if (hundred == null) return;
    setState(() {
      _wantFull = true;
      _holdFactor = factor;
    });
    _holdFocal = focal;
    _zoomTo(hundred * factor, focal: focal, animate: animate);
  }

  // A step key (GitHub #24): Fit when [factor] is null, else that step —
  // eased, at the mouse pointer, keeping the current pan around it.
  void _onZoomStep(double? factor) {
    if (_viewport == Size.zero) return;
    if (factor == null) {
      _zoomFreely(1, animate: true);
    } else {
      _zoomToStep(factor, focal: _pointer, animate: true);
    }
  }

  // The zoom-toggle key: Fit ↔ 100%, zooming in where the mouse points.
  void _toggleZoom() {
    if (_viewport == Size.zero) return;
    if (_holdFactor != null ||
        _zoom.modeForScale(_scale) != LoupeZoomMode.fit) {
      _zoomFreely(1, animate: true);
    } else {
      _zoomToStep(1, focal: _pointer, animate: true);
    }
  }

  // Mouse wheel: pan (Shift = sideways), or zoom at the pointer with ⌘/Ctrl.
  // The InteractiveViewer always zooms on a wheel and has no switch for that,
  // so this listener sits inside it — it sees the event first — snapshots the
  // transform, and, once the viewer has applied its zoom, puts the snapshot
  // back and acts instead. Trackpad scrolls are left to the viewer, which
  // already pans with them.
  void _onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent ||
        event.kind == PointerDeviceKind.trackpad) {
      return;
    }
    final before = _tc.value.clone();
    // The event's position is in the transformed child's coordinates.
    final focal = MatrixUtils.transformPoint(before, event.localPosition);
    _wheelPending = true;
    GestureBinding.instance.pointerSignalResolver.register(event, (e) {
      _wheelPending = false;
      _tc.value = before;
      // A wheel tick overrides a zoom that's still easing: take over from the
      // frame on screen.
      _endZoom();
      final delta = (e as PointerScrollEvent).scrollDelta;
      final keys = HardwareKeyboard.instance;
      if (keys.isMetaPressed || keys.isControlPressed) {
        if (delta.dy == 0) return;
        _zoomFreely(_scale * math.exp(-delta.dy / 200), focal: focal);
        return;
      }
      // Shift turns a plain vertical wheel sideways (macOS already does this
      // itself and reports dx).
      final pan = keys.isShiftPressed && delta.dx == 0
          ? Offset(delta.dy, 0)
          : delta;
      final scale = _scale;
      final t = _zoom.clampTranslation(_translation - pan, scale);
      _tc.value = Matrix4.identity()
        ..translateByDouble(t.dx, t.dy, 0, 1)
        ..scaleByDouble(scale, scale, scale, 1);
    });
  }

  // Resolve the decoded preview's native size (for the 100% preset). Reuses the
  // image cache, so this rides along with the Image.memory decode.
  void _resolveIntrinsic(Uint8List bytes, {required bool isFull}) {
    _resolvedBytes = bytes;
    final stream = MemoryImage(bytes).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void apply(Size size) {
      if (!mounted || _intrinsic == size) return;
      setState(() => _intrinsic = size);
      // Holding 100%: move to the new size's 1:1. A preview standing in while
      // the full-res source loads would only zoom out and back in again, so
      // that one waits. The move is eased on purpose: the full-res frame is
      // usually twice the preview, so snapping would cut a trip that is still
      // in flight (or land a hard jump right after it) — the maintainer's
      // point on PR #23. [_zoomTo] starts from the frame on screen, so a trip
      // already under way is retargeted rather than restarted.
      final hundred = _zoom.hundredScale;
      final factor = _holdFactor;
      if (factor != null && (isFull || !_wantFull) && hundred != null) {
        _zoomTo(hundred * factor, focal: _holdFocal, animate: true);
      }
    }

    listener = ImageStreamListener(
      (info, _) {
        final size = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
        stream.removeListener(listener);
        // An image already in Flutter's cache reports synchronously, i.e.
        // during this build; the 100% re-snap then writes the zoom provider,
        // which mustn't happen mid-build. Apply after the frame instead.
        if (SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
          WidgetsBinding.instance.addPostFrameCallback((_) => apply(size));
        } else {
          apply(size);
        }
      },
      // Corrupt/undecodable bytes: drop the listener quietly (the image area
      // shows a broken-file placeholder via errorBuilder) rather than letting
      // the error bubble to the global image handler.
      onError: (_, _) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }

  // Computes whichever of histogram/clipping/peaking are requested for
  // [source]: a native decode on the engine's IO thread (downscaled to
  // [_analysisMaxLongEdge] — the pure-Dart decode this replaced took seconds
  // on a big preview), then the pixel loop off the UI isolate
  // (`BUILD_PLAN.md` §0.6 — a multi-megapixel convolution has no business
  // running on the frame thread). Skips the recompute when neither the bytes
  // nor the requested set changed since the last run, reuses the decoded
  // pixels when only the set changed, and drops a result that a newer call
  // (photo blit, toggle) has already superseded.
  Future<void> _scheduleAnalysis(
    Uint8List? source, {
    required bool histogram,
    required bool clipping,
    required bool peaking,
  }) async {
    final anyOn = histogram || clipping || peaking;
    if (!anyOn || source == null) {
      if (_analyzedSource != null) {
        _analyzedSource = null;
        _analyzedFlags = null;
        _analysisRgba = null;
        _disposeAnalysisImages();
        setState(() => _histogram = null);
      }
      return;
    }
    final flags = (histogram: histogram, clipping: clipping, peaking: peaking);
    if (identical(source, _analyzedSource) && _analyzedFlags == flags) return;
    final sameSource = identical(source, _analyzedSource);
    _analyzedSource = source;
    _analyzedFlags = flags;
    final gen = ++_analysisGen;

    LoupeAnalysis? result;
    var rgba = sameSource ? _analysisRgba : null;
    var width = _analysisWidth;
    var height = _analysisHeight;
    if (rgba == null) {
      final decoded = await decodeRgbaForAnalysis(
        source,
        maxLongEdge: _analysisMaxLongEdge,
      );
      if (!mounted || gen != _analysisGen) return;
      if (decoded != null) {
        rgba = decoded.rgba;
        width = decoded.width;
        height = decoded.height;
        _analysisRgba = rgba;
        _analysisWidth = width;
        _analysisHeight = height;
      } else {
        // Native decode/readback failed (already logged) — fall back to the
        // slow pure-Dart decode so the overlays degrade to slow, not broken.
        result = await computeLoupeAnalysisOffThread(
          source,
          wantHistogram: histogram,
          wantClipping: clipping,
          wantPeaking: peaking,
        );
        if (!mounted || gen != _analysisGen) return;
        if (result == null) {
          // Genuinely undecodable bytes — show nothing, same as before.
          _analysisRgba = null;
          _disposeAnalysisImages();
          setState(() => _histogram = null);
          return;
        }
      }
    }

    final analysis =
        result ??
        await computeLoupeAnalysisFromRgbaOffThread(
          rgba!,
          width: width,
          height: height,
          wantHistogram: histogram,
          wantClipping: clipping,
          wantPeaking: peaking,
        );
    if (!mounted || gen != _analysisGen) return;

    ui.Image? clipImage;
    if (analysis.clippingOverlayRgba != null) {
      clipImage = await _decodeRgba(
        analysis.clippingOverlayRgba!,
        analysis.width,
        analysis.height,
      );
    }
    if (!mounted || gen != _analysisGen) {
      clipImage?.dispose();
      return;
    }

    ui.Image? peakImage;
    if (analysis.peakingOverlayRgba != null) {
      peakImage = await _decodeRgba(
        analysis.peakingOverlayRgba!,
        analysis.width,
        analysis.height,
      );
    }
    if (!mounted || gen != _analysisGen) {
      clipImage?.dispose();
      peakImage?.dispose();
      return;
    }

    _disposeAnalysisImages();
    setState(() {
      _histogram = analysis.histogram;
      _clippingImage = clipImage;
      _peakingImage = peakImage;
    });
  }

  Future<ui.Image> _decodeRgba(Uint8List rgba, int width, int height) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  Widget _brokenImage(BuildContext context, Color foreground) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.broken_image_outlined,
          color: foreground,
          size: 56,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          context.l10n.loupeCantDisplayFile,
          style: TextStyle(color: foreground),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final background = ref.watch(photoBackgroundSettingProvider);
    final photos = ref.watch(filteredPhotosProvider);
    final focusedId = ref.watch(
      cullControllerProvider.select((s) => s.focusedId),
    );
    if (photos.isEmpty) return const SizedBox.shrink();

    var index = photos.indexWhere((ph) => ph.id == focusedId);
    if (index < 0) {
      // The focused photo fell out of the filtered set (unpicked while the
      // filter shows picks, or the filter changed with the loupe open): hold
      // the position — the photo that took its slot, or the last one when the
      // set shrank past it — and realign the focus to it after this frame, so
      // marks/rotate act on what's on screen. Culling then carries on from
      // here instead of restarting at the first photo.
      index = _lastIndex.clamp(0, photos.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final visible = ref.read(filteredPhotosProvider);
        final focused = ref.read(cullControllerProvider).focusedId;
        if (visible.isNotEmpty &&
            visible.indexWhere((ph) => ph.id == focused) < 0) {
          ref
              .read(cullControllerProvider.notifier)
              .focus(visible[index.clamp(0, visible.length - 1)].id);
        }
      });
    }
    _lastIndex = index;
    final photo = photos[index];
    final controller = ref.read(cullControllerProvider.notifier);

    // A new photo (blit) leaves the transform untouched so zoom *and* pan
    // carry over seamlessly — no jump, and you can compare the same crop across
    // frames (focus checking). We keep the previous native size until the loupe
    // bytes resolve, so the slider range and 100% button don't flicker.
    _quarterTurns = photo.userRotation;
    if (photo.id != _photoId) {
      _photoId = photo.id;
      _resolvedBytes = null;
      // Stepping between frames never animates: an eased zoom still in flight
      // lands on its target first, so the next frame appears at the zoom the
      // user asked for rather than mid-flight.
      _settleZoom(report: false);
      // Zoomed in, the next frame needs its full-resolution source too (a
      // focus check across a burst); at Fit a blit stays on the fast preview.
      _wantFull = _holdFactor != null || _scale > _fullZoomTrigger;
      // A blit's analysis is the new photo's, not a rescale of the old one —
      // drop it so `_scheduleAnalysis` recomputes instead of skipping (its
      // dedup only keys off the byte reference, not the photo id).
      _analyzedSource = null;
      _analyzedFlags = null;
      _analysisRgba = null;
      _histogram = null;
      _disposeAnalysisImages();
    }

    // Once, on open, restore the persisted zoom mode (centred) after layout
    // gives us a viewport. For 100% we must wait until the native size resolves
    // so scaleForMode can compute it; Fit/custom can restore immediately.
    // Navigation thereafter keeps the live transform.
    if (!_restored && _viewport != Size.zero) {
      final saved = ref.read(loupeZoomLevelProvider);
      final target = _zoom.scaleForMode(
        saved.mode,
        custom: saved.customScale,
      );
      if (target != null) {
        _restored = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final factor = saved.mode.ofHundred;
          if (factor != null) {
            _zoomToStep(factor);
          } else {
            _zoomTo(target);
          }
        });
      }
    }

    // Warm the neighbours so `[`/`]` blits without a decode wait.
    _prefetchNeighbours(ref, photos, index);

    final inspectorOpen = ref.watch(inspectorOpenProvider);
    final filmstripOpen = ref.watch(filmstripVisibleProvider);
    final histogramOn = ref.watch(loupeHistogramVisibleProvider);
    final clippingOn = ref.watch(loupeClippingVisibleProvider);
    final peakingOn = ref.watch(loupeFocusPeakingVisibleProvider);
    final filmstripAt = ref.watch(filmstripPositionSettingProvider);
    // With the inspector open the histogram docks at its top instead of
    // floating over the photo (GitHub #19): one info column, nothing over the
    // corner of the frame.
    final histogram = histogramOn ? _histogram : null;
    final histogramDocked = inspectorOpen && histogram != null;
    final loupe = ref.watch(loupePreviewProvider(photo.path)).value;
    final thumb = ref.watch(thumbnailProvider(photo.path)).value;
    // Once zoomed in, prefer the full-resolution source (loaded lazily); it
    // sharpens in over the preview via gaplessPlayback, no flicker or jump.
    final full = _wantFull
        ? ref.watch(loupeFullPreviewProvider(photo.path)).value
        : null;
    final bytes = full ?? loupe ?? thumb;
    // Resolve the native size from the best *real* source (full when present,
    // else loupe) so hundredScale — and thus the 100% preset — is true 1:1 of
    // the original once it loads. The thumb is a wrong-size placeholder.
    final source = full ?? loupe;
    if (source != null && !identical(source, _resolvedBytes)) {
      _resolveIntrinsic(source, isFull: full != null);
    }
    // Analyse the screen-res preview when it's there: histogram/clipping/
    // peaking don't gain from full-res pixels (the decode is capped anyway),
    // and preferring the loupe bytes keeps the overlays stable — they don't
    // recompute when zooming past the full-res trigger swaps the source.
    unawaited(
      _scheduleAnalysis(
        loupe ?? full,
        histogram: histogramOn,
        clipping: clippingOn,
        peaking: peakingOn,
      ),
    );

    // Flash an ephemeral confirmation when a mark is applied in the loupe.
    ref
      ..listen(loupeMarkFlashProvider, (_, signal) => _onMarkSignal(signal))
      ..listen(loupeZoomToggleProvider, (_, _) => _toggleZoom())
      ..listen(loupeZoomStepProvider, (_, r) => _onZoomStep(r.factor));

    // ExcludeFocus: the on-screen controls stay clickable but never steal
    // keyboard focus from the grid, so `[`/`]` and cull keys keep working.
    //
    // Layout: image area on top, a solid docked toolbar below (Lightroom-style)
    // so the controls never sit over the photo.
    return ExcludeFocus(
      child: ColoredBox(
        color: background.canvas,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  if (filmstripOpen && filmstripAt == FilmstripPosition.left)
                    const LoupeFilmstrip(position: FilmstripPosition.left),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          // Listener (not GestureDetector) so the right-click
                          // wins over the InteractiveViewer's pan/zoom arena;
                          // primary presses fall through to pan as before.
                          // It also tracks the pointer as the zoom-toggle
                          // key's anchor (local = viewport coordinates).
                          child: Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) {
                              if (e.buttons & kSecondaryButton != 0) {
                                unawaited(_showLoupeMenu(photo, e.position));
                              }
                            },
                            onPointerHover: (e) => _pointer = e.localPosition,
                            onPointerMove: (e) => _pointer = e.localPosition,
                            child: MouseRegion(
                              onExit: (_) => _pointer = null,
                              child: _imageArea(
                                photo,
                                bytes,
                                foreground: background.foreground,
                                clippingImage: clippingOn
                                    ? _clippingImage
                                    : null,
                                peakingImage: peakingOn ? _peakingImage : null,
                              ),
                            ),
                          ),
                        ),
                        if (histogram != null && !histogramDocked)
                          Positioned(
                            left: AppSpacing.md,
                            bottom: AppSpacing.md,
                            child: IgnorePointer(
                              child: _HistogramPanel(histogram: histogram),
                            ),
                          ),
                        // Videos never decode into the loupe (only a poster
                        // frame, or nothing on Linux) — this is the play
                        // affordance, mirroring the grid's play badge.
                        if (isVideoPath(photo.path))
                          Center(
                            child: IconButton(
                              iconSize: 64,
                              onPressed: () =>
                                  unawaited(openExternally(photo.path)),
                              tooltip: context.l10n.loupeOpenInSystemPlayer,
                              icon: const Icon(Icons.play_circle_fill_rounded),
                              color: Colors.white,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.photoScrim,
                              ),
                            ),
                          ),
                        // Ephemeral mark-confirmation HUD, centred over the
                        // photo. IgnorePointer so it never blocks pan/zoom.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Center(
                              child: AnimatedOpacity(
                                opacity: _flashVisible ? 1 : 0,
                                // Appear instantly on keypress; fade out after.
                                duration: _flashVisible
                                    ? Duration.zero
                                    : _flashFadeOut,
                                child: _flash == null
                                    ? const SizedBox.shrink()
                                    : _MarkFlashContent(flash: _flash!),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: AppSpacing.md,
                          right: AppSpacing.md,
                          child: Row(
                            children: [
                              if (photo.hasCrop)
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _showCrop = !_showCrop),
                                  tooltip: _showCrop
                                      ? context.l10n.loupeHideCropOutline
                                      : context.l10n.loupeShowCropOutline,
                                  icon: Icon(
                                    _showCrop
                                        ? Icons.crop_rounded
                                        : Icons.crop_free_rounded,
                                  ),
                                  color: Colors.white,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.photoScrim,
                                  ),
                                ),
                              IconButton(
                                onPressed: widget.onClose,
                                tooltip: context.l10n.loupeCloseTooltip,
                                icon: const Icon(Icons.close_rounded),
                                color: Colors.white,
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.photoScrim,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Between the photo and the inspector, so the info column
                  // stays at the window edge.
                  if (filmstripOpen && filmstripAt == FilmstripPosition.right)
                    const LoupeFilmstrip(position: FilmstripPosition.right),
                  if (inspectorOpen)
                    InspectorPanel(
                      top: histogramDocked
                          ? _HistogramPanel(histogram: histogram, docked: true)
                          : null,
                    ),
                ],
              ),
            ),
            _LoupeToolbar(
              photo: photo,
              position: index + 1,
              total: photos.length,
              scale: _scale,
              minScale: _zoom.minScale,
              maxScale: _zoom.maxScale,
              hundredScale: _zoom.hundredScale,
              inspectorOpen: inspectorOpen,
              onToggleInspector: () =>
                  ref.read(inspectorOpenProvider.notifier).toggle(),
              filmstripOpen: filmstripOpen,
              onToggleFilmstrip: () => ref
                  .read(filmstripVisibleProvider.notifier)
                  .set(!filmstripOpen),
              histogramOpen: histogramOn,
              onToggleHistogram: () =>
                  ref.read(loupeHistogramVisibleProvider.notifier).toggle(),
              clippingOpen: clippingOn,
              onToggleClipping: () =>
                  ref.read(loupeClippingVisibleProvider.notifier).toggle(),
              peakingOpen: peakingOn,
              onTogglePeaking: () =>
                  ref.read(loupeFocusPeakingVisibleProvider.notifier).toggle(),
              onZoom: _zoomFreely,
              onFit: () => _zoomFreely(1, animate: true),
              onHundred: () => _zoomToStep(1, animate: true),
              onFifty: () => _zoomToStep(0.5, animate: true),
              onTwoHundred: () => _zoomToStep(2, animate: true),
              onRating: (r) {
                ref.read(loupeMarkFlashProvider.notifier).rating(r);
                unawaited(controller.markRating(photo.id, r));
              },
              onFlag: (f) {
                ref.read(loupeMarkFlashProvider.notifier).flag(f);
                unawaited(controller.markFlag(photo.id, f));
              },
              onColor: (c) {
                ref.read(loupeMarkFlashProvider.notifier).color(c);
                unawaited(controller.markColor(photo.id, c));
              },
              onKeywords: () => showKeywordEditor(context, ref),
              onRotateLeft: () => unawaited(controller.rotate(photo.id, -1)),
              onRotateRight: () => unawaited(controller.rotate(photo.id, 1)),
              onEditMetadata: () => unawaited(showIptcEditor(context, ref)),
            ),
            if (filmstripOpen && filmstripAt == FilmstripPosition.bottom)
              const LoupeFilmstrip(),
          ],
        ),
      ),
    );
  }

  Widget _imageArea(
    Photo photo,
    Uint8List? bytes, {
    required Color foreground,
    required ui.Image? clippingImage,
    required ui.Image? peakingImage,
  }) {
    if (bytes == null) {
      return Center(
        child: Icon(
          photo.isRaw ? Icons.raw_on_rounded : Icons.image_outlined,
          color: foreground,
          size: 64,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        _viewport = Size(c.maxWidth, c.maxHeight);
        final crop = _showCrop ? _cropOf(photo) : null;
        return InteractiveViewer(
          transformationController: _tc,
          minScale: _zoom.minScale,
          maxScale: _zoom.maxScale,
          // A pinch or a drag is the user taking over a zoom that's still
          // easing: stop it where it stands.
          onInteractionStart: (_) => _endZoom(),
          // A pinch is the user zooming away from a held 100%.
          onInteractionUpdate: (d) {
            if (d.scale != 1 && !_wheelPending) _holdFactor = null;
          },
          // The preview is upright per the file's EXIF; apply only the user's
          // extra quarter-turns (§ rotate). The crop outline and analysis
          // overlays are siblings of the image inside the same RotatedBox, so
          // they track zoom, pan and rotation with the photo.
          child: Listener(
            onPointerSignal: _onWheel,
            child: RotatedBox(
              quarterTurns: photo.userRotation,
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: _zoom.isPixelExact(_scale)
                        ? FilterQuality.none
                        : FilterQuality.medium,
                    errorBuilder: (context, error, stack) =>
                        _brokenImage(context, foreground),
                  ),
                  if (clippingImage != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _AnalysisOverlayPainter(
                          image: clippingImage,
                          imageAspect: _intrinsic,
                        ),
                      ),
                    ),
                  if (peakingImage != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _AnalysisOverlayPainter(
                          image: peakingImage,
                          imageAspect: _intrinsic,
                        ),
                      ),
                    ),
                  if (crop != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CropOverlayPainter(
                          crop: crop,
                          imageAspect: _intrinsic,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // The photo's read-only crop, or null when it has none or the crop is
  // effectively full-frame (nothing worth outlining).
  CropRect? _cropOf(Photo photo) {
    if (!photo.hasCrop || photo.cropLeft == null) return null;
    final crop = CropRect(
      left: photo.cropLeft!,
      top: photo.cropTop ?? 0,
      right: photo.cropRight ?? 1,
      bottom: photo.cropBottom ?? 1,
      angle: photo.cropAngle ?? 0,
    );
    return crop.isMeaningful ? crop : null;
  }

  // Opens the same context menu as a grid thumbnail, acting on the shown photo.
  Future<void> _showLoupeMenu(Photo photo, Offset position) async {
    // The shown photo is the focus target, so mark actions land on it.
    ref.read(cullControllerProvider.notifier).focus(photo.id);
    await showThumbnailContextMenu(
      context: context,
      ref: ref,
      photo: photo,
      globalPosition: position,
      onTransfer: widget.onTransfer,
      onSendTo: widget.onSendTo,
      onEditMetadata: widget.onEditMetadata,
      onRename: widget.onRename,
      onApplyTemplate: widget.onApplyTemplate,
      onGeocode: widget.onGeocode,
      onExport: widget.onExport,
      onContactSheet: (ref.read(contactSheetConfiguredProvider).value ?? false)
          ? widget.onContactSheet
          : null,
    );
  }

  void _prefetchNeighbours(WidgetRef ref, List<Photo> photos, int index) {
    final cache = ref.read(previewCacheProvider);
    for (final i in [index - 1, index + 1]) {
      if (i >= 0 && i < photos.length) {
        cache
            .get(
              photos[i].path,
              PreviewTier.loupe,
              priority: JobPriority.prefetch,
            )
            .ignore();
      }
    }
  }
}

/// Docked bottom toolbar: an interactive cull row (stars / pick-reject /
/// colours), the zoom controls, and the filename + `i / n` position. Solid
/// surface so it never overlaps the photo (Lightroom-style chrome).
class _LoupeToolbar extends StatelessWidget {
  const _LoupeToolbar({
    required this.photo,
    required this.position,
    required this.total,
    required this.scale,
    required this.minScale,
    required this.maxScale,
    required this.hundredScale,
    required this.inspectorOpen,
    required this.onToggleInspector,
    required this.filmstripOpen,
    required this.onToggleFilmstrip,
    required this.histogramOpen,
    required this.onToggleHistogram,
    required this.clippingOpen,
    required this.onToggleClipping,
    required this.peakingOpen,
    required this.onTogglePeaking,
    required this.onZoom,
    required this.onFit,
    required this.onHundred,
    required this.onFifty,
    required this.onTwoHundred,
    required this.onRating,
    required this.onFlag,
    required this.onColor,
    required this.onKeywords,
    required this.onRotateLeft,
    required this.onRotateRight,
    required this.onEditMetadata,
  });

  final Photo photo;
  final int position;
  final int total;
  final double scale;
  final double minScale;
  final double maxScale;
  final double? hundredScale;

  /// Whether the metadata inspector panel is open.
  final bool inspectorOpen;

  /// Toggles the metadata inspector panel.
  final VoidCallback onToggleInspector;

  /// Whether the bottom thumbnail filmstrip is shown.
  final bool filmstripOpen;

  /// Toggles the bottom thumbnail filmstrip.
  final VoidCallback onToggleFilmstrip;

  /// Whether the RGB histogram panel is shown.
  final bool histogramOpen;

  /// Toggles the histogram panel.
  final VoidCallback onToggleHistogram;

  /// Whether blown-highlight/crushed-shadow tinting is shown over the photo.
  final bool clippingOpen;

  /// Toggles the clipping-warning overlay.
  final VoidCallback onToggleClipping;

  /// Whether the focus-peaking edge overlay is shown over the photo.
  final bool peakingOpen;

  /// Toggles the focus-peaking overlay.
  final VoidCallback onTogglePeaking;

  final ValueChanged<double> onZoom;
  final VoidCallback onFit;
  final VoidCallback onHundred;

  /// The 50% preset (half of true 1:1).
  final VoidCallback onFifty;

  /// The 200% preset (twice true 1:1).
  final VoidCallback onTwoHundred;
  final ValueChanged<int> onRating;
  final ValueChanged<PickFlag> onFlag;
  final ValueChanged<ColorLabel> onColor;
  final VoidCallback onKeywords;
  final VoidCallback onRotateLeft;
  final VoidCallback onRotateRight;
  final VoidCallback onEditMetadata;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      // One level: zoom on the left, the photo's name + cull controls centred,
      // the position on the right.
      child: Row(
        children: [
          _ZoomControls(
            scale: scale,
            minScale: minScale,
            maxScale: maxScale,
            hundredScale: hundredScale,
            onZoom: onZoom,
            onFit: onFit,
            onHundred: onHundred,
            onFifty: onFifty,
            onTwoHundred: onTwoHundred,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FileNameLabel(
                        photo.path,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.palette.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    DarktableBadge(path: photo.path),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                CullToolbar(
                  photo: photo,
                  onRating: onRating,
                  onFlag: onFlag,
                  onColor: onColor,
                  onKeywords: onKeywords,
                  onRotateLeft: onRotateLeft,
                  onRotateRight: onRotateRight,
                  onEditMetadata: onEditMetadata,
                ),
              ],
            ),
          ),
          _AnalysisMenuButton(
            histogramOpen: histogramOpen,
            onToggleHistogram: onToggleHistogram,
            clippingOpen: clippingOpen,
            onToggleClipping: onToggleClipping,
            peakingOpen: peakingOpen,
            onTogglePeaking: onTogglePeaking,
          ),
          IconButton(
            onPressed: onToggleFilmstrip,
            tooltip: filmstripOpen
                ? context.l10n.loupeHideFilmstrip
                : context.l10n.loupeShowFilmstrip,
            icon: Icon(
              Icons.view_carousel_outlined,
              size: 18,
              color: filmstripOpen
                  ? context.palette.accent
                  : context.palette.textSecondary,
            ),
          ),
          IconButton(
            onPressed: onToggleInspector,
            tooltip: inspectorOpen
                ? context.l10n.topBarHideInfoTooltip
                : context.l10n.topBarShowInfoTooltip,
            icon: Icon(
              Icons.info_outline,
              size: 18,
              color: inspectorOpen
                  ? context.palette.accent
                  : context.palette.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$position / $total',
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 13,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Which analysis overlay a [_AnalysisMenuButton] menu item toggles.
enum _AnalysisToggle { histogram, clipping, peaking }

/// A single overflow menu for the loupe's DSP overlays (RGB histogram,
/// clipping warnings, focus peaking) — grouping them behind one icon keeps
/// the toolbar from growing a new button per analysis tool (three separate
/// `IconButton`s overflowed the row); the trigger accents when any is on, and
/// each item shows its own checkmark.
class _AnalysisMenuButton extends StatelessWidget {
  const _AnalysisMenuButton({
    required this.histogramOpen,
    required this.onToggleHistogram,
    required this.clippingOpen,
    required this.onToggleClipping,
    required this.peakingOpen,
    required this.onTogglePeaking,
  });

  final bool histogramOpen;
  final VoidCallback onToggleHistogram;
  final bool clippingOpen;
  final VoidCallback onToggleClipping;
  final bool peakingOpen;
  final VoidCallback onTogglePeaking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final anyOpen = histogramOpen || clippingOpen || peakingOpen;
    return PopupMenuButton<_AnalysisToggle>(
      tooltip: l10n.loupeAnalysisOverlaysTooltip,
      popUpAnimationStyle: kMenuAnimationStyle,
      icon: Icon(
        Icons.insights_rounded,
        size: 18,
        color: anyOpen ? context.palette.accent : context.palette.textSecondary,
      ),
      onSelected: (value) {
        switch (value) {
          case _AnalysisToggle.histogram:
            onToggleHistogram();
          case _AnalysisToggle.clipping:
            onToggleClipping();
          case _AnalysisToggle.peaking:
            onTogglePeaking();
        }
      },
      itemBuilder: (context) => [
        CheckedPopupMenuItem(
          value: _AnalysisToggle.histogram,
          checked: histogramOpen,
          child: Text(context.l10n.loupeOverlayHistogram),
        ),
        CheckedPopupMenuItem(
          value: _AnalysisToggle.clipping,
          checked: clippingOpen,
          child: Text(context.l10n.loupeOverlayClipping),
        ),
        CheckedPopupMenuItem(
          value: _AnalysisToggle.peaking,
          checked: peakingOpen,
          child: Text(context.l10n.loupeOverlayFocusPeaking),
        ),
      ],
    );
  }
}

/// Fit / 50% / 100% / 200% presets, a zoom slider, and the current percentage.
class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.scale,
    required this.minScale,
    required this.maxScale,
    required this.hundredScale,
    required this.onZoom,
    required this.onFit,
    required this.onHundred,
    required this.onFifty,
    required this.onTwoHundred,
  });

  final double scale;
  final double minScale;
  final double maxScale;
  final double? hundredScale;
  final ValueChanged<double> onZoom;
  final VoidCallback onFit;
  final VoidCallback onHundred;

  /// The 50% preset (half of true 1:1).
  final VoidCallback onFifty;

  /// The 200% preset (twice true 1:1).
  final VoidCallback onTwoHundred;

  @override
  Widget build(BuildContext context) {
    final atFit = (scale - 1).abs() < 0.01;
    final hundred = hundredScale;
    // Percentage relative to 1:1 (100%). Falls back to Fit-relative if the
    // native size isn't known yet.
    final percent = hundred != null
        ? (scale / hundred * 100).round()
        : (scale * 100).round();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PresetButton(
          label: context.l10n.loupeZoomFit,
          active: atFit,
          onTap: onFit,
        ),
        const SizedBox(width: AppSpacing.xs),
        // Narrower since the 50% / 200% presets joined (GitHub #24), so the
        // toolbar still fits a 1280-px window; the presets and keys cover the
        // usual stops, the slider is for the in-betweens.
        SizedBox(
          width: 60,
          child: Slider(
            value: scale.clamp(minScale, maxScale),
            min: minScale,
            max: maxScale,
            onChanged: onZoom,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        for (final (label, factor, onTap) in [
          ('50%', 0.5, onFifty),
          ('100%', 1.0, onHundred),
          ('200%', 2.0, onTwoHundred),
        ]) ...[
          if (factor != 0.5) const SizedBox(width: AppSpacing.xs),
          _PresetButton(
            label: label,
            active: hundred != null && (scale - hundred * factor).abs() < 0.01,
            onTap: hundred == null ? null : onTap,
          ),
        ],
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 40,
          child: Text(
            '$percent%',
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 12,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// A zoom preset rendered as a clear chip button: filled when active, outlined
/// (so it still reads as tappable) otherwise, muted when disabled.
class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final border = active ? context.palette.accent : context.palette.border;
    final fg = !enabled
        ? context.palette.textSecondary
        : active
        ? Colors.white
        : context.palette.textPrimary;

    return Material(
      color: active ? context.palette.accentFill : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          // Tighter than `sm` so Fit + the three 1:1 steps still fit beside
          // the cull controls in a 1280-px window.
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A one-shot loupe mark confirmation — exactly one of rating/flag/colour is
/// set, describing the mark that was just applied.
class _MarkFlash {
  const _MarkFlash.rating(int this.rating) : flag = null, color = null;
  const _MarkFlash.flag(PickFlag this.flag) : rating = null, color = null;
  const _MarkFlash.color(ColorLabel this.color) : rating = null, flag = null;

  /// New star rating (0 = cleared), or null when this isn't a rating flash.
  final int? rating;

  /// New pick/reject flag, or null when this isn't a flag flash.
  final PickFlag? flag;

  /// New colour label, or null when this isn't a colour flash.
  final ColorLabel? color;
}

/// The centred HUD content for a [_MarkFlash]: big stars, a pick/reject chip,
/// or a colour swatch, in a translucent rounded pill.
class _MarkFlashContent extends StatelessWidget {
  const _MarkFlashContent({required this.flash});

  final _MarkFlash flash;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.photoScrim,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        child: _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = context.l10n;
    final rating = flash.rating;
    if (rating != null) {
      if (rating == 0) return _FlashLabel(l10n.loupeFlashNoRating);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rating; i++)
            const Icon(
              Icons.star_rounded,
              color: AppColors.ratingGold,
              size: 44,
            ),
        ],
      );
    }
    final flag = flash.flag;
    if (flag != null) {
      return switch (flag) {
        PickFlag.pick => _FlashLabel(
          l10n.cullToolbarPick,
          icon: Icons.check_circle_rounded,
          color: AppColors.labelGreen,
        ),
        PickFlag.reject => _FlashLabel(
          l10n.loupeFlashRejected,
          icon: Icons.cancel_rounded,
          color: AppColors.labelRed,
        ),
        PickFlag.none => _FlashLabel(l10n.loupeFlashFlagCleared),
      };
    }
    final color = flash.color!;
    if (color == ColorLabel.none) {
      return _FlashLabel(l10n.loupeFlashColorCleared);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: color.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.sm),
        _FlashLabel(color.localizedName(l10n)),
      ],
    );
  }
}

/// A big label (optional leading icon) for the mark-confirmation HUD.
class _FlashLabel extends StatelessWidget {
  const _FlashLabel(this.text, {this.icon, this.color});

  final String text;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Colors.white;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, color: tint, size: 32),
          const SizedBox(width: AppSpacing.sm),
        ],
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Paints the read-only Lightroom/Camera-Raw crop over the loupe image: dims'
/// the cropped-away border and outlines the kept rectangle. Lives inside the
/// image's RotatedBox, so it inherits the same zoom/pan/rotation transform.
class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({required this.crop, required this.imageAspect});

  final CropRect crop;

  /// The image's native pixel size, used to place the letterboxed image rect
  /// within the (contain-fitted) canvas. Null while it is still resolving.
  final Size? imageAspect;

  @override
  void paint(Canvas canvas, Size size) {
    final aspect = imageAspect;
    if (aspect == null || aspect.width <= 0 || aspect.height <= 0) return;
    final image = _letterboxedImageRect(size, aspect);

    // The kept rectangle's four corners, rotated about its centre by the
    // straighten angle — Camera Raw stores the crop axis-aligned in the
    // *straightened* frame, so on the original image it appears tilted. Falls
    // out to an axis-aligned box when the angle is 0 (see [CropRect.corners]).
    final pts = crop.corners(
      offX: image.left,
      offY: image.top,
      w: image.width,
      h: image.height,
    );
    final keep = Path()..moveTo(pts.first.$1, pts.first.$2);
    for (final (x, y) in pts.skip(1)) {
      keep.lineTo(x, y);
    }
    keep.close();

    // Dim everything outside the kept crop (even-odd = image minus keep).
    final mask = Path()
      ..addRect(image)
      ..addPath(keep, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas
      ..drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.45))
      ..drawPath(
        keep,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: 0.9),
      );
  }

  @override
  bool shouldRepaint(_CropOverlayPainter oldDelegate) =>
      oldDelegate.crop != crop || oldDelegate.imageAspect != imageAspect;
}

/// The rect [image] occupies inside a [canvas] area under `BoxFit.contain` —
/// shared by every overlay painted over the loupe photo (crop outline,
/// clipping/peaking analysis) so they all line up with the displayed image.
Rect _letterboxedImageRect(Size canvas, Size image) {
  final scale = math.min(
    canvas.width / image.width,
    canvas.height / image.height,
  );
  final dispW = image.width * scale;
  final dispH = image.height * scale;
  final offX = (canvas.width - dispW) / 2;
  final offY = (canvas.height - dispH) / 2;
  return Rect.fromLTWH(offX, offY, dispW, dispH);
}

/// Paints a decoded analysis overlay (clipping-warning or focus-peaking RGBA
/// image) over the loupe photo, aligned to the same `BoxFit.contain` rect as
/// the base image. Lives inside the same `RotatedBox`, so it inherits zoom,
/// pan and rotation.
class _AnalysisOverlayPainter extends CustomPainter {
  const _AnalysisOverlayPainter({
    required this.image,
    required this.imageAspect,
  });

  /// The overlay to paint — same pixel dimensions as [imageAspect].
  final ui.Image image;

  /// The base image's native pixel size, once resolved.
  final Size? imageAspect;

  @override
  void paint(Canvas canvas, Size size) {
    final aspect = imageAspect;
    if (aspect == null || aspect.width <= 0 || aspect.height <= 0) return;
    final dest = _letterboxedImageRect(size, aspect);
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(
      image,
      src,
      dest,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_AnalysisOverlayPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.imageAspect != imageAspect;
}

/// A small floating panel drawing the RGB histogram as three overlaid channel
/// curves (sqrt-scaled so a strong single peak doesn't flatten the rest).
/// Fixed over the image (not part of the zoom/pan transform) since it
/// describes the whole photo's tonal distribution, not the current viewport.
class _HistogramPanel extends StatelessWidget {
  const _HistogramPanel({required this.histogram, this.docked = false});

  final RgbHistogram histogram;

  /// Drawn at the top of the inspector rather than over the photo: no
  /// translucent backing, and as wide as the inspector's content column.
  final bool docked;

  @override
  Widget build(BuildContext context) {
    if (docked) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: ColoredBox(
          color: const Color(0xFF1A1A1D),
          child: SizedBox(
            height: 84,
            child: CustomPaint(
              painter: _HistogramPainter(histogram: histogram),
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.photoScrim,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: SizedBox(
          width: 192,
          height: 84,
          child: CustomPaint(painter: _HistogramPainter(histogram: histogram)),
        ),
      ),
    );
  }
}

/// Draws the three channel curves for [_HistogramPanel].
class _HistogramPainter extends CustomPainter {
  const _HistogramPainter({required this.histogram});

  final RgbHistogram histogram;

  @override
  void paint(Canvas canvas, Size size) {
    final maxCount = histogram.maxCount;
    if (maxCount == 0) return;
    final maxSqrt = math.sqrt(maxCount.toDouble());

    void drawChannel(List<int> bins, Color color) {
      final path = Path();
      for (var i = 0; i < bins.length; i++) {
        final x = size.width * i / (bins.length - 1);
        final h = size.height * (math.sqrt(bins[i].toDouble()) / maxSqrt);
        final y = size.height - h;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    drawChannel(histogram.red, Colors.redAccent);
    drawChannel(histogram.green, Colors.greenAccent);
    drawChannel(histogram.blue, Colors.lightBlueAccent);
  }

  @override
  bool shouldRepaint(_HistogramPainter oldDelegate) =>
      oldDelegate.histogram != histogram;
}

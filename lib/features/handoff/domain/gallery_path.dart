import 'package:cullimingo/core/text/latin_text.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';

/// How one level of a wanted gallery path resolves against the server tree.
sealed class GalleryPathStep {
  const GalleryPathStep(this.name);

  /// The wanted name at this level (trimmed).
  final String name;
}

/// The level already exists — exactly one gallery under the parent matches.
class ExistingStep extends GalleryPathStep {
  /// Creates an existing step for [gallery].
  const ExistingStep(super.name, this.gallery);

  /// The matching server gallery.
  final CsGallery gallery;
}

/// The level is missing and will be created (as is every level below it).
class MissingStep extends GalleryPathStep {
  /// Creates a missing step.
  const MissingStep(super.name);
}

/// More than one gallery under the parent matches — never guess, the user has
/// to pick (or rename on the server).
class AmbiguousStep extends GalleryPathStep {
  /// Creates an ambiguous step over [matches].
  const AmbiguousStep(super.name, this.matches);

  /// Every gallery that matched.
  final List<CsGallery> matches;
}

/// Normalises a gallery name for comparison: trimmed, inner whitespace
/// collapsed, case-folded — so "PerfectHome " and "perfecthome" are the same
/// client and no duplicate folder gets created.
/// A name taken from a macOS folder (decomposed umlauts) matches too.
String normalizeGalleryName(String name) =>
    composeLatin(name).trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Resolves [segments] (root → leaf, each one gallery name — a name may itself
/// contain "/") against [roots]: the top-level galleries when [parentId] is
/// null, else the children of [parentId]. Matching is per level and only among
/// that level's siblings. Once a level is missing, every deeper level is
/// missing too; resolution stops at the first ambiguous level (deeper levels
/// can't be known), so the result may be shorter than [segments].
List<GalleryPathStep> resolveGalleryPath(
  List<CsGallery> roots,
  List<String> segments, {
  String? parentId,
}) {
  var level = parentId == null ? roots : _childrenOf(roots, parentId);
  final steps = <GalleryPathStep>[];
  var missing = level == null;
  for (final raw in segments) {
    final name = raw.trim();
    if (missing) {
      steps.add(MissingStep(name));
      continue;
    }
    final wanted = normalizeGalleryName(name);
    final matches = [
      for (final g in level!)
        if (normalizeGalleryName(g.name) == wanted) g,
    ];
    if (matches.isEmpty) {
      steps.add(MissingStep(name));
      missing = true;
    } else if (matches.length > 1) {
      steps.add(AmbiguousStep(name, matches));
      return steps;
    } else {
      steps.add(ExistingStep(name, matches.single));
      level = matches.single.children;
    }
  }
  return steps;
}

List<CsGallery>? _childrenOf(List<CsGallery> roots, String id) {
  for (final g in roots) {
    if (g.id == id) return g.children;
    final found = _childrenOf(g.children, id);
    if (found != null) return found;
  }
  return null;
}

/// Finds the gallery with [id] anywhere in [roots], or null.
CsGallery? findGallery(List<CsGallery> roots, String id) {
  for (final g in roots) {
    if (g.id == id) return g;
    final found = findGallery(g.children, id);
    if (found != null) return found;
  }
  return null;
}

/// The names from the top level down to (and including) [id], or null when
/// [id] isn't in [roots] — for showing a gallery's full path.
List<String>? galleryPathNames(List<CsGallery> roots, String id) {
  for (final g in roots) {
    if (g.id == id) return [g.name];
    final below = galleryPathNames(g.children, id);
    if (below != null) return [g.name, ...below];
  }
  return null;
}

/// The ids of [id]'s ancestors, top level first (not [id] itself), or null
/// when [id] isn't in [roots] — to expand the tree down to a preselection.
List<String>? galleryAncestorIds(List<CsGallery> roots, String id) {
  for (final g in roots) {
    if (g.id == id) return [];
    final below = galleryAncestorIds(g.children, id);
    if (below != null) return [g.id, ...below];
  }
  return null;
}

/// ContactSheet's gallery mode for client selection (shown as "Review").
const String csModeReview = 'collaboration';

/// A "new shoot" layout: `[parent /] [year /] shoot [/ upload sub-gallery]`
/// plus optional sibling sub-galleries under the shoot. Pure data — the dialog
/// fills it, the job runner creates what is missing before rendering.
class GalleryJobPlan {
  /// Creates a plan.
  const GalleryJobPlan({
    required this.jobName,
    this.parentId,
    this.year,
    this.uploadInto,
    this.siblings = const [],
    this.reviewMode = true,
  });

  /// The existing gallery the shoot lives under (e.g. a client), or null for
  /// the top level.
  final String? parentId;

  /// The year level, e.g. "2026" (created when missing), or null for none.
  final String? year;

  /// The shoot level, e.g. "Smith Wedding" (created when missing).
  final String jobName;

  /// The sub-gallery under the shoot the photos are uploaded into, e.g.
  /// "Proofs", or null to upload straight into the shoot gallery.
  final String? uploadInto;

  /// Further sub-galleries created alongside under the shoot (empty, mode
  /// inherited), e.g. "Final".
  final List<String> siblings;

  /// Create the upload gallery in ContactSheet's Review mode (clients pick),
  /// rather than inheriting the parent's mode.
  final bool reviewMode;

  /// The levels from [parentId] down to the shoot.
  List<String> get shootPath => [?year, jobName];

  /// The sub-galleries under the shoot, upload target first.
  List<String> get subGalleries => [?uploadInto, ...siblings];
}

/// The year to suggest for a job: the most common capture year of
/// [capturedAt] (a December shoot edited in January stays in its year), or
/// [now]'s year when there is nothing to go on.
int suggestJobYear(Iterable<DateTime?> capturedAt, DateTime now) {
  final counts = <int, int>{};
  for (final d in capturedAt) {
    if (d != null) counts[d.year] = (counts[d.year] ?? 0) + 1;
  }
  if (counts.isEmpty) return now.year;
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// A job name suggested from a shoot folder's name: separators to spaces,
/// a leading date (2026-12-21, 20261221, 2026_12_21) dropped — "2026-12-21
/// Musterstrasse_12" → "Musterstrasse 12".
String suggestJobName(String folderName) {
  var name = folderName.replaceAll(RegExp('[_]+'), ' ').trim();
  name = name.replaceFirst(
    RegExp(r'^\d{4}[-. ]?\d{2}[-. ]?\d{2}\s*[-–]?\s*'),
    '',
  );
  return name.replaceAll(RegExp(r'\s+'), ' ').trim();
}

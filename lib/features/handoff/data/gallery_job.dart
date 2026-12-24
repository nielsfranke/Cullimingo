import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';

/// Makes sure [plan]'s galleries exist under its parent — year, shoot, the
/// upload sub-gallery (Review mode when created and asked for) and its
/// siblings — creating only the missing levels, and returns the upload target.
/// Works on a fresh listing so galleries made meanwhile (browser, Capture One
/// plugin) are reused, not duplicated. Throws [ContactSheetException] before
/// creating anything when the parent is gone or a level is ambiguous.
Future<CsGallery> ensureJobGalleries(
  ContactSheetClient client,
  GalleryJobPlan plan,
) async {
  final tree = await client.listGalleries();
  final parentId = plan.parentId;
  if (parentId != null && findGallery(tree, parentId) == null) {
    throw const ContactSheetException(
      'The parent gallery no longer exists on ContactSheet',
      detail: ContactSheetParentGone(),
    );
  }

  // Check every level first, so an ambiguous one fails before anything is
  // created (no half-built folders on the server).
  final shootSteps = resolveGalleryPath(
    tree,
    plan.shootPath,
    parentId: parentId,
  );
  _throwIfAmbiguous(shootSteps);
  final shootGallery =
      shootSteps.length == plan.shootPath.length &&
          shootSteps.last is ExistingStep
      ? (shootSteps.last as ExistingStep).gallery
      : null;
  final existingSubs = <String, CsGallery>{};
  if (shootGallery != null) {
    for (final name in plan.subGalleries) {
      final step = resolveGalleryPath(tree, [
        name,
      ], parentId: shootGallery.id).single;
      _throwIfAmbiguous([step]);
      if (step is ExistingStep) existingSubs[name] = step.gallery;
    }
  }
  final uploadsIntoShoot = plan.uploadInto == null;
  String? modeFor({required bool isTarget}) =>
      isTarget && plan.reviewMode ? csModeReview : null;

  // Year + shoot.
  var currentId = parentId;
  CsGallery? current;
  for (var i = 0; i < shootSteps.length; i++) {
    final step = shootSteps[i];
    final isShoot = i == shootSteps.length - 1;
    current = switch (step) {
      ExistingStep(:final gallery) => gallery,
      _ => await client.createGallery(
        name: step.name,
        parentId: currentId,
        mode: modeFor(isTarget: isShoot && uploadsIntoShoot),
      ),
    };
    currentId = current.id;
  }
  final shoot = current!;

  // Sub-galleries: the upload target first, then the siblings.
  var target = shoot;
  for (final name in plan.subGalleries) {
    final isTarget = !uploadsIntoShoot && name == plan.uploadInto;
    final gallery =
        existingSubs[name] ??
        await client.createGallery(
          name: name.trim(),
          parentId: shoot.id,
          mode: modeFor(isTarget: isTarget),
        );
    if (isTarget) target = gallery;
  }
  return target;
}

void _throwIfAmbiguous(List<GalleryPathStep> steps) {
  for (final step in steps) {
    if (step is AmbiguousStep) {
      throw ContactSheetException(
        '${step.matches.length} galleries are named “${step.name}” at the '
        'same level — rename one on ContactSheet or pick the gallery by hand',
        detail: ContactSheetAmbiguousName(
          count: step.matches.length,
          name: step.name,
        ),
      );
    }
  }
}

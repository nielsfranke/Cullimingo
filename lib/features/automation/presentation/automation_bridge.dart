import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What an automation client asks the user to approve, shown in the app.
class ApprovalRequest {
  /// Creates a request.
  const ApprovalRequest({
    required this.title,
    required this.lines,
    required this.confirmLabel,
  });

  /// Dialog title, e.g. "Upload to ContactSheet?".
  final String title;

  /// What will happen: source, count, destination.
  final List<String> lines;

  /// The confirm button, e.g. "Upload 24".
  final String confirmLabel;
}

/// The few page-owned operations automation needs. The cull page registers
/// them while it is mounted (open folder and refresh still live in its
/// workspace mixin, and only it can show a dialog); everything else the tools
/// reach through providers directly.
class AutomationBridge {
  /// Opens `dir` as a tab (or switches to it) and completes once its scan,
  /// EXIF read and sidecar sync are done.
  Future<void> Function(String dir)? openFolder;

  /// Re-scans the active folder and re-reads its sidecars; returns the same
  /// summary the notice bar shows.
  Future<String> Function()? refresh;

  /// Asks the user in the app; false when declined or not answered in time.
  Future<bool> Function(ApprovalRequest request)? approve;

  /// Brings the first of these photo ids into view in the grid.
  void Function(Set<int> ids)? reveal;
}

/// The single [AutomationBridge] (kept alive with the app).
final automationBridgeProvider = Provider<AutomationBridge>(
  (ref) => AutomationBridge(),
  name: 'automationBridge',
);

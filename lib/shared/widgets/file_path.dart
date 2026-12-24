import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/rel_path.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// A compact filename with its full path on hover. Leave clicks to the photo.
class FileNameLabel extends StatelessWidget {
  /// Creates a single-line filename for the grid, loupe or compare view.
  const FileNameLabel(
    this.path, {
    required this.style,
    this.textAlign,
    super.key,
  });

  /// Full path to the file.
  final String path;

  /// Caption style for this view.
  final TextStyle style;

  /// Alignment within the caption.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: nativePath(path),
    child: Text(
      p.basename(path),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: style,
    ),
  );
}

/// Copies the full path in the same form shown in the inspector.
Future<void> copyFilePath(String path) =>
    Clipboard.setData(ClipboardData(text: nativePath(path)));

/// Show the path even with tooltips disabled. A button instead of a selectable
/// text field lets the grid keep handling culling keys.
class CopyableFilePath extends StatefulWidget {
  /// Creates a wrapping path with a copy button.
  const CopyableFilePath(this.path, {super.key});

  /// Full path to display and copy.
  final String path;

  @override
  State<CopyableFilePath> createState() => _CopyableFilePathState();
}

class _CopyableFilePathState extends State<CopyableFilePath> {
  String? _copied;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    final path = widget.path;
    await copyFilePath(path);
    if (!mounted || widget.path != path) return;
    setState(() => _copied = path);
    _reset?.cancel();
    _reset = Timer(
      const Duration(seconds: 2),
      () => setState(() => _copied = null),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          nativePath(widget.path),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
      IconButton(
        tooltip: context.l10n.copyFilePathTooltip,
        visualDensity: VisualDensity.compact,
        iconSize: 16,
        icon: Icon(_copied == widget.path ? Icons.check : Icons.copy_outlined),
        onPressed: () => unawaited(_copy()),
      ),
    ],
  );
}

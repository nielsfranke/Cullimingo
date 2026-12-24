import 'dart:io';

import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Opens a library folder alongside the last manual selection. A disconnected
/// share must not hold the picker up, and cancelling leaves the choice intact.
Future<String?> pickLibraryFolder({
  Future<String?> Function({String? initialDirectory}) choose =
      getDirectoryPath,
}) async {
  final settings = await AppSettings.load();
  final parent = settings.openFolderParent;
  String? start;
  if (parent != null && p.isAbsolute(parent)) {
    try {
      // A stalled network stat cannot block the UI or the timeout.
      // ignore: avoid_slow_async_io
      final available = await Directory(parent).exists().timeout(
        const Duration(milliseconds: 500),
        onTimeout: () => false,
      );
      if (available) start = parent;
    } on FileSystemException {
      // Let the platform choose its default directory.
    }
  }
  final path = await choose(initialDirectory: start);
  if (path == null || path.isEmpty) return null;
  await settings.setOpenFolderParent(p.dirname(p.normalize(path)));
  return path;
}

const MethodChannel _channel = MethodChannel('cullimingo/dialogs');

/// Picks a directory. On macOS this uses a native `NSOpenPanel` that allows
/// **creating new folders** and opens at [initialDirectory] (file_selector's
/// directory picker disables folder creation). Falls back to file_selector on
/// other platforms or if the native call isn't available.
Future<String?> pickDirectory({String? initialDirectory}) async {
  if (Platform.isMacOS) {
    try {
      return await _channel.invokeMethod<String>('pickDirectory', {
        'initialDirectory': initialDirectory,
      });
    } on Object {
      // Fall through to the plugin implementation.
    }
  }
  return getDirectoryPath(initialDirectory: initialDirectory);
}

/// Restricts the macOS app picker to application bundles.
const XTypeGroup macApplicationTypeGroup = XTypeGroup(
  label: 'Applications',
  uniformTypeIdentifiers: ['com.apple.application-bundle'],
);

/// Picks an application to hand photos to ("Send to" editors). On macOS an app
/// is an `.app` bundle. It is a directory on disk, but `NSOpenPanel` treats
/// bundles as packages, i.e. as *files*. A folder-only panel greys every app
/// out (#29), so this uses a file panel filtered to application bundles,
/// opened at `/Applications`. On Windows the panel is filtered to `.exe` and
/// opens in Program Files (Store apps can't be picked there — see
/// `windowsAppAliases`); on Linux an app is a plain executable, picked as a
/// file.
Future<String?> pickApplication({
  String applicationsLabel = 'Applications',
  String programsLabel = 'Programs',
  String confirmButtonText = 'Add',
}) async {
  final file = Platform.isMacOS
      ? await openFile(
          acceptedTypeGroups: [
            XTypeGroup(
              label: applicationsLabel,
              uniformTypeIdentifiers: const ['com.apple.application-bundle'],
            ),
          ],
          initialDirectory: '/Applications',
          confirmButtonText: confirmButtonText,
        )
      : Platform.isWindows
      ? await openFile(
          acceptedTypeGroups: [
            XTypeGroup(label: programsLabel, extensions: const ['exe']),
          ],
          initialDirectory: Platform.environment['ProgramFiles'],
          confirmButtonText: confirmButtonText,
        )
      : await openFile();
  return file?.path;
}

/// The Store apps that can be launched with files, as their app execution
/// aliases (`%LOCALAPPDATA%\Microsoft\WindowsApps\mspaint.exe`, …), sorted by
/// name. Windows' file dialog refuses these alias files ("The file cannot be
/// accessed by the system"), yet starting one with the photos as arguments
/// works like any `.exe` — so the settings offer them from this list instead.
/// Empty off Windows or without the folder. [dir] overrides it (tests).
List<String> windowsAppAliases({String? dir}) {
  final root =
      dir ??
      (Platform.isWindows && Platform.environment['LOCALAPPDATA'] != null
          ? '${Platform.environment['LOCALAPPDATA']}\\Microsoft\\WindowsApps'
          : null);
  if (root == null) return const [];
  try {
    return [
      for (final e in Directory(root).listSync(followLinks: false))
        if (e.path.toLowerCase().endsWith('.exe')) e.path,
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  } on FileSystemException {
    return const [];
  }
}

/// A readable name for a Store app alias: the app's name where it's known
/// (`mspaint.exe` → "Paint"), else the alias itself.
String windowsAppAliasLabel(String aliasPath) {
  final name = aliasPath.split(RegExp(r'[\\/]')).last;
  final stem = name.toLowerCase().endsWith('.exe')
      ? name.substring(0, name.length - 4)
      : name;
  return const {
        'mspaint': 'Paint',
        'wt': 'Windows Terminal',
        'notepad': 'Notepad',
        'mediaplayer': 'Media Player',
      }[stem.toLowerCase()] ??
      stem;
}

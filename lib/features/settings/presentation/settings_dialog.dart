import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/cache/memory_budget.dart';
import 'package:cullimingo/core/files/directory_picker.dart';
import 'package:cullimingo/core/files/host_command.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_language.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/core/settings/performance_preset.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/core/version/app_version.g.dart';
import 'package:cullimingo/features/automation/presentation/mcp_settings_section.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';
import 'package:cullimingo/features/delivery/presentation/delivery_server_dialog.dart';
import 'package:cullimingo/features/filter/domain/photo_sort.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/handoff/data/cs_credentials.dart';
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/features/handoff/presentation/editor_command_dialog.dart';
import 'package:cullimingo/features/handoff/presentation/send_to_providers.dart';
import 'package:cullimingo/features/metadata/domain/code_replacements.dart';
import 'package:cullimingo/features/metadata/domain/hot_codes.dart';
import 'package:cullimingo/features/metadata/domain/iptc_template.dart';
import 'package:cullimingo/features/metadata/domain/recent_field_values.dart';
import 'package:cullimingo/features/metadata/domain/template_snapshots.dart';
import 'package:cullimingo/features/metadata/presentation/apply_template.dart';
import 'package:cullimingo/features/metadata/presentation/code_table_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/hot_codes_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/iptc_template_dialog.dart';
import 'package:cullimingo/features/settings/presentation/diagnostics.dart';
import 'package:cullimingo/features/settings/presentation/performance_preset_selector.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:cullimingo/shared/widgets/escape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// The app's central **Settings** screen (`BUILD_PLAN.md` §8): one place for
/// the performance preset, the ContactSheet server credentials, and the
/// thumbnail cache — values that used to live in separate More-menu dialogs.
///
/// Returns the chosen [PerformancePreset] when the preset changed (the page
/// then prompts a restart, since it only applies at next launch), or null
/// otherwise. ContactSheet credentials are persisted on Apply; [onClearCache]
/// is run inline from the Cache section. Typed editor commands
/// ([editorCommands]) are left out on macOS, where `open -a` drops the
/// parameters of an app that is already running.
Future<PerformancePreset?> showSettingsDialog(
  BuildContext context, {
  required SecretStore secrets,
  required Future<void> Function() onClearCache,
  @visibleForTesting bool? editorCommands,
  @visibleForTesting bool? windows,
}) async {
  // Load settings BEFORE building the dialog and pass the values in. Loading
  // async inside the dialog (and setState-ing) races the user: a late load can
  // overwrite a toggle they just flipped (this dropped "reopen folders").
  final creds = await loadCsCredentials(secrets);
  final settings = await AppSettings.load();
  final preset =
      PerformancePreset.fromName(settings.performancePresetName) ??
      recommendedPreset(totalBytes: totalPhysicalMemoryBytes());
  if (!context.mounted) return null;
  return showDialog<PerformancePreset>(
    context: context,
    // A form the user fills in over time — don't let a stray outside click
    // silently discard it; require Cancel or Apply.
    barrierDismissible: false,
    builder: (_) => _SettingsDialog(
      onClearCache: onClearCache,
      editorCommands: editorCommands ?? !Platform.isMacOS,
      windows: windows ?? Platform.isWindows,
      initialPreset: preset,
      initialBaseUrl: creds.baseUrl,
      initialToken: creds.token,
      initialReopenLastFolders: settings.reopenLastFolders,
      initialSystemTitleBar: settings.systemTitleBar,
      initialCheckForUpdates: settings.checkForUpdatesEnabled,
      initialEditors: [
        for (final raw in settings.sendToEditors) ?ExternalEditor.fromJson(raw),
      ],
      initialServers: [
        for (final raw in settings.deliveryServers)
          ?DeliveryServer.fromJson(raw),
      ],
      initialSnapshots: loadTemplateSnapshots(settings),
      initialRecentValues: settings.recentIptcValues == null
          ? const RecentFieldValues()
          : RecentFieldValues.fromJson(settings.recentIptcValues!),
      initialApplyTemplateOnIngest: settings.applyTemplateOnIngest,
      initialCodes: settings.codeReplacements == null
          ? const CodeReplacements()
          : CodeReplacements.fromJson(settings.codeReplacements!),
      initialHotCodes: settings.hotCodes == null
          ? const HotCodes()
          : HotCodes.fromJson(settings.hotCodes!),
    ),
  );
}

class _SettingsDialog extends ConsumerStatefulWidget {
  const _SettingsDialog({
    required this.onClearCache,
    required this.editorCommands,
    required this.windows,
    required this.initialPreset,
    required this.initialBaseUrl,
    required this.initialToken,
    required this.initialReopenLastFolders,
    required this.initialSystemTitleBar,
    required this.initialCheckForUpdates,
    required this.initialEditors,
    required this.initialServers,
    required this.initialSnapshots,
    required this.initialRecentValues,
    required this.initialApplyTemplateOnIngest,
    required this.initialCodes,
    required this.initialHotCodes,
  });

  final Future<void> Function() onClearCache;
  final bool editorCommands;

  /// Whether the Windows rules for editors apply.
  final bool windows;
  final PerformancePreset initialPreset;
  final String initialBaseUrl;
  final String initialToken;
  final bool initialReopenLastFolders;
  final bool initialSystemTitleBar;
  final bool initialCheckForUpdates;
  final List<ExternalEditor> initialEditors;
  final List<DeliveryServer> initialServers;
  final TemplateSnapshots initialSnapshots;
  final RecentFieldValues initialRecentValues;
  final bool initialApplyTemplateOnIngest;
  final CodeReplacements initialCodes;
  final HotCodes initialHotCodes;

  @override
  ConsumerState<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<_SettingsDialog> {
  // Read once: RAM-dependent, and the preset applies at startup anyway.
  final int? _totalRam = totalPhysicalMemoryBytes();
  late final TextEditingController _baseUrl = TextEditingController(
    text: widget.initialBaseUrl,
  );
  late final TextEditingController _token = TextEditingController(
    text: widget.initialToken,
  );

  late final PerformancePreset _initialPreset = widget.initialPreset;
  late PerformancePreset _selectedPreset = widget.initialPreset;
  bool _cacheCleared = false;
  late bool _reopenLastFolders = widget.initialReopenLastFolders;
  late bool _checkForUpdates = widget.initialCheckForUpdates;
  late bool _showTooltips = ref.read(tooltipsEnabledProvider);
  late bool _autoAdvanceAfterMark = ref.read(autoAdvanceAfterMarkProvider);
  late bool _propagateMarksToStack = ref.read(propagateMarksToStackProvider);
  late bool _propagateMarksToPair = ref.read(propagateMarksToPairProvider);
  late bool _embedXmpInJpeg = ref.read(embedXmpInJpegProvider);
  late bool _darktableSidecars = ref.read(darktableSidecarsProvider);
  late bool _autoExpandBrackets = ref.read(autoExpandBracketsOnSelectProvider);
  late bool _markConfirmation = ref.read(markConfirmationEnabledProvider);
  late FilmstripPosition _filmstripPosition = ref.read(
    filmstripPositionSettingProvider,
  );
  late bool _systemTitleBar = widget.initialSystemTitleBar;
  late ThemeMode _themeMode = ref.read(themeModeSettingProvider);
  late PhotoBackground _photoBackground = ref.read(
    photoBackgroundSettingProvider,
  );
  late AppLanguage _language = ref.read(appLanguageSettingProvider);
  late PhotoSort _defaultSort = ref.read(defaultSortProvider);
  late bool _autoOpenImportOnCard = ref.read(
    autoOpenImportOnCardInsertProvider,
  );
  late List<ExternalEditor> _editors = [...widget.initialEditors];
  late List<DeliveryServer> _servers = [...widget.initialServers];

  /// Passwords typed in this dialog session (server id → password); flushed
  /// to the secret store on Apply, so Cancel discards them.
  final Map<String, String> _serverPasswords = {};

  /// Servers removed in this session — their secrets are deleted on Apply.
  final List<String> _removedServerIds = [];
  late TemplateSnapshots _snapshots = widget.initialSnapshots;
  late RecentFieldValues _recentValues = widget.initialRecentValues;
  late bool _applyTemplateOnIngest = widget.initialApplyTemplateOnIngest;
  late CodeReplacements _codes = widget.initialCodes;
  late HotCodes _hotCodes = widget.initialHotCodes;

  /// Which settings group the left nav-rail has selected.
  _SettingsTab _tab = _SettingsTab.general;

  @override
  void dispose() {
    _baseUrl.dispose();
    _token.dispose();
    super.dispose();
  }

  /// Every value Apply would save. The AI access section and the cache
  /// button act at once, so they don't count as unsaved.
  String _snapshot() => jsonEncode([
    _selectedPreset.name,
    _baseUrl.text,
    _token.text,
    _reopenLastFolders,
    _checkForUpdates,
    _showTooltips,
    _autoAdvanceAfterMark,
    _propagateMarksToStack,
    _propagateMarksToPair,
    _embedXmpInJpeg,
    _darktableSidecars,
    _autoExpandBrackets,
    _markConfirmation,
    _filmstripPosition.name,
    _themeMode.name,
    _systemTitleBar,
    _photoBackground.name,
    _language.name,
    _defaultSort.toJson(),
    _autoOpenImportOnCard,
    [for (final e in _editors) e.toJson()],
    [for (final s in _servers) s.toJson()],
    _serverPasswords,
    _removedServerIds,
    _snapshots.toJson(),
    _applyTemplateOnIngest,
    _codes.toJson(),
    _hotCodes.toJson(),
  ]);

  void _apply() {
    final preset = _selectedPreset;
    final changed = preset != _initialPreset;
    // Tooltips + auto-advance + mark confirmation apply live (and persist) via
    // their providers.
    ref.read(tooltipsEnabledProvider.notifier).set(_showTooltips);
    ref.read(autoAdvanceAfterMarkProvider.notifier).set(_autoAdvanceAfterMark);
    ref
        .read(propagateMarksToStackProvider.notifier)
        .set(_propagateMarksToStack);
    ref.read(propagateMarksToPairProvider.notifier).set(_propagateMarksToPair);
    ref.read(embedXmpInJpegProvider.notifier).set(_embedXmpInJpeg);
    ref.read(darktableSidecarsProvider.notifier).set(_darktableSidecars);
    ref
        .read(autoExpandBracketsOnSelectProvider.notifier)
        .set(_autoExpandBrackets);
    ref.read(markConfirmationEnabledProvider.notifier).set(_markConfirmation);
    ref.read(filmstripPositionSettingProvider.notifier).set(_filmstripPosition);
    ref.read(themeModeSettingProvider.notifier).set(_themeMode);
    ref.read(photoBackgroundSettingProvider.notifier).set(_photoBackground);
    ref.read(appLanguageSettingProvider.notifier).set(_language);
    ref.read(defaultSortProvider.notifier).set(_defaultSort);
    ref
        .read(autoOpenImportOnCardInsertProvider.notifier)
        .set(_autoOpenImportOnCard);
    // Persist in the background and pop immediately — the page only needs the
    // result, and a settings save shouldn't block closing the dialog. Capture
    // the field values first since the controllers are disposed on pop.
    // The dialog's own `ref` dies with it, so the "Send to" refresh goes
    // through the enclosing container.
    final container = ProviderScope.containerOf(context, listen: false);
    unawaited(
      _persist(
        baseUrl: _baseUrl.text.trim(),
        token: _token.text.trim(),
        preset: changed ? preset : null,
        reopenLastFolders: _reopenLastFolders,
        systemTitleBar: _systemTitleBar,
        checkForUpdates: _checkForUpdates,
        editors: [for (final e in _editors) e.toJson()],
        servers: [for (final s in _servers) s.toJson()],
        serverPasswords: {..._serverPasswords},
        removedServerIds: [..._removedServerIds],
        secrets: ref.read(secretStoreProvider),
        snapshots: _snapshots.toJson(),
        recentValues: _recentValues.toJson(),
        applyTemplateOnIngest: _applyTemplateOnIngest,
        codes: _codes.toJson(),
        hotCodes: _hotCodes.toJson(),
        // Refresh the "Send to" menu / ⌘E without a restart — only once the
        // new list is on disk: invalidating right away re-read the old file
        // (the editor showed up only after a restart).
        onEditorsSaved: () => container.invalidate(sendToEditorsProvider),
      ),
    );
    Navigator.of(context).pop(changed ? preset : null);
  }

  Future<void> _persist({
    required String baseUrl,
    required String token,
    required bool reopenLastFolders,
    required bool systemTitleBar,
    required bool checkForUpdates,
    required List<Map<String, dynamic>> editors,
    required List<Map<String, dynamic>> servers,
    required Map<String, String> serverPasswords,
    required List<String> removedServerIds,
    required SecretStore secrets,
    required Map<String, dynamic> snapshots,
    required Map<String, dynamic> recentValues,
    required bool applyTemplateOnIngest,
    required Map<String, dynamic> codes,
    required Map<String, dynamic> hotCodes,
    required void Function() onEditorsSaved,
    PerformancePreset? preset,
  }) async {
    // Runs fire-and-forget after the dialog already popped: one failing write
    // (e.g. a keychain error in saveCsCredentials) must neither skip the
    // remaining, independent writes nor vanish as an unhandled async error —
    // it used to silently drop everything after the throwing step, including
    // the performance preset the page was already showing a restart hint for.
    Future<void> guard(String what, Future<void> Function() write) async {
      try {
        await write();
      } on Object catch (e) {
        appTalker.warning('Settings save failed ($what): $e');
      }
    }

    final settings = await AppSettings.load();
    await guard(
      'system title bar',
      () => settings.setSystemTitleBar(enabled: systemTitleBar),
    );
    await guard(
      'ContactSheet credentials',
      () => saveCsCredentials(secrets, baseUrl: baseUrl, token: token),
    );
    await guard(
      'reopen last folders',
      () => settings.setReopenLastFolders(reopenLastFolders),
    );
    await guard(
      'update check',
      () => settings.setCheckForUpdatesEnabled(checkForUpdates),
    );
    await guard('send-to editors', () => settings.setSendToEditors(editors));
    onEditorsSaved();
    await guard(
      'delivery servers',
      () => settings.setDeliveryServers(servers),
    );
    for (final entry in serverPasswords.entries) {
      await guard(
        'server password',
        () => secrets.write(deliveryPasswordKey(entry.key), entry.value),
      );
    }
    for (final id in removedServerIds) {
      await guard(
        'server password removal',
        () => secrets.delete(deliveryPasswordKey(id)),
      );
    }
    await guard(
      'metadata templates',
      () => settings.setMetadataTemplates(snapshots),
    );
    await guard(
      'recent IPTC values',
      () => settings.setRecentIptcValues(recentValues),
    );
    await guard(
      'apply template on ingest',
      () => settings.setApplyTemplateOnIngest(applyTemplateOnIngest),
    );
    await guard('code replacements', () => settings.setCodeReplacements(codes));
    await guard('hot codes', () => settings.setHotCodes(hotCodes));
    if (preset != null) {
      await guard(
        'performance preset',
        () => settings.setPerformancePresetName(preset.name),
      );
    }
  }

  /// Picks an application and appends it as a "Send to" editor (label derived
  /// from the app/executable name; a duplicate path is ignored). The Windows
  /// panel lists only `.exe`, but takes any file name typed into it, so batch
  /// files are refused here as in the command dialog.
  Future<void> _addEditor() async {
    final l10n = context.l10n;
    final path = await pickApplication(
      applicationsLabel: l10n.filePickerApplications,
      programsLabel: l10n.filePickerPrograms,
      confirmButtonText: l10n.commonAdd,
    );
    if (path != null && widget.windows && isBatchFile(path)) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.editorCommandBatchFile),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
      return;
    }
    _appendEditor(path);
  }

  /// Windows: picks a Store app (Paint, Photos, …) by its execution alias,
  /// which the file dialog can't select.
  Future<void> _addStoreApp() async {
    final aliases = windowsAppAliases();
    final path = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.settingsAddStoreAppTitle),
        children: [
          if (aliases.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(context.l10n.settingsNoStoreAppsFound),
            ),
          for (final alias in aliases)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(alias),
              child: Text(windowsAppAliasLabel(alias)),
            ),
        ],
      ),
    );
    _appendEditor(
      path,
      label: path == null ? null : windowsAppAliasLabel(path),
    );
  }

  void _appendEditor(String? path, {String? label}) {
    if (path == null || !mounted) return;
    final editor = ExternalEditor(
      label: label ?? p.basenameWithoutExtension(path),
      path: path,
    );
    if (_editors.any(editor.sameCommand)) return;
    setState(() => _editors = [..._editors, editor]);
  }

  /// Adds an editor as a typed command, or changes [initial] in place (the
  /// first editor is the one the shortcut opens).
  Future<void> _enterEditorCommand([ExternalEditor? initial]) async {
    final editor = await showEditorCommandDialog(
      context,
      initial: initial,
      others: [
        for (final e in _editors)
          if (e != initial) e,
      ],
    );
    if (editor == null || !mounted) return;
    setState(
      () => _editors = initial == null
          ? [..._editors, editor]
          : [for (final e in _editors) e == initial ? editor : e],
    );
  }

  /// Opens the add-server dialog and appends the result.
  Future<void> _addServer() async {
    final edit = await showDeliveryServerDialog(context);
    if (edit == null || !mounted) return;
    setState(() {
      _servers = [..._servers, edit.server];
      _serverPasswords[edit.server.id] = edit.password;
    });
  }

  /// Opens the edit dialog for [server], pre-filled with its stored password.
  Future<void> _editServer(DeliveryServer server) async {
    final password =
        _serverPasswords[server.id] ??
        await ref
            .read(secretStoreProvider)
            .read(deliveryPasswordKey(server.id)) ??
        '';
    if (!mounted) return;
    final edit = await showDeliveryServerDialog(
      context,
      initial: server,
      initialPassword: password,
    );
    if (edit == null || !mounted) return;
    setState(() {
      _servers = [
        for (final s in _servers) s.id == server.id ? edit.server : s,
      ];
      _serverPasswords[server.id] = edit.password;
    });
  }

  /// Removes [server] (dialog-local until Apply, so Cancel is the undo; the
  /// stored password is deleted on Apply too).
  void _removeServer(DeliveryServer server) {
    setState(() {
      _servers = [
        for (final s in _servers)
          if (s.id != server.id) s,
      ];
      _serverPasswords.remove(server.id);
      _removedServerIds.add(server.id);
    });
  }

  Future<void> _clearCache() async {
    await widget.onClearCache();
    if (mounted) setState(() => _cacheCleared = true);
  }

  /// Number of active fields (+1 for keywords) the active snapshot stamps.
  int _templateFieldCount() {
    final template = _snapshots.active;
    return template.fields.length + (template.keywords == null ? 0 : 1);
  }

  /// Edits the active snapshot's template (creating a first snapshot when
  /// none exists yet).
  Future<void> _editTemplate() async {
    final name =
        _snapshots.activeSnapshot?.name ?? TemplateSnapshots.legacyName;
    final edited = await showTemplateEditor(
      context,
      initial: _snapshots.active,
      recent: _recentValues,
    );
    if (edited != null && mounted) {
      setState(() {
        _snapshots = _snapshots.upsert(name, edited);
        _recentValues = _recentValues.recordAll(edited.fields);
      });
    }
  }

  /// Prompts for a name, then sets up a new snapshot in the template editor.
  /// Cancelling either step adds nothing; an existing name is never
  /// overwritten from here.
  Future<void> _addSnapshot() async {
    final name = await promptForName(
      context,
      title: context.l10n.settingsNewTemplate,
    );
    if (name == null || name.isEmpty || !mounted) return;
    if (_snapshots.snapshots.any((s) => s.name == name)) return;
    final edited = await showTemplateEditor(
      context,
      initial: const IptcTemplate(),
      recent: _recentValues,
    );
    if (edited != null && mounted) {
      setState(() {
        _snapshots = _snapshots.upsert(name, edited);
        _recentValues = _recentValues.recordAll(edited.fields);
      });
    }
  }

  /// Renames the active snapshot (no-op on an empty or clashing name).
  Future<void> _renameSnapshot() async {
    final current = _snapshots.activeSnapshot;
    if (current == null) return;
    final name = await promptForName(
      context,
      title: context.l10n.settingsRenameTemplate,
      initial: current.name,
    );
    if (name == null || name.isEmpty || name == current.name || !mounted) {
      return;
    }
    if (_snapshots.snapshots.any((s) => s.name == name)) return;
    setState(() => _snapshots = _snapshots.rename(current.name, name));
  }

  /// Removes the active snapshot (dialog-local until Apply, so Cancel is the
  /// undo).
  void _deleteSnapshot() {
    final current = _snapshots.activeSnapshot;
    if (current == null) return;
    setState(() => _snapshots = _snapshots.remove(current.name));
  }

  Future<void> _editCodes() async {
    final edited = await showCodeTableEditor(context, initial: _codes);
    if (edited != null && mounted) setState(() => _codes = edited);
  }

  Future<void> _editHotCodes() async {
    final edited = await showHotCodesEditor(context, initial: _hotCodes);
    if (edited != null && mounted) setState(() => _hotCodes = edited);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EscapeCancelsForm(
      snapshot: _snapshot,
      child: AlertDialog(
        title: Text(l10n.settingsTitle),
        // A fixed-size body so the nav-rail and Apply/Cancel never jump as you
        // switch groups: a left nav-rail selects the group, the right pane
        // scrolls its sections when a tab outgrows the height.
        content: SizedBox(
          width: 620,
          height: 480,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 150, child: _navRail()),
              VerticalDivider(width: 1, color: context.palette.border),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(left: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _sectionFor(_tab),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(onPressed: _apply, child: Text(l10n.commonApply)),
        ],
      ),
    );
  }

  /// The left-hand list of settings groups.
  Widget _navRail() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final tab in _SettingsTab.values)
        _NavItem(
          tab: tab,
          selected: tab == _tab,
          onSelected: () => setState(() => _tab = tab),
        ),
    ],
  );

  /// The sections shown in the right pane for [tab].
  List<Widget> _sectionFor(_SettingsTab tab) => switch (tab) {
    _SettingsTab.general => _generalSection(),
    _SettingsTab.metadata => _metadataSection(),
    _SettingsTab.delivery => _deliverySection(),
    _SettingsTab.ai => const [McpSettingsSection()],
    _SettingsTab.about => _aboutSection(),
  };

  Widget _appearanceOptions() {
    final l10n = context.l10n;
    Widget field(String label, Widget control) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: context.palette.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.xs),
        control,
      ],
    );

    final theme = DialogDropdown<ThemeMode>(
      value: _themeMode,
      items: [
        for (final mode in const [
          ThemeMode.dark,
          ThemeMode.light,
          ThemeMode.system,
        ])
          DropdownMenuItem(
            value: mode,
            child: Text(switch (mode) {
              ThemeMode.dark => l10n.themeDark,
              ThemeMode.light => l10n.themeLight,
              ThemeMode.system => l10n.themeSystem,
            }),
          ),
      ],
      onChanged: (mode) {
        if (mode != null) setState(() => _themeMode = mode);
      },
    );
    final background = DialogDropdown<PhotoBackground>(
      value: _photoBackground,
      items: [
        for (final shade in PhotoBackground.values)
          DropdownMenuItem(
            value: shade,
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: shade.cell,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: context.palette.textSecondary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(child: Text(shade.localizedLabel(l10n))),
              ],
            ),
          ),
      ],
      onChanged: (shade) {
        if (shade != null) setState(() => _photoBackground = shade);
      },
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: field(l10n.settingsTheme, theme)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 3,
          child: field(l10n.settingsPhotoBackground, background),
        ),
      ],
    );
  }

  List<Widget> _generalSection() {
    final l10n = context.l10n;
    final available = availablePresets(totalBytes: _totalRam);
    final recommended = recommendedPreset(totalBytes: _totalRam);
    return [
      DialogSection(l10n.settingsSectionPerformance),
      PerformancePresetSelector(
        available: available,
        recommended: recommended,
        selected: _selectedPreset,
        totalRamBytes: _totalRam,
        onSelect: (p) => setState(() => _selectedPreset = p),
      ),
      Text(
        l10n.settingsPerformanceRestartNote,
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionInterface),
      _appearanceOptions(),
      DialogCheckbox(
        value: _systemTitleBar,
        onChanged: (v) => setState(() => _systemTitleBar = v ?? false),
        label: l10n.settingsSystemTitleBar,
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Text(
            l10n.settingsLanguageLabel,
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: DialogDropdown<AppLanguage>(
                value: _language,
                items: [
                  for (final lang in AppLanguage.values)
                    DropdownMenuItem(
                      value: lang,
                      child: Text(
                        lang.nativeLabel ?? l10n.settingsLanguageSystem,
                      ),
                    ),
                ],
                onChanged: (lang) {
                  if (lang != null) setState(() => _language = lang);
                },
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Flexible(
            child: Text(
              l10n.settingsDefaultSort,
              style: TextStyle(
                color: context.palette.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: DialogDropdown<PhotoSortKey>(
                value: _defaultSort.key,
                items: [
                  for (final key in PhotoSortKey.values)
                    DropdownMenuItem(
                      value: key,
                      child: Text(key.localizedLabel(l10n)),
                    ),
                ],
                onChanged: (key) {
                  if (key != null) {
                    setState(() => _defaultSort = _defaultSort.withKey(key));
                  }
                },
              ),
            ),
          ),
          IconButton(
            tooltip: _defaultSort.ascending
                ? l10n.sortAscendingTooltip
                : l10n.sortDescendingTooltip,
            icon: Icon(
              _defaultSort.ascending
                  ? Icons.arrow_upward
                  : Icons.arrow_downward,
              size: 16,
            ),
            onPressed: () =>
                setState(() => _defaultSort = _defaultSort.toggled()),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      DialogCheckbox(
        value: _showTooltips,
        onChanged: (v) => setState(() => _showTooltips = v ?? true),
        label: l10n.settingsShowTooltips,
      ),
      DialogCheckbox(
        value: _autoAdvanceAfterMark,
        onChanged: (v) => setState(() => _autoAdvanceAfterMark = v ?? false),
        label: l10n.settingsAutoAdvance,
      ),
      DialogCheckbox(
        value: _markConfirmation,
        onChanged: (v) => setState(() => _markConfirmation = v ?? true),
        label: l10n.settingsMarkConfirmation,
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Flexible(
            child: Text(
              l10n.settingsLoupeFilmstripPosition,
              style: TextStyle(
                color: context.palette.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Flexible so a narrow dialog shrinks the dropdown, not overflows.
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: DialogDropdown<FilmstripPosition>(
                value: _filmstripPosition,
                items: [
                  for (final p in FilmstripPosition.values)
                    DropdownMenuItem(
                      value: p,
                      child: Text(p.localizedLabel(l10n)),
                    ),
                ],
                onChanged: (p) {
                  if (p != null) setState(() => _filmstripPosition = p);
                },
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionRawJpegPairs),
      DialogCheckbox(
        value: _propagateMarksToPair,
        onChanged: (v) => setState(() => _propagateMarksToPair = v ?? false),
        label: l10n.settingsPropagateMarksToPair,
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionJpegMetadata),
      DialogCheckbox(
        value: _embedXmpInJpeg,
        onChanged: (v) => setState(() => _embedXmpInJpeg = v ?? false),
        label: l10n.settingsEmbedXmpInJpeg,
      ),
      Text(
        l10n.settingsEmbedXmpInJpegNote,
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionDarktable),
      DialogCheckbox(
        value: _darktableSidecars,
        onChanged: (v) => setState(() => _darktableSidecars = v ?? false),
        label: l10n.settingsDarktableSidecars,
      ),
      Text(
        l10n.settingsDarktableSidecarsNote,
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionExposureBrackets),
      DialogCheckbox(
        value: _propagateMarksToStack,
        onChanged: (v) => setState(() => _propagateMarksToStack = v ?? false),
        label: l10n.settingsPropagateMarksToStack,
      ),
      DialogCheckbox(
        value: _autoExpandBrackets,
        onChanged: (v) => setState(() => _autoExpandBrackets = v ?? false),
        label: l10n.settingsAutoExpandBrackets,
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionIngest),
      DialogCheckbox(
        value: _autoOpenImportOnCard,
        onChanged: (v) => setState(() => _autoOpenImportOnCard = v ?? true),
        label: l10n.settingsAutoOpenImportOnCard,
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionStartup),
      DialogCheckbox(
        value: _reopenLastFolders,
        onChanged: (v) => setState(() => _reopenLastFolders = v ?? false),
        label: l10n.settingsReopenLastFolders,
      ),
      // Flatpak builds update via `flatpak update`; no check to toggle.
      if (!runningInFlatpak)
        DialogCheckbox(
          value: _checkForUpdates,
          onChanged: (v) => setState(() => _checkForUpdates = v ?? true),
          label: l10n.settingsCheckForUpdates,
        ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionCache),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _cacheCleared ? null : _clearCache,
          icon: const Icon(Icons.delete_sweep_outlined, size: 16),
          label: Text(
            _cacheCleared ? l10n.settingsCacheCleared : l10n.settingsClearCache,
          ),
        ),
      ),
    ];
  }

  List<Widget> _metadataSection() {
    final l10n = context.l10n;
    return [
      DialogSection(l10n.settingsSectionMetadataTemplates),
      Text(
        l10n.settingsMetadataTemplatesNote('{year}/{name}/{camera}'),
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          Expanded(
            child: DialogDropdown<String>(
              value: _snapshots.activeSnapshot?.name,
              hint: l10n.settingsNoSavedTemplates,
              items: [
                for (final s in _snapshots.snapshots)
                  DropdownMenuItem(value: s.name, child: Text(s.name)),
              ],
              onChanged: (name) {
                if (name != null) {
                  setState(() => _snapshots = _snapshots.setActive(name));
                }
              },
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            tooltip: l10n.settingsNewTemplate,
            icon: const Icon(Icons.add),
            onPressed: () => unawaited(_addSnapshot()),
          ),
          IconButton(
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            tooltip: l10n.settingsRenameTemplate,
            icon: const Icon(Icons.drive_file_rename_outline),
            onPressed: _snapshots.isEmpty
                ? null
                : () => unawaited(_renameSnapshot()),
          ),
          IconButton(
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            tooltip: l10n.settingsDeleteTemplate,
            icon: const Icon(Icons.delete_outline),
            onPressed: _snapshots.isEmpty ? null : _deleteSnapshot,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton.icon(
            onPressed: () => unawaited(_editTemplate()),
            icon: const Icon(Icons.edit_note_outlined, size: 16),
            label: Text(switch (_snapshots.activeSnapshot?.name) {
              null => l10n.settingsSetUpTemplate,
              final name => l10n.settingsEditTemplateWithCount(
                name,
                _templateFieldCount(),
              ),
            }),
          ),
          OutlinedButton.icon(
            onPressed: () => unawaited(_editCodes()),
            icon: const Icon(Icons.code, size: 16),
            label: Text(
              _codes.isEmpty
                  ? l10n.settingsCodeReplacements
                  : l10n.settingsCodeReplacementsCount(_codes.codes.length),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => unawaited(_editHotCodes()),
            icon: const Icon(Icons.bolt_outlined, size: 16),
            label: Text(
              _hotCodes.isEmpty
                  ? l10n.settingsHotCodes
                  : l10n.settingsHotCodesCount(_hotCodes.codes.length),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      DialogCheckbox(
        value: _applyTemplateOnIngest,
        onChanged: (v) => setState(() => _applyTemplateOnIngest = v ?? false),
        label: l10n.settingsApplyTemplateOnIngest,
      ),
    ];
  }

  List<Widget> _deliverySection() {
    final l10n = context.l10n;
    return [
      DialogSection(l10n.settingsSectionContactSheet),
      TextField(
        controller: _baseUrl,
        decoration: dialogInputDecoration(l10n.settingsContactSheetUrlHint),
        style: TextStyle(color: context.palette.textPrimary, fontSize: 14),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: _token,
        obscureText: true,
        decoration: dialogInputDecoration(l10n.settingsContactSheetTokenHint),
        style: TextStyle(color: context.palette.textPrimary, fontSize: 14),
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionSendToEditors),
      Text(
        l10n.settingsSendToEditorsNote(localizedShortcut(l10n, 'E')),
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (final editor in _editors)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      editor.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                    if (widget.editorCommands)
                      Text(
                        formatEditorCommand(
                          editor,
                          windows: widget.windows,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.palette.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.editorCommands)
                IconButton(
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.commonEdit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => unawaited(_enterEditorCommand(editor)),
                ),
              IconButton(
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                tooltip: l10n.commonRemove,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(
                  () => _editors = [
                    for (final e in _editors)
                      if (e != editor) e,
                  ],
                ),
              ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: () => unawaited(_addEditor()),
              icon: const Icon(Icons.add, size: 16),
              label: Text(l10n.settingsAddEditor),
            ),
            if (widget.editorCommands)
              OutlinedButton.icon(
                onPressed: () => unawaited(_enterEditorCommand()),
                icon: const Icon(Icons.terminal, size: 16),
                label: Text(l10n.settingsEnterEditorCommand),
              ),
            if (widget.windows)
              OutlinedButton.icon(
                onPressed: () => unawaited(_addStoreApp()),
                icon: const Icon(Icons.storefront_outlined, size: 16),
                label: Text(l10n.settingsAddStoreApp),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      DialogSection(l10n.settingsSectionDeliveryServers),
      Text(
        l10n.settingsDeliveryServersNote,
        style: TextStyle(color: context.palette.textSecondary, fontSize: 11),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (final server in _servers)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${server.name} — ${server.protocol.localizedLabel(l10n)} · '
                  '${server.host}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.palette.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                tooltip: l10n.settingsEditServer,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => unawaited(_editServer(server)),
              ),
              IconButton(
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                tooltip: l10n.settingsRemoveServer,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _removeServer(server),
              ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => unawaited(_addServer()),
          icon: const Icon(Icons.add, size: 16),
          label: Text(l10n.settingsAddServer),
        ),
      ),
    ];
  }

  List<Widget> _aboutSection() {
    final l10n = context.l10n;
    return [
      DialogSection(l10n.settingsTabAbout),
      Text(
        l10n.settingsVersionLine(kAppVersion),
        style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
      ),
      const SizedBox(height: AppSpacing.md),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          OutlinedButton.icon(
            onPressed: () => showLogViewer(context),
            icon: const Icon(Icons.article_outlined, size: 16),
            label: Text(l10n.settingsViewLogs),
          ),
          if (appLogFile case final log?)
            OutlinedButton.icon(
              onPressed: () => unawaited(revealInFileManager(log.path)),
              icon: const Icon(Icons.folder_open_outlined, size: 16),
              label: Text(l10n.settingsShowLogFile),
            ),
          OutlinedButton.icon(
            onPressed: () => showAboutCullimingo(context),
            icon: const Icon(Icons.info_outline, size: 16),
            label: Text(l10n.settingsAboutAndLicenses),
          ),
        ],
      ),
    ];
  }
}

/// The settings groups shown in the dialog's left nav-rail.
enum _SettingsTab {
  general(Icons.tune),
  metadata(Icons.sell_outlined),
  delivery(Icons.cloud_upload_outlined),
  ai(Icons.smart_toy_outlined),
  about(Icons.info_outline);

  const _SettingsTab(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    _SettingsTab.general => l10n.settingsTabGeneral,
    _SettingsTab.metadata => l10n.settingsTabMetadata,
    _SettingsTab.delivery => l10n.settingsTabDelivery,
    _SettingsTab.ai => l10n.settingsTabAi,
    _SettingsTab.about => l10n.settingsTabAbout,
  };
}

/// One selectable row in the settings nav-rail.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onSelected,
  });

  final _SettingsTab tab;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.palette.textPrimary
        : context.palette.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: selected ? context.palette.surfaceElevated : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: onSelected,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(tab.icon, size: 16, color: color),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    tab.label(context.l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

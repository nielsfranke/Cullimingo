import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/automation/presentation/mcp_controller.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings → AI access: turns the local MCP server on/off, shows where it
/// listens, and copies the setup for Claude Code or other MCP clients.
/// Applies immediately (not on the dialog's Save).
class McpSettingsSection extends ConsumerStatefulWidget {
  /// Creates the section.
  const McpSettingsSection({super.key});

  @override
  ConsumerState<McpSettingsSection> createState() => _McpSettingsSectionState();
}

enum _CopiedSetup { claudeCode, jsonConfig }

class _McpSettingsSectionState extends ConsumerState<McpSettingsSection> {
  late final TextEditingController _port = TextEditingController(
    text: '${ref.read(mcpControllerProvider).port}',
  );
  _CopiedSetup? _copied;

  @override
  void dispose() {
    _port.dispose();
    super.dispose();
  }

  Future<void> _copy(
    _CopiedSetup kind,
    String Function(McpStatus status, String token) text,
  ) async {
    // A port typed but not yet applied (the click lands before the field's
    // tap-outside handler finishes) must be in the copied setup.
    await _applyPort();
    final token = await ref.read(mcpControllerProvider.notifier).token();
    final status = ref.read(mcpControllerProvider);
    await Clipboard.setData(ClipboardData(text: text(status, token)));
    if (mounted) setState(() => _copied = kind);
  }

  Future<void> _applyPort() async {
    final port = int.tryParse(_port.text.trim());
    if (port == null || !validMcpPort(port)) {
      _port.text = '${ref.read(mcpControllerProvider).port}';
      return;
    }
    if (port != ref.read(mcpControllerProvider).port) {
      await ref.read(mcpControllerProvider.notifier).setPort(port);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = ref.watch(mcpControllerProvider);
    final controller = ref.read(mcpControllerProvider.notifier);
    final note = TextStyle(color: context.palette.textSecondary, fontSize: 11);
    final statusText = status.running
        ? l10n.mcpStatusListening(status.url)
        : status.portInUse
        ? l10n.mcpPortInUse(status.port)
        : (status.error ?? l10n.mcpStatusStarting);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DialogSection(l10n.mcpSectionTitle),
        Text(l10n.mcpSectionDescription, style: note),
        const SizedBox(height: AppSpacing.sm),
        DialogCheckbox(
          value: status.enabled,
          onChanged: (v) =>
              unawaited(controller.setEnabled(enabled: v ?? false)),
          label: l10n.mcpEnableCheckbox,
        ),
        DialogField(
          label: l10n.mcpPortLabel,
          child: TextField(
            controller: _port,
            keyboardType: TextInputType.number,
            decoration: dialogInputDecoration('$defaultMcpPort'),
            style: TextStyle(color: context.palette.textPrimary, fontSize: 14),
            onSubmitted: (_) => unawaited(_applyPort()),
            onTapOutside: (_) => unawaited(_applyPort()),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (status.enabled)
          Row(
            children: [
              Icon(
                status.running
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_rounded,
                size: 16,
                color: status.running
                    ? context.palette.success
                    : context.palette.warning,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: status.running
                        ? context.palette.textSecondary
                        : context.palette.warning,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              onPressed: () => unawaited(
                _copy(
                  _CopiedSetup.claudeCode,
                  claudeCodeMcpCommand,
                ),
              ),
              icon: const Icon(Icons.terminal, size: 16),
              label: Text(l10n.mcpCopyClaudeCodeCommand),
            ),
            OutlinedButton.icon(
              onPressed: () => unawaited(
                _copy(_CopiedSetup.jsonConfig, mcpJsonConfig),
              ),
              icon: const Icon(Icons.data_object, size: 16),
              label: Text(l10n.mcpCopyJsonConfig),
            ),
            TextButton(
              onPressed: () => unawaited(() async {
                await controller.regenerateToken();
                if (mounted) {
                  setState(
                    () => _copied = null,
                  );
                }
              }()),
              child: Text(l10n.mcpNewKey),
            ),
          ],
        ),
        if (_copied case final copied?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            switch (copied) {
              _CopiedSetup.claudeCode => l10n.mcpCopiedClaudeCode,
              _CopiedSetup.jsonConfig => l10n.mcpCopiedJsonConfig,
            },
            style: note,
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.mcpNewKeyNote, style: note),
      ],
    );
  }
}

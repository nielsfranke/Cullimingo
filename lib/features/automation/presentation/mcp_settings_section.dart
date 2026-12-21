import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/automation/presentation/mcp_controller.dart';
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

class _McpSettingsSectionState extends ConsumerState<McpSettingsSection> {
  late final TextEditingController _port = TextEditingController(
    text: '${ref.read(mcpControllerProvider).port}',
  );
  String? _copied;

  @override
  void dispose() {
    _port.dispose();
    super.dispose();
  }

  Future<void> _copy(
    String label,
    String Function(McpStatus status, String token) text,
  ) async {
    // A port typed but not yet applied (the click lands before the field's
    // tap-outside handler finishes) must be in the copied setup.
    await _applyPort();
    final token = await ref.read(mcpControllerProvider.notifier).token();
    final status = ref.read(mcpControllerProvider);
    await Clipboard.setData(ClipboardData(text: text(status, token)));
    if (mounted) setState(() => _copied = label);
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
    final status = ref.watch(mcpControllerProvider);
    final controller = ref.read(mcpControllerProvider.notifier);
    const note = TextStyle(color: AppColors.textSecondary, fontSize: 11);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DialogSection('AI access (MCP)'),
        const Text(
          'Lets an AI assistant on this computer (Claude Code, Codex, …) use '
          'Cullimingo through MCP: open folders, list photos, select and mark '
          'them, and send to or pull from ContactSheet. Only reachable from '
          'this computer, and only with the key below. Uploads always ask you '
          'here first.',
          style: note,
        ),
        const SizedBox(height: AppSpacing.sm),
        DialogCheckbox(
          value: status.enabled,
          onChanged: (v) =>
              unawaited(controller.setEnabled(enabled: v ?? false)),
          label: 'Allow AI assistants to control Cullimingo',
        ),
        DialogField(
          label: 'Port',
          child: TextField(
            controller: _port,
            keyboardType: TextInputType.number,
            decoration: dialogInputDecoration('$defaultMcpPort'),
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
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
                    ? AppColors.labelGreen
                    : AppColors.labelYellow,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  status.running
                      ? 'Listening on ${status.url}'
                      : (status.error ?? 'Starting…'),
                  style: TextStyle(
                    color: status.running
                        ? AppColors.textSecondary
                        : AppColors.labelYellow,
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
                  'Claude Code command',
                  claudeCodeMcpCommand,
                ),
              ),
              icon: const Icon(Icons.terminal, size: 16),
              label: const Text('Copy Claude Code command'),
            ),
            OutlinedButton.icon(
              onPressed: () => unawaited(
                _copy('JSON config', mcpJsonConfig),
              ),
              icon: const Icon(Icons.data_object, size: 16),
              label: const Text('Copy JSON config'),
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
              child: const Text('New key'),
            ),
          ],
        ),
        if (_copied != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$_copied copied — it contains the key, keep it private.',
            style: note,
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'New key: connected assistants stop working until you copy the '
          'setup again.',
          style: note,
        ),
      ],
    );
  }
}

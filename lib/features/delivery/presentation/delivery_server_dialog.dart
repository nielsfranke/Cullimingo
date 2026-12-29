import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/features/delivery/data/delivery_client.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

/// What the server dialog hands back: the (new or edited) server plus the
/// password the user typed — the caller decides when to put it in the secret
/// store (on Settings-Apply, so Cancel stays a full undo).
class DeliveryServerEdit {
  /// Creates a result.
  const DeliveryServerEdit({required this.server, required this.password});

  /// The edited server (same id as before when editing).
  final DeliveryServer server;

  /// The password as typed (possibly unchanged, possibly empty).
  final String password;
}

/// Shows the add/edit dialog for one delivery server (`BUILD_PLAN.md` §11).
/// Returns null when cancelled.
Future<DeliveryServerEdit?> showDeliveryServerDialog(
  BuildContext context, {
  DeliveryServer? initial,
  String initialPassword = '',
}) => showDialog<DeliveryServerEdit>(
  context: context,
  builder: (_) =>
      _DeliveryServerDialog(initial: initial, initialPassword: initialPassword),
);

class _DeliveryServerDialog extends StatefulWidget {
  const _DeliveryServerDialog({
    required this.initial,
    required this.initialPassword,
  });

  final DeliveryServer? initial;
  final String initialPassword;

  @override
  State<_DeliveryServerDialog> createState() => _DeliveryServerDialogState();
}

class _DeliveryServerDialogState extends State<_DeliveryServerDialog> {
  late DeliveryProtocol _protocol =
      widget.initial?.protocol ?? DeliveryProtocol.ftps;
  late final TextEditingController _name = TextEditingController(
    text: widget.initial?.name ?? '',
  );
  late final TextEditingController _host = TextEditingController(
    text: widget.initial?.host ?? '',
  );
  late final TextEditingController _port = TextEditingController(
    text: '${widget.initial?.port ?? _protocol.defaultPort}',
  );
  late final TextEditingController _username = TextEditingController(
    text: widget.initial?.username ?? '',
  );
  late final TextEditingController _password = TextEditingController(
    text: widget.initialPassword,
  );
  late final TextEditingController _remoteDir = TextEditingController(
    text: widget.initial?.remoteDir ?? '',
  );
  late final TextEditingController _keyFile = TextEditingController(
    text: widget.initial?.keyFilePath ?? '',
  );
  late bool _allowSelfSigned = widget.initial?.allowSelfSigned ?? false;

  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    _port.dispose();
    _username.dispose();
    _password.dispose();
    _remoteDir.dispose();
    _keyFile.dispose();
    super.dispose();
  }

  /// The server as currently described by the fields, or null while they
  /// don't form one (missing name/host, unparseable port).
  DeliveryServer? _serverFromFields() {
    final name = _name.text.trim();
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    if (name.isEmpty || host.isEmpty || port == null || port <= 0) return null;
    return DeliveryServer(
      id: widget.initial?.id ?? DeliveryServer.newId(),
      name: name,
      protocol: _protocol,
      host: host,
      port: port,
      username: _username.text.trim(),
      remoteDir: _remoteDir.text.trim(),
      allowSelfSigned: _protocol == DeliveryProtocol.ftps && _allowSelfSigned,
      keyFilePath: _protocol == DeliveryProtocol.sftp
          ? _keyFile.text.trim()
          : '',
    );
  }

  void _selectProtocol(DeliveryProtocol? protocol) {
    if (protocol == null) return;
    setState(() {
      // Follow the conventional port unless the user typed their own.
      if (_port.text.trim() == '${_protocol.defaultPort}') {
        _port.text = '${protocol.defaultPort}';
      }
      _protocol = protocol;
    });
  }

  Future<void> _pickKeyFile() async {
    final file = await openFile();
    if (file != null && mounted) setState(() => _keyFile.text = file.path);
  }

  Future<void> _testConnection() async {
    final server = _serverFromFields();
    if (server == null) return;
    final l10n = context.l10n;
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final message = await testDeliveryConnection(
      createDeliveryClient(server, _password.text),
      server.remoteDir,
      describe: (e) => e.localizedMessage(l10n),
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = message == null;
      _testResult = message ?? l10n.deliveryConnectionOk;
    });
  }

  void _save() {
    final server = _serverFromFields();
    if (server == null) return;
    Navigator.of(context).pop(
      DeliveryServerEdit(server: server, password: _password.text),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    bool obscure = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: TextField(
      controller: controller,
      obscureText: obscure,
      // Revalidate the Save/Test buttons as the user types.
      onChanged: (_) => setState(() {}),
      decoration: dialogInputDecoration(hint),
      style: TextStyle(color: context.palette.textPrimary, fontSize: 14),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final valid = _serverFromFields() != null;
    return AlertDialog(
      title: Text(
        widget.initial == null
            ? l10n.deliveryAddServerTitle
            : l10n.deliveryEditServerTitle,
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_name, l10n.deliveryNameHint),
              DialogDropdown<DeliveryProtocol>(
                value: _protocol,
                items: [
                  for (final p in DeliveryProtocol.values)
                    DropdownMenuItem(
                      value: p,
                      child: Text(p.localizedLabel(l10n)),
                    ),
                ],
                onChanged: _selectProtocol,
              ),
              if (_protocol == DeliveryProtocol.ftp)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    l10n.deliveryPlainFtpWarning,
                    style: TextStyle(
                      color: context.palette.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _field(_host, l10n.deliveryHostHint),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _field(_port, l10n.deliveryPortHint)),
                ],
              ),
              if (_protocol == DeliveryProtocol.ftps)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: DialogCheckbox(
                    value: _allowSelfSigned,
                    onChanged: (v) =>
                        setState(() => _allowSelfSigned = v ?? false),
                    label: l10n.deliveryAcceptSelfSigned,
                  ),
                ),
              _field(_username, l10n.deliveryUsernameHint),
              if (_protocol == DeliveryProtocol.sftp)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(_keyFile, l10n.deliveryKeyFileHint),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.deliveryChooseKeyFileTooltip,
                      icon: const Icon(Icons.folder_open),
                      onPressed: () => unawaited(_pickKeyFile()),
                    ),
                  ],
                ),
              _field(
                _password,
                _protocol == DeliveryProtocol.sftp &&
                        _keyFile.text.trim().isNotEmpty
                    ? l10n.deliveryKeyPassphraseHint
                    : l10n.deliveryPasswordHint,
                obscure: true,
              ),
              _field(_remoteDir, l10n.deliveryRemoteFolderHint),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: valid && !_testing
                        ? () => unawaited(_testConnection())
                        : null,
                    icon: _testing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.network_check, size: 16),
                    label: Text(l10n.deliveryTestConnectionButton),
                  ),
                ],
              ),
              if (_testResult != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    _testResult!,
                    style: TextStyle(
                      color: _testOk
                          ? context.palette.success
                          : context.palette.danger,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: valid ? _save : null,
          child: Text(l10n.commonOk),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cullimingo/core/logging/app_logger.dart';
import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/core/version/app_version.g.dart';
import 'package:cullimingo/features/automation/data/mcp_http_server.dart';
import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';
import 'package:cullimingo/features/automation/presentation/cullimingo_tools.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Secret-store key of the MCP access key.
const String mcpTokenKey = 'mcp.token';

/// Whether the MCP server runs, where, and why not.
@immutable
class McpStatus {
  /// Creates a status.
  const McpStatus({
    this.enabled = false,
    this.port = defaultMcpPort,
    this.running = false,
    this.portInUse = false,
    this.error,
  });

  /// Turned on in Settings.
  final bool enabled;

  /// The configured port.
  final int port;

  /// Listening right now.
  final bool running;

  /// Whether startup failed because [port] is already in use.
  final bool portInUse;

  /// Why it isn't running although enabled (port taken, …).
  final String? error;

  /// The endpoint clients connect to.
  String get url => 'http://127.0.0.1:$port/mcp';

  @override
  bool operator ==(Object other) =>
      other is McpStatus &&
      other.enabled == enabled &&
      other.port == port &&
      other.running == running &&
      other.portInUse == portInUse &&
      other.error == error;

  @override
  int get hashCode => Object.hash(enabled, port, running, portInUse, error);
}

/// Owns the local MCP server (AI access): starts it at launch when enabled,
/// and on/off/port/new key from Settings. Kept alive with the app.
class McpController extends Notifier<McpStatus> {
  McpHttpServer? _server;
  bool _disposed = false;

  // What Settings asked for, kept apart from [state] (what is running): a
  // start still waiting for the key must not overwrite a later "off".
  bool _wantEnabled = false;
  int _wantPort = defaultMcpPort;

  // Bumped on every change of on/off, port or key. A server and the calls
  // queued on it only act while their generation is current.
  int _generation = 0;

  // Start/stop steps run one after another: a quick off/on or a new key
  // while starting must not leave an old server (with an old key) open.
  final McpLock _restarts = McpLock();

  @override
  McpStatus build() {
    ref.onDispose(() {
      _disposed = true;
      _generation++;
      unawaited(_server?.close());
      _server = null;
    });
    return const McpStatus();
  }

  /// Reads the settings and starts the server if it is enabled (at launch).
  Future<void> startIfEnabled() async {
    final settings = await AppSettings.load();
    _wantEnabled = settings.mcpEnabled;
    _wantPort = validMcpPort(settings.mcpPort)
        ? settings.mcpPort
        : defaultMcpPort;
    _generation++;
    state = McpStatus(enabled: _wantEnabled, port: _wantPort);
    if (_wantEnabled) await _restart();
  }

  /// Turns AI access on or off (persisted).
  Future<void> setEnabled({required bool enabled}) async {
    _wantEnabled = enabled;
    _generation++;
    state = McpStatus(enabled: enabled, port: _wantPort);
    await (await AppSettings.load()).setMcp(enabled: enabled);
    await _restart();
  }

  /// Moves the server to [port] (persisted).
  Future<void> setPort(int port) async {
    if (!validMcpPort(port)) {
      throw ArgumentError.value(port, 'port', 'must be 1024–65535');
    }
    _wantPort = port;
    _generation++;
    state = McpStatus(enabled: _wantEnabled, port: port);
    await (await AppSettings.load()).setMcp(port: port);
    await _restart();
  }

  /// The access key, created on first use.
  Future<String> token() async {
    final store = ref.read(secretStoreProvider);
    final existing = await store.read(mcpTokenKey);
    if (existing != null && existing.isNotEmpty) return existing;
    return _newToken();
  }

  /// Replaces the access key (connected clients must be set up again).
  Future<String> regenerateToken() async {
    _generation++;
    final token = await _newToken();
    await _restart();
    return token;
  }

  Future<String> _newToken() async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final token = 'cm_mcp_${base64Url.encode(bytes).replaceAll('=', '')}';
    await ref.read(secretStoreProvider).write(mcpTokenKey, token);
    return token;
  }

  Future<void> _restart() => _restarts.run(_restartNow);

  Future<void> _restartNow() async {
    await _server?.close();
    _server = null;
    if (_disposed) return;
    final generation = _generation;
    final port = _wantPort;
    if (!_wantEnabled) {
      state = McpStatus(port: port);
      return;
    }
    bool current() => !_disposed && _wantEnabled && _generation == generation;
    try {
      final tools = cullimingoTools(ref);
      final lock = McpLock();
      final key = await token();
      if (!current()) return; // A later change queued its own restart.
      final server = await McpHttpServer.start(
        port: port,
        token: key,
        handler: (message) => handleMcpMessage(
          message,
          tools: tools,
          serverName: 'cullimingo',
          serverVersion: kAppVersion,
          encode: jsonEncode,
          instructions: cullimingoMcpInstructions,
          lock: lock,
          isLive: current,
        ),
      );
      if (!current()) {
        await server.close();
        return;
      }
      _server = server;
      state = McpStatus(enabled: true, port: port, running: true);
      appTalker.info('AI access (MCP) listening on 127.0.0.1:$port');
    } on SocketException {
      if (!current()) return;
      state = McpStatus(
        enabled: true,
        port: port,
        portInUse: true,
        error:
            'Port $port is in use — is another Cullimingo window '
            'open? Pick another port.',
      );
    } on Object catch (e) {
      if (!current()) return;
      state = McpStatus(enabled: true, port: port, error: '$e');
    }
  }
}

/// Whether [port] is a usable port for the server (no privileged ports).
bool validMcpPort(int port) => port >= 1024 && port <= 65535;

/// The MCP server controller.
final mcpControllerProvider = NotifierProvider<McpController, McpStatus>(
  McpController.new,
  name: 'mcpController',
);

/// The `claude mcp add` command that connects Claude Code.
String claudeCodeMcpCommand(McpStatus status, String token) =>
    'claude mcp add --transport http cullimingo ${status.url} '
    '--header "Authorization: Bearer $token"';

/// A generic `mcpServers` JSON entry (Claude Desktop-style clients, Cursor…).
String mcpJsonConfig(McpStatus status, String token) =>
    const JsonEncoder.withIndent('  ').convert({
      'mcpServers': {
        'cullimingo': {
          'type': 'http',
          'url': status.url,
          'headers': {'Authorization': 'Bearer $token'},
        },
      },
    });

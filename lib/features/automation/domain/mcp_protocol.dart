import 'dart:async';

/// A tool the MCP server offers: its JSON schema for the client, and the
/// handler that runs it. Handlers return any JSON-encodable value (sent back
/// as text) and throw [McpToolError] for a failure the model should read.
class McpTool {
  /// Creates a tool.
  const McpTool({
    required this.name,
    required this.description,
    required this.handler,
    this.properties = const {},
    this.required = const [],
    this.readOnly = false,
    this.exclusive = true,
    this.destructive = false,
  });

  /// May replace or remove files (an MCP annotation hint, so clients ask
  /// more carefully). Marks are undoable and uploads only add, so most tools
  /// are not.

  final bool destructive;

  /// Runs one at a time with the other exclusive tools, in arrival order, so
  /// two calls can't interleave their changes. False for calls that must get
  /// through while a long one runs (status, cancel) or touch no app state.
  final bool exclusive;

  /// Tool name (snake_case).
  final String name;

  /// What it does, for the model.
  final String description;

  /// JSON-schema `properties` of the arguments object.
  final Map<String, Object?> properties;

  /// Required argument names.
  final List<String> required;

  /// Only reads state (an MCP annotation hint for clients).
  final bool readOnly;

  /// Runs the tool with the call's arguments.
  final FutureOr<Object?> Function(Map<String, Object?> args) handler;

  /// The `tools/list` entry.
  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'inputSchema': {
      'type': 'object',
      'properties': properties,
      if (required.isNotEmpty) 'required': required,
      'additionalProperties': false,
    },
    'annotations': {
      'readOnlyHint': readOnly,
      'destructiveHint': destructive,
    },
  };
}

/// Runs tasks one at a time, in the order they were queued.
class McpLock {
  Future<void> _tail = Future.value();

  /// Runs [task] after every task queued before it has finished.
  Future<T> run<T>(Future<T> Function() task) {
    final done = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        done.complete(await task());
      } on Object catch (e, s) {
        done.completeError(e, s);
      }
    });
    return done.future;
  }
}

/// A tool failure reported to the model as an error result (not a protocol
/// error), e.g. "No folder is open".
class McpToolError implements Exception {
  /// Creates an error with [message].
  const McpToolError(this.message);

  /// What went wrong, in words the model can act on.
  final String message;

  @override
  String toString() => message;
}

/// Protocol versions this server speaks, newest first.
const List<String> mcpProtocolVersions = ['2025-06-18', '2025-03-26'];

/// Answers one JSON-RPC message for an MCP server with [tools]: initialize,
/// ping, tools/list and tools/call. Returns the response object, or null for a
/// notification (no `id`) that needs none. [encode] turns a tool's result into
/// the text sent back (JSON in practice). Exclusive tools run through [lock]
/// (see [McpTool.exclusive]). Pure apart from running the tools.
Future<Map<String, Object?>?> handleMcpMessage(
  Object? message, {
  required List<McpTool> tools,
  required String serverName,
  required String serverVersion,
  required String Function(Object? value) encode,
  String? instructions,
  McpLock? lock,
  bool Function()? isLive,
}) async {
  if (message is! Map) {
    return _error(null, -32600, 'Invalid request');
  }
  final id = message['id'];
  final method = message['method'];
  final isNotification = !message.containsKey('id');
  if (method is! String) {
    // A response from the client (we never send requests) or garbage.
    return isNotification ? null : _error(id, -32600, 'Invalid request');
  }
  if (isNotification) return null; // initialized, cancelled, …
  // JSON-RPC 2.0 only, and MCP requests need a string or number id.
  if (message['jsonrpc'] != '2.0' || (id is! String && id is! num)) {
    return _error(
      id is String || id is num ? id : null,
      -32600,
      'Invalid request',
    );
  }
  final params = message['params'] is Map
      ? Map<String, Object?>.from(message['params'] as Map)
      : const <String, Object?>{};

  switch (method) {
    case 'initialize':
      final asked = params['protocolVersion'];
      final version = mcpProtocolVersions.contains(asked)
          ? asked! as String
          : mcpProtocolVersions.first;
      return _result(id, {
        'protocolVersion': version,
        'capabilities': {
          'tools': {'listChanged': false},
        },
        'serverInfo': {'name': serverName, 'version': serverVersion},
        'instructions': ?instructions,
      });
    case 'ping':
      return _result(id, const <String, Object?>{});
    case 'tools/list':
      return _result(id, {
        'tools': [for (final t in tools) t.toJson()],
      });
    case 'tools/call':
      final name = params['name'];
      McpTool? tool;
      for (final t in tools) {
        if (t.name == name) tool = t;
      }
      if (tool == null) {
        return _error(id, -32602, 'Unknown tool: $name');
      }
      final rawArgs = params['arguments'];
      if (rawArgs != null && rawArgs is! Map) {
        return _error(id, -32602, 'arguments must be an object');
      }
      final args = rawArgs == null
          ? <String, Object?>{}
          : Map<String, Object?>.from(rawArgs as Map);
      // A misspelt argument must not be ignored: set_marks with "photo_id"
      // would fall back to the whole selection.
      final unknown = [
        for (final key in args.keys)
          if (!tool.properties.containsKey(key)) key,
      ];
      if (unknown.isNotEmpty) {
        final allowed = tool.properties.keys;
        final hint = allowed.isEmpty
            ? '${tool.name} takes none'
            : 'Allowed: ${allowed.join(', ')}';
        return _toolError(
          id,
          'Unknown argument(s): ${unknown.join(', ')}. $hint.',
        );
      }
      // Checked again right before the tool runs: a call queued behind a
      // long one must not act after AI access was turned off or re-keyed.
      Future<Object?> run() async {
        if (isLive != null && !isLive()) {
          throw const McpToolError('AI access was turned off in Cullimingo');
        }
        return tool!.handler(args);
      }

      try {
        final value = tool.exclusive && lock != null
            ? await lock.run(run)
            : await run();
        return _result(id, {
          'content': [
            {'type': 'text', 'text': encode(value)},
          ],
          'isError': false,
        });
      } on McpToolError catch (e) {
        return _toolError(id, e.message);
      } on FormatException catch (e) {
        return _toolError(id, 'Invalid arguments: ${e.message}');
      } on Object catch (e) {
        return _toolError(id, 'Failed: $e');
      }
    default:
      return _error(id, -32601, 'Method not found: $method');
  }
}

Map<String, Object?> _toolError(Object? id, String message) => _result(id, {
  'content': [
    {'type': 'text', 'text': message},
  ],
  'isError': true,
});

Map<String, Object?> _result(Object? id, Map<String, Object?> result) => {
  'jsonrpc': '2.0',
  'id': id,
  'result': result,
};

Map<String, Object?> _error(Object? id, int code, String message) => {
  'jsonrpc': '2.0',
  'id': id,
  'error': {'code': code, 'message': message},
};

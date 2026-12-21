import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';

/// Answers one JSON-RPC message; null for a notification.
typedef McpMessageHandler =
    Future<Map<String, Object?>?> Function(Object? message);

/// Largest request body accepted (tool arguments are small).
const int mcpMaxBodyBytes = 1 << 20;

/// The MCP "Streamable HTTP" endpoint, reduced to what a local tool server
/// needs: `POST /mcp` with a JSON-RPC message, answered with plain JSON (no
/// SSE stream, no sessions). Locked down for a desktop app:
///
/// * bound to 127.0.0.1 only (never the LAN, no firewall prompt);
/// * the `Host` header must name 127.0.0.1/localhost on this port, and any
///   request carrying an `Origin` header is refused — a web page can't reach
///   it via DNS rebinding or a cross-site form post;
/// * every request needs `Authorization: Bearer <token>`, compared in
///   constant time; the token never appears in logs;
/// * the message handler decides what runs one at a time (see `McpLock`);
///   a status or cancel call must get through while a long call runs.
class McpHttpServer {
  McpHttpServer._(this._server, this._token, this._handler);

  /// Binds to 127.0.0.1:[port] and starts serving. Throws [SocketException]
  /// when the port is taken (another Cullimingo window, another app).
  static Future<McpHttpServer> start({
    required int port,
    required String token,
    required McpMessageHandler handler,
  }) async {
    if (token.isEmpty) throw ArgumentError('An access key is required');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final mcp = McpHttpServer._(server, token, handler);
    server.listen((req) => unawaited(mcp._serve(req)));
    return mcp;
  }

  final HttpServer _server;
  final String _token;
  final McpMessageHandler _handler;

  /// The bound port.
  int get port => _server.port;

  /// Stops listening and drops open connections.
  Future<void> close() => _server.close(force: true);

  Future<void> _serve(HttpRequest req) async {
    final res = req.response;
    try {
      // A repeated Host/Origin/Authorization/protocol header is refused
      // (headers.value would throw on it).
      for (final name in const [
        HttpHeaders.hostHeader,
        'origin',
        HttpHeaders.authorizationHeader,
        'mcp-protocol-version',
      ]) {
        if ((req.headers[name]?.length ?? 0) > 1) {
          await _plain(res, HttpStatus.badRequest, 'Repeated $name header');
          return;
        }
      }
      final refusal = mcpRefusal(
        path: req.uri.path,
        host: req.headers.value(HttpHeaders.hostHeader),
        origin: req.headers.value('origin'),
        authorization: req.headers.value(HttpHeaders.authorizationHeader),
        port: port,
        token: _token,
      );
      if (refusal != null) {
        await _plain(res, refusal.status, refusal.message);
        return;
      }
      // Clients send the negotiated version on every request after
      // initialize; an unknown one is refused (MCP Streamable HTTP).
      final version = req.headers.value('mcp-protocol-version');
      if (version != null && !mcpProtocolVersions.contains(version)) {
        await _plain(
          res,
          HttpStatus.badRequest,
          'Unsupported MCP-Protocol-Version: $version',
        );
        return;
      }
      if (req.method != 'POST') {
        res.headers.set(HttpHeaders.allowHeader, 'POST');
        await _plain(res, HttpStatus.methodNotAllowed, 'Use POST');
        return;
      }
      final bytes = <int>[];
      await for (final chunk in req) {
        bytes.addAll(chunk);
        if (bytes.length > mcpMaxBodyBytes) {
          await _plain(res, HttpStatus.requestEntityTooLarge, 'Too large');
          return;
        }
      }
      final Object? message;
      try {
        message = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        await _json(res, HttpStatus.badRequest, {
          'jsonrpc': '2.0',
          'id': null,
          'error': {'code': -32700, 'message': 'Parse error'},
        });
        return;
      }
      final reply = await _answer(message);
      if (reply == null) {
        res.statusCode = HttpStatus.accepted;
        await res.close();
      } else {
        await _json(res, HttpStatus.ok, reply);
      }
    } on Object {
      try {
        await _plain(res, HttpStatus.internalServerError, 'Internal error');
      } on Object {
        // Connection already gone.
      }
    }
  }

  Future<Object?> _answer(Object? message) async {
    if (message is List && message.isEmpty) {
      return {
        'jsonrpc': '2.0',
        'id': null,
        'error': {'code': -32600, 'message': 'Empty batch'},
      };
    }
    if (message is List) {
      final replies = [
        for (final m in message) await _handler(m),
      ].whereType<Map<String, Object?>>().toList();
      return replies.isEmpty ? null : replies;
    }
    return _handler(message);
  }

  static Future<void> _json(HttpResponse res, int status, Object body) {
    res
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    return res.close();
  }

  static Future<void> _plain(HttpResponse res, int status, String message) {
    res
      ..statusCode = status
      ..headers.contentType = ContentType.text
      ..write(message);
    return res.close();
  }
}

/// Why a request is refused before it is read, or null when it may proceed.
/// Pure so the rules are testable without sockets.
({int status, String message})? mcpRefusal({
  required String path,
  required String? host,
  required String? origin,
  required String? authorization,
  required int port,
  required String token,
}) {
  if (path != '/mcp') {
    return (status: HttpStatus.notFound, message: 'Not found');
  }
  final allowedHosts = {'127.0.0.1:$port', 'localhost:$port'};
  if (host == null || !allowedHosts.contains(host.toLowerCase())) {
    return (status: HttpStatus.forbidden, message: 'Forbidden host');
  }
  if (origin != null) {
    return (status: HttpStatus.forbidden, message: 'Browser requests refused');
  }
  const prefix = 'Bearer ';
  if (token.isEmpty ||
      authorization == null ||
      !authorization.startsWith(prefix) ||
      !constantTimeEquals(authorization.substring(prefix.length), token)) {
    return (status: HttpStatus.unauthorized, message: 'Missing or wrong key');
  }
  return null;
}

/// Compares [a] (the guess) with [b] (the secret) without an early exit and
/// in time that depends only on the secret's length, so timing doesn't
/// reveal how much of a guessed key was right.
bool constantTimeEquals(String a, String b) {
  final x = utf8.encode(a);
  final y = utf8.encode(b);
  var diff = x.length ^ y.length;
  for (var i = 0; i < y.length; i++) {
    diff |= (i < x.length ? x[i] : 0) ^ y[i];
  }
  return diff == 0;
}

import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/features/automation/data/mcp_http_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mcpRefusal', () {
    ({int status, String message})? check({
      String path = '/mcp',
      String? host = '127.0.0.1:4000',
      String? origin,
      String? auth = 'Bearer secret',
    }) => mcpRefusal(
      path: path,
      host: host,
      origin: origin,
      authorization: auth,
      port: 4000,
      token: 'secret',
    );

    test('a proper local request passes', () {
      expect(check(), isNull);
      expect(check(host: 'localhost:4000'), isNull);
    });

    test('other paths are not found', () {
      expect(check(path: '/')!.status, HttpStatus.notFound);
    });

    test('foreign hosts are refused (DNS rebinding)', () {
      expect(check(host: 'evil.example:4000')!.status, HttpStatus.forbidden);
      expect(check(host: '127.0.0.1:5000')!.status, HttpStatus.forbidden);
      expect(check(host: null)!.status, HttpStatus.forbidden);
    });

    test('browser requests with an Origin are refused', () {
      expect(
        check(origin: 'https://evil.example')!.status,
        HttpStatus.forbidden,
      );
      // Even an empty or "null" Origin means a browser sent it.
      expect(check(origin: '')!.status, HttpStatus.forbidden);
      expect(check(origin: 'null')!.status, HttpStatus.forbidden);
    });

    test('a missing or wrong key is unauthorized', () {
      expect(check(auth: null)!.status, HttpStatus.unauthorized);
      expect(check(auth: 'Bearer nope')!.status, HttpStatus.unauthorized);
      expect(check(auth: 'secret')!.status, HttpStatus.unauthorized);
    });

    test('an empty key never matches', () {
      expect(
        mcpRefusal(
          path: '/mcp',
          host: '127.0.0.1:4000',
          origin: null,
          authorization: 'Bearer ',
          port: 4000,
          token: '',
        )!.status,
        HttpStatus.unauthorized,
      );
    });
  });

  test('constantTimeEquals', () {
    expect(constantTimeEquals('abc', 'abc'), isTrue);
    expect(constantTimeEquals('abc', 'abd'), isFalse);
    expect(constantTimeEquals('abc', 'abcd'), isFalse);
    expect(constantTimeEquals('', ''), isTrue);
  });

  group('over a socket', () {
    late McpHttpServer server;
    late HttpClient http;
    final seen = <Object?>[];

    setUp(() async {
      seen.clear();
      server = await McpHttpServer.start(
        port: 0,
        token: 'secret',
        handler: (message) async {
          seen.add(message);
          final map = message! as Map;
          if (!map.containsKey('id')) return null;
          return {
            'jsonrpc': '2.0',
            'id': map['id'],
            'result': <String, Object?>{},
          };
        },
      );
      http = HttpClient();
    });
    tearDown(() async {
      http.close(force: true);
      await server.close();
    });

    Future<({int status, String body})> post(
      Object body, {
      String auth = 'Bearer secret',
      String method = 'POST',
    }) async {
      final req = await http.openUrl(
        method,
        Uri.parse('http://127.0.0.1:${server.port}/mcp'),
      );
      req.headers.set(HttpHeaders.authorizationHeader, auth);
      req.headers.contentType = ContentType.json;
      if (method == 'POST') req.write(jsonEncode(body));
      final res = await req.close();
      return (
        status: res.statusCode,
        body: await utf8.decoder.bind(res).join(),
      );
    }

    test('answers a request with JSON', () async {
      final res = await post({'jsonrpc': '2.0', 'id': 7, 'method': 'ping'});
      expect(res.status, HttpStatus.ok);
      expect((jsonDecode(res.body) as Map)['id'], 7);
    });

    test('a notification is accepted without a body', () async {
      final res = await post({'jsonrpc': '2.0', 'method': 'x'});
      expect(res.status, HttpStatus.accepted);
      expect(res.body, isEmpty);
    });

    test('a wrong key never reaches the handler', () async {
      final res = await post({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'ping',
      }, auth: 'Bearer wrong');
      expect(res.status, HttpStatus.unauthorized);
      expect(seen, isEmpty);
    });

    test('an empty batch is an invalid request', () async {
      final res = await post(const <Object?>[]);
      expect(res.status, HttpStatus.ok);
      expect(((jsonDecode(res.body) as Map)['error']! as Map)['code'], -32600);
      expect(seen, isEmpty);
    });

    test('a repeated Authorization header is refused', () async {
      final req = await http.postUrl(
        Uri.parse('http://127.0.0.1:${server.port}/mcp'),
      );
      req.headers
        ..add(HttpHeaders.authorizationHeader, 'Bearer secret')
        ..add(HttpHeaders.authorizationHeader, 'Bearer other');
      req.write(jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}));
      final res = await req.close();
      await res.drain<void>();
      // dart:io may fold the two into one value; refused either way.
      expect(
        res.statusCode,
        anyOf(HttpStatus.badRequest, HttpStatus.unauthorized),
      );
      expect(seen, isEmpty);
    });

    test('an unknown MCP-Protocol-Version header is refused', () async {
      final req = await http.postUrl(
        Uri.parse('http://127.0.0.1:${server.port}/mcp'),
      );
      req.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer secret')
        ..set('mcp-protocol-version', '1999-01-01');
      req.write(jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}));
      final res = await req.close();
      await res.drain<void>();
      expect(res.statusCode, HttpStatus.badRequest);
      expect(seen, isEmpty);
    });

    test('GET is not allowed', () async {
      final res = await post(const {}, method: 'GET');
      expect(res.status, HttpStatus.methodNotAllowed);
    });

    test('bad JSON is a parse error', () async {
      final req = await http.postUrl(
        Uri.parse('http://127.0.0.1:${server.port}/mcp'),
      );
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer secret');
      req.write('{nope');
      final res = await req.close();
      final body = jsonDecode(await utf8.decoder.bind(res).join()) as Map;
      expect(res.statusCode, HttpStatus.badRequest);
      expect((body['error']! as Map)['code'], -32700);
    });

    test('binds to loopback only', () async {
      // Reaching it via a non-loopback interface must fail.
      final interfaces = await NetworkInterface.list();
      final external = [
        for (final i in interfaces)
          for (final a in i.addresses)
            if (!a.isLoopback && a.type == InternetAddressType.IPv4) a,
      ];
      if (external.isEmpty) return;
      await expectLater(
        Socket.connect(
          external.first,
          server.port,
          timeout: const Duration(seconds: 2),
        ),
        throwsA(isA<SocketException>()),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:cullimingo/features/automation/domain/mcp_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tools = [
    McpTool(
      name: 'echo',
      description: 'Echoes',
      readOnly: true,
      properties: {
        'text': {'type': 'string'},
      },
      required: ['text'],
      handler: (args) => {'said': args['text']},
    ),
    McpTool(
      name: 'fail',
      description: 'Fails',
      handler: (_) => throw const McpToolError('No folder is open'),
    ),
  ];

  Future<Map<String, Object?>?> send(Object? message) => handleMcpMessage(
    message,
    tools: tools,
    serverName: 'cullimingo',
    serverVersion: '1.0.0',
    encode: jsonEncode,
    instructions: 'Be nice',
  );

  test(
    'initialize echoes a supported version and lists capabilities',
    () async {
      final reply = await send({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'initialize',
        'params': {'protocolVersion': '2025-03-26'},
      });
      final result = reply!['result']! as Map;
      expect(reply['id'], 1);
      expect(result['protocolVersion'], '2025-03-26');
      expect((result['serverInfo']! as Map)['name'], 'cullimingo');
      expect(result['instructions'], 'Be nice');
      expect((result['capabilities']! as Map).containsKey('tools'), isTrue);
    },
  );

  test('an unknown version gets the newest one', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'initialize',
      'params': {'protocolVersion': '1999-01-01'},
    });
    expect(
      (reply!['result']! as Map)['protocolVersion'],
      mcpProtocolVersions.first,
    );
  });

  test('notifications get no reply', () async {
    expect(
      await send({'jsonrpc': '2.0', 'method': 'notifications/initialized'}),
      isNull,
    );
  });

  test('tools/list carries the schema', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 2,
      'method': 'tools/list',
    });
    final list = (reply!['result']! as Map)['tools']! as List;
    final echo = list.first as Map;
    expect(echo['name'], 'echo');
    expect((echo['inputSchema']! as Map)['required'], ['text']);
    expect((echo['annotations']! as Map)['readOnlyHint'], isTrue);
  });

  test('tools/call returns the result as JSON text', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 3,
      'method': 'tools/call',
      'params': {
        'name': 'echo',
        'arguments': {'text': 'hi'},
      },
    });
    final result = reply!['result']! as Map;
    expect(result['isError'], isFalse);
    final text =
        ((result['content']! as List).single as Map)['text']! as String;
    expect(jsonDecode(text), {'said': 'hi'});
  });

  test('a tool error is an error result, not a protocol error', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 4,
      'method': 'tools/call',
      'params': {'name': 'fail'},
    });
    final result = reply!['result']! as Map;
    expect(result['isError'], isTrue);
    expect(
      ((result['content']! as List).single as Map)['text'],
      'No folder is open',
    );
  });

  test('unknown tools and methods are protocol errors', () async {
    final tool = await send({
      'jsonrpc': '2.0',
      'id': 5,
      'method': 'tools/call',
      'params': {'name': 'nope'},
    });
    expect((tool!['error']! as Map)['code'], -32602);
    final method = await send({'jsonrpc': '2.0', 'id': 6, 'method': 'x/y'});
    expect((method!['error']! as Map)['code'], -32601);
    final garbage = await send('hello');
    expect((garbage!['error']! as Map)['code'], -32600);
  });

  test('only JSON-RPC 2.0 requests with a real id run', () async {
    final old = await send({'jsonrpc': '1.0', 'id': 1, 'method': 'ping'});
    expect((old!['error']! as Map)['code'], -32600);
    final nullId = await send({'jsonrpc': '2.0', 'id': null, 'method': 'ping'});
    expect((nullId!['error']! as Map)['code'], -32600);
  });

  test('a call after AI access was turned off is refused', () async {
    final reply = await handleMcpMessage(
      {
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'tools/call',
        'params': {
          'name': 'echo',
          'arguments': {'text': 'hi'},
        },
      },
      tools: tools,
      serverName: 'cullimingo',
      serverVersion: '1.0.0',
      encode: jsonEncode,
      isLive: () => false,
    );
    final result = reply!['result']! as Map;
    expect(result['isError'], isTrue);
    expect('${result['content']}', contains('turned off'));
  });

  test('a misspelt argument is refused, not ignored', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 7,
      'method': 'tools/call',
      'params': {
        'name': 'echo',
        'arguments': {'txt': 'hi'},
      },
    });
    final result = reply!['result']! as Map;
    expect(result['isError'], isTrue);
    final text = ((result['content']! as List).single as Map)['text'];
    expect(text, contains('txt'));
    expect(text, contains('Allowed: text'));
  });

  test('arguments that are not an object are a protocol error', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 8,
      'method': 'tools/call',
      'params': {
        'name': 'echo',
        'arguments': ['hi'],
      },
    });
    expect((reply!['error']! as Map)['code'], -32602);
  });

  test('tools declare they are not destructive', () async {
    final reply = await send({
      'jsonrpc': '2.0',
      'id': 9,
      'method': 'tools/list',
    });
    final first = ((reply!['result']! as Map)['tools']! as List).first as Map;
    expect((first['annotations']! as Map)['destructiveHint'], isFalse);
  });

  test('exclusive tools wait their turn; others get through', () async {
    final lock = McpLock();
    final gate = Completer<void>();
    final order = <String>[];
    final lockedTools = [
      McpTool(
        name: 'slow',
        description: 'Holds the lock',
        handler: (_) async {
          order.add('slow start');
          await gate.future;
          order.add('slow end');
          return 'slow';
        },
      ),
      McpTool(
        name: 'write',
        description: 'Exclusive',
        handler: (_) {
          order.add('write');
          return 'write';
        },
      ),
      McpTool(
        name: 'status',
        description: 'Not exclusive',
        exclusive: false,
        handler: (_) {
          order.add('status');
          return 'status';
        },
      ),
    ];
    Future<Map<String, Object?>?> call(String name) => handleMcpMessage(
      {
        'jsonrpc': '2.0',
        'id': name,
        'method': 'tools/call',
        'params': {'name': name},
      },
      tools: lockedTools,
      serverName: 'cullimingo',
      serverVersion: '1.0.0',
      encode: jsonEncode,
      lock: lock,
    );

    final slow = call('slow');
    final write = call('write');
    // Status answers while the slow call still holds the lock…
    await call('status');
    expect(order, containsAll(<String>['status']));
    expect(order, isNot(contains('slow end')));
    expect(order, isNot(contains('write')));
    gate.complete();
    await Future.wait([slow, write]);
    // …and the queued exclusive call runs only after it.
    expect(order.sublist(order.length - 2), ['slow end', 'write']);
  });
}

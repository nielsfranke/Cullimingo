import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/core/secrets/secret_store.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/automation/presentation/mcp_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

/// A key store whose reads take a while (a keychain prompt, a slow disk).
class _SlowSecrets extends InMemorySecretStore {
  _SlowSecrets(super.secrets);

  @override
  Future<String?> read(String key) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return super.read(key);
  }
}

void main() {
  late Directory tempDir;
  late ProviderContainer container;
  const port = 47395;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cm_mcp_ctrl');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    AppSettings.resetWriteQueueForTests();
    File('${tempDir.path}/settings.json').writeAsStringSync(
      jsonEncode({'mcpPort': port}),
    );
    container = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(
          _SlowSecrets({mcpTokenKey: 'cm_mcp_test'}),
        ),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    tempDir.deleteSync(recursive: true);
  });

  Future<bool> reachable() async {
    try {
      final socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        port,
        timeout: const Duration(seconds: 1),
      );
      socket.destroy();
      return true;
    } on SocketException {
      return false;
    }
  }

  test('a quick on/off leaves the server off', () async {
    final controller = container.read(mcpControllerProvider.notifier);
    await controller.startIfEnabled();
    final on = controller.setEnabled(enabled: true);
    final off = controller.setEnabled(enabled: false);
    await Future.wait([on, off]);
    expect(container.read(mcpControllerProvider).enabled, isFalse);
    expect(container.read(mcpControllerProvider).running, isFalse);
    expect(await reachable(), isFalse);
    expect((await AppSettings.load()).mcpEnabled, isFalse);
  });

  test('on, then off: running, then closed', () async {
    final controller = container.read(mcpControllerProvider.notifier);
    await controller.startIfEnabled();
    await controller.setEnabled(enabled: true);
    expect(container.read(mcpControllerProvider).running, isTrue);
    expect(await reachable(), isTrue);
    await controller.setEnabled(enabled: false);
    expect(container.read(mcpControllerProvider).running, isFalse);
    expect(await reachable(), isFalse);
  });

  test('a port outside 1024–65535 is refused', () async {
    final controller = container.read(mcpControllerProvider.notifier);
    expect(() => controller.setPort(80), throwsArgumentError);
    expect(validMcpPort(port), isTrue);
    expect(validMcpPort(0), isFalse);
  });
}

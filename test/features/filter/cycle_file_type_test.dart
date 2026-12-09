import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cycleFileType steps all → RAW → JPEG → all (GitHub #33)', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(photoFilterControllerProvider.notifier);
    FileTypeFilter current() =>
        container.read(photoFilterControllerProvider).fileType;

    expect(current(), FileTypeFilter.all);
    expect(controller.cycleFileType(), FileTypeFilter.raw);
    expect(current(), FileTypeFilter.raw);
    expect(controller.cycleFileType(), FileTypeFilter.jpeg);
    expect(current(), FileTypeFilter.jpeg);
    expect(controller.cycleFileType(), FileTypeFilter.all);
    expect(current(), FileTypeFilter.all);
  });
}

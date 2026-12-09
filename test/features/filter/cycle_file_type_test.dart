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

  test('toggleFileType jumps to one type and back to all (U / L, #33)', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(photoFilterControllerProvider.notifier);
    FileTypeFilter current() =>
        container.read(photoFilterControllerProvider).fileType;

    controller.toggleFileType(FileTypeFilter.raw);
    expect(current(), FileTypeFilter.raw);
    controller.toggleFileType(FileTypeFilter.jpeg); // switches straight over
    expect(current(), FileTypeFilter.jpeg);
    controller.toggleFileType(FileTypeFilter.jpeg); // again = all
    expect(current(), FileTypeFilter.all);
  });
}

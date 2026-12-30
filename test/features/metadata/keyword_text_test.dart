import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseKeywords', () {
    test('splits, trims, and drops blanks', () {
      expect(parseKeywords(' sunset ,  beach , ,portrait'), [
        'sunset',
        'beach',
        'portrait',
      ]);
    });

    test('de-duplicates, keeping first-seen order', () {
      expect(parseKeywords('beach, sunset, beach'), ['beach', 'sunset']);
    });

    test('empty text is no keywords', () {
      expect(parseKeywords('   '), isEmpty);
    });
  });

  test('formatKeywords joins with comma-space and round-trips', () {
    const keywords = ['sunset', 'beach'];
    expect(formatKeywords(keywords), 'sunset, beach');
    expect(parseKeywords(formatKeywords(keywords)), keywords);
  });

  group('levels (#46)', () {
    test('are trimmed, empty ones dropped, duplicates removed', () {
      expect(
        parseKeywords(' animals | dogs|chihuahua, a||b, |, a | b, a|a, x > y'),
        ['animals|dogs|chihuahua', 'a|b', 'a|a', 'x > y'],
      );
    });

    test('are shown with spaces, and as a path', () {
      expect(formatKeywords(['animals|dogs', 'park']), 'animals | dogs, park');
      expect(displayKeyword('animals|dogs'), 'animals › dogs');
    });

    test('flatten to single words without duplicates', () {
      expect(
        flattenKeywords(['animals|dogs', 'animals|cats', 'dogs', 'Dogs']),
        [
          'animals',
          'dogs',
          'cats',
          'Dogs',
        ],
      );
    });
  });

  test('a keyword with a comma or quotes survives the editor', () {
    const keywords = ['Orte|Paris, Texas', '"Blue"', '5" lens', 'a "b", c'];
    expect(parseKeywords(formatKeywords(keywords)), keywords);
    expect(
      formatKeywords(['Orte|Paris, Texas', 'x']),
      '"Orte | Paris, Texas", x',
    );
    // An unfinished quote is plain text.
    expect(parseKeywords('"open, b'), ['"open', 'b']);
  });
}

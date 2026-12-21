import 'package:cullimingo/core/files/filename_match.dart';
import 'package:cullimingo/core/text/latin_text.dart';
import 'package:cullimingo/features/handoff/domain/cs_links.dart';
import 'package:cullimingo/features/handoff/domain/gallery_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // How macOS stores the names: base letter + combining mark.
  const decomposed = '/shoots/Fu\u0308llinsdorf Cha\u0302teau Franc\u0327ois';
  const composed = '/shoots/Füllinsdorf Château François';

  test('composeLatin joins decomposed letters and keeps accents', () {
    expect(composeLatin(decomposed), composed);
    expect(composeLatin(composed), composed);
    expect(composeLatin('Muller'), isNot(composeLatin('Mu\u0308ller')));
  });

  test('stripLatinAccents drops accents either way', () {
    expect(
      stripLatinAccents(decomposed),
      '/shoots/Fullinsdorf Chateau Francois',
    );
    expect(stripLatinAccents(composed), '/shoots/Fullinsdorf Chateau Francois');
  });

  test('names from macOS match composed names', () {
    expect(
      normalizeName('/x/Ku\u0308che_01.RAF'),
      normalizeName('Küche_01.jpg'),
    );
    expect(
      normalizeGalleryName('Mu\u0308ller '),
      normalizeGalleryName('Müller'),
    );
    expect(linkKey(decomposed), linkKey(composed));
  });

  test(
    'a link stored under a decomposed path is found by the composed one',
    () {
      final links = parseCsLinks({
        decomposed: {
          'galleryId': 'g1',
          'baseUrl': 'https://cs.example.com',
          'updatedAt': '2026-12-21T10:00:00.000',
        },
      });
      expect(
        linkForFolder(links, composed, 'https://cs.example.com')?.galleryId,
        'g1',
      );
    },
  );
}

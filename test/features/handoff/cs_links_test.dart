import 'package:cullimingo/features/handoff/domain/cs_links.dart';
import 'package:flutter_test/flutter_test.dart';

CsFolderLink _link(
  String folder,
  String gallery, {
  List<String> uploaded = const [],
  DateTime? at,
  String baseUrl = 'https://cs.example.com',
}) => CsFolderLink(
  folder: folder,
  baseUrl: baseUrl,
  galleryId: gallery,
  updatedAt: at ?? DateTime(2026, 12, 21),
  uploadedPaths: uploaded,
);

void main() {
  test('round-trips through JSON', () {
    final links = withCsLink({}, _link('/shoots/A/', 'g1', uploaded: ['/x']));
    final parsed = parseCsLinks(csLinksToJson(links));
    final link = parsed[linkKey('/shoots/A')]!;
    expect(link.galleryId, 'g1');
    expect(link.uploadedPaths, ['/x']);
  });

  test('malformed entries are skipped', () {
    expect(parseCsLinks({'a': 'nope', 'b': <String, Object?>{}}), isEmpty);
    expect(parseCsLinks(null), isEmpty);
  });

  test('a sub-folder tab finds its shoot folder link; servers must match', () {
    final links = withCsLink({}, _link('/shoots/A', 'g1'));
    expect(
      linkForFolder(
        links,
        '/shoots/A/drone',
        'https://cs.example.com/',
      )?.galleryId,
      'g1',
    );
    expect(linkForFolder(links, '/shoots/B', 'https://cs.example.com'), isNull);
    expect(linkForFolder(links, '/shoots/A', 'https://other.example'), isNull);
  });

  test('a second upload to the same gallery adds its photos', () {
    var links = withCsLink({}, _link('/A', 'g1', uploaded: ['/A/1.CR3']));
    links = withCsLink(links, _link('/A', 'g1', uploaded: ['/A/2.CR3']));
    expect(
      uploadedPathsFor(links, 'g1', 'https://cs.example.com'),
      {'/A/1.CR3', '/A/2.CR3'},
    );
    // A different gallery becomes the folder's link; the uploads into the
    // first one are still known (proofs first, finals later).
    links = withCsLink(links, _link('/A', 'g2', uploaded: ['/A/3.CR3']));
    expect(
      linkForFolder(links, '/A', 'https://cs.example.com')!.galleryId,
      'g2',
    );
    expect(
      uploadedPathsFor(links, 'g1', 'https://cs.example.com'),
      {'/A/1.CR3', '/A/2.CR3'},
    );
    expect(
      uploadedPathsFor(links, 'g2', 'https://cs.example.com'),
      {'/A/3.CR3'},
    );
    // …and survive a JSON round trip and a switch back.
    links = parseCsLinks(csLinksToJson(links));
    links = withCsLink(links, _link('/A', 'g1', uploaded: ['/A/4.CR3']));
    expect(
      uploadedPathsFor(links, 'g1', 'https://cs.example.com'),
      {'/A/1.CR3', '/A/2.CR3', '/A/4.CR3'},
    );
    expect(
      uploadedPathsFor(links, 'g2', 'https://cs.example.com'),
      {'/A/3.CR3'},
    );
  });

  test('prunes the oldest links beyond the cap', () {
    var links = <String, CsFolderLink>{};
    for (var i = 0; i <= maxCsFolderLinks; i++) {
      links = withCsLink(
        links,
        _link('/f$i', 'g$i', at: DateTime(2026).add(Duration(minutes: i))),
      );
    }
    expect(links, hasLength(maxCsFolderLinks));
    expect(links.containsKey('/f0'), isFalse);
  });
}

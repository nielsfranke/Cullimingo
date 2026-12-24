import 'dart:convert';
import 'dart:io';

import 'package:cullimingo/features/handoff/domain/cs_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Makes the HTTP client the ContactSheet dialog talks through — overridden in
/// widget tests with a `MockClient`.
final contactSheetHttpClientProvider = Provider<http.Client Function()>(
  (ref) => http.Client.new,
);

/// Structured error detail for [ContactSheetException] so the UI can render
/// localized messages while API/automation callers keep the English message.
sealed class ContactSheetErrorDetail {
  const ContactSheetErrorDetail();
}

/// Could not reach the ContactSheet server over the network.
final class ContactSheetUnreachable extends ContactSheetErrorDetail {
  /// Wraps the underlying error text.
  const ContactSheetUnreachable(this.error);

  /// Underlying network error string.
  final String error;
}

/// HTTP 401 or 403.
final class ContactSheetNotAuthorised extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetNotAuthorised();
}

/// HTTP 404.
final class ContactSheetNotFound extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetNotFound();
}

/// Unexpected non-2xx HTTP status.
final class ContactSheetServerStatus extends ContactSheetErrorDetail {
  /// Wraps [statusCode].
  const ContactSheetServerStatus(this.statusCode);

  /// The HTTP status returned by the server.
  final int statusCode;
}

/// The selected parent gallery no longer exists on the server.
final class ContactSheetParentGone extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetParentGone();
}

/// Multiple galleries share the same name at one level.
final class ContactSheetAmbiguousName extends ContactSheetErrorDetail {
  /// Wraps [count] and [name].
  const ContactSheetAmbiguousName({required this.count, required this.name});

  /// How many sibling galleries matched.
  final int count;

  /// The ambiguous gallery name.
  final String name;
}

/// No destination gallery was resolved before uploading.
final class ContactSheetNoGallery extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetNoGallery();
}

/// No rendered JPEGs were produced to upload.
final class ContactSheetNothingRendered extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetNothingRendered();
}

/// Pull started with no folder open.
final class ContactSheetNoFolderOpen extends ContactSheetErrorDetail {
  /// Creates the detail.
  const ContactSheetNoFolderOpen();
}

/// A ContactSheet API error (network failure or a non-success HTTP status),
/// with a message safe to surface to the user.
class ContactSheetException implements Exception {
  /// Creates an exception.
  const ContactSheetException(this.message, {this.statusCode, this.detail});

  /// Human-readable reason.
  final String message;

  /// The HTTP status, when the failure was a response (else null).
  final int? statusCode;

  /// Optional structured error detail for UI localization.
  final ContactSheetErrorDetail? detail;

  @override
  String toString() => 'ContactSheetException: $message';
}

/// Minimal client for Niels' self-hosted ContactSheet (`BUILD_PLAN.md` §7b).
/// Push side only for now: list/create galleries and upload images with a
/// `cs_pat_…` personal access token. The injectable [http.Client] lets tests
/// drive it with a `MockClient`.
class ContactSheetClient {
  /// Creates a client for [baseUrl] (e.g. `https://contactsheet.example.com`)
  /// authenticating with the bearer [token].
  ContactSheetClient({
    required String baseUrl,
    required this.token,
    http.Client? client,
  }) : baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  /// Base URL with any trailing slash stripped.
  final String baseUrl;

  /// The `cs_pat_…` personal access token.
  final String token;

  final http.Client _client;

  Map<String, String> get _authHeaders => {'Authorization': 'Bearer $token'};

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Lists galleries the token can see (`galleries:read`) — for the destination
  /// picker.
  Future<List<CsGallery>> listGalleries() async {
    final res = await _send(
      () => _client.get(_uri('/api/galleries'), headers: _authHeaders),
    );
    _ensureStatus(res, 200);
    final list = jsonDecode(res.body) as List<dynamic>;
    return [
      for (final e in list) CsGallery.fromJson(e as Map<String, dynamic>),
    ];
  }

  /// Creates a gallery named [name] (`galleries:write`), top-level or under
  /// [parentId]. [mode] (`collaboration` = Review, `presentation` = Showcase)
  /// is only sent when given — left out, the server inherits the parent's
  /// mode / the admin's mode preset.
  Future<CsGallery> createGallery({
    required String name,
    String? parentId,
    String? mode,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri('/api/galleries'),
        headers: {..._authHeaders, 'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'parent_id': ?parentId, 'mode': ?mode}),
      ),
    );
    _ensureStatus(res, 201);
    return CsGallery.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Uploads [files] into gallery [galleryId] (`images:write`). The server
  /// sniffs each file's real format from its bytes, so no content-type is set.
  Future<List<CsUpload>> uploadImages({
    required String galleryId,
    required List<File> files,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('/api/galleries/$galleryId/images'),
    )..headers.addAll(_authHeaders);
    for (final file in files) {
      request.files.add(await http.MultipartFile.fromPath('files', file.path));
    }
    final res = await _send(
      () async => http.Response.fromStream(await _client.send(request)),
    );
    _ensureStatus(res, 201);
    final list = jsonDecode(res.body) as List<dynamic>;
    return [for (final e in list) CsUpload.fromJson(e as Map<String, dynamic>)];
  }

  /// Pulls the client review state for a gallery via its public [shareToken]
  /// (`GET /api/public/g/{shareToken}/images`) — ratings, colour flags and
  /// likes per image (§7b pull). The endpoint is share-token-gated, so no
  /// bearer token is sent; password-protected galleries aren't supported yet.
  Future<List<CsImageMark>> pullGalleryMarks(String shareToken) async {
    final res = await _send(
      () => _client.get(_uri('/api/public/g/$shareToken/images')),
    );
    _ensureStatus(res, 200);
    final list = jsonDecode(res.body) as List<dynamic>;
    return [
      for (final e in list) CsImageMark.fromJson(e as Map<String, dynamic>),
    ];
  }

  /// Pulls the gallery's client-made collections via its public [shareToken]
  /// (`GET /api/public/g/{shareToken}/collections`). 403s when the gallery has
  /// collections disabled (the caller treats that as "no collections").
  Future<List<CsCollection>> pullCollections(String shareToken) async {
    final res = await _send(
      () => _client.get(_uri('/api/public/g/$shareToken/collections')),
    );
    _ensureStatus(res, 200);
    final list = jsonDecode(res.body) as List<dynamic>;
    return [
      for (final e in list) CsCollection.fromJson(e as Map<String, dynamic>),
    ];
  }

  /// The public client link of a gallery (`{baseUrl}/g/{shareToken}`).
  String shareUrl(String shareToken) => '$baseUrl/g/$shareToken';

  /// Closes the underlying client.
  void close() => _client.close();

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on ContactSheetException {
      rethrow;
    } on Object catch (e) {
      throw ContactSheetException(
        'Could not reach ContactSheet ($e)',
        detail: ContactSheetUnreachable('$e'),
      );
    }
  }

  void _ensureStatus(http.Response res, int expected) {
    if (res.statusCode == expected) return;
    final (reason, detail) = switch (res.statusCode) {
      401 || 403 => (
        'Not authorised — check the token and its scopes',
        const ContactSheetNotAuthorised(),
      ),
      404 => (
        'Not found — check the URL or gallery',
        const ContactSheetNotFound(),
      ),
      _ => (
        'Server returned ${res.statusCode}',
        ContactSheetServerStatus(res.statusCode),
      ),
    };
    throw ContactSheetException(
      reason,
      statusCode: res.statusCode,
      detail: detail,
    );
  }
}

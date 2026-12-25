import 'dart:io';

import 'package:cullimingo/features/delivery/data/ftp_client.dart';
import 'package:cullimingo/features/delivery/data/sftp_client.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';

/// The kinds of delivery failure the UI can explain in the user's language.
enum DeliveryIssueKind {
  /// No connection to the server ([DeliveryIssue.target] is `host:port`).
  connect,

  /// The TLS handshake failed.
  tls,

  /// The server refused the login.
  login,

  /// The server refused a protocol step ([DeliveryIssue.target]).
  refused,

  /// The remote folder ([DeliveryIssue.target]) could not be created.
  createFolder,

  /// The file ([DeliveryIssue.target]) could not be uploaded.
  upload,

  /// The private key file ([DeliveryIssue.target]) could not be read.
  keyFile,

  /// The connection broke or was closed.
  connectionLost,

  /// The server did not answer in time.
  timeout,
}

/// What a [DeliveryException] is about, for a localized explanation.
class DeliveryIssue {
  /// Creates an issue.
  const DeliveryIssue(this.kind, this.host, {this.target = '', this.cause});

  /// What went wrong.
  final DeliveryIssueKind kind;

  /// The server's hostname.
  final String host;

  /// The address, folder, file or protocol step concerned.
  final String target;

  /// The underlying OS or library error, when there is one.
  final String? cause;
}

/// Base class for everything that can go wrong while delivering files.
/// `FtpException` extends it with the server reply.
class DeliveryException implements Exception {
  /// Creates an exception with a human-readable [message].
  const DeliveryException(this.message, {this.issue});

  /// What went wrong, in English; shown as is when [issue] is null.
  final String message;

  /// The known failure behind it, for a localized message.
  final DeliveryIssue? issue;

  @override
  String toString() => 'DeliveryException: $message';
}

/// One connection to a delivery server, protocol-agnostic: the export upload
/// path only ever talks to this (`BUILD_PLAN.md` §11). Implementations:
/// [FtpClient] (FTP/FTPS) and [SftpDeliveryClient].
abstract interface class DeliveryClient {
  /// Connects and authenticates. Throws [DeliveryException] on refusal.
  Future<void> connect();

  /// Changes into [remoteDir] (relative to the login root), creating missing
  /// components; subsequent uploads land there. Empty = login root.
  Future<void> ensureRemoteDir(String remoteDir);

  /// Uploads the file at [localPath] as [remoteName] in the remote directory.
  Future<void> uploadFile(String localPath, String remoteName);

  /// Tears the connection down (never throws).
  Future<void> close();
}

/// Builds the right client for [server], with the password fetched from the
/// secret store by the caller. [onBadCertificate] is a test hook for the
/// FTPS path's self-signed fixture cert; production callers leave it null.
DeliveryClient createDeliveryClient(
  DeliveryServer server,
  String password, {
  Duration timeout = const Duration(seconds: 20),
  bool Function(X509Certificate certificate)? onBadCertificate,
}) => switch (server.protocol) {
  DeliveryProtocol.ftp || DeliveryProtocol.ftps => FtpClient(
    host: server.host,
    port: server.port,
    username: server.username,
    password: password,
    secure: server.protocol == DeliveryProtocol.ftps,
    timeout: timeout,
    onBadCertificate:
        onBadCertificate ??
        // Per-server opt-in for the self-signed certs agency endpoints love.
        (server.allowSelfSigned ? (_) => true : null),
  ),
  DeliveryProtocol.sftp => SftpDeliveryClient(
    host: server.host,
    port: server.port,
    username: server.username,
    password: password,
    keyFilePath: server.keyFilePath,
    timeout: timeout,
  ),
};

/// Connects, changes into the server's remote dir and disconnects — the
/// Settings "Test connection" button. Returns null on success, otherwise the
/// message to show, worded by [describe] (default: the English message).
Future<String?> testDeliveryConnection(
  DeliveryClient client,
  String remoteDir, {
  String Function(DeliveryException error)? describe,
}) async {
  try {
    await client.connect();
    await client.ensureRemoteDir(remoteDir);
    return null;
  } on DeliveryException catch (e) {
    return describe?.call(e) ?? e.message;
  } on Object catch (e) {
    return '$e';
  } finally {
    await client.close();
  }
}

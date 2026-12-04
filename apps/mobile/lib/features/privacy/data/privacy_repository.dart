import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/logging/sync_logger.dart';
import '../../../data/api/api_client.dart';
import '../../../data/db/app_database.dart';
import '../../../data/secure/secure_store.dart';
import '../domain/consent.dart';

/// Consents, export and account deletion (§10.3, §10.17).
class PrivacyRepository {
  PrivacyRepository({
    required this._db,
    required this._api,
    required this._secure,
    this._log,
    Future<Directory> Function()? exportDirectory,
    this._onWiped,
  }) : _exportDirectory = exportDirectory ?? getTemporaryDirectory;

  final AppDatabase _db;
  final ApiClient _api;
  final SecureStore _secure;
  final SyncLogger? _log;
  final Future<Directory> Function() _exportDirectory;
  final Future<void> Function()? _onWiped;

  /// Records a consent decision locally (append-only) and queues
  /// `POST /me/consents` via the outbox.
  Future<void> setConsent(
    ConsentPurpose purpose,
    bool granted, {
    String version = currentConsentVersion,
  }) async {
    await _db.consentsDao.record(
      purpose: purpose.name,
      version: version,
      granted: granted,
      atMs: clock.now().millisecondsSinceEpoch,
    );
  }

  /// Newest first.
  Stream<List<ConsentRecord>> watchConsentHistory() =>
      _db.consentsDao.watchHistory().map(
        (rows) => rows
            .map(
              (r) => ConsentRecord(
                purpose: ConsentPurpose.values.firstWhere(
                  (p) => p.name == r.purpose,
                  orElse: () => ConsentPurpose.app,
                ),
                version: r.version,
                granted: r.granted,
                at: DateTime.fromMillisecondsSinceEpoch(r.atMs),
              ),
            )
            .toList(),
      );

  /// Latest decision for [purpose] (false when never given).
  Stream<bool> watchConsent(ConsentPurpose purpose) => watchConsentHistory()
      .map(
        (h) =>
            h.where((c) => c.purpose == purpose).firstOrNull?.granted ?? false,
      )
      .distinct();

  /// `GET /me/export` → `onda-export-YYYY-MM-DD.json` in a temp folder; share
  /// the returned file with share_plus.
  Future<File> exportToFile() async {
    final data = await _api.exportMe();
    final dir = await _exportDirectory();
    await dir.create(recursive: true);
    final name =
        'onda-export-${DateFormat('yyyy-MM-dd').format(clock.now())}.json';
    final file = File(p.join(dir.path, name));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    _log?.info('export written: $name');
    return file;
  }

  /// `DELETE /me`, then wipe the local database and secure storage.
  ///
  /// The server call goes first: if it fails nothing local is touched and the
  /// [ApiException] propagates, so the participant can retry instead of being
  /// left with server data they can no longer reach.
  Future<void> deleteAccount() async {
    await _api.deleteMe();
    await _onWiped?.call();
    await _db.wipeAll();
    await _secure.clearAccount();
    _log?.clear();
  }
}

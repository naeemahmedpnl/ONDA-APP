import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

import 'app_database.dart';

/// Result of opening the local store.
class OpenedDatabase {
  const OpenedDatabase(this.db, {required this.encrypted, this.cipherVersion});
  final AppDatabase db;

  /// True when the bundled library is SQLCipher and the key was applied.
  final bool encrypted;
  final String? cipherVersion;
}

/// Opens the app database over SQLCipher (CLAUDE.md §6.1).
///
/// package:sqlite3 3.x ships SQLCipher via build hooks when the pubspec has
/// `hooks: user_defines: sqlite3: source: sqlcipher`; there is no Flutter
/// plugin (`sqlcipher_flutter_libs` is an empty "+eol" stub now).
///
/// [keyHex] is the 32-byte key from secure storage, hex-encoded. It is applied
/// as a *raw* key (`x'…'`) so SQLCipher skips its slow passphrase KDF.
///
/// [keyIsNew] — when the key was just generated but a database file already
/// exists (e.g. secure storage was wiped by an OS restore), the old file can
/// never be decrypted, so it is deleted instead of crashing on every start.
Future<OpenedDatabase> openEncryptedDatabase({
  required String name,
  required String keyHex,
  required bool keyIsNew,
  Future<Directory> Function()? directory,
}) async {
  final dir = await (directory ?? getApplicationSupportDirectory)();
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, '$name.sqlite'));
  if (keyIsNew && await file.exists()) {
    await file.delete();
  }

  Future<AppDatabase> open() async {
    final db = AppDatabase(
      NativeDatabase.createBackgroundConnection(
        file,
        // Runs in the DB isolate, so it may only capture sendable values.
        setup: (CommonDatabase raw) {
          raw.execute("PRAGMA key = \"x'$keyHex'\"");
        },
      ),
    );
    // Touch the schema: with a wrong key SQLCipher fails here
    // ("file is not a database"), not later in a random query.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();
    return db;
  }

  AppDatabase db;
  try {
    db = await open();
  } on Object {
    // Unreadable with this key: start fresh rather than brick the app.
    if (await file.exists()) await file.delete();
    db = await open();
  }

  String? cipherVersion;
  try {
    final rows = await db.customSelect('PRAGMA cipher_version').get();
    if (rows.isNotEmpty) {
      cipherVersion = rows.first.data.values.first?.toString();
    }
  } on Object {
    cipherVersion = null;
  }
  return OpenedDatabase(
    db,
    encrypted: cipherVersion != null && cipherVersion.isNotEmpty,
    cipherVersion: cipherVersion,
  );
}

/// In-memory database for tests and previews.
AppDatabase openMemoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Exposes the executor type for callers that build their own connection.
typedef DbExecutor = QueryExecutor;

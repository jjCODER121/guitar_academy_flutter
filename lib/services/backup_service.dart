import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/db/database.dart';
import 'media_store.dart';

class BackupFormatException implements Exception {
  final String message;
  BackupFormatException(this.message);
  @override
  String toString() => message;
}

/// Резервная копия: все таблицы (сырые строки SQLite) + картинки,
/// упакованные в JSON и сжатые gzip. Формат не зависит от версии Drift.
class BackupService {
  static const format = 'smeta-master-backup';
  static const extension = 'smbak';

  final AppDatabase db;
  final MediaStore media;
  BackupService(this.db, this.media);

  Future<File> createBackupFile() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final t in db.tablesInInsertOrder) {
      final rows = await db.customSelect('SELECT * FROM ${t.actualTableName}').get();
      tables[t.actualTableName] = rows.map((r) => r.data).toList();
    }
    final files = await media.readAll();
    final payload = {
      'format': format,
      'schema': db.schemaVersion,
      'created': DateTime.now().toIso8601String(),
      'tables': tables,
      'media': files.map((k, v) => MapEntry(k, base64Encode(v))),
    };
    final bytes = GZipCodec().encode(utf8.encode(jsonEncode(payload)));
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 16).replaceAll(RegExp(r'[:T]'), '-');
    final file = File(p.join(dir.path, 'smeta_backup_$stamp.$extension'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Полная замена данных содержимым файла. Всё в одной транзакции:
  /// если файл битый — текущие данные не трогаются.
  Future<void> restoreFromFile(File file) async {
    final Map<String, dynamic> payload;
    try {
      final raw = await file.readAsBytes();
      final jsonBytes = _looksGzipped(raw) ? GZipCodec().decode(raw) : raw;
      payload = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupFormatException('bad file');
    }
    if (payload['format'] != format) throw BackupFormatException('wrong format');
    final schema = payload['schema'] as int? ?? 0;
    if (schema > db.schemaVersion) throw BackupFormatException('backup from newer app version');

    final tables = (payload['tables'] as Map<String, dynamic>);
    final ordered = db.tablesInInsertOrder;

    await db.customStatement('PRAGMA foreign_keys = OFF');
    try {
      await db.transaction(() async {
        for (final t in ordered.reversed) {
          await db.customStatement('DELETE FROM ${t.actualTableName}');
        }
        for (final t in ordered) {
          final rows = (tables[t.actualTableName] as List<dynamic>?) ?? const [];
          final known = t.$columns.map((c) => c.$name).toSet();
          for (final r in rows) {
            final row = Map<String, dynamic>.from(r as Map);
            row.removeWhere((k, _) => !known.contains(k)); // столбцы из будущих версий
            if (row.isEmpty) continue;
            final cols = row.keys.toList();
            final sql = 'INSERT INTO ${t.actualTableName} (${cols.join(', ')}) '
                'VALUES (${List.filled(cols.length, '?').join(', ')})';
            await db.customStatement(sql, cols.map((c) => row[c]).toList());
          }
        }
      });
    } finally {
      await db.customStatement('PRAGMA foreign_keys = ON');
    }

    final mediaMap = (payload['media'] as Map<String, dynamic>? ?? const {});
    await media.replaceAll(mediaMap.map((k, v) => MapEntry(k, base64Decode(v as String))));

    db.markTablesUpdated(ordered);
  }

  static bool _looksGzipped(List<int> b) => b.length > 2 && b[0] == 0x1f && b[1] == 0x8b;
}

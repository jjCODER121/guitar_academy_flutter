import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../data/db/database.dart';
import 'media_store.dart';

class BackupFormatException implements Exception {
  final String message;
  BackupFormatException(this.message);
  @override
  String toString() => message;
}

/// Резервная копия: все таблицы + логотип и фото в одном файле (gzip JSON).
/// Восстановление — одной транзакцией: битый файл не испортит текущие данные.
class BackupService {
  static const format = 'smeta-master-backup-v2';
  final AppDatabase db;
  final MediaStore media;
  BackupService(this.db, this.media);

  Future<Uint8List> create() async {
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
    return Uint8List.fromList(GZipCodec().encode(utf8.encode(jsonEncode(payload))));
  }

  String fileName() {
    final n = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    return 'smeta_backup_${n.year}-${two(n.month)}-${two(n.day)}_${two(n.hour)}${two(n.minute)}.smbak';
  }

  Future<void> restore(Uint8List raw) async {
    final Map<String, dynamic> payload;
    try {
      final bytes = raw.length > 2 && raw[0] == 0x1f && raw[1] == 0x8b ? GZipCodec().decode(raw) : raw;
      payload = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupFormatException('bad file');
    }
    if (payload['format'] != format) throw BackupFormatException('wrong format');
    if ((payload['schema'] as int? ?? 0) > db.schemaVersion) throw BackupFormatException('newer version');

    final tables = payload['tables'] as Map<String, dynamic>;
    final ordered = db.tablesInInsertOrder;
    await db.customStatement('PRAGMA foreign_keys = OFF');
    try {
      await db.transaction(() async {
        for (final t in ordered.reversed) {
          await db.customStatement('DELETE FROM ${t.actualTableName}');
        }
        for (final t in ordered) {
          final known = t.$columns.map((c) => c.$name).toSet();
          for (final r in (tables[t.actualTableName] as List<dynamic>? ?? const [])) {
            final row = Map<String, dynamic>.from(r as Map)..removeWhere((k, _) => !known.contains(k));
            if (row.isEmpty) continue;
            final cols = row.keys.toList();
            await db.customStatement(
              'INSERT INTO ${t.actualTableName} (${cols.join(', ')}) VALUES (${List.filled(cols.length, '?').join(', ')})',
              cols.map((c) => row[c]).toList(),
            );
          }
        }
      });
    } finally {
      await db.customStatement('PRAGMA foreign_keys = ON');
    }
    final m = payload['media'] as Map<String, dynamic>? ?? const {};
    await media.replaceAll(m.map((k, v) => MapEntry(k, base64Decode(v as String))));
    db.markTablesUpdated(ordered);
  }
}

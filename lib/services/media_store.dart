import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils/platform.dart';

/// Хранилище картинок (логотип, фото деталей) в папке приложения.
/// В БД пишется только имя файла — так бэкап переносится между телефонами.
class MediaStore {
  Directory? _dir;

  Future<Directory> dir() async {
    if (_dir != null) return _dir!;
    final docs = isDesktop ? await getApplicationSupportDirectory() : await getApplicationDocumentsDirectory();
    final d = Directory(p.join(docs.path, 'media'));
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  /// Копирует файл в хранилище, возвращает новое имя.
  Future<String> importFile(String sourcePath, {String prefix = 'img'}) async {
    final d = await dir();
    final ext = p.extension(sourcePath).toLowerCase();
    final name = '${prefix}_${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    await File(sourcePath).copy(p.join(d.path, name));
    return name;
  }

  /// Сохраняет байты (например, обрезанный логотип) и возвращает имя файла.
  Future<String> writeBytes(List<int> bytes, {String prefix = 'img', String ext = '.png'}) async {
    final d = await dir();
    final name = '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext';
    await File(p.join(d.path, name)).writeAsBytes(bytes, flush: true);
    return name;
  }

  Future<File?> file(String? name) async {
    if (name == null || name.isEmpty) return null;
    final f = File(p.join((await dir()).path, name));
    return await f.exists() ? f : null;
  }

  /// Синхронный путь (для Image.file в виджетах, когда dir уже известен).
  String? pathSync(String? name) {
    if (name == null || _dir == null) return null;
    return p.join(_dir!.path, name);
  }

  Future<void> delete(String? name) async {
    final f = await file(name);
    if (f != null) await f.delete();
  }

  Future<Map<String, List<int>>> readAll() async {
    final d = await dir();
    final result = <String, List<int>>{};
    await for (final e in d.list()) {
      if (e is File) result[p.basename(e.path)] = await e.readAsBytes();
    }
    return result;
  }

  Future<void> replaceAll(Map<String, List<int>> files) async {
    final d = await dir();
    await for (final e in d.list()) {
      if (e is File) await e.delete();
    }
    for (final entry in files.entries) {
      // Защита от путей вида ../../ в чужом файле.
      final safe = p.basename(entry.key);
      await File(p.join(d.path, safe)).writeAsBytes(entry.value);
    }
  }
}

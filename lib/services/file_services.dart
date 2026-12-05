import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/utils/platform.dart';

const pdfMime = 'application/pdf';
const xlsxMime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// Сохранение в «Загрузки» через MediaStore (Android 10+) —
/// реализовано в MainActivity.kt, без лишних разрешений.
class Downloads {
  static const _ch = MethodChannel('smeta/downloads');

  /// Возвращает понятный путь, например «Download/Смета_24_….pdf».
  static Future<String> save(String fileName, Uint8List bytes, String mime) async {
    if (Platform.isAndroid) {
      final where = await _ch.invokeMethod<String>('save', {'name': fileName, 'bytes': bytes, 'mime': mime});
      return where ?? fileName;
    }
    // ПК: папка «Загрузки» пользователя.
    final dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final f = File(p.join(dir.path, fileName));
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }
}

/// Системное меню «Поделиться»: Telegram, WhatsApp, почта…
class ShareFiles {
  /// true — если пользователь не отменил отправку.
  static Future<bool> share(String fileName, Uint8List bytes, String mime, {String? text}) async {
    if (isDesktop) {
      // На ПК: сохраняем в «Загрузки» и открываем папку с выделенным файлом —
      // дальше его можно перетащить в Telegram/WhatsApp или почту.
      final path = await Downloads.save(fileName, bytes, mime);
      if (Platform.isWindows) await Process.run('explorer.exe', ['/select,', path]);
      return false;
    }
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, fileName));
    await f.writeAsBytes(bytes, flush: true);
    final r = await Share.shareXFiles([XFile(f.path, mimeType: mime, name: fileName)], text: text);
    return r.status != ShareResultStatus.dismissed;
  }
}

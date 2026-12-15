import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../core/utils/platform.dart';
import 'media_store.dart';

/// Фото для фотоотчёта: с камеры или из файлов. Уменьшаются до 1600 px
/// по длинной стороне (JPEG) — PDF остаётся лёгким для Telegram/WhatsApp.
class PhotoImport {
  static const maxSide = 1600;

  static bool get hasCamera => !isDesktop;

  static Future<List<String>> camera(MediaStore media) async {
    final x = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: maxSide.toDouble(), maxHeight: maxSide.toDouble(), imageQuality: 82);
    if (x == null) return [];
    return [await _store(media, x.path)];
  }

  static Future<List<String>> files(MediaStore media) async {
    final List<String> paths;
    if (isDesktop) {
      final fs = await openFiles(acceptedTypeGroups: const [
        XTypeGroup(label: 'Фото', extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic', 'JPG', 'JPEG', 'PNG']),
      ]);
      paths = fs.map((f) => f.path).toList();
    } else {
      final xs = await ImagePicker().pickMultiImage(maxWidth: maxSide.toDouble(), maxHeight: maxSide.toDouble(), imageQuality: 82);
      paths = xs.map((x) => x.path).toList();
    }
    final out = <String>[];
    for (final p in paths) {
      out.add(await _store(media, p));
    }
    return out;
  }

  static Future<String> _store(MediaStore media, String path) async {
    final raw = await File(path).readAsBytes();
    final jpg = await compute(_shrink, raw);
    if (jpg == null) return media.importFile(path, prefix: 'photo');
    return media.writeBytes(jpg, prefix: 'photo', ext: '.jpg');
  }

  /// Поворот по EXIF, уменьшение и JPEG 82 %. null — формат не распознан.
  static Uint8List? _shrink(Uint8List raw) {
    final src = img.decodeImage(raw);
    if (src == null) return null;
    var im = img.bakeOrientation(src);
    final long = im.width > im.height ? im.width : im.height;
    if (long > maxSide) {
      im = im.width >= im.height ? img.copyResize(im, width: maxSide) : img.copyResize(im, height: maxSide);
    }
    return Uint8List.fromList(img.encodeJpg(im, quality: 82));
  }
}

import 'dart:io';

import 'package:share_plus/share_plus.dart';

/// Системное меню «Поделиться» (Telegram, WhatsApp, почта, Bluetooth…).
class ShareService {
  static Future<void> shareFile(File file, {String? text, String? mime}) async {
    await Share.shareXFiles(
      [XFile(file.path, mimeType: mime)],
      text: text,
      subject: text,
    );
  }

  static const pdfMime = 'application/pdf';
  static const xlsxMime = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
}

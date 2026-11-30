import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../core/l10n/strings.dart';
import '../data/db/database.dart';

/// Защита вставки «С моей подписью»: отпечаток/PIN телефона или PIN приложения.
class SignGuard {
  static String hashPin(String pin) => sha256.convert(utf8.encode('smeta-master:$pin')).toString();

  /// true — можно вставлять подпись.
  static Future<bool> confirm(BuildContext context, S s, Profile p) async {
    switch (p.signLock) {
      case 'device':
        try {
          return await LocalAuthentication().authenticate(
            localizedReason: s.authReason,
            options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
          );
        } on PlatformException {
          return false;
        }
      case 'pin':
        if (p.pinHash.isEmpty) return true;
        final pin = await askPin(context, s, title: s.enterPin);
        return pin != null && hashPin(pin) == p.pinHash;
      default:
        return true;
    }
  }

  static Future<String?> askPin(BuildContext context, S s, {required String title}) {
    final c = TextEditingController();
    String? err;
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: c,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w700),
            decoration: InputDecoration(errorText: err, counterText: ''),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                if (c.text.length < 4) {
                  set(() => err = s.setPin);
                  return;
                }
                Navigator.pop(ctx, c.text);
              },
              child: Text(s.ok),
            ),
          ],
        ),
      ),
    );
  }
}

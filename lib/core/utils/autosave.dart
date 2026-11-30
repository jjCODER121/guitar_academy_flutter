import 'dart:async';

import 'package:flutter/widgets.dart';

/// Автосохранение текстовых полей: запись через 400 мс после последней
/// буквы, а при звонке, сворачивании или закрытии приложения — сразу.
/// Остальные действия (кол-во, цены, комнаты) пишутся в SQLite мгновенно.
class Autosave {
  final Duration delay;
  Timer? _timer;
  Future<void> Function()? _pending;

  Autosave([this.delay = const Duration(milliseconds: 400)]) {
    AutosaveHub.instance._all.add(this);
  }

  void run(Future<void> Function() action) {
    _pending = action;
    _timer?.cancel();
    _timer = Timer(delay, flush);
  }

  Future<void> flush() async {
    _timer?.cancel();
    final a = _pending;
    _pending = null;
    if (a != null) await a();
  }

  void dispose() {
    flush();
    AutosaveHub.instance._all.remove(this);
  }
}

class AutosaveHub with WidgetsBindingObserver {
  AutosaveHub._();
  static final instance = AutosaveHub._();
  final _all = <Autosave>{};

  void attach() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      for (final a in _all.toList()) {
        a.flush();
      }
    }
  }
}

import 'dart:async';

/// Откладывает действие до паузы во вводе — основа автосохранения.
/// [flush] выполняет отложенное немедленно (при закрытии экрана).
class Debouncer {
  final Duration delay;
  Timer? _timer;
  Future<void> Function()? _pending;

  Debouncer([this.delay = const Duration(milliseconds: 500)]);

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
    // Не теряем последний ввод: сохраняем перед уничтожением.
    flush();
  }
}

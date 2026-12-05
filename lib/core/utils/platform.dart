import 'dart:io';

/// Компьютерная версия (Windows/macOS/Linux): нет камеры и системного «Поделиться» с файлами,
/// данные хранятся в папке приложения, а не в «Документах».
bool get isDesktop => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

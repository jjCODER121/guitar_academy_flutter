import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/retro_theme.dart';
import 'router.dart';
import 'state/providers.dart';

class SmetaMasterApp extends ConsumerWidget {
  const SmetaMasterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    return MaterialApp.router(
      title: s.appTitle,
      debugShowCheckedModeBanner: false,
      theme: RetroTheme.light(),
      darkTheme: RetroTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: appRouter,
      // Системные виджеты (календарь, копировать/вставить) — на русском:
      // таджикской локали во Flutter нет. Тексты приложения переводятся
      // через S (см. core/l10n/strings.dart) независимо от этого.
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

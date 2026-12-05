import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'router.dart';
import 'state/providers.dart';

class SmetaApp extends ConsumerWidget {
  const SmetaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: ref.watch(stringsProvider).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: appRouter,
      // ПК: горизонтальные ленты (комнаты, категории) листаются мышью.
      scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      }),
      // На широком окне интерфейс не растягивается — колонка по центру.
      builder: (context, child) {
        final w = MediaQuery.of(context).size.width;
        if (w <= 760) return child!;
        return ColoredBox(
          color: const Color(0xFF0F1621),
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: ClipRect(child: child)),
          ),
        );
      },
      // Системные виджеты — на русском (таджикской локали во Flutter нет);
      // тексты приложения переводятся через S.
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

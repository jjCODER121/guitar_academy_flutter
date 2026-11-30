import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/db/database.dart';
import 'services/media_store.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  final db = AppDatabase();
  final media = MediaStore();
  await media.dir(); // создаём папку заранее, чтобы pathSync работал сразу

  runApp(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      mediaStoreProvider.overrideWithValue(media),
    ],
    child: const SmetaMasterApp(),
  ));
}

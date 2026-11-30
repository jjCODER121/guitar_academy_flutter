import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/utils/autosave.dart';
import 'data/db/database.dart';
import 'services/media_store.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  AutosaveHub.instance.attach();

  final media = MediaStore();
  await media.dir();

  runApp(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(AppDatabase()),
      mediaProvider.overrideWithValue(media),
    ],
    child: const SmetaApp(),
  ));
}

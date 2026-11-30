import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/db/database.dart';
import '../../../state/providers.dart';
import '../../widgets/retro_widgets.dart';

/// «Ещё»: профиль, резервная копия, язык и тема.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final repo = ref.read(profileRepoProvider);
    final media = ref.watch(mediaStoreProvider);

    Widget bigTile(IconData icon, String title, String? subtitle, VoidCallback onTap) => Card(
          child: ListTile(
            minVerticalPadding: 14,
            leading: Icon(icon, size: 34, color: Theme.of(context).colorScheme.primary),
            title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            subtitle: subtitle == null ? null : Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.more)),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
        Card(
          child: ListTile(
            minVerticalPadding: 14,
            leading: PhotoThumb(path: media.pathSync(profile?.logoFile), size: 52, fallback: Icons.engineering),
            title: Text(
              [profile?.company, profile?.masterName].whereType<String>().firstWhere((x) => x.isNotEmpty, orElse: () => s.profile),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            subtitle: Text([profile?.phone ?? '', profile?.telegram ?? ''].where((x) => x.isNotEmpty).join(' · ')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/profile'),
          ),
        ),
        bigTile(Icons.backup, s.backup, null, () => context.push('/backup')),
        SectionHeader(s.language),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ru', label: Text('Русский')),
              ButtonSegment(value: 'tg', label: Text('Тоҷикӣ')),
            ],
            selected: {profile?.language ?? 'ru'},
            showSelectedIcon: false,
            onSelectionChanged: (v) => repo.update(ProfilesCompanion(language: Value(v.first))),
          ),
        ),
        SectionHeader(s.theme),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'system', label: Text(s.themeSystem), icon: const Icon(Icons.brightness_auto)),
              ButtonSegment(value: 'light', label: Text(s.themeLight), icon: const Icon(Icons.light_mode)),
              ButtonSegment(value: 'dark', label: Text(s.themeDark), icon: const Icon(Icons.dark_mode)),
            ],
            selected: {profile?.themeMode ?? 'system'},
            showSelectedIcon: false,
            onSelectionChanged: (v) => repo.update(ProfilesCompanion(themeMode: Value(v.first))),
          ),
        ),
        const SizedBox(height: 24),
        Center(child: Text('${s.appTitle} 1.0 · offline', style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}

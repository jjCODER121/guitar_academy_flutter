import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/db/database.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import 'handover_widgets.dart';

/// Фото: группы с заголовком и сеткой — в фотоотчёте в этом же порядке.
class PhotosTab extends ConsumerWidget {
  final int estimateId;
  const PhotosTab({super.key, required this.estimateId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final groups = ref.watch(photoGroupsProvider(estimateId)).valueOrNull ?? const <PhotoGroup>[];
    final photos = ref.watch(photosProvider(estimateId)).valueOrNull ?? const <Photo>[];
    final media = ref.watch(mediaProvider);
    final repo = ref.read(handoverRepo);

    Future<void> addGroup() async {
      final used = groups.map((g) => g.title).toSet();
      final title = await textPrompt(context, s,
          title: s.h('groupTitle'),
          suggestions: [for (final k in ['groupSuggest1', 'groupSuggest2', 'groupSuggest3', 'groupSuggest4']) s.h(k)]
              .where((x) => !used.contains(x))
              .toList());
      if (title == null) return;
      final gid = await repo.addGroup(estimateId, title);
      if (context.mounted) await context.push('/estimate/$estimateId/handover/group/$gid');
    }

    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
      Text(s.h('photosHint'), style: TextStyle(fontSize: 13, color: c.muted)),
      const SizedBox(height: 10),
      for (var gi = 0; gi < groups.length; gi++) ...[
        Builder(builder: (context) {
          final g = groups[gi];
          final ps = photos.where((p) => p.groupId == g.id).toList();
          final n = g.grid.clamp(1, 4);
          return Material(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.push('/estimate/$estimateId/handover/group/${g.id}'),
              onLongPress: () => _groupMenu(context, ref, g, groups, gi),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(g.title.isEmpty ? '—' : g.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                        Text(s.hPhotos(ps.length), style: TextStyle(fontSize: 12.5, color: c.muted)),
                      ]),
                    ),
                    ActionChip(
                      label: Text(s.hGrid(n)),
                      onPressed: () => repo.updateGroup(g, grid: n % 4 + 1),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  if (ps.isEmpty)
                    Container(
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.chipBg, borderRadius: BorderRadius.circular(10)),
                      child: Text(s.h('noPhotos'), style: TextStyle(color: c.muted)),
                    )
                  else
                    GridPreview(
                      files: [for (final p in ps.take(n * 2)) media.pathSync(p.file)],
                      columns: n,
                    ),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
      ],
      DashedAdd(label: s.h('addGroup'), onTap: addGroup, height: 56),
    ]);
  }

  Future<void> _groupMenu(BuildContext context, WidgetRef ref, PhotoGroup g, List<PhotoGroup> groups, int i) async {
    final s = ref.read(stringsProvider);
    final repo = ref.read(handoverRepo);
    final a = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (i > 0) ListTile(leading: const Icon(Icons.arrow_upward), title: Text(s.h('moveUp')), onTap: () => Navigator.pop(ctx, 'up')),
          if (i < groups.length - 1)
            ListTile(leading: const Icon(Icons.arrow_downward), title: Text(s.h('moveDown')), onTap: () => Navigator.pop(ctx, 'down')),
          ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
            title: Text(s.delete),
            onTap: () => Navigator.pop(ctx, 'd'),
          ),
        ]),
      ),
    );
    if (!context.mounted || a == null) return;
    if (a == 'up' || a == 'down') {
      final list = [...groups];
      final j = a == 'up' ? i - 1 : i + 1;
      final x = list.removeAt(i);
      list.insert(j, x);
      await repo.moveGroup(g.estimateId, list);
    } else if (a == 'd' && await confirmDialog(context, s, s.h('deleteGroupQ'))) {
      final files = await repo.deleteGroup(g);
      final media = ref.read(mediaProvider);
      for (final f in files) {
        await media.delete(f);
      }
    }
  }
}

/// Превью сетки: как группа будет выглядеть в документе.
class GridPreview extends StatelessWidget {
  final List<String?> files;
  final int columns;
  final double gap;
  const GridPreview({super.key, required this.files, required this.columns, this.gap = 6});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ratio = columns == 1 ? 1 / 0.62 : 1 / 0.75;
    final rows = <Widget>[];
    for (var i = 0; i < files.length; i += columns) {
      rows.add(Padding(
        padding: EdgeInsets.only(bottom: i + columns < files.length ? gap : 0),
        child: Row(children: [
          for (var j = 0; j < columns; j++) ...[
            if (j > 0) SizedBox(width: gap),
            Expanded(
              child: AspectRatio(
                aspectRatio: ratio,
                child: i + j < files.length
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _Thumb(files[i + j], c),
                      )
                    : const SizedBox(),
              ),
            ),
          ],
        ]),
      ));
    }
    return Column(children: rows);
  }
}

class _Thumb extends StatelessWidget {
  final String? path;
  final AppColors c;
  const _Thumb(this.path, this.c);

  @override
  Widget build(BuildContext context) {
    final f = path == null ? null : File(path!);
    if (f == null || !f.existsSync()) {
      return Container(color: c.chipBg, child: Icon(Icons.photo_camera_outlined, color: c.muted));
    }
    return Image.file(f, fit: BoxFit.cover, cacheWidth: 600, gaplessPlayback: true);
  }
}

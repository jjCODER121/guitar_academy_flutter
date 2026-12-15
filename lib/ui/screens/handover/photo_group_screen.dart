import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/db/database.dart';
import '../../../services/photo_import.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import 'handover_widgets.dart';
import 'photos_tab.dart';

/// Группа фото: заголовок над фото, сетка (1 крупное / 2 / 3 / 4 в ряд),
/// фото с камеры или из файлов и превью, как будет в документе.
class PhotoGroupScreen extends ConsumerStatefulWidget {
  final int estimateId;
  final int groupId;
  const PhotoGroupScreen({super.key, required this.estimateId, required this.groupId});

  @override
  ConsumerState<PhotoGroupScreen> createState() => _PhotoGroupScreenState();
}

class _PhotoGroupScreenState extends ConsumerState<PhotoGroupScreen> {
  final _title = TextEditingController();
  bool _loaded = false;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _add(PhotoGroup g, bool camera) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final media = ref.read(mediaProvider);
      final files = camera ? await PhotoImport.camera(media) : await PhotoImport.files(media);
      for (final f in files) {
        await ref.read(handoverRepo).addPhoto(g, f);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(PhotoGroup g) async {
    final s = ref.read(stringsProvider);
    if (!await confirmDialog(context, s, s.h('deleteGroupQ'))) return;
    final files = await ref.read(handoverRepo).deleteGroup(g);
    final media = ref.read(mediaProvider);
    for (final f in files) {
      await media.delete(f);
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final g = ref.watch(photoGroupProvider(widget.groupId)).valueOrNull;
    final all = ref.watch(photosProvider(widget.estimateId)).valueOrNull ?? const <Photo>[];
    final media = ref.watch(mediaProvider);
    final e = ref.watch(estimateProvider(widget.estimateId)).valueOrNull;
    if (g == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_loaded) {
      _title.text = g.title;
      _loaded = true;
    }
    final ps = all.where((p) => p.groupId == g.id).toList();
    final repo = ref.read(handoverRepo);
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.h('group')),
          if (e != null)
            Text('${s.h('docPhoto')} · ${s.estimateNo} ${e.number}',
                style: TextStyle(fontSize: 12.5, color: c.onNavyMuted, fontWeight: FontWeight.w400)),
        ]),
        actions: [IconButton(tooltip: s.delete, icon: const Icon(Icons.delete_outline), onPressed: () => _delete(g))],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
            Text(s.h('groupTitle'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
            const SizedBox(height: 5),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              decoration: InputDecoration(hintText: s.h('groupTitleHint')),
              onChanged: (v) => repo.updateGroup(g, title: v.trim()),
            ),
            const SizedBox(height: 14),
            Text(s.h('grid'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
            const SizedBox(height: 6),
            Row(children: [
              for (var n = 1; n <= 4; n++) ...[
                if (n > 1) const SizedBox(width: 8),
                Expanded(child: _GridOption(n: n, label: s.hGrid(n), selected: g.grid == n, onTap: () => repo.updateGroup(g, grid: n))),
              ],
            ]),
            const SizedBox(height: 14),
            Text(s.h('photosInGroup'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 4 / 3,
              children: [
                for (final p in ps)
                  Stack(fit: StackFit.expand, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(File(media.pathSync(p.file) ?? ''), fit: BoxFit.cover, cacheWidth: 400, gaplessPlayback: true,
                          errorBuilder: (_, __, ___) => Container(color: c.chipBg)),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: const Color(0xCC13294B),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () async {
                            await repo.deletePhoto(g, p);
                            await media.delete(p.file);
                          },
                          child: const Padding(padding: EdgeInsets.all(5), child: Icon(Icons.close, size: 16, color: Colors.white)),
                        ),
                      ),
                    ),
                  ]),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _busy ? null : () => _add(g, false),
                  child: CustomPaint(
                    painter: DashedBorder(c.muted, radius: 10),
                    child: Center(
                      child: _busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                          : Column(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.add_photo_alternate_outlined, color: c.muted),
                              Text(s.h('morePhotos'), style: TextStyle(fontSize: 12, color: c.muted)),
                            ]),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(children: [
              if (PhotoImport.hasCamera) ...[
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
                    onPressed: _busy ? null : () => _add(g, true),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(s.h('camera')),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52), foregroundColor: primary),
                  onPressed: _busy ? null : () => _add(g, false),
                  icon: const Icon(Icons.image_outlined),
                  label: Text(s.h('fromFiles')),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Text(s.h('howInDoc'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.only(bottom: 4),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF13294B), width: 1))),
                  child: Text(_title.text.trim().isEmpty ? s.h('photoTitle') : _title.text.trim(),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF13294B))),
                ),
                GridPreview(
                  files: ps.isEmpty
                      ? List<String?>.filled(g.grid.clamp(1, 4), null)
                      : [for (final p in ps) media.pathSync(p.file)],
                  columns: g.grid.clamp(1, 4),
                  gap: 5,
                ),
              ]),
            ),
          ]),
        ),
        BottomPanel(
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 54)),
              onPressed: () => context.pop(),
              child: Text(s.h('done')),
            ),
          ),
        ),
      ]),
    );
  }
}

class _GridOption extends StatelessWidget {
  final int n;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _GridOption({required this.n, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = selected ? Colors.white : c.navy;
    return Material(
      color: selected ? c.navy : c.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 78,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: selected ? c.navy : c.border)),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(
              height: 22,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < n; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Container(
                    width: n == 1 ? 34 : (n == 2 ? 16 : (n == 3 ? 11 : 8)),
                    height: n == 1 ? 22 : 14,
                    decoration: BoxDecoration(color: selected ? Colors.white70 : c.navy, borderRadius: BorderRadius.circular(2)),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 6),
            FittedBox(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg))),
          ]),
        ),
      ),
    );
  }
}

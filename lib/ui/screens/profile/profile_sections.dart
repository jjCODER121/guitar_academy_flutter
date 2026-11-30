import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/db/database.dart';
import '../../../domain/conditions.dart';
import '../../../services/sign_guard.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import 'signature_screens.dart';

/// Диалог текста условия с кнопками подстановок.
Future<String?> conditionDialog(BuildContext context, S s, {String initial = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.condition),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: c,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final p in Conditions.placeholders)
              ActionChip(
                label: Text(p),
                onPressed: () {
                  final sel = c.selection;
                  final at = sel.isValid ? sel.start : c.text.length;
                  c.text = c.text.replaceRange(at, sel.isValid ? sel.end : at, p);
                  c.selection = TextSelection.collapsed(offset: at + p.length);
                },
              ),
          ]),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim().isEmpty ? null : c.text.trim()),
          child: Text(s.ok),
        ),
      ],
    ),
  );
}

/// Шаблон условий: добавить, изменить, удалить, перетащить.
class ConditionsTemplateCard extends ConsumerWidget {
  const ConditionsTemplateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final p = ref.watch(profileProvider).valueOrNull;
    if (p == null) return const SizedBox();
    final items = Conditions.parseTemplate(p.conditionsJson, s.defaultConditions);
    final repo = ref.read(profileRepo);
    Future<void> save(List<String> list) =>
        repo.update(ProfilesCompanion(conditionsJson: Value(Conditions.encodeTemplate(list))));

    return SectionCard(title: s.condTemplate, children: [
      Text(s.condTemplateHint, style: TextStyle(fontSize: 12, color: c.muted)),
      const SizedBox(height: 8),
      ReorderableListView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        onReorder: (from, to) {
          final list = [...items];
          if (to > from) to--;
          list.insert(to, list.removeAt(from));
          save(list);
        },
        children: [
          for (var i = 0; i < items.length; i++)
            Material(
              key: ValueKey('cond-$i-${items[i]}'),
              color: c.card,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ReorderableDragStartListener(
                  index: i,
                  child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_indicator)),
                ),
                title: Text(items[i], style: const TextStyle(fontSize: 14)),
                onTap: () async {
                  final t = await conditionDialog(context, s, initial: items[i]);
                  if (t != null) save([...items]..[i] = t);
                },
                trailing: IconButton(
                  tooltip: s.delete,
                  icon: Icon(Icons.delete_outline, color: c.muted),
                  onPressed: () => save([...items]..removeAt(i)),
                ),
              ),
            ),
        ],
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () async {
            final t = await conditionDialog(context, s);
            if (t != null) save([...items, t]);
          },
          child: Text(s.addCondition),
        ),
      ),
    ]);
  }
}

/// Подпись мастера, печать и защита вставки подписи.
class SignatureCard extends ConsumerWidget {
  const SignatureCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final p = ref.watch(profileProvider).valueOrNull;
    if (p == null) return const SizedBox();
    final media = ref.watch(mediaProvider);
    final repo = ref.read(profileRepo);

    Future<void> store(Uint8List? png, {required bool stamp}) async {
      if (png == null) return;
      final name = await media.writeBytes(png, prefix: stamp ? 'stamp' : 'sign', ext: '.png');
      final old = stamp ? p.stampFile : p.signatureFile;
      await repo.update(stamp ? ProfilesCompanion(stampFile: Value(name)) : ProfilesCompanion(signatureFile: Value(name)));
      await media.delete(old);
    }

    Future<void> remove({required bool stamp}) async {
      final old = stamp ? p.stampFile : p.signatureFile;
      await repo.update(stamp ? const ProfilesCompanion(stampFile: Value(null)) : const ProfilesCompanion(signatureFile: Value(null)));
      await media.delete(old);
    }

    Widget preview(String? file, double h) {
      final path = media.pathSync(file);
      final has = path != null && File(path).existsSync();
      return Container(
        height: h,
        width: double.infinity,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
        padding: const EdgeInsets.all(8),
        child: has ? Image.file(File(path), fit: BoxFit.contain) : Icon(Icons.draw_outlined, color: c.muted, size: 32),
      );
    }

    return Column(children: [
      SectionCard(title: s.mySignature, children: [
        preview(p.signatureFile, 90),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
            icon: const Icon(Icons.gesture),
            label: Text(s.draw),
            onPressed: () async {
              final png = await Navigator.push<Uint8List>(
                context,
                MaterialPageRoute(builder: (_) => SignatureCaptureScreen(s: s, title: s.mySignature)),
              );
              await store(png, stamp: false);
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(s.fromPhoto),
            onPressed: () async => store(await inkFromPhoto(context, s, stamp: false), stamp: false),
          ),
          if (p.signatureFile != null)
            OutlinedButton(onPressed: () => remove(stamp: false), child: Text(s.remove)),
        ]),
      ]),
      const SizedBox(height: 14),
      SectionCard(title: s.myStamp, children: [
        preview(p.stampFile, 110),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(s.fromPhoto),
            onPressed: () async => store(await inkFromPhoto(context, s, stamp: true), stamp: true),
          ),
          if (p.stampFile != null) OutlinedButton(onPressed: () => remove(stamp: true), child: Text(s.remove)),
        ]),
      ]),
      const SizedBox(height: 14),
      SectionCard(title: s.signProtection, children: [
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'none', label: Text(s.protNone)),
            ButtonSegment(value: 'device', label: Text(s.protDevice)),
            ButtonSegment(value: 'pin', label: Text(s.protPin)),
          ],
          selected: {p.signLock},
          showSelectedIcon: false,
          onSelectionChanged: (v) async {
            final mode = v.first;
            // Сменить или снять защиту можно только после подтверждения текущей.
            if (!await SignGuard.confirm(context, s, p)) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.authFailed)));
              return;
            }
            if (mode == 'pin') {
              if (!context.mounted) return;
              final pin = await SignGuard.askPin(context, s, title: s.setPin);
              if (pin == null) return;
              await repo.update(ProfilesCompanion(signLock: const Value('pin'), pinHash: Value(SignGuard.hashPin(pin))));
            } else {
              await repo.update(ProfilesCompanion(signLock: Value(mode)));
            }
          },
        ),
        const SizedBox(height: 8),
        Text(s.storedLocally, style: TextStyle(fontSize: 12, color: c.muted)),
      ]),
    ]);
  }
}


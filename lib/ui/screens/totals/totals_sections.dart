import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/db/database.dart';
import '../../../domain/conditions.dart';
import '../../../services/sign_guard.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../profile/profile_sections.dart' show conditionDialog;

CondValues condValuesOf(Profile p, Estimate e) => CondValues(
      priceDays: p.priceValidDays,
      warrantyMonths: p.warrantyMonths,
      advancePercent: e.advancePercent,
      workTerm: e.workTerm,
    );

/// Условия этой сметы: переключатель у каждого пункта и своё условие.
/// Шаблон в профиле при этом не меняется.
class EstimateConditionsCard extends ConsumerWidget {
  final Estimate estimate;
  const EstimateConditionsCard({super.key, required this.estimate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final p = ref.watch(profileProvider).valueOrNull;
    if (p == null) return const SizedBox();
    final e = estimate;
    final items = Conditions.forEstimate(e.conditionsJson, Conditions.parseTemplate(p.conditionsJson, s.defaultConditions));
    final values = condValuesOf(p, e);
    final locked = e.locked;
    Future<void> save(List<CondItem> list) => ref
        .read(estimatesRepo)
        .update(e.id, EstimatesCompanion(conditionsJson: Value(Conditions.encodeEstimate(list))));

    return SectionCard(title: s.conditions.toUpperCase(), children: [
      Text(s.condTemplateNote, style: TextStyle(fontSize: 12, color: c.muted)),
      for (var i = 0; i < items.length; i++)
        Row(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                Conditions.render(items[i].text, values) ?? items[i].text,
                style: TextStyle(fontSize: 14, color: items[i].on ? c.text : c.muted),
              ),
            ),
          ),
          if (items[i].own && !locked)
            IconButton(
              tooltip: s.delete,
              icon: Icon(Icons.delete_outline, color: c.muted),
              onPressed: () => save([...items]..removeAt(i)),
            ),
          Switch(
            value: items[i].on,
            onChanged: locked ? null : (v) => save([...items]..[i] = items[i].copyWith(on: v)),
          ),
        ]),
      if (!locked)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () async {
              final t = await conditionDialog(context, s);
              if (t != null) await save([...items, CondItem(t, own: true)]);
            },
            child: Text(s.ownCondition),
          ),
        ),
    ]);
  }
}

/// Подписи: без подписей / пустые линии / с моей подписью; печать; подпись заказчика.
class EstimateSignaturesCard extends ConsumerWidget {
  final Estimate estimate;
  const EstimateSignaturesCard({super.key, required this.estimate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final p = ref.watch(profileProvider).valueOrNull;
    if (p == null) return const SizedBox();
    final e = estimate;
    final locked = e.locked;
    final repo = ref.read(estimatesRepo);
    Future<void> set(EstimatesCompanion d) => repo.update(e.id, d);

    return SectionCard(title: s.signatures.toUpperCase(), children: [
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'none', label: Text(s.signNone, textAlign: TextAlign.center)),
          ButtonSegment(value: 'lines', label: Text(s.signLines, textAlign: TextAlign.center)),
          ButtonSegment(value: 'mine', label: Text(s.signMine, textAlign: TextAlign.center)),
        ],
        selected: {e.signMode},
        showSelectedIcon: false,
        onSelectionChanged: locked
            ? null
            : (v) async {
                final mode = v.first;
                if (mode == 'mine') {
                  if (p.signatureFile == null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.noSignature)));
                    return;
                  }
                  // Вставка подписи — только после отпечатка или PIN (если включено в профиле).
                  if (!await SignGuard.confirm(context, s, p)) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.authFailed)));
                    return;
                  }
                }
                await set(EstimatesCompanion(signMode: Value(mode)));
              },
      ),
      const SizedBox(height: 6),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(s.stamp),
        subtitle: p.stampFile == null ? Text(s.noSignature, style: TextStyle(fontSize: 12, color: c.muted)) : null,
        value: e.showStamp && p.stampFile != null,
        onChanged: locked || p.stampFile == null || e.signMode == 'none'
            ? null
            : (v) => set(EstimatesCompanion(showStamp: Value(v))),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(s.customerSignature),
        value: e.customerSign,
        onChanged: locked || e.signMode == 'none' ? null : (v) => set(EstimatesCompanion(customerSign: Value(v))),
      ),
    ]);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../domain/handover.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import 'handover_widgets.dart';

/// Материалы: кто закупил, остатки заказчику, переданные документы.
class MaterialsTab extends ConsumerWidget {
  final int estimateId;
  final bool readOnly;
  const MaterialsTab({super.key, required this.estimateId, this.readOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(estimateId)).valueOrNull;
    final lines = ref.watch(allLinesProvider(estimateId)).valueOrNull ?? const <EstimateLine>[];
    if (e == null) return const SizedBox();
    final repo = ref.read(handoverRepo);
    final mats = lines.where((l) => l.kind == ItemKind.part && l.partPrice > 0 && factQty(l) > 0).toList();
    final leftovers = decodeLeftovers(e.leftoversJson);
    final docs = decodeDocs(e.docsHandedJson);

    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      CapsTitle(s.h('whoBought')),
      if (mats.isEmpty) Text(s.h('noMaterials'), style: TextStyle(color: c.muted)),
      for (final l in mats) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(color: l.byCustomer ? c.warnBg : c.card, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  l.byCustomer
                      ? s.h('customerMaterial')
                      : '${Qty.format(factQty(l))} ${l.unit} × ${Money.format(l.partPrice)} = ${Money.format(Money.mul(l.partPrice, factQty(l)))}',
                  style: TextStyle(fontSize: 12.5, color: l.byCustomer ? c.serviceText : c.muted),
                ),
              ]),
            ),
            const SizedBox(width: 6),
            _WhoToggle(
              master: s.h('master'),
              customer: s.h('customerShort'),
              byCustomer: l.byCustomer,
              onChanged: readOnly ? null : (v) => repo.setByCustomer(l, v),
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ],
      CapsTitle(s.h('leftovers')),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < leftovers.length; i++)
            InputChip(
              label: Text(leftovers[i]),
              onDeleted: readOnly
                  ? null
                  : () => repo.setJson(estimateId, leftovers: encodeLeftovers([...leftovers]..removeAt(i))),
            ),
          if (!readOnly)
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: Text(s.add),
              onPressed: () async {
                final v = await textPrompt(context, s, title: s.h('leftoverAdd'));
                if (v != null) await repo.setJson(estimateId, leftovers: encodeLeftovers([...leftovers, v]));
              },
            ),
        ]),
      ),
      CapsTitle(s.h('docsHanded')),
      Container(
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          for (var i = 0; i < docs.length; i++)
            CheckboxListTile(
              value: docs[i].on,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(docs[i].text),
              onChanged: readOnly
                  ? null
                  : (v) {
                      final list = [...docs];
                      list[i] = HandedDoc(docs[i].text, v ?? false);
                      repo.setJson(estimateId, docs: encodeDocs(list));
                    },
              secondary: readOnly
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close, color: c.muted),
                      onPressed: () => repo.setJson(estimateId, docs: encodeDocs([...docs]..removeAt(i))),
                    ),
            ),
          if (!readOnly)
            ListTile(
              leading: Icon(Icons.add, color: Theme.of(context).colorScheme.primary),
              title: Text(s.h('docAdd'), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
              onTap: () async {
                final used = docs.map((d) => d.text).toSet();
                final v = await textPrompt(context, s,
                    title: s.h('docAdd'),
                    suggestions: [for (final k in ['docSuggest1', 'docSuggest2', 'docSuggest3', 'docSuggest4']) s.h(k)]
                        .where((x) => !used.contains(x))
                        .toList());
                if (v != null) await repo.setJson(estimateId, docs: encodeDocs([...docs, HandedDoc(v, true)]));
              },
            ),
        ]),
      ),
    ]);
  }
}

/// Переключатель «мастер / заказчик».
class _WhoToggle extends StatelessWidget {
  final String master, customer;
  final bool byCustomer;
  final ValueChanged<bool>? onChanged;
  const _WhoToggle({required this.master, required this.customer, required this.byCustomer, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget seg(String t, bool sel, Color selBg, Color selFg, bool v) => InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onChanged == null ? null : () => onChanged!(v),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(color: sel ? selBg : Colors.transparent, borderRadius: BorderRadius.circular(9)),
            child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sel ? selFg : c.muted)),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.chipBg, borderRadius: BorderRadius.circular(11)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg(master, !byCustomer, c.navy, Colors.white, false),
        seg(customer, byCustomer, c.orange, c.onOrange, true),
      ]),
    );
  }
}

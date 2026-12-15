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
import 'handover_widgets.dart';

/// Гарантия по позициям: срок и дата окончания. По умолчанию — срок из профиля.
class WarrantyTab extends ConsumerWidget {
  final int estimateId;
  final bool readOnly;
  const WarrantyTab({super.key, required this.estimateId, this.readOnly = false});

  static const choices = [0, 3, 6, 12, 24, 36, 60];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(estimateId)).valueOrNull;
    final p = ref.watch(profileProvider).valueOrNull;
    final lines = ref.watch(allLinesProvider(estimateId)).valueOrNull ?? const <EstimateLine>[];
    if (e == null || p == null) return const SizedBox();
    final from = e.handoverAt ?? DateTime.now();
    final items = lines.where((l) => l.kind != ItemKind.extra && factQty(l) > 0).toList();
    final withW = items.where((l) => warrantyOf(l, p.warrantyMonths) > 0).length;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
      Text(s.h('warrantyHint'), style: TextStyle(fontSize: 13, color: c.muted)),
      CapsTitle('${s.h('warrantyItems')}: $withW'),
      for (final l in items) ...[
        Builder(builder: (context) {
          final m = warrantyOf(l, p.warrantyMonths);
          return Material(
            color: c.card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: readOnly ? null : () => _choose(context, ref, l, m),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      if (m > 0)
                        Text('${s.h('warrantyUntil')} ${formatDate(warrantyUntil(from, m))}',
                            style: TextStyle(fontSize: 12.5, color: c.muted)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: m > 0 ? c.chipBg : c.warnBg, borderRadius: BorderRadius.circular(9)),
                    child: Text(s.hMonths(m),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: m > 0 ? c.partText : c.serviceText)),
                  ),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
      ],
    ]);
  }

  Future<void> _choose(BuildContext context, WidgetRef ref, EstimateLine l, int current) async {
    final s = ref.read(stringsProvider);
    final v = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700))),
            for (final m in choices)
              ListTile(
                title: Text(s.hMonths(m)),
                trailing: m == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, m),
              ),
          ]),
        ),
      ),
    );
    if (v != null) await ref.read(handoverRepo).setWarranty(l, v);
  }
}

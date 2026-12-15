import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../domain/handover.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import 'handover_widgets.dart';

/// Факт выполнения: у каждой позиции «по смете» и −/+ для факта.
/// Изменённые и добавленные сверх сметы подсвечены.
class FactTab extends ConsumerWidget {
  final int estimateId;
  final bool readOnly;
  const FactTab({super.key, required this.estimateId, this.readOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final rooms = ref.watch(roomsProvider(estimateId)).valueOrNull ?? const <Room>[];
    final lines = ref.watch(allLinesProvider(estimateId)).valueOrNull ?? const <EstimateLine>[];
    final sum = ref.watch(handoverSummaryProvider(estimateId));
    final e = ref.watch(estimateProvider(estimateId)).valueOrNull;
    if (e == null) return const SizedBox();

    final groups = <(String, List<EstimateLine>)>[
      for (final r in rooms) (r.name, lines.where((l) => l.roomId == r.id && l.kind != ItemKind.extra).toList()),
      (s.extras, lines.where((l) => l.kind == ItemKind.extra).toList()),
    ];
    // В «Только детали» строки-работы не входят в документ.
    bool shown(EstimateLine l) => !(e.docKind == DocKind.partsOnly && l.kind == ItemKind.work);
    final diff = sum?.diff ?? 0;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
      Row(children: [
        Expanded(child: StatTile(label: s.h('byEstimate'), value: Money.format(sum?.estimate.total ?? 0))),
        const SizedBox(width: 8),
        Expanded(child: StatTile(label: s.h('byFact'), value: Money.format(sum?.fact.total ?? 0))),
        const SizedBox(width: 8),
        Expanded(
          child: StatTile(
            label: s.h('difference'),
            value: diff == 0 ? '0' : '${diff > 0 ? '+' : '−'}${Money.format(diff.abs())}',
            accent: diff != 0,
          ),
        ),
      ]),
      for (final g in groups)
        if (g.$2.where(shown).isNotEmpty) ...[
          CapsTitle(g.$1),
          for (final l in g.$2.where(shown)) ...[
            _FactCard(line: l, s: s, readOnly: readOnly),
            const SizedBox(height: 8),
          ],
        ],
      const SizedBox(height: 8),
      if (!readOnly) DashedAdd(label: s.h('addOver'), onTap: () => _addOver(context, s, rooms)),
    ]);
  }

  Future<void> _addOver(BuildContext context, S s, List<Room> rooms) async {
    if (rooms.isEmpty) return;
    var room = rooms.first;
    if (rooms.length > 1) {
      final r = await showModalBottomSheet<Room>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(s.h('overHint'), style: const TextStyle(fontWeight: FontWeight.w700))),
            for (final r in rooms)
              ListTile(leading: const Icon(Icons.meeting_room_outlined), title: Text(r.name), onTap: () => Navigator.pop(ctx, r)),
          ]),
        ),
      );
      if (r == null) return;
      room = r;
    }
    if (context.mounted) await context.push('/estimate/$estimateId/add?room=${room.id}&over=1');
  }
}

class _FactCard extends ConsumerWidget {
  final EstimateLine line;
  final S s;
  final bool readOnly;
  const _FactCard({required this.line, required this.s, required this.readOnly});

  int get _step => (line.unit == 'м' || line.unit == 'м²') ? 500 : 1000;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final fact = factQty(line);
    final changed = factChanged(line);
    final repo = ref.read(handoverRepo);
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';

    final String sub;
    if (line.overEstimate) {
      final price = line.partPrice + (line.kind == ItemKind.extra ? 0 : line.servicePrice);
      sub = '${Money.format(price)} $cur / ${line.unit}';
    } else if (fact == line.qtyMilli) {
      sub = '${s.h('estimateQty')} ${Qty.format(line.qtyMilli)} ${line.unit} · ${s.h('asEstimate')}';
    } else {
      sub = '${s.h('estimateQty')} ${Qty.format(line.qtyMilli)} ${line.unit} · ${s.h('factQty')} ${Qty.format(fact)} ${line.unit}';
    }

    Future<void> setQty(int v) => repo.setFact(line, v < 0 ? 0 : v);

    final card = Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(color: changed ? c.warnBg : c.card, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(line.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            if (line.overEstimate) ...[const SizedBox(height: 3), OverBadge(s.h('overBadge'))],
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 12.5, color: changed ? c.serviceText : c.muted)),
          ]),
        ),
        const SizedBox(width: 6),
        if (readOnly)
          Text('${Qty.format(fact)} ${line.unit}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))
        else
          _MiniStepper(
            value: Qty.format(fact),
            onMinus: () => setQty(fact - _step),
            onPlus: () => setQty(fact + _step),
            onTap: () async {
              final v = await numberPrompt(context, s,
                  title: line.name, initial: Qty.format(fact), parse: Qty.parse, suffix: line.unit);
              if (v != null) await setQty(v);
            },
          ),
      ]),
    );

    if (!line.overEstimate || readOnly) return card;
    // Работу сверх сметы можно убрать свайпом.
    return Dismissible(
      key: ValueKey('over-${line.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, borderRadius: BorderRadius.circular(14)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) => confirmDialog(context, s, '${s.deleteConfirm}\n«${line.name}»'),
      onDismissed: (_) => repo.deleteLine(line),
      child: card,
    );
  }
}

/// Компактные − [кол-во] + для карточек факта.
class _MiniStepper extends StatelessWidget {
  final String value;
  final VoidCallback onMinus, onPlus, onTap;
  const _MiniStepper({required this.value, required this.onMinus, required this.onPlus, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 44,
        height: 44,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: BorderSide(color: c.border), backgroundColor: c.card),
          onPressed: onMinus,
          child: Icon(Icons.remove, color: primary),
        ),
      ),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minWidth: 46, minHeight: 44),
          alignment: Alignment.center,
          child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
      ),
      SizedBox(
        width: 44,
        height: 44,
        child: FilledButton(
          style: FilledButton.styleFrom(
              padding: EdgeInsets.zero, minimumSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: onPlus,
          child: const Icon(Icons.add),
        ),
      ),
    ]);
  }
}

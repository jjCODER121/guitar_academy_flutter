import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/seed/seed_data.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../../../core/l10n/handover_strings.dart';
import '../../../state/handover.dart';
import 'header_sheet.dart';
import 'line_sheet.dart';

/// Идентификатор вкладки «Доп. расходы».
const extrasTabId = -1;

/// Экран сметы: вкладки комнат, карточки строк, итог внизу.
class EstimateScreen extends ConsumerWidget {
  final int estimateId;
  const EstimateScreen({super.key, required this.estimateId});

  int get id => estimateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(id)).valueOrNull;
    final rooms = ref.watch(roomsProvider(id)).valueOrNull ?? const <Room>[];
    final hidden = ref.watch(hiddenLinesProvider(id));
    final lines = (ref.watch(linesProvider(id)).valueOrNull ?? const <EstimateLine>[])
        .where((l) => !hidden.contains(l.id))
        .toList();
    final totals = ref.watch(totalsProvider(id));
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';

    if (e == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    // Вкладка -1 — раздел «Доп. расходы»: собирается из всех строк этого типа и всегда последний.
    final sel = ref.watch(selectedRoomProvider(id));
    final extrasTab = sel == extrasTabId;
    final room = extrasTab ? null : (rooms.where((r) => r.id == sel).firstOrNull ?? rooms.firstOrNull);
    final extraLines = lines.where((l) => l.kind == ItemKind.extra).toList();
    final roomLines = extrasTab
        ? extraLines
        : (room == null ? const <EstimateLine>[] : lines.where((l) => l.roomId == room.id && l.kind != ItemKind.extra).toList());
    final addRoomId = room?.id ?? rooms.firstOrNull?.id;
    // Подписанная заказчиком смета только для просмотра; правка — новая версия.
    final locked = e.locked;
    final sub = [e.clientName, e.address, formatDate(e.date)].where((x) => x.trim().isNotEmpty).join(' · ');

    return Scaffold(
      body: Column(children: [
        // ---------- шапка
        Container(
          color: c.navy,
          padding: EdgeInsets.fromLTRB(4, MediaQuery.of(context).padding.top + 6, 4, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => context.pop(),
              ),
              Expanded(
                child: InkWell(
                  onTap: locked ? null : () => showHeaderSheet(context, id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s.estimateNo} ${e.number}',
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(sub, style: TextStyle(color: c.onNavyMuted, fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                ),
              ),
              if (!locked)
                IconButton(
                  tooltip: s.headerEdit,
                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                  onPressed: () => showHeaderSheet(context, id),
                ),
            ]),
            SizedBox(
              height: 48,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
                for (final r in rooms)
                  _RoomTab(
                    label: '${r.name} · ${lines.where((l) => l.roomId == r.id && l.kind != ItemKind.extra).length}',
                    selected: !extrasTab && r.id == room?.id,
                    onTap: () => ref.read(selectedRoomProvider(id).notifier).state = r.id,
                    onLongPress: locked ? null : () => _roomMenu(context, ref, s, r),
                  ),
                _RoomTab(
                  label: '${s.extras} · ${extraLines.length}',
                  selected: extrasTab,
                  onTap: () => ref.read(selectedRoomProvider(id).notifier).state = extrasTab ? null : extrasTabId,
                ),
                if (!locked) _RoomTab(label: s.addRoom, selected: false, onTap: () => _addRoom(context, ref, s, rooms)),
              ]),
            ),
          ]),
        ),
        if (locked)
          Container(
            width: double.infinity,
            color: c.warnBg,
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(children: [
              Icon(Icons.lock_outline, color: c.serviceText),
              const SizedBox(width: 10),
              Expanded(child: Text(s.lockedBanner, style: TextStyle(fontSize: 13, color: c.text))),
              TextButton(
                onPressed: () async {
                  final n = await ref.read(profileRepo).takeNextNumber();
                  final nid = await ref.read(estimatesRepo).duplicate(id, n);
                  if (context.mounted) context.pushReplacement('/estimate/$nid');
                },
                child: Text(s.newVersion),
              ),
            ]),
          ),
        // ---------- строки
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
            Row(children: [
              _legend(c.partText, s.legendPart, c),
              const SizedBox(width: 16),
              if (e.docKind == DocKind.full) _legend(c.orange, s.legendService, c),
            ]),
            const SizedBox(height: 10),
            if (roomLines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(s.emptyRoom, textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
              ),
            for (final l in roomLines) ...[
              _LineCard(line: l, s: s, estimate: e, locked: locked),
              const SizedBox(height: 10),
            ],
            if (addRoomId != null && !locked)
              _AddButton(
                label: s.addLine,
                onTap: () => context.push('/estimate/$id/add?room=$addRoomId${extrasTab ? '&extras=1' : ''}'),
              ),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: 16),
              _HandoverCard(estimate: e, s: s),
            ],
          ]),
        ),
        // ---------- итог (всегда внизу)
        BottomPanel(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _sum(s.materials, totals.materials, c),
              if (e.docKind == DocKind.full) _sum(s.work, totals.work, c),
              _sum(s.extrasShort, totals.extras, c),
            ]),
            const SizedBox(height: 10),
            Material(
              color: c.navy,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => context.push('/estimate/$id/totals'),
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(children: [
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.total, style: TextStyle(color: c.onNavyMuted, fontSize: 13)),
                        Text('${Money.format(totals.total)} $cur',
                            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    Text(s.totalsAndPdf, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _legend(Color color, String text, AppColors c) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 12, color: c.muted)),
      ]);

  Widget _sum(String label, int v, AppColors c) => Text.rich(TextSpan(children: [
        TextSpan(text: '$label ', style: TextStyle(color: c.muted, fontSize: 13)),
        TextSpan(text: Money.format(v), style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w700)),
      ]));

  Future<void> _addRoom(BuildContext context, WidgetRef ref, S s, List<Room> rooms) async {
    final used = rooms.map((r) => r.name).toSet();
    final name = await textPrompt(context, s,
        title: s.roomName,
        suggestions: (s.code == 'tg' ? defaultRoomsTg : defaultRoomsRu).where((n) => !used.contains(n)).toList());
    if (name == null) return;
    final rid = await ref.read(estimatesRepo).addRoom(id, name);
    ref.read(selectedRoomProvider(id).notifier).state = rid;
  }

  Future<void> _roomMenu(BuildContext context, WidgetRef ref, S s, Room r) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.edit_outlined), title: Text(s.rename), onTap: () => Navigator.pop(ctx, 'r')),
          ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
            title: Text(s.delete),
            onTap: () => Navigator.pop(ctx, 'd'),
          ),
        ]),
      ),
    );
    if (!context.mounted) return;
    final repo = ref.read(estimatesRepo);
    if (a == 'r') {
      final n = await textPrompt(context, s, title: s.roomName, initial: r.name);
      if (n != null) await repo.renameRoom(r, n);
    } else if (a == 'd' && await confirmDialog(context, s, '${s.deleteConfirm}\n«${r.name}»')) {
      await repo.deleteRoom(r);
    }
  }
}

class _RoomTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _RoomTab({required this.label, required this.selected, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: selected ? Colors.white : Colors.transparent, width: 3)),
          ),
          child: Text(label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppColors.of(context).onNavyMuted,
              )),
        ),
      );
}

class _AddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AddButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _DashedBorder(c.muted),
        child: SizedBox(
          height: 56,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add, color: primary),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: primary)),
          ]),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  final Color color;
  _DashedBorder(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

/// Карточка строки: название, описание, сумма, чип кол-ва,
/// «× цена детали» синим и «+ работа» оранжевым. Свайп — удалить.
class _LineCard extends ConsumerWidget {
  final EstimateLine line;
  final S s;
  final Estimate estimate;
  final bool locked;
  const _LineCard({required this.line, required this.s, required this.estimate, this.locked = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final full = estimate.docKind == DocKind.full;
    final part = Money.mul(line.partPrice, line.qtyMilli);
    final service = full ? Money.mul(line.servicePrice, line.qtyMilli) : 0;
    final dim = !full && line.kind == ItemKind.work;

    return Dismissible(
      key: ValueKey('line-${line.id}'),
      direction: locked ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, borderRadius: BorderRadius.circular(14)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      onDismissed: (_) async {
        final hidden = ref.read(hiddenLinesProvider(line.estimateId).notifier);
        hidden.state = {...hidden.state, line.id};
        final repo = ref.read(estimatesRepo);
        final messenger = ScaffoldMessenger.of(context);
        await repo.deleteLine(line);
        messenger.showSnackBar(SnackBar(
          content: Text('${s.delete}: ${line.name}'),
          action: SnackBarAction(
            label: s.cancel,
            onPressed: () async {
              await repo.restoreLine(line);
              hidden.state = {...hidden.state}..remove(line.id);
            },
          ),
        ));
      },
      child: Opacity(
        opacity: dim ? 0.5 : 1,
        child: Material(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: locked ? null : () => showLineSheet(context, line),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(line.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      if (line.description.isNotEmpty)
                        Text(line.description, style: TextStyle(fontSize: 12.5, color: c.muted)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Text(Money.format(part + service), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: c.chipBg, borderRadius: BorderRadius.circular(8)),
                    child: Text('${Qty.format(line.qtyMilli)} ${line.unit}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  if (line.partPrice != 0)
                    Text('× ${Money.format(line.partPrice)}', style: TextStyle(fontSize: 13, color: c.partText, fontWeight: FontWeight.w600)),
                  if (full && line.servicePrice != 0)
                    Text('+ ${Money.format(line.servicePrice)} ${s.workSuffix}',
                        style: TextStyle(fontSize: 13, color: c.serviceText, fontWeight: FontWeight.w600)),
                  if (line.isTaxi && !estimate.taxiSeparate) Icon(Icons.visibility_off_outlined, size: 16, color: c.muted),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Работы закончены? → Объект сдан» или переход к начатой сдаче.
class _HandoverCard extends ConsumerWidget {
  final Estimate estimate;
  final S s;
  const _HandoverCard({required this.estimate, required this.s});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final id = estimate.id;
    final started = estimate.handoverAt != null;
    final signed = estimate.handoverSignedAt != null;
    final sum = ref.watch(handoverSummaryProvider(id));
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';

    Future<void> open() async {
      await ref.read(handoverRepo).start(id);
      if (context.mounted) await context.push('/estimate/$id/handover');
    }

    if (started) {
      final status = signed
          ? s.h('handoverSignedCard')
          : (sum == null
              ? ''
              : (sum.fullyPaid ? s.h('fullyPaid') : '${s.h('remainingToPay')}: ${Money.format(sum.remaining)} $cur'));
      return Material(
        color: c.navy,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: Row(children: [
              Icon(signed ? Icons.verified_outlined : Icons.assignment_turned_in_outlined, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.h('handoverOpen')} · ${formatDate(estimate.handoverAt!)}',
                      style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700)),
                  if (status.isNotEmpty) Text(status, style: TextStyle(color: c.onNavyMuted, fontSize: 13)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.navy, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.check, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.h('doneQ'), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(s.h('doneHint'), style: TextStyle(color: c.onNavyMuted, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: c.orange, foregroundColor: c.onOrange, minimumSize: const Size(48, 52)),
          onPressed: open,
          icon: const Icon(Icons.home_work_outlined),
          label: Text(s.h('handedOver'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

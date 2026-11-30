import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/estimates_repo.dart';
import '../../../data/seed/seed_data.dart';
import '../../../domain/enums.dart';
import '../../../services/estimate_document.dart';
import '../../../services/excel_export.dart';
import '../../../services/pdf_export.dart';
import '../../../services/share_service.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/retro_widgets.dart';
import '../../widgets/total_bar.dart';
import 'estimates_list_screen.dart' show statusColor;
import 'item_edit_sheet.dart';
import 'payment_sheet.dart';
import 'quick_add_sheet.dart';

class EstimateEditorScreen extends ConsumerStatefulWidget {
  final int estimateId;
  const EstimateEditorScreen({super.key, required this.estimateId});

  @override
  ConsumerState<EstimateEditorScreen> createState() => _EstimateEditorScreenState();
}

class _EstimateEditorScreenState extends ConsumerState<EstimateEditorScreen> {
  int get id => widget.estimateId;
  bool _busy = false;

  Future<void> _openQuickAdd(int? roomId) async {
    if (roomId != null) ref.read(selectedRoomProvider(id).notifier).state = roomId;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => QuickAddSheet(estimateId: id, roomId: roomId),
    );
  }

  Future<void> _addRoom() async {
    final s = ref.read(stringsProvider);
    final name = await textPrompt(context, s,
        title: s.roomName, suggestions: s.code == 'tg' ? defaultRoomNamesTg : defaultRoomNamesRu);
    if (name == null) return;
    final rid = await ref.read(estimatesRepoProvider).addRoom(id, name);
    ref.read(selectedRoomProvider(id).notifier).state = rid;
  }

  Future<void> _roomMenu(Room room) async {
    final s = ref.read(stringsProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(room.name, style: const TextStyle(fontWeight: FontWeight.w700))),
          ListTile(leading: const Icon(Icons.edit), title: Text(s.rename), onTap: () => Navigator.pop(ctx, 'rename')),
          ListTile(
            leading: Icon(Icons.delete, color: Theme.of(ctx).colorScheme.error),
            title: Text(s.delete),
            onTap: () => Navigator.pop(ctx, 'delete'),
          ),
        ]),
      ),
    );
    if (!mounted) return;
    final repo = ref.read(estimatesRepoProvider);
    if (action == 'rename') {
      final name = await textPrompt(context, s, title: s.roomName, initial: room.name);
      if (name != null) await repo.renameRoom(room, name);
    } else if (action == 'delete') {
      if (await confirmDialog(context, s, '${s.deleteConfirm}\n«${room.name}»')) await repo.deleteRoom(room);
    }
  }

  Future<void> _changeStatus(Estimate e) async {
    final s = ref.read(stringsProvider);
    final st = await showModalBottomSheet<EstimateStatus>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final v in EstimateStatus.values)
            ListTile(
              leading: CircleAvatar(backgroundColor: statusColor(v), radius: 10),
              title: Text(s.statusLabel(v), style: const TextStyle(fontSize: 17)),
              trailing: v == e.status ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(ctx, v),
            ),
        ]),
      ),
    );
    if (st != null) await ref.read(estimatesRepoProvider).setStatus(id, st);
  }

  Future<void> _export({required bool pdf}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final s = ref.read(stringsProvider);
      final profile = await ref.read(profileRepoProvider).get();
      final doc = await EstimateDocument.load(ref.read(databaseProvider), id, profile, s);
      final file = pdf
          ? await PdfExport(ref.read(mediaStoreProvider)).build(doc)
          : await ExcelExport().build(doc);
      await ShareService.shareFile(
        file,
        text: '${s.pdfTitle} № ${doc.estimate.number}',
        mime: pdf ? ShareService.pdfMime : ShareService.xlsxMime,
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final estimate = ref.watch(estimateProvider(id));
    final rooms = ref.watch(roomsProvider(id)).valueOrNull ?? const <Room>[];
    final hidden = ref.watch(hiddenItemsProvider(id));
    final items = (ref.watch(itemsProvider(id)).valueOrNull ?? const <EstimateItem>[])
        .where((i) => !hidden.contains(i.id))
        .toList();
    final totals = ref.watch(totalsProvider(id));
    final selected = ref.watch(selectedRoomProvider(id));

    final e = estimate.valueOrNull;
    if (e == null) {
      return Scaffold(
        appBar: AppBar(),
        body: estimate.isLoading ? const Center(child: CircularProgressIndicator()) : EmptyState(icon: Icons.error_outline, text: s.nothingFound),
      );
    }
    final target = selected != null && rooms.any((r) => r.id == selected) ? selected : (rooms.isEmpty ? null : rooms.first.id);

    // Позиции без комнаты (на всякий случай) показываем первым блоком.
    final orphans = items.where((i) => i.roomId == null || !rooms.any((r) => r.id == i.roomId)).toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: () => _changeStatus(e),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('№ ${e.number}'),
            Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(radius: 5, backgroundColor: statusColor(e.status)),
              const SizedBox(width: 6),
              Text(s.statusLabel(e.status), style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 18),
            ]),
          ]),
        ),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            )
          else ...[
            IconButton(tooltip: s.exportPdf, icon: const Icon(Icons.picture_as_pdf), onPressed: () => _export(pdf: true)),
            IconButton(tooltip: s.exportExcel, icon: const Icon(Icons.table_chart), onPressed: () => _export(pdf: false)),
          ],
          PopupMenuButton<String>(
            onSelected: (v) async {
              final repo = ref.read(estimatesRepoProvider);
              if (v == 'pay') {
                showPaymentSheet(context, id);
              } else if (v == 'dup') {
                final number = await ref.read(profileRepoProvider).takeNextEstimateNumber();
                final nid = await repo.duplicate(id, number);
                if (context.mounted) context.pushReplacement('/estimate/$nid');
              } else if (v == 'del') {
                if (await confirmDialog(context, s, '${s.deleteConfirm}\n№ ${e.number}')) {
                  await repo.deleteEstimate(id);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'pay', child: Text(s.totalsAndPayment)),
              PopupMenuItem(value: 'dup', child: Text(s.duplicate)),
              PopupMenuItem(value: 'del', child: Text(s.delete)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.large(
        heroTag: 'quickAdd',
        onPressed: () => _openQuickAdd(target),
        tooltip: s.quickAdd,
        child: const Icon(Icons.add, size: 40),
      ),
      bottomNavigationBar: TotalBar(
        totals: totals,
        currency: e.currencySymbol,
        s: s,
        onEditDiscount: () => showPaymentSheet(context, id),
      ),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: _HeaderCard(estimate: e, s: s)),
        // Ряд комнат: выбор, куда добавлять позиции.
        SliverToBoxAdapter(
          child: SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              children: [
                for (final r in rooms)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onLongPress: () => _roomMenu(r),
                      child: ChoiceChip(
                        label: Text(r.name),
                        selected: r.id == target,
                        onSelected: (_) => ref.read(selectedRoomProvider(id).notifier).state = r.id,
                      ),
                    ),
                  ),
                ActionChip(avatar: const Icon(Icons.add, size: 18), label: Text(s.addRoom), onPressed: _addRoom),
              ],
            ),
          ),
        ),
        if (orphans.isNotEmpty) ..._roomSection(context, s, null, s.commonRoom, orphans, e.currencySymbol, false),
        for (final r in rooms)
          ..._roomSection(
            context,
            s,
            r,
            r.name,
            items.where((i) => i.roomId == r.id).toList(),
            e.currencySymbol,
            r.id == target,
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 110)),
      ]),
    );
  }

  List<Widget> _roomSection(BuildContext context, S s, Room? room, String title, List<EstimateItem> items, String cur, bool isTarget) {
    final sum = items.fold<int>(0, (a, i) => a + Money.lineTotal(i.priceDirams, i.qtyMilli));
    final primary = Theme.of(context).colorScheme.primary;
    return [
      SliverToBoxAdapter(
        child: InkWell(
          onTap: room == null ? null : () => ref.read(selectedRoomProvider(id).notifier).state = room.id,
          onLongPress: room == null ? null : () => _roomMenu(room),
          child: Container(
            margin: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: isTarget ? primary : Colors.transparent, width: 4),
                bottom: BorderSide(color: primary, width: 2),
              ),
            ),
            child: Row(children: [
              Expanded(
                child: Text(title.toUpperCase(),
                    style: TextStyle(color: primary, fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.6)),
              ),
              Text(Money.formatWithSymbol(sum, cur), style: const TextStyle(fontWeight: FontWeight.w700)),
              IconButton(
                icon: Icon(Icons.add_circle, color: primary, size: 30),
                onPressed: () => _openQuickAdd(room?.id),
              ),
            ]),
          ),
        ),
      ),
      if (items.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(s.emptyRoom, style: Theme.of(context).textTheme.bodyMedium),
          ),
        )
      else
        SliverList.builder(
          itemCount: items.length,
          itemBuilder: (c, i) => _ItemTile(item: items[i], s: s, currency: cur),
        ),
    ];
  }
}

// ---------------------------------------------------------------------------

/// Шапка: клиент, телефон, адрес — автосохранение при вводе.
class _HeaderCard extends ConsumerStatefulWidget {
  final Estimate estimate;
  final S s;
  const _HeaderCard({required this.estimate, required this.s});

  @override
  ConsumerState<_HeaderCard> createState() => _HeaderCardState();
}

class _HeaderCardState extends ConsumerState<_HeaderCard> {
  late final _title = TextEditingController(text: widget.estimate.title);
  late final _client = TextEditingController(text: widget.estimate.clientName);
  late final _phone = TextEditingController(text: widget.estimate.clientPhone);
  late final _address = TextEditingController(text: widget.estimate.objectAddress);
  late final _note = TextEditingController(text: widget.estimate.note);
  final _debounce = Debouncer();
  late bool _expanded = widget.estimate.clientName.isEmpty && widget.estimate.title.isEmpty;
  late final EstimatesRepo _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(estimatesRepoProvider);
  }

  void _save() {
    final repo = _repo;
    final id = widget.estimate.id;
    final data = EstimatesCompanion(
      title: Value(_title.text.trim()),
      clientName: Value(_client.text.trim()),
      clientPhone: Value(_phone.text.trim()),
      objectAddress: Value(_address.text.trim()),
      note: Value(_note.text.trim()),
    );
    _debounce.run(() => repo.updateEstimate(id, data));
  }

  @override
  void dispose() {
    _debounce.dispose();
    for (final c in [_title, _client, _phone, _address, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final summary = [_title.text, _client.text, _phone.text, _address.text].where((x) => x.trim().isNotEmpty).join(' · ');
    Widget field(TextEditingController c, String label, IconData icon, {TextInputType? type}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextField(
            controller: c,
            keyboardType: type,
            textCapitalization: type == null ? TextCapitalization.sentences : TextCapitalization.none,
            decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
            onChanged: (_) => _save(),
          ),
        );

    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.person_pin_circle, size: 30),
          title: Text(s.estimateInfo, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: _expanded || summary.isEmpty ? null : Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
          onTap: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Column(children: [
              field(_title, s.estimateTitle, Icons.home_work_outlined),
              field(_client, s.clientName, Icons.person_outline),
              field(_phone, s.clientPhone, Icons.phone, type: TextInputType.phone),
              field(_address, s.objectAddress, Icons.place_outlined),
              field(_note, s.note, Icons.notes),
            ]),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------

/// Строка позиции: крупные кнопки количества, свайп — удалить (с отменой).
class _ItemTile extends ConsumerWidget {
  final EstimateItem item;
  final S s;
  final String currency;
  const _ItemTile({required this.item, required this.s, required this.currency});

  static IconData kindIcon(ItemKind k) => switch (k) {
        ItemKind.material => Icons.inventory_2,
        ItemKind.work => Icons.handyman,
        ItemKind.expense => Icons.local_shipping,
      };

  static Color kindColor(ItemKind k) => switch (k) {
        ItemKind.material => const Color(0xFF0099CC),
        ItemKind.work => const Color(0xFF669900),
        ItemKind.expense => const Color(0xFFFF8800),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(estimatesRepoProvider);
    final sum = Money.lineTotal(item.priceDirams, item.qtyMilli);
    // Шаг: для метров/м² — 0,5; для штук — 1.
    final step = (item.unit == 'м' || item.unit == 'м²') ? 500 : 1000;

    return Dismissible(
      key: ValueKey('item-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete, color: Colors.white, size: 30),
      ),
      onDismissed: (_) async {
        // Сначала прячем строку синхронно (требование Dismissible), потом удаляем из БД.
        final hidden = ref.read(hiddenItemsProvider(item.estimateId).notifier);
        hidden.state = {...hidden.state, item.id};
        final messenger = ScaffoldMessenger.of(context);
        await repo.deleteItem(item);
        messenger.showSnackBar(SnackBar(
          content: Text('${s.delete}: ${item.name}'),
          action: SnackBarAction(
            label: s.cancel,
            onPressed: () async {
              await repo.restoreItem(item);
              hidden.state = {...hidden.state}..remove(item.id);
            },
          ),
        ));
      },
      child: Card(
        child: InkWell(
          onTap: () => showItemEditSheet(context, item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
            child: Row(children: [
              Icon(kindIcon(item.kind), color: kindColor(item.kind), size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  if (item.details.isNotEmpty)
                    Text(item.details, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('${Money.format(item.priceDirams)} × ${Qty.format(item.qtyMilli)} ${item.unit}',
                      style: Theme.of(context).textTheme.bodySmall),
                  Text(Money.formatWithSymbol(sum, currency),
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Theme.of(context).colorScheme.primary)),
                ]),
              ),
              QtyStepper(
                text: Qty.format(item.qtyMilli),
                onMinus: () => repo.setQty(item, item.qtyMilli > step ? item.qtyMilli - step : item.qtyMilli),
                onPlus: () => repo.setQty(item, item.qtyMilli + step),
                onTapValue: () async {
                  final v = await numberPrompt(context, s,
                      title: '${s.qty}, ${item.unit}', initial: Qty.format(item.qtyMilli), parse: Qty.parse);
                  if (v != null) await repo.setQty(item, v);
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

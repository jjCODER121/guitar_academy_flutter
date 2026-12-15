import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/search/fuzzy_search.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';

/// Добавление позиции за 3 нажатия:
/// «Добавить позицию» → карточка → «Добавить в смету · сумма».
/// Поиск по части слова и с опечатками («шароой крань» → «Шаровой кран»).
class AddLineScreen extends ConsumerStatefulWidget {
  final int estimateId;
  final int roomId;

  /// true — открыт из раздела «Доп. расходы»: только такси, доставка, расходники.
  final bool onlyExtras;

  /// true — работа сверх сметы (при сдаче объекта): попадает только в акт.
  final bool over;
  const AddLineScreen({super.key, required this.estimateId, required this.roomId, this.onlyExtras = false, this.over = false});

  @override
  ConsumerState<AddLineScreen> createState() => _AddLineScreenState();
}

class _AddLineScreenState extends ConsumerState<AddLineScreen> {
  final _search = TextEditingController();
  String _q = '';
  int? _cat;
  CatalogItem? _sel;
  int _qty = 1000;
  final _part = TextEditingController();
  final _service = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    _part.dispose();
    _service.dispose();
    super.dispose();
  }

  void _select(CatalogItem i) {
    FocusScope.of(context).unfocus();
    setState(() {
      _sel = i;
      _qty = 1000;
      _part.text = Money.toInput(i.partPrice);
      _service.text = i.kind == ItemKind.extra ? '0' : Money.toInput(i.servicePrice);
    });
  }

  int get _step => (_sel?.unit == 'м' || _sel?.unit == 'м²') ? 500 : 1000;
  int get _partV => Money.parse(_part.text) ?? 0;
  int get _serviceV => _sel?.kind == ItemKind.extra ? 0 : (Money.parse(_service.text) ?? 0);

  Future<void> _add() async {
    final i = _sel;
    if (i == null || _busy) return;
    setState(() => _busy = true);
    await ref.read(estimatesRepo).addFromCatalog(
          estimateId: widget.estimateId,
          roomId: widget.roomId,
          item: i,
          qtyMilli: _qty,
          partPrice: _partV,
          servicePrice: _serviceV,
          overEstimate: widget.over,
        );
    if (mounted) context.pop();
  }

  Future<void> _createOwn(S s) async {
    final item = await showModalBottomSheet<CatalogItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _OwnItemSheet(initialName: _q, categoryId: _cat, extra: widget.onlyExtras),
    );
    if (item != null) _select(item);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final items = ref.watch(catalogProvider).valueOrNull ?? const <CatalogItem>[];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final rooms = ref.watch(roomsProvider(widget.estimateId)).valueOrNull ?? const <Room>[];
    final roomName = widget.onlyExtras ? s.extras : (rooms.where((r) => r.id == widget.roomId).firstOrNull?.name ?? '');
    final media = ref.watch(mediaProvider);
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final catName = {for (final x in cats) x.id: x.title(s)};

    // Детали и работы — в комнаты, доп. расходы — только в свой раздел.
    final pool = items.where((i) => widget.onlyExtras ? i.kind == ItemKind.extra : i.kind != ItemKind.extra).toList();
    final poolCats = pool.map((i) => i.categoryId).toSet();
    var list = pool.where((i) => _cat == null || i.categoryId == _cat).toList();
    if (_q.trim().isNotEmpty) {
      list = FuzzySearch<CatalogItem>([
        for (final i in list)
          SearchEntry(
            value: i,
            text: '${i.name} ${i.brand} ${i.model} ${i.size} ${i.purpose} ${catName[i.categoryId] ?? ''}',
            popularity: i.useCount,
          ),
      ]).search(_q, limit: 80).map((h) => h.value).toList();
    }

    return Scaffold(
      body: Column(children: [
        // ---------- поиск и категории
        Container(
          color: c.card,
          padding: EdgeInsets.fromLTRB(4, MediaQuery.of(context).padding.top + 8, 12, 10),
          child: Column(children: [
            Row(children: [
              IconButton(icon: Icon(Icons.arrow_back, color: primary), onPressed: () => context.pop()),
              Expanded(
                child: TextField(
                  controller: _search,
                  style: const TextStyle(fontSize: 16),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: s.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: primary, width: 2)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: primary, width: 2)),
                    suffixIcon: _q.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _search.clear();
                              setState(() => _q = '');
                            }),
                  ),
                  onChanged: (v) => setState(() => _q = v),
                  onSubmitted: (_) {
                    if (list.isNotEmpty) _select(list.first);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.only(left: 8), children: [
                _chip(s.all, _cat == null, () => setState(() => _cat = null)),
                for (final x in cats.where((x) => poolCats.contains(x.id)))
                  _chip(x.title(s), _cat == x.id, () => setState(() => _cat = x.id)),
              ]),
            ),
          ]),
        ),
        Divider(height: 1, color: c.border),
        // ---------- результаты
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
            Text(s.found(list.length, roomName), style: TextStyle(fontSize: 12.5, color: c.muted)),
            const SizedBox(height: 10),
            for (final i in list) ...[
              _ItemCard(
                item: i,
                selected: _sel?.id == i.id,
                photo: media.pathSync(i.photoFile),
                s: s,
                onTap: () => _select(i),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(s.createOwn),
              onPressed: () => _createOwn(s),
            ),
          ]),
        ),
        // ---------- панель добавления
        if (_sel != null) _panel(s, c, cur),
      ]),
    );
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: sel, onSelected: (_) => onTap()),
      );

  Widget _panel(S s, AppColors c, String cur) {
    final i = _sel!;
    final total = Money.mul(_partV, _qty) + Money.mul(_serviceV, _qty);
    final d = i.priceDate;
    final old = d == null || DateTime.now().difference(d).inDays > 30;
    final desc = [i.brand, i.model, i.size, i.purpose].where((x) => x.isNotEmpty).join(' · ');

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: const [BoxShadow(color: Color(0x2613294B), blurRadius: 24, offset: Offset(0, -8))],
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.of(context).viewInsets.bottom * 0),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 10),
          Text(i.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          if (desc.isNotEmpty) Text(desc, style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text('${s.qty}, ${i.unit}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            QtyStepper(
              value: Qty.format(_qty),
              onMinus: () => setState(() => _qty = _qty > _step ? _qty - _step : _qty),
              onPlus: () => setState(() => _qty += _step),
              onTap: () async {
                final v = await numberPrompt(context, s, title: '${s.qty}, ${i.unit}', initial: Qty.format(_qty), parse: Qty.parse);
                if (v != null && v > 0) setState(() => _qty = v);
              },
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: NumberField(
                  controller: _part, label: '${s.partPrice}, $cur', labelColor: c.partText, onChanged: (_) => setState(() {})),
            ),
            if (i.kind != ItemKind.extra) const SizedBox(width: 10),
            if (i.kind != ItemKind.extra)
            Expanded(
              child: NumberField(
                  controller: _service,
                  label: '${s.servicePrice}, $cur',
                  labelColor: c.serviceText,
                  onChanged: (_) => setState(() {})),
            ),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: old ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5) : EdgeInsets.zero,
            decoration: old ? BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(8)) : null,
            child: Text(
              [
                if (d != null) s.priceFrom(formatDate(d)),
                if (old) s.priceOld,
                s.savesToCatalog,
              ].join(' · '),
              style: TextStyle(fontSize: 12, color: old ? c.serviceText : c.muted, fontWeight: old ? FontWeight.w600 : null),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _busy ? null : _add,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(s.addToEstimate),
              Text('${Money.format(total)} $cur'),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final CatalogItem item;
  final bool selected;
  final String? photo;
  final S s;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.selected, required this.photo, required this.s, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final i = item;
    final desc = [i.brand, i.model, if (!i.name.contains(i.size)) i.size, i.purpose].where((x) => x.isNotEmpty).join(' · ');
    final isWork = i.kind == ItemKind.work;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PhotoBox(
              path: photo,
              size: 56,
              icon: isWork ? Icons.handyman_outlined : (i.kind == ItemKind.extra ? Icons.local_taxi_outlined : Icons.plumbing),
              bg: isWork ? c.warnBg : c.chipBg,
              iconColor: isWork ? c.serviceText : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (desc.isNotEmpty) Text(desc, style: TextStyle(fontSize: 12.5, color: c.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 12, children: [
                  if (i.partPrice != 0)
                    Text('${s.partWord} ${Money.format(i.partPrice)}',
                        style: TextStyle(fontSize: 13, color: c.partText, fontWeight: FontWeight.w600)),
                  if (i.servicePrice != 0)
                    Text('${s.serviceWord} ${Money.format(i.servicePrice)}${isWork ? ' / ${i.unit}' : ''}',
                        style: TextStyle(fontSize: 13, color: c.serviceText, fontWeight: FontWeight.w600)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Своя позиция, если в каталоге не нашлось. Сохраняется в каталог.
class _OwnItemSheet extends ConsumerStatefulWidget {
  final String initialName;
  final int? categoryId;
  final bool extra;
  const _OwnItemSheet({required this.initialName, required this.categoryId, this.extra = false});

  @override
  ConsumerState<_OwnItemSheet> createState() => _OwnItemSheetState();
}

class _OwnItemSheetState extends ConsumerState<_OwnItemSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  final _desc = TextEditingController();
  final _unit = TextEditingController(text: 'шт');
  final _part = TextEditingController();
  final _service = TextEditingController();
  late ItemKind _kind = widget.extra ? ItemKind.extra : ItemKind.part;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final kinds = widget.extra ? const [ItemKind.extra] : const [ItemKind.part, ItemKind.work];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.createOwn, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          SegmentedButton<ItemKind>(
            segments: [for (final k in kinds) ButtonSegment(value: k, label: Text(s.kind(k)))],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _kind = v.first),
          ),
          const SizedBox(height: 12),
          LabeledField(controller: _name, label: s.name),
          LabeledField(controller: _desc, label: s.purpose),
          Row(children: [
            SizedBox(width: 90, child: LabeledField(controller: _unit, label: s.unit)),
            const SizedBox(width: 10),
            if (_kind != ItemKind.work)
              Expanded(child: NumberField(controller: _part, label: s.partPrice, labelColor: c.partText)),
            if (_kind == ItemKind.part) const SizedBox(width: 10),
            if (_kind != ItemKind.extra)
              Expanded(child: NumberField(controller: _service, label: s.servicePrice, labelColor: c.serviceText)),
          ]),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () async {
              if (_name.text.trim().isEmpty) return;
              final repo = ref.read(catalogRepo);
              final id = await repo.save(CatalogItemsCompanion.insert(
                kind: _kind,
                name: _name.text.trim(),
                categoryId: Value(widget.categoryId),
                purpose: Value(_desc.text.trim()),
                unit: Value(_unit.text.trim().isEmpty ? 'шт' : _unit.text.trim()),
                partPrice: Value(_kind == ItemKind.work ? 0 : (Money.parse(_part.text) ?? 0)),
                servicePrice: Value(_kind == ItemKind.extra ? 0 : (Money.parse(_service.text) ?? 0)),
                priceDate: Value(DateTime.now()),
              ));
              final item = await repo.getItem(id);
              if (context.mounted) Navigator.pop(context, item);
            },
            child: Text(s.save),
          ),
        ]),
      ),
    );
  }
}

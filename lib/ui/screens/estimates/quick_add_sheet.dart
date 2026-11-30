import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/seed/seed_data.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/retro_widgets.dart';

enum _Filter { all, parts, works }

/// Быстрое добавление.
/// Нажатие 1 — «+» в смете (открывает этот лист, поиск уже в фокусе).
/// Нажатие 2 — строка результата: позиция сразу в смете (кол-во 1).
/// Нажатие 3 — чип предложенной работы («Установка смесителя»).
/// Лист не закрывается — можно добавлять подряд.
class QuickAddSheet extends ConsumerStatefulWidget {
  final int estimateId;
  final int? roomId;
  const QuickAddSheet({super.key, required this.estimateId, required this.roomId});

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _LastAdded {
  final int itemId;
  final String name;
  final int qtyMilli;
  final List<Work> suggestions;
  const _LastAdded(this.itemId, this.name, this.qtyMilli, this.suggestions);
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String _query = '';
  _Filter _filter = _Filter.all;
  _LastAdded? _last;
  final Set<int> _addedWorkIds = {};

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pick(Pickable p) async {
    final repo = ref.read(estimatesRepoProvider);
    switch (p) {
      case PickPart(:final part):
        final itemId = await repo.addPart(widget.estimateId, widget.roomId, part);
        final sugg = await ref.read(worksRepoProvider).suggestedWorksForPart(part);
        setState(() {
          _last = _LastAdded(itemId, part.name, 1000, sugg);
          _addedWorkIds.clear();
        });
      case PickWork(:final work):
        final itemId = await repo.addWork(widget.estimateId, widget.roomId, work);
        setState(() => _last = _LastAdded(itemId, work.name, 1000, const []));
    }
    _ctrl.clear();
    setState(() => _query = '');
    _focus.requestFocus();
  }

  Future<void> _addSuggested(Work w) async {
    await ref.read(estimatesRepoProvider).addWork(widget.estimateId, widget.roomId, w, qtyMilli: _last?.qtyMilli ?? 1000);
    setState(() => _addedWorkIds.add(w.id));
  }

  Future<void> _addCustom(ItemKind kind) async {
    final s = ref.read(stringsProvider);
    final result = await showCustomItemDialog(context, s, kind: kind, initialName: _query);
    if (result == null) return;
    await ref.read(estimatesRepoProvider).addCustom(
          widget.estimateId,
          widget.roomId,
          kind: result.kind,
          name: result.name,
          unit: result.unit,
          qtyMilli: result.qtyMilli,
          priceDirams: result.priceDirams,
        );
    _ctrl.clear();
    setState(() {
      _query = '';
      _last = _LastAdded(-1, result.name, result.qtyMilli, const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final index = ref.watch(searchIndexProvider);
    final currency = ref.watch(profileProvider).valueOrNull?.currencySymbol ?? 'смн';

    var hits = index.search(_query, limit: 60).map((h) => h.value).toList();
    hits = switch (_filter) {
      _Filter.all => hits,
      _Filter.parts => hits.whereType<PickPart>().cast<Pickable>().toList(),
      _Filter.works => hits.whereType<PickWork>().cast<Pickable>().toList(),
    };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.92,
        child: Column(children: [
          RetroPanel(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.bolt, color: Colors.white),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(s.quickAdd,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ]),
              TextField(
                controller: _ctrl,
                focusNode: _focus,
                autofocus: true,
                style: const TextStyle(fontSize: 19),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _ctrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: (_) {
                  if (hits.isNotEmpty) _pick(hits.first);
                },
              ),
            ]),
          ),
          if (_last != null) _lastAddedBanner(s, currency),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(switch (f) { _Filter.all => s.all, _Filter.parts => s.materials, _Filter.works => s.worksSum }),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
                const VerticalDivider(),
                ActionChip(
                  avatar: const Icon(Icons.edit_note, size: 18),
                  label: Text(s.addCustom),
                  onPressed: () => _addCustom(ItemKind.material),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.local_shipping, size: 18),
                  label: Text(s.addExpense),
                  onPressed: () => _addCustom(ItemKind.expense),
                ),
              ],
            ),
          ),
          if (_query.isEmpty) SectionHeader(s.frequent),
          Expanded(
            child: hits.isEmpty
                ? EmptyState(icon: Icons.search_off, text: s.nothingFound)
                : ListView.separated(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: hits.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (c, i) => _resultTile(hits[i], currency),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _lastAddedBanner(S s, String currency) {
    final last = _last!;
    const green = Color(0xFF669900);
    return Container(
      width: double.infinity,
      color: green.withValues(alpha: 0.12),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.check_circle, color: green),
          const SizedBox(width: 6),
          Expanded(
            child: Text('${s.added}: ${last.name}',
                style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ]),
        if (last.suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(s.suggestedWorks, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final w in last.suggestions)
              _addedWorkIds.contains(w.id)
                  ? Chip(
                      avatar: const Icon(Icons.check, color: green, size: 18),
                      label: Text(w.name),
                    )
                  : ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: Text('${w.name} · ${Money.formatWithSymbol(w.priceDirams, currency)}'),
                      onPressed: () => _addSuggested(w),
                    ),
          ]),
        ],
      ]),
    );
  }

  Widget _resultTile(Pickable p, String currency) {
    final media = ref.read(mediaStoreProvider);
    switch (p) {
      case PickPart(:final part):
        final sub = [part.brand, part.model, part.size].where((x) => x.isNotEmpty).join(' · ');
        return ListTile(
          minVerticalPadding: 12,
          leading: PhotoThumb(path: media.pathSync(part.photoFile), size: 46, fallback: Icons.inventory_2),
          title: Text(part.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          subtitle: sub.isEmpty ? null : Text(sub),
          trailing: Text('${Money.formatWithSymbol(part.priceDirams, currency)}\n/${part.unit}',
              textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => _pick(p),
        );
      case PickWork(:final work):
        return ListTile(
          minVerticalPadding: 12,
          leading: const PhotoThumb(size: 46, fallback: Icons.handyman),
          title: Text(work.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          trailing: Text('${Money.formatWithSymbol(work.priceDirams, currency)}\n/${work.unit}',
              textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF669900))),
          onTap: () => _pick(p),
        );
    }
  }
}

// ---------- Своя позиция / доп. расход ----------

class CustomItemResult {
  final ItemKind kind;
  final String name;
  final String unit;
  final int qtyMilli;
  final int priceDirams;
  const CustomItemResult(this.kind, this.name, this.unit, this.qtyMilli, this.priceDirams);
}

Future<CustomItemResult?> showCustomItemDialog(BuildContext context, S s, {required ItemKind kind, String initialName = ''}) {
  final name = TextEditingController(text: initialName);
  final unit = TextEditingController(text: kind == ItemKind.expense ? 'усл' : 'шт');
  final qty = TextEditingController(text: '1');
  final price = TextEditingController();
  var k = kind;
  String? err;
  return showDialog<CustomItemResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
      return AlertDialog(
        title: Text(k == ItemKind.expense ? s.addExpense : s.addCustom),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<ItemKind>(
              segments: [
                for (final v in ItemKind.values) ButtonSegment(value: v, label: Text(s.kindLabel(v))),
              ],
              selected: {k},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => k = v.first),
            ),
            const SizedBox(height: 10),
            if (k == ItemKind.expense)
              Wrap(spacing: 6, children: [
                for (final e in defaultExpensesRu)
                  ActionChip(label: Text(e), onPressed: () => setState(() => name.text = e)),
              ]),
            TextField(
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: s.name, errorText: err),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: qty, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: s.qty))),
              const SizedBox(width: 8),
              SizedBox(width: 80, child: TextField(controller: unit, decoration: InputDecoration(labelText: s.unit))),
            ]),
            const SizedBox(height: 8),
            TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: s.price)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            onPressed: () {
              final q = Qty.parse(qty.text);
              final p = Money.parse(price.text.isEmpty ? '0' : price.text);
              if (name.text.trim().isEmpty) {
                setState(() => err = s.requiredField);
                return;
              }
              if (q == null || p == null) {
                setState(() => err = s.invalidNumber);
                return;
              }
              Navigator.pop(ctx, CustomItemResult(k, name.text.trim(), unit.text.trim().isEmpty ? 'шт' : unit.text.trim(), q, p));
            },
            child: Text(s.add),
          ),
        ],
      );
    }),
  );
}

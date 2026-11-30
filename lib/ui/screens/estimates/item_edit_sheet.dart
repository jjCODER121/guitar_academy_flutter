import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/debouncer.dart';
import '../../../core/utils/money.dart';
import '../../../data/repositories/estimates_repo.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';

Future<void> showItemEditSheet(BuildContext context, EstimateItem item) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ItemEditSheet(item: item),
    );

/// Правка позиции сметы. Изменения сохраняются автоматически.
/// Цена и название здесь меняются ТОЛЬКО в этой смете — справочник не трогается.
class ItemEditSheet extends ConsumerStatefulWidget {
  final EstimateItem item;
  const ItemEditSheet({super.key, required this.item});

  @override
  ConsumerState<ItemEditSheet> createState() => _ItemEditSheetState();
}

class _ItemEditSheetState extends ConsumerState<ItemEditSheet> {
  late EstimateItem _item = widget.item;
  late final _name = TextEditingController(text: _item.name);
  late final _details = TextEditingController(text: _item.details);
  late final _unit = TextEditingController(text: _item.unit);
  late final _qty = TextEditingController(text: Qty.format(_item.qtyMilli));
  late final _price = TextEditingController(text: Money.toInput(_item.priceDirams));
  final _debounce = Debouncer(const Duration(milliseconds: 400));
  String? _qtyErr, _priceErr;
  late final EstimatesRepo _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(estimatesRepoProvider);
  }

  void _changed() {
    final q = Qty.parse(_qty.text);
    final p = Money.parse(_price.text.isEmpty ? '0' : _price.text);
    final s = ref.read(stringsProvider);
    setState(() {
      _qtyErr = q == null ? s.invalidNumber : null;
      _priceErr = p == null ? s.invalidNumber : null;
    });
    if (q == null || p == null || _name.text.trim().isEmpty) return;
    _item = _item.copyWith(
      name: _name.text.trim(),
      details: _details.text.trim(),
      unit: _unit.text.trim().isEmpty ? 'шт' : _unit.text.trim(),
      qtyMilli: q,
      priceDirams: p,
    );
    final snapshot = _item;
    _debounce.run(() => _repo.updateItem(snapshot));
  }

  Future<void> _setKindOrRoom(EstimateItem updated) async {
    setState(() => _item = updated);
    await _debounce.flush();
    await _repo.updateItem(updated);
  }

  @override
  void dispose() {
    _debounce.dispose();
    for (final c in [_name, _details, _unit, _qty, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final rooms = ref.watch(roomsProvider(_item.estimateId)).valueOrNull ?? const <Room>[];
    final cur = ref.watch(estimateProvider(_item.estimateId)).valueOrNull?.currencySymbol ?? '';
    final sum = Money.lineTotal(_item.priceDirams, _item.qtyMilli);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(s.edit, style: Theme.of(context).textTheme.titleLarge)),
            IconButton(
              icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error, size: 28),
              onPressed: () async {
                if (await confirmDialog(context, s, s.deleteConfirm)) {
                  await ref.read(estimatesRepoProvider).deleteItem(_item);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ]),
          const SizedBox(height: 8),
          SegmentedButton<ItemKind>(
            segments: [for (final k in ItemKind.values) ButtonSegment(value: k, label: Text(s.kindLabel(k)))],
            selected: {_item.kind},
            showSelectedIcon: false,
            onSelectionChanged: (v) => _setKindOrRoom(_item.copyWith(kind: v.first)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(labelText: s.name, errorText: _name.text.trim().isEmpty ? s.requiredField : null),
            onChanged: (_) => _changed(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _details,
            decoration: InputDecoration(labelText: s.details),
            onChanged: (_) => _changed(),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _qty,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                decoration: InputDecoration(labelText: s.qty, errorText: _qtyErr),
                onChanged: (_) => _changed(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: TextField(controller: _unit, decoration: InputDecoration(labelText: s.unit), onChanged: (_) => _changed()),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: s.price, suffixText: cur, errorText: _priceErr),
            onChanged: (_) => _changed(),
          ),
          if (rooms.length > 1) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: rooms.any((r) => r.id == _item.roomId) ? _item.roomId : null,
              decoration: InputDecoration(labelText: s.addTo),
              items: [for (final r in rooms) DropdownMenuItem(value: r.id, child: Text(r.name))],
              onChanged: (v) => _setKindOrRoom(_item.copyWith(roomId: Value(v))),
            ),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Text('${s.sum}: ', style: const TextStyle(fontSize: 16)),
            Text(Money.formatWithSymbol(sum, cur), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const Spacer(),
            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: Text(s.ok),
              onPressed: () async {
                await _debounce.flush();
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ]),
        ]),
      ),
    );
  }
}

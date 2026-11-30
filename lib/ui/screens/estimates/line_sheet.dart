import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/autosave.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/repos.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';

Future<void> showLineSheet(BuildContext context, EstimateLine line) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _LineSheet(line: line),
    );

/// Правка строки сметы. Меняет только эту смету (каталог не трогается).
/// Каждое изменение сохраняется сразу.
class _LineSheet extends ConsumerStatefulWidget {
  final EstimateLine line;
  const _LineSheet({required this.line});

  @override
  ConsumerState<_LineSheet> createState() => _LineSheetState();
}

class _LineSheetState extends ConsumerState<_LineSheet> {
  late EstimateLine _l = widget.line;
  late final _name = TextEditingController(text: _l.name);
  late final _desc = TextEditingController(text: _l.description);
  late final _unit = TextEditingController(text: _l.unit);
  late final _part = TextEditingController(text: Money.toInput(_l.partPrice));
  late final _service = TextEditingController(text: Money.toInput(_l.servicePrice));
  final _save = Autosave();
  late final EstimatesRepo _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(estimatesRepo);
  }

  void _apply(EstimateLine next, {bool now = false}) {
    setState(() => _l = next);
    if (now) {
      _save.flush().then((_) => _repo.updateLine(next));
    } else {
      _save.run(() => _repo.updateLine(next));
    }
  }

  void _fields() {
    final p = Money.parse(_part.text);
    final sv = _l.kind == ItemKind.extra ? 0 : Money.parse(_service.text);
    if (p == null || sv == null || _name.text.trim().isEmpty) return;
    _apply(_l.copyWith(
      name: _name.text.trim(),
      description: _desc.text.trim(),
      unit: _unit.text.trim().isEmpty ? 'шт' : _unit.text.trim(),
      partPrice: p,
      servicePrice: sv,
    ));
  }

  int get _step => (_l.unit == 'м' || _l.unit == 'м²') ? 500 : 1000;

  @override
  void dispose() {
    _save.dispose();
    for (final c in [_name, _desc, _unit, _part, _service]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final rooms = ref.watch(roomsProvider(_l.estimateId)).valueOrNull ?? const <Room>[];
    final sum = Money.mul(_l.partPrice, _l.qtyMilli) + (_l.kind == ItemKind.extra ? 0 : Money.mul(_l.servicePrice, _l.qtyMilli));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(s.edit, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            IconButton(
              tooltip: s.delete,
              icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              onPressed: () async {
                if (await confirmDialog(context, s, s.deleteConfirm)) {
                  await _repo.deleteLine(_l);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ]),
          LabeledField(controller: _name, label: s.name, onChanged: (_) => _fields()),
          LabeledField(controller: _desc, label: s.description, onChanged: (_) => _fields()),
          Row(children: [
            Expanded(child: Text('${s.qty}, ${_l.unit}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            QtyStepper(
              value: Qty.format(_l.qtyMilli),
              onMinus: () => _apply(_l.copyWith(qtyMilli: _l.qtyMilli > _step ? _l.qtyMilli - _step : _l.qtyMilli), now: true),
              onPlus: () => _apply(_l.copyWith(qtyMilli: _l.qtyMilli + _step), now: true),
              onTap: () async {
                final v = await numberPrompt(context, s, title: '${s.qty}, ${_l.unit}', initial: Qty.format(_l.qtyMilli), parse: Qty.parse);
                if (v != null && v > 0) _apply(_l.copyWith(qtyMilli: v), now: true);
              },
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: NumberField(controller: _part, label: s.partPrice, labelColor: c.partText, suffix: cur, onChanged: (_) => _fields())),
            if (_l.kind != ItemKind.extra) const SizedBox(width: 10),
            if (_l.kind != ItemKind.extra)
            Expanded(
                child: NumberField(controller: _service, label: s.servicePrice, labelColor: c.serviceText, suffix: cur, onChanged: (_) => _fields())),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            SizedBox(width: 100, child: LabeledField(controller: _unit, label: s.unit, onChanged: (_) => _fields())),
            const SizedBox(width: 10),
            if (rooms.length > 1 && _l.kind != ItemKind.extra)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<int>(
                    initialValue: _l.roomId,
                    isExpanded: true,
                    items: [for (final r in rooms) DropdownMenuItem(value: r.id, child: Text(r.name))],
                    onChanged: (v) {
                      if (v != null) _apply(_l.copyWith(roomId: v), now: true);
                    },
                  ),
                ),
              ),
          ]),
          FilledButton(
            onPressed: () async {
              await _save.flush();
              if (context.mounted) Navigator.pop(context);
            },
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(s.ok),
              Text('${Money.format(sum)} $cur'),
            ]),
          ),
        ]),
      ),
    );
  }
}

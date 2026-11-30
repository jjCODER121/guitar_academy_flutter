import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/debouncer.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/estimates_repo.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';

Future<void> showPaymentSheet(BuildContext context, int estimateId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PaymentSheet(estimateId: estimateId),
    );

/// Скидка (нет / % / сумма) и аванс. Автосохранение.
class _PaymentSheet extends ConsumerStatefulWidget {
  final int estimateId;
  const _PaymentSheet({required this.estimateId});

  @override
  ConsumerState<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<_PaymentSheet> {
  final _debounce = Debouncer(const Duration(milliseconds: 400));
  TextEditingController? _discount;
  TextEditingController? _advance;
  DiscountMode _mode = DiscountMode.none;
  late final EstimatesRepo _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(estimatesRepoProvider);
  }

  void _init(Estimate e) {
    if (_discount != null) return;
    _mode = e.discountMode;
    _discount = TextEditingController(text: e.discountValue == 0 ? '' : Money.toInput(e.discountValue));
    _advance = TextEditingController(text: e.advanceDirams == 0 ? '' : Money.toInput(e.advanceDirams));
  }

  void _save() {
    // Для процента используем тот же парсер: "12,5" → 1250 базисных пунктов.
    final dv = Money.parse(_discount!.text.isEmpty ? '0' : _discount!.text) ?? 0;
    final adv = Money.parse(_advance!.text.isEmpty ? '0' : _advance!.text) ?? 0;
    final data = EstimatesCompanion(
      discountMode: Value(_mode),
      discountValue: Value(_mode == DiscountMode.percent ? dv.clamp(0, 10000) : dv),
      advanceDirams: Value(adv),
    );
    _debounce.run(() => _repo.updateEstimate(widget.estimateId, data));
  }

  @override
  void dispose() {
    _debounce.dispose();
    _discount?.dispose();
    _advance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final e = ref.watch(estimateProvider(widget.estimateId)).valueOrNull;
    final t = ref.watch(totalsProvider(widget.estimateId));
    if (e == null) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
    _init(e);
    final cur = e.currencySymbol;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.totalsAndPayment, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<DiscountMode>(
            segments: [
              ButtonSegment(value: DiscountMode.none, label: Text(s.discountNone)),
              ButtonSegment(value: DiscountMode.percent, label: const Text('%')),
              ButtonSegment(value: DiscountMode.amount, label: Text(cur)),
            ],
            selected: {_mode},
            showSelectedIcon: false,
            onSelectionChanged: (v) {
              setState(() => _mode = v.first);
              _save();
            },
          ),
          if (_mode != DiscountMode.none) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _discount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: _mode == DiscountMode.percent ? s.discountPercent : s.discountAmount,
                suffixText: _mode == DiscountMode.percent ? '%' : cur,
              ),
              onChanged: (_) => _save(),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _advance,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: s.advance, suffixText: cur, prefixIcon: const Icon(Icons.payments)),
            onChanged: (_) => _save(),
          ),
          const SizedBox(height: 16),
          _row(s.subtotal, t.subtotal, cur),
          _row(s.discount, -t.discount, cur),
          _row(s.total, t.total, cur, bold: true),
          _row(s.advance, -t.advance, cur),
          const Divider(),
          _row(s.toPay, t.toPay, cur, bold: true, big: true),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              await _debounce.flush();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.ok),
          ),
        ]),
      ),
    );
  }

  Widget _row(String l, int v, String cur, {bool bold = false, bool big = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(l, style: TextStyle(fontSize: big ? 18 : 15, fontWeight: bold ? FontWeight.w700 : null))),
          Text(Money.formatWithSymbol(v, cur),
              style: TextStyle(fontSize: big ? 22 : 15, fontWeight: bold ? FontWeight.w700 : null)),
        ]),
      );
}

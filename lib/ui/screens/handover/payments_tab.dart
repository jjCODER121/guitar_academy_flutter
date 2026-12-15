import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import 'handover_widgets.dart';

/// Оплаты: сколько оплачено и сколько осталось, список и новая оплата.
class PaymentsTab extends ConsumerStatefulWidget {
  final int estimateId;
  const PaymentsTab({super.key, required this.estimateId});

  @override
  ConsumerState<PaymentsTab> createState() => _PaymentsTabState();
}

class _PaymentsTabState extends ConsumerState<PaymentsTab> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _method = 'cash';
  DateTime _date = DateTime.now();
  bool _touched = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _add(int remaining) async {
    final v = Money.parse(_amount.text);
    if (v == null || v <= 0) return;
    await ref.read(handoverRepo).addPayment(widget.estimateId, v, _date, _method, _note.text.trim());
    setState(() {
      _touched = false;
      _note.clear();
      _date = DateTime.now();
    });
    if (mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final sum = ref.watch(handoverSummaryProvider(widget.estimateId));
    final pays = ref.watch(paymentsProvider(widget.estimateId)).valueOrNull ?? const <Payment>[];
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final e = ref.watch(estimateProvider(widget.estimateId)).valueOrNull;
    if (sum == null || e == null) return const SizedBox();
    final remaining = sum.remaining;

    // Сумма по умолчанию — весь остаток.
    if (!_touched) _amount.text = remaining > 0 ? Money.toInput(remaining) : '';
    final entered = Money.parse(_amount.text) ?? 0;
    final after = remaining - entered;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _kv(s.h('totalFact'), Money.format(sum.fact.total), c),
          const SizedBox(height: 4),
          _kv(s.h('paid'), Money.format(sum.paid), c, color: const Color(0xFF17633F)),
          Divider(height: 20, color: c.border),
          Row(children: [
            Expanded(child: Text(remaining < 0 ? s.h('overpaid') : s.h('remaining'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            Text('${Money.format(remaining.abs())} $cur', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: sum.paidShare,
              minHeight: 7,
              backgroundColor: c.chipBg,
              color: const Color(0xFF17633F),
            ),
          ),
          const SizedBox(height: 6),
          Text('${s.h('paidShare')} ${(sum.paidShare * 100).round()} %', style: TextStyle(fontSize: 12.5, color: c.muted)),
        ]),
      ),
      CapsTitle(s.h('payments')),
      if (pays.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(s.h('noPayments'), textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
        ),
      for (final p in pays) ...[
        Material(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xFFE3F3EA), borderRadius: BorderRadius.circular(10)),
              child: Icon(
                p.method == 'card' ? Icons.credit_card : (p.method == 'transfer' ? Icons.swap_horiz : Icons.payments_outlined),
                color: const Color(0xFF17633F),
              ),
            ),
            title: Text(p.note.trim().isNotEmpty ? p.note : s.hMethod(p.method), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${formatDate(p.date)} · ${s.hMethod(p.method).toLowerCase()}'),
            trailing: Text(Money.format(p.amount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            onLongPress: () async {
              if (await confirmDialog(context, s, s.h('deletePaymentQ'))) {
                await ref.read(handoverRepo).deletePayment(p);
              }
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 6),
      // ---------- новая оплата
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.navy, width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.h('newPayment'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text('${s.h('amount')}, $cur', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
          const SizedBox(height: 4),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]'))],
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            onChanged: (_) => setState(() => _touched = true),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in const ['cash', 'transfer', 'card'])
              ChoiceChip(
                label: Text(s.hMethod(m)),
                selected: _method == m,
                showCheckmark: false,
                onSelected: (_) => setState(() => _method = m),
              ),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: s.h('paymentNote')),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(formatDate(_date)),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (d != null) setState(() => _date = d);
              },
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 54), backgroundColor: const Color(0xFF17633F)),
            onPressed: entered > 0 ? () => _add(remaining) : null,
            child: Text(
              entered > 0 ? '${s.h('addPayment')} — ${s.h('remainingWillBe')} ${Money.format(after < 0 ? 0 : after)}' : s.h('addPayment'),
              textAlign: TextAlign.center,
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _kv(String k, String v, AppColors c, {Color? color}) => Row(children: [
        Expanded(child: Text(k, style: TextStyle(fontSize: 14, color: c.muted))),
        Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color ?? c.text)),
      ]);
}

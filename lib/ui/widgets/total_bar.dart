import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/utils/money.dart';
import '../../domain/estimate_totals.dart';
import 'retro_widgets.dart';

/// Итоговая сумма, всегда закреплённая внизу экрана сметы.
/// Нажатие разворачивает разбивку: материалы / работы / расходы / скидка / аванс.
class TotalBar extends StatefulWidget {
  final EstimateTotals totals;
  final String currency;
  final S s;
  final VoidCallback? onEditDiscount;

  const TotalBar({super.key, required this.totals, required this.currency, required this.s, this.onEditDiscount});

  @override
  State<TotalBar> createState() => _TotalBarState();
}

class _TotalBarState extends State<TotalBar> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.totals;
    final s = widget.s;
    final cur = widget.currency;
    const small = TextStyle(color: Colors.white, fontSize: 15);
    Widget line(String l, int v, {TextStyle style = small}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(l, style: style)),
            Text(Money.formatWithSymbol(v, cur), style: style),
          ]),
        );

    final mainLabel = t.advance != 0 ? s.toPay : s.total;
    final mainValue = t.advance != 0 ? t.toPay : t.total;

    return RetroPanel(
      padding: EdgeInsets.zero,
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.bottomCenter,
                child: _expanded
                    ? Column(children: [
                        line(s.materials, t.materials),
                        line(s.worksSum, t.works),
                        line(s.expenses, t.expenses),
                        if (t.discount != 0) line(s.discount, -t.discount),
                        if (t.advance != 0) ...[
                          line(s.total, t.total),
                          line(s.advance, -t.advance),
                        ],
                        if (widget.onEditDiscount != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: widget.onEditDiscount,
                              icon: const Icon(Icons.percent, color: Colors.white),
                              label: Text(s.totalsAndPayment, style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                        const Divider(color: Colors.white38, height: 12),
                      ])
                    : const SizedBox(width: double.infinity),
              ),
              Row(children: [
                Icon(_expanded ? Icons.expand_more : Icons.expand_less, color: Colors.white70),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(mainLabel.toUpperCase(),
                      style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ),
                FittedBox(
                  child: Text(
                    Money.formatWithSymbol(mainValue, cur),
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

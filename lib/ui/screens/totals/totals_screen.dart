import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../state/documents.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import 'totals_sections.dart';

/// Итоги и вид документа: «Детали + услуги» или «Только детали»,
/// скидка, аванс 30/50/0 %, такси, мини-превью настоящего документа.
class TotalsScreen extends ConsumerWidget {
  final int estimateId;
  const TotalsScreen({super.key, required this.estimateId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(estimateId)).valueOrNull;
    final lines = ref.watch(linesProvider(estimateId)).valueOrNull ?? const <EstimateLine>[];
    final t = ref.watch(totalsProvider(estimateId));
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    if (e == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final repo = ref.read(estimatesRepo);
    final full = e.docKind == DocKind.full;

    // Подписанная заказчиком смета не меняется.
    Future<void> set(EstimatesCompanion d) async {
      if (!e.locked) await repo.update(estimateId, d);
    }

    Widget row(String l, String v, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(l, style: TextStyle(color: strong ? c.text : c.muted, fontWeight: strong ? FontWeight.w700 : null))),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.totalsTitle),
          Text('${s.estimateNo} ${e.number} · ${s.positions(lines.length)}',
              style: TextStyle(fontSize: 12.5, color: c.onNavyMuted, fontWeight: FontWeight.w400)),
        ]),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), children: [
        Text(s.docKind, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
        const SizedBox(height: 8),
        Row(children: [
          for (final k in DocKind.values) ...[
            Expanded(
              child: _KindCard(
                title: s.docKindTitle(k),
                sub: s.docKindSub(k),
                selected: e.docKind == k,
                onTap: () => set(EstimatesCompanion(docKind: Value(k))),
              ),
            ),
            if (k == DocKind.full) const SizedBox(width: 8),
          ],
        ]),
        const SizedBox(height: 12),
        SectionCard(children: [
          row(s.materials, Money.format(t.materials)),
          if (full) row(s.work, Money.format(t.work)),
          row(s.extras, Money.format(t.extras)),
          if (full)
            Row(children: [
              Expanded(child: Text(s.discount, style: TextStyle(color: c.muted))),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44), padding: const EdgeInsets.symmetric(horizontal: 12)),
                onPressed: e.locked ? null : () async {
                  final v = await numberPrompt(context, s,
                      title: s.discount, initial: Money.toInput(e.discount), parse: Money.parse, suffix: cur);
                  if (v != null) await set(EstimatesCompanion(discount: Value(v)));
                },
                child: Text(t.discount == 0 ? '0' : '−${Money.format(t.discount)}',
                    style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
              ),
            ]),
          const Divider(height: 20),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(child: Text(full ? s.toPay : s.totalParts, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text('${Money.format(t.total)} $cur',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
          ]),
          if (full) ...[
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(s.advance, style: TextStyle(color: c.muted))),
              for (final p in const [30, 50, 0])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(p == 0 ? '0' : '$p%'),
                    selected: e.advancePercent == p,
                    onSelected: (_) => set(EstimatesCompanion(advancePercent: Value(p))),
                  ),
                ),
              const SizedBox(width: 8),
              Text(Money.format(t.advance), style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            if (t.advance > 0) row(s.remainder, Money.format(t.remainder)),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(s.workNotIncluded, style: TextStyle(fontSize: 12.5, color: c.muted)),
            ),
        ]),
        const SizedBox(height: 12),
        _MiniPreview(estimateId: estimateId, kind: e.docKind, s: s),
        const SizedBox(height: 12),
        SectionCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.taxiSeparate, style: const TextStyle(fontSize: 14.5)),
            subtitle: e.taxiSeparate ? null : Text(s.taxiSeparateHint, style: TextStyle(fontSize: 12, color: c.muted)),
            value: e.taxiSeparate,
            onChanged: (v) => set(EstimatesCompanion(taxiSeparate: Value(v))),
          ),
        ]),
        const SizedBox(height: 12),
        EstimateConditionsCard(estimate: e),
        const SizedBox(height: 12),
        EstimateSignaturesCard(estimate: e),
      ]),
      bottomNavigationBar: BottomPanel(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            icon: const Icon(Icons.visibility_outlined),
            label: Text(s.viewDocument),
            onPressed: () => context.push('/estimate/$estimateId/preview?kind=${full ? 'full' : 'parts'}'),
          ),
          const SizedBox(height: 6),
          Text(s.checkFirst, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.muted)),
        ]),
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  final String title, sub;
  final bool selected;
  final VoidCallback onTap;
  const _KindCard({required this.title, required this.sub, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? primary : c.border, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: selected ? primary : c.text)),
            Text(sub, style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ),
      ),
    );
  }
}

/// Уменьшенная первая страница настоящего PDF.
class _MiniPreview extends ConsumerWidget {
  final int estimateId;
  final DocKind kind;
  final S s;
  const _MiniPreview({required this.estimateId, required this.kind, required this.s});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final pages = ref.watch(pdfPagesProvider((key: (id: estimateId, kind: kind), dpi: 36)));
    final open = () => context.push('/estimate/$estimateId/preview?kind=${kind == DocKind.full ? 'full' : 'parts'}');
    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 92,
              height: 130,
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: c.border), borderRadius: BorderRadius.circular(6)),
              clipBehavior: Clip.antiAlias,
              child: pages.when(
                data: (p) => p.isEmpty ? const SizedBox() : Image.memory(p.first, fit: BoxFit.cover, gaplessPlayback: true),
                loading: () => const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                error: (e, _) => const Icon(Icons.error_outline),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.docWithLogo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(s.docWithLogoSub, style: TextStyle(fontSize: 12.5, color: c.muted)),
                const SizedBox(height: 8),
                Text(s.openPreview,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

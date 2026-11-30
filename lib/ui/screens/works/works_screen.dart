import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/search/fuzzy_search.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../state/providers.dart';
import '../../widgets/retro_widgets.dart';

/// Прайс работ мастера, сгруппированный по категориям.
class WorksScreen extends ConsumerStatefulWidget {
  const WorksScreen({super.key});

  @override
  ConsumerState<WorksScreen> createState() => _WorksScreenState();
}

class _WorksScreenState extends ConsumerState<WorksScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final works = ref.watch(worksProvider);
    final cats = ref.watch(workCategoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final cur = ref.watch(profileProvider).valueOrNull?.currencySymbol ?? 'смн';

    return Scaffold(
      appBar: AppBar(title: Text(s.works)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'newWork',
        tooltip: s.newWork,
        onPressed: () => context.push('/work/new'),
        child: const Icon(Icons.add, size: 34),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(hintText: s.search, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: works.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (all) {
              if (_query.trim().isNotEmpty) {
                final hits = FuzzySearch<Work>([
                  for (final w in all) SearchEntry(value: w, text: w.name, popularity: w.useCount),
                ]).search(_query, limit: 200).map((h) => h.value).toList();
                if (hits.isEmpty) return EmptyState(icon: Icons.search_off, text: s.nothingFound);
                return ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [for (final w in hits) _tile(context, w, cur)],
                );
              }
              // Группировка по категориям в порядке справочника.
              final groups = <int?, List<Work>>{};
              for (final w in all) {
                (groups[w.categoryId] ??= []).add(w);
              }
              for (final g in groups.values) {
                g.sort((a, b) => a.name.compareTo(b.name));
              }
              final order = [...cats.map((c) => c.id), null];
              return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
                for (final cid in order)
                  if (groups[cid]?.isNotEmpty ?? false) ...[
                    SectionHeader(cid == null ? '—' : cats.firstWhere((c) => c.id == cid).title(s)),
                    for (final w in groups[cid]!) _tile(context, w, cur),
                  ],
              ]);
            },
          ),
        ),
      ]),
    );
  }

  Widget _tile(BuildContext context, Work w, String cur) => ListTile(
        minVerticalPadding: 10,
        leading: Icon(w.isCustom ? Icons.person : Icons.handyman, color: Theme.of(context).colorScheme.primary),
        title: Text(w.name, style: const TextStyle(fontSize: 16)),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(Money.formatWithSymbol(w.priceDirams, cur), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Text('/${w.unit}', style: Theme.of(context).textTheme.bodySmall),
        ]),
        onTap: () => context.push('/work/${w.id}'),
      );
}

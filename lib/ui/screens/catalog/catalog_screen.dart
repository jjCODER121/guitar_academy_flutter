import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/search/fuzzy_search.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../state/providers.dart';
import '../../widgets/retro_widgets.dart';

/// Каталог деталей: поиск с опечатками + фильтр по категориям.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _query = '';
  int? _categoryId;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final parts = ref.watch(partsProvider);
    final cats = ref.watch(partCategoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final media = ref.watch(mediaStoreProvider);
    final cur = ref.watch(profileProvider).valueOrNull?.currencySymbol ?? 'смн';
    final catName = {for (final c in cats) c.id: c.title(s)};

    return Scaffold(
      appBar: AppBar(title: Text(s.catalog)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'newPart',
        tooltip: s.newPart,
        onPressed: () => context.push('/part/new'),
        child: const Icon(Icons.add, size: 34),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: TextField(
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(hintText: s.searchHint, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(s.all),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
              ),
              for (final c in cats)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(c.title(s)),
                    selected: _categoryId == c.id,
                    onSelected: (_) => setState(() => _categoryId = c.id),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: parts.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (all) {
              var list = all.where((p) => _categoryId == null || p.categoryId == _categoryId).toList();
              if (_query.trim().isNotEmpty) {
                list = FuzzySearch<Part>([
                  for (final p in list)
                    SearchEntry(
                      value: p,
                      text: '${p.name} ${p.brand} ${p.model} ${p.size} ${p.purpose} ${catName[p.categoryId] ?? ''}',
                      popularity: p.useCount,
                    ),
                ]).search(_query, limit: 300).map((h) => h.value).toList();
              }
              if (list.isEmpty) return EmptyState(icon: Icons.search_off, text: s.nothingFound);
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (c, i) {
                  final p = list[i];
                  final sub = [p.brand, p.model, p.size, p.purpose].where((x) => x.isNotEmpty).join(' · ');
                  final d = p.priceDate;
                  return ListTile(
                    minVerticalPadding: 12,
                    leading: PhotoThumb(path: media.pathSync(p.photoFile), size: 52, fallback: Icons.inventory_2),
                    title: Row(children: [
                      Expanded(child: Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                      if (p.isCustom) Icon(Icons.person, size: 16, color: Theme.of(context).colorScheme.primary),
                    ]),
                    subtitle: Text([
                      if (sub.isNotEmpty) sub,
                      catName[p.categoryId] ?? '',
                    ].where((x) => x.isNotEmpty).join('\n')),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(Money.formatWithSymbol(p.priceDirams, cur), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Text('/${p.unit}', style: Theme.of(context).textTheme.bodySmall),
                        if (d != null)
                          Text('${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year % 100}',
                              style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    onTap: () => context.push('/part/${p.id}'),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

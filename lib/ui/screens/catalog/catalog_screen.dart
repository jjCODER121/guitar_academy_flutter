import 'package:drift/drift.dart' show Value;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/search/fuzzy_search.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../services/catalog_excel.dart';
import '../../../services/file_services.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';

/// Каталог: таблица по категориям, цены правятся прямо в ячейке.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _q = '';
  int? _cat;

  Future<void> _editPrice(S s, CatalogItem i, {required bool service}) async {
    final cur = ref.read(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final v = await numberPrompt(
      context,
      s,
      title: '${service ? s.servicePrice : s.partPrice} — ${i.name}',
      initial: Money.toInput(service ? i.servicePrice : i.partPrice),
      parse: Money.parse,
      suffix: cur,
    );
    if (v == null) return;
    await ref.read(catalogRepo).updatePrices(i.id, part: service ? null : v, service: service ? v : null);
  }

  Future<void> _export(S s) async {
    final items = ref.read(catalogProvider).valueOrNull ?? const <CatalogItem>[];
    final cats = ref.read(categoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final bytes = CatalogExcel.export(items, cats);
    final where = await Downloads.save('Каталог_${formatDate(DateTime.now()).replaceAll('.', '-')}.xlsx', bytes, xlsxMime);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.savedTo(where))));
  }

  Future<void> _import(S s) async {
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'Excel', extensions: ['xlsx'], mimeTypes: [xlsxMime]),
    ]);
    if (f == null) return;
    try {
      final rows = CatalogExcel.parse(await f.readAsBytes());
      final repo = ref.read(catalogRepo);
      final cats = {for (final c in await repo.getCategories()) c.nameRu.toLowerCase(): c.id};
      for (final r in rows) {
        int? catId;
        if (r.category.isNotEmpty) {
          catId = cats[r.category.toLowerCase()] ??= await repo.addCategory(r.category);
        }
        final existing = r.id == null ? null : await repo.getItem(r.id!);
        await repo.save(r.data.copyWith(
          id: existing == null ? const Value.absent() : Value(existing.id),
          categoryId: Value(catId),
        ));
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.imported(rows.length))));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final items = ref.watch(catalogProvider).valueOrNull ?? const <CatalogItem>[];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final media = ref.watch(mediaProvider);
    final names = {for (final x in cats) x.id: x.title(s)};

    var list = items.where((i) => _cat == null || i.categoryId == _cat).toList();
    if (_q.trim().isNotEmpty) {
      list = FuzzySearch<CatalogItem>([
        for (final i in list)
          SearchEntry(value: i, text: '${i.name} ${i.brand} ${i.model} ${i.size} ${i.purpose} ${names[i.categoryId] ?? ''}'),
      ]).search(_q, limit: 500).map((h) => h.value).toList();
    } else {
      list.sort((a, b) => a.name.compareTo(b.name));
    }

    // Группы по категориям в порядке справочника.
    final groups = <int?, List<CatalogItem>>{};
    for (final i in list) {
      (groups[i.categoryId] ??= []).add(i);
    }
    final order = [...cats.map((x) => x.id), null].where((id) => groups[id]?.isNotEmpty ?? false);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.catalog),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) => v == 'imp' ? _import(s) : _export(s),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'imp', child: ListTile(leading: const Icon(Icons.upload_file), title: Text(s.importExcel))),
              PopupMenuItem(value: 'exp', child: ListTile(leading: const Icon(Icons.download), title: Text(s.exportExcel))),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newItem',
        backgroundColor: c.navy,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/item/new'),
        icon: const Icon(Icons.add),
        label: Text(s.newItem),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            decoration: InputDecoration(hintText: s.searchHint, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(s.all), selected: _cat == null, onSelected: (_) => setState(() => _cat = null)),
            ),
            for (final x in cats)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(x.title(s)), selected: _cat == x.id, onSelected: (_) => setState(() => _cat = x.id)),
              ),
          ]),
        ),
        // Заголовок таблицы
        Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: c.navy, borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
          child: Row(children: [
            Expanded(child: Text(s.name, style: _h)),
            SizedBox(width: _w, child: Text(s.partWord, style: _h, textAlign: TextAlign.right)),
            SizedBox(width: _w, child: Text(s.serviceWord, style: _h, textAlign: TextAlign.right)),
            SizedBox(width: _w + 6, child: Text(s.perUnit, style: _h, textAlign: TextAlign.right, maxLines: 2)),
          ]),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyState(icon: Icons.search_off, text: s.nothingFound)
              : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
                  for (final id in order) ...[
                    Container(
                      color: c.chipBg,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      child: Text(id == null ? '—' : names[id]!,
                          style: TextStyle(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                    ),
                    for (final i in groups[id]!) _row(context, s, c, i, media.pathSync(i.photoFile)),
                  ],
                ]),
        ),
      ]),
    );
  }

  static const _w = 62.0;
  static const _h = TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600);

  Widget _row(BuildContext context, S s, AppColors c, CatalogItem i, String? photo) {
    final desc = [i.brand, i.model, if (!i.name.contains(i.size)) i.size, i.purpose].where((x) => x.isNotEmpty).join(' · ');
    Widget price(int v, Color color, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Container(
            width: _w,
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.centerRight,
            child: Text(v == 0 ? '—' : Money.format(v),
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13.5, decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dotted, decorationColor: color)),
          ),
        );
    return Material(
      color: c.card,
      child: InkWell(
        onTap: () => context.push('/item/${i.id}'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
          child: Row(children: [
            PhotoBox(path: photo, size: 40, icon: Icons.plumbing),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                if (desc.isNotEmpty) Text(desc, style: TextStyle(fontSize: 11.5, color: c.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(i.unit, style: TextStyle(fontSize: 11.5, color: c.muted)),
              ]),
            ),
            price(i.partPrice, c.partText, () => _editPrice(s, i, service: false)),
            i.kind == ItemKind.extra
                ? SizedBox(width: _w, child: Text('—', textAlign: TextAlign.right, style: TextStyle(color: c.muted)))
                : price(i.servicePrice, c.serviceText, () => _editPrice(s, i, service: true)),
            SizedBox(
              width: _w + 6,
              child: Text(Money.format(i.partPrice + (i.kind == ItemKind.extra ? 0 : i.servicePrice)),
                  textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            ),
          ]),
        ),
      ),
    );
  }
}

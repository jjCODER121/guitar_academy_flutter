import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/search/fuzzy_search.dart';
import '../../../core/utils/money.dart';
import '../../../data/repositories/estimates_repo.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/retro_widgets.dart';

Color statusColor(EstimateStatus st) => switch (st) {
      EstimateStatus.draft => Colors.grey,
      EstimateStatus.sent => const Color(0xFF0099CC),
      EstimateStatus.approved => const Color(0xFF669900),
      EstimateStatus.inWork => const Color(0xFFFF8800),
      EstimateStatus.done => const Color(0xFF2E7D32),
      EstimateStatus.cancelled => const Color(0xFFCC0000),
    };

class EstimatesListScreen extends ConsumerStatefulWidget {
  const EstimatesListScreen({super.key});

  @override
  ConsumerState<EstimatesListScreen> createState() => _EstimatesListScreenState();
}

class _EstimatesListScreenState extends ConsumerState<EstimatesListScreen> {
  EstimateStatus? _filter;
  String _query = '';
  bool _searching = false;

  Future<void> _create() async {
    final s = ref.read(stringsProvider);
    final profile = await ref.read(profileRepoProvider).get();
    final number = await ref.read(profileRepoProvider).takeNextEstimateNumber();
    final id = await ref.read(estimatesRepoProvider).create(
          number: number,
          currencySymbol: profile.currencySymbol,
          firstRoomName: s.commonRoom,
        );
    if (mounted) context.push('/estimate/$id');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final list = ref.watch(estimateListProvider);

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: s.search,
                  hintStyle: const TextStyle(color: Colors.white70),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _query = v),
              )
            : Row(children: [
                const Icon(Icons.plumbing),
                const SizedBox(width: 8),
                Text(s.appTitle),
              ]),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _create,
        tooltip: s.newEstimate,
        child: const Icon(Icons.add, size: 34),
      ),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            children: [
              _chip(s.all, _filter == null, () => setState(() => _filter = null)),
              for (final st in EstimateStatus.values)
                _chip(s.statusLabel(st), _filter == st, () => setState(() => _filter = st), color: statusColor(st)),
            ],
          ),
        ),
        Expanded(
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (rows) {
              var filtered = rows.where((r) => _filter == null || r.estimate.status == _filter).toList();
              if (_query.trim().isNotEmpty) {
                final idx = FuzzySearch<EstimateListRow>([
                  for (final r in filtered)
                    SearchEntry(
                      value: r,
                      text: '${r.estimate.number} ${r.estimate.title} ${r.estimate.clientName} '
                          '${r.estimate.clientPhone} ${r.estimate.objectAddress}',
                    ),
                ]);
                filtered = idx.search(_query, limit: 200).map((h) => h.value).toList();
              }
              if (filtered.isEmpty) {
                return EmptyState(icon: Icons.description_outlined, text: rows.isEmpty ? s.emptyEstimates : s.nothingFound);
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 96, top: 4),
                itemCount: filtered.length,
                itemBuilder: (c, i) => _EstimateCard(row: filtered[i], s: s),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap, {Color? color}) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          avatar: color == null ? null : CircleAvatar(backgroundColor: color, radius: 6),
        ),
      );
}

class _EstimateCard extends ConsumerWidget {
  final EstimateListRow row;
  final S s;
  const _EstimateCard({required this.row, required this.s});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = row.estimate;
    final t = row.totals;
    final subtitle = [e.clientName, e.objectAddress].where((x) => x.trim().isNotEmpty).join(' · ');
    final d = e.updatedAt;
    final date = '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

    return Card(
      child: InkWell(
        onTap: () => context.push('/estimate/${e.id}'),
        onLongPress: () => _menu(context, ref),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 6, color: statusColor(e.status)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('№ ${e.number}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(s.statusLabel(e.status),
                        style: TextStyle(color: statusColor(e.status), fontWeight: FontWeight.w700, fontSize: 13)),
                    const Spacer(),
                    Text(date, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                  if (e.title.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(e.title, style: const TextStyle(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(children: [
                    Text('${row.itemCount} ${s.itemsCount}', style: Theme.of(context).textTheme.bodySmall),
                    const Spacer(),
                    Text(Money.formatWithSymbol(t.total, e.currencySymbol),
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.copy), title: Text(s.duplicate), onTap: () => Navigator.pop(ctx, 'dup')),
          ListTile(
            leading: Icon(Icons.delete, color: Theme.of(ctx).colorScheme.error),
            title: Text(s.delete),
            onTap: () => Navigator.pop(ctx, 'del'),
          ),
        ]),
      ),
    );
    if (!context.mounted) return;
    final repo = ref.read(estimatesRepoProvider);
    if (action == 'dup') {
      final number = await ref.read(profileRepoProvider).takeNextEstimateNumber();
      final id = await repo.duplicate(row.estimate.id, number);
      if (context.mounted) context.push('/estimate/$id');
    } else if (action == 'del') {
      if (await confirmDialog(context, s, '${s.deleteConfirm}\n№ ${row.estimate.number}')) {
        await repo.deleteEstimate(row.estimate.id);
      }
    }
  }
}

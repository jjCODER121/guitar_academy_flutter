import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/search/fuzzy_search.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/repositories/repos.dart';
import '../../../data/seed/seed_data.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';

/// Создать смету и открыть её. Используется и с экрана клиента.
Future<void> createEstimate(BuildContext context, WidgetRef ref, {int? clientId}) async {
  final s = ref.read(stringsProvider);
  final profile = await ref.read(profileRepo).get();
  final number = await ref.read(profileRepo).takeNextNumber();
  final repo = ref.read(estimatesRepo);
  final id = await repo.create(
    number: number,
    advancePercent: profile.defaultAdvancePercent,
    firstRoom: (s.code == 'tg' ? defaultRoomsTg : defaultRoomsRu).first,
  );
  if (clientId != null) {
    final c = await ref.read(clientsRepo).get(clientId);
    if (c != null) await repo.update(id, estimateForClient(c));
  }
  if (context.mounted) context.push('/estimate/$id');
}

class EstimatesScreen extends ConsumerStatefulWidget {
  const EstimatesScreen({super.key});

  @override
  ConsumerState<EstimatesScreen> createState() => _EstimatesScreenState();
}

class _EstimatesScreenState extends ConsumerState<EstimatesScreen> {
  String _q = '';
  EstimateStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final media = ref.watch(mediaProvider);
    final all = ref.watch(summariesProvider).valueOrNull ?? const <EstimateSummary>[];

    var list = all.where((x) => _filter == null || x.estimate.status == _filter).toList();
    if (_q.trim().isNotEmpty) {
      list = FuzzySearch<EstimateSummary>([
        for (final x in list)
          SearchEntry(
            value: x,
            text: '${x.estimate.number} ${x.estimate.clientName} ${x.estimate.clientPhone} '
                '${x.estimate.objectName} ${x.estimate.address}',
          ),
      ]).search(_q, limit: 500).map((h) => h.value).toList();
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newEstimate',
        backgroundColor: c.navy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => createEstimate(context, ref),
        icon: const Icon(Icons.add),
        label: Text(s.newEstimate, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: Column(children: [
        Container(
          color: c.navy,
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 12, 18),
          child: Column(children: [
            Row(children: [
              PhotoBox(path: media.pathSync(profile?.logoFile), size: 44, circle: true, icon: Icons.plumbing, bg: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.myEstimates, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  if ((profile?.company ?? '').isNotEmpty)
                    Text(profile!.company, style: TextStyle(color: c.onNavyMuted, fontSize: 12.5)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              style: const TextStyle(fontSize: 15, color: Color(0xFF1C2430)),
              decoration: InputDecoration(
                hintText: s.searchEstimates,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7785)),
                border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                hintStyle: const TextStyle(color: Color(0xFF6B7785)),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ]),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            children: [
              _chip('${s.all} · ${all.length}', _filter == null, () => setState(() => _filter = null)),
              for (final st in EstimateStatus.values)
                _chip(s.status(st), _filter == st, () => setState(() => _filter = st)),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyState(icon: Icons.description_outlined, text: all.isEmpty ? s.emptyEstimates : s.nothingFound)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _EstimateCard(x: list[i], s: s),
                ),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: sel, onSelected: (_) => onTap()),
      );
}

class _EstimateCard extends ConsumerWidget {
  final EstimateSummary x;
  final S s;
  const _EstimateCard({required this.x, required this.s});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final e = x.estimate;
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final who = [e.clientName, e.address].where((v) => v.trim().isNotEmpty).join(' · ');
    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/estimate/${e.id}'),
        onLongPress: () => _menu(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('№ ${e.number} · ${formatDate(e.date)}', style: TextStyle(fontSize: 12.5, color: c.muted)),
                  const SizedBox(height: 3),
                  Text(e.objectName.isEmpty ? '${s.estimateNo} ${e.number}' : e.objectName,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (who.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(who, style: TextStyle(fontSize: 13.5, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ]),
              ),
              StatusPill(e.status, s),
            ]),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Text('${s.positions(x.lineCount)} · ${s.roomsCount(x.roomCount)}',
                    style: TextStyle(fontSize: 12.5, color: c.muted)),
              ),
              Text('${Money.format(x.totals.total)} $cur',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.copy), title: Text(s.duplicate), onTap: () => Navigator.pop(ctx, 'dup')),
          ListTile(
            leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
            title: Text(s.delete),
            onTap: () => Navigator.pop(ctx, 'del'),
          ),
        ]),
      ),
    );
    if (!context.mounted) return;
    final repo = ref.read(estimatesRepo);
    if (a == 'dup') {
      final n = await ref.read(profileRepo).takeNextNumber();
      final id = await repo.duplicate(x.estimate.id, n);
      if (context.mounted) context.push('/estimate/$id');
    } else if (a == 'del' && await confirmDialog(context, s, '${s.deleteConfirm}\n№ ${x.estimate.number}')) {
      await repo.delete(x.estimate.id);
    }
  }
}

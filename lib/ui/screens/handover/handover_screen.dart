import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import 'fact_tab.dart';
import 'materials_tab.dart';
import 'payments_tab.dart';
import 'photos_tab.dart';
import 'warranty_tab.dart';

/// Сдача объекта: Факт · Оплаты · Материалы · Гарантия · Фото.
/// Внизу всегда «Сформировать документы».
class HandoverScreen extends ConsumerStatefulWidget {
  final int estimateId;
  const HandoverScreen({super.key, required this.estimateId});

  @override
  ConsumerState<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends ConsumerState<HandoverScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this)..addListener(() => setState(() {}));

  int get id => widget.estimateId;

  @override
  void initState() {
    super.initState();
    // Дата сдачи ставится при первом открытии.
    Future.microtask(() => ref.read(handoverRepo).start(id));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final e = ref.read(estimateProvider(id)).valueOrNull;
    final d = await showDatePicker(
      context: context,
      initialDate: e?.handoverAt ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) await ref.read(handoverRepo).setDate(id, d);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(id)).valueOrNull;
    final sum = ref.watch(handoverSummaryProvider(id));
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final groups = ref.watch(photoGroupsProvider(id)).valueOrNull ?? const [];
    final photos = ref.watch(photosProvider(id)).valueOrNull ?? const [];
    if (e == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final signed = e.handoverSignedAt != null;
    final sub = ['${s.estimateNo} ${e.number}', e.clientName].where((x) => x.trim().isNotEmpty).join(' · ');

    final (String label, String value) = switch (_tabs.index) {
      1 => (sum != null && sum.fullyPaid ? s.h('fullyPaid') : s.h('remainingToPay'), '${Money.format(sum == null || sum.remaining < 0 ? 0 : sum.remaining)} $cur'),
      2 => (s.h('materialsFact'), '${Money.format((sum?.fact.materials ?? 0) + (sum?.fact.extras ?? 0))} $cur'),
      4 => (s.h('inPhotoReport'), '${s.hGroups(groups.length)} · ${s.hPhotos(photos.length)}'),
      _ => (s.h('totalFact'), '${Money.format(sum?.fact.total ?? 0)} $cur'),
    };

    return Scaffold(
      body: Column(children: [
        Container(
          color: c.navy,
          padding: EdgeInsets.fromLTRB(4, MediaQuery.of(context).padding.top + 6, 4, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => context.pop(),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.h('title'), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(sub, style: TextStyle(color: c.onNavyMuted, fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: signed ? null : _pickDate,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text(formatDate(e.handoverAt ?? DateTime.now()), style: const TextStyle(fontSize: 13)),
              ),
            ]),
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: c.onNavyMuted,
              dividerColor: Colors.transparent,
              labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              tabs: [
                Tab(text: s.h('tabFact')),
                Tab(text: s.h('tabPay')),
                Tab(text: s.h('tabMat')),
                Tab(text: s.h('tabWar')),
                Tab(text: s.h('tabPhoto')),
              ],
            ),
          ]),
        ),
        if (signed)
          Container(
            width: double.infinity,
            color: c.warnBg,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [
              Icon(Icons.verified_outlined, color: c.serviceText),
              const SizedBox(width: 10),
              Expanded(child: Text(s.h('signedBanner'), style: TextStyle(fontSize: 13, color: c.text))),
              TextButton(
                onPressed: () async {
                  if (await confirmDialog(context, s, s.h('unsignQ'), okLabel: s.h('unsign'))) {
                    await ref.read(handoverRepo).unsign(id);
                  }
                },
                child: Text(s.h('unsign')),
              ),
            ]),
          ),
        Expanded(
          child: TabBarView(controller: _tabs, children: [
            FactTab(estimateId: id, readOnly: signed),
            PaymentsTab(estimateId: id),
            MaterialsTab(estimateId: id, readOnly: signed),
            WarrantyTab(estimateId: id, readOnly: signed),
            PhotosTab(estimateId: id),
          ]),
        ),
        BottomPanel(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(label, style: TextStyle(color: c.muted, fontSize: 13.5))),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
                icon: const Icon(Icons.description_outlined),
                label: Text(s.h('makeDocs')),
                onPressed: () => context.push('/estimate/$id/handover/docs'),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

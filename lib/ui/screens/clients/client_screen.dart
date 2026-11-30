import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/autosave.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/repos.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../estimates/estimates_screen.dart' show createEstimate;

final _clientEstimates =
    StreamProvider.autoDispose.family<List<Estimate>, int>((ref, id) => ref.watch(estimatesRepo).watchByClient(id));

/// Карточка клиента и его сметы. Автосохранение.
class ClientScreen extends ConsumerStatefulWidget {
  final int? clientId;
  const ClientScreen({super.key, this.clientId});

  @override
  ConsumerState<ClientScreen> createState() => _ClientScreenState();
}

class _ClientScreenState extends ConsumerState<ClientScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  final _save = Autosave();
  late final ClientsRepo _repo;
  int? _id;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(clientsRepo);
    _id = widget.clientId;
    if (_id != null) {
      _repo.get(_id!).then((c) {
        if (c == null || !mounted) return;
        setState(() {
          _name.text = c.name;
          _phone.text = c.phone;
          _address.text = c.address;
          _note.text = c.note;
        });
      });
    }
  }

  void _changed() {
    if (_name.text.trim().isEmpty) return;
    final data = ClientsCompanion(
      id: _id == null ? const Value.absent() : Value(_id!),
      name: Value(_name.text.trim()),
      phone: Value(_phone.text.trim()),
      address: Value(_address.text.trim()),
      note: Value(_note.text.trim()),
    );
    _save.run(() async {
      final id = await _repo.save(data);
      if (_id == null && mounted) setState(() => _id = id);
      _id ??= id;
    });
  }

  @override
  void dispose() {
    _save.dispose();
    for (final c in [_name, _phone, _address, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final estimates = _id == null ? const <Estimate>[] : (ref.watch(_clientEstimates(_id!)).valueOrNull ?? const <Estimate>[]);
    final summaries = ref.watch(summariesProvider).valueOrNull ?? const <EstimateSummary>[];
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';

    return Scaffold(
      appBar: AppBar(
        title: Text(_name.text.isEmpty ? s.newClient : _name.text),
        actions: [
          if (_id != null)
            IconButton(
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDialog(context, s, s.deleteConfirm)) {
                  await _repo.delete(_id!);
                  if (context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionCard(children: [
          LabeledField(controller: _name, label: s.client, onChanged: (_) => _changed()),
          LabeledField(controller: _phone, label: s.phone, keyboard: TextInputType.phone, onChanged: (_) => _changed()),
          LabeledField(controller: _address, label: s.address, onChanged: (_) => _changed()),
          LabeledField(controller: _note, label: s.note, lines: 2, onChanged: (_) => _changed()),
        ]),
        const SizedBox(height: 16),
        Text(s.estimates.toUpperCase(),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 8),
        if (estimates.isEmpty) Text(s.noEstimatesYet, style: TextStyle(color: c.muted)),
        for (final e in estimates) ...[
          Material(
            color: c.card,
            borderRadius: BorderRadius.circular(14),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: Text('№ ${e.number} · ${e.objectName.isEmpty ? formatDate(e.date) : e.objectName}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(formatDate(e.date)),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                StatusPill(e.status, s),
                const SizedBox(height: 4),
                Text(
                  '${Money.format(summaries.where((x) => x.estimate.id == e.id).firstOrNull?.totals.total ?? 0)} $cur',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ]),
              onTap: () => context.push('/estimate/${e.id}'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ]),
      bottomNavigationBar: _id == null
          ? null
          : BottomPanel(
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: Text(s.newEstimate),
                onPressed: () async {
                  await _save.flush();
                  if (context.mounted) await createEstimate(context, ref, clientId: _id);
                },
              ),
            ),
    );
  }
}

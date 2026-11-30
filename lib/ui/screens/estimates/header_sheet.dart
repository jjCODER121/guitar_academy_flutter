import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/autosave.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/repos.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';

Future<void> showHeaderSheet(BuildContext context, int estimateId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _HeaderSheet(estimateId: estimateId),
    );

/// Заказчик, объект, дата, срок работ и статус. Автосохранение.
/// Новый заказчик сразу попадает в список «Клиенты».
class _HeaderSheet extends ConsumerStatefulWidget {
  final int estimateId;
  const _HeaderSheet({required this.estimateId});

  @override
  ConsumerState<_HeaderSheet> createState() => _HeaderSheetState();
}

class _HeaderSheetState extends ConsumerState<_HeaderSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _object = TextEditingController();
  final _address = TextEditingController();
  final _term = TextEditingController();
  final _save = Autosave();
  late final EstimatesRepo _repo;
  late final ClientsRepo _clients;
  Estimate? _e;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(estimatesRepo);
    _clients = ref.read(clientsRepo);
    _repo.get(widget.estimateId).then((e) {
      if (e == null || !mounted) return;
      setState(() {
        _e = e;
        _name.text = e.clientName;
        _phone.text = e.clientPhone;
        _object.text = e.objectName;
        _address.text = e.address;
        _term.text = e.workTerm;
      });
    });
  }

  void _changed() {
    final data = EstimatesCompanion(
      clientName: Value(_name.text.trim()),
      clientPhone: Value(_phone.text.trim()),
      objectName: Value(_object.text.trim()),
      address: Value(_address.text.trim()),
      workTerm: Value(_term.text.trim()),
    );
    _save.run(() => _repo.update(widget.estimateId, data));
  }

  /// Привязать заказчика к справочнику клиентов (создать или обновить).
  Future<void> _syncClient() async {
    // Значения читаем сразу: контроллеры будут уничтожены раньше, чем закончится запись.
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final address = _address.text.trim();
    if (name.isEmpty) return;
    final e = await _repo.get(widget.estimateId);
    final id = await _clients.save(ClientsCompanion(
      id: e?.clientId == null ? const Value.absent() : Value(e!.clientId!),
      name: Value(name),
      phone: Value(phone),
      address: Value(address),
    ));
    await _repo.update(widget.estimateId, EstimatesCompanion(clientId: Value(id)));
  }

  @override
  void dispose() {
    _save.dispose();
    _syncClient();
    for (final c in [_name, _phone, _object, _address, _term]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickClient() async {
    final s = ref.read(stringsProvider);
    final list = ref.read(clientsProvider).valueOrNull ?? const <Client>[];
    final c = await showModalBottomSheet<Client>(
      context: context,
      builder: (ctx) => SafeArea(
        child: list.isEmpty
            ? Padding(padding: const EdgeInsets.all(24), child: Text(s.nothingFound))
            : ListView(shrinkWrap: true, children: [
                for (final x in list)
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(x.name),
                    subtitle: Text([x.phone, x.address].where((v) => v.isNotEmpty).join(' · ')),
                    onTap: () => Navigator.pop(ctx, x),
                  ),
              ]),
      ),
    );
    if (c == null) return;
    await _save.flush();
    await _repo.update(widget.estimateId, estimateForClient(c));
    setState(() {
      _name.text = c.name;
      _phone.text = c.phone;
      _address.text = c.address;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final live = ref.watch(estimateProvider(widget.estimateId)).valueOrNull ?? _e;
    if (live == null) return const SizedBox(height: 240, child: Center(child: CircularProgressIndicator()));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(s.headerEdit, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          LabeledField(controller: _name, label: s.client, onChanged: (_) => _changed()),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: _pickClient, icon: const Icon(Icons.people_outline), label: Text(s.pickClient)),
          ),
          LabeledField(controller: _phone, label: s.clientPhone, keyboard: TextInputType.phone, onChanged: (_) => _changed()),
          LabeledField(controller: _object, label: s.object, hint: 'квартира, ванная + кухня', onChanged: (_) => _changed()),
          LabeledField(controller: _address, label: s.address, onChanged: (_) => _changed()),
          LabeledField(controller: _term, label: s.workTerm, hint: s.workTermHint, onChanged: (_) => _changed()),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('${s.date}: ${formatDate(live.date)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context, initialDate: live.date, firstDate: DateTime(2020), lastDate: DateTime(2100));
                  if (d != null) await _repo.update(widget.estimateId, EstimatesCompanion(date: Value(d)));
                },
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Text(s.statusLabel, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final st in EstimateStatus.values)
              ChoiceChip(
                label: Text(s.status(st)),
                selected: live.status == st,
                onSelected: (_) => _repo.update(widget.estimateId, EstimatesCompanion(status: Value(st))),
              ),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await _save.flush();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(s.ok),
          ),
        ]),
      ),
    );
  }
}

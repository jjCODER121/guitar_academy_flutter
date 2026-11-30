import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/search/fuzzy_search.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/works_repo.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/retro_widgets.dart';
import '../catalog/part_edit_screen.dart' show commonUnits;

final _linksProvider = StreamProvider.autoDispose.family<List<WorkLinkView>, int>(
    (ref, workId) => ref.watch(worksRepoProvider).watchLinksForWork(workId));

/// Карточка работы + связи с устройствами (смеситель → установка смесителя).
class WorkEditScreen extends ConsumerStatefulWidget {
  final int? workId;
  const WorkEditScreen({super.key, this.workId});

  @override
  ConsumerState<WorkEditScreen> createState() => _WorkEditScreenState();
}

class _WorkEditScreenState extends ConsumerState<WorkEditScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _unit = TextEditingController(text: 'шт');
  final _price = TextEditingController();
  final _note = TextEditingController();
  int? _categoryId;
  Work? _orig;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.workId != null) {
      final w = await ref.read(worksRepoProvider).getWork(widget.workId!);
      if (w != null) {
        _orig = w;
        _name.text = w.name;
        _unit.text = w.unit;
        _price.text = Money.toInput(w.priceDirams);
        _note.text = w.note;
        _categoryId = w.categoryId;
      }
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    for (final c in [_name, _unit, _price, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool stay = false}) async {
    if (!_form.currentState!.validate()) return;
    final id = await ref.read(worksRepoProvider).saveWork(WorksCompanion(
          id: _orig == null ? const Value.absent() : Value(_orig!.id),
          name: Value(_name.text.trim()),
          unit: Value(_unit.text.trim().isEmpty ? 'шт' : _unit.text.trim()),
          priceDirams: Value(Money.parse(_price.text.isEmpty ? '0' : _price.text)!),
          note: Value(_note.text.trim()),
          categoryId: Value(_categoryId),
          isCustom: _orig == null ? const Value(true) : const Value.absent(),
        ));
    if (!mounted) return;
    if (stay && _orig == null) {
      context.pushReplacement('/work/$id');
    } else {
      context.pop();
    }
  }

  Future<void> _linkCategory() async {
    final s = ref.read(stringsProvider);
    final cats = ref.read(partCategoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final picked = await showModalBottomSheet<CatalogCategory>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final c in cats)
            ListTile(leading: const Icon(Icons.folder), title: Text(c.title(s)), onTap: () => Navigator.pop(ctx, c)),
        ]),
      ),
    );
    if (picked != null) await ref.read(worksRepoProvider).linkToCategory(_orig!.id, picked.id);
  }

  Future<void> _linkPart() async {
    final part = await showModalBottomSheet<Part>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _PartPicker(),
    );
    if (part != null) await ref.read(worksRepoProvider).linkToPart(_orig!.id, part.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final cats = ref.watch(workCategoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final cur = ref.watch(profileProvider).valueOrNull?.currencySymbol ?? 'смн';
    String? req(String? v) => (v == null || v.trim().isEmpty) ? s.requiredField : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.workId == null ? s.newWork : s.editWork),
        actions: [
          if (_orig != null)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                if (await confirmDialog(context, s, '${s.deleteConfirm}\n«${_orig!.name}»')) {
                  await ref.read(worksRepoProvider).deleteWork(_orig!.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
      bottomNavigationBar: RetroPanel(
        child: SafeArea(
          top: false,
          child: RetroButton(label: s.save, icon: Icons.save, expand: true, color: const Color(0xFF669900), onPressed: _save),
        ),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.all(12), children: [
                TextFormField(
                  controller: _name,
                  validator: req,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(labelText: s.name),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  value: cats.any((c) => c.id == _categoryId) ? _categoryId : null,
                  decoration: InputDecoration(labelText: s.category),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('—')),
                    for (final c in cats) DropdownMenuItem<int?>(value: c.id, child: Text(c.title(s))),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                      decoration: InputDecoration(labelText: s.price, suffixText: cur),
                      validator: (v) => Money.parse(v == null || v.isEmpty ? '0' : v) == null ? s.invalidNumber : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: TextFormField(controller: _unit, validator: req, decoration: InputDecoration(labelText: s.unit))),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final u in [...commonUnits, 'выезд', 'система'])
                    ChoiceChip(label: Text(u), selected: _unit.text == u, onSelected: (_) => setState(() => _unit.text = u)),
                ]),
                const SizedBox(height: 10),
                TextFormField(controller: _note, decoration: InputDecoration(labelText: s.note), maxLines: 2),
                SectionHeader(s.linkedDevices),
                if (_orig == null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.link),
                      label: Text('${s.save} → ${s.linkedDevices}'),
                      onPressed: () => _save(stay: true),
                    ),
                  )
                else ...[
                  ref.watch(_linksProvider(_orig!.id)).when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('$e'),
                        data: (links) => links.isEmpty
                            ? Padding(padding: const EdgeInsets.all(8), child: Text(s.noLinks))
                            : Column(children: [
                                for (final l in links)
                                  ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.link),
                                    title: Text(l.title),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.link_off),
                                      onPressed: () => ref.read(worksRepoProvider).removeLink(l.link.id),
                                    ),
                                  ),
                              ]),
                      ),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: _linkCategory, child: Text(s.linkCategory))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton(onPressed: _linkPart, child: Text(s.linkPart))),
                  ]),
                ],
                const SizedBox(height: 40),
              ]),
            ),
    );
  }
}

/// Выбор детали с поиском — для привязки работы.
class _PartPicker extends ConsumerStatefulWidget {
  const _PartPicker();

  @override
  ConsumerState<_PartPicker> createState() => _PartPickerState();
}

class _PartPickerState extends ConsumerState<_PartPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final parts = ref.watch(partsProvider).valueOrNull ?? const <Part>[];
    final hits = FuzzySearch<Part>([
      for (final p in parts) SearchEntry(value: p, text: '${p.name} ${p.brand} ${p.model} ${p.size}', popularity: p.useCount),
    ]).search(_q, limit: 80);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(hintText: s.searchHint, prefixIcon: const Icon(Icons.search)),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView(children: [
              for (final h in hits)
                ListTile(
                  title: Text(h.value.name),
                  subtitle: Text([h.value.brand, h.value.size].where((x) => x.isNotEmpty).join(' · ')),
                  onTap: () => Navigator.pop(context, h.value),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

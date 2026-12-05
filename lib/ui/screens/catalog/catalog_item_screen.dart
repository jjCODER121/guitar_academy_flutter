import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/platform.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';

const units = ['шт', 'м', 'м²', 'компл', 'рейс'];

/// Карточка позиции каталога: деталь, работа или доп. расход.
class CatalogItemScreen extends ConsumerStatefulWidget {
  final int? itemId;
  const CatalogItemScreen({super.key, this.itemId});

  @override
  ConsumerState<CatalogItemScreen> createState() => _CatalogItemScreenState();
}

class _CatalogItemScreenState extends ConsumerState<CatalogItemScreen> {
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _size = TextEditingController();
  final _purpose = TextEditingController();
  final _unit = TextEditingController(text: 'шт');
  final _part = TextEditingController();
  final _service = TextEditingController();
  ItemKind _kind = ItemKind.part;
  int? _cat;
  String? _photo;
  bool _taxi = false;
  DateTime? _date;
  CatalogItem? _orig;
  bool _loaded = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.itemId != null) {
      final i = await ref.read(catalogRepo).getItem(widget.itemId!);
      if (i != null) {
        _orig = i;
        _name.text = i.name;
        _brand.text = i.brand;
        _model.text = i.model;
        _size.text = i.size;
        _purpose.text = i.purpose;
        _unit.text = i.unit;
        _part.text = Money.toInput(i.partPrice);
        _service.text = Money.toInput(i.servicePrice);
        _kind = i.kind;
        _cat = i.categoryId;
        _photo = i.photoFile;
        _taxi = i.isTaxi;
        _date = i.priceDate;
      }
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _model, _size, _purpose, _unit, _part, _service]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _photoFrom(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, maxWidth: 1000, imageQuality: 80);
    if (x == null) return;
    final name = await ref.read(mediaProvider).importFile(x.path, prefix: 'item');
    setState(() => _photo = name);
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    final part = Money.parse(_part.text);
    final service = _kind == ItemKind.extra ? 0 : Money.parse(_service.text);
    if (_name.text.trim().isEmpty) {
      setState(() => _err = s.required);
      return;
    }
    if (part == null || service == null) {
      setState(() => _err = s.invalidNumber);
      return;
    }
    final priceChanged = _orig == null || _orig!.partPrice != part || _orig!.servicePrice != service;
    await ref.read(catalogRepo).save(CatalogItemsCompanion(
          id: _orig == null ? const Value.absent() : Value(_orig!.id),
          kind: Value(_kind),
          name: Value(_name.text.trim()),
          categoryId: Value(_cat),
          brand: Value(_brand.text.trim()),
          model: Value(_model.text.trim()),
          size: Value(_size.text.trim()),
          purpose: Value(_purpose.text.trim()),
          unit: Value(_unit.text.trim().isEmpty ? 'шт' : _unit.text.trim()),
          partPrice: Value(part),
          servicePrice: Value(service),
          priceDate: Value(priceChanged ? DateTime.now() : _date),
          photoFile: Value(_photo),
          isTaxi: Value(_taxi),
        ));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final media = ref.watch(mediaProvider);
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';

    return Scaffold(
      appBar: AppBar(
        title: Text(_orig?.name ?? s.newItem),
        actions: [
          if (_orig != null)
            IconButton(
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDialog(context, s, '${s.deleteConfirm}\n«${_orig!.name}»')) {
                  await ref.read(catalogRepo).delete(_orig!.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              SectionCard(children: [
                SegmentedButton<ItemKind>(
                  segments: [for (final k in ItemKind.values) ButtonSegment(value: k, label: Text(s.kind(k)))],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _kind = v.first),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  PhotoBox(path: media.pathSync(_photo), size: 88, icon: Icons.add_a_photo_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (!isDesktop) ...[
                        OutlinedButton.icon(icon: const Icon(Icons.photo_camera_outlined), label: Text(s.camera), onPressed: () => _photoFrom(ImageSource.camera)),
                        const SizedBox(height: 6),
                      ],
                      OutlinedButton.icon(icon: const Icon(Icons.photo_library_outlined), label: Text(s.gallery), onPressed: () => _photoFrom(ImageSource.gallery)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                LabeledField(controller: _name, label: s.name),
                if (_err != null) Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                Text(s.category, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
                const SizedBox(height: 5),
                DropdownButtonFormField<int?>(
                  initialValue: cats.any((x) => x.id == _cat) ? _cat : null,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('—')),
                    for (final x in cats) DropdownMenuItem<int?>(value: x.id, child: Text(x.title(s))),
                  ],
                  onChanged: (v) => setState(() => _cat = v),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: LabeledField(controller: _brand, label: s.brand)),
                  const SizedBox(width: 10),
                  Expanded(child: LabeledField(controller: _model, label: s.model)),
                ]),
                LabeledField(controller: _size, label: s.size, hint: 'Ø20, 1/2″'),
                LabeledField(controller: _purpose, label: s.purpose),
                Text(s.unit, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final u in units)
                    ChoiceChip(label: Text(u), selected: _unit.text == u, onSelected: (_) => setState(() => _unit.text = u)),
                ]),
                const SizedBox(height: 8),
                SizedBox(width: 120, child: LabeledField(controller: _unit, label: '', onChanged: (_) => setState(() {}))),
                Row(children: [
                  Expanded(child: NumberField(controller: _part, label: '${s.partPrice}, $cur', labelColor: c.partText)),
                  if (_kind != ItemKind.extra) const SizedBox(width: 10),
                  if (_kind != ItemKind.extra)
                    Expanded(child: NumberField(controller: _service, label: '${s.servicePrice}, $cur', labelColor: c.serviceText)),
                ]),
                if (_date != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${s.priceDate}: ${formatDate(_date!)}', style: TextStyle(fontSize: 12.5, color: c.muted)),
                  ),
                if (_kind == ItemKind.extra)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.isTaxi),
                    value: _taxi,
                    onChanged: (v) => setState(() => _taxi = v),
                  ),
              ]),
            ]),
      bottomNavigationBar: BottomPanel(child: FilledButton(onPressed: _save, child: Text(s.save))),
    );
  }
}

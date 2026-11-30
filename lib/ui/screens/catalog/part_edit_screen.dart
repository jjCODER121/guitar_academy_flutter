import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/retro_widgets.dart';

const commonUnits = ['шт', 'м', 'м²', 'компл', 'секц', 'уп', 'л', 'кг', 'точка'];

/// Карточка детали каталога (создание и правка).
/// Изменение цены здесь НЕ меняет уже созданные сметы — там копии.
class PartEditScreen extends ConsumerStatefulWidget {
  final int? partId;
  const PartEditScreen({super.key, this.partId});

  @override
  ConsumerState<PartEditScreen> createState() => _PartEditScreenState();
}

class _PartEditScreenState extends ConsumerState<PartEditScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _size = TextEditingController();
  final _purpose = TextEditingController();
  final _unit = TextEditingController(text: 'шт');
  final _price = TextEditingController();
  int? _categoryId;
  DateTime? _priceDate;
  String? _photo;
  Part? _orig;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.partId != null) {
      final p = await ref.read(catalogRepoProvider).getPart(widget.partId!);
      if (p != null) {
        _orig = p;
        _name.text = p.name;
        _brand.text = p.brand;
        _model.text = p.model;
        _size.text = p.size;
        _purpose.text = p.purpose;
        _unit.text = p.unit;
        _price.text = Money.toInput(p.priceDirams);
        _categoryId = p.categoryId;
        _priceDate = p.priceDate;
        _photo = p.photoFile;
      }
    } else {
      _priceDate = DateTime.now();
    }
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _model, _size, _purpose, _unit, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, maxWidth: 1280, imageQuality: 80);
    if (x == null) return;
    final name = await ref.read(mediaStoreProvider).importFile(x.path, prefix: 'part');
    setState(() => _photo = name);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final price = Money.parse(_price.text.isEmpty ? '0' : _price.text)!;
    // Цена изменилась — обновляем дату цены автоматически.
    var date = _priceDate;
    if (_orig != null && _orig!.priceDirams != price && date == _orig!.priceDate) date = DateTime.now();
    final data = PartsCompanion(
      id: _orig == null ? const Value.absent() : Value(_orig!.id),
      name: Value(_name.text.trim()),
      brand: Value(_brand.text.trim()),
      model: Value(_model.text.trim()),
      size: Value(_size.text.trim()),
      purpose: Value(_purpose.text.trim()),
      unit: Value(_unit.text.trim().isEmpty ? 'шт' : _unit.text.trim()),
      priceDirams: Value(price),
      priceDate: Value(date),
      categoryId: Value(_categoryId),
      photoFile: Value(_photo),
      isCustom: _orig == null ? const Value(true) : const Value.absent(),
    );
    await ref.read(catalogRepoProvider).savePart(data);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final s = ref.read(stringsProvider);
    if (_orig == null || !await confirmDialog(context, s, '${s.deleteConfirm}\n«${_orig!.name}»')) return;
    await ref.read(catalogRepoProvider).deletePart(_orig!.id);
    await ref.read(mediaStoreProvider).delete(_orig!.photoFile);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final cats = ref.watch(partCategoriesProvider).valueOrNull ?? const <CatalogCategory>[];
    final media = ref.watch(mediaStoreProvider);
    final cur = ref.watch(profileProvider).valueOrNull?.currencySymbol ?? 'смн';

    InputDecoration dec(String l) => InputDecoration(labelText: l);
    String? req(String? v) => (v == null || v.trim().isEmpty) ? s.requiredField : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.partId == null ? s.newPart : s.editPart),
        actions: [if (_orig != null) IconButton(icon: const Icon(Icons.delete), onPressed: _delete)],
      ),
      bottomNavigationBar: RetroPanel(
        child: SafeArea(top: false, child: RetroButton(label: s.save, icon: Icons.save, expand: true, onPressed: _save, color: const Color(0xFF669900))),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.all(12), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PhotoThumb(path: media.pathSync(_photo), size: 96, fallback: Icons.add_a_photo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      OutlinedButton.icon(icon: const Icon(Icons.photo_camera), label: Text(s.takePhoto), onPressed: () => _pickPhoto(ImageSource.camera)),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(icon: const Icon(Icons.photo_library), label: Text(s.fromGallery), onPressed: () => _pickPhoto(ImageSource.gallery)),
                      if (_photo != null)
                        TextButton(onPressed: () => setState(() => _photo = null), child: Text(s.removePhoto)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                TextFormField(controller: _name, decoration: dec(s.name), validator: req, textCapitalization: TextCapitalization.sentences, style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  value: cats.any((c) => c.id == _categoryId) ? _categoryId : null,
                  decoration: dec(s.category),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('—')),
                    for (final c in cats) DropdownMenuItem<int?>(value: c.id, child: Text(c.title(s))),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextFormField(controller: _brand, decoration: dec(s.brand))),
                  const SizedBox(width: 8),
                  Expanded(child: TextFormField(controller: _model, decoration: dec(s.model))),
                ]),
                const SizedBox(height: 10),
                TextFormField(controller: _size, decoration: dec(s.size)),
                const SizedBox(height: 10),
                TextFormField(controller: _purpose, decoration: dec(s.purpose), textCapitalization: TextCapitalization.sentences),
                const SizedBox(height: 10),
                TextFormField(controller: _unit, decoration: dec(s.unit), validator: req),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final u in commonUnits)
                    ChoiceChip(label: Text(u), selected: _unit.text == u, onSelected: (_) => setState(() => _unit.text = u)),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(labelText: s.price, suffixText: cur),
                  validator: (v) => Money.parse(v == null || v.isEmpty ? '0' : v) == null ? s.invalidNumber : null,
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(s.priceDate),
                  subtitle: Text(_priceDate == null
                      ? '—'
                      : '${_priceDate!.day.toString().padLeft(2, '0')}.${_priceDate!.month.toString().padLeft(2, '0')}.${_priceDate!.year}'),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _priceDate ?? DateTime.now(),
                      firstDate: DateTime(2015),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _priceDate = d);
                  },
                ),
                if (_orig != null)
                  Text(_orig!.isCustom ? s.custom : s.builtIn, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 40),
              ]),
            ),
    );
  }
}

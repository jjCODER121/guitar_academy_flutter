import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/debouncer.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/profile_repo.dart';
import '../../../state/providers.dart';
import '../../widgets/retro_widgets.dart';

/// Профиль мастера — шапка всех PDF. Автосохранение при вводе.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _phone = TextEditingController();
  final _telegram = TextEditingController();
  final _code = TextEditingController();
  final _symbol = TextEditingController();
  final _footer = TextEditingController();
  final _debounce = Debouncer();
  late final ProfileRepo _repo;
  String? _logo;
  bool _loaded = false;

  static const _currencies = [('TJS', 'смн'), ('RUB', '₽'), ('USD', r'$'), ('UZS', 'сўм'), ('KZT', '₸')];

  @override
  void initState() {
    super.initState();
    _repo = ref.read(profileRepoProvider);
    _repo.get().then((p) {
      _name.text = p.masterName;
      _company.text = p.company;
      _phone.text = p.phone;
      _telegram.text = p.telegram;
      _code.text = p.currencyCode;
      _symbol.text = p.currencySymbol;
      _footer.text = p.pdfFooter;
      _logo = p.logoFile;
      if (mounted) setState(() => _loaded = true);
    });
  }

  void _save() {
    final data = ProfilesCompanion(
      masterName: Value(_name.text.trim()),
      company: Value(_company.text.trim()),
      phone: Value(_phone.text.trim()),
      telegram: Value(_telegram.text.trim()),
      currencyCode: Value(_code.text.trim().isEmpty ? 'TJS' : _code.text.trim().toUpperCase()),
      currencySymbol: Value(_symbol.text.trim().isEmpty ? 'смн' : _symbol.text.trim()),
      pdfFooter: Value(_footer.text.trim()),
    );
    _debounce.run(() => _repo.update(data));
  }

  Future<void> _pickLogo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 90);
    if (x == null) return;
    final media = ref.read(mediaStoreProvider);
    final old = _logo;
    final name = await media.importFile(x.path, prefix: 'logo');
    await _repo.update(ProfilesCompanion(logoFile: Value(name)));
    await media.delete(old);
    setState(() => _logo = name);
  }

  @override
  void dispose() {
    _debounce.dispose();
    for (final c in [_name, _company, _phone, _telegram, _code, _symbol, _footer]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final media = ref.watch(mediaStoreProvider);
    Widget f(TextEditingController c, String label, IconData icon, {TextInputType? type, int lines = 1, String? hint}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            keyboardType: type,
            maxLines: lines,
            decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: Icon(icon)),
            onChanged: (_) => _save(),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.profile)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(12), children: [
              Row(children: [
                InkWell(onTap: _pickLogo, child: PhotoThumb(path: media.pathSync(_logo), size: 96, fallback: Icons.add_photo_alternate)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(s.logo, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    RetroButton(label: s.fromGallery, icon: Icons.photo_library, onPressed: _pickLogo),
                    if (_logo != null)
                      TextButton(
                        onPressed: () async {
                          await _repo.update(const ProfilesCompanion(logoFile: Value(null)));
                          await media.delete(_logo);
                          setState(() => _logo = null);
                        },
                        child: Text(s.removePhoto),
                      ),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              f(_name, s.masterName, Icons.person),
              f(_company, s.company, Icons.business),
              f(_phone, s.phone, Icons.phone, type: TextInputType.phone),
              f(_telegram, s.telegram, Icons.send, hint: '@username'),
              SectionHeader(s.currency),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final (code, sym) in _currencies)
                  ChoiceChip(
                    label: Text('$code · $sym'),
                    selected: _code.text == code,
                    onSelected: (_) {
                      setState(() {
                        _code.text = code;
                        _symbol.text = sym;
                      });
                      _save();
                    },
                  ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: f(_code, s.currency, Icons.currency_exchange)),
                const SizedBox(width: 8),
                Expanded(child: f(_symbol, s.currencySymbol, Icons.attach_money)),
              ]),
              f(_footer, s.pdfFooter, Icons.notes, lines: 3, hint: s.pdfFooterHint),
              const SizedBox(height: 4),
              Text(s.autosaved, style: Theme.of(context).textTheme.bodySmall),
            ]),
    );
  }
}

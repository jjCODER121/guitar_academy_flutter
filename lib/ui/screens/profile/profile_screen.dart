import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/autosave.dart';
import '../../../data/db/database.dart';
import '../../../data/repositories/repos.dart';
import '../../../domain/enums.dart';
import '../../../services/backup_service.dart';
import '../../../services/file_services.dart';
import '../../../state/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import 'crop_screen.dart';
import 'profile_sections.dart';

/// Профиль и документ: всё, что попадает в шапку и условия сметы.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _company = TextEditingController();
  final _slogan = TextEditingController();
  final _services = TextEditingController();
  final _master = TextEditingController();
  final _phone = TextEditingController();
  final _messenger = TextEditingController();
  final _address = TextEditingController();
  final _currency = TextEditingController();
  final _currencyShort = TextEditingController();
  final _days = TextEditingController();
  final _warranty = TextEditingController();
  final _advance = TextEditingController();
  final _footer = TextEditingController();
  final _save = Autosave();
  late final ProfileRepo _repo;
  bool _loaded = false;
  bool _busy = false;

  List<TextEditingController> get _all =>
      [_company, _slogan, _services, _master, _phone, _messenger, _address, _currency, _currencyShort, _days, _warranty, _advance, _footer];

  @override
  void initState() {
    super.initState();
    _repo = ref.read(profileRepo);
    _repo.get().then(_fill);
  }

  void _fill(Profile p) {
    _company.text = p.company;
    _slogan.text = p.slogan;
    _services.text = p.services;
    _master.text = p.masterName;
    _phone.text = p.phone;
    _messenger.text = p.messenger;
    _address.text = p.address;
    _currency.text = p.currency;
    _currencyShort.text = p.currencyShort;
    _days.text = '${p.priceValidDays}';
    _warranty.text = '${p.warrantyMonths}';
    _advance.text = '${p.defaultAdvancePercent}';
    _footer.text = p.footerText;
    if (mounted) setState(() => _loaded = true);
  }

  ProfilesCompanion _data() {
    int n(TextEditingController c, int def) => int.tryParse(c.text.trim()) ?? def;
    return ProfilesCompanion(
      company: Value(_company.text.trim()),
      slogan: Value(_slogan.text.trim()),
      services: Value(_services.text.trim()),
      masterName: Value(_master.text.trim()),
      phone: Value(_phone.text.trim()),
      messenger: Value(_messenger.text.trim()),
      address: Value(_address.text.trim()),
      currency: Value(_currency.text.trim().isEmpty ? 'сомони' : _currency.text.trim()),
      currencyShort: Value(_currencyShort.text.trim().isEmpty ? 'сом.' : _currencyShort.text.trim()),
      priceValidDays: Value(n(_days, 7)),
      warrantyMonths: Value(n(_warranty, 12)),
      defaultAdvancePercent: Value(n(_advance, 50).clamp(0, 100)),
      footerText: Value(_footer.text.trim()),
    );
  }

  void _changed() {
    setState(() {}); // живое превью шапки
    final d = _data();
    _save.run(() => _repo.update(d));
  }

  @override
  void dispose() {
    _save.dispose();
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLogo(S s) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null || !mounted) return;
    final bytes = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (_) => CropScreen(path: x.path, s: s)),
    );
    if (bytes == null) return;
    final media = ref.read(mediaProvider);
    final isPng = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final name = await media.writeBytes(bytes, prefix: 'logo', ext: isPng ? '.png' : '.jpg');
    final old = (await _repo.get()).logoFile;
    await _repo.update(ProfilesCompanion(logoFile: Value(name)));
    await media.delete(old);
  }

  Future<void> _removeLogo() async {
    final old = (await _repo.get()).logoFile;
    await _repo.update(const ProfilesCompanion(logoFile: Value(null)));
    await ref.read(mediaProvider).delete(old);
  }

  Future<void> _backup(S s) async {
    setState(() => _busy = true);
    try {
      final svc = ref.read(backupService);
      final bytes = await svc.create();
      await ShareFiles.share(svc.fileName(), bytes, 'application/octet-stream');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore(S s) async {
    final f = await openFile();
    if (f == null || !mounted) return;
    if (!await confirmDialog(context, s, s.restoreWarning, okLabel: s.backupRestore)) return;
    setState(() => _busy = true);
    try {
      await ref.read(backupService).restore(await f.readAsBytes());
      _fill(await _repo.get());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.restoreDone)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e is BackupFormatException ? s.backupError : '$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final media = ref.watch(mediaProvider);
    final logo = media.pathSync(profile?.logoFile);

    Widget grid(List<Widget> children) => Column(children: [
          for (var i = 0; i < children.length; i += 2)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: children[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
            ]),
        ]);

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.profileTitle),
          Text(s.profileSub, style: TextStyle(fontSize: 12.5, color: c.onNavyMuted, fontWeight: FontWeight.w400)),
        ]),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              // ---------- логотип
              SectionCard(children: [
                Row(children: [
                  PhotoBox(path: logo, size: 96, icon: Icons.add_photo_alternate_outlined, bg: c.chipBg),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.logo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(s.logoHint, style: TextStyle(fontSize: 12, color: c.muted)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(48, 44), padding: const EdgeInsets.symmetric(horizontal: 16)),
                          onPressed: () => _pickLogo(s),
                          child: Text(s.replace),
                        ),
                        if (logo != null)
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44)),
                            onPressed: _removeLogo,
                            child: Text(s.remove),
                          ),
                      ]),
                    ]),
                  ),
                ]),
              ]),
              const SizedBox(height: 14),
              SectionCard(title: s.about, children: [
                LabeledField(controller: _company, label: s.company, onChanged: (_) => _changed()),
                LabeledField(controller: _slogan, label: s.slogan, onChanged: (_) => _changed()),
                LabeledField(controller: _services, label: s.services, lines: 2, onChanged: (_) => _changed()),
                LabeledField(controller: _master, label: s.masterName, onChanged: (_) => _changed()),
              ]),
              const SizedBox(height: 14),
              SectionCard(title: s.contacts, children: [
                LabeledField(controller: _phone, label: s.phone, keyboard: TextInputType.phone, hint: '+992 ', onChanged: (_) => _changed()),
                LabeledField(controller: _messenger, label: s.messenger, hint: '@username', onChanged: (_) => _changed()),
                LabeledField(controller: _address, label: s.workshop, onChanged: (_) => _changed()),
              ]),
              const SizedBox(height: 14),
              SectionCard(title: s.docSettings, children: [
                grid([
                  LabeledField(controller: _currency, label: s.currency, onChanged: (_) => _changed()),
                  LabeledField(controller: _currencyShort, label: s.currencyShort, onChanged: (_) => _changed()),
                  LabeledField(controller: _days, label: s.priceDays, keyboard: TextInputType.number, onChanged: (_) => _changed()),
                  LabeledField(controller: _warranty, label: s.warranty, keyboard: TextInputType.number, onChanged: (_) => _changed()),
                  LabeledField(controller: _advance, label: s.advanceDefault, keyboard: TextInputType.number, onChanged: (_) => _changed()),
                ]),
                LabeledField(controller: _footer, label: s.footer, lines: 2, onChanged: (_) => _changed()),
              ]),
              const SizedBox(height: 14),
              const ConditionsTemplateCard(),
              const SizedBox(height: 14),
              const SignatureCard(),
              const SizedBox(height: 14),
              SectionCard(title: s.headerPreview, children: [_headerPreview(s, c, logo)]),
              const SizedBox(height: 14),
              SectionCard(title: s.language, children: [
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'ru', label: Text('Русский')), ButtonSegment(value: 'tg', label: Text('Тоҷикӣ'))],
                  selected: {profile?.language ?? 'ru'},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => _repo.update(ProfilesCompanion(language: Value(v.first))),
                ),
              ]),
              const SizedBox(height: 14),
              SectionCard(title: s.theme, children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'system', label: Text(s.themeSystem)),
                    ButtonSegment(value: 'light', label: Text(s.themeLight)),
                    ButtonSegment(value: 'dark', label: Text(s.themeDark)),
                  ],
                  selected: {profile?.themeMode ?? 'system'},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => _repo.update(ProfilesCompanion(themeMode: Value(v.first))),
                ),
              ]),
              const SizedBox(height: 14),
              SectionCard(title: s.backup, children: [
                if (_busy) const LinearProgressIndicator(),
                OutlinedButton.icon(
                  icon: const Icon(Icons.save_alt),
                  label: Text(s.backupCreate),
                  onPressed: _busy ? null : () => _backup(s),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.restore),
                  label: Text(s.backupRestore),
                  onPressed: _busy ? null : () => _restore(s),
                ),
              ]),
              const SizedBox(height: 24),
            ]),
      bottomNavigationBar: BottomPanel(
        child: FilledButton(
          onPressed: () async {
            await _save.flush();
            await _repo.update(_data());
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.saved)));
          },
          child: Text(s.save),
        ),
      ),
    );
  }

  /// Живое превью шапки сметы.
  Widget _headerPreview(S s, AppColors c, String? logo) {
    const navy = Color(0xFF13294B);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(10),
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: navy, width: 2))),
        child: Row(children: [
          if (logo != null) ...[PhotoBox(path: logo, size: 52, bg: Colors.white), const SizedBox(width: 10)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_company.text.isEmpty ? '—' : _company.text,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: navy)),
              if (_slogan.text.isNotEmpty)
                Text(_slogan.text.toUpperCase(), style: const TextStyle(fontSize: 9, letterSpacing: 1.2, color: Color(0xFF6B7785))),
              if (_services.text.isNotEmpty)
                Text(_services.text, style: const TextStyle(fontSize: 10.5, color: Color(0xFF1C2430))),
              Text(
                [
                  if (_phone.text.isNotEmpty) '${s.tel}: ${_phone.text}',
                  if (_messenger.text.isNotEmpty) 'Telegram: ${_messenger.text}',
                ].join(' · '),
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF1C2430)),
              ),
            ]),
          ),
          Text(s.pdfTitle(DocKind.full), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: navy)),
        ]),
      ),
    );
  }
}

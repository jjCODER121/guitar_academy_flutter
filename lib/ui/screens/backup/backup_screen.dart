import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/backup_service.dart';
import '../../../services/share_service.dart';
import '../../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/retro_widgets.dart';

/// Резервная копия: создать файл и отправить через «Поделиться»,
/// или восстановить из файла (полная замена данных).
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      final s = ref.read(stringsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e is BackupFormatException ? s.backupError : '$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() => _run(() async {
        final file = await ref.read(backupServiceProvider).createBackupFile();
        await ShareService.shareFile(file, text: 'Смета-мастер backup', mime: 'application/octet-stream');
      });

  Future<void> _restore() async {
    final s = ref.read(stringsProvider);
    // Тип «any»: на многих телефонах нет MIME для .smbak.
    final picked = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;
    if (!await confirmDialog(context, s, s.restoreWarning, okLabel: s.backupRestore)) return;
    await _run(() async {
      await ref.read(backupServiceProvider).restoreFromFile(File(path));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.restoreDone)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.backup)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Icon(Icons.save_as, size: 80, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(s.backupHint, style: const TextStyle(fontSize: 16), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        if (_busy) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
        RetroButton(label: s.backupCreate, icon: Icons.upload_file, expand: true, height: 60, onPressed: _busy ? null : _create),
        const SizedBox(height: 14),
        RetroButton(
          label: s.backupRestore,
          icon: Icons.restore,
          expand: true,
          height: 60,
          color: const Color(0xFFFF8800),
          onPressed: _busy ? null : _restore,
        ),
      ]),
    );
  }
}

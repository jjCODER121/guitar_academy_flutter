import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/utils/platform.dart';
import '../../../services/ink_processing.dart';
import '../../widgets/signature_pad.dart';
import 'crop_screen.dart';

const _navy = Color(0xFF13294B);
const _black = Color(0xFF111111);

/// Подпись пальцем. Возвращает PNG с прозрачным фоном.
class SignatureCaptureScreen extends StatefulWidget {
  final S s;
  final String title;
  final bool allowColor;
  const SignatureCaptureScreen({super.key, required this.s, required this.title, this.allowColor = true});

  @override
  State<SignatureCaptureScreen> createState() => _SignatureCaptureScreenState();
}

class _SignatureCaptureScreenState extends State<SignatureCaptureScreen> {
  final _c = SignatureController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(s.signHere, style: const TextStyle(fontSize: 15)),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD5DBE4)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(children: [
                // Линия, на которой расписываются.
                const Positioned(
                  left: 24,
                  right: 24,
                  bottom: 60,
                  child: Divider(color: Color(0xFFB0B8C4), thickness: 1),
                ),
                Positioned.fill(child: SignaturePad(controller: _c)),
              ]),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              if (widget.allowColor)
                ListenableBuilder(
                  listenable: _c,
                  builder: (_, __) => SegmentedButton<Color>(
                    segments: [
                      ButtonSegment(value: _navy, label: Text(s.colorNavy)),
                      ButtonSegment(value: _black, label: Text(s.colorBlack)),
                    ],
                    selected: {_c.color},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => _c.setColor(v.first),
                  ),
                ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: _c.undo, icon: const Icon(Icons.undo), label: Text(s.undo))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton.icon(onPressed: _c.clear, icon: const Icon(Icons.clear), label: Text(s.clear))),
              ]),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: _c,
                builder: (_, __) => SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _c.isEmpty
                        ? null
                        : () async {
                            final png = await _c.toPng();
                            if (context.mounted) Navigator.pop(context, png);
                          },
                    child: Text(s.save),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Подпись или печать с фото: источник → подрезка рамкой → удаление фона и цвет.
Future<Uint8List?> inkFromPhoto(BuildContext context, S s, {required bool stamp}) async {
  // На ПК камеры нет — сразу выбор файла.
  final src = isDesktop
      ? ImageSource.gallery
      : await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(s.camera), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
        ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(s.gallery), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
      ]),
    ),
  );
  if (src == null) return null;
  final x = await ImagePicker().pickImage(source: src, maxWidth: 2000);
  if (x == null || !context.mounted) return null;
  final cropped = await Navigator.push<Uint8List>(
    context,
    MaterialPageRoute(
      builder: (_) => CropScreen(
        path: x.path,
        s: s,
        title: stamp ? s.stamp : s.mySignature,
        aspect: stamp ? 1 : 3,
        hint: s.cropFrame,
      ),
    ),
  );
  if (cropped == null || !context.mounted) return null;
  return Navigator.push<Uint8List>(
    context,
    MaterialPageRoute(builder: (_) => _InkPreviewScreen(s: s, source: cropped, stamp: stamp)),
  );
}

class _InkPreviewScreen extends StatefulWidget {
  final S s;
  final Uint8List source;
  final bool stamp;
  const _InkPreviewScreen({required this.s, required this.source, required this.stamp});

  @override
  State<_InkPreviewScreen> createState() => _InkPreviewScreenState();
}

class _InkPreviewScreenState extends State<_InkPreviewScreen> {
  late InkColor _color = widget.stamp ? InkColor.original : InkColor.navy;
  Uint8List? _result;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _result = null;
      _error = null;
    });
    try {
      final r = await processInk(widget.source, _color);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Scaffold(
      appBar: AppBar(title: Text(widget.stamp ? s.stamp : s.mySignature)),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(s.inkHint)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<InkColor>(
            segments: [
              ButtonSegment(value: InkColor.navy, label: Text(s.colorNavy)),
              ButtonSegment(value: InkColor.black, label: Text(s.colorBlack)),
              if (widget.stamp) ButtonSegment(value: InkColor.original, label: Text(s.colorOriginal)),
            ],
            selected: {_color},
            showSelectedIcon: false,
            onSelectionChanged: (v) {
              _color = v.first;
              _run();
            },
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.all(16),
              child: _error != null
                  ? Center(child: Text(s.nothingFound))
                  : _result == null
                      ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 8),
                          Text(s.processing, style: const TextStyle(color: Color(0xFF5E6A78))),
                        ]))
                      : Image.memory(_result!, fit: BoxFit.contain),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _result == null ? null : () => Navigator.pop(context, _result),
                child: Text(s.save),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

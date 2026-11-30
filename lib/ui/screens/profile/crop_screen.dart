import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/l10n/strings.dart';

/// Подрезка рамкой: двигать и масштабировать двумя пальцами.
/// [aspect] — ширина/высота рамки (1 — логотип и печать, 3 — подпись).
/// Результат — PNG с прозрачностью. «Без обрезки» — оставить как есть.
class CropScreen extends StatefulWidget {
  final String path;
  final S s;
  final String? title;
  final double aspect;
  final String? hint;
  const CropScreen({super.key, required this.path, required this.s, this.title, this.aspect = 1, this.hint});

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _crop() async {
    setState(() => _busy = true);
    final ro = _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final side = ro.size.width;
    final image = await ro.toImage(pixelRatio: 1200 / side);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (mounted) Navigator.pop(context, data!.buffer.asUint8List());
  }

  Future<void> _original() async {
    final bytes = await File(widget.path).readAsBytes();
    if (mounted) Navigator.pop(context, Uint8List.fromList(bytes));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final side = MediaQuery.of(context).size.width - 48;
    final frameH = side / widget.aspect;
    return Scaffold(
      backgroundColor: const Color(0xFF1C2430),
      appBar: AppBar(title: Text(widget.title ?? s.logo)),
      body: Column(children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: side,
            height: frameH,
            decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 2)),
            child: RepaintBoundary(
              key: _boundary,
              child: ClipRect(
                child: InteractiveViewer(
                  minScale: 0.3,
                  maxScale: 6,
                  boundaryMargin: const EdgeInsets.all(400),
                  child: SizedBox(
                    width: side,
                    height: frameH,
                    child: Image.file(File(widget.path), fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(widget.hint ?? s.cropHint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        ),
        const Spacer(),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54), minimumSize: const Size(48, 56)),
                  onPressed: _busy ? null : _original,
                  child: Text(s.noCrop),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF13294B)),
                  onPressed: _busy ? null : _crop,
                  child: Text(s.crop),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

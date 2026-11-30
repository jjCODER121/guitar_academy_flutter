import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Холст для подписи пальцем: штрихи сглаживаются кривыми Безье,
/// толщина 2,5 px. Экспорт — PNG с прозрачным фоном, обрезанный по подписи.
class SignatureController extends ChangeNotifier {
  final List<List<Offset>> strokes = [];
  Color color;
  final double width;
  SignatureController({this.color = const Color(0xFF13294B), this.width = 2.5});

  bool get isEmpty => strokes.every((s) => s.length < 2);

  void start(Offset p) {
    strokes.add([p]);
    notifyListeners();
  }

  void extend(Offset p) {
    if (strokes.isEmpty) return;
    final last = strokes.last;
    // Пропускаем почти совпадающие точки — линия ровнее.
    if (last.isNotEmpty && (last.last - p).distance < 1.2) return;
    last.add(p);
    notifyListeners();
  }

  void undo() {
    if (strokes.isNotEmpty) strokes.removeLast();
    notifyListeners();
  }

  void clear() {
    strokes.clear();
    notifyListeners();
  }

  void setColor(Color c) {
    color = c;
    notifyListeners();
  }

  static Path pathOf(List<Offset> pts) {
    final path = Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) {
      path.lineTo(pts.first.dx + 0.1, pts.first.dy);
      return path;
    }
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  Paint get _paint => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;

  void paintOn(Canvas canvas) {
    final p = _paint;
    for (final s in strokes) {
      canvas.drawPath(pathOf(s), p);
    }
  }

  /// PNG с прозрачностью, обрезанный по границам подписи (×4 для чёткости в PDF).
  Future<Uint8List?> toPng({double scale = 4}) async {
    if (isEmpty) return null;
    var bounds = Rect.zero;
    var first = true;
    for (final s in strokes) {
      for (final p in s) {
        final r = Rect.fromCenter(center: p, width: width, height: width);
        bounds = first ? r : bounds.expandToInclude(r);
        first = false;
      }
    }
    bounds = bounds.inflate(6);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.scale(scale);
    canvas.translate(-bounds.left, -bounds.top);
    paintOn(canvas);
    final image = await rec.endRecording().toImage((bounds.width * scale).ceil(), (bounds.height * scale).ceil());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
}

class SignaturePad extends StatelessWidget {
  final SignatureController controller;
  const SignaturePad({super.key, required this.controller});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) => controller.start(d.localPosition),
        onPanUpdate: (d) => controller.extend(d.localPosition),
        child: CustomPaint(painter: _Painter(controller), size: Size.infinite),
      );
}

class _Painter extends CustomPainter {
  final SignatureController c;
  _Painter(this.c) : super(repaint: c);

  @override
  void paint(Canvas canvas, Size size) => c.paintOn(canvas);

  @override
  bool shouldRepaint(_Painter old) => true;
}

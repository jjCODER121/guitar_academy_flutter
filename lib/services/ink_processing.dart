import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Цвет чернил после обработки.
enum InkColor { navy, black, original }

class InkRequest {
  final Uint8List bytes;
  final InkColor color;
  const InkRequest(this.bytes, this.color);
}

/// Подпись или печать с фото: светлый фон → прозрачный, чернила →
/// выбранный цвет (с мягкими краями), автообрезка по границам.
/// Работает в отдельном изоляте, чтобы не тормозить интерфейс.
Future<Uint8List> processInk(Uint8List bytes, InkColor color) => compute(_process, InkRequest(bytes, color));

Uint8List _process(InkRequest r) {
  var src = img.decodeImage(r.bytes);
  if (src == null) throw const FormatException('image');
  src = img.bakeOrientation(src);
  if (src.width > 1400) src = img.copyResize(src, width: 1400, interpolation: img.Interpolation.average);

  final w = src.width, h = src.height;
  final lum = Float32List(w * h);
  final alphaIn = Uint8List(w * h);
  final hist = List<int>.filled(256, 0);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = src.getPixel(x, y);
      final a = src.numChannels == 4 ? p.a.toInt() : 255;
      final l = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      lum[y * w + x] = l.toDouble();
      alphaIn[y * w + x] = a;
      if (a > 128) hist[l.round().clamp(0, 255)]++;
    }
  }

  // Порог Оцу: граница между бумагой и чернилами.
  final total = hist.fold<int>(0, (s, v) => s + v);
  var sum = 0.0;
  for (var i = 0; i < 256; i++) {
    sum += i * hist[i];
  }
  var sumB = 0.0, wB = 0, best = 0.0;
  var inkMean = 40.0, paperMean = 220.0;
  for (var t = 0; t < 256; t++) {
    wB += hist[t];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;
    sumB += t * hist[t];
    final mB = sumB / wB, mF = (sum - sumB) / wF;
    final between = wB * wF * (mB - mF) * (mB - mF);
    if (between > best) {
      best = between;
      inkMean = mB;
      paperMean = mF;
    }
  }
  // Граница — посередине между средним цветом чернил и бумаги.
  // Ниже [lo] — полностью чернила, выше [hi] — прозрачно, между — мягкий край.
  final hi = ((inkMean + paperMean) / 2).clamp(60.0, 235.0);
  final lo = math.max(0.0, inkMean + (hi - inkMean) * 0.35);

  final (tr, tg, tb) = switch (r.color) {
    InkColor.navy => (0x13, 0x29, 0x4B),
    InkColor.black => (0x11, 0x11, 0x11),
    InkColor.original => (-1, -1, -1),
  };

  final out = img.Image(width: w, height: h, numChannels: 4);
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (alphaIn[i] < 128) continue; // прозрачные поля после подрезки
      final l = lum[i];
      final a = ((hi - l) / (hi - lo)).clamp(0.0, 1.0);
      if (a <= 0.02) continue;
      final alpha = (a * 255).round();
      if (tr < 0) {
        // Цвет как на фото, но насыщеннее (печать обычно синяя или фиолетовая).
        final p = src.getPixel(x, y);
        out.setPixelRgba(x, y, (p.r * 0.85).round(), (p.g * 0.85).round(), (p.b * 0.9).round(), alpha);
      } else {
        out.setPixelRgba(x, y, tr, tg, tb, alpha);
      }
      if (alpha > 60) {
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) throw const FormatException('empty');

  const pad = 10;
  final cx = math.max(0, minX - pad), cy = math.max(0, minY - pad);
  final cw = math.min(w, maxX + pad + 1) - cx, ch = math.min(h, maxY + pad + 1) - cy;
  final cropped = img.copyCrop(out, x: cx, y: cy, width: cw, height: ch);
  return img.encodePng(cropped);
}

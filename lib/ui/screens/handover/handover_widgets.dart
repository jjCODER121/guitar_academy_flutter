import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Заголовок-капс раздела.
class CapsTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const CapsTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Row(children: [
          Expanded(
            child: Text(text.toUpperCase(),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: AppColors.of(context).muted)),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Пунктирная кнопка «+ …».
class DashedAdd extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double height;
  const DashedAdd({super.key, required this.label, this.onTap, this.height = 52});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: DashedBorder(c.muted),
        child: SizedBox(
          height: height,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add, color: primary),
            const SizedBox(width: 8),
            Flexible(child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: primary))),
          ]),
        ),
      ),
    );
  }
}

class DashedBorder extends CustomPainter {
  final Color color;
  final double radius;
  DashedBorder(this.color, {this.radius = 14});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorder old) => old.color != color;
}

/// Плитка «По смете / По факту / Разница».
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool accent;
  const StatTile({super.key, required this.label, required this.value, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: accent ? c.warnBg : c.card, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12, color: accent ? c.serviceText : c.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: accent ? c.serviceText : c.text)),
        ),
      ]),
    );
  }
}

/// Небольшая оранжевая плашка «СВЕРХ СМЕТЫ».
class OverBadge extends StatelessWidget {
  final String text;
  const OverBadge(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: AppColors.of(context).orange, borderRadius: BorderRadius.circular(5)),
        child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF13294B))),
      );
}

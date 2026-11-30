import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/retro_theme.dart';

/// Синяя панель с градиентом и «стеклянным» бликом сверху.
class RetroPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const RetroPanel({super.key, required this.child, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) {
    final pal = RetroPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: pal.panelGradient,
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1)),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, -2))],
      ),
      child: DefaultTextStyle.merge(style: TextStyle(color: pal.panelText), child: child),
    );
  }
}

/// Объёмная кнопка в стиле 2012: градиент, светлая фаска сверху,
/// тёмная снизу, «вдавливается» при нажатии.
class RetroButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;
  final bool expand;
  final double height;

  const RetroButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color,
    this.expand = false,
    this.height = 52,
  });

  @override
  State<RetroButton> createState() => _RetroButtonState();
}

class _RetroButtonState extends State<RetroButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? Theme.of(context).colorScheme.primary;
    final enabled = widget.onPressed != null;
    final hsl = HSLColor.fromColor(base);
    final top = hsl.withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0)).toColor();
    final bottom = hsl.withLightness((hsl.lightness - 0.10).clamp(0.0, 1.0)).toColor();

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[Icon(widget.icon, color: Colors.white, size: 24), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black45, offset: Offset(0, 1), blurRadius: 1)],
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                HapticFeedback.lightImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _down ? [bottom, top] : [top, bottom],
            ),
            border: Border.all(color: bottom.withValues(alpha: 0.9)),
            boxShadow: _down
                ? const []
                : const [BoxShadow(color: Colors.black38, offset: Offset(0, 3), blurRadius: 2)],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: _down ? 0.05 : 0.45))),
          ),
          child: Center(child: content),
        ),
      ),
    );
  }
}

/// Плитка-заголовок раздела в стиле Holo: капс + синяя линия.
class SectionHeader extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionHeader(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 16, 12, 6),
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: color, width: 2))),
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: 0.8)),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Кнопки − [кол-во] + для быстрой правки количества на объекте.
class QtyStepper extends StatelessWidget {
  final String text;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback? onTapValue;
  const QtyStepper({super.key, required this.text, required this.onMinus, required this.onPlus, this.onTapValue});

  @override
  Widget build(BuildContext context) {
    final pal = RetroPalette.of(context);
    Widget btn(IconData i, VoidCallback f) => InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            f();
          },
          child: SizedBox(width: 44, height: 44, child: Icon(i, size: 26)),
        );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: pal.cardBorder),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        btn(Icons.remove, onMinus),
        InkWell(
          onTap: onTapValue,
          child: Container(
            constraints: const BoxConstraints(minWidth: 52),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
        ),
        btn(Icons.add, onPlus),
      ]),
    );
  }
}

/// Миниатюра фото из хранилища или иконка-заглушка.
class PhotoThumb extends StatelessWidget {
  final String? path;
  final double size;
  final IconData fallback;
  const PhotoThumb({super.key, this.path, this.size = 48, this.fallback = Icons.plumbing});

  @override
  Widget build(BuildContext context) {
    final pal = RetroPalette.of(context);
    final file = path == null ? null : File(path!);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: pal.cardBorder),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      clipBehavior: Clip.antiAlias,
      child: file != null && file.existsSync()
          ? Image.file(file, fit: BoxFit.cover, cacheWidth: (size * 3).round())
          : Icon(fallback, color: Theme.of(context).colorScheme.primary, size: size * 0.55),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 72, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          ]),
        ),
      );
}

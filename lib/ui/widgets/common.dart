import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/enums.dart';

/// Цветная плашка статуса сметы.
class StatusPill extends StatelessWidget {
  final EstimateStatus status;
  final S s;
  const StatusPill(this.status, this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.of(context).status(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(s.status(status), style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Картинка из хранилища (логотип, фото детали) или иконка-заглушка.
class PhotoBox extends StatelessWidget {
  final String? path;
  final double size;
  final IconData icon;
  final bool circle;
  final Color? bg;
  final Color? iconColor;
  const PhotoBox({super.key, this.path, this.size = 56, this.icon = Icons.plumbing, this.circle = false, this.bg, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final f = path == null ? null : File(path!);
    final has = f != null && f.existsSync();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: has && circle ? Colors.white : (bg ?? c.chipBg),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      padding: has && circle ? EdgeInsets.all(size * 0.08) : EdgeInsets.zero,
      child: has
          ? Image.file(f, fit: circle ? BoxFit.contain : BoxFit.cover, cacheWidth: (size * 3).round(), gaplessPlayback: true)
          : Icon(icon, color: iconColor ?? Theme.of(context).colorScheme.primary, size: size * 0.5),
    );
  }
}

/// Белая карточка с заголовком-капсом, как в макете профиля.
class SectionCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final EdgeInsets padding;
  const SectionCard({super.key, this.title, required this.children, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null) ...[
          Text(title!,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 12),
        ],
        ...children,
      ]),
    );
  }
}

/// Закреплённая панель внизу экрана (главные действия под большим пальцем).
class BottomPanel extends StatelessWidget {
  final Widget child;
  const BottomPanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.border)),
        boxShadow: const [BoxShadow(color: Color(0x1413294B), blurRadius: 16, offset: Offset(0, -4))],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(top: false, child: child),
    );
  }
}

/// Кнопки − [кол-во] + (крупные, ≥ 44 dp).
class QtyStepper extends StatelessWidget {
  final String value;
  final VoidCallback onMinus, onPlus;
  final VoidCallback? onTap;
  const QtyStepper({super.key, required this.value, required this.onMinus, required this.onPlus, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: BorderSide(color: c.border)),
          onPressed: () {
            HapticFeedback.selectionClick();
            onMinus();
          },
          child: Icon(Icons.remove, color: primary),
        ),
      ),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      ),
      SizedBox(
        width: 48,
        height: 48,
        child: FilledButton(
          style: FilledButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: () {
            HapticFeedback.selectionClick();
            onPlus();
          },
          child: const Icon(Icons.add),
        ),
      ),
    ]);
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
            Icon(icon, size: 64, color: AppColors.of(context).muted),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.of(context).muted)),
          ]),
        ),
      );
}

/// Числовое поле: цифровая клавиатура, только цифры и запятая.
class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final Color? labelColor;
  final ValueChanged<String>? onChanged;
  final String? error;
  final bool big;
  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.labelColor,
    this.onChanged,
    this.error,
    this.big = true,
  });

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: labelColor ?? AppColors.of(context).muted)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]'))],
          style: TextStyle(fontSize: big ? 18 : 15, fontWeight: FontWeight.w700),
          decoration: InputDecoration(suffixText: suffix, errorText: error),
          onChanged: onChanged,
        ),
      ]);
}

/// Подпись + поле, как в макете профиля.
class LabeledField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboard;
  final int lines;
  final ValueChanged<String>? onChanged;
  const LabeledField({super.key, required this.controller, required this.label, this.hint, this.keyboard, this.lines = 1, this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.of(context).muted)),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            keyboardType: keyboard ?? (lines > 1 ? TextInputType.multiline : TextInputType.text),
            minLines: lines,
            maxLines: lines,
            textCapitalization: keyboard == null ? TextCapitalization.sentences : TextCapitalization.none,
            style: const TextStyle(fontSize: 15),
            decoration: InputDecoration(hintText: hint),
            onChanged: onChanged,
          ),
        ]),
      );
}

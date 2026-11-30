import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/strings.dart';

Future<bool> confirmDialog(BuildContext context, S s, String message, {String? okLabel}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message, style: const TextStyle(fontSize: 16)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(okLabel ?? s.delete),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> textPrompt(BuildContext context, S s,
    {required String title, String initial = '', List<String> suggestions = const []}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17),
            onSubmitted: (v) => Navigator.pop(ctx, v.trim().isEmpty ? null : v.trim()),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final x in suggestions) ActionChip(label: Text(x), onPressed: () => Navigator.pop(ctx, x)),
            ]),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim().isEmpty ? null : ctrl.text.trim()),
          child: Text(s.ok),
        ),
      ],
    ),
  );
}

/// Ввод числа с цифровой клавиатурой. [parse] → дирамы/тысячные или null.
Future<int?> numberPrompt(BuildContext context, S s,
    {required String title, required String initial, required int? Function(String) parse, String? suffix}) {
  final ctrl = TextEditingController(text: initial)..selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  String? err;
  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      void submit() {
        final v = parse(ctrl.text);
        if (v == null) {
          set(() => err = s.invalidNumber);
        } else {
          Navigator.pop(ctx, v);
        }
      }

      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\s]'))],
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          decoration: InputDecoration(suffixText: suffix, errorText: err),
          onSubmitted: (_) => submit(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(48, 48)), onPressed: submit, child: Text(s.ok)),
        ],
      );
    }),
  );
}

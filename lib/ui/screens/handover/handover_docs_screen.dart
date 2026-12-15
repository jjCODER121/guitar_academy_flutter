import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/handover_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../services/file_services.dart';
import '../../../services/handover_data.dart';
import '../../../services/handover_pdf.dart';
import '../../../state/handover.dart';
import '../../../state/providers.dart';
import '../profile/signature_screens.dart';

/// Документы по сдаче: Акт · Ведомость · Гарантия · Фото.
/// Подпись заказчика ставится один раз — под актом, ведомостью и талоном.
class HandoverDocsScreen extends ConsumerStatefulWidget {
  final int estimateId;
  const HandoverDocsScreen({super.key, required this.estimateId});

  @override
  ConsumerState<HandoverDocsScreen> createState() => _HandoverDocsScreenState();
}

class _HandoverDocsScreenState extends ConsumerState<HandoverDocsScreen> {
  HDoc _doc = HDoc.act;
  int _page = 0;
  bool _busy = false;

  int get id => widget.estimateId;

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Все документы (фото — если есть) одним PDF или только текущий.
  Future<(String, Uint8List)> _file({required bool all}) async {
    final d = await ref.read(handoverDataProvider(id).future);
    if (!all) return ('${d.fileBase(_doc)}.pdf', await HandoverPdf.build(d, [_doc]));
    final docs = [HDoc.act, HDoc.materials, HDoc.warranty, if (d.photos.any((g) => g.images.isNotEmpty)) HDoc.photos];
    return ('${d.fileBase(null)}.pdf', await HandoverPdf.build(d, docs));
  }

  Future<bool?> _askAll(String title) {
    final s = ref.read(stringsProvider);
    return showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
          ListTile(leading: const Icon(Icons.library_books_outlined), title: Text(s.h('allInOne')), onTap: () => Navigator.pop(ctx, true)),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text('${s.h('onlyThis')}: ${_doc.tab(s)}'),
            onTap: () => Navigator.pop(ctx, false),
          ),
        ]),
      ),
    );
  }

  Future<void> _download() async {
    final s = ref.read(stringsProvider);
    final all = await _askAll(s.download);
    if (all == null) return;
    await _run(() async {
      final (name, bytes) = await _file(all: all);
      final where = await Downloads.save(name, bytes, pdfMime);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.savedTo(where))));
    });
  }

  Future<void> _send({required bool all}) => _run(() async {
        final (name, bytes) = await _file(all: all);
        await ShareFiles.share(name, bytes, pdfMime);
      });

  Future<void> _sign() async {
    final s = ref.read(stringsProvider);
    final png = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (_) => SignatureCaptureScreen(s: s, title: s.h('customerSignsAct'), allowColor: false)),
    );
    if (png == null) return;
    final name = await ref.read(mediaProvider).writeBytes(png, prefix: 'act_$id', ext: '.png');
    await ref.read(handoverRepo).sign(id, name);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.h('signedHandover'))));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(id)).valueOrNull;
    final sum = ref.watch(handoverSummaryProvider(id));
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final pages = ref.watch(handoverPagesProvider((id: id, doc: _doc)));
    final signed = e?.handoverSignedAt != null;

    return Scaffold(
      backgroundColor: const Color(0xFF2A3442),
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.h('docsTitle')),
          Text([' ${s.estimateNo} ${e?.number ?? ''}', e?.clientName ?? ''].where((x) => x.trim().isNotEmpty).join(' · ').trim(),
              style: TextStyle(fontSize: 12.5, color: c.onNavyMuted, fontWeight: FontWeight.w400)),
        ]),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _send(all: false),
            itemBuilder: (_) => [PopupMenuItem(value: 'one', child: Text('${s.send}: ${_doc.tab(s)}'))],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                for (final k in HDoc.values)
                  Expanded(
                    child: Material(
                      color: _doc == k ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() {
                          _doc = k;
                          _page = 0;
                        }),
                        child: SizedBox(
                          height: 40,
                          child: Center(
                            child: FittedBox(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(k.tab(s),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: _doc == k ? FontWeight.w700 : FontWeight.w500,
                                      color: _doc == k ? const Color(0xFF13294B) : Colors.white,
                                    )),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: pages.when(
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
            error: (err, _) => Center(
              child: Padding(padding: const EdgeInsets.all(24), child: Text('$err', style: const TextStyle(color: Colors.white))),
            ),
            data: (list) => Column(children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('${_doc.tab(s)} № ${e == null ? '' : '${e.number}-${_doc.letter(s)}'} · ${s.page(_page + 1, list.length)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: PageView.builder(
                  key: ValueKey(_doc),
                  itemCount: list.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8))],
                          ),
                          child: Image.memory(list[i], fit: BoxFit.contain, gaplessPlayback: true),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Container(
          decoration: const BoxDecoration(color: Color(0xFF13294B), borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                if (signed)
                  Expanded(
                    child: Row(children: [
                      const Icon(Icons.verified_outlined, color: Color(0xFF8FD3AE), size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text('${s.h('signedHandover')} ${formatDateTime(e!.handoverSignedAt!)}',
                            style: const TextStyle(color: Color(0xFF8FD3AE), fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  )
                else
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: Colors.white, padding: EdgeInsets.zero),
                        onPressed: _busy ? null : _sign,
                        icon: const Icon(Icons.draw_outlined),
                        label: Text(s.h('signHandover'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                if (sum != null)
                  Text(
                    sum.fullyPaid ? s.h('fullyPaid') : '${s.h('remaining')} ${Money.format(sum.remaining)}',
                    style: TextStyle(
                        color: sum.fullyPaid ? const Color(0xFF8FD3AE) : const Color(0xFFF2C38F), fontSize: 13, fontWeight: FontWeight.w600),
                  ),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text(s.h('totalAct'), style: TextStyle(color: c.onNavyMuted, fontSize: 13))),
                Text('${Money.format(sum?.fact.total ?? 0)} $cur',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 56),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.download),
                    label: Text(s.download),
                    onPressed: _busy ? null : _download,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: c.orange, foregroundColor: c.onOrange),
                    icon: _busy
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onOrange))
                        : const Icon(Icons.send),
                    label: Text(s.h('sendAll')),
                    onPressed: _busy ? null : () => _send(all: true),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

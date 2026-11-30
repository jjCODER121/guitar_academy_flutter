import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../data/db/database.dart';
import '../../../domain/enums.dart';
import '../../../services/excel_export.dart';
import '../../../services/file_services.dart';
import '../../../state/documents.dart';
import '../../../state/providers.dart';
import '../profile/signature_screens.dart';

/// Просмотр документа: тёмный фон, страница A4 во всю ширину,
/// увеличение двумя пальцами, листание страниц. Внизу — «Скачать» и «Отправить».
class PreviewScreen extends ConsumerStatefulWidget {
  final int estimateId;
  final DocKind initialKind;
  const PreviewScreen({super.key, required this.estimateId, required this.initialKind});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  late DocKind _kind = widget.initialKind;
  int _page = 0;
  bool _busy = false;

  DocKey get _key => (id: widget.estimateId, kind: _kind);

  Future<void> _setKind(DocKind k) async {
    final e = await ref.read(estimatesRepo).get(widget.estimateId);
    if (e == null || e.locked) return; // подписанный документ не перестраивается
    setState(() {
      _kind = k;
      _page = 0;
    });
    await ref.read(estimatesRepo).update(widget.estimateId, EstimatesCompanion(docKind: Value(k)));
  }

  Future<(String, Uint8List, String)> _file({required bool excel}) async {
    final d = await ref.read(documentDataProvider(_key).future);
    if (excel) return ('${d.fileBase()}.xlsx', ExcelExport.build(d), xlsxMime);
    return ('${d.fileBase()}.pdf', await ref.read(pdfProvider(_key).future), pdfMime);
  }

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

  Future<void> _download() async {
    final s = ref.read(stringsProvider);
    final excel = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(s.downloadAs, style: const TextStyle(fontWeight: FontWeight.w700))),
          ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('PDF'), onTap: () => Navigator.pop(ctx, false)),
          ListTile(leading: const Icon(Icons.table_chart_outlined), title: const Text('Excel'), onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (excel == null) return;
    await _run(() async {
      final (name, bytes, mime) = await _file(excel: excel);
      final where = await Downloads.save(name, bytes, mime);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.savedTo(where))));
    });
  }

  Future<void> _send({bool excel = false}) => _run(() async {
        final (name, bytes, mime) = await _file(excel: excel);
        final sent = await ShareFiles.share(name, bytes, mime);
        final e = await ref.read(estimatesRepo).get(widget.estimateId);
        // После отправки статус → «Отправлена» (если это был черновик).
        if (sent && e != null && e.status == EstimateStatus.draft) {
          await ref.read(estimatesRepo).update(widget.estimateId, const EstimatesCompanion(status: Value(EstimateStatus.sent)));
        }
      });

  /// Заказчик расписывается пальцем: подпись попадает в PDF,
  /// статус — «Согласована», смета блокируется.
  Future<void> _signByCustomer() async {
    final s = ref.read(stringsProvider);
    final png = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (_) => SignatureCaptureScreen(s: s, title: s.customerSigns, allowColor: false)),
    );
    if (png == null) return;
    final name = await ref.read(mediaProvider).writeBytes(png, prefix: 'client_${widget.estimateId}', ext: '.png');
    final repo = ref.read(estimatesRepo);
    final e = await repo.get(widget.estimateId);
    if (e != null && e.signMode == 'none') {
      await repo.update(widget.estimateId, const EstimatesCompanion(signMode: Value('lines')));
    }
    await repo.signByCustomer(widget.estimateId, name);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.customerSignedNow)));
  }

  void _backToEstimate() {
    final r = GoRouter.of(context);
    for (var i = 0; i < 2 && r.canPop(); i++) {
      r.pop();
      if (r.routerDelegate.currentConfiguration.uri.path == '/estimate/${widget.estimateId}') break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final c = AppColors.of(context);
    final e = ref.watch(estimateProvider(widget.estimateId)).valueOrNull;
    final pages = ref.watch(pdfPagesProvider((key: _key, dpi: 110)));
    final data = ref.watch(documentDataProvider(_key)).valueOrNull;
    final cur = ref.watch(profileProvider).valueOrNull?.currencyShort ?? 'сом.';
    final total = data?.totals.total ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFF2A3442),
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.previewTitle),
          Text('${s.estimateNo} ${e?.number ?? ''} · ${s.docKindSub(_kind)}',
              style: TextStyle(fontSize: 12.5, color: c.onNavyMuted, fontWeight: FontWeight.w400)),
        ]),
        actions: [
          IconButton(tooltip: s.edit, icon: const Icon(Icons.edit_outlined), onPressed: _backToEstimate),
          PopupMenuButton<String>(
            onSelected: (v) => _send(excel: v == 'xlsx'),
            itemBuilder: (_) => [PopupMenuItem(value: 'xlsx', child: Text('${s.send}: Excel'))],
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
                for (final k in DocKind.values)
                  Expanded(
                    child: Material(
                      color: _kind == k ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: (e?.locked ?? false) ? null : () => _setKind(k),
                        child: SizedBox(
                          height: 40,
                          child: Center(
                            child: Text(s.docKindTitle(k),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: _kind == k ? FontWeight.w700 : FontWeight.w500,
                                  color: _kind == k ? const Color(0xFF13294B) : Colors.white,
                                )),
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
            error: (err, _) => Center(child: Text('$err', style: const TextStyle(color: Colors.white))),
            data: (list) => Column(children: [
              // Номер страницы — над листом, не закрывает таблицу.
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(s.page(_page + 1, list.length),
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: PageView.builder(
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
                            color: Colors.white, // страница всегда белая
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
          decoration: const BoxDecoration(
            color: Color(0xFF13294B),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (e != null && e.locked && e.signedAt != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    const Icon(Icons.verified_outlined, color: Color(0xFF8FD3AE), size: 18),
                    const SizedBox(width: 6),
                    Text('${s.signedLabel} ${formatDateTime(e.signedAt!)}',
                        style: const TextStyle(color: Color(0xFF8FD3AE), fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white, padding: EdgeInsets.zero),
                    onPressed: _busy ? null : _signByCustomer,
                    icon: const Icon(Icons.draw_outlined),
                    label: Text(s.signAtCustomer, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              Row(children: [
                Expanded(child: Text(s.allRight, style: TextStyle(color: c.onNavyMuted, fontSize: 13))),
                Text('${Money.format(total)} $cur', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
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
                    label: Text(s.send),
                    onPressed: _busy ? null : () => _send(),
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

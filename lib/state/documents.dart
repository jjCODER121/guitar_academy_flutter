import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../domain/enums.dart';
import '../services/document_data.dart';
import '../services/pdf_builder.dart';
import 'providers.dart';

/// Ключ документа: смета + вид. Документ пересобирается при любом
/// изменении сметы, строк или профиля (логотип и контакты — сразу).
typedef DocKey = ({int id, DocKind kind});

final documentDataProvider = FutureProvider.autoDispose.family<DocumentData, DocKey>((ref, k) async {
  // Подписываемся на изменения, чтобы документ перестраивался сам.
  ref.watch(estimateProvider(k.id));
  ref.watch(linesProvider(k.id));
  ref.watch(roomsProvider(k.id));
  ref.watch(profileProvider);
  return DocumentData.load(
    db: ref.read(databaseProvider),
    media: ref.read(mediaProvider),
    estimateId: k.id,
    kind: k.kind,
    s: ref.read(stringsProvider),
  );
});

final pdfProvider = FutureProvider.autoDispose.family<Uint8List, DocKey>((ref, k) async {
  final d = await ref.watch(documentDataProvider(k).future);
  return PdfBuilder.build(d);
});

/// Страницы PDF картинками — для просмотра внутри приложения.
final pdfPagesProvider = FutureProvider.autoDispose.family<List<Uint8List>, ({DocKey key, double dpi})>((ref, a) async {
  final pdf = await ref.watch(pdfProvider(a.key).future);
  final pages = <Uint8List>[];
  await for (final p in Printing.raster(pdf, dpi: a.dpi)) {
    pages.add(await p.toPng());
  }
  return pages;
});

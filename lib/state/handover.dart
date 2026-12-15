import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../data/db/database.dart';
import '../data/repositories/handover_repo.dart';
import '../domain/handover.dart';
import '../services/handover_data.dart';
import '../services/handover_pdf.dart';
import 'providers.dart';

final handoverRepo = Provider((ref) => HandoverRepo(ref.watch(databaseProvider)));

final allLinesProvider =
    StreamProvider.family<List<EstimateLine>, int>((ref, id) => ref.watch(handoverRepo).watchAllLines(id));
final paymentsProvider = StreamProvider.family<List<Payment>, int>((ref, id) => ref.watch(handoverRepo).watchPayments(id));
final photoGroupsProvider =
    StreamProvider.family<List<PhotoGroup>, int>((ref, id) => ref.watch(handoverRepo).watchGroups(id));
final photosProvider = StreamProvider.family<List<Photo>, int>((ref, id) => ref.watch(handoverRepo).watchPhotos(id));
final photoGroupProvider = StreamProvider.family<PhotoGroup?, int>((ref, gid) => ref.watch(handoverRepo).watchGroup(gid));

/// Живые итоги сдачи: по смете, по факту, оплачено, остаток.
final handoverSummaryProvider = Provider.family<HandoverSummary?, int>((ref, id) {
  final e = ref.watch(estimateProvider(id)).valueOrNull;
  final lines = ref.watch(allLinesProvider(id)).valueOrNull;
  final pays = ref.watch(paymentsProvider(id)).valueOrNull;
  if (e == null || lines == null || pays == null) return null;
  return HandoverSummary.of(e, lines, pays);
});

final handoverDataProvider = FutureProvider.autoDispose.family<HandoverData, int>((ref, id) async {
  ref.watch(estimateProvider(id));
  ref.watch(allLinesProvider(id));
  ref.watch(roomsProvider(id));
  ref.watch(paymentsProvider(id));
  ref.watch(photoGroupsProvider(id));
  ref.watch(photosProvider(id));
  ref.watch(profileProvider);
  return HandoverData.load(
    db: ref.read(databaseProvider),
    media: ref.read(mediaProvider),
    estimateId: id,
    s: ref.read(stringsProvider),
  );
});

typedef HDocKey = ({int id, HDoc doc});

final handoverPdfProvider = FutureProvider.autoDispose.family<Uint8List, HDocKey>((ref, k) async {
  final d = await ref.watch(handoverDataProvider(k.id).future);
  return HandoverPdf.build(d, [k.doc]);
});

final handoverPagesProvider = FutureProvider.autoDispose.family<List<Uint8List>, HDocKey>((ref, k) async {
  final pdf = await ref.watch(handoverPdfProvider(k).future);
  final pages = <Uint8List>[];
  await for (final p in Printing.raster(pdf, dpi: 110)) {
    pages.add(await p.toPng());
  }
  return pages;
});

import 'package:drift/drift.dart';

import '../db/database.dart';

class ProfileRepo {
  final AppDatabase db;
  ProfileRepo(this.db);

  Stream<Profile> watch() => (db.select(db.profiles)..where((p) => p.id.equals(1))).watchSingle();

  Future<Profile> get() => (db.select(db.profiles)..where((p) => p.id.equals(1))).getSingle();

  Future<void> update(ProfilesCompanion data) =>
      (db.update(db.profiles)..where((p) => p.id.equals(1))).write(data);

  /// Выдаёт следующий номер сметы вида "2026-007" и увеличивает счётчик.
  Future<String> takeNextEstimateNumber() async {
    return db.transaction(() async {
      final p = await get();
      final n = p.nextEstimateNo;
      await update(ProfilesCompanion(nextEstimateNo: Value(n + 1)));
      return '${DateTime.now().year}-${n.toString().padLeft(3, '0')}';
    });
  }
}

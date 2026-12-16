import '../../../../../core/entities/area.dart';
import '../../../../../core/entities/area_occupancy.dart';

/// Kontrak pengelolaan lahan parkir.
abstract class AreaRepository {
  /// `GET /api/areas`: termasuk lahan nonaktif bila [includeInactive].
  Future<List<Area>> fetchAreas({bool includeInactive = false});

  /// `GET /api/sessions/occupancy`: kendaraan aktif per lahan.
  Future<List<AreaOccupancy>> fetchOccupancy();

  /// `POST /api/areas`.
  Future<Area> create({
    required String code,
    required String name,
    int capacity = 0,
  });

  /// `PATCH /api/areas/{id}`: nama, kapasitas, dan/atau status aktif.
  Future<Area> update(int id, {String? name, int? capacity, bool? isActive});

  /// `DELETE /api/areas/{id}`: hanya untuk lahan tanpa riwayat shift/sesi.
  Future<void> delete(int id);
}

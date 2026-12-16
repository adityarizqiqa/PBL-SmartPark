/// Jumlah kendaraan yang masih parkir di satu lahan.
///
/// Berasal dari `GET /api/sessions/occupancy`; lahan tanpa kendaraan aktif
/// tidak dikirim backend dan dianggap nol oleh pemanggil.
class AreaOccupancy {
  final int areaId;
  final int activeCount;

  const AreaOccupancy({required this.areaId, required this.activeCount});

  factory AreaOccupancy.fromJson(Map<String, dynamic> json) {
    return AreaOccupancy(
      areaId: json['area_id'] as int,
      activeCount: json['active_count'] as int,
    );
  }
}

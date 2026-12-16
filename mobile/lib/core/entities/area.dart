class Area {
  final int id;
  final String code;
  final String name;

  /// Jumlah slot parkir; `0` berarti pengawas belum mengaturnya.
  final int capacity;
  final bool isActive;

  const Area({
    required this.id,
    required this.code,
    required this.name,
    this.capacity = 0,
    required this.isActive,
  });

  factory Area.fromJson(Map<String, dynamic> json) {
    return Area(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      capacity: (json['capacity'] as int?) ?? 0,
      isActive: json['is_active'] as bool,
    );
  }
}

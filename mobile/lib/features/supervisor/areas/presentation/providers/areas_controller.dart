import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/di/providers.dart';
import '../../../../../core/entities/area.dart';
import '../../../../../core/entities/shift.dart';
import '../../../../../core/failures/failure.dart';

class AreasState {
  const AreasState({
    this.areas = const [],
    this.openShifts = const [],
    this.isLoading = true,
    this.isSaving = false,
    this.failure,
  });

  final List<Area> areas;

  /// Shift yang masih berjalan per lahan; satu lahan maksimal satu shift.
  final List<Shift> openShifts;
  final bool isLoading;
  final bool isSaving;
  final Failure? failure;

  int get activeCount => areas.where((a) => a.isActive).length;
  int get inactiveCount => areas.where((a) => !a.isActive).length;
  int get openShiftCount => openShifts.length;

  Shift? openShiftOf(int areaId) {
    for (final shift in openShifts) {
      if (shift.parkingAreaId == areaId) return shift;
    }
    return null;
  }

  bool hasOpenShift(int areaId) => openShiftOf(areaId) != null;

  AreasState copyWith({
    List<Area>? areas,
    List<Shift>? openShifts,
    bool? isLoading,
    bool? isSaving,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AreasState(
      areas: areas ?? this.areas,
      openShifts: openShifts ?? this.openShifts,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

class AreasController extends Notifier<AreasState> {
  @override
  AreasState build() {
    Future.microtask(refresh);
    return const AreasState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    try {
      final areas = await ref.read(areaRepositoryProvider).fetchAreas(
            includeInactive: true,
          );
      if (!ref.mounted) return;
      final shifts = await ref.read(shiftRepositoryProvider).fetchShifts(
            openOnly: true,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        areas: areas,
        openShifts: shifts,
        isLoading: false,
      );
    } on Failure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, failure: failure);
    }
  }

  /// Menambah lahan baru; mengembalikan pesan galat atau `null` bila berhasil.
  Future<String?> create({
    required String code,
    required String name,
    int capacity = 0,
  }) async {
    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref
          .read(areaRepositoryProvider)
          .create(code: code, name: name, capacity: capacity);
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  /// Mengubah nama dan/atau kapasitas lahan.
  Future<String?> updateDetails(
    Area area, {
    required String name,
    required int capacity,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Nama lahan wajib diisi.';
    final nameChanged = trimmed != area.name;
    final capacityChanged = capacity != area.capacity;
    if (!nameChanged && !capacityChanged) return null;

    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref.read(areaRepositoryProvider).update(
            area.id,
            name: nameChanged ? trimmed : null,
            capacity: capacityChanged ? capacity : null,
          );
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  /// Menghapus lahan yang belum pernah dipakai shift atau sesi parkir.
  Future<String?> delete(Area area) async {
    if (state.hasOpenShift(area.id)) {
      return 'Tutup shift terbuka di lahan ini terlebih dahulu.';
    }

    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref.read(areaRepositoryProvider).delete(area.id);
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  /// Mengaktifkan/menonaktifkan lahan.
  ///
  /// Menolak penonaktifan bila masih ada shift terbuka: aturan ini juga
  /// dijaga backend, tetapi pesannya lebih jelas bila dicek lebih dulu.
  Future<String?> toggleActive(Area area) async {
    if (area.isActive && state.hasOpenShift(area.id)) {
      return 'Tutup shift terbuka di lahan ini terlebih dahulu.';
    }

    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref
          .read(areaRepositoryProvider)
          .update(area.id, isActive: !area.isActive);
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  /// Buka shift jaga untuk satu lahan; satu lahan hanya boleh satu shift.
  Future<String?> openShift(Area area) async {
    if (!area.isActive) {
      return 'Lahan nonaktif tidak bisa dibuka shiftnya.';
    }
    if (state.hasOpenShift(area.id)) {
      return 'Satu lahan hanya boleh punya satu shift terbuka.';
    }

    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref.read(shiftRepositoryProvider).open(area.id);
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }

  /// Tutup shift dengan catatan wajib.
  Future<String?> closeShift(Shift shift, String note) async {
    state = state.copyWith(isSaving: true, clearFailure: true);
    try {
      await ref.read(shiftRepositoryProvider).close(shift.id, note: note);
      await refresh();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }
}

final areasControllerProvider =
    NotifierProvider<AreasController, AreasState>(AreasController.new);

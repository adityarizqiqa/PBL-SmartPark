import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/di/providers.dart';
import '../../../../../core/entities/area.dart';
import '../../../../../core/entities/shift.dart';
import '../../../../../core/failures/failure.dart';

class SupervisorHomeState {
  const SupervisorHomeState({
    this.areas = const [],
    this.openShifts = const [],
    this.parkedByArea = const {},
    this.occupancyError,
    this.isLoading = true,
    this.failure,
  });

  final List<Area> areas;
  final List<Shift> openShifts;

  /// Kendaraan aktif per id lahan; lahan tanpa kendaraan tidak ada di peta.
  final Map<int, int> parkedByArea;

  /// Pesan bila agregat kapasitas lahan gagal diambil; bagian lain tetap tampil.
  final String? occupancyError;
  final bool isLoading;
  final Failure? failure;

  int get totalAreas => areas.length;
  int get activeAreas => areas.where((a) => a.isActive).length;
  int get runningShifts => openShifts.length;

  int parkedIn(int areaId) => parkedByArea[areaId] ?? 0;

  /// Rasio keterisian 0..1, atau `null` bila kapasitas belum diatur.
  double? occupancyOf(Area area) {
    if (area.capacity <= 0) return null;
    return (parkedIn(area.id) / area.capacity).clamp(0.0, 1.0);
  }

  /// Persentase bulat apa adanya: bisa melebihi 100 bila kendaraan
  /// melampaui kapasitas yang dicatat.
  int? occupancyPercentOf(Area area) {
    if (area.capacity <= 0) return null;
    return (parkedIn(area.id) * 100 / area.capacity).round();
  }

  SupervisorHomeState copyWith({
    List<Area>? areas,
    List<Shift>? openShifts,
    Map<int, int>? parkedByArea,
    String? occupancyError,
    bool clearOccupancyError = false,
    bool? isLoading,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return SupervisorHomeState(
      areas: areas ?? this.areas,
      openShifts: openShifts ?? this.openShifts,
      parkedByArea: parkedByArea ?? this.parkedByArea,
      occupancyError:
          clearOccupancyError ? null : occupancyError ?? this.occupancyError,
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

/// Ringkasan konsol pengawas: jumlah lahan, shift berjalan, dan kapasitas lahan.
class SupervisorHomeController extends Notifier<SupervisorHomeState> {
  @override
  SupervisorHomeState build() {
    Future.microtask(refresh);
    return const SupervisorHomeState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    try {
      final areasRepository = ref.read(areaRepositoryProvider);
      final areas = await areasRepository.fetchAreas(includeInactive: true);
      if (!ref.mounted) return;
      final shifts =
          await ref.read(shiftRepositoryProvider).fetchShifts(openOnly: true);
      if (!ref.mounted) return;
      Map<int, int> parkedByArea = const {};
      String? occupancyError;
      try {
        final occupancy = await areasRepository.fetchOccupancy();
        parkedByArea = {
          for (final row in occupancy) row.areaId: row.activeCount,
        };
      } on Failure catch (failure) {
        // Backend lama belum punya endpoint kapasitas: konsol tetap tampil.
        occupancyError = failure.message;
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        areas: areas,
        openShifts: shifts,
        parkedByArea: parkedByArea,
        occupancyError: occupancyError,
        clearOccupancyError: occupancyError == null,
        isLoading: false,
      );
    } on Failure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, failure: failure);
    }
  }
}

final supervisorHomeControllerProvider =
    NotifierProvider<SupervisorHomeController, SupervisorHomeState>(
  SupervisorHomeController.new,
);

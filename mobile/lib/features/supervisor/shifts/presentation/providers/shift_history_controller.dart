import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/di/providers.dart';
import '../../../../../core/entities/shift.dart';
import '../../../../../core/failures/failure.dart';

class ShiftHistoryState {
  const ShiftHistoryState({
    this.shifts = const [],
    this.isLoading = true,
    this.failure,
  });

  final List<Shift> shifts;
  final bool isLoading;
  final Failure? failure;

  /// Shift yang sudah ditutup, terbaru lebih dulu.
  List<Shift> get closed {
    final list = shifts.where((shift) => !shift.isOpen).toList()
      ..sort((a, b) {
        final aEnd = a.endedAt ?? a.startedAt;
        final bEnd = b.endedAt ?? b.startedAt;
        return bEnd.compareTo(aEnd);
      });
    return list;
  }

  ShiftHistoryState copyWith({
    List<Shift>? shifts,
    bool? isLoading,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return ShiftHistoryState(
      shifts: shifts ?? this.shifts,
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

/// Riwayat shift jaga (shift yang sudah ditutup), dipisah dari halaman lahan
/// agar daftar lahan tetap fokus pada shift yang sedang berjalan.
class ShiftHistoryController extends Notifier<ShiftHistoryState> {
  @override
  ShiftHistoryState build() {
    Future.microtask(refresh);
    return const ShiftHistoryState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    try {
      final shifts = await ref.read(shiftRepositoryProvider).fetchShifts();
      if (!ref.mounted) return;
      state = state.copyWith(shifts: shifts, isLoading: false);
    } on Failure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, failure: failure);
    }
  }
}

final shiftHistoryControllerProvider =
    NotifierProvider<ShiftHistoryController, ShiftHistoryState>(
  ShiftHistoryController.new,
);

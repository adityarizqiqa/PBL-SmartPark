import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/entities/shift.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/error_banner.dart';
import '../../../../../core/widgets/spv_app_bar.dart';
import '../../../../auth/presentation/providers/auth_actions.dart';
import '../providers/shift_history_controller.dart';

/// Riwayat shift jaga: semua shift yang sudah ditutup beserta petugasnya.
///
/// Dibuka dari halaman Lahan & Shift sebagai halaman terpisah agar daftar
/// lahan tidak dipenuhi riwayat.
class ShiftHistoryPage extends ConsumerStatefulWidget {
  const ShiftHistoryPage({super.key, this.onLogout});

  /// Disediakan shell agar konfirmasi + sign-out terpusat di satu tempat.
  final VoidCallback? onLogout;

  @override
  ConsumerState<ShiftHistoryPage> createState() => _ShiftHistoryPageState();
}

class _ShiftHistoryPageState extends ConsumerState<ShiftHistoryPage> {
  ShiftHistoryState get _state => ref.watch(shiftHistoryControllerProvider);
  List<Shift> get _history => _state.closed;
  bool get _loading => _state.isLoading;
  String? get _error => _state.failure?.message;

  /// 0 berarti semua pos.
  int _areaFilter = 0;
  DateTime? _dateFilter;

  bool get _hasFilter => _areaFilter != 0 || _dateFilter != null;

  List<Shift> get _filtered {
    final areaId = _areaFilter;
    final date = _dateFilter;
    if (areaId == 0 && date == null) return _history;
    return _history.where((shift) {
      if (areaId != 0 && shift.parkingAreaId != areaId) return false;
      if (date != null) {
        final local = shift.startedAt.toLocal();
        if (local.year != date.year ||
            local.month != date.month ||
            local.day != date.day) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<MapEntry<int, String>> get _areaOptions {
    final seen = <int, String>{};
    for (final shift in _history) {
      seen.putIfAbsent(shift.parkingAreaId, () => shift.areaName);
    }
    return seen.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    var first = DateTime(now.year - 2);
    final shifts = _history;
    if (shifts.isNotEmpty) {
      final earliest = shifts
          .map((shift) => shift.startedAt.toLocal())
          .reduce((a, b) => a.isBefore(b) ? a : b);
      final candidate = DateTime(earliest.year, earliest.month, earliest.day);
      if (candidate.isBefore(first)) first = candidate;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateFilter ?? now,
      firstDate: first,
      lastDate: now,
      helpText: 'Pilih tanggal shift',
    );
    if (!mounted || picked == null) return;
    setState(() => _dateFilter = picked);
  }

  void _resetFilters() {
    setState(() {
      _areaFilter = 0;
      _dateFilter = null;
    });
  }

  Future<void> _load() =>
      ref.read(shiftHistoryControllerProvider.notifier).refresh();

  Future<void> _handleLogout() async {
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Keluar dari Konsol Pengawas?',
      message: 'Anda akan kembali ke halaman masuk.',
    );
    if (!confirmed || !mounted) return;
    await ref.read(signOutActionProvider)();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.spBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SpvAppBar(
                  pageTitle: 'Riwayat Shift',
                  onBack: () => Navigator.of(context).pop(),
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.spPrimary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSummary(),
                          const SizedBox(height: 12),
                          _buildFilters(),
                          const SizedBox(height: 16),
                          _buildHistoryList(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.spBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.spTint3,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 22,
              color: AppColors.spPrimary700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Riwayat Shift Jaga',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.spInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _loading
                      ? 'Memuat riwayat…'
                      : _hasFilter
                          ? '${_filtered.length} dari ${_history.length} shift'
                          : '${_history.length} shift sudah ditutup',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.spInk2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final options = _areaOptions;
    const labelStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
      color: AppColors.spInk3,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_alt_outlined,
                size: 18,
                color: AppColors.spPrimary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Filter Riwayat',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.spInk,
                  ),
                ),
              ),
              if (_hasFilter)
                TextButton(
                  onPressed: _resetFilters,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.spDanger,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Reset',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pos', style: labelStyle),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _areaFilter,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.spTint1,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.spPrimary600,
                            width: 1.5,
                          ),
                        ),
                      ),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.spInk2,
                      ),
                      items: [
                        const DropdownMenuItem<int>(
                          value: 0,
                          child: Text(
                            'Semua Pos',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.spInk,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final option in options)
                          DropdownMenuItem<int>(
                            value: option.key,
                            child: Text(
                              option.value,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.spInk,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _areaFilter = value ?? 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tanggal', style: labelStyle),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.spTint1,
                        foregroundColor: AppColors.spInk,
                        side: BorderSide.none,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size.fromHeight(47),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: AppColors.spInk2,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _dateFilter == null
                                  ? 'Semua Tanggal'
                                  : Formatters.dayDate(_dateFilter!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.spInk,
                              ),
                            ),
                          ),
                          if (_dateFilter != null)
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _dateFilter = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.spInk3,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    if (_loading && _history.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.spPrimary),
        ),
      );
    }
    if (_error != null) {
      return ErrorBanner(message: _error!, onRetry: _load);
    }
    if (_history.isEmpty) {
      return const EmptyState(
        icon: Icons.history_rounded,
        title: 'Belum ada shift yang ditutup',
        message: 'Riwayat shift yang sudah ditutup akan tampil di sini.',
      );
    }
    final shifts = _filtered;
    if (shifts.isEmpty) {
      return EmptyState(
        icon: Icons.filter_alt_off_rounded,
        title: 'Tidak ada shift pada filter ini',
        message:
            'Tidak ada shift yang cocok dengan pos atau tanggal yang dipilih.',
        action: FilledButton(
          onPressed: _resetFilters,
          child: const Text('Hapus Filter'),
        ),
      );
    }
    return Column(
      children: [
        for (final shift in shifts) ...[
          _ShiftHistoryCard(shift: shift),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _ShiftHistoryCard extends StatelessWidget {
  const _ShiftHistoryCard({required this.shift});

  final Shift shift;

  @override
  Widget build(BuildContext context) {
    final endedAt = shift.endedAt;
    final note = shift.endNote ?? 'Ditutup tanpa catatan.';
    final isWarning = note.toLowerCase().contains('paksa');
    final officers = shift.assignments
        .map((assignment) => assignment.officerName)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.spBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  shift.areaName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.spInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.spTint1,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'DITUTUP',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.spInk2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.dayDate(shift.startedAt),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.spInk3,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.spTint1,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 14,
                  color: AppColors.spInk2,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    endedAt == null
                        ? 'Mulai ${Formatters.clock(shift.startedAt)} WIB'
                        : '${Formatters.clock(shift.startedAt)} – '
                            '${Formatters.clock(endedAt)} WIB',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: AppColors.spInk2,
                    ),
                  ),
                ),
                if (endedAt != null)
                  Text(
                    Formatters.elapsed(shift.startedAt, endedAt),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.spPrimary700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.groups_outlined,
                size: 14,
                color: AppColors.spInk3,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  officers.isEmpty
                      ? 'Tidak ada petugas tercatat.'
                      : 'Petugas: ${officers.join(', ')}',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.spInk2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isWarning
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline_rounded,
                size: 14,
                color: isWarning ? AppColors.spWarn : AppColors.spInk2,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  note,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: isWarning ? AppColors.spWarn : AppColors.spInk2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

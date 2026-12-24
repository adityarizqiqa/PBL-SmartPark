import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/entities/area.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/error_banner.dart';
import '../../../../../core/widgets/spv_app_bar.dart';
import '../../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../auth/presentation/providers/auth_actions.dart';
import '../../../shifts/presentation/pages/shift_history_page.dart';
import 'area_detail_page.dart';
import '../providers/areas_controller.dart';
import '../widgets/area_form_dialog.dart';

/// Lahan & Shift: Konsol Pengawas (SPV)
///
/// Satu halaman untuk mengelola lahan sekaligus shift jaga: tiap lahan
/// menampilkan shift yang sedang berjalan beserta petugasnya. Riwayat shift
/// yang sudah ditutup dibuka sebagai halaman terpisah.
class AreasPage extends ConsumerStatefulWidget {
  const AreasPage({super.key, this.onBack, this.onLogout});

  /// Kembali ke beranda konsol; null saat halaman dipakai di luar shell.
  final VoidCallback? onBack;

  /// Disediakan shell agar konfirmasi + sign-out terpusat di satu tempat.
  /// Null saat halaman dipakai di luar shell (mis. pengujian widget).
  final VoidCallback? onLogout;

  @override
  ConsumerState<AreasPage> createState() => _AreasPageState();
}

class _AreasPageState extends ConsumerState<AreasPage> {
  AreasState get _state => ref.watch(areasControllerProvider);
  List<Area> get _areas => _state.areas;
  bool get _loading => _state.isLoading;
  bool get _saving => _state.isSaving;
  String? get _error => _state.failure?.message;

  Future<void> _load() =>
      ref.read(areasControllerProvider.notifier).refresh();

  int get _activeCount => _state.activeCount;
  int get _inactiveCount => _state.inactiveCount;

  Future<void> _addLot() async {
    final result = await showDialog<AreaFormValue>(
      context: context,
      builder: (_) => const AreaFormDialog(),
    );
    if (!mounted || result == null) return;

    final error = await ref.read(areasControllerProvider.notifier).create(
          code: result.code,
          name: result.name,
          capacity: result.capacity,
        );
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(
      context,
      '${result.name} (${result.code}) berhasil ditambahkan.',
    );
  }

  void _openShiftHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShiftHistoryPage(onLogout: widget.onLogout),
      ),
    );
  }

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
      floatingActionButton: FloatingActionButton(
        onPressed: _saving ? null : _addLot,
        tooltip: 'Tambah lahan',
        backgroundColor: AppColors.spPrimary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_location_alt_outlined),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SpvAppBar(
                  pageTitle: 'Kelola Lahan',
                  onBack: widget.onBack,
                  onLogout: _handleLogout,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.spPrimary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeading(),
                          const SizedBox(height: 16),
                          _buildStatsRow(),
                          const SizedBox(height: 16),
                          _buildLotList(),
                          const SizedBox(height: 16),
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

  Widget _buildHeading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Lahan & Shift',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.2,
            color: AppColors.spInk,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Kelola lahan parkir sekaligus shift jaga yang sedang berjalan',
          style: TextStyle(fontSize: 15, color: AppColors.spInk2),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    String value(int count) => _loading ? '…' : '$count';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: Row(
        children: [
          Expanded(child: _statItem('Lahan', value(_areas.length))),
          Container(width: 1, height: 40, color: AppColors.spBorder),
          Expanded(child: _statItem('Aktif', value(_activeCount))),
          Container(width: 1, height: 40, color: AppColors.spBorder),
          Expanded(child: _statItem('Nonaktif', value(_inactiveCount))),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.spPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.spInk3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLotList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daftar Lahan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.spInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _loading ? 'Memuat…' : '${_areas.length} lahan terdaftar',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.spInk3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _openShiftHistory,
              icon: const Icon(Icons.history_rounded, size: 16),
              label: const Text(
                'Riwayat Shift',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.spPrimary700,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                minimumSize: const Size(0, 44),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.spPrimary),
            ),
          )
        else if (_error != null)
          ErrorBanner(message: _error!, onRetry: _load)
        else if (_areas.isEmpty)
          const EmptyState(
            icon: Icons.map_outlined,
            title: 'Belum ada lahan',
            message: 'Tambahkan lahan lewat tombol + di kanan bawah.',
          )
        else
          ..._areas.map(_buildLotCard),
      ],
    );
  }

  void _openArea(Area area) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AreaDetailPage(
          areaId: area.id,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  Widget _buildLotCard(Area area) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openArea(area),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: area.isActive
                        ? AppColors.spTint3
                        : AppColors.spNeutralBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.local_parking_rounded,
                    size: 22,
                    color: area.isActive
                        ? AppColors.spPrimary
                        : AppColors.spInk3,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.spInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        area.code,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.spInk3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: area.isActive
                        ? AppColors.spTint3
                        : AppColors.spDangerBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    area.isActive ? 'AKTIF' : 'NONAKTIF',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: area.isActive
                          ? AppColors.spInk2
                          : AppColors.spDangerInk,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.spInk4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

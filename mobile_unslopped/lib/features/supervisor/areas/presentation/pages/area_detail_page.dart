import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/entities/area.dart';
import '../../../../../core/entities/shift.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/spv_app_bar.dart';
import '../../../../auth/presentation/providers/auth_actions.dart';
import '../../../shifts/presentation/pages/shift_history_page.dart';
import '../providers/areas_controller.dart';
import '../widgets/area_form_dialog.dart';

/// Detail satu lahan: identitas, shift berjalan, dan aksi pengelolaan.
///
/// Daftar lahan hanya menampilkan kartu ringkas; seluruh aksi (buka/tutup
/// shift, ubah, aktif/nonaktif, hapus) ada di halaman ini.
class AreaDetailPage extends ConsumerStatefulWidget {
  const AreaDetailPage({super.key, required this.areaId, this.onLogout});

  final int areaId;
  final VoidCallback? onLogout;

  @override
  ConsumerState<AreaDetailPage> createState() => _AreaDetailPageState();
}

class _AreaDetailPageState extends ConsumerState<AreaDetailPage> {
  AreasState get _state => ref.watch(areasControllerProvider);
  bool get _saving => _state.isSaving;
  String? get _error => _state.failure?.message;

  Area? get _area {
    for (final area in _state.areas) {
      if (area.id == widget.areaId) return area;
    }
    return null;
  }

  Future<void> _load() =>
      ref.read(areasControllerProvider.notifier).refresh();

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

  Future<void> _toggleActive(Area area) async {
    if (area.isActive && _state.hasOpenShift(area.id)) {
      AppSnackBar.error(
        context,
        'Tutup shift terbuka di lahan ini terlebih dahulu.',
      );
      return;
    }

    final error = await ref
        .read(areasControllerProvider.notifier)
        .toggleActive(area);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(
      context,
      area.isActive
          ? '${area.name} disembunyikan dari daftar pilih saat mulai bertugas.'
          : '${area.name} kembali muncul saat mulai bertugas.',
    );
  }

  Future<void> _handleOpenShift(Area area) async {
    final error = await ref
        .read(areasControllerProvider.notifier)
        .openShift(area);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, '${area.name} mulai dijaga.');
  }

  Future<void> _handleCloseShift(Shift shift) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _CloseShiftDialog(
        shift: shift,
        areaLabel: shift.areaName,
      ),
    );
    if (!mounted || note == null) return;

    final error = await ref
        .read(areasControllerProvider.notifier)
        .closeShift(shift, note);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, '${shift.areaName} selesai dijaga.');
  }

  void _openShiftHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShiftHistoryPage(onLogout: widget.onLogout),
      ),
    );
  }

  Future<void> _editLot(Area area) async {
    final result = await showDialog<AreaFormValue>(
      context: context,
      builder: (_) => AreaFormDialog(
        initialCode: area.code,
        initialName: area.name,
        initialCapacity: area.capacity,
      ),
    );
    if (!mounted || result == null) return;

    final error = await ref
        .read(areasControllerProvider.notifier)
        .updateDetails(area, name: result.name, capacity: result.capacity);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, 'Lahan "${result.name}" diperbarui.');
  }

  Future<void> _confirmDelete(Area area) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Hapus lahan "${area.name}"?',
      message: 'Lahan akan dihapus permanen dari daftar.',
      confirmLabel: 'Hapus',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    final error = await ref.read(areasControllerProvider.notifier).delete(area);
    if (!mounted) return;
    if (error != null) {
      // Alasan penolakan (masih ada shift/sesi) ditampilkan sebagai dialog,
      // bukan sekadar snack bar, supaya terbaca jelas sebelum pengawas
      // memutuskan menonaktifkan lahan.
      await _showDeleteFailure(area, error);
      return;
    }
    AppSnackBar.success(context, 'Lahan "${area.name}" dihapus.');
    Navigator.of(context).pop();
  }

  Future<void> _showDeleteFailure(Area area, String reason) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.spSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: Row(
          children: const [
            Icon(
              Icons.block_rounded,
              color: AppColors.spDanger,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(child: Text('Lahan tidak bisa dihapus')),
          ],
        ),
        content: Text(
          '${area.name} (${area.code}) gagal dihapus karena $reason',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final area = _area;
    if (area == null) {
      // Lahan terhapus di tempat lain: kembali ke daftar tanpa menahan layar
      // kosong.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold(backgroundColor: AppColors.spBg);
    }

    final openShift = _state.openShiftOf(area.id);

    return Scaffold(
      backgroundColor: AppColors.spBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SpvAppBar(
                  pageTitle: 'Detail Lahan',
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
                          _buildIdentityCard(area),
                          const SizedBox(height: 16),
                          _buildSectionTitle('Shift jaga'),
                          _buildShiftCard(area, openShift),
                          const SizedBox(height: 16),
                          _buildSectionTitle('Kelola lahan'),
                          _buildManagementCard(area),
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

  Widget _buildSectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.spInk,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: child,
    );
  }

  Widget _buildIdentityCard(Area area) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: area.isActive
                      ? AppColors.spTint3
                      : AppColors.spNeutralBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.local_parking_rounded,
                  size: 24,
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
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color:
                      area.isActive ? AppColors.spTint3 : AppColors.spDangerBg,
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
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.event_seat_outlined,
                size: 16,
                color: AppColors.spInk3,
              ),
              const SizedBox(width: 6),
              Text(
                area.capacity > 0
                    ? 'Kapasitas ${area.capacity} slot'
                    : 'Kapasitas belum diatur',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.spInk2,
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(fontSize: 13, color: AppColors.spDanger),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShiftCard(Area area, Shift? shift) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildShiftInfo(area, shift),
          const SizedBox(height: 12),
          if (shift != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _saving ? null : () => _handleCloseShift(shift),
                icon: const Icon(Icons.power_settings_new_rounded, size: 16),
                label: const Text(
                  'Tutup Shift',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.spDanger,
                  side: const BorderSide(color: AppColors.spDanger),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            )
          else if (area.isActive)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : () => _handleOpenShift(area),
                icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                label: const Text(
                  'Buka Shift',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.spPrimary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: _openShiftHistory,
              icon: const Icon(Icons.history_rounded, size: 16),
              label: const Text(
                'Riwayat Shift',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.spPrimary700,
                minimumSize: const Size.fromHeight(40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementCard(Area area) {
    return _card(
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _editLot(area),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Ubah Nama & Kapasitas'),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.spTint2,
                foregroundColor: AppColors.spInk,
                side: const BorderSide(color: AppColors.spBorderMid),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _toggleActive(area),
                  icon: Icon(
                    area.isActive
                        ? Icons.power_settings_new_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 16,
                  ),
                  label: Text(area.isActive ? 'Nonaktifkan' : 'Aktifkan'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.spTint1,
                    foregroundColor: AppColors.spPrimary,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _confirmDelete(area),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.spDangerBg,
                    foregroundColor: AppColors.spDangerInk,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShiftInfo(Area area, Shift? shift) {
    if (shift == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.spTint1,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.spInk4,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                area.isActive
                    ? 'Tidak ada shift aktif'
                    : 'Lahan nonaktif: tidak ada shift aktif',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: AppColors.spInk2,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final activeOfficers = shift.assignments
        .where((assignment) => assignment.leftAt == null)
        .map((assignment) => assignment.officerName)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.spSuccessBg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.spSuccess,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Shift aktif sejak ${Formatters.clock(shift.startedAt)} WIB',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.spSuccessInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.groups_outlined,
                size: 14,
                color: AppColors.spSuccessInk,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  activeOfficers.isEmpty
                      ? 'Belum ada petugas bergabung'
                      : 'Petugas: ${activeOfficers.join(', ')}',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: AppColors.spSuccessInk,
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

/// Dialog penutupan shift: catatan wajib diisi.
class _CloseShiftDialog extends StatefulWidget {
  const _CloseShiftDialog({required this.shift, required this.areaLabel});

  final Shift shift;
  final String areaLabel;

  @override
  State<_CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends State<_CloseShiftDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.spSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: const Row(
        children: [
          Icon(
            Icons.power_settings_new_rounded,
            color: AppColors.spDanger,
            size: 22,
          ),
          SizedBox(width: 10),
          Expanded(child: Text('Tutup Shift')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shift di ${widget.areaLabel} akan ditutup. Catatan ini disimpan '
            'sebagai bagian riwayat.',
            style: const TextStyle(fontSize: 14, color: AppColors.spInk2),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              minLines: 2,
              style: const TextStyle(fontSize: 15, color: AppColors.spInk),
              decoration: InputDecoration(
                labelText: 'Catatan',
                filled: true,
                fillColor: AppColors.spTint1,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  borderSide: BorderSide(color: AppColors.spInk3, width: 1),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Catatan wajib diisi';
                }
                return null;
              },
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Batal',
            style: TextStyle(
              color: AppColors.spInk3,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.spDanger,
          ),
          child: const Text('Tutup Shift'),
        ),
      ],
    );
  }
}

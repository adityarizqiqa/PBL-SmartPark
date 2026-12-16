import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/entities/officer.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/error_banner.dart';
import '../../../../../core/widgets/spv_app_bar.dart';
import '../../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../auth/presentation/providers/auth_actions.dart';
import '../providers/officers_controller.dart';
import '../widgets/officer_form_dialog.dart';
import '../widgets/officer_password_dialog.dart';

/// Kelola Petugas: Konsol Pengawas (SPV)
/// Mapped from tmp/uiux/16-kelola-petugas.html
///
/// Daftar, tambah, ubah peran, atur password, dan aktif/nonaktif akun ditulis
/// ke backend lewat `/api/officers` memakai token pengawas.
class OfficersPage extends ConsumerStatefulWidget {
  const OfficersPage({super.key, this.onBack, this.onLogout});

  /// Kembali ke beranda konsol; null saat halaman dipakai di luar shell.
  final VoidCallback? onBack;

  /// Disediakan shell agar konfirmasi + sign-out terpusat di satu tempat.
  /// Null saat halaman dipakai di luar shell (mis. pengujian widget).
  final VoidCallback? onLogout;

  @override
  ConsumerState<OfficersPage> createState() => _OfficersPageState();
}

class _OfficersPageState extends ConsumerState<OfficersPage> {
  OfficersState get _state => ref.watch(officersControllerProvider);
  List<Officer> get _officers => _state.officers;
  bool get _loading => _state.isLoading;
  bool get _saving => _state.isSaving;
  String? get _error => _state.failure?.message;

  Future<void> _load() =>
      ref.read(officersControllerProvider.notifier).refresh();

  int get _activeCount => _state.activeCount;

  Future<void> _addOfficer() async {
    final result = await showDialog<OfficerFormValue>(
      context: context,
      builder: (_) => const OfficerFormDialog(),
    );
    if (!mounted || result == null) return;

    final error = await ref.read(officersControllerProvider.notifier).create(
          name: result.name,
          password: result.password,
          role: result.role,
          employeeNo: result.employeeNo,
          phone: result.phone,
        );
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, '${result.name} berhasil ditambahkan.');
  }

  Future<void> _setPassword(Officer officer) async {
    final newPassword = await showDialog<String>(
      context: context,
      builder: (_) => OfficerPasswordDialog(officer: officer),
    );

    if (!mounted) return;
    if (newPassword == null || newPassword.length < 6) return;

    final error = await ref
        .read(officersControllerProvider.notifier)
        .setPassword(officer, newPassword);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, 'Password ${officer.name} tersimpan.');
  }

  Future<void> _toggleActive(Officer officer) async {
    if (officer.isActive && _state.isOnDuty(officer.id)) {
      AppSnackBar.error(
        context,
        'Petugas ini sedang masuk. Minta petugas keluar lebih dulu.',
      );
      return;
    }
    final error = await ref
        .read(officersControllerProvider.notifier)
        .toggleActive(officer);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, officer.isActive? '${officer.name} tidak boleh masuk sampai diaktifkan kembali.': '${officer.name} boleh masuk kembali.',);
  }

  Future<void> _changeRole(Officer officer) async {
    final nextLabel = officer.isSupervisor ? 'Petugas Gerbang' : 'Pengawas (SPV)';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.spSurface,
        shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
        title: const Text(
          'Ubah Peran Petugas?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.spInk,
          ),
        ),
        content: Text(
          '${officer.name} akan menjadi $nextLabel.',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.spInk2,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: AppColors.spInk3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ubah'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final error =
        await ref.read(officersControllerProvider.notifier).changeRole(officer);
    if (!mounted) return;
    if (error != null) {
      AppSnackBar.error(context, error);
      return;
    }
    AppSnackBar.success(context, '${officer.name} kini $nextLabel.');
  }

  Future<void> _handleLogout() async {
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }
    // Di luar shell (mis. pengujian widget): konfirmasi + keluar lokal,
    // lalu kembali ke rute pertama.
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
        onPressed: _saving ? null : _addOfficer,
        tooltip: 'Tambah petugas',
        backgroundColor: AppColors.spPrimary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.person_add_alt_1_outlined),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SpvAppBar(
                  pageTitle: 'Kelola Petugas',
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
                          _buildOfficerList(),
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
          'Kelola\nPetugas',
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
          'Akun petugas gerbang dan pengawas',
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
          Expanded(child: _statItem('Petugas', value(_officers.length))),
          Container(width: 1, height: 40, color: AppColors.spBorder),
          Expanded(child: _statItem('Aktif', value(_activeCount))),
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

  Widget _buildOfficerList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Daftar Petugas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.spInk,
              ),
            ),
            Flexible(
              child: Text(
                _loading ? 'Memuat…' : '${_officers.length} akun terdaftar',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.spInk3,
                ),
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
        else if (_officers.isEmpty)
          const EmptyState(
            icon: Icons.groups_outlined,
            title: 'Belum ada petugas',
            message: 'Tambahkan petugas lewat tombol + di kanan bawah.',
          )
        else
          ..._officers.map(_buildOfficerCard),
      ],
    );
  }

  Widget _buildOfficerCard(Officer officer) {
    final onDuty = _state.isOnDuty(officer.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      officer.employeeNo ?? 'Tanpa NIP',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.spInk3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      officer.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.spInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _statusLabel(officer),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.spInk3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Ubah peran',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _saving ? null : () => _changeRole(officer),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: officer.isSupervisor
                            ? AppColors.spPrimary
                            : AppColors.spTint3,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        officer.isSupervisor ? 'SPV' : 'PETUGAS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: officer.isSupervisor
                              ? Colors.white
                              : AppColors.spInk2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _setPassword(officer),
                  icon: const Icon(Icons.lock_outline_rounded, size: 16),
                  label: const Text('Atur Password'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: officer.hasPassword
                        ? AppColors.spTint2
                        : AppColors.spPrimary,
                    foregroundColor: officer.hasPassword
                        ? AppColors.spInk
                        : Colors.white,
                    side: officer.hasPassword
                        ? const BorderSide(color: AppColors.spBorderMid)
                        : BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: onDuty
                      ? 'Sedang aktif'
                      : (officer.isActive
                          ? 'Nonaktifkan akun'
                          : 'Aktifkan akun'),
                  child: OutlinedButton.icon(
                    onPressed: (_saving || onDuty)
                        ? null
                        : () => _toggleActive(officer),
                    icon: Icon(
                      officer.isActive
                          ? Icons.power_settings_new_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 16,
                    ),
                    label: Text(officer.isActive ? 'Nonaktifkan' : 'Aktifkan'),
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(Officer officer) {
    if (!officer.isActive) return 'Nonaktif';
    if (_state.isOnDuty(officer.id)) return 'Sedang aktif';
    return 'Aktif';
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/entities/area.dart';
import '../../../../../core/session/officer_identity.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/error_banner.dart';
import '../../../../../core/widgets/spv_app_bar.dart';
import '../providers/supervisor_home_controller.dart';

/// Beranda Pengawas: pintu masuk konsol dan ringkasan operasional.
///
/// Semua angka berasal dari backend (`/api/areas`, `/api/shifts`, dan
/// `/api/sessions/occupancy`). Kapasitas hanya dihitung bila pengawas sudah
/// mengisinya per lahan.
class SupervisorHomePage extends ConsumerStatefulWidget {
  const SupervisorHomePage({
    super.key,
    required this.onOpenAreas,
    required this.onOpenOfficers,
    required this.onLogout,
  });

  final VoidCallback onOpenAreas;
  final VoidCallback onOpenOfficers;
  final VoidCallback onLogout;

  @override
  ConsumerState<SupervisorHomePage> createState() => _SupervisorHomePageState();
}

class _SupervisorHomePageState extends ConsumerState<SupervisorHomePage> {
  SupervisorHomeState get _state => ref.watch(supervisorHomeControllerProvider);
  List<Area> get _areas => _state.areas;
  bool get _loading => _state.isLoading;
  String? get _error => _state.failure?.message;
  String? get _occupancyError => _state.occupancyError;

  OfficerIdentity? get _identity => ref.watch(officerIdentityProvider);
  String get _name => _identity?.name ?? 'Pengawas';

  Future<void> _load() =>
      ref.read(supervisorHomeControllerProvider.notifier).refresh();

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
                  pageTitle: 'Beranda Pengawas',
                  onLogout: widget.onLogout,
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
                          _buildIdentity(),
                          const SizedBox(height: 20),
                          _buildMenu(),
                          const SizedBox(height: 20),
                          _buildSummary(),
                          const SizedBox(height: 20),
                          _buildCapacity(),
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

  Widget _buildIdentity() {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.spInk,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: const [
              Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: AppColors.spInk3,
              ),
              SizedBox(width: 4),
              Text(
                'Pengawas',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.spInk3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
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

  Widget _panel({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: child,
    );
  }

  Widget _divider() => const Divider(
        height: 1,
        thickness: 1,
        color: AppColors.spBorder,
      );

  Widget _buildMenu() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Menu'),
        _panel(
          child: Column(
            children: [
              _menuRow(
                icon: Icons.map_outlined,
                title: 'Lahan & Shift',
                subtitle: 'Lahan, shift jaga berjalan, dan riwayatnya',
                onTap: widget.onOpenAreas,
              ),
              _divider(),
              _menuRow(
                icon: Icons.groups_outlined,
                title: 'Kelola Petugas',
                subtitle: 'Akun petugas gerbang dan pengawas',
                onTap: widget.onOpenOfficers,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.spPrimary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.spInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.spInk3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.spInk3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final active = _areas.where((area) => area.isActive).length;
    final running = _state.runningShifts;
    String value(int count) => _loading ? '…' : '$count';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Ringkasan'),
        if (_error != null) ...[
          ErrorBanner(message: _error!, onRetry: _load),
          const SizedBox(height: 10),
        ],
        _panel(
          child: Row(
            children: [
              Expanded(
                child: _summaryItem('Lahan', value(_areas.length)),
              ),
              Container(width: 1, height: 40, color: AppColors.spBorder),
              Expanded(child: _summaryItem('Aktif', value(active))),
              Container(width: 1, height: 40, color: AppColors.spBorder),
              Expanded(
                child: _summaryItem('Shift berjalan', value(running)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryItem(String label, String value) {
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

  Widget _buildCapacity() {
    final activeAreas = _areas.where((area) => area.isActive).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Kapasitas lahan'),
        _panel(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _occupancyError != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Kapasitas lahan tidak tersedia: $_occupancyError',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.spInk3,
                      ),
                    ),
                  )
                : activeAreas.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          _loading
                              ? 'Memuat kapasitas…'
                              : 'Belum ada lahan aktif.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.spInk3,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < activeAreas.length; i++) ...[
                            if (i > 0) _divider(),
                            _occupancyRow(activeAreas[i]),
                          ],
                        ],
                      ),
          ),
        ),
      ],
    );
  }

  Widget _occupancyRow(Area area) {
    final parked = _state.parkedIn(area.id);
    final ratio = _state.occupancyOf(area);
    final percent = _state.occupancyPercentOf(area);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${area.code} · ${area.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.spInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                percent == null ? '-' : '$percent%',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.spPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              value: ratio ?? 0,
              minHeight: 6,
              backgroundColor: AppColors.spTint2,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.spPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            percent == null
                ? '$parked kendaraan, kapasitas belum diatur'
                : '$parked dari ${area.capacity} slot terisi',
            style: const TextStyle(fontSize: 12, color: AppColors.spInk3),
          ),
        ],
      ),
    );
  }
}

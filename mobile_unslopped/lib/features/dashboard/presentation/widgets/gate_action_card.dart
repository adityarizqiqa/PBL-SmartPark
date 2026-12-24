import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Satu tombol aksi besar di gerbang (check-in / check-out).
///
/// Warna solid dipakai supaya tombol terbaca sebagai kontrol utama, tanpa
/// gradien dekoratif. Ikon dan panah tidak diberi kotak tambahan.
class GateActionCard extends StatelessWidget {
  const GateActionCard({
    super.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  /// Tombol check-in.
  factory GateActionCard.checkIn({Key? key, required VoidCallback onTap}) {
    return GateActionCard(
      key: key,
      label: 'Check-in',
      subtitle: 'Scan KTM & plat kendaraan',
      icon: Icons.qr_code_scanner_rounded,
      color: AppColors.spPrimary,
      onTap: onTap,
    );
  }

  /// Tombol check-out.
  factory GateActionCard.checkOut({Key? key, required VoidCallback onTap}) {
    return GateActionCard(
      key: key,
      label: 'Check-out',
      subtitle: 'Verifikasi kendaraan keluar',
      icon: Icons.output_rounded,
      color: AppColors.spPrimary600,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Ink(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Judul bagian berisi teks biasa, bukan label kapital bertracking lebar.
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.spInk,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

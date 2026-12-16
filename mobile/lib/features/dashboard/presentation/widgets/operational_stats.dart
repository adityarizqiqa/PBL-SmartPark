import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/home_summary.dart';

/// Ringkasan beranda: satu angka utama (sedang parkir) dan dua angka harian.
///
/// Hanya data dari `GET /api/sessions/dashboard` yang ditampilkan. Kapasitas
/// lahan tidak diikutkan karena endpoint ini tidak mengirimnya.
class OperationalStats extends StatelessWidget {
  const OperationalStats({
    super.key,
    required this.summary,
    this.onOpenVehicles,
  });

  final HomeSummary summary;
  final VoidCallback? onOpenVehicles;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onOpenVehicles,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Ink(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.spSurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.spBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sedang Parkir',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.spInk3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${summary.parked}',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: AppColors.spPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onOpenVehicles != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.spInk3,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.spSurface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.spBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: _DayStat(
                  label: 'Check-In Hari Ini',
                  value: '${summary.checkedInToday}',
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.spBorder),
              Expanded(
                child: _DayStat(
                  label: 'Check-Out Hari Ini',
                  value: '${summary.checkedOutToday}',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayStat extends StatelessWidget {
  const _DayStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.spInk3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: AppColors.spInk,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Kaki halaman: penanda keamanan dan identitas institusi.
class LoginFooter extends StatelessWidget {
  const LoginFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: AppColors.spPrimary,
            ),
            Text(
              'Akses khusus petugas dan pengawas kampus',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.25,
                color: AppColors.spInk2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

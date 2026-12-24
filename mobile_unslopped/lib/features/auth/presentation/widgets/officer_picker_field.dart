import 'package:flutter/material.dart';

import '../../../../core/entities/officer.dart';
import '../../../../core/theme/app_colors.dart';

/// Pemilih nama petugas sebagai dropdown agar daftar panjang tidak
/// memanjangkan kartu masuk.
class OfficerPickerField extends StatelessWidget {
  const OfficerPickerField({
    super.key,
    required this.officers,
    required this.selected,
    required this.onSelected,
  });

  final List<Officer> officers;
  final Officer? selected;
  final ValueChanged<Officer> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Nama Petugas',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: AppColors.spInk,
              ),
            ),
            Text(
              'Wajib Diisi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.spPrimary600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<Officer>(
          isExpanded: true,
          initialValue: selected,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.spTint1,
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              size: 20,
              color: AppColors.spInk2,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.spInk3, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.spInk3, width: 1),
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
          hint: const Text(
            'Pilih nama petugas',
            style: TextStyle(fontSize: 14, color: AppColors.spInk3),
          ),
          items: [
            for (final officer in officers)
              DropdownMenuItem<Officer>(
                value: officer,
                child: _OfficerLabel(officer: officer),
              ),
          ],
          onChanged: (officer) {
            if (officer != null) onSelected(officer);
          },
          validator: (officer) {
            if (officer == null) {
              return 'Pilih nama petugas terlebih dahulu';
            }
            return null;
          },
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih nama Anda. Peran menentukan menu yang muncul setelah masuk.',
          style: TextStyle(fontSize: 14, color: AppColors.spInk3),
        ),
      ],
    );
  }
}

/// Nama petugas + lencana SPV; dipakai di tombol dan butir dropdown.
class _OfficerLabel extends StatelessWidget {
  const _OfficerLabel({required this.officer});

  final Officer officer;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            officer.name,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.spInk,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (officer.isSupervisor) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.spTint3,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'SPV',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.spPrimary600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

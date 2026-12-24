import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../core/widgets/app_modal_dialog.dart';

/// Nilai yang dikembalikan [AreaFormDialog].
class AreaFormValue {
  const AreaFormValue({
    required this.code,
    required this.name,
    required this.capacity,
  });

  final String code;
  final String name;
  final int capacity;
}

/// Formulir lahan yang dipakai bersama oleh "Tambah Lahan" dan "Ubah Lahan".
///
/// Bentuk, urutan isian, dan tombol sengaja sama di kedua mode; yang berbeda
/// hanya judul dan status kode lahan. Kode tidak bisa diubah saat mengubah
/// lahan karena backend tidak menyediakan penggantian kode.
class AreaFormDialog extends StatefulWidget {
  const AreaFormDialog({
    super.key,
    this.initialCode,
    this.initialName = '',
    this.initialCapacity = 0,
  });

  /// `null` berarti mode tambah.
  final String? initialCode;
  final String initialName;
  final int initialCapacity;

  @override
  State<AreaFormDialog> createState() => _AreaFormDialogState();
}

class _AreaFormDialogState extends State<AreaFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late var _code = widget.initialCode ?? '';
  late var _name = widget.initialName;
  late var _capacity = widget.initialCapacity > 0
      ? '${widget.initialCapacity}'
      : '';

  bool get _editing => widget.initialCode != null;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    Navigator.of(context).pop(
      AreaFormValue(
        code: Validators.normalizeCode(_code),
        name: _name.trim(),
        capacity: int.tryParse(_capacity.trim()) ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppModalDialog(
      icon: _editing
          ? Icons.edit_location_alt_outlined
          : Icons.add_location_alt_outlined,
      title: _editing ? 'Ubah Lahan' : 'Tambah Lahan',
      subtitle: _editing
          ? 'Perbarui nama atau kapasitas lahan.'
          : 'Daftarkan titik parkir baru beserta kapasitasnya.',
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ModalFieldLabel('Kode Lahan'),
            const SizedBox(height: 6),
            _buildCodeField(),
            const SizedBox(height: 14),
            const ModalFieldLabel('Nama Lahan'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('area-form-name'),
              initialValue: widget.initialName,
              autofocus: _editing,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onSaved: (value) => _name = value ?? '',
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Nama lahan wajib diisi.' : null,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'cth: Pos Parkir Utama',
                icon: Icons.location_on_outlined,
              ),
            ),
            const SizedBox(height: 14),
            const ModalFieldLabel('Kapasitas (slot)'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('area-form-capacity'),
              initialValue: _capacity,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSaved: (value) => _capacity = value ?? '',
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                final parsed = int.tryParse(text);
                if (parsed == null || parsed < 0) {
                  return 'Kapasitas harus angka 0 atau lebih.';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'cth: 150',
                icon: Icons.local_parking_rounded,
                suffixText: 'slot',
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kosongkan bila kapasitas belum diatur.',
              style: TextStyle(fontSize: 12, color: AppColors.spInk3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCodeField() {
    return TextFormField(
      key: const Key('area-form-code'),
      initialValue: widget.initialCode ?? '',
      autofocus: !_editing,
      readOnly: _editing,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.next,
      onSaved: (value) => _code = value ?? '',
      validator: (value) => Validators.normalizeCode(value).isEmpty
          ? 'Kode lahan wajib diisi.'
          : null,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: _editing ? AppColors.spInk3 : AppColors.spInk,
      ),
      decoration: modalFieldDecoration(
        hint: 'cth: POS-UTAMA',
        icon: Icons.tag_rounded,
        fillColor: _editing ? AppColors.spNeutralBg : AppColors.spTint1,
        helper: _editing ? 'Kode lahan tidak bisa diubah.' : null,
      ),
    );
  }
}

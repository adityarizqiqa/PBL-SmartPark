import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../core/widgets/app_modal_dialog.dart';

/// Nilai yang dikembalikan [OfficerFormDialog].
class OfficerFormValue {
  const OfficerFormValue({
    required this.name,
    required this.password,
    required this.role,
    this.employeeNo,
    this.phone,
  });

  final String name;
  final String password;

  /// `officer` atau `spv`.
  final String role;
  final String? employeeNo;
  final String? phone;
}

/// Formulir tambah petugas: bentuknya sama dengan modal lahan.
class OfficerFormDialog extends StatefulWidget {
  const OfficerFormDialog({super.key});

  @override
  State<OfficerFormDialog> createState() => _OfficerFormDialogState();
}

class _OfficerFormDialogState extends State<OfficerFormDialog> {
  static const _officerRole = 'Petugas Gerbang';
  static const _spvRole = 'Pengawas (SPV)';

  final _formKey = GlobalKey<FormState>();
  var _employeeNo = '';
  var _name = '';
  var _phone = '';
  var _password = '';
  var _role = _officerRole;
  var _obscure = true;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    Navigator.of(context).pop(
      OfficerFormValue(
        name: _name.trim(),
        password: _password,
        role: _role == _spvRole ? 'spv' : 'officer',
        employeeNo:
            _employeeNo.trim().isEmpty ? null : Validators.normalizeCode(_employeeNo),
        phone: _phone.trim().isEmpty ? null : _phone.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppModalDialog(
      icon: Icons.person_add_alt_1_outlined,
      title: 'Tambah Petugas',
      subtitle: 'Buat akun petugas gerbang atau pengawas.',
      onSubmit: _submit,
      submitLabel: 'Tambah Petugas',
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ModalFieldLabel('NIP / ID Petugas'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('officer-form-employee-no'),
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              onSaved: (value) => _employeeNo = value ?? '',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'cth: PK004 (opsional)',
                icon: Icons.badge_outlined,
              ),
            ),
            const SizedBox(height: 14),
            const ModalFieldLabel('Nama Lengkap'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('officer-form-name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onSaved: (value) => _name = value ?? '',
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Nama petugas wajib diisi.' : null,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'cth: Rina Kartika',
                icon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(height: 14),
            const ModalFieldLabel('Nomor HP'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('officer-form-phone'),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              onSaved: (value) => _phone = value ?? '',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'cth: 081200000004 (opsional)',
                icon: Icons.phone_iphone_rounded,
              ),
            ),
            const SizedBox(height: 14),
            const ModalFieldLabel('Peran'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: const Key('officer-form-role'),
              isExpanded: true,
              initialValue: _role,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AppColors.spInk2,
              ),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'Peran',
                icon: Icons.badge_outlined,
              ),
              items: const [
                DropdownMenuItem(value: _officerRole, child: Text(_officerRole)),
                DropdownMenuItem(value: _spvRole, child: Text(_spvRole)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _role = value);
              },
            ),
            const SizedBox(height: 14),
            const ModalFieldLabel('Password'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('officer-form-password'),
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onSaved: (value) => _password = value ?? '',
              validator: (value) {
                final text = value ?? '';
                if (text.isEmpty) return 'Password wajib diisi.';
                if (text.length < 6) return 'Password minimal 6 karakter.';
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.spInk,
              ),
              decoration: modalFieldDecoration(
                hint: 'Minimal 6 karakter',
                icon: Icons.lock_outline_rounded,
              ).copyWith(
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: AppColors.spInk2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'NIP harus unik bila diisi. Password dipakai petugas untuk masuk.',
              style: TextStyle(fontSize: 12, color: AppColors.spInk3),
            ),
          ],
        ),
      ),
    );
  }
}

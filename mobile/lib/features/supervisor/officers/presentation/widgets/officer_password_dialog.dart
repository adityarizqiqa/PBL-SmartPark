import 'package:flutter/material.dart';

import '../../../../../core/entities/officer.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/app_modal_dialog.dart';

/// Modal "Atur Password" untuk satu akun petugas.
///
/// Mengembalikan password baru lewat `Navigator.pop`, atau `null` bila batal.
class OfficerPasswordDialog extends StatefulWidget {
  const OfficerPasswordDialog({super.key, required this.officer});

  final Officer officer;

  @override
  State<OfficerPasswordDialog> createState() => _OfficerPasswordDialogState();
}

class _OfficerPasswordDialogState extends State<OfficerPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  var _password = '';
  var _obscure = true;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    Navigator.of(context).pop(_password);
  }

  @override
  Widget build(BuildContext context) {
    final officer = widget.officer;

    return AppModalDialog(
      icon: Icons.lock_reset_rounded,
      title: 'Atur Password',
      subtitle:
          '${officer.name} • ${officer.employeeNo ?? 'Tanpa NIP'}',
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ModalFieldLabel('Password Baru'),
            const SizedBox(height: 6),
            TextFormField(
              key: const Key('officer-password'),
              autofocus: true,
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
            Text(
              officer.hasPassword
                  ? 'Password lama akan diganti. Petugas perlu memakai password baru saat masuk berikutnya.'
                  : 'Akun ini belum punya password, jadi belum bisa dipakai masuk.',
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.spInk3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

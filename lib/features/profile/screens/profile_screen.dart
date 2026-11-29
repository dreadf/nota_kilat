import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/widgets/auth_widgets.dart';
import '../models/business_profile.dart';
import '../services/profile_service.dart';
import '../widgets/change_password_dialog.dart';

/// Profil Usaha: ubah identitas usaha (dipakai di Dashboard dan kop nota),
/// ubah password, dan logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaUsaha = TextEditingController();
  final _email = TextEditingController();
  final _noWa = TextEditingController();
  final _alamatUsaha = TextEditingController();
  final _service = const ProfileService();

  BusinessProfile? _profile;
  bool _saving = false;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    _profile = _service.current();
    _fill(_profile);
  }

  @override
  void dispose() {
    _namaUsaha.dispose();
    _email.dispose();
    _noWa.dispose();
    _alamatUsaha.dispose();
    super.dispose();
  }

  void _fill(BusinessProfile? profile) {
    _namaUsaha.text = profile?.namaUsaha ?? '';
    _email.text = profile?.email ?? '';
    _noWa.text = profile?.noWa ?? '';
    _alamatUsaha.text = profile?.alamatUsaha ?? '';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final updated = await _service.updateProfile(
        namaUsaha: _namaUsaha.text,
        noWa: _noWa.text,
        alamatUsaha: _alamatUsaha.text,
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _saving = false;
      });
      _fill(updated);
      _showMessage('Profil usaha disimpan.');
    } on ServiceException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(e.message);
    }
  }

  Future<void> _changePassword() async {
    final changed = await ChangePasswordDialog.show(context);
    if (changed && mounted) _showMessage('Password berhasil diubah.');
  }

  Future<void> _signOut() async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk membuka data usahamu.',
      confirmLabel: 'Keluar',
    );
    if (!confirmed || !mounted) return;

    setState(() => _signingOut = true);
    try {
      await _service.signOut();
      if (!mounted) return;
      // Hapus semua halaman sebelumnya agar tombol Back tidak kembali ke Dashboard.
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    } on ServiceException catch (e) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      _showMessage(e.message);
    }
  }

  void _goToLogin() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _signingOut;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Usaha')),
      body: _profile == null
          ? ErrorView(
              title: 'Belum masuk',
              message: 'Sesi login tidak ditemukan. Silakan masuk lagi.',
              retryLabel: 'Ke halaman Masuk',
              onRetry: _goToLogin,
            )
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileHeader(profile: _profile!),
                        const SizedBox(height: 24),
                        _SectionTitle('Informasi usaha'),
                        const SizedBox(height: 4),
                        const _SectionHint(
                          'Ditampilkan di Dashboard dan kop nota PDF.',
                        ),
                        const SizedBox(height: 16),
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                label: 'Nama usaha *',
                                controller: _namaUsaha,
                                hint: 'Nama tokomu',
                                enabled: !busy,
                                validator: (v) =>
                                    AppValidators.validateRequired(
                                      v,
                                      fieldName: 'Nama usaha',
                                    ),
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Email',
                                controller: _email,
                                enabled: false,
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Nomor WhatsApp (opsional)',
                                controller: _noWa,
                                hint: '08xxxxxxxxxx',
                                keyboardType: TextInputType.phone,
                                enabled: !busy,
                                validator: validateOptionalPhone,
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                label: 'Alamat usaha (opsional)',
                                controller: _alamatUsaha,
                                hint: 'Contoh: Jl. Melati No. 5, Surabaya',
                                keyboardType: TextInputType.streetAddress,
                                maxLines: 2,
                                textInputAction: TextInputAction.newline,
                                enabled: !busy,
                              ),
                              const SizedBox(height: 24),
                              PrimaryButton(
                                label: 'Simpan Perubahan',
                                loading: _saving,
                                onPressed: _signingOut ? null : _save,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        _SectionTitle('Akun'),
                        const SizedBox(height: 8),
                        _ActionTile(
                          icon: Icons.lock_outline,
                          label: 'Ubah password',
                          onTap: busy ? null : _changePassword,
                        ),
                        const SizedBox(height: 8),
                        _ActionTile(
                          icon: Icons.logout,
                          label: _signingOut ? 'Keluar...' : 'Keluar',
                          danger: true,
                          onTap: busy ? null : _signOut,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Inisial nama usaha + nama + email di bagian atas.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = profile.namaUsaha.isEmpty ? 'Usaha Saya' : profile.namaUsaha;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    );
  }
}

class _SectionHint extends StatelessWidget {
  const _SectionHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Baris tombol seperti "Ubah password" dan "Keluar".
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = danger ? colors.error : colors.onSurface;

    return Material(
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        enabled: onTap != null,
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w600, color: color),
        ),
        trailing: danger
            ? null
            : Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }
}

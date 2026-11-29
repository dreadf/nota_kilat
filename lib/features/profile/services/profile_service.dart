import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/service_exception.dart';
import '../../../core/services/supabase_client.dart';
import '../../auth/services/auth_service.dart';
import '../models/business_profile.dart';

/// Baca dan ubah profil usaha, ubah password, dan logout.
/// Semua lewat Supabase Auth (user metadata), tanpa tabel tambahan.
///
/// Fitur lain (misalnya kop nota PDF) cukup memanggil
/// `const ProfileService().current()`.
class ProfileService {
  const ProfileService();

  /// Profil akun yang sedang login, atau null jika belum login.
  BusinessProfile? current() {
    final user = supabase.auth.currentUser;
    return user == null ? null : BusinessProfile.fromUser(user);
  }

  /// Memancarkan profil terbaru setiap kali data akun berubah
  /// (login, logout, atau profil disimpan).
  Stream<BusinessProfile?> watch() {
    return supabase.auth.onAuthStateChange.map((_) => current());
  }

  /// Kolom opsional yang dikosongkan disimpan sebagai null agar terhapus.
  Future<BusinessProfile> updateProfile({
    required String namaUsaha,
    String? noWa,
    String? alamatUsaha,
  }) {
    return _run(() async {
      final res = await supabase.auth.updateUser(
        UserAttributes(
          data: {
            'nama_usaha': namaUsaha.trim(),
            'no_wa': _orNull(noWa),
            'alamat_usaha': _orNull(alamatUsaha),
          },
        ),
      );
      final user = res.user;
      if (user == null) {
        throw const ServiceException('Sesi login berakhir. Silakan masuk lagi.');
      }
      return BusinessProfile.fromUser(user);
    });
  }

  Future<void> changePassword(String newPassword) {
    return _run(() async {
      await supabase.auth.updateUser(UserAttributes(password: newPassword));
    });
  }

  Future<void> signOut() {
    return _run(() => supabase.auth.signOut());
  }

  static String? _orNull(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ServiceException {
      rethrow;
    } on AuthException catch (e) {
      throw ServiceException(translateAuthError(e));
    } catch (_) {
      throw const ServiceException(
        'Tidak dapat terhubung. Periksa koneksi internet.',
      );
    }
  }
}

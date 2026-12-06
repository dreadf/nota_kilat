import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/service_exception.dart';
import '../../../core/services/supabase_client.dart';

/// Hasil pendaftaran. [needsEmailConfirmation] true jika Supabase meminta
/// akun dikonfirmasi lewat email dulu (belum ada sesi aktif).
class SignUpResult {
  const SignUpResult({required this.needsEmailConfirmation});

  final bool needsEmailConfirmation;
}

/// Semua pemanggilan Supabase Auth untuk login dan daftar. Layar tidak boleh
/// memanggil Supabase langsung. Error dilempar sebagai [ServiceException]
/// dengan pesan Bahasa Indonesia yang siap ditampilkan.
class AuthService {
  const AuthService();

  /// True jika sudah ada sesi login yang tersimpan di perangkat.
  bool get hasSession => supabase.auth.currentSession != null;

  Future<void> signIn({required String email, required String password}) {
    return _run(() async {
      await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  /// Nama usaha, nomor WhatsApp, dan alamat usaha disimpan di user metadata
  /// sebagai identitas usaha (dipakai Dashboard, Profil, dan kop nota PDF).
  Future<SignUpResult> signUp({
    required String namaUsaha,
    required String email,
    required String password,
    String? noWa,
    String? alamatUsaha,
  }) {
    return _run(() async {
      final res = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nama_usaha': namaUsaha.trim(),
          if (noWa != null && noWa.trim().isNotEmpty) 'no_wa': noWa.trim(),
          if (alamatUsaha != null && alamatUsaha.trim().isNotEmpty)
            'alamat_usaha': alamatUsaha.trim(),
        },
      );
      // Jika "Confirm email" aktif, Supabase tidak melempar error untuk email
      // yang sudah terdaftar. Ia mengembalikan user tiruan tanpa identitas.
      final identities = res.user?.identities;
      if (identities != null && identities.isEmpty) {
        throw const ServiceException('Email sudah terdaftar. Silakan masuk.');
      }
      return SignUpResult(needsEmailConfirmation: res.session == null);
    });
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

/// Mengubah error Supabase Auth menjadi pesan Bahasa Indonesia.
/// Dipakai juga oleh fitur profile (ubah password).
String translateAuthError(AuthException e) {
  final code = e.code ?? '';
  final msg = e.message.toLowerCase();
  if (code == 'invalid_credentials' || msg.contains('invalid login')) {
    return 'Email atau password salah.';
  }
  if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
    return 'Email belum dikonfirmasi. Cek kotak masuk email Anda.';
  }
  if (code == 'user_already_exists' || msg.contains('already registered')) {
    return 'Email sudah terdaftar. Silakan masuk.';
  }
  if (code == 'weak_password') {
    return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
  }
  if (code == 'same_password') {
    return 'Password baru harus berbeda dari password lama.';
  }
  if (code == 'over_email_send_rate_limit' || msg.contains('rate limit')) {
    return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
  }
  if (code == 'session_not_found' || code == 'session_expired') {
    return 'Sesi login berakhir. Silakan masuk lagi.';
  }
  return 'Terjadi kesalahan: ${e.message}';
}

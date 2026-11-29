import 'package:supabase_flutter/supabase_flutter.dart';

/// Identitas usaha milik akun yang login.
///
/// Tidak punya tabel sendiri: datanya disimpan di user metadata Supabase Auth
/// dengan key `nama_usaha`, `no_wa`, dan `alamat_usaha`.
class BusinessProfile {
  const BusinessProfile({
    required this.namaUsaha,
    required this.email,
    this.noWa,
    this.alamatUsaha,
  });

  factory BusinessProfile.fromUser(User user) {
    final data = user.userMetadata ?? const {};
    return BusinessProfile(
      namaUsaha: _text(data['nama_usaha']) ?? '',
      email: user.email ?? '',
      noWa: _text(data['no_wa']),
      alamatUsaha: _text(data['alamat_usaha']),
    );
  }

  final String namaUsaha;
  final String email;
  final String? noWa;
  final String? alamatUsaha;

  static String? _text(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}

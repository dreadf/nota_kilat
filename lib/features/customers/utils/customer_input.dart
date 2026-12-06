import '../../../core/utils/validators.dart';

/// Normalisasi input khusus pelanggan; tidak mengubah aturan auth/profil.
class CustomerInput {
  CustomerInput._();

  static String normalizeName(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String nameKey(String value) => normalizeName(value).toLowerCase();

  /// Nomor Indonesia disimpan tanpa tanda +, dengan awalan 62.
  /// Hanya pemisah tampilan yang dihapus; huruf tetap ditolak validator.
  static String normalizeWhatsApp(String value) {
    final number = value.trim().replaceAll(RegExp(r'[\s()\-]'), '');
    if (number.startsWith('+62')) return number.substring(1);
    if (number.startsWith('08')) return number.replaceFirst('0', '62');
    return number;
  }

  /// Memeriksa format, bukan memastikan nomor terdaftar di WhatsApp.
  static String? validateWhatsApp(String? value) {
    final required = AppValidators.validateRequired(
      value,
      fieldName: 'Nomor WhatsApp',
    );
    if (required != null) return required;
    final number = normalizeWhatsApp(value!);
    if (!RegExp(r'^628[1-9][0-9]{7,10}$').hasMatch(number)) {
      return 'Nomor WhatsApp tidak valid';
    }
    return null;
  }
}

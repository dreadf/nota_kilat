import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/services/service_exception.dart';
import '../../../core/services/supabase_client.dart';
import '../models/customer.dart';

/// Semua akses data pelanggan. Melempar [ServiceException] kalau gagal;
/// pesannya siap ditampilkan ke pengguna.
class CustomerService {
  const CustomerService();

  static const notFoundMessage =
      'Pelanggan tidak ditemukan. Mungkin sudah dihapus.';

  /// Mengambil seluruh data pelanggan, urut nama.
  Future<List<Customer>> getCustomers() {
    return runSupabase(() async {
      final rows = await supabase.from('customers').select().order('nama');
      return rows.map(Customer.fromMap).toList();
    });
  }

  /// Menambahkan pelanggan baru.
  Future<Customer> createCustomer({
    required String nama,
    required String noWa,
    String? alamat,
  }) {
    return runSupabase(() async {
      final row = await supabase
          .from('customers')
          .insert({
            'nama': nama.trim(),
            'no_wa': noWa.trim(),
            'alamat': _normalizeAlamat(alamat),
          })
          .select()
          .single();
      return Customer.fromMap(row);
    });
  }

  /// Memperbarui data pelanggan.
  Future<Customer> updateCustomer({
    required String id,
    required String nama,
    required String noWa,
    String? alamat,
  }) {
    return runSupabase(() async {
      final row = await supabase
          .from('customers')
          .update({
            'nama': nama.trim(),
            'no_wa': noWa.trim(),
            'alamat': _normalizeAlamat(alamat),
          })
          .eq('id', id)
          .select()
          .maybeSingle();
      // Tidak ada baris yang cocok. Dengan single(), pesannya teknis:
      // "Cannot coerce the result to a single JSON object".
      if (row == null) throw const ServiceException(notFoundMessage);
      return Customer.fromMap(row);
    });
  }

  /// Menghapus pelanggan. Database menolak kalau pelanggan masih punya
  /// transaksi (`on delete restrict`), supaya nota tetap punya pemiliknya.
  Future<void> deleteCustomer(String id) {
    return runSupabase(() async {
      try {
        await supabase.from('customers').delete().eq('id', id);
      } on PostgrestException catch (e) {
        // 23503 = pelanggaran foreign key.
        if (e.code != '23503') rethrow;
        throw const ServiceException(
          'Pelanggan tidak dapat dihapus karena memiliki transaksi.',
        );
      }
    });
  }

  String? _normalizeAlamat(String? alamat) {
    final value = alamat?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}

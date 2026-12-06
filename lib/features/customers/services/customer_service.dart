import '../../../core/services/service_exception.dart';
import '../../../core/services/supabase_client.dart';
import '../models/customer.dart';

/// Semua akses data pelanggan. Melempar [ServiceException] kalau gagal;
/// pesannya siap ditampilkan ke pengguna.
class CustomerService {
  const CustomerService();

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
          .single();
      return Customer.fromMap(row);
    });
  }

  String? _normalizeAlamat(String? alamat) {
    final value = alamat?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}

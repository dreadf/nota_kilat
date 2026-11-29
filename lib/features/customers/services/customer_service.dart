import '../../../core/services/service_exception.dart';

import '../../../core/services/supabase_client.dart';
import '../models/customer.dart';

class CustomerService {
  const CustomerService();

  Future<List<Customer>> getCustomers() {
    return runSupabase(() async {
      final rows = await supabase.from('customers').select().order('nama');

      return rows.map((row) => Customer.fromMap(row)).toList();
    });
  }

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

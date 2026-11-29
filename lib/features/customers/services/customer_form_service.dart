import '../../../core/services/supabase_client.dart';
import '../models/customer.dart';

class CustomerFormService {
  const CustomerFormService();

  Future<Customer> createCustomer({
    required String nama,
    required String noWa,
    String? alamat,
  }) async {
    final row = await supabase
        .from('customers')
        .insert({
          'nama': nama.trim(),
          'no_wa': noWa.trim(),
          'alamat': alamat?.trim().isEmpty == true ? null : alamat?.trim(),
        })
        .select()
        .single();

    return Customer.fromMap(row);
  }

  Future<Customer> updateCustomer({
    required String id,
    required String nama,
    required String noWa,
    String? alamat,
  }) async {
    final row = await supabase
        .from('customers')
        .update({
          'nama': nama.trim(),
          'no_wa': noWa.trim(),
          'alamat': alamat?.trim().isEmpty == true ? null : alamat?.trim(),
        })
        .eq('id', id)
        .select()
        .single();

    return Customer.fromMap(row);
  }
}

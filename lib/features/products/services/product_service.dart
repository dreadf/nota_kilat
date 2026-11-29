import '../../../core/services/service_exception.dart';
import '../../../core/services/supabase_client.dart';
import '../models/product.dart';

/// Semua akses data produk. Layar hanya memanggil fungsi di sini,
/// tidak boleh memanggil Supabase langsung.
///
/// Semua fungsi melempar [ServiceException] kalau gagal; pesannya siap
/// ditampilkan ke pengguna. `user_id` diisi otomatis oleh database.
class ProductService {
  const ProductService();

  /// Semua produk milik pengguna, urut nama.
  Future<List<Product>> getProducts() {
    return runSupabase(() async {
      final rows = await supabase.from('products').select().order('nama');
      return rows.map(Product.fromMap).toList();
    });
  }

  /// Satu produk dengan data terbaru (misalnya stok setelah transaksi).
  Future<Product> getProduct(String id) {
    return runSupabase(() async {
      final row = await supabase
          .from('products')
          .select()
          .eq('id', id)
          .single();
      return Product.fromMap(row);
    });
  }

  Future<Product> createProduct({
    required String nama,
    required int harga,
    required int stok,
  }) {
    return runSupabase(() async {
      final row = await supabase
          .from('products')
          .insert({'nama': nama.trim(), 'harga': harga, 'stok': stok})
          .select()
          .single();
      return Product.fromMap(row);
    });
  }

  /// Mengubah nama, harga, dan stok. Harga baru hanya berlaku untuk transaksi
  /// berikutnya; nota lama menyimpan salinan harganya sendiri.
  Future<Product> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int stok,
  }) {
    return runSupabase(() async {
      final row = await supabase
          .from('products')
          .update({'nama': nama.trim(), 'harga': harga, 'stok': stok})
          .eq('id', id)
          .select()
          .single();
      return Product.fromMap(row);
    });
  }

  /// Menambah [jumlah] ke stok yang ada dan mengembalikan produk terbaru.
  Future<Product> addStock(String id, int jumlah) {
    return runSupabase(() async {
      if (jumlah <= 0) {
        throw const ServiceException('Jumlah stok masuk harus lebih dari 0');
      }
      final current = await supabase
          .from('products')
          .select('stok')
          .eq('id', id)
          .single();
      final stokBaru = (current['stok'] as num).toInt() + jumlah;
      final row = await supabase
          .from('products')
          .update({'stok': stokBaru})
          .eq('id', id)
          .select()
          .single();
      return Product.fromMap(row);
    });
  }

  /// Menghapus produk. Riwayat penjualan tetap ada karena baris nota
  /// menyimpan nama dan harga sendiri (`product_id` menjadi kosong).
  Future<void> deleteProduct(String id) {
    return runSupabase(() async {
      await supabase.from('products').delete().eq('id', id);
    });
  }
}

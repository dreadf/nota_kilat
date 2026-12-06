/// Dipakai kolom cari pelanggan dan produk di layar Buat Transaksi.
///
/// Cocok kalau [text] atau salah satu katanya diawali [query], tanpa
/// membedakan huruf besar dan kecil. Query kosong cocok dengan semuanya.
/// Contoh: "al" cocok dengan "Alexis" dan "Maya Alma", tidak dengan "Bella".
bool matchesSearch(String text, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final t = text.toLowerCase();
  if (t.startsWith(q)) return true;
  return t.split(RegExp(r'\s+')).any((word) => word.startsWith(q));
}

/// Hasil yang seluruh namanya diawali [query] ditaruh paling atas.
int compareBySearch(String a, String b, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return 0;
  final aStarts = a.toLowerCase().startsWith(q);
  final bStarts = b.toLowerCase().startsWith(q);
  if (aStarts == bStarts) return 0;
  return aStarts ? -1 : 1;
}

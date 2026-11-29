import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Satu-satunya pintu ke Supabase. Semua `services/` memakai [supabase],
/// layar tidak boleh memanggilnya langsung.
///
/// Contoh di sebuah service:
/// ```dart
/// final rows = await supabase.from('products').select().order('nama');
/// ```
SupabaseClient get supabase => Supabase.instance.client;

/// Menjalankan operasi Supabase dengan pola penanganan error yang konsisten.
Future<T> runSupabase<T>(Future<T> Function() operation) async {
  try {
    return await operation();
  } on Exception catch (error, stackTrace) {
    Error.throwWithStackTrace(SupabaseOperationException(error), stackTrace);
  }
}

/// Error yang diteruskan dari operasi Supabase.
class SupabaseOperationException implements Exception {
  const SupabaseOperationException(this.cause);

  final Object cause;

  @override
  String toString() => 'Supabase operation failed: $cause';
}

/// Dipanggil sekali dari `main()` sebelum `runApp`.
Future<void> initSupabase() {
  return Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
}

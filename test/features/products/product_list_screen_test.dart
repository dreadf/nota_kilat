import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/features/products/models/product.dart';
import 'package:nota_kilat/features/products/screens/product_list_screen.dart';
import 'package:nota_kilat/features/products/services/product_service.dart';

class _Products extends ProductService {
  String nama = 'Nama Lama';

  @override
  Future<List<Product>> getProducts() async => [
    Product(id: 'p-1', nama: nama, harga: 1000, stok: 5),
  ];
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('daftar langsung dimuat ulang setelah produk diubah', (
    tester,
  ) async {
    final products = _Products();
    await tester.pumpWidget(
      MaterialApp(
        home: ProductListScreen(service: products),
        // Pengganti layar detail: mengubah data, lalu kembali.
        onGenerateRoute: (settings) {
          expect(settings.name, AppRoutes.productDetail);
          return MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () {
                products.nama = 'Nama Baru';
                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nama Lama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama Baru'), findsOneWidget);
  });
}

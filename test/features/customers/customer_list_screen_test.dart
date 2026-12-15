import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/features/customers/models/customer.dart';
import 'package:nota_kilat/features/customers/screens/customer_list_screen.dart';
import 'package:nota_kilat/features/customers/services/customer_service.dart';

class _Customers extends CustomerService {
  String nama = 'Nama Lama';

  @override
  Future<List<Customer>> getCustomers() async => [
    Customer(id: 'c-1', nama: nama, noWa: '6281234567890'),
  ];
}

void main() {
  testWidgets('daftar langsung dimuat ulang setelah pelanggan diubah', (
    tester,
  ) async {
    final customers = _Customers();
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerListScreen(service: customers),
        // Pengganti layar detail: mengubah data, lalu kembali dengan `true`.
        onGenerateRoute: (settings) {
          expect(settings.name, AppRoutes.customerDetail);
          return MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () {
                customers.nama = 'Nama Baru';
                Navigator.pop(context, true);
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

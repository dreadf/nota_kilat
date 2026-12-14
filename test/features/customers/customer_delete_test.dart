import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/features/customers/models/customer.dart';
import 'package:nota_kilat/features/customers/screens/customer_detail_screen.dart';
import 'package:nota_kilat/features/customers/services/customer_service.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';

const _customer = Customer(id: 'c-1', nama: 'Nadia', noWa: '6281234567890');

class _Transactions extends TransactionService {
  _Transactions(this.load);
  final Future<List<Transaction>> Function() load;

  @override
  Future<List<Transaction>> getByCustomer(String customerId) => load();
}

class _Customers extends CustomerService {
  final deleted = <String>[];
  Future<void> Function()? write;

  @override
  Future<void> deleteCustomer(String id) async {
    deleted.add(id);
    await write?.call();
  }
}

final _button = find.widgetWithText(OutlinedButton, 'Hapus Pelanggan');

/// Membuka layar detail dari halaman awal, lalu mengembalikan hasil pop.
Future<List<Object?>> _open(
  WidgetTester tester,
  _Customers customers, {
  Future<List<Transaction>> Function()? load,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final results = <Object?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: const MaterialTheme(TextTheme()).light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              results.add(
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerDetailScreen(
                      customer: _customer,
                      customerService: customers,
                      transactionService: _Transactions(
                        load ?? () async => <Transaction>[],
                      ),
                    ),
                  ),
                ),
              );
            },
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return results;
}

Future<void> _confirm(WidgetTester tester, String label) async {
  await tester.ensureVisible(_button);
  await tester.tap(_button);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('batal tidak menghapus', (tester) async {
    final customers = _Customers();
    await _open(tester, customers);
    await _confirm(tester, 'Batal');
    await tester.pumpAndSettle();

    expect(customers.deleted, isEmpty);
    expect(find.byType(CustomerDetailScreen), findsOneWidget);
  });

  testWidgets('hapus mengembalikan true ke daftar', (tester) async {
    final customers = _Customers();
    final results = await _open(tester, customers);
    await _confirm(tester, 'Hapus');
    await tester.pumpAndSettle();

    expect(customers.deleted, ['c-1']);
    expect(results, [true]);
    expect(find.text('Pelanggan dihapus'), findsOneWidget);
  });

  testWidgets('gagal hapus tetap di detail dan menampilkan pesan', (
    tester,
  ) async {
    final customers = _Customers()
      ..write = () async => throw const ServiceException('Ditolak database');
    final results = await _open(tester, customers);
    await _confirm(tester, 'Hapus');
    await tester.pumpAndSettle();

    expect(results, isEmpty);
    expect(find.text('Ditolak database'), findsOneWidget);
    expect(_button, findsOneWidget);
  });

  testWidgets('tidak bisa keluar selagi menghapus', (tester) async {
    final gate = Completer<void>();
    final customers = _Customers()..write = () => gate.future;
    final results = await _open(tester, customers);
    await _confirm(tester, 'Hapus');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CustomerDetailScreen), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(results, [true]);
  });

  testWidgets('tombol tidak muncul kalau ada transaksi', (tester) async {
    await _open(
      tester,
      _Customers(),
      load: () async => [
        Transaction(
          id: 't-1',
          customerId: 'c-1',
          nomor: 'TRX-202612-0001',
          tanggal: DateTime(2026, 12, 1),
          diskon: 0,
          total: 1000,
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(_button, findsNothing);
    expect(
      find.text('Pelanggan tidak dapat dihapus karena memiliki transaksi.'),
      findsOneWidget,
    );
  });

  testWidgets('tombol tidak muncul selagi memuat atau gagal', (tester) async {
    final gate = Completer<List<Transaction>>();
    await _open(tester, _Customers(), load: () => gate.future);
    expect(_button, findsNothing);

    gate.completeError(const ServiceException('Gagal'));
    await tester.pumpAndSettle();
    expect(_button, findsNothing);
  });
}

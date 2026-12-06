import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/core/utils/discount_calculator.dart';
import 'package:nota_kilat/core/widgets/money_text_field.dart';
import 'package:nota_kilat/features/customers/models/customer.dart';
import 'package:nota_kilat/features/customers/services/customer_service.dart';
import 'package:nota_kilat/features/products/models/product.dart';
import 'package:nota_kilat/features/products/services/product_service.dart';
import 'package:nota_kilat/features/transactions/models/transaction_item.dart';
import 'package:nota_kilat/features/transactions/screens/create_transaction_screen.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';

class _Customers extends CustomerService {
  @override
  Future<List<Customer>> getCustomers() async => [
    const Customer(id: 'customer-1', nama: 'Nadia', noWa: '081234567890'),
  ];
}

class _Products extends ProductService {
  @override
  Future<List<Product>> getProducts() async => [
    const Product(id: 'product-1', nama: 'Kemeja', harga: 100000, stok: 5),
  ];
}

class _Transactions extends TransactionService {
  Future<String> Function() save = () async => 'transaction-1';
  int calls = 0;
  String? customer;
  List<NewTransactionItem>? selectedItems;
  int? discount;
  int? downPayment;
  String? note;

  @override
  Future<String> createTransaction({
    required String customerId,
    required List<NewTransactionItem> items,
    DateTime? tanggal,
    DateTime? dueDate,
    int diskon = 0,
    int dp = 0,
    String? catatan,
  }) {
    calls++;
    customer = customerId;
    selectedItems = items;
    discount = diskon;
    downPayment = dp;
    note = catatan;
    return save();
  }
}

Finder _amount(String label) => find.descendant(
  of: find.widgetWithText(MoneyTextField, label),
  matching: find.byType(TextFormField),
);

Finder get _saveButton => find.widgetWithText(FilledButton, 'Simpan Transaksi');

Future<void> _open(
  WidgetTester tester,
  _Transactions service, {
  Size size = const Size(430, 1600),
  ValueChanged<bool?>? onReturn,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => CreateTransactionScreen(
                    customerService: _Customers(),
                    productService: _Products(),
                    transactionService: service,
                  ),
                ),
              );
              onReturn?.call(result);
            },
            child: const Text('Buka form'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka form'));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nadia · 081234567890').last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byIcon(Icons.add_circle_outline));
  await tester.tap(find.byIcon(Icons.add_circle_outline));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String label, String value) async {
  await tester.ensureVisible(_amount(label));
  await tester.enterText(_amount(label), value);
  await tester.pumpAndSettle();
}

void _expectSummary(WidgetTester tester, String label, String value) {
  final row = find
      .ancestor(of: find.text(label), matching: find.byType(Row))
      .last;
  expect(find.descendant(of: row, matching: find.text(value)), findsOneWidget);
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('excess discount warns immediately and cannot be submitted', (
    tester,
  ) async {
    final service = _Transactions();
    await _open(tester, service);
    final submit = tester.widget<FilledButton>(_saveButton).onPressed!;

    await _enter(tester, 'Nilai Diskon', '150000');
    expect(tester.takeException(), isNull);
    expect(find.text('Diskon tidak boleh melebihi subtotal'), findsOneWidget);
    _expectSummary(tester, 'Total', '—');
    _expectSummary(tester, 'Sisa Pembayaran', '—');
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNull);
    // A callback captured before the input became invalid must also be guarded.
    submit();
    await tester.pumpAndSettle();
    expect(service.calls, 0);

    await _enter(tester, 'Nilai Diskon', '20000');
    expect(
      find.descendant(
        of: find.byType(Form),
        matching: find.text('Diskon tidak boleh melebihi subtotal'),
      ),
      findsNothing,
    );
    _expectSummary(tester, 'Total', 'Rp 80.000');
    _expectSummary(tester, 'Sisa Pembayaran', 'Rp 80.000');
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
  });

  testWidgets(
    'percent discount validates 101 and accepts 100 without crashing',
    (tester) async {
      final service = _Transactions();
      await _open(tester, service);
      await tester.tap(find.byType(DropdownButtonFormField<DiscountType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Persen').last);
      await tester.pumpAndSettle();
      await _enter(tester, 'Nilai Diskon', '101');
      expect(find.text('Diskon persen maksimal 100'), findsOneWidget);
      expect(tester.widget<FilledButton>(_saveButton).onPressed, isNull);
      await _enter(tester, 'Nilai Diskon', '100');
      _expectSummary(tester, 'Total', 'Rp 0');
      _expectSummary(tester, 'Sisa Pembayaran', 'Rp 0');
      expect(tester.takeException(), isNull);
      expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
      await tester.tap(_saveButton);
      await tester.pumpAndSettle();
      expect(service.calls, 1);
      expect(service.discount, 100000);
      expect(service.downPayment, 0);
    },
  );

  testWidgets(
    'reducing quantity revalidates discount against the new subtotal',
    (tester) async {
      final service = _Transactions();
      await _open(tester, service);
      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pumpAndSettle();
      await _enter(tester, 'Nilai Diskon', '150000');
      _expectSummary(tester, 'Total', 'Rp 50.000');
      await tester.tap(find.byIcon(Icons.remove_circle_outline));
      await tester.pumpAndSettle();
      expect(find.text('Diskon tidak boleh melebihi subtotal'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(tester.widget<FilledButton>(_saveButton).onPressed, isNull);
      expect(service.calls, 0);
    },
  );

  testWidgets('DP updates remaining and revalidates when discount changes', (
    tester,
  ) async {
    await _open(tester, _Transactions());
    await _enter(tester, 'Uang Muka (DP)', '50000');
    _expectSummary(tester, 'Sisa Pembayaran', 'Rp 50.000');
    await _enter(tester, 'Nilai Diskon', '60000');
    expect(
      find.text('DP tidak boleh melebihi total transaksi'),
      findsOneWidget,
    );
    _expectSummary(tester, 'Total', 'Rp 40.000');
    _expectSummary(tester, 'Sisa Pembayaran', '—');
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNull);
    await _enter(tester, 'Uang Muka (DP)', '40000');
    expect(find.text('DP tidak boleh melebihi total transaksi'), findsNothing);
    _expectSummary(tester, 'Sisa Pembayaran', 'Rp 0');
    await _enter(tester, 'Uang Muka (DP)', '');
    _expectSummary(tester, 'Sisa Pembayaran', 'Rp 40.000');
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
  });

  testWidgets('clearing discount restores the full total immediately', (
    tester,
  ) async {
    await _open(tester, _Transactions());
    await _enter(tester, 'Nilai Diskon', '20000');
    await _enter(tester, 'Nilai Diskon', '');
    _expectSummary(tester, 'Total', 'Rp 100.000');
    _expectSummary(tester, 'Sisa Pembayaran', 'Rp 100.000');
  });

  testWidgets('pending save freezes inputs and ignores repeated submits', (
    tester,
  ) async {
    final pending = Completer<String>();
    final service = _Transactions()..save = () => pending.future;
    bool? result;
    await _open(tester, service, onReturn: (value) => result = value);
    await _enter(tester, 'Nilai Diskon', '20000');
    await _enter(tester, 'Uang Muka (DP)', '30000');
    final submit = tester.widget<FilledButton>(_saveButton).onPressed!;
    submit();
    submit();
    await tester.pump();
    expect(service.calls, 1);
    expect(service.customer, 'customer-1');
    expect(service.selectedItems!.single.productId, 'product-1');
    expect(service.selectedItems!.single.qty, 1);
    expect(service.discount, 20000);
    expect(service.downPayment, 30000);
    expect(
      tester.widget<TextFormField>(_amount('Nilai Diskon')).enabled,
      isFalse,
    );
    expect(
      tester.widget<TextFormField>(_amount('Uang Muka (DP)')).enabled,
      isFalse,
    );
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.add_circle_outline),
          )
          .onPressed,
      isNull,
    );
    pending.complete('transaction-1');
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('failed save preserves inputs and allows a retry', (
    tester,
  ) async {
    final service = _Transactions()
      ..save = () async => throw const ServiceException('Gagal menyimpan');
    await _open(tester, service);
    await _enter(tester, 'Nilai Diskon', '20000');
    await _enter(tester, 'Uang Muka (DP)', '30000');
    final note = find.widgetWithText(
      TextFormField,
      'Tambahkan catatan transaksi',
    );
    await tester.enterText(note, 'Catatan tetap ada');
    await tester.tap(_saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Gagal menyimpan'), findsOneWidget);
    expect(find.text('20.000'), findsOneWidget);
    expect(find.text('30.000'), findsOneWidget);
    expect(find.text('Catatan tetap ada'), findsOneWidget);
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
    service.save = () async => 'transaction-1';
    await tester.tap(_saveButton);
    await tester.pumpAndSettle();
    expect(service.calls, 2);
    expect(service.note, 'Catatan tetap ada');
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('warning and submit remain accessible on a small screen', (
    tester,
  ) async {
    await _open(tester, _Transactions(), size: const Size(320, 568));
    await _enter(tester, 'Nilai Diskon', '150000');
    expect(find.text('Diskon tidak boleh melebihi subtotal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await _enter(tester, 'Nilai Diskon', '100000');
    await tester.scrollUntilVisible(
      _saveButton,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.widget<FilledButton>(_saveButton).onPressed, isNotNull);
    await tester.tap(_saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Buka form'), findsOneWidget);
  });
}

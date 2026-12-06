import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/features/customers/models/customer.dart';
import 'package:nota_kilat/features/customers/screens/customer_detail_screen.dart';
import 'package:nota_kilat/features/customers/services/customer_service.dart';
import 'package:nota_kilat/features/products/models/product.dart';
import 'package:nota_kilat/features/products/screens/product_detail_screen.dart';
import 'package:nota_kilat/features/products/services/product_service.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/models/transaction_item.dart';
import 'package:nota_kilat/features/transactions/screens/create_transaction_screen.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';

const _customer = Customer(id: 'c-2', nama: 'Nadia', noWa: '081234567890');
const _other = Customer(id: 'c-1', nama: 'Alex', noWa: '081234567891');
const _product = Product(id: 'p-1', nama: 'Kemeja', harga: 100000, stok: 5);

class _Customers extends CustomerService {
  _Customers(this.rows);
  final List<Customer> rows;
  @override
  Future<List<Customer>> getCustomers() async => rows;
}

class _Products extends ProductService {
  int calls = 0;
  Product current = _product;
  @override
  Future<Product> getProduct(String id) async {
    expect(id, _product.id);
    calls++;
    return current;
  }

  @override
  Future<List<Product>> getProducts() async => [_product];
}

class _Transactions extends TransactionService {
  int customerCalls = 0;
  int productCalls = 0;
  String? savedCustomerId;
  List<Transaction> rows = [
    Transaction(
      id: 'trx-real-42',
      customerId: _customer.id,
      nomor: 'INV-42',
      customerNama: _customer.nama,
      tanggal: DateTime(2026, 12, 6),
      diskon: 0,
      total: 100000,
    ),
  ];
  @override
  Future<List<Transaction>> getByCustomer(String customerId) async {
    expect(customerId, _customer.id);
    customerCalls++;
    return [];
  }

  @override
  Future<List<Transaction>> getByProduct(
    String productId, {
    int limit = 10,
  }) async {
    expect(productId, _product.id);
    productCalls++;
    return rows;
  }

  @override
  Future<String> createTransaction({
    required String customerId,
    required List<NewTransactionItem> items,
    DateTime? tanggal,
    DateTime? dueDate,
    int diskon = 0,
    int dp = 0,
    String? catatan,
  }) async {
    savedCustomerId = customerId;
    return 'new-transaction';
  }
}

Future<void> _open(
  WidgetTester tester,
  Widget home, {
  Map<String, WidgetBuilder> routes = const {},
}) async {
  tester.view.physicalSize = const Size(720, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
      home: home,
      routes: routes,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('product passes the real transaction ID and reloads on return', (
    tester,
  ) async {
    final products = _Products();
    final transactions = _Transactions();
    Object? argument;
    await _open(
      tester,
      ProductDetailScreen(
        product: _product,
        service: products,
        transactionService: transactions,
      ),
      routes: {
        AppRoutes.transactionDetail: (context) {
          argument = ModalRoute.of(context)!.settings.arguments;
          return Scaffold(appBar: AppBar(), body: Text('Detail $argument'));
        },
      },
    );
    await tester.tap(find.text('Nadia'));
    await tester.pumpAndSettle();
    expect(argument, 'trx-real-42');
    expect(find.text('Detail trx-real-42'), findsOneWidget);
    transactions.rows = [];
    products.current = const Product(
      id: 'p-1',
      nama: 'Kemeja',
      harga: 100000,
      stok: 6,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(products.calls, 2);
    expect(transactions.productCalls, 2);
    expect(find.text('6 pcs'), findsOneWidget);
    expect(find.text('Belum ada transaksi untuk produk ini.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final available in [true, false]) {
    testWidgets(
      'customer entry prefills only an available customer ($available)',
      (tester) async {
        final transactions = _Transactions();
        final customers = _Customers(
          available ? [_other, _customer] : [_other],
        );
        Object? argument;
        await _open(
          tester,
          CustomerDetailScreen(
            customer: _customer,
            transactionService: transactions,
          ),
          routes: {
            AppRoutes.createTransaction: (context) {
              argument = ModalRoute.of(context)!.settings.arguments;
              return CreateTransactionScreen(
                customerService: customers,
                productService: _Products(),
                transactionService: transactions,
              );
            },
          },
        );
        expect(find.text('+ Transaksi'), findsNothing);
        final add = find.widgetWithText(ElevatedButton, 'Transaksi');
        expect(
          find.descendant(of: add, matching: find.byIcon(Icons.add)),
          findsOneWidget,
        );
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(argument, same(_customer));
        final picker = find.byType(DropdownButtonFormField<String>);
        String? selected() =>
            tester.state<FormFieldState<String>>(picker).value;
        expect(selected(), available ? _customer.id : null);
        if (!available) {
          await tester.tap(
            find.widgetWithText(FilledButton, 'Simpan Transaksi'),
          );
          await tester.pumpAndSettle();
          expect(find.text('Pilih pelanggan terlebih dahulu'), findsWidgets);
          expect(transactions.savedCustomerId, isNull);
        }
        // A deliberate change must survive later form rebuilds.
        await tester.tap(picker);
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Alex').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_circle_outline));
        await tester.pumpAndSettle();
        expect(selected(), _other.id);
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Transaksi'));
        await tester.pumpAndSettle();
        expect(transactions.savedCustomerId, _other.id);
        expect(transactions.customerCalls, 2);
        expect(find.byType(CustomerDetailScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

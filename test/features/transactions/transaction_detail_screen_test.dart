import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/app.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/features/profile/models/business_profile.dart';
import 'package:nota_kilat/features/profile/services/profile_service.dart';
import 'package:nota_kilat/features/transactions/models/payment.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/models/transaction_item.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_detail_screen.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_list_screen.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';

class _Service extends TransactionService {
  _Service(this.load);
  final Future<Transaction> Function() load;
  final ids = <String>[];

  @override
  Future<Transaction> getTransaction(String id) {
    ids.add(id);
    return load();
  }

  @override
  Future<List<Transaction>> getTransactions() async => [await load()];
}

class _ProfileService extends ProfileService {
  @override
  BusinessProfile current() => const BusinessProfile(
    namaUsaha: 'Toko Laras',
    email: 'toko@example.com',
    noWa: '081234567890',
    alamatUsaha: 'Bandung',
  );
}

Transaction _transaction({
  String name = 'Nadia Putri',
  int total = 437000,
  int discount = 20000,
  int paid = 200000,
  String? notes = 'Barang dapat ditukar maksimal 3 hari setelah diterima.',
  List<Payment>? payments,
}) => Transaction(
  id: '8800f71b-a189-4bd4-a2b3-bb322ae11028',
  customerId: 'customer',
  nomor: 'TRX-202611-0028',
  tanggal: DateTime(2026, 11, 28),
  customerNama: name,
  customerNoWa: '081234567890',
  customerAlamat: 'Jl. Melati No. 18, Bandung',
  total: total,
  diskon: discount,
  catatan: notes,
  items: const [
    TransactionItem(
      id: 'item1',
      transactionId: 'transaction',
      namaProduk: 'Kemeja Linen Sage',
      harga: 189000,
      qty: 2,
      subtotal: 378000,
    ),
    TransactionItem(
      id: 'item2',
      transactionId: 'transaction',
      namaProduk: 'Pashmina Voal Premium',
      harga: 79000,
      qty: 1,
      subtotal: 79000,
    ),
  ],
  payments:
      payments ??
      [
        if (paid > 0)
          Payment(
            id: 'p1',
            transactionId: 'transaction',
            nominal: paid,
            tanggal: DateTime(2026, 11, 28),
          ),
      ],
);

Future<void> _open(WidgetTester tester, _Service service, {String? id}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
      home: TransactionDetailScreen(
        transactionId: id ?? _transaction().id,
        service: service,
        profileService: _ProfileService(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  for (final (name, total, discount, paid, status) in [
    ('Nadia Putri', 437000, 20000, 200000, 'Dibayar Sebagian'),
    ('Siti Rahma', 318000, 0, 0, 'Belum Dibayar'),
    ('Maya Lestari', 219000, 0, 219000, 'Lunas'),
    ('Rina Kurnia', 230000, 7000, 100000, 'Dibayar Sebagian'),
  ]) {
    testWidgets('renders $name with existing totals and payment status', (
      tester,
    ) async {
      final transaction = _transaction(
        name: name,
        total: total,
        discount: discount,
        paid: paid,
        notes: name == 'Nadia Putri' ? 'Catatan pesanan' : null,
      );
      final service = _Service(() async => transaction);
      await _open(tester, service);
      expect(service.ids, [transaction.id]);
      expect(find.text(name), findsOneWidget);
      expect(find.text('TOKO LARAS'), findsOneWidget);
      expect(find.text('081234567890 · Bandung'), findsOneWidget);
      expect(find.text('TRX-202611-0028'), findsNWidgets(2));
      expect(find.text('Kemeja Linen Sage'), findsOneWidget);
      expect(find.text('Rp189.000'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Rp378.000'), findsOneWidget);
      expect(find.text(status), findsOneWidget);
      expect(find.text('Diskon'), discount > 0 ? findsOneWidget : findsNothing);
      expect(
        find.text('CATATAN'),
        name == 'Nadia Putri' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Riwayat pembayaran'),
        paid > 0 ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Catat Pembayaran'),
        paid == total ? findsNothing : findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);
      final remainingRow = find
          .ancestor(of: find.text('Sisa tagihan'), matching: find.byType(Row))
          .first;
      final expectedRemaining = {
        'Nadia Putri': 'Rp237.000',
        'Siti Rahma': 'Rp318.000',
        'Maya Lestari': 'Rp0',
        'Rina Kurnia': 'Rp130.000',
      }[name]!;
      expect(
        find.descendant(
          of: remainingRow,
          matching: find.text(expectedRemaining),
        ),
        findsOneWidget,
      );
      for (final button in tester.widgetList<ButtonStyleButton>(
        find.byWidgetPredicate((widget) => widget is FilledButton),
      )) {
        if (find
            .descendant(
              of: find.byWidget(button),
              matching: find.textContaining(
                RegExp(r'^(Bagikan Nota|Hapus|Catat Pembayaran)$'),
              ),
            )
            .evaluate()
            .isNotEmpty) {
          expect(button.onPressed, isNotNull);
        } else {
          expect(button.onPressed, isNull);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sorts history newest first with deterministic same date order', (
    tester,
  ) async {
    final transaction = _transaction(
      payments: [
        Payment(
          id: 'old',
          transactionId: 'transaction',
          nominal: 10000,
          tanggal: DateTime(2026, 11, 20),
        ),
        Payment(
          id: 'a',
          transactionId: 'transaction',
          nominal: 20000,
          tanggal: DateTime(2026, 11, 28),
        ),
        Payment(
          id: 'b',
          transactionId: 'transaction',
          nominal: 30000,
          tanggal: DateTime(2026, 11, 28),
        ),
      ],
    );
    await _open(tester, _Service(() async => transaction));
    final keys = tester
        .widgetList<Card>(find.byType(Card))
        .map((card) => card.key)
        .toList();
    expect(keys, [
      const ValueKey('payment-b'),
      const ValueKey('payment-a'),
      const ValueKey('payment-old'),
    ]);
    expect(transaction.payments.first.id, 'old');
  });

  testWidgets('shows loading then service error and successful retry', (
    tester,
  ) async {
    final request = Completer<Transaction>();
    var retry = false;
    final service = _Service(
      () => retry ? Future.value(_transaction()) : request.future,
    );
    await _open(tester, service);
    expect(find.text('Memuat detail transaksi...'), findsOneWidget);
    request.completeError(const ServiceException('Koneksi terputus'));
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsNothing);
    retry = true;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(service.ids.length, 2);
  });

  testWidgets(
    'shows missing transaction for no row and avoids fetching empty ID',
    (tester) async {
      final service = _Service(
        () async => throw const ServiceException(
          'Cannot coerce the result to a single JSON object',
        ),
      );
      await _open(tester, service);
      expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
      expect(find.text('Bagikan Nota'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await _open(tester, service, id: '');
      expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
      expect(service.ids.length, 1);
    },
  );

  testWidgets('opens real detail route with ID and returns to filtered list', (
    tester,
  ) async {
    final transaction = _transaction();
    final service = _Service(() async => transaction);
    await tester.pumpWidget(
      NotaKilatApp(
        initialRoute: AppRoutes.transactions,
        tabBuilders: {
          MainTab.transactions: (_) => TransactionListScreen(service: service),
        },
        pageBuilders: {
          AppRoutes.transactionDetail: (context) => TransactionDetailScreen(
            transactionId:
                ModalRoute.of(context)!.settings.arguments! as String,
            service: service,
            profileService: _ProfileService(),
          ),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nadia');
    await tester.pump();
    await tester.tap(find.text('Nadia Putri'));
    await tester.pumpAndSettle();
    expect(service.ids, [transaction.id]);
    expect(find.byType(TransactionDetailScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionListScreen), findsOneWidget);
    expect(find.text('Nadia'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets(
    'scrolls long content on small screens and larger text without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final transaction = _transaction(
        name: 'Nama pelanggan yang panjang untuk menguji layar kecil',
        notes: 'Catatan panjang. ' * 40,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: TransactionDetailScreen(
              transactionId: transaction.id,
              service: _Service(() async => transaction),
              profileService: _ProfileService(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Bagikan Nota'),
        250,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Bagikan Nota').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

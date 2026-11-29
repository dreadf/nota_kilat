import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/app.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/utils/payment_status.dart';
import 'package:nota_kilat/features/profile/models/business_profile.dart';
import 'package:nota_kilat/features/profile/services/profile_service.dart';
import 'package:nota_kilat/features/transactions/models/payment.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_detail_screen.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_list_screen.dart';
import 'package:nota_kilat/features/transactions/services/payment_service.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';
import 'package:nota_kilat/features/transactions/widgets/transaction_invoice.dart';

class _Store {
  _Store({bool paid = true}) {
    payments.add(
      Payment(
        id: 'first',
        transactionId: 'transaction-id',
        nominal: 100000,
        tanggal: DateTime(2026, 11, 28),
      ),
    );
    if (paid) {
      payments.add(
        Payment(
          id: 'last',
          transactionId: 'transaction-id',
          nominal: 337000,
          tanggal: DateTime(2026, 11, 29),
        ),
      );
    }
  }
  final payments = <Payment>[];
  bool failRead = false;
  Transaction get transaction => Transaction(
    id: 'transaction-id',
    customerId: 'customer-id',
    nomor: 'TRX-202611-0028',
    customerNama: 'Nadia Putri',
    tanggal: DateTime(2026, 11, 28),
    diskon: 20000,
    total: 437000,
    payments: [...payments],
  );
}

class _Transactions extends TransactionService {
  _Transactions(this.store);
  final _Store store;
  int reads = 0;
  int listReads = 0;

  @override
  Future<Transaction> getTransaction(String id) async {
    reads++;
    if (store.failRead) {
      throw const ServiceException('Gagal mengambil transaksi');
    }
    return store.transaction;
  }

  @override
  Future<List<Transaction>> getTransactions() async {
    listReads++;
    return [store.transaction];
  }
}

class _Payments extends PaymentService {
  _Payments(this.store);
  final _Store store;
  Future<void> Function()? delete;
  final ids = <String>[];

  @override
  Future<void> deletePayment(String id) async {
    ids.add(id);
    await delete?.call();
    store.payments.removeWhere((payment) => payment.id == id);
  }
}

class _Profile extends ProfileService {
  @override
  BusinessProfile current() =>
      const BusinessProfile(namaUsaha: 'Toko Laras', email: 'toko@example.com');
}

Finder _row(String id) => find.byKey(ValueKey('payment-$id'));
Finder _icon(String id) =>
    find.descendant(of: _row(id), matching: find.byType(IconButton));
Finder _confirm() => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(FilledButton, 'Hapus'),
);
Transaction _shown(WidgetTester tester) => tester
    .widget<TransactionInvoice>(find.byType(TransactionInvoice))
    .transaction;

Future<void> _open(
  WidgetTester tester,
  _Transactions transactions,
  _Payments payments, {
  bool paidFilter = false,
}) async {
  await tester.pumpWidget(
    NotaKilatApp(
      initialRoute: AppRoutes.transactions,
      tabBuilders: {
        MainTab.transactions: (_) =>
            TransactionListScreen(service: transactions),
      },
      pageBuilders: {
        AppRoutes.transactionDetail: (context) => TransactionDetailScreen(
          transactionId: ModalRoute.of(context)!.settings.arguments! as String,
          service: transactions,
          paymentService: payments,
          profileService: _Profile(),
        ),
      },
    ),
  );
  await tester.pumpAndSettle();
  if (paidFilter) {
    await tester.tap(find.widgetWithText(ChoiceChip, 'Lunas'));
    await tester.pump();
  }
  await tester.tap(find.text('Nadia Putri'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    _icon('first'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
}

Future<void> _request(WidgetTester tester) async {
  await tester.ensureVisible(_icon('first'));
  await tester.tap(_icon('first'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cancel and dismiss never call deletion or hide history', (
    tester,
  ) async {
    final store = _Store();
    final payments = _Payments(store);
    await _open(tester, _Transactions(store), payments);
    await _request(tester);
    expect(find.text('Hapus pembayaran?'), findsOneWidget);
    expect(find.textContaining('Rp100.000'), findsWidgets);
    expect(find.textContaining('28 November 2026'), findsWidgets);
    expect(payments.ids, isEmpty);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(_row('first'), findsOneWidget);
    await _request(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(payments.ids, isEmpty);
    expect(_row('first'), findsOneWidget);
  });

  testWidgets(
    'deletes selected payment, reloads balances and refreshes filtered list',
    (tester) async {
      final store = _Store();
      final transactions = _Transactions(store);
      final payments = _Payments(store);
      await _open(tester, transactions, payments, paidFilter: true);
      expect(_shown(tester).status, PaymentStatus.paid);
      expect(
        find.widgetWithText(FilledButton, 'Catat Pembayaran'),
        findsNothing,
      );
      await _request(tester);
      await tester.tap(_confirm());
      await tester.pumpAndSettle();
      expect(payments.ids, ['first']);
      expect(transactions.reads, 2);
      expect(_row('first'), findsNothing);
      expect(_row('last'), findsOneWidget);
      final transaction = _shown(tester);
      expect(transaction.total, 437000);
      expect(transaction.subtotal, 457000);
      expect(transaction.diskon, 20000);
      expect(transaction.dibayar, 337000);
      expect(transaction.sisa, 100000);
      expect(transaction.status, PaymentStatus.partiallyPaid);
      expect(
        find.widgetWithText(FilledButton, 'Catat Pembayaran'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(transactions.listReads, 2);
      expect(find.text('0 transaksi'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Dibayar Sebagian'));
      await tester.pump();
      expect(find.text('1 transaksi'), findsOneWidget);
      expect(find.text('Rp437.000'), findsOneWidget);
    },
  );

  testWidgets(
    'removing last payment restores unpaid state without changing total',
    (tester) async {
      final store = _Store(paid: false);
      final payments = _Payments(store);
      await _open(tester, _Transactions(store), payments);
      await _request(tester);
      await tester.tap(_confirm());
      await tester.pumpAndSettle();
      final transaction = _shown(tester);
      expect(transaction.total, 437000);
      expect(transaction.dibayar, 0);
      expect(transaction.sisa, 437000);
      expect(transaction.status, PaymentStatus.unpaid);
      expect(find.text('Riwayat pembayaran'), findsNothing);
      expect(
        find.widgetWithText(FilledButton, 'Catat Pembayaran'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'blocks duplicate requests and keeps history while service is pending',
    (tester) async {
      final store = _Store();
      final pending = Completer<void>();
      final payments = _Payments(store)..delete = () => pending.future;
      await _open(tester, _Transactions(store), payments);
      final press = tester.widget<IconButton>(_icon('first')).onPressed!;
      press();
      press();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(_confirm());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      press();
      expect(payments.ids, ['first']);
      expect(_row('first'), findsOneWidget);
      expect(_row('last'), findsOneWidget);
      expect(_shown(tester).dibayar, 437000);
      expect(_shown(tester).sisa, 0);
      expect(tester.widget<IconButton>(_icon('first')).onPressed, isNull);
      expect(tester.widget<IconButton>(_icon('last')).onPressed, isNull);
      expect(
        find.descendant(
          of: _row('first'),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Bagikan Nota'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Hapus'))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(TransactionDetailScreen), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect(_row('first'), findsNothing);
      expect(payments.ids, ['first']);
    },
  );

  for (final serviceError in [true, false]) {
    testWidgets(
      '${serviceError ? 'service' : 'unexpected'} error preserves payment and permits retry',
      (tester) async {
        final store = _Store();
        final payments = _Payments(store)
          ..delete = () async {
            if (serviceError) {
              throw const ServiceException('Penghapusan pembayaran ditolak');
            }
            throw StateError('technical details');
          };
        await _open(tester, _Transactions(store), payments);
        await _request(tester);
        await tester.tap(_confirm());
        await tester.pumpAndSettle();
        expect(
          find.text(
            serviceError
                ? 'Penghapusan pembayaran ditolak'
                : 'Pembayaran belum bisa dihapus. Silakan coba lagi.',
          ),
          findsOneWidget,
        );
        expect(_row('first'), findsOneWidget);
        expect(_row('last'), findsOneWidget);
        expect(_shown(tester).dibayar, 437000);
        expect(_shown(tester).total, 437000);
        expect(tester.widget<IconButton>(_icon('first')).onPressed, isNotNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        payments.delete = null;
        await _request(tester);
        await tester.tap(_confirm());
        await tester.pumpAndSettle();
        expect(payments.ids, ['first', 'first']);
        expect(_row('first'), findsNothing);
      },
    );
  }

  testWidgets('refresh failure retries reading without deleting again', (
    tester,
  ) async {
    final store = _Store();
    final transactions = _Transactions(store);
    final payments = _Payments(store)
      ..delete = () async {
        store.failRead = true;
      };
    await _open(tester, transactions, payments);
    await _request(tester);
    await tester.tap(_confirm());
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat detail transaksi'), findsOneWidget);
    expect(find.text('Gagal mengambil transaksi'), findsOneWidget);
    expect(
      find.text('Pembayaran belum bisa dihapus. Silakan coba lagi.'),
      findsNothing,
    );
    expect(payments.ids, ['first']);
    store.failRead = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(payments.ids, ['first']);
    expect(_row('first'), findsNothing);
    expect(_shown(tester).total, 437000);
    expect(_shown(tester).sisa, 100000);
  });
}

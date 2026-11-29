import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/app.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/core/utils/formatters.dart';
import 'package:nota_kilat/core/utils/payment_status.dart';
import 'package:nota_kilat/core/widgets/primary_button.dart';
import 'package:nota_kilat/features/profile/models/business_profile.dart';
import 'package:nota_kilat/features/profile/services/profile_service.dart';
import 'package:nota_kilat/features/transactions/models/payment.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_detail_screen.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_list_screen.dart';
import 'package:nota_kilat/features/transactions/services/payment_service.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';
import 'package:nota_kilat/features/transactions/widgets/payment_sheet.dart';
import 'package:nota_kilat/features/transactions/widgets/transaction_invoice.dart';

class _Store {
  final payments = [
    Payment(
      id: 'initial',
      transactionId: 'transaction-id',
      nominal: 200000,
      tanggal: DateTime(2026, 11, 28),
    ),
  ];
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
  ServiceException? error;

  @override
  Future<Transaction> getTransaction(String id) async {
    reads++;
    if (error != null) throw error!;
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
  Future<void> Function()? save;
  final calls = <({String id, int amount, DateTime? date})>[];

  @override
  Future<void> addPayment({
    required String transactionId,
    required int nominal,
    DateTime? tanggal,
  }) async {
    calls.add((id: transactionId, amount: nominal, date: tanggal));
    await save?.call();
    store.payments.add(
      Payment(
        id: 'saved-${calls.length}',
        transactionId: transactionId,
        nominal: nominal,
        tanggal: tanggal!,
      ),
    );
  }
}

class _Profile extends ProfileService {
  @override
  BusinessProfile current() =>
      const BusinessProfile(namaUsaha: 'Toko Laras', email: 'toko@example.com');
}

final _recordButton = find.widgetWithText(FilledButton, 'Catat Pembayaran');
Finder _inSheet(Finder finder) =>
    find.descendant(of: find.byType(PaymentSheet), matching: finder);
Finder _amountField() => _inSheet(find.byType(TextFormField)).at(0);
Finder _dateField() => _inSheet(find.byType(TextFormField)).at(1);
Finder _saveButton() => _inSheet(find.byType(PrimaryButton));

Future<void> _open(
  WidgetTester tester,
  _Transactions transactions,
  _Payments payments,
) async {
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
          profileService: _Profile(),
          paymentService: payments,
        ),
      },
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nadia Putri'));
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    _recordButton,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(_recordButton);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(_saveButton());
  await tester.tap(_saveButton());
  await tester.pumpAndSettle();
}

Future<void> _selectDate(WidgetTester tester, String date) async {
  await tester.tap(_dateField());
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    date,
  );
  await tester.tap(find.text('Pilih'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'loads current summary before opening and cancels without writing',
    (tester) async {
      final store = _Store();
      final transactions = _Transactions(store);
      final payments = _Payments(store);
      await _open(tester, transactions, payments);
      store.payments.add(
        Payment(
          id: 'external',
          transactionId: 'transaction-id',
          nominal: 50000,
          tanggal: DateTime.now(),
        ),
      );
      await _show(tester);
      expect(transactions.reads, 2);
      expect(_inSheet(find.text('Rp437.000')), findsOneWidget);
      expect(_inSheet(find.text('Rp250.000')), findsOneWidget);
      expect(_inSheet(find.text('Rp187.000')), findsOneWidget);
      expect(
        _inSheet(find.text(formatTanggal(DateTime.now()))),
        findsOneWidget,
      );
      await tester.tap(_inSheet(find.text('Batal')));
      await tester.pumpAndSettle();
      expect(payments.calls, isEmpty);
      expect(find.byType(PaymentSheet), findsNothing);
      await _show(tester);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      expect(payments.calls, isEmpty);
      expect(find.byType(PaymentSheet), findsNothing);
    },
  );

  testWidgets(
    'requires positive amount within remaining balance and formats rupiah',
    (tester) async {
      final store = _Store();
      final payments = _Payments(store);
      await _open(tester, _Transactions(store), payments);
      await _show(tester);
      expect(tester.widget<PrimaryButton>(_saveButton()).onPressed, isNull);
      await tester.enterText(_amountField(), '1');
      await tester.enterText(_amountField(), '');
      await tester.pumpAndSettle();
      expect(find.text('Nominal pembayaran wajib diisi'), findsOneWidget);
      await tester.enterText(_amountField(), '0');
      await _submit(tester);
      expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);
      await tester.enterText(_amountField(), '237001');
      await _submit(tester);
      expect(find.text('237.001'), findsOneWidget);
      expect(find.text('Nominal melebihi sisa tagihan'), findsOneWidget);
      expect(payments.calls, isEmpty);
      await tester.tap(_inSheet(find.text('Isi sesuai sisa tagihan (Lunasi)')));
      await tester.pump();
      expect(find.text('237.000'), findsOneWidget);
    },
  );

  testWidgets(
    'saves once without optimistic updates then reloads detail and list',
    (tester) async {
      final store = _Store();
      final transactions = _Transactions(store);
      final pending = Completer<void>();
      final payments = _Payments(store)..save = () => pending.future;
      await _open(tester, transactions, payments);
      await _show(tester);
      await tester.tap(_inSheet(find.text('Isi sesuai sisa tagihan (Lunasi)')));
      await tester.pump();
      final cancel = tester
          .widget<OutlinedButton>(_inSheet(find.byType(OutlinedButton)))
          .onPressed!;
      final close = tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
          .onPressed!;
      final save = tester.widget<PrimaryButton>(_saveButton()).onPressed!;
      save();
      save();
      cancel();
      close();
      await tester.pump();
      expect(payments.calls.length, 1);
      expect(payments.calls.single.id, 'transaction-id');
      expect(payments.calls.single.amount, 237000);
      expect(payments.calls.single.date, DateUtils.dateOnly(DateTime.now()));
      expect(store.transaction.dibayar, 200000);
      expect(store.transaction.sisa, 237000);
      expect(find.byType(PaymentSheet), findsOneWidget);
      expect(tester.widget<PrimaryButton>(_saveButton()).loading, isTrue);
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(_inSheet(find.byType(OutlinedButton)))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(PaymentSheet), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PaymentSheet), findsNothing);
      expect(transactions.reads, 3);
      final transaction = tester
          .widget<TransactionInvoice>(find.byType(TransactionInvoice))
          .transaction;
      expect(transaction.status, PaymentStatus.paid);
      expect(transaction.dibayar, 437000);
      expect(transaction.sisa, 0);
      expect(transaction.payments.length, 2);
      expect(_recordButton, findsNothing);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(transactions.listReads, 2);
      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(find.text('Lunas'), findsNWidgets(2));
    },
  );

  for (final serviceError in [true, false]) {
    testWidgets(
      'retains amount and future date after ${serviceError ? 'service' : 'unexpected'} failure and retries',
      (tester) async {
        final store = _Store();
        final payments = _Payments(store)
          ..save = () async {
            if (serviceError) {
              throw const ServiceException('Pembayaran ditolak');
            }
            throw StateError('technical details');
          };
        await _open(tester, _Transactions(store), payments);
        await _show(tester);
        await tester.enterText(_amountField(), '10000');
        final nextYear = DateTime.now().year + 1;
        await _selectDate(tester, '12/31/$nextYear');
        await _submit(tester);
        expect(
          find.text(
            serviceError
                ? 'Pembayaran ditolak'
                : 'Pembayaran belum bisa disimpan. Silakan coba lagi.',
          ),
          findsOneWidget,
        );
        expect(find.text('10.000'), findsOneWidget);
        expect(find.text('31 Desember $nextYear'), findsOneWidget);
        expect(find.byType(PaymentSheet), findsOneWidget);
        expect(store.payments.length, 1);
        expect(tester.widget<PrimaryButton>(_saveButton()).loading, isFalse);
        payments.save = null;
        await _submit(tester);
        expect(payments.calls.length, 2);
        expect(payments.calls.last.date, DateTime(nextYear, 12, 31));
        final transaction = tester
            .widget<TransactionInvoice>(find.byType(TransactionInvoice))
            .transaction;
        expect(transaction.status, PaymentStatus.partiallyPaid);
        expect(transaction.dibayar, 210000);
        expect(transaction.sisa, 227000);
        expect(transaction.payments.length, 2);
      },
    );
  }

  testWidgets(
    'allows a payment date before transaction without a new date restriction',
    (tester) async {
      final store = _Store();
      final payments = _Payments(store);
      await _open(tester, _Transactions(store), payments);
      await _show(tester);
      await tester.enterText(_amountField(), '10000');
      await _selectDate(tester, '01/02/2020');
      await _submit(tester);
      expect(payments.calls.single.date, DateTime(2020, 1, 2));
    },
  );

  testWidgets('does not open a stale sheet after balance becomes paid', (
    tester,
  ) async {
    final store = _Store();
    final payments = _Payments(store);
    await _open(tester, _Transactions(store), payments);
    store.payments.add(
      Payment(
        id: 'external',
        transactionId: 'transaction-id',
        nominal: 237000,
        tanggal: DateTime.now(),
      ),
    );
    await _show(tester);
    expect(find.byType(PaymentSheet), findsNothing);
    expect(_recordButton, findsNothing);
    expect(payments.calls, isEmpty);
    expect(find.text('Lunas'), findsOneWidget);
  });

  testWidgets('fresh data failure keeps detail and allows opening again', (
    tester,
  ) async {
    final store = _Store();
    final transactions = _Transactions(store);
    final payments = _Payments(store);
    await _open(tester, transactions, payments);
    transactions.error = const ServiceException('Koneksi terputus');
    await _show(tester);
    expect(find.byType(PaymentSheet), findsNothing);
    expect(find.text('Koneksi terputus'), findsOneWidget);
    expect(payments.calls, isEmpty);
    transactions.error = null;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _show(tester);
    expect(find.byType(PaymentSheet), findsOneWidget);
  });

  testWidgets(
    'small screen, large text and keyboard keep the form scrollable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final store = _Store();
      await tester.pumpWidget(
        MaterialApp(
          theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => PaymentSheet(
                    transaction: store.transaction,
                    service: _Payments(store),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      await tester.tap(_amountField());
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        _saveButton(),
        100,
        scrollable: _inSheet(find.byType(Scrollable)).first,
      );
      expect(_saveButton().hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

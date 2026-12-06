import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/app.dart';
import 'package:nota_kilat/core/routing/app_routes.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/core/widgets/status_badge.dart';
import 'package:nota_kilat/features/transactions/models/payment.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_list_screen.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';
import 'package:nota_kilat/features/transactions/widgets/transaction_card.dart';

class _TransactionService extends TransactionService {
  _TransactionService(this.load);

  final Future<List<Transaction>> Function() load;
  int calls = 0;

  @override
  Future<List<Transaction>> getTransactions() {
    calls++;
    return load();
  }
}

Transaction _transaction(String id, String customer, {int paid = 0}) {
  return Transaction(
    id: id,
    customerId: 'customer-$id',
    nomor: 'TRX-202611-$id',
    customerNama: customer,
    tanggal: DateTime(2026, 11, 28),
    diskon: 20000,
    total: 437000,
    payments: [
      if (paid > 0)
        Payment(
          id: 'payment-$id',
          transactionId: id,
          nominal: paid,
          tanggal: DateTime(2026, 11, 28),
        ),
    ],
  );
}

final _transactions = [
  _transaction('0001', 'Nadia Putri', paid: 200000),
  _transaction('0002', 'Siti Rahma'),
  _transaction('0003', 'Maya Lestari', paid: 437000),
];

Future<void> _open(WidgetTester tester, TransactionService service) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
      home: TransactionListScreen(service: service),
      routes: {
        AppRoutes.createTransaction: (context) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal membuat'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Selesai membuat'),
              ),
            ],
          ),
        ),
        AppRoutes.transactionDetail: (context) => Scaffold(
          appBar: AppBar(),
          body: Text('Detail ${ModalRoute.of(context)?.settings.arguments}'),
        ),
      },
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'add entry aligns right and reloads only after successful creation',
    (tester) async {
      var rows = [_transaction('0001', 'Nadia Putri')];
      final service = _TransactionService(() async => rows);
      await _open(tester, service);
      final add = find.widgetWithText(TextButton, '+ Tambah Transaksi');
      final search = find.byType(TextField);
      expect(
        tester.getRect(add).right,
        closeTo(tester.getRect(search).right, 1),
      );
      await tester.enterText(search, 'Nadia');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Belum Dibayar'));
      await tester.pump();
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal membuat'));
      await tester.pumpAndSettle();
      expect(service.calls, 1);
      await tester.tap(add);
      await tester.pumpAndSettle();
      rows = [...rows, _transaction('0002', 'Nadia Putri')];
      await tester.tap(find.text('Selesai membuat'));
      await tester.pumpAndSettle();
      expect(service.calls, 2);
      expect(find.text('2 transaksi'), findsOneWidget);
      expect(find.text('Nadia'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(
              find.widgetWithText(ChoiceChip, 'Belum Dibayar'),
            )
            .selected,
        isTrue,
      );
    },
  );

  testWidgets('refreshes after detail while keeping search and status filter', (
    tester,
  ) async {
    var rows = [_transaction('0001', 'Nadia Putri', paid: 200000)];
    final service = _TransactionService(() async => rows);
    await _open(tester, service);
    await tester.enterText(find.byType(TextField), 'Nadia');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Dibayar Sebagian'));
    await tester.pump();
    await tester.tap(find.text('Nadia Putri'));
    await tester.pumpAndSettle();
    rows = [_transaction('0001', 'Nadia Putri', paid: 437000)];
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(service.calls, 2);
    expect(find.text('Nadia'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, 'Dibayar Sebagian'),
          )
          .selected,
      isTrue,
    );
    expect(find.text('0 transaksi'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Lunas'));
    await tester.pump();
    expect(find.text('1 transaksi'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsOneWidget);
  });

  testWidgets('pull refresh works on an empty list', (tester) async {
    var rows = <Transaction>[];
    final service = _TransactionService(() async => rows);
    await _open(tester, service);
    rows = [_transaction('0001', 'Nadia Putri')];
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(service.calls, 2);
    expect(find.text('Nadia Putri'), findsOneWidget);
  });

  testWidgets('latest refresh wins when older request completes later', (
    tester,
  ) async {
    final older = Completer<List<Transaction>>();
    final newer = Completer<List<Transaction>>();
    var requests = 0;
    final service = _TransactionService(() {
      requests++;
      if (requests == 1) {
        return Future.value([_transaction('0001', 'Data awal')]);
      }
      return requests == 2 ? older.future : newer.future;
    });
    await _open(tester, service);
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh;
    final first = refresh();
    await tester.pump();
    final second = refresh();
    await tester.pump();
    newer.complete([_transaction('0003', 'Data terbaru')]);
    await second;
    await tester.pumpAndSettle();
    expect(find.text('Data terbaru'), findsOneWidget);
    older.complete([_transaction('0002', 'Data usang')]);
    await first;
    await tester.pumpAndSettle();
    expect(find.text('Data terbaru'), findsOneWidget);
    expect(find.text('Data usang'), findsNothing);
  });

  testWidgets('refresh error can retry without losing search', (tester) async {
    var fail = false;
    final service = _TransactionService(() async {
      if (fail) throw const ServiceException('Koneksi terputus');
      return [_transaction('0001', 'Nadia Putri')];
    });
    await _open(tester, service);
    await tester.enterText(find.byType(TextField), 'Nadia');
    await tester.pump();
    fail = true;
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Nadia'), findsOneWidget);
    expect(find.text('1 transaksi'), findsOneWidget);
  });

  testWidgets(
    'shows payment status and invoice total and navigates with the transaction ID',
    (tester) async {
      final service = _TransactionService(() async => _transactions);
      await _open(tester, service);

      expect(find.text('3 transaksi'), findsOneWidget);
      expect(find.text('TRX-202611-0001'), findsOneWidget);
      expect(find.text('Rp437.000'), findsNWidgets(3));
      expect(find.text('Rp237.000'), findsNothing);
      expect(find.byType(StatusBadge), findsNWidgets(3));
      expect(find.text('28 November 2026'), findsNWidgets(3));
      final add = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '+ Tambah Transaksi'),
      );
      expect(add.onPressed, isNotNull);
      expect(find.text('Fitur belum tersedia'), findsNothing);
      await tester.tap(find.text('Nadia Putri'));
      await tester.pumpAndSettle();
      expect(find.text('Detail 0001'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(service.calls, 2);
    },
  );

  testWidgets('combines case insensitive search and all status filters', (
    tester,
  ) async {
    final service = _TransactionService(() async => _transactions);
    await _open(tester, service);
    await tester.enterText(find.byType(TextField), '  nADia  ');
    await tester.pump();
    expect(find.text('1 transaksi'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Lunas'));
    await tester.pump();
    expect(find.text('0 transaksi'), findsOneWidget);
    expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'TRX-202611');
    await tester.pump();
    expect(find.text('Maya Lestari'), findsOneWidget);
    expect(find.text('1 transaksi'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Belum Dibayar'));
    await tester.pump();
    expect(find.text('Siti Rahma'), findsOneWidget);
    expect(find.text('Maya Lestari'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Dibayar Sebagian'));
    await tester.pump();
    expect(find.text('Nadia Putri'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pump();
    expect(find.text('3 transaksi'), findsOneWidget);
    expect(service.calls, 1);
  });

  testWidgets('shows loading, service error and retries without dummy data', (
    tester,
  ) async {
    final request = Completer<List<Transaction>>();
    var retry = false;
    final service = _TransactionService(
      () => retry ? Future.value(_transactions) : request.future,
    );
    await _open(tester, service);
    expect(find.text('Memuat transaksi...'), findsOneWidget);
    request.completeError(const ServiceException('Koneksi terputus'));
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus'), findsOneWidget);
    expect(find.byType(TransactionCard), findsNothing);

    retry = true;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('3 transaksi'), findsOneWidget);
    expect(service.calls, 2);
  });

  testWidgets('shows empty service result', (tester) async {
    await _open(tester, _TransactionService(() async => []));
    expect(find.text('0 transaksi'), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.byType(TransactionCard), findsNothing);
  });

  testWidgets('uses existing bottom navigation and handles a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = _TransactionService(
      () async => [
        _transaction(
          '0000000000000000000000000000001',
          'Nama pelanggan sangat panjang untuk menguji tampilan kartu transaksi',
          paid: 200000,
        ),
      ],
    );
    await tester.pumpWidget(
      NotaKilatApp(
        initialRoute: AppRoutes.transactions,
        tabBuilders: {
          MainTab.transactions: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: TransactionListScreen(service: service),
          ),
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('1 transaksi'), findsOneWidget);
    expect(find.byType(TransactionCard), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

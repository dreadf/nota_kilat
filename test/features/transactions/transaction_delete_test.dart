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

final _transaction = Transaction(
  id: '8800f71b-a189-4bd4-a2b3-bb322ae11028',
  customerId: 'customer',
  nomor: 'TRX-202611-0028',
  customerNama: 'Nadia Putri',
  tanggal: DateTime(2026, 11, 28),
  diskon: 0,
  total: 189000,
  items: const [
    TransactionItem(
      id: 'item',
      transactionId: 'transaction',
      namaProduk: 'Kemeja',
      harga: 189000,
      qty: 1,
      subtotal: 189000,
    ),
  ],
  payments: [
    Payment(
      id: 'payment',
      transactionId: 'transaction',
      nominal: 100000,
      tanggal: DateTime(2026, 11, 28),
    ),
  ],
);

class _Service extends TransactionService {
  Future<void> Function()? delete;
  final deletedIds = <String>[];
  bool exists = true;
  int listCalls = 0;

  @override
  Future<Transaction> getTransaction(String id) async => _transaction;

  @override
  Future<List<Transaction>> getTransactions() async {
    listCalls++;
    return exists ? [_transaction] : [];
  }

  @override
  Future<void> deleteTransaction(String id) async {
    deletedIds.add(id);
    await delete?.call();
    exists = false;
  }
}

class _Profile extends ProfileService {
  @override
  BusinessProfile current() =>
      const BusinessProfile(namaUsaha: 'Toko Laras', email: 'toko@example.com');
}

final _deleteButton = find.widgetWithText(FilledButton, 'Hapus');
final _shareButton = find.widgetWithText(FilledButton, 'Bagikan Nota');
Finder _confirmButton() =>
    find.descendant(of: find.byType(AlertDialog), matching: _deleteButton);

Future<void> _open(
  WidgetTester tester,
  _Service service, {
  bool root = false,
}) async {
  Widget detail(String id) => TransactionDetailScreen(
    transactionId: id,
    service: service,
    profileService: _Profile(),
  );
  if (root) {
    await tester.pumpWidget(
      MaterialApp(
        theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
        home: detail(_transaction.id),
        routes: {
          AppRoutes.transactions: (_) =>
              TransactionListScreen(service: service),
        },
      ),
    );
  } else {
    await tester.pumpWidget(
      NotaKilatApp(
        initialRoute: AppRoutes.transactions,
        tabBuilders: {
          MainTab.transactions: (_) => TransactionListScreen(service: service),
        },
        pageBuilders: {
          AppRoutes.transactionDetail: (context) =>
              detail(ModalRoute.of(context)!.settings.arguments! as String),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nadia');
    await tester.pump();
    await tester.tap(find.text('Nadia Putri'));
  }
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    _deleteButton,
    200,
    scrollable: find.byType(Scrollable),
  );
}

void main() {
  testWidgets('cancel and dismiss confirmation never delete data', (
    tester,
  ) async {
    final service = _Service();
    await _open(tester, service);
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();
    expect(find.text('Hapus transaksi?'), findsOneWidget);
    expect(find.textContaining(_transaction.nomor), findsWidgets);
    expect(find.textContaining('seluruh pembayarannya'), findsOneWidget);
    expect(service.deletedIds, isEmpty);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(service.deletedIds, isEmpty);
    expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNotNull);
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(service.deletedIds, isEmpty);
  });

  testWidgets(
    'confirmation calls existing service once with ID and refreshes list',
    (tester) async {
      final service = _Service();
      await _open(tester, service);
      expect(find.text('Riwayat pembayaran'), findsOneWidget);
      await tester.tap(_deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(_confirmButton());
      await tester.pumpAndSettle();
      expect(service.deletedIds, [_transaction.id]);
      expect(find.byType(TransactionDetailScreen), findsNothing);
      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(find.text('0 transaksi'), findsOneWidget);
      expect(find.text('Nadia'), findsOneWidget);
      expect(service.listCalls, 2);
    },
  );

  testWidgets(
    'blocks duplicate dialogs and duplicate submissions until completion',
    (tester) async {
      final pending = Completer<void>();
      final service = _Service()..delete = () => pending.future;
      await _open(tester, service);
      final press = tester.widget<FilledButton>(_deleteButton).onPressed!;
      press();
      press();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(service.deletedIds, isEmpty);
      await tester.tap(_confirmButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      press();
      expect(service.deletedIds, [_transaction.id]);
      expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNull);
      expect(tester.widget<FilledButton>(_shareButton).onPressed, isNull);
      expect(
        find.descendant(
          of: _deleteButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(TransactionDetailScreen), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(find.byType(TransactionDetailScreen), findsNothing);
      expect(service.deletedIds, [_transaction.id]);
    },
  );

  for (final isServiceError in [true, false]) {
    testWidgets(
      'handles ${isServiceError ? 'service' : 'unexpected'} error without leaving detail and allows retry',
      (tester) async {
        final service = _Service()
          ..delete = () async {
            if (isServiceError) {
              throw const ServiceException('Penghapusan ditolak');
            }
            throw StateError('technical error');
          };
        await _open(tester, service);
        await tester.tap(_deleteButton);
        await tester.pumpAndSettle();
        await tester.tap(_confirmButton());
        await tester.pumpAndSettle();
        expect(
          find.text(
            isServiceError
                ? 'Penghapusan ditolak'
                : 'Transaksi belum bisa dihapus. Silakan coba lagi.',
          ),
          findsOneWidget,
        );
        expect(find.byType(TransactionDetailScreen), findsOneWidget);
        expect(service.exists, isTrue);
        expect(tester.widget<FilledButton>(_deleteButton).onPressed, isNotNull);
        expect(tester.widget<FilledButton>(_shareButton).onPressed, isNotNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        service.delete = null;
        await tester.ensureVisible(_deleteButton);
        await tester.tap(_deleteButton);
        await tester.pumpAndSettle();
        await tester.tap(_confirmButton());
        await tester.pumpAndSettle();
        expect(service.deletedIds, [_transaction.id, _transaction.id]);
        expect(find.byType(TransactionListScreen), findsOneWidget);
      },
    );
  }

  testWidgets('root detail navigates to fresh list after successful deletion', (
    tester,
  ) async {
    final service = _Service();
    await _open(tester, service, root: true);
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(_confirmButton());
    await tester.pumpAndSettle();
    expect(find.byType(TransactionListScreen), findsOneWidget);
    expect(find.text('0 transaksi'), findsOneWidget);
    expect(service.listCalls, 1);
  });
}

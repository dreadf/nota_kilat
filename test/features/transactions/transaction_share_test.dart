import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/features/profile/models/business_profile.dart';
import 'package:nota_kilat/features/profile/services/profile_service.dart';
import 'package:nota_kilat/features/transactions/models/transaction.dart';
import 'package:nota_kilat/features/transactions/models/transaction_item.dart';
import 'package:nota_kilat/features/transactions/screens/transaction_detail_screen.dart';
import 'package:nota_kilat/features/transactions/services/invoice_pdf_service.dart';
import 'package:nota_kilat/features/transactions/services/transaction_service.dart';

final _transaction = Transaction(
  id: '8800f71b-a189-4bd4-a2b3-bb322ae11028',
  customerId: 'customer',
  nomor: 'TRX-202611-0028',
  tanggal: DateTime(2026, 11, 28),
  customerNama: 'Nadia Putri',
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
);

class _Transactions extends TransactionService {
  @override
  Future<Transaction> getTransaction(String id) async => _transaction;
}

class _Profile extends ProfileService {
  @override
  BusinessProfile current() => const BusinessProfile(
    namaUsaha: 'Toko Laras',
    email: 'toko@example.com',
    noWa: '081234567890',
    alamatUsaha: 'Bandung',
  );
}

class _Pdf extends InvoicePdfService {
  Future<Uint8List> Function()? produce;
  final started = Completer<void>();
  int calls = 0;
  Transaction? transactionData;
  List<String?>? businessData;
  ByteData? font;

  @override
  Future<Uint8List> generate({
    required Transaction transaction,
    required String businessName,
    required ByteData fontData,
    String? businessPhone,
    String? businessAddress,
  }) {
    calls++;
    transactionData = transaction;
    businessData = [businessName, businessPhone, businessAddress];
    font = fontData;
    if (!started.isCompleted) started.complete();
    return produce?.call() ??
        super.generate(
          transaction: transaction,
          businessName: businessName,
          fontData: fontData,
          businessPhone: businessPhone,
          businessAddress: businessAddress,
        );
  }
}

const _channel = MethodChannel('net.nfet.printing');
final _buttonFinder = find.widgetWithText(FilledButton, 'Bagikan Nota');
FilledButton _button(WidgetTester tester) =>
    tester.widget<FilledButton>(_buttonFinder);

Future<T?> _wait<T>(WidgetTester tester, Future<T> future) =>
    tester.runAsync(() => future.timeout(const Duration(seconds: 10)));

Future<void> _open(WidgetTester tester, _Pdf pdf) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: MaterialTheme(ThemeData(useMaterial3: true).textTheme).light(),
      home: TransactionDetailScreen(
        transactionId: _transaction.id,
        service: _Transactions(),
        profileService: _Profile(),
        pdfService: pdf,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    _buttonFinder,
    200,
    scrollable: find.byType(Scrollable),
  );
}

void main() {
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  testWidgets(
    'shares existing generator PDF with full transaction, profile and filename',
    (tester) async {
      final pdf = _Pdf();
      final shared = Completer<MethodCall>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            shared.complete(call);
            return 1;
          });
      await _open(tester, pdf);
      await tester.tap(_buttonFinder);
      final call = await _wait(tester, shared.future);
      await tester.pumpAndSettle();
      expect(call!.method, 'sharePdf');
      final args = call.arguments as Map;
      final bytes = args['doc'] as Uint8List;
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(args['name'], 'nota-TRX-202611-0028.pdf');
      expect(args['w'], greaterThan(0));
      expect(args['h'], greaterThan(0));
      expect(pdf.transactionData, same(_transaction));
      expect(pdf.businessData, ['Toko Laras', '081234567890', 'Bandung']);
      expect(pdf.font!.lengthInBytes, greaterThan(0));
      expect(pdf.calls, 1);
      expect(_button(tester).onPressed, isNotNull);
    },
  );

  testWidgets('blocks duplicates during generation and native sharing', (
    tester,
  ) async {
    final generation = Completer<Uint8List>();
    final sharing = Completer<int>();
    final shareStarted = Completer<void>();
    final pdf = _Pdf()..produce = () => generation.future;
    var shares = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) {
          shares++;
          shareStarted.complete();
          return sharing.future;
        });
    await _open(tester, pdf);
    final press = _button(tester).onPressed!;
    press();
    press();
    await _wait(tester, pdf.started.future);
    await tester.pump();
    expect(pdf.calls, 1);
    expect(_button(tester).onPressed, isNull);
    expect(
      find.descendant(
        of: _buttonFinder,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    generation.complete(Uint8List.fromList([37, 80, 68, 70]));
    await _wait(tester, shareStarted.future);
    await tester.pump();
    press();
    expect(shares, 1);
    expect(pdf.calls, 1);
    expect(_button(tester).onPressed, isNull);
    sharing.complete(1);
    await tester.pumpAndSettle();
    expect(_button(tester).onPressed, isNotNull);
  });

  testWidgets('generation error shows message and allows retry', (
    tester,
  ) async {
    final pdf = _Pdf()
      ..produce = () async => throw StateError('generation failed');
    var shares = 0;
    final shared = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          shares++;
          shared.complete();
          return 1;
        });
    await _open(tester, pdf);
    await tester.tap(_buttonFinder);
    await _wait(tester, pdf.started.future);
    await tester.pumpAndSettle();
    expect(
      find.text('Nota belum berhasil dibagikan. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(_button(tester).onPressed, isNotNull);
    expect(shares, 0);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    pdf.produce = () async => Uint8List.fromList([37, 80, 68, 70]);
    await tester.ensureVisible(_buttonFinder);
    await tester.tap(_buttonFinder);
    await _wait(tester, shared.future);
    await tester.pumpAndSettle();
    expect(pdf.calls, 2);
    expect(shares, 1);
  });

  for (final throwsError in [false, true]) {
    testWidgets(
      'handles native share ${throwsError ? 'exception' : 'failure'}',
      (tester) async {
        final pdf = _Pdf()
          ..produce = () async => Uint8List.fromList([37, 80, 68, 70]);
        final shared = Completer<void>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, (call) async {
              shared.complete();
              if (throwsError) throw PlatformException(code: 'share_failed');
              return 0;
            });
        await _open(tester, pdf);
        await tester.tap(_buttonFinder);
        await _wait(tester, shared.future);
        await tester.pumpAndSettle();
        expect(
          find.text('Nota belum berhasil dibagikan. Silakan coba lagi.'),
          findsOneWidget,
        );
        expect(_button(tester).onPressed, isNotNull);
      },
    );
  }

  testWidgets(
    'leaving detail during generation does not share or update disposed state',
    (tester) async {
      final generation = Completer<Uint8List>();
      final pdf = _Pdf()..produce = () => generation.future;
      var shares = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            shares++;
            return 1;
          });
      await _open(tester, pdf);
      await tester.tap(_buttonFinder);
      await _wait(tester, pdf.started.future);
      await tester.pumpWidget(const SizedBox());
      generation.complete(Uint8List.fromList([37, 80, 68, 70]));
      await tester.pumpAndSettle();
      expect(shares, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

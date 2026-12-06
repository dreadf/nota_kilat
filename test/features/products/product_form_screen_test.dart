import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/core/widgets/app_text_field.dart';
import 'package:nota_kilat/core/widgets/money_text_field.dart';
import 'package:nota_kilat/features/products/models/product.dart';
import 'package:nota_kilat/features/products/screens/product_form_screen.dart';
import 'package:nota_kilat/features/products/services/product_service.dart';

const _existing = Product(
  id: 'p-1',
  nama: 'Kemeja Linen',
  harga: 189000,
  stok: 5,
);

class _Service extends ProductService {
  List<Product> rows = [];
  Future<List<Product>> Function()? load;
  Future<void> Function()? write;
  int lookups = 0;
  int creates = 0;
  int updates = 0;
  Product? saved;

  @override
  Future<List<Product>> getProducts() async {
    lookups++;
    return load == null ? rows : await load!();
  }

  Future<Product> _save(String id, String nama, int harga, int stok) async {
    saved = Product(id: id, nama: nama, harga: harga, stok: stok);
    await write?.call();
    return saved!;
  }

  @override
  Future<Product> createProduct({
    required String nama,
    required int harga,
    required int stok,
  }) {
    creates++;
    return _save('new-id', nama, harga, stok);
  }

  @override
  Future<Product> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int stok,
  }) {
    updates++;
    return _save(id, nama, harga, stok);
  }
}

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextFormField),
);
Finder get _price => find.descendant(
  of: find.byType(MoneyTextField),
  matching: find.byType(TextFormField),
);
Finder get _save => find.widgetWithText(FilledButton, 'Simpan Produk');

Future<void> _open(
  WidgetTester tester,
  _Service service, {
  Product? product,
  Size size = const Size(720, 1100),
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
                  builder: (_) =>
                      ProductFormScreen(product: product, service: service),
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
}

Future<void> _fill(WidgetTester tester, {String name = 'Kemeja Linen'}) async {
  await tester.enterText(_field('Nama produk *'), name);
  await tester.enterText(_price, '189000');
  await tester.enterText(_field('Stok awal *'), '5');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'create rejects a fresh duplicate ignoring case and extra whitespace',
    (tester) async {
      final service = _Service();
      await _open(tester, service);
      await _fill(tester, name: ' KEMEJA   linen ');
      service.rows = [_existing];
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Nama produk sudah digunakan'), findsOneWidget);
      expect(service.creates, 0);
      expect(service.updates, 0);
      expect(find.text(' KEMEJA   linen '), findsOneWidget);
      expect(find.text('189.000'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);

      await tester.enterText(
        _field('Nama produk *'),
        '  Kemeja   Linen Premium ',
      );
      await tester.pumpAndSettle();
      expect(find.text('Nama produk sudah digunakan'), findsNothing);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 2);
      expect(service.creates, 1);
      expect(service.saved!.nama, 'Kemeja Linen Premium');
      expect(service.saved!.harga, 189000);
      expect(service.saved!.stok, 5);
    },
  );

  testWidgets('unchanged name allows editing price and stock on the same ID', (
    tester,
  ) async {
    final service = _Service()..rows = [_existing];
    bool? result;
    await _open(
      tester,
      service,
      product: _existing,
      onReturn: (value) => result = value,
    );
    await tester.enterText(_price, '200000');
    await tester.enterText(_field('Stok *'), '0');
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.creates, 0);
    expect(service.updates, 1);
    expect(service.saved!.id, _existing.id);
    expect(service.saved!.nama, _existing.nama);
    expect(service.saved!.harga, 200000);
    expect(service.saved!.stok, 0);
    expect(result, isTrue);
  });

  testWidgets(
    'edit rejects another product name and can recheck the same input',
    (tester) async {
      final service = _Service()
        ..rows = [
          _existing,
          const Product(id: 'p-2', nama: 'Pashmina', harga: 79000, stok: 0),
        ];
      await _open(tester, service, product: _existing);
      await tester.enterText(_field('Nama produk *'), ' PASHMINA ');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Nama produk sudah digunakan'), findsOneWidget);
      expect(service.updates, 0);
      // The conflicting product can be removed elsewhere before retry.
      service.rows = [_existing];
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 2);
      expect(service.updates, 1);
      expect(service.saved!.id, _existing.id);
      expect(service.saved!.nama, 'PASHMINA');
    },
  );

  testWidgets(
    'required name and existing price/stock rules still block saving',
    (tester) async {
      final service = _Service();
      await _open(tester, service);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Nama produk wajib diisi'), findsOneWidget);
      expect(service.lookups, 0);
      await _fill(tester, name: '  ');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 0);
      await tester.enterText(_field('Nama produk *'), 'Kemeja');
      await tester.enterText(_price, '0');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Harga harus lebih dari 0'), findsOneWidget);
      expect(service.lookups, 0);
      await tester.enterText(_price, '189000');
      await tester.enterText(_field('Stok awal *'), '');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Stok wajib diisi'), findsOneWidget);
      expect(service.lookups, 0);
    },
  );

  for (final lookupFails in [true, false]) {
    testWidgets(
      'failure preserves inputs and allows retry (lookup: $lookupFails)',
      (tester) async {
        final service = _Service();
        if (lookupFails) {
          service.load = () async =>
              throw const ServiceException('Gagal memeriksa nama');
        } else {
          service.write = () async =>
              throw const ServiceException('Gagal menyimpan produk');
        }
        await _open(tester, service);
        await _fill(tester);
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(
          find.text(
            lookupFails ? 'Gagal memeriksa nama' : 'Gagal menyimpan produk',
          ),
          findsOneWidget,
        );
        expect(service.creates, lookupFails ? 0 : 1);
        expect(find.text('Kemeja Linen'), findsOneWidget);
        expect(find.text('189.000'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        service.load = null;
        service.write = null;
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(service.lookups, 2);
        expect(service.creates, lookupFails ? 1 : 2);
        expect(find.text('Buka form'), findsOneWidget);
      },
    );
  }

  testWidgets('unexpected error unlocks the form for retry', (tester) async {
    final service = _Service();
    service.load = () async => throw StateError('unexpected');
    await _open(tester, service);
    await _fill(tester);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(
      find.text('Gagal menyimpan produk. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(service.creates, 0);
    service.load = null;
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.creates, 1);
  });

  testWidgets(
    'save and keyboard callbacks cannot submit twice during lookup or write',
    (tester) async {
      final lookup = Completer<List<Product>>();
      final write = Completer<void>();
      final service = _Service();
      service.load = () => lookup.future;
      service.write = () => write.future;
      await _open(tester, service);
      await _fill(tester);
      final submit = tester.widget<FilledButton>(_save).onPressed!;
      final keyboardSubmit = tester
          .widget<TextField>(
            find.descendant(
              of: _field('Stok awal *'),
              matching: find.byType(TextField),
            ),
          )
          .onSubmitted!;
      submit();
      keyboardSubmit('5');
      submit();
      await tester.pump();
      expect(service.lookups, 1);
      expect(service.creates, 0);
      expect(
        tester.widget<TextFormField>(_field('Nama produk *')).enabled,
        isFalse,
      );
      expect(tester.widget<TextFormField>(_price).enabled, isFalse);
      lookup.complete([]);
      await tester.pump();
      submit();
      keyboardSubmit('5');
      expect(service.creates, 1);
      expect(service.lookups, 1);
      write.complete();
      await tester.pumpAndSettle();
      expect(find.text('Buka form'), findsOneWidget);
    },
  );

  testWidgets(
    'small screen keeps the duplicate warning readable and actions accessible',
    (tester) async {
      final service = _Service()..rows = [_existing];
      await _open(tester, service, size: const Size(320, 568));
      await _fill(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(_save);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      final error = find.text('Nama produk sudah digunakan');
      expect(error, findsOneWidget);
      await tester.ensureVisible(error);
      await tester.pumpAndSettle();
      expect(
        tester.renderObject<RenderParagraph>(error).didExceedMaxLines,
        isFalse,
      );
      await tester.ensureVisible(_save);
      expect(service.creates, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/core/services/service_exception.dart';
import 'package:nota_kilat/core/theme/theme.dart';
import 'package:nota_kilat/core/widgets/app_text_field.dart';
import 'package:nota_kilat/features/customers/models/customer.dart';
import 'package:nota_kilat/features/customers/screens/customer_form_screen.dart';
import 'package:nota_kilat/features/customers/services/customer_service.dart';

const _existing = Customer(
  id: 'c-1',
  nama: 'Nadia Putri',
  noWa: '081234567890',
);

class _Service extends CustomerService {
  List<Customer> rows = [];
  Future<List<Customer>> Function()? load;
  Future<void> Function()? write;
  int lookups = 0;
  int creates = 0;
  int updates = 0;
  String? savedId;
  String? savedName;
  String? savedPhone;
  String? savedAddress;

  @override
  Future<List<Customer>> getCustomers() async {
    lookups++;
    return load == null ? rows : await load!();
  }

  Future<Customer> _save(
    String id,
    String name,
    String phone,
    String? address,
  ) async {
    savedId = id;
    savedName = name;
    savedPhone = phone;
    savedAddress = address;
    await write?.call();
    return Customer(id: id, nama: name, noWa: phone, alamat: address);
  }

  @override
  Future<Customer> createCustomer({
    required String nama,
    required String noWa,
    String? alamat,
  }) {
    creates++;
    return _save('new-id', nama, noWa, alamat);
  }

  @override
  Future<Customer> updateCustomer({
    required String id,
    required String nama,
    required String noWa,
    String? alamat,
  }) {
    updates++;
    return _save(id, nama, noWa, alamat);
  }
}

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextFormField),
);
Finder get _save => find.widgetWithText(ElevatedButton, 'Simpan');

Future<void> _open(
  WidgetTester tester,
  _Service service, {
  Customer? customer,
  Size size = const Size(720, 1300),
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
                      CustomerFormScreen(customer: customer, service: service),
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

Future<void> _fill(
  WidgetTester tester, {
  String name = 'Nadia Putri',
  String phone = '081234567890',
}) async {
  await tester.enterText(_field('Nama pelanggan *'), name);
  await tester.enterText(_field('Nomor WhatsApp *'), phone);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'invalid phone warns before saving without silently stripping letters',
    (tester) async {
      final service = _Service();
      await _open(tester, service);
      await _fill(tester, phone: '0812abc34567890');
      expect(find.text('Nomor WhatsApp tidak valid'), findsOneWidget);
      expect(find.text('0812abc34567890'), findsOneWidget);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 0);
      expect(service.creates, 0);
      await tester.enterText(_field('Nomor WhatsApp *'), '+62 812-3456-7890');
      await tester.pumpAndSettle();
      expect(find.text('Nomor WhatsApp tidak valid'), findsNothing);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.savedPhone, '6281234567890');
      expect(service.creates, 1);
    },
  );

  testWidgets('required fields block saving', (tester) async {
    final service = _Service();
    await _open(tester, service);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(find.text('Nama pelanggan wajib diisi'), findsOneWidget);
    expect(find.text('Nomor WhatsApp wajib diisi'), findsOneWidget);
    expect(service.lookups, 0);
  });

  testWidgets(
    'duplicate name is checked fresh and shown below the name field',
    (tester) async {
      final service = _Service();
      await _open(tester, service);
      await _fill(tester, name: '  NADIA   putri ');
      // Data may change after opening the form.
      service.rows = [_existing];
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Nama pelanggan sudah digunakan'), findsOneWidget);
      expect(service.creates, 0);
      expect(find.text('  NADIA   putri '), findsOneWidget);
      await tester.enterText(_field('Nama pelanggan *'), '  Nadia   Putriani ');
      await tester.pumpAndSettle();
      expect(find.text('Nama pelanggan sudah digunakan'), findsNothing);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 2);
      expect(service.savedName, 'Nadia Putriani');
      expect(service.creates, 1);
    },
  );

  testWidgets('an unchanged name is allowed when editing the same ID', (
    tester,
  ) async {
    final service = _Service()..rows = [_existing];
    bool? result;
    await _open(
      tester,
      service,
      customer: _existing,
      onReturn: (value) => result = value,
    );
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.updates, 1);
    expect(service.creates, 0);
    expect(service.savedId, _existing.id);
    expect(service.savedPhone, '6281234567890');
    expect(result, isTrue);
  });

  testWidgets(
    'editing rejects another customer name without modifying either record',
    (tester) async {
      final service = _Service()
        ..rows = [
          _existing,
          const Customer(id: 'c-2', nama: 'Alex', noWa: '081234567891'),
        ];
      await _open(tester, service, customer: _existing);
      await tester.enterText(_field('Nama pelanggan *'), ' alex ');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text('Nama pelanggan sudah digunakan'), findsOneWidget);
      expect(service.updates, 0);
      // Same input can be rechecked if the other customer was removed elsewhere.
      service.rows = [_existing];
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(service.lookups, 2);
      expect(service.updates, 1);
      expect(service.savedName, 'alex');
    },
  );

  testWidgets('lookup failure keeps input and does not attempt a write', (
    tester,
  ) async {
    final service = _Service()
      ..load = () async => throw const ServiceException('Gagal memeriksa nama');
    await _open(tester, service);
    await _fill(tester);
    await tester.enterText(_field('Alamat (opsional)'), 'Alamat tetap ada');
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(find.text('Gagal memeriksa nama'), findsOneWidget);
    expect(service.creates, 0);
    expect(find.text('Alamat tetap ada'), findsOneWidget);
    service.load = null;
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.lookups, 2);
    expect(service.creates, 1);
    expect(service.savedAddress, 'Alamat tetap ada');
  });

  testWidgets('write failure preserves inputs and allows retry', (
    tester,
  ) async {
    final service = _Service()
      ..write = () async => throw const ServiceException('Gagal menyimpan');
    await _open(tester, service);
    await _fill(tester);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(find.text('Gagal menyimpan'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    service.write = null;
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.creates, 2);
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('lookup and write are protected against repeated submission', (
    tester,
  ) async {
    final lookup = Completer<List<Customer>>();
    final write = Completer<void>();
    final service = _Service();
    service.load = () => lookup.future;
    service.write = () => write.future;
    await _open(tester, service);
    await _fill(tester);
    final submit = tester.widget<ElevatedButton>(_save).onPressed!;
    submit();
    submit();
    await tester.pump();
    expect(service.lookups, 1);
    expect(service.creates, 0);
    expect(
      tester.widget<TextFormField>(_field('Nama pelanggan *')).enabled,
      isFalse,
    );
    expect(
      tester.widget<TextFormField>(_field('Nomor WhatsApp *')).enabled,
      isFalse,
    );
    lookup.complete([]);
    await tester.pump();
    submit();
    await tester.pump();
    expect(service.creates, 1);
    expect(service.lookups, 1);
    write.complete();
    await tester.pumpAndSettle();
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('small screen and keyboard keep errors and actions scrollable', (
    tester,
  ) async {
    final service = _Service();
    await _open(tester, service, size: const Size(360, 640));
    await _fill(tester, phone: '123');
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(_save);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    final error = find.text('Nomor WhatsApp tidak valid');
    expect(error, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(error);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(service.lookups, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a customer that no longer exists does not write', (
    tester,
  ) async {
    final service = _Service();
    bool? result;
    await _open(
      tester,
      service,
      customer: _existing,
      onReturn: (value) => result = value,
    );
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(service.updates, 0);
    expect(service.creates, 0);
    expect(find.textContaining('tidak ditemukan'), findsOneWidget);
    // `true` membuat daftar pelanggan memuat ulang.
    expect(result, isTrue);
  });
}

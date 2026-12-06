import 'package:flutter_test/flutter_test.dart';
import 'package:nota_kilat/features/customers/utils/customer_input.dart';

void main() {
  test('names ignore case and repeated whitespace when comparing', () {
    expect(CustomerInput.normalizeName('  Nadia   Putri\t '), 'Nadia Putri');
    expect(CustomerInput.nameKey(' NADIA\n PUTRI '), 'nadia putri');
    expect(CustomerInput.nameKey('Nadia Putriani'), isNot('nadia putri'));
  });

  for (final value in [
    '081234567890',
    '6281234567890',
    '+6281234567890',
    ' +62 812-3456-7890 ',
    '(0812) 3456-7890',
    '0812345678',
    '0812345678901',
  ]) {
    test('accepts Indonesian mobile format: $value', () {
      expect(CustomerInput.validateWhatsApp(value), isNull);
      expect(CustomerInput.normalizeWhatsApp(value), matches(r'^628[0-9]+$'));
    });
  }

  test('equivalent phone formats have the same stored value', () {
    for (final value in [
      '081234567890',
      '6281234567890',
      '+62 812-3456-7890',
    ]) {
      expect(CustomerInput.normalizeWhatsApp(value), '6281234567890');
    }
  });

  for (final value in [
    '123',
    '081234567',
    '08123456789012',
    '02112345678',
    '080123456789',
    '81234567890',
    '62081234567890',
    '+081234567890',
    '+1 2025550100',
    '0812abc34567890',
    '081234567890 ext 1',
    '081234/567890',
    '++6281234567890',
  ]) {
    test('rejects invalid format: $value', () {
      expect(
        CustomerInput.validateWhatsApp(value),
        'Nomor WhatsApp tidak valid',
      );
    });
  }

  test('blank phone is required', () {
    expect(CustomerInput.validateWhatsApp(null), 'Nomor WhatsApp wajib diisi');
    expect(CustomerInput.validateWhatsApp('  '), 'Nomor WhatsApp wajib diisi');
  });
}

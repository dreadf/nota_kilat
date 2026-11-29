import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/formatters.dart';
import '../../../core/utils/payment_status.dart';
import '../models/transaction.dart';

class InvoicePdfService {
  const InvoicePdfService();

  static const _green = PdfColor.fromInt(0xFF173C33);
  static const _ink = PdfColor.fromInt(0xFF20342F);
  static const _headerMuted = PdfColor.fromInt(0xFFC2D5CE);
  static const _muted = PdfColor.fromInt(0xFF647772);
  static const _line = PdfColor.fromInt(0xFFE3E9E7);
  static const _soft = PdfColor.fromInt(0xFFF4F7F6);

  static const _labelStyle = pw.TextStyle(
    fontSize: 8,
    color: _muted,
    letterSpacing: 0.25,
  );
  static const _secondaryStyle = pw.TextStyle(fontSize: 9, color: _muted);

  Future<Uint8List> generate({
    required Transaction transaction,
    required String businessName,
    required ByteData fontData,
    String? businessPhone,
    String? businessAddress,
  }) {
    final store = businessName.trim();
    final phone = businessPhone?.trim() ?? '';
    final address = businessAddress?.trim() ?? '';
    final customer = transaction.customerNama?.trim() ?? '';
    final customerPhone = transaction.customerNoWa?.trim() ?? '';
    final customerAddress = transaction.customerAlamat?.trim() ?? '';
    final notes = transaction.catatan?.trim() ?? '';
    final contact = [
      if (phone.isNotEmpty) phone,
      if (address.isNotEmpty) address,
    ].join(' · ');

    final document = pw.Document(
      title: 'Nota ${transaction.nomor}',
      author: store,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(24),
        theme: pw.ThemeData.withFont(base: pw.Font.ttf(fontData)),
        build: (_) => [
          _header(
            store: store.isEmpty ? 'NotaKilat' : store,
            contact: contact,
            transaction: transaction,
          ),
          pw.SizedBox(height: 16),
          _inset(
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('DITAGIHKAN KEPADA', style: _labelStyle),
                pw.SizedBox(height: 5),
                _emphasis(
                  customer.isEmpty ? 'Pelanggan' : customer,
                  fontSize: 12,
                ),
                if (customerPhone.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(customerPhone, style: _secondaryStyle),
                ],
                if (customerAddress.isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(customerAddress, style: _secondaryStyle),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          _inset(pw.Divider(color: _line)),
          _inset(_items(transaction)),
          pw.SizedBox(height: 8),
          _inset(_summary(transaction)),
          if (notes.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _inset(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(9),
                decoration: pw.BoxDecoration(
                  color: _soft,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('CATATAN', style: _labelStyle),
                    pw.SizedBox(height: 4),
                    pw.Text(notes, style: _secondaryStyle),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _header({
    required String store,
    required String contact,
    required Transaction transaction,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: const pw.BoxDecoration(
        color: _green,
        borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(13)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _emphasis(
                      store.toUpperCase(),
                      fontSize: 16,
                      color: PdfColors.white,
                    ),
                    if (contact.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        contact,
                        style: const pw.TextStyle(
                          color: _headerMuted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              _receiptIcon(),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: const PdfColor.fromInt(0xFF4C6A61)),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _headerValue('Nomor invoice', transaction.nomor),
              ),
              pw.SizedBox(width: 12),
              _headerValue(
                'Tanggal',
                formatTanggal(transaction.tanggal),
                alignRight: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _headerValue(
    String label,
    String value, {
    bool alignRight = false,
  }) {
    return pw.Column(
      crossAxisAlignment: alignRight
          ? pw.CrossAxisAlignment.end
          : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8, color: _headerMuted),
        ),
        pw.SizedBox(height: 4),
        _emphasis(value, color: PdfColors.white),
      ],
    );
  }

  pw.Widget _items(Transaction transaction) {
    return pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(0.6),
        2: pw.FlexColumnWidth(1.4),
      },
      border: const pw.TableBorder(bottom: pw.BorderSide(color: _line)),
      children: [
        pw.TableRow(
          repeat: true,
          children: [
            _cell(pw.Text('PRODUK', style: _labelStyle)),
            _cell(
              pw.Text(
                'QTY',
                style: _labelStyle,
                textAlign: pw.TextAlign.center,
              ),
            ),
            _cell(
              pw.Text(
                'SUBTOTAL',
                style: _labelStyle,
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
        for (final item in transaction.items)
          pw.TableRow(
            children: [
              _cell(
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _emphasis(item.namaProduk),
                    pw.SizedBox(height: 3),
                    pw.Text(formatRupiah(item.harga), style: _secondaryStyle),
                  ],
                ),
              ),
              _cell(
                pw.Text(
                  '${item.qty}',
                  style: const pw.TextStyle(fontSize: 10, color: _ink),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              _cell(
                _emphasis(
                  formatRupiah(item.subtotal),
                  align: pw.TextAlign.right,
                ),
              ),
            ],
          ),
      ],
    );
  }

  pw.Widget _summary(Transaction transaction) {
    final (label, color, background) = switch (transaction.status) {
      PaymentStatus.unpaid => (
        'Belum Dibayar',
        const PdfColor.fromInt(0xFFA52E27),
        const PdfColor.fromInt(0xFFFFF0EF),
      ),
      PaymentStatus.partiallyPaid => (
        'Dibayar Sebagian',
        const PdfColor.fromInt(0xFF865600),
        const PdfColor.fromInt(0xFFFFF4D9),
      ),
      PaymentStatus.paid => (
        'Lunas',
        const PdfColor.fromInt(0xFF12654C),
        const PdfColor.fromInt(0xFFE4F4EB),
      ),
    };

    return pw.Container(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _amount('Subtotal', transaction.subtotal),
          if (transaction.diskon > 0) _amount('Diskon', -transaction.diskon),
          _amount('Total transaksi', transaction.total, bold: true),
          _amount('Sudah dibayar', -transaction.dibayar, color: _green),
          pw.Divider(color: _line),
          _amount('Sisa tagihan', transaction.sisa, bold: true, size: 14),
          pw.SizedBox(height: 4),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: pw.BoxDecoration(
                color: background,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: _emphasis(label, fontSize: 8, color: color),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _amount(
    String label,
    int amount, {
    bool bold = false,
    double size = 10,
    PdfColor color = _muted,
  }) {
    final style = pw.TextStyle(color: color, fontSize: size);
    final formatted = formatRupiah(amount);

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: bold
                ? _emphasis(label, fontSize: size)
                : pw.Text(label, style: style),
          ),
          pw.SizedBox(width: 10),
          bold
              ? _emphasis(formatted, fontSize: size)
              : pw.Text(formatted, style: style),
        ],
      ),
    );
  }

  pw.Widget _inset(pw.Widget child) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 14),
    child: child,
  );

  pw.Widget _cell(pw.Widget child) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 6),
    child: child,
  );

  // The bundled variable font loads at its regular weight in this PDF library.
  pw.Widget _emphasis(
    String text, {
    double fontSize = 10,
    PdfColor color = _ink,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.CustomPaint(
      painter: (canvas, _) {
        canvas
          ..setStrokeColor(color)
          ..setLineWidth(fontSize * 0.029);
      },
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: fontSize,
          color: color,
          renderingMode: PdfTextRenderingMode.fillAndStroke,
        ),
      ),
    );
  }

  pw.Widget _receiptIcon() {
    return pw.CustomPaint(
      size: const PdfPoint(15, 20),
      painter: (canvas, _) {
        canvas
          ..setStrokeColor(PdfColors.white)
          ..setLineWidth(1.2)
          ..moveTo(2, 1)
          ..lineTo(2, 19)
          ..lineTo(13, 19)
          ..lineTo(13, 1)
          ..lineTo(10, 3)
          ..lineTo(7.5, 1)
          ..lineTo(5, 3)
          ..lineTo(2, 1)
          ..strokePath()
          ..moveTo(5, 14)
          ..lineTo(10, 14)
          ..moveTo(5, 11)
          ..lineTo(10, 11)
          ..moveTo(5, 8)
          ..lineTo(9, 8)
          ..strokePath();
      },
    );
  }
}
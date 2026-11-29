import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_badge.dart';
import '../../profile/models/business_profile.dart';
import '../models/transaction.dart';

class TransactionInvoice extends StatelessWidget {
  const TransactionInvoice({
    super.key,
    required this.transaction,
    required this.business,
  });

  final Transaction transaction;
  final BusinessProfile? business;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storeName = business?.namaUsaha.trim() ?? '';
    final contact = [
      if (business?.noWa?.trim().isNotEmpty ?? false) business!.noWa!.trim(),
      if (business?.alamatUsaha?.trim().isNotEmpty ?? false)
        business!.alamatUsaha!.trim(),
    ].join(' · ');
    final notes = transaction.catatan?.trim() ?? '';
    final customer = transaction.customerNama?.trim() ?? '';
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w400,
    );
    final headingStyle = theme.textTheme.titleSmall?.copyWith(
      color: colors.onSurface,
      fontWeight: FontWeight.w700,
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: colors.onSurface.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: const Color(0xFF173C33),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            storeName.isEmpty
                                ? 'NotaKilat'
                                : storeName.toUpperCase(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (contact.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              contact,
                              style: labelStyle?.copyWith(
                                color: colors.onPrimary.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.receipt_long_outlined, color: colors.onPrimary),
                  ],
                ),
                Divider(
                  height: 30,
                  color: colors.onPrimary.withValues(alpha: 0.15),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _headerValue(
                        context,
                        'Nomor invoice',
                        transaction.nomor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _headerValue(
                        context,
                        'Tanggal',
                        formatTanggal(transaction.tanggal),
                        alignRight: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('DITAGIHKAN KEPADA', style: labelStyle),
                const SizedBox(height: 8),
                Text(
                  customer.isEmpty ? 'Pelanggan' : customer,
                  style: headingStyle,
                ),
                for (final value in [
                  transaction.customerNoWa,
                  transaction.customerAlamat,
                ])
                  if (value?.trim().isNotEmpty ?? false) ...[
                    const SizedBox(height: 4),
                    Text(value!.trim(), style: labelStyle),
                  ],
                Divider(height: 32, color: colors.outline),
                Table(
                  columnWidths: const {
                    0: FlexColumnWidth(3),
                    1: FlexColumnWidth(0.6),
                    2: FlexColumnWidth(1.6),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.top,
                  children: [
                    TableRow(
                      children: [
                        Text('PRODUK', style: labelStyle),
                        Text(
                          'QTY',
                          style: labelStyle,
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          'SUBTOTAL',
                          style: labelStyle,
                          textAlign: TextAlign.end,
                        ),
                      ],
                    ),
                    for (final item in transaction.items)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 14, 8, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.namaProduk,
                                  style: headingStyle?.copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  formatRupiah(item.harga),
                                  style: labelStyle,
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Text(
                              '${item.qty}',
                              textAlign: TextAlign.center,
                              style: labelStyle,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Text(
                              formatRupiah(item.subtotal),
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (transaction.items.isEmpty) ...[
                  const SizedBox(height: 14),
                  Text('Tidak ada item transaksi.', style: labelStyle),
                ],
                Divider(height: 32, color: colors.outline),
                _amount(context, 'Subtotal', transaction.subtotal),
                if (transaction.diskon > 0)
                  _amount(
                    context,
                    'Diskon',
                    transaction.diskon,
                    negative: true,
                  ),
                _amount(
                  context,
                  'Total transaksi',
                  transaction.total,
                  bold: true,
                ),
                _amount(
                  context,
                  'Sudah dibayar',
                  transaction.dibayar,
                  negative: true,
                  color: colors.primary,
                ),
                Divider(height: 20, color: colors.outline),
                _amount(
                  context,
                  'Sisa tagihan',
                  transaction.sisa,
                  bold: true,
                  size: 16,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: StatusBadge(status: transaction.status),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CATATAN', style: labelStyle),
                        const SizedBox(height: 4),
                        Text(notes, style: labelStyle),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerValue(
    BuildContext context,
    String label,
    String value, {
    bool alignRight = false,
  }) {
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onPrimary;
    return Column(
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: foreground.withValues(alpha: 0.65),
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: alignRight ? TextAlign.end : TextAlign.start,
          style: theme.textTheme.labelSmall?.copyWith(color: foreground),
        ),
      ],
    );
  }

  Widget _amount(
    BuildContext context,
    String label,
    int value, {
    bool negative = false,
    bool bold = false,
    double size = 12,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color:
          color ??
          (bold
              ? theme.colorScheme.onSurface
              : theme.colorScheme.onSurfaceVariant),
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontSize: size,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${negative ? '-' : ''}${formatRupiah(value)}',
              textAlign: TextAlign.end,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

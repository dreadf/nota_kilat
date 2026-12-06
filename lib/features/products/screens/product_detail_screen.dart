import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../transactions/models/transaction.dart';
import '../../transactions/services/transaction_service.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/add_stock_dialog.dart';

/// Detail satu produk: harga, stok, transaksi terbaru, dan aksi
/// tambah stok, ubah, serta hapus.
///
/// Dibuka lewat `AppRoutes.productDetail` dengan `arguments: Product`.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
    this.service = const ProductService(),
    this.transactionService = const TransactionService(),
  });

  /// Produk yang dipilih dari daftar. Dimuat ulang dari database saat dibuka.
  final Product product;
  final ProductService service;
  final TransactionService transactionService;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _DetailData {
  const _DetailData(this.product, this.transactions);

  final Product product;
  final List<Transaction> transactions;
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<_DetailData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DetailData> _load() async {
    final product = await widget.service.getProduct(widget.product.id);
    final transactions = await widget.transactionService.getByProduct(
      product.id,
      limit: 10,
    );
    return _DetailData(product, transactions);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addStock(Product product) async {
    final jumlah = await AddStockDialog.show(context);
    if (jumlah == null || !mounted) return;
    try {
      await widget.service.addStock(product.id, jumlah);
      if (!mounted) return;
      _showMessage('Stok bertambah $jumlah');
      _reload();
    } on ServiceException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  Future<void> _edit(Product product) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.editProduct,
      arguments: product,
    );
    if (mounted) _reload();
  }

  Future<void> _delete(Product product) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Hapus Produk?',
      message:
          'Produk "${product.nama}" akan dihapus. '
          'Riwayat penjualan sebelumnya tetap tersimpan.',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.service.deleteProduct(product.id);
      if (!mounted) return;
      Navigator.pop(context);
    } on ServiceException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: FutureBuilder<_DetailData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final data = snapshot.data!;
          return _buildContent(context, data);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, _DetailData data) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final product = data.product;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'NAMA PRODUK',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                product.nama,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _InfoBox(
                      label: 'Harga jual',
                      value: formatRupiah(product.harga),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoBox(
                      label: 'Stok tersedia',
                      value: '${product.stok} pcs',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _addStock(product),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Stok'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Transaksi terbaru',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (data.transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Belum ada transaksi untuk produk ini.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          Material(
            color: colors.surfaceContainer,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.outline),
            ),
            child: Column(
              children: [
                for (final trx in data.transactions)
                  ListTile(
                    title: Text(
                      trx.customerNama ?? '-',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${trx.nomor} · ${formatTanggal(trx.tanggal)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colors.onSurfaceVariant,
                    ),
                    onTap: () async {
                      await Navigator.pushNamed(
                        context,
                        AppRoutes.transactionDetail,
                        arguments: trx.id,
                      );
                      if (mounted) _reload();
                    },
                  ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _edit(product),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: colors.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Edit Produk'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: () => _delete(product),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.errorContainer,
                  foregroundColor: colors.onErrorContainer,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Hapus'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

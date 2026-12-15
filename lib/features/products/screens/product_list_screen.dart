import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/search_field.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';

/// Tab Produk: daftar produk dengan pencarian.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key, this.service = const ProductService()});

  final ProductService service;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late Future<List<Product>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = widget.service.getProducts();
  }

  void _reload() {
    // Harus pakai blok {}. Dengan =>, closure mengembalikan Future dan
    // setState() melempar error sebelum layar sempat digambar ulang.
    setState(() {
      _future = widget.service.getProducts();
    });
  }

  /// Membuka layar lain, lalu memuat ulang daftar saat kembali
  /// (produk bisa saja baru ditambah, diubah, atau dihapus).
  Future<void> _open(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Produk',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(message: 'Memuat produk...');
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }

          final all = snapshot.data ?? const <Product>[];
          if (all.isEmpty) {
            return EmptyView(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada produk',
              message: 'Tambahkan produk pertamamu untuk mulai mencatat stok.',
              actionLabel: 'Tambah Produk',
              onAction: () => _open(AppRoutes.createProduct),
            );
          }

          final q = _query.trim().toLowerCase();
          final shown = q.isEmpty
              ? all
              : all.where((p) => p.nama.toLowerCase().contains(q)).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SearchField(
                  hint: 'Cari nama produk...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${shown.length} produk',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _open(AppRoutes.createProduct),
                      child: Text(
                        '+ Tambah Produk',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? Center(
                        child: Text(
                          'Produk tidak ditemukan',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => ProductCard(
                          product: shown[i],
                          onTap: () => _open(
                            AppRoutes.productDetail,
                            arguments: shown[i],
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../models/customer.dart';
import '../services/customer_service.dart';
import '../widgets/customer_card.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key, this.service = const CustomerService()});

  final CustomerService service;

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  late Future<List<Customer>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = widget.service.getCustomers();
  }

  void _reload() {
    // Harus pakai blok {}. Dengan =>, closure mengembalikan Future dan
    // setState() melempar error sebelum layar sempat digambar ulang.
    setState(() {
      _future = widget.service.getCustomers();
    });
  }

  // Rute didaftarkan sebagai MaterialPageRoute<void>, jadi pushNamed tidak
  // boleh diberi tipe <bool>. Hasilnya dibaca sebagai dynamic.
  Future<void> _openCreateCustomer() async {
    final saved = await Navigator.pushNamed(context, AppRoutes.createCustomer);

    if (saved == true && mounted) _reload();
  }

  Future<void> _openDetail(Customer customer) async {
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.customerDetail,
      arguments: customer,
    );

    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Pelanggan',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: FutureBuilder<List<Customer>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(message: 'Memuat pelanggan...');
          }
          if (snapshot.hasError) {
            return ErrorView(
              title: 'Gagal memuat pelanggan',
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }

          final all = snapshot.data ?? const <Customer>[];
          final q = _query.trim().toLowerCase();
          final shown = q.isEmpty
              ? all
              : all
                    .where(
                      (c) =>
                          c.nama.toLowerCase().contains(q) ||
                          c.noWa.contains(q),
                    )
                    .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau WhatsApp...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${shown.length} pelanggan',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    TextButton(
                      onPressed: _openCreateCustomer,
                      child: const Text(
                        '+ Tambah Pelanggan',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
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
                          all.isEmpty
                              ? 'Belum ada pelanggan'
                              : 'Pelanggan tidak ditemukan',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => CustomerCard(
                          customer: shown[i],
                          onTap: () => _openDetail(shown[i]),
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

import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/search_field.dart';
import '../models/transaction.dart';
import '../services/transaction_service.dart';
import '../widgets/transaction_card.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({
    super.key,
    this.service = const TransactionService(),
  });

  final TransactionService service;

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  late Future<List<Transaction>> _future;
  final _searchController = TextEditingController();
  String _query = '';
  PaymentStatus? _status;

  @override
  void initState() {
    super.initState();
    _future = widget.service.getTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = widget.service.getTransactions();

    setState(() {
      _future = future;
    });

    try {
      await future;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _openDetail(String id) async {
    await Navigator.pushNamed<void>(
      context,
      AppRoutes.transactionDetail,
      arguments: id,
    );

    if (mounted) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'Transaksi',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: FutureBuilder<List<Transaction>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: LoadingView(message: 'Memuat transaksi...'),
              );
            }

            if (snapshot.hasError) {
              final error = snapshot.error;

              return SingleChildScrollView(
                child: ErrorView(
                  title: 'Gagal memuat transaksi',
                  message: error is ServiceException
                      ? error.message
                      : 'Transaksi belum bisa dimuat. Silakan coba lagi.',
                  onRetry: _reload,
                ),
              );
            }

            final all = snapshot.data ?? const <Transaction>[];
            final query = _query.trim().toLowerCase();

            final shown = all.where((transaction) {
              final matchesQuery =
                  transaction.nomor.toLowerCase().contains(query) ||
                  (transaction.customerNama ?? '').toLowerCase().contains(
                    query,
                  );

              return matchesQuery &&
                  (_status == null || transaction.status == _status);
            }).toList();

            return RefreshIndicator(
              onRefresh: _reload,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SearchField(
                            controller: _searchController,
                            hint: 'Cari nomor atau pelanggan...',
                            onChanged: (value) {
                              setState(() => _query = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${shown.length} transaksi',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () async {
                                        final saved =
                                            await Navigator.pushNamed<bool>(
                                          context,
                                          AppRoutes.createTransaction,
                                        );

                                        if (saved == true) {
                                          await _reload();
                                        }
                                      },
                                      child: const Text(
                                        '+ Tambah Transaksi',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _filter('Semua', null),
                                _filter(
                                  'Belum Dibayar',
                                  PaymentStatus.unpaid,
                                ),
                                _filter(
                                  'Dibayar Sebagian',
                                  PaymentStatus.partiallyPaid,
                                ),
                                _filter('Lunas', PaymentStatus.paid),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (shown.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyView(
                        icon: Icons.receipt_long_outlined,
                        title: all.isEmpty
                            ? 'Belum ada transaksi'
                            : 'Transaksi tidak ditemukan',
                        message: all.isEmpty
                            ? 'Transaksi yang tersimpan akan tampil di sini.'
                            : 'Coba kata pencarian atau filter status lainnya.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverList.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (_, index) => TransactionCard(
                          transaction: shown[index],
                          onTap: () => _openDetail(shown[index].id),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _filter(String label, PaymentStatus? status) {
    final colors = Theme.of(context).colorScheme;
    final selected = _status == status;

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        selectedColor: colors.primary,
        backgroundColor: colors.surfaceContainer,
        labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: selected ? colors.onPrimary : colors.onSurfaceVariant,
        ),
        side: BorderSide(
          color: selected ? colors.primary : colors.outline,
        ),
        shape: const StadiumBorder(),
        onSelected: (_) => setState(() => _status = status),
      ),
    );
  }
}
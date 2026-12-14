import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../transactions/models/transaction.dart';
import '../../transactions/services/transaction_service.dart';
import '../models/customer.dart';
import '../services/customer_service.dart';

class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customer,
    this.transactionService = const TransactionService(),
    this.customerService = const CustomerService(),
    this.onBack,
    this.onAddTransaction,
    this.onWhatsApp,
    this.onEdit,
  });

  final Customer customer;
  final TransactionService transactionService;
  final CustomerService customerService;
  final VoidCallback? onBack;
  final VoidCallback? onAddTransaction;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onEdit;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late Future<List<Transaction>> _future;

  // Mencegah ketukan ganda dan keluar layar selagi penghapusan berjalan.
  bool _deleting = false;

  Customer get customer => widget.customer;

  @override
  void initState() {
    super.initState();
    _future = widget.transactionService.getByCustomer(customer.id);
  }

  void _reload() {
    setState(() {
      _future = widget.transactionService.getByCustomer(customer.id);
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openWhatsApp() async {
    final phone = customer.noWa.replaceAll(RegExp(r'[^0-9]'), '');
    final normalizedPhone = phone.startsWith('0')
        ? '62${phone.substring(1)}'
        : phone.startsWith('62')
        ? phone
        : '62$phone';

    final uri = Uri.parse(
      'https://wa.me/$normalizedPhone?text=${Uri.encodeComponent('Halo ${customer.nama}, saya ingin menghubungi Anda terkait pesanan.')}',
    );

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) _showMessage('Tidak dapat membuka WhatsApp');
    } catch (_) {
      _showMessage('Terjadi kesalahan saat membuka WhatsApp');
    }
  }

  Future<void> _addTransaction() async {
    await Navigator.pushNamed(
      context,
      AppRoutes.createTransaction,
      arguments: customer,
    );
    if (mounted) _reload();
  }

  Future<void> _openTransaction(Transaction transaction) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.transactionDetail,
      arguments: transaction.id,
    );
    if (mounted) _reload();
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Hapus Pelanggan?',
      message:
          'Pelanggan "${customer.nama}" akan dihapus. '
          'Tindakan ini tidak dapat dibatalkan.',
    );
    if (!confirmed || !mounted || _deleting) return;

    setState(() => _deleting = true);
    try {
      await widget.customerService.deleteCustomer(customer.id);
      if (!mounted) return;
      _showMessage('Pelanggan dihapus');
      // `true` membuat daftar pelanggan memuat ulang.
      Navigator.pop(context, true);
    } on ServiceException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showMessage(e.message);
      // Bisa jadi ada transaksi baru, jadi riwayat dimuat ulang.
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: AbsorbPointer(absorbing: _deleting, child: _screen(context)),
    );
  }

  Widget _screen(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                _header(context),
                Expanded(
                  child: FutureBuilder<List<Transaction>>(
                    future: _future,
                    builder: (context, snapshot) {
                      final loading =
                          snapshot.connectionState != ConnectionState.done;
                      final error = snapshot.error;
                      final transactions = snapshot.data ?? const [];

                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _profileCard(
                              transactions: loading || error != null
                                  ? null
                                  : transactions,
                            ),
                            const SizedBox(height: 32),
                            Row(
                              children: [
                                Expanded(
                                  child: _actionButton(
                                    label: 'Transaksi',
                                    icon: Icons.add,
                                    filled: true,
                                    onPressed:
                                        widget.onAddTransaction ??
                                        _addTransaction,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _actionButton(
                                    label: 'WhatsApp',
                                    icon: Icons.phone_outlined,
                                    filled: false,
                                    onPressed:
                                        widget.onWhatsApp ?? _openWhatsApp,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 36),
                            const Text(
                              'Riwayat transaksi',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _history(loading, error, transactions),
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              height: 68,
                              child: OutlinedButton(
                                onPressed: widget.onEdit,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.ink,
                                  side: const BorderSide(
                                    color: Color(0xFFDCE6E1),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  backgroundColor: AppColors.surface,
                                ),
                                child: const Text(
                                  'Edit Pelanggan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            // Hanya kalau riwayat sudah pasti kosong.
                            if (!loading &&
                                error == null &&
                                transactions.isEmpty) ...[
                              const SizedBox(height: 16),
                              _deleteButton(),
                            ],
                            if (transactions.isNotEmpty) ...[
                              const SizedBox(height: 28),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.warningBg,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Text(
                                  'Pelanggan tidak dapat dihapus karena memiliki transaksi.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.warningText,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _deleteButton() {
    return SizedBox(
      width: double.infinity,
      height: 68,
      child: OutlinedButton(
        onPressed: _deleting ? null : _delete,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          backgroundColor: AppColors.surface,
        ),
        child: Text(
          _deleting ? 'Menghapus...' : 'Hapus Pelanggan',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAF0ED))),
      ),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            elevation: 1,
            borderRadius: BorderRadius.circular(18),
            child: IconButton(
              onPressed: widget.onBack ?? () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_ios_new, size: 21),
              color: AppColors.ink,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
            ),
          ),
          const SizedBox(width: 20),
          const Text(
            'Detail Pelanggan',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// [transactions] null berarti data belum tersedia (memuat atau gagal).
  Widget _profileCard({required List<Transaction>? transactions}) {
    final outstanding = transactions?.fold<int>(0, (sum, t) => sum + t.sisa);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE6EEEA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: const Color(0xFFE5F2EE),
            child: Text(
              customer.inisial,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 27,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            customer.nama,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            customer.noWa,
            style: const TextStyle(color: AppColors.muted, fontSize: 18),
          ),
          if (customer.alamat != null && customer.alamat!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              customer.alamat!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 16),
            ),
          ],
          const SizedBox(height: 30),
          const Divider(color: Color(0xFFEAF0ED), height: 1),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _stat(
                  label: 'Belum lunas',
                  value: outstanding == null ? '-' : formatRupiah(outstanding),
                  valueColor: (outstanding ?? 0) > 0
                      ? AppColors.danger
                      : AppColors.ink,
                ),
              ),
              Container(width: 1, height: 62, color: const Color(0xFFE5ECE8)),
              Expanded(
                child: _stat(
                  label: 'Transaksi',
                  value: transactions == null ? '-' : '${transactions.length}',
                  valueColor: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 16),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required bool filled,
    VoidCallback? onPressed,
  }) {
    final color = filled ? Colors.white : AppColors.primary;
    return SizedBox(
      height: 68,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: color, size: 23),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          elevation: filled ? 2 : 0,
          backgroundColor: filled ? AppColors.primary : AppColors.primarySoft,
          foregroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _history(bool loading, Object? error, List<Transaction> transactions) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LoadingView(message: 'Memuat riwayat...'),
      );
    }
    if (error != null) {
      return ErrorView(
        title: 'Gagal memuat riwayat',
        message: error.toString(),
        onRetry: _reload,
      );
    }
    if (transactions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Belum ada transaksi',
            style: TextStyle(color: AppColors.muted, fontSize: 16),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final transaction in transactions) ...[
          _transactionCard(transaction),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _transactionCard(Transaction transaction) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _openTransaction(transaction),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE6EEEA)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.nomor,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${formatTanggal(transaction.tanggal)} · ${formatRupiah(transaction.total)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              StatusBadge(status: transaction.status),
            ],
          ),
        ),
      ),
    );
  }
}

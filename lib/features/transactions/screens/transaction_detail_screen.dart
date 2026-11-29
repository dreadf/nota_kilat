import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../profile/services/profile_service.dart';
import '../models/payment.dart';
import '../models/transaction.dart';
import '../services/invoice_pdf_service.dart';
import '../services/payment_service.dart';
import '../services/transaction_service.dart';
import '../widgets/transaction_invoice.dart';
import '../widgets/payment_sheet.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.service = const TransactionService(),
    this.profileService = const ProfileService(),
    this.pdfService = const InvoicePdfService(),
    this.paymentService = const PaymentService(),
  });

  final String transactionId;
  final TransactionService service;
  final ProfileService profileService;
  final InvoicePdfService pdfService;
  final PaymentService paymentService;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Future<Transaction?> _future;
  final _shareButtonKey = GlobalKey();
  bool _sharing = false;
  bool _confirmingDelete = false;
  bool _deleting = false;
  bool _recordingPayment = false;
  bool _loadingPayment = false;
  String? _deletingPaymentId;

  bool get _busy =>
      _sharing ||
      _confirmingDelete ||
      _deleting ||
      _recordingPayment ||
      _deletingPaymentId != null;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Transaction?> _load() async {
    if (widget.transactionId.trim().isEmpty) return null;
    try {
      return await widget.service.getTransaction(widget.transactionId);
    } on ServiceException catch (error) {
      // Service mempertahankan pesan, tetapi tidak menyertakan kode PostgREST.
      const missingMessages = {
        'Cannot coerce the result to a single JSON object',
        'JSON object requested, multiple (or no) rows returned',
        'Transaksi tidak ditemukan',
      };
      if (missingMessages.contains(error.message)) return null;
      rethrow;
    }
  }

  Future<void> _shareInvoice(Transaction transaction) async {
    if (_busy) return;
    final box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final bounds = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _sharing = true);
    try {
      final business = widget.profileService.current();
      final font = await rootBundle.load('assets/fonts/PlusJakartaSans.ttf');
      if (!mounted) return;
      final bytes = await widget.pdfService.generate(
        transaction: transaction,
        businessName: business?.namaUsaha ?? 'NotaKilat',
        businessPhone: business?.noWa,
        businessAddress: business?.alamatUsaha,
        fontData: font,
      );
      if (!mounted) return;
      final number = transaction.nomor.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      final shared = await Printing.sharePdf(
        bytes: bytes,
        filename: 'nota-$number.pdf',
        bounds: bounds,
      );
      if (!shared) _showShareError();
    } catch (_) {
      _showShareError();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _openPaymentSheet() async {
    if (_busy) return;
    setState(() {
      _recordingPayment = true;
      _loadingPayment = true;
    });
    try {
      final transaction = await _load();
      if (!mounted) return;
      setState(() {
        _future = Future.value(transaction);
        _loadingPayment = false;
      });
      if (transaction == null) return;
      if (transaction.sisa <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi sudah tidak memiliki sisa tagihan.'),
          ),
        );
        return;
      }
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => PaymentSheet(
          transaction: transaction,
          service: widget.paymentService,
        ),
      );
      if (mounted && saved == true) _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ServiceException
                ? error.message
                : 'Data pembayaran belum bisa dimuat. Silakan coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _recordingPayment = false;
          _loadingPayment = false;
        });
      }
    }
  }

  Future<void> _deletePayment(Payment payment) async {
    if (_busy) return;
    setState(() => _confirmingDelete = true);
    try {
      final confirmed = await ConfirmDeleteDialog.show(
        context,
        title: 'Hapus pembayaran?',
        message:
            'Hapus pembayaran ${formatRupiah(payment.nominal)} '
            'tanggal ${formatTanggal(payment.tanggal)}? '
            'Sisa tagihan akan dihitung ulang.',
      );
      if (!mounted || !confirmed) return;
      setState(() {
        _confirmingDelete = false;
        _deletingPaymentId = payment.id;
      });
      await widget.paymentService.deletePayment(payment.id);
      if (!mounted) return;
      final future = _load();
      setState(() {
        _future = future;
      });
      try {
        await future;
      } catch (_) {
        // Error pemuatan ulang ditampilkan oleh FutureBuilder.
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ServiceException
                ? error.message
                : 'Pembayaran belum bisa dihapus. Silakan coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _confirmingDelete = false;
          _deletingPaymentId = null;
        });
      }
    }
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    if (_busy) return;
    setState(() => _confirmingDelete = true);
    var deleted = false;
    try {
      final confirmed = await ConfirmDeleteDialog.show(
        context,
        title: 'Hapus transaksi?',
        message:
            'Transaksi ${transaction.nomor}, item, dan seluruh pembayarannya '
            'akan dihapus. Stok produk akan dikembalikan. '
            'Tindakan ini tidak dapat dibatalkan.',
      );
      if (!mounted || !confirmed) return;
      setState(() {
        _confirmingDelete = false;
        _deleting = true;
      });
      await widget.service.deleteTransaction(transaction.id);
      deleted = true;
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop<void>();
      } else {
        navigator.pushReplacementNamed<void, void>(AppRoutes.transactions);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ServiceException
                ? error.message
                : 'Transaksi belum bisa dihapus. Silakan coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted && !deleted) {
        setState(() {
          _confirmingDelete = false;
          _deleting = false;
        });
      }
    }
  }

  void _showShareError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nota belum berhasil dibagikan. Silakan coba lagi.'),
      ),
    );
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return FutureBuilder<Transaction?>(
      future: _future,
      builder: (context, snapshot) {
        final transaction =
            snapshot.connectionState == ConnectionState.done &&
                !snapshot.hasError
            ? snapshot.data
            : null;
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _deleting || _deletingPaymentId != null
                  ? null
                  : () => Navigator.maybePop(context),
              icon: const Icon(Icons.chevron_left),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (transaction != null)
                  Text(
                    transaction.nomor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                Text(
                  'Detail Transaksi',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          body: PopScope(
            canPop: !_deleting && _deletingPaymentId == null,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: _content(snapshot, transaction),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content(
    AsyncSnapshot<Transaction?> snapshot,
    Transaction? transaction,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const LoadingView(message: 'Memuat detail transaksi...');
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return ErrorView(
        title: 'Gagal memuat detail transaksi',
        message: error is ServiceException
            ? error.message
            : 'Detail transaksi belum bisa dimuat. Silakan coba lagi.',
        onRetry: _reload,
      );
    }
    if (transaction == null) {
      return const EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'Transaksi tidak ditemukan',
        message: 'Transaksi ini sudah tidak tersedia atau tidak dapat diakses.',
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final payments = [...transaction.payments]
      ..sort((a, b) {
        final byDate = b.tanggal.compareTo(a.tanggal);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TransactionInvoice(
          transaction: transaction,
          business: widget.profileService.current(),
        ),
        if (payments.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Riwayat pembayaran',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final payment in payments)
            Card(
              key: ValueKey('payment-${payment.id}'),
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              color: colors.surfaceContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: colors.outline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.check, color: colors.primary, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatRupiah(payment.nominal),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            formatTanggal(payment.tanggal),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus pembayaran',
                      color: colors.error,
                      onPressed: _busy ? null : () => _deletePayment(payment),
                      icon: _deletingPaymentId == payment.id
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline, size: 18),
                    ),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        if (transaction.status != PaymentStatus.paid) ...[
          FilledButton.icon(
            onPressed: _busy ? null : _openPaymentSheet,
            icon: _loadingPayment
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.account_balance_wallet_outlined, size: 18),
            label: const Text('Catat Pembayaran'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              disabledBackgroundColor: colors.primary.withValues(alpha: 0.5),
              disabledForegroundColor: colors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                key: _shareButtonKey,
                onPressed: _busy ? null : () => _shareInvoice(transaction),
                icon: _sharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_outlined, size: 18),
                label: const Text('Bagikan Nota', textAlign: TextAlign.center),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.secondaryContainer,
                  foregroundColor: colors.primary,
                  disabledBackgroundColor: colors.secondaryContainer,
                  disabledForegroundColor: colors.primary.withValues(
                    alpha: 0.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _deleteTransaction(transaction),
                icon: _deleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: colors.errorContainer,
                  foregroundColor: colors.onErrorContainer,
                  disabledBackgroundColor: colors.errorContainer,
                  disabledForegroundColor: colors.onErrorContainer.withValues(
                    alpha: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

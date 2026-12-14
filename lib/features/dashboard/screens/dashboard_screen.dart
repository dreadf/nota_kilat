import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/services/service_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/main_shell.dart';
import '../../transactions/models/transaction.dart';
import '../../transactions/services/transaction_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.preview = false,
    this.businessName = 'Dashboard',
  });

  final bool preview;
  final String businessName;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _service = TransactionService();

  static const _previewTransactions = [
    _DashboardTransaction(
      invoice: 'INV-2025-0028',
      customer: 'Nadia Putri',
      date: '28 Mei 2025',
      total: 437000,
      remaining: 237000,
      daysUntilDue: -2,
    ),
    _DashboardTransaction(
      invoice: 'INV-2025-0027',
      customer: 'Siti Rahma',
      date: '27 Mei 2025',
      total: 318000,
      remaining: 318000,
      daysUntilDue: 3,
    ),
    _DashboardTransaction(
      invoice: 'INV-2025-0026',
      customer: 'Maya Lestari',
      date: '26 Mei 2025',
      total: 130000,
      remaining: 130000,
    ),
  ];

  late Future<List<Transaction>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    if (!widget.preview) {
      _transactionsFuture = _service.getTransactions();
    }
  }

  void _reload() {
    setState(() {
      _transactionsFuture = _service.getTransactions();
    });
  }

  Future<void> _openTransactionRoute(
    BuildContext context,
    String route, {
    Object? arguments,
  }) async {
    await Navigator.pushNamed<void>(context, route, arguments: arguments);
    if (mounted && !widget.preview) _reload();
  }

  Future<void> _openDetail(
    BuildContext context,
    _DashboardTransaction transaction,
  ) {
    return _openTransactionRoute(
      context,
      AppRoutes.transactionDetail,
      arguments: transaction.id ?? transaction.invoice,
    );
  }

  void _openTransactions(BuildContext context) {
    if (!MainShell.switchTo(context, MainTab.transactions)) {
      Navigator.pushNamed(context, AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.preview) {
      return _buildDashboard(context, _previewTransactions);
    }

    return FutureBuilder<List<Transaction>>(
      future: _transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: LoadingView(message: 'Memuat dashboard...'),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          return Scaffold(
            body: ErrorView(
              message: error is ServiceException
                  ? error.message
                  : 'Dashboard belum bisa dimuat.',
              onRetry: _reload,
            ),
          );
        }

        final now = DateTime.now();
        final today = DateTime.utc(now.year, now.month, now.day);
        final transactions = (snapshot.data ?? const <Transaction>[])
            .map(
              (transaction) =>
                  _DashboardTransaction.fromTransaction(transaction, today),
            )
            .toList();

        return _buildDashboard(context, transactions);
      },
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    List<_DashboardTransaction> transactions,
  ) {
    final recent = transactions.take(3).toList();
    final reminders = transactions
        .where((transaction) => transaction.daysUntilDue != null)
        .toList()
      ..sort((a, b) => a.daysUntilDue!.compareTo(b.daysUntilDue!));

    final unpaid = transactions.where(
      (transaction) => transaction.remaining > 0,
    );
    final outstanding = unpaid.fold<int>(
      0,
      (sum, transaction) => sum + transaction.remaining,
    );

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sectionStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: colors.onSurface,
    );

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: colors.primary,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_greeting(DateTime.now().hour)},',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onPrimary.withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                widget.businessName,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: colors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Profil usaha',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            backgroundColor:
                                colors.onPrimary.withValues(alpha: 0.16),
                            foregroundColor: colors.onPrimary,
                          ),
                          onPressed: () =>
                              Navigator.pushNamed(context, AppRoutes.profile),
                          icon: const Icon(Icons.person_outline, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    _SummaryCard(total: outstanding, count: unpaid.length),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 84),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Pengingat jatuh tempo', style: sectionStyle),
                const SizedBox(height: 10),
                if (reminders.isEmpty)
                  const Text('Tidak ada pengingat jatuh tempo.'),
                for (final transaction in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _DashboardCard(
                      child: _TransactionRow(
                        transaction: transaction,
                        showReminder: true,
                        onTap: () => _openDetail(context, transaction),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text('Transaksi terbaru', style: sectionStyle),
                    ),
                    TextButton(
                      onPressed: () => _openTransactions(context),
                      child: const Text('Lihat semua'),
                    ),
                  ],
                ),
                _DashboardCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (recent.isEmpty) const Text('Belum ada transaksi.'),
                        for (final (index, transaction) in recent.indexed) ...[
                          if (index > 0)
                            Divider(height: 1, color: colors.outline),
                          _TransactionRow(
                            transaction: transaction,
                            onTap: () => _openDetail(context, transaction),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dashboard-create-transaction',
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () =>
            _openTransactionRoute(context, AppRoutes.createTransaction),
        icon: const Icon(Icons.add, size: 20),
        label: Text(
          'Buat Transaksi',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total, required this.count});

  final int total;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return _DashboardCard(
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total tagihan belum lunas',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRupiah(total),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 28,
                          height: 1.5,
                          letterSpacing: -1.12,
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _IconTile(
                  icon: Icons.account_balance_wallet_outlined,
                  background: Color(0xFFFFF2D8),
                  foreground: Color(0xFFA26B00),
                ),
              ],
            ),
            Divider(height: 24, color: colors.outline),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$count transaksi',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' masih perlu diselesaikan'),
                ],
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.onTap,
    this.showReminder = false,
  });

  final _DashboardTransaction transaction;
  final VoidCallback onTap;
  final bool showReminder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reminder = showReminder ? transaction.reminder : null;
    final statusLabel = switch (transaction.status) {
      PaymentStatus.unpaid => 'Belum Dibayar',
      PaymentStatus.partiallyPaid => 'Dibayar Sebagian',
      PaymentStatus.paid => 'Lunas',
    };
    final (statusBackground, statusForeground) = switch (transaction.status) {
      _ when showReminder && transaction.daysUntilDue! < 0 =>
        (colors.errorContainer, colors.onErrorContainer),
      _ when showReminder =>
        (colors.tertiaryContainer, colors.onTertiaryContainer),
      PaymentStatus.unpaid =>
        (colors.errorContainer, colors.onErrorContainer),
      PaymentStatus.partiallyPaid =>
        (colors.tertiaryContainer, colors.onTertiaryContainer),
      PaymentStatus.paid =>
        (colors.primaryContainer, colors.onPrimaryContainer),
    };
    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.onSurface,
    );
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final statusStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: statusForeground,
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(transaction.customer, style: titleStyle),
            if (reminder != null) Text(reminder, style: statusStyle),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          showReminder
              ? '${transaction.invoice} · Sisa ${formatRupiah(transaction.remaining)}'
              : '${transaction.invoice} · ${transaction.date}',
          style: detailStyle,
        ),
      ],
    );

    final payment = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatRupiah(transaction.total),
          style: titleStyle?.copyWith(fontWeight: FontWeight.w800),
          textAlign: TextAlign.end,
        ),
        const SizedBox(height: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            color: statusBackground,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            child: Text(
              statusLabel,
              style: statusStyle,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stackPayment = !showReminder && constraints.maxWidth < 280;

            return Row(
              children: [
                _IconTile(
                  icon: showReminder
                      ? Icons.calendar_today_outlined
                      : Icons.receipt_long_outlined,
                  size: showReminder ? 44 : 40,
                  background: showReminder
                      ? statusBackground
                      : colors.secondaryContainer,
                  foreground: showReminder
                      ? statusForeground
                      : colors.onSecondaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: stackPayment
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            details,
                            const SizedBox(height: 8),
                            payment,
                          ],
                        )
                      : details,
                ),
                if (showReminder) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, size: 18, color: colors.onSurface),
                ] else if (!stackPayment) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 124),
                    child: payment,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({required this.child, this.radius = 16});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: colors.outline),
      ),
      child: child,
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = 44,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: foreground),
    );
  }
}

class _DashboardTransaction {
  const _DashboardTransaction({
    this.id,
    required this.invoice,
    required this.customer,
    required this.date,
    required this.total,
    required this.remaining,
    this.daysUntilDue,
    this.paymentStatus,
  });

  factory _DashboardTransaction.fromTransaction(
    Transaction transaction,
    DateTime today,
  ) {
    final dueDate = transaction.dueDate;
    final remaining = transaction.sisa;
    final days = dueDate != null && remaining > 0
        ? DateTime.utc(dueDate.year, dueDate.month, dueDate.day)
            .difference(today)
            .inDays
        : null;

    return _DashboardTransaction(
      id: transaction.id,
      invoice: transaction.nomor,
      customer: transaction.customerNama ?? 'Pelanggan',
      date: formatTanggal(transaction.tanggal),
      total: transaction.total,
      remaining: remaining,
      daysUntilDue: days,
      paymentStatus: transaction.status,
    );
  }

  final String? id;
  final String invoice;
  final String customer;
  final String date;
  final int total;
  final int remaining;
  final int? daysUntilDue;
  final PaymentStatus? paymentStatus;

  String? get reminder => switch (daysUntilDue) {
    final int days when days < 0 => 'Lewat ${-days} hari',
    0 => 'Jatuh tempo hari ini',
    final int days => '$days hari lagi',
    null => null,
  };

  PaymentStatus get status => paymentStatus ??
      PaymentStatusCalculator.calculateStatus(
        total: total,
        paid: total - remaining,
      );
}

/// Sapaan Dashboard mengikuti jam perangkat.
String _greeting(int hour) {
  if (hour >= 4 && hour < 11) return 'Selamat pagi';
  if (hour >= 11 && hour < 15) return 'Selamat siang';
  if (hour >= 15 && hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

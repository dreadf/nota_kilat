import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/main_shell.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _transactions = [
    _PreviewTransaction(
      invoice: 'INV-2025-0028',
      customer: 'Nadia Putri',
      date: '28 Mei 2025',
      total: 437000,
      remaining: 237000,
      reminder: 'Lewat 2 hari',
      overdue: true,
    ),
    _PreviewTransaction(
      invoice: 'INV-2025-0027',
      customer: 'Siti Rahma',
      date: '27 Mei 2025',
      total: 318000,
      remaining: 318000,
      reminder: '3 hari lagi',
    ),
    _PreviewTransaction(
      invoice: 'INV-2025-0026',
      customer: 'Maya Lestari',
      date: '26 Mei 2025',
      total: 130000,
      remaining: 130000,
    ),
  ];

  void _openDetail(BuildContext context, _PreviewTransaction transaction) {
    Navigator.pushNamed(
      context,
      AppRoutes.transactionDetail,
      arguments: transaction.invoice,
    );
  }

  void _openTransactions(BuildContext context) {
    if (!MainShell.switchTo(context, MainTab.transactions)) {
      Navigator.pushNamed(context, AppRoutes.transactions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unpaid = _transactions.where((transaction) => transaction.remaining > 0);
    final outstanding = unpaid.fold<int>(
      0,
      (sum, transaction) => sum + transaction.remaining,
    );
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
                                'Selamat pagi,',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onPrimary.withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                'Toko Laras',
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
                for (final transaction in _transactions)
                  if (transaction.reminder != null)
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
                        for (var index = 0; index < _transactions.length; index++) ...[
                          if (index > 0)
                            Divider(height: 1, color: colors.outline),
                          _TransactionRow(
                            transaction: _transactions[index],
                            onTap: () => _openDetail(
                              context,
                              _transactions[index],
                            ),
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
            Navigator.pushNamed(context, AppRoutes.createTransaction),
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

  final _PreviewTransaction transaction;
  final VoidCallback onTap;
  final bool showReminder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final partiallyPaid = transaction.remaining < transaction.total;
    final isWarning = showReminder ? !transaction.overdue : partiallyPaid;
    final statusBackground =
        isWarning ? colors.tertiaryContainer : colors.errorContainer;
    final statusForeground =
        isWarning ? colors.onTertiaryContainer : colors.onErrorContainer;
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
            if (showReminder)
              Text(transaction.reminder!, style: statusStyle),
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
              partiallyPaid ? 'Dibayar Sebagian' : 'Belum Dibayar',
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
                  background:
                      showReminder ? statusBackground : colors.secondaryContainer,
                  foreground:
                      showReminder ? statusForeground : colors.onSecondaryContainer,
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

class _PreviewTransaction {
  const _PreviewTransaction({
    required this.invoice,
    required this.customer,
    required this.date,
    required this.total,
    required this.remaining,
    this.reminder,
    this.overdue = false,
  });

  final String invoice;
  final String customer;
  final String date;
  final int total;
  final int remaining;
  final String? reminder;
  final bool overdue;
}
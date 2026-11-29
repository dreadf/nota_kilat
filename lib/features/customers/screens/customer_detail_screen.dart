import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/customer.dart';

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customer,
    this.onBack,
    this.onAddTransaction,
    this.onWhatsApp,
    this.onEdit,
  });

  final Customer customer;
  final VoidCallback? onBack;
  final VoidCallback? onAddTransaction;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onEdit;

  static const Color green = Color(0xFF176B5B);
  static const Color dark = Color(0xFF20352F);
  static const Color muted = Color(0xFF91A19B);
  static const Color background = Color(0xFFF7FAF8);
  static const Color red = Color(0xFFC94D45);

  Future<void> _openWhatsApp(BuildContext context) async {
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

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Terjadi kesalahan saat membuka WhatsApp'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                _header(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _profileCard(),
                        const SizedBox(height: 32),
                        Row(
                          children: [
                            Expanded(
                              child: _actionButton(
                                label: 'Transaksi',
                                icon: Icons.add,
                                filled: true,
                                onPressed: onAddTransaction,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _actionButton(
                                label: 'WhatsApp',
                                icon: Icons.phone_outlined,
                                filled: false,
                                onPressed:
                                    onWhatsApp ?? () => _openWhatsApp(context),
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
                            color: dark,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _transactionCard(),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 68,
                          child: OutlinedButton(
                            onPressed: onEdit,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: dark,
                              side: const BorderSide(color: Color(0xFFDCE6E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              backgroundColor: Colors.white,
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
                        const SizedBox(height: 28),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF6E5),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Text(
                            'Pelanggan tidak dapat dihapus karena memiliki transaksi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF9B6A19),
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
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
            color: Colors.white,
            elevation: 1,
            borderRadius: BorderRadius.circular(18),
            child: IconButton(
              onPressed: onBack ?? () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_ios_new, size: 21),
              color: dark,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
            ),
          ),
          const SizedBox(width: 20),
          const Text(
            'Detail Pelanggan',
            style: TextStyle(
              color: dark,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      decoration: BoxDecoration(
        color: Colors.white,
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
                color: green,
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
              color: dark,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            customer.noWa,
            style: const TextStyle(color: muted, fontSize: 18),
          ),
          if (customer.alamat != null && customer.alamat!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              customer.alamat!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 16),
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
                  value: 'Rp318.000',
                  valueColor: red,
                ),
              ),
              Container(width: 1, height: 62, color: const Color(0xFFE5ECE8)),
              Expanded(
                child: _stat(label: 'Transaksi', value: '1', valueColor: dark),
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
        Text(label, style: const TextStyle(color: muted, fontSize: 16)),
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
    final color = filled ? Colors.white : green;
    return SizedBox(
      height: 68,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: color, size: 23),
        label: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          elevation: filled ? 2 : 0,
          backgroundColor: filled ? green : const Color(0xFFE6F2EE),
          foregroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _transactionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6EEEA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INV-2025-0027',
                  style: TextStyle(
                    color: dark,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '27 Mei 2025 · Rp318.000',
                  style: TextStyle(color: muted, fontSize: 16),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0EF),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'Belum Dibayar',
              style: TextStyle(
                color: red,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

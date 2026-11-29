import 'package:flutter/material.dart';

import '../../../core/services/service_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/money_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/transaction.dart';
import '../services/payment_service.dart';

class PaymentSheet extends StatefulWidget {
  const PaymentSheet({
    super.key,
    required this.transaction,
    this.service = const PaymentService(),
  });

  final Transaction transaction;
  final PaymentService service;

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  late DateTime _date;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _date = DateUtils.dateOnly(DateTime.now());
    _dateController.text = formatTanggal(_date);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final required = AppValidators.validateRequired(
      value,
      fieldName: 'Nominal pembayaran',
    );
    if (required != null) return required;
    final amount = MoneyTextField.parse(value!);
    if (amount <= 0) return 'Nominal harus lebih dari 0';
    if (amount > widget.transaction.sisa) {
      return 'Nominal melebihi sisa tagihan';
    }
    return null;
  }

  void _fillRemaining() {
    if (_saving) return;
    _amountController.text = formatRupiah(
      widget.transaction.sisa,
    ).replaceFirst('Rp', '').trim();
    _amountController.selection = TextSelection.collapsed(
      offset: _amountController.text.length,
    );
  }

  Future<void> _pickDate() async {
    if (_saving) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Tanggal pembayaran',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (!mounted || picked == null) return;
    setState(() {
      _date = DateUtils.dateOnly(picked);
      _dateController.text = formatTanggal(_date);
    });
  }

  void _close() {
    if (_saving) return;
    Navigator.pop(context, false);
  }

  Future<void> _save() async {
    if (_saving || _formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    var saved = false;
    try {
      await widget.service.addPayment(
        transactionId: widget.transaction.id,
        nominal: MoneyTextField.parse(_amountController.text),
        tanggal: _date,
      );
      saved = true;
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ServiceException
            ? error.message
            : 'Pembayaran belum bisa disimpan. Silakan coba lagi.';
      });
    } finally {
      if (mounted && !saved) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Catat Pembayaran',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: _saving ? null : _close,
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surface,
                        ),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _summary(context, 'Total', widget.transaction.total),
                        _summary(
                          context,
                          'Dibayar',
                          widget.transaction.dibayar,
                        ),
                        _summary(
                          context,
                          'Sisa',
                          widget.transaction.sisa,
                          color: colors.error,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  MoneyTextField(
                    label: 'Nominal pembayaran',
                    controller: _amountController,
                    validator: _validateAmount,
                    enabled: !_saving,
                    textInputAction: TextInputAction.done,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _saving ? null : _fillRemaining,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Text('Isi sesuai sisa tagihan (Lunasi)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    label: 'Tanggal pembayaran',
                    controller: _dateController,
                    readOnly: true,
                    enabled: !_saving,
                    onTap: _pickDate,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _saving ? null : _close,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(color: colors.outline),
                            foregroundColor: colors.onSurface,
                          ),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _amountController,
                          builder: (context, value, _) => PrimaryButton(
                            label: 'Simpan',
                            onPressed: _validateAmount(value.text) == null
                                ? _save
                                : null,
                            loading: _saving,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(
    BuildContext context,
    String label,
    int amount, {
    Color? color,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatRupiah(amount),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color ?? theme.colorScheme.onSurface,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

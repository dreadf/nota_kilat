import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/discount_calculator.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/money_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../customers/models/customer.dart';
import '../../customers/services/customer_service.dart';
import '../../products/models/product.dart';
import '../../products/services/product_service.dart';
import '../models/transaction_item.dart';
import '../services/transaction_service.dart';
import '../widgets/customer_search_field.dart';
import '../widgets/product_multi_picker.dart';

class CreateTransactionScreen extends StatefulWidget {
  const CreateTransactionScreen({
    super.key,
    this.customerService = const CustomerService(),
    this.productService = const ProductService(),
    this.transactionService = const TransactionService(),
  });

  final CustomerService customerService;
  final ProductService productService;
  final TransactionService transactionService;

  @override
  State<CreateTransactionScreen> createState() =>
      _CreateTransactionScreenState();
}

class _CreateTransactionScreenState extends State<CreateTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _discountController = TextEditingController(text: '0');
  final _dpController = TextEditingController(text: '0');
  final _noteController = TextEditingController();

  List<Customer> _customers = [];
  List<Product> _products = [];
  final Map<String, int> _quantities = {};

  String? _customerId;
  String? _initialCustomerId;
  bool _readInitialCustomer = false;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DateTime? _dueDate;
  DiscountType _discountType = DiscountType.rupiah;

  bool _loadingData = true;
  bool _saving = false;
  String? _loadError;

  final _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _discountController.addListener(_refreshAmounts);
    _dpController.addListener(_refreshAmounts);
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_readInitialCustomer) return;
    _readInitialCustomer = true;

    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is Customer) {
      _initialCustomerId = argument.id;
    }
  }

  @override
  void dispose() {
    _discountController.removeListener(_refreshAmounts);
    _dpController.removeListener(_refreshAmounts);
    _discountController.dispose();
    _dpController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _refreshAmounts() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        widget.customerService.getCustomers(),
        widget.productService.getProducts(),
      ]);

      if (!mounted) return;

      setState(() {
        _customers = results[0] as List<Customer>;

        if (_customers.any((customer) => customer.id == _initialCustomerId)) {
          _customerId = _initialCustomerId;
        }

        _products = results[1] as List<Product>;
        _loadingData = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingData = false;
        _loadError = error.toString();
      });
    }
  }

  List<Product> get _selectedProducts =>
      _products.where((product) => (_quantities[product.id] ?? 0) > 0).toList();

  int get _subtotal => _selectedProducts.fold<int>(
        0,
        (total, product) =>
            total + product.harga * (_quantities[product.id] ?? 0),
      );

  int get _discountValue => MoneyTextField.parse(_discountController.text);

  int get _discountRupiah => DiscountCalculator.toRupiah(
        subtotal: _subtotal,
        type: _discountType,
        value: _discountValue,
      );

  int get _total => _subtotal - _discountRupiah;

  int get _dp => MoneyTextField.parse(_dpController.text);

  String? get _discountError => DiscountCalculator.validate(
        subtotal: _subtotal,
        type: _discountType,
        value: _discountValue,
      );

  String? get _dpError {
    if (_dp < 0) return 'DP tidak boleh negatif';

    if (_discountError == null && _dp > _total) {
      return 'DP tidak boleh melebihi total transaksi';
    }

    return null;
  }

  /// Dipanggil saat centang di pemilih produk berubah. Produk yang baru
  /// dicentang mulai dengan jumlah 1; yang dilepas dihapus dari daftar item.
  void _onProductsPicked(Set<String> ids) {
    setState(() {
      _quantities.removeWhere((id, _) => !ids.contains(id));
      for (final id in ids) {
        _quantities.putIfAbsent(id, () => 1);
      }
    });
  }

  void _changeQuantity(Product product, int change) {
    if (_saving) return;

    final current = _quantities[product.id] ?? 1;
    final next = (current + change).clamp(1, product.stok);

    setState(() => _quantities[product.id] = next);
  }

  Future<DateTime?> _pickDate({
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    var safeInitialDate = DateUtils.dateOnly(initialDate);

    if (safeInitialDate.isBefore(firstDate)) {
      safeInitialDate = firstDate;
    } else if (safeInitialDate.isAfter(lastDate)) {
      safeInitialDate = lastDate;
    }

    return showDatePicker(
      context: context,
      initialDate: safeInitialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  Future<void> _selectTransactionDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final selected = await _pickDate(
      initialDate: _date,
      firstDate: DateTime(1900, 1, 1),
      lastDate: today,
    );

    if (selected == null || !mounted) return;

    setState(() {
      _date = DateUtils.dateOnly(selected);

      if (_dueDate != null && _dueDate!.isBefore(_date)) {
        _dueDate = null;
      }
    });
  }

  Future<void> _selectDueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastAllowedDate = DateTime(today.year + 5, today.month, today.day);

    final initialDate = _dueDate == null || _dueDate!.isBefore(_date)
        ? _date
        : _dueDate!;

    final selected = await _pickDate(
      initialDate: initialDate,
      firstDate: _date,
      lastDate: lastAllowedDate,
    );

    if (selected == null || !mounted) return;

    setState(() => _dueDate = DateUtils.dateOnly(selected));
  }

  String _formatDate(DateTime date) {
    return DateFormat('d MMMM yyyy', 'id_ID').format(date);
  }

  Future<void> _save() async {
    if (_saving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_customerId == null) {
      _showMessage('Pilih pelanggan terlebih dahulu');
      return;
    }

    if (_selectedProducts.isEmpty) {
      _showMessage('Tambahkan minimal satu produk');
      return;
    }

    if (_discountError != null) {
      _showMessage(_discountError!);
      return;
    }

    if (_dpError != null) {
      _showMessage(_dpError!);
      return;
    }

    setState(() => _saving = true);

    try {
      await widget.transactionService.createTransaction(
        customerId: _customerId!,
        items: _selectedProducts
            .map(
              (product) => NewTransactionItem(
                productId: product.id,
                qty: _quantities[product.id]!,
              ),
            )
            .toList(),
        tanggal: _date,
        dueDate: _dueDate,
        diskon: _discountRupiah,
        dp: _dp,
        catatan: _noteController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil disimpan')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Transaksi')),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _LoadError(
                  message: _loadError!,
                  onRetry: () {
                    setState(() {
                      _loadingData = true;
                      _loadError = null;
                    });
                    _loadData();
                  },
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      const _SectionTitle(title: 'Informasi Transaksi'),
                      const SizedBox(height: 16),
                      _customerField(theme, colors),
                      const SizedBox(height: 16),
                      _dateField(
                        label: 'Tanggal Transaksi',
                        value: _formatDate(_date),
                        onTap: _selectTransactionDate,
                      ),
                      const SizedBox(height: 16),
                      _dateField(
                        label: 'Jatuh Tempo (opsional)',
                        value: _dueDate == null
                            ? 'Pilih tanggal'
                            : _formatDate(_dueDate!),
                        onTap: _selectDueDate,
                        onClear: _dueDate == null
                            ? null
                            : () => setState(() => _dueDate = null),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(child: _SectionTitle(title: 'Produk')),
                          Text(
                            '${_quantities.length} dipilih',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_products.isEmpty)
                        const _InfoCard(
                          message: 'Belum ada produk yang bisa dipilih.',
                        )
                      else ...[
                        ProductMultiPicker(
                          products: _products,
                          selectedIds: _quantities.keys.toSet(),
                          enabled: !_saving,
                          onChanged: _onProductsPicked,
                        ),
                        const SizedBox(height: 12),
                        if (_selectedProducts.isEmpty)
                          const _InfoCard(
                            message:
                                'Belum ada produk dipilih. Cari dan centang '
                                'produk di atas.',
                          )
                        else
                          ..._selectedProducts.map(_productTile),
                      ],
                      const SizedBox(height: 24),
                      const _SectionTitle(title: 'Diskon dan Pembayaran'),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _discountTypeField()),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: MoneyTextField(
                              label: 'Nilai Diskon',
                              controller: _discountController,
                              enabled: !_saving,
                              hint: '0',
                              textInputAction: TextInputAction.done,
                            ),
                          ),
                        ],
                      ),
                      if (_discountError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _discountError!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      MoneyTextField(
                        label: 'Uang Muka (DP)',
                        controller: _dpController,
                        enabled: !_saving,
                        hint: '0',
                        textInputAction: TextInputAction.done,
                      ),
                      if (_dpError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _dpError!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Catatan (opsional)',
                        controller: _noteController,
                        enabled: !_saving,
                        hint: 'Tambahkan catatan transaksi',
                        maxLines: 3,
                        textInputAction: TextInputAction.newline,
                      ),
                      const SizedBox(height: 20),
                      _summaryCard(theme, colors),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: 'Simpan Transaksi',
                        loading: _saving,
                        onPressed: _discountError != null || _dpError != null
                            ? null
                            : _save,
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _customerField(ThemeData theme, ColorScheme colors) {
    return CustomerSearchField(
      customers: _customers,
      selectedId: _customerId,
      enabled: !_saving,
      onSelected: (customer) => setState(() => _customerId = customer?.id),
    );
  }

  Widget _discountTypeField() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jenis Diskon',
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<DiscountType>(
          initialValue: _discountType,
          isExpanded: true,
          decoration: _decoration(theme, theme.colorScheme, ''),
          items: const [
            DropdownMenuItem(
              value: DiscountType.rupiah,
              child: Text('Rupiah'),
            ),
            DropdownMenuItem(
              value: DiscountType.percent,
              child: Text('Persen'),
            ),
          ],
          onChanged: _saving
              ? null
              : (value) {
                  if (value != null) {
                    setState(() => _discountType = value);
                  }
                },
        ),
      ],
    );
  }

  InputDecoration _decoration(
    ThemeData theme,
    ColorScheme colors,
    String hint,
  ) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.outline),
    );

    return InputDecoration(
      hintText: hint.isEmpty ? null : hint,
      filled: true,
      fillColor: colors.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.primary),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _saving ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: _decoration(theme, colors, '').copyWith(
              suffixIcon: onClear == null
                  ? const Icon(Icons.calendar_month_outlined)
                  : IconButton(
                      tooltip: 'Hapus tanggal jatuh tempo',
                      onPressed: _saving ? null : onClear,
                      icon: const Icon(Icons.close),
                    ),
            ),
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: value == 'Pilih tanggal'
                    ? colors.onSurfaceVariant
                    : colors.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _productTile(Product product) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final quantity = _quantities[product.id] ?? 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: colors.surfaceContainer,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nama,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_currencyFormat.format(product.harga)} · Stok ${product.stok}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: colors.outline),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: quantity <= 1 || _saving
                        ? null
                        : () => _changeQuantity(product, -1),
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  SizedBox(
                    width: 24,
                    child: Text(
                      '$quantity',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: quantity >= product.stok || _saving
                        ? null
                        : () => _changeQuantity(product, 1),
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(ThemeData theme, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal', _currencyFormat.format(_subtotal), theme),
          const SizedBox(height: 10),
          _summaryRow(
            'Diskon',
            '− ${_currencyFormat.format(_discountRupiah)}',
            theme,
          ),
          const Divider(height: 24),
          _summaryRow(
            'Total',
            _discountError == null ? _currencyFormat.format(_total) : '—',
            theme,
            emphasize: true,
          ),
          const SizedBox(height: 10),
          _summaryRow(
            'Sisa Pembayaran',
            _discountError == null && _dpError == null
                ? _currencyFormat.format(_total - _dp)
                : '—',
            theme,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value,
    ThemeData theme, {
    bool emphasize = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: emphasize
                ? theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  )
                : theme.textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: emphasize
                ? theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  )
                : theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline),
      ),
      child: Text(message),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: colors.error, size: 36),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
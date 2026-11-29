import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/service_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/money_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/product.dart';
import '../services/product_service.dart';

/// Form tambah dan ubah produk (satu layar untuk keduanya).
///
/// - Tambah: `AppRoutes.createProduct`, tanpa [product].
/// - Ubah: `AppRoutes.editProduct`, dengan [product] yang dipilih.
///
/// Kembali ke layar sebelumnya dengan hasil `true` kalau berhasil disimpan.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    this.product,
    this.service = const ProductService(),
  });

  final Product? product;
  final ProductService service;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;
  late final TextEditingController _stokController;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _namaController = TextEditingController(text: p?.nama ?? '');
    _hargaController = TextEditingController(
      text: p == null ? '' : _withThousands(p.harga),
    );
    _stokController = TextEditingController(text: p == null ? '' : '${p.stok}');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  /// 189000 -> "189.000", sama dengan tampilan [MoneyTextField].
  static String _withThousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final nama = _namaController.text.trim();
    final harga = MoneyTextField.parse(_hargaController.text);
    final stok = int.parse(_stokController.text.trim());

    setState(() => _saving = true);
    try {
      final product = widget.product;
      if (product == null) {
        await widget.service.createProduct(nama: nama, harga: harga, stok: stok);
      } else {
        await widget.service.updateProduct(
          id: product.id,
          nama: nama,
          harga: harga,
          stok: stok,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ServiceException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outline),
                ),
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Nama produk *',
                      controller: _namaController,
                      hint: 'Contoh: Kemeja Linen',
                      enabled: !_saving,
                      validator: (v) => AppValidators.validateRequired(
                        v,
                        fieldName: 'Nama produk',
                      ),
                    ),
                    const SizedBox(height: 14),
                    MoneyTextField(
                      label: 'Harga jual *',
                      controller: _hargaController,
                      enabled: !_saving,
                      // Kolom ini menampilkan titik ribuan, buang dulu
                      // sebelum dicek validator.
                      validator: (v) => AppValidators.validatePrice(
                        v?.replaceAll('.', ''),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: _isEdit ? 'Stok *' : 'Stok awal *',
                      controller: _stokController,
                      hint: '0',
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                      ],
                      validator: AppValidators.validateStock,
                      onSubmitted: _save,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.outline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      label: 'Simpan Produk',
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

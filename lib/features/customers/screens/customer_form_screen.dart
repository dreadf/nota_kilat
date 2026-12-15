import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/customer.dart';
import '../services/customer_service.dart';
import '../utils/customer_input.dart';

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({
    super.key,
    this.customer,
    this.service = const CustomerService(),
  });

  final Customer? customer;
  final CustomerService service;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _noWaController = TextEditingController();
  final _alamatController = TextEditingController();

  bool _isSaving = false;
  String? _duplicateName;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();

    final customer = widget.customer;
    if (customer != null) {
      _namaController.text = customer.nama;
      _noWaController.text = customer.noWa;
      _alamatController.text = customer.alamat ?? '';
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _noWaController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final required = AppValidators.validateRequired(
      value,
      fieldName: 'Nama pelanggan',
    );
    if (required != null) return required;
    if (CustomerInput.nameKey(value!) == _duplicateName) {
      return 'Nama pelanggan sudah digunakan';
    }
    return null;
  }

  Future<void> _saveCustomer() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    _duplicateName = null;
    if (!_formKey.currentState!.validate()) return;

    final name = CustomerInput.normalizeName(_namaController.text);
    final phone = CustomerInput.normalizeWhatsApp(_noWaController.text);
    final address = _alamatController.text;
    setState(() => _isSaving = true);
    var saved = false;

    try {
      // Selalu periksa data terbaru melalui service (RLS membatasi per akun).
      final customers = await widget.service.getCustomers();
      if (!mounted) return;
      // Data yang sedang diedit bisa saja sudah dihapus sejak layar dibuka.
      if (_isEditing && !customers.any((c) => c.id == widget.customer!.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(CustomerService.notFoundMessage),
            backgroundColor: AppColors.danger,
          ),
        );
        saved = true;
        // `true` membuat daftar pelanggan memuat ulang.
        Navigator.pop(context, true);
        return;
      }
      final nameKey = CustomerInput.nameKey(name);
      if (customers.any(
        (customer) =>
            customer.id != widget.customer?.id &&
            CustomerInput.nameKey(customer.nama) == nameKey,
      )) {
        setState(() => _duplicateName = nameKey);
        _formKey.currentState!.validate();
        return;
      }

      if (_isEditing) {
        await widget.service.updateCustomer(
          id: widget.customer!.id,
          nama: name,
          noWa: phone,
          alamat: address,
        );
      } else {
        await widget.service.createCustomer(
          nama: name,
          noWa: phone,
          alamat: address,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Data pelanggan berhasil diperbarui'
                : 'Pelanggan berhasil ditambahkan',
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );

      saved = true;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          // ServiceException sudah berisi pesan siap tampil.
          content: Text(error.toString()),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted && !saved) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EEEC)),
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Nama pelanggan *',
              controller: _namaController,
              hint: 'Nama lengkap',
              textInputAction: TextInputAction.next,
              enabled: !_isSaving,
              validator: _validateName,
            ),
            const SizedBox(height: 32),
            AppTextField(
              label: 'Nomor WhatsApp *',
              controller: _noWaController,
              hint: '08xxxxxxxxxx',
              keyboardType: TextInputType.phone,
              enabled: !_isSaving,
              textInputAction: TextInputAction.next,
              validator: CustomerInput.validateWhatsApp,
            ),
            const SizedBox(height: 32),
            AppTextField(
              label: 'Alamat (opsional)',
              controller: _alamatController,
              enabled: !_isSaving,
              hint: 'Alamat pelanggan',
              keyboardType: TextInputType.multiline,
              maxLines: 4,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 76,
            child: OutlinedButton(
              onPressed: _isSaving ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                backgroundColor: Colors.white,
                side: BorderSide(color: Theme.of(context).colorScheme.outline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: SizedBox(
            height: 76,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveCustomer,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Simpan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 100,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Icons.arrow_back_ios_new,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                _isEditing ? 'Edit Pelanggan' : 'Tambah Pelanggan',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF19342D),
                ),
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFEFF2F0)),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                children: [
                  Theme(
                    data: Theme.of(context).copyWith(
                      inputDecorationTheme: Theme.of(
                        context,
                      ).inputDecorationTheme.copyWith(errorMaxLines: 3),
                    ),
                    child: _buildFormCard(),
                  ),
                  const SizedBox(height: 32),
                  _buildActions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

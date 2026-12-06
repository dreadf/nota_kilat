import 'package:flutter/material.dart';

import '../../customers/models/customer.dart';
import 'search_matcher.dart';

/// Kolom pilih pelanggan: bisa diketik, hasil muncul di dropdown kecil di
/// bawahnya dan diperbarui setiap kali mengetik.
///
/// Pelanggan baru dianggap terpilih setelah salah satu hasil diketuk.
/// Mengetik saja belum memilih; kalau teks diubah setelah memilih, pilihan
/// dilepas ([onSelected] dipanggil dengan null).
class CustomerSearchField extends StatefulWidget {
  const CustomerSearchField({
    super.key,
    required this.customers,
    required this.selectedId,
    required this.onSelected,
    this.enabled = true,
  });

  final List<Customer> customers;

  /// Id pelanggan yang sedang terpilih, atau null.
  final String? selectedId;
  final ValueChanged<Customer?> onSelected;
  final bool enabled;

  @override
  State<CustomerSearchField> createState() => _CustomerSearchFieldState();
}

class _CustomerSearchFieldState extends State<CustomerSearchField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  bool _open = false;

  /// Kata yang dipakai menyaring. Kosong setelah memilih, supaya membuka
  /// kolom lagi menampilkan seluruh pelanggan.
  String _query = '';

  @override
  void initState() {
    super.initState();
    _syncFromSelected();
  }

  @override
  void didUpdateWidget(covariant CustomerSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId ||
        oldWidget.customers != widget.customers) {
      _syncFromSelected();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Customer? get _selected {
    final id = widget.selectedId;
    if (id == null) return null;
    for (final c in widget.customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Menampilkan nama pelanggan terpilih kalau dipilih dari luar
  /// (misalnya dibuka dari Detail Pelanggan).
  void _syncFromSelected() {
    final selected = _selected;
    if (selected != null && _controller.text != selected.nama) {
      _controller.text = selected.nama;
      _query = '';
    }
  }

  List<Customer> get _results {
    final list = widget.customers
        .where((c) => matchesSearch(c.nama, _query) || c.noWa.startsWith(_query.trim()))
        .toList();
    list.sort((a, b) => compareBySearch(a.nama, b.nama, _query));
    return list;
  }

  void _onChanged(String text) {
    setState(() {
      _query = text;
      _open = true;
    });
    // Mengetik tidak memilih pelanggan; lepas pilihan sebelumnya.
    if (widget.selectedId != null) widget.onSelected(null);
  }

  void _select(Customer customer) {
    _controller.text = customer.nama;
    _focus.unfocus();
    setState(() {
      _query = '';
      _open = false;
    });
    widget.onSelected(customer);
  }

  void _clear() {
    _controller.clear();
    setState(() {
      _query = '';
      _open = true;
    });
    if (widget.selectedId != null) widget.onSelected(null);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasSelection = widget.selectedId != null;

    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pelanggan',
          style: theme.textTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          onTap: () => setState(() => _open = true),
          onChanged: _onChanged,
          onTapOutside: (_) {
            _focus.unfocus();
            if (_open) setState(() => _open = false);
          },
          validator: (_) => widget.selectedId == null
              ? 'Pilih pelanggan dari hasil pencarian'
              : null,
          decoration: InputDecoration(
            hintText: 'Cari nama pelanggan',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: hasSelection
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: colors.primary, size: 20),
                      const SizedBox(width: 6),
                      Icon(
                        _open ? Icons.expand_less : Icons.expand_more,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                    ],
                  )
                : (_controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: widget.enabled ? _clear : null,
                        )),
            filled: true,
            fillColor: colors.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: border(colors.outline),
            enabledBorder: border(colors.outline),
            focusedBorder: border(colors.primary),
            errorBorder: border(colors.error),
            focusedErrorBorder: border(colors.error),
          ),
        ),
        if (_open)
          TextFieldTapRegion(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Material(
                color: colors.surfaceContainer,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.outline),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: _buildResults(theme, colors),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildResults(ThemeData theme, ColorScheme colors) {
    final results = _results;

    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            'Tidak ada hasil',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      child: ListView.builder(
      controller: _scroll,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final customer = results[i];
        final selected = customer.id == widget.selectedId;
        return ListTile(
          dense: true,
          selected: selected,
          selectedTileColor: colors.secondaryContainer,
          title: Text(
            customer.nama,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(customer.noWa),
          trailing: selected
              ? Icon(Icons.check, color: colors.primary, size: 18)
              : null,
          onTap: () => _select(customer),
        );
      },
      ),
    );
  }
}

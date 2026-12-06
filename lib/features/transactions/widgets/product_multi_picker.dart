import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../products/models/product.dart';
import 'search_matcher.dart';

/// Kolom cari produk dengan beberapa pilihan. Hasil muncul di dropdown kecil
/// yang bisa di-scroll; setiap baris punya checkbox, nama, harga, dan stok.
///
/// Dropdown tidak menutup saat produk dicentang, dan produk yang sudah
/// dicentang tetap terpilih walau kata pencarian diganti. Pilihan disimpan
/// oleh pemanggil lewat [selectedIds] dan [onChanged].
class ProductMultiPicker extends StatefulWidget {
  const ProductMultiPicker({
    super.key,
    required this.products,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
  });

  final List<Product> products;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;

  @override
  State<ProductMultiPicker> createState() => _ProductMultiPickerState();
}

class _ProductMultiPickerState extends State<ProductMultiPicker> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  bool _open = false;
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<Product> get _results {
    final list = widget.products
        .where((p) => matchesSearch(p.nama, _query))
        .toList();
    list.sort((a, b) => compareBySearch(a.nama, b.nama, _query));
    return list;
  }

  void _toggle(Product product, bool checked) {
    final next = {...widget.selectedIds};
    if (checked) {
      next.add(product.id);
    } else {
      next.remove(product.id);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          onTap: () => setState(() => _open = true),
          onChanged: (text) => setState(() {
            _query = text;
            _open = true;
          }),
          onTapOutside: (_) {
            _focus.unfocus();
            if (_open) setState(() => _open = false);
          },
          decoration: InputDecoration(
            hintText: 'Cari dan pilih produk',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _controller.text.isEmpty
                ? Icon(
                    _open ? Icons.expand_less : Icons.expand_more,
                    color: colors.onSurfaceVariant,
                  )
                : IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: widget.enabled
                        ? () => setState(() {
                            _controller.clear();
                            _query = '';
                          })
                        : null,
                  ),
            filled: true,
            fillColor: colors.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: border(colors.outline),
            enabledBorder: border(colors.outline),
            focusedBorder: border(colors.primary),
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
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: _buildResults(theme, colors)),
                      Divider(height: 1, color: colors.outline),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${widget.selectedIds.length} produk dipilih',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _focus.unfocus();
                                setState(() => _open = false);
                              },
                              child: Text(
                                'Selesai',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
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
        final product = results[i];
        final checked = widget.selectedIds.contains(product.id);
        // Produk habis tidak bisa dipilih baru, tapi centangnya tetap
        // bisa dilepas kalau sudah terlanjur terpilih.
        final canToggle = checked || !product.habis;

        return CheckboxListTile(
          dense: true,
          value: checked,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: canToggle ? (v) => _toggle(product, v ?? false) : null,
          title: Text(
            product.nama,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            product.habis
                ? '${formatRupiah(product.harga)} · Habis'
                : '${formatRupiah(product.harga)} · Stok ${product.stok}',
          ),
        );
      },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/routing/app_routes.dart';
import 'features/customers/screens/customer_list_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/products/screens/product_list_screen.dart';

/// Preview Dashboard, Daftar Produk, dan Daftar Pelanggan.
void main() {
  runApp(
    NotaKilatApp(
      initialRoute: AppRoutes.dashboard,
      tabBuilders: {
        MainTab.dashboard: (_) => const DashboardScreen(
          preview: true,
          businessName: 'Toko Laras',
        ),
        MainTab.products: (_) => const ProductListScreen(),
        MainTab.customers: (_) => const CustomerListScreen(),
      },
    ),
  );
}
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/routing/app_routes.dart';
import 'core/services/supabase_client.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/customers/models/customer.dart';
import 'features/customers/screens/customer_detail_screen.dart';
import 'features/customers/screens/customer_form_screen.dart';
import 'features/customers/screens/customer_list_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/products/models/product.dart';
import 'features/products/screens/product_detail_screen.dart';
import 'features/products/screens/product_form_screen.dart';
import 'features/products/screens/product_list_screen.dart';
import 'features/profile/models/business_profile.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/profile/services/profile_service.dart';
import 'features/transactions/screens/transaction_list_screen.dart';
import 'features/transactions/screens/transaction_detail_screen.dart';
import 'features/transactions/screens/create_transaction_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await initSupabase();
  await _checkSupabase();

  runApp(
    NotaKilatApp(
      // Layar di luar bottom bar (login, detail, form).
      // Pemilik fitur: aktifkan rute dan tambahkan import saat layarnya siap.
      pageBuilders: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.createProduct: (_) => const ProductFormScreen(),
        AppRoutes.productDetail: (context) => ProductDetailScreen(
          product: ModalRoute.of(context)!.settings.arguments! as Product,
        ),
        AppRoutes.editProduct: (context) => ProductFormScreen(
          product: ModalRoute.of(context)!.settings.arguments as Product?,
        ), 
        AppRoutes.createTransaction: (_) => const CreateTransactionScreen(),
        AppRoutes.transactionDetail: (context) {
          final id = ModalRoute.of(context)?.settings.arguments;
          return TransactionDetailScreen(transactionId: id is String ? id : '');
        },
        AppRoutes.createCustomer: (_) => const CustomerFormScreen(),
        AppRoutes.editCustomer: (context) {
          final customer =
              ModalRoute.of(context)!.settings.arguments as Customer;
          return CustomerFormScreen(customer: customer);
        },
        AppRoutes.customerDetail: (context) {
          final customer =
              ModalRoute.of(context)!.settings.arguments as Customer;

          return CustomerDetailScreen(
            customer: customer,
            onEdit: () async {
              final saved = await Navigator.pushNamed<bool>(
                context,
                AppRoutes.editCustomer,
                arguments: customer,
              );

              if (saved == true && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          );
        },
      },
      tabBuilders: {
        // Nama usaha ikut berubah setelah disimpan di layar Profil.
        MainTab.dashboard: (_) => StreamBuilder<BusinessProfile?>(
          stream: const ProfileService().watch(),
          initialData: const ProfileService().current(),
          builder: (context, snapshot) {
            final name = snapshot.data?.namaUsaha ?? '';
            return DashboardScreen(
              businessName: name.isNotEmpty ? name : 'Dashboard',
            );
          },
        ),
        MainTab.transactions: (_) => const TransactionListScreen(),
        MainTab.customers: (_) => const CustomerListScreen(),
        MainTab.products: (_) => const ProductListScreen(),
      },
    ),
  );
}

/// Cek koneksi Supabase sementara. Hasilnya tampil di console.
Future<void> _checkSupabase() async {
  try {
    final rows = await supabase.from('products').select().limit(1);
    debugPrint('Supabase OK: tabel products terbaca (${rows.length} baris)');
  } catch (e) {
    debugPrint('Supabase GAGAL: $e');
  }
}

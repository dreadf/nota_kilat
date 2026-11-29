import 'package:flutter/material.dart';

import 'app.dart';
import 'core/routing/app_routes.dart';
import 'core/services/supabase_client.dart';
import 'features/customers/models/customer.dart';
import 'features/customers/screens/customer_form_screen.dart';
import 'features/customers/screens/customer_detail_screen.dart';
import 'features/customers/screens/customer_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initSupabase();

  runApp(
    NotaKilatApp(
      initialRoute: AppRoutes.customers,
      tabBuilders: {
        MainTab.customers: (_) => const CustomerListScreen(),
      },
      pageBuilders: {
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
    ),
  );
}

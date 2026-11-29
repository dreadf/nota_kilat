import 'package:flutter/material.dart';

import '../../../core/routing/app_routes.dart';
import '../services/auth_service.dart';

/// Layar pembuka. Memeriksa sesi login: ada sesi -> Dashboard, tidak ada -> Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _minDuration = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    await Future<void>.delayed(_minDuration);
    if (!mounted) return;
    final next =
        const AuthService().hasSession ? AppRoutes.dashboard : AppRoutes.login;
    Navigator.of(context).pushReplacementNamed(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.onPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 34,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'NotaKilat',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pesanan rapi, usaha pasti.',
              style: TextStyle(
                fontSize: 12,
                color: colors.onPrimary.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

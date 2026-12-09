import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_typography.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) context.go('/onboarding');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/kahaniq_logo.png',
              width: 148,
              height: 148,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text(
              'Stories that remember you.',
              style: KahaniQTypography.secondary.copyWith(
                fontSize: 14,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

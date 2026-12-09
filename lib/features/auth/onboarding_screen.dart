import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/kahaniq_image.dart';
import '../../core/widgets/primary_button.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const KahaniQImage(
            url:
                'https://images.unsplash.com/photo-1519681393784-d120267933ba?w=1000&q=80',
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x550D0D0F),
                  Color(0xCC0D0D0F),
                  KahaniQColors.background,
                ],
                stops: [0.0, 0.55, 0.88],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: KahaniQSpacing.xl,
                vertical: KahaniQSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/images/kahaniq_logo.png',
                    height: 44,
                    fit: BoxFit.contain,
                  ),
                  const Spacer(),
                  Text(
                    'Enter a universe\nof living stories.',
                    style: KahaniQTypography.displaySerif(fontSize: 34),
                  ),
                  const SizedBox(height: KahaniQSpacing.md),
                  Text(
                    'Meet unforgettable characters, shape every scene, and experience interactive fiction in English, Hindi, and Hinglish.',
                    style: KahaniQTypography.body.copyWith(
                      color: KahaniQColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: KahaniQSpacing.xxl),
                  KahaniQPrimaryButton(
                    label: 'Start Exploring',
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

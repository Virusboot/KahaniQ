import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/kahaniq_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: KahaniQApp()));
}

/// Prevents Android 12+ StretchingOverscrollIndicator from distorting
/// cinematic posters and cards while preserving smooth ClampingScrollPhysics.
class KahaniQScrollBehavior extends MaterialScrollBehavior {
  const KahaniQScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class KahaniQApp extends StatelessWidget {
  const KahaniQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KAHANIQ',
      debugShowCheckedModeBanner: false,
      theme: KahaniQTheme.darkTheme,
      scrollBehavior: const KahaniQScrollBehavior(),
      routerConfig: appRouter,
    );
  }
}

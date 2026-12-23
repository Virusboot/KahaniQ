import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/kahaniq_theme.dart';
import 'data/repositories/story_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await container.read(apiClientProvider).restoreToken();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const KahaniQApp(),
    ),
  );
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

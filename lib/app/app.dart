import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets/live_race_banner.dart';
import 'theme/app_theme.dart';
import 'router.dart';

class PodiumApp extends ConsumerWidget {
  const PodiumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Pod1um.ai',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
      builder: (context, child) {
        return LiveRaceBannerOverlay(child: child ?? const SizedBox.shrink());
      },
    );
  }
}

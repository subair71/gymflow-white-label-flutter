import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/tenant_brand_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class GymFlowWhiteLabelApp extends ConsumerWidget {
  const GymFlowWhiteLabelApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: brand.gymName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(brand),
      darkTheme: AppTheme.dark(brand),
      themeMode: brand.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}

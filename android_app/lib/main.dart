import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/state/store_controller.dart';
import 'features/storefront/presentation/storefront_pages.dart';
import 'features/splash/presentation/splash_page.dart';
import 'services/hot_ui_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BucktjraApp()));
}

class BucktjraApp extends ConsumerWidget {
  const BucktjraApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final hotUi = HotUiService();
    return AnimatedBuilder(
      animation: hotUi,
      builder: (context, _) {
        final cs = ColorScheme.fromSeed(
          seedColor: hotUi.config.accentColor,
          brightness: store.themeMode == ThemeMode.light ? Brightness.light : Brightness.dark,
        );
        return MaterialApp(
          title: 'BUCKTJRA',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: cs,
            scaffoldBackgroundColor: store.themeMode == ThemeMode.light ? null : const Color(0xFF090A10),
          ),
          home: const SplashPage(),
        );
      },
    );
  }
}

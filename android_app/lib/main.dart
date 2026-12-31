import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/state/store_controller.dart';
import 'features/storefront/presentation/storefront_pages.dart';
import 'features/splash/presentation/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BucktjraApp()));
}

class BucktjraApp extends ConsumerWidget {
  const BucktjraApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final cs = store.themeName == 'Ouro Executivo'
        ? const ColorScheme.dark(primary: Color(0xFFD6AD55), secondary: Color(0xFFE8C979), surface: Color(0xFF17130B))
        : store.themeName == 'Neon Cyber'
            ? const ColorScheme.dark(primary: Color(0xFF00E5FF), secondary: Color(0xFFFF2BD6), surface: Color(0xFF080D18))
            : ColorScheme.fromSeed(seedColor: const Color(0xFF8B5CF6), brightness: store.themeMode == ThemeMode.light ? Brightness.light : Brightness.dark);
    return MaterialApp(
      title: 'BUCKTJRA', debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: cs, scaffoldBackgroundColor: store.themeMode == ThemeMode.light ? null : const Color(0xFF090A10)),
      home: const SplashPage(),
    );
  }
}

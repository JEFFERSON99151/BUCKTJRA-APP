import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/main.dart';
import 'package:bucktjra_app/features/storefront/presentation/storefront_pages.dart';

void main() {
  testWidgets('renders BUCKTJRA storefront and author credit', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BucktjraApp()));

    final appBarBrand = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('BUCKTJRA'),
    );
    expect(appBarBrand, findsOneWidget);

    final home = find.byType(HomePage);
    final authorCredit = find.descendant(
      of: home,
      matching: find.text('Desenvolvido por Jefferson Rhuan de Andrade'),
    );
    final homeScrollable = find.descendant(
      of: home,
      matching: find.byType(Scrollable),
    ).first;

    await tester.scrollUntilVisible(
      authorCredit,
      400,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();

    expect(authorCredit, findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/main.dart';

void main() {
  testWidgets('renders BUCKTJRA storefront and author credit', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BucktjraApp()));

    expect(find.text('BUCKTJRA'), findsOneWidget);

    final authorCredit = find.text('Desenvolvido por Jefferson Rhuan de Andrade');
    await tester.scrollUntilVisible(
      authorCredit,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(authorCredit, findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/main.dart';

void main() {
  testWidgets('renders BUCKTJRA storefront and author credit', (WidgetTester tester) async {
    await tester.pumpWidget(const BucktjraApp());
    // Aguarda os 4 segundos da Splash Screen animada concluir
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.textContaining('BUCKTJRA'), findsWidgets);
    expect(find.textContaining('Jefferson Rhuan de Andrade'), findsWidgets);
  });
}

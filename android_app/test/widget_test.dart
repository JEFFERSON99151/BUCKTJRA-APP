import 'package:flutter_test/flutter_test.dart';
import 'package:bucktjra_app/main.dart';

void main() {
  testWidgets('renders BUCKTJRA storefront and author credit', (WidgetTester tester) async {
    await tester.pumpWidget(const BucktjraApp());
    // Valida a Splash Screen de 4 segundos
    expect(find.textContaining('BUCKTJRA'), findsWidgets);
    expect(find.textContaining('Jefferson Rhuan de Andrade'), findsWidgets);

    // Avanca os 4 segundos + transicao para a vitrine sem travar em animacoes infinitas
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('BUCKTJRA'), findsWidgets);
  });
}
